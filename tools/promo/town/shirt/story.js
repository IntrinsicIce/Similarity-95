// "In this town, you can only eat food that matches the colour of your shirt." (Coral Corp reel)
const NAT = ["#7A4A26", "#1C1418", "#E8C25A", "#B5651D", "#3A2418", "#C9A27A"];
const WHITE = "tee#F4F4F4", BROWN = "#6A3512";
let ST, KI, FA, HI, hero;
const hy = (z) => Math.max(0, -2 + 0.35 * Math.sqrt(Math.max(0, 900 - (z + 30) ** 2)));

function tomato(g) { M(new THREE.SphereGeometry(0.5, 20, 14), std({ color: "#E8322A", roughness: 0.25 }), [0, 0, 0], null, g); M(new THREE.ConeGeometry(0.22, 0.2, 5), std({ color: "#2E8B3A" }), [0, 0.5, 0], [Math.PI, 0, 0], g); }
function salad(g) { M(new THREE.CylinderGeometry(0.85, 0.5, 0.5, 24, 1, true), std({ color: "#F4F4F4", side: THREE.DoubleSide, roughness: 0.3 }), [0, 0, 0], null, g); for (let i = 0; i < 9; i++) M(new THREE.IcosahedronGeometry(0.28, 0), std({ color: i % 3 ? "#4FB548" : "#8ED16A", flatShading: true }), [Math.cos(i * 2.4) * 0.45, 0.22 + (i % 2) * 0.1, Math.sin(i * 2.4) * 0.45], [i, i, 0], g); }
function stack(g) {
  const L = [["#D9A05B", 0.28, 0.7], ["#4FB548", 0.08, 0.74], ["#7A3A1E", 0.22, 0.68], ["#FFD23F", 0.06, 0.72], ["#D9A05B", 0.3, 0.66]]; let y = 0;
  for (const [c, h, r] of L) { M(new THREE.CylinderGeometry(r, r, h, 22), std({ color: c, roughness: 0.6 }), [-0.5, y + h / 2, 0], null, g); y += h; }
  M(new THREE.ConeGeometry(0.32, 0.9, 16), std({ color: "#E0B070" }), [0.75, 0.2, 0], [Math.PI, 0, 0], g); M(new THREE.SphereGeometry(0.4, 16, 12), std({ color: "#FF8AC8", roughness: 0.4 }), [0.75, 0.8, 0], null, g);
  M(new THREE.TorusGeometry(0.3, 0.14, 10, 20), std({ color: "#FF5FAE", roughness: 0.4 }), [0.1, 1.45, 0], [0.3, 0, 0], g);
}
function riceBowl(g) { M(new THREE.CylinderGeometry(0.75, 0.45, 0.55, 24), std({ color: "#F4F4F4", roughness: 0.2 }), [0, 0, 0], null, g); M(new THREE.SphereGeometry(0.66, 20, 12), std({ color: "#FFFFFF", roughness: 0.9 }), [0, 0.22, 0], null, g).scale.y = 0.45; M(new THREE.TorusGeometry(0.72, 0.04, 8, 32), std({ color: "#3D7BC8" }), [0, 0.2, 0], [Math.PI / 2, 0, 0], g); }
function choco(g, s = 1) { M(rb(3.2 * s, 1.3 * s, 0.32 * s, 0.06), std({ color: "#5A2E14", roughness: 0.35 }), [0, 0, 0], null, g); M(rb(1.7 * s, 1.34 * s, 0.36 * s, 0.05), std({ color: "#D7263D", roughness: 0.4 }), [0.78 * s, 0, 0], null, g); M(new THREE.PlaneGeometry(1.4 * s, 0.6 * s), basic("#FFFFFF", { map: signTex(["CHOCO"], "#D7263D", "#FFD866", 256, 110, 70) }), [0.78 * s, 0, 0.19 * s], null, g, false); for (let i = 0; i < 3; i++) M(rb(0.38 * s, 1.1 * s, 0.06, 0.03), std({ color: "#4A2410" }), [(-1.3 + i * 0.45) * s, 0, 0.17 * s], null, g); }

function buildStreetSet() {
  const E = envStreet(), S = E.S;
  const red = townie(1, NAT[1], { shirt: "tee#E2322A" }).at(-2.6, 0.3, -40.5, 0.5); const rt = held(red); tomato(rt);
  const grn = townie(2, NAT[2], { shirt: "tee#3FAE4A", hairStyle: { bang: -1, long: true, pony: true } }).at(2.6, 0.3, -40.5, -0.5); const sg = held(grn); salad(sg);
  const kid = makeChar({ shirt: "tee#FFFFFF", pants: "jeans", skin: SKINS[2], hair: "#1C1418", hairStyle: { spiky: true }, scale: 0.82 }); reshirt(kid, rainbowTex()); const ks = held(kid, 3.15, 1.35); stack(ks);
  const tees = ["tee#3D9BFF", "tee#FFB13D", "tee#7A4FD6", "tee#22B8A8", "tee#F25C9B", "tee#E2322A", "tee#3FAE4A", "tee#FFD23F", "tee#3D9BFF", "tee#7A4FD6", "tee#F25C9B", "tee#FFB13D"];
  const spots = [[-5.4, -44], [5.2, -44.5], [-4.2, -48.5], [4.4, -49], [-6.6, -52], [6.6, -52.5], [-2.8, -55], [3, -55.5], [-7.8, -47], [7.8, -47.6], [-4.8, -58], [5, -58.5]];
  const crowd = spots.map(([x, z], i) => { const c = townie(20 + i, NAT[i % 6], { shirt: tees[i], scale: i % 4 === 3 ? 0.78 : 1 }).at(x, 0.02, z); face(c, 0, -46); c.ph = i; S.add(c.root); return c; });
  for (const c of [red, grn, kid]) S.add(c.root);
  return { ...E, red, rt, grn, sg, kid, crowd };
}
function buildKitchenSet() {
  const E = envKitchen(), S = E.S;
  const mom = makeChar({ ...CAST.mom, hair: "#5A3A22" }).at(-1.4, 0, -1.4, 0.12); S.add(mom.root);
  const shirtUp = new THREE.Group(); mom.root.add(shirtUp);
  const wt = ctex(128, 128, (g, w, h) => { g.fillStyle = "#FAFAFA"; g.fillRect(0, 0, w, h); speck(g, w, h, 0.04, 2, 300); });
  M(rb(2.0, 2.1, 0.1, 0.05), std({ map: wt, roughness: 0.9 }), [0, 0, 0], null, shirtUp); for (const s of [-1, 1]) M(rb(0.8, 0.7, 0.1, 0.05), std({ map: wt }), [s * 1.2, 0.68, 0], [0, 0, s * 0.5], shirtUp);
  const bowl = new THREE.Group(); bowl.position.set(-1.0, 3.38, 0.75); S.add(bowl); riceBowl(bowl);
  const spoon = M(rb(0.12, 0.9, 0.06, 0.03), std({ color: "#C0C6D0", metalness: 0.9, roughness: 0.25 }), [0, 0, 0], null, S);
  return { S, mom, shirtUp, bowl, spoon };
}
function buildFairSet() {
  const E = envFair({ names: [, "CHOCOLATE"], cols: [, "#6B3A1E"], prod1: "#5A3418", award: "PIE CONTEST" }), S = E.S;
  const vendor = makeChar({ shirt: "apron", pants: "#3E4A5C", skin: "#E9A97A", hair: "#3A2418", cap: "#6B3A1E", extra: "stache" }).at(14.39, 0, -4.95, -0.75); S.add(vendor.root);
  // a big glowing sign on top of the chocolate stand
  const sg = new THREE.Group(); sg.position.set(13.5, 6.2, -4); sg.rotation.y = -0.75; S.add(sg);
  M(rb(5.4, 1.5, 0.3, 0.1), std({ color: "#4A2410" }), [0, 0.3, 0], null, sg); M(new THREE.PlaneGeometry(5.0, 1.2), basic("#FFFFFF", { map: signTex(["CHOCOLATE!"], "#6B3A1E", "#FFD866", 640, 150, 100) }), [0, 0.3, 0.17], null, sg, false);
  const bar = new THREE.Group(); S.add(bar); choco(bar, 1);
  const tees = ["tee#E2322A", "tee#3FAE4A", "tee#3D9BFF", "tee#FFD23F", "tee#F25C9B", "tee#7A4FD6", "tee#FFB13D", "tee#22B8A8", "tee#E2322A", "tee#3FAE4A"];
  const spots = [[-6, 3], [-3, 6], [-8.5, 8], [-1.5, 10], [-4.2, 9.2], [-7.2, 11.5], [-10.5, 1], [-5, 12.5], [-1.5, 0.5], [-11.5, 5.5]];
  const crowd = spots.map(([x, z], i) => { const c = townie(60 + i, NAT[(i + 2) % 6], { shirt: tees[i], scale: i % 3 === 2 ? 0.78 : 1 }).at(x, 0.02, z, i * 1.3); const f = held(c); M(new THREE.SphereGeometry(0.42, 14, 10), std({ color: new THREE.Color(tees[i].slice(4)).multiplyScalar(0.9), roughness: 0.4 }), [0, 0, 0], null, f); c.ph = i; S.add(c.root); return c; });
  for (const b of E.balloons) b.position.x -= 29;
  const eaters = [[8.6, -6.6], [9.8, -8.8]].map(([x, z], i) => { const c = townie(80 + i, NAT[i], { shirt: "tee#6B3A1E" }).at(x, 0.02, z); face(c, 0, 8); const f = held(c, 3.3, 1.0); choco(f, 0.35); f.rotation.z = 0.4; S.add(c.root); return c; });
  return { ...E, vendor, bar, crowd, eaters };
}
function buildHill() {
  const E = envOutdoor(9, 0.006), S = E.S, bag = Bag();
  M(new THREE.SphereGeometry(30, 64, 32), std({ color: "#68B34E", roughness: 1 }), [0, -2, -30], null, S).scale.y = 0.35;
  for (let i = 0; i < 160; i++) { const a = i * 2.4, r = 3 + (i * 37 % 26), x = Math.cos(a) * r, z = -30 + Math.sin(a) * r; if (hy(z) <= 0 || Math.abs(x) < 2.5) continue; const y = -2 + 0.35 * Math.sqrt(Math.max(0, 900 - x * x - (z + 30) ** 2)); if (y < 0.1) continue; bag.add("fl", hg("flG", () => new THREE.SphereGeometry(0.16, 6, 4)), hg("flM", () => std({ roughness: 0.6 })), [x, y + 0.1, z], null, 1, RAINBOW[i % 8]); }
  const mud = std({ color: "#5A3418", roughness: 0.18, metalness: 0.05 });
  M(new THREE.CircleGeometry(4.2, 40), mud, [0, 0.05, 3.2], [-Math.PI / 2, 0, 0], S, false).receiveShadow = true;
  for (const [x, z, r] of [[-3.8, 5.6, 1.3], [3.9, 1.4, 1.1], [2.6, 6.8, 0.9]]) M(new THREE.CircleGeometry(r, 24), mud, [x, 0.04, z], [-Math.PI / 2, 0, 0], S, false);
  const post = new THREE.Group(); post.position.set(-5.2, 0, 1.2); post.rotation.y = 0.5; S.add(post);
  M(rb(0.3, 3.4, 0.3, 0.05), std({ map: OAK }), [0, 1.7, 0], null, post); M(rb(3.4, 1.2, 0.2, 0.05), std({ map: OAK }), [0, 3.2, 0], null, post);
  M(new THREE.PlaneGeometry(3.1, 0.95), basic("#FFFFFF", { map: signTex(["MUD HILL"], "#FFD23F", "#1E2433", 512, 150, 92) }), [0, 3.2, 0.11], null, post, false);
  for (let i = 0; i < 10; i++) addTree(bag, (i % 2 ? 1 : -1) * (16 + (i % 3) * 5), 8 - i * 6, 1.3, i + 7, i % 4 === 1);
  for (let i = 0; i < 6; i++) addTree(bag, -24 + i * 10, -62, 1.6, i + 30, i % 2 === 0);
  bag.done(S);
  const pivot = new THREE.Group(); S.add(pivot); const h = makeChar({ ...CAST.hero, shirt: WHITE }); pivot.add(h.root); h.root.position.y = -1.9;
  const watchers = [[-7.5, 6.5], [-6.0, 9.5], [-9.5, 2.5]].map(([x, z], i) => { const c = townie(90 + i, NAT[i + 2], { shirt: ["tee#3D9BFF", "tee#FFB13D", "tee#F25C9B"][i] }).at(x, 0.02, z); face(c, 0, 3); S.add(c.root); return c; });
  return { ...E, pivot, h, watchers };
}

export default {
  ACC: { RED: "r", TOMATOES: "r", GREEN: "n", SALAD: "n", RAINBOW: "g", WHATEVER: "g", WHITE: "c", RICE: "g", CHOCOLATE: "b", BROWN: "b", FAST: "r", MUDDIEST: "b", BIGGEST: "g", RAINING: "c", FOLLOW: "c" },
  times: (B, wd, st) => ({
    red: st(2), tom: wd(2, 2), green: st(3), sal: wd(3, 2), rb: st(4), rbEat: wd(4, 4),
    kit: st(5), white: wd(5, 6), rice: st(6), riceW: wd(6, 4), day: wd(6, 7),
    fair: st(7), choc: wd(7, 6), need: st(8), brownW: wd(8, 3), fast: wd(8, 5),
    hill: st(9), roll: wd(9, 2), mud: wd(9, 5), b10: st(10, 0.12), bs: wd(10, 0), bp: wd(10, 2), bf: wd(10, 4),
    man: st(11), shrug: wd(11, 3), hand: wd(11, 5), big: wd(11, 8), mouth: st(12, 0.12), open: wd(12, 1),
    rainS: st(13, 0.1), rain: wd(13, 4), white2: st(14, 0.1), ws: wd(14, 0), riceEnd: st(15, 0.15), riceE: wd(15, 0), out: st(16, 0.2),
  }),
  build() {
    ST = buildStreetSet(); KI = buildKitchenSet(); FA = buildFairSet(); HI = buildHill();
    hero = makeChar({ ...CAST.hero, shirt: WHITE }); // the hero in the kitchen and at the fair (moved between scenes)
  },
  warm: (T) => [0.5, T.kit + 0.4, T.fair + 0.4, T.hill + 0.4],
  badges: (T) => [[0, "IN THIS TOWN...", C.cream, C.ink], [T.red, "RED SHIRT", "#FF5A4E", C.ink], [T.green, "GREEN SHIRT", "#6DEE7E", C.ink], [T.rb, "RAINBOW SHIRT", C.gold, C.ink], [T.kit, "MY SHIRTS", C.cream, C.ink], [T.rice, "EVERY. SINGLE. DAY.", C.cream, C.ink], [T.fair, "THE TOWN FAIR", C.tang, C.ink], [T.need, "THE PLAN", C.cyan, C.ink], [T.hill, "STEP 1: MUD", "#C8874E", C.ink], [T.man, "IT WORKED?!", C.gold, C.ink], [T.rainS, "UH OH", C.cyan, C.ink], [T.riceEnd, "BACK TO...", C.cream, C.ink]],
  cuts: (T) => [T.red, T.green, T.rb, T.kit, T.rice, T.fair, T.need, T.hill, T.b10, T.man, T.mouth, T.white2, T.riceEnd],
  frame(t, T) {
    const brownK = t >= T.b10 - 0.35 && t < T.out ? 0.85 * (1 - ease(lin(t, T.rain + 0.15, T.ws))) : 0;
    if (t < T.kit || t >= T.out) return street(t, T);
    if (t < T.fair || (t >= T.riceEnd && t < T.out)) return kitchen(t, T);
    if (t >= T.hill && t < T.man) return hill(t, T, brownK);
    return fair(t, T, brownK);
  },
  overlay(t, T) {
    if (t >= T.red && t < T.green) { tagAt(ST.red.torso, 0.4, "RED SHIRT", T.red + 0.15, t, "#FF5A4E", 170, -160); if (t >= T.tom) stamp("= TOMATOES", W / 2, 380, "#FF5A4E", pop(t, T.tom, 0.3), -0.06, 54); }
    if (t >= T.green && t < T.rb) { tagAt(ST.grn.torso, 0.4, "GREEN SHIRT", T.green + 0.15, t, "#6DEE7E", -170, -160); if (t >= T.sal) stamp("= SALAD", W / 2, 380, "#6DEE7E", pop(t, T.sal, 0.3), 0.05, 54); }
    if (t >= T.rb && t < T.kit) { const [x, y] = project(ST.kid.headGrp, 0.2); burst(x, y + 120, C.gold, T.rb + 0.1, t, 14, 190); if (t >= T.rbEat) stamp("= EAT ANYTHING", W / 2, 360, C.gold, pop(t, T.rbEat, 0.3), -0.05, 50); }
    if (t >= T.kit && t < T.rice) { if (t >= T.white - 0.05) tagAt(KI.shirtUp, 0.4, "WHITE. AGAIN.", T.white - 0.05, t, C.cream, 170, -120, 28); const [x, y] = project(hero.headGrp, 1.6); if (t >= T.white + 0.3) bubble("MOM...", x, y, pop(t, T.white + 0.3, 0.3), 36); }
    if (t >= T.rice && t < T.fair) { tagAt(KI.bowl, 0.4, "PLAIN RICE", T.riceW, t, C.cream, -170, -130, 28); if (t >= T.day) stamp("DAY 4,380", W / 2, 360, C.gold, pop(t, T.day, 0.3), -0.06, 62); }
    if (t >= T.fair && t < T.need && t >= T.choc) { const [x, y] = project(FA.bar.parent, 0); pill("CHOCOLATE!", 520, 330, "#C8874E", C.ink, 34, pop(t, T.choc, 0.3)); burst(540, 430, C.gold, T.choc, t, 12, 160); }
    if (t >= T.need && t < T.hill) { if (t >= T.brownW) stamp("NEED: BROWN SHIRT", W / 2, 330, "#C8874E", pop(t, T.brownW, 0.3), -0.05, 44); if (t >= T.fast) stamp("FAST.", W / 2, 470, C.red, pop(t, T.fast, 0.25), 0.08, 66, C.cream); }
    if (t >= T.hill && t < T.b10) { if (t >= T.mud) tagAt(HI.S.children.find((m) => m.geometry && m.geometry.type === "CircleGeometry"), 0.3, "MUDDIEST HILL IN TOWN", T.mud, t, "#C8874E", -60, -260, 26); const land = T.b10 - 0.33; if (t >= land) { const [x, y] = project(HI.pivot, 0); burst(x, y, "#6B3A1E", land, t, 16, 200); } }
    if (t >= T.b10 && t < T.man) { const h = HI.h; tagAt(h.torso, 0.3, "SHIRT: BROWN", T.bs, t, "#C8874E", 190, -60); tagAt(h.legs[0], -1.2, "PANTS: BROWN", T.bp, t, "#C8874E", -190, 40); tagAt(h.headGrp, 0.7, "FACE: BROWN", T.bf, t, "#C8874E", -180, -120); }
    if (t >= T.man && t < T.mouth) { if (t >= T.shrug && t < T.hand) { const [x, y] = project(FA.vendor.headGrp, 1.7); bubble("...ok.", x, y, pop(t, T.shrug, 0.3), 36); } if (t >= T.big) stamp("XXL", W / 2, 360, C.gold, pop(t, T.big, 0.3), -0.08, 80); }
    if (t >= T.mouth && t < T.rainS && t >= T.open) stamp("FINALLY.", W / 2, 360, C.gold, pop(t, T.open, 0.3), 0.05, 56);
    if (t >= T.rain && t < T.riceEnd) rainHUD(t, lin(t, T.rain - 0.1, T.rain + 0.3));
    if (t >= T.rainS && t < T.white2 && t >= T.rain + 0.3) { const [x, y] = project(hero.headGrp, 1.5); bubble("NO NO NO", x, y, pop(t, T.rain + 0.3, 0.3), 38); }
    if (t >= T.white2 && t < T.riceEnd) { if (t >= T.ws) stamp("WHITE SHIRT", W / 2, 820, C.cream, pop(t, T.ws, 0.3), -0.06, 58); const [x, y] = project(FA.vendor.headGrp, 1.7); if (t >= T.ws + 0.25) bubble("RULES ARE RULES", x, y, pop(t, T.ws + 0.25, 0.3), 30); }
    if (t >= T.riceEnd && t < T.out) { rainHUD(t, 0.25); if (t >= T.riceE) stamp("RICE.", W / 2, 360, C.cream, pop(t, T.riceE, 0.3), -0.06, 80); }
  },
  cues: (T) => [
    [0, "birds", 1, 0, T.kit], [T.fair, "birds", 1, 0, T.rain], [T.out, "birds", 1, 0, T.end],
    ...[T.red, T.green, T.rb, T.kit, T.rice, T.fair, T.need, T.hill, T.b10, T.man, T.mouth, T.white2, T.riceEnd].map((c) => [c - 0.12, "whoosh", 0.3]), [T.out - 0.1, "whoosh_big", 0.35],
    [T.tom, "crunch", 0.5, -0.2], [T.tom, "thump", 0.4], [T.sal, "crunch", 0.4, 0.2], [T.sal, "thump", 0.4], [T.rb + 0.1, "sparkle", 0.35], [T.rbEat, "win", 0.35],
    [T.white, "pop", 0.35, 0, 600], [T.white + 0.3, "pop", 0.3, 0, 800], [T.riceW, "pop", 0.3], [T.day, "boom", 0.5], [T.day, "minor", 0.3],
    [T.choc, "win", 0.4], [T.choc, "sparkle", 0.3, 0, 900], [T.brownW, "thump", 0.45], [T.fast, "boom", 0.6], [T.fast, "zap", 0.2],
    [T.roll, "whoosh_big", 0.4], [T.roll + 0.35, "whoosh", 0.35], [T.roll + 0.7, "whoosh", 0.35], [T.mud, "pop", 0.25], [T.b10 - 0.33, "splash", 0.6], [T.b10 - 0.3, "boom", 0.5],
    [T.bs, "pop", 0.35, 0, 500], [T.bp, "pop", 0.35, 0, 600], [T.bf, "pop", 0.35, 0, 700], [T.bf + 0.1, "boing", 0.25],
    [T.shrug, "pop", 0.3, 0, 500], [T.hand, "whoosh", 0.3], [T.big, "win", 0.45], [T.big, "boom", 0.5], [T.open, "drumroll", 1, 0, T.rain],
    [T.rain, "crash", 0.25], [T.rain, "rain", 0.8, 0, T.riceE + 1.2], [T.rain + 0.3, "gasp", 0.35], [T.ws, "thump", 0.5], [T.ws + 0.25, "pop", 0.3],
    [T.riceE, "sad", 0.6], [T.riceE, "thump", 0.4], ...[0, 1, 2].map((i) => [T.out + 0.25 + i * 0.25, "pop", 0.4, 0, 700 + 250 * i]),
  ],
};

function street(t, T) {
  const { red, rt, grn, sg, kid, crowd } = ST;
  let focus = V(0, 0, -46);
  if (t >= T.out) shot(t, T.out, T.end, V(0, 9, -24), V(0, 8, -27), V(0, 4, -48));
  else if (t < T.red) shot(t, 0, T.red, V(0, 24, 22), V(0, 6.4, -29), V(0, 1, -46), V(0, 3.5, -46));
  else if (t < T.green) { shot(t, T.red, T.green, V(2.2, 6.2, -29.2), V(1.6, 5.9, -30.6), V(-2.6, 4.0, -40.5)); focus = V(-2.6, 0, -40.5); }
  else if (t < T.rb) { shot(t, T.green, T.rb, V(-2.2, 6.2, -29.2), V(-1.6, 5.9, -30.6), V(2.6, 4.0, -40.5)); focus = V(2.6, 0, -40.5); }
  else shot(t, T.rb, T.kit, V(0, 5.4, -36.5), V(0, 5.0, -37.8), V(0, 3.4, -47));
  const rbS = t >= T.rb && t < T.kit; red.root.position.x = rbS ? -4.4 : -2.6; grn.root.position.x = rbS ? 4.4 : 2.6;
  follow(ST.sun, focus);
  // red shirt: bites the tomato
  const bite = t >= T.tom ? Math.sin(clamp((t - T.tom) / 0.5) * Math.PI) : 0;
  red.pose({ lx: -1.3, rx: -1.3 - bite * 0.5, lz: -0.12, rz: 0.12, hx: -0.1 }); rt.position.set(0, 3.05 + bite * 1.2, 1.25 - bite * 0.5); red.setFace(t >= T.tom ? "happy" : "neutral"); idle(red, t);
  grn.pose({ lx: -1.3, rx: -1.3, lz: -0.12, rz: 0.12, hx: 0.25 }); grn.setFace(t >= T.sal ? "worried" : "neutral"); idle(grn, t, 1);
  // the rainbow kid struts up the street
  const z = mix(-53, -45.5, lin(t, T.rb - 0.2, T.kit)); kid.at(0, 0, z, 0); kid.walk(t, 9, 0, 0.45); kid.pose({ lx: -1.3, rx: -1.3, lz: -0.1, rz: 0.1, leg: Math.sin(t * 9) * 0.45 }); kid.setFace("happy");
  crowd.forEach((c, i) => { c.setFace(t >= T.rb ? (i % 2 ? "shocked" : "worried") : i % 3 ? "neutral" : "happy"); c.pose({ hy: Math.sin(t + c.ph) * 0.2 }); idle(c, t, c.ph); if (t >= T.rb) face(c, 0, z); });
  R.render(ST.S, cam);
}
function kitchen(t, T) {
  const { mom, shirtUp, bowl, spoon } = KI, end = t >= T.riceEnd; KI.S.add(hero.root);
  if (t < T.rice) {
    shot(t, T.kit, T.rice, V(1.6, 5.8, 12.2), V(1.1, 5.0, 9.6), V(0.5, 3.7, 0.2));
    mom.at(-1.4, 0, -1.4, 0.12); const up = ease(lin(t, T.white - 0.4, T.white)); mom.pose({ lx: mix(0, -2.9, up), rx: mix(0, -2.9, up), hx: -0.1 }); mom.setFace("happy");
    shirtUp.position.set(0, mix(2.2, 6.9, up), mix(0.6, 0.4, up)); shirtUp.visible = true; hero.at(2.7, 0, 2.2, -0.55); hero.pose({ lx: 0.1, rx: 0.1, hx: 0.1 }); hero.setFace(t > T.white ? "worried" : "neutral");
    bowl.visible = false; spoon.visible = false;
  } else {
    shot(t, end ? T.riceEnd : T.rice, end ? T.out : T.fair, V(-0.4, 6.4, 8.4), V(-0.7, 6.0, 7.0), V(-1.0, 4.6, -0.5));
    mom.at(-6.2, 0, -1.6, 0.4); mom.pose({}); mom.setFace("neutral"); shirtUp.visible = false; bowl.visible = true; spoon.visible = true;
    hero.at(-1.0, 0.9, -0.9, 0); const k = (t * 2.2) % 1, sp = Math.sin(k * Math.PI);
    hero.pose({ rx: -0.7 - sp * 0.9, rz: 0.25, lx: -0.6, hx: 0.15 }); spoon.position.set(-0.75, 3.6 + sp * 1.3, 0.75 - sp * 0.9); spoon.rotation.set(-0.4, 0, 0.3);
    hero.setFace(end ? "crying" : "neutral");
  }
  hero.setHair(HC.brown); idle(hero, t); idle(mom, t, 1); tint(hero, BROWN, 0);
  R.render(KI.S, cam);
}
// customer spot in front of the chocolate stand, the vendor behind it
const SPOT = V(11.73, 0, -2.1), DV = V(0.682, 0, -0.732);
function fair(t, T, brownK) {
  const { vendor, bar, crowd, eaters } = FA; FA.S.add(hero.root);
  const S1 = t < T.hill;
  if (S1) {
    if (t < T.need) { shot(t, T.fair, T.need, V(0.5, 8.2, 15.5), V(2.6, 6.8, 11.8), V(12.5, 4.6, -4)); hero.at(5.4, 0, 5.8); face(hero, 13.5, -4); hero.pose({}); hero.setFace("shocked"); }
    else { hero.at(5.0, 0, 5.0); face(hero, 13.5, -4); const d = V(13.5 - 5, 0, -9).normalize(); shot(t, T.need, T.hill, V(5 + d.x * 4.2 - 1.2, 4.3, 5 + d.z * 4.2 - 1.2), V(5 + d.x * 3.6 - 1.0, 4.2, 5 + d.z * 3.6 - 1.0), V(5, 3.7, 5)); hero.setFace("locked_in"); hero.pose({ lx: 0.2, rx: 0.2 }); }
    vendor.root.visible = true; bar.visible = false; vendor.pose({}); vendor.setFace("happy");
  } else {
    hero.at(SPOT.x, 0, SPOT.z); face(hero, 14.39, -4.95);
    const side = V(0.732, 0, 0.682);
    if (t < T.mouth) shot(t, T.man, T.mouth, V(11.4, 4.7, 5.0), V(11.2, 4.5, 3.6), V(13.2, 3.9, -3.8));
    else if (t < T.white2) { const c0 = SPOT.clone().add(DV.clone().multiplyScalar(-6.2)), c1 = SPOT.clone().add(DV.clone().multiplyScalar(-4.6)); shot(t, T.mouth, T.white2, c0.setY(5.0), c1.setY(4.6), V(SPOT.x, 3.3, SPOT.z)); }
    else shot(t, T.white2, T.riceEnd, V(10.8, 4.9, 5.6), V(11.0, 4.6, 4.2), V(13.2, 3.9, -3.8));
    // the vendor: shrug, hand over, snatch back
    const shrug = t >= T.shrug && t < T.hand ? Math.sin(lin(t, T.shrug, T.hand) * Math.PI) : 0;
    const give = ease(lin(t, T.hand - 0.05, T.hand + 0.6)), take = ease(lin(t, T.ws - 0.1, T.ws + 0.35));
    vendor.pose({ lx: -0.3 * shrug - 1.3 * take, rx: mix(-0.3 * shrug, -1.4, give * (1 - give) * 4) - 1.3 * take, lz: -0.8 * shrug, rz: 0.8 * shrug, hz: 0.25 * shrug });
    vendor.setFace(t >= T.ws ? "smirk" : t >= T.rain ? "shocked" : "neutral");
    const vh = V(13.43, 3.1, -3.93), hh = V(12.62, 3.3, -3.05), mouthP = V(12.12, 3.95, -2.55);
    bar.visible = t >= T.hand - 0.05; bar.position.copy(t < T.ws ? vmix(vh, hh, give) : vmix(hh, vh, take)); const turned = t >= T.mouth && t < T.white2; if (turned) bar.position.set(11.12, 2.85, -1.44); bar.scale.setScalar(turned ? 0.72 : 1); if (t >= T.open && t < T.ws) bar.position.lerp(turned ? V(11.2, 3.1, -1.62) : mouthP, ease(lin(t, T.open, T.open + 0.4)) * (1 - ease(lin(t, T.rain, T.rain + 0.3))));
    bar.rotation.set(0, Math.atan2(DV.x, DV.z) + Math.PI, t >= T.open && t < T.ws ? (turned ? 0.22 : 0.9) : 0);
    const holding = t >= T.hand + 0.3 && t < T.ws;
    hero.pose({ lx: holding ? -1.35 : 0, rx: holding ? -1.35 : 0, lz: holding ? -0.1 : 0, rz: holding ? 0.1 : 0, hx: t >= T.open && t < T.rain ? -0.25 : 0 });
    hero.setFace(t >= T.rain + 0.2 ? "crying" : t >= T.open ? "shocked" : t >= T.hand ? "happy" : "neutral");
    if (t >= T.mouth && t < T.white2) hero.root.rotation.y += Math.PI * ease(lin(t, T.mouth, T.mouth + 0.3));
  }
  tint(hero, BROWN, brownK); hero.setHair(brownK > 0.01 ? new THREE.Color(HC.brown).lerp(new THREE.Color("#3A2010"), brownK).getStyle() : HC.brown);
  crowd.forEach((c, i) => { c.pose({ lx: -1.3, rx: -1.3, lz: -0.1, rz: 0.1, hy: Math.sin(t * 0.8 + c.ph) * 0.3 }); c.setFace(i % 2 ? "happy" : "neutral"); idle(c, t, c.ph); });
  eaters.forEach((c, i) => { c.pose({ lx: -1.3, rx: -1.6 - Math.max(0, Math.sin(t * 3 + i)) * 0.4 }); c.setFace("happy"); idle(c, t, i); });
  FA.wheel.rotation.z = t * 0.12; FA.gondolas.forEach((g) => (g.rotation.z = -t * 0.12));
  idle(hero, t); idle(vendor, t, 2); follow(FA.sun, V(8, 0, -2));
  R.render(FA.S, cam);
}
function hill(t, T, brownK) {
  const { pivot, h, watchers } = HI, land = T.b10 - 0.33;
  if (t < T.b10) {
    const k = ease(lin(t, T.roll, land)), z = mix(-20, 2.6, k), y = hy(z);
    pivot.position.set(0, (t < T.roll ? 1.9 : 1.9 + 0.5 * Math.min(1, (t - T.roll) * 4)) + y, z); pivot.rotation.set(t < T.roll ? 0 : k * Math.PI * 6, 0, 0);
    h.pose(t < T.roll ? { lx: 0.2, rx: 0.2, hx: 0.2 } : { lx: -2.9, rx: -2.9, leg: 0.2 }); h.setFace(t < T.roll ? "locked_in" : "shocked");
    if (t >= land) { pivot.position.set(0, 0.8, 2.8); pivot.rotation.set(-1.45, 0, 0); h.pose({ lx: -2.6, rx: -2.6 }); }
    const look = V(0, hy(z) + 2.5, z); if (t < T.roll) shot(t, T.hill, T.roll, V(15, 13, 4), V(14, 12, 1), V(0, 7, -14)); else setCam(V(13, Math.max(4.5, y + 4.5), z + 9), look);
  } else {
    pivot.position.set(0, 1.9, 3.0); pivot.rotation.set(0, 0, 0); h.pose({ lx: 0.25, rx: 0.25, lz: -0.5, rz: 0.5 }); h.setFace("smirk");
    shot(t, T.b10, T.man, V(0.4, 4.6, 12.5), V(0.2, 4.3, 10.8), V(0, 3.0, 3));
  }
  tint(h, BROWN, t >= land ? brownK : 0); h.setHair(t >= land ? "#3A2010" : HC.brown);
  watchers.forEach((c, i) => { c.setFace(t >= land ? "shocked" : "neutral"); c.pose(t >= land ? { lx: -0.6, rx: -0.6, lz: -0.9, rz: 0.9 } : {}); idle(c, t, i); });
  follow(HI.sun, V(0, 0, -6)); R.render(HI.S, cam);
}
