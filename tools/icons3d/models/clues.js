// One icon per clue style (clue_<id>): the thing that carries a clue word to
// the Core, mid-flight, with a little word card and a trail behind it.
import { gloss, metal, glow, rbox, at, extrude, starShape, sparkle, boltShape, featherShape, text3d, ring, gem, tube } from "./helpers.js";

const GOLD = 0xffc93a, PINK = 0xff4fa8, PURPLE = 0x6a34e0, TEAL = 0x2fe0c8, CREAM = 0xfff3d6, CYAN = 0x5fe6ff, RED = 0xff4757, ORANGE = 0xff7a1f, VIOLET = 0x8f63ff, WHITE = 0xffffff;
const spark = (T, g, list, c = 0xfff6c8) => { for (const [x, y, s, z = 0.3] of list) g.add(at(sparkle(T, s, glow(T, c, 1.2)), x, y, z)); };
async function card(T, x, y, z, rz = 0, c = CREAM) { // a word card: a cream tile with "ABC" on it
  const g = new T.Group(); g.add(rbox(T, 1.1, 0.45, 0.12, 0.08, gloss(T, c, { coat: 0.5 })));
  const t = await text3d(T, "ABC", 0.24, 0.05, gloss(T, PURPLE), 0.012); t.position.z = 0.08; g.add(t);
  return at(g, x, y, z, 0, 0, rz);
}
const trail = (T, pts, c) => tube(T, pts, 0.07, glow(T, c, 0.9), 32);

export const models = {
  async clue_classic_clue(T) { // the word arcs to the Core
    const g = new T.Group();
    const core = gem(T, 0.6, gloss(T, 0xffd75a, { flat: true, emissive: 0xffb020, ei: 0.4 })); core.position.set(0.95, -0.55, 0); g.add(core);
    g.add(at(ring(T, 0.85, 0.05, glow(T, CYAN, 1)), 0.95, -0.55, 0, 1.3, 0, 0));
    g.add(trail(T, [[-1.2, -0.9, 0], [-1.0, 0.4, 0], [-0.1, 1.0, 0], [0.7, 0.35, 0]], 0xfff1a8));
    g.add(await card(T, -0.35, 0.85, 0.3, -0.25));
    return { object: g, view: [0.2, 0.15, 1] };
  },
  async clue_paper_plane(T) {
    const g = new T.Group(); const p = gloss(T, WHITE, { coat: 0.5, rough: 0.4, side: T.DoubleSide });
    const geo = new T.BufferGeometry(); geo.setAttribute("position", new T.Float32BufferAttribute([0, 0, 1.3, -1.0, 0.1, -0.8, 0, 0, -0.5, 0, 0, 1.3, 0, 0, -0.5, 1.0, 0.1, -0.8, 0, 0, 1.3, 0, 0, -0.5, 0, -0.45, -0.7], 3)); geo.computeVertexNormals();
    const plane = new T.Mesh(geo, p); plane.rotation.set(0.5, -0.9, 0.35); plane.position.set(0.3, 0.3, 0); g.add(plane);
    g.add(tube(T, [[-1.4, -1.0, -0.3], [-0.9, -0.3, -0.2], [-0.5, 0.0, -0.1], [-0.1, 0.15, 0]], 0.04, glow(T, PINK, 0.9), 24));
    g.add(await card(T, -0.6, -0.85, 0.3, 0.2));
    return { object: g, view: [0.3, 0.25, 1] };
  },
  async clue_bubble(T) {
    const g = new T.Group();
    g.add(new T.Mesh(new T.SphereGeometry(1.1, 48, 32), gloss(T, 0xa8ecff, { opacity: 0.92, rough: 0.03, emissive: 0x6a8cff, ei: 0.12 })));
    g.add(at(new T.Mesh(new T.SphereGeometry(0.22, 16, 12), glow(T, WHITE, 1.1)), -0.45, 0.55, 0.85));
    g.add(await card(T, 0, -0.05, 1.12, 0.1));
    for (const [x, y, r] of [[-1.1, -1.05, 0.2], [-1.45, -0.6, 0.13]]) g.add(at(new T.Mesh(new T.SphereGeometry(r, 24, 16), gloss(T, 0xffc8ec, { opacity: 0.92 })), x, y, 0));
    return { object: g, view: [0.2, 0.15, 1] };
  },
  async clue_rocket(T) {
    const g = new T.Group(); const r = new T.Group(); r.rotation.z = -0.8;
    r.add(new T.Mesh(new T.CylinderGeometry(0.38, 0.42, 1.4, 32), gloss(T, WHITE)));
    r.add(at(new T.Mesh(new T.ConeGeometry(0.38, 0.6, 32), gloss(T, RED)), 0, 1.0, 0));
    r.add(at(new T.Mesh(new T.CylinderGeometry(0.2, 0.2, 0.08, 24), gloss(T, CYAN, { emissive: CYAN, ei: 0.3 })), 0, 0.3, 0.37, Math.PI / 2, 0, 0));
    r.add(at(ring(T, 0.2, 0.04, metal(T, GOLD, 0.2)), 0, 0.3, 0.42));
    for (let k = 0; k < 3; k++) { const f = rbox(T, 0.08, 0.5, 0.4, 0.03, gloss(T, RED)); const a = k * 2.1; f.position.set(Math.cos(a) * 0.42, -0.6, Math.sin(a) * 0.42); f.rotation.y = -a; g.add(f); r.add(f); }
    const fl = new T.Mesh(new T.ConeGeometry(0.28, 0.9, 24), glow(T, ORANGE, 1.1)); fl.rotation.x = Math.PI; fl.position.y = -1.15; r.add(fl);
    r.add(at(new T.Mesh(new T.ConeGeometry(0.15, 0.5, 16), glow(T, 0xfff1a8, 1.3)), 0, -1.0, 0, Math.PI, 0, 0));
    g.add(r); g.add(await card(T, 0.1, -0.95, 0.4, 0.15));
    return { object: g, view: [0.25, 0.2, 1] };
  },
  async clue_lightning(T) {
    const g = new T.Group();
    const b = extrude(T, boltShape(T, 1.6, 2.6), 0.3, glow(T, 0xffe14a, 0.9), 0.08); b.rotation.z = -0.2; g.add(b);
    const b2 = extrude(T, boltShape(T, 0.7, 1.1), 0.15, glow(T, CYAN, 1.0), 0.04); b2.position.set(-0.95, 0.75, -0.1); b2.rotation.z = 0.3; g.add(b2);
    g.add(await card(T, 0.55, -0.85, 0.35, 0.2));
    spark(T, g, [[0.95, 0.95, 0.28], [-1.0, -0.6, 0.2]]);
    return { object: g, view: [0.2, 0.15, 1] };
  },
  async clue_butterfly(T) {
    const g = new T.Group();
    for (const s of [-1, 1]) {
      const w = extrude(T, featherShape(T, 1.3, 1.5), 0.08, gloss(T, s < 0 ? PINK : VIOLET), 0.03); w.geometry.translate(0, 0.75, 0); w.position.set(s * 0.06, 0.05, 0); w.rotation.set(0, s * 0.35, -s * 1.0); g.add(w);
      const lw = extrude(T, featherShape(T, 0.8, 0.95), 0.08, gloss(T, s < 0 ? CYAN : 0xffb3e0), 0.03); lw.geometry.translate(0, 0.48, 0); lw.position.set(s * 0.06, -0.05, 0.05); lw.rotation.set(0, s * 0.35, -s * 2.3); g.add(lw);
    }
    const body = new T.Mesh(new T.CapsuleGeometry(0.1, 0.9, 8, 16), gloss(T, PURPLE)); body.position.z = 0.1; g.add(body);
    for (const s of [-1, 1]) g.add(tube(T, [[0, 0.5, 0.1], [s * 0.15, 0.85, 0.1], [s * 0.3, 1.05, 0.1]], 0.025, gloss(T, PURPLE), 12));
    g.add(await card(T, 0, -1.15, 0.35, 0));
    return { object: g, view: [0.2, 0.2, 1] };
  },
  async clue_comet(T) {
    const g = new T.Group();
    const head = new T.Mesh(new T.SphereGeometry(0.55, 40, 24), glow(T, 0xfff6e0, 1.1)); head.position.set(0.8, 0.7, 0); g.add(head);
    g.add(at(new T.Mesh(new T.SphereGeometry(0.75, 40, 24), gloss(T, CYAN, { opacity: 0.35, emissive: CYAN, ei: 0.5 })), 0.8, 0.7, 0));
    for (const [w, c, o] of [[0.55, CYAN, 0.0], [0.35, VIOLET, 0.25], [0.25, PINK, -0.25]]) { const t = new T.Mesh(new T.ConeGeometry(w, 2.4, 24), glow(T, c, 0.8)); t.material.transparent = true; t.material.opacity = 0.75; t.position.set(-0.25 + o * 0.3, -0.25 + o, -0.1); t.rotation.z = Math.PI * 0.75; g.add(t); }
    g.add(await card(T, -0.35, -0.95, 0.35, 0.15));
    return { object: g, view: [0.2, 0.15, 1] };
  },
  async clue_neon_sign(T) {
    const g = new T.Group();
    g.add(rbox(T, 2.4, 1.3, 0.2, 0.18, gloss(T, 0x1d0d4f)));
    const fp = []; const W = 1.0, H = 0.48, R = 0.14;
    for (const [cx, cy, a0] of [[W - R, H - R, 0], [-W + R, H - R, Math.PI / 2], [-W + R, -H + R, Math.PI], [W - R, -H + R, Math.PI * 1.5]]) for (let i = 0; i <= 6; i++) { const a = a0 + i / 6 * Math.PI / 2; fp.push(new T.Vector3(cx + Math.cos(a) * R, cy + Math.sin(a) * R, 0.15)); }
    g.add(new T.Mesh(new T.TubeGeometry(new T.CatmullRomCurve3(fp, true), 120, 0.05, 10, true), glow(T, CYAN, 1.2)));
    const t = await text3d(T, "ABC", 0.5, 0.08, glow(T, 0xff5cc8, 1.3), 0.02); t.position.z = 0.16; g.add(t);
    for (const x of [-0.8, 0.8]) g.add(tube(T, [[x, 0.65, 0], [x * 0.6, 1.25, 0], [0, 1.45, 0]], 0.03, metal(T, 0xd9d9f0, 0.2), 12));
    return { object: g, view: [0.25, 0.15, 1] };
  },
  async clue_gold_coin(T) {
    const g = new T.Group();
    const coin = new T.Mesh(new T.CylinderGeometry(1.1, 1.1, 0.28, 64), metal(T, GOLD, 0.16)); coin.rotation.set(Math.PI / 2, 0, 0); g.add(coin);
    g.add(at(ring(T, 1.02, 0.08, metal(T, 0xffe07a, 0.15)), 0, 0, 0.14));
    g.add(await card(T, 0, 0, 0.25, -0.12, 0xfff8e6));
    for (const [x, y] of [[-1.25, -0.85], [-1.55, -0.35]]) { const c = new T.Mesh(new T.CylinderGeometry(0.22, 0.22, 0.06, 32), metal(T, GOLD, 0.15)); at(c, x, y, 0, 1.2, 0, 0.4); g.add(c); }
    g.rotation.y = 0.25; spark(T, g, [[1.0, 0.95, 0.3]]);
    return { object: g, view: [0.2, 0.15, 1] };
  },
  async clue_firework(T) {
    const g = new T.Group();
    const shell = new T.Group(); shell.rotation.z = -0.55;
    shell.add(new T.Mesh(new T.CylinderGeometry(0.4, 0.4, 1.1, 32), gloss(T, PINK)));
    for (const y of [-0.3, 0.2]) shell.add(at(new T.Mesh(new T.CylinderGeometry(0.42, 0.42, 0.1, 32), metal(T, GOLD, 0.2)), 0, y, 0));
    shell.add(at(new T.Mesh(new T.SphereGeometry(0.4, 32, 16, 0, Math.PI * 2, 0, Math.PI / 2), gloss(T, PINK)), 0, 0.55, 0));
    shell.add(tube(T, [[0, -0.55, 0], [0.1, -0.95, 0], [0, -1.3, 0]], 0.04, gloss(T, 0x333333), 12));
    shell.add(at(new T.Mesh(new T.SphereGeometry(0.12, 16, 12), glow(T, ORANGE, 1.3)), 0, -1.32, 0));
    shell.position.set(-0.4, -0.3, 0); g.add(shell);
    for (let k = 0; k < 10; k++) { const a = k / 10 * Math.PI * 2; const c = [GOLD, CYAN, PINK, 0xfff1a8][k % 4]; g.add(tube(T, [[0.85 + Math.cos(a) * 0.15, 0.85 + Math.sin(a) * 0.15, 0], [0.85 + Math.cos(a) * 0.7, 0.85 + Math.sin(a) * 0.7, 0]], 0.045, glow(T, c, 1.1), 6)); g.add(at(new T.Mesh(new T.SphereGeometry(0.08, 12, 8), glow(T, c, 1.3)), 0.85 + Math.cos(a) * 0.75, 0.85 + Math.sin(a) * 0.75, 0)); }
    g.add(await card(T, 0.5, -1.05, 0.35, 0.1));
    return { object: g, view: [0.2, 0.15, 1] };
  },
};
