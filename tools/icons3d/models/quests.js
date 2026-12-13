// GIFTS & QUESTS icons: one object per quest kind (by the stat it counts) and
// the daily gift boxes. Each its own object, in the Showtime palette.
import { gloss, metal, glow, rbox, at, extrude, starShape, sparkle, text3d, lathe, ring, gem, tube } from "./helpers.js";

const GOLD = 0xffc93a, GOLD_DEEP = 0xe89a12, PINK = 0xff4fa8, PURPLE = 0x6a34e0, TEAL = 0x2fe0c8, CREAM = 0xfff3d6,
  CYAN = 0x5fe6ff, GREEN = 0x3ddc6a, RED = 0xff4757, ORANGE = 0xff7a1f, BLUE = 0x3d8bff, VIOLET = 0x8f63ff, SILVER = 0xd9d9f0, BRONZE = 0xd9853b;

function shield(T, w, h) { // a heater shield outline
  const s = new T.Shape();
  s.moveTo(-w / 2, h / 2); s.lineTo(w / 2, h / 2); s.lineTo(w / 2, 0);
  s.quadraticCurveTo(w / 2, -h * 0.35, 0, -h / 2); s.quadraticCurveTo(-w / 2, -h * 0.35, -w / 2, 0); s.closePath();
  return s;
}

function giftBox(T, g, body, ribbon, size) {
  g.add(rbox(T, 1.9 * size, 1.45 * size, 1.5 * size, 0.12 * size, gloss(T, body)));
  g.add(at(rbox(T, 2.1 * size, 0.42 * size, 1.7 * size, 0.1 * size, gloss(T, body)), 0, 0.85 * size, 0));
  g.add(at(rbox(T, 0.34 * size, 1.5 * size, 1.54 * size, 0.06 * size, gloss(T, ribbon)), 0, 0, 0));
  g.add(at(rbox(T, 0.36 * size, 0.46 * size, 1.74 * size, 0.06 * size, gloss(T, ribbon)), 0, 0.85 * size, 0));
  for (const s of [-1, 1]) {
    const loop = new T.Mesh(new T.TorusGeometry(0.36 * size, 0.11 * size, 16, 48), gloss(T, ribbon));
    loop.scale.set(1, 0.65, 1); loop.position.set(s * 0.36 * size, 1.25 * size, 0); loop.rotation.set(0, 0.5 * s, 0.35 * s); g.add(loop);
  }
  g.add(at(new T.Mesh(new T.SphereGeometry(0.17 * size, 24, 16), gloss(T, ribbon)), 0, 1.18 * size, 0.05));
}

export const models = {
  // the daily gift: a pink box with a gold ribbon
  gift_daily(T) {
    const g = new T.Group();
    giftBox(T, g, PINK, GOLD, 1);
    g.add(at(sparkle(T, 0.3, glow(T, 0xfff6c8, 1.2)), 1.25, 1.3, 0.4));
    return { object: g, view: [0.45, 0.3, 1] };
  },

  // day 7: a big gold box with a purple ribbon, gems spilling round it
  gift_big(T) {
    const g = new T.Group();
    giftBox(T, g, GOLD, VIOLET, 1);
    for (const [x, y, c, r] of [[-1.25, -0.6, PINK, 0.32], [1.2, -0.55, CYAN, 0.28], [1.25, 0.55, PINK, 0.22]]) {
      const m = gem(T, r, gloss(T, c, { emissive: c, ei: 0.3 })); m.position.set(x, y, 0.75); m.rotation.y = 0.5; g.add(m);
    }
    for (const [x, y, s] of [[-1.1, 1.4, 0.3], [0.9, 1.6, 0.24]]) g.add(at(sparkle(T, s, glow(T, 0xfff6c8, 1.2)), x, y, 0.5));
    return { object: g, view: [0.45, 0.3, 1] };
  },

  // finish games: a chequered finish flag on a gold pole
  q_games(T) {
    const g = new T.Group();
    g.add(at(new T.Mesh(new T.CylinderGeometry(0.1, 0.1, 3.0, 20), metal(T, GOLD, 0.2)), -0.95, -0.1, 0));
    g.add(at(new T.Mesh(new T.SphereGeometry(0.18, 20, 14), metal(T, GOLD, 0.2)), -0.95, 1.45, 0));
    const n = 4, w = 1.8, h = 1.3;
    for (let i = 0; i < n; i++) for (let j = 0; j < 3; j++) {
      const c = (i + j) % 2 ? 0x2a1650 : 0xffffff;
      const z = Math.sin((i / n) * Math.PI) * 0.18;
      g.add(at(rbox(T, w / n, h / 3, 0.12, 0.03, gloss(T, c)), -0.85 + (i + 0.5) * w / n, 1.25 - (j + 0.5) * h / 3, z, 0, -0.15 * Math.cos((i / n) * Math.PI), 0));
    }
    return { object: g, view: [0.35, 0.2, 1] };
  },

  // guess words right: a speech bubble with a green tick
  q_correct(T) {
    const g = new T.Group();
    g.add(rbox(T, 2.3, 1.6, 0.4, 0.4, gloss(T, CYAN)));
    const tail = new T.Shape(); tail.moveTo(-0.6, -0.6); tail.lineTo(-0.95, -1.3); tail.lineTo(-0.05, -0.6); tail.closePath();
    g.add(at(extrude(T, tail, 0.3, gloss(T, CYAN), 0.06), 0, 0, -0.15));
    const tick = new T.Shape(); tick.moveTo(-0.55, 0.05); tick.lineTo(-0.32, 0.29); tick.lineTo(-0.12, 0.08); tick.lineTo(0.48, 0.68); tick.lineTo(0.72, 0.44); tick.lineTo(-0.12, -0.4); tick.closePath();
    const tk = extrude(T, tick, 0.2, gloss(T, GREEN), 0.06); tk.position.set(0.0, -0.1, 0.25); g.add(tk);
    return { object: g, view: [0.35, 0.2, 1] };
  },

  // hit 95% with clues: a gold target with a dart in the bullseye
  q_hits95(T) {
    const g = new T.Group();
    const cs = [RED, 0xffffff, RED, 0xffffff, GOLD];
    cs.forEach((c, i) => { const r = 1.35 - i * 0.27; const d = new T.Mesh(new T.CylinderGeometry(r, r, 0.22 + i * 0.05, 48), gloss(T, c)); d.rotation.x = Math.PI / 2; d.position.z = i * 0.03; g.add(d); });
    const dart = new T.Group(); dart.position.set(0.05, 0.05, 0.3); dart.rotation.set(-0.5, 0.6, 0);
    dart.add(at(new T.Mesh(new T.CylinderGeometry(0.07, 0.02, 0.5, 16), metal(T, SILVER, 0.2)), 0, 0, 0.25, Math.PI / 2, 0, 0));
    dart.add(at(new T.Mesh(new T.CylinderGeometry(0.1, 0.1, 0.9, 20), gloss(T, PURPLE)), 0, 0, 0.95, Math.PI / 2, 0, 0));
    for (let k = 0; k < 3; k++) { const f = new T.Mesh(new T.BoxGeometry(0.04, 0.42, 0.45), gloss(T, PINK)); f.position.z = 1.45; f.rotation.z = k * Math.PI / 3; dart.add(f); }
    g.add(dart);
    return { object: g, view: [0.4, 0.3, 1] };
  },

  // hit 95% in 3 clues or fewer: a lightning bolt through a "3"
  async q_quick95(T) {
    const g = new T.Group();
    g.add(at(new T.Mesh(new T.CylinderGeometry(1.2, 1.2, 0.35, 48), gloss(T, PURPLE)), 0, 0, 0, Math.PI / 2, 0, 0));
    g.add(at(ring(T, 1.2, 0.1, metal(T, GOLD, 0.2)), 0, 0, 0.18));
    const t = await text3d(T, "3", 1.2, 0.25, gloss(T, 0xffffff), 0.04); t.position.set(-0.05, 0, 0.2); g.add(t);
    const b = new T.Shape(); b.moveTo(0.25, 1.6); b.lineTo(-0.45, 0.1); b.lineTo(0.05, 0.1); b.lineTo(-0.3, -1.6); b.lineTo(0.55, 0.3); b.lineTo(0.05, 0.3); b.closePath();
    const bolt = extrude(T, b, 0.2, gloss(T, GOLD, { emissive: GOLD, ei: 0.35 }), 0.05); bolt.position.set(0.75, 0.1, 0.5); bolt.rotation.z = -0.2; g.add(bolt);
    return { object: g, view: [0.35, 0.2, 1] };
  },

  // guess a word in stage 1: a gold "1" medal on a ribbon
  async q_stage1(T) {
    const g = new T.Group();
    for (const s of [-1, 1]) g.add(at(rbox(T, 0.55, 1.4, 0.1, 0.05, gloss(T, s < 0 ? TEAL : PINK)), s * 0.32, 0.95, -0.2, 0, 0, s * 0.35));
    g.add(at(new T.Mesh(new T.CylinderGeometry(1.0, 1.0, 0.3, 48), metal(T, GOLD, 0.18)), 0, -0.25, 0, Math.PI / 2, 0, 0));
    g.add(at(ring(T, 0.82, 0.07, metal(T, GOLD_DEEP, 0.25)), 0, -0.25, 0.16));
    const t = await text3d(T, "1", 0.95, 0.2, gloss(T, 0xffffff), 0.04); t.position.set(0, -0.25, 0.15); g.add(t);
    return { object: g, view: [0.35, 0.2, 1] };
  },

  // defend stages: a teal shield with a gold rim
  q_defended(T) {
    const g = new T.Group();
    g.add(extrude(T, shield(T, 2.0, 2.4), 0.35, metal(T, GOLD, 0.2), 0.08));
    const inner = extrude(T, shield(T, 1.6, 2.0), 0.3, gloss(T, TEAL), 0.06); inner.position.set(0, 0.02, 0.15); g.add(inner);
    const st = extrude(T, starShape(T, 5, 0.5, 0.22), 0.16, gloss(T, 0xffffff), 0.05); st.position.set(0, 0.15, 0.42); g.add(st);
    return { object: g, view: [0.35, 0.2, 1] };
  },

  // finish in the top 3: a podium of three steps, gold, silver and bronze
  async q_podium(T) {
    const g = new T.Group();
    const steps = [[0, 1.1, GOLD, "1"], [-0.95, 0.75, SILVER, "2"], [0.95, 0.5, BRONZE, "3"]];
    for (const [x, h, c, n] of steps) {
      g.add(at(rbox(T, 0.92, h, 0.9, 0.08, gloss(T, c)), x, -0.8 + h / 2, 0));
      const t = await text3d(T, n, 0.42, 0.08, gloss(T, PURPLE), 0.02); t.position.set(x, -0.8 + h * 0.55, 0.45); g.add(t);
    }
    const st = extrude(T, starShape(T, 5, 0.38, 0.17), 0.16, metal(T, GOLD, 0.18), 0.05); st.position.set(0, 0.75, 0.1); g.add(st);
    return { object: g, view: [0.4, 0.3, 1] };
  },

  // win a game: a gold trophy cup
  q_wins(T) {
    const g = new T.Group();
    const gold = metal(T, GOLD, 0.18);
    g.add(lathe(T, [[0, -1.3], [0.75, -1.3], [0.75, -1.05], [0.3, -0.95], [0.15, -0.55], [0.2, -0.35], [0.85, 0.05], [1.0, 1.0], [0.92, 1.05], [0, 0.3]], gold));
    g.add(at(rbox(T, 1.7, 0.35, 1.2, 0.08, gloss(T, PURPLE)), 0, -1.45, 0));
    for (const s of [-1, 1]) g.add(tube(T, [[s * 0.9, 0.8, 0], [s * 1.35, 0.75, 0], [s * 1.3, 0.25, 0], [s * 0.8, 0.05, 0]], 0.09, gold, 32));
    const st = extrude(T, starShape(T, 5, 0.32, 0.14), 0.12, gloss(T, 0xffffff), 0.04); st.position.set(0, 0.45, 0.85); g.add(st);
    return { object: g, view: [0.4, 0.25, 1] };
  },

  // keep tokens: a token coin in a padlocked purple pouch
  q_tokensKept(T) {
    const g = new T.Group();
    g.add(lathe(T, [[0, -1.2], [0.9, -1.05], [1.15, -0.4], [0.95, 0.35], [0.4, 0.75], [0.55, 1.05], [0, 1.0]], gloss(T, PURPLE)));
    g.add(at(ring(T, 0.45, 0.08, metal(T, GOLD, 0.2)), 0, 0.78, 0, Math.PI / 2, 0, 0));
    const coin = new T.Mesh(new T.CylinderGeometry(0.55, 0.55, 0.16, 40), metal(T, GOLD, 0.2)); coin.rotation.x = Math.PI / 2; coin.position.set(0.15, -0.25, 1.05); g.add(coin);
    g.add(at(ring(T, 0.42, 0.05, metal(T, GOLD_DEEP, 0.3)), 0.15, -0.25, 1.14));
    const st = extrude(T, starShape(T, 5, 0.25, 0.11), 0.06, gloss(T, PINK), 0.02); st.position.set(0.15, -0.25, 1.15); g.add(st);
    return { object: g, view: [0.4, 0.2, 1] };
  },

  // hit 95% with your first clue: a rocket taking off
  q_firstClue95(T) {
    const g = new T.Group(); const r = new T.Group(); r.rotation.z = -0.55;
    r.add(lathe(T, [[0, -1.0], [0.45, -0.95], [0.5, 0.3], [0.32, 0.95], [0, 1.35]], gloss(T, 0xffffff)));
    r.add(at(new T.Mesh(new T.SphereGeometry(0.22, 24, 16), gloss(T, CYAN)), 0, 0.35, 0.4));
    r.add(at(ring(T, 0.22, 0.06, metal(T, GOLD, 0.2)), 0, 0.35, 0.42));
    for (let k = 0; k < 3; k++) { const f = rbox(T, 0.08, 0.6, 0.45, 0.03, gloss(T, PINK)); const a = k * 2 * Math.PI / 3; f.position.set(Math.sin(a) * 0.5, -0.75, Math.cos(a) * 0.5); f.rotation.y = a; r.add(f); }
    const fl = lathe(T, [[0, -1.0], [0.35, -1.05], [0.25, -1.4], [0, -1.9]], glow(T, ORANGE, 1)); r.add(fl);
    g.add(r);
    for (const [x, y, s] of [[-1.1, 0.9, 0.28], [1.0, -0.9, 0.22]]) g.add(at(sparkle(T, s, glow(T, 0xfff6c8, 1.2)), x, y, 0.3));
    return { object: g, view: [0.3, 0.2, 1] };
  },

  // a stage nobody cracked: a vault door with a gold wheel
  q_fullDefence(T) {
    const g = new T.Group();
    g.add(rbox(T, 2.5, 2.5, 0.5, 0.25, metal(T, 0x8f88c8, 0.25)));
    g.add(at(new T.Mesh(new T.CylinderGeometry(1.0, 1.0, 0.3, 48), metal(T, 0xb7b0e8, 0.2)), 0, 0, 0.3, Math.PI / 2, 0, 0));
    g.add(at(ring(T, 0.62, 0.08, metal(T, GOLD, 0.18)), 0, 0, 0.5));
    for (let k = 0; k < 4; k++) g.add(at(rbox(T, 1.45, 0.12, 0.1, 0.05, metal(T, GOLD, 0.18)), 0, 0, 0.5, 0, 0, k * Math.PI / 4));
    g.add(at(new T.Mesh(new T.SphereGeometry(0.2, 24, 16), metal(T, GOLD_DEEP, 0.2)), 0, 0, 0.55));
    for (const [x, y] of [[-1, 1], [1, 1], [-1, -1], [1, -1]]) g.add(at(new T.Mesh(new T.SphereGeometry(0.11, 16, 12), metal(T, SILVER, 0.2)), x * 1.0, y * 1.0, 0.27));
    return { object: g, view: [0.35, 0.2, 1] };
  },
};
