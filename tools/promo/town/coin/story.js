// "In this town, every word you say costs one coin." (Coral Corp reel)
const NAT = ["#7A4A26", "#1C1418", "#E8C25A", "#B5651D", "#3A2418", "#C9A27A"];
let ST, KI, SC, hero;
const COIN_G = new THREE.CylinderGeometry(0.34, 0.34, 0.08, 24), COIN_M = std({ color: "#FFC93C", metalness: 0.85, roughness: 0.25, emissive: "#6A4A00", emissiveIntensity: 0.25 });
// a pool of coins for one scene; fly(i, from, t0, t, dir) animates coin i
function coinPool(S, n) {
  const list = []; for (let i = 0; i < n; i++) { const m = M(COIN_G, COIN_M, [0, -50, 0], null, S, false); m.visible = false; list.push(m); }
  return {
    list, reset() { list.forEach((m) => (m.visible = false)); },
    fly(i, from, t0, t, dir = 1, life = 1.1, up = 6) { const m = list[i]; if (!m) return; const d = t - t0; if (d < 0 || d > life) { m.visible = false; return; } m.visible = true; const r = rng(i * 13 + 7); const vx = (0.6 + r() * 1.8) * dir, vz = (r() - 0.3) * 1.6, vy = up + r() * 3; m.position.set(from.x + vx * d, from.y + vy * d - 9 * d * d, from.z + vz * d); m.rotation.set(d * 9 + i, d * 6, 0); m.scale.setScalar(1 - 0.5 * lin(d, life * 0.6, life)); },
  };
}
const handAt = (c, s = 1) => { c.root.updateMatrixWorld(true); return c.root.localToWorld(V(0.9 * s, 2.6, 0.8)); };
function moneyBag(S, x, z, s = 1) { const g = new THREE.Group(); g.position.set(x, 0, z); g.scale.setScalar(s); S.add(g); const sack = std({ color: "#C8A56A", roughness: 0.9 }); M(new THREE.SphereGeometry(0.8, 18, 14), sack, [0, 0.8, 0], null, g).scale.y = 1.05; M(new THREE.CylinderGeometry(0.25, 0.4, 0.4, 12), sack, [0, 1.75, 0], null, g); M(new THREE.TorusGeometry(0.28, 0.06, 6, 16), std({ color: "#7A4A26" }), [0, 1.6, 0], [Math.PI / 2, 0, 0], g); M(new THREE.PlaneGeometry(0.9, 0.9), basic("#FFFFFF", { map: signTex(["$"], "#C8A56A", "#2E7D5B", 128, 128, 110), transparent: true }), [0, 0.85, 0.79], null, g, false); return g; }
function piggy() { const g = new THREE.Group(), p = std({ color: "#FF9AC0", roughness: 0.4 }); M(new THREE.SphereGeometry(0.8, 20, 16), p, [0, 0.8, 0], null, g).scale.set(1.3, 1, 1); M(new THREE.CylinderGeometry(0.26, 0.26, 0.2, 16), p, [1.05, 0.85, 0], [0, 0, Math.PI / 2], g); for (const s of [-1, 1]) { M(new THREE.ConeGeometry(0.18, 0.3, 4), p, [0.7, 1.55, s * 0.3], null, g); M(new THREE.SphereGeometry(0.07, 8, 6), basic("#222"), [0.92, 1.1, s * 0.26], null, g, false); } for (const [x, z] of [[-0.5, -0.4], [-0.5, 0.4], [0.5, -0.4], [0.5, 0.4]]) M(new THREE.CylinderGeometry(0.14, 0.14, 0.4, 10), p, [x, 0.2, z], null, g); M(new THREE.BoxGeometry(0.5, 0.04, 0.1), basic("#333"), [0, 1.6, 0], null, g, false); return g; }
function cakeSimple() { const g = new THREE.Group(); M(new THREE.CylinderGeometry(0.9, 0.9, 0.7, 28), std({ color: "#F6E3C8", roughness: 0.7 }), [0, 0.35, 0], null, g); M(new THREE.CylinderGeometry(0.92, 0.92, 0.16, 28), std({ color: "#FF9AD0", roughness: 0.4 }), [0, 0.72, 0], null, g); M(new THREE.CylinderGeometry(0.05, 0.05, 0.5, 8), std({ color: "#3D9BFF" }), [0, 1.05, 0], null, g); M(new THREE.ConeGeometry(0.08, 0.24, 10), basic("#FFB23C", { toneMapped: false }), [0, 1.42, 0], null, g, false); return g; }

const RICH_T = ctex(256, 256, (g, w, h) => { g.fillStyle = "#1E2A4A"; g.fillRect(0, 0, w, h); speck(g, w, h, 0.08, 3, 1500); g.fillStyle = "#F4F1EC"; g.beginPath(); g.moveTo(w / 2 - 50, 0); g.lineTo(w / 2, 120); g.lineTo(w / 2 + 50, 0); g.fill(); g.fillStyle = "#FFC93C"; g.beginPath(); g.moveTo(w / 2 - 12, 20); g.lineTo(w / 2 + 12, 20); g.lineTo(w / 2 + 8, 110); g.lineTo(w / 2, 125); g.lineTo(w / 2 - 8, 110); g.fill(); for (const y of [150, 195]) { g.beginPath(); g.arc(w / 2, y, 9, 0, 7); g.fill(); } g.font = "900 40px Montserrat"; g.fillText("$", 40, 70); });
const richUp = (c) => { reshirt(c, RICH_T); return c; };
// ---------- sets ----------
function buildStreet() {
  const E = envStreet(), S = E.S;
  for (const g of S.children) if (g.isGroup && Math.abs(Math.abs(g.position.x) - 3.7) < 0.1 && (Math.abs(g.position.z + 21) < 0.1 || Math.abs(g.position.z + 6.5) < 0.1)) g.position.z -= 80;
  const hi = townie(1, NAT[2], { shirt: "tee#3D9BFF" }).at(1.4, 0, -9.0, 0.2);
  const rich = richUp(makeChar({ shirt: "suit", pants: "black", skin: "#F0B892", hair: "#C9C9D0", hairStyle: { bang: -1 }, hat: true, extra: "stache", scale: 1.06 })).at(-1.2, 0, -21, 0.25);
  const bags = [[-3.2, -20.4, 1], [0.8, -21.4, 0.8], [-2.6, -22.6, 1.2]].map(([x, z, s]) => moneyBag(S, x, z, s));
  const pairs = [[6.6, -11.0, Math.PI], [6.6, -13.6, 0], [-6.6, -14.6, Math.PI], [-6.6, -17.2, 0]].map(([x, z, r], i) => townie(10 + i, NAT[i % 6]).at(x, 0.3, z, r));
  const walkers = [[-6.4, -28, 0], [6.6, -34, Math.PI], [-6.8, -40, 0], [6.4, -46, Math.PI]].map(([x, z, r], i) => townie(30 + i, NAT[(i + 1) % 6]).at(x, 0.3, z, r));
  for (const c of [hi, rich, ...pairs, ...walkers]) S.add(c.root);
  return { ...E, hi, rich, bags, pairs, walkers, coins: coinPool(S, 40) };
}
function buildKitchen() {
  const E = envKitchen(), S = E.S;
  const mom = makeChar(CAST.mom).at(-1.0, 0, -1.85, 0); S.add(mom.root);
  const cake = cakeSimple(); cake.position.set(-1.0, 3.08, 0.6); S.add(cake);
  const pig = piggy(); pig.position.set(-0.6, 3.08, 0.4); pig.rotation.y = -0.5; S.add(pig);
  return { ...E, mom, cake, pig, coins: coinPool(S, 12) };
}
function buildSchool() {
  const E = envSchool(), S = E.S;
  const crush = makeChar({ shirt: "stripe#F25C9B", pants: "denim", skin: "#C98A5E", hair: HC.black, hairStyle: { long: true, pony: true, bang: -1 }, scale: 0.82 });
  const kid = richUp(makeChar({ shirt: "suit", pants: "black", skin: "#FFD0A8", hair: "#E8C25A", hairStyle: { bang: 1 }, extra: "glasses", scale: 0.84 })).at(-4.2, 0, 4.0, Math.PI + 0.3);
  const chain = M(new THREE.TorusGeometry(0.42, 0.06, 8, 24), std({ color: "#FFC93C", metalness: 0.9, roughness: 0.2 }), [0, 3.75, 0.45], [1.25, 0, 0], kid.root);
  const others = [[9.6, 0.6, -0.6], [3.0, -1.0, 0.8], [4.4, 1.6, 2.6], [13.4, 2.6, -1.0], [6.0, -6.0, 0.2]].map(([x, z, r], i) => townie(50 + i, NAT[i % 6], { scale: 0.76 }).at(x, 0, z, r));
  for (const c of [kid, ...others]) S.add(c.root);
  return { ...E, crush, kid, others, coins: coinPool(S, 70) };
}

export default {
  ACC: { WORD: "c", COSTS: "g", ONE: "g", COIN: "g", COINS: "g", RICH: "g", NEVER: "r", HANDS: "c", LOVE: "p", ONCE: "r", BIRTHDAY: "p", THREE: "c", MONTHS: "c", SAVED: "g", FOUR: "g", CRUSH: "p", "I...": "p", "REALLY...": "p", "LIKE...": "p", YOU: "p", LONG: "c", HEART: "r", POUNDING: "r", PAID: "g", SAME: "p", "WASN'T": "r", KID: "g", BEHIND: "r", FIFTY: "g", BREATH: "g", GREAT: "o", FERRIS: "c", WHEEL: "c", ICE: "c", CREAM: "c", TREAT: "o", BROKE: "r", SINGLE: "r", FOLLOW: "c" },
  times: (B, wd, st) => ({
    wordW: wd(1, 4), coinW: wd(1, 9), rich: st(2), hands: st(3), mom: st(4), momW: wd(4, 5), bday: st(5), bdayW: wd(5, 2), save: st(6), saveW: wd(6, 4),
    because: st(7), fourW: wd(7, 3), w1: wd(8, 0), w2: wd(8, 1), w3: wd(8, 2), w4: wd(8, 3), look: st(9, 0.1), heart: st(10), paid: st(11), paidW: wd(11, 3), same: st(12, 0.1), sameW: wd(12, 0),
    wasnt: st(13, 0.1), kid: st(14), kidW: wd(14, 6), fifty: st(15), fiftyW: wd(15, 2), speech: st(16, 0.1), great: wd(16, 0), lets: wd(16, 1), broke: st(17, 0.12), brokeW: wd(17, 2), singleW: wd(17, 4), out: st(18, 0.2),
  }),
  build() { ST = buildStreet(); KI = buildKitchen(); SC = buildSchool(); hero = makeChar(CAST.hero); },
  warm: (T) => [0.5, T.mom + 0.3, T.because + 0.3],
  badges: (T) => [[0, "IN THIS TOWN...", C.cream, C.ink], [T.rich, "RICH PEOPLE", C.gold, C.ink], [T.hands, "EVERYONE ELSE", C.cyan, C.ink], [T.mom, "MY MOM", "#FF7AC0", C.ink], [T.save, "SAVING UP", C.gold, C.ink], [T.because, "MY CRUSH", "#FF7AC0", C.ink], [T.wasnt, "WAIT...", "#FF5A4E", C.ink], [T.fifty, "THE RICH KID", C.gold, C.ink], [T.broke, "ME", C.cream, C.ink]],
  cuts: (T) => [T.rich, T.hands, T.mom, T.bday, T.save, T.because, T.look, T.paid, T.wasnt, T.kid, T.fifty, T.broke],
  frame(t, T) { if (t < T.mom) return street(t, T); if (t < T.because) return kitchen(t, T); return school(t, T); },
  overlay(t, T) {
    const minus = (obj, dy, t0, n = 1, dx = 90) => { if (t < t0 || t > t0 + 1.2) return; const [x, y] = project(obj, dy); hud.globalAlpha = 1 - lin(t, t0 + 0.8, t0 + 1.2); htext("-" + n, clamp(x + dx, 90, 630), y - 60 * lin(t, t0, t0 + 1.2), 42, C.gold, { stroke: 9 }); hud.globalAlpha = 1; };
    const bub = (c, dy, s, t0, t1, size = 32) => { if (t >= t0 && t < t1) { const [x, y] = project(c.headGrp, dy); bubble(s, clamp(x, 160, 560), clamp(y, 250, 900), pop(t, t0, 0.3), size); } };
    const act = (c, dy, s, t0, t1, col = C.cream, dx = 0) => { if (t >= t0 && t < t1) { const [x, y] = project(c.headGrp, dy); pill(s, clamp(x + dx, 150, 570), y, col, C.ink, 22, pop(t, t0, 0.3)); } };
    if (t < T.rich) { bub(ST.hi, 1.5, "HI!", T.wordW - 0.1, T.rich, 40); minus(ST.hi.headGrp, 0.6, T.wordW); if (t >= T.coinW) stamp("1 WORD = 1 COIN", W / 2, 360, C.gold, pop(t, T.coinW, 0.3), -0.05, 54); }
    if (t >= T.rich && t < T.hands) { bub(ST.rich, 1.6, "BLAH BLAH BLAH\nBLAH BLAH BLAH...", T.rich + 0.15, T.hands, 30); const n = Math.floor((t - T.rich) * 9); counter("-" + n + " COINS", W / 2, 1150 - 260, C.gold, 1, 34); }
    if (t >= T.hands && t < T.mom) { act(ST.pairs[0], 1.3, "*THUMBS UP*", T.hands + 0.2, T.mom, C.cream, -30); act(ST.pairs[1], 1.3, "*POINTS*", T.hands + 0.5, T.mom, C.cyan, 30); act(ST.pairs[2], 1.3, "*SHRUGS*", T.hands + 0.8, T.mom, C.tang); act(ST.pairs[3], 1.3, "*WAVES*", T.hands + 1.0, T.mom, "#FF7AC0"); }
    if (t >= T.mom && t < T.bday) { act(KI.mom, 1.3, "*THUMBS UP*", T.mom + 0.3, T.bday, C.cream); if (t >= T.momW) stamp("ONCE A YEAR", W / 2, 360, "#FF7AC0", pop(t, T.momW + 0.3, 0.3), -0.05, 56); }
    if (t >= T.bday && t < T.save) { bub(KI.mom, 1.6, "I LOVE YOU!", T.bdayW - 0.2, T.save, 38); minus(KI.mom.headGrp, 0.6, T.bdayW, 3); hearts(T.bdayW, T.save, t); }
    if (t >= T.save && t < T.because) { const k = clamp((t - T.saveW) / (T.because - T.saveW - 0.2)); counter("DAY " + Math.max(1, Math.round(90 * k)), W / 2, 360, C.cyan, pop(t, T.save + 0.2, 0.3), 46); pill("COINS: " + Math.min(4, Math.floor(k * 4.2)), W / 2, 450, C.gold, C.ink, 34, pop(t, T.save + 0.4, 0.3)); }
    if (t >= T.because && t < T.look) { if (t >= T.fourW && t < T.w1 - 0.1) pill("4 COINS = 4 WORDS", W / 2, 360, C.gold, C.ink, 34, pop(t, T.fourW, 0.3)); const words = [["I", T.w1], ["REALLY", T.w2], ["LIKE", T.w3], ["YOU.", T.w4]].filter((w) => t >= w[1] - 0.05).map((w) => w[0]); if (words.length) bub(hero, 1.7, words.join("... "), T.w1 - 0.05, T.look, 34); [T.w1, T.w2, T.w3, T.w4].forEach((w, i) => minus(hero.headGrp, 0.4, w, 1, 100 + i * 10)); }
    if (t >= T.heart && t < T.paid) { const [x, y] = project(hero.torso, 0.4), b = 1 + 0.25 * Math.max(0, Math.sin(t * 14)); hud.save(); hud.translate(x, y); hud.scale(b, b); hud.fillStyle = "#FF3B5C"; hud.strokeStyle = C.ink; hud.lineWidth = 6; heart(hud, 0, -10, 34); hud.fill(); hud.stroke(); hud.restore(); }
    if (t >= T.paid && t < T.wasnt) { minus(SC.crush.headGrp, 0.5, T.paidW + 0.1); bub(SC.crush, 1.5, "SAME.", T.sameW - 0.05, T.wasnt, 44); if (t >= T.sameW + 0.2) hearts(T.sameW + 0.2, T.wasnt, t); }
    if (t >= T.wasnt && t < T.fifty) { if (t >= T.kid + 0.2) tagAt(SC.kid.headGrp, 0.5, "RICH KID", T.kid + 0.2, t, C.gold, 150, -100); if (t >= T.wasnt + 0.3) stamp("WAIT...", W / 2, 360, "#FF5A4E", pop(t, T.wasnt + 0.3, 0.3), -0.05, 60, C.cream); }
    if (t >= T.fifty && t < T.broke) { const n = Math.min(50, Math.floor(Math.max(0, t - T.fiftyW) * 14)); if (t >= T.fiftyW) counter("-" + n + " COINS", W / 2, 360, C.gold, 1, 40); if (t >= T.great - 0.05) bub(SC.kid, 1.6, t < T.lets ? "GREAT!" : "LET'S RIDE THE FERRIS\nWHEEL, THEN ICE CREAM,\nMY TREAT!", T.great - 0.05, T.broke, 30); }
    if (t >= T.broke && t < T.out) { rainHUD(t, 0.7 * lin(t, T.broke, T.broke + 0.6)); if (t >= T.brokeW) stamp("BROKE.", W / 2, 360, "#FF5A4E", pop(t, T.brokeW, 0.3), -0.05, 64, C.cream); if (t >= T.singleW) stamp("AND SINGLE.", W / 2, 450, C.cyan, pop(t, T.singleW, 0.3), 0.05, 54); }
  },
  cues: (T) => [
    [0, "birds", 0.8, 0, T.because + 2], ...[T.rich, T.hands, T.mom, T.bday, T.save, T.because, T.look, T.paid, T.wasnt, T.kid, T.fifty, T.broke].map((c) => [c - 0.12, "whoosh", 0.3]), [T.out - 0.1, "whoosh_big", 0.35],
    [T.wordW, "coin", 0.4], [T.coinW, "coin", 0.35], ...Array.from({ length: 10 }, (_, i) => [T.rich + 0.2 + i * 0.13, "coin", 0.18, (i % 2 ? 0.3 : -0.3)]),
    [T.hands + 0.2, "pop", 0.25, 0, 800], [T.hands + 0.5, "pop", 0.25, 0, 900], [T.hands + 0.8, "pop", 0.25, 0, 1000], [T.mom + 0.3, "pop", 0.25, 0, 900], [T.momW + 0.3, "boing", 0.3],
    [T.bdayW, "coin", 0.4], [T.bdayW + 0.12, "coin", 0.35], [T.bdayW + 0.24, "coin", 0.3], [T.bdayW + 0.1, "sparkle", 0.3],
    ...[0, 1, 2, 3].map((i) => [T.saveW + 0.2 + i * 0.6, "coin", 0.35]), [T.save + 0.2, "ticks", 0.35, 0, T.because - 0.2],
    ...[T.w1, T.w2, T.w3, T.w4].map((w, i) => [w, "coin", 0.4, 0, 0]), [T.look, "hum", 0.25, 0, T.paid], ...Array.from({ length: 8 }, (_, i) => [T.heart + i * 0.42, "thump", 0.5, 0, 70]),
    [T.paidW + 0.1, "coin", 0.45], [T.sameW, "chime", 0.35, 0, [523.3, 659.3, 784]], [T.sameW + 0.2, "sparkle", 0.35],
    [T.wasnt + 0.3, "scratch", 0.45], [T.kid + 0.2, "minor", 0.4], [T.kidW, "gasp", 0.35],
    ...Array.from({ length: 24 }, (_, i) => [T.fiftyW + i * 0.12, "coin", 0.16, (i % 3 - 1) * 0.4]), [T.great, "win", 0.3], [T.lets + 0.5, "sparkle", 0.3],
    [T.broke, "rain", 0.6, 0, T.out + 0.3], [T.brokeW, "sad", 0.45], [T.singleW, "minor", 0.35],
    ...[0, 1, 2].map((i) => [T.out + 0.25 + i * 0.25, "pop", 0.4, 0, 700 + 250 * i]),
  ],
};

function street(t, T) {
  const { hi, rich, pairs, walkers, coins } = ST; ST.S.add(hero.root); hero.root.visible = false; coins.reset();
  let focus = V(0, 0, -12);
  if (t < T.rich) shot(t, 0, T.rich, V(4.6, 7.4, 2.4), V(3.4, 5.4, -1.4), V(1.0, 3.4, -9.6));
  else if (t < T.hands) { shot(t, T.rich, T.hands, V(2.6, 5.4, -11.6), V(2.0, 5.0, -13.2), V(-1.2, 4.2, -21)); focus = V(-1, 0, -21); }
  else shot(t, T.hands, T.mom, V(0.2, 6.2, -4.4), V(0.8, 5.8, -5.6), V(4.0, 3.2, -13.6));
  follow(ST.sun, focus);
  hi.root.visible = t < T.rich; hi.pose(t >= T.wordW - 0.2 ? { rz: 2.5 + Math.sin(t * 9) * 0.3 } : {}); hi.setFace("happy"); idle(hi, t);
  if (t < T.rich) { coins.fly(0, handAt(hi), T.wordW, t, 1); coins.fly(1, handAt(hi), T.coinW, t, 1); }
  // the rich man talks and coins pour out
  rich.pose({ rx: -0.9 + Math.sin(t * 7) * 0.4, rz: 0.3, lz: -0.3, hx: Math.sin(t * 11) * 0.06 }); rich.setFace(Math.floor(t * 6) % 2 ? "happy" : "smirk"); idle(rich, t);
  if (t >= T.rich && t < T.hands) for (let i = 0; i < 38; i++) coins.fly(2 + i, handAt(rich, -1), T.rich + 0.1 + i * 0.07, t, -1, 1.0, 5);
  pairs.forEach((c, i) => { const on = t >= T.hands + 0.2 + i * 0.3; c.pose(!on ? {} : [{ rx: -1.6, rz: 0.2 }, { lx: -1.57, lz: -0.2, hx: 0.1 }, { lz: -0.9, rz: 0.9, hz: 0.2 }, { rz: 2.6 + Math.sin(t * 9) * 0.3 }][i]); c.setFace(on ? ["happy", "smirk", "neutral", "happy"][i] : "neutral"); idle(c, t, i); });
  walkers.forEach((c, i) => { c.walk(t, 8, i, 0.4); c.root.position.y += 0.3; c.setFace("neutral"); });
  ST.dog.position.set(7.0, 0.3, -18.5); ST.dogTail.rotation.z = Math.sin(t * 14) * 0.5;
  R.render(ST.S, cam);
}
function kitchen(t, T) {
  const { mom, cake, pig, coins } = KI; KI.S.add(hero.root); hero.root.visible = true; coins.reset();
  cake.visible = t >= T.bday && t < T.save; pig.visible = t >= T.save;
  if (t < T.save) {
    hero.at(2.6, 0, 1.9, -0.7); hero.pose({}); hero.setFace(t >= T.bdayW ? "happy" : "neutral");
    mom.root.visible = true; mom.pose(t < T.bday ? { rx: -1.6, rz: 0.2 } : t >= T.bdayW ? { lz: -0.4, rz: 0.4, lx: -1.2, rx: -1.2 } : {}); mom.setFace(t < T.bdayW - 0.2 ? "smirk" : "happy");
    if (t >= T.bday) for (let i = 0; i < 3; i++) coins.fly(i, handAt(mom, -1), T.bdayW + i * 0.12, t, -1);
    shot(t, t < T.bday ? T.mom : T.bday, t < T.bday ? T.bday : T.save, V(1.2, 5.6, 7.2), V(0.6, 5.3, 6.0), V(-0.8, 4.4, -1.2));
  } else {
    mom.root.visible = false; hero.at(-0.8, 0, -1.85, 0); const k = clamp((t - T.saveW) / (T.because - T.saveW - 0.2));
    hero.pose({ rx: -1.1 - Math.max(0, Math.sin(t * 5)) * 0.2, rz: 0.1 }); hero.setFace("locked_in");
    for (let i = 0; i < 4; i++) { const t0 = T.saveW + 0.2 + i * 0.6, m = coins.list[i], d = t - t0; m.visible = d >= 0 && d < 0.45; if (m.visible) { m.position.set(-0.6, 5.2 - d * 6, 0.4); m.rotation.set(Math.PI / 2, 0, d * 6); m.scale.setScalar(1); } }
    pig.position.y = 3.08 + Math.max(0, Math.sin(k * 30)) * 0.04;
    shot(t, T.save, T.because, V(0.6, 5.6, 6.4), V(0.4, 5.2, 5.2), V(-0.6, 3.9, -0.2));
  }
  idle(hero, t); idle(mom, t, 1);
  R.render(KI.S, cam);
}
function school(t, T) {
  const { crush, kid, others, coins, swings } = SC; coins.reset(); SC.S.add(hero.root); hero.root.visible = true;
  // the crush: on the middle swing, then off it and over to the rich kid
  const hop = T.lets + 0.4, sw = swings[1];
  if (t < hop) { if (crush.root.parent !== sw) sw.add(crush.root); crush.root.position.set(0, -6.75, 0.05); crush.root.rotation.set(0, 0, 0); crush.legs.forEach((l) => (l.rotation.x = -1.45)); crush.pose({ lx: -2.6, rx: -2.6 }); crush.legs.forEach((l) => (l.rotation.x = -1.45)); sw.rotation.x = t < T.look ? Math.sin(t * 2.2) * 0.3 * (1 - lin(t, T.because, T.look)) : 0; }
  else { if (crush.root.parent !== SC.S) SC.S.add(crush.root); crush.root.rotation.set(0, 0, 0); if (t < T.broke) { const k = lin(t, hop, T.broke); crush.at(mix(-8.5, -5.6, k), 0, mix(-2.8, 3.4, k), 0.5); } else { const k = lin(t, T.broke, T.out); crush.at(mix(-2.6, -0.8, k), 0, mix(-6.2, -9.2, k), Math.PI - 0.3); } crush.walk(t, 9, 0, 0.5); sw.rotation.x = 0; }
  crush.setFace(t >= T.sameW - 0.1 ? "happy" : t >= T.w1 ? "neutral" : "smirk"); if (t >= T.paid && t < T.wasnt && t >= T.paidW) crush.pose({ lx: -2.6, rx: -1.2 }); idle(crush, t);
  // hero walks up, says four words, turns round, ends up alone on the swing
  if (t < T.fourW) { const k = lin(t, T.because, T.fourW); hero.at(mix(-3.0, -8.5, ease(k)), 0, mix(4.0, 0.9, ease(k)), Math.PI - 0.6 * (1 - k)); hero.walk(t, 9, 0, 0.5 * (1 - k)); hero.setFace("smirk"); }
  else if (t < T.broke) { const turn = t >= T.kidW ? ease(lin(t, T.kidW, T.kidW + 0.4)) : 0; hero.at(-8.5, 0, 0.9, Math.PI - turn * 2.4); hero.pose(t >= T.kidW ? { lx: -0.4, rx: -0.4, lz: -0.6, rz: 0.6 } : t >= T.sameW ? { lz: -2.4, rz: 2.4 } : { lx: -0.3, rx: -0.3 }); hero.setFace(t >= T.wasnt ? (t >= T.kidW ? "shocked" : "worried") : t >= T.sameW ? "happy" : t >= T.heart ? "worried" : "locked_in"); }
  else { const s3 = swings[2]; if (hero.root.parent !== s3) s3.add(hero.root); hero.root.position.set(0, -6.75 * (0.82 / 0.82), 0.05); hero.root.rotation.set(0, 0, 0); hero.pose({ lx: -2.6, rx: -2.6, hx: 0.35 }); hero.legs.forEach((l) => (l.rotation.x = -1.45)); hero.setFace("crying"); s3.rotation.x = Math.sin(t * 1.2) * 0.05; }
  if (t < T.broke && hero.root.parent !== SC.S) SC.S.add(hero.root);
  idle(hero, t);
  // the four words: one coin each
  if (t >= T.w1 && t < T.look) [T.w1, T.w2, T.w3, T.w4].forEach((w, i) => coins.fly(i, handAt(hero), w, t, 1));
  if (t >= T.paid && t < T.wasnt) { coins.list[4].visible = true; const d = t - T.paidW; coins.fly(4, V(-8.5, 3.6, -2.4), T.paidW, t, -0.3, 1.0, 5); }
  // the rich kid: leaning by the swings, then fifty coins
  kid.root.visible = true; if (t >= T.broke) { const k = lin(t, T.broke, T.out); kid.at(mix(-1.4, 0.4, k), 0, mix(-6.0, -9.0, k), Math.PI - 0.3); kid.walk(t, 8, 0, 0.45); } else kid.at(-4.2, 0, 4.0, t >= T.fifty ? 0.25 : Math.PI + 0.4);
  if (t < T.broke) kid.pose(t >= T.fiftyW ? { rx: -1.0 + Math.sin(t * 8) * 0.4, rz: 0.4, lz: -0.6 } : t >= T.kid ? { rz: 2.5, lx: -0.3 } : { lx: -1.35, rx: -1.35, lz: 0.55, rz: -0.55 }); kid.setFace(t >= T.wasnt ? "smirk" : "neutral"); idle(kid, t, 2);
  if (t >= T.fiftyW && t < T.broke + 0.5) for (let i = 0; i < 60; i++) coins.fly(6 + i, handAt(kid), T.fiftyW + i * 0.06, t, i % 2 ? 1 : -1, 1.2, 7);
  others.forEach((c, i) => { if (t >= T.fiftyW) { c.pose({ lx: -0.4, rx: -0.4, lz: -0.6, rz: 0.6 }); c.setFace("shocked"); } else { c.pose(i % 2 ? { rz: 2.5 } : {}); c.setFace("happy"); } idle(c, t, i); });
  swings.forEach((s, i) => { if (i === 0) s.rotation.x = Math.sin(t * 2.0) * 0.25; });
  // cameras
  if (t < T.look) shot(t, T.because, T.look, V(-5.8, 4.8, 3.0), V(-6.0, 4.6, 2.4), V(-8.4, 3.6, -2.8));
  else if (t < T.paid) shot(t, T.look, T.paid, V(-6.8, 4.0, 0.4), V(-7.4, 3.9, -0.6), V(-8.5, 3.7, -3.2));
  else if (t < T.wasnt) shot(t, T.paid, T.wasnt, V(-4.2, 4.2, 1.2), V(-4.6, 4.0, 0.6), V(-8.5, 3.0, -2.8));
  else if (t < T.fifty) shot(t, T.wasnt, T.fifty, V(-11.6, 8.8, -9.4), V(-11.4, 9.0, -10.0), V(-7.0, 2.6, 3.2));
  else if (t < T.broke) shot(t, T.fifty, T.broke, V(-1.8, 5.6, 11.4), V(-2.2, 6.0, 12.6), V(-4.8, 3.4, 3.0));
  else shot(t, T.broke, T.out, V(-4.8, 3.6, 4.0), V(-4.6, 4.2, 5.6), V(-4.0, 2.6, -4.0));
  follow(SC.sun, V(-7, 0, 0));
  R.render(SC.S, cam);
}
