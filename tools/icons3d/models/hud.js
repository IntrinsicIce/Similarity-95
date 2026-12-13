// Hit 95's HUD button icons: one glossy object each, in the Showtime palette
// (the outline and lip come from render.html). Every icon is its own object.
import { gloss, metal, glow, rbox, at, extrude, starShape, sparkle, flameShape, text3d, lathe, ring, gem, tube } from "./helpers.js";

const GOLD = 0xffc93a, GOLD_DEEP = 0xe89a12, PINK = 0xff4fa8, PURPLE = 0x6a34e0, TEAL = 0x2fe0c8, CREAM = 0xfff3d6,
  CYAN = 0x5fe6ff, GREEN = 0x3ddc6a, RED = 0xff4757, ORANGE = 0xff7a1f, BLUE = 0x3d8bff, VIOLET = 0x8f63ff;

function triShape(T, s) { // a rounded play triangle pointing right
  const sh = new T.Shape(); const r = s * 0.16;
  const p = [[-s * 0.45, s * 0.55], [s * 0.6, 0], [-s * 0.45, -s * 0.55]];
  sh.moveTo(p[0][0], p[0][1] - r);
  for (let i = 0; i < 3; i++) {
    const a = p[i], b = p[(i + 1) % 3], c = p[(i + 2) % 3];
    const lerp = (u, v, t) => [u[0] + (v[0] - u[0]) * t, u[1] + (v[1] - u[1]) * t];
    const e = lerp(a, b, 0.18), f = lerp(b, a, 0.18), n = lerp(b, c, 0.18);
    sh.lineTo(e[0], e[1]); sh.lineTo(f[0], f[1]); sh.quadraticCurveTo(b[0], b[1], n[0], n[1]);
  }
  sh.closePath(); return sh;
}

export const models = {
  // PLAY: a big green play button on a gold starburst
  hud_play(T) {
    const g = new T.Group();
    const burst = extrude(T, starShape(T, 12, 1.45, 1.1), 0.18, metal(T, GOLD, 0.2), 0.06); burst.position.z = -0.25; g.add(burst);
    const disc = new T.Mesh(new T.CylinderGeometry(1.05, 1.05, 0.4, 64), gloss(T, GREEN)); disc.rotation.x = Math.PI / 2; g.add(disc);
    g.add(at(ring(T, 1.05, 0.09, metal(T, 0xffe07a, 0.15)), 0, 0, 0.2));
    const tri = extrude(T, triShape(T, 1.05), 0.22, gloss(T, 0xffffff), 0.07); tri.position.set(0.1, 0, 0.32); g.add(tri);
    return { object: g, view: [0.35, 0.2, 1] };
  },

  // LIVE GAMES: a retro TV on little legs, the Core on screen, a red LIVE light
  hud_live(T) {
    const g = new T.Group();
    g.add(rbox(T, 2.3, 1.75, 1.1, 0.3, gloss(T, PINK)));
    g.add(at(rbox(T, 1.6, 1.25, 0.1, 0.16, gloss(T, 0x1d0d4f, { rough: 0.15 })), -0.22, 0, 0.53));
    const scr = new T.Mesh(new T.PlaneGeometry(1.45, 1.1), glow(T, 0x3b1d8f, 0.7)); scr.position.set(-0.22, 0, 0.59); g.add(scr);
    const core = gem(T, 0.38, glow(T, GOLD, 0.8)); core.position.set(-0.22, 0, 0.75); g.add(core);
    g.add(at(ring(T, 0.5, 0.04, glow(T, CYAN, 1)), -0.22, 0, 0.66));
    for (const y of [0.35, -0.05]) g.add(at(new T.Mesh(new T.CylinderGeometry(0.13, 0.13, 0.14, 24), metal(T, GOLD, 0.2)), 0.85, y, 0.55, Math.PI / 2, 0, 0));
    const live = new T.Mesh(new T.SphereGeometry(0.15, 24, 16), glow(T, RED, 1.2)); live.position.set(0.85, -0.5, 0.55); g.add(live);
    for (const s of [-1, 1]) g.add(tube(T, [[s * 0.15, 0.85, 0], [s * 0.45, 1.35, 0], [s * 0.7, 1.75, 0]], 0.05, metal(T, 0xd9d9f0, 0.2)));
    for (const s of [-1, 1]) g.add(at(new T.Mesh(new T.SphereGeometry(0.11, 16, 12), glow(T, s < 0 ? CYAN : GOLD, 1)), s * 0.7, 1.78, 0));
    for (const s of [-1, 1]) g.add(at(rbox(T, 0.2, 0.4, 0.2, 0.06, metal(T, GOLD_DEEP, 0.3)), s * 0.8, -1.02, 0, 0, 0, s * 0.2));
    return { object: g, view: [0.45, 0.25, 1] };
  },

  // CORE LAB: a round flask of glowing teal with the Core floating inside
  hud_lab(T) {
    const g = new T.Group();
    const glass = gloss(T, 0xcff8ff, { opacity: 0.35, rough: 0.05 });
    g.add(lathe(T, [[0, -1], [0.75, -0.95], [1.05, -0.5], [1.05, 0.05], [0.7, 0.55], [0.32, 0.7], [0.3, 1.35], [0.38, 1.42]], glass));
    g.add(lathe(T, [[0, -0.92], [0.7, -0.87], [0.97, -0.45], [0.98, -0.05], [0, -0.05]], gloss(T, TEAL, { emissive: TEAL, ei: 0.35 })));
    g.add(at(ring(T, 0.36, 0.07, metal(T, GOLD, 0.2)), 0, 1.38, 0, Math.PI / 2, 0, 0));
    const core = gem(T, 0.32, glow(T, GOLD, 0.6)); core.position.set(0, -0.45, 0.1); g.add(core);
    for (const [x, y, r] of [[0.35, -0.2, 0.09], [-0.3, -0.55, 0.07], [0.1, 0.3, 0.06], [-0.05, 0.75, 0.07], [0.15, 1.05, 0.05]])
      g.add(at(new T.Mesh(new T.SphereGeometry(r, 16, 12), gloss(T, 0xffffff, { opacity: 0.8 })), x, y, 0.4));
    g.add(at(sparkle(T, 0.3, glow(T, 0xfff6c8, 1.2)), 0.85, 0.85, 0.2));
    return { object: g, view: [0.4, 0.25, 1] };
  },

  // COLLECTION: a glass dome on a velvet plinth, a glowing aura gem inside
  hud_collection(T) {
    const g = new T.Group();
    g.add(at(new T.Mesh(new T.CylinderGeometry(1.15, 1.3, 0.45, 48), gloss(T, PURPLE)), 0, -0.95, 0));
    g.add(at(new T.Mesh(new T.CylinderGeometry(1.2, 1.2, 0.12, 48), metal(T, GOLD, 0.2)), 0, -0.68, 0));
    g.add(at(new T.Mesh(new T.CylinderGeometry(0.55, 0.65, 0.25, 32), gloss(T, 0xd02f6e)), 0, -0.5, 0));
    const gm = gem(T, 0.5, gloss(T, PINK, { emissive: PINK, ei: 0.35 })); gm.position.y = 0.15; gm.rotation.y = 0.5; g.add(gm);
    g.add(at(ring(T, 0.72, 0.05, glow(T, CYAN, 1)), 0, 0.15, 0, Math.PI / 2 + 0.35, 0, 0.2));
    g.add(at(ring(T, 0.6, 0.045, glow(T, GOLD, 1)), 0, 0.2, 0, Math.PI / 2 - 0.45, 0, -0.3));
    const dome = new T.Mesh(new T.SphereGeometry(1.08, 48, 24, 0, Math.PI * 2, 0, Math.PI / 2), gloss(T, 0xe8fbff, { opacity: 0.28, rough: 0.03, side: T.DoubleSide }));
    dome.scale.y = 1.3; dome.position.y = -0.62; g.add(dome);
    g.add(at(new T.Mesh(new T.SphereGeometry(0.13, 16, 12), metal(T, GOLD, 0.2)), 0, 0.8, 0));
    return { object: g, view: [0.45, 0.35, 1] };
  },

  // QUESTS: a cream scroll unrolled on a pink board, a big green tick and a star
  async hud_quests(T) {
    const g = new T.Group();
    g.add(at(rbox(T, 1.8, 2.3, 0.2, 0.12, gloss(T, PINK)), 0, 0, 0));
    g.add(at(rbox(T, 1.5, 1.95, 0.06, 0.04, gloss(T, CREAM, { coat: 0.3, rough: 0.6 })), 0, -0.08, 0.12));
    g.add(at(rbox(T, 0.8, 0.3, 0.2, 0.1, metal(T, GOLD, 0.2)), 0, 1.15, 0.12));
    for (const [y, w] of [[0.45, 0.9], [0.05, 1.05], [-0.35, 0.75]]) {
      g.add(at(rbox(T, 0.2, 0.2, 0.06, 0.05, gloss(T, 0xd9c9ff)), -0.5, y, 0.18));
      g.add(at(rbox(T, w * 0.8, 0.09, 0.04, 0.04, gloss(T, 0x8f7cc8)), 0.12 + (w - 1) * 0.3, y, 0.17));
    }
    const tick = new T.Shape(); tick.moveTo(-0.5, 0.05); tick.lineTo(-0.28, 0.27); tick.lineTo(-0.1, 0.08); tick.lineTo(0.45, 0.62); tick.lineTo(0.67, 0.4); tick.lineTo(-0.1, -0.37); tick.closePath();
    const tk = extrude(T, tick, 0.2, gloss(T, GREEN), 0.06); tk.position.set(0.35, -0.55, 0.4); g.add(tk);
    const st = extrude(T, starShape(T, 5, 0.38, 0.17), 0.16, metal(T, GOLD, 0.18), 0.05); st.position.set(0.75, 0.95, 0.35); st.rotation.z = 0.25; g.add(st);
    return { object: g, view: [0.35, 0.2, 1] };
  },

  // FLARE: a burst of flame, pink at the core, orange and gold out to the tips
  hud_flare(T) {
    const g = new T.Group();
    const outer = extrude(T, flameShape(T, 2.1, 2.7, 0.12), 0.35, gloss(T, ORANGE, { emissive: ORANGE, ei: 0.3 }), 0.1); g.add(outer);
    const mid = extrude(T, flameShape(T, 1.4, 1.9, 0.05), 0.35, gloss(T, PINK, { emissive: PINK, ei: 0.3 }), 0.08); mid.position.set(0.04, -0.25, 0.22); g.add(mid);
    const inner = extrude(T, flameShape(T, 0.75, 1.1, 0), 0.3, glow(T, 0xffe9a0, 0.9), 0.06); inner.position.set(0.05, -0.45, 0.42); g.add(inner);
    for (const [x, y, s] of [[-1.1, 0.6, 0.32], [1.05, 0.15, 0.26], [0.75, 1.3, 0.22], [-0.8, -0.7, 0.2]]) g.add(at(sparkle(T, s, glow(T, 0xfff1a8, 1.2)), x, y, 0.3));
    return { object: g, view: [0.3, 0.15, 1] };
  },

  // STORE: a glossy pink shopping bag with gold handles and a gem tag
  hud_store(T) {
    const g = new T.Group();
    g.add(rbox(T, 2, 2, 0.95, 0.14, gloss(T, PINK)));
    g.add(at(rbox(T, 2.04, 0.3, 1.0, 0.08, gloss(T, 0xffffff)), 0, 0.72, 0));
    for (const x of [-0.45, 0.45]) g.add(tube(T, [[x - 0.2, 0.95, 0.2], [x - 0.2, 1.45, 0.2], [x + 0.2, 1.45, 0.2], [x + 0.2, 0.95, 0.2]], 0.07, metal(T, GOLD, 0.2), 32));
    const tag = gem(T, 0.42, gloss(T, CYAN, { emissive: CYAN, ei: 0.3 })); tag.position.set(0, -0.15, 0.6); tag.rotation.y = 0.6; g.add(tag);
    g.add(at(ring(T, 0.55, 0.06, metal(T, GOLD, 0.2)), 0, -0.15, 0.5));
    g.add(at(sparkle(T, 0.32, glow(T, 0xfff6c8, 1.2)), 0.95, 1.2, 0.4));
    return { object: g, view: [0.45, 0.25, 1] };
  },

  // SETTINGS: a chunky violet gear with a gold hub
  hud_settings(T) {
    const g = new T.Group();
    const sh = new T.Shape(); const n = 9;
    for (let i = 0; i < n * 4; i++) { const a = (i / (n * 4)) * Math.PI * 2; const r = (i % 4 < 2) ? 1.25 : 0.98; const x = Math.cos(a) * r, y = Math.sin(a) * r; i ? sh.lineTo(x, y) : sh.moveTo(x, y); }
    sh.closePath(); const hole = new T.Path(); hole.absarc(0, 0, 0.42, 0, Math.PI * 2, true); sh.holes.push(hole);
    g.add(extrude(T, sh, 0.4, gloss(T, VIOLET), 0.08));
    g.add(at(ring(T, 0.46, 0.13, metal(T, GOLD, 0.2)), 0, 0, 0));
    g.add(at(ring(T, 0.78, 0.05, gloss(T, 0xb79bff)), 0, 0, 0.28));
    return { object: g, view: [0.4, 0.3, 1] };
  },

  // DAILY WORD: a tear-off calendar, red header with rings, a gold sun stamp
  async hud_daily(T) {
    const g = new T.Group();
    g.add(rbox(T, 2, 2.1, 0.3, 0.16, gloss(T, CREAM, { coat: 0.4, rough: 0.5 })));
    g.add(at(rbox(T, 2.02, 0.65, 0.36, 0.14, gloss(T, RED)), 0, 0.78, 0));
    for (const x of [-0.55, 0.55]) g.add(at(ring(T, 0.18, 0.06, metal(T, 0xd9d9f0, 0.2)), x, 1.12, 0, 0, Math.PI / 2, 0));
    const one = await text3d(T, "1", 0.95, 0.2, gloss(T, PURPLE)); one.position.set(-0.25, -0.3, 0.25); g.add(one);
    const sun = extrude(T, starShape(T, 10, 0.45, 0.3), 0.14, metal(T, GOLD, 0.18), 0.04); sun.position.set(0.55, -0.55, 0.3); g.add(sun);
    g.add(at(new T.Mesh(new T.SphereGeometry(0.2, 24, 16), glow(T, 0xffe07a, 0.7)), 0.55, -0.55, 0.38));
    return { object: g, view: [0.35, 0.2, 1] };
  },

  // FIND A TABLE: a lectern on a glowing pad, a pink "+" over it
  async hud_findtable(T) {
    const g = new T.Group();
    g.add(at(new T.Mesh(new T.CylinderGeometry(1.25, 1.25, 0.2, 48), glow(T, TEAL, 0.5)), 0, -1.1, 0));
    g.add(at(ring(T, 1.25, 0.07, metal(T, GOLD, 0.2)), 0, -1.0, 0, Math.PI / 2, 0, 0));
    g.add(at(rbox(T, 0.9, 1.3, 0.8, 0.14, gloss(T, PURPLE)), 0, -0.35, 0));
    g.add(at(rbox(T, 1.25, 0.22, 1.0, 0.08, gloss(T, 0xffffff)), 0, 0.38, 0.05, 0.35, 0, 0));
    g.add(at(rbox(T, 0.95, 0.12, 0.84, 0.05, metal(T, GOLD, 0.2)), 0, -0.85, 0));
    const plus = await text3d(T, "+", 0.95, 0.25, gloss(T, PINK)); plus.position.set(0.85, 0.95, 0.2); g.add(plus);
    return { object: g, view: [0.45, 0.35, 1] };
  },

  // HOW SCORES WORK ("?"): a cyan speech bubble with a gold question mark
  async hud_guide(T) {
    const g = new T.Group();
    const b = new T.Mesh(new T.SphereGeometry(1.1, 48, 32), gloss(T, CYAN)); b.scale.set(1.15, 1, 0.55); g.add(b);
    const tail = new T.Mesh(new T.ConeGeometry(0.3, 0.7, 24), gloss(T, CYAN)); at(tail, -0.65, -0.95, 0, 0, 0, -0.6); g.add(tail);
    const q = await text3d(T, "?", 1.15, 0.3, metal(T, GOLD, 0.18), 0.05); q.position.z = 0.55; g.add(q);
    return { object: g, view: [0.3, 0.2, 1] };
  },

  // ADMIN: a pink shield with a gold crown on it
  hud_admin(T) {
    const g = new T.Group();
    const s = new T.Shape(); s.moveTo(0, 1.15); s.quadraticCurveTo(0.6, 0.95, 1.0, 1.0); s.quadraticCurveTo(1.05, -0.3, 0, -1.2); s.quadraticCurveTo(-1.05, -0.3, -1.0, 1.0); s.quadraticCurveTo(-0.6, 0.95, 0, 1.15);
    g.add(extrude(T, s, 0.3, gloss(T, 0xff5c78), 0.1));
    const inner = extrude(T, s, 0.1, gloss(T, 0x9c1f45), 0.04); inner.scale.set(0.78, 0.78, 1); inner.position.z = 0.22; g.add(inner);
    const c = new T.Shape(); c.moveTo(-0.55, -0.25); c.lineTo(-0.6, 0.3); c.lineTo(-0.3, 0.05); c.lineTo(0, 0.42); c.lineTo(0.3, 0.05); c.lineTo(0.6, 0.3); c.lineTo(0.55, -0.25); c.closePath();
    const crown = extrude(T, c, 0.18, metal(T, GOLD, 0.18), 0.05); crown.position.set(0, 0.05, 0.38); g.add(crown);
    for (const x of [-0.6, 0, 0.6]) g.add(at(new T.Mesh(new T.SphereGeometry(0.08, 16, 12), glow(T, CYAN, 0.8)), x, x === 0 ? 0.52 : 0.4, 0.45));
    return { object: g, view: [0.3, 0.2, 1] };
  },

  // LEAVE: a door ajar with a green arrow coming out of it
  hud_leave(T) {
    const g = new T.Group();
    g.add(rbox(T, 1.5, 2.3, 0.3, 0.1, gloss(T, 0xdcd3ff)));
    g.add(at(rbox(T, 1.2, 2.0, 0.1, 0.05, gloss(T, 0x2b1468)), 0, -0.1, 0.12));
    const door = new T.Group(); door.position.set(-0.6, -0.1, 0.2);
    door.add(at(rbox(T, 1.15, 1.95, 0.16, 0.08, gloss(T, PURPLE)), 0.58, 0, 0));
    door.add(at(new T.Mesh(new T.SphereGeometry(0.09, 16, 12), metal(T, GOLD, 0.2)), 0.95, 0, 0.12));
    door.rotation.y = -0.7; g.add(door);
    const a = new T.Shape(); a.moveTo(-0.5, 0.14); a.lineTo(0.15, 0.14); a.lineTo(0.15, 0.4); a.lineTo(0.6, 0); a.lineTo(0.15, -0.4); a.lineTo(0.15, -0.14); a.lineTo(-0.5, -0.14); a.closePath();
    const arrow = extrude(T, a, 0.2, gloss(T, GREEN), 0.06); arrow.position.set(0.55, -0.2, 0.6); g.add(arrow);
    return { object: g, view: [0.5, 0.2, 1] };
  },
// AURAS: a little figure standing in a column of aura flame and rings
  hud_auras(T) {
    const g = new T.Group();
    g.add(at(new T.Mesh(new T.CylinderGeometry(1.15, 1.15, 0.14, 48), gloss(T, 0x3b1d8f)), 0, -1.3, 0));
    g.add(at(ring(T, 1.05, 0.07, glow(T, PINK, 1.1)), 0, -1.2, 0, Math.PI / 2, 0, 0));
    for (const [w, h, c, z, ei] of [[2.3, 3.0, VIOLET, -0.35, 0.35], [1.7, 2.4, PINK, -0.15, 0.35], [1.1, 1.6, 0xffe9a0, 0.05, 0.8]]) {
      const f = extrude(T, flameShape(T, w, h, 0.05), 0.2, gloss(T, c, { emissive: c, ei }), 0.06); f.position.set(0, -1.2 + h * 0.45, z); g.add(f); }
    const body = gloss(T, 0xffffff);
    g.add(at(rbox(T, 0.62, 0.7, 0.36, 0.12, body), 0, -0.35, 0.35));
    g.add(at(rbox(T, 0.42, 0.42, 0.42, 0.12, body), 0, 0.22, 0.35));
    for (const x of [-0.17, 0.17]) g.add(at(rbox(T, 0.24, 0.5, 0.3, 0.08, body), x, -0.95, 0.35));
    g.add(at(ring(T, 1.0, 0.05, glow(T, CYAN, 1.1)), 0, -0.4, 0.1, 1.3, 0, 0.25));
    for (const [x, y, s] of [[1.05, 0.9, 0.3], [-1.1, 0.4, 0.22]]) g.add(at(sparkle(T, s, glow(T, 0xfff6c8, 1.2)), x, y, 0.4));
    return { object: g, view: [0.2, 0.1, 1] };
  },

  // PODIUMS: a paint roller painting a stripe of colour across a lectern
  hud_podiums(T) {
    const g = new T.Group();
    g.add(at(new T.Mesh(new T.CylinderGeometry(1.1, 1.15, 0.3, 48), gloss(T, 0xe6e2f8)), 0, -1.25, 0));
    g.add(at(rbox(T, 1.3, 1.6, 1.0, 0.14, gloss(T, 0x2fe0c8)), 0, -0.3, 0));
    g.add(at(rbox(T, 1.32, 0.45, 1.02, 0.1, gloss(T, PINK)), 0, -0.25, 0.01));
    g.add(at(rbox(T, 1.6, 0.2, 1.2, 0.08, gloss(T, 0xffffff)), 0, 0.62, 0.05, 0.35, 0, 0));
    const roller = new T.Group(); roller.position.set(0.85, 0.55, 0.7); roller.rotation.z = -0.5;
    roller.add(at(new T.Mesh(new T.CylinderGeometry(0.3, 0.3, 1.1, 32), gloss(T, PINK)), 0, 0, 0, 0, 0, Math.PI / 2));
    roller.add(tube(T, [[0.6, 0, 0], [0.75, 0.3, 0], [0.4, 0.75, 0], [0.4, 1.3, 0]], 0.06, metal(T, 0xd9d9f0, 0.2), 24));
    roller.add(at(new T.Mesh(new T.CylinderGeometry(0.13, 0.13, 0.7, 20), gloss(T, GOLD)), 0.4, 1.6, 0));
    g.add(roller);
    for (const [x, y, z, c] of [[-0.95, 0.6, 0.6, CYAN], [-1.15, 0.1, 0.5, GOLD]]) g.add(at(new T.Mesh(new T.SphereGeometry(0.14, 16, 12), gloss(T, c)), x, y, z));
    return { object: g, view: [0.4, 0.25, 1] };
  },

  // CLUE STYLES: a word card flying on little wings with a rainbow trail
  async hud_clues(T) {
    const g = new T.Group();
    const cs = [PINK, GOLD, CYAN];
    for (let k = 0; k < 3; k++) g.add(tube(T, [[-1.6, -1.0 + k * 0.22, -0.1], [-1.0, -0.55 + k * 0.22, -0.1], [-0.4, -0.25 + k * 0.22, -0.05], [0.1, -0.1 + k * 0.22, 0]], 0.09, glow(T, cs[k], 0.8), 32));
    const card = new T.Group(); card.position.set(0.35, 0.2, 0.2); card.rotation.z = 0.2;
    card.add(rbox(T, 1.6, 0.75, 0.18, 0.12, gloss(T, CREAM, { coat: 0.5 })));
    const t = await text3d(T, "ABC", 0.38, 0.08, gloss(T, PURPLE), 0.02); t.position.z = 0.12; card.add(t);
    for (const s of [-1, 1]) { const w = extrude(T, starShape(T, 3, 0.55, 0.2), 0.06, gloss(T, 0xffffff, { emissive: 0xb3e0ff, ei: 0.2 }), 0.03); w.position.set(s * 0.25, 0.55, -0.1); w.rotation.set(0.4, s * 0.5, s * 0.5); card.add(w); }
    g.add(card);
    for (const [x, y, s] of [[1.3, 1.0, 0.28], [-0.4, 0.9, 0.2]]) g.add(at(sparkle(T, s, glow(T, 0xfff6c8, 1.2)), x, y, 0.4));
    return { object: g, view: [0.25, 0.15, 1] };
  },
};
