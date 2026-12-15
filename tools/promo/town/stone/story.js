// "In this town, if you don't laugh at a joke, you turn to stone." (Coral Corp reel)
const NAT = ["#7A4A26", "#1C1418", "#E8C25A", "#B5651D", "#3A2418", "#C9A27A"];
let ST, KI, PK, FA, hero;
const DAD = { shirt: "flannel", pants: "khaki", skin: "#F0B892", hair: HC.brown, hairStyle: { bang: -1 }, extra: "stache", scale: 1.04 };

// ---------- stone ----------
const STONE_T = ctex(256, 256, (g, w, h) => {
  g.fillStyle = "#B4B0A6"; g.fillRect(0, 0, w, h); speck(g, w, h, 0.22, 9, 6000, 3);
  const r = rng(21); g.strokeStyle = "rgba(60,58,54,.55)"; g.lineWidth = 2;
  for (let i = 0; i < 7; i++) { let x = r() * w, y = r() * h; g.beginPath(); g.moveTo(x, y); for (let k = 0; k < 6; k++) { x += (r() - 0.5) * 50; y += r() * 30; g.lineTo(x, y); } g.stroke(); }
});
const STONE = std({ map: STONE_T, color: "#C9C5BB", roughness: 0.95 });
// turn a character to stone from the feet up (k 0..1)
function petrify(c, k) {
  if (!c.stn) {
    c.root.updateMatrixWorld(true); const ry = c.root.getWorldPosition(V(0, 0, 0)).y, sc = c.root.scale.y || 1; c.stn = [];
    c.root.traverse((m) => { if (!m.isMesh) return; const p = new THREE.Box3().setFromObject(m).getCenter(V(0, 0, 0)); c.stn.push({ m, orig: m.material, f: (p.y - ry) / (5.6 * sc), face: !!(m.material.map && m.material.transparent) }); });
  }
  for (const s of c.stn) {
    const on = s.f < k * 1.12;
    if (s.face) s.m.material.color.set(on ? "#9C988F" : "#FFFFFF");
    else s.m.material = on ? STONE : s.orig;
  }
  c.stoned = k >= 1;
}
const crossed = { lx: -1.35, rx: -1.35, lz: 0.55, rz: -0.55 };
// big belly laugh, bouncing
function laughPose(c, t, ph = 0, big = 1) { const b = Math.abs(Math.sin(t * 9 + ph)); c.pose({ lx: -0.9 - b * 0.3, rx: -0.9 - b * 0.3, lz: 0.45, rz: -0.45, hx: -0.25 * big - b * 0.12 * big }); c.setFace("happy"); c.torso.scale.y = 1 + b * 0.03; }
function stoneWave(list, t, t0, dur = 1.4, span = 18) { list.forEach((c) => { const d = clamp((c.root.position.x + span / 2) / span) * dur; petrify(c, lin(t, t0 + d, t0 + d + 0.45)); }); }

// ---------- props ----------
function cookie() { const g = new THREE.Group(); M(new THREE.CylinderGeometry(0.62, 0.62, 0.14, 28), std({ color: "#C98A4A", roughness: 0.8 }), [0, 0, 0], [Math.PI / 2, 0, 0], g); const r = rng(4); for (let i = 0; i < 9; i++) { const a = r() * 6.28, d = r() * 0.48; M(new THREE.SphereGeometry(0.07, 8, 6), std({ color: "#3A2216" }), [Math.cos(a) * d, Math.sin(a) * d, 0.07], null, g, false); } return g; }
function pigeon() {
  const g = new THREE.Group(), body = std({ color: "#8E96A8", roughness: 0.8 });
  M(new THREE.SphereGeometry(0.3, 14, 10), body, [0, 0.3, 0], null, g).scale.set(1, 0.9, 1.5);
  M(new THREE.SphereGeometry(0.17, 12, 10), std({ color: "#6C7486" }), [0, 0.62, 0.32], null, g);
  M(new THREE.TorusGeometry(0.15, 0.05, 6, 14), std({ color: "#5FA88A", roughness: 0.3, metalness: 0.4 }), [0, 0.5, 0.26], [Math.PI / 2.4, 0, 0], g, false);
  M(new THREE.ConeGeometry(0.05, 0.16, 8), std({ color: "#F2A13C" }), [0, 0.6, 0.52], [Math.PI / 2, 0, 0], g, false);
  for (const s of [-1, 1]) M(new THREE.SphereGeometry(0.035, 6, 6), basic("#B03020"), [s * 0.1, 0.67, 0.42], null, g, false);
  const wings = [-1, 1].map((s) => { const p = new THREE.Group(); p.position.set(s * 0.22, 0.42, 0); g.add(p); M(rb(0.06, 0.5, 0.6, 0.03), std({ color: "#7A8296" }), [s * 0.03, -0.18, -0.05], null, p); return p; });
  M(rb(0.3, 0.06, 0.4, 0.02), std({ color: "#5A6070" }), [0, 0.25, -0.5], [-0.3, 0, 0], g);
  g.flap = (t, a) => wings.forEach((w, i) => (w.rotation.z = (i ? -1 : 1) * (0.2 + a * (0.5 + 0.5 * Math.sin(t * 30)))));
  return g;
}

// ---------- sets ----------
function buildStreet() {
  const E = envStreet(), S = E.S;
  for (const g of S.children) if (g.isGroup && Math.abs(g.position.x + 3.7) < 0.1 && Math.abs(g.position.z + 21) < 0.1) g.position.z = -88;
  const joker = townie(1, HC.orange, { shirt: "stripe#D7263D", hairStyle: { spiky: true } }).at(0, 0, -33, 0);
  const ring = [[-3.0, -31.6, 2.2], [-3.6, -34.6, 1.4], [3.1, -34.8, -1.4], [-1.5, -36.0, 0.5], [1.5, -36.2, -0.5]].map(([x, z, r], i) => townie(10 + i, NAT[i % 6]).at(x, 0, z, r));
  const grump = townie(20, HC.black, { shirt: "suit", pants: "black", extra: "glasses" }).at(3.3, 0, -31.0, -2.0);
  const walkers = [[6.7, -20, Math.PI, 0.3], [-6.7, -38, 0, 0.3], [6.6, -44, -1.2, 0.3], [-6.4, -24, 1.4, 0.3], [-1.2, -46, 0, 0], [1.8, -50, Math.PI, 0]].map(([x, z, r, y], i) => townie(30 + i, NAT[(i + 2) % 6]).at(x, y, z, r));
  const neigh = [[-2.2, 4.2, -1.75], [-0.8, 2.0, -1.5], [-2.6, 1.0, -1.6]].map(([x, z, r], i) => townie(40 + i, NAT[(i + 3) % 6], { scale: i === 2 ? 0.78 : 1 }).at(x, 0, z, r));
  for (const c of [joker, grump, ...ring, ...walkers, ...neigh]) S.add(c.root);
  // the family house's windows (left side, i = 1 -> z -0.5)
  const wins = [[-11.9, 3.2, -3.0], [-11.9, 3.2, 2.0], [-11.9, 7.0, -2.0], [-11.9, 7.0, 1.2]].map((p) => { const o = new THREE.Object3D(); o.position.set(...p); S.add(o); return o; });
  return { ...E, joker, ring, grump, walkers, neigh, wins };
}
function buildKitchen() {
  const E = envKitchen(), S = E.S;
  const dad = makeChar(DAD).at(-1.0, 0, -1.85, 0.08); S.add(dad.root);
  const mom = makeChar(CAST.mom).at(-5.0, 0, 0.9, 0.7); S.add(mom.root);
  const ck = cookie(); S.add(ck);
  return { ...E, dad, mom, ck };
}
function buildPark() {
  const E = envOutdoor(7, 0.0062), S = E.S, bag = Bag();
  const path = ctex(256, 256, (g, w, h) => { g.fillStyle = "#D9C9A6"; g.fillRect(0, 0, w, h); speck(g, w, h, 0.18, 7, 4000); }, [2, 12]);
  M(new THREE.PlaneGeometry(5, 120), std({ map: path, roughness: 1 }), [0, 0.03, -20], [-Math.PI / 2, 0, 0], S, false).receiveShadow = true;
  M(new THREE.CircleGeometry(7.5, 40), std({ map: path, roughness: 1 }), [0, 0.04, -6], [-Math.PI / 2, 0, 0], S, false).receiveShadow = true;
  // flower ring round the plaza
  for (let i = 0; i < 46; i++) { const a = (i / 46) * Math.PI * 2; if (Math.abs(Math.cos(a)) > 0.93) continue; bag.add("flw", hg("flwG", () => new THREE.SphereGeometry(0.28, 8, 6)), hg("flwM", () => std({ color: "#FFFFFF", roughness: 0.7 })), [Math.sin(a) * 8.1, 0.32, -6 + Math.cos(a) * 8.1], null, 1, RAINBOW[i % 8]); }
  for (let i = 0; i < 12; i++) { const s = i % 2 ? 1 : -1, z = 8 - Math.floor(i / 2) * 9; addTree(bag, s * (13 + (i % 3) * 2), z - 6, 1.2 + (i % 3) * 0.15, i + 140, i % 4 === 0); }
  for (let i = 0; i < 10; i++) addTree(bag, -32 + i * 7, -44 - (i % 2) * 6, 1.5, i + 170, i % 3 === 0);
  bag.done(S);
  const bench = (x, z, ry) => { const g = new THREE.Group(); g.position.set(x, 0, z); g.rotation.y = ry; S.add(g); const w = std({ map: OAK, color: "#C08A5A", roughness: 0.6 }), ir = std({ color: "#2B2F38", metalness: 0.5, roughness: 0.4 }); M(rb(4, 0.2, 1.1, 0.05), w, [0, 1.3, 0], null, g); M(rb(4, 1.0, 0.16, 0.05), w, [0, 2.0, -0.5], [-0.15, 0, 0], g); for (const s of [-1.7, 1.7]) M(rb(0.16, 1.3, 1.1, 0.04), ir, [s, 0.65, 0], null, g); return g; };
  bench(-7.8, -14, 0.5); bench(7.8, -14, -0.5); bench(-9, 2, 1.4);
  for (const [x, z] of [[-3.6, 4], [3.6, -18], [-3.6, -30]]) addLamp(S, x, z, x < 0 ? Math.PI / 2 : -Math.PI / 2);
  // little pond with ducks behind the plaza
  M(new THREE.CircleGeometry(6, 36), std({ color: "#5EB8E0", roughness: 0.1, metalness: 0.2 }), [12, 0.06, -26], [-Math.PI / 2, 0, 0], S, false);
  for (let i = 0; i < 3; i++) { const d = new THREE.Group(); d.position.set(10 + i * 1.8, 0.1, -25 - i); S.add(d); M(new THREE.SphereGeometry(0.4, 12, 8), std({ color: "#FFFFFF" }), [0, 0.3, 0], null, d).scale.set(1, 0.8, 1.4); M(new THREE.SphereGeometry(0.22, 10, 8), std({ color: "#2E7D5B" }), [0, 0.7, 0.4], null, d); M(new THREE.ConeGeometry(0.07, 0.2, 6), std({ color: "#F2A13C" }), [0, 0.68, 0.66], [Math.PI / 2, 0, 0], d); }
  // plinth (grows under the statue) + plaque
  const plinth = new THREE.Group(); plinth.position.set(0, 0, -6); S.add(plinth);
  M(rb(3.4, 1, 3.4, 0.08), STONE, [0, 0.5, 0], null, plinth);
  M(new THREE.PlaneGeometry(2.6, 0.62), basic("#FFFFFF", { map: signTex(["MR. JENKINS", "NEVER LAUGHED"], "#5C4A2A", "#FFD866", 512, 128, 44) }), [0, 0.52, 1.72], null, plinth, false).scale.y = 1;
  const jenk = makeChar({ shirt: "suspenders", pants: "#3E4A5C", skin: "#F0B892", hair: HC.grey, hairStyle: { bang: 1 }, extra: "glasses" }).at(0, 0, -6, 0); S.add(jenk.root);
  const clown = townie(50, HC.orange, { shirt: "stripe#D7263D", pants: "#3D7BC8", hairStyle: { spiky: true } }).at(3.9, 0, -4.4, -0.6); S.add(clown.root);
  M(new THREE.SphereGeometry(0.2, 12, 10), std({ color: "#FF2A2A", roughness: 0.3 }), [0, 0.5, 0.68], null, clown.headGrp);
  const balls = [0, 1, 2].map((i) => M(new THREE.SphereGeometry(0.26, 12, 10), std({ color: [HC.yellow, HC.blue, HC.green][i], roughness: 0.3 }), [0, 0, 0], null, S));
  const kids = [[-5.8, -9.0, 0.9], [-4.2, -11.2, 0.6], [5.4, -10.5, -1.0], [4.0, -12.4, -0.6]].map(([x, z, r], i) => townie(60 + i, NAT[i % 6], { scale: 0.74 }).at(x, 0, z, r));
  const far = [[-9, -14.3, 0.5, 1.3], [-8.4, -13.5, 0.5, 1.3], [1.4, -24, 0, 0], [-1.6, -36, Math.PI, 0]].map(([x, z, r, y], i) => townie(70 + i, NAT[(i + 1) % 6]).at(x, 0, z, r));
  for (const c of [...kids, ...far]) S.add(c.root);
  const pigs = [0, 1, 2, 3, 4].map(() => { const p = pigeon(); S.add(p); return p; });
  return { ...E, plinth, jenk, clown, balls, kids, far, pigs };
}
function buildFair() {
  const E = envFair({ award: "COMEDY NIGHT" }), S = E.S;
  for (const m of S.children) if (m.isMesh && m.geometry.type === "CylinderGeometry" && Math.abs(m.position.x) < 0.01 && Math.abs(m.position.z - 12) < 0.01) m.visible = false;
  const stand = new THREE.Group(); stand.position.set(1.4, 1.2, -6.0); S.add(stand);
  M(new THREE.CylinderGeometry(0.06, 0.06, 3.6, 8), std({ color: "#222", metalness: 0.5 }), [0, 1.8, 0], null, stand); M(new THREE.CylinderGeometry(0.5, 0.55, 0.1, 18), std({ color: "#222" }), [0, 0.05, 0], null, stand);
  M(new THREE.SphereGeometry(0.2, 12, 10), std({ color: "#3A3A3A", metalness: 0.6 }), [0, 3.7, 0.05], null, stand);
  const crowd = [], r = rng(9);
  const rows = [[-1.6, 6], [1.6, 7], [4.8, 7], [8.0, 6]];
  let i = 0;
  for (const [z, n] of rows) for (let k = 0; k < n; k++) {
    const x = -8.2 + (k + 0.5) * (16.4 / n) + (r() - 0.5) * 0.8;
    if (z < 0 && Math.abs(x + 1.3) < 1.3) continue;
    const c = townie(80 + i++, NAT[i % 6], { scale: r() < 0.25 ? 0.78 : 1 }).at(x, 0, z + (r() - 0.5) * 0.6, Math.PI + (r() - 0.5) * 0.3); c.ph = i; S.add(c.root); crowd.push(c);
  }
  const dad = makeChar(DAD).at(-1.3, 0, -1.8, Math.PI + 0.1); S.add(dad.root);
  return { ...E, crowd, dad };
}

export default {
  ACC: { STONE: "r", LAUGH: "g", LAUGHS: "g", EVERYTHING: "g", TERRIBLE: "r", COOKIE: "o", CRUMMY: "o", WHOLE: "c", STREET: "c", JENKINS: "r", NEVER: "r", STATUE: "r", PIGEONS: "c", LOVE: "p", TURN: "c", JOKE: "c", DINOSAUR: "n", DINO: "n", SNORE: "n", "SILENCE": "r", TOWN: "c", EXCEPT: "g", DAD: "g", "DAD'S": "g", LAUGHING: "g", FOLLOW: "c" },
  times: (B, wd, st) => ({
    stoneW: wd(1, 13), laughs: st(2), laughW: wd(2, 2), dad: st(3), terr: wd(3, 3), q: st(4), qW: wd(4, 3), punch: st(5, 0.1), crum: wd(5, 2),
    street: st(6), hard: wd(6, 3), jenk: st(7), nevW: wd(7, 2), statue: st(8, 0.12), now: wd(8, 0), statW: wd(8, 3), pig: st(9), pigW: wd(9, 1),
    turn: st(10), turnW: wd(10, 4), fairW: wd(10, 12), q2: st(11), dinoW: wd(11, 6), snore: st(12, 0.1), snoreW: wd(12, 1), sil: st(13, 0.15), silW: wd(13, 0),
    wave: st(14, 0.12), waveW: wd(14, 3), except: st(15, 0.12), exW: wd(15, 2), laugh: st(16, 0.12), laughW2: wd(16, 2), out: st(17, 0.2),
  }),
  build() { ST = buildStreet(); KI = buildKitchen(); PK = buildPark(); FA = buildFair(); hero = makeChar(CAST.hero); },
  warm: (T) => [0.5, T.dad + 0.3, T.jenk + 0.3, T.turn + 0.3],
  badges: (T) => [[0, "IN THIS TOWN...", C.cream, C.ink], [T.laughs, "LAUGH. ALWAYS.", C.gold, C.ink], [T.dad, "DAD'S JOKES", C.tang, C.ink], [T.street, "THE WHOLE STREET", C.cyan, C.ink], [T.jenk, "MR. JENKINS", "#FF5A4E", C.ink], [T.pig, "HIS NEW FRIENDS", C.cyan, C.ink], [T.turn, "MY TURN", C.gold, C.ink], [T.sil, "...", C.cream, C.ink], [T.wave, "UH OH", "#FF5A4E", C.ink], [T.except, "EXCEPT...", C.gold, C.ink]],
  cuts: (T) => [T.laughs, T.dad, T.punch, T.street, T.jenk, T.pig, T.turn, T.q2, T.snore, T.sil, T.wave, T.except],
  frame(t, T) { if (t < T.dad) return street(t, T); if (t < T.street) return kitchen(t, T); if (t < T.jenk) return street(t, T); if (t < T.turn) return park(t, T); return fair(t, T); },
  overlay(t, T) {
    const bub = (c, dy, s, t0, t1, size = 34) => { if (t >= t0 && t < t1) { const [x, y] = project(c.headGrp, dy); bubble(s, clamp(x, 150, 570), clamp(y, 260, 900), pop(t, t0, 0.3), size); } };
    const has = (c, dy, s, t0, col = C.gold, dx = 0) => { if (t < t0) return; const [x, y] = project(c.headGrp, dy); const k = (t - t0) * 1.3 % 1; hud.globalAlpha = 1 - k; htext(s, clamp(x + dx, 90, 630), y - k * 90, 34, col, { stroke: 8 }); hud.globalAlpha = 1; };
    if (t < T.laughs) { bub(ST.joker, 1.6, "KNOCK KNOCK!", 0.4, T.stoneW - 0.2, 32); if (t >= T.stoneW) { const [x, y] = project(ST.grump.headGrp, 0.5); burst(x, y, "#C9C5BB", T.stoneW, t, 14, 140); stamp("STONE.", W / 2, 360, "#C9C5BB", pop(t, T.stoneW + 0.15, 0.3), -0.06, 66); } }
    if (t >= T.laughs && t < T.dad) { [ST.joker, ...ST.ring].forEach((c, i) => has(c, 1.4, i % 2 ? "HA HA!" : "HAHA", T.laughs + 0.1 * i, i % 3 ? C.gold : C.cream)); if (t >= T.laughW) tagAt(ST.grump.headGrp, 0.6, "LESSON LEARNED", T.laughW, t, "#C9C5BB", -150, -60, 24); }
    if (t >= T.dad && t < T.q) { if (t >= T.terr) stamp("TERRIBLE", W / 2, 380, "#FF5A4E", pop(t, T.terr, 0.3), -0.06, 62, C.cream); }
    if (t >= T.q && t < T.street) bub(KI.dad, 1.7, t < T.punch ? "WHY DID THE COOKIE\nGO TO THE DOCTOR?" : "IT FELT\nCRUMMY!", T.q + 0.1, T.street, 32);
    if (t >= T.crum + 0.45 && t < T.street) { bub(KI.mom, 1.5, "HA...HA...", T.crum + 0.45, T.street, 28); has(hero, 1.2, "HA. HA.", T.crum + 0.6, C.cream, 40); }
    if (t >= T.street && t < T.jenk) { ST.wins.forEach((o, i) => { if (t < T.street + 0.15 * i) return; const [x, y] = project(o, 0), k = (t - T.street - 0.15 * i) * 0.9 % 1; hud.globalAlpha = 1 - k * 0.8; htext(["HA HA HA!", "HAHAHA", "HA!", "HAHA!"][i], clamp(x + k * 60, 110, 610), y - k * 120, 40 + (i % 2) * 10, [C.gold, C.cream, C.cyan, C.tang][i], { stroke: 9 }); hud.globalAlpha = 1; }); if (t >= T.hard) stamp("SO LOUD.", W / 2, 360, C.cyan, pop(t, T.hard, 0.3), -0.05, 50); }
    if (t >= T.jenk && t < T.statue) { bub(PK.clown, 1.5, "HONK HONK!", T.jenk + 0.2, T.statue, 32); if (t >= T.nevW) tagAt(PK.jenk.headGrp, 0.8, "NEVER LAUGHED", T.nevW, t, "#FF5A4E", -150, -90, 24); }
    if (t >= T.statue && t < T.pig) { if (t >= T.now) { const [x, y] = project(PK.jenk.headGrp, 0.5); burst(x, y, "#C9C5BB", T.now, t, 16, 170); } if (t >= T.statW) stamp("STATUE", W / 2, 360, "#C9C5BB", pop(t, T.statW, 0.3), -0.05, 66); }
    if (t >= T.pigW && t < T.turn) { tagAt(PK.pigs[0], 0.4, "COO!", T.pigW + 0.4, t, C.cyan, 130, -70, 26); hearts(T.pigW + 0.3, T.turn, t); }
    if (t >= T.turn && t < T.q2 && t >= T.fairW) tagAt(hero.headGrp, 0.8, "ME", T.fairW, t, C.gold, -130, -80, 28);
    if (t >= T.q2 && t < T.sil) bub(hero, 1.7, t < T.snore ? "WHAT DO YOU CALL A\nSLEEPING DINOSAUR?" : "A DINO-\nSNORE!", T.q2 + 0.1, T.sil, 32);
    if (t >= T.snoreW && t < T.sil) { const [x, y] = project(hero.headGrp, 1.0); htext("Z", x + 110 + Math.sin(t * 3) * 10, y - 140 - ((t * 60) % 60), 54, C.cyan, { stroke: 8 }); }
    if (t >= T.sil && t < T.wave) { if (t >= T.silW) stamp("...", W / 2, 400, C.cream, pop(t, T.silW, 0.3), 0, 90); htext("chirp", 560, 560 + Math.sin(t * 9) * 8, 26, C.cream, { stroke: 6 }); }
    if (t >= T.wave && t < T.except && t >= T.waveW + 0.4) stamp("WHOLE TOWN: STONE", W / 2, 360, "#C9C5BB", pop(t, T.waveW + 0.4, 0.3), -0.05, 46);
    if (t >= T.except && t < T.out) { [0, 1, 2].forEach((i) => has(FA.dad, 1.3, ["HAHAHA!", "HA HA HA!", "DINO-SNORE!!"][i], T.except + 0.3 * i, [C.gold, C.cream, C.tang][i], (i - 1) * 70)); }
  },
  cues: (T) => [
    [0, "birds", 0.8, 0, T.dad], ...[T.laughs, T.dad, T.street, T.jenk, T.pig, T.turn, T.q2, T.wave, T.except].map((c) => [c - 0.12, "whoosh", 0.3]), [T.out - 0.1, "whoosh_big", 0.35],
    [0.5, "pop", 0.25, 0, 800], [T.stoneW, "stone", 0.7], [T.stoneW + 0.15, "boom", 0.35],
    [T.laughs + 0.05, "laugh", 0.45, -0.3, [190, 6, 6.4]], [T.laughs + 0.2, "laugh", 0.4, 0.3, [240, 7, 7.2]], [T.laughs + 0.45, "laugh", 0.35, 0, [150, 5, 5.6]],
    [T.terr, "buzz", 0.3], [T.qW, "pop", 0.3], [T.crum, "thump", 0.5, 0, 110], [T.crum + 0.12, "tick", 0.4, 0, 3200], [T.crum + 0.5, "laugh", 0.3, -0.2, [230, 3, 3.4]], [T.crum + 0.7, "laugh", 0.28, 0.2, [280, 2, 3.0]],
    [T.street + 0.05, "laugh", 0.5, -0.4, [170, 8, 6.4]], [T.street + 0.25, "laugh", 0.45, -0.2, [250, 8, 7.0]], [T.street + 0.5, "laugh", 0.4, 0.1, [140, 7, 5.5]], [T.hard + 0.3, "laugh", 0.3, 0.4, [210, 6, 6.6]],
    [T.jenk + 0.2, "honk", 0.4], [T.jenk + 0.7, "honk", 0.35], [T.nevW, "buzz", 0.3], [T.now, "stone", 0.7], [T.now + 0.2, "rise", 0.5, 0, T.now + 0.9], [T.statW, "boom", 0.35],
    [T.pigW - 0.3, "whoosh", 0.25], ...[0, 1, 2, 3, 4].map((i) => [T.pigW - 0.1 + i * 0.22, "chirp", 0.3, (i - 2) * 0.2]), [T.pigW + 0.5, "sparkle", 0.25],
    [T.turn, "applause", 0.6, 0, T.q2 - 0.2], [T.dinoW, "pop", 0.25], [T.snoreW, "thump", 0.5, 0, 110], [T.snoreW + 0.12, "tick", 0.45, 0, 3200], [T.snoreW + 0.4, "snore", 0.35],
    ...[0, 1, 2, 3, 4, 5].map((i) => [T.sil + 0.25 + i * 0.42, "chirp", 0.25, 0.4]), [T.silW + 0.4, "wobble", 0.2],
    ...[0, 1, 2, 3, 4, 5, 6].map((i) => [T.waveW + i * 0.2, "stone", 0.45, -0.6 + i * 0.2]), [T.waveW + 0.4, "boom", 0.45],
    [T.except + 0.1, "laugh", 0.6, 0, [175, 10, 6.6]], [T.laughW2, "laugh", 0.6, 0, [200, 12, 7.2]], [T.laughW2 + 1.2, "laugh", 0.45, 0, [160, 6, 6.0]],
    ...[0, 1, 2].map((i) => [T.out + 0.25 + i * 0.25, "pop", 0.4, 0, 700 + 250 * i]),
  ],
};

function street(t, T) {
  const S = ST.S; S.add(hero.root); hero.root.visible = false;
  const { joker, ring, grump, walkers, neigh } = ST;
  let focus = V(0, 0, -30);
  if (t < T.laughs) shot(t, 0, T.laughs, V(-1.5, 10.5, -14.0), V(-1.2, 7.2, -20.5), V(0.4, 2.8, -33), V(1.2, 3.4, -32.5));
  else if (t < T.dad) shot(t, T.laughs, T.dad, V(-3.8, 6.4, -21.2), V(-3.0, 6.0, -22.8), V(0.4, 3.2, -33.4));
  else { shot(t, T.street, T.jenk, V(5.2, 7.0, 14.5), V(4.4, 7.4, 12.6), V(-9.0, 5.0, -0.5), V(-9.5, 5.6, -1.0)); focus = V(-8, 0, 0); }
  follow(ST.sun, focus);
  const grumpK = t < T.street ? lin(t, T.stoneW, T.stoneW + 0.55) : 1; petrify(grump, grumpK);
  grump.pose(crossed); if (!grump.stoned) grump.setFace(t >= T.stoneW ? "shocked" : "locked_in");
  if (t < T.laughs) { joker.pose({ rz: 0.3 + Math.sin(t * 3) * 0.1, rx: -0.9, lx: 0.1 }); joker.setFace("happy"); ring.forEach((c, i) => { if (t > T.stoneW + 0.2) { c.pose({ lx: -0.4, rx: -0.4, lz: -0.6, rz: 0.6 }); c.setFace("shocked"); } else { c.pose({}); c.setFace(i % 2 ? "smirk" : "neutral"); } idle(c, t, i); }); }
  else { [joker, ...ring].forEach((c, i) => { laughPose(c, t, i * 1.3, 1); }); }
  walkers.forEach((c, i) => { if (t >= T.laughs && t < T.dad) laughPose(c, t, i, 0.6); else { c.pose({}); c.setFace("neutral"); } idle(c, t, i); });
  neigh.forEach((c, i) => { if (t >= T.street + 0.4 * (i + 1)) laughPose(c, t, i * 2, 0.8); else { c.pose({ hx: -0.2 }); c.setFace("smirk"); } });
  ST.dog.position.set(-7.0, 0.3, 6.2); ST.dog.rotation.y = -0.8; ST.dogTail.rotation.z = Math.sin(t * 14) * 0.5;
  R.render(S, cam);
}
function kitchen(t, T) {
  const { dad, mom, ck } = KI; KI.S.add(hero.root); hero.root.visible = true;
  hero.at(2.6, 0, 1.9, -0.6);
  if (t < T.q) shot(t, T.dad, T.q, V(1.8, 6.2, 12.8), V(1.2, 5.4, 10.4), V(-0.6, 3.9, -0.6));
  else if (t < T.punch) shot(t, T.q, T.punch, V(-0.2, 5.2, 7.4), V(-0.4, 5.1, 6.6), V(-1.0, 4.6, -1.8));
  else shot(t, T.punch, T.street, V(1.6, 5.4, 9.6), V(1.2, 5.3, 8.6), V(-1.0, 4.2, -0.8));
  const punch = t >= T.crum;
  dad.pose(t < T.q ? { rz: 0.4, rx: -0.6, hx: 0.05 } : punch ? { lx: -2.3, rx: -2.3, lz: -0.3, rz: 0.3, hx: -0.15 } : { lx: -1.25 - Math.sin(t * 5) * 0.15, lz: -0.2, rx: -0.2 });
  dad.setFace(punch ? "happy" : "smirk"); idle(dad, t);
  ck.visible = t >= T.q; ck.position.set(punch ? -1.0 : -2.7, punch ? 6.4 : 4.3, punch ? -1.0 : -0.9); ck.rotation.set(0, 0, t * (punch ? 2 : 0.6));
  const forced = t >= T.crum + 0.4;
  mom.pose(forced ? { lx: -0.6, rx: -0.6, lz: 0.3, rz: -0.3, hx: -0.1 } : {}); mom.setFace(t < T.terr ? "happy" : forced ? "smirk" : "worried"); idle(mom, t, 1);
  hero.pose(forced ? { lx: -0.5, rx: -0.5, hx: -0.1 } : {}); hero.setFace(t < T.terr ? "neutral" : forced ? "smirk" : "worried"); idle(hero, t, 2);
  R.render(KI.S, cam);
}
function park(t, T) {
  const { plinth, jenk, clown, balls, kids, far, pigs } = PK; PK.S.add(hero.root); hero.root.visible = false;
  const rise = t >= T.statue ? ease(lin(t, T.now + 0.6, T.now + 1.3)) : 0;
  plinth.scale.y = Math.max(0.001, rise * 1.6); plinth.visible = rise > 0; jenk.root.position.y = rise * 1.6;
  petrify(jenk, t >= T.statue ? lin(t, T.now, T.now + 0.6) : 0);
  jenk.pose(crossed); if (!jenk.stoned) jenk.setFace(t >= T.now ? "shocked" : "locked_in"); else jenk.headGrp.rotation.set(0, 0, 0);
  if (t < T.statue) shot(t, T.jenk, T.statue, V(1.8, 5.2, 4.8), V(1.4, 5.0, 3.4), V(1.4, 3.6, -5.2));
  else if (t < T.pig) shot(t, T.statue, T.pig, V(0.6, 6.0, 6.4), V(0.6, 7.4, 10.8), V(0, 4.6, -6), V(0, 5.0, -7));
  else shot(t, T.pig, T.turn, V(-2.6, 7.6, 3.2), V(-2.0, 7.4, 2.2), V(0, 6.0, -6));
  follow(PK.sun, V(0, 0, -6));
  // clown juggles (then stops, stunned)
  const stunned = t >= T.now + 0.3; clown.root.visible = t < T.pig + 0.2;
  clown.pose(stunned ? { lx: -0.4, rx: -0.4, lz: -0.6, rz: 0.6 } : { lx: -1.2 + Math.sin(t * 8) * 0.25, rx: -1.2 - Math.sin(t * 8) * 0.25 }); clown.setFace(stunned ? "shocked" : "happy"); idle(clown, t);
  const cp = clown.root.position; balls.forEach((b, i) => { const a = t * 6 + (i * Math.PI * 2) / 3; if (stunned) { const k = lin(t, T.now + 0.3, T.now + 0.8); b.position.set(cp.x + Math.cos(i * 2) * 1.2 * k, Math.max(0.26, 4.8 - k * 6), cp.z + 1.0 + Math.sin(i * 2) * 0.8 * k); } else b.position.set(cp.x + Math.cos(a) * 0.9 - 0.3, 4.9 + Math.abs(Math.sin(a)) * 1.4, cp.z + 1.1); b.visible = clown.root.visible; });
  // pigeons fly in and settle on him
  const spots = [[0, 5.95, 0], [-1.45, 5.1, 0.2], [1.45, 5.1, 0.2], [-0.5, 3.15, 1.05], [0.55, 3.15, 1.05]];
  pigs.forEach((p, i) => { const t0 = T.pigW - 0.2 + i * 0.22, k = ease(lin(t, t0, t0 + 0.7)); p.visible = t >= t0; const end = V(spots[i][0], spots[i][1] + rise * 1.6, -6 + spots[i][2]); const start = V((i - 2) * 6, 16, 6); p.position.copy(vmix(start, end, k)); p.position.y += Math.sin(k * Math.PI) * 2; p.rotation.y = k < 1 ? Math.atan2(end.x - start.x, end.z - start.z) : (i - 2) * 0.4 + Math.sin(t * 2 + i) * 0.2; p.flap(t, 1 - k); p.scale.setScalar(1); });
  kids.forEach((c, i) => { if (t >= T.pigW) laughPose(c, t, i, 0.5); else { c.pose(i % 2 ? { rz: 2.4 } : {}); c.setFace("happy"); } idle(c, t, i); });
  far.forEach((c, i) => { c.pose({}); c.setFace("neutral"); if (i >= 2) { c.walk(t, 7, i, 0.4); } idle(c, t, i); });
  R.render(PK.S, cam);
}
function fair(t, T) {
  const { crowd, dad } = FA; FA.S.add(hero.root); hero.root.visible = true;
  // hero walks on, then at the mic
  const wk = lin(t, T.turn, T.turnW + 0.6), x = mix(-6.0, 1.4, ease(wk));
  hero.at(x, 1.2, -6.9, wk < 1 ? Math.PI / 2 : 0);
  if (wk < 1 && t >= T.turn) { hero.walk(t, 9, 0, 0.5); hero.root.position.y += 1.2; }
  else if (t < T.snore) hero.pose({ rx: -0.9, rz: 0.1, lz: -0.3 });
  else if (t < T.sil) hero.pose({ lx: -1.5, rx: -1.5, lz: -0.5, rz: 0.5 });
  else if (t < T.except) hero.pose({ lx: -0.2, rx: -0.2 });
  else hero.pose({ rz: 2.6 + Math.sin(t * 9) * 0.3 });
  hero.setFace(t < T.snore ? "smirk" : t < T.silW ? "happy" : t < T.wave ? "worried" : t < T.except ? "shocked" : "happy"); idle(hero, t);
  // cameras
  if (t < T.q2) shot(t, T.turn, T.q2, V(0, 13.5, 22), V(0, 11.0, 17), V(-1.0, 4.4, -7), V(0.6, 4.8, -7));
  else if (t < T.snore) shot(t, T.q2, T.snore, V(3.2, 6.0, -2.6), V(3.0, 5.9, -3.2), V(1.4, 5.0, -6.9));
  else if (t < T.sil) shot(t, T.snore, T.sil, V(2.6, 5.8, -3.4), V(2.4, 5.8, -3.9), V(1.4, 5.2, -6.9));
  else if (t < T.wave) shot(t, T.sil, T.wave, V(-3.6, 8.6, -10.0), V(-3.4, 8.2, -9.4), V(0.4, 3.0, 3.0));
  else if (t < T.except) shot(t, T.wave, T.except, V(-3.4, 10.4, -10.2), V(-3.8, 11.2, -10.8), V(0.6, 2.2, 3.0));
  else if (t < T.laugh) shot(t, T.except, T.laugh, V(-3.6, 5.6, -6.2), V(-3.0, 5.2, -5.2), V(-1.3, 4.3, -1.8));
  else shot(t, T.laugh, T.out, V(-4.4, 6.4, -6.8), V(-5.4, 7.6, -8.4), V(-1.0, 3.8, 0.6));
  follow(FA.sun, V(0, 0, -2));
  // the crowd: cheers, waits, stares, then stone
  crowd.forEach((c, i) => {
    if (t < T.q2) { c.clap(t, c.ph); c.setFace("happy"); }
    else if (t < T.sil) { c.pose({ hx: -0.1 }); c.setFace(i % 3 ? "neutral" : "smirk"); }
    else { c.pose({ hx: 0.05 }); if (!c.stoned) c.setFace(i % 2 ? "neutral" : "worried"); }
    idle(c, t, c.ph);
  });
  stoneWave(crowd, t, T.waveW, 1.4, 18);
  // dad: grins, then can't stop laughing
  if (t < T.wave) { dad.pose(t < T.q2 ? { lx: -1.25, rx: -1.25, lz: -0.35, rz: 0.35 } : {}); dad.setFace(t >= T.snoreW ? "happy" : "smirk"); }
  else { const b = Math.abs(Math.sin(t * 10)); dad.pose({ lx: -0.7 - b * 0.5, rx: -0.3 - b * 0.3, lz: 0.5, rz: -0.3, hx: -0.35 - b * 0.15 }); dad.setFace(t >= T.laughW2 ? "crying" : "happy"); dad.root.position.y = b * 0.25; }
  idle(dad, t);
  FA.wheel.rotation.z = t * 0.12; FA.gondolas.forEach((g) => (g.rotation.z = -t * 0.12));
  R.render(FA.S, cam);
}
