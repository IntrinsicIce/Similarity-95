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
  // the purple ring round the petals, with a gold pinstripe
  ring(19.4, 20.8, "#6a3df0");
  g.strokeStyle = "#ffd23f"; g.lineWidth = 0.22 * k; g.beginPath(); g.arc(C, C, 20.3 * k, 0, Math.PI * 2); g.stroke();
  // the centre (under the dais) and its edge
  ring(0, 7, "#7b4dff");
  // light dots: a ring between the lifts, one near the wall
  const dots = (r, n, rad, phase) => { for (let i = 0; i < n; i++) { const a = (i / n) * Math.PI * 2 + phase; const x = C + Math.cos(a) * r * k, y = C + Math.sin(a) * r * k;
    const dg = g.createRadialGradient(x - rad * 0.3, y - rad * 0.3, 0, x, y, rad); dg.addColorStop(0, "#ffffff"); dg.addColorStop(0.7, "#fff4d6"); dg.addColorStop(1, "rgba(255,244,214,0)");
    g.fillStyle = dg; g.beginPath(); g.arc(x, y, rad, 0, Math.PI * 2); g.fill(); } };
  dots(30.5, 48, 0.42 * k, 0); dots(37.6, 72, 0.38 * k, 0.04);
  // a lavender band where the gallery's edge sits above, faint panel lines
  g.strokeStyle = "rgba(255,255,255,0.10)"; g.lineWidth = 0.12 * k;
  for (let s = 0; s < 24; s++) { const a = (s / 24) * Math.PI * 2; g.beginPath(); g.moveTo(C + Math.cos(a) * 21.2 * k, C + Math.sin(a) * 21.2 * k); g.lineTo(C + Math.cos(a) * 40 * k, C + Math.sin(a) * 40 * k); g.stroke(); }
  // gloss: a soft sheen from the upper left
  const sh = g.createRadialGradient(C - 14 * k, C - 16 * k, 0, C - 14 * k, C - 16 * k, 34 * k);
  sh.addColorStop(0, "rgba(255,255,255,0.22)"); sh.addColorStop(1, "rgba(255,255,255,0)");
  g.globalCompositeOperation = "source-atop"; g.fillStyle = sh; g.fillRect(0, 0, N, N);
  // and a dark rim so the edge holds
  g.globalCompositeOperation = "source-over";
  g.strokeStyle = "rgba(40,16,110,0.55)"; g.lineWidth = 0.5 * k; g.beginPath(); g.arc(C, C, 39.7 * k, 0, Math.PI * 2); g.stroke();
  return c;
};
