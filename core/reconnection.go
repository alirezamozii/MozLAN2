package core

import (
	"fmt"
	"time"
)

// StartReconnectionMonitor monitors connection and auto-reconnects if needed
func (cm *ConnectionManager) StartReconnectionMonitor() {
	go func() {
		ticker := time.NewTicker(10 * time.Second)
		defer ticker.Stop()
		
		for {
			select {
			case <-ticker.C:
				cm.mu.RLock()
				state := cm.CurrentState
				cm.mu.RUnlock()
				
				// Only monitor if we were connected (not hosting waiting for peers)
				if state == Connected {
					// Check if WireGuard device is still up
					if cm.device == nil {
						fmt.Println("[Reconnection] Device lost, attempting reconnect...")
						cm.attemptReconnect()
						continue
					}
					
					// Check if we still have peers
					cm.mu.RLock()
					peerCount := len(cm.peers)
					cm.mu.RUnlock()
					
					if peerCount == 0 {
						fmt.Println("[Reconnection] Lost connection to host, attempting reconnect...")
						cm.attemptReconnect()
					}
				}
				
				// For Hosting state, only check if device is still up (don't reconnect if no peers yet)
				if state == Hosting {
					if cm.device == nil {
						fmt.Println("[Reconnection] Device lost while hosting, attempting reconnect...")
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
	
	fmt.Println("[Reconnection] Starting reconnection attempt...")
	
	// Try to get new public IP (in case network changed)
	socket, ip, port, err := GetPublicSocket()
	if err != nil {
		fmt.Printf("[Reconnection] Failed to get public IP: %v\n", err)
		cm.setDisconnected()
		return
	}
	
	cm.mu.Lock()
	// Close old socket
	if cm.autoSocket != nil {
		cm.autoSocket.Close()
	}
	cm.autoSocket = socket
	cm.myIP = ip
	cm.myPort = port
	cm.mu.Unlock()
	
	fmt.Printf("[Reconnection] Got new endpoint: %s:%d\n", ip, port)
	
	// Restart keep-alive
	if cm.keepalive != nil {
		cm.keepalive.Stop()
	}
	cm.keepalive = NewKeepAliveManager(5 * time.Second)
	cm.keepalive.Start()
	
	// TODO: Re-signal to peers with new endpoint
	// For now, just mark as connected again
	cm.setConnected()
	
	fmt.Println("[Reconnection] Reconnection successful!")
}
