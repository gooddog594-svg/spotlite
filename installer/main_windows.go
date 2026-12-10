package main

import (
 "bytes"
 "compress/gzip"
 _ "embed"
 "encoding/base64"
 "encoding/binary"
 "fmt"
 "io"
 "os"
 "os/exec"
 "path/filepath"
 "syscall"
 "unicode/utf16"
 "unsafe"
)

//go:embed payload.exe.gz
var payload []byte
//go:embed install.ps1
var installScript string
//go:embed uninstall.ps1
var uninstallScript string

func encoded(s string) string {
 var b bytes.Buffer
 for _, u := range utf16.Encode([]rune(s)) { _ = binary.Write(&b, binary.LittleEndian, u) }
 return base64.StdEncoding.EncodeToString(b.Bytes())
}
func message(s string) {
 t,_:=syscall.UTF16PtrFromString("Spotlite Setup")
 m,_:=syscall.UTF16PtrFromString(s)
 syscall.NewLazyDLL("user32.dll").NewProc("MessageBoxW").Call(0,uintptr(unsafe.Pointer(m)),uintptr(unsafe.Pointer(t)),0x10)
}
func run() error {
 dir,err:=os.MkdirTemp("","spotlite-setup-"); if err!=nil{return err}; defer os.RemoveAll(dir)
 path:=filepath.Join(dir,"Spotlite.exe")
 z,err:=gzip.NewReader(bytes.NewReader(payload)); if err!=nil{return err}; defer z.Close()
 f,err:=os.OpenFile(path,os.O_CREATE|os.O_EXCL|os.O_WRONLY,0600); if err!=nil{return err}
 _,copyErr:=io.Copy(f,z); closeErr:=f.Close(); if copyErr!=nil{return copyErr}; if closeErr!=nil{return closeErr}
 root:=os.Getenv("SystemRoot"); if root==""{return fmt.Errorf("SystemRoot not available")}
 ps:=filepath.Join(root,"System32","WindowsPowerShell","v1.0","powershell.exe")
 cmd:=exec.Command(ps,"-NoLogo","-NoProfile","-NonInteractive","-STA","-EncodedCommand",encoded(installScript))
 cmd.Env=append(os.Environ(),"SPOTLITE_SETUP_PAYLOAD="+path,"SPOTLITE_UNINSTALL_COMMAND="+encoded(uninstallScript))
 cmd.SysProcAttr=&syscall.SysProcAttr{HideWindow:true}
 return cmd.Run()
}
func main(){if err:=run();err!=nil{message("Installation could not complete. "+err.Error())}}
