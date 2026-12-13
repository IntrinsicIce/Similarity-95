// The Core's own effect sheets (cfx_), drawn to the graphics standard in
// CLAUDE.md: white line art and soft glow on alpha, tinted in the engine;
// bold shapes for anything on the floor or seen from the gallery. Nothing
// here is shared with an aura, skin or clue style.
// The steady layers: a filled pool under a bold segment well on the dais,
// a hex spark for the shimmer shell, a halo glow, the feeding column, an
// orbiting light orb and its trail.
SHEETS.cfx_pool = () => { const [c, x] = C2(1024); x.translate(512, 512); soft(x, 0, 0, 500, 0.95);
  around(x, 8, 300, () => { x.save(); x.scale(0.7, 1); soft(x, 0, 0, 200, 0.5); x.restore(); }); soft(x, 0, 0, 260, 0.6); return c; };
SHEETS.cfx_well = () => { const [c, x] = C2(1024); x.translate(512, 512);
  // three glowing beveled segment rings like the Core's own lights + fine orbital ticks
  for (const [rad, n, w, h] of [[460, 36, 48, 36], [360, 24, 54, 32], [250, 16, 58, 30]]) {
    around(x, n, rad, () => { soft(x, 0, 0, w * 0.72, 0.35); x.fillStyle = "rgba(255,255,255,0.96)"; x.beginPath(); x.roundRect(-w / 2, -h / 2, w, h, 10); x.fill(); });
  }
  ringAt(x, 412, 12, 0.85); ringAt(x, 306, 9, 0.75, [32, 18]); ringAt(x, 496, 16, 1); ringAt(x, 192, 8, 0.7);
  around(x, 8, 145, () => { x.fillStyle = "rgba(255,255,255,0.94)"; x.beginPath(); x.moveTo(0, -68); x.lineTo(20, 0); x.lineTo(0, 68); x.lineTo(-20, 0); x.closePath(); x.fill(); });
  soft(x, 0, 0, 145, 0.95); return c; };
SHEETS.cfx_spark = () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 30, 0.7);
  for (let k = 0; k < 6; k++) spike(x, 64, 64, k * Math.PI / 3 + Math.PI / 6, k % 2 ? 44 : 60, 7, 1); soft(x, 64, 64, 12, 1); return c; };
SHEETS.cfx_glow = () => { const [c, x] = C2(256); x.translate(128, 128); x.globalCompositeOperation = "lighter"; soft(x, 0, 0, 126, 0.8); ringAt(x, 92, 18, 0.25); soft(x, 0, 0, 40, 0.8); return c; };
SHEETS.cfx_column = () => { const [c, x] = stream(); const r = rng(1203); bandGlow(x, 0.35); x.globalCompositeOperation = "lighter";
  // two helical strands, tileable along the length
  for (const ph of [0, Math.PI]) for (let t = 0; t <= 512; t += 4) { const y = 64 + Math.sin(t / 512 * Math.PI * 4 + ph) * 34; soft(x, t, y, 9, 0.9); }
  for (let k = 0; k < 30; k++) soft(x, r() * 512, 64 + (r() - 0.5) * 70, 3 + r() * 5, 1); return c; };
SHEETS.cfx_orb = () => { const [c, x] = C2(256); x.translate(128, 128); x.globalCompositeOperation = "lighter"; soft(x, 0, 0, 124, 0.55); soft(x, 0, 0, 50, 1);
  x.save(); x.scale(1, 0.42); around(x, 12, 96, () => { x.fillStyle = "rgba(255,255,255,0.95)"; x.beginPath(); x.roundRect(-11, -8, 22, 16, 5); x.fill(); }); x.restore(); soft(x, 0, 0, 24, 1); return c; };
SHEETS.cfx_trail = () => { const [c, x] = stream(); const r = rng(1207); const g = x.createLinearGradient(0, 0, 0, 128); g.addColorStop(0.2, "rgba(255,255,255,0)"); g.addColorStop(0.5, "rgba(255,255,255,0.85)"); g.addColorStop(0.8, "rgba(255,255,255,0)"); x.fillStyle = g; x.fillRect(0, 0, 512, 128);
  x.globalCompositeOperation = "lighter"; for (let k = 0; k < 16; k++) { const px = k * 32 + r() * 10; x.fillStyle = "rgba(255,255,255,0.9)"; x.beginPath(); x.moveTo(px, 50); x.lineTo(px + 10, 64); x.lineTo(px, 78); x.lineTo(px - 10, 64); x.closePath(); x.fill(); } return c; };
// The 95% flare: a ring closing in, a crushing flash, the shaft up the oculus,
// a shockwave across the floor, sparks falling down the shaft.
SHEETS.cfx_close = () => { const [c, x] = C2(512); x.translate(256, 256); ringAt(x, 226, 22, 1); ringAt(x, 226, 60, 0.22);
  around(x, 16, 190, () => { x.fillStyle = "rgba(255,255,255,0.95)"; x.beginPath(); x.moveTo(-16, -14); x.lineTo(0, 10); x.lineTo(16, -14); x.lineTo(0, -4); x.closePath(); x.fill(); }); return c; };
SHEETS.cfx_flash = () => { const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter"; soft(x, 0, 0, 252, 0.7);
  for (let k = 0; k < 24; k++) spike(x, 0, 0, k / 24 * Math.PI * 2, k % 3 === 0 ? 252 : (k % 2 ? 185 : 135), k % 3 === 0 ? 38 : 20, 1);
  ringAt(x, 120, 16, 0.55); soft(x, 0, 0, 96, 1); return c; };
SHEETS.cfx_shaft = () => { const [c, x] = stream(); const r = rng(1211); bandGlow(x, 0.48); x.globalCompositeOperation = "lighter";
  const g = x.createLinearGradient(0, 0, 0, 128); g.addColorStop(0.3, "rgba(255,255,255,0)"); g.addColorStop(0.5, "rgba(255,255,255,1)"); g.addColorStop(0.7, "rgba(255,255,255,0)"); x.fillStyle = g; x.fillRect(0, 0, 512, 128);
  for (let k = 0; k < 40; k++) { const px = r() * 512, py = 64 + (r() - 0.5) * 90; x.fillStyle = "rgba(255,255,255,0.8)"; x.fillRect(px, py - 2, 40 + r() * 80, 4); } return c; };
SHEETS.cfx_shock = () => { const [c, x] = C2(1024); x.translate(512, 512); ringAt(x, 470, 60, 0.3); ringAt(x, 470, 26, 1); ringAt(x, 420, 10, 0.6);
  const r = rng(1213); around(x, 40, 470, () => { const l = 30 + r() * 50; x.fillStyle = "rgba(255,255,255,0.9)"; x.beginPath(); x.moveTo(-8, 0); x.lineTo(0, -l); x.lineTo(8, 0); x.closePath(); x.fill(); }); return c; };
SHEETS.cfx_fall = () => { const [c, x] = C2(64, 256); x.globalCompositeOperation = "lighter"; const g = x.createLinearGradient(0, 0, 0, 256); g.addColorStop(0, "rgba(255,255,255,0)"); g.addColorStop(0.8, "rgba(255,255,255,0.9)"); g.addColorStop(1, "rgba(255,255,255,1)"); x.fillStyle = g; x.beginPath(); x.roundRect(24, 0, 16, 256, 8); x.fill(); soft(x, 32, 236, 18, 1); return c; };
