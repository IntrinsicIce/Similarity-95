// One icon per aura (aura_<id>), each its own object built round the aura's
// theme (Collectibles). The outline and lip come from render.html.
import { gloss, metal, glow, rbox, at, extrude, starShape, sparkle, flameShape, boltShape, featherShape, text3d, lathe, ring, gem, tube } from "./helpers.js";

const GOLD = 0xffc93a, GOLD_DEEP = 0xe89a12, PINK = 0xff4fa8, PURPLE = 0x6a34e0, TEAL = 0x2fe0c8, CREAM = 0xfff3d6,
  CYAN = 0x5fe6ff, GREEN = 0x3ddc6a, RED = 0xff4757, ORANGE = 0xff7a1f, BLUE = 0x3d8bff, VIOLET = 0x8f63ff, WHITE = 0xffffff;
const spark = (T, g, list, c = 0xfff6c8) => { for (const [x, y, s, z = 0.3] of list) g.add(at(sparkle(T, s, glow(T, c, 1.2)), x, y, z)); };

export const models = {
  aura_spotlight(T) { // a stage lamp up top pouring a warm cone onto a gold star
    const g = new T.Group();
    const L = [-0.85, 1.05], S = [0.75, -1.05];
    const th = Math.atan2(S[0] - L[0], L[1] - S[1]); // turns -y (the beam) toward the star
    const beam = new T.Group(); beam.position.set(L[0], L[1], 0); beam.rotation.z = th;
    beam.add(lathe(T, [[0.28, 0.75], [0.42, 0.45], [0.5, -0.15], [0.56, -0.22]], gloss(T, PURPLE, { side: T.DoubleSide })));
    beam.add(at(ring(T, 0.54, 0.07, metal(T, GOLD, 0.2)), 0, -0.2, 0, Math.PI / 2, 0, 0));
    beam.add(at(new T.Mesh(new T.CircleGeometry(0.5, 32), glow(T, 0xfff1a8, 1.4)), 0, -0.18, 0, Math.PI / 2, 0, 0));
    const len = Math.hypot(L[0] - S[0], L[1] - S[1]) - 0.2;
    const cm = glow(T, 0xfff1b0, 1.1); cm.transparent = true; cm.opacity = 0.55; cm.side = T.DoubleSide; cm.depthWrite = false;
    const cone = new T.Mesh(new T.ConeGeometry(0.95, len, 40, 1, true), cm); cone.position.y = -0.2 - len / 2; beam.add(cone);
    g.add(beam);
    g.add(at(new T.Mesh(new T.CylinderGeometry(1.0, 1.0, 0.08, 48), glow(T, 0xffe07a, 0.8)), S[0], S[1] - 0.15, 0));
    const st = extrude(T, starShape(T, 5, 0.6, 0.26), 0.2, metal(T, GOLD, 0.16), 0.06); st.position.set(S[0], S[1] + 0.45, 0.2); g.add(st);
    spark(T, g, [[1.25, 0.6, 0.26], [-0.2, -0.9, 0.2]]);
    return { object: g, view: [0.3, 0.2, 1] };
  },
  aura_confetti_drift(T) { // a swirl of tumbling confetti round a ring
    const g = new T.Group(); const cs = [PINK, GOLD, CYAN, GREEN, VIOLET];
    g.add(at(ring(T, 1.1, 0.05, glow(T, 0xffd0ea, 0.7)), 0, -0.8, 0, Math.PI / 2 - 0.25, 0, 0));
    for (let k = 0; k < 26; k++) {
      const t = k / 26, a = t * Math.PI * 4.2, r = 1.15 - t * 0.6;
      const piece = rbox(T, 0.32, 0.16, 0.05, 0.02, gloss(T, cs[k % 5]));
      at(piece, Math.cos(a) * r, -0.85 + t * 2.0, Math.sin(a) * r, k * 0.7, k * 1.3, k * 0.4); g.add(piece);
    }
    for (let k = 0; k < 5; k++) { const c = tube(T, [[0, 0, 0], [0.1, 0.12, 0], [0.2, 0, 0], [0.3, 0.12, 0]], 0.035, gloss(T, cs[(k + 2) % 5]), 16); at(c, Math.cos(k * 1.3) * 0.8, -0.3 + k * 0.35, Math.sin(k * 1.3) * 0.8, 0, k, 0.3); g.add(c); }
    return { object: g, view: [0.3, 0.3, 1] };
  },
  aura_neon_outline(T) { // a pink neon tube tracing a figure, on a dark sign
    const g = new T.Group();
    g.add(at(rbox(T, 2.1, 2.6, 0.2, 0.18, gloss(T, 0x1d0d4f)), 0, 0, -0.2));
    const neon = glow(T, 0xff5cc8, 1.3);
    g.add(at(ring(T, 0.33, 0.07, neon), 0, 0.72, 0));
    g.add(tube(T, [[-0.25, 0.32, 0], [-0.6, 0.1, 0], [-0.7, -0.5, 0], [-0.45, -0.55, 0], [-0.4, -0.05, 0], [-0.35, -1.05, 0], [0, -1.05, 0], [0.35, -1.05, 0], [0.4, -0.05, 0], [0.45, -0.55, 0], [0.7, -0.5, 0], [0.6, 0.1, 0], [0.25, 0.32, 0], [-0.25, 0.32, 0]], 0.07, neon, 120));
    g.add(tube(T, [[-0.78, 0.95, 0.05], [-0.95, 0.2, 0.05], [-0.92, -1.15, 0.05]], 0.045, glow(T, CYAN, 1.2), 32));
    g.add(tube(T, [[0.78, 0.95, 0.05], [0.95, 0.2, 0.05], [0.92, -1.15, 0.05]], 0.045, glow(T, CYAN, 1.2), 32));
    return { object: g, view: [0.25, 0.15, 1] };
  },
  aura_bubble_pop(T) { // glossy candy bubbles, one popping
    const g = new T.Group();
    for (const [x, y, r, c] of [[-0.35, -0.3, 0.85, 0xffb3e0], [0.65, 0.55, 0.55, 0xb3f3ff], [-0.85, 0.85, 0.4, 0xe0c8ff], [0.75, -0.75, 0.38, 0xfff0a8]]) {
      g.add(at(new T.Mesh(new T.SphereGeometry(r, 48, 32), gloss(T, c, { opacity: 0.9, rough: 0.03 })), x, y, 0));
      g.add(at(new T.Mesh(new T.SphereGeometry(r * 0.22, 16, 12), glow(T, WHITE, 1.1)), x - r * 0.35, y + r * 0.4, r * 0.75));
    }
    for (let k = 0; k < 8; k++) { const a = k / 8 * Math.PI * 2; g.add(at(new T.Mesh(new T.SphereGeometry(0.08, 12, 8), gloss(T, PINK)), 0.35 + Math.cos(a) * 0.42, 1.25 + Math.sin(a) * 0.42, 0.2)); }
    spark(T, g, [[0.35, 1.25, 0.25]]);
    return { object: g, view: [0.25, 0.2, 1] };
  },
  aura_marquee(T) { // a gold ring of marquee bulbs, chasing, tipped toward you
    const g = new T.Group();
    const r = new T.Group(); r.rotation.x = 0.55;
    r.add(new T.Mesh(new T.TorusGeometry(1.2, 0.17, 20, 80), gloss(T, RED)));
    r.add(new T.Mesh(new T.TorusGeometry(1.2, 0.06, 12, 80), metal(T, GOLD, 0.2)));
    for (let k = 0; k < 16; k++) { const a = k / 16 * Math.PI * 2; const on = k % 2 === 0;
      r.add(at(new T.Mesh(new T.SphereGeometry(0.15, 20, 14), on ? glow(T, 0xfff1a8, 1.3) : gloss(T, 0xffd75a, { opacity: 0.85 })), Math.cos(a) * 1.2, Math.sin(a) * 1.2, 0.16)); }
    g.add(r);
    const st = extrude(T, starShape(T, 5, 0.5, 0.22), 0.16, metal(T, GOLD, 0.16), 0.05); st.position.set(0, 0, 0.2); g.add(st);
    return { object: g, view: [0.15, 0.2, 1] };
  },
  aura_ticker_tape(T) { // streamers spiralling up
    const g = new T.Group(); const cs = [PINK, GOLD, CYAN];
    for (let s = 0; s < 3; s++) { const pts = []; for (let i = 0; i <= 24; i++) { const t = i / 24, a = t * Math.PI * 3 + s * 2.1; pts.push([Math.cos(a) * (0.5 + t * 0.6), -1.2 + t * 2.4, Math.sin(a) * (0.5 + t * 0.6)]); }
      const m = tube(T, pts, 0.11, gloss(T, cs[s]), 160); m.scale.set(1, 1, 0.55); g.add(m); }
    spark(T, g, [[1.1, 1.2, 0.26], [-1.1, -0.9, 0.2]]);
    return { object: g, view: [0.25, 0.2, 1] };
  },
  async aura_alphabet_orbit(T) { // lettered blocks orbiting a glowing ring
    const g = new T.Group();
    g.add(at(ring(T, 1.15, 0.05, glow(T, CYAN, 1)), 0, 0, 0, 1.2, 0, 0.2));
    const letters = [["A", PINK, -1.0, 0.25, 0.3], ["B", GOLD, 0.15, -0.65, 0.6], ["C", VIOLET, 1.0, 0.3, -0.1], ["Z", TEAL, 0.0, 0.85, -0.5]];
    for (const [ch, c, x, y, z] of letters) { const b = rbox(T, 0.72, 0.72, 0.72, 0.14, gloss(T, c)); b.position.set(x, y, z); b.rotation.set(0.2, 0.35, 0.1); g.add(b);
      const t = await text3d(T, ch, 0.42, 0.08, gloss(T, WHITE), 0.02); t.position.set(0, 0, 0.38); b.add(t); }
    return { object: g, view: [0.3, 0.25, 1] };
  },
  aura_soundwave(T) { // a speaker with rings of sound pulsing out
    const g = new T.Group();
    g.add(at(rbox(T, 0.9, 1.4, 0.8, 0.16, gloss(T, PURPLE)), -0.75, 0, 0));
    g.add(at(lathe(T, [[0.05, 0], [0.42, 0.15], [0.48, 0.18]], gloss(T, 0x1d0d4f, { side: T.DoubleSide })), -0.75, 0.15, 0.4, Math.PI / 2, 0, 0));
    g.add(at(new T.Mesh(new T.SphereGeometry(0.12, 16, 12), metal(T, GOLD, 0.2)), -0.75, 0.15, 0.48));
    g.add(at(new T.Mesh(new T.CylinderGeometry(0.15, 0.15, 0.06, 24), gloss(T, 0x1d0d4f)), -0.75, -0.45, 0.4, Math.PI / 2, 0, 0));
    const cs = [PINK, CYAN, GOLD];
    for (let k = 0; k < 3; k++) { const a = new T.Mesh(new T.TorusGeometry(0.55 + k * 0.42, 0.09, 14, 48, Math.PI * 0.7), glow(T, cs[k], 1.0)); a.rotation.z = -Math.PI * 0.35; a.position.set(-0.55, 0.05, 0.1); g.add(a); }
    return { object: g, view: [0.3, 0.2, 1] };
  },
  aura_crystal_facets(T) { // a cluster of faceted crystals
    const g = new T.Group();
    const cr = (h, r, c) => { const m = new T.Group(); m.add(new T.Mesh(new T.CylinderGeometry(r, r, h, 6), gloss(T, c, { flat: true, opacity: 0.85, emissive: c, ei: 0.2 }))); m.add(at(new T.Mesh(new T.ConeGeometry(r, r * 1.6, 6), gloss(T, c, { flat: true, opacity: 0.85, emissive: c, ei: 0.25 })), 0, h / 2 + r * 0.8, 0)); return m; };
    for (const [x, z, h, r, c, rz] of [[0, 0, 1.6, 0.42, CYAN, 0], [-0.6, 0.2, 1.0, 0.3, VIOLET, 0.45], [0.6, 0.15, 1.1, 0.32, PINK, -0.4], [-0.25, 0.55, 0.6, 0.22, 0xb3f3ff, 0.25], [0.35, 0.6, 0.55, 0.2, 0xe0c8ff, -0.3]]) {
      const m = cr(h, r, c); m.position.set(x, -0.5 + h / 2 * Math.cos(rz), z); m.rotation.z = rz; g.add(m); }
    g.add(at(new T.Mesh(new T.CylinderGeometry(1.0, 1.15, 0.3, 7), gloss(T, 0x4a2a9a, { flat: true })), 0, -0.6, 0.2));
    spark(T, g, [[0.95, 1.1, 0.3], [-0.95, 0.8, 0.22]]);
    return { object: g, view: [0.25, 0.25, 1] };
  },
  aura_firework_fountain(T) { // a striped fountain tube spraying sparks
    const g = new T.Group();
    g.add(at(new T.Mesh(new T.CylinderGeometry(0.45, 0.55, 1.1, 32), gloss(T, RED)), 0, -0.9, 0));
    for (const y of [-1.2, -0.85, -0.5]) g.add(at(new T.Mesh(new T.CylinderGeometry(0.5, 0.5, 0.12, 32), gloss(T, WHITE)), 0, y, 0));
    g.add(at(new T.Mesh(new T.CylinderGeometry(0.47, 0.47, 0.08, 32), metal(T, GOLD, 0.2)), 0, -0.33, 0));
    const cs = [GOLD, PINK, CYAN, 0xfff1a8];
    for (let k = 0; k < 11; k++) { const a = (k - 5) * 0.17, len = 1.1 + (k % 3) * 0.35; const pts = []; for (let i = 0; i <= 8; i++) { const t = i / 8; pts.push([Math.sin(a) * t * len * 1.1 + Math.sin(a) * t * t * 0.4, -0.3 + t * len * 1.4 - t * t * 0.5, 0]); }
      g.add(tube(T, pts, 0.045, glow(T, cs[k % 4], 1.1), 24)); const p = pts[8]; g.add(at(new T.Mesh(new T.SphereGeometry(0.1, 12, 8), glow(T, cs[k % 4], 1.3)), p[0], p[1], p[2])); }
    return { object: g, view: [0.25, 0.15, 1] };
  },
  aura_starburst(T) { // a gold star with a fan of turning rays behind it
    const g = new T.Group();
    const rays = extrude(T, starShape(T, 16, 1.45, 0.75), 0.1, glow(T, 0xffd75a, 0.8), 0.03); rays.position.z = -0.25; rays.rotation.z = 0.1; g.add(rays);
    const st = extrude(T, starShape(T, 8, 1.05, 0.5), 0.3, metal(T, GOLD, 0.15), 0.08); g.add(st);
    g.add(at(new T.Mesh(new T.SphereGeometry(0.32, 32, 16), glow(T, WHITE, 1.2)), 0, 0, 0.25));
    return { object: g, view: [0.2, 0.15, 1] };
  },
  aura_storm_cell(T) { // a thundercloud with a lightning bolt and rain
    const g = new T.Group(); const cloud = gloss(T, 0x9a8ad8);
    for (const [x, y, r] of [[-0.6, 0.35, 0.55], [0, 0.6, 0.7], [0.65, 0.35, 0.55], [-0.2, 0.15, 0.5], [0.35, 0.12, 0.5]]) g.add(at(new T.Mesh(new T.SphereGeometry(r, 32, 20), cloud), x, y, 0));
    g.add(at(new T.Mesh(new T.SphereGeometry(0.45, 24, 16), gloss(T, 0xc4b8f0)), -0.15, 0.85, 0.3));
    const b = extrude(T, boltShape(T, 1.1, 1.7), 0.2, glow(T, 0xffe14a, 1.0), 0.05); b.position.set(0.05, -0.65, 0.3); g.add(b);
    for (const [x, y] of [[-0.75, -0.4], [-0.45, -0.85], [0.75, -0.45], [0.55, -0.95]]) { const d = new T.Mesh(new T.SphereGeometry(0.09, 12, 8), gloss(T, CYAN)); d.scale.y = 1.8; d.position.set(x, y, 0.2); g.add(d); }
    return { object: g, view: [0.25, 0.2, 1] };
  },
  aura_hologram(T) { // a projector disc beaming a see-through cyan figure
    const g = new T.Group();
    g.add(at(new T.Mesh(new T.CylinderGeometry(1.05, 1.2, 0.3, 48), metal(T, 0x9ea6d8, 0.25)), 0, -1.15, 0));
    g.add(at(new T.Mesh(new T.CylinderGeometry(0.8, 0.8, 0.05, 48), glow(T, CYAN, 1.1)), 0, -0.98, 0));
    const holo = gloss(T, CYAN, { opacity: 0.55, emissive: CYAN, ei: 0.6 });
    g.add(at(new T.Mesh(new T.SphereGeometry(0.3, 24, 16), holo), 0, 0.75, 0));
    g.add(at(rbox(T, 0.75, 0.95, 0.4, 0.18, holo), 0, 0.0, 0));
    for (const x of [-0.2, 0.2]) g.add(at(rbox(T, 0.25, 0.6, 0.3, 0.1, holo), x, -0.65, 0));
    for (const y of [-0.5, 0.15, 0.7]) g.add(at(ring(T, 0.68, 0.03, glow(T, 0xb3f3ff, 1.1)), 0, y, 0, Math.PI / 2, 0, 0));
    g.add(at(new T.Mesh(new T.CylinderGeometry(0.75, 0.8, 2.1, 40, 1, true), gloss(T, CYAN, { opacity: 0.12, emissive: CYAN, ei: 0.4, side: T.DoubleSide })), 0, 0.05, 0));
    return { object: g, view: [0.3, 0.25, 1] };
  },
  async aura_jackpot(T) { // a slot machine showing 777, coins spilling
    const g = new T.Group();
    g.add(rbox(T, 2.0, 2.0, 1.0, 0.22, gloss(T, RED)));
    g.add(at(rbox(T, 2.05, 0.45, 1.05, 0.15, metal(T, GOLD, 0.2)), 0, 1.0, 0));
    g.add(at(rbox(T, 1.6, 0.75, 0.1, 0.08, gloss(T, CREAM, { coat: 0.4 })), 0, 0.15, 0.5));
    for (const x of [-0.5, 0, 0.5]) { const s = await text3d(T, "7", 0.5, 0.1, gloss(T, PINK), 0.02); s.position.set(x, 0.15, 0.6); g.add(s); }
    g.add(tube(T, [[1.0, 0.1, 0], [1.3, 0.2, 0], [1.3, 1.0, 0]], 0.07, metal(T, 0xd9d9f0, 0.2), 24));
    g.add(at(new T.Mesh(new T.SphereGeometry(0.2, 20, 14), gloss(T, RED)), 1.3, 1.1, 0));
    for (const [x, y, z, rx] of [[-0.6, -1.05, 0.7, 1.2], [0.1, -1.15, 0.8, 1.5], [0.7, -1.0, 0.65, 1.0], [-0.2, -0.9, 0.95, 0.8]]) { const c = new T.Mesh(new T.CylinderGeometry(0.25, 0.25, 0.07, 32), metal(T, GOLD, 0.15)); at(c, x, y, z, rx, 0, 0.3); g.add(c); }
    return { object: g, view: [0.35, 0.2, 1] };
  },
  aura_phoenix_script(T) { // a wing written in fire: fanned flame feathers
    const g = new T.Group(); const cs = [0xffe07a, GOLD, ORANGE, 0xff5533, PINK];
    for (let k = 0; k < 7; k++) { const a = -0.15 + k * 0.28, len = 2.2 - Math.abs(k - 2) * 0.18;
      const f = extrude(T, featherShape(T, 0.55, len), 0.12, gloss(T, cs[k % 5], { emissive: cs[k % 5], ei: 0.35 }), 0.04);
      f.geometry.translate(0, len / 2, 0); f.rotation.z = a - Math.PI * 0.45; f.position.set(-0.7, -0.6, -k * 0.04); g.add(f); }
    const fl = extrude(T, flameShape(T, 0.8, 1.2, 0.2), 0.25, glow(T, 0xffe9a0, 0.9), 0.06); fl.position.set(-0.75, -0.65, 0.3); g.add(fl);
    spark(T, g, [[1.0, 1.0, 0.25], [-0.2, 1.2, 0.2]], 0xffd0a0);
    return { object: g, view: [0.15, 0.15, 1] };
  },
  aura_nebula_crown(T) { // a gold crown round a swirling purple nebula orb
    const g = new T.Group();
    const orb = new T.Mesh(new T.SphereGeometry(0.75, 48, 32), gloss(T, 0x7a2fd8, { emissive: 0xc04cff, ei: 0.35 })); orb.position.y = 0.35; g.add(orb);
    g.add(at(ring(T, 0.95, 0.04, glow(T, PINK, 1.1)), 0, 0.35, 0, 1.25, 0, 0.3));
    const c = new T.Shape(); c.moveTo(-1.1, -0.3); for (let i = 0; i <= 5; i++) { const x = -1.1 + i * 0.44; c.lineTo(x, i % 2 ? 0.05 : 0.55); } c.lineTo(1.1, -0.3); c.closePath();
    const crown = extrude(T, c, 0.3, metal(T, GOLD, 0.16), 0.06); crown.position.set(0, -0.55, 0.55); g.add(crown);
    g.add(at(rbox(T, 2.3, 0.25, 0.4, 0.08, metal(T, GOLD_DEEP, 0.2)), 0, -0.85, 0.55));
    for (const x of [-0.65, 0, 0.65]) g.add(at(gem(T, 0.12, gloss(T, CYAN, { flat: true })), x, -0.85, 0.8));
    spark(T, g, [[0.9, 1.15, 0.28], [-0.85, 1.0, 0.2], [0.15, 1.35, 0.16]]);
    return { object: g, view: [0.15, 0.2, 1] };
  },
  aura_clockwork_halo(T) { // two meshing gold gears inside a halo
    const g = new T.Group();
    const gear = (n, r, mat, d) => { const sh = new T.Shape(); for (let i = 0; i < n * 4; i++) { const a = i / (n * 4) * Math.PI * 2, rr = i % 4 < 2 ? r : r * 0.8; i ? sh.lineTo(Math.cos(a) * rr, Math.sin(a) * rr) : sh.moveTo(Math.cos(a) * rr, Math.sin(a) * rr); } sh.closePath(); const h = new T.Path(); h.absarc(0, 0, r * 0.3, 0, Math.PI * 2, true); sh.holes.push(h); return extrude(T, sh, d, mat, 0.05); };
    const a = gear(12, 0.9, metal(T, GOLD, 0.18), 0.25); a.position.set(-0.35, 0.15, 0); g.add(a);
    const b = gear(8, 0.6, metal(T, 0xd9d9f0, 0.18), 0.25); b.position.set(0.82, -0.55, 0.05); b.rotation.z = 0.2; g.add(b);
    g.add(at(ring(T, 1.45, 0.08, glow(T, 0xfff1a8, 1.1)), 0, 0.1, -0.3, 0.4, 0, 0));
    const hand = rbox(T, 0.08, 0.55, 0.06, 0.03, gloss(T, PINK)); hand.position.set(-0.35, 0.38, 0.22); g.add(hand);
    return { object: g, view: [0.2, 0.15, 1] };
  },
  aura_core_crown(T) { // the Core's gem with a crown of gold rays behind it
    const g = new T.Group();
    for (let k = 0; k < 9; k++) { const a = (k - 4) * 0.3; const r = new T.Mesh(new T.ConeGeometry(0.16, 1.3, 4), metal(T, k % 2 ? 0xffe07a : GOLD, 0.15)); r.position.set(Math.sin(a) * 1.0, 0.2 + Math.cos(a) * 1.0, -0.3); r.rotation.z = -a; g.add(r); }
    g.add(at(ring(T, 0.95, 0.09, metal(T, GOLD_DEEP, 0.2)), 0, 0.2, -0.2));
    const c = gem(T, 0.85, gloss(T, 0xffd75a, { flat: true, emissive: 0xffb020, ei: 0.4 })); c.position.y = 0.2; g.add(c);
    g.add(at(ring(T, 1.1, 0.05, glow(T, CYAN, 1.1)), 0, 0.2, 0, 1.3, 0, 0));
    spark(T, g, [[1.1, -0.7, 0.26], [-1.15, -0.5, 0.2]]);
    return { object: g, view: [0.2, 0.15, 1] };
  },
  aura_supernova(T) { // a white-hot star in a gyroscope of plasma rings
    const g = new T.Group();
    g.add(new T.Mesh(new T.SphereGeometry(0.7, 48, 32), glow(T, 0xfff6e0, 1.2)));
    g.add(new T.Mesh(new T.SphereGeometry(0.85, 48, 32), gloss(T, 0xffd27a, { opacity: 0.35, emissive: ORANGE, ei: 0.5 })));
    for (const [rx, ry, c] of [[1.2, 0.3, PINK], [0.4, 1.1, CYAN], [1.6, -0.8, GOLD]]) g.add(at(ring(T, 1.25, 0.07, glow(T, c, 1.1)), 0, 0, 0, rx, ry, 0));
    for (let k = 0; k < 8; k++) { const a = k / 8 * Math.PI * 2; const s = new T.Mesh(new T.ConeGeometry(0.1, 0.55, 12), glow(T, 0xfff1a8, 1.2)); s.position.set(Math.cos(a) * 1.0, Math.sin(a) * 1.0, 0.2); s.rotation.z = a - Math.PI / 2; g.add(s); }
    return { object: g, view: [0.2, 0.2, 1] };
  },
  async aura_the_95(T) { // The 95: a pillar of light between a ground seal and a sky gate, 95 in gold
    const g = new T.Group();
    g.add(at(new T.Mesh(new T.CylinderGeometry(1.15, 1.15, 0.12, 48), gloss(T, 0x3b1d8f)), 0, -1.35, 0));
    g.add(at(ring(T, 1.15, 0.08, metal(T, GOLD, 0.18)), 0, -1.28, 0, Math.PI / 2, 0, 0));
    g.add(at(ring(T, 0.75, 0.05, glow(T, 0xfff1a8, 1.1)), 0, -1.25, 0, Math.PI / 2, 0, 0));
    g.add(at(new T.Mesh(new T.CylinderGeometry(0.55, 0.62, 2.8, 40, 1, true), gloss(T, 0xfff1c0, { opacity: 0.45, emissive: 0xffd75a, ei: 0.7, side: T.DoubleSide })), 0, 0.05, 0));
    g.add(at(new T.Mesh(new T.CylinderGeometry(0.22, 0.22, 2.8, 24), glow(T, 0xffffff, 1.2)), 0, 0.05, 0));
    g.add(at(ring(T, 0.9, 0.09, metal(T, GOLD, 0.18)), 0, 1.45, 0, Math.PI / 2 - 0.2, 0, 0));
    const t = await text3d(T, "95", 0.75, 0.25, metal(T, GOLD, 0.15), 0.05); t.position.set(0, 0.05, 0.75); g.add(t);
    spark(T, g, [[1.0, 1.0, 0.28], [-1.0, 0.4, 0.22], [0.85, -0.7, 0.18]]);
    return { object: g, view: [0.15, 0.15, 1] };
  },
  aura_limitless(T) { // Hollow Purple orb forged between Lapse Blue and Reversal Red inside infinity rings
    const g = new T.Group();
    g.add(new T.Mesh(new T.SphereGeometry(0.68, 48, 32), gloss(T, 0x8f30ff, { emissive: 0xd088ff, ei: 0.55 })));
    g.add(new T.Mesh(new T.SphereGeometry(0.32, 32, 24), glow(T, WHITE, 1.3)));
    g.add(at(new T.Mesh(new T.SphereGeometry(0.42, 36, 24), gloss(T, BLUE, { emissive: CYAN, ei: 0.5 })), -0.95, 0.35, 0.2));
    g.add(at(new T.Mesh(new T.SphereGeometry(0.42, 36, 24), gloss(T, RED, { emissive: 0xff6b7a, ei: 0.5 })), 0.95, -0.35, 0.2));
    g.add(at(ring(T, 1.25, 0.06, glow(T, CYAN, 1.15)), 0, 0, 0, 1.15, 0.35, 0.3));
    g.add(at(ring(T, 1.05, 0.05, glow(T, 0xd89cff, 1.2)), 0, 0, 0, -0.8, 0.7, -0.2));
    spark(T, g, [[1.1, 0.95, 0.28], [-1.05, -0.85, 0.24], [0, 1.25, 0.2]], 0xd8eeff);
    return { object: g, view: [0.2, 0.18, 1] };
  },
  aura_eternal_eye(T) { // Crimson pinwheel eye framed by three dark tomoe and violet spirit ring
    const g = new T.Group();
    g.add(at(new T.Mesh(new T.CylinderGeometry(1.04, 1.04, 0.22, 48), gloss(T, 0x160008)), 0, 0, 0, Math.PI / 2, 0, 0));
    g.add(at(new T.Mesh(new T.CylinderGeometry(0.9, 0.9, 0.24, 48), gloss(T, RED, { emissive: 0xd80c24, ei: 0.45 })), 0, 0, 0.03, Math.PI / 2, 0, 0));
    g.add(at(ring(T, 0.56, 0.055, gloss(T, 0x120004)), 0, 0, 0.16));
    for (let k = 0; k < 3; k++) {
      const a = k * Math.PI * 2 / 3 + Math.PI / 6;
      const blade = new T.Mesh(new T.ConeGeometry(0.22, 0.72, 16), gloss(T, 0x120004));
      blade.position.set(Math.cos(a) * 0.44, Math.sin(a) * 0.44, 0.17); blade.rotation.z = a - Math.PI / 2 + 0.45; g.add(blade);
      g.add(at(new T.Mesh(new T.SphereGeometry(0.18, 24, 16), gloss(T, 0x1a0006)), Math.cos(a + 0.55) * 1.18, Math.sin(a + 0.55) * 1.18, 0.2));
      g.add(at(new T.Mesh(new T.SphereGeometry(0.08, 16, 12), glow(T, RED, 1.2)), Math.cos(a + 0.55) * 1.18, Math.sin(a + 0.55) * 1.18, 0.34));
    }
    g.add(at(new T.Mesh(new T.CylinderGeometry(0.26, 0.26, 0.1, 24), gloss(T, 0x120004)), 0, 0, 0.16, Math.PI / 2, 0, 0));
    g.add(at(new T.Mesh(new T.SphereGeometry(0.14, 24, 16), glow(T, 0xff455a, 1.3)), 0, 0, 0.22));
    g.add(at(ring(T, 1.22, 0.07, glow(T, VIOLET, 1.2)), 0, 0, -0.06, 0.18, 0.12, 0));
    spark(T, g, [[1.15, 0.9, 0.26], [-1.1, -0.85, 0.24]], 0xd49eff);
    return { object: g, view: [0.16, 0.14, 1] };
  },
};
