"""Build the x64 Windows app and self-contained setup on a Go 1.23+ host."""
import gzip, os, pathlib, subprocess
root = pathlib.Path(__file__).resolve().parent.parent
out = root / 'dist'; out.mkdir(exist_ok=True)
app = out / 'Spotlite.exe'; setup = out / 'Spotlite-Setup-x64.exe'
env = dict(os.environ, GOOS='windows', GOARCH='amd64', CGO_ENABLED='0')
def build(cwd, target):
    subprocess.run(['go','build','-trimpath','-ldflags','-s -w -H=windowsgui','-o',str(target),'.'],cwd=cwd,env=env,check=True)
build(root/'windows',app)
payload=root/'installer'/'payload.exe.gz'
try:
    payload.write_bytes(gzip.compress(app.read_bytes(),compresslevel=9,mtime=0))
    assert gzip.decompress(payload.read_bytes()) == app.read_bytes()
    build(root/'installer',setup)
finally:
    payload.unlink(missing_ok=True)
print(setup)
