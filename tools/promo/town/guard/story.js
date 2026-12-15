// "In this town, the last person to fall asleep has to guard the town until morning." (Coral Corp reel)
const NAT = ["#7A4A26", "#1C1418", "#E8C25A", "#B5651D", "#3A2418", "#C9A27A"];
let ST, KI, FO, hero;
const NIGHT = ctex(512, 1024, (g, w, h) => { const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, "#050A1E"); gr.addColorStop(0.6, "#13204A"); gr.addColorStop(1, "#2A3A6A"); g.fillStyle = gr; g.fillRect(0, 0, w, h); const r = rng(4); g.fillStyle = "#FFFFFF"; for (let i = 0; i < 140; i++) { g.globalAlpha = 0.4 + r() * 0.6; g.beginPath(); g.arc(r() * w, r() * h * 0.55, 0.8 + r() * 1.4, 0, 7); g.fill(); } g.globalAlpha = 1; });
// turn a day scene into night: dark sky + fog, moonlight, no clouds
function nightify(S, fog = 0.02) {
  S.background = NIGHT; S.fog = new THREE.FogExp2("#0E1734", fog);
  S.traverse((o) => { if (o.isHemisphereLight) { o.color.set("#6A7FC0"); o.groundColor.set("#1A2030"); o.intensity = 0.45; } if (o.isDirectionalLight) { o.color.set("#9FB4FF"); o.intensity = 0.55; } if (o.isSprite) o.visible = false; });
  const moon = M(new THREE.SphereGeometry(6, 24, 16), basic("#FFF6D8", { fog: false, toneMapped: false }), [-60, 70, -160], null, S, false);
  return moon;
}
function lantern(S, light = true) {
  const g = new THREE.Group(); if (S) S.add(g); const metal = std({ color: "#2A2A30", metalness: 0.6, roughness: 0.4 });
  M(new THREE.CylinderGeometry(0.32, 0.36, 0.12, 12), metal, [0, 0, 0], null, g); M(new THREE.CylinderGeometry(0.22, 0.32, 0.22, 12), metal, [0, 0.86, 0], null, g);
  M(new THREE.CylinderGeometry(0.26, 0.26, 0.7, 12), basic("#FFC870", { toneMapped: false, transparent: true, opacity: 0.92 }), [0, 0.42, 0], null, g, false);
  for (let i = 0; i < 4; i++) { const a = (i / 4) * Math.PI * 2; M(new THREE.BoxGeometry(0.04, 0.72, 0.04), metal, [Math.cos(a) * 0.27, 0.42, Math.sin(a) * 0.27], null, g); }
  M(new THREE.TorusGeometry(0.18, 0.03, 6, 14, Math.PI), metal, [0, 1.02, 0], null, g);
  if (light) { const l = new THREE.PointLight("#FFB050", 9, 14, 1.6); l.position.y = 0.45; g.add(l); g.light = l; }
  return g;
}
const zzz = (x, y, t, t0, col = C.cream) => { if (t < t0) return; for (let i = 0; i < 3; i++) { const k = ((t - t0) * 0.7 + i / 3) % 1; hud.globalAlpha = 1 - k; htext("Z", x + 30 + k * 40 + i * 6, y - 20 - k * 110, 28 + i * 8, col, { stroke: 7 }); } hud.globalAlpha = 1; };
const lying = (c, x, y, z, ry = 0) => { c.root.position.set(x, y, z); c.root.rotation.set(-Math.PI / 2, 0, 0); c.root.rotateOnWorldAxis(V(0, 1, 0), ry); };

// ---------- sets ----------
function buildStreet() {
  const E = envStreet(), S = E.S; E.moon = nightify(S, 0.014);
  for (const g of S.children) if (g.isGroup && Math.abs(Math.abs(g.position.x) - 3.7) < 0.1 && (Math.abs(g.position.z + 21) < 0.1 || Math.abs(g.position.z + 6.5) < 0.1)) g.position.z -= 80;
  const runners = Array.from({ length: 9 }, (_, i) => { const c = townie(10 + i, NAT[i % 6], { shirt: ["tee#3D9BFF", "stripe#5B4BD6", "tee#FFB13D", "tee#22B8A8", "stripe#D7263D", "tee#F25C9B", "tee#7A4FD6", "tee#3FAE4A", "stripe#1F6FBF"][i] }); c.ph = i; S.add(c.root); return c; });
  const lamps = []; for (let z = 6; z > -100; z -= 20) for (const s of [-1, 1]) { const l = new THREE.PointLight("#FFD9A0", 5, 16, 1.5); l.position.set(s * 4.6, 7.2, z + (s > 0 ? 10 : 0)); S.add(l); lamps.push(l); }
  // lit windows
  for (let i = 0; i < 9; i++) for (const s of [-1, 1]) { const z = 12 - i * 12.5; M(new THREE.PlaneGeometry(1.8, 1.6), basic("#FFD27A", { toneMapped: false }), [s * 11.93, 4.0, z + 1.5], [0, s < 0 ? Math.PI / 2 : -Math.PI / 2, 0], S, false); }
  return { ...E, runners };
}
function buildKitchen() {
  const E = envKitchen(), S = E.S;
  S.traverse((o) => { if (o.isHemisphereLight) o.intensity *= 0.45; if (o.isDirectionalLight) o.intensity *= 0.4; if (o.isAmbientLight) o.intensity *= 0.5; });
  const nightWin = ctex(256, 256, (g, w, h) => { const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, "#070D24"); gr.addColorStop(1, "#1C2A58"); g.fillStyle = gr; g.fillRect(0, 0, w, h); const r = rng(9); g.fillStyle = "#FFFFFF"; for (let i = 0; i < 40; i++) { g.beginPath(); g.arc(r() * w, r() * 150, 1 + r(), 0, 7); g.fill(); } g.fillStyle = "#FFF6D8"; g.beginPath(); g.arc(190, 60, 22, 0, 7); g.fill(); g.fillStyle = "#0B1430"; g.fillRect(0, 205, w, 51); g.fillStyle = "#101A36"; for (const [x, y, r2] of [[188, 110, 44], [160, 130, 30], [214, 126, 32]]) { g.beginPath(); g.arc(x, y, r2, 0, 7); g.fill(); } g.fillStyle = "#FFD27A"; g.fillRect(36, 176, 14, 12); g.fillRect(60, 176, 14, 12); });
  M(new THREE.PlaneGeometry(3.2, 2.9), basic("#FFFFFF", { map: nightWin }), [-1.5, 6.6, -4.12], null, S, false);
  const lamp = new THREE.PointLight("#FFC27A", 14, 18, 1.4); lamp.position.set(-1.0, 8.5, 1.0); S.add(lamp);
  const dad = makeChar({ shirt: "flannel", pants: "khaki", skin: "#F0B892", hair: HC.brown, hairStyle: { bang: -1 }, extra: "stache" }).at(-2.4, 0, -1.85, 0); S.add(dad.root);
  const bowl = M(new THREE.CylinderGeometry(0.7, 0.45, 0.45, 20), std({ color: "#FFFFFF", roughness: 0.3 }), [-2.4, 3.3, 0.15], null, S); M(new THREE.CircleGeometry(0.62, 20), std({ color: "#E08A3C", roughness: 0.4 }), [-2.4, 3.5, 0.15], [-Math.PI / 2, 0, 0], S, false);
  const mom = makeChar(CAST.mom).at(4.0, 0, 0.6, -0.5); S.add(mom.root);
  const sis = makeChar({ shirt: "tee#F25C9B", pants: "denim", skin: "#FFD0A8", hair: HC.brown, hairStyle: { long: true, pony: true, bang: -1 }, scale: 0.7 }).at(1.4, 0, 1.9, -0.3); S.add(sis.root);
  const clock = new THREE.Group(); clock.position.set(4.6, 9.4, -3.95); S.add(clock);
  M(new THREE.CircleGeometry(0.7, 28), std({ color: "#FFF8EA" }), [0, 0, 0], null, clock, false); M(new THREE.TorusGeometry(0.7, 0.07, 8, 28), std({ color: "#1E2433" }), [0, 0, 0], null, clock, false);
  const hand = new THREE.Group(); hand.position.z = 0.02; clock.add(hand); M(new THREE.BoxGeometry(0.07, 0.55, 0.02), basic("#1E2433"), [0, 0.25, 0], null, hand, false);
  return { ...E, dad, bowl, mom, sis, hand };
}
function buildForest() {
  const E = envOutdoor(13, 0.03), S = E.S; E.moon = nightify(S, 0.028); S.traverse((o) => { if (o.isHemisphereLight) o.intensity = 0.9; if (o.isDirectionalLight) o.intensity = 0.9; }); const bag = Bag();
  for (let i = 0; i < 60; i++) { const r = rng(300 + i), x = (r() - 0.5) * 70, z = -6 - r() * 60; if (Math.abs(x) < 3 && z > -18) continue; addTree(bag, x, z, 1.2 + r() * 0.8, 300 + i, true); }
  for (let i = 0; i < 10; i++) { const r = rng(500 + i); addTree(bag, (i % 2 ? 1 : -1) * (9 + r() * 6), 2 - r() * 8, 1.1 + r() * 0.4, 500 + i, true); }
  for (let i = 0; i < 34; i++) { const r = rng(700 + i), sd = i % 2 ? 1 : -1; addTree(bag, sd * (3.6 + r() * 11), -7 - r() * 26, 1.0 + r() * 0.7, 700 + i, true); }
  bag.done(S);
  // a path into the trees, a log to sit on, rocks, a little fence at the forest edge
  M(new THREE.PlaneGeometry(3.2, 50), std({ color: "#5A4A3A", roughness: 1 }), [0, 0.03, -16], [-Math.PI / 2, 0, 0], S, false).receiveShadow = true;
  const log = M(new THREE.CylinderGeometry(0.55, 0.6, 4.2, 14), std({ color: "#6A4A30", roughness: 0.9 }), [-2.6, 0.55, 3.0], [0, 0, Math.PI / 2], S);
  for (const [x, z, s] of [[3.6, 1.6, 0.8], [-5.4, 0.2, 1.1], [4.8, -3.2, 0.6]]) M(new THREE.DodecahedronGeometry(s, 0), std({ color: "#6E7688", roughness: 1, flatShading: true }), [x, s * 0.6, z], [0.3, x, 0], S);
  const fb = Bag(); addFence(fb, -6, 5.6, -2, 5.6, "#8A6A48"); fb.done(S);
  const sign = M(new THREE.PlaneGeometry(2.4, 0.9), basic("#FFFFFF", { map: signTex(["NIGHT GUARD"], "#5C4A2A", "#FFD866", 512, 170, 70) }), [2.4, 2.6, 4.4], [0, -0.3, 0], S, false);
  M(new THREE.CylinderGeometry(0.08, 0.08, 2.6, 8), std({ color: "#5C4A2A" }), [2.4, 1.3, 4.36], null, S);
  const lan = lantern(S), lan2 = lantern(S), lan3 = lantern(S);
  const eyes = [-1, 1].map((s) => M(new THREE.SphereGeometry(0.2, 10, 8), basic("#FFE36A", { toneMapped: false, fog: false }), [s * 0.36, 4.6, -15], null, S, false));
  const oldm = makeChar({ ...CAST.hero, hair: "#F2F2F6", extra: "glasses", scale: 0.86 }); S.add(oldm.root);
  const wh = std({ color: "#F4F4F8", roughness: 0.9 }); M(rb(1.1, 0.7, 0.3, 0.14), wh, [0, -0.42, 0.6], null, oldm.headGrp); M(rb(0.8, 0.5, 0.28, 0.12), wh, [0, -0.85, 0.58], null, oldm.headGrp);
  const kid = makeChar({ shirt: "stripe#5B4BD6", pants: "#3E4A7C", skin: "#C98A5E", hair: HC.black, hairStyle: { bang: 1, spiky: true }, scale: 0.72 }); S.add(kid.root);
  return { ...E, log, lan, lan2, lan3, eyes, oldm, kid };
}

export default {
  ACC: { LAST: "r", ASLEEP: "c", GUARD: "g", TOWN: "c", MORNING: "g", RACES: "o", BED: "c", SOUP: "o", STANDING: "o", "MID-SENTENCE": "o", ALWAYS: "r", LOSE: "r", FOREST: "n", LANTERN: "g", "LANTERN...": "g", "LANTERN?": "g", MOVED: "r", TREES: "n", GLOWING: "g", EYES: "g", OLD: "c", MAN: "c", FORTY: "r", YEARS: "r", NOBODY: "r", SWAP: "c", NO: "r", AGO: "r", KID: "c", FOLLOW: "c" },
  times: (B, wd, st) => ({
    guardW: wd(1, 11), races: st(2), racesW: wd(2, 4), dad: st(3), soupW: wd(3, 6), mom: st(4), standW: wd(4, 4), sis: st(5), midW: wd(5, 4), lose: st(6), loseW: wd(6, 3),
    sit: st(7), lanW: wd(7, 10), moved: st(8, 0.12), movedW: wd(8, 3), eyes: st(9, 0.15), eyesW: wd(9, 1), old: st(10, 0.12), oldW: wd(10, 3), mineW: wd(10, 10), forty: st(11), fortyW: wd(11, 8), swap: st(12), swapW: wd(12, 4),
    hand: st(13), handW: wd(13, 1), sleep: st(14), noW: wd(14, 7), ago: st(15, 0.15), agoW: wd(15, 2), heykid: st(16, 0.12), wantW: wd(16, 2), out: st(17, 0.2),
  }),
  build() { ST = buildStreet(); KI = buildKitchen(); FO = buildForest(); hero = makeChar(CAST.hero); },
  warm: (T) => [0.5, T.dad + 0.3, T.sit + 0.3],
  badges: (T) => [[0, "IN THIS TOWN...", C.cream, C.ink], [T.races, "9:00 PM", C.cyan, C.ink], [T.dad, "MY DAD", C.tang, C.ink], [T.mom, "MY MOM", "#FF7AC0", C.ink], [T.sis, "MY SISTER", C.gold, C.ink], [T.lose, "3:00 AM", "#FF5A4E", C.ink], [T.sit, "ON GUARD", C.gold, C.ink], [T.moved, "LAST NIGHT", "#FF5A4E", C.ink], [T.hand, "UH...", C.cream, C.ink], [T.ago, "40 YEARS LATER", C.gold, C.ink]],
  cuts: (T) => [T.races, T.dad, T.mom, T.sis, T.lose, T.sit, T.moved, T.eyes, T.old, T.forty, T.hand, T.sleep, T.ago, T.heykid],
  frame(t, T) { if (t < T.dad) return street(t, T); if (t < T.sit) return kitchen(t, T); return forest(t, T); },
  overlay(t, T) {
    const bub = (c, dy, s, t0, t1, size = 30) => { if (t >= t0 && t < t1) { const [x, y] = project(c.headGrp, dy); bubble(s, clamp(x, 160, 560), clamp(y, 250, 900), pop(t, t0, 0.3), size); } };
    const zz = (c, t0, dy = 1.0, dx = 0) => { const [x, y] = project(c.headGrp, dy); zzz(clamp(x + dx, 100, 600), y, t, t0); };
    if (t < T.races && t >= T.guardW) stamp("LAST ONE AWAKE = GUARD", W / 2, 360, C.gold, pop(t, T.guardW, 0.3), -0.04, 40);
    if (t >= T.races && t < T.dad && t >= T.racesW) stamp("RACE TO BED!", W / 2, 360, C.cyan, pop(t, T.racesW, 0.3), -0.05, 56);
    if (t >= T.dad && t < T.mom) { if (t >= T.soupW) { zz(KI.dad, T.soupW, 0.6); pill("SPLASH", W / 2 - 120, 700, C.tang, C.ink, 30, pop(t, T.soupW, 0.3)); } }
    if (t >= T.mom && t < T.sis) { if (t >= T.standW) zz(KI.mom, T.standW); }
    if (t >= T.sis && t < T.lose) { bub(KI.sis, 1.5, t < T.midW ? "AND THEN I SAW A—" : "AND THEN I SAW A— zzz", T.sis + 0.15, T.lose, 30); }
    if (t >= T.lose && t < T.sit) { zz(KI.dad, T.lose, 0.6); zz(KI.mom, T.lose); zz(KI.sis, T.lose); if (t >= T.loseW) stamp("I LOSE. AGAIN.", W / 2, 360, "#FF5A4E", pop(t, T.loseW, 0.3), -0.05, 52, C.cream); }
    if (t >= T.sit && t < T.moved && t >= T.lanW) tagAt(FO.lan, 1.0, "MY LANTERN", T.lanW, t, C.gold, 150, -80);
    if (t >= T.eyes && t < T.old) { hud.fillStyle = `rgba(0,0,10,${0.35 * lin(t, T.eyes, T.eyes + 0.4)})`; hud.fillRect(0, 0, W, H); }
    if (t >= T.forty && t < T.hand) { bub(FO.oldm, 1.6, t < T.swap ? "40 YEARS ON GUARD..." : "NOBODY EVER\nSWAPPED WITH ME.", T.forty + 0.1, T.hand, 30); }
    if (t >= T.hand && t < T.ago) { if (t >= T.sleep + 0.3) { const [x, y] = project(FO.oldm.headGrp, 0.4); zzz(clamp(x, 100, 600), y, t, T.sleep + 0.3); } if (t >= T.noW) bub(hero, 1.5, "WAIT—", T.noW, T.ago, 34); }
    if (t >= T.ago && t < T.out) { if (t >= T.agoW && t < T.agoW + 1.6) stamp("40 YEARS LATER", W / 2, 840, C.gold, pop(t, T.agoW, 0.3), -0.04, 52); if (t >= T.wantW - 0.3) bub(FO.oldm, 1.6, "WANT A LANTERN?", T.wantW - 0.3, T.out, 32); }
  },
  cues: (T) => [
    [0, "hum", 0.15, 0, T.dad], ...[T.races, T.dad, T.mom, T.sis, T.lose, T.sit, T.old, T.forty, T.hand, T.ago, T.heykid].map((c) => [c - 0.12, "whoosh", 0.28]), [T.out - 0.1, "whoosh_big", 0.35],
    [T.guardW, "bell", 0.35, 0, 440], [T.racesW, "whoosh_big", 0.4], ...Array.from({ length: 8 }, (_, i) => [T.races + 0.2 + i * 0.16, "thump", 0.2, (i % 3 - 1) * 0.4, 140]),
    [T.soupW, "splash", 0.5], [T.soupW + 0.3, "snore", 0.4], [T.standW, "snore", 0.4], [T.midW + 0.3, "snore", 0.35], [T.loseW, "sad", 0.4], [T.lose, "tick", 0.3, 0, 1800], [T.lose + 0.5, "tick", 0.3, 0, 1800],
    [T.sit, "hum", 0.25, 0, T.eyes], [T.movedW, "crunch", 0.5, -0.3], [T.movedW + 0.4, "crunch", 0.4, 0.3], [T.eyesW, "minor", 0.5], [T.eyesW + 0.05, "boom", 0.35], [T.oldW, "crunch", 0.35], [T.oldW + 0.5, "crunch", 0.3],
    [T.handW, "chime", 0.25, 0, [440, 554, 659]], [T.sleep + 0.2, "thump", 0.5, 0, 90], [T.sleep + 0.5, "snore", 0.45], [T.noW, "scratch", 0.35],
    [T.ago - 0.1, "rise", 0.5, 0, T.agoW], [T.agoW, "minor", 0.5], [T.agoW + 0.1, "boom", 0.4], [T.wantW, "chime", 0.3, 0, [392, 466, 587]],
    ...[0, 1, 2].map((i) => [T.out + 0.25 + i * 0.25, "pop", 0.4, 0, 700 + 250 * i]),
  ],
};

function street(t, T) {
  const { runners } = ST; ST.S.add(hero.root); hero.root.visible = true;
  hero.at(0.6, 0, -8, 0); hero.pose(t >= T.races ? { lx: -0.3, rx: -0.3 } : {}); hero.setFace(t >= T.races ? "worried" : "neutral"); idle(hero, t);
  runners.forEach((c, i) => {
    const side = i % 2 ? 1 : -1, z0 = -6 - i * 3.2;
    if (t < T.races) { c.at(side * 2.6 + (i % 3) * 0.4, 0, z0, side > 0 ? -1.2 : 1.2); c.pose({}); c.setFace("neutral"); }
    else { const k = lin(t, T.races, T.dad); c.at(mix(side * 2.6, side * 10.6, k), 0, z0, side > 0 ? Math.PI / 2 : -Math.PI / 2); c.walk(t, 16, c.ph, 0.9); c.setFace(i % 2 ? "shocked" : "locked_in"); }
    idle(c, t, i);
  });
  if (t < T.races) shot(t, 0, T.races, V(0, 11, 14), V(0, 7.4, 5.6), V(0, 2.6, -22), V(0, 3.0, -20));
  else shot(t, T.races, T.dad, V(-2.4, 5.6, 2.0), V(-1.8, 5.2, 0.6), V(0.6, 2.6, -14));
  follow(ST.sun, V(0, 0, -12));
  R.render(ST.S, cam);
}
function kitchen(t, T) {
  const { dad, mom, sis, hand } = KI; KI.S.add(hero.root); hero.root.visible = t >= T.lose;
  hand.rotation.z = -t * 3;
  dad.at(-2.4, 0, -1.85, 0); const dk = ease(lin(t, T.soupW - 0.15, T.soupW + 0.05)); dad.pose({ lx: -0.4 - dk, rx: -0.4 - dk, hx: dk * 0.95 }); dad.root.rotation.x = dk * 0.35; dad.setFace(t >= T.soupW ? "neutral" : "worried"); idle(dad, t);
  const mk = ease(lin(t, T.standW - 0.2, T.standW + 0.2)); mom.at(4.0, 0, 0.6, -0.5); mom.pose({ hx: mk * 0.45, hz: mk * 0.15, lz: 0.1, rz: -0.1 }); mom.root.rotation.z = Math.sin(t * 1.3) * 0.04 * mk; mom.setFace(t >= T.standW ? "neutral" : "smirk"); idle(mom, t, 1);
  const sk = ease(lin(t, T.midW + 0.2, T.midW + 0.6)); sis.at(1.4, 0, 1.9, -0.3); sis.pose({ rz: sk > 0 ? 0 : 0.8 + Math.sin(t * 9) * 0.3, rx: -0.6 * (1 - sk), hx: sk * 0.5 }); sis.root.rotation.x = sk * 0.2; sis.setFace(t < T.sis ? "neutral" : sk > 0.5 ? "neutral" : "happy"); idle(sis, t, 2);
  hero.at(-0.6, 0, 3.6, 0.15); hero.pose({ lx: -0.2, rx: -0.2 }); hero.setFace("locked_in"); idle(hero, t);
  if (t < T.mom) shot(t, T.dad, T.mom, V(-1.4, 5.4, 6.2), V(-1.8, 5.2, 5.2), V(-2.4, 3.8, -1.2));
  else if (t < T.sis) shot(t, T.mom, T.sis, V(5.6, 5.4, 6.2), V(5.2, 5.2, 5.2), V(4.0, 4.2, 0.4));
  else if (t < T.lose) shot(t, T.sis, T.lose, V(1.2, 3.8, 6.4), V(1.2, 3.6, 5.6), V(1.4, 2.8, 1.6));
  else shot(t, T.lose, T.sit, V(-0.4, 6.4, 12.6), V(-0.5, 5.8, 10.6), V(-0.6, 3.6, 1.2));
  R.render(KI.S, cam);
  // night tint over the kitchen
}
function forest(t, T) {
  const { lan, lan2, lan3, eyes, oldm, kid } = FO; FO.S.add(hero.root); hero.root.visible = t < T.ago;
  const flick = 8 + Math.sin(t * 13) * 0.8 + Math.sin(t * 7.3) * 0.6; [lan, lan2, lan3].forEach((l) => l.light && (l.light.intensity = flick));
  // the hero on the log with his lantern
  if (t < T.hand) { hero.at(-2.2, 0.62, 2.9, Math.PI); hero.legs.forEach((l) => (l.rotation.x = -1.45)); hero.pose({ rx: -0.9, lx: -0.1 }); hero.legs.forEach((l) => (l.rotation.x = -1.45)); hero.setFace(t >= T.movedW ? (t >= T.old ? "shocked" : "worried") : "neutral"); }
  else { hero.at(-1.6, 0, 1.2, Math.PI); hero.pose({ lx: -1.2, rx: -1.2, lz: -0.2, rz: 0.2 }); hero.setFace(t >= T.noW ? "shocked" : "worried"); }
  hero.root.rotation.x = 0; idle(hero, t);
  lan.visible = true;
  if (t < T.handW) { hero.root.updateMatrixWorld(true); lan.position.copy(hero.root.localToWorld(V(0.9, 1.4, 1.3))); } else lan.position.set(-2.6, 0.0, 0.6);
  // the eyes, then the old man walks out of the trees
  eyes.forEach((e) => (e.visible = t >= T.eyes && t < T.old + 0.5));
  if (t >= T.eyes && t < T.old + 0.5) { const blink = Math.sin(t * 2.6) > 0.95 ? 0.1 : 1; eyes.forEach((e) => e.scale.set(1, blink, 1)); }
  oldm.root.visible = t >= T.old;
  if (t >= T.old && t < T.sleep) { const k = ease(lin(t, T.old, T.forty)); oldm.at(mix(0.3, -0.6, k), 0, mix(-15, -1.6, k), 0); oldm.root.rotation.set(0, 0, 0); if (k < 1) oldm.walk(t, 5, 0, 0.35); else oldm.pose({}); oldm.root.rotation.x = 0.1; oldm.setFace("neutral");
    if (t >= T.hand) oldm.pose({ rx: -1.3, rz: 0.1 }); else oldm.pose({ rx: -0.6, rz: 0.1, leg: k < 1 ? oldm.legs[0].rotation.x : 0 }); }
  else if (t >= T.sleep && t < T.ago) { const k = ease(lin(t, T.sleep, T.sleep + 0.5)); if (k < 1) { oldm.at(-0.6, 0, -1.6, 0); oldm.root.rotation.set(-k * Math.PI / 2, 0, 0); oldm.root.position.y = k * 0.6; } else lying(oldm, -0.6, 0.6, -1.6, 0); oldm.setFace("neutral"); oldm.pose({}); }
  else if (t >= T.ago) { oldm.root.rotation.set(0, 0, 0); oldm.at(-2.2, 0.62, 2.9, Math.PI); oldm.legs.forEach((l) => (l.rotation.x = -1.45)); oldm.pose({ rx: t >= T.wantW ? -1.5 : -0.9, lx: -0.1 }); oldm.legs.forEach((l) => (l.rotation.x = -1.45)); oldm.setFace(t >= T.wantW ? "smirk" : "neutral"); }
  idle(oldm, t, 1);
  // his lantern (and later the two the old me keeps)
  lan2.visible = t >= T.old && t < T.ago; if (lan2.visible) { if (t < T.handW + 0.3) { oldm.root.updateMatrixWorld(true); lan2.position.copy(oldm.root.localToWorld(V(1.0, 1.4, 1.3))); } else { hero.root.updateMatrixWorld(true); lan2.position.copy(hero.root.localToWorld(V(0, 2.4, 1.5))); } }
  lan3.visible = t >= T.ago; if (lan3.visible) { oldm.root.updateMatrixWorld(true); lan3.position.copy(oldm.root.localToWorld(V(0.9, 1.4, 1.3))); lan.position.set(-3.6, 0, 3.4); }
  // the new kid
  kid.root.visible = t >= T.heykid - 0.6; if (kid.root.visible) { const k = ease(lin(t, T.heykid - 0.6, T.wantW)); kid.at(mix(-6.4, -3.1, k), 0, mix(-5.0, -0.5, k), mix(0.6, 0.24, k)); if (k < 1) kid.walk(t, 8, 0, 0.4); else kid.pose({}); kid.setFace(t >= T.wantW ? "shocked" : "worried"); idle(kid, t); }
  // cameras
  if (t < T.moved) shot(t, T.sit, T.moved, V(4.6, 6.2, 13.0), V(3.4, 5.4, 10.6), V(-1.6, 2.8, -1.0));
  else if (t < T.eyes) shot(t, T.moved, T.eyes, V(-6.6, 4.4, 5.6), V(-6.2, 4.3, 5.0), V(-1.0, 3.4, -14));
  else if (t < T.old) shot(t, T.eyes, T.old, V(-0.6, 4.4, 0.0), V(-0.3, 4.5, -4.0), V(0, 4.5, -15));
  else if (t < T.forty) shot(t, T.old, T.forty, V(0.9, 4.4, 4.4), V(0.8, 4.2, 3.6), V(-0.4, 3.6, -6));
  else if (t < T.hand) shot(t, T.forty, T.hand, V(-3.8, 4.6, 3.0), V(-3.6, 4.4, 2.4), V(-0.6, 4.0, -1.6));
  else if (t < T.ago) shot(t, T.hand, T.ago, V(5.4, 5.0, 3.4), V(5.0, 4.8, 3.0), V(-1.2, 2.0, -0.4));
  else if (t < T.heykid) shot(t, T.ago, T.heykid, V(-1.6, 3.6, -3.4), V(-1.8, 3.8, -2.2), V(-2.2, 3.4, 2.9));
  else shot(t, T.heykid, T.out, V(2.0, 4.4, -4.4), V(1.6, 4.2, -3.8), V(-2.6, 3.0, 1.6));
  follow(FO.sun, V(0, 0, 0));
  R.render(FO.S, cam);
}
