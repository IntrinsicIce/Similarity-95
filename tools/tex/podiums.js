// Podium skins (build prompt 15): one 512 px surface per skin, drawn to the
// texture standard (a palette, light from the upper left, a gradient body,
// gloss, a dark edge; clean, no grime). Each covers a lectern face once
// (Texture, 3.2 studs a tile) and the lift's top. The top tiers' signature
// effects get sheets of their own (pfx_<skin>_*): white energy art tinted in
// the engine, and solid objects (a coin, a crown) drawn in colour.
// Uses canvas/rng from sheets.js and soft/spike/ringAt/around/sphere/rr from
// auras.js.

function surface(top, bottom) { const [c, x] = C2(512); const g = x.createLinearGradient(0, 0, 512, 512); g.addColorStop(0, top); g.addColorStop(1, bottom); x.fillStyle = g; x.fillRect(0, 0, 512, 512); return [c, x]; }
function finish(x, gloss = 0.28, edge = "rgba(20,8,40,0.45)") {
  // gloss from the upper left, a darker lower right, a soft dark edge
  const s = x.createRadialGradient(130, 110, 0, 130, 110, 420); s.addColorStop(0, `rgba(255,255,255,${gloss})`); s.addColorStop(1, "rgba(255,255,255,0)"); x.fillStyle = s; x.fillRect(0, 0, 512, 512);
  const d = x.createLinearGradient(0, 0, 512, 512); d.addColorStop(0.55, "rgba(0,0,0,0)"); d.addColorStop(1, "rgba(0,0,0,0.18)"); x.fillStyle = d; x.fillRect(0, 0, 512, 512);
  x.strokeStyle = edge; x.lineWidth = 10; x.strokeRect(5, 5, 502, 502);
  x.strokeStyle = "rgba(255,255,255,0.35)"; x.lineWidth = 3; x.strokeRect(12, 12, 488, 488);
}
function dome(x, cx, cy, r, base, light, dark) {
  // a small raised shape: drop shadow, gradient body, rim, highlight
  x.fillStyle = "rgba(0,0,0,0.18)"; x.beginPath(); x.arc(cx + r * 0.12, cy + r * 0.16, r, 0, Math.PI * 2); x.fill();
  const g = x.createRadialGradient(cx - r * 0.35, cy - r * 0.4, r * 0.1, cx, cy, r); g.addColorStop(0, light); g.addColorStop(0.6, base); g.addColorStop(1, dark);
  x.fillStyle = g; x.beginPath(); x.arc(cx, cy, r, 0, Math.PI * 2); x.fill();
  x.fillStyle = "rgba(255,255,255,0.75)"; x.beginPath(); x.ellipse(cx - r * 0.35, cy - r * 0.42, r * 0.28, r * 0.16, -0.6, 0, Math.PI * 2); x.fill();
}

SHEETS.pod_bubblegum = () => { const [c, x] = surface("#ff8fd0", "#ff4fa8"); const r = rng(301);
  for (let k = 0; k < 26; k++) { const R = 14 + r() * 30; dome(x, 30 + r() * 452, 30 + r() * 452, R, "#ffd1ea", "#ffffff", "#ff9fd2"); }
  finish(x); return c; };

SHEETS.pod_candy_stripe = () => { const [c, x] = surface("#ffffff", "#ffe8ee");
  x.save(); x.translate(256, 256); x.rotate(-Math.PI / 4);
  for (let k = -12; k < 12; k++) { const g = x.createLinearGradient(k * 64, 0, k * 64 + 32, 0); g.addColorStop(0, "#ff3b5c"); g.addColorStop(0.5, "#ff6b82"); g.addColorStop(1, "#e0213f"); x.fillStyle = g; x.fillRect(k * 64, -400, 32, 800);
    x.fillStyle = "rgba(255,255,255,0.35)"; x.fillRect(k * 64 + 4, -400, 4, 800); }
  x.restore(); finish(x, 0.32); return c; };

SHEETS.pod_ocean = () => { const [c, x] = surface("#2a7dff", "#0b3a9a");
  for (let row = 0; row < 7; row++) { const y = 40 + row * 72; const g = x.createLinearGradient(0, y - 20, 0, y + 30); g.addColorStop(0, "#5fb4ff"); g.addColorStop(1, "rgba(30,90,220,0)"); x.fillStyle = g;
    x.beginPath(); x.moveTo(0, y + 30); for (let px = 0; px <= 512; px += 8) x.lineTo(px, y + Math.sin(px / 40 + row) * 12); x.lineTo(512, y + 30); x.closePath(); x.fill();
    x.strokeStyle = "rgba(255,255,255,0.9)"; x.lineWidth = 6; x.lineCap = "round"; x.beginPath(); for (let px = 0; px <= 512; px += 8) x[px ? "lineTo" : "moveTo"](px, y + Math.sin(px / 40 + row) * 12); x.stroke(); }
  finish(x, 0.25); return c; };

SHEETS.pod_retro_arcade = () => { const [c, x] = surface("#1d1450", "#0c0830"); const P = 16;
  const sprites = [["01100110", "11111111", "11111111", "01111110", "00111100", "00011000"], ["00011000", "00111100", "11111111", "01111110", "00100100", "01000010"], ["00111100", "01111110", "11011011", "11111111", "01111110", "00111100"]];
  const cols = ["#ff4fa8", "#ffd23f", "#3fe0ff"]; const r = rng(305);
  for (let k = 0; k < 9; k++) { const s = sprites[k % 3], ox = 40 + (k % 3) * 160 + r() * 20, oy = 50 + Math.floor(k / 3) * 150 + r() * 20;
    s.forEach((line, j) => [...line].forEach((ch, i) => { if (ch === "1") { x.fillStyle = cols[k % 3]; x.fillRect(ox + i * P * 0.6, oy + j * P * 0.6, P * 0.6 - 1, P * 0.6 - 1); x.fillStyle = "rgba(255,255,255,0.35)"; x.fillRect(ox + i * P * 0.6, oy + j * P * 0.6, P * 0.6 - 1, 2); } })); }
  for (let y = 0; y < 512; y += 6) { x.fillStyle = "rgba(255,255,255,0.04)"; x.fillRect(0, y, 512, 2); }
  x.strokeStyle = "#ff4fa8"; x.lineWidth = 8; x.strokeRect(20, 20, 472, 472); finish(x, 0.18); return c; };

SHEETS.pod_neon_grid = () => { const [c, x] = surface("#120a24", "#05030c");
  for (let k = 0; k <= 8; k++) { const v = k * 64;
    for (const [w, a] of [[14, 0.15], [6, 0.4], [2, 1]]) { x.strokeStyle = k % 2 ? `rgba(63,224,255,${a})` : `rgba(255,79,168,${a})`; x.lineWidth = w; x.beginPath(); x.moveTo(v, 0); x.lineTo(v, 512); x.moveTo(0, v); x.lineTo(512, v); x.stroke(); } }
  finish(x, 0.12); return c; };

SHEETS.pod_frost = () => { const [c, x] = surface("#e8f6ff", "#9fd2f5"); const r = rng(307);
  const flake = (cx, cy, R) => { x.save(); x.translate(cx, cy); x.strokeStyle = "rgba(255,255,255,0.95)"; x.lineWidth = Math.max(2, R / 9); x.lineCap = "round";
    for (let k = 0; k < 6; k++) { x.rotate(Math.PI / 3); x.beginPath(); x.moveTo(0, 0); x.lineTo(0, -R); x.moveTo(0, -R * 0.55); x.lineTo(R * 0.25, -R * 0.8); x.moveTo(0, -R * 0.55); x.lineTo(-R * 0.25, -R * 0.8); x.stroke(); } x.restore(); };
  for (let k = 0; k < 14; k++) { const R = 14 + r() * 34; const px = 30 + r() * 452, py = 30 + r() * 452; x.save(); x.shadowColor = "rgba(80,150,220,0.6)"; x.shadowBlur = 8; flake(px, py, R); x.restore(); }
  finish(x, 0.4, "rgba(60,120,190,0.4)"); return c; };

SHEETS.pod_lava = () => { const [c, x] = surface("#3a3240", "#15111a"); const r = rng(309);
  // smooth rock plates, then glowing veins between them
  for (let k = 0; k < 18; k++) { const px = r() * 512, py = r() * 512, R = 50 + r() * 60; const g = x.createRadialGradient(px - R * 0.3, py - R * 0.3, 0, px, py, R); g.addColorStop(0, "rgba(90,80,100,0.6)"); g.addColorStop(1, "rgba(30,25,35,0)"); x.fillStyle = g; x.fillRect(px - R, py - R, R * 2, R * 2); }
  const vein = (px, py) => { const pts = [[px, py]]; for (let k = 0; k < 7; k++) { const [a, b] = pts[pts.length - 1]; pts.push([a + (r() - 0.5) * 120, b + 40 + r() * 40]); }
    for (const [w, col] of [[22, "rgba(255,90,0,0.25)"], [10, "#ff6a00"], [4, "#ffd27a"]]) { x.strokeStyle = col; x.lineWidth = w; x.lineJoin = "round"; x.lineCap = "round"; x.beginPath(); pts.forEach(([a, b], i) => x[i ? "lineTo" : "moveTo"](a, b)); x.stroke(); } };
  for (let k = 0; k < 5; k++) vein(40 + k * 100 + r() * 30, -20);
  finish(x, 0.15); return c; };

SHEETS.pod_galaxy = () => { const [c, x] = surface("#3a1a8a", "#0a0630"); const r = rng(311);
  x.globalCompositeOperation = "lighter";
  for (let arm = 0; arm < 3; arm++) for (let t = 0; t < 1; t += 0.006) { const a = arm * 2.09 + t * 7, d = 20 + t * 300; soft(x, 256 + Math.cos(a) * d, 256 + Math.sin(a) * d * 0.8, 18 + t * 30, 0.06); }
  const g = x.createRadialGradient(256, 256, 0, 256, 256, 120); g.addColorStop(0, "rgba(255,180,240,0.5)"); g.addColorStop(1, "rgba(120,60,255,0)"); x.fillStyle = g; x.fillRect(0, 0, 512, 512);
  for (let k = 0; k < 160; k++) soft(x, r() * 512, r() * 512, 1 + r() * 3, 1);
  for (let k = 0; k < 8; k++) { const px = r() * 512, py = r() * 512; spike(x, px, py, 0, 18, 3, 0.9); spike(x, px, py, Math.PI, 18, 3, 0.9); spike(x, px, py, Math.PI / 2, 18, 3, 0.9); spike(x, px, py, -Math.PI / 2, 18, 3, 0.9); }
  x.globalCompositeOperation = "source-over"; finish(x, 0.15); return c; };

SHEETS.pod_gold_rush = () => { const [c, x] = surface("#ffe27a", "#c98a10");
  for (let k = 0; k < 12; k++) { const g = x.createLinearGradient(0, k * 48, 512, k * 48 + 30); g.addColorStop(0, "rgba(255,255,255,0.0)"); g.addColorStop(0.5, "rgba(255,250,220,0.18)"); g.addColorStop(1, "rgba(255,255,255,0)"); x.fillStyle = g; x.fillRect(0, k * 48, 512, 6); }
  const gem = (cx, cy, R, col, light) => { x.save(); x.translate(cx, cy); x.fillStyle = "rgba(90,50,0,0.35)"; x.beginPath(); x.arc(4, 6, R * 1.15, 0, Math.PI * 2); x.fill();
    x.fillStyle = "#b07a10"; x.beginPath(); x.arc(0, 0, R * 1.15, 0, Math.PI * 2); x.fill();
    const pts = []; for (let k = 0; k < 8; k++) { const a = k / 8 * Math.PI * 2; pts.push([Math.cos(a) * R, Math.sin(a) * R]); }
    pts.forEach(([a, b], k) => { const [a2, b2] = pts[(k + 1) % 8]; x.fillStyle = k < 3 || k > 6 ? light : col; x.beginPath(); x.moveTo(0, 0); x.lineTo(a, b); x.lineTo(a2, b2); x.closePath(); x.fill(); });
    x.fillStyle = "rgba(255,255,255,0.8)"; x.beginPath(); x.arc(-R * 0.3, -R * 0.35, R * 0.18, 0, Math.PI * 2); x.fill(); x.restore(); };
  const spots = [[110, 120, "#e8203a", "#ff8a9a"], [400, 130, "#1fa8ff", "#9adcff"], [256, 256, "#20c060", "#9af0b8"], [120, 400, "#9a40ff", "#d3a8ff"], [400, 400, "#e8203a", "#ff8a9a"]];
  for (const [a, b, col, light] of spots) gem(a, b, 34, col, light);
  finish(x, 0.4, "rgba(120,70,0,0.55)"); return c; };

SHEETS.pod_royal = () => { const [c, x] = surface("#c0123a", "#5a0418");
  // velvet sheen, a gold filigree border and a crest
  for (let k = 0; k < 40; k++) { x.strokeStyle = "rgba(255,120,150,0.05)"; x.lineWidth = 8; x.beginPath(); x.moveTo(0, k * 14); x.lineTo(512, k * 14 + 40); x.stroke(); }
  x.strokeStyle = "#ffcf4a"; x.lineWidth = 10; x.strokeRect(34, 34, 444, 444); x.lineWidth = 3; x.strokeRect(50, 50, 412, 412);
  for (const [cx, cy] of [[34, 34], [478, 34], [34, 478], [478, 478]]) dome(x, cx, cy, 16, "#ffcf4a", "#fff3c0", "#b07a10");
  // the crest: a shield with a chevron and a star
  x.save(); x.translate(256, 250); x.fillStyle = "rgba(60,0,10,0.4)"; x.beginPath(); x.moveTo(-90, -100 + 8); x.lineTo(98, -92); x.lineTo(98, 20); x.quadraticCurveTo(98, 110, 8, 150); x.quadraticCurveTo(-82, 110, -82, 20); x.closePath(); x.fill();
  const sg = x.createLinearGradient(-90, -100, 90, 140); sg.addColorStop(0, "#fff0b0"); sg.addColorStop(0.5, "#ffcf4a"); sg.addColorStop(1, "#b07a10");
  x.fillStyle = sg; x.beginPath(); x.moveTo(-90, -100); x.lineTo(90, -100); x.lineTo(90, 12); x.quadraticCurveTo(90, 100, 0, 140); x.quadraticCurveTo(-90, 100, -90, 12); x.closePath(); x.fill();
  x.fillStyle = "#8a0a24"; x.beginPath(); x.moveTo(-70, 10); x.lineTo(0, -40); x.lineTo(70, 10); x.lineTo(70, 40); x.lineTo(0, -10); x.lineTo(-70, 40); x.closePath(); x.fill();
  x.fillStyle = "#8a0a24"; x.beginPath(); for (let k = 0; k < 10; k++) { const a = -Math.PI / 2 + k * Math.PI / 5, R = k % 2 ? 12 : 28; x.lineTo(Math.cos(a) * R, 70 + Math.sin(a) * R); } x.closePath(); x.fill(); x.restore();
  finish(x, 0.22, "rgba(40,0,10,0.6)"); return c; };

SHEETS.pod_vip_podium = () => { const [c, x] = surface("#2a2a34", "#050508");
  // black glass: a cool reflection band, gold lines and the VIP crest
  const r = x.createLinearGradient(0, 0, 512, 512); r.addColorStop(0.2, "rgba(255,255,255,0)"); r.addColorStop(0.32, "rgba(255,255,255,0.14)"); r.addColorStop(0.38, "rgba(255,255,255,0)"); x.fillStyle = r; x.fillRect(0, 0, 512, 512);
  x.strokeStyle = "#ffcf4a"; x.lineWidth = 6; x.strokeRect(30, 30, 452, 452);
  for (const y of [120, 392]) { x.lineWidth = 3; x.beginPath(); x.moveTo(60, y); x.lineTo(452, y); x.stroke(); }
  x.save(); x.translate(256, 256); const g = x.createLinearGradient(-120, -60, 120, 60); g.addColorStop(0, "#fff3c0"); g.addColorStop(0.5, "#ffcf4a"); g.addColorStop(1, "#b07a10");
  x.fillStyle = "rgba(0,0,0,0.5)"; x.font = "900 150px Rubik"; x.textAlign = "center"; x.textBaseline = "middle"; x.fillText("VIP", 6, 10);
  x.fillStyle = g; x.fillText("VIP", 0, 0); x.lineWidth = 4; x.strokeStyle = "#7a5000"; x.strokeText("VIP", 0, 0); x.restore();
  finish(x, 0.12, "rgba(0,0,0,0.6)"); return c; };

// ---- signature effects (each skin's own sheets)
SHEETS.pfx_lava_ember = () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 70, 30, 0.7); spike(x, 64, 70, -Math.PI / 2, 60, 12, 0.9); soft(x, 64, 70, 10, 1); return c; };
SHEETS.pfx_lava_glow = () => { const [c, x] = C2(256); soft(x, 128, 128, 126, 0.9); return c; };
SHEETS.pfx_galaxy_star = () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 34, 0.6); for (const a of [0, Math.PI / 2, Math.PI, -Math.PI / 2]) spike(x, 64, 64, a, 60, 8, 1); soft(x, 64, 64, 8, 1); return c; };
SHEETS.pfx_galaxy_dust = () => { const [c, x] = C2(256); const r = rng(313); x.globalCompositeOperation = "lighter"; soft(x, 128, 128, 120, 0.35); for (let k = 0; k < 30; k++) soft(x, 128 + (r() - 0.5) * 180, 128 + (r() - 0.5) * 180, 3 + r() * 5, 1); return c; };
SHEETS.pfx_gold_coin = () => { const N = 256, c = canvas(N, N), g = c.getContext("2d"); glowDisc(g, 128, 128, 126, 0.35, "255,210,80");
  dome(g, 128, 128, 80, "#ffcf3a", "#fff6c0", "#b8800c"); g.strokeStyle = "#9a6a08"; g.lineWidth = 7; g.beginPath(); g.arc(128, 128, 62, 0, Math.PI * 2); g.stroke();
  g.fillStyle = "#b8800c"; g.beginPath(); for (let k = 0; k < 10; k++) { const a = -Math.PI / 2 + k * Math.PI / 5, R = k % 2 ? 18 : 40; g.lineTo(128 + Math.cos(a) * R, 128 + Math.sin(a) * R); } g.closePath(); g.fill(); return c; };
SHEETS.pfx_gold_glint = () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 22, 0.8); spike(x, 64, 64, Math.PI / 4, 58, 6, 1); spike(x, 64, 64, -3 * Math.PI / 4, 58, 6, 1); spike(x, 64, 64, -Math.PI / 4, 40, 5, 0.8); spike(x, 64, 64, 3 * Math.PI / 4, 40, 5, 0.8); return c; };
SHEETS.pfx_royal_crown = () => { const N = 512, c = canvas(N, N), g = c.getContext("2d"); glowDisc(g, 256, 270, 250, 0.35, "255,210,90");
  const body = g.createLinearGradient(0, 160, 0, 380); body.addColorStop(0, "#fff3b8"); body.addColorStop(0.45, "#ffcf3a"); body.addColorStop(1, "#b07a0c");
  g.fillStyle = "rgba(90,50,0,0.35)"; g.beginPath(); g.moveTo(120, 370); g.lineTo(100, 180); g.lineTo(180, 260); g.lineTo(256, 140); g.lineTo(332, 260); g.lineTo(412, 180); g.lineTo(392, 370); g.closePath(); g.fill();
  g.fillStyle = body; g.beginPath(); g.moveTo(112, 360); g.lineTo(92, 170); g.lineTo(176, 250); g.lineTo(256, 128); g.lineTo(336, 250); g.lineTo(420, 170); g.lineTo(400, 360); g.closePath(); g.fill();
  g.strokeStyle = "#8a5a06"; g.lineWidth = 8; g.stroke();
  g.fillStyle = "#b07a0c"; g.fillRect(112, 330, 288, 34); g.fillStyle = "rgba(255,255,255,0.35)"; g.fillRect(118, 334, 276, 6);
  for (const [cx, cy, col] of [[92, 170, "#e8203a"], [256, 128, "#1fa8ff"], [420, 170, "#e8203a"]]) dome(g, cx, cy, 20, col, "#ffffff", "#600010");
  for (const [cx, col] of [[176, "#20c060"], [256, "#e8203a"], [336, "#20c060"]]) dome(g, cx, 300, 18, col, "#ffffff", "#004020");
  return c; };
SHEETS.pfx_royal_sparkle = () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 26, 0.6); spike(x, 64, 64, 0, 60, 7, 1); spike(x, 64, 64, Math.PI, 60, 7, 1); spike(x, 64, 64, Math.PI / 2, 36, 6, 1); spike(x, 64, 64, -Math.PI / 2, 36, 6, 1); return c; };
SHEETS.pfx_vip_beam = () => { const [c, x] = stream(); const g = x.createLinearGradient(0, 0, 0, 128); g.addColorStop(0, "rgba(255,255,255,0)"); g.addColorStop(0.5, "rgba(255,255,255,0.9)"); g.addColorStop(1, "rgba(255,255,255,0)"); x.fillStyle = g; x.fillRect(0, 0, 512, 128);
  const r = rng(317); x.globalCompositeOperation = "lighter"; for (let k = 0; k < 24; k++) soft(x, r() * 512, 64 + (r() - 0.5) * 50, 3 + r() * 5, 0.8); return c; };
SHEETS.pfx_vip_glint = () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 30, 0.7); for (let k = 0; k < 6; k++) spike(x, 64, 64, k * Math.PI / 3, 58, 5, 0.9); soft(x, 64, 64, 9, 1); return c; };
