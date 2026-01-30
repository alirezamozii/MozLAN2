package core

import (
	"os"
	"sync/atomic"
	"golang.zx2c4.com/wireguard/tun"
)

// MonitoredTUN wraps a tun.Device to count bytes
type MonitoredTUN struct {
	tun.Device
	RxBytes uint64
	TxBytes uint64
}

func NewMonitoredTUN(dev tun.Device) *MonitoredTUN {
	return &MonitoredTUN{
		Device: dev,
	}
}

// Read wraps standard Read to count Rx bytes
func (m *MonitoredTUN) Read(buffs [][]byte, sizes []int, offset int) (int, error) {
	n, err := m.Device.Read(buffs, sizes, offset)
	if n > 0 {
		var total int
		for i := 0; i < n; i++ {
			total += sizes[i]
		}
		atomic.AddUint64(&m.RxBytes, uint64(total))
	}
	return n, err
}

// Write wraps standard Write to count Tx bytes
func (m *MonitoredTUN) Write(buffs [][]byte, offset int) (int, error) {
	n, err := m.Device.Write(buffs, offset)
	if n > 0 {
		var total int
		for i := 0; i < n; i++ {
			total += len(buffs[i]) - offset
		}
		atomic.AddUint64(&m.TxBytes, uint64(total))
	}
	return n, err
}

// File returns the file descriptor
func (m *MonitoredTUN) File() *os.File {
	return m.Device.File()
}
