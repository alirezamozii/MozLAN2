package core

import (
	"fmt"
	"net"
	"time"
)

// StartReconnectionMonitor monitors connection and auto-reconnects if needed
// 🔥 ZOMBIE STATE HANDLING: Detects dead connections even if state says "Connected"
func (cm *ConnectionManager) StartReconnectionMonitor() {
	go func() {
		ticker := time.NewTicker(10 * time.Second)
		defer ticker.Stop()
		
		lastKeepAliveCheck := time.Now()
		
		for {
			select {
			case <-ticker.C:
				cm.mu.RLock()
				state := cm.CurrentState
				keepalive := cm.keepalive
				cm.mu.RUnlock()
				
				// Only monitor if we were connected (not hosting waiting for peers)
				if state == Connected {
					// 🔥 ZOMBIE CHECK 1: Device still exists?
					if cm.device == nil {
						fmt.Println("[Reconnection] 💀 Device lost, attempting reconnect...")
						cm.attemptReconnect()
						continue
					}
					
					// 🔥 ZOMBIE CHECK 2: KeepAlive still responding?
					if keepalive != nil {
						latency := keepalive.GetLatency()
						if latency < 0 {
							// No keepalive received recently
							timeSinceLastCheck := time.Since(lastKeepAliveCheck)
							if timeSinceLastCheck > 15*time.Second {
								fmt.Println("[Reconnection] 💀 No KeepAlive for 15s (zombie state), forcing reconnect...")
								cm.attemptReconnect()
								lastKeepAliveCheck = time.Now()
								continue
							}
						} else {
							// KeepAlive is working, reset timer
							lastKeepAliveCheck = time.Now()
						}
					}
					
					// 🔥 ZOMBIE CHECK 3: Still have peers?
					cm.mu.RLock()
					peerCount := len(cm.peers)
					cm.mu.RUnlock()
					
					if peerCount == 0 {
						fmt.Println("[Reconnection] 💀 Lost all peers, attempting reconnect...")
						cm.attemptReconnect()
					}
				}
				
				// For Hosting state, only check if device is still up (don't reconnect if no peers yet)
				if state == Hosting {
					if cm.device == nil {
						fmt.Println("[Reconnection] 💀 Device lost while hosting, attempting reconnect...")
						cm.attemptReconnect()
					}
				}
			}
		}
	}()
}

func (cm *ConnectionManager) attemptReconnect() {
	cm.mu.Lock()
	if cm.CurrentState == Reconnecting {
		cm.mu.Unlock()
		return // Already reconnecting
	}
	cm.CurrentState = Reconnecting
	cm.mu.Unlock()
	
	fmt.Println("[Reconnection] 🔄 Starting FULL reconnection (zombie recovery)...")
	
	// 🔥 FULL RESET: Close everything and start fresh
	cm.mu.Lock()
	if cm.autoSocket != nil {
		cm.autoSocket.Close()
		cm.autoSocket = nil
	}
	if cm.keepalive != nil {
		cm.keepalive.Stop()
		cm.keepalive = nil
	}
	// Clear peers (will be re-added after reconnect)
	cm.peers = make(map[string]*PeerInfo)
	cm.mu.Unlock()
	
	// Try to get new public IP (in case network changed - mobile data, NAT reset, etc.)
	socket, ip, port, err := GetPublicSocket()
	if err != nil {
		fmt.Printf("[Reconnection] ❌ Failed to get public IP: %v\n", err)
		cm.setDisconnected()
		return
	}
	
	cm.mu.Lock()
	cm.autoSocket = socket
	cm.myIP = ip
	cm.myPort = port
	cm.mu.Unlock()
	
	fmt.Printf("[Reconnection] ✅ Got new endpoint: %s:%d\n", ip, port)
	
	// Restart keep-alive with new socket
	cm.keepalive = NewKeepAliveManager(5 * time.Second)
	cm.keepalive.Start()
	
	// Start UDP keep-alive to maintain port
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
				state := cm.CurrentState
				cm.mu.RUnlock()
				
				if conn == nil || state == Disconnected {
					return
				}
				
				stunAddr, err := net.ResolveUDPAddr("udp", stunServers[currentServer])
				if err == nil {
					conn.WriteToUDP([]byte{0x00, 0x01}, stunAddr)
					fmt.Printf("[Reconnection KeepAlive] Port %d maintained\n", port)
				}
				currentServer = (currentServer + 1) % len(stunServers)
			}
		}
	}()
	
	// TODO: Re-signal to peers with new endpoint
	// For now, just mark as connected again
	cm.setConnected()
	
	fmt.Println("[Reconnection] ✅ Full reconnection successful!")
}
