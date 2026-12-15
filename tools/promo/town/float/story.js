// "In this town, the happier you are, the higher you float." (Coral Corp reel)
const NAT = ["#7A4A26", "#1C1418", "#E8C25A", "#B5651D", "#3A2418", "#C9A27A"];
let FA, ST, hero, nb, pup;
const NBP = V(-6.7, 0.3, -25.5), HEP = V(-6.7, 0.3, -21.2);

function iceCream(g) { M(new THREE.ConeGeometry(0.3, 0.9, 16), std({ color: "#E0B070" }), [0, 0, 0], [Math.PI, 0, 0], g); M(new THREE.SphereGeometry(0.38, 16, 12), std({ color: "#FF9AD0", roughness: 0.4 }), [0, 0.55, 0], null, g); M(new THREE.SphereGeometry(0.3, 16, 12), std({ color: "#8B5A3C", roughness: 0.4 }), [0, 0.95, 0], null, g); }
function teddy(g) {
  const f = std({ color: "#B07A48", roughness: 0.9 }), l = std({ color: "#E8C49A", roughness: 0.9 });
  M(new THREE.SphereGeometry(1.0, 20, 14), f, [0, 0, 0], null, g); M(new THREE.SphereGeometry(0.6, 16, 12), l, [0, -0.1, 0.62], null, g).scale.z = 0.5;
  M(new THREE.SphereGeometry(0.72, 20, 14), f, [0, 1.35, 0.1], null, g); for (const s of [-1, 1]) { M(new THREE.SphereGeometry(0.26, 12, 8), f, [s * 0.55, 1.95, 0], null, g); M(new THREE.SphereGeometry(0.34, 12, 8), f, [s * 0.95, 0.2, 0.2], null, g); M(new THREE.SphereGeometry(0.08, 8, 6), basic("#111"), [s * 0.24, 1.5, 0.75], null, g, false); }
  M(new THREE.SphereGeometry(0.26, 12, 8), l, [0, 1.25, 0.72], null, g); M(new THREE.SphereGeometry(0.09, 8, 6), basic("#111"), [0, 1.33, 0.96], null, g, false);
  M(new THREE.TorusGeometry(0.42, 0.1, 8, 20), std({ color: "#D7263D" }), [0, 0.8, 0.25], [Math.PI / 2 + 0.3, 0, 0], g);
}
function plate(g) { M(new THREE.CylinderGeometry(0.75, 0.6, 0.08, 28), std({ color: "#FFFFFF", roughness: 0.2 }), [0, 0, 0], null, g); for (let i = 0; i < 5; i++) M(new THREE.CylinderGeometry(0.28, 0.28, 0.1, 16), std({ color: "#D99A4E" }), [Math.cos(i * 1.3) * 0.35, 0.1 + (i % 2) * 0.08, Math.sin(i * 1.3) * 0.35], [0.2, 0, i * 0.3], g); }

function buildFairSet() {
  const E = envFair({ award: "HAPPY DAY" }), S = E.S;
  const fl = (i, x, z, h, o = {}) => { const c = townie(40 + i, NAT[i % 6], { shirt: ["tee#3D9BFF", "tee#FFB13D", "stripe#5B4BD6", "tee#22B8A8", "tee#F25C9B", "tee#E2574C", "stripe#2E7D5B", "tee#7A4FD6", "tee#FFD23F", "tee#3FAE4A"][i % 10], ...o }).at(x, 0, z, (i * 1.7) % 6.28); c.h = h; c.home = V(x, 0, z); c.ph = i; S.add(c.root); return c; };
  const floaters = [[-11, -2, 0], [-7.5, -4, 2.2], [7.5, -4.5, 0.4], [11, -1.5, 3.6], [-12.5, 4, 1.2], [12.5, 4.5, 5.5], [-1, -3, 8.5], [3, -2, 1.6], [-4.5, -1.2, 0], [1.2, 0.8, 0.7]].map(([x, z, h], i) => fl(i, x, z, h, { scale: i % 3 === 1 ? 0.78 : 1 }));
  const icekid = fl(11, -4, 4.5, 1.3, { scale: 0.78 }); const ic = held(icekid, 3.3, 1.2); iceCream(ic); icekid.root.rotation.y = 0.3;
  const prize = fl(12, 4.6, 3.5, 4.4, { scale: 0.78 }); const tg = held(prize, 2.9, 1.9); teddy(tg); prize.root.rotation.y = -0.3;
  const a = fl(13, -8.6, 3.6, 7.2, { shirt: "tee#FF5472" }), b = fl(14, -6.7, 3.4, 7.4, { shirt: "tee#3D9BFF", hairStyle: { long: true, pony: true, bang: -1 } });
  a.root.rotation.y = 0.5; b.root.rotation.y = -0.5;
  for (const m of S.children) if (m.isMesh && m.geometry.type === "CylinderGeometry" && Math.abs(m.position.x) < 0.01 && Math.abs(m.position.z - 12) < 0.01) m.visible = false;
  const rope = M(new THREE.CylinderGeometry(0.06, 0.06, 1, 6), std({ color: "#D9C08A", roughness: 0.9 }), [0, 0, 0], null, S);
  return { ...E, floaters, icekid, prize, a, b, rope };
}
function buildStreetSet() {
  const E = envStreet(), S = E.S;
  nb = makeChar({ shirt: "suspenders", pants: "khaki", skin: "#F0B892", hair: "#DADADF", hairStyle: { bang: -1 }, extra: "glasses", cap: null }).at(NBP.x, NBP.y, NBP.z, 0); S.add(nb.root);
  hero = makeChar(CAST.hero); S.add(hero.root);
  const pl = held(hero, 3.05, 1.2); plate(pl);
  pup = makeDog(S, "#E8D2A8"); pup.dog.scale.setScalar(0.55);
  const leash = M(new THREE.CylinderGeometry(0.03, 0.03, 1, 6), std({ color: "#D7263D" }), [0, 0, 0], null, S, false);
  for (const g of S.children) if (g.isGroup && Math.abs(g.position.x + 3.7) < 0.1 && Math.abs(g.position.z + 21) < 0.1) g.position.z = -88;
  const walkers = [[3, -40, 0], [-3, -48, Math.PI], [4.2, -58, 0]].map(([x, z, r], i) => { const c = townie(60 + i, NAT[i + 1]).at(x, 0, z, r); c.ph = i; S.add(c.root); return c; });
  const sky = [[-14, 26, -40], [10, 30, -60], [-2, 38, -55], [16, 22, -35]].map(([x, y, z], i) => { const c = townie(70 + i, NAT[i]).at(x, y, z, 0); S.add(c.root); return c; });
  return { ...E, pl, leash, walkers, sky };
}

export default {
  ACC: { HAPPIER: "g", HIGHER: "c", FLOAT: "c", LITTLE: "c", LOT: "c", LOVE: "p", GRUMPY: "r", FIFTY: "r", MISSION: "g", COOKIES: "o", ONE: "c", INCH: "c", SANG: "v", SANK: "r", TWO: "r", INCHES: "r", PUPPY: "o", STRAIGHT: "g", UP: "g", NEVER: "r", FOLLOW: "c" },
  times: (B, wd, st) => ({
    ice: st(2), iceW: wd(2, 5), prize: st(3), prizeW: wd(3, 4), love: st(4), hold: wd(4, 4),
    grump: st(5), fifty: wd(5, 8), mission: st(6), missW: wd(6, 5), cook: st(7), cookW: wd(7, 3), inch: st(8, 0.12), inchW: wd(8, 1),
    sang: st(9), sangW: wd(9, 1), sank: st(10, 0.12), sankW: wd(10, 1), puppy: st(11), pupW: wd(11, 5), up: st(12, 0.12), upW: wd(12, 1),
    never: st(13, 0.12), nevW: wd(13, 1), walk: st(14), walkW: wd(14, 3), out: st(15, 0.2),
  }),
  build() { FA = buildFairSet(); ST = buildStreetSet(); },
  warm: (T) => [0.5, T.grump + 0.3, T.never + 0.3],
  badges: (T) => [[0, "IN THIS TOWN...", C.cream, C.ink], [T.ice, "A LITTLE HAPPY", C.cyan, C.ink], [T.prize, "VERY HAPPY", C.gold, C.ink], [T.love, "IN LOVE", "#FF7AC0", C.ink], [T.grump, "MR. GRUMP", "#FF5A4E", C.ink], [T.mission, "THE MISSION", C.gold, C.ink], [T.cook, "TRY #1", C.tang, C.ink], [T.sang, "TRY #2", C.tang, C.ink], [T.puppy, "TRY #3", C.tang, C.ink], [T.never, "UH...", C.cyan, C.ink], [T.walk, "NOW", C.cream, C.ink]],
  cuts: (T) => [T.ice, T.prize, T.love, T.grump, T.inch, T.sang, T.sank, T.puppy, T.never, T.walk],
  frame(t, T) { if (t < T.grump) return fair(t, T); return street(t, T); },
  overlay(t, T) {
    const bub = (c, dy, s, t0, t1, size = 36) => { if (t >= t0 && t < t1) { const [x, y] = project(c.headGrp, dy); bubble(s, x, y, pop(t, t0, 0.3), size); } };
    if (t >= T.iceW && t < T.prize) tagAt(FA.icekid.root, 0, "FLOAT: A LITTLE", T.iceW, t, C.cyan, 150, 60);
    if (t >= T.prizeW && t < T.love) { tagAt(FA.prize.root, 0, "FLOAT: A LOT", T.prizeW, t, C.gold, -150, 120); const [x, y] = project(FA.prize.headGrp, 1); burst(x, y, C.gold, T.prizeW, t, 12, 150); }
    if (t >= T.love && t < T.grump) { hearts(T.love, T.grump - 0.3, t); if (t >= T.hold) tagAt(FA.rope, 0, "HOLD ON!", T.hold, t, "#FF7AC0", 150, 80); }
    if (t >= T.grump && t < T.mission) { bub(nb, 1.6, "HMPH.", T.grump + 0.3, T.mission, 40); if (t >= T.fifty) stamp("50 YEARS ON THE GROUND", W / 2, 360, "#FF5A4E", pop(t, T.fifty, 0.3), -0.04, 38, C.cream); }
    if (t >= T.missW && t < T.cook) stamp("MISSION: MAKE HIM FLOAT", W / 2, 360, C.gold, pop(t, T.missW, 0.3), -0.05, 38);
    if (t >= T.cookW && t < T.inch) { bub(hero, 1.5, "COOKIE?", T.cookW, T.inch, 38); }
    if (t >= T.inch && t < T.sang) { ruler(t, T.inchW, "+1 INCH", C.cyan, 1); }
    if (t >= T.sang && t < T.sank) { const [x, y] = project(hero.headGrp, 1.2); notes(x, y, T.sangW, t, C.gold); bub(nb, 1.6, "STOP.", T.sangW + 0.6, T.sank, 40); }
    if (t >= T.sank && t < T.puppy) ruler(t, T.sankW, "-2 INCHES", "#FF5A4E", -1);
    if (t >= T.pupW && t < T.up) { const [x, y] = project(pup.head, 0.4); burst(x, y, C.gold, T.pupW, t, 10, 120); hearts(T.pupW, T.up, t); }
    if (t >= T.up && t < T.never) { if (t >= T.upW) stamp("WHOOSH!", W / 2, 420, C.cyan, pop(t, T.upW, 0.3), -0.08, 70); }
    if (t >= T.never && t < T.walk) { const [x, y] = project(nb.headGrp, 0.5); hudStar(x, y, 10 + 4 * Math.sin(t * 8), C.gold); if (t >= T.nevW) pill("BYE?", clamp(x + 90, 140, 580), y + 60, C.cream, C.ink, 28, pop(t, T.nevW, 0.3)); }
    if (t >= T.walk && t < T.out) { const [x, y] = project(nb.headGrp, 0.5); if (y > 200 && y < 900) tagAt(nb.headGrp, 0.5, "HAPPY GUY", T.walk + 0.3, t, C.gold, -130, 90, 24); if (t >= T.walkW) tagAt(pup.head, 0.4, "HIS PUPPY", T.walkW, t, C.tang, 150, -60); }
  },
  cues: (T) => [
    [0, "birds", 1, 0, T.end], ...[T.ice, T.prize, T.love, T.grump, T.inch, T.sang, T.sank, T.puppy, T.never, T.walk].map((c) => [c - 0.12, "whoosh", 0.3]), [T.out - 0.1, "whoosh_big", 0.35],
    [0.3, "rise", 0.6, 0, 2.6], [T.iceW, "pop", 0.35, 0, 800], [T.iceW, "rise", 0.5, 0, T.iceW + 0.6], [T.prizeW, "win", 0.4], [T.prizeW, "rise", 0.6, 0, T.prizeW + 0.9], [T.love + 0.2, "sparkle", 0.3], [T.hold, "pop", 0.3, 0, 500],
    [T.grump + 0.3, "thump", 0.4, 0, 90], [T.fifty, "boom", 0.5], [T.missW, "win", 0.35], [T.cookW, "pop", 0.3], [T.inchW, "ding", 0.4, 0, 1320], [T.inchW + 0.15, "pop", 0.25, 0, 1200],
    [T.sangW, "chime", 0.35, 0, [392, 493.9, 587.3]], [T.sangW + 0.45, "chime", 0.3, 0, [440, 523.3, 659.3]], [T.sangW + 0.6, "pop", 0.3, 0, 500], [T.sankW, "whoosh_down", 0.35], [T.sankW + 0.1, "sad", 0.45],
    [T.pupW, "bark", 0.5], [T.pupW + 0.35, "bark", 0.4], [T.pupW + 0.1, "sparkle", 0.3], [T.upW - 0.1, "rise", 1, 0, T.upW + 1.2], [T.upW, "whoosh_big", 0.5], [T.upW + 0.1, "boom", 0.4],
    [T.nevW, "wobble", 0.3], [T.walkW, "bark", 0.35], [T.walkW + 0.6, "bark", 0.3], ...[0, 1, 2].map((i) => [T.out + 0.25 + i * 0.25, "pop", 0.4, 0, 700 + 250 * i]),
  ],
};

// a little ruler beside his feet with the change in inches
function ruler(t, t0, label, col, dir) {
  const [x, y] = project(nb.legs[0], -2.0), a = pop(t, t0, 0.3); if (a <= 0) return;
  hud.save(); hud.translate(clamp(x + 110, 120, 600), y - 60); hud.scale(a, a); rr(-26, -110, 52, 220, 10); hud.fillStyle = "#FFD23F"; hud.fill(); hud.lineWidth = 5; hud.strokeStyle = C.ink; hud.stroke();
  for (let i = -100; i <= 100; i += 20) { hud.fillStyle = C.ink; hud.fillRect(-26, i, i % 40 === 0 ? 24 : 14, 4); }
  hud.restore(); pill(label, clamp(x + 110, 160, 560), y - 210, col, C.ink, 30, a);
}
function fair(t, T) {
  const { floaters, icekid, prize, a, b, rope } = FA;
  if (t < T.ice) shot(t, 0, T.ice, V(3, 3.6, 20), V(3, 12.5, 19), V(0, 3.0, -2), V(0, 7.0, -4));
  else if (t < T.prize) shot(t, T.ice, T.prize, V(-1.0, 4.8, 11.5), V(-1.6, 5.2, 10.2), V(-4, 3.6, 4.5));
  else if (t < T.love) shot(t, T.prize, T.love, V(2.0, 6.2, 13.5), V(2.4, 8.0, 12.2), V(4.6, 7.2, 3.5));
  else shot(t, T.love, T.grump, V(-2.6, 7.4, 15.5), V(-3.4, 8.8, 14.0), V(-7.6, 9.6, 3.5));
  const up = (c, h, sc = 1) => { c.root.position.set(c.home.x, h * sc + Math.sin(t * 1.6 + c.ph) * 0.18 * (h > 0.3 ? 1 : 0), c.home.z); c.legs[0].rotation.x = h > 0.3 ? Math.sin(t * 2 + c.ph) * 0.3 : 0; c.legs[1].rotation.x = -c.legs[0].rotation.x; };
  floaters.forEach((c, i) => { up(c, c.h); c.pose({ lz: -0.35 - Math.sin(t + i) * 0.1, rz: 0.35 + Math.sin(t + i) * 0.1, leg: c.legs[0].rotation.x }); c.setFace(c.h > 2 ? "happy" : c.h > 0.4 ? "smirk" : "neutral"); idle(c, t, c.ph); });
  const ik = t < T.iceW ? 0.4 : 1; up(icekid, icekid.h, ik); icekid.pose({ lx: -1.3, rx: -0.9 - Math.max(0, Math.sin(t * 4)) * 0.6, leg: Math.sin(t * 2) * 0.3 }); icekid.setFace("happy"); idle(icekid, t);
  const pk = t < T.prizeW ? 0.25 : 0.25 + 0.75 * ease(lin(t, T.prizeW, T.prizeW + 0.8)); up(prize, prize.h, pk); prize.pose({ lx: -1.25, rx: -1.25, lz: -0.3, rz: 0.3, leg: Math.sin(t * 2) * 0.3 }); prize.setFace("happy"); idle(prize, t, 1);
  up(a, a.h); up(b, b.h); a.pose({ rx: -0.4, rz: 1.0, lz: -1.7, leg: 0.2 }); b.pose({ lx: -0.4, lz: -1.0, rz: 0.8 }); a.setFace("happy"); b.setFace("happy");
  // the rope from her free hand down to a hay bale
  const hand = V(-9.9, 0, 3.4); hand.y = a.root.position.y + 4.6; const bale = V(-9.5, 1.2, 2.0); rope.position.copy(vmix(hand, bale, 0.5)); rope.scale.set(1, hand.distanceTo(bale), 1); rope.quaternion.setFromUnitVectors(V(0, 1, 0), hand.clone().sub(bale).normalize());
  FA.wheel.rotation.z = t * 0.12; FA.gondolas.forEach((g) => (g.rotation.z = -t * 0.12)); follow(FA.sun, V(0, 0, 2));
  R.render(FA.S, cam);
}
function street(t, T) {
  const { pl, leash, walkers, sky } = ST;
  let focus = V(-6, 0, -24); sky.forEach((c, i) => { c.root.position.y = [26, 30, 38, 22][i] + Math.sin(t + i) * 0.5; c.pose({ lz: -0.4, rz: 0.4 }); c.setFace("happy"); });
  const rise = t >= T.upW - 0.1 ? Math.pow(lin(t, T.upW - 0.1, T.upW + 1.6), 2) * 70 : 0;
  const sink = t >= T.sankW && t < T.puppy ? -0.5 * ease(lin(t, T.sankW, T.sankW + 0.35)) : 0, inch = t >= T.inchW && t < T.sankW ? 0.12 * ease(lin(t, T.inchW, T.inchW + 0.25)) : 0;
  nb.root.position.set(NBP.x, NBP.y + rise + sink + inch, NBP.z);
  if (t >= T.walk) { nb.root.position.set(-8, 15 + Math.sin(t) * 0.6, -46); }
  if (t >= T.out) shot(t, T.out, T.end, V(0, 9, -12), V(0, 8.5, -15), V(0, 4, -40));
  else if (t < T.mission) shot(t, T.grump, T.mission, V(0.6, 5.0, -21.4), V(-0.6, 4.7, -22.4), V(-6.7, 3.6, -25.4));
  else if (t < T.inch) shot(t, T.mission, T.inch, V(2.6, 5.6, -18.6), V(1.8, 5.3, -19.6), V(-6.7, 3.2, -23.4));
  else if (t < T.sang) shot(t, T.inch, T.sang, V(-2.2, 2.1, -20.8), V(-2.5, 2.0, -21.2), V(-6.7, 1.3, -25.4));
  else if (t < T.sank) shot(t, T.sang, T.sank, V(2.4, 5.6, -18.8), V(1.6, 5.3, -19.8), V(-6.7, 3.2, -23.4));
  else if (t < T.puppy) shot(t, T.sank, T.puppy, V(-2.2, 2.1, -20.8), V(-2.5, 2.0, -21.2), V(-6.7, 1.1, -25.4));
  else if (t < T.up) shot(t, T.puppy, T.up, V(2.0, 5.4, -19.4), V(1.2, 5.1, -20.4), V(-6.7, 3.2, -23.6));
  else if (t < T.never) { setCam(V(1.6, 4.2, -18.4), V(-6.7, Math.max(3.6, nb.root.position.y + 3.5), -25.5)); }
  else if (t < T.walk) shot(t, T.never, T.walk, V(-3.4, 1.2, -18.0), V(-3.6, 1.1, -18.4), V(-6.7, 60, -27.0));
  else { const z = mix(-34, -27, lin(t, T.walk, T.out)); shot(t, T.walk, T.out, V(-1.8, 4.2, z + 11.5), V(-2.0, 4.1, z + 11.0), V(-6.4, 4.6, z - 4)); focus = V(-6.5, 0, z); }
  follow(ST.sun, focus);
  // the grump
  const happy = t >= T.pupW;
  nb.pose(happy ? { lx: -1.25, rx: -1.25, lz: -0.2, rz: 0.2, leg: rise > 0 ? 0.3 : 0 } : { lx: -1.35, rx: -1.35, lz: 0.55, rz: -0.55 }); nb.setFace(happy ? "happy" : t >= T.sangW + 0.5 ? "worried" : t >= T.inchW && t < T.sang ? "smirk" : "locked_in"); idle(nb, t, 1);
  if (t >= T.walk) nb.pose({ lz: -2.4, rz: 2.4 + Math.sin(t * 8) * 0.4 });
  // the hero: cookies, a song, a puppy
  hero.root.visible = t >= T.mission; pl.visible = t >= T.cook && t < T.sang;
  if (t < T.walk) { hero.at(HEP.x, HEP.y, HEP.z, Math.PI); const giving = t >= T.cook && t < T.sang; hero.pose(giving ? { lx: -1.3, rx: -1.3, lz: -0.1, rz: 0.1 } : t >= T.sang && t < T.puppy ? { lz: -2.5 - Math.sin(t * 6) * 0.2, rz: 2.5 + Math.sin(t * 6) * 0.2, hz: Math.sin(t * 5) * 0.15 } : { lx: 0.1, rx: 0.1 }); hero.setFace(t >= T.sank && t < T.puppy ? "worried" : t >= T.never ? "shocked" : t >= T.sang ? "happy" : "locked_in"); }
  else { const z = mix(-34, -27, lin(t, T.walk, T.out)); hero.at(-6.7, 0.3, z, 0); hero.walk(t, 8, 0, 0.45); hero.pose({ rx: -0.9, leg: Math.sin(t * 8) * 0.45 }); hero.setFace("smirk"); }
  idle(hero, t);
  // the puppy: in the hero's arms, then the grump's, then left on the ground, then walked
  const P = pup.dog; leash.visible = t >= T.walk;
  if (t < T.puppy) P.visible = false;
  else if (t < T.pupW) { P.visible = true; hero.pose({ lx: -1.3, rx: -1.3, lz: -0.1, rz: 0.1 }); P.position.set(HEP.x, 2.4, HEP.z - 0.9); P.rotation.set(0, Math.PI, 0); }
  else if (t < T.upW - 0.1) { P.visible = true; P.position.set(NBP.x, nb.root.position.y + 2.2, NBP.z + 0.95); P.rotation.set(0, Math.PI / 2, 0); }
  else if (t < T.walk) { P.visible = true; P.position.set(NBP.x + 0.6, NBP.y + Math.max(0, 2.2 - (t - T.upW) * 6), NBP.z + 0.9); P.rotation.set(-0.3, 0.6, 0); pup.head.rotation.x = -0.6; }
  else { P.visible = true; const z = mix(-34, -27, lin(t, T.walk, T.out)) + 3.2; P.position.set(-6.0, 0.3, z); P.rotation.set(0, 0, 0); pup.head.rotation.x = 0; pup.step(t);
    const hand = V(-6.7 + 0.82 * 1.5, 0.3 + 3.2 * 0.82, z - 3.2 + 1.2), col = V(-6.0, 0.3 + 1.75 * 0.55, z + 0.4); leash.position.copy(vmix(hand, col, 0.5)); leash.scale.set(1, hand.distanceTo(col), 1); leash.quaternion.setFromUnitVectors(V(0, 1, 0), col.clone().sub(hand).normalize()); }
  walkers.forEach((c, i) => { c.walk(t, 8, c.ph, 0.4); c.root.position.z += 0; idle(c, t, i); });
  R.render(ST.S, cam);
}
