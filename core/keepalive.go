package core

import (
	"fmt"
	"net"
	"sync"
	"sync/atomic"
	"time"
)

// KeepAliveManager handles checking connection health and roaming
type KeepAliveManager struct {
	interval       time.Duration
	stopChan       chan struct{}
	running        bool
	mu             sync.Mutex
	
	// Connection Health
	peerAddr       *net.UDPAddr
	conn           *net.UDPConn
	lastPong       atomic.Int64
	missedPings    atomic.Int32
	maxMissedPings int32
	
	// Roaming Detection
	lastPublicIP   string
	onRoaming      func(newIP string, newPort int)
	
	// Stats
	latencyMs      atomic.Int64
	
	// UPnP refresh callback
	upnpRefresh    func()
}

func NewKeepAliveManager(interval time.Duration) *KeepAliveManager {
	return &KeepAliveManager{
		interval:       interval,
		stopChan:       make(chan struct{}),
		maxMissedPings: 5,
	}
}

// SetPeer configures the target peer for heartbeats
func (k *KeepAliveManager) SetPeer(conn *net.UDPConn, peerAddr *net.UDPAddr) {
	k.mu.Lock()
	defer k.mu.Unlock()
	k.conn = conn
	k.peerAddr = peerAddr
}

// SetRoamingCallback sets a function to call when public IP changes
func (k *KeepAliveManager) SetRoamingCallback(callback func(newIP string, newPort int)) {
	k.mu.Lock()
	defer k.mu.Unlock()
	k.onRoaming = callback
}

// GetLatency returns the current latency in milliseconds
func (k *KeepAliveManager) GetLatency() int64 {
	return k.latencyMs.Load()
}

// IsHealthy returns true if connection is considered alive
func (k *KeepAliveManager) IsHealthy() bool {
	return k.missedPings.Load() < k.maxMissedPings
}

func (k *KeepAliveManager) Start() {
	k.mu.Lock()
	if k.running {
		k.mu.Unlock()
		return
	}
	k.running = true
	k.stopChan = make(chan struct{})
	k.mu.Unlock()
	
	ticker := time.NewTicker(k.interval)
	roamingTicker := time.NewTicker(30 * time.Second) // Check roaming every 30s
	upnpTicker := time.NewTicker(15 * time.Minute)    // Refresh UPnP every 15 minutes

	go func() {
		fmt.Println("[KeepAlive] Service started")
		for {
			select {
			case <-ticker.C:
				k.sendHeartbeat()
			case <-roamingTicker.C:
				k.checkRoaming()
			case <-upnpTicker.C:
				// Silently refresh UPnP mapping
				if k.upnpRefresh != nil {
					k.upnpRefresh()
				}
			case <-k.stopChan:
				ticker.Stop()
				roamingTicker.Stop()
				upnpTicker.Stop()
				k.mu.Lock()
				k.running = false
				k.mu.Unlock()
				fmt.Println("[KeepAlive] Service stopped")
				return
			}
		}
	}()
	
	// Start listener for pong responses
	go k.listenForPong()
}

func (k *KeepAliveManager) Stop() {
	k.mu.Lock()
	defer k.mu.Unlock()
	if k.running {
		close(k.stopChan)
	}
}

func (k *KeepAliveManager) sendHeartbeat() {
	k.mu.Lock()
	conn := k.conn
	peerAddr := k.peerAddr
	k.mu.Unlock()
	
	if conn == nil || peerAddr == nil {
		return
	}
	
	// PING packet: [0x01, timestamp (8 bytes)]
	now := time.Now().UnixMilli()
	packet := make([]byte, 9)
	packet[0] = 0x01 // PING type
	for i := 0; i < 8; i++ {
		packet[i+1] = byte(now >> (56 - 8*i))
	}
	
	_, err := conn.WriteToUDP(packet, peerAddr)
	if err != nil {
		k.missedPings.Add(1)
		if k.missedPings.Load() >= k.maxMissedPings {
			fmt.Println("[KeepAlive] ⚠️ Connection may be dead - too many missed pings")
		}
	} else {
		fmt.Println("[KeepAlive] 💓 Heartbeat sent")
	}
}

func (k *KeepAliveManager) listenForPong() {
	buf := make([]byte, 64)
	for {
		select {
		case <-k.stopChan:
			return
		default:
			k.mu.Lock()
			conn := k.conn
			k.mu.Unlock()
			
			if conn == nil {
				time.Sleep(100 * time.Millisecond)
				continue
			}
			
			conn.SetReadDeadline(time.Now().Add(time.Second))
			n, _, err := conn.ReadFromUDP(buf)
			if err != nil {
				continue
			}
			
			if n >= 9 && buf[0] == 0x02 { // PONG response
				// Extract timestamp
				var sentTime int64
				for i := 0; i < 8; i++ {
					sentTime = (sentTime << 8) | int64(buf[i+1])
				}
				latency := time.Now().UnixMilli() - sentTime
				k.latencyMs.Store(latency)
				k.missedPings.Store(0)
				k.lastPong.Store(time.Now().UnixMilli())
			}
		}
	}
}

func (k *KeepAliveManager) checkRoaming() {
	// 🔥 DISABLED: Roaming check causes port changes!
	// Each GetPublicSocket() creates a NEW socket with a NEW port
	// This breaks NAT mapping and causes "Roaming detected" false positives
	// 
	// Solution: Only check if connection is actually dead (via missed pings)
	// Don't proactively check for IP changes - it causes more problems than it solves
	
	fmt.Println("[KeepAlive] Roaming check skipped (prevents port changes)")
	return
	
	/* ORIGINAL CODE - DISABLED
	// Use STUN to detect if our public IP changed
	conn, ip, port, err := GetPublicSocket()
	if err != nil {
		fmt.Printf("[KeepAlive] Roaming check failed: %v\n", err)
		return
	}
	conn.Close() // We only needed the IP
	
	newAddr := fmt.Sprintf("%s:%d", ip, port)
	
	k.mu.Lock()
	oldIP := k.lastPublicIP
	callback := k.onRoaming
	k.mu.Unlock()
	
	if oldIP != "" && oldIP != newAddr {
		fmt.Printf("[KeepAlive] 🔄 Roaming detected! %s -> %s\n", oldIP, newAddr)
		if callback != nil {
			callback(ip, port)
		}
	}
	
	k.mu.Lock()
	k.lastPublicIP = newAddr
	k.mu.Unlock()
	*/
}

// SetUPnPRefresh sets a callback to refresh UPnP port mappings
func (k *KeepAliveManager) SetUPnPRefresh(callback func()) {
	k.mu.Lock()
	defer k.mu.Unlock()
	k.upnpRefresh = callback
}
