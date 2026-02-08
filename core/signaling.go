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
		LogInfoMsg("Signaling", fmt.Sprintf("Connected to %s as %s", brokerURL, clientID), fmt.Sprintf("متصل به %s", brokerURL))
	}
	opts.OnConnectionLost = func(c mqtt.Client, err error) {
		LogWarningMsg("Signaling", fmt.Sprintf("Connection lost: %v", err), fmt.Sprintf("ارتباط قطع شد: %v", err))
	}

	client := mqtt.NewClient(opts)
	return &SignalingClient{
		client:      client,
		topicPrefix: "mozlan/rooms",
		ClientID:    clientID,
	}
}

func (s *SignalingClient) Connect() error {
	LogInfoMsg("Signaling", "Connecting to MQTT broker...", "در حال اتصال به سرور MQTT...")
	if token := s.client.Connect(); token.Wait() && token.Error() != nil {
		LogErrorMsg("Signaling", fmt.Sprintf("Connection failed: %v", token.Error()), fmt.Sprintf("اتصال ناموفق: %v", token.Error()))
		return token.Error()
	}
	return nil
}

// HostRoom subscribes to a specific room code
func (s *SignalingClient) HostRoom(roomCode string, handler func(msg string)) error {
	topic := fmt.Sprintf("%s/%s", s.topicPrefix, roomCode)
	LogInfoMsg("Signaling", fmt.Sprintf("Subscribing to room: %s", roomCode), fmt.Sprintf("عضویت در اتاق: %s", roomCode))
	
	if token := s.client.Subscribe(topic, 1, func(client mqtt.Client, msg mqtt.Message) {
		payload := string(msg.Payload())
		decrypted, err := Decrypt(payload)
		if err != nil {
			LogWarningMsg("Signaling", fmt.Sprintf("Decrypt failed: %v", err), fmt.Sprintf("خطا در رمزگشایی: %v", err))
			return
		}
		// Ignore own messages (simple check, robust system would use structured data)
		// Format: SENDER_ID|CONTENT
		parts := strings.SplitN(decrypted, "|", 2)
		if len(parts) >= 1 && parts[0] == s.ClientID {
			return
		}
		
		if len(parts) == 2 {
			LogDebugMsg("Signaling", fmt.Sprintf("Received message: %s", parts[1][:min(50, len(parts[1]))]), "پیام دریافت شد")
			handler(parts[1])
		} else {
			handler(decrypted)
		}
	}); token.Wait() && token.Error() != nil {
		LogErrorMsg("Signaling", fmt.Sprintf("Subscribe failed: %v", token.Error()), fmt.Sprintf("عضویت ناموفق: %v", token.Error()))
		return token.Error()
	}
	LogInfoMsg("Signaling", fmt.Sprintf("✅ Hosting Room: %s", roomCode), fmt.Sprintf("✅ میزبانی اتاق: %s", roomCode))
	return nil
}

// PublishToRoom sends an encrypted message to the room
func (s *SignalingClient) PublishToRoom(roomCode string, message string) error {
	fullMsg := fmt.Sprintf("%s|%s", s.ClientID, message) // Tag with ID to filter own messages
	encrypted, err := Encrypt(fullMsg)
	if err != nil {
		LogErrorMsg("Signaling", fmt.Sprintf("Encrypt failed: %v", err), fmt.Sprintf("خطا در رمزنگاری: %v", err))
		return err
	}
	
	topic := fmt.Sprintf("%s/%s", s.topicPrefix, roomCode)
	LogDebugMsg("Signaling", fmt.Sprintf("Publishing to room %s", roomCode), fmt.Sprintf("ارسال به اتاق %s", roomCode))
	token := s.client.Publish(topic, 1, false, encrypted)
	token.Wait()
	if token.Error() != nil {
		LogErrorMsg("Signaling", fmt.Sprintf("Publish failed: %v", token.Error()), fmt.Sprintf("ارسال ناموفق: %v", token.Error()))
	}
	return token.Error()
}

func (s *SignalingClient) Disconnect() {
	s.client.Disconnect(250)
	LogInfoMsg("Signaling", "Disconnected from MQTT", "قطع ارتباط از MQTT")
}

func min(a, b int) int {
	if a < b {
		return a
	}
	return b
}
