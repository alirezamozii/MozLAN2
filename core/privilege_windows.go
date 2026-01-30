//go:build windows
package core

import (
"os"
"strings"
"syscall"
"golang.org/x/sys/windows"
)

func IsAdmin() bool {
var sid *windows.SID
err := windows.AllocateAndInitializeSid(
&windows.SECURITY_NT_AUTHORITY,
2,
windows.SECURITY_BUILTIN_DOMAIN_RID,
windows.DOMAIN_ALIAS_RID_ADMINS,
0, 0, 0, 0, 0, 0,
&sid,
)
if err != nil { return false }
defer windows.FreeSid(sid)
token := windows.Token(0)
member, err := token.IsMember(sid)
if err != nil { return false }
return member
}

func RequestElevation() {
if IsAdmin() { return }
verb := "runas"
exe, _ := os.Executable()
cwd, _ := os.Getwd()
args := strings.Join(os.Args[1:], " ")
verbPtr, _ := syscall.UTF16PtrFromString(verb)
exePtr, _ := syscall.UTF16PtrFromString(exe)
cwdPtr, _ := syscall.UTF16PtrFromString(cwd)
argsPtr, _ := syscall.UTF16PtrFromString(args)
windows.ShellExecute(0, verbPtr, exePtr, argsPtr, cwdPtr, int32(windows.SW_NORMAL))
os.Exit(0)
}
