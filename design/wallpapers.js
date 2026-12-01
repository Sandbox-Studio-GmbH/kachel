/* Kachel – generative Wallpapers. Pure Canvas 2D, seeded, auflösungsunabhängig. */
const WP = (() => {
  function mulberry32(a) {
    return function () {
      a |= 0; a = (a + 0x6D2B79F5) | 0;
      let t = Math.imul(a ^ (a >>> 15), 1 | a);
      t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }
  function makeNoise(rand) {
    const perm = new Uint16Array(512), val = new Float32Array(256);
    for (let i = 0; i < 256; i++) { perm[i] = i; val[i] = rand(); }
    for (let i = 255; i > 0; i--) { const j = Math.floor(rand() * (i + 1)); const t = perm[i]; perm[i] = perm[j]; perm[j] = t; }
    for (let i = 0; i < 256; i++) perm[i + 256] = perm[i];
    const sm = t => t * t * (3 - 2 * t);
    function n(x, y) {
      const xi = Math.floor(x), yi = Math.floor(y), xf = x - xi, yf = y - yi, X = xi & 255, Y = yi & 255;
      const a = val[perm[X + perm[Y]]], b = val[perm[X + 1 + perm[Y]]];
      const c = val[perm[X + perm[Y + 1]]], d = val[perm[X + 1 + perm[Y + 1]]];
      const u = sm(xf), v = sm(yf), top = a + (b - a) * u, bot = c + (d - c) * u;
      return top + (bot - top) * v;
    }
    function fbm(x, y, o = 4) { let s = 0, a = .5, f = 1, nn = 0; for (let i = 0; i < o; i++) { s += a * n(x * f, y * f); nn += a; a *= .5; f *= 2; } return s / nn; }
    return { n, fbm };
  }
  const hexA = (hex, a) => { const v = parseInt(hex.slice(1), 16); return `rgba(${v >> 16 & 255},${v >> 8 & 255},${v & 255},${a})`; };
  const lerpHex = (h1, h2, t) => {
    const a = parseInt(h1.slice(1), 16), b = parseInt(h2.slice(1), 16);
    const c = s => Math.round(((a >> s) & 255) + ((((b >> s) & 255) - ((a >> s) & 255)) * t));
    return `rgb(${c(16)},${c(8)},${c(0)})`;
  };
  const ramp = (stops, t) => {
    t = Math.min(.9999, Math.max(0, t)) * (stops.length - 1);
    const i = Math.floor(t); return lerpHex(stops[i], stops[i + 1], t - i);
  };
  function blob(ctx, x, y, r, color, a) {
    const g = ctx.createRadialGradient(x, y, 0, x, y, r);
    g.addColorStop(0, hexA(color, a)); g.addColorStop(1, hexA(color, 0));
    ctx.fillStyle = g; ctx.fillRect(x - r, y - r, r * 2, r * 2);
  }
  function grain(ctx, w, h, amt, rand) {
    const img = ctx.getImageData(0, 0, w, h), d = img.data;
    for (let i = 0; i < d.length; i += 4) { const g = (rand() - .5) * amt; d[i] += g; d[i + 1] += g; d[i + 2] += g; }
    ctx.putImageData(img, 0, 0);
  }
  function vignette(ctx, w, h, s) {
    const g = ctx.createRadialGradient(w / 2, h / 2, Math.min(w, h) * .25, w / 2, h / 2, Math.hypot(w, h) * .6);
    g.addColorStop(0, 'rgba(0,0,0,0)'); g.addColorStop(1, `rgba(0,0,0,${s})`);
    ctx.fillStyle = g; ctx.fillRect(0, 0, w, h);
  }
  function off(w, h) { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; }
  function lin(ctx, x0, y0, x1, y1, stops) { const g = ctx.createLinearGradient(x0, y0, x1, y1); stops.forEach(([o, c]) => g.addColorStop(o, c)); return g; }

  /* 1 ─ Dusk Dots: Abendverlauf + Halbton-Raster */
  function dusk(ctx, w, h, seed) {
    const r = mulberry32(seed), M = Math.min(w, h);
    ctx.fillStyle = lin(ctx, 0, 0, w * .35, h, [[0, '#06071a'], [.28, '#121543'], [.52, '#43279a'], [.72, '#a8348d'], [.88, '#e2445f'], [1, '#22091d']]);
    ctx.fillRect(0, 0, w, h);
    ctx.globalCompositeOperation = 'screen';
    const pal = ['#3b4cff', '#8a3bff', '#ff3d8b', '#ff6a3d', '#5a2bd9', '#ff2f6d'];
    for (let i = 0; i < 7; i++) blob(ctx, r() * w, (.3 + r() * .65) * h, M * (.35 + r() * .55), pal[Math.floor(r() * pal.length)], .5);
    ctx.globalCompositeOperation = 'source-over';
    ctx.fillStyle = lin(ctx, 0, 0, 0, h, [[0, 'rgba(4,4,16,.85)'], [.3, 'rgba(4,4,16,0)'], [.85, 'rgba(10,3,12,0)'], [1, 'rgba(10,3,12,.8)']]);
    ctx.fillRect(0, 0, w, h);
    const s = M / 64, d = ctx.getImageData(0, 0, w, h).data;
    for (let y = s / 2; y < h; y += s) for (let x = s / 2; x < w; x += s) {
      const i = ((y | 0) * w + (x | 0)) * 4, L = (.3 * d[i] + .59 * d[i + 1] + .11 * d[i + 2]) / 255;
      ctx.fillStyle = `rgba(255,255,255,${.05 + L * .28})`;
      ctx.beginPath(); ctx.arc(x, y, s * .17 * (.35 + L * 1.5), 0, 7); ctx.fill();
    }
    vignette(ctx, w, h, .45); grain(ctx, w, h, 10, r);
  }

  /* 2 ─ Aurora: Polarlicht-Vorhänge über Bergsilhouette */
  function aurora(ctx, w, h, seed) {
    const r = mulberry32(seed), N = makeNoise(r), M = Math.min(w, h);
    ctx.fillStyle = lin(ctx, 0, 0, 0, h, [[0, '#02030a'], [.5, '#061328'], [1, '#081022']]);
    ctx.fillRect(0, 0, w, h);
    const stars = (w * h) / (M * M) * 260;
    for (let i = 0; i < stars; i++) {
      ctx.fillStyle = `rgba(255,255,255,${r() * .7})`;
      ctx.beginPath(); ctx.arc(r() * w, r() * h * .75, M * .0011 * (.5 + r() ** 3 * 3), 0, 7); ctx.fill();
    }
    const o = off(w, h), oc = o.getContext('2d'); oc.globalCompositeOperation = 'lighter';
    const pal = [['#22f5c0', '#7c5cff'], ['#3dff8f', '#22c0ff'], ['#22f5c0', '#ff4fd8'], ['#5cffb0', '#4b6bff']];
    const bands = 3 + Math.floor(r() * 2), step = Math.max(1, w / 700);
    for (let k = 0; k < bands; k++) {
      const [c1, c2] = pal[Math.floor(r() * pal.length)], baseY = h * (.22 + r() * .3), amp = h * .14, fq = 1.2 + r() * 1.5;
      for (let x = 0; x < w; x += step) {
        const t = x / w, y = baseY + (N.fbm(t * fq + k * 7.3, k * 3.1) * 2 - 1) * amp * 1.6;
        const len = h * (.08 + .32 * N.fbm(t * 9 + k * 11, k + 5) ** 2), I = N.fbm(t * 4 + k, 9 + k);
        const g = oc.createLinearGradient(0, y + h * .02, 0, y - len);
        g.addColorStop(0, hexA(c1, 0)); g.addColorStop(.12, hexA(c1, .16 * I)); g.addColorStop(.55, hexA(c2, .07 * I)); g.addColorStop(1, hexA(c2, 0));
        oc.fillStyle = g; oc.fillRect(x, y - len, step * 1.6, len + h * .02);
      }
    }
    ctx.save(); ctx.globalCompositeOperation = 'lighter';
    ctx.filter = `blur(${M * .012}px)`; ctx.drawImage(o, 0, 0);
    ctx.filter = `blur(${M * .002}px)`; ctx.globalAlpha = .7; ctx.drawImage(o, 0, 0); ctx.restore();
    const ridge = (base, amp, col, sc) => {
      ctx.fillStyle = col; ctx.beginPath(); ctx.moveTo(0, h);
      for (let x = 0; x <= w; x += step * 2) ctx.lineTo(x, h * base - N.fbm(x / M * sc + base * 40, base * 9, 5) * h * amp);
      ctx.lineTo(w, h); ctx.fill();
    };
    ridge(.9, .16, '#040812', 2.2); ridge(.96, .1, '#010206', 3.5);
    vignette(ctx, w, h, .5); grain(ctx, w, h, 8, r);
  }

  /* 3 ─ Paper Mesh: helle Pastell-Wolken auf Papier */
  function paper(ctx, w, h, seed) {
    const r = mulberry32(seed), M = Math.min(w, h);
    ctx.fillStyle = '#f2ece1'; ctx.fillRect(0, 0, w, h);
    const o = off(w, h), oc = o.getContext('2d');
    const pal = ['#ffc19a', '#f59fb3', '#bcd8b4', '#c7b8f0', '#9fcdea', '#ffdf8f'];
    for (let i = 0; i < 6; i++) { oc.fillStyle = pal[(i + Math.floor(r() * 6)) % 6]; oc.beginPath(); oc.arc(r() * w, r() * h, M * (.25 + r() * .35), 0, 7); oc.fill(); }
    ctx.filter = `blur(${M * .16}px)`; ctx.globalAlpha = .85; ctx.drawImage(o, 0, 0); ctx.filter = 'none'; ctx.globalAlpha = 1;
    grain(ctx, w, h, 16, r);
  }

  /* 4 ─ Flow: Strömungslinien im Rauschfeld */
  function flow(ctx, w, h, seed) {
    const r = mulberry32(seed), N = makeNoise(r), M = Math.min(w, h);
    ctx.fillStyle = '#0b0c10'; ctx.fillRect(0, 0, w, h);
    const stops = ['#ffb347', '#ff5e7e', '#a45cff', '#4b7bff', '#2ee6c8'];
    ctx.lineWidth = M * .0014; ctx.lineCap = 'round';
    const sc = 1.4 + r(), st = M * .005, rot = r() * 6;
    for (let i = 0; i < 1500; i++) {
      let x = r() * w, y = r() * h;
      ctx.strokeStyle = ramp(stops, y / h + (r() - .5) * .15).replace('rgb', 'rgba').replace(')', `,${.25 + r() * .4})`);
      ctx.beginPath(); ctx.moveTo(x, y);
      for (let k = 0; k < 110; k++) { const a = N.fbm(x / M * sc, y / M * sc, 3) * Math.PI * 4 + rot; x += Math.cos(a) * st; y += Math.sin(a) * st; ctx.lineTo(x, y); }
      ctx.stroke();
    }
    vignette(ctx, w, h, .55); grain(ctx, w, h, 7, r);
  }

  /* 5 ─ Bauhaus: geometrisches Kachelraster */
  function bauhaus(ctx, w, h, seed) {
    const r = mulberry32(seed);
    ctx.fillStyle = '#efe7d8'; ctx.fillRect(0, 0, w, h);
    const pal = ['#e4572e', '#f3a712', '#1f3a5f', '#2a9d8f', '#151515', '#d8c3a5', '#efe7d8'];
    const cols = w < h ? 4 : 7, cs = w / cols, rows = Math.ceil(h / cs);
    const pick = ex => { let c; do c = pal[Math.floor(r() * pal.length)]; while (c === ex); return c; };
    for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) {
      const x = i * cs, y = j * cs, bg = r() < .55 ? pick() : '#efe7d8', fg = pick(bg), t = Math.floor(r() * 6), q = Math.floor(r() * 4);
      ctx.fillStyle = bg; ctx.fillRect(x, y, cs + 1, cs + 1); ctx.fillStyle = fg;
      ctx.save(); ctx.beginPath(); ctx.rect(x, y, cs, cs); ctx.clip(); ctx.beginPath();
      const cx = x + (q & 1 ? cs : 0), cy = y + (q & 2 ? cs : 0);
      if (t === 0) { ctx.moveTo(cx, cy); ctx.arc(cx, cy, cs, 0, 7); }
      else if (t === 1) { ctx.arc(x + cs / 2, y + (q & 1 ? cs : 0), cs / 2, 0, 7); }
      else if (t === 2) { ctx.arc(x + cs / 2, y + cs / 2, cs * .34, 0, 7); }
      else if (t === 3) { ctx.moveTo(cx, cy); ctx.lineTo(x + (q & 1 ? 0 : cs), cy); ctx.lineTo(cx, y + (q & 2 ? 0 : cs)); }
      else if (t === 4) { for (let k = 0; k < 4; k++) ctx.rect(x, y + cs * (k / 4), cs, cs / 8); }
      ctx.fill(); ctx.restore();
    }
    grain(ctx, w, h, 18, r);
  }

  /* 6 ─ Phosphor: CRT-Grün mit Raster und Scanlines */
  function phosphor(ctx, w, h, seed) {
    const r = mulberry32(seed), M = Math.min(w, h);
    ctx.fillStyle = '#020503'; ctx.fillRect(0, 0, w, h);
    blob(ctx, w * (.3 + r() * .4), h * (.3 + r() * .4), M * 1.3, '#2bff78', .34);
    blob(ctx, w * r(), h * r(), M * .8, '#b6ff3d', .12);
    const s = M / 22; ctx.lineWidth = Math.max(1, M * .0012);
    for (let y = (h % s) / 2; y < h; y += s) for (let x = (w % s) / 2; x < w; x += s) {
      if (r() < .05) { ctx.fillStyle = 'rgba(60,255,130,.05)'; ctx.fillRect(x, y, s, s); }
      ctx.fillStyle = 'rgba(110,255,160,.45)'; ctx.fillRect(x - M * .002, y - M * .002, M * .004, M * .004);
    }
    ctx.strokeStyle = 'rgba(60,255,130,.1)'; ctx.beginPath();
    for (let x = (w % s) / 2; x < w; x += s) { ctx.moveTo(x, 0); ctx.lineTo(x, h); }
    for (let y = (h % s) / 2; y < h; y += s) { ctx.moveTo(0, y); ctx.lineTo(w, y); }
    ctx.stroke();
    const sl = Math.max(2, M / 380); ctx.fillStyle = 'rgba(0,0,0,.22)';
    for (let y = 0; y < h; y += sl * 2) ctx.fillRect(0, y, w, sl);
    vignette(ctx, w, h, .75); grain(ctx, w, h, 8, r);
  }

  /* 7 ─ Noir: dunkles Korn mit warmem Lichteinfall */
  function noir(ctx, w, h, seed) {
    const r = mulberry32(seed), M = Math.min(w, h);
    ctx.fillStyle = '#0a0a0b'; ctx.fillRect(0, 0, w, h);
    const ex = r() < .5 ? 0 : w, ey = h * (.1 + r() * .5);
    blob(ctx, ex, ey, M * 1.1, '#ff6a2b', .55); blob(ctx, ex, ey, M * .45, '#ffd2a1', .5);
    ctx.save(); ctx.globalCompositeOperation = 'screen'; ctx.translate(ex, ey); ctx.rotate((ex ? Math.PI : 0) + (r() - .5) * .6);
    const g = ctx.createLinearGradient(0, 0, M * 1.4, 0); g.addColorStop(0, 'rgba(255,170,110,.22)'); g.addColorStop(1, 'rgba(255,170,110,0)');
    ctx.fillStyle = g; ctx.beginPath(); ctx.moveTo(0, -M * .05); ctx.lineTo(M * 1.6, -M * .3); ctx.lineTo(M * 1.6, M * .15); ctx.closePath(); ctx.fill(); ctx.restore();
    vignette(ctx, w, h, .6); grain(ctx, w, h, 22, r);
  }

  const list = [
    { id: 'dusk', name: 'Dusk Dots', fn: dusk, seed: 7 },
    { id: 'aurora', name: 'Aurora', fn: aurora, seed: 12 },
    { id: 'paper', name: 'Paper Mesh', fn: paper, seed: 3 },
    { id: 'flow', name: 'Flow', fn: flow, seed: 21 },
    { id: 'bauhaus', name: 'Bauhaus', fn: bauhaus, seed: 5 },
    { id: 'phosphor', name: 'Phosphor', fn: phosphor, seed: 9 },
    { id: 'noir', name: 'Noir', fn: noir, seed: 4 },
  ];
  function render(id, canvas, seed) {
    const it = list.find(x => x.id === id), ctx = canvas.getContext('2d', { willReadFrequently: true });
    ctx.save(); it.fn(ctx, canvas.width, canvas.height, seed ?? it.seed); ctx.restore();
    return canvas;
  }
  function dataURL(id, w, h, seed, q = .9) { return render(id, off(w, h), seed).toDataURL('image/jpeg', q); }
  return { list, render, dataURL };
})();
