package config

const (
	AppName = "MozLAN"
	Version = "1.0.0-Alpha"

	// Signaling Brokers (Primary & Fallback)
	MqttBrokerPrimary  = "tcp://broker.hivemq.com:1883"
	MqttBrokerNational = "tcp://test.mosquitto.org:1883" // Placeholder for National Broker

	// STUN Servers (Resilience)
	StunServerPrimary  = "stun.l.google.com:19302"
	StunServerFallback = "stun.stunprotocol.org:3478"

	// WireGuard Defaults
	DefaultWGPort = 51820
	TunnelName    = "mozlan0"
)
