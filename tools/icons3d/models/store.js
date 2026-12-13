// Currency, crate and store icons (the coin and the Aura Crate are in
// samples.js). The store items also go to the Roblox website as 512x512.
import { gloss, metal, glow, rbox, at, extrude, starShape, sparkle, text3d, lathe, ring, gem, tube } from "./helpers.js";

const GOLD = 0xffc93a, GOLD_DEEP = 0xe89a12, PINK = 0xff4fa8, PURPLE = 0x6a34e0, TEAL = 0x2fe0c8, CREAM = 0xfff3d6,
  CYAN = 0x5fe6ff, GREEN = 0x3ddc6a, RED = 0xff4757, ORANGE = 0xff7a1f, VIOLET = 0x8f63ff, BLACK = 0x1a1230;

// the game's gem: a brilliant-cut pink jewel (crown, girdle, pavilion)
function jewel(T, r, color) {
  const g = new T.Group();
  const mat = gloss(T, color, { flat: true, emissive: color, ei: 0.22, rough: 0.12 });
  const crown = new T.Mesh(new T.CylinderGeometry(r * 0.55, r, r * 0.45, 8, 1), mat); crown.position.y = r * 0.22; g.add(crown);
  const pav = new T.Mesh(new T.ConeGeometry(r, r * 1.05, 8, 1), mat); pav.rotation.x = Math.PI; pav.position.y = -r * 0.52; g.add(pav);
  const table = new T.Mesh(new T.CylinderGeometry(r * 0.55, r * 0.55, 0.02, 8), gloss(T, 0xffffff, { flat: true, opacity: 0.5 })); table.position.y = r * 0.45; g.add(table);
  g.rotation.set(0.12, 0.3, 0);
  return g;
}
function crateBox(T, body, lid, band) { // a prize box with its lid tipped open
  const g = new T.Group();
  g.add(at(rbox(T, 2, 1.45, 2, 0.18, gloss(T, body)), 0, -0.3, 0));
  for (const x of [-0.62, 0.62]) g.add(at(rbox(T, 0.2, 1.5, 2.06, 0.06, metal(T, band, 0.2)), x, -0.3, 0));
  g.add(at(rbox(T, 2.06, 0.18, 2.06, 0.06, metal(T, band, 0.2)), 0, -0.95, 0));
  const l = new T.Group(); l.position.set(0, 0.42, -1.0);
  l.add(at(rbox(T, 2.18, 0.42, 2.18, 0.14, gloss(T, lid)), 0, 0.2, 1.0));
  for (const x of [-0.62, 0.62]) l.add(at(rbox(T, 0.22, 0.46, 2.22, 0.06, metal(T, band, 0.2)), x, 0.2, 1.0));
  l.rotation.x = -0.55; g.add(l);
  return g;
}

export const models = {
  // the gem currency
  gem(T) {
    const g = new T.Group(); g.add(jewel(T, 1.1, PINK));
    g.add(at(sparkle(T, 0.38, glow(T, 0xfff6c8, 1.2)), 0.85, 0.75, 0.5));
    return { object: g, view: [0.3, 0.3, 1] };
  },

  // the Style Crate: a teal box, a podium and a paper plane popping out
  crate_style(T) {
    const g = crateBox(T, TEAL, 0xffe07a, PINK);
    g.add(at(new T.Mesh(new T.CylinderGeometry(0.85, 0.85, 0.06, 40), glow(T, 0xb8fff4, 0.9)), 0, 0.45, 0));
    g.add(at(rbox(T, 0.55, 0.8, 0.5, 0.1, gloss(T, PURPLE)), -0.25, 0.95, 0));
    g.add(at(rbox(T, 0.75, 0.14, 0.6, 0.05, gloss(T, 0xffffff)), -0.25, 1.4, 0.03, 0.35, 0, 0));
    const pl = new T.Shape(); pl.moveTo(0, 0.45); pl.lineTo(0.3, -0.35); pl.lineTo(0, -0.18); pl.lineTo(-0.3, -0.35); pl.closePath();
    const plane = extrude(T, pl, 0.05, gloss(T, 0xffffff), 0.03); at(plane, 0.65, 1.55, 0.2, -0.4, 0.4, -0.7); g.add(plane);
    for (const [x, y, s] of [[-1.0, 1.5, 0.26], [1.05, 1.0, 0.22]]) g.add(at(sparkle(T, s, glow(T, 0xfff6c8, 1.2)), x, y, 0.3));
    return { object: g, view: [0.5, 0.42, 1] };
  },

  // the Gem Crate: a black-and-gold vault box spilling pink gems
  crate_gem(T) {
    const g = crateBox(T, BLACK, 0x2a1d4a, GOLD);
    g.add(at(new T.Mesh(new T.CylinderGeometry(0.85, 0.85, 0.06, 40), glow(T, 0xff9ad0, 0.9)), 0, 0.45, 0));
    const big = jewel(T, 0.55, PINK); big.position.set(0, 1.15, 0); g.add(big);
    for (const [x, y, z, c] of [[-0.55, 0.75, 0.2, CYAN], [0.55, 0.7, 0.3, VIOLET], [0.25, 0.65, 0.7, PINK]]) { const j = jewel(T, 0.25, c); j.position.set(x, y, z); g.add(j); }
    const plate = gem(T, 0.25, metal(T, GOLD, 0.15)); plate.position.set(0, -0.3, 1.06); plate.scale.z = 0.35; g.add(plate);
    for (const [x, y, s] of [[-1.0, 1.5, 0.28], [0.9, 1.7, 0.22]]) g.add(at(sparkle(T, s, glow(T, 0xfff6c8, 1.2)), x, y, 0.3));
    return { object: g, view: [0.5, 0.42, 1] };
  },

  // VIP pass: a gold ticket with VIP in black glass and a crown
  async store_vip(T) {
    const g = new T.Group();
    const s = new T.Shape(); const w = 1.6, h = 0.95;
    s.moveTo(-w, h); s.lineTo(w, h); s.lineTo(w, 0.28); s.absarc(w, 0, 0.28, Math.PI / 2, -Math.PI / 2, true); s.lineTo(w, -h); s.lineTo(-w, -h); s.lineTo(-w, -0.28); s.absarc(-w, 0, 0.28, -Math.PI / 2, Math.PI / 2, true); s.closePath();
    g.add(extrude(T, s, 0.22, metal(T, GOLD, 0.16), 0.07));
    const inner = extrude(T, s, 0.06, gloss(T, BLACK), 0.03); inner.scale.set(0.82, 0.72, 1); inner.position.z = 0.17; g.add(inner);
    const t = await text3d(T, "VIP", 0.62, 0.16, metal(T, 0xffe07a, 0.15), 0.035); t.position.set(0, -0.12, 0.32); g.add(t);
    const c = new T.Shape(); c.moveTo(-0.45, -0.18); c.lineTo(-0.5, 0.22); c.lineTo(-0.25, 0.04); c.lineTo(0, 0.32); c.lineTo(0.25, 0.04); c.lineTo(0.5, 0.22); c.lineTo(0.45, -0.18); c.closePath();
    const crown = extrude(T, c, 0.14, metal(T, GOLD, 0.15), 0.04); crown.position.set(0, 1.25, 0.15); g.add(crown);
    for (const x of [-0.5, 0, 0.5]) g.add(at(new T.Mesh(new T.SphereGeometry(0.07, 16, 12), glow(T, PINK, 0.8)), x, x === 0 ? 1.59 : 1.47, 0.22));
    g.rotation.z = 0.12;
    return { object: g, view: [0.3, 0.25, 1] };
  },

  // Lucky Pass: a green four-leaf clover on a gold coin, with sparkles
  store_luck(T) {
    const g = new T.Group();
    const coin = new T.Mesh(new T.CylinderGeometry(1.2, 1.2, 0.3, 64), metal(T, GOLD, 0.18)); coin.rotation.x = Math.PI / 2; g.add(coin);
    g.add(at(ring(T, 1.12, 0.09, metal(T, 0xffe07a, 0.15)), 0, 0, 0.15));
    for (let k = 0; k < 4; k++) {
      const a = k * Math.PI / 2 + Math.PI / 4;
      const h = new T.Shape(); h.moveTo(0, 0); h.bezierCurveTo(-0.55, 0.3, -0.4, 0.8, 0, 0.6); h.bezierCurveTo(0.4, 0.8, 0.55, 0.3, 0, 0);
      const leaf = extrude(T, h, 0.12, gloss(T, GREEN), 0.05); leaf.geometry.translate(0, 0.33, 0); leaf.rotation.z = a; leaf.position.z = 0.3; g.add(leaf);
    }
    g.add(tube(T, [[0, 0, 0.32], [0.15, -0.4, 0.35], [0.35, -0.75, 0.32]], 0.07, gloss(T, 0x22a84a), 24));
    for (const [x, y, s] of [[1.05, 1.0, 0.32], [-1.15, -0.8, 0.25]]) g.add(at(sparkle(T, s, glow(T, 0xfff6c8, 1.2)), x, y, 0.4));
    return { object: g, view: [0.3, 0.2, 1] };
  },

  // gem packs, small to huge: one gem; a pouch; a chest; a vault
  store_gems_s(T) { // a little heap of three gems on a gold dish
    const g = new T.Group();
    const dish = lathe(T, [[0, -0.2], [1.1, -0.15], [1.35, 0.15], [1.2, 0.18], [0.9, -0.02], [0, -0.05]], metal(T, GOLD, 0.2)); dish.position.y = -0.7; g.add(dish);
    for (const [x, y, z, c, r] of [[-0.45, -0.25, 0.1, CYAN, 0.45], [0.45, -0.25, 0.15, VIOLET, 0.45], [0, 0.3, 0.05, PINK, 0.6]]) { const j = jewel(T, r, c); j.position.set(x, y, z); g.add(j); }
    return { object: g, view: [0.3, 0.35, 1] };
  },
  store_gems_m(T) {
    const g = new T.Group();
    g.add(lathe(T, [[0, -1], [0.95, -0.85], [1.15, -0.2], [0.85, 0.45], [0.45, 0.7], [0.5, 0.8]], gloss(T, VIOLET)));
    g.add(at(ring(T, 0.5, 0.1, metal(T, GOLD, 0.2)), 0, 0.72, 0, Math.PI / 2, 0, 0));
    for (const [x, y, z, c, r] of [[0, 1.05, 0, PINK, 0.42], [-0.35, 0.9, 0.25, CYAN, 0.28], [0.38, 0.88, 0.2, PINK, 0.3]]) { const j = jewel(T, r, c); j.position.set(x, y, z); g.add(j); }
    return { object: g, view: [0.4, 0.3, 1] };
  },
  store_gems_l(T) {
    const g = new T.Group();
    g.add(at(rbox(T, 2.4, 1.2, 1.5, 0.14, gloss(T, 0x8a3fd0)), 0, -0.4, 0));
    for (const x of [-0.8, 0.8]) g.add(at(rbox(T, 0.2, 1.25, 1.55, 0.05, metal(T, GOLD, 0.2)), x, -0.4, 0));
    const lid = new T.Mesh(new T.CylinderGeometry(0.75, 0.75, 2.4, 32, 1, false, 0, Math.PI), gloss(T, 0xa552f0)); at(lid, 0, 0.2, -0.55, 0, 0, Math.PI / 2); lid.rotation.set(-1.1, 0, Math.PI / 2); g.add(lid);
    g.add(at(new T.Mesh(new T.BoxGeometry(2.2, 0.1, 1.3), glow(T, 0xff9ad0, 0.9)), 0, 0.22, 0));
    for (const [x, z, c, r] of [[-0.6, 0.1, PINK, 0.32], [0, 0.2, CYAN, 0.4], [0.6, 0, PINK, 0.34], [-0.25, -0.3, VIOLET, 0.28], [0.35, -0.35, PINK, 0.26]]) { const j = jewel(T, r, c); j.position.set(x, 0.5, z); g.add(j); }
    g.add(at(rbox(T, 0.35, 0.45, 0.12, 0.05, metal(T, GOLD, 0.2)), 0, -0.25, 0.78));
    return { object: g, view: [0.4, 0.45, 1] };
  },
  store_gems_xl(T) {
    const g = new T.Group();
    g.add(rbox(T, 2.4, 2.4, 1.0, 0.25, metal(T, 0xc9c3e6, 0.25)));
    const door = new T.Mesh(new T.CylinderGeometry(0.95, 0.95, 0.2, 64), metal(T, GOLD, 0.18)); at(door, 0, 0, 0.55, Math.PI / 2, 0, 0); g.add(door);
    for (let k = 0; k < 6; k++) { const a = k / 6 * Math.PI * 2; g.add(at(rbox(T, 0.12, 0.5, 0.12, 0.04, metal(T, GOLD_DEEP, 0.2)), Math.cos(a) * 0.45, Math.sin(a) * 0.45, 0.75, 0, 0, a + Math.PI / 2)); }
    const center = jewel(T, 0.32, PINK); center.position.set(0, 0, 0.85); g.add(center);
    for (const [x, y, c, r] of [[-1.05, 1.2, CYAN, 0.38], [1.1, 1.15, PINK, 0.45], [1.25, -1.1, VIOLET, 0.35], [-1.2, -1.05, PINK, 0.32]]) { const j = jewel(T, r, c); j.position.set(x, y, 0.6); g.add(j); }
    return { object: g, view: [0.35, 0.3, 1] };
  },

  // Starter Pack: a gift box with a pink bow, gems peeking out
  store_starter(T) {
    const g = new T.Group();
    g.add(at(rbox(T, 2, 1.6, 2, 0.16, gloss(T, TEAL)), 0, -0.3, 0));
    g.add(at(rbox(T, 2.15, 0.45, 2.15, 0.14, gloss(T, 0x22c2ab)), 0, 0.6, 0));
    g.add(at(rbox(T, 0.35, 2.1, 2.08, 0.06, gloss(T, PINK)), 0, 0, 0));
    g.add(at(rbox(T, 2.08, 2.1, 0.35, 0.06, gloss(T, PINK)), 0, 0, 0));
    for (const s of [-1, 1]) { const loop = new T.Mesh(new T.TorusGeometry(0.38, 0.13, 16, 32), gloss(T, PINK)); loop.scale.set(1, 0.7, 1); at(loop, s * 0.42, 1.12, 0, 0, s * 0.3, s * 0.4); g.add(loop); }
    g.add(at(new T.Mesh(new T.SphereGeometry(0.2, 24, 16), gloss(T, 0xff7fc0)), 0, 1.0, 0));
    for (const [x, y, s] of [[-1.1, 1.3, 0.3], [1.15, 0.6, 0.24]]) g.add(at(sparkle(T, s, glow(T, 0xfff6c8, 1.2)), x, y, 0.4));
    return { object: g, view: [0.45, 0.4, 1] };
  },

  // the Extra Guess token: a teal token with a big "+" (a second try)
  async token_extra(T) {
    const g = new T.Group();
    const t = new T.Mesh(new T.CylinderGeometry(1.15, 1.15, 0.35, 8), gloss(T, TEAL)); t.rotation.x = Math.PI / 2; t.rotation.y = Math.PI / 8; g.add(t);
    const rim = new T.Mesh(new T.TorusGeometry(0.95, 0.08, 12, 8), metal(T, GOLD, 0.2)); rim.rotation.z = Math.PI / 8; rim.position.z = 0.2; g.add(rim);
    const p = await text3d(T, "+1", 0.72, 0.18, gloss(T, 0xffffff)); p.position.z = 0.32; g.add(p);
    return { object: g, view: [0.3, 0.2, 1] };
  },

  // LOCK IN: a gold padlock with a pink heart-shaped keyhole plate
  hud_lock(T) {
    const g = new T.Group();
    g.add(at(rbox(T, 1.8, 1.5, 0.7, 0.22, metal(T, GOLD, 0.18)), 0, -0.4, 0));
    const shackle = new T.Mesh(new T.TorusGeometry(0.6, 0.16, 16, 48, Math.PI), metal(T, 0xd9d9f0, 0.15)); shackle.position.y = 0.35; g.add(shackle);
    for (const x of [-0.6, 0.6]) g.add(at(new T.Mesh(new T.CylinderGeometry(0.16, 0.16, 0.3, 24), metal(T, 0xd9d9f0, 0.15)), x, 0.25, 0));
    g.add(at(new T.Mesh(new T.CylinderGeometry(0.3, 0.3, 0.1, 32), gloss(T, PINK)), 0, -0.3, 0.36, Math.PI / 2, 0, 0));
    g.add(at(rbox(T, 0.14, 0.4, 0.1, 0.05, gloss(T, 0x1d0d4f)), 0, -0.5, 0.4));
    return { object: g, view: [0.35, 0.2, 1] };
  },
};
