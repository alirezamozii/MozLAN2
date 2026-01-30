package models

type AppState int

const (
	StateDisconnected AppState = iota
	StateInitializing
	StateSignaling
	StateHandshaking
	StateSecured
	StateManualFallback // Universal Fallback Mode
)

// PeerInfo represents a connected or connecting user
type PeerInfo struct {
	MozID     string `json:"moz_id"`
	PublicIP  string `json:"public_ip"`
	Port      int    `json:"port"`
	WGPubKey  string `json:"wg_pub_key"`
	TunnelIP  string `json:"tunnel_ip"` // Virtual IP (e.g., 10.0.0.2)
}

// Room represents the active session
type Room struct {
	Code      string
	IsHost    bool
	HostInfo  PeerInfo
	Peers     []PeerInfo
}
