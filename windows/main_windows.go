package main

import (
	_ "embed"
	"os"
	"os/exec"
	"path/filepath"
	"syscall"
	"unsafe"
)

//go:embed player.ps1
var script string

//go:embed catalog.ps1
var catalog string

//go:embed plugins.ps1
var plugins string

func main() {
	root := os.Getenv("SystemRoot")
	if root == "" {
		root = `C:\Windows`
	}
	ps := filepath.Join(root, "System32", "WindowsPowerShell", "v1.0", "powershell.exe")
	cmd := exec.Command(ps, "-NoLogo", "-NoProfile", "-NonInteractive", "-STA", "-EncodedCommand", launchCommand(catalog+"\n"+plugins+"\n"+script))
	cmd.SysProcAttr = &syscall.SysProcAttr{HideWindow: true}
	if err := cmd.Run(); err != nil {
		title, _ := syscall.UTF16PtrFromString("Spotlite")
		msg, _ := syscall.UTF16PtrFromString("Windows media controller could not start. Windows PowerShell 5.1 and Windows 10 (1809+) or Windows 11 are required.\n" + err.Error())
		syscall.NewLazyDLL("user32.dll").NewProc("MessageBoxW").Call(0, uintptr(unsafe.Pointer(msg)), uintptr(unsafe.Pointer(title)), 0x10)
	}
}
