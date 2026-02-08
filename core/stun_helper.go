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
		LogInfoMsg("STUN", fmt.Sprintf("Trying %s...", server), fmt.Sprintf("تلاش برای اتصال به %s...", server))
		
		// Resolve server address
		serverAddr, err := net.ResolveUDPAddr("udp4", server)
		if err != nil {
			LogWarningMsg("STUN", fmt.Sprintf("Resolve fail: %v", err), fmt.Sprintf("خطا در resolve: %v", err))
			continue
		}
		
		// Create a new UDP connection for each attempt
		conn, err := net.DialUDP("udp4", nil, serverAddr)
		if err != nil {
			LogWarningMsg("STUN", fmt.Sprintf("Dial fail: %v", err), fmt.Sprintf("خطا در اتصال: %v", err))
			continue
		}
		
		// Set deadline for this attempt
		conn.SetDeadline(time.Now().Add(5 * time.Second))

		// Create STUN client
		c, err := stun.NewClient(conn)
		if err != nil {
			LogWarningMsg("STUN", fmt.Sprintf("Client create fail: %v", err), fmt.Sprintf("خطا در ایجاد کلاینت: %v", err))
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
			LogInfoMsg("STUN", fmt.Sprintf("🔍 Received IP: %s (validating...)", publicIP), fmt.Sprintf("IP دریافت شد: %s (در حال اعتبارسنجی...)", publicIP))
			
			// Validate that we got a real public IP, not APIPA (169.254.x.x)
			if isAPIPAAddress(publicIP) {
				LogWarningMsg("STUN", fmt.Sprintf("❌ REJECTED: APIPA address %s, trying next server...", publicIP), fmt.Sprintf("❌ رد شد: آدرس APIPA %s", publicIP))
				conn.Close()
				continue
			}
			
			// Validate that it's not a private IP
			if isPrivateIP(publicIP) {
				LogWarningMsg("STUN", fmt.Sprintf("❌ REJECTED: Private IP %s, trying next server...", publicIP), fmt.Sprintf("❌ رد شد: IP خصوصی %s", publicIP))
				conn.Close()
				continue
			}
			
			LogInfoMsg("STUN", fmt.Sprintf("✅ ACCEPTED: Public Address: %s:%d", publicIP, publicPort), fmt.Sprintf("✅ تأیید شد: آدرس عمومی: %s:%d", publicIP, publicPort))
			
			// 🔥 GOLDEN SOCKET RULE: Convert DialUDP to ListenUDP on SAME port
			// This ensures we use the SAME port for both sending and receiving
			localPort := conn.LocalAddr().(*net.UDPAddr).Port
			LogInfoMsg("STUN", fmt.Sprintf("📌 Converting to listen socket on port %d...", localPort), fmt.Sprintf("📌 تبدیل به سوکت شنود روی پورت %d...", localPort))
			
			// Close the dial connection first
			conn.Close()
			
			// Create listening socket on the SAME port
			listenConn, err := net.ListenUDP("udp4", &net.UDPAddr{IP: net.IPv4zero, Port: localPort})
			if err != nil {
				LogWarningMsg("STUN", fmt.Sprintf("⚠️ Cannot reuse port %d: %v", localPort, err), fmt.Sprintf("⚠️ امکان استفاده مجدد از پورت %d نیست", localPort))
				LogInfoMsg("STUN", "🔄 Creating new socket (NAT mapping may break)...", "🔄 ایجاد سوکت جدید...")
				// If we can't reuse the port, create a new one
				listenConn, err = net.ListenUDP("udp4", &net.UDPAddr{IP: net.IPv4zero, Port: 0})
				if err != nil {
					LogErrorMsg("STUN", fmt.Sprintf("Failed to create listen socket: %v", err), fmt.Sprintf("خطا در ایجاد سوکت شنود: %v", err))
					return nil, "", 0, fmt.Errorf("failed to create listen socket: %w", err)
				}
				// Update publicPort to the new port
				publicPort = listenConn.LocalAddr().(*net.UDPAddr).Port
				LogWarningMsg("STUN", fmt.Sprintf("🔄 New port assigned: %d (WARNING: May not match NAT mapping!)", publicPort), fmt.Sprintf("🔄 پورت جدید: %d (ممکن است با NAT سازگار نباشد)", publicPort))
			} else {
				LogInfoMsg("STUN", fmt.Sprintf("✅ Socket reused on port %d (NAT mapping preserved)", localPort), fmt.Sprintf("✅ سوکت روی پورت %d استفاده مجدد شد", localPort))
			}
			
			LogInfoMsg("STUN", fmt.Sprintf("✅ FINAL RESULT: IP=%s, Port=%d", publicIP, publicPort), fmt.Sprintf("✅ نتیجه نهایی: IP=%s, Port=%d", publicIP, publicPort))
			return listenConn, publicIP, publicPort, nil
		} else {
			LogWarningMsg("STUN", fmt.Sprintf("Request fail: %v", err), fmt.Sprintf("خطا در درخواست: %v", err))
			conn.Close()
		}
	}

	// NO FALLBACK - We MUST have public IP for P2P to work
	LogErrorMsg("STUN", "❌ All STUN servers failed. Cannot get public IP.", "❌ همه سرورهای STUN ناموفق بودند. امکان دریافت IP عمومی نیست.")
	LogErrorMsg("STUN", "Please check your internet connection and firewall settings.", "لطفاً اتصال اینترنت و تنظیمات فایروال را بررسی کنید.")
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
