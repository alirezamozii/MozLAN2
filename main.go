package main

/*
#include <stdlib.h>
*/
import "C"

import (
	"fmt"
	"mozlan/core"
	"unsafe"
)

var manager *core.ConnectionManager

//export InitInfo
func InitInfo() {
	// Ensure Admin Privileges on Windows
	core.RequestElevation()
	
	fmt.Println("Initializing MozLAN Core...")
	manager = core.NewConnectionManager()
	if err := manager.Initialize(); err != nil {
		fmt.Printf("Initialization failed: %v\n", err)
	}
}

//export StartHost
func StartHost(roomCode *C.char) {
	code := C.GoString(roomCode)
	if manager != nil {
		manager.HostRoom(code)
	}
}

//export StartJoin
func StartJoin(roomCode *C.char) {
	code := C.GoString(roomCode)
	if manager != nil {
		manager.JoinRoom(code)
	}
}

//export StartAndroidVPN
func StartAndroidVPN(fd int) int {
	if manager != nil {
		if err := manager.StartAndroidVPN(fd); err != nil {
			fmt.Printf("StartAndroidVPN failed: %v\n", err)
			return 0
		}
		return 1
	}
	return 0
}

//export StartManualMode
func StartManualMode() *C.char {
	if manager != nil {
		addr, err := manager.StartManualMode()
		if err != nil {
			fmt.Printf("Manual Start Failed: %v\n", err)
			return C.CString("ERROR")
		}
		return C.CString(addr)
	}
	return C.CString("ERROR")
}

//export FinalizeManual
func FinalizeManual(ip *C.char, port int) {
	ipStr := C.GoString(ip)
	if manager != nil {
		manager.FinalizeManualConnection(ipStr, port)
	}
}

//export StopConnection
func StopConnection() {
	if manager != nil {
		manager.Stop()
	}
}

//export GetConnectionState
func GetConnectionState() int {
	if manager == nil {
		return int(core.Disconnected)
	}
	return int(manager.GetState())
}

//export GetTrafficStats
// Returns array of 2 int64: [Rx, Tx]
func GetTrafficStats(rx *C.longlong, tx *C.longlong) {
	if manager != nil {
		r, t := manager.GetStats()
		*rx = C.longlong(r)
		*tx = C.longlong(t)
	} else {
		*rx = 0
		*tx = 0
	}
}

//export FreeCString
// FreeCString frees a C string that was allocated by Go
// Call this from Flutter after you're done with a C string
func FreeCString(s *C.char) {
	C.free(unsafe.Pointer(s))
}

//export GetLatency
// GetLatency returns the current latency/ping in milliseconds
func GetLatency() C.longlong {
	if manager != nil {
		return C.longlong(manager.GetLatency())
	}
	return -1
}

//export GetSelfEndpoint
// GetSelfEndpoint returns the current public endpoint "IP:Port"
func GetSelfEndpoint() *C.char {
	if manager != nil {
		ep := manager.GetSelfEndpoint()
		if ep != "" {
			return C.CString(ep)
		}
	}
	return C.CString("")
}

//export GetVirtualIP
// GetVirtualIP returns the current virtual IP
func GetVirtualIP() *C.char {
	if manager != nil {
		ip := manager.GetVirtualIP()
		if ip != "" {
			return C.CString(ip)
		}
	}
	return C.CString("")
}

//export GetPeerCount
// GetPeerCount returns the number of connected peers
func GetPeerCount() int {
	if manager != nil {
		return manager.GetPeerCount()
	}
	return 0
}

//export ScanPeerPorts
// ScanPeerPorts اسکن کامل تمام پورت‌های معروف
// Returns: تعداد پورت‌های باز
func ScanPeerPorts(ip *C.char) int {
	ipStr := C.GoString(ip)
	if manager != nil {
		openPorts := manager.ScanPeerPorts(ipStr)
		return len(openPorts)
	}
	return 0
}

//export QuickScanPorts
// QuickScanPorts اسکن سریع پورت‌های پرکاربرد
// Returns: تعداد پورت‌های باز
func QuickScanPorts(ip *C.char) int {
	ipStr := C.GoString(ip)
	if manager != nil {
		openPorts := manager.QuickScanPeerPorts(ipStr)
		return len(openPorts)
	}
	return 0
}

//export GetOpenPorts
// GetOpenPorts برمی‌گردونه لیست پورت‌های باز (به صورت string با کاما جدا شده)
// مثال: "80,443,8080"
func GetOpenPorts(ip *C.char) *C.char {
	ipStr := C.GoString(ip)
	if manager != nil {
		openPorts := manager.ScanPeerPorts(ipStr)
		if len(openPorts) == 0 {
			return C.CString("")
		}
		
		// Convert to comma-separated string
		result := fmt.Sprintf("%d", openPorts[0])
		for i := 1; i < len(openPorts); i++ {
			result += fmt.Sprintf(",%d", openPorts[i])
		}
		return C.CString(result)
	}
	return C.CString("")
}

//export GetCoreLogs
// GetCoreLogs returns all logs from the Go core as a string
func GetCoreLogs() *C.char {
	logs := core.GetLogger().GetLogs()
	return C.CString(logs)
}

//export GetLatestCoreLogs
// GetLatestCoreLogs returns the last N logs
func GetLatestCoreLogs(count int) *C.char {
	logs := core.GetLogger().GetLatestLogs(count)
	return C.CString(logs)
}

//export GetCoreLogCount
// GetCoreLogCount returns the number of logs
func GetCoreLogCount() int {
	return core.GetLogger().GetLogCount()
}

//export ClearCoreLogs
// ClearCoreLogs clears all logs
func ClearCoreLogs() {
	core.GetLogger().Clear()
}

func main() {}
