//go:build !windows

package core

func IsAdmin() bool {
	return true // On Android/UNIX we assume we have permissions or process is managed by OS
}

func RequestElevation() {
	// No-op on non-Windows
}
