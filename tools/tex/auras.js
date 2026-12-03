// Aura textures for Hit 95! (handoff 5.2, 4.1): every aura uses only its own
// sheets. Drawn to the aura standard: a palette per piece (deep, mid, light,
// hot, rim, dark edge), light from the upper left, a gradient body, a rim
// light and gloss, a dark edge so it holds in daylight. Solid objects are
// drawn in colour (billboards, white tint); glows and sparks are white with
// alpha for tinting. Clean, no grime.
//
// "The 95" (Sovereign) comes first, in five versions for the owner's pick:
//   A Core Crown   t95a_*  a golden Core over your head, rings, 95% plates
//   B Score Storm  t95b_*  score chips spiralling up round you
//   C The Dial     t95c_*  a giant gauge behind you, the needle pins at 95
//   D Light Pillar t95d_*  a gold pillar, the scale's rings rising, a halo
//   E Letter Orbit t95e_*  glossy letter tiles orbiting a gold heart

const GOLD = { deep: "#7a3d00", mid: "#f2a516", light: "#ffd84a", hot: "#fff6c4", rim: "#fff1a8", edge: "#4a2200" };
const PINK = { deep: "#7a0f4a", mid: "#ff3f9a", light: "#ff8fc9", hot: "#ffe3f2", rim: "#ffd0ea", edge: "#45072a" };
const BANDS = {
  cold: { deep: "#0b3a8a", mid: "#2f8cff", light: "#8cc6ff", hot: "#e6f3ff", edge: "#071f4d" },
  warm: { deep: "#8a2a0b", mid: "#ff7a2f", light: "#ffb37a", hot: "#fff0e0", edge: "#4d1407" },
  hot: { deep: "#8a0b3c", mid: "#ff2f74", light: "#ff8fb4", hot: "#ffe6ef", edge: "#4d0721" },
  gold: GOLD,
};

// a soft round glow (white, alpha falls off)
function glowDisc(g, x, y, r, inner = 1, colour = "255,255,255") {
  const gr = g.createRadialGradient(x, y, 0, x, y, r);
  gr.addColorStop(0, `rgba(${colour},${inner})`);
  gr.addColorStop(0.35, `rgba(${colour},${inner * 0.55})`);
  gr.addColorStop(1, `rgba(${colour},0)`);
  g.fillStyle = gr; g.beginPath(); g.arc(x, y, r, 0, Math.PI * 2); g.fill();
}

// a glossy sphere in a palette: dark edge, gradient body lit from the upper
// left, shading to the lower right, a rim light and a gloss highlight
function sphere(g, x, y, r, P) {
  g.save();
  g.fillStyle = P.edge; g.beginPath(); g.arc(x, y, r, 0, Math.PI * 2); g.fill();
  const body = g.createRadialGradient(x - r * 0.35, y - r * 0.4, r * 0.05, x, y, r * 0.96);
  body.addColorStop(0, P.hot); body.addColorStop(0.25, P.light); body.addColorStop(0.65, P.mid); body.addColorStop(1, P.deep);
  g.fillStyle = body; g.beginPath(); g.arc(x, y, r * 0.94, 0, Math.PI * 2); g.fill();
  // rim light on the lower right
  g.beginPath(); g.arc(x, y, r * 0.94, 0, Math.PI * 2); g.clip();
  g.strokeStyle = P.rim || P.light; g.globalAlpha = 0.65; g.lineWidth = r * 0.08;
  g.beginPath(); g.arc(x - r * 0.06, y - r * 0.06, r * 0.98, Math.PI * 0.05, Math.PI * 0.62); g.stroke();
  g.globalAlpha = 1;
  // gloss
  const gl = g.createRadialGradient(x - r * 0.38, y - r * 0.45, 0, x - r * 0.38, y - r * 0.45, r * 0.42);
  gl.addColorStop(0, "rgba(255,255,255,0.95)"); gl.addColorStop(1, "rgba(255,255,255,0)");
  g.fillStyle = gl; g.beginPath(); g.ellipse(x - r * 0.36, y - r * 0.44, r * 0.34, r * 0.22, -0.6, 0, Math.PI * 2); g.fill();
  g.restore();
}

// bold outlined text with a gradient fill and a drop shadow
function popText(g, text, x, y, size, P, font = "900 SIZEpx Rubik") {
  g.save();
  g.font = font.replace("SIZE", size); g.textAlign = "center"; g.textBaseline = "middle";
  g.lineJoin = "round";
  g.fillStyle = "rgba(0,0,0,0.35)"; g.fillText(text, x + size * 0.05, y + size * 0.07);
  g.strokeStyle = P.edge; g.lineWidth = size * 0.2; g.strokeText(text, x, y);
  const gr = g.createLinearGradient(0, y - size * 0.5, 0, y + size * 0.5);
  gr.addColorStop(0, P.hot); gr.addColorStop(0.45, P.light); gr.addColorStop(1, P.mid);
  g.fillStyle = gr; g.fillText(text, x, y);
  // a gloss band over the top half
  g.globalCompositeOperation = "source-atop";
  g.fillStyle = "rgba(255,255,255,0.28)"; g.fillRect(x - size * 4, y - size * 0.55, size * 8, size * 0.42);
  g.restore();
}

// a rounded rectangle path
function rr(g, x, y, w, h, r) {
  g.beginPath(); g.moveTo(x + r, y); g.arcTo(x + w, y, x + w, y + h, r); g.arcTo(x + w, y + h, x, y + h, r);
  g.arcTo(x, y + h, x, y, r); g.arcTo(x, y, x + w, y, r); g.closePath();
}

// a four-point star glint (white)
function glint(g, x, y, r, thin = 0.12) {
  g.save(); g.translate(x, y);
  glowDisc(g, 0, 0, r * 0.7, 0.9);
  g.fillStyle = "#fff";
  for (let i = 0; i < 4; i++) {
    g.rotate(Math.PI / 2);
    g.beginPath(); g.moveTo(0, -r); g.quadraticCurveTo(r * thin, -r * thin, r * thin * 2.2, 0); g.lineTo(0, 0); g.closePath(); g.fill();
    g.beginPath(); g.moveTo(0, -r); g.quadraticCurveTo(-r * thin, -r * thin, -r * thin * 2.2, 0); g.lineTo(0, 0); g.closePath(); g.fill();
  }
  g.restore();
}

// ---------------------------------------------------------------- A: Core Crown
// the golden Core: a sphere banded with light segments and a pink heart glow
SHEETS.t95a_core = () => {
  const N = 512, c = canvas(N, N), g = c.getContext("2d"), C = N / 2, R = 200;
  glowDisc(g, C, C, 250, 0.55, "255,214,92");
  sphere(g, C, C, R, GOLD);
  // the light segments: two tilted bands of lit cells wrapping the sphere
  g.save(); g.beginPath(); g.arc(C, C, R * 0.94, 0, Math.PI * 2); g.clip();
  for (const [tilt, dy] of [[-0.28, -0.1], [0.32, 0.18]]) {
    g.save(); g.translate(C, C + dy * R); g.rotate(tilt);
    g.lineCap = "butt";
    g.setLineDash([R * 0.15, R * 0.08]);
    g.strokeStyle = GOLD.edge; g.lineWidth = R * 0.19;
    g.beginPath(); g.ellipse(0, 0, R * 0.96, R * 0.3, 0, 0.06, Math.PI - 0.06); g.stroke();
    const cg = g.createLinearGradient(0, R * 0.1, 0, R * 0.42);
    cg.addColorStop(0, PINK.hot); cg.addColorStop(0.5, PINK.light); cg.addColorStop(1, PINK.mid);
    g.setLineDash([R * 0.11, R * 0.12]); g.lineDashOffset = -R * 0.02;
    g.strokeStyle = cg; g.lineWidth = R * 0.12;
    g.beginPath(); g.ellipse(0, 0, R * 0.96, R * 0.3, 0, 0.06, Math.PI - 0.06); g.stroke();
    g.restore();
  }
  g.restore();
  // the heart: a pink glow coming through the middle
  glowDisc(g, C + 8, C + 14, 70, 0.55, "255,120,190");
  // re-gloss on top
  const gl = g.createRadialGradient(C - 70, C - 90, 0, C - 70, C - 90, 80);
  gl.addColorStop(0, "rgba(255,255,255,0.85)"); gl.addColorStop(1, "rgba(255,255,255,0)");
  g.fillStyle = gl; g.beginPath(); g.ellipse(C - 72, C - 88, 66, 40, -0.6, 0, Math.PI * 2); g.fill();
  return c;
};
// the heart: a small faceted gold gem with a pink core glow
SHEETS.t95e_heart = () => {
  const N = 512, c = canvas(N, N), g = c.getContext("2d"), C = N / 2;
  glowDisc(g, C, C, 250, 0.7, "255,150,200");
  const pts = 8, R = 170;
  g.beginPath();
  for (let i = 0; i < pts; i++) { const a = (i / pts) * Math.PI * 2 - Math.PI / 2; g[i ? "lineTo" : "moveTo"](C + Math.cos(a) * (R + 14), C + Math.sin(a) * (R + 14)); }
  g.closePath(); g.fillStyle = GOLD.edge; g.fill();
  for (let i = 0; i < pts; i++) {
    const a0 = (i / pts) * Math.PI * 2 - Math.PI / 2, a1 = ((i + 1) / pts) * Math.PI * 2 - Math.PI / 2;
    g.beginPath(); g.moveTo(C, C); g.lineTo(C + Math.cos(a0) * R, C + Math.sin(a0) * R); g.lineTo(C + Math.cos(a1) * R, C + Math.sin(a1) * R); g.closePath();
    const lit = Math.cos((a0 + a1) / 2 + Math.PI * 0.75);
    const shades = [GOLD.deep, GOLD.mid, GOLD.light, GOLD.hot];
    g.fillStyle = shades[Math.max(0, Math.min(3, Math.round((lit + 1) * 1.5)))]; g.fill();
    g.strokeStyle = "rgba(122,61,0,0.5)"; g.lineWidth = 3; g.stroke();
  }
  sphere(g, C, C, 70, PINK);
  return c;
};

// ================================================================ energy sheets
// White line art and soft glow on alpha (tinted in the engine), the way
// Delivery Chaos's aura sheets are drawn (CLAUDE.md, the graphics standard).
function C2(w, h) { const c = canvas(w, h || w); return [c, c.getContext("2d")]; }
function soft(x, px, py, rad, a) { const g = x.createRadialGradient(px, py, 0, px, py, rad); for (let i = 0; i <= 10; i++) { const t = i / 10; g.addColorStop(t, `rgba(255,255,255,${(a * Math.exp(-t * t * 5)).toFixed(4)})`); } x.fillStyle = g; x.fillRect(px - rad, py - rad, rad * 2, rad * 2); }
function ringAt(x, r, w, a, dash) { x.save(); x.strokeStyle = `rgba(255,255,255,${a})`; x.lineWidth = w; if (dash) x.setLineDash(dash); x.beginPath(); x.arc(0, 0, r, 0, Math.PI * 2); x.stroke(); x.restore(); }
function around(x, n, r, fn) { for (let k = 0; k < n; k++) { x.save(); x.rotate(k / n * Math.PI * 2); x.translate(0, -r); fn(k); x.restore(); } }
function spike(x, px, py, ang, len, w, a) { x.save(); x.translate(px, py); x.rotate(ang); const g = x.createLinearGradient(0, 0, len, 0); g.addColorStop(0, `rgba(255,255,255,${a})`); g.addColorStop(0.35, `rgba(255,255,255,${a * 0.55})`); g.addColorStop(1, "rgba(255,255,255,0)"); x.fillStyle = g; x.beginPath(); x.moveTo(0, -w / 2); x.lineTo(len, 0); x.lineTo(0, w / 2); x.closePath(); x.fill(); x.restore(); }
function stream() { return C2(512, 128); }
function bandGlow(x, glow) { const g = x.createLinearGradient(0, 0, 0, 128); g.addColorStop(0.5 - glow, "rgba(255,255,255,0)"); g.addColorStop(0.5, "rgba(255,255,255,0.5)"); g.addColorStop(0.5 + glow, "rgba(255,255,255,0)"); x.fillStyle = g; x.fillRect(0, 0, 512, 128); }

// every version draws its own glow and mote (no shared assets, CLAUDE.md)
// A: a round glow; a diamond mote with a cross flare
SHEETS.t95a_glow = () => { const [c, x] = C2(256); soft(x, 128, 128, 126, 1); return c; };
SHEETS.t95a_mote = () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 50, 0.6); x.fillStyle = "#fff"; x.beginPath(); x.moveTo(64, 26); x.lineTo(76, 64); x.lineTo(64, 102); x.lineTo(52, 64); x.closePath(); x.fill(); spike(x, 64, 64, 0, 60, 5, 0.8); spike(x, 64, 64, Math.PI, 60, 5, 0.8); return c; };
// B: a glow that flickers at its edge; a round ember with a hot core
SHEETS.t95b_glow = () => { const [c, x] = C2(256); const r = rng(961); soft(x, 128, 128, 110, 0.9); for (let k = 0; k < 14; k++) { const a = r() * Math.PI * 2; soft(x, 128 + Math.cos(a) * 70, 128 + Math.sin(a) * 70, 26 + r() * 20, 0.35); } return c; };
SHEETS.t95b_mote = () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 56, 0.55); soft(x, 64, 64, 18, 1); x.strokeStyle = "rgba(255,255,255,0.7)"; x.lineWidth = 3; x.beginPath(); x.arc(64, 64, 30, 0, Math.PI * 2); x.stroke(); return c; };
// C: a glow with a bright ring; a square cell spark
SHEETS.t95c_glow = () => { const [c, x] = C2(256); x.translate(128, 128); soft(x, 0, 0, 120, 0.7); ringAt(x, 70, 18, 0.35); ringAt(x, 70, 5, 0.6); x.setTransform(1, 0, 0, 1, 0, 0); return c; };
SHEETS.t95c_mote = () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 50, 0.55); x.fillStyle = "#fff"; x.beginPath(); x.roundRect(50, 40, 28, 48, 9); x.fill(); return c; };
// D: a tall glow (light falling); a holy cross mote, long up and down
SHEETS.t95d_glow = () => { const [c, x] = C2(256); x.save(); x.translate(128, 128); x.scale(0.6, 1); soft(x, 0, 0, 126, 1); x.restore(); return c; };
SHEETS.t95d_mote = () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 40, 0.6); spike(x, 64, 64, -Math.PI / 2, 62, 6, 1); spike(x, 64, 64, Math.PI / 2, 62, 6, 1); spike(x, 64, 64, 0, 30, 4, 0.8); spike(x, 64, 64, Math.PI, 30, 4, 0.8); soft(x, 64, 64, 10, 1); return c; };
// E: a glow with a sparkle in it; a five-point star mote
SHEETS.t95e_glow = () => { const [c, x] = C2(256); soft(x, 128, 128, 120, 0.85); for (let k = 0; k < 4; k++) spike(x, 128, 128, k * Math.PI / 2 + Math.PI / 4, 90, 8, 0.4); return c; };
SHEETS.t95e_mote = () => { const [c, x] = C2(128); x.globalCompositeOperation = "lighter"; soft(x, 64, 64, 48, 0.55); x.fillStyle = "#fff"; x.beginPath(); for (let k = 0; k < 10; k++) { const a = -Math.PI / 2 + k * Math.PI / 5, rr = k % 2 ? 12 : 30; x[k ? "lineTo" : "moveTo"](64 + Math.cos(a) * rr, 64 + Math.sin(a) * rr); } x.closePath(); x.fill(); return c; };

// A: Core Crown -- a well spiralling into the Core's lights; a ring of 24 light
// segments; a score wave with chevrons; the 95% beam
SHEETS.t95a_well = () => { const [c, x] = C2(1024); x.translate(512, 512);
  for (let arm = 0; arm < 4; arm++) for (let t = 0; t < 1; t += 0.012) { const a = arm * Math.PI / 2 + t * 6, d = 60 + t * 420; x.save(); x.rotate(a); x.fillStyle = `rgba(255,255,255,${0.25 + 0.6 * (1 - t)})`; x.beginPath(); x.roundRect(d - 9 - t * 10, -4 - t * 6, 18 + t * 20, 8 + t * 12, 5); x.fill(); x.restore(); }
  ringAt(x, 470, 10, 0.9); ringAt(x, 440, 3, 0.6, [20, 14]); soft(x, 0, 0, 160, 0.9); return c; };
SHEETS.t95a_segring = () => { const [c, x] = C2(512); x.translate(256, 256); ringAt(x, 222, 4, 0.5); ringAt(x, 178, 3, 0.4);
  around(x, 24, 200, () => { soft(x, 0, 0, 22, 0.55); x.fillStyle = "#fff"; x.beginPath(); x.roundRect(-8, -16, 16, 32, 6); x.fill(); }); return c; };
SHEETS.t95a_wave = () => { const [c, x] = C2(512); x.translate(256, 256); ringAt(x, 228, 14, 0.35); ringAt(x, 228, 5, 1);
  around(x, 24, 212, () => { x.fillStyle = "rgba(255,255,255,0.9)"; x.beginPath(); x.moveTo(-9, -4); x.lineTo(0, 8); x.lineTo(9, -4); x.lineTo(0, 0); x.closePath(); x.fill(); }); return c; };
SHEETS.t95a_beam = () => { const [c, x] = stream(); const r = rng(951); bandGlow(x, 0.42); x.globalCompositeOperation = "lighter";
  const g = x.createLinearGradient(0, 0, 0, 128); g.addColorStop(0.36, "rgba(255,255,255,0)"); g.addColorStop(0.5, "rgba(255,255,255,1)"); g.addColorStop(0.64, "rgba(255,255,255,0)"); x.fillStyle = g; x.fillRect(0, 0, 512, 128);
  for (let k = 0; k < 30; k++) soft(x, r() * 512, 64 + (r() - 0.5) * 70, 4 + r() * 6, 0.9); return c; };

// B: Heat Rising -- a whirl of rising arms; a twisting tendril strand; a band
// ring of beads; an ember tongue
SHEETS.t95b_whirl = () => { const [c, x] = C2(1024); x.translate(512, 512); x.lineCap = "round";
  for (let arm = 0; arm < 6; arm++) for (let s = 0; s < 3; s++) { x.strokeStyle = `rgba(255,255,255,${0.85 - s * 0.25})`; x.lineWidth = 16 - s * 5; x.beginPath(); for (let t = 0; t <= 1; t += 0.01) { const a = arm * Math.PI / 3 + t * 3.4 + s * 0.06, d = 50 + t * 430; t ? x.lineTo(Math.cos(a) * d, Math.sin(a) * d) : x.moveTo(Math.cos(a) * d, Math.sin(a) * d); } x.stroke(); }
  soft(x, 0, 0, 140, 0.8); return c; };
SHEETS.t95b_twist = () => { const [c, x] = stream(); bandGlow(x, 0.3); x.globalCompositeOperation = "lighter"; x.lineCap = "round";
  for (let k = 0; k < 2; k++) { x.strokeStyle = "rgba(255,255,255,0.95)"; x.lineWidth = 7; x.beginPath(); for (let px = 0; px <= 512; px += 4) { const py = 64 + Math.sin(px / 512 * Math.PI * 4 + k * Math.PI) * 26; px ? x.lineTo(px, py) : x.moveTo(px, py); } x.stroke(); } return c; };
SHEETS.t95b_band = () => { const [c, x] = C2(512); const r = rng(952); x.translate(256, 256); ringAt(x, 214, 30, 0.25); ringAt(x, 214, 8, 1);
  for (let k = 0; k < 40; k++) { const a = r() * Math.PI * 2, d = 214 + (r() - 0.5) * 30; soft(x, Math.cos(a) * d, Math.sin(a) * d, 8 + r() * 10, 0.9); } return c; };
SHEETS.t95b_ember = () => { const [c, x] = C2(128, 256); x.globalCompositeOperation = "lighter"; soft(x, 64, 170, 60, 0.5);
  x.fillStyle = "rgba(255,255,255,0.95)"; x.beginPath(); x.moveTo(64, 20); x.bezierCurveTo(96, 90, 100, 150, 64, 220); x.bezierCurveTo(28, 150, 32, 90, 64, 20); x.fill(); soft(x, 64, 175, 26, 1); return c; };

// C: Lock-in Wheel -- the wheel's outline (24 cells round two rings); a lit
// cell; a ground seal of ticks; a flame tongue
SHEETS.t95c_wheel = () => { const [c, x] = C2(1024); x.translate(512, 512); ringAt(x, 480, 12, 0.9); ringAt(x, 340, 8, 0.8); ringAt(x, 455, 3, 0.5, [18, 12]);
  around(x, 24, 410, () => { x.strokeStyle = "rgba(255,255,255,0.75)"; x.lineWidth = 5; x.beginPath(); x.roundRect(-26, -50, 52, 100, 16); x.stroke(); });
  around(x, 12, 230, () => { x.strokeStyle = "rgba(255,255,255,0.5)"; x.lineWidth = 4; x.beginPath(); x.moveTo(0, 110); x.lineTo(0, -90); x.stroke(); });
  soft(x, 0, 0, 120, 0.7); return c; };
SHEETS.t95c_spoke = () => { const [c, x] = stream(); bandGlow(x, 0.35); x.globalCompositeOperation = "lighter"; for (let px = 0; px < 512; px += 64) soft(x, px + 32, 64, 12, 0.9); x.fillStyle = "rgba(255,255,255,0.9)"; x.fillRect(0, 60, 512, 8); return c; };
SHEETS.t95c_cell = () => { const [c, x] = C2(128, 256); soft(x, 64, 128, 64, 0.6); x.fillStyle = "#fff"; x.beginPath(); x.roundRect(36, 48, 56, 160, 20); x.fill(); return c; };
SHEETS.t95c_seal = () => { const [c, x] = C2(1024); x.translate(512, 512); ringAt(x, 470, 10, 1); ringAt(x, 420, 4, 0.7); ringAt(x, 250, 6, 0.8);
  for (let i = 0; i < 100; i++) { x.save(); x.rotate(i / 100 * Math.PI * 2); x.fillStyle = `rgba(255,255,255,${i % 5 ? 0.6 : 1})`; x.fillRect(-2, -465, 4, i % 5 ? 26 : 44); x.restore(); }
  around(x, 4, 340, () => { soft(x, 0, 0, 40, 0.9); }); return c; };
SHEETS.t95c_flame = () => { const [c, x] = C2(256); x.globalCompositeOperation = "lighter"; soft(x, 128, 170, 100, 0.45);
  for (const [w, a] of [[1, 0.6], [0.6, 1]]) { x.fillStyle = `rgba(255,255,255,${a})`; x.beginPath(); x.moveTo(128, 20); x.bezierCurveTo(128 + 80 * w, 100, 128 + 70 * w, 200, 128, 236); x.bezierCurveTo(128 - 70 * w, 200, 128 - 80 * w, 100, 128, 20); x.fill(); } return c; };

// D: Light Pillar -- a shaft with motes; a sunburst of rays; a halo band of
// segments; a mandala ground; a soft lit cell
SHEETS.t95d_shaft = () => { const [c, x] = stream(); const r = rng(953); bandGlow(x, 0.45); x.globalCompositeOperation = "lighter"; for (let k = 0; k < 40; k++) soft(x, r() * 512, 30 + r() * 68, 3 + r() * 5, 0.9); return c; };
SHEETS.t95d_sunburst = () => { const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter";
  for (let k = 0; k < 36; k++) { x.save(); x.rotate(k / 36 * Math.PI * 2); const g = x.createLinearGradient(0, 0, 0, -250); g.addColorStop(0, "rgba(255,255,255,0.55)"); g.addColorStop(1, "rgba(255,255,255,0)"); x.fillStyle = g; const w = k % 3 ? 4 : 12; x.fillRect(-w, -250, w * 2, 250); x.restore(); } soft(x, 0, 0, 120, 0.7); return c; };
SHEETS.t95d_halo = () => { const [c, x] = C2(512); x.translate(256, 256); ringAt(x, 218, 12, 0.9); ringAt(x, 186, 4, 0.7); around(x, 24, 202, () => { x.fillStyle = "rgba(255,255,255,0.35)"; x.beginPath(); x.roundRect(-6, -12, 12, 24, 4); x.fill(); }); return c; };
SHEETS.t95d_mandala = () => { const [c, x] = C2(1024); x.translate(512, 512); ringAt(x, 150, 6, 1);
  for (const [n, rad, len, w] of [[12, 160, 150, 60], [24, 270, 180, 40]]) { around(x, n, rad, () => { x.strokeStyle = "rgba(255,255,255,0.9)"; x.lineWidth = 6; x.beginPath(); x.moveTo(0, 0); x.bezierCurveTo(-w, -len * 0.4, -w * 0.4, -len, 0, -len); x.bezierCurveTo(w * 0.4, -len, w, -len * 0.4, 0, 0); x.stroke(); }); }
  ringAt(x, 470, 10, 0.9); soft(x, 0, 0, 130, 0.8); return c; };
SHEETS.t95d_cell = () => { const [c, x] = C2(128, 256); soft(x, 64, 128, 62, 0.55); x.fillStyle = "#fff"; x.beginPath(); x.roundRect(40, 56, 48, 144, 18); x.fill(); return c; };
SHEETS.t95d_ring = () => { const [c, x] = C2(512); x.translate(256, 256); ringAt(x, 214, 40, 0.22); ringAt(x, 214, 12, 1); around(x, 12, 214, () => soft(x, 0, 0, 22, 0.9)); return c; };

// E: Word Comets -- letters written in light (a glowing stroke over a soft
// halo, white for tinting); a comet tail; a ground seal of orbit rings
function glyph(letter) { const [c, x] = C2(256); soft(x, 128, 128, 120, 0.45); x.font = "900 190px Rubik"; x.textAlign = "center"; x.textBaseline = "middle";
  x.lineJoin = "round"; x.strokeStyle = "rgba(255,255,255,0.35)"; x.lineWidth = 30; x.strokeText(letter, 128, 138); x.strokeStyle = "rgba(255,255,255,0.75)"; x.lineWidth = 14; x.strokeText(letter, 128, 138); x.fillStyle = "#fff"; x.fillText(letter, 128, 138); return c; }
SHEETS.t95e_glyph_h = () => glyph("H");
SHEETS.t95e_glyph_i = () => glyph("I");
SHEETS.t95e_glyph_t = () => glyph("T");
SHEETS.t95e_glyph_9 = () => glyph("9");
SHEETS.t95e_glyph_5 = () => glyph("5");
SHEETS.t95e_comet = () => { const [c, x] = stream(); const r = rng(954); const g = x.createLinearGradient(0, 0, 512, 0); g.addColorStop(0, "rgba(255,255,255,1)"); g.addColorStop(1, "rgba(255,255,255,0)"); x.fillStyle = g; x.beginPath(); x.moveTo(0, 30); x.quadraticCurveTo(300, 50, 512, 64); x.quadraticCurveTo(300, 78, 0, 98); x.closePath(); x.fill();
  x.globalCompositeOperation = "lighter"; for (let k = 0; k < 24; k++) soft(x, r() * 400, 64 + (r() - 0.5) * 50, 3 + r() * 5, 0.9); return c; };
SHEETS.t95e_seal = () => { const [c, x] = C2(1024); x.translate(512, 512); for (const [rad, w, a] of [[470, 8, 1], [380, 4, 0.7], [290, 6, 0.9], [200, 3, 0.6]]) ringAt(x, rad, w, a);
  around(x, 5, 380, () => soft(x, 0, 0, 36, 1)); around(x, 7, 290, () => soft(x, 0, 0, 22, 0.9)); soft(x, 0, 0, 150, 0.7); return c; };

// ---- bold grounds and filled pools (3 Dec: the hairline grounds vanished at
// a normal camera distance in Roblox: lines here are 20-40 px at 1024)
// The 95 (Light Pillar): a filled pool of light with soft petals; a bold mandala
SHEETS.t95d_pool = () => { const [c, x] = C2(1024); x.translate(512, 512); soft(x, 0, 0, 500, 0.95);
  around(x, 12, 250, () => { x.save(); x.scale(0.55, 1); soft(x, 0, 0, 230, 0.55); x.restore(); }); return c; };
SHEETS.t95d_mandala = () => { const [c, x] = C2(1024); x.translate(512, 512); ringAt(x, 470, 34, 1); ringAt(x, 410, 12, 0.8); ringAt(x, 150, 22, 1);
  for (const [n, rad, len, w, lw] of [[12, 160, 150, 64, 20], [12, 270, 170, 70, 18]]) { around(x, n, rad, () => { x.fillStyle = "rgba(255,255,255,0.28)"; x.strokeStyle = "rgba(255,255,255,0.95)"; x.lineWidth = lw; x.beginPath(); x.moveTo(0, 0); x.bezierCurveTo(-w, -len * 0.4, -w * 0.4, -len, 0, -len); x.bezierCurveTo(w * 0.4, -len, w, -len * 0.4, 0, 0); x.fill(); x.stroke(); }); x.rotate(Math.PI / 12); }
  soft(x, 0, 0, 140, 0.9); return c; };
SHEETS.t95d_ring = () => { const [c, x] = C2(512); x.translate(256, 256); ringAt(x, 212, 60, 0.3); ringAt(x, 212, 26, 1); around(x, 12, 212, () => soft(x, 0, 0, 30, 1)); return c; };
SHEETS.t95d_spoke = () => { const [c, x] = stream(); bandGlow(x, 0.45); x.globalCompositeOperation = "lighter"; const g = x.createLinearGradient(0, 0, 512, 0); g.addColorStop(0, "rgba(255,255,255,1)"); g.addColorStop(1, "rgba(255,255,255,0)"); x.fillStyle = g; x.fillRect(0, 50, 512, 28); return c; };
// Core Crown: a filled pool spiralling into the middle; bold well; a satellite core (solid); its trail
SHEETS.t95a_pool = () => { const [c, x] = C2(1024); x.translate(512, 512); soft(x, 0, 0, 500, 0.9);
  for (let arm = 0; arm < 5; arm++) for (let t = 0; t < 1; t += 0.01) { const a = arm * 1.2566 + t * 5, d = 40 + t * 420; soft(x, Math.cos(a) * d, Math.sin(a) * d, 20 + t * 50, 0.25); } return c; };
SHEETS.t95a_well = () => { const [c, x] = C2(1024); x.translate(512, 512);
  for (let arm = 0; arm < 4; arm++) for (let t = 0; t < 1; t += 0.02) { const a = arm * Math.PI / 2 + t * 6, d = 70 + t * 400; x.save(); x.rotate(a); x.fillStyle = `rgba(255,255,255,${0.45 + 0.5 * (1 - t)})`; x.beginPath(); x.roundRect(d - 16 - t * 12, -10 - t * 8, 32 + t * 24, 20 + t * 16, 9); x.fill(); x.restore(); }
  ringAt(x, 470, 30, 1); ringAt(x, 425, 10, 0.7, [36, 22]); soft(x, 0, 0, 170, 0.95); return c; };
SHEETS.t95a_wave = () => { const [c, x] = C2(512); x.translate(256, 256); ringAt(x, 224, 44, 0.35); ringAt(x, 224, 16, 1);
  around(x, 24, 204, () => { x.fillStyle = "rgba(255,255,255,0.95)"; x.beginPath(); x.moveTo(-14, -6); x.lineTo(0, 12); x.lineTo(14, -6); x.lineTo(0, 0); x.closePath(); x.fill(); }); return c; };
SHEETS.t95a_segring = () => { const [c, x] = C2(512); x.translate(256, 256); ringAt(x, 222, 10, 0.6); ringAt(x, 178, 8, 0.5);
  around(x, 24, 200, () => { soft(x, 0, 0, 28, 0.6); x.fillStyle = "#fff"; x.beginPath(); x.roundRect(-11, -20, 22, 40, 8); x.fill(); }); return c; };
SHEETS.t95a_orb = () => { const N = 256, c = canvas(N, N), g = c.getContext("2d"); glowDisc(g, 128, 128, 126, 0.45, "255,214,92"); sphere(g, 128, 128, 72, GOLD); return c; };
SHEETS.t95a_trail = () => { const [c, x] = stream(); const r = rng(955); const g = x.createLinearGradient(0, 0, 0, 128); g.addColorStop(0, "rgba(255,255,255,0)"); g.addColorStop(0.5, "rgba(255,255,255,1)"); g.addColorStop(1, "rgba(255,255,255,0)"); x.fillStyle = g; x.fillRect(0, 0, 512, 128); x.globalCompositeOperation = "lighter"; for (let k = 0; k < 20; k++) soft(x, r() * 512, 64 + (r() - 0.5) * 40, 4 + r() * 6, 1); return c; };
// ---- extra layers (3 Dec, owner: "it still seems like its missing something")
// The 95: a light orb (energy, tinted per band), a ribbon trail, the sky gate
// the shaft falls from, a rune band round the waist.
SHEETS.t95d_orb = () => { const [c, x] = C2(256); x.globalCompositeOperation = "lighter"; soft(x, 128, 128, 126, 0.7); soft(x, 128, 128, 52, 1); soft(x, 128, 128, 26, 1);
  for (const a of [0, Math.PI / 2, Math.PI, -Math.PI / 2]) spike(x, 128, 128, a, 124, 10, 1); for (const a of [Math.PI / 4, 3 * Math.PI / 4, -Math.PI / 4, -3 * Math.PI / 4]) spike(x, 128, 128, a, 70, 6, 0.7); return c; };
SHEETS.t95d_ribbon = () => { const [c, x] = stream(); const r = rng(961); const g = x.createLinearGradient(0, 0, 0, 128); g.addColorStop(0.15, "rgba(255,255,255,0)"); g.addColorStop(0.5, "rgba(255,255,255,0.95)"); g.addColorStop(0.85, "rgba(255,255,255,0)"); x.fillStyle = g; x.fillRect(0, 0, 512, 128);
  x.globalCompositeOperation = "lighter"; for (let k = 0; k < 26; k++) { const px = r() * 512; spike(x, px, 64 + (r() - 0.5) * 30, 0, 30 + r() * 60, 6, 0.7); soft(x, px, 64, 6 + r() * 6, 1); } return c; };
SHEETS.t95d_gate = () => { const [c, x] = C2(1024); x.translate(512, 512); x.globalCompositeOperation = "lighter"; soft(x, 0, 0, 500, 0.5); soft(x, 0, 0, 200, 1);
  ringAt(x, 300, 30, 1); ringAt(x, 360, 12, 0.8, [60, 30]); ringAt(x, 455, 26, 0.9);
  for (let k = 0; k < 36; k++) { const a = k / 36 * Math.PI * 2; spike(x, Math.cos(a) * 310, Math.sin(a) * 310, a, k % 3 === 0 ? 190 : 110, k % 3 === 0 ? 34 : 18, 0.9); }
  around(x, 12, 405, () => { x.fillStyle = "rgba(255,255,255,0.95)"; x.beginPath(); x.moveTo(0, -26); x.lineTo(18, 0); x.lineTo(0, 26); x.lineTo(-18, 0); x.closePath(); x.fill(); }); return c; };
SHEETS.t95d_runes = () => { const [c, x] = C2(512); x.translate(256, 256); ringAt(x, 232, 10, 1); ringAt(x, 176, 8, 0.85); ringAt(x, 204, 44, 0.18);
  around(x, 36, 204, (k) => { x.fillStyle = "rgba(255,255,255,0.95)"; if (k % 3 === 0) { x.beginPath(); x.moveTo(0, -20); x.lineTo(12, 0); x.lineTo(0, 20); x.lineTo(-12, 0); x.closePath(); x.fill(); } else { x.beginPath(); x.roundRect(-4, -14, 8, 28, 3); x.fill(); } }); return c; };
// Core Crown: a crown of light rays behind the Core, a rune circle round the
// well, an orbit belt of light round the crown.
SHEETS.t95a_rays = () => { const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter"; soft(x, 0, 0, 200, 0.6);
  for (let k = 0; k < 20; k++) { const a = k / 20 * Math.PI * 2; spike(x, 0, 0, a, k % 2 ? 160 : 250, k % 2 ? 24 : 44, 0.95); } soft(x, 0, 0, 70, 1); return c; };
SHEETS.t95a_runes = () => { const [c, x] = C2(1024); x.translate(512, 512); ringAt(x, 480, 22, 1); ringAt(x, 400, 14, 0.9); ringAt(x, 440, 70, 0.16);
  around(x, 16, 440, (k) => { x.save(); x.rotate(Math.PI / 4); x.strokeStyle = "rgba(255,255,255,0.95)"; x.lineWidth = 12; x.strokeRect(-22, -22, 44, 44); x.restore(); soft(x, 0, 0, 16, 1); });
  around(x, 48, 440, (k) => { if (k % 3) { x.fillStyle = "rgba(255,255,255,0.8)"; x.beginPath(); x.roundRect(-5, -14, 10, 28, 4); x.fill(); } }); return c; };
SHEETS.t95a_belt = () => { const [c, x] = C2(512); x.translate(256, 256); x.globalCompositeOperation = "lighter"; ringAt(x, 226, 26, 0.35); ringAt(x, 226, 8, 1);
  const r = rng(963); for (let k = 0; k < 60; k++) { const a = r() * Math.PI * 2, d = 226 + (r() - 0.5) * 30; soft(x, Math.cos(a) * d, Math.sin(a) * d, 4 + r() * 10, 1); } return c; };
