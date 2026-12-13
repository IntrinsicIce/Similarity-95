// The Atrium's Core sculpture's own effect sheets (lsc_), drawn to the
// graphics standard in CLAUDE.md: white line art and soft glow on alpha,
// tinted in the engine; bold shapes (it's the landmark, seen from the spawn).
// Nothing here is shared with the chamber's Core, the pads, an aura, a skin or
// a style. A soft ring pool and a bold wave-crest ring on the fountain's
// water, a four-point star for the gem's shell, a glow, the sky shaft, a wisp
// head and its trail, the ripple.
SHEETS.lsc_pool = () => { const [c, x] = C2(1024); x.translate(512, 512);
  // an annulus (the plinth covers the middle)
  const g = x.createRadialGradient(0, 0, 250, 0, 0, 510); g.addColorStop(0, "rgba(255,255,255,0)"); g.addColorStop(0.35, "rgba(255,255,255,0.95)"); g.addColorStop(0.85, "rgba(255,255,255,0.85)"); g.addColorStop(1, "rgba(255,255,255,0)");
  x.fillStyle = g; x.fillRect(-512, -512, 1024, 1024); return c; };
SHEETS.lsc_ring = () => { const [c, x] = C2(1024); x.translate(512, 512);
  ringAt(x, 474, 24, 1); ringAt(x, 356, 16, 0.92); ringAt(x, 416, 8, 0.65, [40, 24]);
  // lush luminous fountain wave crests rolling round between the rings
  x.lineCap = "round";
  for (const [lw, al] of [[38, 0.25], [18, 0.96]]) {
    x.strokeStyle = `rgba(255,255,255,${al})`; x.lineWidth = lw;
    for (let k = 0; k < 16; k++) { const a0 = k / 16 * Math.PI * 2; x.beginPath(); for (let t = 0; t <= 1.001; t += 0.05) { const a = a0 + t * (Math.PI * 2 / 16) * 0.85; const r = 415 + Math.sin(t * Math.PI) * 38 - t * 22; const px = Math.cos(a) * r, py = Math.sin(a) * r; if (t === 0) x.moveTo(px, py); else x.lineTo(px, py); } x.stroke(); }
  }
  around(x, 32, 494, () => { soft(x, 0, 0, 18, 0.7); x.fillStyle = "#fff"; x.beginPath(); x.arc(0, 0, 10, 0, Math.PI * 2); x.fill(); });
  around(x, 16, 356, () => { x.fillStyle = "#fff"; x.beginPath(); x.moveTo(0, -18); x.lineTo(10, 0); x.lineTo(0, 18); x.lineTo(-10, 0); x.closePath(); x.fill(); });
  return c; };
SHEETS.lsc_star = () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 30, 0.6);
  for (let k = 0; k < 4; k++) spike(x, 64, 64, k * Math.PI / 2, 62, 14, 1); for (let k = 0; k < 4; k++) spike(x, 64, 64, k * Math.PI / 2 + Math.PI / 4, 30, 8, 0.8); soft(x, 64, 64, 11, 1); return c; };
SHEETS.lsc_glow = () => { const [c, x] = C2(256); x.translate(128, 128); x.globalCompositeOperation = "lighter"; soft(x, 0, 0, 126, 0.75); ringAt(x, 70, 10, 0.2); soft(x, 0, 0, 34, 0.9); return c; };
SHEETS.lsc_shaft = () => { const [c, x] = stream(); const r = rng(3301); bandGlow(x, 0.45); x.globalCompositeOperation = "lighter";
  // soft falling streaks and motes, tileable along the length
  for (let k = 0; k < 26; k++) { const px = r() * 512, py = 64 + (r() - 0.5) * 84, l = 30 + r() * 70; const g = x.createLinearGradient(px, 0, px + l, 0); g.addColorStop(0, "rgba(255,255,255,0)"); g.addColorStop(1, "rgba(255,255,255,0.9)"); x.fillStyle = g; x.fillRect(px, py - 3, l, 6); if (px + l > 512) { x.fillRect(px - 512, py - 3, l, 6); } }
  for (let k = 0; k < 20; k++) soft(x, r() * 512, 64 + (r() - 0.5) * 70, 4 + r() * 5, 1); return c; };
SHEETS.lsc_wisp = () => { const [c, x] = C2(256); x.translate(128, 128); x.globalCompositeOperation = "lighter"; soft(x, 0, 0, 120, 0.5);
  x.fillStyle = "rgba(255,255,255,1)"; x.beginPath(); x.arc(0, 0, 40, 0, Math.PI * 2); x.fill(); ringAt(x, 66, 12, 0.85); soft(x, 0, 0, 30, 1); return c; };
SHEETS.lsc_trail = () => { const [c, x] = stream(); const r = rng(3307); const g = x.createLinearGradient(0, 0, 0, 128); g.addColorStop(0.15, "rgba(255,255,255,0)"); g.addColorStop(0.5, "rgba(255,255,255,0.9)"); g.addColorStop(0.85, "rgba(255,255,255,0)"); x.fillStyle = g; x.fillRect(0, 0, 512, 128);
  x.globalCompositeOperation = "lighter"; for (let k = 0; k < 24; k++) soft(x, r() * 512, 64 + (r() - 0.5) * 60, 5 + r() * 6, 1); return c; };
SHEETS.lsc_ripple = () => { const [c, x] = C2(1024); x.translate(512, 512); ringAt(x, 480, 16, 1); ringAt(x, 440, 8, 0.55); ringAt(x, 480, 50, 0.2);
  around(x, 20, 480, (k) => { x.fillStyle = "rgba(255,255,255,0.95)"; x.beginPath(); x.ellipse(0, -18, 9, 16, 0, 0, Math.PI * 2); x.fill(); }); return c; };
