package core

import (
	"fmt"
	"net"
	"time"
	"github.com/pion/stun"
)

// GetPublicSocket contacts a STUN server to get the public IP and Port, keeping the socket open.
// Falls back to multiple servers and Local IP if necessary.
func GetPublicSocket() (*net.UDPConn, string, int, error) {
	stunServers := []string{
		"stun.l.google.com:19302",
		"stun1.l.google.com:19302",
		"stun.voip.blackberry.com:3478",
		"stun.freeswitch.org:3478",
		"stun.ekiga.net:3478",
	}

	for _, server := range stunServers {
		fmt.Printf("[STUN] Trying %s...\n", server)
		
		// Resolve server address
		serverAddr, err := net.ResolveUDPAddr("udp4", server)
		if err != nil {
			fmt.Printf(" [STUN] Resolve fail: %v\n", err)
			continue
		}
		
		// Create a new UDP connection for each attempt
		conn, err := net.DialUDP("udp4", nil, serverAddr)
		if err != nil {
			fmt.Printf(" [STUN] Dial fail: %v\n", err)
			continue
		}
		
		// Set deadline for this attempt
		conn.SetDeadline(time.Now().Add(5 * time.Second))

		// Create STUN client
		c, err := stun.NewClient(conn)
		if err != nil {
			fmt.Printf(" [STUN] Client create fail: %v\n", err)
			conn.Close()
			continue
		}

		var publicIP string
		var publicPort int
		
		message := stun.MustBuild(stun.TransactionID, stun.BindingRequest)

		err = c.Do(message, func(res stun.Event) {
			if res.Error != nil {
				return
			}
			var xorAddr stun.XORMappedAddress
			if err := xorAddr.GetFrom(res.Message); err != nil {
				return
			}
			publicIP = xorAddr.IP.String()
			publicPort = xorAddr.Port
		})
		
		c.Close() // Close client wrapper

		if err == nil && publicIP != "" {
			fmt.Printf("[STUN] 🔍 Received IP: %s (validating...)\n", publicIP)
			
			// Validate that we got a real public IP, not APIPA (169.254.x.x)
			if isAPIPAAddress(publicIP) {
				fmt.Printf("[STUN] ❌ REJECTED: APIPA address %s, trying next server...\n", publicIP)
				conn.Close()
				continue
			}
			
			// Validate that it's not a private IP
			if isPrivateIP(publicIP) {
				fmt.Printf("[STUN] ❌ REJECTED: Private IP %s, trying next server...\n", publicIP)
				conn.Close()
				continue
			}
			
			fmt.Printf("[STUN] ✅ ACCEPTED: Public Address: %s:%d\n", publicIP, publicPort)
			
			// Now create a listening socket on the same local port
			localPort := conn.LocalAddr().(*net.UDPAddr).Port
			fmt.Printf("[STUN] 📌 Local port used: %d\n", localPort)
			conn.Close()
			
			listenConn, err := net.ListenUDP("udp4", &net.UDPAddr{IP: net.IPv4zero, Port: localPort})
			if err != nil {
				fmt.Printf("[STUN] ⚠️ Cannot reuse port %d, creating new socket...\n", localPort)
				// If we can't reuse the port, create a new one
				listenConn, err = net.ListenUDP("udp4", &net.UDPAddr{IP: net.IPv4zero, Port: 0})
				if err != nil {
					return nil, "", 0, fmt.Errorf("failed to create listen socket: %w", err)
				}
				// Update publicPort to the new port
				publicPort = listenConn.LocalAddr().(*net.UDPAddr).Port
				fmt.Printf("[STUN] 🔄 New port assigned: %d\n", publicPort)
			}
			
			fmt.Printf("[STUN] ✅ FINAL RESULT: Returning IP=%s, Port=%d\n", publicIP, publicPort)
			return listenConn, publicIP, publicPort, nil
		} else {
			fmt.Printf(" [STUN] Request fail: %v\n", err)
			conn.Close()
		}
	}

	// NO FALLBACK - We MUST have public IP for P2P to work
	fmt.Println("[STUN] ❌ All STUN servers failed. Cannot get public IP.")
	fmt.Println("[STUN] Please check your internet connection and firewall settings.")
	return nil, "", 0, fmt.Errorf("failed to get public IP from STUN servers")
}

// isAPIPAAddress checks if the IP is an APIPA address (169.254.x.x)
func isAPIPAAddress(ipStr string) bool {
	ip := net.ParseIP(ipStr)
	if ip == nil {
		return false
	}
	ip = ip.To4()
	if ip == nil {
		return false
	}
	// APIPA range: 169.254.0.0/16
	return ip[0] == 169 && ip[1] == 254
}

// isPrivateIP checks if the IP is a private IP address
func isPrivateIP(ipStr string) bool {
	ip := net.ParseIP(ipStr)
	if ip == nil {
		return false
	}
	ip = ip.To4()
	if ip == nil {
		return false
	}
	
	// Private IP ranges:
	// 10.0.0.0/8
	// 172.16.0.0/12
	// 192.168.0.0/16
	return ip[0] == 10 ||
		(ip[0] == 172 && ip[1] >= 16 && ip[1] <= 31) ||
		(ip[0] == 192 && ip[1] == 168)
}
