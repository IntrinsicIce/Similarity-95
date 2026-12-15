// "In this town, your shadow does what you actually want to do." (Coral Corp reel)
// Shadows are flattened black copies of each character lying on the ground, posed on their own;
// those characters cast no real shadow, so the fake one is the only one you see.
const NAT = ["#7A4A26", "#1C1418", "#E8C25A", "#B5651D", "#3A2418", "#C9A27A"];
const SHM = new THREE.MeshBasicMaterial({ color: window.DBG ? "#FF0000" : "#05060E", transparent: true, opacity: window.DBG ? 1 : 0.76, depthWrite: false });
let ST, SC, KI, hero, girl;

function shadowOf(c, S, yaw0 = 0.25) {
  const sc = makeChar({ ...c.o, hat: false, extra: "" }), s = c.o.scale || 1;
  sc.root.traverse((m) => { if (m.isMesh) { m.material = SHM; m.castShadow = false; m.receiveShadow = false; m.renderOrder = 1; } });
  c.root.traverse((m) => { if (m.isMesh) m.castShadow = false; });
  const yaw = new THREE.Group(), flat = new THREE.Group(); yaw.add(flat); flat.add(sc.root); flat.rotation.x = Math.PI / 2; sc.root.scale.set(s * 1.05, s * 1.3, s * 0.02); S.add(yaw);
  const sh = { sc, yaw, c, yaw0, place(lift = 0.045) { yaw.position.set(c.root.position.x, c.root.position.y + lift, c.root.position.z); yaw.rotation.y = sh.yaw0; } };
  return sh;
}
function makeDog(S) {
  const dog = new THREE.Group(); S.add(dog); const fur = std({ color: "#C8894A", roughness: 0.8 }), dark = std({ color: "#5A3A22", roughness: 0.8 });
  M(rb(0.9, 0.8, 1.7, 0.2), fur, [0, 1.1, 0], null, dog); const head = new THREE.Group(); head.position.set(0, 1.75, 0.95); dog.add(head);
  M(rb(0.8, 0.8, 0.8, 0.2), fur, [0, 0, 0], null, head); M(rb(0.5, 0.36, 0.4, 0.12), std({ color: "#E8C49A" }), [0, -0.15, 0.47], null, head);
  M(new THREE.SphereGeometry(0.1, 8, 6), basic("#111"), [0, -0.03, 0.69], null, head); for (const s of [-1, 1]) { M(rb(0.18, 0.5, 0.3, 0.06), dark, [s * 0.42, 0.15, -0.1], null, head); M(new THREE.SphereGeometry(0.08, 8, 6), basic("#111"), [s * 0.2, 0.2, 0.41], null, head, false); }
  for (const [x, z] of [[-0.3, 0.6], [0.3, 0.6], [-0.3, -0.6], [0.3, -0.6]]) M(rb(0.24, 0.8, 0.24, 0.06), fur, [x, 0.4, z], null, dog);
  const tail = M(rb(0.14, 0.7, 0.14, 0.05), dark, [0, 1.5, -0.9], null, dog);
  return { dog, head, tail };
}
function paperStack(g) { for (let i = 0; i < 6; i++) M(rb(1.0, 0.05, 1.3, 0.02), std({ color: i % 2 ? "#FFFFFF" : "#F4F1E8" }), [(i % 2) * 0.05, i * 0.07, 0], [0, i * 0.08, 0], g); }

function buildStreetSet() {
  const E = envStreet(), S = E.S;
  const nb = townie(3, NAT[3], { shirt: "flannel", pants: "denim", cap: "#2E6A5A" }).at(-10.4, 0, -24.5, 0); S.add(nb.root);
  const mower = new THREE.Group(); S.add(mower);
  M(rb(1.4, 0.6, 1.6, 0.15), std({ color: "#D7263D", roughness: 0.4 }), [0, 0.55, 0], null, mower);
  for (const [x, z] of [[-0.7, 0.6], [0.7, 0.6], [-0.7, -0.6], [0.7, -0.6]]) M(new THREE.CylinderGeometry(0.28, 0.28, 0.18, 14), std({ color: "#222" }), [x, 0.28, z], [0, 0, Math.PI / 2], mower);
  for (const s of [-1, 1]) M(new THREE.CylinderGeometry(0.05, 0.05, 2.0, 6), std({ color: "#888", metalness: 0.7 }), [s * 0.55, 1.4, -1.25], [-0.8, 0, 0], mower);
  M(new THREE.CylinderGeometry(0.06, 0.06, 1.2, 6), std({ color: "#222" }), [0, 2.1, -1.9], [0, 0, Math.PI / 2], mower);
  girl = townie(7, "#1C1418", { shirt: "tee#F25C9B", pants: "#3E4A5C", skin: SKINS[3], hairStyle: { bang: -1, long: true, pony: true } }).at(7.3, 0.3, -37.0, 0); S.add(girl.root);
  hero = makeChar(CAST.hero); S.add(hero.root);
  const boxes = new THREE.Group(); boxes.position.set(10.9, 0, -40.2); S.add(boxes);
  const box = std({ color: "#C8965A", roughness: 0.8 }); [[0, 0.6, 0, 1.2], [1.3, 0.5, 0.2, 1.0], [0.4, 1.7, 0.1, 1.0], [-0.1, 0.45, 1.3, 0.9]].forEach(([x, y, z, s]) => { M(rb(s * 1.2, s, s, 0.05), box, [x, y, z], [0, x, 0], boxes); M(new THREE.PlaneGeometry(s * 1.2, 0.15), std({ color: "#B88A40" }), [x, y + s / 2 + 0.01, z], [-Math.PI / 2, 0, x], boxes, false); });
  const van = new THREE.Group(); van.position.set(-3.9, 0, -45.5); van.visible = false; S.add(van);
  M(rb(3.0, 3.6, 7.0, 0.2), std({ color: "#F8F3EA", roughness: 0.5 }), [0, 2.3, 0], null, van); M(rb(2.9, 2.2, 2.2, 0.25), std({ color: "#3D7BC8", roughness: 0.4 }), [0, 1.7, 4.4], null, van);
  M(new THREE.PlaneGeometry(6.0, 1.2), basic("#FFFFFF", { map: signTex(["MOVING DAY"], "#3D7BC8", "#FFF8F2", 640, 128, 80) }), [-1.52, 2.6, 0], [0, -Math.PI / 2, 0], van, false);
  for (const z of [-2.4, 2.4, 4.6]) for (const s of [-1, 1]) M(new THREE.CylinderGeometry(0.55, 0.55, 0.4, 16), std({ color: "#222" }), [s * 1.45, 0.55, z], [0, 0, Math.PI / 2], van);
  const spots = [[-7.2, -58.5], [-4.3, -58.9], [-1.4, -58.4], [1.5, -58.8], [4.4, -58.5], [7.3, -58.9], [-5.8, -66], [-2.9, -66.4], [0.1, -66], [3.0, -66.3]];
  const crowd = spots.map(([x, z], i) => { const c = townie(30 + i, NAT[i % 6], { shirt: ["tee#3D9BFF", "tee#FFB13D", "stripe#5B4BD6", "tee#22B8A8", "suit", "tee#E2574C", "stripe#2E7D5B", "tee#F25C9B", "cardigan", "tee#7A4FD6"][i], scale: i % 4 === 3 ? 0.78 : 1 }).at(x, 0.02, z, 0); c.ph = i; S.add(c.root); return c; });
  const shs = { nb: shadowOf(nb, S, Math.PI / 2 - 0.15), girl: shadowOf(girl, S, -Math.PI / 2 - 0.25), hero: shadowOf(hero, S, -Math.PI / 2 + 0.25), crowd: crowd.map((c) => shadowOf(c, S, 0.12)) };
  return { ...E, nb, mower, crowd, shs };
}
function buildSchoolSet() {
  const E = envSchool(), S = E.S;
  const tch = makeChar(CAST.teacher).at(1.5, 0.03, -4.5, 0.2); S.add(tch.root); tch.setHair("#3A2418");
  const st = held(tch, 3.0, 1.2); paperStack(st);
  const papers = Array.from({ length: 10 }, () => { const m = M(new THREE.PlaneGeometry(0.9, 1.15), SHM, [0, 0.06, 0], [-Math.PI / 2, 0, 0], S, false); m.renderOrder = 1; return m; });
  const kids = [[HC.yellow, -6, -1.5], [HC.blue, -4, 3.2], [HC.green, 8.5, 1.0], [HC.orange, 6.4, 4.4]].map(([h, x, z], i) => { const c = townie(70 + i, NAT[i], { scale: 0.76 }).at(x, 0.03, z); face(c, 1.5, -4.5); S.add(c.root); return c; });
  return { ...E, tch, st, papers, kids, sh: shadowOf(tch, S, 1.3) };
}
function buildKitchenSet() {
  const E = envKitchen(), S = E.S;
  const gran = makeChar({ shirt: "cardigan", pants: "#5A4A6A", skin: "#FFDCC0", hair: "#DADADF", hairStyle: { bang: -1, long: true, bun: true }, extra: "glasses" }).at(3.4, 0, 0.6, -Math.PI / 2 + 0.35); S.add(gran.root);
  const plate = held(gran, 3.05, 1.2);
  M(new THREE.CylinderGeometry(0.75, 0.6, 0.08, 28), std({ color: "#FFFFFF", roughness: 0.2 }), [0, 0, 0], null, plate);
  for (let i = 0; i < 6; i++) M(new THREE.SphereGeometry(0.28, 10, 8), std({ color: i % 2 ? "#7FA03A" : "#5E7A26", roughness: 0.3 }), [Math.cos(i) * 0.3, 0.15, Math.sin(i * 2) * 0.3], null, plate).scale.y = 0.6;
  const D = makeDog(S); D.dog.position.set(5.6, 0, 6.2); D.dog.rotation.y = -2.2;
  const dogSh = D.dog.clone(); dogSh.traverse((m) => { if (m.isMesh) { m.material = SHM; m.castShadow = false; m.renderOrder = 1; } }); D.dog.traverse((m) => { if (m.isMesh) m.castShadow = false; });
  const dsf = new THREE.Group(); dsf.position.set(5.6, 0.04, 6.2); dsf.rotation.y = 0.5; S.add(dsf); const df = new THREE.Group(); df.rotation.x = Math.PI / 2; dsf.add(df); df.add(dogSh); dogSh.position.set(0, 0, 0); dogSh.rotation.set(0, 0, 0); dogSh.scale.set(1, 1.1, 0.02);
  const food = M(new THREE.CircleGeometry(0.4, 16), SHM, [0, 0.05, 0], [-Math.PI / 2, 0, 0], S, false); food.renderOrder = 1;
  const fl = S.children.find((m) => m.geometry && m.geometry.parameters && m.geometry.parameters.width === 20 && m.geometry.parameters.height === 16); fl.material = std({ map: ctex(256, 256, (g, w, h) => { for (let i = 0; i < 4; i++) for (let j = 0; j < 4; j++) { g.fillStyle = (i + j) % 2 ? "#E9D9BE" : "#FBF6EC"; g.fillRect(i * 64, j * 64, 64, 64); } }, [4, 3]), roughness: 0.4 });
  return { S, gran, plate, D, food, sh: shadowOf(gran, S, 0.37) };
}

export default {
  ACC: { SHADOW: "v", NAP: "c", HOMEWORK: "g", AIR: "c", COOKING: "n", DOG: "o", FEEL: "r", GIRL: "p", MAYBE: "p", BACKFLIP: "g", COOL: "c", FAINTED: "r", FOLLOW: "c", ACTUALLY: "g", REALLY: "g" },
  times: (B, wd, st) => ({
    nb: st(2), mow: wd(2, 5), nap: st(3), napW: wd(3, 5), tch: st(4), grade: wd(4, 5), thr: st(5), thrW: wd(5, 3),
    gran: st(6), cook: wd(6, 6), feed: st(7), feedW: wd(7, 3), dogW: wd(7, 7), all: st(8), hide: wd(8, 6),
    girl: st(9), girlW: wd(9, 3), walk: st(10), ask: wd(10, 4), maybe: st(11), mW: wd(11, 2), flip: st(12), flipW: wd(12, 4),
    cool: st(13), coolW: wd(13, 2), faint: st(14), fW: wd(14, 2), out: st(15, 0.2),
  }),
  build() { R.shadowMap.enabled = false; ST = buildStreetSet(); SC = buildSchoolSet(); KI = buildKitchenSet(); },
  warm: (T) => [0.5, T.tch + 0.3, T.gran + 0.3, T.girl + 0.3],
  badges: (T) => [[0, "IN THIS TOWN...", C.cream, C.ink], [T.nb, "MY NEIGHBOUR", "#6DEE7E", C.ink], [T.nap, "HIS SHADOW", "#B78CFF", C.ink], [T.tch, "MY TEACHER", C.cyan, C.ink], [T.thr, "HER SHADOW", "#B78CFF", C.ink], [T.gran, "GRANDMA", C.tang, C.ink], [T.feed, "HER SHADOW", "#B78CFF", C.ink], [T.all, "NO SECRETS HERE", C.gold, C.ink], [T.girl, "THE NEW GIRL", "#FF7AC0", C.ink], [T.flip, "HER SHADOW", "#B78CFF", C.ink], [T.cool, "PLAY IT COOL", C.cyan, C.ink], [T.faint, "MY SHADOW", "#B78CFF", C.ink]],
  cuts: (T) => [T.nb, T.nap, T.tch, T.gran, T.all, T.girl, T.flip, T.faint],
  frame(t, T) {
    if (t < T.tch || t >= T.all) return street(t, T);
    if (t < T.gran) return school(t, T);
    return kitchen(t, T);
  },
  overlay(t, T) {
    const bub = (c, dy, s, t0, t1, size = 36) => { if (t >= t0 && t < t1) { const [x, y] = project(c.headGrp, dy); bubble(s, x, y, pop(t, t0, 0.3), size); } };
    const sTag = (sh, label, t0, t1, col = "#B78CFF", dx = 170, ddy = -80) => { if (t >= t0 && t < t1) tagAt(sh.sc.headGrp, 0.6, label, t0, t, col, dx, ddy, 28); };
    if (t < T.nb) for (const [k, i] of [[0, 1], [1, 4], [2, 8]]) if (t >= 1.2 + k * 0.25) { const [x, y] = project(ST.shs.crowd[i].sc.headGrp, 0.6); pill(["WHEE!", "LOL", "YAY"][k], clamp(x, 110, 610), clamp(y, 260, 900), C.cream, C.ink, 24, pop(t, 1.2 + k * 0.25, 0.25)); }
    bub(ST.nb, 1.7, "I LOVE\nMOWING!", T.nb + 0.2, T.nap); sTag(ST.shs.nb, "HIS SHADOW", T.nap, T.tch, "#B78CFF", 150, -120);
    if (t >= T.napW && t < T.tch) { const [x, y] = project(ST.shs.nb.sc.headGrp, 0.3); for (let i = 0; i < 3; i++) { const k = ((t - T.napW) * 0.8 + i / 3) % 1; htext("Z", x + 30 + k * 60 + i * 6, y - 40 - k * 120, 34 + i * 8, C.cream, { stroke: 8 }); } }
    bub(SC.tch, 1.7, "I LOVE\nGRADING!", T.tch + 0.2, T.thr); sTag(SC.sh, "HER SHADOW", T.thr, T.gran, "#B78CFF", -170, -40);
    bub(KI.gran, 1.7, "DELICIOUS,\nDEAR!", T.gran + 0.25, T.feed); sTag(KI.sh, "HER SHADOW", T.feed, T.all, "#B78CFF", -170, 60);
    if (t >= T.dogW && t < T.all) { const [x, y] = project(KI.D.head, 0.6); hudStar(x, y - 30, 18 * pop(t, T.dogW, 0.3), C.gold); pill("NOM", clamp(x + 70, 110, 610), y - 60, C.gold, C.ink, 24, pop(t, T.dogW, 0.3)); }
    if (t >= T.hide && t < T.girl) stamp("NO SECRETS", W / 2, 360, C.gold, pop(t, T.hide, 0.3), -0.05, 58);
    if (t >= T.girlW && t < T.walk) tagAt(girl.headGrp, 1.4, "NEW GIRL", T.girlW, t, "#FF7AC0", -150, -90);
    bub(hero, 1.5, "WANNA\nHANG OUT?", T.ask - 0.1, T.maybe); bub(girl, 1.5, "MAYBE.", T.mW - 0.1, T.flip, 42);
    sTag(ST.shs.girl, "HER SHADOW", T.flip + 0.1, T.cool, "#FF7AC0", 150, -120); if (t >= T.flipW && t < T.cool) { const [x, y] = project(ST.shs.girl.sc.headGrp, 0.3); burst(x, y, "#FF7AC0", T.flipW, t, 12, 150); stamp("BACKFLIP!", W / 2, 340, "#FF7AC0", pop(t, T.flipW, 0.3), -0.07, 58); }
    bub(hero, 1.5, "COOL.", T.coolW - 0.05, T.faint, 44);
    if (t >= T.faint) { sTag(ST.shs.hero, "MY SHADOW", T.faint + 0.05, T.out, "#B78CFF", -160, -110); if (t >= T.fW) { const [x, y] = project(ST.shs.hero.sc.headGrp, 0.2); for (let i = 0; i < 4; i++) { const a = (t - T.fW) * 5 + (i * Math.PI) / 2; hudStar(x + Math.cos(a) * 42, y - 20 + Math.sin(a) * 16, 13, C.gold); } stamp("FAINTED", W / 2, 360, C.red, pop(t, T.fW, 0.3), 0.06, 66, C.cream); } }
  },
  cues: (T) => [
    [0, "birds", 1, 0, T.tch], [T.tch, "birds", 0.8, 0, T.gran], [T.all, "birds", 1, 0, T.end],
    ...[T.nb, T.nap, T.tch, T.gran, T.all, T.girl, T.flip, T.faint].map((c) => [c - 0.12, "whoosh", 0.3]), [T.out - 0.1, "whoosh_big", 0.35],
    ...[0, 1, 2].map((k) => [1.2 + k * 0.25, "pop", 0.25, (k - 1) * 0.5, 600 + k * 150]), [T.nb + 0.2, "pop", 0.3], [T.mow, "wobble", 0.2], [T.napW, "snore", 0.5],
    [T.tch + 0.2, "pop", 0.3], [T.thrW, "whoosh", 0.35], ...Array.from({ length: 6 }, (_, i) => [T.thrW + 0.05 + i * 0.07, "pop", 0.18, (i % 2 ? 0.4 : -0.4), 900 + i * 80]),
    [T.gran + 0.25, "pop", 0.3], [T.feedW, "whoosh", 0.25], [T.dogW, "bark", 0.4], [T.dogW + 0.25, "crunch", 0.35],
    [T.hide, "boom", 0.5], [T.hide, "chime", 0.3], [T.girlW, "sparkle", 0.3], [T.ask - 0.1, "pop", 0.3], [T.mW - 0.1, "pop", 0.3, 0, 900],
    [T.flipW, "whoosh_big", 0.35], [T.flipW + 0.2, "win", 0.4], [T.coolW - 0.05, "pop", 0.3, 0, 500], [T.fW - 0.05, "whoosh_down", 0.35], [T.fW + 0.15, "boom", 0.6], [T.fW + 0.2, "boing", 0.35],
    ...[0, 1, 2].map((i) => [T.out + 0.25 + i * 0.25, "pop", 0.4, 0, 700 + 250 * i]),
  ],
};

function street(t, T) {
  const { nb, mower, crowd, shs } = ST;
  let focus = V(0, 0, -46);
  if (t >= T.out) shot(t, T.out, T.end, V(0, 12, -42), V(0, 11, -45), V(0, 1, -58));
  else if (t < T.nb) shot(t, 0, T.nb, V(0, 24, -28), V(0, 15, -46), V(0, 0, -56), V(0, 0, -55.5));
  else if (t < T.nap) { shot(t, T.nb, T.nap, V(-3.2, 6.4, -16.8), V(-4.2, 6.0, -18.0), V(-10.3, 2.4, -24.4)); focus = V(-10, 0, -25); }
  else if (t < T.tch) { shot(t, T.nap, T.tch, V(-6.0, 14.0, -18.0), V(-6.6, 13.0, -19.0), V(-7.4, 0.3, -24.6)); focus = V(-8, 0, -25); }
  else if (t < T.girl) shot(t, T.all, T.girl, V(-8, 13, -45), V(8, 13, -45), V(0, 0.3, -56));
  else if (t < T.flip) { shot(t, T.girl, T.flip, V(-0.4, 7.4, -28.4), V(0.4, 7.0, -29.6), V(6.4, 2.2, -35.4)); focus = V(6, 0, -35); }
  else { shot(t, T.flip, T.out, V(5.8, 13.0, -26.8), V(5.6, 12.0, -28.0), V(4.6, 0.5, -35.4)); focus = V(5, 0, -35); }
  follow(ST.sun, focus);
  // neighbour mows with a fake smile; his shadow naps
  const mz = -24.5 + Math.sin(t * 1.4) * 1.0; nb.at(-10.4, 0, mz, 0); nb.walk(t, 7, 0, 0.35); nb.pose({ lx: -0.9, rx: -0.9, leg: Math.sin(t * 7) * 0.35 }); nb.setFace("happy");
  mower.position.set(-10.4, 0, mz + 2.4); mower.rotation.y = Math.PI;
  shs.nb.place(0.34); const n = shs.nb.sc; n.root.rotation.z = 0; n.pose({ lz: -2.7, rz: 2.7, hz: 0.3 }); n.legs[0].rotation.z = 0.25; n.legs[1].rotation.z = -0.05;
  // the crowd: polite people, wild shadows
  crowd.forEach((c, i) => { const happy = t >= T.all; c.pose({ hy: Math.sin(t * 0.7 + c.ph) * 0.15 }); c.setFace(happy ? (i % 2 ? "smirk" : "happy") : "neutral"); idle(c, t, c.ph);
    const s = shs.crowd[i]; s.place(); const k = t * (7 + (i % 3)) + i; s.sc.pose({ lz: -1.6 - Math.sin(k) * 1.2, rz: 1.6 + Math.cos(k) * 1.2 }); s.sc.legs[0].rotation.z = Math.sin(k) * 0.4; s.sc.legs[1].rotation.z = -Math.sin(k) * 0.4; s.sc.root.position.y = Math.abs(Math.sin(k)) * 0.6; s.sc.root.rotation.z = i % 3 === 0 ? k * 0.9 : Math.sin(k) * 0.3; });
  // the new girl and the hero
  const walkK = lin(t, T.walk, T.ask - 0.2), hx = 7.3, hz = mix(-29.0, -33.8, ease(walkK));
  hero.at(hx, 0.3, hz, Math.PI); hero.root.visible = t >= T.walk; if (walkK > 0 && walkK < 1) hero.walk(t, 9, 0, 0.5); else hero.pose({ lx: 0.1, rx: 0.1 });
  hero.setFace(t >= T.coolW ? "smirk" : t >= T.girlW ? "worried" : "neutral"); if (t >= T.coolW) hero.pose({ lx: -0.3, rx: 0.1, lz: -0.6, hz: 0.1 });
  girl.pose({ lx: 0.1, rx: 0.1, hy: t >= T.mW ? -0.25 : 0 }); girl.setFace(t >= T.mW ? "smirk" : "neutral"); idle(girl, t, 2); idle(hero, t);
  shs.girl.place(); const g = shs.girl.sc, fk = lin(t, T.flipW - 0.1, T.flipW + 0.6); g.root.rotation.z = fk > 0 ? -ease(fk) * Math.PI * 2 : 0; g.root.position.y = Math.sin(fk * Math.PI) * 2.2; g.pose(fk > 0 ? { lz: -2.6, rz: 2.6 } : { lx: 0.1, rx: 0.1 });
  if (t >= T.flipW + 0.6 && t < T.faint) { const k2 = t * 9; g.pose({ lz: -2.4 - Math.sin(k2) * 0.4, rz: 2.4 + Math.sin(k2) * 0.4 }); g.root.position.y = Math.abs(Math.sin(k2)) * 0.5; }
  shs.hero.place(); const h = shs.hero.sc, ff = ease(lin(t, T.fW - 0.05, T.fW + 0.4)); h.root.rotation.z = ff * 1.5; h.root.position.x = ff * 1.2; h.pose(ff > 0 ? { lz: -1.3 * ff, rz: 1.3 * ff, hz: 0.5 * ff } : { lx: 0.1, rx: 0.1 }); if (walkK > 0 && walkK < 1) h.walk(t, 9, 0, 0.5);
  R.render(ST.S, cam);
}
function school(t, T) {
  const { tch, papers, kids, sh } = SC;
  if (t < T.thr) shot(t, T.tch, T.thr, V(5.4, 5.6, 5.6), V(4.4, 5.2, 4.2), V(1.4, 3.6, -4.4));
  else shot(t, T.thr, T.gran, V(4.6, 13.0, 6.0), V(4.4, 12.0, 5.2), V(4.8, 0.3, -3.2));
  follow(SC.sun, V(1.5, 0, -3));
  tch.pose({ lx: -1.3, rx: -1.3, lz: -0.1, rz: 0.1, hz: 0.12 }); tch.setFace("happy"); idle(tch, t);
  sh.place(); const s = sh.sc, k = lin(t, T.thrW - 0.15, T.thrW + 0.15);
  if (t < T.thrW - 0.15) s.pose({ lx: -1.3, rx: -1.3 }); else { const w = t * 10; s.pose({ lz: -2.7 + Math.sin(w) * 0.3, rz: 2.7 - Math.sin(w) * 0.3 }); s.root.position.y = Math.abs(Math.sin(w)) * 0.5; }
  const base = V(1.5, 0, -4.5), dir = V(Math.sin(1.3), 0, Math.cos(1.3));
  papers.forEach((p, i) => { const u = t - T.thrW - i * 0.05; if (u < 0) { p.visible = false; return; } p.visible = true; const a = i * 0.7 - 2.8, d = Math.min(1, u * 0.8); const c = base.clone().add(dir.clone().multiplyScalar(6.4)); p.position.set(c.x + Math.sin(a) * (1 + d * 3.4), 0.06 + i * 0.002, c.z + Math.cos(a) * (1 + d * 3.4) * 0.8); p.rotation.z = u * (2 + i % 3); });
  kids.forEach((c, i) => { c.setFace(t >= T.thrW + 0.3 ? "shocked" : "neutral"); idle(c, t, i); });
  R.render(SC.S, cam);
}
function kitchen(t, T) {
  const { gran, D, food, sh } = KI;
  if (t < T.feed) shot(t, T.gran, T.feed, V(1.0, 5.4, 9.4), V(1.6, 5.0, 8.2), V(3.4, 3.8, 0.6));
  else shot(t, T.feed, T.all, V(-0.4, 12.0, 9.6), V(0.2, 11.0, 8.8), V(4.4, 0.3, 3.2));
  gran.pose({ lx: -1.3, rx: -1.0 - Math.max(0, Math.sin(t * 4)) * 0.6, lz: -0.1, rz: 0.1, hz: 0.08 }); gran.setFace("happy"); idle(gran, t);
  sh.place(); const s = sh.sc, k = ease(lin(t, T.feedW - 0.2, T.feedW + 0.3));
  s.pose({ lx: -1.3 * (1 - k), rx: -1.3 * (1 - k), rz: 0.9 * k + Math.sin(t * 6) * 0.08 * k, lz: -0.2 * k, hz: -0.3 * k }); s.root.rotation.z = -0.25 * k;
  // the plate's shadow slides from her hands to the dog
  const hand = V(3.4 + 1.6, 0.05, 0.6 + 3.2), bowl = V(5.2, 0.05, 5.4); food.position.copy(vmix(hand, bowl, k)); food.position.y = 0.05;
  D.tail.rotation.z = Math.sin(t * 14) * 0.5; D.head.rotation.x = t >= T.dogW ? 0.5 + Math.sin(t * 16) * 0.15 : 0;
  R.render(KI.S, cam);
}
