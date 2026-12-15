// "In this town, your shadow does what you're actually thinking." (Coral Corp reel)
const NAT = ["#7A4A26", "#1C1418", "#E8C25A", "#B5651D", "#3A2418", "#C9A27A"];
let ST, FA, TW, hero, ava, mayor, zoe, ollie, shMayor, shHero, shZoe, ground1;
// ---------- shadows: real sun shadows. A character whose shadow "thinks" differently has an invisible double
// at the same spot that casts the shadow instead (it never draws, only casts), so every shadow lines up with the light.
const INVIS = new THREE.MeshBasicMaterial({ colorWrite: false, depthWrite: false });
const SH_M = INVIS;
function puppet(opts, extra) {
  const c = makeChar(opts); if (extra) extra(c);
  c.root.traverse((o) => { if (o.isMesh) { o.material = INVIS; o.castShadow = true; o.receiveShadow = false; } });
  c.g = c.root; return c;
}
function castOn(c, on) { if (c._cast === on) return; c._cast = on; c.root.traverse((o) => { if (o.isMesh && o.material !== INVIS) o.castShadow = on; }); }
function place(p, c) { p.root.position.copy(c.root.position); p.root.rotation.set(0, c.root.rotation.y, 0); }
const SUNSET = ctex(16, 512, (g, w, h) => { const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, "#3A2E7A"); gr.addColorStop(0.45, "#E2668A"); gr.addColorStop(0.75, "#FF9A4A"); gr.addColorStop(1, "#FFD08A"); g.fillStyle = gr; g.fillRect(0, 0, w, h); });
const NIGHTSKY = ctex(512, 1024, (g, w, h) => { const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, "#050A1E"); gr.addColorStop(0.6, "#13204A"); gr.addColorStop(1, "#2A3A6A"); g.fillStyle = gr; g.fillRect(0, 0, w, h); const r = rng(4); g.fillStyle = "#FFF"; for (let i = 0; i < 140; i++) { g.globalAlpha = 0.4 + r() * 0.6; g.beginPath(); g.arc(r() * w, r() * h * 0.55, 0.8 + r() * 1.4, 0, 7); g.fill(); } g.globalAlpha = 1; });
// time of day for a set: "noon" | "sunset" | "night"
function setTime(E, mode) {
  if (!E.hemi) E.S.traverse((o) => { if (o.isHemisphereLight) E.hemi = o; if (o.isSprite) (E.clouds = E.clouds || []).push(o); });
  if (!E.sky0) { E.sky0 = E.S.background; E.fog0 = E.S.fog.color.clone(); }
  const s = E.sun;
  if (mode === "noon") { E.S.background = E.sky0; E.S.fog.color.copy(E.fog0); E.hemi.color.set("#CFE8FF"); E.hemi.groundColor.set("#7A9A5A"); E.hemi.intensity = 1.25; s.color.set("#FFF6E4"); s.intensity = 2.8; s.castShadow = true; (E.clouds || []).forEach((c) => (c.visible = true)); }
  if (mode === "sunset") { E.S.background = SUNSET; E.S.fog.color.set("#F2A27A"); E.hemi.color.set("#FFB08A"); E.hemi.groundColor.set("#5A3A5A"); E.hemi.intensity = 0.42; s.color.set("#FFA466"); s.intensity = 2.9; s.castShadow = true; (E.clouds || []).forEach((c) => (c.visible = true)); }
  if (mode === "night") { E.S.background = NIGHTSKY; E.S.fog.color.set("#0E1734"); E.hemi.color.set("#6A7FC0"); E.hemi.groundColor.set("#1A2030"); E.hemi.intensity = 0.5; s.color.set("#9FB4FF"); s.intensity = 0.5; s.castShadow = false; (E.clouds || []).forEach((c) => (c.visible = false)); }
}
const WHITESUIT = ctex(256, 256, (g, w, h) => { g.fillStyle = "#F6F4F0"; g.fillRect(0, 0, w, h); speck(g, w, h, 0.05, 3, 900); g.fillStyle = "#DCD8D0"; g.beginPath(); g.moveTo(w / 2 - 46, 0); g.lineTo(w / 2, 110); g.lineTo(w / 2 + 46, 0); g.fill(); g.fillStyle = "#87CEEB"; g.fillRect(w / 2 - 22, 0, 44, 60); g.fillStyle = "#D7263D"; g.beginPath(); g.moveTo(w / 2 - 10, 12); g.lineTo(w / 2 + 10, 12); g.lineTo(w / 2 + 7, 100); g.lineTo(w / 2, 112); g.lineTo(w / 2 - 7, 100); g.fill(); g.fillStyle = "#FFC93C"; g.beginPath(); g.arc(70, 150, 12, 0, 7); g.fill(); });
const SASH = signTex(["MAYOR"], "#D7263D", "#FFD866", 512, 96, 70);
function sash(c) { const m = M(new THREE.PlaneGeometry(0.55, 2.7), basic("#FFFFFF", { map: SASH }), [0, 3.0, 0.53], [0, 0, 0.62], c.root, false); m.material.map.center.set(0.5, 0.5); m.material.map.rotation = Math.PI / 2; m.visible = false; return m; }
// clock tower prop with moving hands
function clockTower(S, x, z, s = 1) {
  const g = new THREE.Group(); g.position.set(x, 0, z); g.scale.setScalar(s); S.add(g); const wall = std({ color: "#E8D6B8", roughness: 0.8 }), trim = std({ color: "#8A5A3C" });
  M(rb(5, 16, 5, 0.1), wall, [0, 8, 0], null, g); M(rb(5.6, 0.6, 5.6, 0.1), trim, [0, 16.2, 0], null, g); M(new THREE.ConeGeometry(4.2, 5, 4), std({ color: "#3D5A8A", roughness: 0.6 }), [0, 19, 0], [0, Math.PI / 4, 0], g);
  const face = ctex(256, 256, (c, w, h) => { c.fillStyle = "#FFF8EA"; c.beginPath(); c.arc(128, 128, 124, 0, 7); c.fill(); c.lineWidth = 10; c.strokeStyle = "#1E2433"; c.stroke(); c.fillStyle = "#1E2433"; c.font = "900 30px Montserrat"; c.textAlign = "center"; c.textBaseline = "middle"; for (let i = 1; i <= 12; i++) { const a = (i / 12) * Math.PI * 2; c.fillText(String(i), 128 + Math.sin(a) * 96, 128 - Math.cos(a) * 96); } });
  M(new THREE.CircleGeometry(1.8, 32), basic("#FFFFFF", { map: face }), [0, 13, 2.52], null, g, false);
  const hr = new THREE.Group(), mn = new THREE.Group(); hr.position.set(0, 13, 2.56); mn.position.set(0, 13, 2.58); g.add(hr); g.add(mn);
  M(new THREE.BoxGeometry(0.16, 0.95, 0.04), basic("#1E2433"), [0, 0.42, 0], null, hr, false); M(new THREE.BoxGeometry(0.1, 1.4, 0.04), basic("#1E2433"), [0, 0.65, 0], null, mn, false);
  M(rb(1.6, 2.6, 0.2, 0.06), trim, [0, 1.3, 2.52], null, g);
  return { g, set(hours) { mn.rotation.z = -((hours % 1) * Math.PI * 2); hr.rotation.z = -((hours % 12) / 12) * Math.PI * 2; } };
}
function gear(S, x, y, z, r, teeth, col) { const g = new THREE.Group(); g.position.set(x, y, z); S.add(g); const m = std({ color: col, metalness: 0.7, roughness: 0.35 }); M(new THREE.CylinderGeometry(r, r, 0.5, 32), m, [0, 0, 0], [Math.PI / 2, 0, 0], g); for (let i = 0; i < teeth; i++) { const a = (i / teeth) * Math.PI * 2; M(new THREE.BoxGeometry(0.5, 0.6, 0.5), m, [Math.cos(a) * (r + 0.2), Math.sin(a) * (r + 0.2), 0], [0, 0, a], g); } M(new THREE.CylinderGeometry(0.3, 0.3, 0.8, 12), std({ color: "#3A3A44" }), [0, 0, 0], [Math.PI / 2, 0, 0], g); return g; }
function flashlight(c, S) { const g = new THREE.Group(); M(new THREE.CylinderGeometry(0.14, 0.18, 0.8, 10), std({ color: "#333" }), [0, 0, 0], null, g); g.position.set(0, -2.0, 0.3); g.rotation.x = 1.4; c.armRPiv.add(g); const l = new THREE.SpotLight("#FFF2C8", 30, 26, 0.45, 0.5, 1.4); l.position.set(0, 0.5, 0); const tg = new THREE.Object3D(); tg.position.set(0, 6, 0); g.add(l); g.add(tg); l.target = tg; M(new THREE.ConeGeometry(1.2, 5, 16, 1, true), new THREE.MeshBasicMaterial({ color: "#FFF6D0", transparent: true, opacity: 0.12, depthWrite: false, side: THREE.DoubleSide }), [0, 2.9, 0], [Math.PI, 0, 0], g, false); return g; }

// ---------- sets ----------
function buildStreet() {
  const E = envStreet(), S = E.S;
  for (const g of S.children) if (g.isGroup && Math.abs(Math.abs(g.position.x) - 3.7) < 0.1 && (Math.abs(g.position.z + 21) < 0.1 || Math.abs(g.position.z + 6.5) < 0.1)) g.position.z -= 80;
  E.dog.position.set(-7.4, 0.3, -70);
  S.traverse((o) => { if (o.isInstancedMesh && (o.geometry.type === "IcosahedronGeometry" || o.geometry.type === "ConeGeometry")) o.castShadow = false; }); // leafy crowns don't shade the house fronts

  const walkers = [[-6.2, -6, 0], [6.4, -10, 0], [-6.6, -14, 0], [6.2, -18, 0], [-6.4, -22, 0], [6.6, -26, 0]].map(([x, z, r], i) => { const o = { shirt: ["tee#3D9BFF", "stripe#5B4BD6", "tee#FFB13D", "tee#22B8A8", "stripe#D7263D", "tee#F25C9B"][i] }; const c = townie(60 + i, NAT[i % 6], o).at(x, 0.3, z, r); c.home = [x, z]; c.sh = puppet(c.o); castOn(c, false); S.add(c.root); S.add(c.sh.g); return c; });
  // signs for the closing montage
  const parkSign = new THREE.Group(); S.add(parkSign); parkSign.position.set(8.0, 0.3, 9.0); M(new THREE.CylinderGeometry(0.1, 0.1, 3.4, 8), std({ color: "#6A4A30" }), [-1.2, 1.7, 0], null, parkSign); M(new THREE.CylinderGeometry(0.1, 0.1, 3.4, 8), std({ color: "#6A4A30" }), [1.2, 1.7, 0], null, parkSign);
  M(rb(3.4, 1.4, 0.16, 0.05), std({ color: "#3FAE4A" }), [0, 3.0, 0], null, parkSign); M(new THREE.PlaneGeometry(3.1, 1.1), basic("#FFF", { map: signTex(["CITY PARK"], "#3FAE4A", "#FFF8F2", 512, 180, 90) }), [0, 3.0, 0.09], null, parkSign, false);
  const closedT = signTex(["CLOSED"], "#D7263D", "#FFF8F2", 512, 160, 110); const closed1 = M(new THREE.PlaneGeometry(2.6, 0.8), basic("#FFF", { map: closedT }), [0, 3.0, 0.2], [0, 0, -0.18], parkSign, false);
  const lib = new THREE.Group(); S.add(lib); lib.position.set(-9.0, 0.3, -2.0); lib.rotation.y = Math.PI / 2; M(rb(6, 4.4, 0.4, 0.06), std({ color: "#C9A27A" }), [0, 2.2, 0], null, lib); M(rb(1.6, 2.8, 0.1, 0.04), std({ color: "#6A4A30" }), [0, 1.4, 0.24], null, lib);
  M(new THREE.PlaneGeometry(4.6, 1.0), basic("#FFF", { map: signTex(["LIBRARY"], "#1F6FBF", "#FFF8F2", 512, 110, 80) }), [0, 3.7, 0.22], null, lib, false); const closed2 = M(new THREE.PlaneGeometry(2.6, 0.8), basic("#FFF", { map: closedT }), [0, 2.2, 0.32], [0, 0, 0.15], lib, false);
  const pool = new THREE.Group(); S.add(pool); pool.position.set(11.0, 0, 6.0); M(rb(7, 0.8, 4.6, 0.1), std({ color: "#F2EDE4" }), [0, 0.4, 0], null, pool); M(new THREE.PlaneGeometry(6.4, 4.0), std({ color: "#FFC93C", metalness: 0.9, roughness: 0.15, emissive: "#7A5200", emissiveIntensity: 0.35 }), [0, 0.82, 0], [-Math.PI / 2, 0, 0], pool, false);
  const bush = M(new THREE.SphereGeometry(1.6, 14, 10), std({ color: "#3E8E3A", roughness: 0.9, flatShading: true }), [6.3, 1.3, -6.0], null, S); bush.scale.set(1.2, 0.85, 1);
  return { ...E, walkers, parkSign, lib, pool, bush, closed1, closed2 };
}
function buildFair() {
  const E = envFair({ award: "MAYOR McGRIN", names: ["POPCORN", "LEMONADE", "CANDY", "VOTE!"] }), S = E.S;
  const crowd = Array.from({ length: 18 }, (_, i) => { const r = rng(500 + i); const o = { shirt: ["tee#3D9BFF", "stripe#5B4BD6", "tee#FFB13D", "tee#22B8A8", "stripe#D7263D", "tee#F25C9B", "tee#7A4FD6", "tee#3FAE4A", "stripe#1F6FBF"][i % 9] }; const c = townie(80 + i, NAT[i % 6], o).at((i % 9 - 4) * 2.1 + (r() - 0.5) * 0.6, 0, 2.4 + Math.floor(i / 9) * 2.6 + r() * 0.5, Math.PI + (r() - 0.5) * 0.4); c.ph = i; S.add(c.root); return c; });
  const tower = clockTower(S, -14, -13, 1);
  const glow = M(new THREE.PlaneGeometry(14, 7.6), new THREE.MeshBasicMaterial({ color: "#FFB070", transparent: true, opacity: 0.0, depthWrite: false, blending: THREE.AdditiveBlending, fog: false }), [0, 5.2, -11.16], null, S, false); glow.renderOrder = 1;
  const coins = Array.from({ length: 10 }, () => M(new THREE.CylinderGeometry(0.32, 0.32, 0.06, 16), INVIS, [0, -50, 0], [Math.PI / 2, 0, 0], S));
  const half = (sg) => { const sh = new THREE.Shape(); const P = [[0, 0], [0.2, 0], [0.2, 0.5], [1.2, 0.5], [0.6, 1.25], [1.0, 1.25], [0.45, 2.0], [0.75, 2.0], [0, 2.9]]; sh.moveTo(0, 0); for (const [x, y] of P) sh.lineTo(x * sg, y); return new THREE.ExtrudeGeometry(sh, { depth: 0.05, bevelEnabled: false }); };
  const paper = [-1, 1].map((sg) => M(half(sg), INVIS, [0, -50, 0], null, S));
  crowd.forEach((c) => castOn(c, false));
  // a light canvas over the navy backdrop so shadows read on it (lit material, receives shadows)
  S.traverse((o) => { if (o.isMesh && o.geometry.type === "PlaneGeometry" && Math.abs(o.geometry.parameters.width - 5.6) < 0.01) o.visible = false; });
  const canvasT = ctex(1024, 340, (g, w, h) => { g.fillStyle = "#F7EBD6"; g.fillRect(0, 0, w, h); const r = rng(9); g.fillStyle = "#F1D58A"; for (let i = 0; i < 26; i++) { star(g, r() * w, 70 + r() * (h - 80), 8 + r() * 10); g.fill(); } g.fillStyle = "#1E3A8A"; g.fillRect(0, 0, w, 58); g.font = "900 40px Montserrat"; g.fillStyle = "#FFD866"; g.textAlign = "center"; g.textBaseline = "middle"; g.fillText("MAYOR McGRIN  \u2605  SPEECH DAY", w / 2, 31); });
  M(new THREE.PlaneGeometry(14.6, 4.9), std({ map: canvasT, roughness: 0.85 }), [0, 3.65, -11.17], null, S, false).receiveShadow = true;
  return { ...E, crowd, tower, coins, paper, glow };
}
function buildTower() {
  const S = new THREE.Scene(); S.background = new THREE.Color("#0A0E1C"); S.fog = new THREE.FogExp2("#0A0E1C", 0.02);
  S.add(new THREE.HemisphereLight("#8A9AD0", "#3A2A30", 1.3)); const lamp = new THREE.PointLight("#FFC27A", 18, 22, 1.4); lamp.position.set(-2, 9, 2); S.add(lamp); const sun = keyLight(S, "#7A8AC0", 0.4, [10, 20, 10], [0, 0, 0], 12, 512); sun.castShadow = false;
  const brick = std({ map: BRICK, roughness: 0.9, color: "#9A8A88" }); M(new THREE.BoxGeometry(24, 20, 0.5), brick, [0, 10, -6], null, S); M(new THREE.BoxGeometry(0.5, 20, 16), brick, [-9, 10, 0], null, S); M(new THREE.BoxGeometry(0.5, 20, 16), brick, [9, 10, 0], null, S);
  M(new THREE.PlaneGeometry(24, 20), std({ map: PLANKS, roughness: 0.8 }), [0, 0, 0], [-Math.PI / 2, 0, 0], S, false).receiveShadow = true;
  const gears = [[-3.6, 7.2, -5.3, 3.0, 18, "#C8A24A"], [2.2, 9.6, -5.2, 2.0, 12, "#B0B4BC"], [5.0, 5.6, -5.3, 1.6, 10, "#C8A24A"], [-0.4, 3.6, -5.2, 1.3, 9, "#B0B4BC"]].map(([x, y, z, r, n, c]) => gear(S, x, y, z, r, n, c));
  const lever = new THREE.Group(); lever.position.set(0.8, 0, -3.6); S.add(lever); M(rb(1.2, 1.6, 1.0, 0.08), std({ color: "#4A4A54" }), [0, 0.8, 0], null, lever); const arm = new THREE.Group(); arm.position.set(0, 1.6, 0); lever.add(arm); M(new THREE.CylinderGeometry(0.1, 0.1, 2.4, 8), std({ color: "#8A8A94", metalness: 0.6 }), [0, 1.2, 0], null, arm); M(new THREE.SphereGeometry(0.3, 12, 10), std({ color: "#D7263D" }), [0, 2.4, 0], null, arm);
  const moon = new THREE.PointLight("#9FB4FF", 6, 20, 1.5); moon.position.set(6, 12, 2); S.add(moon);
  return { S, sun, gears, arm };
}

export default {
  ACC: { SHADOW: "c", "SHADOW.": "c", "THINKING.": "c", NOBODY: "r", HIDE: "r", ZOE: "p", OLLIE: "o", "LAUGHING.": "r", MCGRIN: "o", "MCGRIN.": "o", "SMILING,": "g", TWELVE: "g", "NOON.": "g", "NOON,": "g", "CLOSED.": "r", GOLD: "g", "TRUTH.": "c", SUN: "o", "DOWN.": "o", AVA: "p", CLOCK: "c", "TOWER.": "c", SIX: "r", "HOURS.": "r", "P.M.": "r", "LOW.": "o", STRETCHED: "c", COINS: "g", "PARK.": "r", WHOLE: "o", RAN: "r", "BEHIND.": "c", "MAYOR.": "g", HUMBLE: "c", "EVERYONE.": "c", "CROWN.": "g", FOLLOW: "c" },
  times: (B, wd, st) => ({
    shW: wd(1, 4), hide: st(2), zoe: st(3), loveW: wd(3, 4), herW: wd(3, 7), mc: st(4), smilW: wd(4, 5), noW: wd(4, 7), noon: st(5), twelveW: wd(5, 7), par: st(6), parW: wd(6, 3),
    closed: st(7), libW: wd(7, 4), goldW: wd(7, 7), truth: st(8), sunW: wd(8, 10), sneak: st(9), avaW: wd(9, 12), turn: st(10), backW: wd(10, 6), stage: st(11), butW: wd(11, 7), sixW: wd(11, 11),
    low: st(12), strW: wd(12, 6), stuff: st(13), tearW: wd(13, 7), laughW: wd(13, 11), saw: st(14), ran: st(15), leftW: wd(15, 5), made: st(16), mayorW: wd(16, 5), speech: st(17), iW: wd(17, 6), look: st(18), myW: wd(18, 5), crown: st(19), crownW: wd(19, 4), out: st(20, 0.2),
  }),
  build() {
    ST = buildStreet(); FA = buildFair(); TW = buildTower();
    hero = makeChar(CAST.hero); hero.sash = sash(hero);
    ava = makeChar({ shirt: "tee#22B8A8", pants: "denim", skin: "#C98A5E", hair: HC.pink, hairStyle: { long: true, pony: true, bang: 1 }, scale: 0.8 });
    const mo = { shirt: "suit", pants: "#F2F0EA", skin: "#F2C9A8", hair: HC.black, hairStyle: { bang: -1 }, scale: 1.08 };
    mayor = makeChar(mo); reshirt(mayor, WHITESUIT); mayor.sash = sash(mayor); mayor.sash.visible = true;
    zoe = makeChar({ shirt: "stripe#FFB13D", pants: "denim", skin: "#F0B892", hair: "#E8C25A", hairStyle: { long: true, bang: 1 }, scale: 0.82 });
    ollie = makeChar({ shirt: "tee#7A4FD6", pants: "khaki", skin: "#C98A5E", hair: HC.green, hairStyle: { bang: 0, spiky: true }, scale: 0.82 });
    shMayor = puppet(mo); shHero = puppet(CAST.hero, (c) => { M(new THREE.CylinderGeometry(0.75, 0.6, 0.6, 5, 1, true), SH_M, [0, 1.55, 0], null, c.headGrp); for (let i = 0; i < 5; i++) { const a = (i / 5) * Math.PI * 2; M(new THREE.ConeGeometry(0.16, 0.5, 6), SH_M, [Math.cos(a) * 0.65, 2.05, Math.sin(a) * 0.65], null, c.headGrp); } const bag = M(new THREE.SphereGeometry(0.6, 12, 10), SH_M, [0, -2.3, 0.2], null, c.armRPiv); c.bag = bag; }); shHero.crownParts = true;
    shZoe = puppet({ shirt: "stripe#FFB13D", pants: "denim", skin: "#F0B892", hair: "#E8C25A", hairStyle: { long: true, bang: 1 }, scale: 0.82 });
    for (const c of [shMayor, shHero, shZoe]) c.root.visible = true;
  },
  warm: (T) => [0.5, T.mc + 0.3, T.sneak + 0.3, T.stage + 0.3],
  badges: (T) => [[0, "IN THIS TOWN...", C.cream, C.ink], [T.zoe, "ZOE + OLLIE", C.gold, C.ink], [T.mc, "MAYOR McGRIN", C.cream, C.ink], [T.noon, "12:00 NOON", C.gold, C.ink], [T.closed, "THIS YEAR", "#FF5A4E", C.ink], [T.truth, "ME", C.cyan, C.ink], [T.sneak, "THE NIGHT BEFORE", "#9FB4FF", C.ink], [T.stage, "SPEECH DAY", C.gold, C.ink], [T.made, "NEW MAYOR", "#FF7AC0", C.ink], [T.look, "...", C.cream, C.ink]],
  cuts: (T) => [T.hide, T.zoe, T.mc, T.noon, T.par, T.parW - 0.1, T.closed, T.libW - 0.1, T.goldW - 0.1, T.truth, T.sneak, T.turn, T.stage, T.low, T.stuff, T.saw, T.ran, T.made, T.speech, T.look, T.crown],
  frame(t, T) {
    if (t < T.mc) return street(t, T); if (t < T.par) return fair(t, T); if (t < T.sneak) return street(t, T);
    if (t < T.avaW + 0.6) return fair(t, T); if (t < T.stage) return tower(t, T); return fair(t, T);
  },
  overlay(t, T) {
    const bub = (c, dy, s, t0, size = 30, dx = 0) => { const [x, y] = project(c.headGrp, dy); bubble(s, clamp(x + dx, 170, 550), clamp(y, 260, 900), pop(t, t0, 0.3), size); };
    if (t >= T.shW && t < T.hide) stamp("SHADOWS DON'T LIE", W / 2, 380, C.cyan, pop(t, T.shW + 0.3, 0.3), -0.04, 50);
    if (t >= T.zoe && t < T.mc) { if (t >= T.zoe + 0.3) bub(zoe, 1.6, "I LOVE YOUR HAIRCUT!", T.zoe + 0.3, 30, -40); if (t >= T.herW) pill("HA HA HA", W / 2 + 170, 290, "#FF5A4E", C.ink, 34, pop(t, T.herW, 0.3)); }
    if (t >= T.mc && t < T.noon) { if (t >= T.noW) stamp("NO SHADOW?!", W / 2, 360, "#FF5A4E", pop(t, T.noW, 0.3), -0.05, 56, C.cream); }
    if (t >= T.noon && t < T.closed) { if (t >= T.twelveW || t >= T.par) pill("12:00", W / 2, 420, C.gold, C.ink, 56, t < T.par ? pop(t, T.twelveW, 0.3) : 1); }
    if (t >= T.closed && t < T.truth) { if (t >= T.goldW) stamp("GOLD POOL", W / 2, 380, C.gold, pop(t, T.goldW, 0.3), -0.04, 56); }
    if (t >= T.truth && t < T.sneak && t >= T.sunW) pill("WAIT FOR SUNSET", W / 2, 420, C.tang, C.ink, 36, pop(t, T.sunW, 0.3));
    if (t >= T.turn && t < T.stage) { const k = ease(lin(t, T.turn + 0.3, T.stage - 0.3)); const hh = 12 - 6 * k; pill(`${Math.floor(hh)}:${String(Math.floor((hh % 1) * 60)).padStart(2, "0")}`, W / 2, 420, C.cyan, C.ink, 56, 1); if (t >= T.backW) stamp("-6 HOURS", W / 2, 560, "#FF5A4E", pop(t, T.backW, 0.3), -0.05, 50, C.cream); }
    if (t >= T.stage && t < T.low) { pill(t < T.butW ? "12:00" : "REALLY 6:00 PM", W / 2, 420, t < T.butW ? C.gold : "#FF5A4E", C.ink, 44, t < T.butW ? 1 : pop(t, T.butW, 0.3)); }
    if (t >= T.saw && t < T.ran) { hud.globalAlpha = 0.9; htext("!!", W / 2, 520, 120 * pop(t, T.saw, 0.3), "#FF5A4E", { stroke: 12 }); hud.globalAlpha = 1; }
    if (t >= T.made && t < T.speech && t >= T.mayorW) { stamp("MAYOR!", W / 2, 380, "#FF7AC0", pop(t, T.mayorW, 0.3), -0.05, 70); confetti(T.mayorW, t, 60); }
    if (t >= T.speech && t < T.look && t >= T.iW - 0.2) bub(hero, 1.6, "I JUST WANT WHAT'S\nBEST FOR EVERYONE :)", T.iW - 0.2, 28);
    if (t >= T.crown && t < T.out && t >= T.crownW) stamp("...UH OH.", W / 2, 380, "#FF5A4E", pop(t, T.crownW + 0.3, 0.3), -0.05, 60, C.cream);
  },
  cues: (T) => [
    [0, "birds", 0.16, 0, T.mc], [T.par, "birds", 0.18, 0, T.sneak],
    ...[T.hide, T.zoe, T.mc, T.noon, T.par, T.closed, T.truth, T.sneak, T.turn, T.stage, T.low, T.stuff, T.ran, T.made, T.speech, T.look].map((c) => [c - 0.12, "whoosh", 0.26]), [T.out - 0.1, "whoosh_big", 0.35],
    [T.shW + 0.3, "ding", 0.35], [T.herW, "laugh", 0.4, 0.3, [240, 6, 7]], [T.noW, "minor", 0.35], [T.twelveW, "bell", 0.5, 0, 392], [T.twelveW + 0.6, "bell", 0.4, 0, 392], [T.par, "applause", 0.22, 0, T.closed],
    [T.closed + 0.3, "thump", 0.4, 0, 120], [T.libW + 0.2, "thump", 0.4, 0, 110], [T.goldW, "splash", 0.45], [T.goldW + 0.1, "coin", 0.4],
    [T.sneak, "hum", 0.2, 0, T.stage], [T.avaW + 0.6, "rattle", 0.35], [T.turn + 0.2, "rise", 0.35, 0, T.backW], [T.backW, "ticks", 0.35, 0, T.stage], [T.backW, "boom", 0.4],
    [T.stage, "applause", 0.2, 0, T.low], [T.sixW, "minor", 0.4], [T.strW, "rise", 0.35, 0, T.stuff], [T.stuff + 0.2, "coin", 0.4], [T.stuff + 0.5, "coin", 0.35], [T.tearW, "crunch", 0.5], [T.laughW, "laugh", 0.5, 0, [110, 8, 5]],
    [T.saw, "gasp", 0.55], [T.ran + 0.2, "whoosh_big", 0.4], [T.leftW, "laugh", 0.3, 0, [110, 6, 5]], [T.mayorW, "win", 0.5], [T.mayorW, "applause", 0.35, 0, T.speech + 1],
    [T.look + 0.3, "drumroll", 0.3, 0, T.crownW], [T.crownW, "minor", 0.5], [T.crownW + 0.05, "boom", 0.45],
    ...[0, 1, 2].map((i) => [T.out + 0.25 + i * 0.25, "pop", 0.4, 0, 700 + 250 * i]),
  ],
};

const hideAll = () => { for (const c of [hero, ava, mayor, zoe, ollie]) c.root.visible = false; for (const s of [shMayor, shHero, shZoe]) s.g.visible = false; };
const show = (c, S) => { S.add(c.root); c.root.visible = true; c.root.rotation.set(0, c.root.rotation.y, 0); return c; };
const sh = (s, S) => { S.add(s.g); s.g.visible = true; return s; };
function street(t, T) {
  const S = ST.S; hideAll(); const noon = t >= T.par && t < T.truth;
  setTime(ST, noon ? "noon" : "sunset");
  ST.walkers.forEach((c, i) => { const z = mix(-6 - i * 4, -2 - i * 4, (t * 0.05 + i * 0.1) % 1); c.at(c.home[0], 0.3, c.home[1], 0); c.walk(t, 7, i, 0.5); c.setFace(i % 2 ? "neutral" : "happy"); idle(c, t, i); c.sh.g.visible = true; place(c.sh, c); if (noon) { c.sh.pose({}); c.sh.walk(t, 7, i, 0.5); } else { c.sh.pose({ lz: i === 1 ? 2.6 + Math.sin(t * 6) * 0.4 : 0, rz: i === 3 ? -2.4 : 0, hx: i === 3 ? -0.5 : 0 }); c.sh.walk(t, 7, i, 0.5); if (i === 1) c.sh.armLPiv.rotation.z = 2.6 + Math.sin(t * 6) * 0.4; } });
  if (t < T.zoe) {
    const [a, b] = [ST.walkers[1], ST.walkers[3]]; a.at(9.0, 0.3, -14.0, -Math.PI / 2 - 0.5); b.at(8.6, 0.3, -16.6, -Math.PI / 2 + 0.5);
    for (const c of [a, b]) { c.pose({ lz: 0.15, rz: -0.15 }); c.setFace("happy"); place(c.sh, c); }
    const d = Math.sin(t * 7); a.sh.pose({ lz: 2.6 + d * 0.4, rz: -2.6 + d * 0.4, hz: d * 0.15 }); a.sh.root.position.y = 0.3 + Math.abs(d) * 0.25;
    b.sh.pose({ rx: -1.9, lx: -0.4, hx: -0.4 }); b.sh.root.rotation.z = Math.sin(t * 16) * 0.05;
  }
  ST.parkSign.visible = ST.lib.visible = ST.pool.visible = true; ST.bush.visible = t >= T.truth; ST.closed1.visible = t >= T.closed + 0.25; ST.closed2.visible = t >= T.libW + 0.2;
  if (t < T.zoe) shot(t, 0, T.zoe, V(-0.6, 5.4, -14.0), V(0.4, 5.2, -14.0), V(10.0, 3.6, -13.4), V(10.0, 3.6, -13.6));
  else if (t < T.mc) {
    // Zoe and Ollie on the lawn, her shadow laughing on the house wall
    show(zoe, S).at(9.0, 0.3, -1.6, -Math.PI / 2 - 0.55); show(ollie, S).at(8.6, 0.3, -3.8, -Math.PI / 2 + 0.55); zoe.setFace("happy"); ollie.setFace("happy"); zoe.pose({ rx: -0.5 }); ollie.pose({ lz: 0.2, rz: -0.2 }); idle(zoe, t); idle(ollie, t, 1);
    sh(shZoe, S); place(shZoe, zoe); castOn(zoe, false); const lk = t >= T.herW - 0.4 ? 1 : 0; shZoe.pose({ rx: -2.0 * lk + -0.5 * (1 - lk), lx: -0.6 * lk, hx: -0.5 * lk }); shZoe.root.rotation.z = lk * Math.sin(t * 18) * 0.06; shZoe.root.position.y = 0.3 + lk * Math.abs(Math.sin(t * 9)) * 0.2;
    shot(t, T.zoe, T.mc, V(0.2, 5.2, -1.2), V(1.0, 5.0, -1.2), V(10.0, 3.6, -1.0));
  } else if (t < T.closed) {
    // noon parade down the street: no shadow under the mayor
    show(mayor, S).at(0.6, 0.3, mix(-18, -10, lin(t, T.par, T.closed)), 0); mayor.walk(t, 6, 0, 0.5); mayor.armRPiv.rotation.z = 2.6 + Math.sin(t * 6) * 0.3; mayor.setFace("happy"); idle(mayor, t);
    shot(t, T.par, T.closed, V(-2.6, 5.4, 0.4), V(-2.2, 5.0, -0.6), V(0.6, 3.4, -12));
  } else if (t < T.truth) {
    show(mayor, S); mayor.root.visible = t >= T.goldW - 0.1; if (t < T.libW - 0.1) shot(t, T.closed, T.libW - 0.1, V(4.0, 4.6, 15.0), V(4.4, 4.4, 14.2), V(8.0, 3.0, 9.0));
    else if (t < T.goldW - 0.1) shot(t, T.libW - 0.1, T.goldW - 0.1, V(-3.0, 4.4, 0.6), V(-3.4, 4.2, 0.0), V(-9.0, 2.8, -2.0));
    else { mayor.at(11.0, 0.85, 6.0, 0); mayor.root.rotation.set(-Math.PI / 2 + 0.15, 0, 0); mayor.pose({ lz: 1.2, rz: -1.2 }); mayor.setFace("happy"); shot(t, T.goldW - 0.1, T.truth, V(8.2, 10.0, 12.6), V(8.6, 9.4, 11.6), V(11.0, 0.8, 6.0)); }
  } else {
    // me behind a bush, waiting for the sun
    show(hero, S).at(6.4, 0.3, -4.2, Math.PI - 0.3); castOn(hero, true); hero.setFace("locked_in"); hero.pose({}); hero.root.position.y = 0.3 - 1.0 + Math.sin(t * 2) * 0.1; idle(hero, t);
    if (t >= T.sunW) setTime(ST, "sunset");
    shot(t, T.truth, T.sneak, V(5.2, 3.4, -9.6), V(5.6, 3.3, -8.8), V(6.4, 2.6, -3.0));
  }
  const zs = t >= T.zoe && t < T.mc; follow(ST.sun, zs ? V(9, 0, -1) : t < T.zoe ? V(9, 0, -14) : V(4, 0, -12), noon ? [0.5, 40, 0.8] : zs ? [-30, 11, -24] : t < T.zoe ? [-30, 11, -24] : [-24, 14, -30]); R.render(S, cam);
}
function tower(t, T) {
  const S = TW.S; hideAll(); show(hero, S); show(ava, S);
  if (!hero.fl) { hero.fl = flashlight(hero); ava.fl = flashlight(ava); }
  hero.fl.visible = ava.fl.visible = true;
  hero.at(-1.2, 0, 1.4, Math.PI - 0.2); ava.at(2.6, 0, 1.8, Math.PI + 0.4); hero.setFace("locked_in"); ava.setFace("worried");
  const pull = ease(lin(t, T.backW - 0.4, T.backW + 0.2)); TW.arm.rotation.z = -0.6 + pull * 1.2;
  hero.pose({ rx: -1.4 + Math.sin(t * 2) * 0.1, lx: t >= T.turn ? -2.0 : -0.2 }); ava.pose({ rx: -1.2 + Math.sin(t * 2.4) * 0.15 }); idle(hero, t); idle(ava, t, 1);
  TW.gears.forEach((g, i) => (g.rotation.z = (i % 2 ? 1 : -1) * (t * 0.4 + (t > T.backW ? (t - T.backW) * 6 : 0)) / (i + 1)));
  if (t < T.turn) shot(t, T.avaW + 0.6, T.turn, V(0.6, 5.6, 9.4), V(0.6, 5.2, 8.0), V(0.6, 3.6, -3.0));
  else shot(t, T.turn, T.stage, V(0.6, 5.6, 7.6), V(0.6, 5.0, 6.4), V(0.6, 3.2, -3.0));
  R.render(S, cam);
}
function fair(t, T) {
  const S = FA.S; hideAll(); FA.coins.forEach((c) => (c.position.y = -50)); FA.paper.forEach((p) => (p.position.y = -50));
  const night = t >= T.sneak && t < T.stage, noon = t < T.stage; setTime(FA, night ? "night" : noon ? "noon" : "sunset"); FA.glow.material.opacity = 0;
  FA.crowd.forEach((c, i) => { c.root.visible = !night; const shocked = t >= T.saw && t < T.made; const cheer = t >= T.mayorW && t < T.speech; c.setFace(shocked ? "shocked" : cheer || (noon && !night) ? "happy" : t >= T.crownW ? "shocked" : "neutral"); c.pose(cheer ? { lz: 0.5, rz: -0.5 } : {}); c.headGrp.rotation.x = t >= T.myW && t < T.out ? 0.5 : 0; c.root.position.y = cheer ? Math.abs(Math.sin(t * 8 + i)) * 0.4 : 0; idle(c, t, i); });
  // the clock: noon until we turn it back; it really reads 6 at the speech
  const clockH = t < T.sneak ? 12 + (t - T.mc) * 0.002 : t < T.stage ? 23.9 : 12 + (t - T.stage) * 0.01; FA.tower.set(clockH);
  if (t < T.sneak) {
    // noon speech: mayor grinning, no shadow at all
    show(mayor, S).at(0, 1.2, -7.0, 0); castOn(mayor, true); mayor.setFace("happy"); mayor.pose({ rz: -2.4 + Math.sin(t * 5) * 0.3 }); idle(mayor, t);
    if (t < T.noon) shot(t, T.mc, T.noon, V(0.0, 5.0, 1.4), V(0.0, 5.2, -1.4), V(0.0, 4.6, -7.0));
    else shot(t, T.noon, T.par, V(-6.0, 9.0, 4.0), V(-8.0, 13.0, 2.0), V(-14, 12.5, -13));
  } else if (t < T.stage) {
    // night: two kids sneak into the clock tower
    show(hero, S); show(ava, S); const k = lin(t, T.sneak, T.avaW + 0.6); hero.at(mix(-6, -13.4, k), 0, mix(2, -10.0, k), -2.6); ava.at(mix(-4.6, -12.0, k), 0, mix(3.2, -9.2, k), -2.6); hero.walk(t, 10, 0, 0.6); ava.walk(t, 10, 1, 0.6); hero.setFace("locked_in"); ava.setFace("worried"); idle(hero, t); idle(ava, t, 1);
    if (hero.fl) hero.fl.visible = ava.fl.visible = false;
    shot(t, T.sneak, T.avaW + 0.6, V(-4.0, 6.0, 8.0), V(-6.0, 6.4, 4.0), V(-14, 8.0, -13));
  } else {
    // the speech at "noon", really 6 p.m.
    const gone = t >= T.ran; const mk = ease(lin(t, T.ran + 0.1, T.leftW + 0.2));
    show(mayor, S); mayor.root.visible = t < T.made; mayor.at(mix(1.6, -9, mk), 1.2, -7.0, mk > 0 ? -Math.PI / 2 : 0); if (mk > 0) mayor.walk(t, 18, 0, 1.2); else mayor.pose({ rz: t < T.low ? -2.4 + Math.sin(t * 5) * 0.3 : 0 });
    mayor.setFace(t >= T.saw ? "shocked" : "happy"); idle(mayor, t); castOn(mayor, false);
    // his shadow, huge on the backdrop: it stays put when he runs
    sh(shMayor, S); shMayor.g.visible = t < T.made; shMayor.root.position.set(1.6, 1.2, -7.0); shMayor.root.rotation.set(0, 0, 0);
    if (t < T.stuff) shMayor.pose({ rz: t < T.low ? -2.4 + Math.sin(t * 5) * 0.3 : 0 });
    else if (t < T.tearW) { const s1 = Math.sin(t * 9); shMayor.pose({ rx: -0.8 + s1 * 0.8, lx: -0.8 - s1 * 0.8 }); FA.coins.forEach((c, i) => { const k = ((t - T.stuff) * 1.6 + i / 10) % 1, sd = i % 2 ? 1 : -1; c.position.set(1.6 + sd * (2.2 - k * 1.1), 1.2 + 5.4 - k * 2.9, -6.0 - k * 0.6); }); }
    else if (t < T.laughW) { const k = ease(lin(t, T.tearW, T.tearW + 0.45)); shMayor.pose({ lx: -1.5 * (1 - k), rx: -1.5 * (1 - k), lz: 1.5 * k, rz: -1.5 * k }); FA.paper.forEach((p, i) => { const sd = i ? 1 : -1; p.scale.setScalar(0.85); p.position.set(1.6 + sd * (0.04 + k * 2.9), 1.2 + 3.0 + k * 0.4, -6.0 - k * 0.8); p.rotation.set(0, 0, -sd * k * 0.35); }); }
    else { shMayor.pose({ lz: 0.4, rz: -0.4, hx: -0.5 }); shMayor.root.position.y = 1.2 + Math.abs(Math.sin(t * 10)) * 0.15; shMayor.root.rotation.z = Math.sin(t * 14) * 0.04; }
    // me on stage as the new mayor, and my shadow
    if (t >= T.made) { show(hero, S).at(1.4, 1.2, -6.4, 0); hero.sash.visible = true; hero.setFace(t >= T.crownW ? "smirk" : "happy"); hero.pose(t >= T.mayorW && t < T.speech ? { lx: -2.6, rx: -2.6 } : {}); idle(hero, t); if (hero.fl) hero.fl.visible = false;
      sh(shHero, S); place(shHero, hero); castOn(hero, false); shHero.headGrp.children.forEach((m) => { if (m.geometry && (m.geometry.type === "CylinderGeometry" || m.geometry.type === "ConeGeometry")) m.visible = t >= T.crown - 0.05; }); if (shHero.bag) shHero.bag.visible = t >= T.crown - 0.05;
      if (t >= T.crown - 0.05) { const rub = Math.sin(t * 12) * 0.25; shHero.pose({ lx: -1.2 + rub, rx: -1.2 - rub, lz: -0.5, rz: 0.5, hx: 0.1 }); } else shHero.pose(t >= T.mayorW && t < T.speech ? { lx: -2.6, rx: -2.6 } : {}); }
    if (t < T.low) shot(t, T.stage, T.low, V(-1.2, 5.6, 2.0), V(-0.8, 5.2, 0.6), V(0, 4.0, -7.0));
    else if (t < T.stuff) shot(t, T.low, T.stuff, V(-4.6, 4.2, 0.4), V(-5.6, 4.4, 1.0), V(0.0, 4.3, -8.8), V(-0.6, 4.3, -9.4));
    else if (t < T.saw) shot(t, T.stuff, T.saw, V(-5.6, 4.2, 0.6), V(-5.2, 4.2, 0.0), V(-0.6, 4.3, -9.2));
    else if (t < T.ran) shot(t, T.saw, T.ran, V(0, 7.2, -3.8), V(0, 6.8, -3.0), V(0, 3.0, 4.2));
    else if (t < T.made) shot(t, T.ran, T.made, V(-0.6, 6.0, 2.4), V(-0.4, 5.8, 1.0), V(0.0, 4.4, -11));
    else if (t < T.look) shot(t, T.made, T.look, V(0.0, 5.4, 1.6), V(0.0, 5.2, 0.4), V(0, 4.2, -7.0));
    else if (t < T.crown) shot(t, T.look, T.crown, V(0, 9.0, 10.0), V(0, 8.4, 8.6), V(0, 2.6, 0));
    else shot(t, T.crown, T.out + 2, V(-0.8, 5.8, 2.6), V(-0.6, 5.8, 1.2), V(-0.2, 4.4, -10));
  }
  const el = mix(15, 8, ease(lin(t, T.low, T.strW + 0.5))); FA.crowd.forEach((c) => castOn(c, noon)); follow(FA.sun, V(0, 2, -8), noon ? [0.4, 40, 0.6] : [13, el, 30]); R.render(S, cam);
}
