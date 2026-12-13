// The other 18 auras' sheets (3 Dec), drawn to the standard in CLAUDE.md:
// white line art and soft glow on alpha, tinted in the engine; grounds bold
// (20-40 px lines at 1024) over a filled dark pool; only real objects solid.
// Every aura has its own prefix and draws every sheet it uses (no shared
// assets): <p>_pool, <p>_ground, <p>_glow, <p>_mote, then its signature pieces.
// Uses the helpers from auras.js (C2, soft, ringAt, around, spike, stream,
// bandGlow, glowDisc, sphere, rr, popText, rng).

function poolOf(seed, kind) { return () => { const [c, x] = C2(1024); const r = rng(seed); x.translate(512, 512); soft(x, 0, 0, 500, 0.9);
  if (kind === "spiral") for (let arm = 0; arm < 3; arm++) for (let t = 0; t < 1; t += 0.012) { const a = arm * 2.094 + t * 5.5, d = 50 + t * 420; soft(x, Math.cos(a) * d, Math.sin(a) * d, 22 + t * 46, 0.22); }
  else if (kind === "blobs") for (let k = 0; k < 40; k++) { const a = r() * 6.28, d = r() * 420; soft(x, Math.cos(a) * d, Math.sin(a) * d, 40 + r() * 70, 0.3); }
  else if (kind === "rays") for (let k = 0; k < 16; k++) { x.save(); x.rotate(k / 16 * 6.28); x.scale(0.35, 1); soft(x, 0, -260, 230, 0.4); x.restore(); }
  else if (kind === "rings") for (let k = 1; k <= 4; k++) ringAt(x, k * 100, 40, 0.25);
  return c; }; }
function moteOf(kind) { return () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 50, 0.55); x.fillStyle = "#fff";
  if (kind === "star4") { spike(x, 64, 64, 0, 60, 8, 1); spike(x, 64, 64, Math.PI, 60, 8, 1); spike(x, 64, 64, Math.PI / 2, 60, 8, 1); spike(x, 64, 64, -Math.PI / 2, 60, 8, 1); }
  else if (kind === "dot") { soft(x, 64, 64, 20, 1); }
  else if (kind === "square") { x.save(); x.translate(64, 64); x.rotate(0.5); x.fillRect(-14, -14, 28, 28); x.restore(); }
  else if (kind === "ring") { x.strokeStyle = "#fff"; x.lineWidth = 7; x.beginPath(); x.arc(64, 64, 22, 0, 6.28); x.stroke(); }
  else if (kind === "tri") { x.beginPath(); x.moveTo(64, 34); x.lineTo(92, 86); x.lineTo(36, 86); x.closePath(); x.fill(); }
  else if (kind === "heart") { x.beginPath(); x.moveTo(64, 92); x.bezierCurveTo(20, 60, 36, 26, 64, 46); x.bezierCurveTo(92, 26, 108, 60, 64, 92); x.fill(); }
  else if (kind === "bolt") { x.beginPath(); x.moveTo(70, 20); x.lineTo(46, 70); x.lineTo(62, 70); x.lineTo(54, 108); x.lineTo(84, 52); x.lineTo(68, 52); x.closePath(); x.fill(); }
  else if (kind === "spark6") { for (let k = 0; k < 6; k++) spike(x, 64, 64, k * Math.PI / 3, 56, 7, 1); }
  else if (kind === "petal") { x.beginPath(); x.ellipse(64, 64, 14, 34, 0.6, 0, 6.28); x.fill(); }
  else if (kind === "note") { x.beginPath(); x.ellipse(54, 84, 16, 12, -0.4, 0, 6.28); x.fill(); x.fillRect(66, 28, 7, 58); x.fillRect(66, 28, 26, 8); }
  else if (kind === "hex") { x.beginPath(); for (let k = 0; k < 6; k++) { const a = k * Math.PI / 3; x[k ? "lineTo" : "moveTo"](64 + Math.cos(a) * 26, 64 + Math.sin(a) * 26); } x.closePath(); x.fill(); }
  else if (kind === "cog") { x.beginPath(); for (let k = 0; k < 16; k++) { const a = k * Math.PI / 8, rr2 = k % 2 ? 22 : 30; x[k ? "lineTo" : "moveTo"](64 + Math.cos(a) * rr2, 64 + Math.sin(a) * rr2); } x.closePath(); x.fill(); x.globalCompositeOperation = "destination-out"; x.beginPath(); x.arc(64, 64, 9, 0, 6.28); x.fill(); }
  else if (kind === "coin") { x.beginPath(); x.arc(64, 64, 26, 0, 6.28); x.fill(); x.globalCompositeOperation = "destination-out"; x.lineWidth = 4; x.strokeStyle = "#000"; x.beginPath(); x.arc(64, 64, 18, 0, 6.28); x.stroke(); }
  else if (kind === "feather") { x.beginPath(); x.ellipse(64, 64, 10, 40, 0.4, 0, 6.28); x.fill(); }
  else if (kind === "bubble") { x.strokeStyle = "#fff"; x.lineWidth = 5; x.beginPath(); x.arc(64, 64, 26, 0, 6.28); x.stroke(); soft(x, 54, 52, 9, 1); }
  else if (kind === "confetti") { x.save(); x.translate(64, 64); x.rotate(0.7); x.fillRect(-8, -20, 16, 40); x.restore(); }
  else if (kind === "letter") { x.font = "900 70px Rubik"; x.textAlign = "center"; x.textBaseline = "middle"; x.fillText("A", 64, 68); }
  return c; }; }
function glowOf(squash) { return () => { const [c, x] = C2(256); x.save(); x.translate(128, 128); x.scale(squash[0], squash[1]); soft(x, 0, 0, 126, 1); x.restore(); return c; }; }

// ---------------------------------------------------------------- Supernova (Celestial)
SHEETS.snv_pool = poolOf(101, "rays");
SHEETS.snv_ground = () => {
  const [c, x] = C2(1024); x.translate(512, 512); x.globalCompositeOperation = "lighter";
  ringAt(x, 472, 30, 1); ringAt(x, 428, 12, 0.85, [48, 20]); ringAt(x, 340, 18, 0.9); ringAt(x, 210, 12, 0.85);
  for (let k = 0; k < 48; k++) { const major = k % 4 === 0, mid = k % 2 === 0; spike(x, 0, 0, k / 48 * 6.2832, major ? 496 : (mid ? 420 : 340), major ? 42 : (mid ? 22 : 12), major ? 1 : 0.8); }
  around(x, 12, 340, () => { soft(x, 0, 0, 34, 1); x.fillStyle = "#fff"; x.beginPath(); x.moveTo(0, -24); x.lineTo(14, 0); x.lineTo(0, 24); x.lineTo(-14, 0); x.closePath(); x.fill(); });
  soft(x, 0, 0, 210, 1); return c;
};
SHEETS.snv_glow = glowOf([1, 1]);
SHEETS.snv_mote = moteOf("star4");
SHEETS.snv_star = () => {
  const N = 512, c = canvas(N, N), g = c.getContext("2d");
  glowDisc(g, 256, 256, 254, 0.95, "190,235,255");
  g.save(); g.translate(256, 256); g.globalCompositeOperation = "lighter";
  for (let k = 0; k < 12; k++) spike(g, 0, 0, k * Math.PI / 6, k % 3 === 0 ? 252 : 195, k % 3 === 0 ? 32 : 16, 0.9);
  g.restore();
  sphere(g, 256, 256, 126, { deep: "#1870d8", mid: "#8ce0ff", light: "#fff4d0", hot: "#ffffff", rim: "#ffffff", edge: "#1b4fa8" });
  glowDisc(g, 256, 256, 86, 1, "255,255,255"); return c;
};
SHEETS.snv_plasma = () => { const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter";
  for (let k = 0; k < 3; k++) { x.strokeStyle = `rgba(255,255,255,${[0.32, 1, 0.45][k]})`; x.lineWidth = [54, 14, 24][k]; x.beginPath(); for (let t = 0; t <= 1; t += 0.008) { const a = t * 6.2832, rr2 = 200 + Math.sin(a * 7 + k) * 14 + Math.cos(a * 3) * 6; t ? x.lineTo(Math.cos(a) * rr2, Math.sin(a) * rr2) : x.moveTo(Math.cos(a) * rr2, Math.sin(a) * rr2); } x.closePath(); x.stroke(); }
  around(x, 18, 200, () => soft(x, 0, 0, 20, 0.9)); return c; };
SHEETS.snv_flare = () => {
  // Crisp radial 4-point anamorphic optical star-flare fading strictly to 0 alpha
  // inside radius 246 so rotating BillboardGuis never show rectangular edge clipping.
  const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter";
  // Four long razor-sharp optical spikes (horizontal + vertical) tapering cleanly to 0 before the edge
  for (let k = 0; k < 4; k++) {
    const a = k * Math.PI / 2;
    const len = k % 2 === 0 ? 242 : 210;
    spike(x, 0, 0, a, len, k % 2 === 0 ? 34 : 26, 0.95);
    spike(x, 0, 0, a, len * 0.85, k % 2 === 0 ? 14 : 11, 1);
  }
  // Subtle secondary diagonal diffraction glints
  for (let k = 0; k < 4; k++) spike(x, 0, 0, k * Math.PI / 2 + Math.PI / 4, 138, 12, 0.72);
  // Subtle anamorphic halo ring + blazing soft center
  ringAt(x, 82, 10, 0.45);
  soft(x, 0, 0, 118, 0.75);
  soft(x, 0, 0, 48, 1);
  return c;
};
SHEETS.snv_trail = () => { const [c, x] = stream(); bandGlow(x, 0.45); x.globalCompositeOperation = "lighter"; const g = x.createLinearGradient(0, 0, 0, 128); g.addColorStop(0.3, "rgba(255,255,255,0)"); g.addColorStop(0.5, "rgba(255,255,255,1)"); g.addColorStop(0.7, "rgba(255,255,255,0)"); x.fillStyle = g; x.fillRect(0, 0, 512, 128); return c; };

// ---------------------------------------------------------------- Nebula Crown (Mythical)
SHEETS.nbc_pool = poolOf(111, "spiral");
SHEETS.nbc_ground = () => {
  const [c, x] = C2(1024); const r = rng(112); x.translate(512, 512); x.lineCap = "round";
  // Four sweeping barred spiral galaxy arms + dense starfield + ornate celestial border
  for (let arm = 0; arm < 4; arm++) for (const [lw, al] of [[48, 0.24], [20, 0.92]]) {
    x.strokeStyle = `rgba(255,255,255,${al})`; x.lineWidth = lw; x.beginPath();
    for (let t = 0; t <= 1; t += 0.01) { const a = arm * Math.PI / 2 + t * 5.6, d = 44 + t * 412; t ? x.lineTo(Math.cos(a) * d, Math.sin(a) * d) : x.moveTo(Math.cos(a) * d, Math.sin(a) * d); }
    x.stroke();
  }
  x.globalCompositeOperation = "lighter";
  for (let k = 0; k < 160; k++) { const a = r() * 6.283, d = 50 + r() * 425; soft(x, Math.cos(a) * d, Math.sin(a) * d, 5 + r() * 14, 0.95); }
  ringAt(x, 474, 26, 0.95); ringAt(x, 434, 8, 0.75, [36, 20]);
  around(x, 12, 454, () => { soft(x, 0, 0, 24, 1); x.fillStyle = "#fff"; x.beginPath(); x.moveTo(0, -18); x.lineTo(10, 0); x.lineTo(0, 18); x.lineTo(-10, 0); x.closePath(); x.fill(); });
  soft(x, 0, 0, 165, 1); return c;
};
SHEETS.nbc_glow = glowOf([1, 0.78]);
SHEETS.nbc_mote = moteOf("spark6");
SHEETS.nbc_cloud = () => { const [c, x] = C2(512); const r = rng(113); for (let k = 0; k < 70; k++) { const a = r() * 6.283, d = r() * 175; soft(x, 256 + Math.cos(a) * d, 256 + Math.sin(a) * d * 0.72, 46 + r() * 64, 0.28); } x.globalCompositeOperation = "lighter"; for (let k = 0; k < 60; k++) soft(x, 256 + (r() - 0.5) * 370, 256 + (r() - 0.5) * 250, 3 + r() * 6, 1); return c; };
SHEETS.nbc_crown = () => {
  const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter";
  ringAt(x, 204, 24, 1); ringAt(x, 174, 10, 0.8);
  around(x, 9, 200, () => {
    x.fillStyle = "rgba(255,255,255,0.96)"; x.beginPath(); x.moveTo(-22, 6); x.lineTo(0, -76); x.lineTo(22, 6); x.closePath(); x.fill();
    soft(x, 0, -82, 24, 1); spike(x, 0, -82, 0, 28, 5, 1); spike(x, 0, -82, Math.PI, 28, 5, 1);
  });
  return c;
};

// ---------------------------------------------------------------- Clockwork Halo (Mythical)
SHEETS.clk_pool = poolOf(121, "rings");
SHEETS.clk_ground = () => {
  const [c, x] = C2(1024); x.translate(512, 512);
  // Ornate gilded astronomical astrolabe & precision chronometer dial (no painted hands!)
  ringAt(x, 476, 30, 1); ringAt(x, 424, 10, 0.8); ringAt(x, 332, 22, 0.95); ringAt(x, 210, 14, 0.85); ringAt(x, 118, 12, 0.9);
  for (let i = 0; i < 60; i++) {
    x.save(); x.rotate(i / 60 * 6.2832);
    if (i % 5 === 0) { x.fillStyle = "#fff"; x.beginPath(); x.moveTo(0, -464); x.lineTo(14, -418); x.lineTo(0, -372); x.lineTo(-14, -418); x.closePath(); x.fill(); }
    else { x.fillStyle = "rgba(255,255,255,0.85)"; x.fillRect(-4, -462, 8, 34); }
    x.restore();
  }
  // Ornate inner filigree compass spokes & gear teeth accents
  for (let k = 0; k < 12; k++) { x.save(); x.rotate(k * Math.PI / 6); x.strokeStyle = "rgba(255,255,255,0.75)"; x.lineWidth = k % 3 === 0 ? 14 : 7; x.beginPath(); x.moveTo(0, -118); x.lineTo(0, -332); x.stroke(); x.restore(); }
  around(x, 24, 270, () => { x.fillStyle = "rgba(255,255,255,0.9)"; x.beginPath(); x.roundRect(-10, -18, 20, 36, 4); x.fill(); });
  soft(x, 0, 0, 95, 1); return c;
};
SHEETS.clk_glow = glowOf([1, 1]);
SHEETS.clk_mote = moteOf("cog");
SHEETS.clk_gear = () => {
  const [c, x] = C2(512); x.translate(256, 256);
  x.fillStyle = "rgba(255,255,255,0.96)"; x.beginPath();
  for (let k = 0; k < 64; k++) { const a = k / 64 * 6.2832, rr2 = (k % 4 < 2) ? 242 : 202; x[k ? "lineTo" : "moveTo"](Math.cos(a) * rr2, Math.sin(a) * rr2); }
  x.closePath(); x.fill();
  x.globalCompositeOperation = "destination-out"; x.beginPath(); x.arc(0, 0, 162, 0, 6.2832); x.fill();
  x.globalCompositeOperation = "source-over";
  ringAt(x, 152, 16, 0.95); ringAt(x, 70, 18, 1);
  for (let k = 0; k < 8; k++) { x.save(); x.rotate(k * Math.PI / 4); x.fillStyle = "#fff"; x.beginPath(); x.moveTo(-10, -70); x.lineTo(-6, -158); x.lineTo(6, -158); x.lineTo(10, -70); x.closePath(); x.fill(); x.restore(); }
  soft(x, 0, 0, 48, 1); return c;
};
SHEETS.clk_hand = () => {
  const [c, x] = C2(128, 512);
  x.fillStyle = "rgba(255,255,255,0.98)"; x.beginPath(); x.moveTo(64, 16); x.lineTo(88, 160); x.lineTo(74, 430); x.lineTo(54, 430); x.lineTo(40, 160); x.closePath(); x.fill();
  x.globalCompositeOperation = "destination-out"; x.beginPath(); x.moveTo(64, 90); x.lineTo(74, 160); x.lineTo(64, 210); x.lineTo(54, 160); x.closePath(); x.fill();
  x.globalCompositeOperation = "source-over"; soft(x, 64, 440, 44, 1); return c;
};

// ---------------------------------------------------------------- Jackpot (Legendary)
SHEETS.jkp_pool = poolOf(131, "blobs");
SHEETS.jkp_ground = () => {
  const [c, x] = C2(1024); x.translate(512, 512);
  ringAt(x, 474, 34, 1); ringAt(x, 416, 12, 0.85, [36, 22]); ringAt(x, 240, 18, 0.9);
  for (let k = 0; k < 24; k++) spike(x, 0, 0, k / 24 * 6.2832, 395, k % 2 ? 14 : 26, 0.55);
  around(x, 16, 330, () => {
    soft(x, 0, 0, 56, 0.45); x.strokeStyle = "rgba(255,255,255,0.98)"; x.lineWidth = 14; x.beginPath(); x.arc(0, 0, 44, 0, 6.2832); x.stroke();
    x.fillStyle = "rgba(255,255,255,0.35)"; x.fill(); x.fillStyle = "#fff"; x.beginPath(); x.moveTo(0, -22); x.lineTo(14, 0); x.lineTo(0, 22); x.lineTo(-14, 0); x.closePath(); x.fill();
  });
  soft(x, 0, 0, 190, 0.95); return c;
};
SHEETS.jkp_glow = glowOf([1, 1]);
SHEETS.jkp_mote = moteOf("coin");
SHEETS.jkp_coin = () => {
  const N = 256, c = canvas(N, N), g = c.getContext("2d");
  glowDisc(g, 128, 128, 124, 0.45, "255,215,75");
  sphere(g, 128, 128, 102, GOLD);
  g.strokeStyle = "rgba(255,248,200,0.8)"; g.lineWidth = 5; g.setLineDash([8, 6]); g.beginPath(); g.arc(128, 128, 86, 0, 6.2832); g.stroke(); g.setLineDash([]);
  popText(g, "95", 128, 134, 96, GOLD); return c;
};
SHEETS.jkp_reel = () => {
  const W = 256, H = 512, c = canvas(W, H), g = c.getContext("2d");
  rr(g, 6, 6, W - 12, H - 12, 42);
  const frame = g.createLinearGradient(0, 0, W, H); frame.addColorStop(0, "#ffe47a"); frame.addColorStop(0.5, "#d88a08"); frame.addColorStop(1, "#6a2e00");
  g.fillStyle = frame; g.fill();
  rr(g, 20, 20, W - 40, H - 40, 30);
  const bg = g.createLinearGradient(0, 20, 0, H - 20); bg.addColorStop(0, "#b8b0f0"); bg.addColorStop(0.22, "#f8f6ff"); bg.addColorStop(0.5, "#ffffff"); bg.addColorStop(0.78, "#f8f6ff"); bg.addColorStop(1, "#b8b0f0");
  g.fillStyle = bg; g.fill();
  g.strokeStyle = "#ffc93a"; g.lineWidth = 6; g.beginPath(); g.moveTo(26, H / 2); g.lineTo(W - 26, H / 2); g.stroke();
  popText(g, "9", 128, 148, 154, GOLD); popText(g, "5", 128, 364, 154, PINK);
  glint(g, 212, 54, 24); return c;
};

// ---------------------------------------------------------------- Phoenix Script (Legendary)
SHEETS.phx_pool = poolOf(141, "rays");
SHEETS.phx_ground = () => {
  const [c, x] = C2(1024); x.translate(512, 512); x.lineCap = "round";
  ringAt(x, 474, 28, 1); ringAt(x, 424, 10, 0.75, [40, 24]); ringAt(x, 165, 16, 0.95);
  around(x, 18, 0, () => {
    for (const [lw, al] of [[34, 0.28], [16, 0.96]]) { x.strokeStyle = `rgba(255,255,255,${al})`; x.lineWidth = lw; x.beginPath(); x.moveTo(0, -135); x.bezierCurveTo(75, -240, 50, -370, 0, -456); x.stroke(); }
    soft(x, 0, -456, 20, 0.9);
  });
  soft(x, 0, 0, 185, 1); return c;
};
SHEETS.phx_glow = glowOf([0.85, 1]);
SHEETS.phx_mote = moteOf("feather");
SHEETS.phx_wing = () => { const W = 1024, H = 512, c = canvas(W, H), x = c.getContext("2d"); x.lineCap = "round"; x.lineJoin = "round"; x.globalCompositeOperation = "lighter";
  // Sweeping layered phoenix plumage: glowing broad flame-feathers + bright quill cores
  for (let f = 0; f < 12; f++) { const len = 880 - f * 52, ang = -0.58 + f * 0.11;
    const x1 = 46 + len * 0.32, y1 = 425 + Math.sin(ang) * len * 0.48 - 135;
    const x2 = 46 + len * 0.72, y2 = 425 + Math.sin(ang) * len * 0.95 - 55;
    const x3 = 46 + len, y3 = 425 + Math.sin(ang) * len * 0.88 - 205;
    for (const [lw, a] of [[60, 0.22], [30, 0.55], [12, 1]]) { x.strokeStyle = `rgba(255,255,255,${a})`; x.lineWidth = lw; x.beginPath(); x.moveTo(46, 425); x.bezierCurveTo(x1, y1, x2, y2, x3, y3); x.stroke(); }
    soft(x, x3, y3, 28, 0.9);
  }
  soft(x, 70, 420, 120, 1); return c; };
SHEETS.phx_flame = () => {
  const [c, x] = C2(256); x.globalCompositeOperation = "lighter"; soft(x, 128, 178, 96, 0.55);
  for (const [w, al] of [[1, 0.6], [0.58, 1]]) { x.fillStyle = `rgba(255,255,255,${al})`; x.beginPath(); x.moveTo(128, 14); x.bezierCurveTo(128 + 80 * w, 108, 128 + 62 * w, 212, 128, 242); x.bezierCurveTo(128 - 62 * w, 212, 128 - 80 * w, 108, 128, 14); x.fill(); }
  return c;
};

// ---------------------------------------------------------------- Starburst (Epic)
SHEETS.stb_pool = poolOf(151, "rays");
SHEETS.stb_ground = () => {
  const [c, x] = C2(1024); x.translate(512, 512); x.globalCompositeOperation = "lighter";
  ringAt(x, 470, 22, 0.95); ringAt(x, 260, 14, 0.85);
  for (const [rot, rad, lw, al] of [[0, 468, 28, 1], [Math.PI / 8, 370, 16, 0.78]]) {
    x.save(); x.rotate(rot); x.strokeStyle = `rgba(255,255,255,${al})`; x.lineWidth = lw; x.lineJoin = "round"; x.beginPath();
    for (let k = 0; k <= 16; k++) { const a = k / 16 * 6.2832 - Math.PI / 2, rr2 = k % 2 ? rad * 0.48 : rad; x[k ? "lineTo" : "moveTo"](Math.cos(a) * rr2, Math.sin(a) * rr2); }
    x.closePath(); x.stroke(); x.fillStyle = "rgba(255,255,255,0.14)"; x.fill(); x.restore();
  }
  around(x, 8, 468, () => soft(x, 0, 0, 36, 1));
  soft(x, 0, 0, 180, 1); return c;
};
SHEETS.stb_glow = glowOf([1, 1]);
SHEETS.stb_mote = moteOf("star4");
SHEETS.stb_star = () => {
  const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter";
  for (let k = 0; k < 16; k++) spike(x, 0, 0, k * Math.PI / 8, k % 4 === 0 ? 252 : (k % 2 ? 145 : 210), k % 4 === 0 ? 44 : 22, 1);
  ringAt(x, 96, 12, 0.7); soft(x, 0, 0, 108, 1); return c;
};
SHEETS.stb_ray = () => { const [c, x] = stream(); const g = x.createLinearGradient(0, 0, 512, 0); g.addColorStop(0, "rgba(255,255,255,1)"); g.addColorStop(0.7, "rgba(255,255,255,0.5)"); g.addColorStop(1, "rgba(255,255,255,0)"); x.fillStyle = g; x.beginPath(); x.moveTo(0, 36); x.lineTo(512, 60); x.lineTo(512, 68); x.lineTo(0, 92); x.closePath(); x.fill(); return c; };

// ---------------------------------------------------------------- Storm Cell (Epic)
SHEETS.stc_pool = poolOf(161, "blobs");
SHEETS.stc_ground = () => {
  const [c, x] = C2(1024); x.translate(512, 512); x.lineCap = "round";
  // Four turbulent cyclone arms + thunderbolt perimeter ring
  for (let arm = 0; arm < 4; arm++) for (const [lw, al] of [[44, 0.25], [20, 0.92]]) {
    x.strokeStyle = `rgba(255,255,255,${al})`; x.lineWidth = lw; x.beginPath();
    for (let t = 0; t <= 1; t += 0.01) { const a = arm * Math.PI / 2 + t * 4.4, d = 75 + t * 385; t ? x.lineTo(Math.cos(a) * d, Math.sin(a) * d) : x.moveTo(Math.cos(a) * d, Math.sin(a) * d); }
    x.stroke();
  }
  ringAt(x, 474, 24, 0.95); ringAt(x, 434, 8, 0.7, [30, 18]);
  around(x, 12, 452, () => { x.fillStyle = "#fff"; x.beginPath(); x.moveTo(8, -28); x.lineTo(-14, 4); x.lineTo(0, 4); x.lineTo(-8, 28); x.lineTo(14, -4); x.lineTo(0, -4); x.closePath(); x.fill(); });
  soft(x, 0, 0, 145, 0.9); return c;
};
SHEETS.stc_glow = glowOf([1, 0.65]);
SHEETS.stc_mote = moteOf("bolt");
SHEETS.stc_cloud = () => { const [c, x] = C2(512, 256); const r = rng(162); for (let k = 0; k < 56; k++) soft(x, 76 + r() * 360, 88 + r() * 92, 48 + r() * 54, 0.42); return c; };
SHEETS.stc_bolt = () => { const [c, x] = stream(); bandGlow(x, 0.32); x.globalCompositeOperation = "lighter"; x.strokeStyle = "#fff"; x.lineWidth = 10; x.lineCap = "round"; x.beginPath(); x.moveTo(0, 64); x.lineTo(512, 64); x.stroke(); return c; };

// ---------------------------------------------------------------- Hologram (Epic)
SHEETS.hlg_pool = poolOf(171, "rings");
SHEETS.hlg_ground = () => {
  const [c, x] = C2(1024); x.translate(512, 512);
  ringAt(x, 476, 26, 1); ringAt(x, 440, 10, 0.8, [56, 24]); ringAt(x, 388, 12, 0.85);
  x.strokeStyle = "rgba(255,255,255,0.82)"; x.lineWidth = 9;
  for (let q = -6; q <= 6; q++) for (let p = -6; p <= 6; p++) {
    const hx = p * 78 + (q % 2) * 39, hy = q * 68; if (hx * hx + hy * hy > 375 * 375) continue;
    x.beginPath(); for (let k = 0; k < 6; k++) { const a = k * Math.PI / 3 + Math.PI / 6; x[k ? "lineTo" : "moveTo"](hx + Math.cos(a) * 36, hy + Math.sin(a) * 36); }
    x.closePath(); x.stroke(); if ((p + q) % 3 === 0) soft(x, hx, hy, 18, 0.65);
  }
  around(x, 8, 458, () => { x.fillStyle = "#fff"; x.fillRect(-16, -8, 32, 16); });
  return c;
};
SHEETS.hlg_glow = glowOf([1, 1]);
SHEETS.hlg_mote = moteOf("hex");
SHEETS.hlg_grid = () => {
  const [c, x] = C2(512); x.strokeStyle = "rgba(255,255,255,0.82)"; x.lineWidth = 5;
  for (let k = 0; k <= 512; k += 64) { x.beginPath(); x.moveTo(k, 0); x.lineTo(k, 512); x.stroke(); x.beginPath(); x.moveTo(0, k); x.lineTo(512, k); x.stroke(); }
  for (let y = 0; y < 512; y += 16) { x.fillStyle = "rgba(255,255,255,0.14)"; x.fillRect(0, y, 512, 3); }
  for (let ix = 64; ix < 512; ix += 128) for (let iy = 64; iy < 512; iy += 128) soft(x, ix, iy, 18, 0.9);
  const g = x.createLinearGradient(0, 0, 0, 512); g.addColorStop(0, "rgba(255,255,255,0.38)"); g.addColorStop(0.5, "rgba(255,255,255,0.08)"); g.addColorStop(1, "rgba(255,255,255,0.28)");
  x.fillStyle = g; x.fillRect(0, 0, 512, 512); return c;
};
SHEETS.hlg_scan = () => { const [c, x] = C2(512); x.translate(256, 256); ringAt(x, 222, 44, 0.32); ringAt(x, 222, 14, 1); ringAt(x, 198, 6, 0.7, [24, 14]); return c; };

// ---------------------------------------------------------------- Soundwave (Rare)
SHEETS.snd_pool = poolOf(181, "rings");
SHEETS.snd_ground = () => {
  const [c, x] = C2(1024); x.translate(512, 512);
  ringAt(x, 472, 22, 0.95); ringAt(x, 165, 22, 1); ringAt(x, 120, 8, 0.75);
  for (let k = 0; k < 48; k++) {
    x.save(); x.rotate(k / 48 * 6.2832);
    const h = 76 + Math.abs(Math.sin(k * 1.45)) * 210;
    x.fillStyle = "rgba(255,255,255,0.94)"; x.beginPath(); x.roundRect(-11, -182 - h, 22, h, 10); x.fill();
    soft(x, 0, -196 - h, 18, 0.9); x.restore();
  }
  soft(x, 0, 0, 120, 0.9); return c;
};
SHEETS.snd_glow = glowOf([1, 1]);
SHEETS.snd_mote = moteOf("note");
SHEETS.snd_ring = () => { const [c, x] = C2(512); x.translate(256, 256); for (const [rr2, w, a] of [[222, 54, 0.28], [222, 18, 1], [188, 10, 0.75], [164, 5, 0.5]]) ringAt(x, rr2, w, a); return c; };

// ---------------------------------------------------------------- Crystal Facets (Rare)
SHEETS.cry_pool = poolOf(191, "blobs");
SHEETS.cry_ground = () => {
  const [c, x] = C2(1024); x.translate(512, 512); x.lineJoin = "round";
  ringAt(x, 474, 24, 0.95);
  for (const [rot, rr2, lw] of [[0, 456, 24], [Math.PI / 8, 456, 14], [0, 290, 20]]) {
    x.save(); x.rotate(rot); x.strokeStyle = "rgba(255,255,255,0.95)"; x.lineWidth = lw; x.beginPath();
    for (let k = 0; k <= 8; k++) { const a = k / 8 * 6.2832; x[k ? "lineTo" : "moveTo"](Math.cos(a) * rr2, Math.sin(a) * rr2); }
    x.closePath(); x.stroke(); x.restore();
  }
  for (let k = 0; k < 8; k++) { const a = k / 8 * 6.2832; x.strokeStyle = "rgba(255,255,255,0.85)"; x.lineWidth = 14; x.beginPath(); x.moveTo(Math.cos(a) * 140, Math.sin(a) * 140); x.lineTo(Math.cos(a) * 456, Math.sin(a) * 456); x.stroke(); }
  around(x, 8, 456, () => soft(x, 0, 0, 32, 1));
  soft(x, 0, 0, 150, 0.95); return c;
};
SHEETS.cry_glow = glowOf([0.72, 1]);
SHEETS.cry_mote = moteOf("tri");
SHEETS.cry_crystal = () => {
  const W = 256, H = 512, c = canvas(W, H), x = c.getContext("2d");
  glowDisc(x, 128, 256, 122, 0.5, "140,225,255");
  const faces = [
    [[128, 12], [224, 168], [128, 210]], [[128, 12], [128, 210], [32, 168]],
    [[32, 168], [128, 210], [74, 412]], [[128, 210], [224, 168], [182, 412]],
    [[128, 210], [182, 412], [74, 412]], [[74, 412], [182, 412], [128, 498]],
    [[32, 168], [74, 412], [50, 340]], [[224, 168], [206, 340], [182, 412]],
  ];
  const cols = ["#dff8ff", "#98e8ff", "#55b8ff", "#d4b4ff", "#7cd4ff", "#4078e0", "#3a8ee8", "#aa7cff"];
  faces.forEach((f, i) => { x.beginPath(); f.forEach(([a, b], j) => x[j ? "lineTo" : "moveTo"](a, b)); x.closePath(); x.fillStyle = cols[i]; x.fill(); x.strokeStyle = "rgba(255,255,255,0.85)"; x.lineWidth = 4; x.stroke(); });
  glint(x, 128, 210, 38); glint(x, 128, 36, 22); return c;
};

// ---------------------------------------------------------------- Firework Fountain (Rare)
SHEETS.fwk_pool = poolOf(201, "rays");
SHEETS.fwk_ground = () => {
  const [c, x] = C2(1024); x.translate(512, 512); x.lineCap = "round"; x.globalCompositeOperation = "lighter";
  ringAt(x, 470, 22, 0.9); ringAt(x, 140, 24, 1);
  around(x, 16, 0, (k) => {
    const len = k % 2 ? 360 : 440; x.strokeStyle = "rgba(255,255,255,0.92)"; x.lineWidth = k % 2 ? 14 : 22;
    x.beginPath(); x.moveTo(0, -140); x.quadraticCurveTo(k % 2 ? -35 : 35, -280, 0, -len); x.stroke();
    soft(x, 0, -len - 12, k % 2 ? 24 : 38, 1);
  });
  soft(x, 0, 0, 150, 1); return c;
};
SHEETS.fwk_glow = glowOf([1, 1]);
SHEETS.fwk_mote = moteOf("spark6");
SHEETS.fwk_burst = () => {
  const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter";
  for (let k = 0; k < 32; k++) {
    const a = k / 32 * 6.2832, maxR = k % 2 ? 236 : 178;
    for (let t = 0.2; t <= 1; t += 0.08) soft(x, Math.cos(a) * t * maxR, Math.sin(a) * t * maxR, 12 - t * 6, 0.95);
    soft(x, Math.cos(a) * maxR, Math.sin(a) * maxR, 14, 1);
  }
  soft(x, 0, 0, 75, 1); return c;
};

// ---------------------------------------------------------------- Marquee (Uncommon)
SHEETS.mrq_pool = poolOf(211, "rings");
SHEETS.mrq_ground = () => {
  const [c, x] = C2(1024); x.translate(512, 512);
  ringAt(x, 474, 34, 1); ringAt(x, 386, 16, 0.9); ringAt(x, 220, 14, 0.85);
  for (let k = 0; k < 24; k++) spike(x, 0, 0, k / 24 * 6.2832, 370, 18, 0.45);
  around(x, 24, 430, () => { soft(x, 0, 0, 42, 0.7); x.fillStyle = "#fff"; x.beginPath(); x.arc(0, 0, 26, 0, 6.2832); x.fill(); });
  soft(x, 0, 0, 175, 0.9); return c;
};
SHEETS.mrq_glow = glowOf([1, 1]);
SHEETS.mrq_mote = moteOf("star4");
SHEETS.mrq_bulb = () => { const N = 128, c = canvas(N, N), g = c.getContext("2d"); glowDisc(g, 64, 64, 62, 0.7, "255,235,165"); sphere(g, 64, 64, 32, { deep: "#d47d00", mid: "#ffd84a", light: "#fff5b8", hot: "#ffffff", rim: "#fff", edge: "#6a3200" }); return c; };

// ---------------------------------------------------------------- Ticker Tape (Uncommon)
SHEETS.tkt_pool = poolOf(221, "spiral");
SHEETS.tkt_ground = () => {
  const [c, x] = C2(1024); x.translate(512, 512); x.lineCap = "round";
  ringAt(x, 470, 22, 0.95);
  for (let arm = 0; arm < 2; arm++) {
    x.strokeStyle = "rgba(255,255,255,0.95)"; x.lineWidth = 34; x.setLineDash([64, 28]); x.beginPath();
    for (let t = 0; t <= 1; t += 0.006) { const a = arm * Math.PI + t * 12, d = 64 + t * 380; t ? x.lineTo(Math.cos(a) * d, Math.sin(a) * d) : x.moveTo(Math.cos(a) * d, Math.sin(a) * d); }
    x.stroke();
  }
  x.setLineDash([]); around(x, 12, 470, () => soft(x, 0, 0, 26, 1)); soft(x, 0, 0, 130, 0.9); return c;
};
SHEETS.tkt_glow = glowOf([1, 1]);
SHEETS.tkt_mote = moteOf("confetti");
SHEETS.tkt_tape = () => { const [c, x] = stream(); const g = x.createLinearGradient(0, 34, 0, 94); g.addColorStop(0, "rgba(255,255,255,0.7)"); g.addColorStop(0.5, "#ffffff"); g.addColorStop(1, "rgba(255,255,255,0.7)"); x.fillStyle = g; x.fillRect(0, 36, 512, 56); x.globalCompositeOperation = "destination-out"; for (let k = 0; k < 512; k += 32) { x.beginPath(); x.arc(k + 16, 46, 4, 0, 6.283); x.fill(); x.beginPath(); x.arc(k + 16, 82, 4, 0, 6.283); x.fill(); } return c; };

// ---------------------------------------------------------------- Alphabet Orbit (Uncommon)
SHEETS.abc_pool = poolOf(231, "rings");
SHEETS.abc_ground = () => {
  const [c, x] = C2(1024); x.translate(512, 512);
  ringAt(x, 474, 28, 1); ringAt(x, 304, 20, 0.95); ringAt(x, 185, 10, 0.8, [30, 18]);
  x.fillStyle = "rgba(255,255,255,0.96)"; x.font = "900 92px Rubik"; x.textAlign = "center"; x.textBaseline = "middle";
  const L = "ABCDEFGHIJKLMNOP"; around(x, 16, 390, (k) => { soft(x, 0, 0, 48, 0.35); x.fillText(L[k], 0, 0); });
  around(x, 8, 240, () => { x.fillStyle = "#fff"; x.beginPath(); x.moveTo(0, -24); x.lineTo(12, 0); x.lineTo(0, 24); x.lineTo(-12, 0); x.closePath(); x.fill(); });
  soft(x, 0, 0, 140, 0.9); return c;
};
SHEETS.abc_glow = glowOf([1, 1]);
SHEETS.abc_mote = moteOf("letter");
function abcLetter(ch) { return () => { const [c, x] = C2(256); soft(x, 128, 128, 124, 0.55); x.font = "900 184px Rubik"; x.textAlign = "center"; x.textBaseline = "middle"; x.lineJoin = "round"; x.strokeStyle = "rgba(255,255,255,0.45)"; x.lineWidth = 30; x.strokeText(ch, 128, 136); x.fillStyle = "#fff"; x.fillText(ch, 128, 136); return c; }; }
SHEETS.abc_w = abcLetter("W"); SHEETS.abc_o = abcLetter("O"); SHEETS.abc_r = abcLetter("R"); SHEETS.abc_d = abcLetter("D");

// ---------------------------------------------------------------- Spotlight (Common)
SHEETS.spt_pool = poolOf(241, "rings");
SHEETS.spt_ground = () => {
  const [c, x] = C2(1024); x.translate(512, 512); x.globalCompositeOperation = "lighter";
  soft(x, 0, 0, 430, 0.85); ringAt(x, 456, 30, 1); ringAt(x, 380, 12, 0.8, [44, 22]); ringAt(x, 260, 14, 0.85);
  for (let k = 0; k < 12; k++) spike(x, 0, 0, k / 12 * 6.2832, 445, 34, 0.35);
  around(x, 4, 320, () => { x.fillStyle = "#fff"; x.fillRect(-10, -42, 20, 84); }); return c;
};
SHEETS.spt_glow = glowOf([1, 1]);
SHEETS.spt_mote = moteOf("star4");
SHEETS.spt_cone = () => { const [c, x] = stream(); const r = rng(245); const g = x.createLinearGradient(0, 0, 0, 128); g.addColorStop(0, "rgba(255,255,255,0)"); g.addColorStop(0.5, "rgba(255,255,255,0.88)"); g.addColorStop(1, "rgba(255,255,255,0)"); x.fillStyle = g; x.fillRect(0, 0, 512, 128); x.globalCompositeOperation = "lighter"; for (let k = 0; k < 22; k++) soft(x, r() * 512, 64 + (r() - 0.5) * 70, 4 + r() * 5, 0.85); return c; };

// ---------------------------------------------------------------- Confetti Drift (Common)
SHEETS.cft_pool = poolOf(251, "blobs");
SHEETS.cft_ground = () => {
  const [c, x] = C2(1024); const r = rng(252); x.translate(512, 512);
  ringAt(x, 470, 26, 1); ringAt(x, 420, 10, 0.75, [30, 20]);
  for (let k = 0; k < 88; k++) { const a = r() * 6.283, d = 75 + r() * 345; x.save(); x.translate(Math.cos(a) * d, Math.sin(a) * d); x.rotate(r() * 6.283); x.fillStyle = "rgba(255,255,255,0.92)"; x.beginPath(); x.roundRect(-10, -24, 20, 48, 5); x.fill(); x.restore(); }
  around(x, 12, 470, () => soft(x, 0, 0, 24, 0.95)); soft(x, 0, 0, 150, 0.85); return c;
};
SHEETS.cft_glow = glowOf([1, 1]);
SHEETS.cft_mote = moteOf("confetti");
SHEETS.cft_piece = () => { const [c, x] = C2(128); x.fillStyle = "#fff"; x.save(); x.translate(64, 64); x.rotate(0.4); x.beginPath(); x.roundRect(-14, -36, 28, 72, 6); x.fill(); x.restore(); return c; };

// ---------------------------------------------------------------- Neon Outline (Common)
SHEETS.neo_pool = poolOf(261, "rings");
SHEETS.neo_ground = () => {
  const [c, x] = C2(1024); x.translate(512, 512); x.globalCompositeOperation = "lighter";
  for (const [rr2, w, a] of [[466, 56, 0.3], [466, 20, 1], [340, 36, 0.28], [340, 14, 1], [210, 16, 0.85]]) ringAt(x, rr2, w, a);
  for (let k = 0; k < 16; k++) { x.save(); x.rotate(k * Math.PI / 8); x.strokeStyle = "rgba(255,255,255,0.65)"; x.lineWidth = k % 2 ? 6 : 12; x.beginPath(); x.moveTo(0, -210); x.lineTo(0, -466); x.stroke(); x.restore(); }
  around(x, 8, 466, () => soft(x, 0, 0, 30, 1)); return c;
};
SHEETS.neo_glow = glowOf([1, 1]);
SHEETS.neo_mote = moteOf("ring");
SHEETS.neo_tube = () => { const [c, x] = stream(); bandGlow(x, 0.45); x.fillStyle = "#ffffff"; x.fillRect(0, 54, 512, 20); return c; };

// ---------------------------------------------------------------- Bubble Pop (Common)
SHEETS.bub_pool = poolOf(271, "blobs");
SHEETS.bub_ground = () => {
  const [c, x] = C2(1024); const r = rng(272); x.translate(512, 512);
  ringAt(x, 470, 24, 1);
  around(x, 20, 442, () => { x.strokeStyle = "rgba(255,255,255,0.92)"; x.lineWidth = 10; x.beginPath(); x.arc(0, 0, 28, 0, 6.2832); x.stroke(); soft(x, -8, -8, 9, 1); });
  for (let k = 0; k < 28; k++) { const a = r() * 6.283, d = 60 + r() * 315, rr2 = 28 + r() * 48; x.strokeStyle = "rgba(255,255,255,0.9)"; x.lineWidth = 12; x.beginPath(); x.arc(Math.cos(a) * d, Math.sin(a) * d, rr2, 0, 6.2832); x.stroke(); soft(x, Math.cos(a) * d - rr2 * 0.35, Math.sin(a) * d - rr2 * 0.35, rr2 * 0.25, 0.95); }
  soft(x, 0, 0, 145, 0.85); return c;
};
SHEETS.bub_glow = glowOf([1, 1]);
SHEETS.bub_mote = moteOf("bubble");
SHEETS.bub_bubble = () => {
  const N = 256, c = canvas(N, N), g = c.getContext("2d");
  const gr = g.createRadialGradient(128, 128, 52, 128, 128, 120);
  gr.addColorStop(0, "rgba(255,255,255,0.06)"); gr.addColorStop(0.68, "rgba(180,235,255,0.22)"); gr.addColorStop(0.86, "rgba(255,175,235,0.58)"); gr.addColorStop(1, "rgba(255,255,255,0.96)");
  g.fillStyle = gr; g.beginPath(); g.arc(128, 128, 118, 0, 6.2832); g.fill();
  g.strokeStyle = "rgba(155,245,255,0.85)"; g.lineWidth = 5; g.beginPath(); g.arc(128, 128, 114, 0.2, 1.8); g.stroke();
  g.strokeStyle = "rgba(255,155,225,0.85)"; g.lineWidth = 5; g.beginPath(); g.arc(128, 128, 114, 3.2, 4.9); g.stroke();
  g.fillStyle = "rgba(255,255,255,0.95)"; g.beginPath(); g.ellipse(86, 82, 28, 15, -0.65, 0, 6.2832); g.fill();
  soft(g, 168, 174, 18, 0.75); return c;
};
// Phoenix Script's left wing: the right wing drawn mirrored (a SurfaceGui
// can't flip an image).
SHEETS.phx_wingl = () => { const src = SHEETS.phx_wing(); const c = canvas(src.width, src.height), x = c.getContext("2d"); x.translate(src.width, 0); x.scale(-1, 1); x.drawImage(src, 0, 0); return c; };

// ---------------------------------------------------------------- Limitless (Sovereign)
// 15 bespoke sheets (lmt_*): cosmic infinity seal, shaded Blue/Red/Purple
// singularities, accretion vortex, convergence ring, cosmic stream, erasure
// beam, crackling arc, spatial tunnel, rubble debris, and Infinite Void floor.
SHEETS.lmt_pool = poolOf(301, "spiral");
SHEETS.lmt_ground = () => {
  const [c, x] = C2(1024); x.translate(512, 512);
  ringAt(x, 475, 28, 1); ringAt(x, 420, 10, 0.75, [44, 22]); ringAt(x, 310, 16, 0.9); ringAt(x, 170, 12, 0.85);
  // Sacred hexagonal infinity lattice + convergence arcs
  for (const rot of [0, Math.PI / 6]) {
    x.save(); x.rotate(rot); x.strokeStyle = "rgba(255,255,255,0.9)"; x.lineWidth = 14; x.beginPath();
    for (let k = 0; k <= 6; k++) { const a = k * Math.PI / 3; x[k ? "lineTo" : "moveTo"](Math.cos(a) * 415, Math.sin(a) * 415); }
    x.closePath(); x.stroke(); x.restore();
  }
  around(x, 12, 310, () => { soft(x, 0, 0, 32, 0.9); x.fillStyle = "#fff"; x.beginPath(); x.moveTo(0, -24); x.lineTo(14, 0); x.lineTo(0, 24); x.lineTo(-14, 0); x.closePath(); x.fill(); });
  soft(x, 0, 0, 155, 0.95); return c;
};
SHEETS.lmt_glow = glowOf([1, 1]);
SHEETS.lmt_mote = () => {
  const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 52, 0.65);
  x.strokeStyle = "#fff"; x.lineWidth = 6; x.beginPath();
  for (let k = 0; k < 6; k++) { const a = k * Math.PI / 3; x[k ? "lineTo" : "moveTo"](64 + Math.cos(a) * 26, 64 + Math.sin(a) * 26); }
  x.closePath(); x.stroke();
  for (let k = 0; k < 4; k++) spike(x, 64, 64, k * Math.PI / 2, 60, 7, 1); soft(x, 64, 64, 14, 1); return c;
};
SHEETS.lmt_blue = () => {
  const N = 512, c = canvas(N, N), g = c.getContext("2d");
  glowDisc(g, 256, 256, 250, 0.75, "70,180,255");
  sphere(g, 256, 256, 155, { deep: "#06205c", mid: "#1f82ff", light: "#8cd6ff", hot: "#ffffff", rim: "#b8ecff", edge: "#04143a" });
  // Swirling gravitational lensing arcs inside the singularity
  g.save(); g.translate(256, 256); g.globalCompositeOperation = "lighter";
  for (let k = 0; k < 3; k++) { g.rotate(Math.PI * 2 / 3); g.strokeStyle = "rgba(180,235,255,0.85)"; g.lineWidth = 10; g.beginPath(); g.arc(0, 0, 118, 0.1, 1.45); g.stroke(); }
  glowDisc(g, 0, 0, 78, 0.95, "255,255,255"); g.restore(); return c;
};
SHEETS.lmt_red = () => {
  const N = 512, c = canvas(N, N), g = c.getContext("2d");
  glowDisc(g, 256, 256, 250, 0.8, "255,55,75");
  g.save(); g.translate(256, 256); g.globalCompositeOperation = "lighter";
  for (let k = 0; k < 12; k++) spike(g, 0, 0, k * Math.PI / 6, k % 2 ? 195 : 245, k % 2 ? 18 : 30, 0.7);
  g.restore();
  sphere(g, 256, 256, 148, { deep: "#6e0414", mid: "#f01d3c", light: "#ff7a8a", hot: "#fff4f4", rim: "#ffb8c0", edge: "#42000a" });
  glowDisc(g, 256, 256, 76, 0.95, "255,255,255"); return c;
};
SHEETS.lmt_purple = () => {
  const N = 512, c = canvas(N, N), g = c.getContext("2d");
  glowDisc(g, 256, 256, 254, 0.85, "185,75,255");
  sphere(g, 256, 256, 170, { deep: "#2a0654", mid: "#8d2eff", light: "#d694ff", hot: "#ffffff", rim: "#f2d6ff", edge: "#160230" });
  g.save(); g.translate(256, 256); g.globalCompositeOperation = "lighter";
  for (let k = 0; k < 6; k++) { g.rotate(Math.PI / 3); g.strokeStyle = "rgba(245,215,255,0.85)"; g.lineWidth = 10; g.beginPath(); g.arc(0, 0, 142, 0.1, 0.9); g.stroke(); }
  for (let k = 0; k < 8; k++) spike(g, 0, 0, k * Math.PI / 4, k % 2 ? 200 : 250, k % 2 ? 16 : 26, 0.85);
  glowDisc(g, 0, 0, 92, 1, "255,255,255"); g.restore(); return c;
};
SHEETS.lmt_vortex = () => {
  const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter"; x.lineCap = "round";
  for (let arm = 0; arm < 5; arm++) for (const [lw, al] of [[24, 0.28], [9, 0.95]]) {
    x.strokeStyle = `rgba(255,255,255,${al})`; x.lineWidth = lw; x.beginPath();
    for (let t = 0; t <= 1; t += 0.015) { const a = arm * 1.2566 + t * 5.6, d = 22 + t * 222; t ? x.lineTo(Math.cos(a) * d, Math.sin(a) * d) : x.moveTo(Math.cos(a) * d, Math.sin(a) * d); }
    x.stroke();
  }
  soft(x, 0, 0, 75, 0.9); return c;
};
SHEETS.lmt_ring = () => {
  const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter";
  ringAt(x, 218, 46, 0.28); ringAt(x, 218, 16, 1); ringAt(x, 190, 5, 0.65, [28, 16]);
  around(x, 16, 218, () => soft(x, 0, 0, 22, 0.95)); return c;
};
SHEETS.lmt_stream = () => {
  const [c, x] = stream(); const r = rng(308); bandGlow(x, 0.45); x.globalCompositeOperation = "lighter";
  const g = x.createLinearGradient(0, 0, 0, 128); g.addColorStop(0.28, "rgba(255,255,255,0)"); g.addColorStop(0.5, "rgba(255,255,255,1)"); g.addColorStop(0.72, "rgba(255,255,255,0)");
  x.fillStyle = g; x.fillRect(0, 0, 512, 128);
  for (let k = 0; k < 34; k++) { const px = r() * 512, py = 64 + (r() - 0.5) * 64; x.fillStyle = "rgba(255,255,255,0.85)"; x.fillRect(px, py - 2, 30 + r() * 70, 4); }
  return c;
};
SHEETS.lmt_beam = () => {
  const [c, x] = stream(); const r = rng(309); bandGlow(x, 0.48); x.globalCompositeOperation = "lighter";
  for (const ph of [0, Math.PI]) for (let px = 0; px <= 512; px += 4) { const py = 64 + Math.sin(px / 512 * Math.PI * 6 + ph) * 32; soft(x, px, py, 10, 0.85); }
  const g = x.createLinearGradient(0, 0, 0, 128); g.addColorStop(0.32, "rgba(255,255,255,0)"); g.addColorStop(0.5, "rgba(255,255,255,1)"); g.addColorStop(0.68, "rgba(255,255,255,0)");
  x.fillStyle = g; x.fillRect(0, 0, 512, 128);
  for (let k = 0; k < 28; k++) soft(x, r() * 512, 64 + (r() - 0.5) * 76, 5 + r() * 6, 1); return c;
};
SHEETS.lmt_arc = () => {
  const [c, x] = stream(); bandGlow(x, 0.35); x.globalCompositeOperation = "lighter";
  x.strokeStyle = "#fff"; x.lineWidth = 10; x.lineCap = "round"; x.beginPath(); x.moveTo(0, 64); x.lineTo(512, 64); x.stroke();
  return c;
};
SHEETS.lmt_tunnel = () => {
  const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter";
  ringAt(x, 215, 56, 0.25); ringAt(x, 215, 18, 0.95);
  for (let arm = 0; arm < 6; arm++) { x.strokeStyle = "rgba(255,255,255,0.85)"; x.lineWidth = 10; x.beginPath();
    for (let t = 0; t <= 1; t += 0.03) { const a = arm * Math.PI / 3 + t * 1.4, d = 140 + t * 100; t ? x.lineTo(Math.cos(a) * d, Math.sin(a) * d) : x.moveTo(Math.cos(a) * d, Math.sin(a) * d); } x.stroke(); }
  around(x, 12, 224, () => { x.fillStyle = "rgba(255,255,255,0.9)"; x.beginPath(); x.moveTo(-10, -16); x.lineTo(14, -4); x.lineTo(-4, 16); x.closePath(); x.fill(); });
  return c;
};
SHEETS.lmt_debris = () => {
  const [c, x] = C2(256); const pts = [[128, 22], [218, 86], [192, 212], [74, 224], [38, 124]];
  x.beginPath(); pts.forEach(([a, b], i) => x[i ? "lineTo" : "moveTo"](a, b)); x.closePath();
  const gr = x.createLinearGradient(40, 20, 210, 220); gr.addColorStop(0, "#4c3678"); gr.addColorStop(0.5, "#231542"); gr.addColorStop(1, "#120a24");
  x.fillStyle = gr; x.fill(); x.strokeStyle = "#d99cff"; x.lineWidth = 10; x.lineJoin = "round"; x.stroke();
  x.strokeStyle = "#ffffff"; x.lineWidth = 4; x.beginPath(); x.moveTo(86, 62); x.lineTo(146, 132); x.lineTo(118, 198); x.stroke(); return c;
};
SHEETS.lmt_void = () => {
  const [c, x] = C2(1024); const r = rng(315); x.translate(512, 512);
  soft(x, 0, 0, 505, 0.96);
  // Subtle cosmic star-sea & nebular currents
  x.globalCompositeOperation = "lighter";
  for (let arm = 0; arm < 4; arm++) for (let t = 0; t < 1; t += 0.015) { const a = arm * Math.PI / 2 + t * 4.5, d = 60 + t * 420; soft(x, Math.cos(a) * d, Math.sin(a) * d, 26 + t * 38, 0.16); }
  for (let k = 0; k < 240; k++) { const a = r() * 6.283, d = Math.sqrt(r()) * 475; soft(x, Math.cos(a) * d, Math.sin(a) * d, 2.5 + r() * 6, 0.85); }
  ringAt(x, 488, 18, 0.9); return c;
};

// ---------------------------------------------------------------- Eternal Eye (Celestial)
// 13 bespoke sheets (ete_*): scorched crimson seal, high-detail Eternal
// Pinwheel Eye, tomoe seal, dimensional vortex, spirit-bone beam, dynamic
// flame, red lightning bolt, obsidian crow feather, shaded Blood Moon, and
// an armoured Spectral Colossus brandishing a radiant amethyst blade!
SHEETS.ete_pool = poolOf(331, "blobs");
SHEETS.ete_ground = () => {
  const [c, x] = C2(1024); x.translate(512, 512);
  ringAt(x, 474, 30, 1); ringAt(x, 330, 18, 0.9); ringAt(x, 185, 14, 0.85);
  // Three sweeping curved tomoe flame-arcs across the seal
  around(x, 3, 0, () => {
    x.strokeStyle = "rgba(255,255,255,0.95)"; x.lineWidth = 28; x.lineCap = "round";
    x.beginPath(); x.arc(0, 0, 395, 0.15, 1.55); x.stroke();
    x.fillStyle = "#fff"; x.beginPath(); x.arc(395 * Math.cos(0.15), 395 * Math.sin(0.15), 38, 0, 6.283); x.fill();
  });
  around(x, 18, 255, () => { x.fillStyle = "rgba(255,255,255,0.85)"; x.beginPath(); x.moveTo(-14, 0); x.lineTo(0, -68); x.lineTo(14, 0); x.closePath(); x.fill(); });
  soft(x, 0, 0, 140, 0.9); return c;
};
SHEETS.ete_glow = glowOf([1, 1]);
SHEETS.ete_mote = () => {
  const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 48, 0.65);
  x.fillStyle = "#fff"; x.beginPath(); x.moveTo(64, 14); x.lineTo(82, 64); x.lineTo(64, 114); x.lineTo(46, 64); x.closePath(); x.fill();
  soft(x, 64, 64, 14, 1); return c;
};
SHEETS.ete_eye = () => {
  const N = 512, c = canvas(N, N), g = c.getContext("2d"), C = 256, R = 212;
  glowDisc(g, C, C, 252, 0.72, "235,20,38");
  // Dark obsidian rim
  g.fillStyle = "#120004"; g.beginPath(); g.arc(C, C, R + 14, 0, 6.2832); g.fill();
  // Deep radial blood-crimson iris
  const iris = g.createRadialGradient(C, C, 24, C, C, R);
  iris.addColorStop(0, "#ff3648"); iris.addColorStop(0.55, "#d80c24"); iris.addColorStop(0.88, "#7e0412"); iris.addColorStop(1, "#2b0006");
  g.fillStyle = iris; g.beginPath(); g.arc(C, C, R, 0, 6.2832); g.fill();
  // Fine radial iris striations
  g.save(); g.translate(C, C);
  for (let k = 0; k < 48; k++) { g.rotate(Math.PI * 2 / 48); g.strokeStyle = k % 2 ? "rgba(255,110,120,0.22)" : "rgba(40,0,8,0.28)"; g.lineWidth = 4; g.beginPath(); g.moveTo(58, 0); g.lineTo(R - 14, 0); g.stroke(); }
  // Inner tracking ring
  g.strokeStyle = "#160004"; g.lineWidth = 10; g.beginPath(); g.arc(0, 0, 128, 0, 6.2832); g.stroke();
  // Iconic 3-blade curved Eternal Pinwheel motif
  for (let k = 0; k < 3; k++) {
    g.save(); g.rotate(k * Math.PI * 2 / 3);
    g.fillStyle = "#0e0003"; g.beginPath();
    g.moveTo(0, -28);
    g.bezierCurveTo(105, -35, 165, -135, 108, -192);
    g.bezierCurveTo(68, -148, 52, -96, 16, -54);
    g.closePath(); g.fill();
    // Secondary interlocking inner sickle
    g.strokeStyle = "#0e0003"; g.lineWidth = 18; g.beginPath(); g.arc(0, 0, 126, -Math.PI / 2, -Math.PI / 2 + 1.05); g.stroke();
    g.restore();
  }
  // Black center pupil + glowing ruby star core
  g.fillStyle = "#0b0002"; g.beginPath(); g.arc(0, 0, 44, 0, 6.2832); g.fill();
  g.fillStyle = "#ff2a3c"; g.beginPath(); g.arc(0, 0, 18, 0, 6.2832); g.fill();
  glowDisc(g, 0, 0, 26, 0.9, "255,80,95");
  // Gloss reflection
  g.fillStyle = "rgba(255,255,255,0.45)"; g.beginPath(); g.ellipse(-74, -84, 52, 26, -0.65, 0, 6.2832); g.fill();
  g.restore(); return c;
};
SHEETS.ete_tomoe = () => {
  const [c, x] = C2(256); x.translate(128, 128);
  glowDisc(x, 0, 0, 118, 0.65, "235,20,38");
  x.fillStyle = "#120004"; x.strokeStyle = "#ff2e44"; x.lineWidth = 10;
  x.beginPath(); x.arc(0, -16, 52, 0.4, Math.PI * 1.65); x.quadraticCurveTo(-55, 86, 46, 98); x.quadraticCurveTo(-4, 52, 46, 8); x.closePath();
  x.fill(); x.stroke();
  glowDisc(x, -12, -28, 22, 0.55, "255,150,160"); return c;
};
SHEETS.ete_vortex = () => {
  const [c, x] = C2(512); x.translate(256, 256); x.lineCap = "round";
  for (let arm = 0; arm < 4; arm++) for (const [lw, al] of [[42, 0.35], [16, 0.9]]) {
    x.strokeStyle = `rgba(255,255,255,${al})`; x.lineWidth = lw; x.beginPath();
    for (let t = 0; t <= 1; t += 0.015) { const a = arm * Math.PI / 2 + t * 5.8, d = 18 + t * 224; t ? x.lineTo(Math.cos(a) * d, Math.sin(a) * d) : x.moveTo(Math.cos(a) * d, Math.sin(a) * d); }
    x.stroke();
  }
  soft(x, 0, 0, 90, 0.9); return c;
};
SHEETS.ete_bone = () => {
  const [c, x] = stream(); bandGlow(x, 0.45); x.globalCompositeOperation = "lighter";
  const g = x.createLinearGradient(0, 0, 0, 128); g.addColorStop(0.24, "rgba(255,255,255,0)"); g.addColorStop(0.45, "rgba(255,255,255,0.95)"); g.addColorStop(0.55, "rgba(255,255,255,1)"); g.addColorStop(0.76, "rgba(255,255,255,0)");
  x.fillStyle = g; x.fillRect(0, 0, 512, 128);
  for (let px = 32; px < 512; px += 64) soft(x, px, 64, 24, 0.75); return c;
};
SHEETS.ete_flame = () => {
  const [c, x] = C2(256); soft(x, 128, 178, 92, 0.45);
  x.fillStyle = "rgba(255,255,255,0.95)"; x.beginPath();
  x.moveTo(128, 14); x.bezierCurveTo(186, 86, 206, 176, 128, 242); x.bezierCurveTo(50, 176, 70, 86, 128, 14); x.fill();
  x.globalCompositeOperation = "lighter"; soft(x, 128, 168, 48, 0.9); return c;
};
SHEETS.ete_bolt = () => {
  const [c, x] = stream(); bandGlow(x, 0.35); x.globalCompositeOperation = "lighter";
  x.strokeStyle = "#fff"; x.lineWidth = 10; x.lineCap = "round"; x.beginPath(); x.moveTo(0, 64); x.lineTo(512, 64); x.stroke(); return c;
};
SHEETS.ete_feather = () => {
  const [c, x] = C2(256); x.translate(128, 128); x.rotate(-0.45);
  x.fillStyle = "#fff"; x.beginPath(); x.moveTo(0, -108); x.bezierCurveTo(44, -48, 38, 48, 0, 108); x.bezierCurveTo(-38, 48, -44, -48, 0, -108); x.fill();
  // Feather barb notches & central quill line
  x.globalCompositeOperation = "destination-out"; x.lineWidth = 6; x.strokeStyle = "#000";
  for (const [sx, sy] of [[24, -22], [-22, 18], [18, 42]]) { x.beginPath(); x.moveTo(sx * 1.4, sy - 8); x.lineTo(sx * 0.45, sy + 6); x.stroke(); }
  x.globalCompositeOperation = "source-over"; x.strokeStyle = "rgba(220,200,255,0.5)"; x.lineWidth = 4; x.beginPath(); x.moveTo(0, -96); x.lineTo(0, 114); x.stroke(); return c;
};
SHEETS.ete_moon = () => {
  const N = 512, c = canvas(N, N), g = c.getContext("2d"), C = 256, R = 216;
  glowDisc(g, C, C, 254, 0.72, "230,25,45");
  sphere(g, C, C, R, { deep: "#5a000d", mid: "#bf0d24", light: "#f43349", hot: "#ff8c98", rim: "#ff6678", edge: "#2a0006" });
  // Subtle ghostly pinwheel reflection etched across the blood moon
  g.save(); g.translate(C, C); g.globalAlpha = 0.22; g.strokeStyle = "#2b0006"; g.lineWidth = 10;
  for (const r of [64, 126, 178]) { g.beginPath(); g.arc(0, 0, r, 0, 6.2832); g.stroke(); }
  for (let k = 0; k < 3; k++) { g.rotate(Math.PI * 2 / 3); g.fillStyle = "#2b0006"; g.beginPath(); g.arc(0, -126, 18, 0, 6.2832); g.fill(); }
  g.restore(); return c;
};
SHEETS.ete_warrior = () => {
  const N = 1024, c = canvas(N, N), g = c.getContext("2d"), C = 512;
  // Twin erupting spectral flame wings behind the Colossus
  g.save(); g.globalCompositeOperation = "lighter";
  glowDisc(g, C, 460, 490, 0.62, "140,45,255");
  for (const s of [-1, 1]) {
    for (let f = 0; f < 5; f++) {
      const ang = -0.35 + f * 0.24, len = 410 - f * 35;
      const wg = g.createLinearGradient(C, 420, C + s * len, 220 + f * 85);
      wg.addColorStop(0, "rgba(215,155,255,0.85)"); wg.addColorStop(0.55, "rgba(135,45,255,0.55)"); wg.addColorStop(1, "rgba(65,10,160,0)");
      g.fillStyle = wg; g.beginPath(); g.moveTo(C + s * 110, 390 + f * 25);
      g.quadraticCurveTo(C + s * (240 + len * 0.45), 240 + f * 70 + Math.sin(ang) * 90, C + s * (120 + len), 175 + f * 95);
      g.quadraticCurveTo(C + s * (210 + len * 0.35), 340 + f * 72, C + s * 105, 455 + f * 28); g.closePath(); g.fill();
    }
  }
  g.restore();
  // Colossal curved blazing spirit katana raised on the right with ornate tsuba guard
  g.save();
  const bgr = g.createLinearGradient(760, 40, 960, 740);
  bgr.addColorStop(0, "#ffffff"); bgr.addColorStop(0.25, "#efd0ff"); bgr.addColorStop(0.65, "#9c3eff"); bgr.addColorStop(1, "#3b0a80");
  g.fillStyle = bgr; g.strokeStyle = "#ffffff"; g.lineWidth = 6;
  g.beginPath(); g.moveTo(910, 38); g.quadraticCurveTo(968, 330, 848, 705); g.lineTo(796, 688); g.quadraticCurveTo(886, 355, 868, 92); g.closePath(); g.fill(); g.stroke();
  // Ornate glowing guard & hilt
  g.fillStyle = "#e8c4ff"; g.beginPath(); g.ellipse(814, 700, 62, 18, 0.32, 0, 6.2832); g.fill();
  g.strokeStyle = "#5214a8"; g.lineWidth = 6; g.stroke();
  g.fillStyle = "#2b075c"; g.save(); g.translate(814, 700); g.rotate(0.32); g.fillRect(-14, 12, 28, 125); g.restore();
  g.restore();
  // Sculpted muscular spirit torso with dark-obsidian depth & glowing rib-cage armor
  const torso = g.createLinearGradient(C, 250, C, 940);
  torso.addColorStop(0, "#4b149c"); torso.addColorStop(0.35, "#7828e8"); torso.addColorStop(0.75, "#2b0862"); torso.addColorStop(1, "rgba(25,4,60,0)");
  g.fillStyle = torso; g.strokeStyle = "#e6c2ff"; g.lineWidth = 9; g.lineJoin = "round";
  g.beginPath(); g.moveTo(318, 340); g.lineTo(512, 316); g.lineTo(706, 340); g.lineTo(745, 520); g.lineTo(682, 875); g.lineTo(512, 935); g.lineTo(342, 875); g.lineTo(279, 520); g.closePath(); g.fill(); g.stroke();
  // Tiered samurai shoulder pauldrons (3 overlapping armored plates each side)
  for (const s of [-1, 1]) {
    for (let t = 0; t < 3; t++) {
      const px = C + s * (168 + t * 54), py = 335 + t * 52;
      const pg = g.createLinearGradient(px - s * 40, py - 50, px + s * 95, py + 75);
      pg.addColorStop(0, "#e5bfff"); pg.addColorStop(0.45, "#7a26e6"); pg.addColorStop(1, "#24064d");
      g.fillStyle = pg; g.strokeStyle = "#f4dcff"; g.lineWidth = 7;
      g.beginPath(); g.moveTo(px - s * 52, py - 24); g.lineTo(px + s * 96, py - 56); g.lineTo(px + s * 114, py + 32); g.lineTo(px - s * 28, py + 58); g.closePath(); g.fill(); g.stroke();
    }
  }
  // Articulated glowing spectral ribs curving across the chest & dark center sternum
  g.fillStyle = "#1a043b"; g.beginPath(); g.moveTo(465, 365); g.lineTo(559, 365); g.lineTo(542, 790); g.lineTo(482, 790); g.closePath(); g.fill();
  for (let r = 0; r < 5; r++) {
    const ry = 435 + r * 68;
    for (const [lw, col] of [[24, "rgba(180,100,255,0.5)"], [11, "#f6e5ff"]]) {
      g.strokeStyle = col; g.lineWidth = lw; g.lineCap = "round";
      g.beginPath(); g.moveTo(318 + r * 10, ry); g.quadraticCurveTo(C, ry + 52, 706 - r * 10, ry); g.stroke();
    }
  }
  // Blazing central chest diamond core
  glowDisc(g, C, 470, 82, 0.85, "220,165,255");
  g.fillStyle = "#ffffff"; g.beginPath(); g.moveTo(C, 405); g.lineTo(552, 470); g.lineTo(C, 535); g.lineTo(472, 470); g.closePath(); g.fill();
  // Fierce horned Tengu-Kabuto spirit helmet with brow crest, snarling jaw & blazing golden eyes
  const helm = g.createLinearGradient(C, 115, C, 375); helm.addColorStop(0, "#f2dbff"); helm.addColorStop(0.45, "#7422e0"); helm.addColorStop(1, "#1e0442");
  g.fillStyle = helm; g.strokeStyle = "#ffffff"; g.lineWidth = 8;
  g.beginPath(); g.moveTo(C, 118); g.lineTo(626, 206); g.lineTo(610, 326); g.lineTo(554, 378); g.lineTo(470, 378); g.lineTo(414, 326); g.lineTo(398, 206); g.closePath(); g.fill(); g.stroke();
  // Twin sweeping samurai crescent horns + central forehead diamond crest
  for (const s of [-1, 1]) {
    const hg = g.createLinearGradient(C + s * 40, 180, C + s * 205, 52); hg.addColorStop(0, "#b96eff"); hg.addColorStop(1, "#ffffff");
    g.fillStyle = hg; g.strokeStyle = "#ffffff"; g.lineWidth = 5;
    g.beginPath(); g.moveTo(C + s * 42, 178); g.quadraticCurveTo(C + s * 155, 148, C + s * 208, 46); g.quadraticCurveTo(C + s * 124, 112, C + s * 22, 144); g.closePath(); g.fill(); g.stroke();
  }
  g.fillStyle = "#fff4a8"; g.beginPath(); g.moveTo(C, 152); g.lineTo(532, 194); g.lineTo(C, 224); g.lineTo(492, 194); g.closePath(); g.fill();
  // Shadow visor, snarling spirit fang-plate & fierce slanted golden eyes
  g.fillStyle = "#120226"; g.beginPath(); g.moveTo(426, 232); g.lineTo(598, 232); g.lineTo(582, 294); g.lineTo(442, 294); g.closePath(); g.fill();
  for (const s of [-1, 1]) {
    glowDisc(g, C + s * 42, 264, 36, 0.9, "255,225,110");
    g.fillStyle = "#fff7b8"; g.beginPath(); g.moveTo(C + s * 16, 272); g.lineTo(C + s * 70, 248); g.lineTo(C + s * 56, 282); g.closePath(); g.fill();
  }
  // Glowing serrated jaw grille
  g.strokeStyle = "#e6c2ff"; g.lineWidth = 6; g.beginPath(); g.moveTo(458, 326); g.lineTo(485, 344); g.lineTo(512, 328); g.lineTo(539, 344); g.lineTo(566, 326); g.stroke();
  return c;
};
