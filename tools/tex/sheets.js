// Texture sheets for Hit 95! (Showtime): clean, saturated, glossy; light from
// the upper left; no grime (handoff 4.1). Each returns a canvas.
const SHEETS = {};
function canvas(w, h) { const c = document.createElement("canvas"); c.width = w; c.height = h; return c; }
function rng(seed) { let s = seed >>> 0; return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296); }

// The chamber floor, radius 40 studs = 1024 px (25.6 px a stud); the dais
// covers the middle, the podium lifts sit at radius 25.
SHEETS.chamber_floor = () => {
  const N = 2048, c = canvas(N, N), g = c.getContext("2d"), C = N / 2, k = N / 80;
  const ring = (r0, r1, fill) => { g.beginPath(); g.arc(C, C, r1 * k, 0, Math.PI * 2); g.arc(C, C, r0 * k, 0, Math.PI * 2, true); g.fillStyle = fill; g.fill("evenodd"); };
  // outer band: violet, a soft gradient from the centre out
  let gr = g.createRadialGradient(C, C, 20 * k, C, C, 40 * k);
  gr.addColorStop(0, "#9a76ff"); gr.addColorStop(0.55, "#8a63ff"); gr.addColorStop(1, "#7a52f2");
  ring(20.8, 40, gr);
  // the checker petals: 16 sectors x 4 rings
  const rings = [7, 10.1, 13.2, 16.3, 19.4], sectors = 16;
  const pinks = ["#ff8fc9", "#ffa9d6"], butters = ["#ffd56b", "#ffe28f"];
  for (let i = 0; i < 4; i++) for (let s = 0; s < sectors; s++) {
    const a0 = (s / sectors) * Math.PI * 2, a1 = ((s + 1) / sectors) * Math.PI * 2;
    const pink = (i + s) % 2 === 0;
    const col = (pink ? pinks : butters)[(i % 2)];
    g.beginPath(); g.arc(C, C, rings[i + 1] * k, a0, a1); g.arc(C, C, rings[i] * k, a1, a0, true); g.closePath();
    const mid = (rings[i] + rings[i + 1]) / 2 * k, am = (a0 + a1) / 2;
    const tg = g.createLinearGradient(C + Math.cos(am) * (mid - 40), C + Math.sin(am) * (mid - 40), C + Math.cos(am) * (mid + 40), C + Math.sin(am) * (mid + 40));
    tg.addColorStop(0, col); tg.addColorStop(1, pink ? "#ff7cbf" : "#ffc94a");
    g.fillStyle = tg; g.fill();
  }
  // grout: thin white lines between tiles
  g.strokeStyle = "rgba(255,255,255,0.85)"; g.lineWidth = 0.18 * k;
  for (const r of rings) { g.beginPath(); g.arc(C, C, r * k, 0, Math.PI * 2); g.stroke(); }
  for (let s = 0; s < sectors; s++) { const a = (s / sectors) * Math.PI * 2; g.beginPath(); g.moveTo(C + Math.cos(a) * 7 * k, C + Math.sin(a) * 7 * k); g.lineTo(C + Math.cos(a) * 19.4 * k, C + Math.sin(a) * 19.4 * k); g.stroke(); }
  // the purple ring round the petals, with double brass-gold pinstripes & diamond inlays
  ring(19.4, 20.8, "#5d32df");
  g.strokeStyle = "#ffd23f"; g.lineWidth = 0.26 * k; g.beginPath(); g.arc(C, C, 20.3 * k, 0, Math.PI * 2); g.stroke();
  g.strokeStyle = "#fff1b0"; g.lineWidth = 0.1 * k; g.beginPath(); g.arc(C, C, 19.6 * k, 0, Math.PI * 2); g.stroke();
  // eight lectern bay focal medallions at radius 25
  for (let s = 0; s < 8; s++) {
    const a = (s / 8) * Math.PI * 2, bx = C + Math.cos(a) * 25 * k, by = C + Math.sin(a) * 25 * k;
    const bg = g.createRadialGradient(bx, by, 0, bx, by, 3.8 * k);
    bg.addColorStop(0, "rgba(255,224,110,0.38)"); bg.addColorStop(0.65, "rgba(180,120,255,0.16)"); bg.addColorStop(1, "rgba(180,120,255,0)");
    g.fillStyle = bg; g.beginPath(); g.arc(bx, by, 3.8 * k, 0, Math.PI * 2); g.fill();
    g.strokeStyle = "rgba(255,214,82,0.75)"; g.lineWidth = 0.14 * k; g.beginPath(); g.arc(bx, by, 3.1 * k, 0, Math.PI * 2); g.stroke();
  }
  // the centre (under the dais) with a luminous gold-rimmed collar
  ring(0, 7, "#6536e8");
  g.strokeStyle = "#ffd85a"; g.lineWidth = 0.22 * k; g.beginPath(); g.arc(C, C, 7.1 * k, 0, Math.PI * 2); g.stroke();
  // light dots: dual rings with crisp gold collars and radial studio rays
  const dots = (r, n, rad, phase) => { for (let i = 0; i < n; i++) { const a = (i / n) * Math.PI * 2 + phase; const x = C + Math.cos(a) * r * k, y = C + Math.sin(a) * r * k;
    const dg = g.createRadialGradient(x - rad * 0.3, y - rad * 0.3, 0, x, y, rad * 1.4); dg.addColorStop(0, "#ffffff"); dg.addColorStop(0.55, "#fff4d6"); dg.addColorStop(1, "rgba(255,244,214,0)");
    g.fillStyle = dg; g.beginPath(); g.arc(x, y, rad * 1.4, 0, Math.PI * 2); g.fill(); } };
  dots(30.5, 48, 0.45 * k, 0); dots(37.6, 72, 0.4 * k, 0.04);
  // subtle starlight compass lines & lavender panel seams
  g.strokeStyle = "rgba(255,255,255,0.14)"; g.lineWidth = 0.14 * k;
  for (let s = 0; s < 24; s++) { const a = (s / 24) * Math.PI * 2; g.beginPath(); g.moveTo(C + Math.cos(a) * 21.2 * k, C + Math.sin(a) * 21.2 * k); g.lineTo(C + Math.cos(a) * 40 * k, C + Math.sin(a) * 40 * k); g.stroke(); }
  g.strokeStyle = "rgba(255,214,82,0.35)"; g.lineWidth = 0.12 * k;
  for (let s = 0; s < 8; s++) { const a = (s / 8) * Math.PI * 2; g.beginPath(); g.moveTo(C + Math.cos(a) * 20.9 * k, C + Math.sin(a) * 20.9 * k); g.lineTo(C + Math.cos(a) * 39.2 * k, C + Math.sin(a) * 39.2 * k); g.stroke(); }
  // gloss: a soft sheen from the upper left
  const sh = g.createRadialGradient(C - 14 * k, C - 16 * k, 0, C - 14 * k, C - 16 * k, 34 * k);
  sh.addColorStop(0, "rgba(255,255,255,0.22)"); sh.addColorStop(1, "rgba(255,255,255,0)");
  g.globalCompositeOperation = "source-atop"; g.fillStyle = sh; g.fillRect(0, 0, N, N);
  // and a dark rim so the edge holds
  g.globalCompositeOperation = "source-over";
  g.strokeStyle = "rgba(40,16,110,0.55)"; g.lineWidth = 0.5 * k; g.beginPath(); g.arc(C, C, 39.7 * k, 0, Math.PI * 2); g.stroke();
  return c;
};

// The Atrium's plaza, radius 70 studs = 1024 px: sunlit warm travertine paving
// with alternating ivory/sand stone tiles, jewel-toned teal & gold mosaic rings,
// gilded compass starbursts, and grand promenade border medallions.
SHEETS.atrium_plaza = () => {
  const N = 2048, c = canvas(N, N), g = c.getContext("2d"), C = N / 2, k = N / 140;
  const ring = (r0, r1, fill) => { g.beginPath(); g.arc(C, C, r1 * k, 0, Math.PI * 2); g.arc(C, C, r0 * k, 0, Math.PI * 2, true); g.fillStyle = fill; g.fill("evenodd"); };
  const bands = [
    [0, 15.2, "#f8ebd4"], [15.2, 24.4, "#f4e2c2"], [24.4, 28.0, "#19bfb8"],
    [28.0, 39.6, "#faf0dc"], [39.6, 51.8, "#f3e0bf"], [51.8, 63.4, "#f9eed8"],
    [63.4, 66.2, "#24b5b0"], [66.2, 70, "#efd8b2"],
  ];
  for (const [a, b, col] of bands) ring(a, b, col);
  // Subtle alternating warm travertine tile shading across the walking bands
  const tileBand = (r0, r1, n, cA, cB) => {
    for (let i = 0; i < n; i++) {
      const a0 = (i / n) * Math.PI * 2, a1 = ((i + 1) / n) * Math.PI * 2;
      g.beginPath(); g.arc(C, C, r1 * k, a0, a1); g.arc(C, C, r0 * k, a1, a0, true); g.closePath();
      g.fillStyle = i % 2 === 0 ? cA : cB; g.fill();
    }
  };
  tileBand(15.2, 24.4, 32, "rgba(255,255,255,0.16)", "rgba(186,144,90,0.08)");
  tileBand(28.0, 39.6, 48, "rgba(255,255,255,0.14)", "rgba(186,144,90,0.06)");
  tileBand(39.6, 51.8, 64, "rgba(255,255,255,0.12)", "rgba(186,144,90,0.07)");
  tileBand(51.8, 63.4, 72, "rgba(255,255,255,0.14)", "rgba(186,144,90,0.06)");
  // Crisp warm stone mortar joints
  g.strokeStyle = "rgba(190,152,102,0.48)"; g.lineWidth = 0.14 * k;
  const joints = (r0, r1, n) => { for (let i = 0; i < n; i++) { const a = (i / n) * Math.PI * 2; g.beginPath(); g.moveTo(C + Math.cos(a) * r0 * k, C + Math.sin(a) * r0 * k); g.lineTo(C + Math.cos(a) * r1 * k, C + Math.sin(a) * r1 * k); g.stroke(); } };
  joints(15.2, 24.4, 32); joints(28.0, 39.6, 48); joints(39.6, 51.8, 64); joints(51.8, 63.4, 72); joints(66.2, 70, 96);
  for (const r of [15.2, 39.6, 51.8, 63.4, 66.2]) { g.beginPath(); g.arc(C, C, r * k, 0, Math.PI * 2); g.stroke(); }
  // Inner & outer jewel-toned teal mosaic bands with crisp ivory borders and inlaid gold diamonds
  g.strokeStyle = "#ffffff"; g.lineWidth = 0.34 * k;
  for (const r of [24.4, 28.0, 63.4, 66.2]) { g.beginPath(); g.arc(C, C, r * k, 0, Math.PI * 2); g.stroke(); }
  const diamondRing = (rad, count, len, wid, col) => {
    g.fillStyle = col;
    for (let i = 0; i < count; i++) {
      const a = (i / count) * Math.PI * 2;
      g.save(); g.translate(C + Math.cos(a) * rad * k, C + Math.sin(a) * rad * k); g.rotate(a);
      g.beginPath(); g.moveTo(len * k, 0); g.lineTo(0, wid * k); g.lineTo(-len * k, 0); g.lineTo(0, -wid * k); g.closePath(); g.fill();
      g.restore();
    }
  };
  diamondRing(26.2, 48, 0.92, 0.56, "#ffe688");
  diamondRing(26.2, 48, 0.45, 0.28, "#ffffff");
  diamondRing(64.8, 96, 0.72, 0.44, "#ffe27a");
  // Gilded brass inlay pinstripes
  g.strokeStyle = "#ffc23d"; g.lineWidth = 0.28 * k;
  for (const r of [23.6, 28.8, 39.6, 51.8, 62.6, 67.0]) { g.beginPath(); g.arc(C, C, r * k, 0, Math.PI * 2); g.stroke(); }
  // Grand 12-point gilded compass rays + rosette stars at the mid-ring intersections
  g.strokeStyle = "rgba(255,196,54,0.52)"; g.lineWidth = 0.28 * k;
  for (let i = 0; i < 12; i++) {
    const a = (i / 12) * Math.PI * 2;
    g.beginPath(); g.moveTo(C + Math.cos(a) * 28.8 * k, C + Math.sin(a) * 28.8 * k); g.lineTo(C + Math.cos(a) * 62.6 * k, C + Math.sin(a) * 62.6 * k); g.stroke();
    // Rosette medallion at r = 39.6 and r = 51.8
    for (const rr of [39.6, 51.8]) {
      const mx = C + Math.cos(a) * rr * k, my = C + Math.sin(a) * rr * k;
      g.fillStyle = "#fff4d2"; g.beginPath(); g.arc(mx, my, 1.35 * k, 0, Math.PI * 2); g.fill();
      g.strokeStyle = "#ffc23d"; g.lineWidth = 0.22 * k; g.stroke();
      g.fillStyle = i % 2 === 0 ? "#1fc6c0" : "#ff6b5a"; g.beginPath(); g.arc(mx, my, 0.58 * k, 0, Math.PI * 2); g.fill();
    }
    g.strokeStyle = "rgba(255,196,54,0.52)"; g.lineWidth = 0.28 * k;
  }
  // Subtle warm inner sun-bevels along paving rings
  for (const r of [15.5, 40.0, 52.2, 67.4]) { g.strokeStyle = "rgba(255,255,255,0.48)"; g.lineWidth = 0.14 * k; g.beginPath(); g.arc(C, C, r * k, 0, Math.PI * 2); g.stroke(); }
  // Soft sunlit sheen from the upper left
  const sh = g.createRadialGradient(C - 30 * k, C - 34 * k, 0, C - 30 * k, C - 34 * k, 92 * k);
  sh.addColorStop(0, "rgba(255,252,240,0.22)"); sh.addColorStop(1, "rgba(255,252,240,0)");
  g.globalCompositeOperation = "source-atop"; g.fillStyle = sh; g.fillRect(0, 0, N, N);
  g.globalCompositeOperation = "source-over";
  g.strokeStyle = "rgba(165,125,78,0.65)"; g.lineWidth = 0.45 * k; g.beginPath(); g.arc(C, C, 69.8 * k, 0, Math.PI * 2); g.stroke();
  return c;
};
