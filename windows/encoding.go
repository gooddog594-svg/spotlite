package main

import (
	"bytes"
	"compress/gzip"
	"encoding/base64"
	"encoding/binary"
	"unicode/utf16"
)

func encodeCommand(s string) string {
	u := utf16.Encode([]rune(s))
	b := make([]byte, 2*len(u))
	for i, x := range u {
		binary.LittleEndian.PutUint16(b[2*i:], x)
	}
	return base64.StdEncoding.EncodeToString(b)
}

// Compress the embedded script so the Windows command-line length limit is not exceeded.
func packScript(s string) string {
	var b bytes.Buffer
	z := gzip.NewWriter(&b)
	if _, err := z.Write([]byte(s)); err != nil {
		panic(err)
	}
	if err := z.Close(); err != nil {
		panic(err)
	}
	return base64.StdEncoding.EncodeToString(b.Bytes())
}
func launchCommand(s string) string {
	return encodeCommand("$b=[Convert]::FromBase64String('" + packScript(s) + "');$m=[IO.MemoryStream]::new($b);$z=[IO.Compression.GZipStream]::new($m,[IO.Compression.CompressionMode]::Decompress);$r=[IO.StreamReader]::new($z);$s=$r.ReadToEnd();$r.Dispose();& ([ScriptBlock]::Create($s))")
}
