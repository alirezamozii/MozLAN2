package core

import (
	"fmt"
	"net"
	"sync"
	"time"
)

// CommonPorts لیست پورت‌های معروف برای اسکن
var CommonPorts = []int{
	53,    // DNS
	68,    // DHCP Client
	69,    // TFTP
	111,   // RPC
	123,   // NTP
	137,   // NetBIOS
	161,   // SNMP
	389,   // LDAP
	636,   // LDAPS
	1194,  // OpenVPN
	1900,  // UPnP
	2049,  // NFS
	5353,  // mDNS/Zeroconf
	11211, // Memcache
	// پورت‌های اضافی که ممکنه باز باشن
	80,    // HTTP
	443,   // HTTPS
	3389,  // RDP
	5900,  // VNC
	8080,  // HTTP Alt
	9000,  // Various services
}

type PortScanResult struct {
	Port   int
	Status string // "open", "closed", "filtered"
}

type PortScanner struct {
	targetIP string
	timeout  time.Duration
	results  []PortScanResult
	mu       sync.Mutex
}

func NewPortScanner(targetIP string) *PortScanner {
	return &PortScanner{
		targetIP: targetIP,
		timeout:  2 * time.Second, // 2 ثانیه timeout برای هر پورت
		results:  make([]PortScanResult, 0),
	}
}

// ScanPort یک پورت رو چک می‌کنه (TCP + UDP)
// 🔥 برای WireGuard که UDP است، هر دو پروتکل چک می‌شود
func (ps *PortScanner) ScanPort(port int) PortScanResult {
	address := fmt.Sprintf("%s:%d", ps.targetIP, port)
	
	// Try TCP connection first (faster and more reliable)
	conn, err := net.DialTimeout("tcp", address, ps.timeout)
	if err == nil {
		conn.Close()
		return PortScanResult{Port: port, Status: "open"}
	}
	
	// If TCP failed, try UDP (for WireGuard compatibility)
	// UDP scan is less reliable but necessary for UDP-only services
	udpAddr, err := net.ResolveUDPAddr("udp", address)
	if err != nil {
		return PortScanResult{Port: port, Status: "closed"}
	}
	
	udpConn, err := net.DialUDP("udp", nil, udpAddr)
	if err != nil {
		return PortScanResult{Port: port, Status: "closed"}
	}
	defer udpConn.Close()
	
	// Send a test packet
	udpConn.SetDeadline(time.Now().Add(ps.timeout))
	_, err = udpConn.Write([]byte{0x00, 0x01})
	if err != nil {
		return PortScanResult{Port: port, Status: "closed"}
	}
	
	// Try to read response (UDP may not respond, so timeout is expected)
	buffer := make([]byte, 1024)
	_, err = udpConn.Read(buffer)
	if err != nil {
		// UDP timeout is normal - port might still be open
		if netErr, ok := err.(net.Error); ok && netErr.Timeout() {
			// Timeout means port is likely open but not responding (common for UDP)
			return PortScanResult{Port: port, Status: "open"}
		}
		return PortScanResult{Port: port, Status: "filtered"}
	}
	
	// Got a response - definitely open
	return PortScanResult{Port: port, Status: "open"}
}

// ScanAllPorts تمام پورت‌های معروف رو به صورت موازی اسکن می‌کنه
func (ps *PortScanner) ScanAllPorts() []PortScanResult {
	var wg sync.WaitGroup
	resultChan := make(chan PortScanResult, len(CommonPorts))
	
	fmt.Printf("[PortScanner] 🔍 شروع اسکن %d پورت روی %s...\n", len(CommonPorts), ps.targetIP)
	
	// اسکن موازی برای سرعت بیشتر
	for _, port := range CommonPorts {
		wg.Add(1)
		go func(p int) {
			defer wg.Done()
			result := ps.ScanPort(p)
			resultChan <- result
			
			if result.Status == "open" {
				fmt.Printf("[PortScanner] ✅ پورت %d باز است!\n", p)
			}
		}(port)
	}
	
	// Wait for all scans to complete
	go func() {
		wg.Wait()
		close(resultChan)
	}()
	
	// Collect results
	results := make([]PortScanResult, 0)
	for result := range resultChan {
		results = append(results, result)
	}
	
	ps.mu.Lock()
	ps.results = results
	ps.mu.Unlock()
	
	return results
}

// GetOpenPorts فقط پورت‌های باز رو برمی‌گردونه
func (ps *PortScanner) GetOpenPorts() []int {
	ps.mu.Lock()
	defer ps.mu.Unlock()
	
	openPorts := make([]int, 0)
	for _, result := range ps.results {
		if result.Status == "open" {
			openPorts = append(openPorts, result.Port)
		}
	}
	return openPorts
}

// GetFirstOpenPort اولین پورت باز رو برمی‌گردونه
func (ps *PortScanner) GetFirstOpenPort() (int, error) {
	openPorts := ps.GetOpenPorts()
	if len(openPorts) == 0 {
		return 0, fmt.Errorf("هیچ پورت بازی پیدا نشد")
	}
	return openPorts[0], nil
}

// QuickScan فقط چند پورت پرکاربرد رو سریع چک می‌کنه
func (ps *PortScanner) QuickScan() []PortScanResult {
	quickPorts := []int{80, 443, 8080, 3389, 5900, 1194}
	
	var wg sync.WaitGroup
	resultChan := make(chan PortScanResult, len(quickPorts))
	
	fmt.Printf("[PortScanner] ⚡ اسکن سریع %d پورت...\n", len(quickPorts))
	
	for _, port := range quickPorts {
		wg.Add(1)
		go func(p int) {
			defer wg.Done()
			result := ps.ScanPort(p)
			resultChan <- result
			
			if result.Status == "open" {
				fmt.Printf("[PortScanner] ✅ پورت %d باز است!\n", p)
			}
		}(port)
	}
	
	go func() {
		wg.Wait()
		close(resultChan)
	}()
	
	results := make([]PortScanResult, 0)
	for result := range resultChan {
		results = append(results, result)
	}
	
	return results
}
