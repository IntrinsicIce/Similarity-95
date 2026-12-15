// "In this town, every time you get scared, you shrink." (Coral Corp reel)
const NAT = ["#7A4A26", "#1C1418", "#E8C25A", "#B5651D", "#3A2418", "#C9A27A"];
let SC, KI, ST, GH;
const GRAN = { shirt: "cardigan", pants: "#5A4A3A", skin: "#F0C8A8", hair: "#E8E8EE", hairStyle: { bang: -1, bun: true }, extra: "glasses" };

// shrink a character from its base scale by factor f over k (0..1)
function sz(c, base, k, f) { c.root.scale.setScalar(base * mix(1, f, back(clamp(k)))); }
function board(c, lines, bg, fg, y = 4.9, z = 0.95, w = 2.6, h = 1.5) { const g = held(c, y, z); M(new THREE.PlaneGeometry(w, h), basic("#FFFFFF", { map: signTex(lines, bg, fg, 512, 300, lines.length > 1 ? 90 : 110) }), [0, 0, 0], null, g, false); M(rb(w + 0.16, h + 0.16, 0.06, 0.02), std({ color: "#5C4A2A" }), [0, 0, -0.05], null, g); return g; }
function bee() { const g = new THREE.Group(); M(new THREE.SphereGeometry(0.22, 12, 10), std({ color: "#FFD23F", roughness: 0.4 }), [0, 0, 0], null, g, false).scale.z = 1.4; for (const z of [-0.1, 0.1]) M(new THREE.TorusGeometry(0.2, 0.05, 6, 16), std({ color: "#1E2433" }), [0, 0, z], null, g, false); for (const s of [-1, 1]) M(new THREE.SphereGeometry(0.16, 10, 6), std({ color: "#E8F6FF", transparent: true, opacity: 0.7 }), [s * 0.2, 0.2, 0], null, g, false).scale.set(1, 0.3, 0.7); return g; }
function mouse() {
  const g = new THREE.Group(), f = std({ color: "#A8A8B2", roughness: 0.8 }), pk = std({ color: "#FFB3C7" });
  M(new THREE.SphereGeometry(0.3, 14, 10), f, [0, 0.26, 0], null, g).scale.set(1, 0.85, 1.4);
  M(new THREE.SphereGeometry(0.19, 12, 10), f, [0, 0.36, 0.42], null, g); M(new THREE.SphereGeometry(0.05, 8, 6), pk, [0, 0.34, 0.62], null, g, false);
  for (const s of [-1, 1]) { M(new THREE.SphereGeometry(0.13, 12, 8), f, [s * 0.15, 0.56, 0.36], null, g).scale.z = 0.35; M(new THREE.SphereGeometry(0.09, 10, 8), pk, [s * 0.15, 0.56, 0.4], null, g, false).scale.z = 0.3; M(new THREE.SphereGeometry(0.035, 6, 6), basic("#111"), [s * 0.08, 0.42, 0.58], null, g, false); }
  M(new THREE.CylinderGeometry(0.025, 0.015, 0.8, 6), pk, [0, 0.2, -0.75], [1.2, 0, 0], g, false); return g;
}
function cat() {
  const g = new THREE.Group(), f = std({ color: "#F2A13C", roughness: 0.8 }), w = std({ color: "#FFF2DC", roughness: 0.8 });
  M(rb(1.6, 1.4, 2.6, 0.5), f, [0, 1.2, 0], null, g); const head = new THREE.Group(); head.position.set(0, 2.2, 1.5); g.add(head);
  M(rb(1.5, 1.3, 1.2, 0.45), f, [0, 0, 0], null, head); M(rb(0.8, 0.5, 0.3, 0.15), w, [0, -0.25, 0.58], null, head);
  for (const s of [-1, 1]) { M(new THREE.ConeGeometry(0.3, 0.6, 4), f, [s * 0.45, 0.8, 0], null, head); M(new THREE.SphereGeometry(0.17, 12, 10), basic("#C8F060"), [s * 0.34, 0.15, 0.6], null, head, false); M(new THREE.BoxGeometry(0.05, 0.26, 0.02), basic("#111"), [s * 0.34, 0.15, 0.77], null, head, false); for (const d of [-0.06, 0.06]) M(new THREE.BoxGeometry(0.7, 0.02, 0.02), basic("#FFFFFF"), [s * 0.6, -0.2 + d, 0.62], [0, 0, s * d * 3], head, false); }
  M(new THREE.SphereGeometry(0.08, 8, 6), std({ color: "#FF7AAA" }), [0, -0.12, 0.76], null, head, false);
  for (const [x, z] of [[-0.5, 0.9], [0.5, 0.9], [-0.5, -0.9], [0.5, -0.9]]) M(rb(0.4, 0.6, 0.4, 0.15), f, [x, 0.3, z], null, g);
  const tail = new THREE.Group(); tail.position.set(0, 1.6, -1.3); g.add(tail); M(new THREE.CylinderGeometry(0.14, 0.12, 1.8, 8), f, [0, 0.9, 0], null, tail);
  g.head = head; g.tail = tail; return g;
}
function dollhouse() {
  const g = new THREE.Group(), pink = std({ color: "#FF9AD0", roughness: 0.6 }), wh = std({ color: "#FFFFFF", roughness: 0.5 });
  M(rb(2.4, 2.0, 1.8, 0.05), pink, [0, 1.0, 0], null, g);
  const tri = new THREE.Shape(); tri.moveTo(-1.4, 0); tri.lineTo(1.4, 0); tri.lineTo(0, 1.3); tri.closePath();
  M(new THREE.ExtrudeGeometry(tri, { depth: 2.0, bevelEnabled: false }), std({ color: "#8B5CF6", roughness: 0.6 }), [0, 2.0, -1.0], null, g);
  for (const x of [-0.65, 0.65]) { M(new THREE.PlaneGeometry(0.6, 0.6), basic("#FFF1C2"), [x, 1.35, 0.91], null, g, false); M(rb(0.72, 0.72, 0.04, 0.02), wh, [x, 1.35, 0.9], null, g); }
  M(new THREE.PlaneGeometry(0.5, 0.85), basic("#5C3A2A"), [0, 0.45, 0.91], null, g, false);
  M(new THREE.PlaneGeometry(1.5, 0.3), basic("#FFFFFF", { map: signTex(["HOME"], "#FFFFFF", "#D7263D", 256, 60, 40) }), [0, 2.35, 1.01], null, g, false);
  return g;
}

// ---------- sets ----------
function buildSchool() {
  const E = envSchool(), S = E.S;
  const teacher = makeChar(CAST.teacher).at(0, 0, -3.6, 0); S.add(teacher.root); const sign = board(teacher, ["SURPRISE", "TEST!"], "#FFFFFF", "#D7263D"); const grades = board(teacher, ["F-"], "#FFFFFF", "#D7263D", 3.4, 1.05, 1.3, 1.5);
  const kids = []; for (let r = 0; r < 2; r++) for (let k = 0; k < 5; k++) { const c = townie(3 + r * 5 + k, NAT[(k + r) % 6], { scale: 0.74 }).at(-4.4 + k * 2.2 + r * 1.1, 0, 1.2 + r * 2.0, Math.PI + (k - 2) * 0.08); S.add(c.root); kids.push(c); }
  const spook = townie(30, HC.blue, { scale: 0.74, shirt: "stripe#D7263D" }).at(-8.0, 0, 1.0, 0.4); S.add(spook.root);
  const b = bee(); S.add(b);
  return { ...E, teacher, sign, grades, kids, spook, b };
}
function buildKitchen() {
  const E = envKitchen(), S = E.S;
  const dad = makeChar({ shirt: "flannel", pants: "khaki", skin: "#F0B892", hair: HC.brown, hairStyle: { bang: -1 }, extra: "stache" }).at(-1.0, 0, -1.85, 0); S.add(dad.root);
  const bill = board(dad, ["BILL:", "$9,999"], "#FFFFFF", "#1E2433", 3.6, 1.2, 1.6, 1.1);
  const lad = new THREE.Group(); lad.position.set(-1.6, 0, -2.25); lad.rotation.x = -0.12; S.add(lad); const lm = std({ color: "#C0C6D0", metalness: 0.6, roughness: 0.35 });
  for (const s of [-1, 1]) M(new THREE.CylinderGeometry(0.05, 0.05, 3.2, 8), lm, [s * 0.4, 1.6, 0], null, lad); for (let i = 0; i < 6; i++) M(new THREE.CylinderGeometry(0.035, 0.035, 0.8, 6), lm, [0, 0.3 + i * 0.5, 0], [0, 0, Math.PI / 2], lad);
  const bro = makeChar({ shirt: "tee#3FAE4A", pants: "denim", skin: "#FFD0A8", hair: HC.brown, hairStyle: { bang: 1, spiky: true }, scale: 0.62 }).at(3.2, 0, -1.4, -0.3); S.add(bro.root);
  const toaster = new THREE.Group(); toaster.position.set(2.2, 3.15, -3.3); S.add(toaster); M(rb(1.2, 0.8, 0.7, 0.15), std({ color: "#D8DDE6", metalness: 0.7, roughness: 0.25 }), [0, 0.4, 0], null, toaster);
  const toast = M(rb(0.7, 0.6, 0.12, 0.05), std({ color: "#D9A05A", roughness: 0.9 }), [0, 0.6, 0], null, toaster);
  const dh = dollhouse(); dh.position.set(2.8, 0, 2.2); dh.rotation.y = -0.4; S.add(dh);
  const kitty = cat(); kitty.position.set(5.6, 0, 4.4); kitty.rotation.y = -2.3; S.add(kitty);
  return { ...E, dad, bill, lad, bro, toaster, toast, dh, kitty };
}
function buildStreet() {
  const E = envStreet(), S = E.S;
  for (const g of S.children) if (g.isGroup && Math.abs(Math.abs(g.position.x) - 3.7) < 0.1 && (Math.abs(g.position.z + 21) < 0.1 || Math.abs(g.position.z + 6.5) < 0.1)) g.position.z -= 80;
  const gran = makeChar(GRAN).at(-1.0, 0, -16, 0); S.add(gran.root);
  const dog = makeDog(S, "#3A2A22"); dog.dog.position.set(1.6, 0, -13.6); dog.dog.rotation.y = -2.2;
  const man = townie(40, NAT[1], { shirt: "tee#3D9BFF" }).at(2.6, 0, -16.4, -0.6); S.add(man.root);
  const tiny = [[-6.7, -6, 0.6], [6.6, -9, -0.6], [-5.8, -11, 0.3], [5.4, -14, -0.3], [-6.4, -20, 0.2], [6.8, -24, -0.2], [3.0, -7.4, 0.1], [-3.0, -8.4, 0.1]].map(([x, z, r], i) => { const c = townie(50 + i, NAT[i % 6]).at(x, x < -5 || x > 5 ? 0.3 : 0, z, r); c.root.scale.setScalar(0.28); S.add(c.root); return c; });
  GH = makeChar(CAST.hero).at(7.0, 0, -26, -0.5); GH.root.scale.setScalar(0.82 * 4.6); S.add(GH.root);
  const mask = new THREE.Group(); GH.headGrp.add(mask); const gm = std({ color: "#5FCB3A", roughness: 0.6 });
  M(rb(1.5, 1.45, 0.5, 0.2), gm, [0, 0.62, 0], null, mask); for (const sx of [-1, 1]) { M(new THREE.SphereGeometry(0.2, 12, 10), basic("#FFF25A"), [sx * 0.32, 0.82, 0.26], null, mask, false); M(new THREE.SphereGeometry(0.09, 8, 6), basic("#111"), [sx * 0.32, 0.82, 0.42], null, mask, false); M(new THREE.ConeGeometry(0.18, 0.5, 6), std({ color: "#3E8A24" }), [sx * 0.5, 1.45, 0], [0, 0, sx * -0.4], mask); }
  M(rb(0.9, 0.3, 0.1, 0.05), basic("#2A0A0A"), [0, 0.3, 0.26], null, mask, false); for (let i = 0; i < 5; i++) M(new THREE.ConeGeometry(0.07, 0.16, 4), basic("#FFFFFF"), [-0.32 + i * 0.16, 0.42, 0.3], [Math.PI, 0, 0], mask, false);
  GH.mask = mask;
  const ms = mouse(); S.add(ms); E.dog.position.set(30, 0, 40);
  return { ...E, gran, dog, man, tiny, ms };
}

export default {
  ACC: { SCARED: "r", SHRINK: "c", SURPRISE: "r", TEST: "r", WHOLE: "c", SHRANK: "c", GRADES: "r", ELECTRICITY: "o", BILL: "o", LADDER: "c", SINK: "c", EVERYTHING: "r", DOLLHOUSE: "p", CAT: "o", WORST: "r", NIGHTMARE: "r", NOTHING: "g", GRANDMA: "g", TALLEST: "g", MOUSE: "v", BEST: "p", FRIENDS: "p", FOLLOW: "c" },
  times: (B, wd, st) => ({
    shW: wd(1, 9), test: st(2), testW: wd(2, 5), cls: st(3), clsW: wd(3, 3), grd: st(4, 0.1), grdW: wd(4, 4), bill: st(5), billW: wd(5, 5), lad: st(6), ladW: wd(6, 4),
    bro: st(7), broW: wd(7, 6), doll: st(8), dollW: wd(8, 4), cat: st(9), catW: wd(9, 2), gran: st(10), granW: wd(10, 4), tall: st(11), tallW: wd(11, 2),
    ms: st(12), msW: wd(12, 4), bff: st(13), bffW: wd(13, 2), ask: st(14, 0.1), askW: wd(14, 9), idea: st(15, 0.12), ideaW: wd(15, 3), out: st(16, 0.2),
  }),
  build() { SC = buildSchool(); KI = buildKitchen(); ST = buildStreet(); },
  warm: (T) => [0.5, T.bill + 0.3, T.gran + 0.3],
  badges: (T) => [[0, "IN THIS TOWN...", C.cream, C.ink], [T.test, "MY TEACHER", C.cyan, C.ink], [T.grd, "OUR GRADES", "#FF5A4E", C.ink], [T.bill, "MY DAD", C.tang, C.ink], [T.bro, "MY LITTLE BROTHER", C.gold, C.ink], [T.cat, "THE CAT", C.tang, C.ink], [T.gran, "MY GRANDMA", "#B78CFF", C.ink], [T.ms, "UH OH", "#FF5A4E", C.ink], [T.bff, "NOW", "#FF7AC0", C.ink], [T.ask, "THE WHOLE TOWN", C.cyan, C.ink], [T.idea, "ME", C.gold, C.ink]],
  cuts: (T) => [T.test, T.cls, T.grd, T.bill, T.lad, T.bro, T.doll, T.cat, T.gran, T.tall, T.ms, T.bff, T.ask, T.idea],
  frame(t, T) { if (t < T.bill) return school(t, T); if (t < T.gran) return kitchen(t, T); return street(t, T); },
  overlay(t, T) {
    const shrinkFx = (obj, t0, dy = 0.5) => { if (t < t0 || t > t0 + 0.8) return; const [x, y] = project(obj, dy); burst(x, y, C.cyan, t0, t, 10, 120); };
    if (t < T.test) { shrinkFx(SC.spook.headGrp, T.shW); if (t >= T.shW + 0.2) tagAt(SC.spook.headGrp, 0.3, "-50%", T.shW + 0.2, t, C.cyan, 140, -60); }
    if (t >= T.test && t < T.cls && t >= T.testW) stamp("SURPRISE TEST", W / 2, 360, "#FF5A4E", pop(t, T.testW, 0.3), -0.05, 52, C.cream);
    if (t >= T.cls && t < T.grd && t >= T.clsW) stamp("SHRANK!", W / 2, 360, C.cyan, pop(t, T.clsW, 0.3), -0.06, 70);
    if (t >= T.grd && t < T.bill) { shrinkFx(SC.teacher.headGrp, T.grdW + 0.2); if (t >= T.grdW + 0.2) stamp("TEACHER TOO", W / 2, 360, "#FF5A4E", pop(t, T.grdW + 0.3, 0.3), 0.05, 52, C.cream); }
    if (t >= T.bill && t < T.lad) shrinkFx(KI.dad.headGrp, T.billW + 0.1);
    if (t >= T.lad && t < T.bro && t >= T.ladW) tagAt(KI.dad.headGrp, 0.3, "DAD", T.ladW, t, C.tang, 140, -80);
    if (t >= T.bro && t < T.doll) { if (t >= T.broW - 0.15) { const [x, y] = project(KI.toast, 0.4); pill("POP!", clamp(x, 120, 600), y - 40, C.gold, C.ink, 30, pop(t, T.broW - 0.15, 0.3)); } shrinkFx(KI.bro.headGrp, T.broW + 0.05); }
    if (t >= T.doll && t < T.cat && t >= T.dollW) tagAt(KI.bro.headGrp, 0.4, "MY BROTHER", T.dollW, t, C.gold, -150, -90, 24);
    if (t >= T.cat && t < T.gran) { if (t >= T.catW) stamp("WORST NIGHTMARE", W / 2, 360, "#FF5A4E", pop(t, T.catW + 0.4, 0.3), -0.05, 46, C.cream); const [x, y] = project(KI.bro.headGrp, 0.5); if (t >= T.catW) bubble("AAAH!", clamp(x, 140, 580), y, pop(t, T.catW, 0.3), 28); }
    if (t >= T.gran && t < T.tall) { shrinkFx(ST.man.headGrp, T.granW - 0.1); if (t >= T.granW) { const [x, y] = project(ST.gran.headGrp, 1.4); bubble("CUTE DOG.", clamp(x, 150, 570), y, pop(t, T.granW + 0.2, 0.3), 30); } }
    if (t >= T.tall && t < T.ms && t >= T.tallW) stamp("TALLEST IN TOWN", W / 2, 360, C.gold, pop(t, T.tallW, 0.3), -0.04, 50);
    if (t >= T.ms && t < T.bff) { if (t >= T.msW) { const [x, y] = project(ST.ms, 0.6); pill("SQUEAK", clamp(x + 60, 120, 600), y - 70, C.cream, C.ink, 26, pop(t, T.msW, 0.3)); } if (t >= T.msW + 0.35) stamp("EEEEK!", W / 2, 360, "#FF5A4E", pop(t, T.msW + 0.35, 0.3), 0.06, 70, C.cream); }
    if (t >= T.ask && t < T.idea) { ST.tiny.slice(0, 5).forEach((c, i) => { if (t < T.ask + 0.2 + i * 0.25) return; const [x, y] = project(c.headGrp, 0.6); pill(i === 1 ? "WHY?!" : i === 3 ? "WHO DID THIS?" : "?", clamp(x, 120, 600), clamp(y, 280, 900), [C.cream, C.cyan, C.tang, "#FF7AC0", C.cream][i], C.ink, 26, pop(t, T.ask + 0.2 + i * 0.25, 0.3)); }); }
    if (t >= T.idea && t < T.out) { if (t >= T.idea + 0.3 && t < T.ideaW + 0.5) tagAt(GH.root, 15, "NEVER SCARED", T.idea + 0.3, t, C.gold, -170, -40, 26); if (t >= T.ideaW + 0.7) stamp("BOO!", W / 2, 400, "#7AD04A", pop(t, T.ideaW + 0.7, 0.25), -0.08, 110); }
    if (t >= T.bff && t < T.ask) { hearts(T.bff + 0.2, T.ask, t); if (t >= T.bffW) stamp("BEST FRIENDS", W / 2, 360, "#FF7AC0", pop(t, T.bffW, 0.3), -0.05, 54); }
  },
  cues: (T) => [
    [0, "birds", 0.8, 0, T.bill], ...[T.test, T.grd, T.bill, T.lad, T.bro, T.doll, T.cat, T.gran, T.tall, T.ms, T.bff].map((c) => [c - 0.12, "whoosh", 0.3]), [T.out - 0.1, "whoosh_big", 0.35],
    [0.4, "hum", 0.15, 0, T.shW - 0.1], [T.shW - 0.15, "gasp", 0.35], [T.shW, "whoosh_down", 0.4], [T.shW + 0.1, "pop", 0.35, 0, 1400],
    [T.testW, "boom", 0.35], [T.testW + 0.1, "gasp", 0.4], ...[0, 1, 2, 3, 4, 5, 6, 7].map((i) => [T.clsW - 0.2 + i * 0.07, "pop", 0.25, (i - 4) * 0.15, 900 + i * 120]), [T.clsW, "whoosh_down", 0.4],
    [T.grdW, "buzz", 0.35], [T.grdW + 0.2, "whoosh_down", 0.35], [T.grdW + 0.3, "pop", 0.3, 0, 1600],
    [T.billW, "scratch", 0.35], [T.billW + 0.1, "gasp", 0.35], [T.billW + 0.15, "whoosh_down", 0.4], [T.ladW, "boing", 0.3], ...[0, 1, 2].map((i) => [T.lad + 0.4 + i * 0.35, "tick", 0.3, 0, 1800]),
    [T.broW - 0.15, "boing", 0.4], [T.broW - 0.1, "pop", 0.35, 0, 600], [T.broW + 0.05, "whoosh_down", 0.4], [T.dollW, "chime", 0.25, 0, [784, 988, 1175]],
    [T.catW, "growl", 0.4], [T.catW + 0.1, "gasp", 0.3], [T.gran + 0.2, "bark", 0.5], [T.gran + 0.6, "bark", 0.45], [T.granW - 0.1, "whoosh_down", 0.35], [T.granW + 0.2, "pop", 0.25],
    [T.tall - 0.1, "rise", 0.7, 0, T.tallW], [T.tallW, "boom", 0.5], [T.msW, "chirp", 0.4], [T.msW + 0.35, "gasp", 0.5], [T.msW + 0.4, "whoosh_down", 0.6],
    [T.bffW, "sparkle", 0.35], [T.bff + 0.3, "chirp", 0.3], [T.ask, "hum", 0.25, 0, T.idea], ...[0, 1, 2, 3, 4].map((i) => [T.ask + 0.2 + i * 0.25, "pop", 0.25, (i - 2) * 0.2, 900 + i * 90]), [T.idea - 0.1, "whoosh_big", 0.4], [T.idea + 0.1, "boom", 0.5], [T.ideaW + 0.7, "growl", 0.6], [T.ideaW + 0.75, "boom", 0.5], [T.ideaW + 0.85, "gasp", 0.45], [T.ideaW + 0.9, "whoosh_down", 0.4], ...[0, 1, 2].map((i) => [T.out + 0.25 + i * 0.25, "pop", 0.4, 0, 700 + 250 * i]),
  ],
};

function school(t, T) {
  const { teacher, sign, grades, kids, spook, b } = SC;
  let focus = V(0, 0, 0);
  if (t < T.test) shot(t, 0, T.test, V(-3.6, 5.8, 9.2), V(-5.4, 4.0, 7.0), V(-7.0, 2.4, 0.6));
  else if (t < T.cls) shot(t, T.test, T.cls, V(1.6, 6.6, 8.6), V(1.2, 6.0, 7.0), V(0, 4.0, -3.6));
  else if (t < T.grd) shot(t, T.cls, T.grd, V(6.4, 4.6, -6.8), V(6.0, 4.4, -6.4), V(-0.8, 1.4, 2.2));
  else shot(t, T.grd, T.bill, V(2.4, 4.6, 3.4), V(2.0, 4.2, 2.4), V(0, 3.2, -3.6));
  follow(SC.sun, focus);
  // the bee and the first kid
  b.visible = t < T.test; b.position.set(-8.0 + Math.sin(t * 5) * 1.2, 3.2 + Math.sin(t * 9) * 0.4, 1.0 + 1.4 + Math.cos(t * 4) * 0.6); b.rotation.y = t * 5;
  sz(spook, 0.74, lin(t, T.shW, T.shW + 0.4), 0.5); spook.pose(t >= T.shW - 0.3 ? { lx: -0.4, rx: -0.4, lz: -0.6, rz: 0.6 } : {}); spook.setFace(t >= T.shW - 0.3 ? "shocked" : "happy"); idle(spook, t);
  spook.root.visible = t < T.test;
  // teacher + sign, then the grades
  teacher.root.visible = t >= T.test && (t < T.cls || t >= T.grd); sign.visible = t >= T.test && t < T.grd; grades.visible = t >= T.grd;
  teacher.pose(t < T.grd ? { lx: -2.6, rx: -2.6, lz: -0.2, rz: 0.2 } : { lx: -1.25, rx: -1.25, lz: -0.2, rz: 0.2 }); teacher.setFace(t < T.grd ? "happy" : t < T.grdW ? "neutral" : "shocked");
  sz(teacher, 1, lin(t, T.grdW + 0.2, T.grdW + 0.65), 0.3); idle(teacher, t);
  kids.forEach((c, i) => { c.root.visible = t >= T.test; const d = T.clsW - 0.2 + i * 0.07; sz(c, 0.74, lin(t, d, d + 0.35), 0.35); c.pose(t >= T.testW ? { lx: -0.4, rx: -0.4, lz: -0.6, rz: 0.6 } : {}); c.setFace(t >= T.testW ? (i % 2 ? "shocked" : "worried") : "neutral"); idle(c, t, i); });
  SC.swings.forEach((s, i) => (s.rotation.x = i === 1 ? 0 : Math.sin(t * 2.2 + i) * 0.4));
  R.render(SC.S, cam);
}
function kitchen(t, T) {
  const { dad, bill, lad, bro, toaster, toast, dh, kitty } = KI;
  // dad + the bill, then tiny dad on the ladder
  if (t < T.lad) { dad.at(-1.0, 0, -1.85, 0); bill.visible = true; dad.pose({ lx: -1.3, rx: -1.3, lz: -0.1, rz: 0.1 }); dad.setFace(t < T.billW ? "neutral" : "shocked"); sz(dad, 1, lin(t, T.billW + 0.15, T.billW + 0.55), 0.55); }
  else { bill.visible = false; const k = (t - T.lad) * 0.9; dad.root.scale.setScalar(0.32); dad.at(-1.6, 0.35 + Math.min(1.6, k * 1.1), -2.05, Math.PI); dad.pose({ lx: -2.6 + Math.sin(t * 8) * 0.3, rx: -2.6 - Math.sin(t * 8) * 0.3, leg: Math.sin(t * 8) * 0.4 }); dad.setFace("worried"); }
  lad.visible = t >= T.lad; idle(dad, t);
  // brother: toast pops, he shrinks; then the dollhouse; then the cat
  const popK = lin(t, T.broW - 0.15, T.broW + 0.05); toast.position.y = 0.6 + Math.sin(popK * Math.PI) * 1.4 + (popK >= 1 ? 0.3 : 0);
  bro.root.visible = t >= T.bro; if (t < T.doll) { bro.at(3.2, 0, -1.4, -0.3); sz(bro, 0.62, lin(t, T.broW + 0.05, T.broW + 0.45), 0.5); bro.pose(t >= T.broW - 0.15 ? { lx: -0.4, rx: -0.4, lz: -0.6, rz: 0.6 } : {}); bro.setFace(t >= T.broW - 0.15 ? "shocked" : "neutral"); }
  else { bro.root.scale.setScalar(0.11); const peek = t < T.cat; bro.at(2.8 + Math.sin(-0.4) * 1.05, 0.05, 2.2 + Math.cos(-0.4) * 1.05, -0.4); bro.pose(peek ? { rz: 2.6 + Math.sin(t * 9) * 0.3 } : { lx: -0.4, rx: -0.4, lz: -0.6, rz: 0.6 }); bro.setFace(peek ? "happy" : "shocked"); }
  idle(bro, t);
  kitty.visible = t >= T.cat; dh.visible = t >= T.doll; const ck = eOut(lin(t, T.cat, T.catW + 0.3)); kitty.position.set(mix(7.4, 4.3, ck), 0, mix(5.6, 3.6, ck)); kitty.head.rotation.x = 0.35; kitty.tail.rotation.z = Math.sin(t * 3) * 0.4;
  // cameras
  if (t < T.lad) shot(t, T.bill, T.lad, V(0.6, 5.6, 7.6), V(0.2, 5.0, 5.6), V(-1.0, 4.2, -1.2));
  else if (t < T.bro) shot(t, T.lad, T.bro, V(3.2, 2.7, -2.0), V(2.8, 2.7, -2.1), V(-1.6, 2.3, -2.3));
  else if (t < T.doll) shot(t, T.bro, T.doll, V(5.4, 5.0, 6.4), V(5.0, 4.6, 5.4), V(2.6, 3.0, -2.2));
  else if (t < T.cat) shot(t, T.doll, T.cat, V(4.4, 1.8, 6.4), V(4.0, 1.4, 5.4), V(2.6, 0.8, 2.6));
  else shot(t, T.cat, T.gran, V(1.0, 2.6, 7.2), V(0.6, 2.8, 7.8), V(3.2, 1.4, 2.6));
  R.render(KI.S, cam);
}
function street(t, T) {
  const { gran, dog, man, tiny, ms } = ST;
  let focus = V(0, 0, -14);
  // grandma: calm, then huge, then tiny
  const big = t < T.tall ? 1 : t < T.msW + 0.35 ? mix(1, 4.2, eOut(lin(t, T.tall - 0.1, T.tallW + 0.1))) : mix(4.2, 0.12, eOut(lin(t, T.msW + 0.35, T.msW + 0.9)));
  gran.root.scale.setScalar(big); gran.at(-1.0, 0, -16, t >= T.bff ? 0.7 : 0);
  gran.pose(t >= T.msW + 0.2 && t < T.bff ? { lx: -0.4, rx: -0.4, lz: -0.7, rz: 0.7 } : t >= T.bff ? { rz: 2.5 + Math.sin(t * 8) * 0.3 } : { lx: -0.2, rx: -0.2 }); gran.setFace(t >= T.msW + 0.2 && t < T.bff ? "shocked" : t >= T.granW ? "happy" : "smirk"); idle(gran, t);
  dog.dog.visible = t < T.tall; dog.step(t * 0.3); dog.head.rotation.x = Math.sin(t * 14) * 0.15 - 0.1; dog.dog.position.y = Math.abs(Math.sin(t * 7)) * 0.3;
  man.root.visible = t < T.tall; sz(man, 1, lin(t, T.granW - 0.1, T.granW + 0.3), 0.3); man.pose(t >= T.gran + 0.1 ? { lx: -0.4, rx: -0.4, lz: -0.6, rz: 0.6 } : {}); man.setFace("shocked");
  tiny.forEach((c, i) => { c.pose(t >= T.tall ? { lx: -0.3, rx: -0.3, lz: -0.6, rz: 0.6, hx: -0.5 } : {}); c.setFace(t >= T.tall ? "shocked" : "neutral"); });
  // the mouse
  ms.visible = t >= T.ms; const mk = lin(t, T.ms, T.msW + 0.2); ms.position.set(t < T.bff ? mix(5.0, 0.4, mk) : -0.1, 0, t < T.bff ? -13.8 : -16.0); ms.rotation.y = t < T.bff ? -Math.PI / 2 : -Math.PI / 2 + 0.25; ms.position.y = t >= T.bff ? Math.abs(Math.sin(t * 6)) * 0.08 : 0;
  // cameras
  if (t < T.tall) shot(t, T.gran, T.tall, V(1.4, 5.4, -6.6), V(1.0, 5.0, -7.8), V(0.2, 3.4, -15.2));
  else if (t < T.ms) shot(t, T.tall, T.ms, V(2.2, 2.0, 9.0), V(2.4, 1.4, 13.0), V(-1.0, 10.0, -16), V(-1.0, 13.0, -16));
  else if (t < T.bff) { const k = lin(t, T.msW + 0.35, T.msW + 1.0); setCam(vmix(V(0.6, 3.6, 3.6), V(1.2, 1.4, -11.0), ease(k)), vmix(V(-0.4, 6.0, -15), V(-0.4, 0.4, -15.6), ease(k))); }
  else if (t < T.ask) shot(t, T.bff, T.ask, V(-0.3, 0.9, -13.6), V(-0.4, 0.8, -14.0), V(-0.5, 0.4, -16.0));
  else if (t < T.idea) shot(t, T.ask, T.idea, V(1.6, 2.0, -2.8), V(1.0, 2.4, -4.0), V(0.4, 0.8, -12.0));
  else { shot(t, T.idea, T.out, V(-2.4, 2.6, 12.0), V(-1.6, 3.0, 9.6), V(4.6, 12.0, -24), V(5.6, 13.5, -25)); }
  GH.root.visible = t >= T.idea; if (GH.root.visible) { const boo = t >= T.ideaW + 0.6; const k = ease(lin(t, T.ideaW + 0.55, T.ideaW + 0.8));
    GH.mask.position.set(0, boo ? 0 : -1.6, boo ? 0.42 : -0.2); GH.mask.rotation.set(boo ? 0 : 0.4, 0, 0); GH.mask.visible = true;
    GH.pose(boo ? { lx: -1.6 - k * 0.6, rx: -1.6 - k * 0.6, lz: -0.6, rz: 0.6, hx: 0.2 * k } : { lx: 0.5, rx: 0.5, lz: 0.2, rz: -0.2 }); GH.setFace("smirk"); GH.root.rotation.x = boo ? 0.15 * k : 0; idle(GH, t);
    if (!boo) { GH.mask.position.set(0, -1.9, -0.9); } }
  if (t >= T.ideaW + 0.8) tiny.forEach((c, i) => c.root.scale.setScalar(0.28 * mix(1, 0.5, ease(lin(t, T.ideaW + 0.8 + i * 0.04, T.ideaW + 1.2 + i * 0.04))))); else tiny.forEach((c) => c.root.scale.setScalar(0.28));
  follow(ST.sun, focus);
  R.render(ST.S, cam);
}
