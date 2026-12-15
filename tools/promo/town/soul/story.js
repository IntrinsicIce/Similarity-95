// "In this town, everyone has a timer counting down to meeting their soulmate." (Coral Corp reel)
const NAT = ["#7A4A26", "#1C1418", "#E8C25A", "#B5651D", "#3A2418", "#C9A27A"];
let ST, KI, heroA, heroB, girl, girl2, pup;
const fmt = (s) => { s = Math.max(0, Math.ceil(s - 1e-6)); return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`; };
function bouquet() {
  const g = new THREE.Group(), stem = std({ color: "#3FAE4A" });
  M(new THREE.ConeGeometry(0.42, 1.0, 10, 1, true), std({ color: "#F4F1EC", roughness: 0.7, side: THREE.DoubleSide }), [0, 0.15, 0], [Math.PI, 0, 0], g);
  const cols = ["#FF4F7A", "#FFD93B", "#FF8A2A", "#D78BFF", "#FF5FAE", "#FFFFFF"];
  for (let i = 0; i < 7; i++) { const a = (i / 7) * Math.PI * 2, r = i ? 0.26 : 0; M(new THREE.CylinderGeometry(0.03, 0.03, 0.8, 5), stem, [Math.cos(a) * r * 0.5, 0.6, Math.sin(a) * r * 0.5], null, g); M(new THREE.SphereGeometry(0.2, 10, 8), std({ color: cols[i % 6], roughness: 0.5 }), [Math.cos(a) * r, 1.05 + (i ? 0 : 0.1), Math.sin(a) * r], null, g); }
  return g;
}
function busStop(S, x, z) {
  const g = new THREE.Group(); g.position.set(x, 0.3, z); S.add(g); const metal = std({ color: "#2F3A4A", metalness: 0.5, roughness: 0.4 });
  M(new THREE.CylinderGeometry(0.1, 0.1, 6, 8), metal, [1.4, 3, 0], null, g); M(new THREE.PlaneGeometry(1.3, 1.3), basic("#FFFFFF", { map: signTex(["BUS"], "#1F6FBF", "#FFFFFF", 256, 256, 110) }), [1.4, 5.4, 0.12], null, g, false);
  M(rb(3.6, 0.2, 1.0, 0.06), std({ color: "#8A5A36" }), [-0.6, 1.4, -0.6], null, g); for (const s of [-1, 1]) M(rb(0.16, 1.4, 0.8, 0.04), metal, [-0.6 + s * 1.6, 0.7, -0.6], null, g);
  M(rb(4.4, 4.2, 0.12, 0.05), std({ color: "#BFE6FF", transparent: true, opacity: 0.35, roughness: 0.1 }), [-0.6, 2.4, -1.25], null, g); M(rb(4.6, 0.2, 1.8, 0.06), metal, [-0.6, 4.6, -0.5], null, g);
  return g;
}
// ---------- sets ----------
function buildStreet() {
  const E = envStreet(), S = E.S;
  for (const g of S.children) if (g.isGroup && Math.abs(Math.abs(g.position.x) - 3.7) < 0.1 && (Math.abs(g.position.z + 21) < 0.1 || Math.abs(g.position.z + 6.5) < 0.1)) g.position.z -= 80;
  E.dog.position.set(-7.4, 0.3, -60);
  busStop(S, 7.0, -13.6);
  const dad = makeChar({ shirt: "flannel", pants: "khaki", skin: "#F0B892", hair: HC.brown, hairStyle: { bang: -1 }, extra: "stache" }).at(6.0, 0.3, -12.6, -Math.PI / 2 + 0.25);
  const mom = makeChar(CAST.mom).at(6.0, 0.3, -14.6, -Math.PI / 2 - 0.25);
  const bro = townie(4, HC.black, { shirt: "tee#22B8A8" }).at(-6.6, 0.3, -6.0, Math.PI / 2 - 0.3);
  const crowd = [[6.6, -24, Math.PI, "3 DAYS"], [-6.4, -20, 0.4, "1 HOUR"], [-6.8, -29, 0, "9 YRS"], [6.2, -33, Math.PI, "0:42"], [-6.2, -36, 0.2, "5 MIN"], [6.8, -40, Math.PI, "2 YRS"], [-6.6, -44, 0, "17 DAYS"], [6.4, -48, Math.PI, "6 MONTHS"]]
    .map(([x, z, r, lab], i) => { const c = townie(20 + i, NAT[i % 6]).at(x, 0.3, z, r); c.lab = lab; return c; });
  for (const c of [dad, mom, bro, ...crowd]) S.add(c.root);
  return { ...E, dad, mom, bro, crowd };
}
function buildKitchen() {
  const E = envKitchen(), S = E.S;
  const bottle = new THREE.Group(); M(rb(0.45, 0.7, 0.3, 0.1), std({ color: "#7FD3FF", transparent: true, opacity: 0.8, roughness: 0.1 }), [0, 0, 0], null, bottle); M(new THREE.CylinderGeometry(0.1, 0.1, 0.2, 10), std({ color: "#FFD866", metalness: 0.8, roughness: 0.3 }), [0, 0.45, 0], null, bottle);
  const comb = M(rb(0.12, 1.0, 0.04, 0.02), std({ color: "#FF5472" }), [0, 0, 0], null, null);
  return { ...E, bottle, comb };
}

export default {
  ACC: { TIMER: "r", SOULMATE: "p", ZERO: "c", "ZERO.": "c", "TWELVE": "g", "YEARS.": "g", CHILL: "c", MINE: "r", TEN: "r", "MINUTES.": "r", "MINUTES!": "r", "PANICKED.": "o", "HAIRCUT.": "c", "FLOWERS.": "p", "COLOGNE.": "c", ONE: "r", GIRL: "p", "THREE.": "r", "TWO.": "r", "ONE.": "r", PAST: "r", LICKED: "o", "PUPPY.": "g", "TOO.": "c", AGAIN: "r", "AGAIN.": "r", FIVE: "r", "SECONDS.": "r", RUNNING: "o", "SORRY!": "p", "LEASH!": "o", BOTH: "p", DOG: "g", "EVER.": "g", FOLLOW: "c" },
  times: (B, wd, st) => ({
    timerW: wd(1, 6), soulW: wd(1, 18), par: st(2), zeroW1: wd(2, 4), bro: st(3), twelveW: wd(3, 4), chillW: wd(3, 7), mine: st(4), minW: wd(4, 2), ten: st(5), panic: st(6), hairW: wd(6, 2), flowW: wd(6, 3), colW: wd(6, 4),
    one: st(7), girlW: wd(7, 4), three: st(8), threeW: wd(8, 0), twoW: wd(8, 1), oneW: wd(8, 2), past: st(9), pastW: wd(9, 3), zero: st(10, 0.15), zeroW: wd(10, 0), lick: st(11), lickW: wd(11, 2), pup: st(12), pupW: wd(12, 1), okay: st(13), liveW: wd(13, 3),
    again: st(14), fiveW: wd(14, 5), run: st(15), sorry: st(16), both: st(17), bothW: wd(17, 4), best: st(18), out: st(19, 0.2),
  }),
  build() {
    ST = buildStreet(); KI = buildKitchen();
    heroA = makeChar(CAST.hero); heroB = makeChar({ ...CAST.hero, hairStyle: { bang: 1, spiky: true } });
    for (const h of [heroA, heroB]) { const b = bouquet(); b.position.set(0, -2.05, 0.3); b.rotation.x = 1.15; h.armRPiv.add(b); h.bq = b; }
    girl = makeChar({ shirt: "stripe#F25C9B", pants: "denim", skin: "#E8B48C", hair: "#E8C25A", hairStyle: { long: true, bang: 1 } });
    girl2 = makeChar({ shirt: "tee#7A4FD6", pants: "#3E4A7C", skin: "#C98A5E", hair: HC.black, hairStyle: { long: true, pony: true, bang: -1 } });
    pup = makeDog(null, "#F2D9A8"); pup.dog.scale.setScalar(0.62);
    for (const c of [girl, girl2]) ST.S.add(c.root); ST.S.add(pup.dog);
  },
  warm: (T) => [0.5, T.panic + 0.4, T.one + 0.3],
  badges: (T) => [[0, "IN THIS TOWN...", C.cream, C.ink], [T.par, "MY PARENTS", "#FF7AC0", C.ink], [T.bro, "MY BEST FRIEND", C.cyan, C.ink], [T.mine, "ME", C.gold, C.ink], [T.panic, "9 MINUTES LEFT", "#FF5A4E", C.ink], [T.one, "1 MINUTE LEFT", "#FF5A4E", C.ink], [T.zero, "...", C.cream, C.ink], [T.pup, "MY SOULMATE?", C.gold, C.ink], [T.again, "WAIT...", "#FF5A4E", C.ink], [T.both, "SOULMATE!", "#FF7AC0", C.ink]],
  cuts: (T) => [T.par, T.bro, T.mine, T.ten, T.panic, T.one, T.three, T.past, T.zero, T.lick, T.pup, T.okay, T.again, T.run, T.sorry, T.both, T.best],
  frame(t, T) { const hero = t < T.hairW ? heroA : heroB; heroA.root.visible = hero === heroA; heroB.root.visible = hero === heroB; if (t >= T.panic && t < T.one) return kitchen(t, T, hero); return street(t, T, hero); },
  overlay(t, T) {
    const hero = t < T.hairW ? heroA : heroB;
    const tp = (obj, dy, lab, col, txt = C.ink, size = 30, sc = 1) => { const [x, y] = project(obj, dy); if (x < 40 || x > W - 40 || y < 180 || y > H - 200) return; pill(lab, x, y, col, txt, size, sc); };
    const heroSec = () => { if (t < T.ten) return 600 - Math.max(0, t - T.mine); if (t < T.panic) return 598; if (t < T.one) return mix(590, 60, ease(lin(t, T.panic, T.one))); if (t < T.threeW) return mix(60, 3, ease(lin(t, T.one, T.threeW))); if (t < T.twoW) return 3; if (t < T.oneW) return 2; if (t < T.zeroW) return 1; if (t < T.fiveW) return 0; return mix(5, 0, lin(t, T.fiveW, T.bothW)); };
    const hs = heroSec(), hz = hs <= 0;
    const heroLab = hz ? (t >= T.bothW ? "0:00 ♥" : "0:00") : fmt(hs), heroCol = hz ? (t >= T.bothW ? "#FF7AC0" : C.cyan) : hs <= 10 ? "#FF5A4E" : hs <= 60 ? C.tang : C.gold;
    const heroPop = t >= T.minW && t < T.minW + 0.5 ? 1 + 0.4 * (1 - lin(t, T.minW, T.minW + 0.5)) : t >= T.fiveW && t < T.fiveW + 0.5 ? 1 + 0.4 * (1 - lin(t, T.fiveW, T.fiveW + 0.5)) : 1;
    if (t < T.par) { for (const c of ST.crowd) tp(c.headGrp, 1.9, c.lab, C.gold, C.ink, 22); tp(ST.dad.headGrp, 1.9, "0:00 ♥", "#FF7AC0", C.ink, 22); tp(ST.mom.headGrp, 1.9, "0:00 ♥", "#FF7AC0", C.ink, 22); if (t >= T.timerW) stamp("SOULMATE TIMERS", W / 2, 360, "#FF7AC0", pop(t, T.timerW, 0.3), -0.04, 50); }
    else if (t < T.bro) { tp(ST.dad.headGrp, 1.9, "0:00 ♥", "#FF7AC0", C.ink, 30); tp(ST.mom.headGrp, 1.9, "0:00 ♥", "#FF7AC0", C.ink, 30); if (t >= T.zeroW1) hearts(T.zeroW1, T.bro, t); }
    else if (t < T.mine) { tp(ST.bro.headGrp, 1.9, "12 YEARS", C.gold, C.ink, 34, t >= T.twelveW ? pop(t, T.twelveW, 0.3) : 1); if (t >= T.chillW) { const [x, y] = project(ST.bro.headGrp, 0.4); bubble("NO RUSH 😎", clamp(x - 120, 170, 550), y + 40, pop(t, T.chillW, 0.3), 30); } }
    else if (t < T.zero + 0.5 || (t >= T.again && t < T.best)) { tp(hero.headGrp, 1.9, heroLab, heroCol, C.ink, t < T.panic ? 46 : 38, heroPop); }
    else if (t < T.again) tp(hero.headGrp, 1.9, heroLab, heroCol, C.ink, 34);
    if (t >= T.ten && t < T.panic) stamp("10 MINUTES?!", W / 2, 360, "#FF5A4E", pop(t, T.ten, 0.3), -0.06, 60, C.cream);
    if (t >= T.panic && t < T.one) { if (t >= T.hairW) { pill("HAIRCUT ✔", W / 2 - 150, 520, C.cyan, C.ink, 28, pop(t, T.hairW, 0.3)); if (t < T.hairW + 0.6) burst(W / 2, 640, C.cyan, T.hairW, t, 12, 160); } if (t >= T.flowW) pill("FLOWERS ✔", W / 2 + 110, 580, "#FF7AC0", C.ink, 28, pop(t, T.flowW, 0.3)); if (t >= T.colW) { pill("COLOGNE ✔", W / 2 - 120, 640, C.gold, C.ink, 28, pop(t, T.colW, 0.3)); for (let i = 0; i < 14; i++) { const k = ((t - T.colW) * 1.4 + i / 14) % 1; hud.globalAlpha = (1 - k) * 0.7; hud.fillStyle = "#BDEBFF"; hud.beginPath(); hud.arc(W / 2 + 150 + k * 160 + Math.sin(i * 3) * 30, 720 - k * 80 + Math.cos(i * 2) * 40, 6 + k * 14, 0, 7); hud.fill(); } hud.globalAlpha = 1; } }
    if (t >= T.one && t < T.three) { tp(girl.headGrp, 1.9, "6 YEARS", C.gold, C.ink, 26); }
    if (t >= T.three && t < T.past) { const n = t < T.twoW ? "3" : t < T.oneW ? "2" : "1"; const t0 = t < T.twoW ? T.threeW : t < T.oneW ? T.twoW : T.oneW; if (t >= T.threeW) htext(n, W / 2, 560, 220 * pop(t, t0, 0.25), "#FF5A4E", { stroke: 16 }); }
    if (t >= T.past && t < T.zero) tp(girl.headGrp, 1.9, "6 YEARS", C.gold, C.ink, 26);
    if (t >= T.zero && t < T.lick && t >= T.zeroW) stamp("...NOTHING.", W / 2, 380, C.cream, pop(t, T.zeroW + 0.2, 0.3), -0.04, 54);
    if (t >= T.lick && t < T.pup && t >= T.lickW) pill("*LICK*", W / 2 + 120, 760, C.tang, C.ink, 34, pop(t, T.lickW, 0.3));
    if (t >= T.pup && t < T.again) { tp(pup.head, 1.4, "0:00 ♥", "#FF7AC0", C.ink, 32, t >= T.pupW ? pop(t, T.pupW, 0.3) : 1); if (t >= T.pupW + 0.6) hearts(T.pupW + 0.6, T.again, t); if (t >= T.liveW) bubble("GOOD BOY.", W / 2 - 80, 520, pop(t, T.liveW, 0.3), 32); }
    if (t >= T.again && t < T.run && t >= T.fiveW) stamp("IT STARTED AGAIN?!", W / 2, 360, "#FF5A4E", pop(t, T.fiveW, 0.3), -0.05, 48, C.cream);
    if (t >= T.run && t < T.best) { const s2 = t < T.fiveW ? 5 : mix(5, 0, lin(t, T.fiveW, T.bothW)); tp(girl2.headGrp, 1.9, s2 <= 0 ? "0:00 ♥" : fmt(s2), s2 <= 0 ? "#FF7AC0" : "#FF5A4E", C.ink, 32); tp(pup.head, 1.4, "0:00 ♥", "#FF7AC0", C.ink, 24); }
    if (t >= T.sorry && t < T.both) { const [x, y] = project(girl2.headGrp, 0.6); bubble("SORRY! HE SLIPPED\nOFF HIS LEASH!", clamp(x, 220, 500), y - 60, pop(t, T.sorry, 0.3), 30); }
    if (t >= T.bothW && t < T.out) { if (t < T.best) { stamp("SOULMATE!", W / 2, 380, "#FF7AC0", pop(t, T.bothW, 0.3), -0.05, 66); confetti(T.bothW, t, 60); } hearts(T.bothW, T.out, t); }
    if (t >= T.best && t < T.out) stamp("BEST DOG EVER", W / 2, 380, C.gold, pop(t, T.best + 0.1, 0.3), 0.04, 60);
  },
  cues: (T) => [
    [0, "birds", 0.22, 0, T.panic], [T.one, "birds", 0.2, 0, T.out],
    ...[T.par, T.bro, T.mine, T.panic, T.one, T.past, T.lick, T.again, T.run, T.both].map((c) => [c - 0.12, "whoosh", 0.28]), [T.out - 0.1, "whoosh_big", 0.35],
    [T.timerW, "ding", 0.35], [T.zeroW1, "chime", 0.35, 0, [523, 659, 784]], [T.twelveW, "pop", 0.3], [T.minW, "ding", 0.45], [T.ten, "boom", 0.45], [T.ten + 0.05, "buzz", 0.3],
    [T.panic, "ticks", 0.25, 0, T.one], [T.hairW, "zap", 0.35], [T.flowW, "sparkle", 0.4], [T.colW, "hiss", 0.45],
    [T.one, "ticks", 0.18, 0, T.threeW], [T.threeW, "thump", 0.5, 0, 140], [T.twoW, "thump", 0.55, 0, 150], [T.oneW, "thump", 0.6, 0, 160], [T.three, "rise", 0.35, 0, T.past],
    [T.pastW, "whoosh", 0.35, 0.5], [T.zeroW, "sad", 0.45], [T.lickW, "boing", 0.35], [T.pupW, "bark", 0.5], [T.pupW + 0.6, "chime", 0.3, 0, [659, 784, 988]], [T.liveW, "pop", 0.3],
    [T.again, "scratch", 0.35], [T.fiveW, "ticks", 0.3, 0, T.bothW], [T.run + 0.2, "bark", 0.4, -0.3], [T.sorry, "pop", 0.3],
    [T.bothW, "win", 0.5], [T.bothW + 0.05, "chime", 0.4, 0, [523, 659, 784, 1047]], [T.best, "bark", 0.5], [T.best + 0.4, "bark", 0.4],
    ...[0, 1, 2].map((i) => [T.out + 0.25 + i * 0.25, "pop", 0.4, 0, 700 + 250 * i]),
  ],
};

function street(t, T, hero) {
  const { dad, mom, bro, crowd } = ST; ST.S.add(heroA.root); ST.S.add(heroB.root);
  crowd.forEach((c, i) => { c.root.visible = t < T.mine || c.root.position.x < 0; c.pose({}); c.setFace(i % 3 ? "neutral" : "happy"); idle(c, t, i); });
  dad.pose({ lz: -0.25, rx: -0.2 }); mom.pose({ rz: 0.25, lx: -0.2 }); dad.setFace("happy"); mom.setFace("happy"); idle(dad, t); idle(mom, t, 1);
  bro.pose({ lx: -1.0, rx: -1.0, lz: -0.65, rz: 0.65 }); bro.setFace(t >= T.chillW ? "smirk" : "happy"); idle(bro, t, 2);
  for (const h of [heroA, heroB]) h.bq.visible = t >= T.flowW;
  girl.root.visible = t >= T.one && t < T.zero + 0.5; girl2.root.visible = t >= T.run; pup.dog.visible = t >= T.lick;
  // meeting spot: hero on the sidewalk at z -30 facing down the street (-z)
  const HX = 6.2, HZ = -30;
  if (t < T.mine) { hero.at(6.6, 0.3, 4, Math.PI); hero.pose({}); }
  else if (t < T.panic) { hero.at(6.4, 0.3, -2, 0.2); hero.pose(t >= T.ten ? { lx: -2.6, rx: -2.6, lz: 0.5, rz: -0.5 } : {}); hero.setFace(t >= T.ten ? "shocked" : "neutral"); }
  else if (t < T.zero) { hero.at(HX, 0.3, HZ, Math.PI); hero.pose({ rx: -1.15 }); hero.setFace(t >= T.three ? "locked_in" : "happy"); if (t >= T.past) { hero.headGrp.rotation.y = -ease(lin(t, T.pastW - 0.3, T.pastW + 0.6)) * 1.3; hero.setFace("shocked"); } }
  else if (t < T.lick) { hero.at(HX, 0.3, HZ, Math.PI); hero.pose({ rx: -0.2 }); hero.bq.rotation.x = 1.15 + 1.4; hero.setFace("crying"); }
  else if (t < T.okay) { hero.at(HX, 0.3, HZ, Math.PI); hero.pose({ rx: -0.3, lx: -0.5 }); hero.bq.rotation.x = 1.15 + 1.4; hero.setFace(t >= T.pupW ? "shocked" : "worried"); }
  else { hero.at(HX, 0.3, HZ, t >= T.run ? 2.94 : Math.PI); hero.bq.rotation.x = 1.15; hero.pose(t >= T.both ? { lx: -0.4, rx: -1.0 } : { lx: -1.3, rx: -0.4 }); hero.setFace(t >= T.again && t < T.both ? "shocked" : "happy"); }
  if (t < T.zero) hero.bq.rotation.x = 1.15; hero.headGrp.rotation.y = t >= T.past && t < T.zero ? hero.headGrp.rotation.y : 0;
  idle(hero, t);
  // the first girl walks up the sidewalk and right past
  if (girl.root.visible) { const z = t < T.pastW + 0.1 ? mix(-50, -30, lin(t, T.one, T.pastW + 0.1)) : mix(-30, -14, lin(t, T.pastW + 0.1, T.zero + 0.5)); girl.at(7.6, 0.3, z, 0); girl.walk(t, 9, 0, 0.6); girl.setFace("neutral"); idle(girl, t, 3); }
  // the puppy: licks, gets a hug, then the owner runs up
  if (pup.dog.visible) {
    if (t < T.okay) { pup.dog.position.set(HX - 0.3, 0.3, HZ - 1.6); pup.dog.rotation.y = 0.2; pup.head.rotation.x = Math.sin(t * 10) * 0.25; pup.step(t, 0); pup.tail.rotation.z = Math.sin(t * 16) * 0.6; }
    else { hero.root.updateMatrixWorld(true); const p = hero.root.localToWorld(V(-0.5, 2.6, 1.3)); pup.dog.position.copy(p); pup.dog.rotation.y = hero.root.rotation.y + Math.PI * 0.5; pup.legs.forEach((l) => (l.rotation.x = 0)); pup.tail.rotation.z = Math.sin(t * 16) * 0.6; pup.head.rotation.x = 0; }
  }
  if (girl2.root.visible) { const k = ease(lin(t, T.run, T.sorry)); girl2.at(mix(7.4, 6.8, k), 0.3, mix(-56, HZ - 3.0, k), k >= 1 ? -0.2 : 0); if (k < 1) girl2.walk(t, 14, 0, 1.0); else girl2.pose(t >= T.both ? { lx: -0.5, rx: -0.5 } : { lx: -0.3, rz: -0.2 }); girl2.setFace(t >= T.bothW ? "happy" : t >= T.sorry ? "worried" : "shocked"); idle(girl2, t, 4); }
  // cameras
  if (t < T.par) shot(t, 0, T.par, V(0, 9.6, 12), V(0, 7.6, 4), V(0, 3.2, -24), V(0, 3.4, -24));
  else if (t < T.bro) shot(t, T.par, T.bro, V(-1.2, 5.6, -6.0), V(-0.6, 5.2, -7.6), V(6.2, 3.6, -13.6));
  else if (t < T.mine) shot(t, T.bro, T.mine, V(-1.6, 5.2, -2.0), V(-2.4, 5.0, -3.0), V(-6.6, 3.8, -6.0));
  else if (t < T.ten) shot(t, T.mine, T.ten, V(3.2, 5.4, 6.8), V(4.0, 5.0, 4.6), V(6.4, 4.0, -2));
  else if (t < T.panic) shot(t, T.ten, T.panic, V(5.4, 4.8, 3.4), V(5.8, 4.6, 2.2), V(6.4, 4.6, -2));
  else if (t < T.three) shot(t, T.one, T.three, V(1.0, 5.4, -21), V(1.4, 5.0, -23), V(6.6, 3.4, -40));
  else if (t < T.past) shot(t, T.three, T.past, V(2.4, 4.8, -37.0), V(3.0, 4.6, -35.6), V(HX, 4.4, HZ));
  else if (t < T.zero) shot(t, T.past, T.zero, V(-1.0, 5.0, -29.4), V(-0.6, 5.0, -29.6), V(7.0, 3.4, -30));
  else if (t < T.lick) shot(t, T.zero, T.lick, V(2.6, 4.8, -36.4), V(3.2, 4.6, -35.4), V(HX, 4.2, HZ));
  else if (t < T.pup) shot(t, T.lick, T.pup, V(1.8, 2.8, -34.4), V(2.4, 2.6, -33.8), V(HX - 0.2, 1.6, HZ - 1.0));
  else if (t < T.okay) shot(t, T.pup, T.okay, V(3.0, 2.4, -35.4), V(3.6, 2.2, -34.6), V(HX - 0.3, 1.2, HZ - 1.6));
  else if (t < T.again) shot(t, T.okay, T.again, V(2.2, 4.8, -37.0), V(2.8, 4.6, -36.0), V(HX, 3.6, HZ));
  else if (t < T.run) shot(t, T.again, T.run, V(3.0, 5.4, -35.4), V(3.4, 5.2, -34.6), V(HX, 5.2, HZ));
  else if (t < T.sorry) shot(t, T.run, T.sorry, V(0.6, 5.4, -21), V(1.0, 5.0, -22.4), V(7.0, 3.6, -42));
  else if (t < T.best) shot(t, T.sorry, T.best, V(-0.6, 5.2, -31.4), V(0.4, 5.0, -31.4), V(6.6, 3.8, -31.4));
  else shot(t, T.best, T.out, V(1.6, 4.2, -27.8), V(2.4, 4.0, -28.6), V(HX - 0.2, 3.4, HZ - 0.6));
  follow(ST.sun, V(4, 0, t < T.mine ? -12 : -28));
  R.render(ST.S, cam);
}
function kitchen(t, T, hero) {
  const { bottle, comb } = KI; KI.S.add(heroA.root); KI.S.add(heroB.root);
  for (const h of [heroA, heroB]) h.bq.visible = t >= T.flowW;
  hero.at(-1.0, 0, 3.2, Math.sin(t * 7) * 0.25); hero.setFace(t >= T.flowW ? "locked_in" : "shocked");
  const a = Math.sin(t * 14);
  hero.pose({ lx: -1.6 + a * 0.6, rx: t >= T.flowW ? -1.15 : -1.6 - a * 0.6 }); idle(hero, t);
  hero.root.position.y = Math.abs(Math.sin(t * 9)) * 0.25;
  if (!comb.parent) KI.S.add(comb), KI.S.add(bottle);
  comb.visible = t < T.flowW; hero.root.updateMatrixWorld(true); comb.position.copy(hero.root.localToWorld(V(-0.4, 5.6, 0.4))); comb.rotation.z = 1.4 + a * 0.4;
  bottle.visible = t >= T.colW; bottle.position.copy(hero.root.localToWorld(V(-1.6, 3.4, 1.0)));
  shot(t, T.panic, T.one, V(-1.0, 5.6, 11.6), V(-1.0, 5.4, 10.2), V(-1.0, 3.6, 2.4));
  R.render(KI.S, cam);
}
