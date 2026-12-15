// "In this town, you get one wish every year, on your birthday." (Coral Corp reel)
const NAT = ["#7A4A26", "#1C1418", "#E8C25A", "#B5651D", "#3A2418", "#C9A27A"];
let ST, KI, hero, OLD;

// ---------- props ----------
const FLAME = basic("#FFB23C", { toneMapped: false }), FLAME2 = basic("#FFF2B0", { toneMapped: false });
function cake(o = {}) {
  const g = new THREE.Group(), s = o.s || 1, col = o.col || "#FF9AD0";
  M(new THREE.CylinderGeometry(0.95 * s, 0.95 * s, 0.1, 32), std({ color: "#FFFFFF", roughness: 0.3 }), [0, 0.05, 0], null, g);
  M(new THREE.CylinderGeometry(0.78 * s, 0.78 * s, 0.62 * s, 32), std({ color: "#F6E3C8", roughness: 0.7 }), [0, 0.1 + 0.31 * s, 0], null, g);
  M(new THREE.CylinderGeometry(0.8 * s, 0.8 * s, 0.16 * s, 32), std({ color: col, roughness: 0.45 }), [0, 0.1 + 0.62 * s, 0], null, g);
  for (let i = 0; i < 14; i++) { const a = (i / 14) * Math.PI * 2; M(new THREE.SphereGeometry(0.1 * s, 8, 6), std({ color: col, roughness: 0.4 }), [Math.cos(a) * 0.72 * s, 0.1 + 0.55 * s, Math.sin(a) * 0.72 * s], null, g, false); }
  const r = rng(o.seed || 3); for (let i = 0; i < 16; i++) { const a = r() * 6.28, d = r() * 0.6 * s; M(new THREE.BoxGeometry(0.06, 0.03, 0.14), basic(RAINBOW[i % 8]), [Math.cos(a) * d, 0.1 + 0.71 * s, Math.sin(a) * d], [0, r() * 3, 0], g, false); }
  const flames = [], n = o.candles ?? 4;
  for (let i = 0; i < n; i++) { const a = (i / n) * Math.PI * 2 + 0.4, d = n > 1 ? 0.4 * s : 0, x = Math.cos(a) * d, z = Math.sin(a) * d;
    M(new THREE.CylinderGeometry(0.05, 0.05, 0.5, 8), std({ color: RAINBOW[(i * 3) % 8], roughness: 0.4 }), [x, 0.1 + 0.95 * s, z], null, g, false);
    const f = new THREE.Group(); f.position.set(x, 0.1 + 0.95 * s + 0.36, z); g.add(f); M(new THREE.ConeGeometry(0.08, 0.24, 10), FLAME, [0, 0, 0], null, f, false); M(new THREE.SphereGeometry(0.05, 8, 6), FLAME2, [0, -0.05, 0], null, f, false); flames.push(f); }
  g.flames = flames; g.lit = (on, t = 0) => flames.forEach((f, i) => { f.visible = on; f.scale.set(1, 1 + 0.25 * Math.sin(t * 20 + i * 2), 1); });
  return g;
}
const HAT_T = ctex(128, 128, (g, w, h) => { g.fillStyle = "#3D9BFF"; g.fillRect(0, 0, w, h); for (let x = -h; x < w; x += 32) { g.fillStyle = "#FFD23F"; g.beginPath(); g.moveTo(x, h); g.lineTo(x + 14, h); g.lineTo(x + 14 + h, 0); g.lineTo(x + h, 0); g.fill(); } });
function partyHat(c, col) { const g = new THREE.Group(); g.position.set(0.1, 1.55, 0); g.rotation.z = -0.18; c.headGrp.add(g); M(new THREE.ConeGeometry(0.42, 1.1, 18), std({ map: HAT_T, color: col || "#FFFFFF", roughness: 0.6 }), [0, 0, 0], null, g); M(new THREE.SphereGeometry(0.13, 10, 8), std({ color: "#FFFFFF" }), [0, 0.58, 0], null, g); return g; }
function stache() { const g = new THREE.Group(), m = std({ color: "#A0602E", roughness: 0.7 }); for (const s of [-1, 1]) { M(new THREE.SphereGeometry(0.3, 14, 10), m, [s * 0.26, 0, 0], null, g).scale.set(1.3, 0.55, 0.6); M(new THREE.SphereGeometry(0.16, 10, 8), m, [s * 0.62, 0.12, 0], null, g).scale.set(1.2, 0.8, 0.6); } return g; }
function pool() {
  const g = new THREE.Group(); const side = ctex(256, 64, (gg, w, h) => { gg.fillStyle = "#3D9BFF"; gg.fillRect(0, 0, w, h); gg.fillStyle = "#FFFFFF"; for (let x = 0; x < w; x += 64) gg.fillRect(x, 8, 32, 10); }, [4, 1]);
  M(new THREE.CylinderGeometry(2.8, 2.8, 1.9, 40, 1, true), std({ map: side, roughness: 0.5, side: THREE.DoubleSide }), [0, 0.95, 0], null, g);
  M(new THREE.TorusGeometry(2.8, 0.14, 8, 48), std({ color: "#FFFFFF" }), [0, 1.9, 0], [Math.PI / 2, 0, 0], g);
  M(new THREE.CircleGeometry(2.75, 40), std({ color: "#5FD0F0", roughness: 0.05, metalness: 0.1, transparent: true, opacity: 0.85 }), [0, 1.6, 0], [-Math.PI / 2, 0, 0], g, false);
  M(new THREE.TorusGeometry(0.9, 0.26, 10, 24), std({ color: "#FF5FAE", roughness: 0.3 }), [1.2, 1.72, -0.8], [Math.PI / 2, 0, 0], g);
  return g;
}
function calTex(day, big) {
  return ctex(256, 300, (g, w, h) => {
    g.fillStyle = "#FFFFFF"; g.fillRect(0, 0, w, h); g.fillStyle = "#D7263D"; g.fillRect(0, 0, w, 64); g.fillStyle = "#FFFFFF"; g.font = "900 34px Montserrat, sans-serif"; g.textAlign = "center"; g.fillText(big ? "MY BIRTHDAY" : "FEBRUARY", w / 2, 45);
    g.fillStyle = "#1E2433";
    if (big) { g.font = "900 130px Montserrat, sans-serif"; g.fillText(String(day), w / 2, 210); g.font = "800 30px Montserrat"; g.fillStyle = "#D7263D"; g.fillText("HAPPY B-DAY!", w / 2, 268); return; }
    g.font = "700 20px Montserrat, sans-serif";
    for (let d = 1; d <= 29; d++) { const c = (d - 1) % 7, r = Math.floor((d - 1) / 7), x = 22 + c * 35, y = 98 + r * 44; g.fillText(String(d), x + 8, y + 8); if (d === 29) { g.strokeStyle = "#D7263D"; g.lineWidth = 6; g.beginPath(); g.arc(x + 8, y + 1, 20, 0, 7); g.stroke(); } }
  });
}

// ---------- sets ----------
function buildStreet() {
  const E = envStreet(), S = E.S;
  for (const g of S.children) if (g.isGroup && Math.abs(Math.abs(g.position.x) - 3.7) < 0.1 && (Math.abs(g.position.z + 21) < 0.1 || Math.abs(g.position.z + 6.5) < 0.1)) g.position.z -= 80;
  const table = (x, z) => { const g = new THREE.Group(); g.position.set(x, 0.3, z); S.add(g); M(rb(2.4, 0.14, 1.4, 0.04), std({ color: "#FFFFFF", roughness: 0.6 }), [0, 2.0, 0], null, g); for (const sx of [-1, 1]) for (const sz of [-1, 1]) M(new THREE.CylinderGeometry(0.06, 0.06, 2, 6), std({ color: "#C0C6D0", metalness: 0.6 }), [sx * 1.05, 1.0, sz * 0.55], null, g); return g; };
  const t1 = table(6.6, -9.6), t2 = table(-6.6, -2.4);
  const c1 = cake({ col: "#3D9BFF", candles: 6, seed: 5 }); c1.position.set(0, 2.07, 0); t1.add(c1);
  const c2 = cake({ col: "#FF9AD0", candles: 5, seed: 7, s: 0.9 }); c2.position.set(0, 2.07, 0); t2.add(c2);
  const kid = townie(3, HC.black, { scale: 0.74, shirt: "tee#22B8A8" }).at(6.6, 0.3, -11.0, 0); partyHat(kid, "#FF9AD0");
  const guests = [[5.0, -11.6, 0.4], [8.3, -11.3, -0.4], [6.0, -12.8, 0.1]].map(([x, z, r], i) => { const c = townie(10 + i, NAT[i % 6], { scale: 0.74 }).at(x, 0.3, z, r); partyHat(c, RAINBOW[i * 2]); return c; });
  const sis = makeChar({ shirt: "tee#F25C9B", pants: "denim", skin: "#FFD0A8", hair: HC.brown, hairStyle: { long: true, pony: true, bang: -1 }, scale: 0.7 }).at(-6.6, 0.3, -3.8, 0); partyHat(sis);
  const pup = makeDog(S, "#F2E2C4"); pup.dog.scale.setScalar(0.5); pup.dog.position.set(-5.0, 0.3, -1.4); pup.dog.rotation.y = 0.5;
  const fr = townie(20, HC.blue, { shirt: "stripe#1F6FBF", hairStyle: { spiky: true } }).at(-1.2, 0, -14, 0.3);
  const pl = pool(); pl.position.set(-1.2, 0, -14); S.add(pl);
  const may = makeChar(CAST.mayor).at(2.6, 0, -27.5, -0.25); const st = stache(); st.position.set(0, 0.32, 0.66); may.headGrp.add(st);
  const fans = [[-0.6, -29.6, 1.0], [5.6, -29.8, -1.0], [0.8, -31.4, 0.5], [4.2, -31.6, -0.4]].map(([x, z, r], i) => townie(30 + i, NAT[(i + 2) % 6]).at(x, 0, z, r));
  const walkers = [[-6.7, -18, 0, 0.3], [6.6, -36, Math.PI, 0.3], [-6.4, -42, 0, 0.3], [6.8, -50, Math.PI, 0.3]].map(([x, z, r, y], i) => townie(40 + i, NAT[(i + 1) % 6]).at(x, y, z, r));
  for (const c of [kid, ...guests, sis, fr, may, ...fans, ...walkers]) S.add(c.root);
  // balloons on the party mailbox side
  const bal = []; for (let i = 0; i < 6; i++) { const g = new THREE.Group(); g.position.set(8.3 + (i % 3) * 0.5, 4.6 + Math.floor(i / 3) * 0.8, -8.0 + (i % 2) * 0.5); S.add(g); M(new THREE.SphereGeometry(0.45, 14, 10), std({ color: RAINBOW[i + 1], roughness: 0.25 }), [0, 0, 0], null, g).scale.y = 1.2; M(new THREE.CylinderGeometry(0.01, 0.01, 2.4, 4), basic("#EEE"), [0, -1.7, 0], null, g, false); bal.push(g); }
  return { ...E, c1, c2, kid, guests, sis, pup, fr, pl, may, st, fans, walkers, bal };
}
function buildKitchen() {
  const E = envKitchen(), S = E.S;
  const cal = M(new THREE.PlaneGeometry(1.7, 2.0), std({ map: calTex(29), roughness: 0.6 }), [6.3, 5.0, -1.58], null, S, false);
  const mom = makeChar(CAST.mom).at(-5.0, 0, 0.9, 0.7);
  const dad = makeChar({ shirt: "flannel", pants: "khaki", skin: "#F0B892", hair: HC.brown, hairStyle: { bang: -1 }, extra: "stache" }).at(-4.6, 0, -1.9, 0.45);
  const sis = makeChar({ shirt: "tee#F25C9B", pants: "denim", skin: "#FFD0A8", hair: HC.brown, hairStyle: { long: true, pony: true, bang: -1 }, scale: 0.7 }).at(2.8, 0, 1.6, -0.7);
  for (const c of [mom, dad, sis]) { S.add(c.root); partyHat(c, RAINBOW[[1, 4, 6][[mom, dad, sis].indexOf(c)]]); }
  const big = cake({ col: "#FFD23F", candles: 4, seed: 9, s: 1.15 }); big.position.set(-2.5, 3.08, 0.5); S.add(big);
  const piles = [0, 1, 2, 3].map((i) => { const c = cake({ col: ["#FF9AD0", "#8B5A3C", "#3D9BFF", "#7AD04A"][i], candles: i === 0 ? 0 : 1, seed: 20 + i, s: 0.85 }); S.add(c); return c; });
  // banner over the window
  M(new THREE.PlaneGeometry(4.6, 0.9), basic("#FFFFFF", { map: signTex(["HAPPY BIRTHDAY!"], "#D7263D", "#FFF8F2", 768, 150, 74) }), [-1.5, 8.75, -3.9], null, S, false);
  for (let i = 0; i < 8; i++) M(new THREE.SphereGeometry(0.4, 14, 10), std({ color: RAINBOW[i], roughness: 0.25 }), [-6.8 + (i % 2) * 0.6 + (i > 3 ? 10.4 : 0), 8.4 - (i % 4) * 0.5, -3.4], null, S).scale.y = 1.2;
  const clock = new THREE.Group(); clock.position.set(4.6, 9.4, -3.95); S.add(clock);
  M(new THREE.CircleGeometry(0.7, 28), std({ color: "#FFF8EA" }), [0, 0, 0], null, clock, false); M(new THREE.TorusGeometry(0.7, 0.07, 8, 28), std({ color: "#1E2433" }), [0, 0, 0], null, clock, false);
  const hand = new THREE.Group(); hand.position.z = 0.02; clock.add(hand); M(new THREE.BoxGeometry(0.07, 0.55, 0.02), basic("#1E2433"), [0, 0.25, 0], null, hand, false);
  return { ...E, cal, mom, dad, sis, big, piles, hand };
}

export default {
  ACC: { ONE: "g", WISH: "g", BIRTHDAY: "p", PUPPY: "o", POOL: "c", MAYOR: "c", BIGGER: "o", MUSTACHE: "o", FEBRUARY: "r", "TWENTYNINTH": "r", FOUR: "r", YEARS: "r", THOUSAND: "c", HUNDRED: "c", SIXTY: "c", DAYS: "c", FINALLY: "g", CANDLES: "o", MORE: "g", BIRTHDAYS: "g", EVERY: "c", SINGLE: "c", DAY: "c", CAKE: "p", BREAKFAST: "o", LUNCH: "o", DINNER: "o", PLEASE: "r", FOLLOW: "c" },
  times: (B, wd, st) => ({
    wishW: wd(1, 6), sis: st(2), pupW: wd(2, 5), fr: st(3), poolW: wd(3, 6), may: st(4), stW: wd(4, 6), feb: st(5), febW: wd(5, 4), four: st(6), fourW: wd(6, 7),
    wait: st(7), waitW: wd(7, 2), today: st(8), blowW: wd(8, 3), more: st(9), moreW: wd(9, 4), now: st(10), dayW: wd(10, 4),
    bf: st(11, 0.1), bfW: wd(11, 0), lu: st(12, 0.1), luW: wd(12, 0), di: st(13, 0.1), diW: wd(13, 0), nb: st(14, 0.1), older: st(15, 0.1), olderW: wd(15, 4), twelve: st(16, 0.12), twW: wd(16, 1), old: st(17, 0.12), oldW: wd(17, 2), out: st(18, 0.2), pl: st(14, 0.1),
  }),
  build() { ST = buildStreet(); KI = buildKitchen(); hero = makeChar(CAST.hero); partyHat(hero, "#FF5472");
    OLD = makeChar({ ...CAST.hero, hair: "#F2F2F6", extra: "glasses" }); partyHat(OLD, "#FF5472"); KI.S.add(OLD.root);
    const wh = std({ color: "#F4F4F8", roughness: 0.9 }); M(rb(1.15, 0.95, 0.35, 0.15), wh, [0, 0.0, 0.62], null, OLD.headGrp); M(new THREE.ConeGeometry(0.5, 0.9, 12), wh, [0, -0.6, 0.62], [Math.PI, 0, 0], OLD.headGrp);
    const cane = new THREE.Group(); cane.position.set(1.5, 3.9, 0); OLD.root.add(cane); M(new THREE.CylinderGeometry(0.07, 0.07, 4.2, 8), std({ color: "#7A4A26", roughness: 0.6 }), [0, -2.4, 0.5], [0.12, 0, 0], cane); M(new THREE.TorusGeometry(0.25, 0.07, 6, 12, Math.PI), std({ color: "#7A4A26" }), [0, -0.2, 0.25], [0, Math.PI / 2, 0], cane); },
  warm: (T) => [0.5, T.feb + 0.3],
  badges: (T) => [[0, "IN THIS TOWN...", C.cream, C.ink], [T.sis, "MY SISTER", "#FF7AC0", C.ink], [T.fr, "MY BEST FRIEND", C.cyan, C.ink], [T.may, "THE MAYOR", C.gold, C.ink], [T.feb, "ME", "#FF5A4E", C.ink], [T.today, "FINALLY", C.gold, C.ink], [T.now, "NOW", C.cyan, C.ink], [T.bf, "7:00 AM", C.tang, C.ink], [T.lu, "12:00 PM", C.gold, C.ink], [T.di, "6:00 PM", "#B78CFF", C.ink], [T.nb, "DAY 81", "#FF5A4E", C.ink], [T.twelve, "ME, AGE 12", C.cream, C.ink]],
  cuts: (T) => [T.sis, T.fr, T.may, T.feb, T.wait, T.today, T.now, T.bf, T.lu, T.di, T.nb, T.twelve, T.old],
  frame(t, T) { return t < T.feb ? street(t, T) : kitchen(t, T); },
  overlay(t, T) {
    const poof = (obj, dy, t0, col = C.gold, n = 14) => { if (t < t0) return; const [x, y] = project(obj, dy); burst(x, y, col, t0, t, n, 170); if (t < t0 + 0.6) hudStar(x, y, 40 * (1 - lin(t, t0, t0 + 0.6)), "#FFFFFF"); };
    if (t < T.sis) { poof(ST.c1, 1.4, T.wishW); if (t >= T.wishW) stamp("1 WISH / YEAR", W / 2, 360, C.gold, pop(t, T.wishW, 0.3), -0.05, 56); }
    if (t >= T.sis && t < T.fr) { poof(ST.pup.head, 0.2, T.pupW - 0.05, C.gold); if (t >= T.pupW) tagAt(ST.pup.head, 0.4, "PUPPY!", T.pupW, t, C.tang, 150, -90); }
    if (t >= T.fr && t < T.may) { poof(ST.fr.headGrp, 0, T.poolW - 0.05, C.cyan); if (t >= T.poolW) tagAt(ST.pl, 2.0, "POOL!", T.poolW + 0.1, t, C.cyan, -150, -110); }
    if (t >= T.may && t < T.feb) { poof(ST.st, 0, T.stW - 0.05, C.gold, 10); if (t >= T.stW) stamp("BIGGER.", W / 2, 360, C.tang, pop(t, T.stW + 0.25, 0.3), -0.06, 66); }
    if (t >= T.feb && t < T.wait) { if (t >= T.febW) tagAt(KI.cal, 0.9, "FEB 29", T.febW, t, "#FF5A4E", -150, -80); if (t >= T.fourW) stamp("1 WISH / 4 YEARS", W / 2, 360, "#FF5A4E", pop(t, T.fourW, 0.3), -0.05, 52, C.cream); }
    if (t >= T.wait && t < T.today) { const k = clamp((t - T.waitW) / (T.today - T.waitW - 0.15)); const n = Math.round(1 + 1459 * Math.pow(k, 1.6)); if (t >= T.waitW) counter("DAY " + n.toLocaleString("en-US"), W / 2, 380, C.cyan, pop(t, T.waitW, 0.3), 56); hud.fillStyle = `rgba(20,24,60,${0.28 * (0.5 + 0.5 * Math.sin(t * 22))})`; hud.fillRect(0, 0, W, H); }
    if (t >= T.today && t < T.more) { if (t >= T.blowW + 0.15) { const [x, y] = project(KI.big, 1.6); for (let i = 0; i < 4; i++) { const k = lin(t, T.blowW + 0.15 + i * 0.05, T.blowW + 1.2); hud.globalAlpha = (1 - k) * 0.7; hud.fillStyle = "#DDE2EA"; hud.beginPath(); hud.arc(x + (i - 1.5) * 26 + k * 30, y - k * 120, 10 + k * 26, 0, 7); hud.fill(); } hud.globalAlpha = 1; } }
    if (t >= T.more && t < T.now) { const [x, y] = project(hero.headGrp, 1.8); if (t >= T.more + 0.1) bubble("MORE\nBIRTHDAYS!", clamp(x, 160, 560), y, pop(t, T.more + 0.1, 0.3), 36); if (t >= T.moreW) { hudStar(W / 2, 640, 90 * pop(t, T.moreW, 0.4), C.gold); confetti(T.moreW, t, 60); } }
    if (t >= T.now && t < T.bf) { const k = Math.floor((t - T.now) * 7); for (let i = 0; i < 3; i++) { const day = (k + i) % 28 + 1; const y = 470 + i * 0; hud.save(); hud.translate(W / 2 + (i - 1) * 205, y + Math.sin(t * 6 + i) * 8); hud.rotate((i - 1) * 0.08); rr(-90, -100, 180, 200, 16); hud.fillStyle = "#FFFFFF"; hud.fill(); hud.lineWidth = 6; hud.strokeStyle = C.ink; hud.stroke(); rr(-90, -100, 180, 44, 16); hud.fillStyle = "#D7263D"; hud.fill(); htext(["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"][(k + i) % 7], 0, -70, 26, C.cream, { stroke: 0 }); htext(String(day), 0, 10, 72, C.ink, { stroke: 0 }); htext("B-DAY!", 0, 70, 24, "#D7263D", { stroke: 0 }); hud.restore(); } }
    const slam = (t0, lab) => { if (t >= t0) pill(lab, W / 2, 380, C.cream, C.ink, 34, pop(t, t0, 0.3)); };
    if (t >= T.bf && t < T.lu) { hud.fillStyle = "rgba(255,200,120,.12)"; hud.fillRect(0, 0, W, H); slam(T.bfW + 0.1, "CAKE #1"); }
    if (t >= T.lu && t < T.di) slam(T.luW + 0.1, "CAKE #2");
    if (t >= T.di && t < T.pl) { hud.fillStyle = "rgba(30,30,90,.22)"; hud.fillRect(0, 0, W, H); slam(T.diW + 0.1, "CAKE #3"); }
    if (t >= T.nb && t < T.twelve) { hud.fillStyle = `rgba(20,20,60,${0.22 + 0.15 * lin(t, T.nb, T.older)})`; hud.fillRect(0, 0, W, H); if (t >= T.older) { const n = Math.min(81, Math.floor((t - T.older) * 40)); counter("BIRTHDAYS: " + (1 + n), W / 2, 380, C.gold, 1, 40); for (let i = 0; i < 4; i++) { const k = ((t - T.older) * 1.6 + i / 4) % 1; hud.globalAlpha = 1 - k; htext("+1 YEAR", 200 + i * 110, 820 - k * 260, 30, C.cream, { stroke: 7 }); } hud.globalAlpha = 1; } }
    if (t >= T.twelve && t < T.old && t >= T.twW) pill("AGE: 12", W / 2, 380, C.cyan, C.ink, 44, pop(t, T.twW, 0.3));
    if (t >= T.old && t < T.out) { if (t >= T.oldW) stamp("LOOKS: 93", W / 2, 380, "#FF5A4E", pop(t, T.oldW, 0.3), -0.06, 66, C.cream); const [x, y] = project(KI.mom.headGrp, 1.6); if (t >= T.oldW + 0.7) bubble("CAKE?", clamp(x, 160, 560), y, pop(t, T.oldW + 0.7, 0.3), 34); }
  },
  cues: (T) => [
    [0, "birds", 0.8, 0, T.feb], ...[T.sis, T.fr, T.may, T.feb, T.wait, T.today, T.now, T.bf, T.lu, T.di, T.pl].map((c) => [c - 0.12, "whoosh", 0.3]), [T.out - 0.1, "whoosh_big", 0.35],
    [T.wishW - 0.2, "hiss", 0.25], [T.wishW, "sparkle", 0.4], [T.wishW + 0.1, "applause", 0.35, 0, T.wishW + 1.4],
    [T.pupW - 0.05, "sparkle", 0.4], [T.pupW + 0.05, "pop", 0.35, 0, 900], [T.pupW + 0.25, "bark", 0.5], [T.pupW + 0.6, "bark", 0.4],
    [T.poolW - 0.05, "sparkle", 0.4], [T.poolW + 0.05, "splash", 0.55], [T.poolW + 0.3, "pop", 0.25],
    [T.stW - 0.05, "sparkle", 0.35], [T.stW + 0.05, "boing", 0.45], [T.stW + 0.25, "wobble", 0.35], [T.stW + 0.4, "gasp", 0.35],
    [T.febW, "thump", 0.4, 0, 100], [T.fourW, "buzz", 0.35], [T.waitW, "ticks", 0.5, 0, T.today - 0.2], [T.waitW, "rise", 0.5, 0, T.today - 0.2],
    [T.today + 0.2, "chime", 0.3, 0, [523.3, 659.3, 784]], [T.blowW, "hiss", 0.4], [T.blowW + 0.15, "whoosh", 0.3], [T.moreW, "win", 0.45], [T.moreW, "sparkle", 0.45], [T.moreW + 0.1, "applause", 0.4, 0, T.now + 0.4],
    ...[0, 1, 2, 3, 4, 5, 6, 7, 8].map((i) => [T.now + 0.15 + i * 0.14, "tick", 0.3, 0, 2600]), [T.dayW, "ding", 0.3, 0, 1046],
    [T.bfW + 0.1, "thump", 0.55, 0, 90], [T.bfW + 0.2, "chime", 0.25, 0, [523.3, 659.3, 784]], [T.luW + 0.1, "thump", 0.55, 0, 90], [T.luW + 0.2, "chime", 0.22, 0, [493.9, 587.3, 740]],
    [T.diW + 0.1, "thump", 0.6, 0, 80], [T.diW + 0.25, "sad", 0.35], [T.nb, "hum", 0.3, 0, T.twelve], [T.olderW, "rise", 0.6, 0, T.twelve - 0.1], ...Array.from({ length: 10 }, (_, i) => [T.older + 0.1 + i * 0.18, "tick", 0.3, 0, 2200 + i * 80]), [T.twW, "ding", 0.35, 0, 880], [T.old - 0.1, "whoosh_big", 0.4], [T.oldW, "boom", 0.45], [T.oldW + 0.1, "minor", 0.4], [T.oldW + 0.7, "pop", 0.3, 0, 600], [T.oldW + 0.9, "wobble", 0.25],
    ...[0, 1, 2].map((i) => [T.out + 0.25 + i * 0.25, "pop", 0.4, 0, 700 + 250 * i]),
  ],
};

function street(t, T) {
  const { c1, c2, kid, guests, sis, pup, fr, pl, may, st, fans, walkers, bal } = ST; ST.S.add(hero.root); hero.root.visible = false;
  let focus = V(0, 0, -10);
  if (t < T.sis) shot(t, 0, T.sis, V(0.6, 6.8, -2.0), V(2.2, 5.4, -4.8), V(6.6, 3.0, -10.8));
  else if (t < T.fr) { shot(t, T.sis, T.fr, V(-2.0, 4.2, 4.0), V(-2.4, 3.9, 3.0), V(-6.0, 2.2, -2.4)); focus = V(-6, 0, -2); }
  else if (t < T.may) { shot(t, T.fr, T.may, V(2.2, 6.4, -3.6), V(1.8, 6.0, -5.2), V(-1.2, 2.4, -14)); focus = V(-1, 0, -14); }
  else { shot(t, T.may, T.feb, V(1.2, 5.2, -21.0), V(1.5, 5.0, -22.2), V(2.6, 5.0, -27.5)); focus = V(2, 0, -27); }
  follow(ST.sun, focus);
  // birthday kid blows, the guests cheer
  c1.lit(t < T.wishW - 0.15, t); kid.pose(t < T.wishW ? { hx: 0.25 } : { lz: -2.5, rz: 2.5 }); kid.setFace(t < T.wishW - 0.15 ? "locked_in" : "happy"); idle(kid, t);
  guests.forEach((c, i) => { if (t >= T.wishW) c.clap(t, i); else c.pose({}); c.setFace("happy"); idle(c, t, i); });
  bal.forEach((b, i) => { b.position.y = 4.6 + Math.floor(i / 3) * 0.8 + Math.sin(t * 1.4 + i) * 0.15; });
  // sister and the puppy
  c2.lit(t < T.pupW - 0.2, t); pup.dog.visible = t >= T.pupW; if (pup.dog.visible) { pup.dog.scale.setScalar(0.7 * back(lin(t, T.pupW, T.pupW + 0.3))); pup.step(t); pup.head.rotation.x = Math.sin(t * 6) * 0.15; }
  sis.pose(t >= T.pupW ? { lz: -2.4, rz: 2.4 + Math.sin(t * 9) * 0.2 } : { hx: 0.2 }); sis.setFace(t >= T.pupW ? "happy" : "locked_in"); sis.root.position.y = 0.3 + (t >= T.pupW ? Math.abs(Math.sin(t * 8)) * 0.3 : 0); idle(sis, t);
  // best friend + pool
  const pk = back(lin(t, T.poolW, T.poolW + 0.3)); pl.visible = t >= T.poolW; pl.scale.set(Math.max(0.01, pk), Math.max(0.01, pk), Math.max(0.01, pk));
  fr.root.position.y = t >= T.poolW ? 0.4 + Math.sin(t * 2) * 0.12 : 0; fr.pose(t >= T.poolW ? { lz: -2.2, rz: 2.2 } : { hx: 0.2, lx: -0.3, rx: -0.3 }); fr.setFace(t >= T.poolW ? "happy" : "locked_in"); idle(fr, t);
  // the mayor's mustache
  const sk = t < T.stW ? 1 : mix(1, 2.7, back(lin(t, T.stW, T.stW + 0.45))); st.scale.set(sk, Math.min(sk, 2.0), Math.min(sk, 1.6)); st.rotation.z = Math.sin(t * 3) * 0.04 * (sk - 1);
  may.pose(t >= T.stW ? { lz: -0.9, rz: 0.9 } : { lx: -1.25, rx: -1.25, lz: -0.3, rz: 0.3 }); may.setFace(t >= T.stW ? "happy" : "locked_in"); idle(may, t);
  fans.forEach((c, i) => { if (t >= T.stW + 0.3) { c.pose({ lx: -0.4, rx: -0.4, lz: -0.6, rz: 0.6 }); c.setFace(i % 2 ? "shocked" : "worried"); } else { c.clap(t, i); c.setFace("happy"); } idle(c, t, i); });
  walkers.forEach((c, i) => { c.walk(t, 8, i, 0.4); c.root.position.y += 0.3; c.setFace("neutral"); });
  ST.dog.position.set(7.2, 0.3, -14.2); ST.dog.rotation.y = -0.6; ST.dogTail.rotation.z = Math.sin(t * 14) * 0.5;
  R.render(ST.S, cam);
}
function kitchen(t, T) {
  const { cal, mom, dad, sis, big, piles, hand } = KI; KI.S.add(hero.root); hero.root.visible = true;
  const party = t >= T.today && t < T.bf;
  // calendar: Feb, then "my birthday" every day
  if (t >= T.now && !cal.isBd) { cal.material.map = calTex(1, true); cal.material.needsUpdate = true; cal.isBd = true; }
  hand.rotation.z = t >= T.wait && t < T.today ? -t * 40 : -t * 0.4;
  mom.root.visible = dad.root.visible = sis.root.visible = party || t >= T.bf;
  big.visible = t >= T.today && t < T.bf; big.lit(t < T.blowW + 0.1, t);
  if (t < T.today) { // waiting
    hero.at(3.6, 0, 0.6, t < T.wait ? Math.PI * 0.62 : 0.1); hero.pose(t < T.wait ? { hy: 0.2 } : { lx: -0.2, rx: -0.2, hx: 0.35 }); hero.setFace(t < T.fourW ? "worried" : t < T.wait ? "crying" : "locked_in");
    if (t < T.wait) shot(t, T.feb, T.wait, V(2.6, 5.6, 6.6), V(3.4, 5.4, 5.2), V(5.6, 4.6, -1.6));
    else shot(t, T.wait, T.today, V(0.6, 6.0, 10.4), V(1.4, 5.6, 9.0), V(3.0, 4.6, -1.0));
  } else if (t < T.bf) { // the party
    hero.at(-0.6, 0, -1.85, -0.25); const blow = t >= T.blowW - 0.2 && t < T.blowW + 0.4;
    hero.pose(t >= T.moreW ? { lz: -2.6, rz: 2.6 } : blow ? { hx: 0.45 } : { lx: -0.3, rx: -0.3 }); hero.setFace(t >= T.more ? "happy" : blow ? "locked_in" : "smirk");
    if (t < T.more) shot(t, T.today, T.more, V(-0.4, 6.8, 9.4), V(-0.6, 6.0, 7.4), V(-1.4, 4.4, -0.8));
    else if (t < T.now) shot(t, T.more, T.now, V(0.8, 5.8, 6.2), V(0.6, 5.8, 5.4), V(-0.8, 5.0, -1.8));
    else shot(t, T.now, T.bf, V(-1.0, 7.2, 11.2), V(-1.0, 7.4, 12.2), V(-1.0, 4.4, -0.6));
    mom.at(-5.0, 0, 0.9, 0.7); dad.at(-4.6, 0, -1.9, 0.45); sis.at(2.8, 0, 1.6, -0.7);
    [mom, dad, sis].forEach((c, i) => { if (t >= T.blowW + 0.1) c.clap(t, i); else c.pose({}); c.setFace("happy"); });
  } else { // cake, cake, cake
    hero.at(-1.0, 0, -1.85, 0); const n = t >= T.di ? 3 : t >= T.lu ? 2 : 1, tired = n >= 3 || t >= T.pl;
    hero.pose(t >= T.twelve ? { lx: -0.2, rx: -0.2 } : t >= T.nb ? { lx: -1.1, rx: -1.1, lz: 0.4, rz: -0.4, hx: 0.25 } : { lx: -0.3, rx: -0.3, hx: 0.1 }); hero.setFace(t >= T.twelve ? "smirk" : t >= T.nb ? "worried" : n === 1 ? "smirk" : n === 2 ? "worried" : "crying");
    const lands = [T.bfW + 0.1, T.luW + 0.1, T.diW + 0.1];
    piles.forEach((p, i) => { p.visible = i < 3 ? t >= lands[i] - 0.15 : t >= T.oldW + 0.5; const drop = i < 3 ? 1 - eOut(lin(t, lands[i] - 0.15, lands[i])) : 0; p.position.set([-3.0, 1.0, -3.0][i] ?? 0, [3.08, 3.08, 3.92][i] + drop * 3, 0.5); if (i === 3) p.position.set(-3.5, 3.7, 0.9); p.lit(true, t + i); });
    mom.at(-4.8, 0, 0.4, 0.9); mom.pose(t >= T.oldW + 0.5 ? { lx: -1.3, rx: -1.3, lz: -0.1, rz: 0.1 } : { rz: 0.3 }); mom.setFace("happy");
    dad.at(-4.8, 0, -1.9, 0.45); dad.pose({ rz: 2.4 }); dad.setFace("happy"); sis.at(2.8, 0, 1.6, -0.7); sis.clap(t, 2); sis.setFace("happy");
    if (t < T.nb) shot(t, T.bf, T.nb, V(-1.0, 6.4, 8.8), V(-1.0, 6.1, 8.0), V(-1.0, 4.4, -0.8));
    else if (t < T.twelve) shot(t, T.nb, T.twelve, V(-1.0, 6.2, 8.0), V(-1.0, 5.4, 5.4), V(-1.0, 4.6, -1.0));
    else if (t < T.old) shot(t, T.twelve, T.old, V(-0.8, 5.0, 3.2), V(-0.9, 5.0, 2.6), V(-1.0, 4.7, -1.85));
    else shot(t, T.old, T.out, V(2.0, 5.4, 9.6), V(1.8, 5.0, 8.6), V(0.2, 3.6, 1.2));
    const oldOn = t >= T.old; OLD.root.visible = oldOn; hero.root.visible = !oldOn;
    if (oldOn) { OLD.at(0.9, 0, 2.7, -0.25); OLD.root.rotation.x = 0.12; OLD.pose({ rx: -0.5, rz: 0.15, lx: 0.2, hx: 0.25, hz: Math.sin(t * 3) * 0.05 }); OLD.setFace(t >= T.oldW ? "worried" : "neutral"); OLD.root.position.y = Math.sin(t * 18) * 0.02; }
  }
  idle(hero, t); [mom, dad, sis].forEach((c, i) => idle(c, t, i));
  R.render(KI.S, cam);
}
