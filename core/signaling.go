package core

import (
	"crypto/tls"
	"fmt"
	"time"
	mqtt "github.com/eclipse/paho.mqtt.golang"
	"strings"
)

type SignalingClient struct {
	client      mqtt.Client
	topicPrefix string
	ClientID    string
}

func NewSignalingClient(brokerURL, clientID string) *SignalingClient {
	opts := mqtt.NewClientOptions()
	opts.AddBroker(brokerURL)
	opts.SetClientID(clientID)
	opts.SetCleanSession(true)
	opts.SetKeepAlive(10 * time.Second)
	
	// Only use TLS for secure connections (ssl://)
	if strings.HasPrefix(brokerURL, "ssl://") || strings.HasPrefix(brokerURL, "tls://") {
		opts.SetTLSConfig(&tls.Config{MinVersion: tls.VersionTLS12})
	}

	opts.OnConnect = func(c mqtt.Client) {
		fmt.Printf("[Signaling] Connected to %s as %s\n", brokerURL, clientID)
	}
	opts.OnConnectionLost = func(c mqtt.Client, err error) {
		fmt.Printf("[Signaling] Connection lost: %v\n", err)
	}

	client := mqtt.NewClient(opts)
	return &SignalingClient{
		client:      client,
		topicPrefix: "mozlan/rooms",
		ClientID:    clientID,
	}
}

func (s *SignalingClient) Connect() error {
	if token := s.client.Connect(); token.Wait() && token.Error() != nil {
		return token.Error()
	}
	return nil
}

// HostRoom subscribes to a specific room code
func (s *SignalingClient) HostRoom(roomCode string, handler func(msg string)) error {
	topic := fmt.Sprintf("%s/%s", s.topicPrefix, roomCode)
	if token := s.client.Subscribe(topic, 1, func(client mqtt.Client, msg mqtt.Message) {
		payload := string(msg.Payload())
		decrypted, err := Decrypt(payload)
		if err != nil {
			fmt.Printf("[Signaling] Decrypt failed: %v\n", err)
			return
		}
		// Ignore own messages (simple check, robust system would use structured data)
		// Format: SENDER_ID|CONTENT
		parts := strings.SplitN(decrypted, "|", 2)
		if len(parts) >= 1 && parts[0] == s.ClientID {
			return
		}
		
		if len(parts) == 2 {
			handler(parts[1])
		} else {
			handler(decrypted)
		}
	}); token.Wait() && token.Error() != nil {
		return token.Error()
	}
	fmt.Printf("[Signaling] Hosting Room: %s\n", roomCode)
	return nil
}

// PublishToRoom sends an encrypted message to the room
func (s *SignalingClient) PublishToRoom(roomCode string, message string) error {
	fullMsg := fmt.Sprintf("%s|%s", s.ClientID, message) // Tag with ID to filter own messages
	encrypted, err := Encrypt(fullMsg)
	if err != nil {
		return err
	}
	
	topic := fmt.Sprintf("%s/%s", s.topicPrefix, roomCode)
	token := s.client.Publish(topic, 1, false, encrypted)
	token.Wait()
	return token.Error()
}

func (s *SignalingClient) Disconnect() {
	s.client.Disconnect(250)
	fmt.Println("[Signaling] Disconnected")
}
