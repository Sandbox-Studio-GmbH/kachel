"""Setzt App-Store-Screenshots aus gerenderten Widget-Bildern zusammen (iPhone, iPad, iPhone Duo).

Aufruf: python3 make_screenshots.py <store-bilder-de> <store-bilder-en> <wallpaper-ordner>
Die Widget-Bilder erzeugt `STORE=1 ./render.sh <ordner>` (je Sprache).
"""
import sys, pathlib, subprocess

here = pathlib.Path(__file__).parent
src = {'de': pathlib.Path(sys.argv[1]), 'en': pathlib.Path(sys.argv[2])}
walls = pathlib.Path(sys.argv[3])
chrome = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'

# Format: Leinwand, Ausgabegröße, Widget-Maßstab, Breite des Widget-Bereichs, Schriftgröße, Wallpaper-Suffix
FORMATS = {
    'iphone':    dict(w=1320, h=2868, out=(1320, 2868), scale=1.0,  area=1180, h1=150, sub=46, wall='iphone'),
    'ipad':      dict(w=2064, h=2752, out=(2064, 2752), scale=0.92, area=1960, h1=176, sub=52, wall='duo'),
    'duo':       dict(w=2007, h=2853, out=(2007, 2853), scale=0.9,  area=1880, h1=176, sub=52, wall='duo'),
    'duo-small': dict(w=2007, h=2920, out=(1398, 2034), scale=0.9,  area=1880, h1=176, sub=52, wall='duo'),
}

T = {
 'hero':   {'de': ('Widgets, die man', '<em>nicht</em> bezahlen muss.', 'Über 30 Uhren und Widgets. Kostenlos, ohne Abo.'),
            'en': ('Widgets you', '<em>never</em> pay for.', '30+ clocks and widgets. Free, no subscription.')},
 'clear':  {'de': ('Transparent.', 'Oder <em>Milchglas</em>.', 'Jedes Widget über deinem Wallpaper – ohne Screenshot.'),
            'en': ('Transparent.', 'Or <em>frosted glass</em>.', 'Every widget floats over your wallpaper – no screenshot.')},
 'chars':  {'de': ('Uhren mit', '<em>Charakter</em>.', 'Nixie, LCD, Orbit, Zählwerk, Sonnenbogen und mehr.'),
            'en': ('Clocks with', '<em>character</em>.', 'Nixie, LCD, Orbit, Counter, Sun Arc and more.')},
 'useful': {'de': ('Termine, Wetter,', '<em>Mond</em>.', 'Abfahrtstafel, Erinnerungen abhaken, Fortschritt.'),
            'en': ('Events, weather,', '<em>moon</em>.', 'Departure board, check off reminders, progress.')},
 'lock':   {'de': ('Auch für den', '<em>Sperrbildschirm</em>.', 'Elf Widgets – rund, rechteckig oder als Zeile.'),
            'en': ('Made for the', '<em>Lock Screen</em> too.', 'Eleven widgets – circular, rectangular or inline.')},
 'duo':    {'de': ('Gemacht fürs', '<em>iPhone Duo</em>.', 'Extragroße Formate für den Widget-Screen.'),
            'en': ('Made for', '<em>iPhone Duo</em>.', 'Extra large sizes for the widget screen.')},
}

# Pro Screen: Wallpaper und Widget-Gruppen. Auf schmalen Formaten untereinander, auf breiten nebeneinander.
LAYOUT = {
 'hero':   ('dusk',   [['tall-m-dusk'], ['flip-s-dusk', 'weather-s-dusk'], ['calendar-m-dusk'], ['nixie-m']]),
 'clear':  ('aurora', [['float-l'], ['outline-s', 'frost-weather-s'], ['frost-tall-m'], ['band-m']]),
 'chars':  ('noir',   [['nixie-m'], ['lcd-s', 'orbit-s'], ['sun-m'], ['counter-m'], ['poster-l']]),
 'useful': ('paper',  [['departures-m'], ['reminders-s-paper', 'progress-s-paper'], ['moon-m'], ['word-l-paper']]),
 'lock':   ('flow',   None),
 'duo':    ('dusk',   [['nixie-xlp'], ['orbit-xlp']]),
}
NARROW_ROWS = {'hero': 3, 'clear': 3, 'chars': 4, 'useful': 3, 'duo': 1}

def css(f):
    return f'''
@import url('https://fonts.googleapis.com/css2?family=Big+Shoulders+Display:wght@900&family=Instrument+Serif:ital@0;1&family=Space+Grotesk:wght@500&display=swap');
html,body{{margin:0;width:{f['w']}px;height:{f['h']}px;overflow:hidden}}
body{{background:#000 center/cover no-repeat;font-family:'Space Grotesk',sans-serif;color:#fff}}
.shade{{position:absolute;inset:0;background:linear-gradient(rgba(0,0,0,.55),rgba(0,0,0,0) 34%)}}
.head{{position:absolute;left:{(f['w']-f['area'])//2}px;right:{(f['w']-f['area'])//2}px;top:{int(f['h']*0.066)}px}}
h1{{margin:0;font:900 {f['h1']}px/.9 'Big Shoulders Display';text-transform:uppercase;letter-spacing:-1px}}
h1 em{{font:italic 400 1.02em 'Instrument Serif';text-transform:none;color:#ff8fb0;letter-spacing:0}}
p{{margin:34px 0 0;font-size:{f['sub']}px;line-height:1.3;opacity:.88}}
.grid{{position:absolute;left:0;right:0;bottom:{int(f['h']*0.06)}px;display:flex;flex-wrap:wrap;justify-content:center;align-items:flex-end;gap:66px;padding:0 {(f['w']-f['area'])//2}px}}
.row{{display:flex;gap:66px}}
img.w{{display:block;filter:drop-shadow(0 30px 50px rgba(0,0,0,.35))}}
.lock .time{{position:absolute;left:0;right:0;top:{int(f['h']*0.37)}px;text-align:center;font:200 {int(380*f['scale'])}px/1 -apple-system,'Helvetica Neue';letter-spacing:-6px}}
.lock .date{{position:absolute;left:0;right:0;top:{int(f['h']*0.345)}px;text-align:center;font:600 {int(60*f['scale'])}px -apple-system,'Helvetica Neue';opacity:.9}}
.lock .inline{{position:absolute;left:0;right:0;top:{int(f['h']*0.32)}px;display:flex;justify-content:center}}
.lock .row{{position:absolute;left:0;right:0;top:{int(f['h']*0.52)}px;justify-content:center;gap:40px}}
'''

def img(d, name, scale):
    path = d / f'{name}.png'
    # Bildgröße auslesen (PNG-Header), damit wir passend skalieren können
    b = path.read_bytes()[16:24]
    w, h = int.from_bytes(b[:4], 'big'), int.from_bytes(b[4:], 'big')
    return f'<img class="w" src="{path.as_uri()}" data-w="{int(w*scale)}" data-h="{int(h*scale)}" style="width:{int(w*scale)}px;height:{int(h*scale)}px">'

def render(lang, fmt, i, key):
    f = FORMATS[fmt]
    wall, rows = LAYOUT[key]
    a, b, sub = T[key][lang]
    d = src[lang] / 'store'
    narrow = fmt == 'iphone'
    s = f['scale']
    if key == 'lock':
        date = 'Dienstag, 1. Dezember' if lang == 'de' else 'Tuesday, 1 December'
        body = f'''<div class="lock"><div class="inline">{img(d, 'lock-countdown-i', s)}</div>
          <div class="date">{date}</div><div class="time">14:37</div>
          <div class="row">{img(d, 'lock-weather-c', s)}{img(d, 'lock-word-r', s)}{img(d, 'lock-moon-c', s)}</div></div>'''
        extra = f".head{{top:{int(f['h']*0.74)}px}} .shade{{background:linear-gradient(rgba(0,0,0,.25),rgba(0,0,0,.65))}}"
    else:
        use = rows[:NARROW_ROWS[key]] if narrow else rows
        body = '<div class="grid">' + ''.join('<div class="row">' + ''.join(img(d, n, s) for n in r) + '</div>' for r in use) + '</div>'
        extra = ''
    wallfile = walls / f"{wall}-{f['wall']}.jpg"
    html = f'''<!doctype html><html><head><meta charset="utf-8"><style>{css(f)}{extra}</style></head>
      <body style="background-image:url('{wallfile.as_uri()}')"><div class="shade"></div>{body}
      <div class="head"><h1>{a}<br>{b}</h1><p>{sub}</p></div>
      <script>
      // Widgets verkleinern, bis sie unter die Überschrift passen
      const g = document.querySelector('.grid');
      if (g) {{
        const limit = document.querySelector('.head').getBoundingClientRect().bottom + 70;
        let k = 1;
        while (g.getBoundingClientRect().top < limit && k > 0.45) {{
          k -= 0.03;
          document.querySelectorAll('.grid img.w').forEach(i => {{ i.style.width = i.dataset.w * k + 'px'; i.style.height = i.dataset.h * k + 'px'; }});
        }}
      }}
      </script></body></html>'''
    out = here / 'screenshots' / fmt / lang
    out.mkdir(parents=True, exist_ok=True)
    tmp = here / f'_tmp_{fmt}_{lang}_{i}.html'
    tmp.write_text(html)
    png = out / f'{i:02d}-{key}.png'
    subprocess.run([chrome, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files',
                    '--force-device-scale-factor=1', f"--window-size={f['w']},{f['h']}", '--virtual-time-budget=5000',
                    f'--screenshot={png}', tmp.as_uri()], capture_output=True)
    tmp.unlink()
    if (f['w'], f['h']) != f['out']:
        subprocess.run(['sips', '-z', str(f['out'][1]), str(f['out'][0]), str(png)], capture_output=True)
    print(png.relative_to(here))

for fmt in FORMATS:
    for lang in ('de', 'en'):
        for i, key in enumerate(['hero', 'clear', 'chars', 'useful', 'lock', 'duo'], 1):
            render(lang, fmt, i, key)
