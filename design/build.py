import pathlib
h = pathlib.Path(__file__).parent
s = (h/'src.html').read_text().replace('/*WALLPAPERS_JS*/', (h/'wallpapers.js').read_text())
(h/'widgets.html').write_text(s); print(len(s.encode())//1024, 'KiB')
