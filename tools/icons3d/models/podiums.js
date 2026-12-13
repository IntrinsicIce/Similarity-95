// One icon per podium skin (podium_<id>): the game's lectern on its round
// lift, painted in the skin's own colours (PodiumLooks) with its pattern
// drawn on a canvas, and the top tiers' signature beside it.
import { gloss, metal, glow, rbox, at, extrude, starShape, sparkle, text3d, ring, gem } from "./helpers.js";

const hex = (r, g, b) => (r << 16) | (g << 8) | b;
const css = (c) => "#" + c.toString(16).padStart(6, "0");
const spark = (T, g, list, c = 0xfff6c8) => { for (const [x, y, s, z = 0.3] of list) g.add(at(sparkle(T, s, glow(T, c, 1.2)), x, y, z)); };

// paint(ctx, w, h) draws the body's pattern; o.metal / o.glass change the finish
function podium(T, look, paint, o = {}) {
  const g = new T.Group();
  const cv = document.createElement("canvas"); cv.width = 256; cv.height = 320; const x = cv.getContext("2d");
  x.fillStyle = css(look.body); x.fillRect(0, 0, 256, 320); if (paint) paint(x, 256, 320);
  const tex = new T.CanvasTexture(cv); tex.colorSpace = T.SRGBColorSpace;
  const bodyMat = o.metal ? new T.MeshPhysicalMaterial({ map: tex, metalness: 0.35, roughness: 0.2, clearcoat: 1, emissive: look.body, emissiveIntensity: 0.1 })
    : new T.MeshPhysicalMaterial({ map: tex, roughness: o.glass ? 0.05 : 0.25, clearcoat: 1, clearcoatRoughness: 0.06, transparent: !!o.glass, opacity: o.glass ? 0.9 : 1 });
  // the lift
  g.add(at(new T.Mesh(new T.CylinderGeometry(1.25, 1.3, 0.35, 56), gloss(T, look.lift)), 0, -1.35, 0));
  g.add(at(ring(T, 1.27, 0.06, gloss(T, look.frame)), 0, -1.17, 0, Math.PI / 2, 0, 0));
  // the body (front face painted), the frame trims and the slanted top
  const body = rbox(T, 1.5, 1.8, 1.1, 0.16, bodyMat); body.position.y = -0.3; g.add(body);
  for (const y of [-1.15, 0.55]) g.add(at(rbox(T, 1.6, 0.14, 1.2, 0.06, o.metal ? metal(T, look.frame, 0.25) : gloss(T, look.frame)), 0, y, 0));
  g.add(at(rbox(T, 1.85, 0.24, 1.35, 0.1, gloss(T, look.top, { emissive: look.top, ei: 0.12 })), 0, 0.78, 0.08, 0.38, 0, 0));
  // the player's colour band down the front
  g.add(at(rbox(T, 0.22, 1.55, 0.06, 0.03, glow(T, 0x5fe6ff, 0.8)), -0.5, -0.32, 0.56));
  return g;
}
const stripes = (c, w) => (x, W, H) => { x.fillStyle = css(c); for (let i = -H; i < W + H; i += w * 2) { x.beginPath(); x.moveTo(i, 0); x.lineTo(i + w, 0); x.lineTo(i + w - H * 0.6, H); x.lineTo(i - H * 0.6, H); x.fill(); } };
const dots = (c, r, n, seed = 1) => (x, W, H) => { let s = seed; const rnd = () => (s = (s * 9301 + 49297) % 233280) / 233280; x.fillStyle = css(c); for (let i = 0; i < n; i++) { x.beginPath(); x.arc(rnd() * W, rnd() * H, r * (0.6 + rnd() * 0.8), 0, 7); x.fill(); } };
const V = [0.45, 0.25, 1];

export const models = {
  podium_classic_podium(T) {
    const g = podium(T, { body: 0xf6f4ff, top: 0xffffff, frame: 0xc9c3e6, lift: 0xe6e2f8 });
    return { object: g, view: V };
  },
  podium_bubblegum(T) {
    const g = podium(T, { body: hex(255, 150, 210), top: hex(255, 92, 176), frame: hex(150, 30, 100), lift: hex(255, 196, 228) }, dots(0xffe0f2, 18, 22, 3));
    for (const [x, y, r] of [[1.0, 0.6, 0.3], [1.2, 1.15, 0.2], [0.85, 1.5, 0.14]]) g.add(at(new T.Mesh(new T.SphereGeometry(r, 32, 20), gloss(T, 0xffb3e0, { opacity: 0.6 })), x, y, 0.3));
    return { object: g, view: V };
  },
  podium_candy_stripe(T) {
    const g = podium(T, { body: hex(255, 250, 252), top: hex(255, 59, 92), frame: hex(170, 20, 50), lift: hex(255, 228, 234) }, stripes(0xff3b5c, 26));
    const cane = new T.Mesh(new T.TorusGeometry(0.25, 0.08, 12, 32, Math.PI), gloss(T, 0xff3b5c)); cane.position.set(1.05, 1.05, 0.3); g.add(cane);
    g.add(at(new T.Mesh(new T.CylinderGeometry(0.08, 0.08, 0.8, 16), gloss(T, 0xffffff)), 1.3, 0.65, 0.3));
    return { object: g, view: V };
  },
  podium_ocean(T) {
    const g = podium(T, { body: hex(42, 125, 255), top: hex(20, 200, 255), frame: hex(10, 40, 120), lift: hex(150, 210, 255) }, (x, W, H) => {
      x.strokeStyle = "#9fe6ff"; x.lineWidth = 12; for (let y = 40; y < H; y += 60) { x.beginPath(); for (let i = 0; i <= W; i += 8) x.lineTo(i, y + Math.sin(i / 22) * 10); x.stroke(); } });
    for (const [x, y, r] of [[1.0, 0.9, 0.14], [1.15, 1.25, 0.1], [0.95, 1.55, 0.08]]) g.add(at(new T.Mesh(new T.SphereGeometry(r, 20, 14), gloss(T, 0xcff6ff, { opacity: 0.7 })), x, y, 0.3));
    return { object: g, view: V };
  },
  podium_retro_arcade(T) {
    const g = podium(T, { body: hex(30, 22, 82), top: hex(255, 79, 168), frame: hex(12, 8, 48), lift: hex(60, 44, 140) }, (x, W, H) => {
      const px = 22, inv = ["0011100", "0111110", "1101011", "1111111", "0101010", "1000001"]; const cs = ["#ff4fa8", "#5fe6ff", "#ffc93a"];
      for (let k = 0; k < 3; k++) inv.forEach((row, r) => [...row].forEach((v, c) => { if (v === "1") { x.fillStyle = cs[k]; x.fillRect(30 + c * px * 0.9 + (k % 2) * 30, 20 + k * 100 + r * px * 0.9, px * 0.85, px * 0.85); } })); });
    g.add(at(new T.Mesh(new T.CylinderGeometry(0.06, 0.06, 0.45, 12), gloss(T, 0x222222)), 1.0, 1.15, 0.2));
    g.add(at(new T.Mesh(new T.SphereGeometry(0.17, 20, 14), gloss(T, 0xff4757)), 1.0, 1.42, 0.2));
    return { object: g, view: V };
  },
  podium_neon_grid(T) {
    const g = podium(T, { body: hex(18, 10, 36), top: hex(63, 224, 255), frame: hex(255, 79, 168), lift: hex(30, 18, 60) }, (x, W, H) => {
      x.strokeStyle = "#3fe0ff"; x.lineWidth = 5; x.shadowColor = "#3fe0ff"; x.shadowBlur = 12; for (let i = 0; i <= W; i += 40) { x.beginPath(); x.moveTo(i, 0); x.lineTo(i, H); x.stroke(); } for (let j = 0; j <= H; j += 40) { x.beginPath(); x.moveTo(0, j); x.lineTo(W, j); x.stroke(); } });
    return { object: g, view: V };
  },
  podium_frost(T) {
    const g = podium(T, { body: hex(220, 242, 255), top: hex(160, 220, 255), frame: hex(70, 130, 200), lift: hex(235, 248, 255) }, (x, W, H) => {
      x.strokeStyle = "#6fb4ff"; x.lineWidth = 6; x.lineCap = "round"; for (const [cx, cy, r] of [[70, 80, 40], [180, 170, 50], [80, 250, 32]]) for (let k = 0; k < 6; k++) { const a = k * Math.PI / 3; x.beginPath(); x.moveTo(cx, cy); x.lineTo(cx + Math.cos(a) * r, cy + Math.sin(a) * r); x.stroke(); } }, { glass: true });
    const flake = extrude(T, starShape(T, 6, 0.38, 0.12), 0.08, gloss(T, 0xe8f6ff, { emissive: 0xb3e0ff, ei: 0.3 }), 0.03); flake.position.set(1.05, 1.1, 0.3); g.add(flake);
    return { object: g, view: V };
  },
  podium_lava(T) {
    const g = podium(T, { body: hex(40, 34, 46), top: hex(255, 106, 0), frame: hex(20, 16, 24), lift: hex(60, 50, 66) }, (x, W, H) => {
      x.strokeStyle = "#ff7a1f"; x.lineWidth = 9; x.shadowColor = "#ffb020"; x.shadowBlur = 16; for (const pts of [[[20, 30], [90, 110], [70, 190], [140, 300]], [[230, 20], [170, 120], [210, 210], [160, 300]], [[90, 110], [170, 120]]]) { x.beginPath(); pts.forEach(([a, b], i) => (i ? x.lineTo(a, b) : x.moveTo(a, b))); x.stroke(); } });
    for (const [px, py, r] of [[1.0, 0.75, 0.12], [1.2, 1.15, 0.09], [0.9, 1.45, 0.07]]) g.add(at(new T.Mesh(new T.SphereGeometry(r, 16, 12), glow(T, 0xff7a1f, 1.2)), px, py, 0.3));
    return { object: g, view: V };
  },
  podium_galaxy(T) {
    const g = podium(T, { body: hex(48, 24, 130), top: hex(170, 90, 255), frame: hex(12, 6, 48), lift: hex(70, 40, 160) }, (x, W, H) => {
      const grd = x.createRadialGradient(W * 0.55, H * 0.45, 10, W * 0.55, H * 0.45, 160); grd.addColorStop(0, "rgba(255,120,220,0.9)"); grd.addColorStop(0.5, "rgba(140,80,255,0.5)"); grd.addColorStop(1, "rgba(0,0,0,0)"); x.fillStyle = grd; x.fillRect(0, 0, W, H);
      dots(0xffffff, 3, 70, 7)(x, W, H); });
    spark(T, g, [[1.05, 1.0, 0.3], [1.25, 0.45, 0.2], [0.85, 1.5, 0.16]]);
    return { object: g, view: V };
  },
  podium_gold_rush(T) {
    const g = podium(T, { body: hex(255, 214, 90), top: hex(255, 190, 40), frame: hex(150, 90, 0), lift: hex(255, 226, 130) }, (x, W, H) => {
      x.fillStyle = "#ff4fa8"; for (const [cx, cy] of [[80, 90], [180, 170], [90, 250]]) { x.beginPath(); x.moveTo(cx, cy - 24); x.lineTo(cx + 18, cy); x.lineTo(cx, cy + 24); x.lineTo(cx - 18, cy); x.fill(); } }, { metal: true });
    for (const [x, y, z, rx] of [[0.95, -1.35, 0.8, 1.2], [1.35, -1.3, 0.3, 1.5], [0.55, -1.42, 1.1, 1.0]]) g.add(at(new T.Mesh(new T.CylinderGeometry(0.22, 0.22, 0.07, 32), metal(T, 0xffc93a, 0.15)), x, y, z, rx, 0, 0.3));
    return { object: g, view: V };
  },
  podium_royal(T) {
    const g = podium(T, { body: hex(180, 18, 58), top: hex(255, 207, 74), frame: hex(80, 4, 24), lift: hex(140, 10, 44) }, (x, W, H) => {
      x.fillStyle = "#ffcf4a"; x.beginPath(); x.moveTo(128, 80); x.lineTo(190, 110); x.lineTo(180, 210); x.lineTo(128, 250); x.lineTo(76, 210); x.lineTo(66, 110); x.closePath(); x.fill();
      x.fillStyle = "#8a0a2c"; x.beginPath(); x.moveTo(128, 100); x.lineTo(172, 122); x.lineTo(164, 200); x.lineTo(128, 228); x.lineTo(92, 200); x.lineTo(84, 122); x.closePath(); x.fill(); });
    const c = new T.Shape(); c.moveTo(-0.45, -0.2); c.lineTo(-0.5, 0.2); c.lineTo(-0.25, 0.02); c.lineTo(0, 0.3); c.lineTo(0.25, 0.02); c.lineTo(0.5, 0.2); c.lineTo(0.45, -0.2); c.closePath();
    const crown = extrude(T, c, 0.16, metal(T, 0xffc93a, 0.15), 0.05); crown.position.set(0, 1.55, 0.1); g.add(crown);
    return { object: g, view: [0.45, 0.2, 1] };
  },
  async podium_vip_podium(T) {
    const g = podium(T, { body: hex(30, 30, 40), top: hex(255, 207, 74), frame: hex(8, 8, 12), lift: hex(24, 24, 32) }, (x, W, H) => {
      x.strokeStyle = "#ffcf4a"; x.lineWidth = 8; x.strokeRect(24, 24, W - 48, H - 48); }, { glass: false });
    const t = await text3d(T, "VIP", 0.36, 0.08, metal(T, 0xffcf4a, 0.15), 0.02); t.position.set(0.12, -0.2, 0.6); g.add(t);
    for (const s of [-1, 1]) { const cm = glow(T, 0xfff1b0, 1.0); cm.transparent = true; cm.opacity = 0.4; cm.depthWrite = false; const cone = new T.Mesh(new T.ConeGeometry(0.35, 1.8, 24, 1, true), cm); at(cone, s * 1.05, 0.2, -0.2, 0, 0, s * 0.35); g.add(cone); }
    return { object: g, view: V };
  },
};
