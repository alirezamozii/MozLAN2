package core

import (
	"fmt"
	"strings"
	"sync"
	"time"
)

// LogLevel represents the severity of a log entry
type LogLevel int

const (
	LogDebug    LogLevel = 0
	LogInfo     LogLevel = 1
	LogWarning  LogLevel = 2
	LogError    LogLevel = 3
	LogCritical LogLevel = 4
)

// LogEntry represents a single log entry
type LogEntry struct {
	Timestamp time.Time
	Level     LogLevel
	Source    string
	Message   string
	MessageFA string // Persian message
}

// CoreLogger is the central logging system for MozLAN
type CoreLogger struct {
	mu       sync.RWMutex
	entries  []LogEntry
	maxLogs  int
	callback func(entry LogEntry) // Optional callback for real-time notifications
}

var (
	globalLogger *CoreLogger
	loggerOnce   sync.Once
)

// GetLogger returns the singleton logger instance
func GetLogger() *CoreLogger {
	loggerOnce.Do(func() {
		globalLogger = &CoreLogger{
			entries: make([]LogEntry, 0, 1000),
			maxLogs: 1000,
		}
	})
	return globalLogger
}

// Log adds a new log entry
func (l *CoreLogger) Log(level LogLevel, source, message, messageFA string) {
	l.mu.Lock()
	
	entry := LogEntry{
		Timestamp: time.Now(),
		Level:     level,
		Source:    source,
		Message:   message,
		MessageFA: messageFA,
	}
	
	l.entries = append(l.entries, entry)
	
	// Limit log size
	if len(l.entries) > l.maxLogs {
		l.entries = l.entries[100:] // Remove oldest 100 entries
	}
	
	callback := l.callback
	l.mu.Unlock()
	
	// Print to console
	levelStr := getLevelString(level)
	emoji := getLevelEmoji(level)
	fmt.Printf("[%s] %s [%s] %s\n", entry.Timestamp.Format("15:04:05.000"), emoji, source, message)
	
	// Call callback if set
	if callback != nil {
		callback(entry)
	}
	
	_ = levelStr // Suppress unused variable warning
}

// SetCallback sets a callback function for real-time log notifications
func (l *CoreLogger) SetCallback(cb func(entry LogEntry)) {
	l.mu.Lock()
	l.callback = cb
	l.mu.Unlock()
}

// GetLogs returns all logs as a formatted string
func (l *CoreLogger) GetLogs() string {
	l.mu.RLock()
	defer l.mu.RUnlock()
	
	var sb strings.Builder
	for _, entry := range l.entries {
		line := fmt.Sprintf("[%s] [%s] [%s] %s | %s\n",
			entry.Timestamp.Format("15:04:05.000"),
			getLevelString(entry.Level),
			entry.Source,
			entry.Message,
			entry.MessageFA,
		)
		sb.WriteString(line)
	}
	return sb.String()
}

// GetLogsFiltered returns logs filtered by level
func (l *CoreLogger) GetLogsFiltered(minLevel LogLevel) string {
	l.mu.RLock()
	defer l.mu.RUnlock()
	
	var sb strings.Builder
	for _, entry := range l.entries {
		if entry.Level >= minLevel {
			line := fmt.Sprintf("[%s] [%s] [%s] %s | %s\n",
				entry.Timestamp.Format("15:04:05.000"),
				getLevelString(entry.Level),
				entry.Source,
				entry.Message,
				entry.MessageFA,
			)
			sb.WriteString(line)
		}
	}
	return sb.String()
}

// GetLatestLogs returns the last N logs
func (l *CoreLogger) GetLatestLogs(count int) string {
	l.mu.RLock()
	defer l.mu.RUnlock()
	
	start := len(l.entries) - count
	if start < 0 {
		start = 0
	}
	
	var sb strings.Builder
	for i := start; i < len(l.entries); i++ {
		entry := l.entries[i]
		line := fmt.Sprintf("[%s] [%s] [%s] %s | %s\n",
			entry.Timestamp.Format("15:04:05.000"),
			getLevelString(entry.Level),
			entry.Source,
			entry.Message,
			entry.MessageFA,
		)
		sb.WriteString(line)
	}
	return sb.String()
}

// Clear clears all logs
func (l *CoreLogger) Clear() {
	l.mu.Lock()
	l.entries = make([]LogEntry, 0, 1000)
	l.mu.Unlock()
}

// GetLogCount returns the number of logs
func (l *CoreLogger) GetLogCount() int {
	l.mu.RLock()
	defer l.mu.RUnlock()
	return len(l.entries)
}

// Helper functions
func getLevelString(level LogLevel) string {
	switch level {
	case LogDebug:
		return "DEBUG"
	case LogInfo:
		return "INFO"
	case LogWarning:
		return "WARN"
	case LogError:
		return "ERROR"
	case LogCritical:
		return "CRIT"
	default:
		return "UNKNOWN"
	}
}

func getLevelEmoji(level LogLevel) string {
	switch level {
	case LogDebug:
		return "🔍"
	case LogInfo:
		return "ℹ️"
	case LogWarning:
		return "⚠️"
	case LogError:
		return "❌"
	case LogCritical:
		return "🔥"
	default:
		return "❓"
	}
}

// Convenience functions for quick logging
func LogDebugMsg(source, message, messageFA string) {
	GetLogger().Log(LogDebug, source, message, messageFA)
}

func LogInfoMsg(source, message, messageFA string) {
	GetLogger().Log(LogInfo, source, message, messageFA)
}

func LogWarningMsg(source, message, messageFA string) {
	GetLogger().Log(LogWarning, source, message, messageFA)
}

func LogErrorMsg(source, message, messageFA string) {
	GetLogger().Log(LogError, source, message, messageFA)
}

func LogCriticalMsg(source, message, messageFA string) {
	GetLogger().Log(LogCritical, source, message, messageFA)
}
