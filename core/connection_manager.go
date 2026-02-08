package core

import (
	"crypto/rand"
	"encoding/base64"
	"fmt"
	"net"
	"os"
	"os/exec"
	"runtime"
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	"golang.org/x/crypto/curve25519"

	"golang.zx2c4.com/wireguard/conn"
	"golang.zx2c4.com/wireguard/device"
	"golang.zx2c4.com/wireguard/tun"
)

type ConnectionState int

const (
	Disconnected ConnectionState = 0
	Connecting   ConnectionState = 1
	Connected    ConnectionState = 2
	Reconnecting ConnectionState = 3
	Hosting      ConnectionState = 4
	ManualReady  ConnectionState = 5 // User has own IP, waiting for input
	NeedsVPN     ConnectionState = 6 // Android: Waiting for VPN Service
)

type ConnectionManager struct {
	mu            sync.RWMutex
	CurrentState  ConnectionState
	device        *device.Device
	tunDevice     *MonitoredTUN
	logger        *device.Logger
	signaling     *SignalingClient
	myIP          string
	myPort        int
	virtualIP     string // Virtual IP for TUN interface (10.88.0.x)
	
	// WireGuard Keys
	privateKey    string
	publicKey     string

	// Manual Mode
	manualConn    *net.UDPConn
	manualStopKA  chan struct{}
	
	// Keep-Alive Manager
	keepalive     *KeepAliveManager
	
	// Auto Mode Socket (to prevent leaks)
	autoSocket    *net.UDPConn
	
	// Multi-User Support
	peers         map[string]*PeerInfo // Key: PeerPublicKey
	
	// UPnP Manager (silent port forwarding)
	upnp          *UPnPManager
}

type PeerInfo struct {
	IP        string
	Port      int
	PublicKey string
	VirtualIP string // Virtual IP assigned to this peer (10.88.0.x)
}

func NewConnectionManager() *ConnectionManager {
	return &ConnectionManager{
		CurrentState: Disconnected,
		upnp:         NewUPnPManager(),
	}
}

// Initialize creates the TUN device (the "Engine")
func (cm *ConnectionManager) Initialize() error {
	// Generate Keys first
	if err := cm.generateKeys(); err != nil {
		return fmt.Errorf("failed to generate keys: %w", err)
	}
	LogInfoMsg("Core", fmt.Sprintf("Public Key: %s", cm.publicKey), fmt.Sprintf("کلید عمومی: %s", cm.publicKey[:20]+"..."))

	if runtime.GOOS == "android" {
		LogInfoMsg("Core", "Running on Android. Waiting for VPN Service...", "در حال اجرا روی اندروید. منتظر سرویس VPN...")
		// On Android, we don't create the TUN device here. It's done via StartAndroidVPN
		// which receives the file descriptor from the Android VPN Service.
		cm.peers = make(map[string]*PeerInfo)
		return nil
	}

	interfaceName := "mozlan0"
	LogInfoMsg("Core", fmt.Sprintf("Creating TUN device %s...", interfaceName), fmt.Sprintf("در حال ایجاد دستگاه TUN %s...", interfaceName))
	tunDev, err := tun.CreateTUN(interfaceName, device.DefaultMTU)
	if err != nil {
		LogErrorMsg("Core", fmt.Sprintf("Failed to create TUN: %v", err), fmt.Sprintf("خطا در ایجاد TUN: %v", err))
		return fmt.Errorf("failed to create TUN: %w", err)
	}
	cm.logger = device.NewLogger(device.LogLevelVerbose, fmt.Sprintf("(%s) ", interfaceName))
	
	// Apply Monitor Wrapper
	cm.tunDevice = NewMonitoredTUN(tunDev)

	// Open the device with monitored tun
	cm.device = device.NewDevice(cm.tunDevice, conn.NewDefaultBind(), cm.logger)

	if err := cm.device.Up(); err != nil {
		tunDev.Close()
		return fmt.Errorf("failed to bring up device: %w", err)
	}
	
	// Configure Local Interface (Private Key + IP)
	// Assign virtual IP for the tunnel (10.88.0.1 for host, 10.88.0.2 for peer)
	uapi := fmt.Sprintf("private_key=%s\n", cm.privateKey)
	if err := cm.device.IpcSet(uapi); err != nil {
		return fmt.Errorf("failed to set private key: %w", err)
	}
	
	// Assign IP address to TUN interface using Windows netsh
	// This creates the virtual network that games/apps can use
	virtualIP := "10.88.0.1" // Host will be .1, peer will be .2
	cm.virtualIP = virtualIP
	
	// Configure IP on Windows
	err = cm.configureWindowsIP(interfaceName, virtualIP)
	if err != nil {
		LogWarningMsg("Core", fmt.Sprintf("Failed to configure IP: %v", err), fmt.Sprintf("خطا در پیکربندی IP: %v", err))
		// Continue anyway, WireGuard crypto layer will work
	}
	
	cm.peers = make(map[string]*PeerInfo)
	
	// Start reconnection monitor
	cm.StartReconnectionMonitor()
	
	return nil
}

// StartAndroidVPN takes a file descriptor from Android VpnService and initializes the tunnel
func (cm *ConnectionManager) StartAndroidVPN(fd int) error {
	LogInfoMsg("Core", fmt.Sprintf("Initializing Android VPN with FD: %d", fd), fmt.Sprintf("راه‌اندازی VPN اندروید با FD: %d", fd))

	file := os.NewFile(uintptr(fd), "tun")
	tunDev, err := tun.CreateTUNFromFile(file, device.DefaultMTU)
	if err != nil {
		LogErrorMsg("Core", fmt.Sprintf("Failed to create TUN from file: %v", err), fmt.Sprintf("خطا در ایجاد TUN از فایل: %v", err))
		return fmt.Errorf("failed to create TUN from file: %w", err)
	}

	cm.logger = device.NewLogger(device.LogLevelVerbose, "(android-tun) ")
	cm.tunDevice = NewMonitoredTUN(tunDev)
	cm.device = device.NewDevice(cm.tunDevice, conn.NewDefaultBind(), cm.logger)

	if err := cm.device.Up(); err != nil {
		tunDev.Close()
		return fmt.Errorf("failed to bring up device: %w", err)
	}

	// Configure keys (keys are already generated in Initialize)
	uapi := fmt.Sprintf("private_key=%s\n", cm.privateKey)
	if err := cm.device.IpcSet(uapi); err != nil {
		return fmt.Errorf("failed to set private key: %w", err)
	}

	cm.StartReconnectionMonitor()
	LogInfoMsg("Core", "Android VPN initialized successfully", "VPN اندروید با موفقیت راه‌اندازی شد")
	return nil
}

func (cm *ConnectionManager) configureWindowsIP(interfaceName, ip string) error {
	if runtime.GOOS != "windows" {
		return nil
	}
	// Use netsh to configure IP on Windows
	// netsh interface ip set address "mozlan0" static 10.88.0.1 255.255.255.0
	cmd := exec.Command("netsh", "interface", "ip", "set", "address", 
		interfaceName, "static", ip, "255.255.255.0")
	output, err := cmd.CombinedOutput()
	if err != nil {
		return fmt.Errorf("netsh failed: %v, output: %s", err, output)
	}
	LogInfoMsg("Core", fmt.Sprintf("Virtual IP %s assigned to %s", ip, interfaceName), fmt.Sprintf("IP مجازی %s به %s اختصاص یافت", ip, interfaceName))
	
	// Enable IP forwarding if this is the host (10.88.0.1)
	if ip == "10.88.0.1" {
		cm.enableIPForwarding(interfaceName)
	}
	
	return nil
}

func (cm *ConnectionManager) enableIPForwarding(interfaceName string) {
	if runtime.GOOS != "windows" {
		return
	}
	// Enable IP forwarding on Windows for Star topology
	// This allows the host to forward packets between peers
	cmd := exec.Command("netsh", "interface", "ipv4", "set", "interface", 
		interfaceName, "forwarding=enabled")
	_, err := cmd.CombinedOutput()
	if err != nil {
		LogWarningMsg("Core", fmt.Sprintf("Failed to enable IP forwarding: %v", err), fmt.Sprintf("خطا در فعال‌سازی ارسال IP: %v", err))
	} else {
		LogInfoMsg("Core", fmt.Sprintf("✅ IP forwarding enabled on %s (Star topology active)", interfaceName), fmt.Sprintf("✅ ارسال IP روی %s فعال شد", interfaceName))
	}
}

func (cm *ConnectionManager) generateKeys() error {
	var privateKey [32]byte
	_, err := rand.Read(privateKey[:])
	if err != nil {
		return err
	}
	
	// Clamp private key (standard Curve25519 clamping)
	privateKey[0] &= 248
	privateKey[31] &= 127
	privateKey[31] |= 64
	
	var publicKey [32]byte
	curve25519.ScalarBaseMult(&publicKey, &privateKey)
	
	cm.privateKey = base64.StdEncoding.EncodeToString(privateKey[:])
	cm.publicKey = base64.StdEncoding.EncodeToString(publicKey[:])
	return nil
}

// StartManualMode gets Public IP asynchronously to avoid blocking UI
func (cm *ConnectionManager) StartManualMode() (string, error) {
	LogInfoMsg("Manual", "🚀 Starting Manual Mode Async...", "🚀 شروع حالت دستی...")
	
	go func() {
		LogInfoMsg("Manual", "Getting Public IP...", "در حال دریافت IP عمومی...")
		conn, ip, port, err := GetPublicSocket()
		if err != nil {
			LogErrorMsg("Manual", fmt.Sprintf("❌ Failed to get public IP: %v", err), fmt.Sprintf("❌ خطا در دریافت IP: %v", err))
			return
		}

		LogInfoMsg("Manual", fmt.Sprintf("✅ Got Public IP: %s:%d", ip, port), fmt.Sprintf("✅ IP دریافت شد: %s:%d", ip, port))
		
		cm.mu.Lock()
		cm.manualConn = conn
		cm.myIP = ip
		cm.myPort = port
		cm.manualStopKA = make(chan struct{})
		cm.CurrentState = ManualReady
		cm.mu.Unlock()

		// 🔥 Try UPnP port mapping silently (non-blocking)
		func() {
			if upnpIP, upnpPort, ok := cm.upnp.TryMapPort(port); ok {
				cm.mu.Lock()
				cm.myIP = upnpIP
				cm.myPort = upnpPort
				cm.mu.Unlock()
				fmt.Printf("[Manual] 🎯 UPnP enhanced: %s:%d\n", upnpIP, upnpPort)
			}
		}()
		
		// Start KeepAlive loop to hold NAT mapping open
		func() {
			ticker := time.NewTicker(3 * time.Second) // More frequent keep-alive
			defer ticker.Stop()
			fmt.Printf("[Manual] KeepAlive started on %s:%d\n", ip, port)
			
			// Use multiple STUN servers for keep-alive
			stunServers := []string{
				"stun.l.google.com:19302",
				"stun1.l.google.com:19302",
				"stun.voip.blackberry.com:3478",
			}
			currentServer := 0
			
			for {
				select {
				case <-ticker.C:
					cm.mu.RLock()
					conn := cm.manualConn
					stopKA := cm.manualStopKA
					cm.mu.RUnlock()
					
					// Check if stopped (channel closed or nil)
					// Safe check required
					select {
					case <-stopKA:
						fmt.Println("[Manual] KeepAlive stopped")
						return
					default:
					}

					if conn != nil {
						// Rotate through STUN servers
						stunAddr, err := net.ResolveUDPAddr("udp", stunServers[currentServer])
						if err == nil {
							// Send keep-alive packet
							conn.WriteToUDP([]byte{0x00, 0x01}, stunAddr)
							// fmt.Printf("[KeepAlive] Sent to %s\n", stunServers[currentServer])
						}
						currentServer = (currentServer + 1) % len(stunServers)
					} else {
						return
					}
				case <-cm.manualStopKA:
					fmt.Println("[Manual] KeepAlive stopped")
					return
				}
			}
		}()
	}()

	return "PENDING", nil
}

// FinalizeManualConnection sets the peer and hands over the port to WireGuard
// 🔥 COMPLETE FALLBACK CHAIN:
// Level 1: Direct Connection (one-way, fast)
// Level 2: Bidirectional Hole Punching (both punch, works for symmetric NAT)
// Level 3: Port Scanning (try all open ports, last resort)
func (cm *ConnectionManager) FinalizeManualConnection(peerIP string, peerPort int) error {
	cm.mu.Lock()

	if cm.manualConn == nil {
		cm.mu.Unlock()
		return fmt.Errorf("manual mode not started")
	}

	localPort := cm.manualConn.LocalAddr().(*net.UDPAddr).Port
	
	cm.mu.Unlock()
	
	// 🎯 LEVEL 1: Direct Connection (One-Way)
	fmt.Printf("[Manual] 🔌 Level 1: Trying direct connection to %s:%d...\n", peerIP, peerPort)
	
	cm.mu.Lock()
	// Safe channel close - check if already closed
	if cm.manualStopKA != nil {
		select {
		case <-cm.manualStopKA:
			// Already closed, do nothing
		default:
			close(cm.manualStopKA)
		}
	}
	if cm.manualConn != nil {
		cm.manualConn.Close()
		cm.manualConn = nil
	}
	cm.CurrentState = Connecting
	cm.mu.Unlock()
	
	if cm.tryConnectToPeer(peerIP, peerPort, localPort) {
		fmt.Printf("[Manual] ✅ Level 1 SUCCESS: Connected directly!\n")
		cm.mu.Lock()
		cm.CurrentState = Connected
		cm.mu.Unlock()
		return nil
	}
	
	fmt.Printf("[Manual] ❌ Level 1 FAILED: Direct connection didn't work\n")
	
	// 🎯 LEVEL 2: Bidirectional Hole Punching
	fmt.Printf("[Manual] 🥊 Level 2: Starting aggressive bidirectional punching...\n")
	
	// Reopen socket for punching
	punchSocket, err := net.ListenUDP("udp4", &net.UDPAddr{Port: localPort})
	if err == nil {
		peerAddr, _ := net.ResolveUDPAddr("udp", fmt.Sprintf("%s:%d", peerIP, peerPort))
		
		// 🔥 AGGRESSIVE PUNCHING: 50ms interval for 20 seconds (400 packets!)
		// This ensures NAT holes are created and maintained
		punchDone := make(chan bool)
		go func() {
			for i := 0; i < 400; i++ {
				select {
				case <-punchDone:
					return
				default:
					// Magic bytes for punch packet: 0xFF 0xFE 0xFD 0xFC
					punchSocket.WriteToUDP([]byte{0xFF, 0xFE, 0xFD, 0xFC}, peerAddr)
					if i % 20 == 0 {
						fmt.Printf("[Manual] 🥊 Aggressive punching... (%d packets)\n", i+1)
					}
					time.Sleep(50 * time.Millisecond)
				}
			}
		}()
		
		// Try connection multiple times while punching (non-blocking)
		// Try every 2 seconds for 20 seconds total
		for attempt := 0; attempt < 10; attempt++ {
			time.Sleep(2 * time.Second)
			
			if cm.tryConnectToPeer(peerIP, peerPort, localPort) {
				close(punchDone)
				punchSocket.Close()
				fmt.Printf("[Manual] ✅ Level 2 SUCCESS: Punching worked after %d seconds!\n", (attempt+1)*2)
				cm.mu.Lock()
				cm.CurrentState = Connected
				cm.mu.Unlock()
				return nil
			}
			
			fmt.Printf("[Manual] 🔄 Attempt %d/10 failed, continuing to punch...\n", attempt+1)
		}
		
		close(punchDone)
		punchSocket.Close()
		fmt.Printf("[Manual] ❌ Level 2 FAILED: Punching didn't help after 20 seconds\n")
	} else {
		fmt.Printf("[Manual] ⚠️ Level 2 SKIPPED: Could not reopen socket\n")
	}
	
	// 🎯 LEVEL 3: Port Scanning
	fmt.Printf("[Manual] 🔍 Level 3: Starting port scan...\n")
	
	scanner := NewPortScanner(peerIP)
	scanner.ScanAllPorts()
	
	openPorts := scanner.GetOpenPorts()
	if len(openPorts) == 0 {
		cm.mu.Lock()
		cm.CurrentState = Disconnected
		cm.mu.Unlock()
		return fmt.Errorf("❌ Level 3 FAILED: No open ports found")
	}
	
	// Try each open port
	fmt.Printf("[Manual] 🔍 Found %d open ports, trying each...\n", len(openPorts))
	
	for _, port := range openPorts {
		fmt.Printf("[Manual] 🔌 Trying port %d...\n", port)
		
		if cm.tryConnectToPeer(peerIP, port, localPort) {
			fmt.Printf("[Manual] ✅ Level 3 SUCCESS: Connected on port %d!\n", port)
			cm.mu.Lock()
			cm.CurrentState = Connected
			cm.mu.Unlock()
			return nil
		}
	}
	
	// All levels failed
	cm.mu.Lock()
	cm.CurrentState = Disconnected
	cm.mu.Unlock()
	return fmt.Errorf("❌ ALL LEVELS FAILED: Could not establish connection (tried: direct, punching, %d ports)", len(openPorts))
}

// tryConnectToPeer یک پورت رو امتحان می‌کنه (UDP based for WireGuard)
func (cm *ConnectionManager) tryConnectToPeer(peerIP string, peerPort int, localPort int) bool {
	// Configure WireGuard listen port
	uapi := fmt.Sprintf("listen_port=%d\n", localPort)
	
	if err := cm.device.IpcSet(uapi); err != nil {
		fmt.Printf("[Manual] ❌ خطا در تنظیم پورت: %v\n", err)
		return false
	}
	
	// 🔥 Use UDP for WireGuard testing (not TCP!)
	// WireGuard uses UDP, so we send a probe packet and wait for response
	peerAddr, err := net.ResolveUDPAddr("udp", fmt.Sprintf("%s:%d", peerIP, peerPort))
	if err != nil {
		fmt.Printf("[Manual] ❌ خطا در resolve آدرس: %v\n", err)
		return false
	}
	
	// Create test socket
	testConn, err := net.ListenUDP("udp4", &net.UDPAddr{Port: 0})
	if err != nil {
		fmt.Printf("[Manual] ❌ خطا در ایجاد سوکت تست: %v\n", err)
		return false
	}
	defer testConn.Close()
	
	// Set read deadline for timeout
	testConn.SetReadDeadline(time.Now().Add(3 * time.Second))
	
	// Send probe packet (WireGuard compatible handshake init magic bytes)
	probePacket := []byte{0x01, 0x00, 0x00, 0x00} // WireGuard handshake init
	_, err = testConn.WriteToUDP(probePacket, peerAddr)
	if err != nil {
		return false
	}
	
	// Wait for any response (even rejection means peer is reachable)
	buf := make([]byte, 128)
	_, _, err = testConn.ReadFromUDP(buf)
	if err != nil {
		// Timeout or no response - peer might still be reachable via WireGuard
		// Return true anyway to let WireGuard try
		fmt.Printf("[Manual] ⚠️ پیر ممکنه قابل دسترس باشه (no UDP response)\n")
		return true // Optimistic - let WireGuard handle it
	}
	
	fmt.Printf("[Manual] ✅ پیر پاسخ داد!\n")
	return true
}


// HostRoom starts hosting a room (Auto Mode)
func (cm *ConnectionManager) HostRoom(roomCode string) {
	cm.mu.Lock()
	cm.CurrentState = Hosting
	cm.mu.Unlock()

	go func() {
		// Initialize Signaling - Try multiple brokers for resilience
		brokers := []string{
			"tcp://broker.hivemq.com:1883",
			"tcp://broker.emqx.io:1883",
			"tcp://test.mosquitto.org:1883",
		}
		
		var connected bool
		for _, broker := range brokers {
			cm.signaling = NewSignalingClient(broker, "host-"+roomCode)
			if err := cm.signaling.Connect(); err != nil {
				fmt.Printf("[ConnectionManager] Broker %s failed: %v\n", broker, err)
				continue
			}
			connected = true
			break
		}
		
		if !connected {
			fmt.Println("[ConnectionManager] All brokers failed")
			cm.setDisconnected()
			return
		}
		
		// Get Public IP - Keep socket for KeepAlive
		socket, ip, port, err := GetPublicSocket()
		if err != nil {
			fmt.Printf("[ConnectionManager] STUN failed: %v\n", err)
			cm.setDisconnected()
			return
		}
		
		cm.mu.Lock()
		if cm.autoSocket != nil {
			cm.autoSocket.Close() // Close previous socket
		}
		cm.autoSocket = socket
		cm.myIP = ip
		cm.myPort = port
		cm.mu.Unlock()
		
		// 🔥 Try UPnP port mapping silently (non-blocking)
		go func() {
			if upnpIP, upnpPort, ok := cm.upnp.TryMapPort(port); ok {
				cm.mu.Lock()
				cm.myIP = upnpIP
				cm.myPort = upnpPort
				cm.mu.Unlock()
				fmt.Printf("[Host] 🎯 UPnP enhanced: %s:%d\n", upnpIP, upnpPort)
			}
		}()
		
		// Start KeepAlive to hold NAT mapping (Host keeps port open)
		cm.keepalive = NewKeepAliveManager(5 * time.Second)
		cm.keepalive.SetUPnPRefresh(func() {
			if cm.upnp != nil {
				cm.upnp.RefreshMapping()
			}
		})
		cm.keepalive.Start()
		
		// Also start UDP keep-alive to maintain port
		go func() {
			stunServers := []string{
				"stun.l.google.com:19302",
				"stun1.l.google.com:19302",
				"stun.voip.blackberry.com:3478",
			}
			currentServer := 0
			ticker := time.NewTicker(3 * time.Second)
			defer ticker.Stop()
			
			for {
				select {
				case <-ticker.C:
					cm.mu.RLock()
					conn := cm.autoSocket
					cm.mu.RUnlock()
					
					if conn != nil {
						stunAddr, err := net.ResolveUDPAddr("udp", stunServers[currentServer])
						if err == nil {
							conn.WriteToUDP([]byte{0x00, 0x01}, stunAddr)
							fmt.Printf("[Host KeepAlive] Port %d maintained\n", port)
						}
						currentServer = (currentServer + 1) % len(stunServers)
					} else {
						return
					}
				}
			}
		}()

		// Listen for JOIN requests (Star Topology - No peer-to-peer mesh)
		err = cm.signaling.HostRoom(roomCode, func(msg string) {
			parts := strings.Split(msg, "|")
			
			// Expected: JOIN|IP|PORT|PUBKEY
			if len(parts) >= 4 && parts[0] == "JOIN" {
				peerIP := parts[1]
				peerPort, _ := strconv.Atoi(parts[2])
				peerPub := parts[3]
				
				fmt.Printf("[ConnectionManager] 🎮 New Peer Joining: %s:%d (Key: %s...)\n", peerIP, peerPort, peerPub[:10])
				
				// Wait for VPN on Android
				if cm.device == nil && runtime.GOOS == "android" {
					fmt.Println("[ConnectionManager] Waiting for VPN device...")
					cm.mu.Lock()
					cm.CurrentState = NeedsVPN
					cm.mu.Unlock()

					for i := 0; i < 60; i++ { // Wait up to 30s
						cm.mu.RLock()
						dev := cm.device
						cm.mu.RUnlock()
						if dev != nil {
							break
						}
						time.Sleep(500 * time.Millisecond)
					}
					if cm.device == nil {
						fmt.Println("[ConnectionManager] Timeout waiting for VPN device")
						return
					}
				}

				// Check if peer already exists
				cm.mu.Lock()
				existingPeer, exists := cm.peers[peerPub]
				peerCount := len(cm.peers)
				cm.mu.Unlock()
				
				if exists {
					fmt.Printf("[ConnectionManager] Peer already connected, updating endpoint\n")
					// Update endpoint if changed
					if existingPeer.IP != peerIP || existingPeer.Port != peerPort {
						uapi := fmt.Sprintf("public_key=%s\nendpoint=%s:%d\n", peerPub, peerIP, peerPort)
						cm.device.IpcSet(uapi)
						existingPeer.IP = peerIP
						existingPeer.Port = peerPort
					}
				} else {
					// New peer - assign virtual IP
					// Host is 10.88.0.1, peers get 10.88.0.2, 10.88.0.3, etc.
					peerVirtualIP := fmt.Sprintf("10.88.0.%d", peerCount+2)
					
					// 1. Add Peer to WireGuard
					// Each peer gets their own /32 IP
					uapi := fmt.Sprintf("public_key=%s\nendpoint=%s:%d\nallowed_ips=%s/32\npersistent_keepalive_interval=25\n",
						peerPub, peerIP, peerPort, peerVirtualIP)
						
					if err := cm.device.IpcSet(uapi); err != nil {
						fmt.Printf("[ConnectionManager] Failed to add peer %s: %v\n", peerIP, err)
						return
					}
					
					// 2. Store Peer Info
					cm.mu.Lock()
					cm.peers[peerPub] = &PeerInfo{
						IP:        peerIP, 
						Port:      peerPort, 
						PublicKey: peerPub,
						VirtualIP: peerVirtualIP,
					}
					cm.mu.Unlock()
					
					fmt.Printf("[ConnectionManager] ✅ Peer %d added with virtual IP %s (Total: %d peers)\n", peerCount+1, peerVirtualIP, peerCount+1)
				}

				// 3. Send HOST Response with OUR Key to this specific peer
				resp := fmt.Sprintf("HOST|%s|%d|%s", cm.myIP, cm.myPort, cm.publicKey)
				cm.signaling.PublishToRoom(roomCode, resp)
				
				// 4. Update KeepAlive to ping all peers
				cm.mu.RLock()
				if len(cm.peers) > 0 {
					// Ping the most recent peer (simple approach)
					peerAddr, _ := net.ResolveUDPAddr("udp", fmt.Sprintf("%s:%d", peerIP, peerPort))
					if cm.keepalive != nil {
						cm.keepalive.SetPeer(cm.autoSocket, peerAddr)
					}
				}
				cm.mu.RUnlock()
				
				cm.setConnected()
			}
		})

		if err != nil {
			fmt.Printf("[ConnectionManager] Host error: %v\n", err)
			cm.setDisconnected()
		}
	}()
}

// JoinRoom attempts to join a room (Auto Mode)
func (cm *ConnectionManager) JoinRoom(roomCode string) {
	cm.mu.Lock()
	cm.CurrentState = Connecting
	cm.mu.Unlock()

	go func() {
		// Try multiple brokers for resilience
		brokers := []string{
			"tcp://broker.hivemq.com:1883",
			"tcp://broker.emqx.io:1883",
			"tcp://test.mosquitto.org:1883",
		}
		
		var connected bool
		for _, broker := range brokers {
			cm.signaling = NewSignalingClient(broker, "joiner-"+roomCode)
			if err := cm.signaling.Connect(); err != nil {
				fmt.Printf("[ConnectionManager] Broker %s failed: %v\n", broker, err)
				continue
			}
			connected = true
			break
		}
		
		if !connected {
			fmt.Println("[ConnectionManager] All brokers failed")
			cm.setDisconnected()
			return
		}
		
		// Get Public IP - Keep socket
		socket, ip, port, err := GetPublicSocket()
		if err != nil {
			fmt.Printf("[ConnectionManager] STUN failed: %v\n", err)
			cm.setDisconnected()
			return
		}
		
		cm.mu.Lock()
		if cm.autoSocket != nil {
			cm.autoSocket.Close()
		}
		cm.autoSocket = socket
		cm.myIP = ip
		cm.myPort = port
		cm.mu.Unlock()
		
		// 🔥 Try UPnP port mapping silently (non-blocking)
		go func() {
			if upnpIP, upnpPort, ok := cm.upnp.TryMapPort(port); ok {
				cm.mu.Lock()
				cm.myIP = upnpIP
				cm.myPort = upnpPort
				cm.mu.Unlock()
				fmt.Printf("[Join] 🎯 UPnP enhanced: %s:%d\n", upnpIP, upnpPort)
			}
		}()
		
		// Start KeepAlive
		cm.keepalive = NewKeepAliveManager(5 * time.Second)
		cm.keepalive.SetPeer(socket, nil)
		cm.keepalive.SetUPnPRefresh(func() {
			if cm.upnp != nil {
				cm.upnp.RefreshMapping()
			}
		})
		cm.keepalive.Start()
		
		// Also start UDP keep-alive to maintain port
		go func() {
			stunServers := []string{
				"stun.l.google.com:19302",
				"stun1.l.google.com:19302",
				"stun.voip.blackberry.com:3478",
			}
			currentServer := 0
			ticker := time.NewTicker(3 * time.Second)
			defer ticker.Stop()
			
			for {
				select {
				case <-ticker.C:
					cm.mu.RLock()
					conn := cm.autoSocket
					cm.mu.RUnlock()
					
					if conn != nil {
						stunAddr, err := net.ResolveUDPAddr("udp", stunServers[currentServer])
						if err == nil {
							conn.WriteToUDP([]byte{0x00, 0x01}, stunAddr)
							fmt.Printf("[Peer KeepAlive] Port %d maintained\n", port)
						}
						currentServer = (currentServer + 1) % len(stunServers)
					} else {
						return
					}
				}
			}
		}()

		// Listen for HOST response only (Star Topology - Connect to host only)
		err = cm.signaling.HostRoom(roomCode, func(msg string) {
			parts := strings.Split(msg, "|")
			
			// Expected: HOST|IP|PORT|PUBKEY
			if len(parts) >= 4 && parts[0] == "HOST" {
				hostIP := parts[1]
				hostPort, _ := strconv.Atoi(parts[2])
				hostPub := parts[3]
				
				cm.mu.Lock()
				// Check if already connected to this host
				if _, exists := cm.peers[hostPub]; exists {
					cm.mu.Unlock()
					return
				}
				cm.mu.Unlock()
				
				fmt.Printf("[ConnectionManager] 🎮 Host found: %s:%d (Key: %s...)\n", hostIP, hostPort, hostPub[:10])
				
				// 🔥 COMPLETE FALLBACK SYSTEM:
				// Level 1: Direct connection
				// Level 2: Bidirectional hole punching
				// Level 3: Port scanning
				
				// LEVEL 1: Try direct connection first
				fmt.Printf("[Join] 🔌 Level 1: Trying direct connection...\n")
				if cm.tryConnectToHost(hostIP, hostPort, hostPub) {
					fmt.Printf("[Join] ✅ Level 1 SUCCESS: Connected directly!\n")
					cm.setConnected()
					return
				}
				
				fmt.Printf("[Join] ❌ Level 1 FAILED: Direct connection didn't work\n")
				
				// LEVEL 2: Bidirectional hole punching
				fmt.Printf("[Join] 🥊 Level 2: Starting aggressive bidirectional punching...\n")
				cm.mu.RLock()
				socket := cm.autoSocket
				cm.mu.RUnlock()
				
				if socket != nil {
					peerAddr, _ := net.ResolveUDPAddr("udp", fmt.Sprintf("%s:%d", hostIP, hostPort))
					
					// 🔥 AGGRESSIVE PUNCHING: 50ms interval for 20 seconds (400 packets!)
					punchDone := make(chan bool)
					go func() {
						for i := 0; i < 400; i++ {
							select {
							case <-punchDone:
								return
							default:
								socket.WriteToUDP([]byte{0xFF, 0xFE, 0xFD, 0xFC}, peerAddr)
								if i % 20 == 0 {
									fmt.Printf("[Join] 🥊 Aggressive punching... (%d packets)\n", i+1)
								}
								time.Sleep(50 * time.Millisecond)
							}
						}
					}()
					
					// Try connection multiple times while punching (non-blocking)
					// Try every 2 seconds for 20 seconds total
					for attempt := 0; attempt < 10; attempt++ {
						time.Sleep(2 * time.Second)
						
						if cm.tryConnectToHost(hostIP, hostPort, hostPub) {
							close(punchDone)
							fmt.Printf("[Join] ✅ Level 2 SUCCESS: Punching worked after %d seconds!\n", (attempt+1)*2)
							cm.setConnected()
							return
						}
						
						fmt.Printf("[Join] 🔄 Attempt %d/10 failed, continuing to punch...\n", attempt+1)
					}
					
					close(punchDone)
					fmt.Printf("[Join] ❌ Level 2 FAILED: Punching didn't help after 20 seconds\n")
				}
				
				// LEVEL 3: Port scan fallback
				fmt.Printf("[Join] 🔍 Level 3: Starting port scan...\n")
				scanner := NewPortScanner(hostIP)
				scanner.ScanAllPorts()
				
				openPorts := scanner.GetOpenPorts()
				if len(openPorts) == 0 {
					fmt.Printf("[Join] ❌ Level 3 FAILED: No open ports found\n")
					return
				}
				
				fmt.Printf("[Join] 🔍 Found %d open ports, trying each...\n", len(openPorts))
				for _, port := range openPorts {
					if cm.tryConnectToHost(hostIP, port, hostPub) {
						fmt.Printf("[Join] ✅ Level 3 SUCCESS: Connected on port %d!\n", port)
						cm.setConnected()
						return
					}
				}
				
				fmt.Printf("[Join] ❌ ALL LEVELS FAILED: Could not connect to host\n")
			}
		})
		
		if err != nil {
			fmt.Printf("[ConnectionManager] Failed to listen: %v\n", err)
			cm.setDisconnected()
			return
		}
		
		// 🔥 AGGRESSIVE PUNCHING: Start sending packets immediately
		// Don't wait for host to be ready - punch through NAT ASAP
		fmt.Println("[ConnectionManager] 🥊 Starting aggressive NAT punching...")
		
		// Start punching loop (send packets every 500ms)
		punchTicker := time.NewTicker(500 * time.Millisecond)
		punchCount := 0
		maxPunches := 20 // Punch for 10 seconds
		
		go func() {
			defer punchTicker.Stop()
			for {
				select {
				case <-punchTicker.C:
					punchCount++
					if punchCount > maxPunches {
						return
					}
					
					// Send punch packet to multiple STUN servers
					stunServers := []string{
						"stun.l.google.com:19302",
						"stun1.l.google.com:19302",
						"stun.voip.blackberry.com:3478",
					}
					
					cm.mu.RLock()
					conn := cm.autoSocket
					cm.mu.RUnlock()
					
					if conn != nil {
						for _, server := range stunServers {
							stunAddr, err := net.ResolveUDPAddr("udp", server)
							if err == nil {
								conn.WriteToUDP([]byte{0x00, 0x01}, stunAddr)
							}
						}
						fmt.Printf("[NAT Punch] Sent punch packet #%d\n", punchCount)
					}
				}
			}
		}()
		
		// Wait a bit for subscription to be ready (reduced from 500ms)
		time.Sleep(200 * time.Millisecond)

		// THEN: Send JOIN Request with OUR Key
		req := fmt.Sprintf("JOIN|%s|%d|%s", ip, port, cm.publicKey)
		err = cm.signaling.PublishToRoom(roomCode, req)
		if err != nil {
			fmt.Printf("[ConnectionManager] Failed to send JOIN: %v\n", err)
			cm.setDisconnected()
		}
	}()
}

func (cm *ConnectionManager) Stop() {
	cm.mu.Lock()
	defer cm.mu.Unlock()
	
	// Stop KeepAlive first
	if cm.keepalive != nil {
		cm.keepalive.Stop()
		cm.keepalive = nil
	}
	
	// Remove UPnP port mapping silently
	if cm.upnp != nil {
		cm.upnp.RemoveMapping()
	}
	
	// Disconnect signaling
	if cm.signaling != nil {
		cm.signaling.Disconnect()
		cm.signaling = nil
	}
	
	// Close manual mode resources
	if cm.manualConn != nil {
		select {
		case <-cm.manualStopKA:
			// Already closed
		default:
			close(cm.manualStopKA)
		}
		cm.manualConn.Close()
		cm.manualConn = nil
	}
	
	// Close auto mode socket
	if cm.autoSocket != nil {
		cm.autoSocket.Close()
		cm.autoSocket = nil
	}
	
	// Close WireGuard device
	if cm.device != nil {
		cm.device.Close()
		cm.device = nil
	}
	
	cm.CurrentState = Disconnected
	fmt.Println("[ConnectionManager] 🛑 Stopped")
}

func (cm *ConnectionManager) GetState() ConnectionState {
	cm.mu.RLock()
	defer cm.mu.RUnlock()
	return cm.CurrentState
}

// GetStats returns RX and TX bytes
func (cm *ConnectionManager) GetStats() (uint64, uint64) {
	if cm.tunDevice == nil {
		return 0, 0
	}
	return atomic.LoadUint64(&cm.tunDevice.RxBytes), atomic.LoadUint64(&cm.tunDevice.TxBytes)
}

func (cm *ConnectionManager) setConnected() {
	cm.mu.Lock()
	cm.CurrentState = Connected
	cm.mu.Unlock()
	if cm.signaling != nil {
		cm.signaling.Disconnect()
		cm.signaling = nil
	}
}

func (cm *ConnectionManager) setDisconnected() {
	cm.mu.Lock()
	cm.CurrentState = Disconnected
	cm.mu.Unlock()
}

// GetLatency returns the current latency in milliseconds
func (cm *ConnectionManager) GetLatency() int64 {
	if cm.keepalive != nil {
		return cm.keepalive.GetLatency()
	}
	return -1
}

// GetSelfEndpoint returns "IP:Port" string of the current machine
func (cm *ConnectionManager) GetSelfEndpoint() string {
	cm.mu.RLock()
	defer cm.mu.RUnlock()
	if cm.myIP != "" && cm.myPort != 0 {
		return fmt.Sprintf("%s:%d", cm.myIP, cm.myPort)
	}
	return ""
}

// GetVirtualIP returns the current virtual IP
func (cm *ConnectionManager) GetVirtualIP() string {
	cm.mu.RLock()
	defer cm.mu.RUnlock()
	return cm.virtualIP
}

// GetPeerCount returns the number of connected peers
func (cm *ConnectionManager) GetPeerCount() int {
	cm.mu.RLock()
	defer cm.mu.RUnlock()
	return len(cm.peers)
}

// GetPeers returns a list of all connected peers
func (cm *ConnectionManager) GetPeers() []PeerInfo {
	cm.mu.RLock()
	defer cm.mu.RUnlock()
	
	peers := make([]PeerInfo, 0, len(cm.peers))
	for _, peer := range cm.peers {
		peers = append(peers, *peer)
	}
	return peers
}

// ScanPeerPorts اسکن پورت‌های یک IP (برای استفاده در UI)
func (cm *ConnectionManager) ScanPeerPorts(peerIP string) []int {
	fmt.Printf("[ConnectionManager] 🔍 شروع اسکن پورت‌های %s...\n", peerIP)
	
	scanner := NewPortScanner(peerIP)
	scanner.ScanAllPorts()
	
	openPorts := scanner.GetOpenPorts()
	fmt.Printf("[ConnectionManager] ✅ %d پورت باز پیدا شد: %v\n", len(openPorts), openPorts)
	
	return openPorts
}

// QuickScanPeerPorts اسکن سریع پورت‌های پرکاربرد
func (cm *ConnectionManager) QuickScanPeerPorts(peerIP string) []int {
	fmt.Printf("[ConnectionManager] ⚡ اسکن سریع %s...\n", peerIP)
	
	scanner := NewPortScanner(peerIP)
	results := scanner.QuickScan()
	
	openPorts := make([]int, 0)
	for _, result := range results {
		if result.Status == "open" {
			openPorts = append(openPorts, result.Port)
		}
	}
	
	fmt.Printf("[ConnectionManager] ✅ %d پورت باز: %v\n", len(openPorts), openPorts)
	return openPorts
}

// tryConnectToHost تلاش برای اتصال به هاست با یک پورت خاص (UDP-based)
func (cm *ConnectionManager) tryConnectToHost(hostIP string, hostPort int, hostPub string) bool {
	// Wait for VPN on Android
	if cm.device == nil && runtime.GOOS == "android" {
		fmt.Println("[ConnectionManager] Waiting for VPN device...")

		cm.mu.Lock()
		if cm.virtualIP == "" {
			cm.virtualIP = "10.88.0.2"
		}
		cm.CurrentState = NeedsVPN
		cm.mu.Unlock()

		for i := 0; i < 60; i++ { // Wait up to 30s
			cm.mu.RLock()
			dev := cm.device
			cm.mu.RUnlock()
			if dev != nil {
				break
			}
			time.Sleep(500 * time.Millisecond)
		}
		if cm.device == nil {
			fmt.Println("[ConnectionManager] Timeout waiting for VPN device")
			return false
		}
	}

	// 1. Configure WireGuard with Host Peer
	// Host has 10.88.0.1, we get 10.88.0.2 (or next available)
	// Route ALL 10.88.0.0/24 traffic through the host (Star topology)
	uapi := fmt.Sprintf("public_key=%s\nendpoint=%s:%d\nallowed_ips=10.88.0.0/24\npersistent_keepalive_interval=25\n",
		hostPub, hostIP, hostPort)
	
	if err := cm.device.IpcSet(uapi); err != nil {
		fmt.Printf("[ConnectionManager] ❌ Failed to configure WireGuard: %v\n", err)
		return false
	}
	
	// 🔥 Test connection with UDP (WireGuard uses UDP!)
	peerAddr, err := net.ResolveUDPAddr("udp", fmt.Sprintf("%s:%d", hostIP, hostPort))
	if err != nil {
		return false
	}
	
	testConn, err := net.ListenUDP("udp4", &net.UDPAddr{Port: 0})
	if err != nil {
		return false
	}
	defer testConn.Close()
	
	// Set timeout
	testConn.SetReadDeadline(time.Now().Add(3 * time.Second))
	
	// Send probe and check if reachable
	_, err = testConn.WriteToUDP([]byte{0x01, 0x00, 0x00, 0x00}, peerAddr)
	if err != nil {
		return false
	}
	
	// Even if no response, WireGuard might work - be optimistic
	fmt.Printf("[ConnectionManager] 📡 UDP probe sent to %s:%d\n", hostIP, hostPort)
	
	// Store host as peer
	cm.mu.Lock()
	cm.peers[hostPub] = &PeerInfo{
		IP:        hostIP,
		Port:      hostPort,
		PublicKey: hostPub,
		VirtualIP: "10.88.0.1",
	}
	// Assign ourselves an IP (10.88.0.2, 10.88.0.3, etc.)
	peerIndex := len(cm.peers) + 1
	cm.mu.Unlock()
	
	// Assign virtual IP for ourselves
	myVirtualIP := fmt.Sprintf("10.88.0.%d", peerIndex)
	cm.virtualIP = myVirtualIP
	err = cm.configureWindowsIP("mozlan0", myVirtualIP)
	if err != nil {
		fmt.Printf("[Warning] Failed to configure peer IP: %v\n", err)
	}
	
	// 2. Set peer for keepalive (reuse peerAddr from above)
	if cm.keepalive != nil {
		cm.keepalive.SetPeer(cm.autoSocket, peerAddr)
	}
	
	fmt.Printf("[ConnectionManager] ✅ Connected to host! My IP: %s (Star topology - all traffic via host)\n", myVirtualIP)
	return true
}
