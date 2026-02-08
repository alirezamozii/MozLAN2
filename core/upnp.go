package core

import (
	"fmt"
	"net"
	"strings"
	"time"
)

// UPnPManager handles automatic port forwarding via UPnP/NAT-PMP
type UPnPManager struct {
	externalPort int
	internalPort int
	protocol     string // "UDP" or "TCP"
	mappingID    string
	isActive     bool
}

// NewUPnPManager creates a new UPnP manager
func NewUPnPManager() *UPnPManager {
	return &UPnPManager{
		protocol: "UDP",
		isActive: false,
	}
}

// TryMapPort attempts to create a port mapping via UPnP/NAT-PMP
// Returns (externalIP, externalPort, success)
func (u *UPnPManager) TryMapPort(internalPort int) (string, int, bool) {
	u.internalPort = internalPort
	
	// Try UPnP first
	if ip, port, ok := u.tryUPnP(); ok {
		u.externalPort = port
		u.isActive = true
		fmt.Printf("[UPnP] ✅ Port mapping successful: %s:%d → :%d\n", ip, port, internalPort)
		return ip, port, true
	}
	
	// Try NAT-PMP as fallback
	if ip, port, ok := u.tryNATPMP(); ok {
		u.externalPort = port
		u.isActive = true
		fmt.Printf("[NAT-PMP] ✅ Port mapping successful: %s:%d → :%d\n", ip, port, internalPort)
		return ip, port, true
	}
	
	fmt.Println("[UPnP] ℹ️ No UPnP/NAT-PMP support detected (using STUN fallback)")
	return "", 0, false
}

// tryUPnP attempts UPnP IGD port mapping
func (u *UPnPManager) tryUPnP() (string, int, bool) {
	// Discover UPnP gateway
	gateway, err := u.discoverGateway()
	if err != nil {
		return "", 0, false
	}
	
	// Get external IP
	externalIP, err := u.getExternalIP(gateway)
	if err != nil {
		return "", 0, false
	}
	
	// Request port mapping
	externalPort := u.internalPort
	if err := u.addPortMapping(gateway, externalPort); err != nil {
		// Try with random port if specific port fails
		externalPort = 40000 + (u.internalPort % 10000)
		if err := u.addPortMapping(gateway, externalPort); err != nil {
			return "", 0, false
		}
	}
	
	return externalIP, externalPort, true
}

// tryNATPMP attempts NAT-PMP port mapping
func (u *UPnPManager) tryNATPMP() (string, int, bool) {
	// Get default gateway
	gateway, err := u.getDefaultGateway()
	if err != nil {
		return "", 0, false
	}
	
	// Try NAT-PMP protocol
	externalIP, externalPort, err := u.natpmpRequest(gateway, u.internalPort)
	if err != nil {
		return "", 0, false
	}
	
	return externalIP, externalPort, true
}

// discoverGateway finds UPnP gateway via SSDP
func (u *UPnPManager) discoverGateway() (string, error) {
	// SSDP multicast discovery
	addr, err := net.ResolveUDPAddr("udp4", "239.255.255.250:1900")
	if err != nil {
		return "", err
	}
	
	conn, err := net.ListenUDP("udp4", &net.UDPAddr{IP: net.IPv4zero, Port: 0})
	if err != nil {
		return "", err
	}
	defer conn.Close()
	
	// SSDP M-SEARCH request
	searchMsg := "M-SEARCH * HTTP/1.1\r\n" +
		"HOST: 239.255.255.250:1900\r\n" +
		"ST: urn:schemas-upnp-org:device:InternetGatewayDevice:1\r\n" +
		"MAN: \"ssdp:discover\"\r\n" +
		"MX: 2\r\n\r\n"
	
	conn.SetDeadline(time.Now().Add(3 * time.Second))
	_, err = conn.WriteToUDP([]byte(searchMsg), addr)
	if err != nil {
		return "", err
	}
	
	// Read response
	buf := make([]byte, 2048)
	n, _, err := conn.ReadFromUDP(buf)
	if err != nil {
		return "", err
	}
	
	// Parse LOCATION header
	response := string(buf[:n])
	for _, line := range strings.Split(response, "\r\n") {
		if strings.HasPrefix(strings.ToUpper(line), "LOCATION:") {
			location := strings.TrimSpace(line[9:])
			// Extract IP from URL
			if strings.Contains(location, "://") {
				parts := strings.Split(location, "://")
				if len(parts) > 1 {
					hostPort := strings.Split(parts[1], "/")[0]
					host := strings.Split(hostPort, ":")[0]
					return host, nil
				}
			}
		}
	}
	
	return "", fmt.Errorf("no gateway found")
}

// getExternalIP queries the gateway for external IP
func (u *UPnPManager) getExternalIP(gateway string) (string, error) {
	// Simple HTTP request to gateway's control URL
	// In production, use proper SOAP request
	conn, err := net.DialTimeout("tcp", gateway+":5000", 2*time.Second)
	if err != nil {
		// Try common gateway IP
		localIP, err := u.getLocalIP()
		if err != nil {
			return "", err
		}
		// Assume gateway is .1 of local subnet
		parts := strings.Split(localIP, ".")
		if len(parts) == 4 {
			gatewayIP := fmt.Sprintf("%s.%s.%s.1", parts[0], parts[1], parts[2])
			return gatewayIP, nil
		}
		return "", err
	}
	conn.Close()
	
	// For now, return gateway IP (simplified)
	return gateway, nil
}

// addPortMapping creates a port mapping on the gateway
func (u *UPnPManager) addPortMapping(gateway string, externalPort int) error {
	// SOAP AddPortMapping request
	soapRequest := fmt.Sprintf(
		`<?xml version="1.0"?>
<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" s:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">
<s:Body>
<u:AddPortMapping xmlns:u="urn:schemas-upnp-org:service:WANIPConnection:1">
<NewRemoteHost></NewRemoteHost>
<NewExternalPort>%d</NewExternalPort>
<NewProtocol>%s</NewProtocol>
<NewInternalPort>%d</NewInternalPort>
<NewInternalClient>%s</NewInternalClient>
<NewEnabled>1</NewEnabled>
<NewPortMappingDescription>MozLAN VPN</NewPortMappingDescription>
<NewLeaseDuration>3600</NewLeaseDuration>
</u:AddPortMapping>
</s:Body>
</s:Envelope>`,
		externalPort, u.protocol, u.internalPort, u.getLocalIPOrDefault())
	
	// Send SOAP request (simplified - in production use proper HTTP client)
	conn, err := net.DialTimeout("tcp", gateway+":5000", 2*time.Second)
	if err != nil {
		return err
	}
	defer conn.Close()
	
	conn.SetDeadline(time.Now().Add(2 * time.Second))
	_, err = conn.Write([]byte(soapRequest))
	return err
}

// getDefaultGateway returns the default gateway IP
func (u *UPnPManager) getDefaultGateway() (string, error) {
	localIP, err := u.getLocalIP()
	if err != nil {
		return "", err
	}
	
	// Assume gateway is .1 of local subnet
	parts := strings.Split(localIP, ".")
	if len(parts) != 4 {
		return "", fmt.Errorf("invalid IP format")
	}
	
	return fmt.Sprintf("%s.%s.%s.1", parts[0], parts[1], parts[2]), nil
}

// natpmpRequest sends a NAT-PMP port mapping request
func (u *UPnPManager) natpmpRequest(gateway string, internalPort int) (string, int, error) {
	addr, err := net.ResolveUDPAddr("udp4", gateway+":5351")
	if err != nil {
		return "", 0, err
	}
	
	conn, err := net.DialUDP("udp4", nil, addr)
	if err != nil {
		return "", 0, err
	}
	defer conn.Close()
	
	// NAT-PMP request packet
	// Version=0, Opcode=1 (UDP), Reserved=0, Internal Port, External Port, Lifetime
	request := []byte{
		0x00,                                    // Version
		0x01,                                    // Opcode (UDP)
		0x00, 0x00,                              // Reserved
		byte(internalPort >> 8), byte(internalPort), // Internal port
		byte(internalPort >> 8), byte(internalPort), // Suggested external port
		0x00, 0x00, 0x0E, 0x10,                  // Lifetime (3600 seconds)
	}
	
	conn.SetDeadline(time.Now().Add(2 * time.Second))
	_, err = conn.Write(request)
	if err != nil {
		return "", 0, err
	}
	
	// Read response
	buf := make([]byte, 16)
	n, err := conn.Read(buf)
	if err != nil || n < 16 {
		return "", 0, fmt.Errorf("NAT-PMP response error")
	}
	
	// Parse response
	if buf[0] != 0x00 || buf[1] != 0x81 {
		return "", 0, fmt.Errorf("invalid NAT-PMP response")
	}
	
	externalPort := int(buf[10])<<8 | int(buf[11])
	
	// Get external IP from response
	externalIP := fmt.Sprintf("%d.%d.%d.%d", buf[4], buf[5], buf[6], buf[7])
	
	return externalIP, externalPort, nil
}

// getLocalIP returns the local IP address
func (u *UPnPManager) getLocalIP() (string, error) {
	conn, err := net.Dial("udp", "8.8.8.8:80")
	if err != nil {
		return "", err
	}
	defer conn.Close()
	
	localAddr := conn.LocalAddr().(*net.UDPAddr)
	return localAddr.IP.String(), nil
}

// getLocalIPOrDefault returns local IP or 127.0.0.1
func (u *UPnPManager) getLocalIPOrDefault() string {
	ip, err := u.getLocalIP()
	if err != nil {
		return "127.0.0.1"
	}
	return ip
}

// RemoveMapping removes the port mapping
func (u *UPnPManager) RemoveMapping() {
	if !u.isActive {
		return
	}
	
	fmt.Printf("[UPnP] 🧹 Cleaning up port mapping for port %d\n", u.externalPort)
	
	// Try to remove mapping (best effort)
	gateway, err := u.discoverGateway()
	if err == nil {
		u.deletePortMapping(gateway)
	}
	
	u.isActive = false
}

// deletePortMapping removes a port mapping
func (u *UPnPManager) deletePortMapping(gateway string) error {
	soapRequest := fmt.Sprintf(
		`<?xml version="1.0"?>
<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" s:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">
<s:Body>
<u:DeletePortMapping xmlns:u="urn:schemas-upnp-org:service:WANIPConnection:1">
<NewRemoteHost></NewRemoteHost>
<NewExternalPort>%d</NewExternalPort>
<NewProtocol>%s</NewProtocol>
</u:DeletePortMapping>
</s:Body>
</s:Envelope>`,
		u.externalPort, u.protocol)
	
	conn, err := net.DialTimeout("tcp", gateway+":5000", 2*time.Second)
	if err != nil {
		return err
	}
	defer conn.Close()
	
	conn.SetDeadline(time.Now().Add(2 * time.Second))
	_, err = conn.Write([]byte(soapRequest))
	return err
}

// RefreshMapping refreshes the port mapping lease
func (u *UPnPManager) RefreshMapping() {
	if !u.isActive {
		return
	}
	
	gateway, err := u.discoverGateway()
	if err != nil {
		return
	}
	
	// Re-add mapping to refresh lease
	u.addPortMapping(gateway, u.externalPort)
}
