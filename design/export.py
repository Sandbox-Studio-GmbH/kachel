import base64, re, subprocess, sys, pathlib
here = pathlib.Path(__file__).parent
out = pathlib.Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
sizes = sys.argv[2] if len(sys.argv) > 2 else 'iphone:1320x2868,duo:2880x1800'
chrome = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
url = (here / 'export.html').resolve().as_uri() + '?sizes=' + sizes
dom = subprocess.run([chrome, '--headless=new', '--disable-gpu', '--allow-file-access-from-files',
    '--virtual-time-budget=120000', '--dump-dom', url], capture_output=True, text=True, timeout=600).stdout
for m in re.finditer(r'<pre id="([^"]+)">data:image/jpeg;base64,([^<]+)</pre>', dom):
    (out / f'{m.group(1)}.jpg').write_bytes(base64.b64decode(m.group(2)))
    print(m.group(1))
