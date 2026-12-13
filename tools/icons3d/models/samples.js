// Hit 95's three sample icons (for the owner's yes before the full set): the
// coin, the Aura Crate and the WORD BOOK button. One object each, glossy, in
// the Showtime palette; the outline and lip come from render.html.
import { gloss, metal, glow, rbox, at, extrude, starShape, sparkle } from "./helpers.js";

const GOLD = 0xffc93a, GOLD_DEEP = 0xe89a12, PINK = 0xff4fa8, PURPLE = 0x6a34e0, TEAL = 0x2fe0c8, CREAM = 0xfff3d6, CYAN = 0x5fe6ff;

export const models = {
  // the coin: a thick gold coin with a raised rim and the Core embossed on
  // it (a faceted gem inside a ring), tipped toward you
  coin(T) {
    const g = new T.Group();
    const face = new T.Mesh(new T.CylinderGeometry(1.2, 1.2, 0.34, 64), metal(T, GOLD, 0.18)); face.rotation.x = Math.PI / 2; g.add(face);
    const edge = new T.Mesh(new T.CylinderGeometry(1.22, 1.22, 0.26, 64, 1, true), metal(T, GOLD_DEEP, 0.3)); edge.rotation.x = Math.PI / 2; g.add(edge);
    for (const z of [0.17, -0.17]) { const rim = new T.Mesh(new T.TorusGeometry(1.12, 0.1, 16, 64), metal(T, 0xffe07a, 0.15)); rim.position.z = z; g.add(rim); }
    const ring = new T.Mesh(new T.TorusGeometry(0.62, 0.075, 16, 64), metal(T, GOLD_DEEP, 0.2)); ring.position.z = 0.2; g.add(ring);
    const gem = new T.Mesh(new T.OctahedronGeometry(0.42, 0), metal(T, 0xffe9a0, 0.12)); gem.scale.set(0.8, 1, 0.45); gem.position.z = 0.22; g.add(gem);
    // little studs round the face, like the marquee bulbs
    for (let k = 0; k < 16; k++) { const a = k / 16 * Math.PI * 2; const s = new T.Mesh(new T.SphereGeometry(0.05, 12, 8), metal(T, 0xfff2c0, 0.1)); s.position.set(Math.cos(a) * 0.9, Math.sin(a) * 0.9, 0.19); g.add(s); }
    return { object: g, view: [0.45, 0.25, 1] };
  },

  // the Aura Crate: a candy prize box, its lid popping open with an aura's
  // rings of light rising out of it
  crate_aura(T) {
    const g = new T.Group();
    const body = rbox(T, 2, 1.45, 2, 0.18, gloss(T, PURPLE)); body.position.y = -0.3; g.add(body);
    // gold bands round the box and a gold "95" plate on the front (a gem)
    for (const x of [-0.62, 0.62]) g.add(at(rbox(T, 0.2, 1.5, 2.06, 0.06, metal(T, GOLD, 0.2)), x, -0.3, 0));
    g.add(at(rbox(T, 2.06, 0.18, 2.06, 0.06, metal(T, GOLD, 0.2)), 0, -0.95, 0));
    const gem = new T.Mesh(new T.OctahedronGeometry(0.3, 0), gloss(T, PINK, { emissive: PINK, ei: 0.35 })); gem.scale.set(1, 1.15, 0.5); gem.position.set(0, -0.3, 1.06); g.add(gem);
    // the lid, hinged at the back, tipped open
    const lid = new T.Group(); lid.position.set(0, 0.42, -1.0);
    lid.add(at(rbox(T, 2.18, 0.42, 2.18, 0.14, gloss(T, PINK)), 0, 0.2, 1.0));
    for (const x of [-0.62, 0.62]) lid.add(at(rbox(T, 0.22, 0.46, 2.22, 0.06, metal(T, GOLD, 0.2)), x, 0.2, 1.0));
    lid.rotation.x = -0.55; g.add(lid);
    // light spilling out of the gap, and the aura's rings rising
    // a glowing gold opening, and rays of light fanning up out of it
    const mouth = new T.Mesh(new T.CylinderGeometry(0.85, 0.85, 0.06, 40), glow(T, 0xffd75a, 1.1)); mouth.position.y = 0.45; g.add(mouth);
    for (let k = 0; k < 7; k++) { const a = (k - 3) * 0.24; const ray = new T.Mesh(new T.ConeGeometry(0.13, 1.5, 12), glow(T, k % 2 ? 0xfff1a8 : 0xffc93a, 1.1)); ray.rotation.set(Math.PI, 0, 0); at(ray, Math.sin(a) * 0.9, 1.15, 0.1, Math.PI + 0.25, 0, -a); g.add(ray); }
    const rings = [[0.72, 1.05, CYAN, 0.25], [0.55, 1.55, PINK, -0.3], [0.38, 1.98, GOLD, 0.2]];
    for (const [r, y, c, tilt] of rings) { const t = new T.Mesh(new T.TorusGeometry(r, 0.07, 16, 64), glow(T, c, 1.0)); at(t, 0, y, 0, Math.PI / 2 + tilt, 0, tilt * 0.6); g.add(t); }
    const orb = new T.Mesh(new T.SphereGeometry(0.26, 32, 16), glow(T, 0xffffff, 1.4)); orb.position.y = 1.55; g.add(orb);
    for (const [x, y, s] of [[-0.95, 1.5, 0.28], [0.98, 1.2, 0.22], [0.6, 2.25, 0.2]]) g.add(at(sparkle(T, s, glow(T, 0xfff6c8, 1.2)), x, y, 0.3));
    return { object: g, view: [0.5, 0.42, 1] };
  },

  // the WORD BOOK: a fat teal book with cream pages, a pink ribbon and a gold
  // stamp on its cover (the book fills with stamps)
  hud_book(T) {
    const g = new T.Group();
    const cover = gloss(T, TEAL);
    g.add(at(rbox(T, 1.75, 2.3, 0.16, 0.06, cover), 0.06, 0, 0.42)); // front cover
    g.add(at(rbox(T, 1.75, 2.3, 0.16, 0.06, cover), 0.06, 0, -0.42)); // back cover
    g.add(at(rbox(T, 0.3, 2.3, 1.0, 0.12, gloss(T, 0x1fb8a6)), -0.8, 0, 0)); // spine
    g.add(at(rbox(T, 1.62, 2.14, 0.72, 0.04, gloss(T, CREAM, { coat: 0.3, rough: 0.6 })), 0.12, 0, 0)); // the pages
    for (let k = -3; k <= 3; k++) g.add(at(rbox(T, 0.02, 2.1, 0.7, 0.005, gloss(T, 0xe9dcbc, { coat: 0, rough: 0.8 })), 0.935, 0, k * 0.1));
    // gold corners on the spine, a gold band
    for (const y of [0.95, -0.95]) g.add(at(rbox(T, 0.34, 0.16, 1.04, 0.05, metal(T, GOLD, 0.2)), -0.8, y, 0));
    // the stamp: a gold seal with a star, on the cover
    const seal = new T.Mesh(new T.CylinderGeometry(0.5, 0.5, 0.1, 48), metal(T, GOLD, 0.18)); at(seal, 0.12, 0.25, 0.53, Math.PI / 2, 0, 0); g.add(seal);
    const sealRim = new T.Mesh(new T.TorusGeometry(0.5, 0.05, 12, 48), metal(T, GOLD_DEEP, 0.2)); at(sealRim, 0.12, 0.25, 0.57); g.add(sealRim);
    const star = extrude(T, starShape(T, 5, 0.3, 0.13), 0.08, gloss(T, PINK), 0.03); star.position.set(0.12, 0.25, 0.62); g.add(star);
    // a pink ribbon hanging out of the pages
    const rib = new T.Shape(); rib.moveTo(-0.11, 0); rib.lineTo(0.11, 0); rib.lineTo(0.11, -0.7); rib.lineTo(0, -0.56); rib.lineTo(-0.11, -0.7); rib.closePath();
    const ribbon = extrude(T, rib, 0.02, gloss(T, PINK), 0.01); ribbon.position.set(0.45, -1.35, 0.1); g.add(ribbon);
    // a line of "words" on the cover (bars, no text)
    for (const [y, w] of [[-0.5, 1.0], [-0.72, 0.7]]) g.add(at(rbox(T, w, 0.1, 0.04, 0.04, gloss(T, 0xffffff)), 0.12, y, 0.51));
    return { object: g, view: [0.6, 0.25, 1] };
  },
};
