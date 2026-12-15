// "In this town, every time you smile, a coin falls out of your pocket." (Coral Corp reel)
const NAT = ["#7A4A26", "#1C1418", "#E8C25A", "#B5651D", "#3A2418", "#C9A27A"];
let ST, KI, SC, FA, hero, baby, mom, momJob2, momJob3, max, gold, guards, baker, clown, bday, bob, buyer, kidDog;
const GOLD_M = std({ color: "#FFC93C", metalness: 0.85, roughness: 0.25, emissive: "#7A5200", emissiveIntensity: 0.3 });
const COIN_G = (() => { const g = new THREE.CylinderGeometry(0.42, 0.42, 0.1, 24); g.rotateZ(Math.PI / 2); return g; })();
// coins that drop out of a pocket and roll along the ground to a target
function rollers(S, n) {
  const list = []; for (let i = 0; i < n; i++) { const m = M(COIN_G, GOLD_M, [0, -50, 0], null, S, false); m.rotation.order = "YXZ"; m.visible = false; list.push(m); }
  return {
    list, hide() { list.forEach((m) => (m.visible = false)); },
    // from: pocket (world), to: ground target; t0 start; dur roll time; keep: seconds resting at the target
    roll(i, from, to, t0, t, dur = 1.2, keep = 0.8, spread = 0.6) {
      const m = list[i % list.length]; const d = t - t0; if (d < 0 || d > dur + keep) { if (d >= 0) m.visible = false; return; }
      m.visible = true; const r = rng(i * 31 + 5), off = V((r() - 0.5) * spread, 0, (r() - 0.5) * spread), g0 = V(from.x, 0.42, from.z).add(off.clone().multiplyScalar(0.3)), g1 = to.clone().add(off); g1.y = to.y + 0.42;
      const fall = 0.28;
      if (d < fall) { const k = d / fall; m.position.set(from.x, mix(from.y, g0.y, k * k), from.z); m.rotation.set(d * 14, i, 0); return; }
      const k = clamp((d - fall) / (dur - fall), 0, 1), e = eOut(k); m.position.lerpVectors(g0, g1, e); m.position.y += Math.abs(Math.sin(k * 9)) * 0.25 * (1 - k);
      m.rotation.y = Math.atan2(g1.x - g0.x, g1.z - g0.z); m.rotation.x = e * 24; m.rotation.z = k >= 1 ? Math.PI / 2 - 0.0 : Math.sin(d * 8) * 0.12;
      if (k >= 1) { m.rotation.set(0, i, Math.PI / 2); m.position.y = to.y + 0.06 + (i % 4) * 0.1; }
    },
  };
}
const pocket = (c) => { c.root.updateMatrixWorld(true); return c.root.localToWorld(V(0.7, 2.1, 0.55)); };
const feet = (c, dz = 0.9) => { c.root.updateMatrixWorld(true); const p = c.root.localToWorld(V(0, 0, dz)); return p; };
function goldPile(S, x, y, z, r, h) { const g = new THREE.Group(); g.position.set(x, y, z); S.add(g); M(new THREE.ConeGeometry(r, h, 24), GOLD_M, [0, h / 2, 0], null, g); const rr = rng(r * 100); for (let i = 0; i < r * 14; i++) { const a = rr() * 7, d = rr() * r * 0.95, yy = h * (1 - d / r) * 0.92; const c = M(new THREE.CylinderGeometry(0.42, 0.42, 0.1, 18), GOLD_M, [Math.cos(a) * d, yy + 0.05, Math.sin(a) * d], [rr() - 0.5, 0, rr() - 0.5], g); c.castShadow = false; } return g; }
function moneyBag(S, x, y, z, s = 1) { const g = new THREE.Group(); g.position.set(x, y, z); g.scale.setScalar(s); S.add(g); const sack = std({ color: "#C8A56A", roughness: 0.9 }); M(new THREE.SphereGeometry(0.8, 18, 14), sack, [0, 0.8, 0], null, g).scale.y = 1.05; M(new THREE.CylinderGeometry(0.25, 0.4, 0.4, 12), sack, [0, 1.75, 0], null, g); M(new THREE.TorusGeometry(0.28, 0.06, 6, 16), std({ color: "#7A4A26" }), [0, 1.6, 0], [Math.PI / 2, 0, 0], g); M(new THREE.PlaneGeometry(0.9, 0.9), basic("#FFFFFF", { map: signTex(["$"], "#C8A56A", "#2E7D5B", 128, 128, 110), transparent: true }), [0, 0.85, 0.79], null, g, false); return g; }
const GOLDSUIT = ctex(256, 256, (g, w, h) => { const gr = g.createLinearGradient(0, 0, w, h); gr.addColorStop(0, "#FFD24A"); gr.addColorStop(0.5, "#F2B21E"); gr.addColorStop(1, "#E09A10"); g.fillStyle = gr; g.fillRect(0, 0, w, h); speck(g, w, h, 0.08, 3, 1200); g.fillStyle = "#FFF8EA"; g.beginPath(); g.moveTo(w / 2 - 46, 0); g.lineTo(w / 2, 110); g.lineTo(w / 2 + 46, 0); g.fill(); g.fillStyle = "#C0262E"; g.beginPath(); g.moveTo(w / 2 - 10, 18); g.lineTo(w / 2 + 10, 18); g.lineTo(w / 2 + 7, 100); g.lineTo(w / 2, 112); g.lineTo(w / 2 - 7, 100); g.fill(); g.strokeStyle = "#B07A08"; g.lineWidth = 6; g.beginPath(); g.moveTo(w / 2 - 46, 0); g.lineTo(w / 2 - 8, 150); g.moveTo(w / 2 + 46, 0); g.lineTo(w / 2 + 8, 150); g.stroke(); g.fillStyle = "#2E7D5B"; g.font = "900 44px Montserrat"; g.textAlign = "center"; g.fillText("$", 70, 200); });
const SASH = signTex(["MAYOR"], "#D7263D", "#FFD866", 512, 96, 70);
function sash(c) { const m = M(new THREE.PlaneGeometry(0.55, 2.7), basic("#FFFFFF", { map: SASH }), [0, 3.0, 0.53], [0, 0, 0.62], c.root, false); m.material.map.center.set(0.5, 0.5); m.material.map.rotation = Math.PI / 2; m.visible = false; return m; }
function chefHat(c) { const w = std({ color: "#FFFFFF", roughness: 0.8 }); M(new THREE.CylinderGeometry(0.62, 0.62, 0.8, 18), w, [0, 1.55, 0], null, c.headGrp); M(new THREE.SphereGeometry(0.8, 16, 12), w, [0, 2.05, 0], null, c.headGrp).scale.y = 0.7; }
function bike(S) { const g = new THREE.Group(); S.add(g); const fr = std({ color: "#3D9BFF", roughness: 0.4 }), tyre = std({ color: "#1E2433", roughness: 0.8 }); for (const z of [-1.0, 1.0]) M(new THREE.TorusGeometry(0.7, 0.1, 8, 24), tyre, [0, 0.8, z], [0, Math.PI / 2, 0], g); M(new THREE.CylinderGeometry(0.07, 0.07, 2.0, 8), fr, [0, 1.3, 0], [Math.PI / 2, 0, 0], g); M(new THREE.CylinderGeometry(0.07, 0.07, 1.2, 8), fr, [0, 1.1, -0.5], [0.5, 0, 0], g); M(new THREE.CylinderGeometry(0.06, 0.06, 1.0, 8), fr, [0, 1.8, 0.95], null, g); M(rb(0.3, 0.12, 0.6, 0.05), tyre, [0, 1.85, -0.6], null, g); M(new THREE.CylinderGeometry(0.05, 0.05, 1.0, 8), tyre, [0, 2.3, 0.95], [0, 0, Math.PI / 2], g); return g; }
function soapbox(S) { const g = new THREE.Group(); S.add(g); M(rb(2.4, 1.0, 1.6, 0.06), std({ map: PLANKS }), [0, 0.5, 0], null, g); M(new THREE.PlaneGeometry(1.8, 0.6), basic("#FFFFFF", { map: signTex(["JOKES!"], "#FFD866", "#1E2433", 256, 86, 60) }), [0, 0.55, 0.81], null, g, false); return g; }
function mic(c) { const g = new THREE.Group(); M(new THREE.CylinderGeometry(0.08, 0.06, 0.7, 10), std({ color: "#222" }), [0, 0.35, 0], null, g); M(new THREE.SphereGeometry(0.18, 12, 10), std({ color: "#888", metalness: 0.7, roughness: 0.3 }), [0, 0.8, 0], null, g); g.position.set(0, -2.0, 0.2); g.rotation.x = 1.3; c.armRPiv.add(g); return g; }
const wash = (r, g, b, a) => { hud.fillStyle = `rgba(${r},${g},${b},${a})`; hud.fillRect(0, 0, W, H); };

// ---------- sets ----------
function buildStreet() {
  const E = envStreet(), S = E.S;
  for (const g of S.children) if (g.isGroup && Math.abs(Math.abs(g.position.x) - 3.7) < 0.1 && (Math.abs(g.position.z + 21) < 0.1 || Math.abs(g.position.z + 6.5) < 0.1)) g.position.z -= 80;
  const walkers = [[-6.4, -8, 0.6], [6.8, -14, Math.PI], [-6.8, -20, 0.2], [6.2, -26, Math.PI - 0.4], [-6.2, -32, 0], [6.6, -38, Math.PI], [-6.6, -44, 0.3], [6.4, -50, Math.PI]].map(([x, z, r], i) => townie(40 + i, NAT[i % 6], { shirt: ["tee#3D9BFF", "stripe#5B4BD6", "tee#FFB13D", "tee#22B8A8", "stripe#D7263D", "tee#F25C9B", "tee#7A4FD6", "tee#3FAE4A"][i] }).at(x, 0.3, z, r));
  for (const c of walkers) S.add(c.root);
  // birthday table on a lawn (right side, z +6)
  const table = new THREE.Group(); table.position.set(10.5, 0, 4); S.add(table); M(rb(3.2, 0.2, 2.0, 0.06), std({ color: "#FFFFFF" }), [0, 2.4, 0], null, table); for (const [x, z] of [[-1.4, -0.8], [1.4, -0.8], [-1.4, 0.8], [1.4, 0.8]]) M(new THREE.CylinderGeometry(0.08, 0.08, 2.4, 8), std({ color: "#DDD" }), [x, 1.2, z], null, table);
  const ck = new THREE.Group(); M(new THREE.CylinderGeometry(0.8, 0.8, 0.7, 24), std({ color: "#F6E3C8" }), [0, 0.35, 0], null, ck); M(new THREE.CylinderGeometry(0.82, 0.82, 0.18, 24), std({ color: "#FF9AD0" }), [0, 0.72, 0], null, ck); for (let i = 0; i < 5; i++) { const a = i * 1.26; M(new THREE.CylinderGeometry(0.04, 0.04, 0.4, 6), std({ color: RAINBOW[i] }), [Math.cos(a) * 0.45, 1.0, Math.sin(a) * 0.45], null, ck); M(new THREE.SphereGeometry(0.06, 6, 5), basic("#FFB23C", { toneMapped: false }), [Math.cos(a) * 0.45, 1.25, Math.sin(a) * 0.45], null, ck, false); } ck.position.set(10.5, 2.5, 4.2); S.add(ck);
  const balloons = [0, 1, 2].map((i) => { const b = M(new THREE.SphereGeometry(0.55, 14, 12), std({ color: ["#FF5FAE", "#3D9BFF", "#FFD93B"][i], roughness: 0.3 }), [12.2 + i * 0.6, 5.4 + i * 0.4, 3.2], null, S); M(new THREE.CylinderGeometry(0.01, 0.01, 3, 4), basic("#FFF"), [12.2 + i * 0.6, 3.6 + i * 0.2, 3.2], null, S, false); return b; });
  const bk = bike(S), sb = soapbox(S);
  return { ...E, walkers, table, balloons, bk, sb, coins: rollers(S, 40) };
}
function buildKitchen() {
  const E = envKitchen(), S = E.S; let fridge = null;
  for (const g of S.children) if (g.position && Math.abs(g.position.x - 6.3) < 0.3 && Math.abs(g.position.z + 2.7) < 0.3) fridge = g;
  const pile = new THREE.Group(); pile.position.set(6.3, 0, -2.6); S.add(pile); const PM = std({ color: "#FFD54A", metalness: 0.35, roughness: 0.3, emissive: "#C08A00", emissiveIntensity: 0.55 });
  M(new THREE.SphereGeometry(1.9, 28, 16, 0, Math.PI * 2, 0, Math.PI / 2), PM, [0, 0, 0], null, pile).scale.y = 1.2; const pr = rng(77); for (let i = 0; i < 60; i++) { const a = pr() * 7, d = pr() * 1.8; M(new THREE.CylinderGeometry(0.34, 0.34, 0.08, 16), PM, [Math.cos(a) * d, Math.sqrt(Math.max(0, 3.6 - d * d)) * 1.2 - 0.05, Math.sin(a) * d], [pr() - 0.5, 0, pr() - 0.5], pile); }
  pile.visible = false;
  const sign = M(new THREE.PlaneGeometry(2.6, 0.9), basic("#FFFFFF", { map: signTex(["FOR MY SON ♥"], "#FFF8EA", "#D7263D", 512, 170, 64) }), [6.3, 4.4, -3.95], null, S, false); sign.visible = false;
  const cribT = new THREE.Group(); cribT.position.set(-1.0, 0, 1.2); S.add(cribT); const wood = std({ color: "#F2EDE4" }); M(rb(2.8, 0.3, 2.0, 0.06), wood, [0, 1.6, 0], null, cribT); for (const x of [-1.3, -0.65, 0, 0.65, 1.3]) M(new THREE.CylinderGeometry(0.06, 0.06, 1.4, 6), wood, [x, 2.4, 0.95], null, cribT); M(rb(2.8, 0.14, 0.14, 0.04), wood, [0, 3.1, 0.95], null, cribT); for (const [x, z] of [[-1.3, -0.9], [1.3, -0.9], [-1.3, 0.9], [1.3, 0.9]]) M(new THREE.CylinderGeometry(0.08, 0.08, 1.6, 6), wood, [x, 0.8, z], null, cribT); cribT.visible = false;
  return { ...E, fridge, pile, sign, crib: cribT, coins: rollers(S, 24) };
}
function buildSchool() {
  const E = envSchool(), S = E.S;
  const kids = Array.from({ length: 12 }, (_, i) => { const r = i % 4, row = Math.floor(i / 4); const c = townie(70 + i, NAT[i % 6], { shirt: ["tee#3D9BFF", "stripe#F25C9B", "tee#FFB13D", "tee#22B8A8", "stripe#5B4BD6", "tee#D7263D"][i % 6], scale: 0.72 }).at(-4.8 + r * 3.2 + (row % 2) * 1.2, 0, -4.0 - row * 2.6, 0); S.add(c.root); return c; });
  return { ...E, kids, coins: rollers(S, 36) };
}
function buildFair() {
  const E = envFair({ award: "ELECTION DAY", names: ["POPCORN", "LEMONADE", "CANDY", "VOTE!"] }), S = E.S;
  const crowd = Array.from({ length: 16 }, (_, i) => { const r = rng(900 + i); const c = townie(90 + i, NAT[i % 6], { shirt: ["tee#3D9BFF", "stripe#5B4BD6", "tee#FFB13D", "tee#22B8A8", "stripe#D7263D", "tee#F25C9B", "tee#7A4FD6", "tee#3FAE4A"][i % 8] }).at((i % 8 - 3.5) * 2.3 + (r() - 0.5) * 0.6, 0, 2.2 + Math.floor(i / 8) * 2.6 + r() * 0.6, Math.PI + (r() - 0.5) * 0.4); c.ph = i; S.add(c.root); return c; });
  const bigPile = goldPile(S, 4.0, 1.2, -9.4, 2.6, 4.2), bags = [[1.6, -9.2, 1.0], [6.4, -9.0, 1.1], [3.0, -7.4, 0.8], [5.6, -7.2, 0.9]].map(([x, z, s]) => moneyBag(S, x, 1.2, z, s));
  const myPile = goldPile(S, -4.4, 1.2, -7.6, 1.0, 1.4), hugePile = goldPile(S, -2.4, 1.2, -8.4, 2.4, 3.6); hugePile.visible = false;
  return { ...E, crowd, bigPile, bags, myPile, hugePile, coins: rollers(S, 90) };
}

export default {
  ACC: { SMILE: "g", "SMILE,": "g", "SMILE.": "g", COIN: "g", "COIN.": "g", "COINS.": "g", COINS: "g", NOBODY: "r", "EVER.": "r", GOLDBAG: "o", THIRTY: "r", RICHEST: "g", ZERO: "r", THREE: "o", "JOBS.": "o", MAX: "c", "BIKE.": "c", NOTICED: "c", ROLL: "g", WHOEVER: "c", "JOKES.": "p", "SMILED.": "g", ELECTION: "c", BILLION: "g", "BILLION.": "g", BEST: "p", "JOKE.": "p", FIRST: "r", "MAYOR.": "g", MOM: "p", "HUGGED": "p", "SMILED": "g", "HER.": "p", WHOLE: "p", "LIFE.": "p", NEVER: "r", SAVING: "g", "ME.": "p", "FREE.": "g", FOLLOW: "c" },
  times: (B, wd, st) => ({
    smileW: wd(1, 6), coinW: wd(1, 8), pocketW: wd(1, 13), nobody: st(2), everW: wd(2, 3), gb: st(3), richW: wd(3, 11), me: st(4), meSmileW: wd(4, 3), zeroW: wd(4, 6), mom: st(5), threeW: wd(5, 3), jobsW: wd(5, 4), maxW: wd(5, 5), soldW: wd(5, 9),
    notice: st(6), rollL: st(7), rollW: wd(7, 6), madeW: wd(7, 9), jokes: st(8), maxS: st(9), bakerW: wd(9, 2), schoolW: wd(9, 5), elect: st(10), tenW: wd(10, 5), billW: wd(10, 8), told: st(11), gbs: st(12), gbSmileW: wd(12, 1), firstW: wd(12, 2),
    river: st(13), mayorW: wd(13, 7), hug: st(14), hugW: wd(14, 6), smiled: st(15), smiledW: wd(15, 2), every: st(16), flash: st(17), never: st(18), savW: wd(18, 5), forW: wd(18, 10), free: st(19), freeW: wd(19, 4), out: st(20, 0.2),
  }),
  build() {
    ST = buildStreet(); KI = buildKitchen(); SC = buildSchool(); FA = buildFair();
    hero = makeChar(CAST.hero); hero.sash = sash(hero); hero.mic = mic(hero);
    baby = makeChar({ ...CAST.hero, scale: 0.42 });
    mom = makeChar(CAST.mom); mom.sash = sash(mom);
    momJob2 = makeChar({ ...CAST.mom, shirt: "tee#FF8A2A", cap: "#FF8A2A" }); momJob3 = makeChar({ ...CAST.mom, shirt: "stripe#1F6FBF", hat: true });
    max = makeChar({ shirt: "tee#3FAE4A", pants: "khaki", skin: "#C98A5E", hair: HC.black, hairStyle: { bang: -1, spiky: true }, scale: 0.82 });
    gold = makeChar({ shirt: "suit", pants: "black", skin: "#F0B892", hair: "#C9C9D0", hairStyle: { bang: -1 }, extra: "stache", hat: true, scale: 1.12 }); reshirt(gold, GOLDSUIT);
    M(new THREE.TorusGeometry(0.2, 0.04, 6, 18), GOLD_M, [0.25, 0.72, 0.6], null, gold.headGrp); M(new THREE.CylinderGeometry(0.01, 0.01, 0.6, 4), GOLD_M, [0.42, 0.42, 0.6], [0, 0, 0.3], gold.headGrp);
    guards = [0, 1].map((i) => makeChar({ shirt: "tee#1E2433", pants: "black", skin: i ? "#8A5A3C" : "#F0B892", hair: HC.black, hairStyle: { bang: 0 }, extra: "glasses", scale: 1.12 }));
    baker = makeChar({ shirt: "apron", pants: "#5A4A3A", skin: "#F0B892", hair: HC.brown, hairStyle: { bang: -1 }, extra: "stache", scale: 0.98 }); chefHat(baker);
    clown = makeChar({ shirt: "stripe#FF4545", pants: "#3D9BFF", skin: "#FFE4D0", hair: ["#FF4545", "#FFD93B", "#3FD45A", "#3D9BFF"], hairStyle: { bang: 0, spiky: true } }); M(new THREE.SphereGeometry(0.2, 12, 10), std({ color: "#FF2A2A", roughness: 0.3 }), [0, 0.5, 0.64], null, clown.headGrp);
    bday = makeChar({ shirt: "stripe#F25C9B", pants: "denim", skin: "#E8B48C", hair: "#E8C25A", hairStyle: { long: true, bang: 1 }, scale: 0.72 }); M(new THREE.ConeGeometry(0.4, 0.9, 14), std({ color: "#3D9BFF" }), [0.2, 1.7, 0], [0, 0, -0.25], bday.headGrp);
    bob = townie(3, NAT[2], { shirt: "tee#3D9BFF" }); buyer = townie(5, NAT[1], { shirt: "stripe#D7263D" }); kidDog = townie(6, NAT[3], { shirt: "tee#FFB13D", scale: 0.72 });
  },
  warm: (T) => [0.5, T.gb + 0.3, T.mom + 0.3, T.elect + 0.3, T.flash + 0.3],
  badges: (T) => [[0, "IN THIS TOWN...", C.cream, C.ink], [T.nobody, "NOBODY SMILES", "#FF5A4E", C.ink], [T.gb, "MAYOR GOLDBAG", C.gold, C.ink], [T.me, "ME", C.cyan, C.ink], [T.mom, "MY MOM", "#FF7AC0", C.ink], [T.maxW, "MY BEST FRIEND MAX", C.cyan, C.ink], [T.notice, "WAIT...", C.cream, C.ink], [T.jokes, "THE PLAN", "#FF7AC0", C.ink], [T.elect, "ELECTION DAY", C.gold, C.ink], [T.hug, "MOM!", "#FF7AC0", C.ink], [T.flash, "MY WHOLE LIFE", C.cream, C.ink], [T.never, "BEHIND THE FRIDGE", C.gold, C.ink], [T.free, "MAYOR MOM", "#FF7AC0", C.ink]],
  cuts: (T) => [T.nobody, T.everW - 0.1, T.gb, T.me, T.mom, T.maxW - 0.1, T.notice, T.rollL, T.jokes, T.maxS, T.bakerW - 0.15, T.schoolW - 0.25, T.elect, T.told, T.gbs, T.river, T.hug, T.smiled, T.every, T.flash, T.never, T.free],
  frame(t, T) {
    if (t < T.gb) return street(t, T); if (t < T.me) return fair(t, T); if (t < T.mom) return street(t, T); if (t < T.maxW - 0.1) return kitchen(t, T);
    if (t < T.schoolW - 0.25) return street(t, T); if (t < T.elect) return school(t, T); if (t < T.flash) return fair(t, T); if (t < T.free) return kitchen(t, T); return fair(t, T);
  },
  overlay(t, T) {
    const bub = (c, dy, s, t0, size = 30, dx = 0) => { const [x, y] = project(c.headGrp, dy); bubble(s, clamp(x + dx, 170, 550), clamp(y, 260, 900), pop(t, t0, 0.3), size); };
    const tag = (c, dy, s, col, t0, size = 28) => { const [x, y] = project(c.headGrp, dy); if (y > 200 && y < 1000) pill(s, clamp(x, 140, 580), y, col, C.ink, size, pop(t, t0, 0.3)); };
    if (t < T.nobody) { if (t >= T.coinW) tag(bob, 2.0, "-1 COIN", "#FF5A4E", T.coinW, 30); if (t >= T.smileW && t < T.coinW) tag(bob, 2.0, ":)", C.gold, T.smileW, 30); }
    if (t >= T.nobody && t < T.gb) { if (t < T.everW - 0.1) tag(bday, 2.4, "NOT SMILING", "#FF5A4E", T.nobody + 0.2, 26); else stamp("EVER.", W / 2, 820, "#FF5A4E", pop(t, T.everW, 0.3), -0.05, 66, C.cream); }
    if (t >= T.gb && t < T.me) { tag(gold, 2.3, "SMILES: 0", "#FF5A4E", T.gb + 0.3, 28); if (t >= T.richW) stamp("RICHEST MAN IN TOWN", W / 2, 360, C.gold, pop(t, T.richW, 0.3), -0.04, 44); }
    if (t >= T.me && t < T.mom) { tag(hero, 2.0, t >= T.zeroW ? "COINS: 0" : `COINS: ${Math.max(0, 14 - Math.floor((t - T.meSmileW) * 8))}`, t >= T.zeroW ? "#FF5A4E" : C.gold, T.me + 0.2, 32); }
    if (t >= T.mom && t < T.maxW - 0.1) { const j = t < T.threeW ? 1 : t < T.jobsW ? 2 : 3; if (t >= T.mom + 0.3) pill(`JOB ${j}/3`, W / 2, 420, ["#FF7AC0", C.tang, C.cyan][j - 1], C.ink, 40, 1); }
    if (t >= T.maxW - 0.1 && t < T.notice && t >= T.soldW) tag(max, 2.0, "SOLD FOR 1 COIN", "#FF5A4E", T.soldW, 26);
    if (t >= T.notice && t < T.rollL) { htext("?", W / 2 + 150, 520 - Math.sin(t * 5) * 10, 120 * pop(t, T.notice + 0.3, 0.3), C.cyan, { stroke: 12 }); }
    if (t >= T.rollL && t < T.jokes && t >= T.rollW) { stamp("THEY ROLL TO WHOEVER MADE YOU SMILE", W / 2, 370, C.gold, pop(t, T.rollW, 0.3), -0.03, 26); }
    if (t >= T.jokes && t < T.maxS) bub(hero, 1.6, "WHY DID THE COIN\nGO TO SCHOOL?", T.jokes + 0.2, 28);
    if (t >= T.maxS && t < T.elect) { const n = t < T.bakerW - 0.15 ? 1 : t < T.schoolW - 0.25 ? 2 : Math.min(10000, Math.floor(3 + (t - T.schoolW) * 6000)); pill(`MY COINS: ${n.toLocaleString("en-US")}`, W / 2, 420, C.gold, C.ink, 40, 1); }
    if (t >= T.elect && t < T.told) { if (t >= T.tenW) { const [x, y] = project(hero.headGrp, 2.0); pill("10,000", clamp(x, 140, 580), y, C.cyan, C.ink, 32, pop(t, T.tenW, 0.3)); } if (t >= T.billW) { const [x, y] = project(gold.headGrp, 2.2); pill("1,000,000,000", clamp(x, 160, 560), y, C.gold, C.ink, 32, pop(t, T.billW, 0.3)); } }
    if (t >= T.told && t < T.gbs) bub(hero, 1.6, "WHY WAS THE COIN SAD?\nIT HAD NO CENTS!", T.told + 0.3, 28);
    if (t >= T.gbs && t < T.river) { if (t >= T.gbSmileW + 0.1) stamp("HE SMILED!", W / 2, 360, C.gold, pop(t, T.gbSmileW + 0.1, 0.3), -0.05, 60); }
    if (t >= T.river && t < T.hug) { pill(`MY COINS: ${Math.floor(mix(10000, 1e9, ease(lin(t, T.river, T.mayorW)))).toLocaleString("en-US")}`, W / 2, 420, C.gold, C.ink, 36, 1); if (t >= T.mayorW) { stamp("MAYOR!", W / 2, 560, "#FF7AC0", pop(t, T.mayorW, 0.3), -0.06, 76); confetti(T.mayorW, t, 70); } }
    if (t >= T.smiled && t < T.every && t >= T.smiledW) tag(hero, 2.0, ":)", C.gold, T.smiledW, 40);
    if (t >= T.every && t < T.flash) { pill(`MY COINS: ${Math.floor(mix(1e9, 0, ease(lin(t, T.every + 0.2, T.flash - 0.1)))).toLocaleString("en-US")}`, W / 2, 420, "#FF5A4E", C.ink, 36, 1); }
    if (t >= T.flash && t < T.never) { wash(255, 196, 120, 0.22); const g = hud.createRadialGradient(W / 2, H / 2, 200, W / 2, H / 2, 760); g.addColorStop(0, "rgba(0,0,0,0)"); g.addColorStop(1, "rgba(60,30,0,0.55)"); hud.fillStyle = g; hud.fillRect(0, 0, W, H); }
    if (t >= T.never && t < T.free) { if (t >= T.savW) { const n = Math.floor(mix(0, 1e9, ease(lin(t, T.savW, T.forW)))); pill(`SAVED: ${n.toLocaleString("en-US")}`, W / 2, 420, C.gold, C.ink, 36, 1); } }
    if (t >= T.free && t < T.out) { if (t >= T.freeW) { stamp("SMILING IS FREE!", W / 2, 380, C.gold, pop(t, T.freeW, 0.3), -0.04, 52); confetti(T.freeW, t, 60); } }
  },
  cues: (T) => [
    [0, "birds", 0.2, 0, T.gb], [T.me, "birds", 0.2, 0, T.mom], [T.maxW, "birds", 0.2, 0, T.notice + 3],
    ...[T.nobody, T.gb, T.me, T.mom, T.maxW, T.notice, T.rollL, T.jokes, T.maxS, T.elect, T.told, T.gbs, T.hug, T.every, T.flash, T.never, T.free].map((c) => [c - 0.12, "whoosh", 0.26]), [T.out - 0.1, "whoosh_big", 0.35],
    [T.coinW, "coin", 0.5], [T.coinW + 0.3, "coin", 0.3], [T.pocketW, "gasp", 0.25], [T.everW, "boom", 0.4], [T.richW, "chime", 0.3, 0, [523, 659, 784]],
    ...Array.from({ length: 8 }, (_, i) => [T.meSmileW + 0.1 + i * 0.13, "coin", 0.28 - i * 0.02, (i % 2 ? 0.2 : -0.2)]), [T.zeroW, "sad", 0.4],
    [T.mom + 0.1, "pop", 0.3], [T.threeW, "pop", 0.3], [T.jobsW, "pop", 0.3], [T.soldW, "coin", 0.4], [T.soldW + 0.2, "sad", 0.3],
    [T.notice + 0.3, "ding", 0.35], [T.rollW - 0.4, "coin", 0.4], [T.rollW, "rattle", 0.3], [T.madeW, "chime", 0.3, 0, [659, 784, 988]],
    [T.jokes + 0.2, "boing", 0.3], [T.maxS + 0.2, "laugh", 0.45, 0, [190, 6, 6.4]], [T.maxS + 0.5, "coin", 0.4], [T.bakerW, "laugh", 0.45, 0, [120, 6, 5.6]], [T.bakerW + 0.3, "coin", 0.4],
    [T.schoolW, "laugh", 0.4, -0.3, [260, 8, 7]], [T.schoolW + 0.1, "laugh", 0.4, 0.3, [230, 8, 6.6]], [T.schoolW + 0.2, "applause", 0.3, 0, T.elect], ...Array.from({ length: 6 }, (_, i) => [T.schoolW + 0.3 + i * 0.12, "coin", 0.3]),
    [T.elect, "applause", 0.18, 0, T.told], [T.tenW, "ding", 0.35], [T.billW, "boom", 0.45],
    [T.told + 0.3, "drumroll", 0.25, 0, T.gbSmileW], [T.gbSmileW, "laugh", 0.55, 0, [110, 8, 5.2]], [T.gbSmileW + 0.05, "gasp", 0.4],
    [T.river, "rise", 0.3, 0, T.mayorW], ...Array.from({ length: 14 }, (_, i) => [T.river + i * 0.15, "coin", 0.3, (i % 3 - 1) * 0.4]), [T.mayorW, "win", 0.5], [T.mayorW + 0.1, "applause", 0.35, 0, T.hug],
    [T.hugW, "pop", 0.3], [T.smiledW, "ding", 0.35], [T.smiledW + 0.4, "minor", 0.4], ...Array.from({ length: 10 }, (_, i) => [T.every + 0.2 + i * 0.13, "coin", 0.26, (i % 2 ? -0.3 : 0.3)]), [T.flash - 0.2, "sad", 0.35],
    [T.flash, "laugh", 0.3, 0, [330, 6, 7.4]], [T.never + 0.4, "scratch", 0.3], [T.savW, "rise", 0.3, 0, T.forW], [T.forW, "chime", 0.45, 0, [523, 659, 784, 1047]],
    [T.free, "applause", 0.35, 0, T.out], [T.freeW, "win", 0.45],
    ...[0, 1, 2].map((i) => [T.out + 0.25 + i * 0.25, "pop", 0.4, 0, 700 + 250 * i]),
  ],
};

const placeAll = (S, list) => list.forEach((c) => S.add(c.root));
function hideAll() { for (const c of [hero, baby, mom, momJob2, momJob3, max, gold, ...guards, baker, clown, bday, bob, buyer, kidDog]) c.root.visible = false; }
const show = (c, S) => { S.add(c.root); c.root.visible = true; c.root.rotation.set(0, c.root.rotation.y, 0); return c; };

function street(t, T) {
  const S = ST.S; hideAll(); ST.coins.hide(); ST.dog.visible = false;
  ST.walkers.forEach((c, i) => { c.pose({}); c.setFace(i % 2 ? "neutral" : "worried"); idle(c, t, i); });
  ST.bk.visible = false; ST.sb.visible = false; hero.mic.visible = false;
  if (t < T.nobody) {
    show(bob, S).at(6.4, 0.3, -6, -0.3); bob.pose(t >= T.pocketW ? { hx: 0.5 } : {}); bob.setFace(t >= T.pocketW ? "shocked" : t >= T.smileW ? "happy" : "neutral"); idle(bob, t);
    ST.coins.roll(0, pocket(bob), V(6.2, 0.3, -4.6), T.coinW, t, 0.9, 9);
    shot(t, 0, T.nobody, V(2.6, 5.4, 3.6), V(3.8, 4.6, 0.6), V(6.4, 3.4, -6), V(6.4, 3.2, -5.6));
  } else if (t < T.gb) {
    if (t < T.everW - 0.1) { show(bday, S).at(10.5, 0.3, 6.1, Math.PI); bday.setFace("neutral"); bday.pose({}); idle(bday, t); shot(t, T.nobody, T.everW - 0.1, V(9.2, 4.4, 10.4), V(9.6, 4.2, 9.4), V(10.6, 3.0, 4.6)); }
    else { show(clown, S).at(6.6, 0.3, -2, -0.2); clown.setFace("neutral"); clown.pose({ lz: 0.3, rz: -0.3 }); idle(clown, t); shot(t, T.everW - 0.1, T.gb, V(4.2, 5.6, 5.0), V(4.6, 5.2, 3.8), V(6.6, 4.6, -2)); }
  } else if (t < T.mom) {
    show(hero, S).at(6.6, 0.3, -4, -0.25); hero.setFace(t >= T.zeroW ? "worried" : "happy"); hero.pose(t >= T.zeroW ? { lz: 0.2, rz: -0.2 } : { lx: -0.3, rz: -0.5 }); idle(hero, t);
    for (let i = 0; i < 8; i++) ST.coins.roll(i, pocket(hero), V(5.4 + (i % 3) * 0.6, 0.3, -1.6 + (i % 4) * 0.4), T.meSmileW + 0.1 + i * 0.13, t, 0.9, 9);
    shot(t, T.me, T.mom, V(4.6, 4.6, 3.0), V(5.2, 4.4, 1.6), V(6.4, 3.6, -4));
  } else if (t < T.notice) {
    // Max sells his bike for one coin
    show(max, S).at(6.2, 0.3, -5.6, 0.6); show(buyer, S).at(8.8, 0.3, -6.6, -1.7); ST.bk.visible = true; const k = ease(lin(t, T.soldW - 0.4, T.soldW + 0.2)); ST.bk.position.set(mix(7.2, 8.6, k), 0.3, mix(-4.8, -5.0, k)); ST.bk.rotation.y = 1.4;
    max.setFace(t >= T.soldW ? "crying" : "worried"); max.pose({ rx: -0.6 }); buyer.setFace("neutral"); buyer.pose({ lx: -0.7 }); idle(max, t); idle(buyer, t, 1);
    ST.coins.roll(1, V(8.4, 3.4, -6.2), V(6.8, 0.3, -5.0), T.soldW - 0.1, t, 0.7, 9);
    shot(t, T.maxW - 0.1, T.notice, V(4.0, 5.0, 2.0), V(4.4, 4.8, 1.0), V(7.4, 3.2, -5.6));
  } else if (t < T.rollL) {
    show(hero, S).at(6.6, 0.3, -4, -0.25); hero.setFace("locked_in"); hero.pose({ rx: -1.2, rz: 0.4 }); hero.headGrp.rotation.z = 0.15; idle(hero, t);
    shot(t, T.notice, T.rollL, V(5.4, 4.6, -1.4), V(5.8, 4.5, -2.0), V(6.6, 4.4, -4));
  } else if (t < T.jokes) {
    // a kid smiles at a dog's trick; the coin rolls to the dog
    show(kidDog, S).at(7.0, 0.3, -6.4, 0.3); kidDog.setFace(t >= T.rollL + 0.4 ? "happy" : "neutral"); kidDog.pose({}); idle(kidDog, t);
    const D = ST.dog; D.visible = true; D.position.set(8.4, 0.3, -3.2); D.rotation.y = -2.4 + (t < T.rollW ? Math.max(0, Math.sin((t - T.rollL) * 6)) * 6.28 * 0 + (t - T.rollL) * 7 : 0); D.position.y = 0.3 + Math.abs(Math.sin(t * 7)) * 0.3 * (t < T.rollW ? 1 : 0);
    ST.coins.roll(2, pocket(kidDog), V(8.0, 0.3, -3.8), T.rollW - 0.4, t, 1.3, 9);
    shot(t, T.rollL, T.jokes, V(6.6, 4.8, 1.8), V(6.8, 4.5, 0.8), V(7.6, 3.0, -5.2));
  } else if (t < T.maxS) {
    ST.sb.visible = true; ST.sb.position.set(6.8, 0.3, -6); ST.sb.rotation.y = -0.6; show(hero, S).at(6.8, 1.3, -6, -0.6); hero.mic.visible = true; hero.setFace("happy"); hero.pose({ rx: -1.3, lz: Math.sin(t * 6) * 0.4 + 0.3 }); idle(hero, t);
    ST.walkers.slice(0, 2).forEach((c, i) => c.at(i ? 9.6 : 3.8, 0.3, i ? -4.6 : -4.8, i ? 2.4 : -2.4));
    shot(t, T.jokes, T.maxS, V(6.4, 5.4, 2.4), V(6.6, 5.2, 1.4), V(6.8, 4.6, -6));
  } else {
    // Max smiles, then the baker: coins roll to me
    const bk = t >= T.bakerW - 0.15; const who = bk ? baker : max; show(who, S).at(5.6, 0.3, -2.6, -2.4); who.setFace((t >= T.maxS + 0.25 && !bk) || (bk && t >= T.bakerW + 0.1) ? "happy" : "neutral"); who.pose({}); idle(who, t);
    show(hero, S).at(7.4, 0.3, -6.4, 0.6); hero.mic.visible = true; hero.setFace("happy"); hero.pose({ rx: -1.3 }); idle(hero, t);
    const t0 = bk ? T.bakerW + 0.15 : T.maxS + 0.4; for (let i = 0; i < 3; i++) ST.coins.roll(3 + i + (bk ? 3 : 0), pocket(who), V(7.0, 0.3, -5.4), t0 + i * 0.12, t, 1.0, 9);
    shot(t, bk ? T.bakerW - 0.15 : T.maxS, bk ? T.schoolW - 0.25 : T.bakerW - 0.15, V(3.4, 4.6, 1.2), V(3.8, 4.4, 0.4), V(6.4, 3.0, -4.4));
  }
  follow(ST.sun, V(6, 0, -4)); R.render(S, cam);
}
function kitchen(t, T) {
  const S = KI.S; hideAll(); KI.coins.hide(); hero.sash.visible = false; mom.sash.visible = false; hero.mic.visible = false; KI.pile.visible = false; KI.sign.visible = false; KI.crib.visible = false; if (KI.fridge) KI.fridge.position.x = 6.3;
  if (t < T.flash) {
    const j = t < T.threeW ? mom : t < T.jobsW ? momJob2 : momJob3; show(j, S).at(-1.0, 0, 0.8, 0.15); j.setFace("worried"); j.pose({ lx: Math.sin(t * 12) * 0.5 - 0.5, rx: -Math.sin(t * 12) * 0.5 - 0.5 }); j.root.rotation.y = 0.15 + Math.sin(t * 4) * 0.2; idle(j, t);
    shot(t, T.mom, T.maxW - 0.1, V(-1.0, 5.2, 9.6), V(-1.0, 4.8, 8.0), V(-1.0, 3.6, 0.8));
  } else if (t < T.never) {
    // flashback: mom making baby me laugh
    KI.crib.visible = true; show(baby, S).at(-1.0, 1.75, 1.2, 0.2); baby.setFace("happy"); baby.pose({ lz: 0.4 + Math.sin(t * 8) * 0.3, rz: -0.4 - Math.sin(t * 8) * 0.3 }); idle(baby, t);
    show(mom, S).at(1.6, 0, -0.6, -0.9); mom.setFace("smirk"); mom.pose({ lx: -2.6, rx: -2.6, lz: Math.sin(t * 6) * 0.4, rz: -Math.sin(t * 6) * 0.4 }); mom.headGrp.rotation.z = Math.sin(t * 5) * 0.3; idle(mom, t);
    for (let i = 0; i < 6; i++) KI.coins.roll(i, V(-1.0, 2.5, 1.2), V(0.9, 0, 2.6), T.flash + 0.3 + i * 0.25, t, 0.8, 9);
    shot(t, T.flash, T.never, V(-1.4, 5.4, 9.0), V(-1.2, 5.0, 7.6), V(0.0, 2.8, 0.6));
  } else {
    // behind the fridge: every coin she saved
    show(mom, S).at(2.6, 0, 0.6, -0.9); show(hero, S).at(1.0, 0, 1.8, -0.9); const k = ease(lin(t, T.never + 0.3, T.never + 1.1));
    if (KI.fridge) KI.fridge.position.x = 6.3 + k * 3.4; KI.pile.visible = k > 0.05; KI.sign.visible = t >= T.forW - 0.2;
    mom.setFace(t >= T.forW ? "happy" : "smirk"); mom.pose({ rx: -1.2 }); hero.setFace(t >= T.forW ? "crying" : "shocked"); hero.pose({}); idle(mom, t); idle(hero, t, 1);
    shot(t, T.never, T.free, V(3.6, 5.4, 8.6), V(4.2, 5.0, 7.0), V(5.6, 3.0, -2.6));
  }
  R.render(S, cam);
}
function school(t, T) {
  const S = SC.S; hideAll(); SC.coins.hide(); show(hero, S).at(0, 0, 3.6, Math.PI); hero.mic.visible = true; hero.setFace("happy"); hero.pose({ rx: -1.3 }); idle(hero, t);
  SC.kids.forEach((c, i) => { const s = t >= T.schoolW + i * 0.04; c.setFace(s ? "happy" : "neutral"); c.pose(s ? { lz: 0.5, rz: -0.5, hx: -0.2 } : {}); c.root.position.y = s ? Math.abs(Math.sin(t * 9 + i)) * 0.3 : 0; idle(c, t, i); for (let k = 0; k < 3; k++) SC.coins.roll(i * 3 + k, pocket(c), V(0, 0, 2.2), T.schoolW + 0.15 + i * 0.05 + k * 0.12, t, 1.1, 9, 1.4); });
  shot(t, T.schoolW - 0.25, T.elect, V(5.4, 5.6, 8.6), V(4.6, 5.0, 7.4), V(0, 2.4, -2.6));
  R.render(S, cam);
}
function fair(t, T) {
  const S = FA.S; hideAll(); FA.coins.hide();
  FA.crowd.forEach((c, i) => { const happy = t >= T.free || (t >= T.mayorW && t < T.hug); c.setFace(happy ? "happy" : t >= T.gbSmileW && t < T.river ? "shocked" : "neutral"); c.pose(happy ? { lz: 0.5 + Math.sin(t * 8 + i) * 0.3, rz: -0.5 } : {}); c.root.position.y = happy ? Math.abs(Math.sin(t * 8 + i)) * 0.4 : 0; idle(c, t, i); });
  // Goldbag + guards on stage, his pile behind him
  const gbOn = t < T.every; FA.bigPile.visible = t < T.mayorW; FA.bigPile.scale.setScalar(t < T.river ? 1 : 1 - 0.9 * ease(lin(t, T.river, T.mayorW))); FA.bags.forEach((b) => (b.visible = t < T.river + 0.8));
  FA.myPile.visible = t < T.river + 0.6; FA.hugePile.visible = t >= T.river + 0.6 && t < T.every + 1.0; FA.hugePile.scale.setScalar(t < T.every ? ease(lin(t, T.river + 0.6, T.mayorW)) : 1 - ease(lin(t, T.every + 0.1, T.every + 1.0)) * 0.95); FA.hugePile.position.x = t < T.every ? -2.4 : mix(-2.4, 2.4, ease(lin(t, T.every + 0.1, T.every + 1.0)));
  if (t < T.me) {
    show(gold, S).at(2.0, 1.2, -5.4, 0); gold.setFace("neutral"); gold.pose({ lz: 0.25, rz: -0.25 }); idle(gold, t);
    guards.forEach((g, i) => { show(g, S).at(i ? 4.6 : -0.6, 1.2, -7.4, 0); g.setFace("neutral"); g.pose({ lx: -1.0, rx: -1.0, lz: -0.6, rz: 0.6 }); idle(g, t, i); });
    shot(t, T.gb, T.me, V(2.6, 5.2, 1.5), V(2.2, 5.0, -0.6), V(2.0, 4.6, -5.4));
  } else if (t < T.free) {
    show(gold, S).at(2.4, 1.2, -6.4, -0.3); gold.setFace(t >= T.gbSmileW ? "happy" : t >= T.gbs + 0.2 ? "worried" : "neutral"); gold.pose(t >= T.gbSmileW && t < T.river ? { lz: 0.4, rz: -0.4 } : { lz: 0.25, rz: -0.25 }); idle(gold, t);
    if (t >= T.gbSmileW - 0.2 && t < T.gbSmileW + 0.3) gold.headGrp.rotation.z += Math.sin(t * 40) * 0.05;
    guards.forEach((g, i) => { show(g, S).at(i ? 5.0 : 0.2, 1.2, -7.8, 0); g.setFace(t >= T.gbSmileW && t < T.river ? "shocked" : "neutral"); g.pose({ lx: -1.0, rx: -1.0, lz: -0.6, rz: 0.6 }); idle(g, t, i); });
    const hx = t < T.told ? -4.4 : t < T.gbs ? mix(-4.4, 0.4, ease(lin(t, T.told, T.told + 0.9))) : 0.4;
    show(hero, S).at(hx, 1.2, -6.0, t < T.told ? 0 : t < T.hug ? 1.2 : 0.8); hero.sash.visible = t >= T.mayorW; hero.mic.visible = false;
    hero.setFace(t >= T.every ? "shocked" : t >= T.smiledW ? "happy" : t >= T.mayorW ? "happy" : t >= T.river ? "shocked" : t >= T.told ? "happy" : "locked_in");
    if (t >= T.told && t < T.gbs + 0.9 && hx < 0.4) hero.walk(t, 10, 0, 0.6); else hero.pose(t >= T.mayorW && t < T.hug ? { lx: -2.6, rx: -2.6 } : t >= T.hug && t < T.every ? { lx: -1.4, rx: -1.4 } : {}); idle(hero, t);
    if (t >= T.hug) { const k = ease(lin(t, T.hug, T.hugW)); show(mom, S).at(mix(-5.0, -0.9, k), 1.2, mix(-4.6, -5.6, k), 1.4); if (k < 1) mom.walk(t, 14, 0, 1.0); else mom.pose({ lx: -1.5, rx: -1.5, lz: -0.4, rz: 0.4 }); mom.setFace(t >= T.every ? "smirk" : "happy"); mom.sash.visible = false; idle(mom, t); }
    // coin rivers: Goldbag -> me, then me -> mom
    if (t >= T.gbSmileW && t < T.every) for (let i = 0; i < 70; i++) FA.coins.roll(i, V(4.0, 3.4, -9.0), V(-2.0, 1.2, -7.6), T.gbSmileW + 0.3 + (i % 70) * 0.05, t, 1.3, 0.2, 2.0);
    if (t >= T.every) for (let i = 0; i < 70; i++) FA.coins.roll(i, V(-2.0, 2.6, -7.6), V(-1.8, 1.2, -4.8), T.every + 0.2 + i * 0.02, t, 0.9, 0.2, 1.6);
    if (t < T.told) shot(t, T.elect, T.told, V(-1.0, 10.8, 6.0), V(-0.8, 9.6, 4.0), V(-0.8, 3.4, -7.4));
    else if (t < T.gbs) shot(t, T.told, T.gbs, V(-3.4, 4.6, -1.4), V(-2.8, 4.4, -2.0), V(1.6, 4.6, -6.4));
    else if (t < T.river) shot(t, T.gbs, T.river, V(1.6, 5.8, -1.0), V(2.0, 6.0, -3.2), V(2.4, 5.9, -6.4));
    else if (t < T.hug) shot(t, T.river, T.hug, V(-0.6, 10.4, 5.6), V(-0.4, 9.0, 3.2), V(0.0, 3.4, -7.0));
    else if (t < T.smiled) shot(t, T.hug, T.smiled, V(-2.0, 6.0, 1.8), V(-1.6, 5.6, 0.8), V(-0.2, 3.8, -6.2));
    else if (t < T.every) shot(t, T.smiled, T.every, V(-0.6, 4.6, -2.6), V(-0.4, 4.6, -3.2), V(0.4, 4.4, -6.0));
    else shot(t, T.every, T.flash, V(3.8, 5.6, 0.8), V(3.4, 5.2, 0.0), V(-0.6, 3.0, -6.0));
  } else {
    // ending: Mayor Mom, everyone smiling, even Goldbag
    show(mom, S).at(0, 1.2, -6.2, 0); mom.sash.visible = true; mom.setFace("happy"); mom.pose({ lx: -2.6, rx: -2.6 }); idle(mom, t);
    show(hero, S).at(-2.6, 1.2, -6.0, 0.2); hero.sash.visible = false; hero.setFace("happy"); hero.pose({ lz: 0.6, rz: -0.6 }); hero.root.position.y = 1.2 + Math.abs(Math.sin(t * 8)) * 0.4; idle(hero, t);
    show(gold, S).at(2.8, 1.2, -6.4, -0.2); gold.setFace("happy"); gold.pose({ lz: 0.5, rz: -0.5 }); idle(gold, t, 2);
    guards.forEach((g, i) => { show(g, S).at(i ? 5.2 : -5.0, 1.2, -7.4, 0); g.setFace("happy"); g.pose({ lz: 0.6, rz: -0.6 }); idle(g, t, i); });
    shot(t, T.free, T.out + 3, V(0, 6.6, 1.6), V(0, 6.0, 0.2), V(0, 3.8, -6.4));
  }
  follow(FA.sun, V(0, 2, -6)); R.render(S, cam);
}
