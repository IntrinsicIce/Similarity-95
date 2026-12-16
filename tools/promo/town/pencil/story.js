// "In this town, whatever you draw comes to life." The Pencil (Coral Corp reel).
// Everything drawn that came to life (balloons, mansion, dog, unicorn, dragon, robot, crayons) is crayon-textured with an ink
// outline, so "drawn" reads at a glance. Erasing is a clipping plane sweeping through the drawing with eraser crumbs.
// Twist: the whole town is a drawing on the sister's desk (planted: her wall drawing of her brother, the town sketch on her desk).
R.localClippingEnabled = true;
const WHITE = new THREE.Color("#FFFFFF");
const lit = (col, k) => "#" + new THREE.Color(col).lerp(WHITE, k).getHexString();
const dim = (col, k) => "#" + new THREE.Color(col).multiplyScalar(1 - k).getHexString();
const CT = {};
function crayonTex(col, seed = 1) {
  const key = col + seed; if (CT[key]) return CT[key];
  return (CT[key] = ctex(256, 256, (g, w, h) => {
    g.fillStyle = col; g.fillRect(0, 0, w, h); const r = rng(seed * 13 + 7), a = lit(col, 0.3), b = dim(col, 0.22);
    g.lineCap = "round";
    for (let i = 0; i < 160; i++) { g.strokeStyle = r() < 0.5 ? a : b; g.globalAlpha = 0.3 + r() * 0.35; g.lineWidth = 3 + r() * 6; const x = r() * w, y = r() * h, an = -0.7 + (r() - 0.5) * 0.35, L = 30 + r() * 80; g.beginPath(); g.moveTo(x, y); g.lineTo(x + Math.cos(an) * L, y + Math.sin(an) * L); g.stroke(); }
    g.globalAlpha = 1; for (let i = 0; i < 700; i++) { g.fillStyle = `rgba(255,255,255,${0.2 + r() * 0.3})`; g.fillRect(r() * w, r() * h, 1 + r() * 2, 1 + r() * 1.4); }
  }));
}
const cm = (col, seed = 1, o = {}) => std({ map: crayonTex(col, seed), roughness: 0.95, ...o });
// pencil sketch on paper: white with graphite hatching (the bad drawing, and the hero once he finds out)
const SKETCH = ctex(256, 256, (g, w, h) => {
  g.fillStyle = "#F4F1EA"; g.fillRect(0, 0, w, h); const r = rng(31); g.lineCap = "round";
  for (let i = 0; i < 260; i++) { g.strokeStyle = `rgba(60,60,72,${0.12 + r() * 0.22})`; g.lineWidth = 1 + r() * 1.6; const x = r() * w, y = r() * h, L = 14 + r() * 30; g.beginPath(); g.moveTo(x, y); g.lineTo(x + L, y - L * 0.9); g.stroke(); }
  for (let i = 0; i < 40; i++) { g.strokeStyle = `rgba(40,40,52,${0.35 + r() * 0.3})`; g.lineWidth = 2; g.beginPath(); const x = r() * w, y = r() * h; g.moveTo(x, y); g.bezierCurveTo(x + 20, y + r() * 30 - 15, x + 40, y + r() * 30 - 15, x + 60, y); g.stroke(); }
});
const sketchM = () => std({ map: SKETCH, roughness: 1 });
// ink outline: a black back-face hull scaled about each mesh's centre
const INK = new THREE.MeshBasicMaterial({ color: "#15151C", side: THREE.BackSide });
function inkify(root, w = 0.05) {
  const list = []; root.traverse((m) => { if (m.isMesh && !m.userData.ink && !m.userData.noInk) list.push(m); });
  for (const m of list) {
    m.geometry.computeBoundingBox(); const b = m.geometry.boundingBox, s = V(0, 0, 0), c = V(0, 0, 0); b.getSize(s); b.getCenter(c);
    const o = new THREE.Mesh(m.geometry, INK); o.userData.ink = true; o.castShadow = false; o.receiveShadow = false;
    const k = [s.x, s.y, s.z].map((d) => 1 + (2 * w) / Math.max(d, 0.04)); o.scale.set(...k); o.position.set(c.x * (1 - k[0]), c.y * (1 - k[1]), c.z * (1 - k[2])); m.add(o);
  }
  return root;
}
// give every material under root its own copy clipped by plane (erasing)
function clipWith(root, plane) {
  const cl = (mt) => { const x = mt.clone(); x.clippingPlanes = [plane]; return x; };
  root.traverse((m) => { if (m.isMesh) m.material = Array.isArray(m.material) ? m.material.map(cl) : cl(m.material); });
}
// eraser crumbs: pink and grey bits born along a cut, falling and tumbling
function crumbs(S, n = 90) {
  const geo = rb(0.3, 0.16, 0.22, 0.06, 1), im = new THREE.InstancedMesh(geo, std({ roughness: 0.9 }), n); im.castShadow = true; im.frustumCulled = false; S.add(im);
  const r = rng(7), cols = ["#FF8FA8", "#F6A3B5", "#E6E1D8", "#9A9AA6"]; for (let i = 0; i < n; i++) im.setColorAt(i, new THREE.Color(cols[Math.floor(r() * 4)]));
  const m4 = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler(), hide = new THREE.Matrix4().makeScale(0, 0, 0);
  return {
    clear() { for (let i = 0; i < n; i++) im.setMatrixAt(i, hide); im.instanceMatrix.needsUpdate = true; },
    // bits i0..i1 born between t0 and t1 at at(k) (k 0..1 along the cut), spread s, ground y0
    emit(t, i0, i1, t0, t1, at, s = 1.5, y0 = 0.1, sz = 1) {
      for (let i = i0; i < i1; i++) {
        const rr = rng(i * 97 + 3), k = (i - i0) / Math.max(1, i1 - i0 - 1), tb = mix(t0, t1, k) + rr() * 0.05, d = t - tb;
        if (d < 0 || d > 1.8) { im.setMatrixAt(i, hide); continue; }
        const p = at(k).clone().add(V((rr() - 0.5) * s, (rr() - 0.5) * s * 0.4, (rr() - 0.5) * s));
        const vx = (rr() - 0.5) * 3, vz = (rr() - 0.5) * 3, vy = rr() * 2.5;
        let y = p.y + vy * d - 9.8 * 0.5 * d * d; const land = y < y0; if (land) y = y0;
        e.set(d * (4 + rr() * 6), rr() * 6, d * 5); q.setFromEuler(e); const sc = sz * (0.7 + rr() * 0.8) * (1 - lin(d, 1.3, 1.8));
        m4.compose(V(p.x + vx * Math.min(d, 0.9), y, p.z + vz * Math.min(d, 0.9)), q, V(sc, sc, sc)); im.setMatrixAt(i, m4);
      }
      im.instanceMatrix.needsUpdate = true;
    },
  };
}
const shake = (t, t0, amp = 0.25, dur = 0.35) => { const d = t - t0; if (d < 0 || d > dur) return V(0, 0, 0); const a = amp * Math.exp(-d * 9); return V(Math.sin(d * 47) * a, Math.sin(d * 61 + 1) * a, Math.sin(d * 53 + 2) * a * 0.5); };
const sparkleAt = (obj, dy, t0, t, col = C.gold, n = 12, R0 = 120) => { if (t < t0 || t > t0 + 0.9) return; const [x, y] = project(obj, dy); burst(x, y, col, t0, t, n, R0); };

// ---------- props ----------
function pencil(len = 0.9) {
  const g = new THREE.Group(), r = 0.1;
  const body = M(new THREE.CylinderGeometry(r, r, len, 6), std({ color: "#FFC21A", roughness: 0.55 }), [0, 0, 0], null, g);
  M(new THREE.ConeGeometry(r, 0.26, 6), std({ color: "#F1C99A", roughness: 0.8 }), [0, len / 2 + 0.13, 0], null, g);
  M(new THREE.ConeGeometry(0.035, 0.08, 6), std({ color: "#2A2A30", roughness: 0.4 }), [0, len / 2 + 0.235, 0], null, g);
  M(new THREE.CylinderGeometry(r * 1.06, r * 1.06, 0.16, 12), std({ color: "#C9CDD6", metalness: 0.85, roughness: 0.25 }), [0, -len / 2 - 0.08, 0], null, g);
  const er = M(new THREE.CylinderGeometry(r * 1.02, r * 1.02, 0.2, 12), std({ color: "#FF7E9A", roughness: 0.7 }), [0, -len / 2 - 0.26, 0], null, g);
  g.userData.eraser = er; return g;
}
function pad() { // a sketchpad held in front: paper with a spiral top
  const g = new THREE.Group(); M(rb(1.5, 1.9, 0.08, 0.03), std({ color: "#F6F3EC", roughness: 0.95 }), [0, 0, 0], null, g);
  for (let i = 0; i < 7; i++) M(new THREE.TorusGeometry(0.06, 0.018, 6, 10), std({ color: "#9AA0AA", metalness: 0.8, roughness: 0.3 }), [-0.6 + i * 0.2, 0.95, 0], [0, Math.PI / 2, 0], g);
  return g;
}
function cookie(s = 1) {
  const g = new THREE.Group(); g.scale.setScalar(s); M(new THREE.CylinderGeometry(0.42, 0.42, 0.12, 20), std({ color: "#D9A15A", roughness: 0.85 }), [0, 0, 0], null, g);
  const r = rng(5); for (let i = 0; i < 6; i++) { const a = r() * 7, d = r() * 0.3; M(new THREE.SphereGeometry(0.06, 6, 5), std({ color: "#4A2A18" }), [Math.cos(a) * d, 0.06, Math.sin(a) * d], null, g, false); }
  return g;
}
function beret(c, col = "#C8322A") { M(new THREE.CylinderGeometry(0.78, 0.7, 0.22, 20), std({ color: col, roughness: 0.8 }), [0.12, 1.32, 0], [0, 0, -0.18], c.headGrp); M(new THREE.SphereGeometry(0.08, 8, 6), std({ color: col }), [0.12, 1.47, 0], null, c.headGrp); }
function pigtails(c, col) { for (const s of [-1, 1]) { M(hg("pt", () => ext(roundRect(0.36, 0.7, 0.16), 0.3)), std({ color: col, roughness: 0.45 }), [s * 0.82, 0.55, -0.25], [0, 0, s * 0.35], c.headGrp); M(new THREE.SphereGeometry(0.11, 10, 8), std({ color: "#FF5FAE" }), [s * 0.74, 0.92, -0.2], null, c.headGrp); } }
function chain(c) { M(new THREE.TorusGeometry(0.62, 0.07, 8, 28), std({ color: "#FFC93C", metalness: 0.9, roughness: 0.2 }), [0, 3.75, 0.2], [Math.PI / 2 - 0.25, 0, 0], c.root); M(rb(0.34, 0.4, 0.08, 0.04), std({ color: "#FFC93C", metalness: 0.9, roughness: 0.2 }), [0, 3.2, 0.58], null, c.root); }
// a chalk / pencil drawing on a flat texture (canvas draw fn), laid on the ground
const flat = (S, w, h, draw, pos, rotY = 0) => { const m = M(new THREE.PlaneGeometry(w, h), std({ map: ctex(512, Math.round((512 * h) / w), draw), transparent: true, roughness: 1, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2 }), pos, [-Math.PI / 2, 0, rotY], S, false); m.receiveShadow = true; return m; };
const chalkBalloons = (g, w, h) => {
  g.lineCap = "round"; g.lineJoin = "round"; const cols = ["#FF6A6A", "#6AB8FF", "#FFE066"];
  [[150, 150], [270, 120], [380, 170]].forEach(([x, y], i) => {
    g.fillStyle = cols[i]; g.globalAlpha = 0.65; g.beginPath(); g.ellipse(x, y, 60, 74, 0, 0, 7); g.fill(); g.globalAlpha = 1;
    g.strokeStyle = "rgba(255,255,255,.92)"; g.lineWidth = 9; g.beginPath(); g.ellipse(x, y, 62, 76, 0, 0, 7); g.stroke();
    g.lineWidth = 5; g.beginPath(); g.moveTo(x, y + 76); g.bezierCurveTo(x - 20, y + 140, x + 30, y + 190, 270, 330); g.stroke();
  });
  g.fillStyle = "rgba(255,255,255,.9)"; g.font = "900 40px Montserrat"; g.textAlign = "center"; g.fillText("WHEE!", 270, 400);
};

// ---------- drawn things that came to life ----------
function balloons() {
  const g = new THREE.Group(), list = [];
  ["#FF4D5E", "#3D9BFF", "#FFD23F"].forEach((col, i) => {
    const b = new THREE.Group(); g.add(b); const ball = M(new THREE.SphereGeometry(0.62, 24, 18), cm(col, i + 3, { roughness: 0.55 }), [0, 0, 0], null, b); ball.scale.y = 1.2;
    M(new THREE.ConeGeometry(0.12, 0.18, 10), cm(col, i + 3), [0, -0.78, 0], [Math.PI, 0, 0], b);
    const str = M(new THREE.CylinderGeometry(0.015, 0.015, 2.6, 4), basic("#FFFFFF"), [0, -2.1, 0], null, b, false); str.userData.noInk = true;
    list.push(b);
  });
  inkify(g, 0.04); g.userData.list = list; return g;
}
function mansion() {
  const g = new THREE.Group(), wall = cm("#FBF4E6", 4), trim = cm("#F2C94C", 5, { metalness: 0.3, roughness: 0.6 }), roof = cm("#3A66C8", 6), win = cm("#8FD3FF", 7, { roughness: 0.3 });
  M(rb(10, 8, 15, 0.1), wall, [0, 4.4, 0], null, g); for (const z of [-10.5, 10.5]) M(rb(8, 6, 6, 0.1), wall, [0, 3.4, z], null, g);
  M(rb(11, 0.6, 16, 0.08), trim, [0, 8.6, 0], null, g); for (const z of [-10.5, 10.5]) M(rb(8.8, 0.5, 6.8, 0.08), trim, [0, 6.6, z], null, g);
  const tri = new THREE.Shape(); tri.moveTo(-5.5, 0); tri.lineTo(5.5, 0); tri.lineTo(0, 4); tri.closePath();
  const r1 = new THREE.Mesh(new THREE.ExtrudeGeometry(tri, { depth: 15.5, bevelEnabled: false }), roof); r1.position.set(0, 8.9, -7.75); r1.castShadow = true; g.add(r1);
  for (const z of [-10.5, 10.5]) { const r2 = new THREE.Mesh(new THREE.ConeGeometry(5.2, 3.6, 4), roof); r2.position.set(0, 8.7, z); r2.rotation.y = Math.PI / 4; r2.castShadow = true; g.add(r2); }
  // columns, porch, balcony, windows facing +x (the road)
  for (let i = -2; i <= 2; i++) M(new THREE.CylinderGeometry(0.42, 0.5, 7.4, 16), wall, [5.6, 4.0, i * 2.4], null, g);
  M(rb(2.2, 0.5, 13, 0.06), trim, [5.6, 7.9, 0], null, g); M(rb(3.2, 0.4, 14, 0.05), cm("#E8DFD0", 8), [5.6, 0.2, 0], null, g);
  for (const y of [2.6, 6.0]) for (const z of [-5, -2.5, 2.5, 5]) M(rb(0.2, 1.8, 1.4, 0.05), win, [5.06, y, z], null, g);
  for (const z of [-12, -9]) for (const y of [2.4, 5.0]) M(rb(0.2, 1.6, 1.3, 0.05), win, [4.06, y, z], null, g);
  for (const z of [9, 12]) for (const y of [2.4, 5.0]) M(rb(0.2, 1.6, 1.3, 0.05), win, [4.06, y, z], null, g);
  M(rb(0.25, 3.6, 2.4, 0.05), cm("#C8322A", 9), [5.1, 1.9, 0], null, g); M(new THREE.SphereGeometry(0.16, 10, 8), trim, [5.3, 1.9, 0.8], null, g);
  // a fountain and a gold star on top
  M(new THREE.CylinderGeometry(1.8, 2.0, 0.6, 20), wall, [9.4, 0.3, 0], null, g); M(new THREE.CylinderGeometry(1.5, 1.5, 0.1, 20), cm("#5CC8FF", 10, { roughness: 0.2 }), [9.4, 0.62, 0], null, g);
  M(new THREE.CylinderGeometry(0.25, 0.35, 1.6, 10), wall, [9.4, 1.2, 0], null, g);
  const st = new THREE.Shape(); for (let i = 0; i < 10; i++) { const a = -Math.PI / 2 + (i * Math.PI) / 5, rr = i % 2 ? 0.45 : 1.1; st[i ? "lineTo" : "moveTo"](Math.cos(a) * rr, -Math.sin(a) * rr); } st.closePath();
  M(new THREE.ExtrudeGeometry(st, { depth: 0.25, bevelEnabled: false }), trim, [0, 14.2, 0], [0, Math.PI / 2, 0], g);
  inkify(g, 0.06); return g;
}
function lumpyDog() {
  const g = new THREE.Group(), sk = sketchM(), dk = std({ color: "#2A2A33", roughness: 0.6 });
  const body = new THREE.Group(); g.add(body); body.position.y = 1.15;
  M(new THREE.SphereGeometry(0.75, 16, 12), sk, [0, 0, 0], null, body).scale.set(1.0, 0.72, 1.5);
  M(new THREE.SphereGeometry(0.42, 12, 10), sk, [0.32, 0.38, -0.3], null, body); M(new THREE.SphereGeometry(0.34, 12, 10), sk, [-0.36, -0.2, 0.5], null, body);
  const head = new THREE.Group(); head.position.set(0.1, 0.6, 1.1); body.add(head);
  M(new THREE.SphereGeometry(0.5, 14, 12), sk, [0, 0, 0], null, head).scale.set(1.15, 0.9, 1.0);
  M(new THREE.SphereGeometry(0.26, 12, 10), sk, [0.05, -0.12, 0.42], null, head);
  M(new THREE.SphereGeometry(0.16, 10, 8), basic("#FFFFFF"), [-0.2, 0.14, 0.4], null, head, false); M(new THREE.SphereGeometry(0.08, 8, 6), dk, [-0.2, 0.14, 0.53], null, head, false);
  M(new THREE.SphereGeometry(0.09, 10, 8), basic("#FFFFFF"), [0.22, 0.2, 0.42], null, head, false); M(new THREE.SphereGeometry(0.06, 8, 6), dk, [0.22, 0.2, 0.5], null, head, false);
  M(new THREE.SphereGeometry(0.07, 8, 6), dk, [0.05, -0.08, 0.66], null, head, false);
  const tongue = M(rb(0.18, 0.04, 0.34, 0.02), std({ color: "#FF7E9A" }), [0.05, -0.32, 0.5], [0.4, 0, 0], head, false);
  M(rb(0.22, 0.6, 0.14, 0.06), sk, [-0.42, 0.42, -0.05], [0, 0, 0.5], head); M(rb(0.3, 0.34, 0.14, 0.06), sk, [0.46, 0.38, 0], [0, 0, -0.9], head);
  const legs = [[-0.4, 0.7, 0.85], [0.42, 0.65, 0.7], [-0.5, 0.1, 0.95], [0.5, -0.15, 0.8], [-0.36, -0.75, 1.05], [0.4, -0.85, 0.75], [0.02, -0.2, 1.15]].map(([x, z, L], i) => {
    const p = new THREE.Group(); p.position.set(x, -0.25, z); body.add(p); M(new THREE.CylinderGeometry(0.09 + (i % 3) * 0.02, 0.07, L, 8), sk, [0, -L / 2, 0], [0, 0, (i % 2 ? 0.12 : -0.15)], p); return p;
  });
  const tail = new THREE.Group(); tail.position.set(0, 0.2, -1.05); body.add(tail); M(rb(0.12, 0.7, 0.12, 0.05), sk, [0, 0.3, -0.1], [-0.5, 0, 0], tail); M(rb(0.1, 0.5, 0.1, 0.04), sk, [0.15, 0.75, -0.25], [0.3, 0, 0.8], tail);
  inkify(g, 0.035); return { g, body, head, legs, tail, tongue };
}
function unicorn() {
  const g = new THREE.Group(), w = cm("#FFFFFF", 21), hoof = cm("#FF8FC8", 22), horn = cm("#FFD23F", 23, { metalness: 0.2 });
  const body = new THREE.Group(); body.position.y = 0.62; g.add(body);
  M(rb(0.5, 0.45, 0.95, 0.2), w, [0, 0, 0], null, body); const head = new THREE.Group(); head.position.set(0, 0.42, 0.5); body.add(head);
  M(rb(0.3, 0.45, 0.32, 0.12), w, [0, 0, 0], [-0.4, 0, 0], head); M(rb(0.26, 0.24, 0.34, 0.1), w, [0, 0.12, 0.22], null, head);
  M(new THREE.ConeGeometry(0.05, 0.34, 10), horn, [0, 0.38, 0.22], [0.35, 0, 0], head);
  M(new THREE.SphereGeometry(0.04, 8, 6), basic("#1B1B2E"), [0.14, 0.17, 0.3], null, head, false); M(new THREE.SphereGeometry(0.04, 8, 6), basic("#1B1B2E"), [-0.14, 0.17, 0.3], null, head, false);
  ["#FF6A8A", "#FFB13D", "#FFE066", "#6EE7A0", "#6AB8FF", "#B78CFF"].forEach((c, i) => M(rb(0.1, 0.18, 0.14, 0.04), cm(c, 30 + i), [0, 0.3 - i * 0.09, -0.06 - i * 0.04], null, head));
  const legs = [[-0.16, 0.32], [0.16, 0.32], [-0.16, -0.32], [0.16, -0.32]].map(([x, z]) => { const p = new THREE.Group(); p.position.set(x, -0.15, z); body.add(p); M(rb(0.12, 0.42, 0.12, 0.04), w, [0, -0.2, 0], null, p); M(rb(0.13, 0.08, 0.13, 0.03), hoof, [0, -0.42, 0], null, p); return p; });
  ["#FF6A8A", "#FFE066", "#6AB8FF"].forEach((c, i) => M(rb(0.09, 0.32, 0.09, 0.03), cm(c, 40 + i), [0, 0.05 - i * 0.06, -0.55 - i * 0.04], [-0.8 + i * 0.25, 0, 0], body));
  inkify(g, 0.018); return { g, body, head, legs };
}
function dragon() {
  const g = new THREE.Group(), sk = cm("#3FBF5A", 51), belly = cm("#FFD95A", 52), wingM = cm("#2E9E8A", 53, { side: THREE.DoubleSide }), horn = cm("#FFF1D0", 54), fire = cm("#FF7A2A", 55);
  M(rb(2.6, 2.2, 5.2, 0.8), sk, [0, 0, 0], null, g); M(rb(1.9, 0.5, 3.8, 0.2), belly, [0, -1.0, 0.3], null, g);
  const neck = new THREE.Group(); neck.position.set(0, 0.6, 2.4); g.add(neck); M(rb(1.2, 2.4, 1.3, 0.4), sk, [0, 1.0, 0.5], [0.5, 0, 0], neck);
  const head = new THREE.Group(); head.position.set(0, 2.2, 1.4); neck.add(head);
  M(rb(1.7, 1.4, 1.9, 0.45), sk, [0, 0, 0], null, head); M(rb(1.3, 0.8, 1.4, 0.3), sk, [0, -0.25, 1.3], null, head);
  const jaw = M(rb(1.2, 0.3, 1.3, 0.12), belly, [0, -0.72, 1.2], null, head);
  for (const s of [-1, 1]) { M(new THREE.ConeGeometry(0.22, 1.0, 10), horn, [s * 0.5, 0.95, -0.5], [-0.6, 0, s * 0.25], head); M(new THREE.SphereGeometry(0.26, 12, 10), basic("#FFFFFF"), [s * 0.5, 0.25, 0.75], null, head, false); M(new THREE.SphereGeometry(0.13, 10, 8), basic("#111"), [s * 0.52, 0.27, 0.95], null, head, false); M(new THREE.SphereGeometry(0.08, 8, 6), basic("#111"), [s * 0.3, -0.05, 2.02], null, head, false); }
  const wings = [-1, 1].map((s) => {
    const p = new THREE.Group(); p.position.set(s * 1.1, 0.8, 0.6); g.add(p); const sh = new THREE.Shape();
    sh.moveTo(0, 0); sh.lineTo(4.6, 1.8); sh.lineTo(5.6, 0.4); sh.lineTo(4.2, -0.4); sh.lineTo(4.4, -1.8); sh.lineTo(2.8, -1.0); sh.lineTo(2.4, -2.6); sh.lineTo(1.2, -1.4); sh.closePath();
    const m = M(new THREE.ExtrudeGeometry(sh, { depth: 0.14, bevelEnabled: false }), wingM, [0, 0, 0], [Math.PI / 2, 0, 0], p); if (s < 0) m.scale.x = -1; return p;
  });
  const tail = []; let par = g; [[1.1, 1.8], [0.8, 1.6], [0.55, 1.4]].forEach(([w2, L], i) => { const p = new THREE.Group(); p.position.set(0, i ? 0 : -0.2, i ? -L * 0.95 : -2.4); par.add(p); M(rb(w2, w2, L, w2 * 0.35), sk, [0, 0, -L / 2], null, p); tail.push(p); par = p; });
  M(new THREE.ConeGeometry(0.6, 1.0, 4), fire, [0, 0, -1.6], [-Math.PI / 2, 0, 0], tail[2]);
  for (let i = 0; i < 5; i++) M(new THREE.ConeGeometry(0.28, 0.6, 6), fire, [0, 1.15, 1.6 - i * 0.9], null, g);
  const legs = [-1, 1].flatMap((s) => [1.6, -1.4].map((z) => { const p = new THREE.Group(); p.position.set(s * 1.0, -0.9, z); g.add(p); M(rb(0.6, 1.2, 0.7, 0.2), sk, [0, -0.5, 0.2], null, p); return p; }));
  inkify(g, 0.07); return { g, neck, head, jaw, wings, tail, legs };
}
function robot() {
  const g = new THREE.Group(), blue = cm("#3D7BE0", 61), red = cm("#E8433C", 62), yel = cm("#FFD23F", 63), grey = cm("#AEB6C4", 64), dark = cm("#2B3446", 65);
  const hips = new THREE.Group(); hips.position.y = 6.8; g.add(hips);
  M(rb(4.6, 1.4, 2.6, 0.3), grey, [0, 0, 0], null, hips);
  const torso = new THREE.Group(); torso.position.y = 0.6; hips.add(torso);
  M(rb(6.0, 5.2, 3.4, 0.5), blue, [0, 2.8, 0], null, torso); M(rb(3.4, 2.2, 0.3, 0.2), yel, [0, 3.2, 1.75], null, torso);
  for (let i = 0; i < 3; i++) M(new THREE.CylinderGeometry(0.28, 0.28, 0.25, 14), [red, yel, cm("#3FBF5A", 66)][i], [-1 + i, 3.3, 1.95], [Math.PI / 2, 0, 0], torso);
  const head = new THREE.Group(); head.position.y = 5.6; torso.add(head);
  M(rb(3.4, 2.6, 2.8, 0.5), grey, [0, 1.4, 0], null, head); M(rb(2.6, 0.9, 0.3, 0.2), red, [0, 1.6, 1.45], null, head);
  M(new THREE.CylinderGeometry(0.1, 0.1, 1.6, 8), dark, [0.8, 3.4, 0], null, head); M(new THREE.SphereGeometry(0.35, 12, 10), red, [0.8, 4.3, 0], null, head);
  M(rb(1.8, 0.4, 0.2, 0.1), dark, [0, 0.6, 1.42], null, head);
  const arms = [-1, 1].map((s) => { const p = new THREE.Group(); p.position.set(s * 3.5, 4.6, 0); torso.add(p); M(new THREE.SphereGeometry(0.95, 14, 12), red, [0, 0, 0], null, p); M(rb(1.4, 3.6, 1.4, 0.4), grey, [0, -2.2, 0], null, p); M(rb(1.9, 1.4, 1.7, 0.4), blue, [0, -4.4, 0.1], null, p); return p; });
  const legs = [-1, 1].map((s) => { const p = new THREE.Group(); p.position.set(s * 1.4, 6.6, 0); g.add(p); M(rb(1.7, 3.8, 1.7, 0.4), grey, [0, -2.0, 0], null, p); M(new THREE.SphereGeometry(0.8, 12, 10), dark, [0, -3.9, 0], null, p); M(rb(2.0, 2.4, 2.0, 0.4), blue, [0, -5.2, 0], null, p); M(rb(2.6, 0.9, 3.6, 0.35), red, [0, -6.2, 0.5], null, p); return p; });
  inkify(g, 0.1); return { g, hips, torso, head, arms, legs };
}
function crayonPile() {
  const g = new THREE.Group(), gold = std({ color: "#FFC93C", metalness: 0.85, roughness: 0.25 });
  M(rb(5.6, 1.2, 3.6, 0.2), gold, [0, 1.1, 0], null, g); for (const [x, z] of [[-2, -1.9], [2, -1.9], [-2, 1.9], [2, 1.9]]) M(new THREE.CylinderGeometry(0.7, 0.7, 0.3, 18), std({ color: "#7A3A1A" }), [x, 0.7, z], [Math.PI / 2, 0, 0], g);
  M(new THREE.TorusGeometry(0.4, 0.08, 6, 16), gold, [3.3, 1.4, 0], [0, Math.PI / 2, 0], g);
  const N = 420, body = new THREE.CylinderGeometry(0.16, 0.16, 1.3, 8), tip = new THREE.ConeGeometry(0.16, 0.34, 8); tip.translate(0, 0.82, 0);
  const geo = (() => { const a = body.clone(); const b = tip.clone(); const pos = []; for (const x of [a, b]) pos.push(x); return pos; })();
  const ims = geo.map((gg) => { const im = new THREE.InstancedMesh(gg, std({ roughness: 0.6 }), N); im.castShadow = true; im.receiveShadow = true; g.add(im); return im; });
  const r = rng(77), m4 = new THREE.Matrix4(), q = new THREE.Quaternion(), cols = ["#E8433C", "#3D7BE0", "#3FBF5A", "#FFD23F", "#FF8A2A", "#9B5CFF", "#FF5FAE", "#22B8A8", "#7A4A26", "#1E2433"];
  for (let i = 0; i < N; i++) {
    const a = r() * Math.PI * 2, d = Math.sqrt(r()), hgt = 4.4 * (1 - d * d) * (0.7 + 0.3 * r()) + 0.3;
    const p = V(Math.cos(a) * d * 2.6, 1.7 + hgt * r(), Math.sin(a) * d * 1.7);
    q.setFromEuler(new THREE.Euler(r() * 6, r() * 6, r() * 6)); m4.compose(p, q, V(1, 1, 1)); const c = new THREE.Color(cols[i % cols.length]);
    ims.forEach((im) => { im.setMatrixAt(i, m4); im.setColorAt(i, c); });
  }
  return g;
}
function artShop() {
  const g = new THREE.Group(), brick = std({ map: BRICK, color: "#E7A27A", roughness: 0.9 });
  M(rb(7.2, 9, 9, 0.1), brick, [0, 4.5, 0], null, g); M(rb(7.6, 0.6, 9.4, 0.06), std({ color: "#F2EDE4" }), [0, 9.2, 0], null, g);
  M(new THREE.PlaneGeometry(7.6, 1.6), basic("#FFFFFF", { map: signTex(["ART SUPPLIES"], "#1E2433", "#FFD866", 768, 150, 74) }), [3.62, 6.9, 0], [0, Math.PI / 2, 0], g, false);
  M(new THREE.PlaneGeometry(5.6, 3.2), std({ map: glassTex("#FFF1C2", false), roughness: 0.1 }), [3.62, 2.9, -1.2], [0, Math.PI / 2, 0], g, false);
  M(new THREE.PlaneGeometry(3.6, 1.2), basic("#FFFFFF", { map: signTex(["SOLD OUT"], "#E8433C", "#FFFFFF", 512, 170, 92) }), [3.66, 3.0, -1.2], [0, Math.PI / 2, 0.08], g, false);
  M(rb(0.2, 3.6, 1.8, 0.05), std({ color: "#2E7D5B" }), [3.62, 1.9, 2.9], null, g);
  const aw = ctex(256, 64, (gg, w, h) => { for (let i = 0; i < 8; i++) { gg.fillStyle = i % 2 ? "#FFFFFF" : "#E8433C"; gg.fillRect(i * 32, 0, 32, h); } });
  M(rb(1.8, 0.2, 8.6, 0.05), std({ map: aw }), [4.4, 5.3, 0], [0, 0, -0.35], g);
  return g;
}
// the sister's paper: a pencil drawing of the town (the plant) and a label in crayon
const townSketch = (label) => (g, w, h) => {
  g.fillStyle = "#FBF9F3"; g.fillRect(0, 0, w, h); g.strokeStyle = "#5A5A66"; g.lineWidth = 3; g.lineCap = "round";
  g.strokeRect(w * 0.42, 0, w * 0.16, h); g.setLineDash([16, 14]); g.beginPath(); g.moveTo(w / 2, 0); g.lineTo(w / 2, h); g.stroke(); g.setLineDash([]);
  for (const sd of [-1, 1]) for (let i = 0; i < 4; i++) { const x = w / 2 + sd * w * 0.3, y = 60 + i * (h - 120) / 3; g.strokeRect(x - 40, y - 30, 80, 60); g.beginPath(); g.moveTo(x - 46, y - 30); g.lineTo(x, y - 66); g.lineTo(x + 46, y - 30); g.stroke(); }
  g.fillStyle = "#FF5FAE"; g.font = "900 34px Montserrat"; g.textAlign = "left"; if (label) g.fillText(label, 20, h - 26);
};

// ---------- sets ----------
let ST, SC, BR, hero, sis, rex, painter, chalkKid, crowd, walkers, schoolKids;
function buildStreet() {
  const E = envStreet(), S = E.S;
  // clear the two lots the story uses: left 2nd house (mansion) and left 3rd house (the art shop)
  for (const g of [...S.children]) if (g.isGroup && Math.abs(g.position.x + 15.6) < 0.2 && (Math.abs(g.position.z + 0.5) < 0.2 || Math.abs(g.position.z + 13) < 0.2)) g.visible = false;
  for (const g of S.children) if (g.isGroup && Math.abs(Math.abs(g.position.x) - 3.7) < 0.1 && (Math.abs(g.position.z + 21) < 0.1 || Math.abs(g.position.z + 6.5) < 0.1)) g.position.z -= 70;
  E.dog.visible = false;
  const chalk = flat(S, 3.6, 2.9, chalkBalloons, [6.9, 0.32, 3.6], Math.PI / 2);
  const bal = balloons(); S.add(bal);
  const man = mansion(); man.position.set(-24, 0, -0.5); S.add(man);
  const easel = new THREE.Group(); easel.position.set(-7.7, 0.3, 6.6); easel.rotation.y = Math.PI / 2; S.add(easel);
  for (const [x, rz] of [[-0.6, 0.12], [0.6, -0.12]]) M(rb(0.14, 4.4, 0.14, 0.03), std({ map: OAK }), [x, 2.1, 0], [0.08, 0, rz], easel);
  M(rb(0.14, 4.2, 0.14, 0.03), std({ map: OAK }), [0, 2.0, -0.6], [-0.3, 0, 0], easel);
  const art = ctex(256, 200, (gg, w, h) => { gg.fillStyle = "#BFE6FF"; gg.fillRect(0, 0, w, h); gg.fillStyle = "#6DBA4E"; gg.fillRect(0, h * 0.72, w, h); gg.fillStyle = "#FBF4E6"; gg.fillRect(50, 80, 156, 70); gg.fillStyle = "#3A66C8"; gg.beginPath(); gg.moveTo(40, 82); gg.lineTo(128, 36); gg.lineTo(216, 82); gg.fill(); gg.fillStyle = "#F2C94C"; for (let i = 0; i < 5; i++) gg.fillRect(62 + i * 32, 92, 8, 58); });
  M(rb(2.4, 1.9, 0.1, 0.03), std({ map: art, roughness: 0.8 }), [0, 3.4, 0.12], null, easel);
  const myPad = pad(), myPencil = pencil(0.9), stub = pencil(0.34);
  const dog = lumpyDog(); S.add(dog.g);
  const pile = crayonPile(); pile.position.set(-6.8, 0.3, -13); pile.rotation.y = Math.PI / 2; S.add(pile);
  const shop = artShop(); shop.position.set(-15.6, 0, -13); S.add(shop);
  const drag = dragon(); S.add(drag.g); const robo = robot(); S.add(robo.g);
  const rClip = new THREE.Plane(V(0, -1, 0), 999), dClip = new THREE.Plane(V(-1, 0, 0), 999), pClip = new THREE.Plane(V(0, -1, 0), 999);
  clipWith(robo.g, rClip); clipWith(drag.g, dClip); clipWith(pile, pClip);
  // the giant eraser in the sky, held by a giant hand
  const sky = new THREE.Group(); S.add(sky); const pink = std({ color: "#FF8FA8", roughness: 0.75 }), skin = std({ color: "#FFD0A8", roughness: 0.6 });
  M(rb(34, 14, 16, 3), pink, [0, 0, 0], null, sky, false); M(rb(34.4, 3, 16.4, 1), std({ color: "#3D7BE0", roughness: 0.6 }), [0, 5, 0], null, sky, false);
  M(rb(26, 12, 14, 4), skin, [0, 12, -2], null, sky, false); for (let i = 0; i < 4; i++) M(rb(5.2, 9, 5.6, 2.2), skin, [-9 + i * 6, 9.5, 7.6], null, sky, false);
  sky.visible = false;
  walkers = Array.from({ length: 16 }, (_, i) => townie(200 + i, ["#7A4A26", "#1C1418", "#E8C25A", "#B5651D", "#3A2418", "#C9A27A"][i % 6], { scale: i % 5 === 0 ? 0.72 : 1 }));
  for (const c of walkers) S.add(c.root);
  const cr = crumbs(S, 140);
  return { ...E, chalk, bal, man, easel, myPad, myPencil, stub, dog, pile, shop, drag, robo, rClip, dClip, pClip, sky, cr };
}
function buildSchool() {
  const E = envSchool(), S = E.S;
  const kids = Array.from({ length: 12 }, (_, i) => townie(300 + i, ["#7A4A26", "#1C1418", "#E8C25A", "#B5651D"][i % 4], { scale: 0.72 }).at(-9 + (i % 6) * 3.4 + (i > 5 ? 1.6 : 0), 0, 1.5 + (i > 5 ? 3.2 : 0), Math.PI));
  for (const c of kids) S.add(c.root);
  const drag = dragon(); S.add(drag.g);
  // a school bus at the curb
  const bus = new THREE.Group(); bus.position.set(12, 0, 6); bus.rotation.y = Math.PI / 2; S.add(bus); const yel = std({ color: "#FFC21A", roughness: 0.45 });
  M(rb(3.2, 3.4, 11, 0.4), yel, [0, 2.4, 0], null, bus); M(rb(3.25, 1.3, 10, 0.1), std({ map: glassTex("", false), roughness: 0.1 }), [0, 3.2, 0.3], null, bus); M(rb(3.3, 0.3, 11.1, 0.06), basic("#1E2433"), [0, 1.9, 0], null, bus);
  for (const z of [-3.6, 3.4]) for (const s of [-1, 1]) M(new THREE.CylinderGeometry(0.7, 0.7, 0.5, 16), std({ color: "#1E2433" }), [s * 1.55, 0.7, z], [0, 0, Math.PI / 2], bus);
  return { ...E, kids, drag, bus };
}
function buildBedroom() {
  const S = new THREE.Scene(); S.background = new THREE.Color("#E9C9DA");
  S.add(new THREE.HemisphereLight("#FFF4E8", "#B89A8A", 1.0));
  const sun = keyLight(S, "#FFE9C8", 2.4, [-7, 13, -2], [0, 2, 0], 9, 2048);
  const lamp = new THREE.PointLight("#FFC27A", 9, 9, 1.6); lamp.position.set(2.8, 4.0, -1.6); S.add(lamp);
  const planks = ctex(256, 256, (g, w, h) => { const r = rng(9); for (let y = 0; y < h; y += 32) { g.fillStyle = `rgb(${196 + r() * 18},${150 + r() * 14},${108 + r() * 10})`; g.fillRect(0, y, w, 32); g.fillStyle = "rgba(90,55,30,.35)"; g.fillRect(0, y + 30, w, 2); g.fillRect((r() * w) | 0, y, 2, 32); } speck(g, w, h, 0.05, 3, 900); }, [5, 5]);
  M(new THREE.PlaneGeometry(22, 18), std({ map: planks, roughness: 0.7 }), [0, 0, 2], [-Math.PI / 2, 0, 0], S, false).receiveShadow = true;
  const paper = ctex(256, 256, (g, w, h) => { g.fillStyle = "#FFE3EE"; g.fillRect(0, 0, w, h); const r = rng(4); for (let i = 0; i < 26; i++) { g.fillStyle = ["#FFB3CF", "#C9E8FF", "#FFF1A8"][i % 3]; star(g, r() * w, r() * h, 9 + r() * 6, 5, 0.45); g.fill(); } g.fillStyle = "#F4C6D8"; g.fillRect(0, h - 26, w, 26); }, [6, 3]);
  const wallM = std({ map: paper, roughness: 0.95 });
  const back = M(new THREE.PlaneGeometry(22, 12), wallM, [0, 6, -4.6], null, S, false); back.castShadow = false;
  for (const s of [-1, 1]) M(new THREE.PlaneGeometry(18, 12), wallM, [s * 9, 6, 2], [0, -s * Math.PI / 2, 0], S, false).castShadow = false;
  // the wall behind her chair: door, posters, a dresser with toys, fairy lights (so no shot ever looks into empty space)
  M(new THREE.PlaneGeometry(22, 12), wallM, [0, 6, 7.6], [0, Math.PI, 0], S, false).castShadow = false;
  M(new THREE.PlaneGeometry(22, 18), std({ color: "#FFF6FA", roughness: 1 }), [0, 11.9, 2], [Math.PI / 2, 0, 0], S, false);
  const doorG = new THREE.Group(); doorG.position.set(-4.6, 0, 7.5); S.add(doorG);
  M(rb(3.4, 6.6, 0.3, 0.06), std({ color: "#FFFFFF" }), [0, 3.3, 0], null, doorG); M(rb(2.9, 6.3, 0.3, 0.06), std({ color: "#C98A5A", roughness: 0.6 }), [0, 3.15, -0.06], null, doorG);
  for (const y of [1.6, 4.4]) M(rb(2.2, 2.2, 0.08, 0.06), std({ color: "#B57848", roughness: 0.6 }), [0, y, -0.24], null, doorG);
  M(new THREE.SphereGeometry(0.16, 12, 10), std({ color: "#E8B84A", metalness: 0.7, roughness: 0.3 }), [1.05, 3.1, -0.3], null, doorG);
  M(new THREE.PlaneGeometry(1.5, 0.75), basic("#FFFFFF", { map: signTex(["KEEP OUT"], "#FFF6A8", "#E8433C", 384, 192, 80) }), [0, 5.4, -0.29], [0, Math.PI, 0.05], doorG, false);
  const dresser = new THREE.Group(); dresser.position.set(3.2, 0, 6.6); S.add(dresser);
  M(rb(4.2, 3.0, 1.6, 0.12), std({ color: "#9FD8E8", roughness: 0.6 }), [0, 1.5, 0], null, dresser);
  for (let i = 0; i < 3; i++) { M(rb(3.7, 0.8, 0.1, 0.05), std({ color: "#BCE6F0", roughness: 0.6 }), [0, 0.55 + i * 0.92, -0.81], null, dresser); M(new THREE.SphereGeometry(0.12, 10, 8), std({ color: "#FF8FC0" }), [0, 0.55 + i * 0.92, -0.9], null, dresser); }
  for (let i = 0; i < 4; i++) M(rb(0.6, 0.6, 0.6, 0.08), std({ color: RAINBOW[i + 1] }), [-1.4 + i * 0.9, 3.3 + (i % 2) * 0.1, 0], [0, i * 0.6, 0], dresser);
  const pen = new THREE.Group(); pen.position.set(1.2, 3.35, 0); dresser.add(pen); M(new THREE.SphereGeometry(0.42, 14, 12), std({ color: "#FFFFFF", roughness: 0.9 }), [0, 0.35, 0], null, pen); M(new THREE.SphereGeometry(0.3, 14, 12), std({ color: "#FFFFFF", roughness: 0.9 }), [0, 0.95, -0.1], null, pen);
  M(new THREE.ConeGeometry(0.1, 0.45, 10), std({ color: "#FFD23F" }), [0, 1.35, -0.12], null, pen);
  const posters = [["#FFD23F", "#FF5472"], ["#6AB8FF", "#FFFFFF"], ["#B78CFF", "#FFE066"]];
  posters.forEach(([bg, fg], i) => { const tx = ctex(200, 260, (g, w, h) => { g.fillStyle = bg; g.fillRect(0, 0, w, h); g.fillStyle = fg; const r = rng(30 + i); for (let k = 0; k < 7; k++) { star(g, r() * w, r() * h, 10 + r() * 18, 5, 0.45); g.fill(); } g.strokeStyle = "#FFFFFF"; g.lineWidth = 10; g.strokeRect(5, 5, w - 10, h - 10); });
    M(new THREE.PlaneGeometry(1.6, 2.1), std({ map: tx, roughness: 0.9 }), [1.0 + i * 2.1, 6.6 + (i % 2) * 0.4, 7.55], [0, Math.PI, (i - 1) * 0.06], S, false); });
  for (let i = 0; i < 18; i++) { const x = -8 + i * 0.95, y = 9.2 - Math.sin((i / 17) * Math.PI) * 0.9; M(new THREE.SphereGeometry(0.13, 10, 8), new THREE.MeshBasicMaterial({ color: ["#FFE066", "#FF8FC0", "#9FE8FF"][i % 3] }), [x, y, 7.45], null, S, false); }
  // window with sky and curtains
  const skyT = ctex(128, 128, (g, w, h) => { const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, "#5FA8F0"); gr.addColorStop(1, "#CFEAFF"); g.fillStyle = gr; g.fillRect(0, 0, w, h); g.fillStyle = "#FFFFFF"; g.beginPath(); g.arc(40, 50, 16, 0, 7); g.arc(60, 46, 20, 0, 7); g.arc(80, 52, 14, 0, 7); g.fill(); });
  M(new THREE.PlaneGeometry(3.6, 3.2), basic("#FFFFFF", { map: skyT }), [-4.4, 5.6, -4.58], null, S, false);
  for (const [x, y, w, h] of [[-4.4, 7.25, 4.0, 0.2], [-4.4, 3.95, 4.0, 0.2], [-6.3, 5.6, 0.2, 3.5], [-2.5, 5.6, 0.2, 3.5], [-4.4, 5.6, 0.12, 3.3]]) M(rb(w, h, 0.2, 0.04), std({ color: "#FFFFFF" }), [x, y, -4.5], null, S);
  for (const s of [-1, 1]) M(rb(1.0, 4.2, 0.15, 0.05), std({ color: "#FF8FC0", roughness: 0.9 }), [-4.4 + s * 2.4, 5.5, -4.35], null, S);
  // her drawings pinned to the wall; one is her and her big brother (the plant)
  const pic = (draw) => ctex(256, 200, (g, w, h) => { g.fillStyle = "#FFFFFF"; g.fillRect(0, 0, w, h); g.lineCap = "round"; g.lineJoin = "round"; draw(g, w, h); });
  const brother = pic((g, w, h) => {
    const fig = (x, col, hair, big) => { const s = big ? 1 : 0.75, y = h - 30; g.fillStyle = col; g.fillRect(x - 22 * s, y - 100 * s, 44 * s, 54 * s); g.fillStyle = "#3D5AA8"; g.fillRect(x - 20 * s, y - 46 * s, 16 * s, 46 * s); g.fillRect(x + 4 * s, y - 46 * s, 16 * s, 46 * s); g.fillStyle = "#FFD0A8"; g.beginPath(); g.arc(x, y - 124 * s, 24 * s, 0, 7); g.fill(); g.fillStyle = hair; g.fillRect(x - 25 * s, y - 152 * s, 50 * s, 16 * s); g.fillStyle = "#222"; g.fillRect(x - 9 * s, y - 128 * s, 4, 6); g.fillRect(x + 6 * s, y - 128 * s, 4, 6); g.strokeStyle = "#222"; g.lineWidth = 3; g.beginPath(); g.arc(x, y - 118 * s, 9 * s, 0.2, 2.9); g.stroke(); };
    fig(90, "#FF5472", "#7A4A26", true); fig(170, "#FF7AC0", "#7A4A26", false);
    g.fillStyle = "#FF5FAE"; g.beginPath(); g.moveTo(130, 60); g.bezierCurveTo(110, 40, 100, 70, 130, 84); g.bezierCurveTo(160, 70, 150, 40, 130, 60); g.fill();
    g.fillStyle = "#3D5AA8"; g.font = "900 24px Montserrat"; g.textAlign = "center"; g.fillText("ME + BRO", 128, 30);
  });
  const sunPic = pic((g, w, h) => { g.fillStyle = "#FFD23F"; g.beginPath(); g.arc(128, 100, 40, 0, 7); g.fill(); g.strokeStyle = "#FFB13D"; g.lineWidth = 8; for (let i = 0; i < 10; i++) { const a = (i / 10) * 7; g.beginPath(); g.moveTo(128 + Math.cos(a) * 52, 100 + Math.sin(a) * 52); g.lineTo(128 + Math.cos(a) * 80, 100 + Math.sin(a) * 80); g.stroke(); } });
  const rainbow = pic((g, w, h) => { ["#FF5454", "#FFB13D", "#FFE066", "#6EE7A0", "#6AB8FF", "#B78CFF"].forEach((c, i) => { g.strokeStyle = c; g.lineWidth = 14; g.beginPath(); g.arc(128, 180, 110 - i * 14, Math.PI, 0); g.stroke(); }); });
  [[brother, 1.2, 6.2, -0.05], [sunPic, 3.6, 6.6, 0.06], [rainbow, 3.4, 4.3, -0.04], [pic((g) => { g.fillStyle = "#B78CFF"; g.beginPath(); g.ellipse(128, 110, 70, 46, 0, 0, 7); g.fill(); g.fillStyle = "#222"; g.fillRect(100, 96, 8, 10); g.fillRect(150, 96, 8, 10); }), 5.8, 5.6, 0.05]].forEach(([tx, x, y, r]) => { M(new THREE.PlaneGeometry(2.0, 1.56), std({ map: tx, roughness: 0.9 }), [x, y, -4.56], [0, 0, r], S, false); M(new THREE.SphereGeometry(0.06, 8, 6), std({ color: "#E8433C" }), [x, y + 0.7, -4.5], null, S, false); });
  // desk, chair, paper, crayons, lamp, cookies
  const deskM = std({ color: "#F6F1E8", roughness: 0.6 });
  M(rb(7.6, 0.25, 4.8, 0.06), deskM, [0, 2.0, -0.6], null, S); for (const [x, z] of [[-3.5, -2.7], [3.5, -2.7], [-3.5, 1.5], [3.5, 1.5]]) M(rb(0.25, 2.0, 0.25, 0.05), deskM, [x, 1.0, z], null, S);
  M(rb(2.0, 0.3, 1.8, 0.08), std({ color: "#FF8FC0", roughness: 0.6 }), [0, 1.05, 2.6], null, S); M(rb(2.0, 2.2, 0.3, 0.08), std({ color: "#FF8FC0", roughness: 0.6 }), [0, 2.1, 3.45], null, S); for (const [x, z] of [[-0.85, 1.85], [0.85, 1.85], [-0.85, 3.35], [0.85, 3.35]]) M(rb(0.18, 1.0, 0.18, 0.04), std({ color: "#FFFFFF" }), [x, 0.5, z], null, S);
  const sheet = M(new THREE.PlaneGeometry(6.0, 4.0), std({ map: ctex(768, 512, townSketch("MY BROTHER ♥")), roughness: 0.95 }), [0, 2.14, -0.6], [-Math.PI / 2, 0, Math.PI / 2], S, false); sheet.receiveShadow = true;
  const blank = M(new THREE.PlaneGeometry(6.0, 4.0), std({ map: ctex(768, 512, (g, w, h) => { g.fillStyle = "#FBF9F3"; g.fillRect(0, 0, w, h); g.fillStyle = "#FF5FAE"; g.font = "900 34px Montserrat"; g.fillText("MY BROTHER ♥", 20, h - 26); }), roughness: 0.95 }), [0, 2.14, -0.6], [-Math.PI / 2, 0, Math.PI / 2], S, false); blank.receiveShadow = true; blank.visible = false;
  const cup = new THREE.Group(); cup.position.set(2.9, 2.13, -2.2); S.add(cup); M(new THREE.CylinderGeometry(0.45, 0.4, 0.9, 18), std({ color: "#3D9BFF", roughness: 0.5 }), [0, 0.45, 0], null, cup);
  ["#E8433C", "#FFD23F", "#3FBF5A", "#9B5CFF", "#FF8A2A"].forEach((c, i) => { const k = M(new THREE.CylinderGeometry(0.07, 0.07, 1.4, 8), std({ color: c }), [Math.cos(i) * 0.2, 1.0, Math.sin(i) * 0.2], [Math.cos(i * 2) * 0.2, 0, Math.sin(i * 2) * 0.2], cup); M(new THREE.ConeGeometry(0.07, 0.18, 8), std({ color: c }), [0, 0.78, 0], null, k); });
  for (let i = 0; i < 4; i++) { const k = M(new THREE.CylinderGeometry(0.07, 0.07, 0.9, 8), std({ color: ["#FF5FAE", "#22B8A8", "#FFB13D", "#3D7BE0"][i] }), [3.1 - i * 0.3, 2.2, 0.6 + i * 0.25], [0, 0, Math.PI / 2], S); k.rotation.y = i * 0.5; }
  const lampG = new THREE.Group(); lampG.position.set(3.0, 2.13, -2.9); S.add(lampG); M(new THREE.CylinderGeometry(0.5, 0.55, 0.15, 18), std({ color: "#FFFFFF" }), [0, 0.08, 0], null, lampG); M(new THREE.CylinderGeometry(0.06, 0.06, 2.0, 8), std({ color: "#FFFFFF" }), [0, 1.0, 0], null, lampG); M(new THREE.ConeGeometry(0.7, 0.8, 18, 1, true), std({ color: "#FF8FC0", side: THREE.DoubleSide }), [0, 2.0, 0.3], [0.5, 0, 0], lampG);
  const plate = new THREE.Group(); plate.position.set(-2.4, 2.13, 0.9); S.add(plate); M(new THREE.CylinderGeometry(0.9, 0.75, 0.08, 24), std({ color: "#FFFFFF", roughness: 0.3 }), [0, 0.04, 0], null, plate);
  const cks = [[-0.3, 0.12, -0.15], [0.32, 0.12, 0.1], [0, 0.24, 0.3]].map(([x, y, z], i) => { const c = cookie(0.9); c.position.set(x, y, z); c.rotation.set(0.1 * i, i, 0.08); plate.add(c); return c; });
  const note = M(new THREE.PlaneGeometry(1.1, 0.6), basic("#FFFFFF", { map: signTex(["MINE!!!"], "#FFF6A8", "#E8433C", 384, 200, 96) }), [0, 0.55, -0.7], [0.35, Math.PI, -0.06], plate, false);
  // crumbs from the plate to the paper (seen only at the end)
  const crumbsG = new THREE.Group(); S.add(crumbsG); const r = rng(55); for (let i = 0; i < 22; i++) { const k = i / 21; M(new THREE.DodecahedronGeometry(0.04 + r() * 0.04, 0), std({ color: "#C98A44" }), [mix(-1.8, -0.6, k) + (r() - 0.5) * 0.3, 2.15, mix(0.7, -0.2, k) + (r() - 0.5) * 0.3], [r(), r(), r()], crumbsG, false); }
  crumbsG.visible = false;
  // her bed, shelf, rug, toys
  M(rb(4.4, 1.3, 7.4, 0.3), std({ color: "#FFFFFF" }), [6.4, 0.9, 3.6], null, S); M(rb(4.5, 0.6, 5.8, 0.3), std({ color: "#FF8FC0", roughness: 0.9 }), [6.4, 1.8, 4.3], null, S); M(rb(3.2, 0.8, 1.4, 0.4), std({ color: "#FFFFFF" }), [6.4, 1.9, 0.7], null, S);
  M(new THREE.CylinderGeometry(3.6, 3.6, 0.05, 40), std({ color: "#B9E3FF", roughness: 1 }), [0, 0.03, 3.2], null, S, false);
  M(rb(4.6, 0.25, 1.1, 0.05), std({ map: OAK }), [-6.6, 4.4, 0], [0, Math.PI / 2, 0], S);
  const ted = new THREE.Group(); ted.position.set(-6.6, 4.53, -0.8); S.add(ted); const br = std({ color: "#B07A4A", roughness: 0.9 }); M(new THREE.SphereGeometry(0.5, 14, 12), br, [0, 0.45, 0], null, ted); M(new THREE.SphereGeometry(0.36, 14, 12), br, [0, 1.15, 0], null, ted); for (const s of [-1, 1]) M(new THREE.SphereGeometry(0.14, 10, 8), br, [s * 0.28, 1.45, 0], null, ted);
  for (let i = 0; i < 3; i++) M(rb(0.55, 0.55, 0.55, 0.06), std({ color: RAINBOW[i * 2] }), [-6.6, 4.82 + (i === 2 ? 0.55 : 0), 0.4 + (i % 2) * 0.6], [0, i, 0], S);
  // the living town on the paper (twist): a mini street at 1/22 scale
  const mini = new THREE.Group(); mini.position.set(0, 2.14, -0.6); S.add(mini); mini.visible = false;
  const ms = new THREE.Group(); ms.scale.setScalar(1 / 22); mini.add(ms);
  const bag = Bag();
  M(new THREE.PlaneGeometry(120, 82), std({ map: GRASS, roughness: 1 }), [0, 0.02, 0], [-Math.PI / 2, 0, 0], ms, false).receiveShadow = true;
  M(new THREE.PlaneGeometry(10, 82), std({ color: "#575B64", roughness: 0.85 }), [0, 0.08, 0], [-Math.PI / 2, 0, 0], ms, false);
  for (const s of [-1, 1]) M(rb(3.4, 0.3, 82, 0.05), std({ color: "#D6D2CA" }), [s * 6.7, 0.15, 0], null, ms, false);
  for (const s of [-1, 1]) for (let i = 0; i < 5; i++) { const k = i * 2 + (s > 0 ? 1 : 0); addHouse(ms, bag, s * 15.6, 30 - i * 15, s < 0 ? Math.PI / 2 : -Math.PI / 2, { col: HOUSE_COLS[k % 9], roof: ROOFS[(k * 3) % 7], door: DOORS[k % 6], curtain: CURT[k % 5], seed: k + 1 }); addTree(bag, s * 24, 24 - i * 15, 1.1, k + 3); }
  bag.done(ms);
  const tinyHero = makeChar(CAST.hero); tinyHero.at(3.0, 0.3, 4, 0); ms.add(tinyHero.root);
  const tinyFolk = Array.from({ length: 8 }, (_, i) => { const c = townie(400 + i, ["#7A4A26", "#1C1418", "#E8C25A"][i % 3]); c.at(-3 + (i % 4) * 2.2, 0.3, 8 + Math.floor(i / 4) * 2.4, 0); ms.add(c.root); return c; });
  const uni = unicorn(); S.add(uni.g);
  const er = new THREE.Group(); S.add(er); M(rb(2.4, 0.9, 1.2, 0.3), std({ color: "#FF8FA8", roughness: 0.75 }), [0, 0, 0], null, er); M(rb(2.42, 0.3, 1.22, 0.1), std({ color: "#3D7BE0" }), [0, 0.35, 0], null, er); er.visible = false;
  return { S, sun, sheet, blank, plate, cks, note, crumbsG, mini, tinyHero, tinyFolk, uni, er };
}

// ---------- pacing helpers ----------
const show = (c, S) => { if (c.root.parent !== S) S.add(c.root); c.root.visible = true; c.root.rotation.set(0, c.root.rotation.y, 0); c.root.scale.setScalar(c.o.scale || 1); return c; };
function sitGround(c) { const s = c.o.scale || 1; c.legs[0].rotation.x = -1.45; c.legs[1].rotation.x = -1.45; c.root.position.y -= 1.45 * s; }
// feet locked to the ground: speed = stride per half-cycle / half-cycle time
function walkAlong(c, tl, x, z0, dir, sp = 7, amt = 0.5, ph = 0) {
  const s = c.o.scale || 1, v = (4 * s * Math.sin(amt) * sp) / Math.PI;
  c.at(x, 0.3, z0 + dir * v * tl, dir > 0 ? 0 : Math.PI); c.walk(tl, sp, ph, amt);
}
// hide everything that moves between scenes
function resetStreet() {
  const E = ST; E.bal.visible = false; E.man.visible = false; E.dog.g.visible = false; E.pile.visible = false; E.drag.g.visible = false; E.robo.g.visible = false; E.sky.visible = false; E.chalk.visible = true; E.cr.clear();
  E.rClip.constant = 999; E.dClip.constant = 999; E.pClip.constant = 999;
  for (const c of [hero, rex, painter, chalkKid, ...walkers]) { c.root.visible = false; c.pose({}); c.setFace("neutral"); }
  for (const p of [ST.myPad, ST.myPencil, ST.stub, hero.ckp]) if (p && p.parent) p.parent.remove(p);
  if (hero._sk) sketchify(hero, 0); ST.stub.rotation.set(0, 0, 0);
}
function inHand(c, prop, y = -2.0, z = 0.25, rx = 0, rz = 0) { c.armRPiv.add(prop); prop.position.set(0, y, z); prop.rotation.set(rx, 0, rz); }
function inLeft(c, prop, y = -2.0, z = 0.3, rx = 0) { c.armLPiv.add(prop); prop.position.set(0, y, z); prop.rotation.set(rx, 0, 0); }
// background life: people walking both sidewalks, some kids drawing chalk
// keep-out: a walker whose path during the shot comes near the camera->subject line is hidden for the whole shot (no popping)
function corridor(camP, subj, w = 2.6) {
  return (x, z) => { const ax = subj.x - camP.x, az = subj.z - camP.z, L2 = ax * ax + az * az || 1, k = clamp(((x - camP.x) * ax + (z - camP.z) * az) / L2, -0.3, 1.05), dx = camP.x + ax * k - x, dz = camP.z + az * k - z; return Math.hypot(dx, dz) < w || Math.hypot(x - camP.x, z - camP.z) < 6; };
}
function streetLife(t, zc, o = {}) {
  const t0 = o.t0 || 0, t1 = o.t1 || t0 + 3, tl = t - t0, block = o.block || (() => false), flee = o.flee || 0;
  walkers.forEach((c, i) => {
    if (i === o.skip) return; const sd = i % 2 ? 1 : -1, lane = sd * (6.0 + (i % 3) * 0.7);
    const sitter = !flee && i % 5 === 4, dir = flee ? 1 : i % 3 ? 1 : -1, sp = flee ? 13 : 7, amt = flee ? 0.85 : 0.5, s = c.o.scale || 1, v = (4 * s * Math.sin(amt) * sp) / Math.PI;
    const z0 = flee ? zc - 18 + ((i * 5.3) % 26) : sitter ? zc - 8 - i * 1.7 : zc - 17 + ((i * 7.7) % 34) - dir * 2, x0 = sitter ? lane + sd * 0.3 : lane;
    const zAt = (tt) => (sitter ? z0 : z0 + dir * v * (tt - t0));
    if (Array.from({ length: 13 }, (_, k) => t0 + ((t1 - t0) * k) / 12).some((tt) => block(x0, zAt(tt)))) { c.root.visible = false; return; }
    c.root.visible = true; c.pose({});
    if (sitter) { c.at(x0, 0.3, z0, sd > 0 ? -Math.PI / 2 : Math.PI / 2); c.pose({ rx: -0.9 + Math.sin(t * 7 + i) * 0.25 }); sitGround(c); c.setFace("happy"); idle(c, t, i); return; }
    walkAlong(c, tl, x0, z0, dir, sp, amt, i);
    if (flee) { c.setFace("shocked"); c.armLPiv.rotation.z = -2.7; c.armRPiv.rotation.z = 2.7; return; }
    c.setFace(i % 3 ? "neutral" : "happy"); idle(c, t, i);
  });
}

// ---------- the story ----------
export default {
  ACC: { DRAW: "c", LIFE: "c", GOOD: "n", MANSIONS: "g", BAD: "r", THIS: "r", SISTER: "p", SCARY: "r", NEVER: "r", COOKIES: "o", REX: "g", EVERY: "g", CRAYON: "o", PENCIL: "o", STUB: "o", DRAGON: "n", FLEW: "c", SCHOOL: "c", GIANT: "r", ROBOT: "r", STOMP: "r", INCH: "o", ONE: "c", DRAWING: "r", FLIPPED: "c", AROUND: "c", ERASED: "c", CRAYONS: "o", CHEERED: "g", SKY: "c", SMUDGED: "r", TOO: "r", DREW: "p", COOKIE: "o", ATE: "r" },
  times: (B, wd, st) => ({
    b1: st(1), lifeW: wd(1, -1), b2: st(2), mansW: wd(2, -1), b3: st(3), thisW: wd(3, -1), b4: st(4), scaryW: wd(4, -2), b5: st(5), cookW: wd(5, -1),
    b6: st(6), crayW: wd(6, 5), b7: st(7), stubW: wd(7, 3), b8: st(8), dragW: wd(8, 4), flewW: wd(8, 6), schoolW: wd(8, -1), b9: st(9), robotW: wd(9, 5), stompW: wd(9, 7),
    b10: st(10), oneW: wd(10, 7), b11: st(11), flipW: wd(11, 2), b12: st(12), eraseW: wd(12, 1), then1W: wd(12, 4), then2W: wd(12, 7), crayonsW: wd(12, -1),
    b13: st(13), cheerW: wd(13, 2), b14: st(14), smudgeW: wd(14, -1), b15: st(15), drawingW: wd(15, 3), b16: st(16), drewW: wd(16, 2), b17: st(17), ateW: wd(17, 6), cookieW: wd(17, -1), out: B[17].end + 0.3,
  }),
  build() {
    ST = buildStreet(); SC = buildSchool(); BR = buildBedroom();
    hero = makeChar(CAST.hero);
    sis = makeChar({ shirt: "tee#FF7AC0", pants: "denim", skin: "#FFD0A8", hair: "#7A4A26", hairStyle: { bang: -1 }, scale: 0.62 }); pigtails(sis, "#7A4A26");
    rex = makeChar({ shirt: "richsuit", pants: "black", skin: "#F0B892", hair: "#F2D16B", hairStyle: { bang: 1 }, extra: "glasses", scale: 0.82 }); chain(rex);
    painter = townie(7, "#1C1418", { shirt: "stripe#1F6FBF", extra: "stache" }); beret(painter);
    chalkKid = townie(11, "#E8C25A", { shirt: "tee#FFB13D", scale: 0.7, hairStyle: { long: true, bang: 1 } });
    for (const c of [hero, rex, painter, chalkKid]) ST.S.add(c.root);
    BR.S.add(sis.root);
  },
  warm: (T) => [0.5, T.b2 + 0.6, T.b4 + 0.3, T.b8 + 0.5, T.b9 + 0.5, T.b13 + 0.3, T.b16 + 0.8],
  badges: (T) => [[0, "IN THIS TOWN...", C.cream, C.ink], [T.b3, "ME", C.cyan, C.ink], [T.b4, "MY LITTLE SISTER", "#FF7AC0", C.ink], [T.b6, "REX (RICH KID)", C.gold, C.ink], [T.b10, "ME", C.cyan, C.ink], [T.b14, "UH OH...", "#FF5A4E", C.ink]],
  cuts: (T) => [T.b2, T.b3, T.b4, T.b6, T.b7, T.b8, T.b9, T.b10, T.b11, T.b12, T.then1W - 0.05, T.then2W - 0.05, T.b13, T.b14, T.b15, T.b16 + 0.55],
  frame(t, T) {
    if (t < T.b4) return street(t, T); if (t < T.b6) return bedroom(t, T); if (t < T.b8) return street(t, T); if (t < T.b9) return school(t, T);
    if (t < T.b16 + 0.55) return street(t, T); return bedroom(t, T);
  },
  overlay(t, T) {
    const tag = (obj, dy, s, col, t0, size = 28, dx = 0) => { const [x, y] = project(obj, dy); if (y > 220 && y < 960) pill(s, clamp(x + dx, 150, 570), y, col, C.ink, size, pop(t, t0, 0.3)); };
    if (t >= T.lifeW && t < T.b2) sparkleAt(ST.bal, 1.2, T.lifeW, t, C.gold, 14, 160);
    if (t >= T.mansW && t < T.b3) { sparkleAt(ST.man, 9, T.mansW, t, C.gold, 16, 220); tag(painter.headGrp, 2.2, "GOOD ARTIST", "#6dee7e", T.b2 + 0.3, 26); }
    if (t >= T.b3 && t < T.b4) { if (t >= T.thisW) { sparkleAt(ST.dog.g, 1.4, T.thisW, t, "#B8B8C8", 12, 140); tag(ST.dog.head, 0.9, "7 LEGS", "#FF5A4E", T.thisW + 0.35, 26, 60); } else tag(hero.headGrp, 2.2, "BAD ARTIST", "#FF5A4E", T.b3 + 0.25, 26); }
    if (t >= T.b4 && t < T.b6) { if (t >= T.scaryW && t < T.b5) stamp("SCARY GOOD", W / 2, 330, "#FF5A4E", pop(t, T.scaryW, 0.25), -0.05, 52, C.cream); if (t >= T.b5 + 0.2) tag(BR.note, 0.4, "HER COOKIES", C.tang, T.b5 + 0.2, 26); }
    if (t >= T.b6 && t < T.b7) { if (t >= T.crayW) { const n = Math.min(10000, Math.floor(ease(lin(t, T.crayW, T.crayW + 0.9)) * 10000)); pill(`CRAYONS: ${n.toLocaleString("en-US")}`, W / 2, 330, C.gold, C.ink, 34, 1); } }
    if (t >= T.b7 && t < T.b8) { tagAt(ST.stub, 0.0, "1 INCH", T.stubW, t, "#FF5A4E", 150, -120, 30); }
    if (t >= T.b9 && t < T.b10) for (const ts of ROBO_STEPS(T)) if (t >= ts && t < ts + 0.45) stamp("STOMP!", W / 2 + (ts * 97 % 120) - 60, 360, "#FF5A4E", pop(t, ts, 0.2) * (1 - lin(t, ts + 0.3, ts + 0.45)), -0.08, 56, C.cream);
    if (t >= T.b10 && t < T.b11) { pill("PENCIL LEFT: 1 INCH", W / 2, 330, C.tang, C.ink, 30, pop(t, T.b10 + 0.2, 0.3)); if (t >= T.oneW) pill("1 DRAWING", W / 2, 400, C.cyan, C.ink, 30, pop(t, T.oneW, 0.3)); }
    if (t >= T.flipW + 0.25 && t < T.b12) stamp("ERASER!", W / 2, 250, "#FF7AC0", pop(t, T.flipW + 0.25, 0.25), -0.06, 64, C.ink);
    if (t >= T.b12 && t < T.b13) { const k = t < T.then1W ? 0 : t < T.then2W ? 1 : 2, at = [T.eraseW + 0.6, T.then1W + 0.6, T.crayonsW + 0.1][k]; if (t >= at) stamp("ERASED!", W / 2, 340, C.cyan, pop(t, at, 0.25), -0.05, 60, C.ink); }
    if (t >= T.cheerW && t < T.b14) confetti(T.cheerW, t, 70);
    if (t >= T.b14 && t < T.b15) smudges(t, T);
    if (t >= T.b15 && t < T.b16 + 0.55) { smudges(t, T, 1); if (t >= T.drawingW) { hud.fillStyle = `rgba(30,30,40,${0.12 * lin(t, T.drawingW, T.drawingW + 0.4)})`; hud.fillRect(0, 0, W, H); } }
    if (t >= T.b16 + 0.4 && t < T.b16 + 0.75) { hud.fillStyle = `rgba(255,255,255,${1 - lin(t, T.b16 + 0.55, T.b16 + 0.75)})`; hud.fillRect(0, 0, W, H); }
  },
  cues: (T) => {
    const F = (t, f, g, o = {}, pan = 0) => [t, "file", g, pan, { f, ...o }];
    return [
      F(0, "2372_cheerful-street", 0.12, { ss: 4, dur: T.b4 - 0.1, fi: 0.3, fo: 0.4 }), F(0.05, "1670_robin-4", 0.12, { ss: 0, dur: 3.1 }),
      F(0.1, "3235_pencil-4", 0.35, { ss: 0.2, dur: 1.4 }), F(T.lifeW - 0.05, "2086_chimes-dream-8", 0.35, { dur: 2.3 }), F(T.lifeW + 0.15, "1074_bubbles-burst", 0.3, { ss: 1.0, dur: 0.6 }),
      F(T.b2 - 0.15, "1801_whoosh-8", 0.3, { dur: 0.8 }), F(T.mansW - 0.05, "2087_chimes-butterfly-1", 0.4, { dur: 2.0 }), F(T.mansW, "1023_explosion-far-away", 0.25, { dur: 1.6, rate: 1.2 }),
      F(T.b3 - 0.1, "3233_pencil-2", 0.45, { ss: 1.2, dur: 1.2 }), F(T.thisW + 0.02, "2284_boing-cartoon-8", 0.35, { dur: 1.1 }), F(T.thisW + 0.5, "3537_small-dog-barking-behind-door", 0.4, { ss: 0.4, dur: 1.1, rate: 1.3 }),
      F(T.b4 - 0.12, "1796_whoosh-4", 0.3, { dur: 0.9 }), F(T.b4 + 0.2, "3233_pencil-2", 0.3, { ss: 4, dur: 2.0 }), F(T.b4 + 0.9, "2087_chimes-butterfly-1", 0.3, { dur: 1.6, rate: 1.25 }), F(T.scaryW, "0475_laugh", 0.25, { dur: 1.2, rate: 1.4 }),
      F(T.b5 + 0.2, "0407_eat-a-rusk", 0.2, { ss: 0.5, dur: 0.6 }),
      F(T.b6 - 0.12, "1801_whoosh-8", 0.3, { dur: 0.8 }), F(T.crayW, "0670_newspaper-ball", 0.3, { ss: 2, dur: 1.4 }), F(T.crayW + 0.3, "1660_laughter-of-children", 0.25, { ss: 0.3, dur: 1.6, rate: 0.8 }),
      F(T.b8 - 0.12, "1796_whoosh-4", 0.3, { dur: 0.9 }), ...[0, 0.45, 0.9, 1.35, 1.8].map((d) => F(T.b8 + 0.2 + d, "0840_flight-of-a-pigeon", 0.3, { dur: 0.7, rate: 0.6 })), F(T.flewW, "1881_cat-roar-1", 0.5, { dur: 1.2, rate: 0.55 }),
      F(T.b8 + 0.4, "1072_school-playground-football", 0.15, { ss: 2, dur: 2.2, fi: 0.2, fo: 0.3 }),
      ...ROBO_STEPS(T).map((ts) => F(ts, "1023_explosion-far-away", 0.55, { dur: 1.1, rate: 0.9 })), F(T.b9 + 0.1, "2148_excavator-use", 0.15, { ss: 1, dur: 2.2, fi: 0.2 }),
      F(T.b10 + 0.3, "3233_pencil-2", 0.3, { ss: 6, dur: 0.6 }),
      F(T.flipW - 0.05, "0573_whoosh-2", 0.35, { ss: 0.2, dur: 0.6 }), F(T.flipW + 0.25, "2086_chimes-dream-8", 0.35, { dur: 1.4, rate: 1.3 }),
      ...[T.eraseW, T.then1W + 0.1, T.then2W + 0.1].map((te) => F(te, "1104_synthetic-coat-rubbed", 0.55, { ss: 0.5, dur: 0.9 })),
      F(T.eraseW + 0.6, "1807_explosion-1", 0.2), F(T.then1W + 0.8, "2284_boing-cartoon-8", 0.3, { dur: 0.8, rate: 0.8 }), F(T.crayonsW, "1114_apple-crunched-2", 0.25, { ss: 0.3, dur: 0.4 }),
      F(T.b13 - 0.1, "0236_shouts-and-applauses-of-teens-1", 0.5, { dur: 4.2, fo: 0.6 }), F(T.cheerW + 0.3, "1114_apple-crunched-2", 0.4, { ss: 0.3, dur: 0.4 }),
      F(T.b14, "3115_thunder-4", 0.45, { ss: 1, dur: 3.0, fo: 0.8 }), ...[0.3, 0.75, 1.2].map((d) => F(T.b14 + d, "0663_rubbing-hands", 0.4, { ss: 2, dur: 0.45, rate: 0.6 })),
      F(T.drawingW, "3233_pencil-2", 0.4, { ss: 2, dur: 1.2 }), F(T.drawingW + 0.1, "3534_surprise-exclamation", 0.3, { dur: 1.0 }),
      F(T.b16 + 0.4, "1796_whoosh-4", 0.4, { dur: 0.9 }),
      F(T.ateW, "0407_eat-a-rusk", 0.35, { ss: 0.5, dur: 0.5 }), F(T.cookieW + 0.2, "0663_rubbing-hands", 0.55, { ss: 2, dur: 0.6, rate: 0.5 }),
      [T.b14 - 0.15, "duck", 1, 0, T.out - 0.1],
      ...[0, 1, 2].map((i) => [T.out + 0.25 + i * 0.25, "pop", 0.4, 0, 700 + 250 * i]),
    ];
  },
};
const RB = { v: 5.2, amt: 0.5, L: 6.2, zEnd: -5 }; RB.rate = (RB.v * Math.PI) / (2 * RB.L * Math.sin(RB.amt));
const roboT = (T) => ({ t0: T.b9 - 0.6, stop: T.b10 - 0.6 });
const ROBO_STEPS = (T) => { const { t0, stop } = roboT(T), out = []; for (let k = 0; k < 8; k++) { const tk = t0 + (Math.PI / 2 + k * Math.PI) / RB.rate; if (tk > T.b9 && tk < stop) out.push(tk); } return out; };
// white rubbed-out streaks across the top of the frame, following the eraser
function smudges(t, T, done = 0) {
  const pts = []; for (let i = 0; i <= 40; i++) { const tt = T.b14 + 0.2 + i * 0.03; if (!done && tt > t) break; pts.push(tt); }
  hud.save(); hud.globalAlpha = 0.92; hud.lineCap = "round";
  for (const tt of pts) { const k = (tt - T.b14 - 0.2) / 1.2, x = W / 2 + Math.sin(k * Math.PI * 2.5) * 300, y = 120 + k * 260; const gr = hud.createRadialGradient(x, y, 10, x, y, 110); gr.addColorStop(0, "rgba(251,249,243,1)"); gr.addColorStop(0.7, "rgba(251,249,243,.85)"); gr.addColorStop(1, "rgba(251,249,243,0)"); hud.fillStyle = gr; hud.beginPath(); hud.ellipse(x, y, 140, 70, -0.2, 0, 7); hud.fill(); }
  hud.restore();
}

// ---------- scenes ----------
function street(t, T) {
  const S = ST.S; resetStreet(); let look = V(6, 0, -4);
  if (t < T.b2) {
    // chalk balloons come to life
    show(chalkKid, S).at(7.9, 0.3, 4.9, -1.0); const draw = t < T.lifeW;
    chalkKid.pose({ rx: draw ? -1.1 + Math.sin(t * 9) * 0.25 : -2.8, lx: draw ? -0.3 : -2.6, rz: draw ? Math.sin(t * 7) * 0.2 : -0.3, lz: draw ? 0 : 0.3 }); sitGround(chalkKid); chalkKid.setFace(draw ? "happy" : "shocked"); idle(chalkKid, t);
    const k = pop(t, T.lifeW, 0.45); ST.chalk.material.opacity = 1 - lin(t, T.lifeW, T.lifeW + 0.3);
    ST.bal.visible = k > 0; ST.bal.position.set(6.9, 0.3 + Math.max(0, t - T.lifeW - 0.3) * 1.3, 3.6);
    ST.bal.userData.list.forEach((b, i) => { b.position.set(0, 2.7 + i * 0.3 + Math.sin(t * 2 + i) * 0.1, -0.9 + i * 0.9); b.scale.set(k, k, k); b.rotation.z = Math.sin(t * 1.6 + i) * 0.12; });
    streetLife(t, 0, { t0: 0, t1: T.b2, block: corridor(V(2.0, 0, 11.2), V(7.2, 0, 3.8)) }); shot(t, 0, T.b2, V(1.8, 4.4, 11.4), V(2.6, 4.8, 10.2), V(7.0, 1.8, 3.9), V(7.0, 3.6, 3.7), 60); look = V(6, 0, 3);
  } else if (t < T.b3) {
    // a good artist paints a mansion; it rises out of the empty lot
    show(painter, S).at(-5.8, 0.3, 7.3, -Math.PI / 2 - 0.25); painter.pose({ rx: -1.6 + Math.sin(t * 6) * 0.15, rz: Math.sin(t * 8) * 0.2, hy: 0.15 }); painter.setFace(t >= T.mansW ? "smirk" : "happy"); idle(painter, t);
    const k = pop(t, T.mansW - 0.1, 0.6); ST.man.visible = k > 0; ST.man.scale.set(0.85, 0.85 * Math.max(0.01, k), 0.85);
    streetLife(t, 2, { t0: T.b2, t1: T.b3, block: corridor(V(2.5, 0, 9.5), V(-16, 0, -2), 3.0) });
    shot(t, T.b2, T.b3, V(2.6, 3.6, 9.8), V(2.2, 4.4, 9.0), V(-15, 5.0, -2.2), V(-16, 7.0, -2.0), 62); look = V(-10, 0, 0);
  } else if (t < T.b4) {
    // my seven-legged dog
    show(hero, S).at(6.8, 0.3, -1.6, -Math.PI / 2 + 0.5); const out = t >= T.thisW;
    inLeft(hero, ST.myPad, -1.7, 0.55, 1.35); inHand(hero, ST.myPencil, -1.9, 0.35, 1.2);
    hero.pose({ lx: -1.3, rx: out ? -0.6 : -1.25 + Math.sin(t * 14) * 0.12, rz: out ? 0.3 : 0.15 + Math.sin(t * 11) * 0.1, hx: out ? -0.1 : 0.25 }); hero.setFace(out ? "worried" : "locked_in"); idle(hero, t);
    const D = ST.dog, k = pop(t, T.thisW, 0.4); D.g.visible = k > 0; D.g.scale.setScalar(Math.max(0.01, k) * 1.1);
    const dd = Math.max(0, t - T.thisW - 0.4), x = mix(5.9, 5.1, eOut(clamp(dd / 0.8))), z = mix(-0.6, 0.4, eOut(clamp(dd / 0.8)));
    D.g.position.set(x, 0.3 + Math.abs(Math.sin(t * 9)) * 0.25 * (dd > 0 ? 1 : 0), z); D.g.rotation.y = dd > 0.8 ? -2.2 + Math.sin(t * 3) * 0.2 : 0.4;
    D.legs.forEach((l, i) => (l.rotation.x = Math.sin(t * 15 + i * 1.7) * 0.6)); D.tail.rotation.z = Math.sin(t * 22) * 0.7; D.head.rotation.x = Math.sin(t * 8) * 0.15; D.tongue.visible = dd > 0.9;
    streetLife(t, -2, { t0: T.b3, t1: T.b4, block: corridor(V(0.8, 0, 5.4), V(6.2, 0, -1.0)) }); shot(t, T.b3, T.b4, V(0.6, 3.6, 5.8), V(1.2, 3.5, 5.0), V(6.0, 2.4, -0.8), V(5.8, 2.2, -0.4), 58); look = V(6, 0, -1);
  } else if (t < T.b7) {
    // Rex on a mountain of every crayon in town
    ST.pile.visible = true; show(rex, S).at(-8.0, 4.4, -13.2, Math.PI / 2 - 0.3);
    const thr = Math.sin(t * 6); rex.pose({ rx: -2.4 + thr * 0.5, lx: -2.2 - thr * 0.5, hx: -0.25 }); rex.setFace("smirk"); rex.root.position.y = 5.0 + Math.abs(Math.sin(t * 6)) * 0.15; idle(rex, t);
    streetLife(t, -12, { t0: T.b6, t1: T.b7, skip: 0, block: corridor(V(-1.8, 0, -7.6), V(-6.8, 0, -13.2), 3.0) }); [walkers[0]].forEach((c) => { c.root.visible = true; c.at(-4.4, 0.3, -15.6, -2.6); c.pose({ hx: -0.35, rx: -0.4 }); c.setFace("crying"); idle(c, t); });
    shot(t, T.b6, T.b7, V(-1.6, 1.7, -7.4), V(-2.2, 2.0, -8.2), V(-6.6, 6.2, -13.2), V(-6.8, 6.8, -13.2), 62); look = V(-7, 0, -12);
  } else if (t < T.b9) {
    // one pencil stub (Rex blurred behind)
    ST.pile.visible = true; show(rex, S).at(-8.0, 4.4, -13.2, Math.PI / 2 - 0.3); rex.pose({ rx: -2.4, lx: -2.2 }); rex.setFace("smirk"); idle(rex, t);
    show(hero, S).at(-2.4, 0.3, -6.6, 0.25); inHand(hero, ST.stub, -2.0, 0.3, 1.2);
    const lift = ease(lin(t, T.b7 - 0.1, T.b7 + 0.25)); hero.pose({ rx: -1.75 * lift, rz: -0.5 * lift, hx: 0.05 }); hero.setFace(t >= T.stubW + 0.3 ? "crying" : "worried"); idle(hero, t);
    shot(t, T.b7, T.b8, V(-1.0, 3.9, -2.0), V(-1.2, 3.9, -2.6), V(-1.9, 3.7, -6.0), V(-2.0, 3.8, -6.1), 58); look = V(-3, 0, -8);
  } else if (t < T.b10) {
    // the giant robot stomps down the street; people run
    roboWalk(t, T, Math.min(t, T.b10 - 0.3)); dragonHover(t, -6, 17, -16);
    streetLife(t, 2, { t0: T.b9, t1: T.b10, flee: 1, block: corridor(V(4.6, 0, 14.4), V(2.6, 0, -8)) }); const steps = ROBO_STEPS(T), last = steps.filter((x) => x <= t).pop();
    const sk = last !== undefined ? shake(t, last, 0.35) : V(0, 0, 0);
    shot(t, T.b9, T.b10, V(4.4, 2.4, 15), V(4.8, 2.2, 13.6), V(2, 9, -12), V(4, 9.5, -8), 66); cam.position.add(sk); look = V(3, 0, -6);
  } else if (t < T.b11) {
    // one inch left: the robot's foot hangs over me
    roboWalk(t, T, T.b10 - 0.3); dragonHover(t, -6, 17, -16);
    show(hero, S).at(6.9, 0.3, -1.2, -Math.PI / 2 + 0.7); inLeft(hero, ST.myPad, -1.7, 0.55, 1.35); inHand(hero, ST.stub, -1.95, 0.3, 1.2);
    const tries = t > T.oneW; hero.pose({ lx: -1.3, rx: tries ? -1.3 + Math.sin(t * 16) * 0.06 : -1.1, hx: t < T.b10 + 0.6 ? -0.5 : 0.2 }); hero.setFace(t < T.oneW ? "worried" : "locked_in"); idle(hero, t);
    shot(t, T.b10, T.b11, V(3.0, 1.8, 4.6), V(3.4, 2.0, 3.8), V(7.4, 7.5, -2.6), V(7.2, 6.2, -2.0), 68); look = V(6, 0, -2);
  } else if (t < T.b12) {
    // flip: the eraser end
    roboWalk(t, T, T.b10 - 0.3); show(hero, S).at(6.9, 0.3, -1.2, -Math.PI / 2 + 0.7); inHand(hero, ST.stub, -1.95, 0.3, 1.2);
    const f = ease(lin(t, T.flipW - 0.1, T.flipW + 0.25)); ST.stub.rotation.x = 1.2 + f * Math.PI; ST.stub.position.y = -1.95 + Math.sin(f * Math.PI) * 0.5;
    hero.pose({ rx: -1.6, rz: 0.35, hx: -0.15 }); hero.setFace(t >= T.flipW + 0.2 ? "smirk" : "locked_in"); idle(hero, t);
    shot(t, T.b11, T.b12, V(2.9, 4.5, 3.3), V(3.6, 4.4, 2.6), V(7.4, 4.0, -1.5), V(7.4, 4.1, -1.5), 62); look = V(6, 0, -2);
  } else if (t < T.b13) {
    erasing(t, T); return;
  } else {
    celebrate(t, T); return;
  }
  follow(ST.sun, look); R.render(S, cam);
}
// robot pose at time tw (walking until it stops, then the foot lifts over my house)
function roboWalk(t, T, tw) {
  const Rb = ST.robo; Rb.g.visible = true; const { t0, stop } = roboT(T), d = Math.max(0, tw - t0);
  const z = RB.zEnd - RB.v * (stop - t0 - Math.min(d, stop - t0)); Rb.g.position.set(2.6, 0.3, z); Rb.g.rotation.y = mix(0.15, 0.95, ease(lin(t, stop, stop + 0.8)));
  const walking = tw < stop, ph = d * RB.rate; Rb.legs.forEach((l, i) => (l.rotation.x = walking ? Math.sin(ph + i * Math.PI) * RB.amt : 0));
  Rb.arms.forEach((a, i) => (a.rotation.x = walking ? -Math.sin(ph + i * Math.PI) * 0.3 : -0.4)); Rb.hips.position.y = 6.8 + (walking ? Math.abs(Math.cos(ph)) * 0.35 : 0);
  const lift = ease(lin(t, stop + 0.3, stop + 1.4)) - ease(lin(t, T.b12 - 0.6, T.b12)) * 0.1; Rb.legs[1].rotation.x = walking ? Rb.legs[1].rotation.x : -1.7 * lift; Rb.legs[1].rotation.z = 0.25 * lift;
  Rb.head.rotation.y = Math.sin(t * 1.3) * 0.2; Rb.torso.rotation.x = 0.12 * lift;
}
function dragonHover(t, x, y, z) { const D = ST.drag; D.g.visible = true; D.g.position.set(x + Math.sin(t * 0.9) * 2, y + Math.sin(t * 2.2) * 0.6, z); D.g.rotation.set(0, 0.6 + Math.sin(t * 0.7) * 0.3, 0); D.wings.forEach((w, i) => (w.rotation.z = (i ? -1 : 1) * Math.sin(t * 6) * 0.6)); D.neck.rotation.x = Math.sin(t * 2) * 0.1; show(rex, ST.S); D.g.add(rex.root); rex.at(0, 1.1, -0.6, 0); rex.pose({ rx: -2.6, rz: Math.sin(t * 8) * 0.2 }); rex.setFace("smirk"); }
function erasing(t, T) {
  const S = ST.S; let look = V(3, 0, -4);
  roboWalk(t, T, T.b10 - 0.3); show(hero, S).at(6.9, 0.3, -1.2, -2.3); inHand(hero, ST.stub, -1.95, 0.3, 1.2 + Math.PI);
  const swing = Math.sin(t * 13); hero.pose({ rx: -2.6 + swing * 0.35, rz: 0.3 + swing * 0.35, hx: -0.4 }); hero.setFace("locked_in"); idle(hero, t);
  if (t < T.then1W - 0.05) {
    // 1) the robot, erased from the top down
    const k = ease(lin(t, T.eraseW, T.then1W - 0.25)); ST.rClip.constant = mix(26, -1, k); dragonHover(t, -6, 17, -16);
    ST.cr.emit(t, 0, 70, T.eraseW, T.then1W - 0.25, (kk) => V(ST.robo.g.position.x + (Math.sin(kk * 40) * 3), mix(26, 0, kk), ST.robo.g.position.z), 3.5, 0.32, 2.2);
    shot(t, T.b12, T.then1W, V(9.4, 4.2, 6.2), V(9.0, 4.4, 5.4), V(3, 11, -9), V(3, 6.5, -9), 68);
  } else if (t < T.then2W - 0.05) {
    // 2) the dragon, erased nose to tail; Rex drops onto his crayons
    ST.rClip.constant = -2; const D = ST.drag; D.g.visible = true; D.g.position.set(-4, 15, -12); D.g.rotation.set(0, Math.PI / 2, 0); D.wings.forEach((w, i) => (w.rotation.z = (i ? -1 : 1) * Math.sin(t * 6) * 0.6));
    const k = ease(lin(t, T.then1W + 0.1, T.then2W - 0.3)); ST.dClip.normal.set(-1, 0, 0); ST.dClip.constant = mix(4.5, -10, k) * -1 * -1 + 0; ST.dClip.constant = mix(5, -12, k) + 0;
    // plane keeps x <= c: nose at x=+3.8 (rotated +x), sweep from nose to tail
    ST.dClip.normal.set(-1, 0, 0); ST.dClip.constant = mix(4.5, -14, k);
    ST.cr.emit(t, 70, 120, T.then1W + 0.1, T.then2W - 0.3, (kk) => V(mix(0.5, -14, kk), 15, -12), 2.5, 0.32, 1.6);
    const fall = Math.max(0, t - (T.then1W + 0.5)); show(rex, S); S.add(rex.root); rex.at(-4.3 - Math.min(fall, 0.7) * 3.6, Math.max(5.0, 16 - 0.5 * 22 * fall * fall), -12.6 - Math.min(fall, 0.7) * 0.6, 0.5);
    rex.pose(fall > 0 ? { lz: 2.6, rz: -2.6, leg: 0.4 } : { rx: -2.6 }); rex.setFace(fall > 0 ? "shocked" : "smirk"); idle(rex, t);
    ST.pile.visible = true; shot(t, T.then1W - 0.05, T.then2W, V(4.8, 2.4, 3.6), V(4.2, 2.6, 2.8), V(-4, 12, -12), V(-6, 8, -12.6), 70); look = V(-4, 0, -10);
  } else {
    // 3) all of Rex's crayons; he sits on the empty wagon
    ST.rClip.constant = -2; ST.dClip.constant = -20; ST.pile.visible = true; const k = ease(lin(t, T.then2W + 0.1, T.crayonsW + 0.05)); ST.pClip.constant = mix(7.2, 1.6, k);
    ST.cr.emit(t, 120, 140, T.then2W + 0.1, T.crayonsW, (kk) => V(-6.8, mix(6.5, 1.8, kk), -13), 3, 0.32, 1.4);
    show(rex, S); S.add(rex.root); rex.at(-6.8, mix(5.0, 1.3, k), -13.2, Math.PI / 2 - 0.3); rex.pose({ lz: 0.6, rz: -0.6, hx: 0.2 }); rex.setFace(k > 0.9 ? "crying" : "shocked"); idle(rex, t);
    streetLife(t, -12, { t0: T.then2W, t1: T.b13, block: corridor(V(-1.6, 0, -4.9), V(-6.8, 0, -13.2), 3.0) }); shot(t, T.then2W - 0.05, T.b13, V(-1.4, 2.2, -4.4), V(-1.8, 2.4, -5.4), V(-6.8, 3.4, -13), V(-6.8, 2.6, -13), 62); look = V(-7, 0, -12);
  }
  follow(ST.sun, look); R.render(S, cam);
}
function celebrate(t, T) {
  const S = ST.S; ST.rClip.constant = -2; ST.dClip.constant = -20; ST.pClip.constant = -5;
  // the crowd tosses me; I eat a cookie at the top. Then the sky gets smudged and everyone freezes.
  const smudge = t >= T.b14, me = t >= T.b15;
  show(hero, S).at(0.4, 0.3, 0, 0.1);
  const air = !smudge ? Math.abs(Math.sin((t - T.b13) * 3.2)) * 3.2 : 0; hero.root.position.y = 0.3 + air;
  if (!hero.ckp) hero.ckp = cookie(1); inLeft(hero, hero.ckp, -2.0, 0.35, Math.PI / 2);
  hero.ckp.visible = !me; if (t > T.cheerW + 0.3) hero.ckp.scale.setScalar(0.75);
  if (!smudge) { hero.pose({ lx: -2.1, rz: 2.2, leg: Math.sin(t * 9) * 0.3 }); hero.setFace("happy"); }
  else if (!me) { hero.pose({ lx: -0.6, hx: -0.55 }); hero.setFace("shocked"); }
  else { const k = ease(lin(t, T.b15, T.b15 + 0.5)); hero.pose({ lx: -1.6 * k, rx: -1.6 * k, lz: -0.3 * k, rz: 0.3 * k, hx: 0.35 * k }); hero.setFace(t >= T.drawingW ? "shocked" : "worried"); sketchify(hero, lin(t, T.drawingW - 0.2, T.drawingW + 0.8)); }
  idle(hero, t);
  walkers.forEach((c, i) => {
    c.root.visible = true; const a = Math.PI * 0.42 + (i / walkers.length) * Math.PI * 1.16, r = 3.6 + (i % 3) * 1.4; c.at(0.4 + Math.sin(a) * r, 0.3, Math.cos(a) * r * 0.8 - 1.2); face(c, 0.4, 0);
    if (me && c.root.position.z > 0.2) { c.root.visible = false; return; }
    if (!smudge) { c.pose({ lx: -2.8 + Math.sin(t * 9 + i) * 0.3, rx: -2.8 - Math.sin(t * 9 + i) * 0.3 }); c.root.position.y = 0.3 + Math.abs(Math.sin(t * 8 + i)) * 0.35; c.setFace("happy"); }
    else { c.pose({ hx: -0.6 }); c.setFace("shocked"); }
    idle(c, t, i);
  });
  const sky = ST.sky; sky.visible = smudge && !me; if (sky.visible) { const k = lin(t, T.b14 + 0.1, T.b15); sky.position.set(Math.sin(k * Math.PI * 2.5) * 40, mix(80, 52, ease(lin(t, T.b14, T.b14 + 0.5))), -70); sky.rotation.set(0.2, 0, Math.sin(k * Math.PI * 5) * 0.08); }
  if (!smudge) shot(t, T.b13, T.b14, V(0.6, 4.6, 13.5), V(0.4, 5.2, 12.0), V(0.4, 4.2, 0), V(0.4, 4.6, 0), 64);
  else if (!me) { shot(t, T.b14, T.b15, V(0.6, 2.2, 12), V(0.6, 1.8, 13), V(0.4, 10, -10), V(0.2, 16, -20), 72); cam.position.add(shake(t, T.b14 + 0.2, 0.15, 1.2)); }
  else { const up = lin(t, T.b16, T.b16 + 0.55); shot(t, T.b15, T.b16, V(3.2, 4.3, 4.0), V(2.4, 4.2, 3.0), V(0.4, 3.4, 0), V(0.4, 3.6, 0), 52); if (up > 0) { cam.position.y += up * up * 40; cam.lookAt(V(0.4, 0, 0)); } }
  follow(ST.sun, V(0, 0, 0)); R.render(S, cam);
}
// turn a character into a pencil sketch part by part (k 0..1): hands first, then arms, torso, legs, head
function sketchify(c, k) {
  if (!c._sk) { c._sk = { orig: new Map(), mat: sketchM() }; c.root.traverse((m) => { if (m.isMesh && !m.userData.ink) c._sk.orig.set(m, m.material); }); c._parts = [c.armRPiv, c.armLPiv, c.torso, c.legs[0], c.legs[1], c.headGrp]; inkify(c.root, 0.035); c.root.traverse((m) => { if (m.userData.ink) m.visible = false; }); }
  c._parts.forEach((p, i) => { const on = k > i / 6; p.traverse((m) => { if (!m.isMesh) return; if (m.userData.ink) { m.visible = on; return; } const isFace = m.material && m.material.transparent; if (isFace) return; m.material = on ? c._sk.mat : c._sk.orig.get(m) || m.material; }); });
  if (k <= 0) c.root.traverse((m) => { if (m.userData.ink) m.visible = false; });
}
function school(t, T) {
  const S = SC.S, D = SC.drag; D.g.visible = true;
  // Rex flies over on his dragon and lands on the school roof
  const k = ease(lin(t, T.b8 - 0.2, T.b9 - 0.3)), x = mix(22, -2, k), y = mix(17, 13.8, k) + Math.sin(k * Math.PI) * 3, z = mix(-2, -15, k);
  D.g.position.set(x, y, z); D.g.rotation.set(Math.sin(k * Math.PI) * -0.1, -Math.PI / 2 - 0.35 + k * 0.2, Math.sin(t * 2) * 0.08);
  const land = k > 0.92; D.wings.forEach((w, i) => (w.rotation.z = (i ? -1 : 1) * Math.sin(t * (land ? 4 : 7)) * (land ? 0.3 : 0.75))); D.jaw.rotation.x = t > T.flewW && t < T.flewW + 0.8 ? 0.5 : 0.05; D.tail.forEach((p, i) => (p.rotation.y = Math.sin(t * 3 + i) * 0.25));
  show(rex, S); D.g.add(rex.root); rex.at(0, 1.1, -0.6, 0); rex.pose({ rx: -2.6, rz: Math.sin(t * 8) * 0.2 }); rex.setFace("smirk"); idle(rex, t);
  SC.kids.forEach((c, i) => { face(c, x, z); const p = t > T.b8 + 0.4 + i * 0.05; c.pose(p ? (i % 3 ? { hx: -0.6, rx: -2.5 } : { hx: -0.6, lz: 0.5, rz: -0.5 }) : {}); c.setFace(p ? (i % 2 ? "shocked" : "happy") : "neutral"); idle(c, t, i); });
  setCam(vmix(V(8.0, 4.4, 21.5), V(5.0, 4.2, 20.5), ease(lin(t, T.b8, T.b9))), vmix(V(2, 7, -8), V(x, y - 1.5, z), 0.75), 66);
  follow(SC.sun, V(0, 0, -6)); R.render(S, cam);
}
function bedroom(t, T) {
  const S = BR.S; cam.near = 0.02; cam.updateProjectionMatrix();
  show(sis, S).at(0, 0, 2.55, Math.PI);
  const seat = () => { sis.legs[0].rotation.x = sis.legs[1].rotation.x = -1.5; sis.root.position.y = 1.5 - 2 * sis.o.scale; };
  BR.er.visible = false; BR.uni.g.visible = false; BR.mini.visible = false; BR.crumbsG.visible = false; BR.sheet.visible = true; BR.blank.visible = false;
  BR.plate.position.set(-2.4, 2.13, 0.9); BR.plate.rotation.set(0, 0, 0); BR.cks[2].visible = true;
  if (BR.er.parent !== S) S.add(BR.er);
  if (t < T.b6) {
    // she draws; a unicorn hops off her page; "scary good" she turns and smirks at us; then she guards her cookies
    const front = t >= T.scaryW - 0.25, glare = t >= T.b5;
    if (!front) sis.pose({ rx: -1.05 + Math.sin(t * 12) * 0.12, rz: Math.sin(t * 9) * 0.25, lx: -0.8, hx: 0.45 });
    else if (!glare) sis.pose({ rx: -0.9, lx: -0.8, hx: 0.05, hy: -0.65 * ease(lin(t, T.scaryW - 0.25, T.scaryW + 0.15)) });
    else sis.pose({ rx: -1.75, rz: -0.25, lx: -0.8, hx: 0.12, hy: 0.62 });
    seat(); sis.setFace(glare ? "locked_in" : front ? "smirk" : "happy"); idle(sis, t);
    const U = BR.uni, k = pop(t, T.b4 + 0.55, 0.45); U.g.visible = k > 0 && !glare; U.g.scale.setScalar(Math.max(0.01, k) * 1.15);
    const a = Math.max(0, t - T.b4 - 0.9) * 1.7; U.g.position.set(-0.4 + Math.sin(a) * 1.7, 2.13 + Math.abs(Math.sin(t * 8)) * 0.14, -0.7 + Math.cos(a) * 1.1); U.g.rotation.y = a + Math.PI / 2;
    U.legs.forEach((l, i) => (l.rotation.x = Math.sin(t * 14 + (i % 2) * Math.PI) * 0.5)); U.head.rotation.x = Math.sin(t * 7) * 0.12;
    if (!front) shot(t, T.b4, T.scaryW - 0.25, V(2.0, 4.6, 5.4), V(1.6, 4.4, 4.8), V(0.2, 3.4, -2.4), V(0.0, 3.2, -1.6), 60);
    else if (!glare) shot(t, T.scaryW - 0.25, T.b5, V(3.4, 3.5, -1.2), V(3.0, 3.4, -0.8), V(0, 3.0, 2.4), V(0, 3.1, 2.4), 54);
    else shot(t, T.b5, T.b6, V(-3.9, 3.4, -2.6), V(-3.6, 3.3, -2.1), V(-1.6, 2.8, 1.4), V(-1.0, 3.0, 2.0), 54);
  } else {
    // the twist: the town is alive on her paper. Pull back from tiny me to her.
    BR.sheet.visible = false; BR.blank.visible = true; BR.mini.visible = true; const th = BR.tinyHero;
    th.pose({ hx: -0.6 }); th.setFace("shocked"); sketchify(th, 1); idle(th, t); BR.tinyFolk.forEach((c, i) => { c.pose({ hx: -0.6 }); c.setFace("shocked"); idle(c, t, i); });
    BR.crumbsG.visible = true; BR.cks[2].visible = false;
    if (t < T.b17) {
      sis.pose({ rx: -1.1 + Math.sin(t * 10) * 0.08, lx: -0.8, hx: 0.5 }); seat(); sis.setFace("happy"); idle(sis, t);
      const k = ease(lin(t, T.b16 + 0.55, T.b17 - 0.05)); const hp = V(0.14, 2.3, -0.42);
      setCam(vmix(V(0.45, 2.5, -0.02), V(0.3, 6.0, -4.1), k), vmix(hp, V(0, 3.0, 1.6), k), mix(50, 60, k));
    } else {
      const lift = ease(lin(t, T.b17, T.b17 + 0.5)), angry = t >= T.ateW, raise = ease(lin(t, T.cookieW - 0.25, T.cookieW + 0.45));
      sis.pose({ rx: -1.5 * lift, lx: -0.8 - 2.0 * raise, hx: angry ? 0.3 : 0.15 }); seat(); sis.setFace(angry ? "locked_in" : "shocked"); idle(sis, t);
      BR.plate.position.set(mix(-2.4, -1.15, lift), mix(2.13, 3.0, lift), mix(0.9, 1.2, lift)); BR.plate.rotation.x = -0.45 * lift;
      BR.er.visible = raise > 0.02; if (BR.er.parent !== sis.armLPiv) sis.armLPiv.add(BR.er); BR.er.position.set(0, -2.15, 0.2); BR.er.rotation.set(0, 0, Math.PI / 2);
      setCam(V(0.45, 2.3, -1.5), V(0.0, 3.5, 1.8), 74); cam.position.add(shake(t, T.cookieW + 0.2, 0.025, 0.4));
    }
  }
  R.render(S, cam); cam.near = 0.1; cam.updateProjectionMatrix();
}
