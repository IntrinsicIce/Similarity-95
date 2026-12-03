// The lobby pads' own effect sheets (lpd_), drawn to the graphics standard in
// CLAUDE.md: white line art and soft glow on alpha, tinted in the engine in
// each pad's colour; bold, filled shapes (players see them from across the
// Atrium). Nothing here is shared with the Core, an aura, a skin or a style.
// A filled pool under the pad's bright ring, a chevron ring that points in
// (step on!), a rising mote, the launch column, the countdown pulse, a soft
// glow and the launch flash.
SHEETS.lpd_pool = () => { const [c, x] = C2(1024); x.translate(512, 512); soft(x, 0, 0, 505, 1); soft(x, 0, 0, 330, 0.7); return c; };
SHEETS.lpd_ring = () => { const [c, x] = C2(1024); x.translate(512, 512);
  ringAt(x, 480, 30, 1); ringAt(x, 400, 12, 0.85);
  // twelve chevrons pointing in toward the middle
  around(x, 10, 320, () => { x.fillStyle = "rgba(255,255,255,0.95)"; x.beginPath(); x.moveTo(-70, -50); x.lineTo(0, 20); x.lineTo(70, -50); x.lineTo(70, -8); x.lineTo(0, 62); x.lineTo(-70, -8); x.closePath(); x.fill(); });
  around(x, 24, 440, () => { x.fillStyle = "rgba(255,255,255,0.9)"; x.beginPath(); x.arc(0, 0, 11, 0, Math.PI * 2); x.fill(); });
  ringAt(x, 200, 16, 0.9);
  around(x, 4, 120, () => { x.fillStyle = "rgba(255,255,255,0.95)"; x.beginPath(); x.moveTo(0, -60); x.lineTo(18, 0); x.lineTo(0, 60); x.lineTo(-18, 0); x.closePath(); x.fill(); });
  return c; };
SHEETS.lpd_mote = () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 34, 0.6);
  x.fillStyle = "rgba(255,255,255,1)"; x.beginPath(); x.moveTo(64, 14); x.lineTo(78, 64); x.lineTo(64, 114); x.lineTo(50, 64); x.closePath(); x.fill(); soft(x, 64, 64, 10, 1); return c; };
SHEETS.lpd_column = () => { const [c, x] = stream(); const r = rng(2203); bandGlow(x, 0.3); x.globalCompositeOperation = "lighter";
  // rising chevrons, tileable along the length
  for (let t = 0; t < 512; t += 64) { x.strokeStyle = "rgba(255,255,255,0.95)"; x.lineWidth = 12; x.lineJoin = "round"; x.beginPath(); x.moveTo(t, 26); x.lineTo(t + 28, 64); x.lineTo(t, 102); x.stroke(); }
  for (let k = 0; k < 24; k++) soft(x, r() * 512, 64 + (r() - 0.5) * 80, 3 + r() * 5, 1); return c; };
SHEETS.lpd_pulse = () => { const [c, x] = C2(1024); x.translate(512, 512); ringAt(x, 470, 70, 0.25); ringAt(x, 470, 30, 1);
  around(x, 8, 455, () => { x.fillStyle = "rgba(255,255,255,0.95)"; x.beginPath(); x.moveTo(-70, -40); x.lineTo(0, 50); x.lineTo(70, -40); x.closePath(); x.fill(); }); return c; };
SHEETS.lpd_glow = () => { const [c, x] = C2(256); x.translate(128, 128); x.globalCompositeOperation = "lighter"; soft(x, 0, 0, 126, 0.85); soft(x, 0, 0, 50, 0.7); return c; };
SHEETS.lpd_flash = () => { const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter"; soft(x, 0, 0, 240, 0.55);
  for (let k = 0; k < 8; k++) spike(x, 0, 0, k / 8 * Math.PI * 2, k % 2 ? 170 : 250, k % 2 ? 30 : 48, 1);
  ringAt(x, 140, 14, 0.8); soft(x, 0, 0, 80, 1); return c; };
