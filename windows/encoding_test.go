package main

import (
	"bytes"
	"compress/gzip"
	"encoding/base64"
	"io"
	"os"
	"testing"
)

func TestEncoding(t *testing.T) {
	if got := encodeCommand("A🎵"); got != "QQA82LXf" {
		t.Fatalf("unexpected: %s", got)
	}
}

func TestPackedScript(t *testing.T) {
	var s string
	for _, p := range []string{"catalog.ps1", "plugins.ps1", "player.ps1"} {
		b, e := os.ReadFile(p)
		if e != nil {
			t.Fatal(e)
		}
		s += string(b) + "\n"
	}
	b, e := base64.StdEncoding.DecodeString(packScript(s))
	if e != nil {
		t.Fatal(e)
	}
	r, e := gzip.NewReader(bytes.NewReader(b))
	if e != nil {
		t.Fatal(e)
	}
	out, e := io.ReadAll(r)
	r.Close()
	if e != nil || string(out) != s {
		t.Fatal("script round trip failed")
	}
	if len(launchCommand(s)) > 30000 {
		t.Fatal("Windows command too long")
	}
}
