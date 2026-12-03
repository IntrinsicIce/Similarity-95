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
SHEETS.snv_ground = () => { const [c, x] = C2(1024); x.translate(512, 512); ringAt(x, 460, 34, 1); ringAt(x, 380, 14, 0.8); for (let k = 0; k < 48; k++) { const big = k % 3 === 0; spike(x, 0, 0, k / 48 * 6.28, big ? 500 : 420, big ? 40 : 18, 0.9); } soft(x, 0, 0, 200, 1); return c; };
SHEETS.snv_glow = glowOf([1, 1]);
SHEETS.snv_mote = moteOf("star4");
SHEETS.snv_star = () => { const N = 512, c = canvas(N, N), g = c.getContext("2d"); glowDisc(g, 256, 256, 250, 0.9); const P = { deep: "#ffb000", mid: "#ffe066", light: "#fff6c4", hot: "#ffffff", rim: "#ffffff", edge: "#ff9a00" }; sphere(g, 256, 256, 120, P); for (let k = 0; k < 8; k++) spike(g, 256, 256, k * Math.PI / 4, 250, 26, 0.8); return c; };
SHEETS.snv_plasma = () => { const [c, x] = C2(512); x.translate(256, 256); for (let k = 0; k < 3; k++) { x.strokeStyle = `rgba(255,255,255,${[0.3, 1, 0.3][k]})`; x.lineWidth = [50, 16, 50][k]; x.beginPath(); for (let t = 0; t <= 1; t += 0.01) { const a = t * 6.283, rr2 = 200 + Math.sin(a * 7) * 14; t ? x.lineTo(Math.cos(a) * rr2, Math.sin(a) * rr2) : x.moveTo(Math.cos(a) * rr2, Math.sin(a) * rr2); } x.stroke(); } return c; };
SHEETS.snv_flare = () => { const [c, x] = stream(); bandGlow(x, 0.45); x.globalCompositeOperation = "lighter"; const g = x.createLinearGradient(0, 0, 0, 128); g.addColorStop(0.4, "rgba(255,255,255,0)"); g.addColorStop(0.5, "rgba(255,255,255,1)"); g.addColorStop(0.6, "rgba(255,255,255,0)"); x.fillStyle = g; x.fillRect(0, 0, 512, 128); return c; };

// ---------------------------------------------------------------- Nebula Crown (Mythical)
SHEETS.nbc_pool = poolOf(111, "spiral");
SHEETS.nbc_ground = () => { const [c, x] = C2(1024); const r = rng(112); x.translate(512, 512); x.lineCap = "round"; for (let arm = 0; arm < 2; arm++) { x.strokeStyle = "rgba(255,255,255,0.9)"; x.lineWidth = 34; x.beginPath(); for (let t = 0; t <= 1; t += 0.01) { const a = arm * Math.PI + t * 7, d = 40 + t * 420; t ? x.lineTo(Math.cos(a) * d, Math.sin(a) * d) : x.moveTo(Math.cos(a) * d, Math.sin(a) * d); } x.stroke(); }
  x.globalCompositeOperation = "lighter"; for (let k = 0; k < 90; k++) { const a = r() * 6.28, d = 60 + r() * 420; soft(x, Math.cos(a) * d, Math.sin(a) * d, 6 + r() * 12, 1); } ringAt(x, 470, 26, 0.9); return c; };
SHEETS.nbc_glow = glowOf([1, 0.7]);
SHEETS.nbc_mote = moteOf("spark6");
SHEETS.nbc_cloud = () => { const [c, x] = C2(512); const r = rng(113); for (let k = 0; k < 60; k++) { const a = r() * 6.28, d = r() * 170; soft(x, 256 + Math.cos(a) * d, 256 + Math.sin(a) * d * 0.7, 50 + r() * 60, 0.25); } x.globalCompositeOperation = "lighter"; for (let k = 0; k < 40; k++) soft(x, 256 + (r() - 0.5) * 360, 256 + (r() - 0.5) * 240, 3 + r() * 5, 1); return c; };
SHEETS.nbc_crown = () => { const [c, x] = C2(512); x.translate(256, 256); ringAt(x, 200, 22, 1); around(x, 9, 200, () => { x.fillStyle = "rgba(255,255,255,0.95)"; x.beginPath(); x.moveTo(-18, 0); x.lineTo(0, -60); x.lineTo(18, 0); x.closePath(); x.fill(); soft(x, 0, -66, 18, 1); }); return c; };

// ---------------------------------------------------------------- Clockwork Halo (Mythical)
SHEETS.clk_pool = poolOf(121, "rings");
SHEETS.clk_ground = () => { const [c, x] = C2(1024); x.translate(512, 512); ringAt(x, 470, 30, 1); ringAt(x, 330, 20, 0.9); for (let i = 0; i < 60; i++) { x.save(); x.rotate(i / 60 * 6.28); x.fillStyle = "rgba(255,255,255,0.95)"; x.fillRect(-(i % 5 ? 4 : 10), -460, i % 5 ? 8 : 20, i % 5 ? 40 : 80); x.restore(); }
  x.strokeStyle = "rgba(255,255,255,0.95)"; x.lineCap = "round"; x.lineWidth = 26; x.beginPath(); x.moveTo(0, 0); x.lineTo(0, -280); x.stroke(); x.lineWidth = 34; x.beginPath(); x.moveTo(0, 0); x.lineTo(190, 0); x.stroke(); soft(x, 0, 0, 60, 1); return c; };
SHEETS.clk_glow = glowOf([1, 1]);
SHEETS.clk_mote = moteOf("cog");
SHEETS.clk_gear = () => { const [c, x] = C2(512); x.translate(256, 256); x.fillStyle = "rgba(255,255,255,0.95)"; x.beginPath(); for (let k = 0; k < 48; k++) { const a = k / 48 * 6.283, rr2 = (k % 4 < 2) ? 236 : 200; x[k ? "lineTo" : "moveTo"](Math.cos(a) * rr2, Math.sin(a) * rr2); } x.closePath(); x.fill(); x.globalCompositeOperation = "destination-out"; x.beginPath(); x.arc(0, 0, 160, 0, 6.28); x.fill(); x.globalCompositeOperation = "source-over"; ringAt(x, 120, 14, 0.8); for (let k = 0; k < 6; k++) { x.save(); x.rotate(k * Math.PI / 3); x.fillRect(-8, -160, 16, 160); x.restore(); } return c; };
SHEETS.clk_hand = () => { const [c, x] = C2(128, 512); x.fillStyle = "rgba(255,255,255,0.95)"; x.beginPath(); x.moveTo(64, 20); x.lineTo(84, 420); x.lineTo(44, 420); x.closePath(); x.fill(); soft(x, 64, 440, 40, 1); return c; };

// ---------------------------------------------------------------- Jackpot (Legendary)
SHEETS.jkp_pool = poolOf(131, "blobs");
SHEETS.jkp_ground = () => { const [c, x] = C2(1024); x.translate(512, 512); ringAt(x, 470, 34, 1); ringAt(x, 410, 12, 0.8, [40, 24]); around(x, 16, 330, () => { x.strokeStyle = "rgba(255,255,255,0.95)"; x.lineWidth = 16; x.beginPath(); x.arc(0, 0, 44, 0, 6.28); x.stroke(); x.fillStyle = "rgba(255,255,255,0.35)"; x.fill(); }); soft(x, 0, 0, 180, 0.9); return c; };
SHEETS.jkp_glow = glowOf([1, 1]);
SHEETS.jkp_mote = moteOf("coin");
SHEETS.jkp_coin = () => { const N = 256, c = canvas(N, N), g = c.getContext("2d"); sphere(g, 128, 128, 100, GOLD); g.save(); g.font = "900 110px Rubik"; g.textAlign = "center"; g.textBaseline = "middle"; g.fillStyle = GOLD.deep; g.globalAlpha = 0.55; g.fillText("95", 128, 136); g.restore(); return c; };
SHEETS.jkp_reel = () => { const W = 256, H = 512, c = canvas(W, H), g = c.getContext("2d"); rr(g, 8, 8, W - 16, H - 16, 40); g.fillStyle = "#4a2200"; g.fill(); rr(g, 20, 20, W - 40, H - 40, 32); const bg = g.createLinearGradient(0, 20, 0, H - 20); bg.addColorStop(0, "#c9c2ff"); bg.addColorStop(0.5, "#ffffff"); bg.addColorStop(1, "#c9c2ff"); g.fillStyle = bg; g.fill(); popText(g, "9", 128, 150, 150, GOLD); popText(g, "5", 128, 362, 150, PINK); return c; };

// ---------------------------------------------------------------- Phoenix Script (Legendary)
SHEETS.phx_pool = poolOf(141, "rays");
SHEETS.phx_ground = () => { const [c, x] = C2(1024); x.translate(512, 512); ringAt(x, 470, 26, 1); x.lineCap = "round"; around(x, 18, 0, (k) => { x.strokeStyle = "rgba(255,255,255,0.9)"; x.lineWidth = 22; x.beginPath(); x.moveTo(0, -120); x.quadraticCurveTo(60, -300, 0, -450); x.stroke(); }); soft(x, 0, 0, 160, 1); return c; };
SHEETS.phx_glow = glowOf([0.8, 1]);
SHEETS.phx_mote = moteOf("feather");
SHEETS.phx_wing = () => { const W = 1024, H = 512, c = canvas(W, H), x = c.getContext("2d"); x.lineCap = "round"; x.lineJoin = "round";
  for (let f = 0; f < 9; f++) { const len = 820 - f * 60, ang = -0.55 + f * 0.13; for (const [lw, a] of [[46, 0.25], [18, 1]]) { x.strokeStyle = `rgba(255,255,255,${a})`; x.lineWidth = lw; x.beginPath(); x.moveTo(40, 420); x.bezierCurveTo(40 + len * 0.3, 420 + Math.sin(ang) * len * 0.5 - 120, 40 + len * 0.7, 420 + Math.sin(ang) * len - 60, 40 + len, 420 + Math.sin(ang) * len * 0.9 - 200); x.stroke(); } }
  x.globalCompositeOperation = "lighter"; soft(x, 60, 420, 90, 1); return c; };
SHEETS.phx_flame = () => { const [c, x] = C2(256); x.globalCompositeOperation = "lighter"; soft(x, 128, 180, 90, 0.5); x.fillStyle = "rgba(255,255,255,0.9)"; x.beginPath(); x.moveTo(128, 16); x.bezierCurveTo(200, 110, 180, 210, 128, 240); x.bezierCurveTo(76, 210, 56, 110, 128, 16); x.fill(); return c; };

// ---------------------------------------------------------------- Starburst (Epic)
SHEETS.stb_pool = poolOf(151, "rays");
SHEETS.stb_ground = () => { const [c, x] = C2(1024); x.translate(512, 512); x.strokeStyle = "rgba(255,255,255,0.95)"; x.lineWidth = 30; x.lineJoin = "round"; x.beginPath(); for (let k = 0; k <= 16; k++) { const a = k / 16 * 6.283 - Math.PI / 2, rr2 = k % 2 ? 230 : 460; x[k ? "lineTo" : "moveTo"](Math.cos(a) * rr2, Math.sin(a) * rr2); } x.closePath(); x.stroke(); x.fillStyle = "rgba(255,255,255,0.18)"; x.fill(); soft(x, 0, 0, 160, 1); return c; };
SHEETS.stb_glow = glowOf([1, 1]);
SHEETS.stb_mote = moteOf("star4");
SHEETS.stb_star = () => { const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter"; for (let k = 0; k < 12; k++) spike(x, 0, 0, k * Math.PI / 6, k % 2 ? 160 : 250, k % 2 ? 26 : 44, 1); soft(x, 0, 0, 90, 1); return c; };
SHEETS.stb_ray = () => { const [c, x] = stream(); const g = x.createLinearGradient(0, 0, 512, 0); g.addColorStop(0, "rgba(255,255,255,1)"); g.addColorStop(1, "rgba(255,255,255,0)"); x.fillStyle = g; x.beginPath(); x.moveTo(0, 40); x.lineTo(512, 60); x.lineTo(512, 68); x.lineTo(0, 88); x.closePath(); x.fill(); return c; };

// ---------------------------------------------------------------- Storm Cell (Epic)
SHEETS.stc_pool = poolOf(161, "blobs");
SHEETS.stc_ground = () => { const [c, x] = C2(1024); x.translate(512, 512); x.lineCap = "round"; for (let arm = 0; arm < 3; arm++) { x.strokeStyle = "rgba(255,255,255,0.85)"; x.lineWidth = 30; x.beginPath(); for (let t = 0; t <= 1; t += 0.01) { const a = arm * 2.094 + t * 4, d = 80 + t * 380; t ? x.lineTo(Math.cos(a) * d, Math.sin(a) * d) : x.moveTo(Math.cos(a) * d, Math.sin(a) * d); } x.stroke(); } ringAt(x, 470, 22, 0.9); return c; };
SHEETS.stc_glow = glowOf([1, 0.6]);
SHEETS.stc_mote = moteOf("dot");
SHEETS.stc_cloud = () => { const [c, x] = C2(512, 256); const r = rng(162); for (let k = 0; k < 40; k++) soft(x, 80 + r() * 352, 100 + r() * 80, 50 + r() * 50, 0.4); return c; };
SHEETS.stc_bolt = () => { const [c, x] = stream(); bandGlow(x, 0.25); x.strokeStyle = "rgba(255,255,255,1)"; x.lineWidth = 8; x.lineCap = "round"; x.beginPath(); x.moveTo(0, 64); x.lineTo(512, 64); x.stroke(); return c; };

// ---------------------------------------------------------------- Hologram (Epic)
SHEETS.hlg_pool = poolOf(171, "rings");
SHEETS.hlg_ground = () => { const [c, x] = C2(1024); x.translate(512, 512); ringAt(x, 470, 26, 1); x.strokeStyle = "rgba(255,255,255,0.8)"; x.lineWidth = 10; for (let q = -6; q <= 6; q++) for (let p = -6; p <= 6; p++) { const hx = p * 80 + (q % 2) * 40, hy = q * 70; if (hx * hx + hy * hy > 420 * 420) continue; x.beginPath(); for (let k = 0; k < 6; k++) { const a = k * Math.PI / 3 + Math.PI / 6; x[k ? "lineTo" : "moveTo"](hx + Math.cos(a) * 38, hy + Math.sin(a) * 38); } x.closePath(); x.stroke(); } return c; };
SHEETS.hlg_glow = glowOf([1, 1]);
SHEETS.hlg_mote = moteOf("hex");
SHEETS.hlg_grid = () => { const [c, x] = C2(512); x.strokeStyle = "rgba(255,255,255,0.8)"; x.lineWidth = 6; for (let k = 0; k <= 512; k += 64) { x.beginPath(); x.moveTo(k, 0); x.lineTo(k, 512); x.stroke(); x.beginPath(); x.moveTo(0, k); x.lineTo(512, k); x.stroke(); } const g = x.createLinearGradient(0, 0, 0, 512); g.addColorStop(0, "rgba(255,255,255,0.35)"); g.addColorStop(1, "rgba(255,255,255,0.05)"); x.fillStyle = g; x.fillRect(0, 0, 512, 512); return c; };
SHEETS.hlg_scan = () => { const [c, x] = C2(512); x.translate(256, 256); ringAt(x, 220, 40, 0.3); ringAt(x, 220, 12, 1); return c; };

// ---------------------------------------------------------------- Soundwave (Rare)
SHEETS.snd_pool = poolOf(181, "rings");
SHEETS.snd_ground = () => { const [c, x] = C2(1024); x.translate(512, 512); for (let k = 0; k < 40; k++) { x.save(); x.rotate(k / 40 * 6.28); const h = 80 + Math.abs(Math.sin(k * 1.7)) * 220; x.fillStyle = "rgba(255,255,255,0.9)"; x.beginPath(); x.roundRect(-14, -180 - h, 28, h, 12); x.fill(); x.restore(); } ringAt(x, 160, 24, 1); return c; };
SHEETS.snd_glow = glowOf([1, 1]);
SHEETS.snd_mote = moteOf("note");
SHEETS.snd_ring = () => { const [c, x] = C2(512); x.translate(256, 256); for (const [rr2, w, a] of [[220, 50, 0.25], [220, 18, 1], [190, 8, 0.6]]) ringAt(x, rr2, w, a); return c; };

// ---------------------------------------------------------------- Crystal Facets (Rare)
SHEETS.cry_pool = poolOf(191, "blobs");
SHEETS.cry_ground = () => { const [c, x] = C2(1024); x.translate(512, 512); x.strokeStyle = "rgba(255,255,255,0.95)"; x.lineWidth = 26; x.lineJoin = "round"; for (const rr2 of [460, 300]) { x.beginPath(); for (let k = 0; k <= 8; k++) { const a = k / 8 * 6.283; x[k ? "lineTo" : "moveTo"](Math.cos(a) * rr2, Math.sin(a) * rr2); } x.closePath(); x.stroke(); } for (let k = 0; k < 8; k++) { const a = k / 8 * 6.283; x.beginPath(); x.moveTo(Math.cos(a) * 300, Math.sin(a) * 300); x.lineTo(Math.cos(a + 0.39) * 460, Math.sin(a + 0.39) * 460); x.stroke(); } return c; };
SHEETS.cry_glow = glowOf([0.7, 1]);
SHEETS.cry_mote = moteOf("tri");
SHEETS.cry_crystal = () => { const W = 256, H = 512, c = canvas(W, H), x = c.getContext("2d"); const pts = [[128, 10], [220, 170], [170, 500], [86, 500], [36, 170]]; x.beginPath(); pts.forEach(([a, b], i) => x[i ? "lineTo" : "moveTo"](a, b)); x.closePath(); x.fillStyle = "#3a1a7a"; x.fill();
  const faces = [[[128, 10], [220, 170], [128, 230]], [[128, 10], [128, 230], [36, 170]], [[36, 170], [128, 230], [86, 500]], [[128, 230], [220, 170], [170, 500]], [[128, 230], [170, 500], [86, 500]]]; const cols = ["#e6fbff", "#9be7ff", "#5bb8ff", "#c7f2ff", "#7fd0ff"];
  faces.forEach((f, i) => { x.beginPath(); f.forEach(([a, b], j) => x[j ? "lineTo" : "moveTo"](a, b)); x.closePath(); x.fillStyle = cols[i]; x.fill(); }); x.strokeStyle = "rgba(255,255,255,0.8)"; x.lineWidth = 4; x.stroke(); return c; };

// ---------------------------------------------------------------- Firework Fountain (Rare)
SHEETS.fwk_pool = poolOf(201, "rays");
SHEETS.fwk_ground = () => { const [c, x] = C2(1024); x.translate(512, 512); x.lineCap = "round"; around(x, 12, 0, () => { x.strokeStyle = "rgba(255,255,255,0.9)"; x.lineWidth = 22; x.beginPath(); x.moveTo(0, -140); x.lineTo(0, -420); x.stroke(); soft(x, 0, -440, 40, 1); }); ringAt(x, 120, 24, 1); return c; };
SHEETS.fwk_glow = glowOf([1, 1]);
SHEETS.fwk_mote = moteOf("spark6");
SHEETS.fwk_burst = () => { const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter"; for (let k = 0; k < 24; k++) { const a = k / 24 * 6.28; for (let t = 0.3; t < 1; t += 0.1) soft(x, Math.cos(a) * t * 220, Math.sin(a) * t * 220, 10 - t * 6, 0.9); } return c; };

// ---------------------------------------------------------------- Marquee (Uncommon)
SHEETS.mrq_pool = poolOf(211, "rings");
SHEETS.mrq_ground = () => { const [c, x] = C2(1024); x.translate(512, 512); ringAt(x, 440, 40, 1); around(x, 24, 440, () => { x.fillStyle = "#fff"; x.beginPath(); x.arc(0, 0, 30, 0, 6.28); x.fill(); }); soft(x, 0, 0, 160, 0.8); return c; };
SHEETS.mrq_glow = glowOf([1, 1]);
SHEETS.mrq_mote = moteOf("dot");
SHEETS.mrq_bulb = () => { const N = 128, c = canvas(N, N), g = c.getContext("2d"); glowDisc(g, 64, 64, 62, 0.5, "255,230,150"); sphere(g, 64, 64, 30, { deep: "#e08a00", mid: "#ffd84a", light: "#fff3b0", hot: "#ffffff", rim: "#fff", edge: "#7a3d00" }); return c; };

// ---------------------------------------------------------------- Ticker Tape (Uncommon)
SHEETS.tkt_pool = poolOf(221, "spiral");
SHEETS.tkt_ground = () => { const [c, x] = C2(1024); x.translate(512, 512); x.lineCap = "round"; x.strokeStyle = "rgba(255,255,255,0.9)"; x.lineWidth = 36; x.setLineDash([60, 30]); x.beginPath(); for (let t = 0; t <= 1; t += 0.005) { const a = t * 18, d = 60 + t * 400; t ? x.lineTo(Math.cos(a) * d, Math.sin(a) * d) : x.moveTo(Math.cos(a) * d, Math.sin(a) * d); } x.stroke(); return c; };
SHEETS.tkt_glow = glowOf([1, 1]);
SHEETS.tkt_mote = moteOf("confetti");
SHEETS.tkt_tape = () => { const [c, x] = stream(); x.fillStyle = "rgba(255,255,255,0.95)"; x.fillRect(0, 40, 512, 48); x.globalCompositeOperation = "destination-out"; for (let k = 0; k < 512; k += 32) { x.beginPath(); x.arc(k + 16, 48, 4, 0, 6.28); x.fill(); x.beginPath(); x.arc(k + 16, 80, 4, 0, 6.28); x.fill(); } return c; };

// ---------------------------------------------------------------- Alphabet Orbit (Uncommon)
SHEETS.abc_pool = poolOf(231, "rings");
SHEETS.abc_ground = () => { const [c, x] = C2(1024); x.translate(512, 512); ringAt(x, 470, 26, 1); ringAt(x, 300, 18, 0.9); x.fillStyle = "rgba(255,255,255,0.95)"; x.font = "900 96px Rubik"; x.textAlign = "center"; x.textBaseline = "middle"; const L = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"; around(x, 13, 385, (k) => { x.fillText(L[k * 2], 0, 0); }); return c; };
SHEETS.abc_glow = glowOf([1, 1]);
SHEETS.abc_mote = moteOf("letter");
function abcLetter(ch) { return () => { const [c, x] = C2(256); soft(x, 128, 128, 120, 0.4); x.font = "900 180px Rubik"; x.textAlign = "center"; x.textBaseline = "middle"; x.lineJoin = "round"; x.strokeStyle = "rgba(255,255,255,0.4)"; x.lineWidth = 26; x.strokeText(ch, 128, 136); x.fillStyle = "#fff"; x.fillText(ch, 128, 136); return c; }; }
SHEETS.abc_w = abcLetter("W"); SHEETS.abc_o = abcLetter("O"); SHEETS.abc_r = abcLetter("R"); SHEETS.abc_d = abcLetter("D");

// ---------------------------------------------------------------- Spotlight (Common)
SHEETS.spt_pool = poolOf(241, "rings");
SHEETS.spt_ground = () => { const [c, x] = C2(1024); x.translate(512, 512); soft(x, 0, 0, 420, 0.8); ringAt(x, 420, 30, 1); return c; };
SHEETS.spt_glow = glowOf([1, 1]);
SHEETS.spt_mote = moteOf("dot");
SHEETS.spt_cone = () => { const [c, x] = stream(); const g = x.createLinearGradient(0, 0, 0, 128); g.addColorStop(0, "rgba(255,255,255,0)"); g.addColorStop(0.5, "rgba(255,255,255,0.8)"); g.addColorStop(1, "rgba(255,255,255,0)"); x.fillStyle = g; x.fillRect(0, 0, 512, 128); return c; };

// ---------------------------------------------------------------- Confetti Drift (Common)
SHEETS.cft_pool = poolOf(251, "blobs");
SHEETS.cft_ground = () => { const [c, x] = C2(1024); const r = rng(252); x.translate(512, 512); ringAt(x, 460, 26, 1); for (let k = 0; k < 70; k++) { const a = r() * 6.28, d = 80 + r() * 340; x.save(); x.translate(Math.cos(a) * d, Math.sin(a) * d); x.rotate(r() * 6.28); x.fillStyle = "rgba(255,255,255,0.9)"; x.fillRect(-10, -24, 20, 48); x.restore(); } return c; };
SHEETS.cft_glow = glowOf([1, 1]);
SHEETS.cft_mote = moteOf("confetti");
SHEETS.cft_piece = () => { const [c, x] = C2(128); x.fillStyle = "#fff"; x.save(); x.translate(64, 64); x.rotate(0.4); x.fillRect(-14, -36, 28, 72); x.restore(); return c; };

// ---------------------------------------------------------------- Neon Outline (Common)
SHEETS.neo_pool = poolOf(261, "rings");
SHEETS.neo_ground = () => { const [c, x] = C2(1024); x.translate(512, 512); for (const [rr2, w, a] of [[440, 60, 0.3], [440, 22, 1], [300, 40, 0.3], [300, 14, 1]]) ringAt(x, rr2, w, a); return c; };
SHEETS.neo_glow = glowOf([1, 1]);
SHEETS.neo_mote = moteOf("ring");
SHEETS.neo_tube = () => { const [c, x] = stream(); bandGlow(x, 0.35); x.fillStyle = "rgba(255,255,255,1)"; x.fillRect(0, 56, 512, 16); return c; };

// ---------------------------------------------------------------- Bubble Pop (Common)
SHEETS.bub_pool = poolOf(271, "blobs");
SHEETS.bub_ground = () => { const [c, x] = C2(1024); const r = rng(272); x.translate(512, 512); ringAt(x, 460, 24, 1); for (let k = 0; k < 26; k++) { const a = r() * 6.28, d = 60 + r() * 330, rr2 = 30 + r() * 50; x.strokeStyle = "rgba(255,255,255,0.9)"; x.lineWidth = 14; x.beginPath(); x.arc(Math.cos(a) * d, Math.sin(a) * d, rr2, 0, 6.28); x.stroke(); } return c; };
SHEETS.bub_glow = glowOf([1, 1]);
SHEETS.bub_mote = moteOf("bubble");
SHEETS.bub_bubble = () => { const N = 256, c = canvas(N, N), g = c.getContext("2d"); const gr = g.createRadialGradient(128, 128, 60, 128, 128, 120); gr.addColorStop(0, "rgba(255,255,255,0.08)"); gr.addColorStop(0.8, "rgba(255,255,255,0.35)"); gr.addColorStop(1, "rgba(255,255,255,0.9)"); g.fillStyle = gr; g.beginPath(); g.arc(128, 128, 118, 0, 6.28); g.fill(); soft(g, 90, 84, 26, 1); return c; };
// Phoenix Script's left wing: the right wing drawn mirrored (a SurfaceGui
// can't flip an image).
SHEETS.phx_wingl = () => { const src = SHEETS.phx_wing(); const c = canvas(src.width, src.height), x = c.getContext("2d"); x.translate(src.width, 0); x.scale(-1, 1); x.drawImage(src, 0, 0); return c; };
