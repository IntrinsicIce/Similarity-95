// Clue styles (build prompt 15): how the clue word flies to the Core and how
// its score bursts. Each style draws its own sheets (cl<x>_*): real objects
// (a paper plane, a rocket, a coin...) solid in colour, energy as white line
// art and soft glow tinted in the engine. Uses the helpers in sheets.js and
// auras.js (C2, soft, spike, ringAt, around, stream, glowDisc, sphere, rng).

// Paper Plane
SHEETS.clp_plane = () => { const N = 256, c = canvas(N, N), g = c.getContext("2d"); glowDisc(g, 128, 128, 124, 0.3, "255,255,255");
  g.fillStyle = "rgba(40,30,90,0.3)"; g.beginPath(); g.moveTo(236, 132); g.lineTo(26, 76); g.lineTo(96, 140); g.lineTo(60, 210); g.closePath(); g.fill();
  const L = g.createLinearGradient(20, 70, 230, 130); L.addColorStop(0, "#ffffff"); L.addColorStop(1, "#dfe6ff");
  g.fillStyle = L; g.beginPath(); g.moveTo(230, 124); g.lineTo(20, 66); g.lineTo(92, 130); g.closePath(); g.fill();
  const D = g.createLinearGradient(60, 130, 230, 130); D.addColorStop(0, "#b9c4f2"); D.addColorStop(1, "#e8ecff");
  g.fillStyle = D; g.beginPath(); g.moveTo(230, 124); g.lineTo(92, 130); g.lineTo(56, 200); g.closePath(); g.fill();
  g.strokeStyle = "#5b62b8"; g.lineWidth = 5; g.lineJoin = "round"; g.beginPath(); g.moveTo(230, 124); g.lineTo(20, 66); g.lineTo(92, 130); g.lineTo(56, 200); g.closePath(); g.stroke();
  g.beginPath(); g.moveTo(92, 130); g.lineTo(230, 124); g.stroke(); return c; };
SHEETS.clp_scrap = () => { const [c, x] = C2(128); x.fillStyle = "#fff"; x.beginPath(); x.moveTo(30, 40); x.lineTo(98, 30); x.lineTo(90, 96); x.lineTo(36, 90); x.closePath(); x.fill(); x.strokeStyle = "rgba(255,255,255,0.6)"; x.lineWidth = 4; x.beginPath(); x.moveTo(30, 40); x.lineTo(90, 96); x.stroke(); return c; };

// Bubble
SHEETS.clb_bubble = () => { const N = 256, c = canvas(N, N), g = c.getContext("2d");
  const b = g.createRadialGradient(128, 128, 80, 128, 128, 120); b.addColorStop(0, "rgba(200,240,255,0.08)"); b.addColorStop(0.85, "rgba(170,220,255,0.35)"); b.addColorStop(1, "rgba(255,255,255,0.9)");
  g.fillStyle = b; g.beginPath(); g.arc(128, 128, 118, 0, Math.PI * 2); g.fill();
  const rb = g.createLinearGradient(20, 20, 236, 236); rb.addColorStop(0, "rgba(255,120,220,0.35)"); rb.addColorStop(0.5, "rgba(120,255,230,0.25)"); rb.addColorStop(1, "rgba(255,220,120,0.35)");
  g.strokeStyle = rb; g.lineWidth = 10; g.beginPath(); g.arc(128, 128, 112, 0, Math.PI * 2); g.stroke();
  g.fillStyle = "rgba(255,255,255,0.9)"; g.beginPath(); g.ellipse(86, 74, 30, 16, -0.7, 0, Math.PI * 2); g.fill(); g.beginPath(); g.arc(170, 184, 8, 0, Math.PI * 2); g.fill(); return c; };
SHEETS.clb_pop = () => { const [c, x] = C2(512); x.translate(256, 256); ringAt(x, 210, 30, 0.35); ringAt(x, 210, 10, 1); around(x, 16, 236, () => soft(x, 0, 0, 16, 1)); return c; };
SHEETS.clb_drop = () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 30, 0.6); x.fillStyle = "#fff"; x.beginPath(); x.arc(64, 64, 12, 0, Math.PI * 2); x.fill(); return c; };

// Rocket
SHEETS.clr_rocket = () => { const N = 256, c = canvas(N, N), g = c.getContext("2d"); glowDisc(g, 128, 128, 124, 0.25, "255,170,80");
  g.save(); g.translate(128, 128); g.rotate(Math.PI / 2); // nose to the right
  g.fillStyle = "rgba(0,0,0,0.25)"; g.beginPath(); g.ellipse(6, 8, 34, 92, 0, 0, Math.PI * 2); g.fill();
  const body = g.createLinearGradient(-34, 0, 34, 0); body.addColorStop(0, "#ffffff"); body.addColorStop(0.5, "#e8ecf8"); body.addColorStop(1, "#9aa4c8");
  g.fillStyle = body; g.beginPath(); g.moveTo(0, -96); g.bezierCurveTo(40, -60, 34, 40, 26, 70); g.lineTo(-26, 70); g.bezierCurveTo(-34, 40, -40, -60, 0, -96); g.fill();
  g.fillStyle = "#ff3b5c"; g.beginPath(); g.moveTo(0, -96); g.bezierCurveTo(22, -76, 28, -56, 30, -46); g.lineTo(-30, -46); g.bezierCurveTo(-28, -56, -22, -76, 0, -96); g.fill();
  for (const s of [-1, 1]) { g.fillStyle = "#ff3b5c"; g.beginPath(); g.moveTo(s * 26, 30); g.lineTo(s * 56, 84); g.lineTo(s * 24, 70); g.closePath(); g.fill(); }
  g.fillStyle = "#3fa0ff"; g.beginPath(); g.arc(0, -8, 16, 0, Math.PI * 2); g.fill(); g.strokeStyle = "#ffffff"; g.lineWidth = 5; g.stroke();
  g.fillStyle = "rgba(255,255,255,0.8)"; g.beginPath(); g.arc(-5, -13, 5, 0, Math.PI * 2); g.fill();
  g.strokeStyle = "#3a3f66"; g.lineWidth = 4; g.beginPath(); g.moveTo(0, -96); g.bezierCurveTo(40, -60, 34, 40, 26, 70); g.lineTo(-26, 70); g.bezierCurveTo(-34, 40, -40, -60, 0, -96); g.stroke();
  g.restore(); return c; };
SHEETS.clr_flame = () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; x.save(); x.translate(64, 64); x.scale(0.6, 1); soft(x, 0, 0, 56, 0.9); x.restore(); soft(x, 64, 64, 16, 1); return c; };
SHEETS.clr_burst = () => { const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter"; soft(x, 0, 0, 90, 0.8);
  for (let k = 0; k < 28; k++) { const a = k / 28 * Math.PI * 2; spike(x, Math.cos(a) * 60, Math.sin(a) * 60, a, 180, 16, 0.9); soft(x, Math.cos(a) * 230, Math.sin(a) * 230, 10, 1); } return c; };

// Lightning
SHEETS.cll_bolt = () => { const [c, x] = stream(); const g = x.createLinearGradient(0, 0, 0, 128); g.addColorStop(0.3, "rgba(255,255,255,0)"); g.addColorStop(0.5, "rgba(255,255,255,1)"); g.addColorStop(0.7, "rgba(255,255,255,0)"); x.fillStyle = g; x.fillRect(0, 0, 512, 128); x.fillStyle = "#fff"; x.fillRect(0, 58, 512, 12); return c; };
SHEETS.cll_flash = () => { const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter"; soft(x, 0, 0, 250, 0.7); soft(x, 0, 0, 80, 1);
  for (let k = 0; k < 8; k++) { const a = k / 8 * Math.PI * 2 + 0.2; let px = 0, py = 0; x.strokeStyle = "rgba(255,255,255,0.9)"; x.lineWidth = 8; x.beginPath(); x.moveTo(0, 0);
    for (let s = 0; s < 5; s++) { px += Math.cos(a) * 40 + (s % 2 ? 14 : -14) * Math.sin(a); py += Math.sin(a) * 40 - (s % 2 ? 14 : -14) * Math.cos(a); x.lineTo(px, py); } x.stroke(); } return c; };

// Butterfly
SHEETS.clf_wing = () => { const N = 256, c = canvas(N, N), g = c.getContext("2d"); glowDisc(g, 128, 128, 124, 0.3, "120,220,255");
  for (const s of [-1, 1]) { const W = g.createLinearGradient(128, 60, 128 + s * 110, 180); W.addColorStop(0, "#3fe0ff"); W.addColorStop(0.6, "#8a5cff"); W.addColorStop(1, "#ff4fa8");
    g.fillStyle = W; g.beginPath(); g.moveTo(128, 120); g.bezierCurveTo(128 + s * 60, 20, 128 + s * 130, 40, 128 + s * 104, 120); g.bezierCurveTo(128 + s * 120, 170, 128 + s * 70, 220, 128, 140); g.closePath(); g.fill();
    g.strokeStyle = "#2a1660"; g.lineWidth = 5; g.stroke();
    g.fillStyle = "rgba(255,255,255,0.85)"; g.beginPath(); g.arc(128 + s * 70, 86, 12, 0, Math.PI * 2); g.fill(); g.beginPath(); g.arc(128 + s * 62, 160, 9, 0, Math.PI * 2); g.fill(); }
  g.fillStyle = "#2a1660"; g.beginPath(); g.ellipse(128, 130, 9, 40, 0, 0, Math.PI * 2); g.fill();
  g.strokeStyle = "#2a1660"; g.lineWidth = 4; g.beginPath(); g.moveTo(124, 94); g.quadraticCurveTo(110, 64, 100, 58); g.moveTo(132, 94); g.quadraticCurveTo(146, 64, 156, 58); g.stroke(); return c; };
SHEETS.clf_scatter = () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 24, 0.7); x.fillStyle = "#fff"; x.beginPath(); x.moveTo(64, 30); x.quadraticCurveTo(84, 54, 64, 98); x.quadraticCurveTo(44, 54, 64, 30); x.fill(); return c; };

// Comet
SHEETS.clc_head = () => { const N = 256, c = canvas(N, N), g = c.getContext("2d"); glowDisc(g, 150, 128, 104, 0.5, "140,200,255");
  sphere(g, 150, 128, 46, { deep: "#2a5cff", mid: "#6aa8ff", light: "#cfe6ff", hot: "#ffffff", rim: "#ffffff", edge: "#1a2a8a" }); return c; };
SHEETS.clc_tail = () => { const [c, x] = stream(); const g = x.createLinearGradient(0, 0, 0, 128); g.addColorStop(0, "rgba(255,255,255,0)"); g.addColorStop(0.5, "rgba(255,255,255,1)"); g.addColorStop(1, "rgba(255,255,255,0)"); x.fillStyle = g; x.fillRect(0, 0, 512, 128);
  const r = rng(321); x.globalCompositeOperation = "lighter"; for (let k = 0; k < 30; k++) soft(x, r() * 512, 64 + (r() - 0.5) * 60, 3 + r() * 6, 1); return c; };
SHEETS.clc_crater = () => { const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter"; ringAt(x, 200, 50, 0.3); ringAt(x, 200, 16, 1);
  around(x, 12, 200, () => { spike(x, 0, 0, -Math.PI / 2, 50, 14, 0.9); }); soft(x, 0, 0, 120, 0.5); return c; };

// Neon Sign
SHEETS.cln_frame = () => { const W = 512, H = 160, c = canvas(W, H), x = c.getContext("2d");
  for (const [w, a] of [[26, 0.18], [12, 0.45], [5, 1]]) { x.strokeStyle = `rgba(255,255,255,${a})`; x.lineWidth = w; x.beginPath(); x.roundRect(20, 20, W - 40, H - 40, 34); x.stroke(); }
  for (const px of [52, W - 52]) { x.fillStyle = "#fff"; x.beginPath(); x.arc(px, H / 2, 7, 0, Math.PI * 2); x.fill(); } return c; };
SHEETS.cln_glow = () => { const [c, x] = C2(256); x.globalCompositeOperation = "lighter"; x.save(); x.translate(128, 128); x.scale(1.6, 0.6); soft(x, 0, 0, 78, 0.9); x.restore(); return c; };

// Gold Coin
SHEETS.clg_coin = () => { const N = 256, c = canvas(N, N), g = c.getContext("2d"); glowDisc(g, 128, 128, 124, 0.3, "255,200,60");
  g.fillStyle = "rgba(120,70,0,0.35)"; g.beginPath(); g.arc(136, 138, 84, 0, Math.PI * 2); g.fill();
  const b = g.createRadialGradient(100, 96, 10, 128, 128, 86); b.addColorStop(0, "#fff7c8"); b.addColorStop(0.55, "#ffc93a"); b.addColorStop(1, "#c4860a");
  g.fillStyle = b; g.beginPath(); g.arc(128, 128, 84, 0, Math.PI * 2); g.fill();
  g.strokeStyle = "#a06a06"; g.lineWidth = 6; g.beginPath(); g.arc(128, 128, 84, 0, Math.PI * 2); g.stroke(); g.lineWidth = 4; g.beginPath(); g.arc(128, 128, 66, 0, Math.PI * 2); g.stroke();
  // a speech bubble stamped in the middle (a clue), raised: shadow, then face
  const bubble = (dx, dy, col) => { g.fillStyle = col; g.beginPath(); g.roundRect(92 + dx, 98 + dy, 72, 48, 16); g.fill(); g.beginPath(); g.moveTo(104 + dx, 140 + dy); g.lineTo(98 + dx, 164 + dy); g.lineTo(122 + dx, 144 + dy); g.closePath(); g.fill(); };
  bubble(3, 4, "#a06a06"); bubble(0, 0, "#ffe38a");
  g.fillStyle = "#c4860a"; for (const px of [110, 128, 146]) { g.beginPath(); g.arc(px, 122, 5, 0, Math.PI * 2); g.fill(); } return c; };
SHEETS.clg_glint = () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 20, 0.8); for (const a of [0, Math.PI / 2, Math.PI, -Math.PI / 2]) spike(x, 64, 64, a, 56, 7, 1); return c; };

// Firework
SHEETS.clw_shell = () => { const N = 256, c = canvas(N, N), g = c.getContext("2d"); glowDisc(g, 128, 128, 120, 0.4, "255,150,90");
  sphere(g, 128, 128, 40, { deep: "#c0123a", mid: "#ff3b5c", light: "#ffb0bc", hot: "#ffffff", rim: "#ffd0d8", edge: "#600010" });
  g.strokeStyle = "#ffd23f"; g.lineWidth = 6; g.beginPath(); g.arc(128, 128, 40, -0.4, 0.4); g.stroke(); g.beginPath(); g.arc(128, 128, 40, Math.PI - 0.4, Math.PI + 0.4); g.stroke(); return c; };
SHEETS.clw_spark = () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 26, 0.7); spike(x, 64, 64, Math.PI / 2, 56, 8, 0.9); soft(x, 64, 64, 8, 1); return c; };
SHEETS.clw_burst = () => { const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter";
  for (let ring = 0; ring < 2; ring++) for (let k = 0; k < 20; k++) { const a = k / 20 * Math.PI * 2 + ring * 0.16; for (let t = 0.25; t < 1; t += 0.08) soft(x, Math.cos(a) * t * (ring ? 150 : 236), Math.sin(a) * t * (ring ? 150 : 236), 4 + t * 7, 0.8 * (1 - t * 0.5)); }
  soft(x, 0, 0, 60, 0.9); return c; };
