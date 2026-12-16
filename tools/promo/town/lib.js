// Shared engine for the "In this town..." reels (Coral Corp). Built from the hair-colour reel's scene:
// renderer, R6 characters, clothes, faces, sculpted hair, props, four sets (street, kitchen, school, fair),
// HUD helpers, one-word captions, the FOLLOW end card. Every name is put on window so each story module
// (tools/promo/town/<slug>/story.js) can use it directly. Every frame is a pure function of t.
import * as THREE from "three";
import { RoundedBoxGeometry } from "three/addons/geometries/RoundedBoxGeometry.js";
const W = 720, H = 1280;
const C = { navy0: "#070D21", navy1: "#101E42", navy2: "#1A3B66", coral: "#FF5472", tang: "#FFAE5E", peach: "#FFD0A8", cyan: "#4DF8FF", cream: "#FFF8F2", ink: "#050814", gold: "#FFD866", red: "#FF3B5C" };
const CAPFONT = '"Arial Black", "Montserrat"';

// ---------- maths ----------
const clamp = (v, a = 0, b = 1) => Math.max(a, Math.min(b, v));
const lin = (t, a, b) => clamp((t - a) / (b - a));
const mix = (a, b, k) => a + (b - a) * k;
const ease = (k) => (k < 0.5 ? 4 * k * k * k : 1 - Math.pow(-2 * k + 2, 3) / 2);
const eOut = (k) => 1 - Math.pow(1 - k, 3);
const back = (k) => { const s = 1.9; k -= 1; return k * k * ((s + 1) * k + s) + 1; };
const pop = (t, t0, d = 0.3) => (t < t0 ? 0 : back(lin(t, t0, t0 + d)));
function rng(seed) { let s = seed >>> 0; return () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; }; }
const V = (x, y, z) => new THREE.Vector3(x, y, z);
const vmix = (a, b, k) => a.clone().lerp(b, k);

// ---------- renderer ----------
const R = new THREE.WebGLRenderer({ canvas: document.getElementById("gl"), antialias: true, preserveDrawingBuffer: true });
R.setPixelRatio(1); R.setSize(W, H, false);
window.AUDIT = new URLSearchParams(location.search).has("audit"); window.DRIFT = {}; if (window.AUDIT) R.render = () => {};
R.shadowMap.enabled = true; R.shadowMap.type = THREE.PCFSoftShadowMap;
R.toneMapping = THREE.ACESFilmicToneMapping; R.toneMappingExposure = 1.06;
R.outputColorSpace = THREE.SRGBColorSpace;
const cam = new THREE.PerspectiveCamera(66, W / H, 0.1, 300); // vertical FOV 66 for portrait
const hud = document.getElementById("hud").getContext("2d");

// ---------- helpers ----------
function ctex(w, h, draw, rep) {
  const c = document.createElement("canvas"); c.width = w; c.height = h; draw(c.getContext("2d"), w, h);
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8;
  if (rep) { t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(rep[0], rep[1]); }
  return t;
}
const std = (o) => new THREE.MeshStandardMaterial(o);
const basic = (color, o = {}) => new THREE.MeshBasicMaterial({ color, ...o });
function M(geo, mat, pos, rot, parent, shadow = true) {
  const m = new THREE.Mesh(geo, mat); if (pos) m.position.set(...pos); if (rot) m.rotation.set(...rot);
  m.castShadow = shadow; m.receiveShadow = true; if (parent) parent.add(m); return m;
}
const rb = (w, h, d, r = 0.08, seg = 3) => new RoundedBoxGeometry(w, h, d, seg, Math.min(r, Math.min(w, h, d) / 2 - 0.001));
function speck(g, w, h, a, seed, n = 2200, s = 2) { const r = rng(seed); for (let i = 0; i < n; i++) { g.fillStyle = r() < 0.5 ? `rgba(0,0,0,${a * r()})` : `rgba(255,255,255,${a * r()})`; g.fillRect(r() * w, r() * h, s, s); } }
function dashed(g, pts, col, lw = 3, dash = [8, 6]) { g.save(); g.setLineDash(dash); g.strokeStyle = col; g.lineWidth = lw; g.beginPath(); g.moveTo(pts[0][0], pts[0][1]); for (const p of pts.slice(1)) g.lineTo(p[0], p[1]); g.stroke(); g.restore(); }
function btn(g, x, y, r, col) { g.fillStyle = col; g.beginPath(); g.arc(x, y, r, 0, 7); g.fill(); g.strokeStyle = "rgba(0,0,0,.45)"; g.lineWidth = 2; g.stroke(); g.fillStyle = "rgba(0,0,0,.45)"; g.beginPath(); g.arc(x - r * 0.32, y, r * 0.2, 0, 7); g.arc(x + r * 0.32, y, r * 0.2, 0, 7); g.fill(); }
function plaid(g, w, h, base, dark, light, sz) {
  g.fillStyle = base; g.fillRect(0, 0, w, h); g.globalAlpha = 0.42; g.fillStyle = dark;
  for (let x = 0; x < w; x += sz) g.fillRect(x, 0, sz * 0.45, h);
  for (let y = 0; y < h; y += sz) g.fillRect(0, y, w, sz * 0.45);
  g.globalAlpha = 0.75; g.fillStyle = light;
  for (let x = sz * 0.72; x < w; x += sz) g.fillRect(x, 0, 3, h);
  for (let y = sz * 0.72; y < h; y += sz) g.fillRect(0, y, w, 3);
  g.globalAlpha = 1; speck(g, w, h, 0.12, 3, 900);
}
function collar(g, w, col) { g.fillStyle = col; g.beginPath(); g.moveTo(w / 2 - 54, 0); g.lineTo(w / 2, 46); g.lineTo(w / 2 - 6, 4); g.closePath(); g.fill(); g.beginPath(); g.moveTo(w / 2 + 54, 0); g.lineTo(w / 2, 46); g.lineTo(w / 2 + 6, 4); g.closePath(); g.fill(); }

// ---------- clothing (256x256 canvas textures) ----------
const texCache = {};
function shirtTex(kind, skin) {
  const key = kind + skin; if (texCache[key]) return texCache[key];
  if (kind.includes("#") || ["apron", "cardigan", "suit", "richsuit"].includes(kind)) return (texCache[key] = shirtTex2(kind, skin));
  const S = 256;
  const arm = (sleeveEnd, draw, cuff) => ctex(S, S, (g, w, h) => { draw(g, w, h); if (cuff) { g.fillStyle = cuff; g.fillRect(0, h * sleeveEnd - 16, w, 16); } g.fillStyle = skin; g.fillRect(0, h * sleeveEnd, w, h); speck(g, w, h * sleeveEnd, 0.06, 9, 300); g.fillStyle = "rgba(0,0,0,.18)"; g.fillRect(0, h * sleeveEnd, w, 4); });
  let out;
  if (kind === "flannel") {
    const base = (g, w, h) => plaid(g, w, h, "#B8282E", "#3A0E14", "#E8B04A", 42);
    out = {
      front: ctex(S, S, (g, w, h) => { base(g, w, h); g.fillStyle = "rgba(60,10,16,.55)"; g.fillRect(w / 2 - 7, 0, 14, h); for (let y = 64; y < h; y += 50) btn(g, w / 2, y, 9, "#F2E6D0"); collar(g, w, "#7E1820"); g.fillStyle = "rgba(60,10,16,.35)"; g.fillRect(30, 70, 60, 52); dashed(g, [[30, 70], [90, 70]], "#F2D08A", 2, [5, 4]); }),
      side: ctex(S, S, base), arm: arm(0.8, base, "#7E1820"),
    };
  } else if (kind === "overalls") {
    const base = (g, w, h) => plaid(g, w, h, "#3A6FB0", "#12305A", "#F0E0B0", 38);
    const denim = (g, x, y, w, h) => { g.fillStyle = "#2F5A8F"; g.fillRect(x, y, w, h); g.save(); g.beginPath(); g.rect(x, y, w, h); g.clip(); speck(g, 256, 256, 0.16, 4, 2600); for (let i = x; i < x + w; i += 5) { g.fillStyle = "rgba(255,255,255,.05)"; g.fillRect(i, y, 2, h); } g.restore(); };
    out = {
      front: ctex(S, S, (g, w, h) => {
        base(g, w, h); denim(g, 50, 74, 156, 182); denim(g, 42, 0, 28, 84); denim(g, 186, 0, 28, 84);
        dashed(g, [[56, 80], [200, 80], [200, 256]], "#F0B04A", 3); dashed(g, [[56, 80], [56, 256]], "#F0B04A", 3);
        g.strokeStyle = "rgba(0,0,0,.35)"; g.lineWidth = 2; g.strokeRect(88, 118, 80, 62); dashed(g, [[92, 122], [164, 122], [164, 176], [92, 176], [92, 122]], "#F0B04A", 2, [5, 4]);
        btn(g, 58, 88, 11, "#D8A440"); btn(g, 198, 88, 11, "#D8A440");
      }),
      side: ctex(S, S, (g, w, h) => { base(g, w, h); denim(g, 0, 92, w, h - 92); dashed(g, [[0, 98], [w, 98]], "#F0B04A", 3); }),
      arm: arm(0.82, base),
    };
  } else if (kind === "hoodie") {
    const base = (g, w, h) => { g.fillStyle = C.coral; g.fillRect(0, 0, w, h); speck(g, w, h, 0.1, 5, 3000); for (let y = 0; y < h; y += 6) { g.fillStyle = "rgba(0,0,0,.035)"; g.fillRect(0, y, w, 2); } };
    out = {
      front: ctex(S, S, (g, w, h) => {
        base(g, w, h); g.fillStyle = "#C93A55"; g.beginPath(); g.ellipse(w / 2, -8, 96, 44, 0, 0, 7); g.fill();
        g.strokeStyle = C.cream; g.lineWidth = 6; g.lineCap = "round"; g.beginPath(); g.moveTo(110, 30); g.lineTo(104, 116); g.moveTo(146, 30); g.lineTo(152, 116); g.stroke();
        g.fillStyle = "#D8D2C8"; g.fillRect(99, 112, 10, 16); g.fillRect(147, 112, 10, 16);
        g.fillStyle = "#D9405C"; g.beginPath(); g.moveTo(52, 256); g.lineTo(72, 172); g.lineTo(184, 172); g.lineTo(204, 256); g.closePath(); g.fill();
        dashed(g, [[56, 252], [75, 176], [181, 176], [200, 252]], "rgba(255,248,242,.6)", 2, [5, 4]);
        // Coral Corp chest badge
        const bx = 186, by = 82; g.fillStyle = C.navy1; g.beginPath(); g.arc(bx, by, 25, 0, 7); g.fill(); g.strokeStyle = C.cyan; g.lineWidth = 4; g.stroke();
        g.strokeStyle = C.cream; g.lineWidth = 4; g.lineCap = "round"; g.beginPath();
        g.moveTo(bx, by + 16); g.lineTo(bx, by - 4); g.moveTo(bx, by + 6); g.lineTo(bx - 10, by - 6); g.lineTo(bx - 10, by - 14); g.moveTo(bx, by); g.lineTo(bx + 10, by - 10); g.moveTo(bx, by - 4); g.lineTo(bx, by - 16); g.stroke();
      }),
      side: ctex(S, S, base), arm: arm(0.8, base, "#C93A55"),
    };
  } else if (kind === "suspenders") {
    const base = (g, w, h) => { g.fillStyle = "#3E8E4E"; g.fillRect(0, 0, w, h); speck(g, w, h, 0.1, 6, 2500); };
    out = {
      front: ctex(S, S, (g, w, h) => {
        base(g, w, h); collar(g, w, "#2C6A39"); g.fillStyle = "rgba(0,0,0,.18)"; g.fillRect(w / 2 - 5, 40, 10, h); for (let y = 70; y < h; y += 52) btn(g, w / 2, y, 7, "#E8E0CC");
        for (const x of [58, 172]) { g.fillStyle = "#6B3E1F"; g.fillRect(x, 0, 26, h); dashed(g, [[x + 4, 0], [x + 4, h]], "#C8955A", 2, [5, 4]); dashed(g, [[x + 22, 0], [x + 22, h]], "#C8955A", 2, [5, 4]); g.fillStyle = "#C9CED8"; g.fillRect(x - 3, 196, 32, 22); g.fillStyle = "#8A919E"; g.fillRect(x + 3, 202, 20, 10); }
      }),
      side: ctex(S, S, (g, w, h) => { base(g, w, h); g.fillStyle = "#6B3E1F"; g.fillRect(100, 0, 26, h); }),
      arm: arm(0.46, base, "#2C6A39"),
    };
  } else { // polo (delivery driver)
    const base = (g, w, h) => { g.fillStyle = "#D9412F"; g.fillRect(0, 0, w, h); speck(g, w, h, 0.1, 7, 2500); };
    out = {
      front: ctex(S, S, (g, w, h) => {
        base(g, w, h); collar(g, w, C.cream); g.fillStyle = "rgba(0,0,0,.2)"; g.fillRect(w / 2 - 6, 40, 12, 60); btn(g, w / 2, 60, 6, C.cream); btn(g, w / 2, 86, 6, C.cream);
        g.fillStyle = C.tang; g.beginPath(); g.moveTo(170, 70); g.lineTo(208, 70); g.lineTo(189, 112); g.closePath(); g.fill(); g.fillStyle = "#B8282E"; for (const [x, y] of [[182, 80], [195, 82], [189, 95]]) { g.beginPath(); g.arc(x, y, 4, 0, 7); g.fill(); }
        g.fillStyle = "#E8C080"; g.fillRect(168, 64, 42, 8);
      }),
      side: ctex(S, S, base), arm: arm(0.42, base, C.cream),
    };
  }
  return (texCache[key] = out);
}
function legTex(kind) {
  if (texCache["leg" + kind]) return texCache["leg" + kind];
  const col = kind.includes("#") ? "#" + kind.split("#")[1] : { jeans: "#3C5F9A", khaki: "#C8A878", denim: "#2F5A8F", black: "#25272F" }[kind];
  return (texCache["leg" + kind] = ctex(256, 256, (g, w, h) => {
    g.fillStyle = col; g.fillRect(0, 0, w, h); speck(g, w, h, 0.14, 8, 2600);
    if (kind !== "khaki") for (let i = 0; i < w; i += 5) { g.fillStyle = "rgba(255,255,255,.05)"; g.fillRect(i, 0, 2, h); }
    dashed(g, [[14, 0], [14, h * 0.8]], kind === "khaki" ? "#8E7450" : "#E0A84A", 3); dashed(g, [[w - 14, 0], [w - 14, h * 0.8]], kind === "khaki" ? "#8E7450" : "#E0A84A", 3);
    g.fillStyle = "rgba(0,0,0,.25)"; g.fillRect(0, h * 0.74, w, 8); // cuff
    // white sneakers
    g.fillStyle = "#F4F4F0"; g.fillRect(0, h * 0.78, w, h * 0.22); g.fillStyle = "#B9BCC4"; g.fillRect(0, h * 0.93, w, h * 0.07);
    g.strokeStyle = "#9AA0AA"; g.lineWidth = 4; for (let i = 0; i < 3; i++) { g.beginPath(); g.moveTo(w / 2 - 26, h * 0.82 + i * 10); g.lineTo(w / 2 + 26, h * 0.82 + i * 10); g.stroke(); }
    g.fillStyle = C.coral; g.fillRect(w * 0.7, h * 0.85, 30, 10);
  }));
}

// ---------- faces (256x256, transparent, glossy eyes) ----------
function faceTex(mood, extra = "") {
  const key = "face" + mood + extra; if (texCache[key]) return texCache[key];
  return (texCache[key] = ctex(256, 256, (g, w, h) => {
    const ex = [86, 170], ey = 104, ink = "#1B1B2E";
    const eye = (x, y, rx, ry, rot = 0) => { g.save(); g.translate(x, y); g.rotate(rot); g.fillStyle = ink; g.beginPath(); g.ellipse(0, 0, rx, ry, 0, 0, 7); g.fill(); g.fillStyle = "#FFF"; g.beginPath(); g.arc(-rx * 0.32, -ry * 0.38, rx * 0.34, 0, 7); g.fill(); g.beginPath(); g.arc(rx * 0.3, ry * 0.28, rx * 0.16, 0, 7); g.fill(); g.restore(); };
    const brow = (pts, lw = 9) => { g.strokeStyle = "#3A2418"; g.lineWidth = lw; g.lineCap = "round"; g.beginPath(); g.moveTo(...pts[0]); g.lineTo(...pts[1]); g.stroke(); };
    // blush
    g.fillStyle = "rgba(255,110,130,.33)"; for (const x of [62, 194]) { g.beginPath(); g.ellipse(x, 150, 22, 13, 0, 0, 7); g.fill(); }
    g.strokeStyle = "#3A1A1A"; g.lineWidth = 8; g.lineCap = "round"; g.lineJoin = "round";
    const mouthFill = (path) => { g.fillStyle = "#6A1E2A"; g.beginPath(); path(); g.fill(); g.stroke(); };
    if (mood === "happy") {
      for (const x of ex) { g.strokeStyle = ink; g.lineWidth = 9; g.beginPath(); g.arc(x, ey + 10, 18, Math.PI * 1.1, Math.PI * 1.9); g.stroke(); }
      g.strokeStyle = "#3A1A1A"; g.lineWidth = 7; mouthFill(() => { g.moveTo(92, 164); g.quadraticCurveTo(128, 218, 164, 164); g.closePath(); });
      g.fillStyle = "#E86A7A"; g.beginPath(); g.ellipse(128, 186, 16, 9, 0, 0, 7); g.fill();
    } else if (mood === "smirk") {
      eye(ex[0], ey, 16, 22); eye(ex[1], ey + 2, 16, 18);
      g.fillStyle = "rgba(255,208,168,1)"; g.fillRect(ex[1] - 20, ey - 24, 40, 12); // half lid
      brow([[66, 74], [104, 70]]); brow([[150, 66], [190, 74]]);
      g.beginPath(); g.moveTo(98, 170); g.quadraticCurveTo(132, 178, 166, 154); g.stroke();
    } else if (mood === "worried") {
      eye(ex[0], ey, 16, 22); eye(ex[1], ey, 16, 22);
      brow([[66, 78], [104, 66]]); brow([[152, 66], [190, 78]]);
      g.beginPath(); g.moveTo(100, 176); g.quadraticCurveTo(114, 164, 128, 174); g.quadraticCurveTo(142, 184, 156, 172); g.stroke();
    } else if (mood === "crying") {
      for (const x of ex) { const gr = g.createLinearGradient(0, ey, 0, 250); gr.addColorStop(0, "rgba(110,200,255,.85)"); gr.addColorStop(1, "rgba(110,200,255,.05)"); g.fillStyle = gr; g.beginPath(); g.moveTo(x - 9, ey + 14); g.quadraticCurveTo(x - 14, 190, x - 6, 250); g.lineTo(x + 8, 250); g.quadraticCurveTo(x + 12, 190, x + 9, ey + 14); g.fill(); }
      for (const x of ex) { g.strokeStyle = ink; g.lineWidth = 9; g.beginPath(); g.arc(x, ey + 2, 16, Math.PI * 0.1, Math.PI * 0.9); g.stroke(); }
      brow([[66, 80], [104, 66]]); brow([[152, 66], [190, 80]]);
      g.strokeStyle = "#3A1A1A"; g.lineWidth = 7; mouthFill(() => { g.moveTo(96, 186); g.quadraticCurveTo(112, 158, 128, 166); g.quadraticCurveTo(144, 158, 160, 186); g.quadraticCurveTo(128, 176, 96, 186); });
    } else if (mood === "locked_in") {
      eye(ex[0], ey + 4, 15, 15); eye(ex[1], ey + 4, 15, 15);
      brow([[64, 72], [106, 88]], 11); brow([[150, 88], [192, 72]], 11);
      g.beginPath(); g.moveTo(106, 170); g.lineTo(150, 168); g.stroke();
    } else if (mood === "shocked") {
      eye(ex[0], ey, 19, 27); eye(ex[1], ey, 19, 27);
      brow([[66, 60], [104, 56]]); brow([[152, 56], [190, 60]]);
      g.strokeStyle = "#3A1A1A"; g.lineWidth = 7; mouthFill(() => g.ellipse(128, 178, 18, 24, 0, 0, 7));
    } else { // neutral
      eye(ex[0], ey, 16, 22); eye(ex[1], ey, 16, 22);
      g.beginPath(); g.moveTo(104, 168); g.quadraticCurveTo(128, 182, 152, 168); g.stroke();
    }
    if (extra.includes("glasses")) { g.strokeStyle = "#2A2230"; g.lineWidth = 7; for (const x of [86, 170]) { g.beginPath(); g.roundRect(x - 30, 78, 60, 52, 14); g.stroke(); } g.beginPath(); g.moveTo(116, 98); g.lineTo(140, 98); g.stroke(); g.fillStyle = "rgba(255,255,255,.18)"; for (const x of [86, 170]) g.fillRect(x - 24, 84, 18, 40); }
    if (extra.includes("stache")) { g.fillStyle = "#4A2E1A"; g.beginPath(); g.moveTo(128, 150); g.bezierCurveTo(108, 138, 76, 146, 70, 166); g.bezierCurveTo(90, 158, 110, 166, 128, 160); g.bezierCurveTo(146, 166, 166, 158, 186, 166); g.bezierCurveTo(180, 146, 148, 138, 128, 150); g.fill(); }
  }));
}


// ---------- more clothing: tees, mom's apron, teacher's cardigan, mayor's suit ----------
function shade(hex, k) { const c = new THREE.Color(hex); c.multiplyScalar(k); return "#" + c.getHexString(); }
function star(g, x, y, r, n = 5, inner = 0.45) { g.beginPath(); for (let i = 0; i < n * 2; i++) { const a = -Math.PI / 2 + (i * Math.PI) / n, rr = i % 2 ? r * inner : r; g.lineTo(x + Math.cos(a) * rr, y + Math.sin(a) * rr); } g.closePath(); }
function heart(g, x, y, s) { g.beginPath(); g.moveTo(x, y + s * 0.9); g.bezierCurveTo(x - s * 1.3, y, x - s * 0.7, y - s * 0.9, x, y - s * 0.3); g.bezierCurveTo(x + s * 0.7, y - s * 0.9, x + s * 1.3, y, x, y + s * 0.9); g.closePath(); }
function shirtTex2(kind, skin) {
  const S = 256;
  const arm = (sleeveEnd, draw, cuff) => ctex(S, S, (g, w, h) => { draw(g, w, h); if (cuff) { g.fillStyle = cuff; g.fillRect(0, h * sleeveEnd - 16, w, 16); } g.fillStyle = skin; g.fillRect(0, h * sleeveEnd, w, h); speck(g, w, h * sleeveEnd, 0.06, 9, 300); g.fillStyle = "rgba(0,0,0,.18)"; g.fillRect(0, h * sleeveEnd, w, 4); });
  if (kind.startsWith("tee") || kind.startsWith("stripe")) {
    const col = "#" + kind.split("#")[1], dk = shade(col, 0.55), striped = kind.startsWith("stripe"), pick = parseInt(col.slice(1), 16) % 4;
    const base = (g, w, h) => { g.fillStyle = col; g.fillRect(0, 0, w, h); if (striped) { g.fillStyle = "#FFF8F2"; for (let y = 12; y < h; y += 46) g.fillRect(0, y, w, 18); } speck(g, w, h, 0.08, 11, 2000); };
    return {
      front: ctex(S, S, (g, w, h) => {
        base(g, w, h); g.fillStyle = dk; g.beginPath(); g.ellipse(w / 2, -6, 64, 36, 0, 0, 7); g.fill(); g.fillStyle = skin; g.beginPath(); g.ellipse(w / 2, -14, 52, 28, 0, 0, 7); g.fill();
        if (!striped) {
          g.lineWidth = 7; g.strokeStyle = C.ink; g.fillStyle = C.cream; g.lineJoin = "round";
          if (pick === 0) { star(g, w / 2, 140, 54); g.stroke(); g.fill(); }
          else if (pick === 1) { heart(g, w / 2, 140, 46); g.stroke(); g.fill(); }
          else if (pick === 2) { g.font = "900 120px Montserrat"; g.textAlign = "center"; g.textBaseline = "middle"; g.strokeText("7", w / 2, 146); g.fillText("7", w / 2, 146); }
          else { g.beginPath(); g.moveTo(140, 70); g.lineTo(92, 150); g.lineTo(128, 150); g.lineTo(108, 214); g.lineTo(170, 120); g.lineTo(132, 120); g.lineTo(156, 70); g.closePath(); g.stroke(); g.fill(); }
        }
      }),
      side: ctex(S, S, base), arm: arm(0.42, base, dk),
    };
  }
  if (kind === "apron") {
    const base = (g, w, h) => { g.fillStyle = "#F2B84B"; g.fillRect(0, 0, w, h); const r = rng(14); for (let i = 0; i < 40; i++) { const x = r() * w, y = r() * h; g.fillStyle = "#FFF8F2"; for (let k = 0; k < 5; k++) { const a = (k / 5) * 7; g.beginPath(); g.arc(x + Math.cos(a) * 5, y + Math.sin(a) * 5, 4, 0, 7); g.fill(); } g.fillStyle = "#E2574C"; g.beginPath(); g.arc(x, y, 3, 0, 7); g.fill(); } };
    return {
      front: ctex(S, S, (g, w, h) => {
        base(g, w, h); g.fillStyle = skin; g.beginPath(); g.ellipse(w / 2, -10, 50, 30, 0, 0, 7); g.fill();
        g.fillStyle = "#FFF8F2"; g.fillRect(70, 30, 16, 60); g.fillRect(170, 30, 16, 60); g.beginPath(); g.roundRect(62, 80, 132, 190, 20); g.fill();
        g.strokeStyle = "#E2574C"; g.lineWidth = 4; g.beginPath(); g.roundRect(62, 80, 132, 190, 20); g.stroke();
        g.fillStyle = "#F4DCD0"; g.fillRect(92, 168, 72, 50); dashed(g, [[96, 172], [160, 172]], "#E2574C", 2, [5, 4]);
        g.fillStyle = "#E2574C"; heart(g, 128, 120, 18); g.fill(); g.fillStyle = "#D8CFC4"; g.fillRect(0, 150, 62, 12); g.fillRect(194, 150, 62, 12);
      }),
      side: ctex(S, S, (g, w, h) => { base(g, w, h); g.fillStyle = "#FFF8F2"; g.fillRect(0, 150, w, 12); }), arm: arm(0.42, base, "#E2574C"),
    };
  }
  if (kind === "cardigan") {
    const knit = (g, w, h) => { g.fillStyle = "#D9A13A"; g.fillRect(0, 0, w, h); for (let x = 0; x < w; x += 8) { g.fillStyle = "rgba(90,50,10,.16)"; g.fillRect(x, 0, 3, h); } speck(g, w, h, 0.08, 15, 2000); };
    return {
      front: ctex(S, S, (g, w, h) => {
        knit(g, w, h); g.fillStyle = "#F7F3EA"; g.beginPath(); g.moveTo(92, 0); g.lineTo(164, 0); g.lineTo(150, h); g.lineTo(106, h); g.closePath(); g.fill();
        collar(g, w, "#E6E0D2"); g.fillStyle = "#B8832A"; g.fillRect(88, 0, 10, h); g.fillRect(158, 0, 10, h);
        for (let y = 60; y < h; y += 50) { btn(g, 93, y, 7, "#6B3E1F"); }
        g.fillStyle = "rgba(90,50,10,.25)"; g.fillRect(26, 170, 52, 46); g.fillRect(178, 170, 52, 46);
        g.fillStyle = "#D63A3A"; g.beginPath(); g.arc(200, 74, 14, 0, 7); g.fill(); g.fillStyle = "#3E8E4E"; g.beginPath(); g.ellipse(206, 58, 8, 4, -0.5, 0, 7); g.fill(); // apple pin
      }),
      side: ctex(S, S, knit), arm: arm(0.86, knit, "#B8832A"),
    };
  }
  // suit (the mayor)
  const jacket = (g, w, h) => { g.fillStyle = "#232A3D"; g.fillRect(0, 0, w, h); speck(g, w, h, 0.08, 17, 2200); };
  return {
    front: ctex(S, S, (g, w, h) => {
      jacket(g, w, h); g.fillStyle = "#FFFFFF"; g.beginPath(); g.moveTo(84, 0); g.lineTo(172, 0); g.lineTo(128, 130); g.closePath(); g.fill();
      g.fillStyle = "#C8322A"; g.beginPath(); g.moveTo(118, 14); g.lineTo(138, 14); g.lineTo(144, 110); g.lineTo(128, 128); g.lineTo(112, 110); g.closePath(); g.fill();
      g.fillStyle = "#151A28"; g.beginPath(); g.moveTo(84, 0); g.lineTo(128, 130); g.lineTo(100, 130); g.lineTo(66, 0); g.closePath(); g.fill(); g.beginPath(); g.moveTo(172, 0); g.lineTo(128, 130); g.lineTo(156, 130); g.lineTo(190, 0); g.closePath(); g.fill();
      btn(g, 128, 160, 7, "#C9A04A"); btn(g, 128, 206, 7, "#C9A04A");
      if (kind === "richsuit") { g.fillStyle = "#FFD866"; g.beginPath(); g.arc(200, 70, 20, 0, 7); g.fill(); g.fillStyle = "#8A5A00"; g.font = "900 28px Montserrat"; g.textAlign = "center"; g.textBaseline = "middle"; g.fillText("$", 200, 72); } else {
      g.save(); g.translate(128, 128); g.rotate(-0.62); g.fillStyle = "#D7263D"; g.fillRect(-190, -26, 380, 52); g.fillStyle = "#FFD866"; g.fillRect(-190, -26, 380, 6); g.fillRect(-190, 20, 380, 6);
      g.font = "900 34px Montserrat"; g.textAlign = "center"; g.textBaseline = "middle"; g.fillStyle = "#FFF8F2"; g.fillText("MAYOR", -6, 2); g.restore();
      g.fillStyle = "#FFD866"; star(g, 200, 60, 16); g.fill(); }
    }),
    side: ctex(S, S, jacket), arm: arm(0.88, jacket, "#FFFFFF"),
  };
}

// ---------- sculpted hair (8 beveled extruded chunks, one material each so it can go rainbow) ----------
function roundRect(w, h, r) { const s = new THREE.Shape(), x = -w / 2, y = -h / 2; s.moveTo(x + r, y); s.lineTo(x + w - r, y); s.quadraticCurveTo(x + w, y, x + w, y + r); s.lineTo(x + w, y + h - r); s.quadraticCurveTo(x + w, y + h, x + w - r, y + h); s.lineTo(x + r, y + h); s.quadraticCurveTo(x, y + h, x, y + h - r); s.lineTo(x, y + r); s.quadraticCurveTo(x, y, x + r, y); return s; }
function ext(shape, depth, bev = 0.05) { const g = new THREE.ExtrudeGeometry(shape, { depth, bevelEnabled: true, bevelThickness: bev, bevelSize: bev, bevelSegments: 3, curveSegments: 8 }); g.center(); return g; }
function wedge(w, h) { const s = new THREE.Shape(); s.moveTo(-w / 2, h / 2); s.lineTo(w / 2, h / 2); s.lineTo(w * 0.32, -h / 2); s.lineTo(-w / 2, -h * 0.1); s.closePath(); return s; }
const HG = {};
function hg(k, make) { return HG[k] || (HG[k] = make()); }
function makeHair(head, color, st = {}) {
  const mats = [], b = st.bang || 1;
  const m = () => { const x = std({ color, roughness: 0.42, metalness: 0.05 }); mats.push(x); return x; };
  M(hg("cap", () => ext(roundRect(1.32, 1.2, 0.24), 0.2)), m(), [0, 1.3, -0.03], [-Math.PI / 2, 0, 0], head);
  M(hg("back" + !!st.long, () => ext(roundRect(1.34, st.long ? 1.1 : 0.82, 0.2), 0.22)), m(), [0, st.long ? 0.76 : 0.92, -0.6], null, head);
  for (const s of [-1, 1]) M(hg("side" + !!st.long, () => ext(roundRect(0.98, st.long ? 0.8 : 0.52, 0.14), 0.15)), m(), [s * 0.66, st.long ? 0.82 : 0.98, -0.1], [0, Math.PI / 2, 0], head);
  M(hg("bang1", () => ext(wedge(0.9, 0.42), 0.16, 0.04)), m(), [-0.16 * b, 1.12, 0.56], [0.12, 0, 0.3 * b], head);
  M(hg("bang2", () => ext(wedge(0.62, 0.32), 0.15, 0.04)), m(), [0.34 * b, 1.16, 0.55], [0.1, 0, 0.16 * b], head);
  M(hg("tuft1", () => ext(roundRect(0.36, 0.32, 0.1), 0.24)), m(), [-0.24, 1.47, -0.08], [0.3, 0.2, 0.35], head);
  M(hg("tuft2", () => ext(roundRect(0.3, 0.26, 0.1), 0.22)), m(), [0.2, 1.49, 0.06], [0.2, -0.5, -0.4], head);
  if (st.bun) M(hg("bun", () => ext(roundRect(0.64, 0.64, 0.3), 0.46)), m(), [0, 1.6, -0.46], [0.6, 0, 0], head);
  if (st.pony) M(hg("pony", () => ext(roundRect(0.42, 1.1, 0.2), 0.32)), m(), [0, 0.62, -0.84], [-0.22, 0, 0], head);
  if (st.spiky) for (const [x, z, rz] of [[-0.4, 0.1, 0.5], [0, 0.2, 0], [0.4, 0.1, -0.5], [0, -0.3, 0.1]]) M(hg("spike", () => { const s = new THREE.Shape(); s.moveTo(-0.22, 0); s.lineTo(0.22, 0); s.lineTo(0, 0.55); s.closePath(); return ext(s, 0.2, 0.04); }), m(), [x, 1.62, z], [0, 0, rz], head);
  return mats;
}
function makeCap(head, color) {
  const m = std({ color, roughness: 0.6 });
  M(ext(roundRect(1.36, 1.24, 0.3), 0.36), m, [0, 1.38, -0.02], [-Math.PI / 2, 0, 0], head);
  const brim = new THREE.Shape(); brim.absarc(0, 0, 0.62, 0, Math.PI, false); brim.closePath();
  M(ext(brim, 0.06, 0.03), m, [0, 1.22, 0.78], [-Math.PI / 2 + 0.12, 0, 0], head);
}
function makeTopHat(head) {
  const g = new THREE.Group(); g.position.set(0, 1.5, 0); head.add(g);
  const blk = std({ color: "#17181F", roughness: 0.32, metalness: 0.1 });
  M(new THREE.CylinderGeometry(0.98, 0.98, 0.08, 32), blk, [0, 0.04, 0], null, g);
  M(new THREE.CylinderGeometry(0.64, 0.68, 1.3, 32), blk, [0, 0.72, 0], null, g);
  M(new THREE.CylinderGeometry(0.69, 0.69, 0.24, 32), std({ color: "#C8322A", roughness: 0.5 }), [0, 0.22, 0], null, g);
  return g;
}

// ---------- R6-style character ----------
function makeChar(o) {
  const root = new THREE.Group();
  const st = shirtTex(o.shirt, o.skin), lt = legTex(o.pants);
  const side = std({ map: st.side, roughness: 0.85 }), front = std({ map: st.front, roughness: 0.85 });
  const torso = M(rb(2, 2, 1, 0.12), [side, side, side, side, front, side], [0, 3, 0], null, root);
  const legM = std({ map: lt, roughness: 0.9 });
  const legs = [-0.5, 0.5].map((x) => { const p = new THREE.Group(); p.position.set(x, 2, 0); root.add(p); M(rb(0.98, 2, 1, 0.1), legM, [0, -1, 0], null, p); return p; });
  const armM = std({ map: st.arm, roughness: 0.85 });
  const mkArm = (s) => { const p = new THREE.Group(); p.position.set(s * 1.5, 3.9, 0); root.add(p); M(rb(0.98, 2, 1, 0.1), armM, [0, -0.9, 0], null, p); return p; };
  const armLPiv = mkArm(-1), armRPiv = mkArm(1);
  const headGrp = new THREE.Group(); headGrp.position.set(0, 4.02, 0); root.add(headGrp);
  M(rb(1.25, 1.2, 1.15, 0.22, 4), std({ color: o.skin, roughness: 0.6 }), [0, 0.62, 0], null, headGrp);
  const extra = o.extra || "";
  const faceMat = new THREE.MeshStandardMaterial({ map: faceTex("neutral", extra), transparent: true, roughness: 0.5, depthWrite: false });
  const face = new THREE.Mesh(new THREE.PlaneGeometry(1.0, 1.0), faceMat); face.position.set(0, 0.6, 0.575 + 0.006); headGrp.add(face);
  const hairMats = o.cap ? [] : makeHair(headGrp, o.hair, o.hairStyle);
  if (o.cap) makeCap(headGrp, o.cap);
  const hat = o.hat ? makeTopHat(headGrp) : null;
  if (o.scale) root.scale.setScalar(o.scale);
  let mood = "neutral";
  const c = {
    root, torso, legs, armLPiv, armRPiv, headGrp, hat, hairMats, o,
    setFace(m) { if (m !== mood) { faceMat.map = faceTex(m, extra); faceMat.needsUpdate = true; mood = m; } },
    setHair(cols, glow = 0) { hairMats.forEach((mt, i) => { const cc = Array.isArray(cols) ? cols[i % cols.length] : cols; mt.color.set(cc); mt.emissive.set(cc); mt.emissiveIntensity = glow; }); },
    pose(p = {}) { this._posed = true; armLPiv.rotation.set(p.lx || 0, 0, p.lz || 0); armRPiv.rotation.set(p.rx || 0, 0, p.rz || 0); headGrp.rotation.set(p.hx || 0, p.hy || 0, p.hz || 0); legs[0].rotation.x = p.leg || 0; legs[1].rotation.x = -(p.leg || 0); },
    walk(t, sp = 9, ph = 0, amt = 0.6) { const s = Math.sin(t * sp + ph); legs[0].rotation.x = s * amt; legs[1].rotation.x = -s * amt; armLPiv.rotation.x = -s * amt * 0.8; armRPiv.rotation.x = s * amt * 0.8; root.position.y = Math.abs(Math.cos(t * sp + ph)) * 0.12; },
    clap(t, ph = 0) { const k = Math.sin(t * 16 + ph); armLPiv.rotation.set(-1.25, 0, -0.35 - 0.25 * k); armRPiv.rotation.set(-1.25, 0, 0.35 + 0.25 * k); },
    wave(t, ph = 0) { armRPiv.rotation.set(0, 0, 2.6 + Math.sin(t * 9 + ph) * 0.35); },
    at(x, y, z, ry) { root.position.set(x, y, z); if (ry !== undefined) root.rotation.y = ry; return c; },
  };
  c.setHair(o.hair || "#000");
  return c;
}
const idle = (c, t, ph = 0) => { const sw = Math.sin(t * 1.6 + ph) * 0.04; if (c._posed) { c._sway = 0; c._oldAcc = 0; } c.headGrp.rotation.z += sw - (c._sway || 0); c._sway = sw; c._oldAcc = (c._oldAcc || 0) + sw; c._posed = false; if (window.AUDIT && c.root.visible && c.root.parent && Math.abs(c._oldAcc) > 0.25) { const k = c.o && (c.o.shirt + '/' + c.o.hair); window.DRIFT[k] = window.DRIFT[k] || [t, t]; window.DRIFT[k][1] = t; } c.torso.scale.y = 1 + Math.sin(t * 2.2 + ph) * 0.01; };

// palette for the town's lie-coloured hair
const HC = { pink: "#FF5FAE", green: "#3FD45A", blue: "#3D9BFF", purple: "#9B5CFF", orange: "#FF8A2A", yellow: "#FFD93B", teal: "#22D3C2", red: "#FF4545", lilac: "#D78BFF", brown: "#7A4A26", black: "#1C1418", grey: "#9CA0AA" };
const RAINBOW = [HC.red, HC.orange, HC.yellow, HC.green, HC.blue, HC.purple, HC.pink, HC.teal];
const SKINS = ["#FFD0A8", "#F0B892", "#E9A97A", "#C98A5E", "#8E5A3C", "#6B4128", "#FFDCC0"];
const TEES = ["tee#3D9BFF", "tee#FF5472", "stripe#2E7D5B", "tee#FFB13D", "stripe#5B4BD6", "tee#22B8A8", "tee#E2574C", "stripe#D7263D", "tee#7A4FD6", "tee#4E9F3D", "stripe#1F6FBF", "tee#F25C9B"];
const PANTS = ["jeans", "khaki", "denim", "#3E4A5C", "#6B4A2E", "jeans", "#2E3A2E"];
function townie(i, hair, o = {}) {
  const r = rng(100 + i * 7);
  const st = { bang: r() < 0.5 ? -1 : 1, long: r() < 0.35, bun: r() < 0.12, pony: r() < 0.12, spiky: r() < 0.14 };
  return makeChar({ shirt: TEES[i % TEES.length], pants: PANTS[(i * 3) % PANTS.length], skin: SKINS[(i * 5) % SKINS.length], hair, hairStyle: st, ...o });
}
const CAST = {
  hero: { shirt: "hoodie", pants: "jeans", skin: "#FFD0A8", hair: HC.brown, hairStyle: { bang: 1 }, scale: 0.82 },
  mom: { shirt: "apron", pants: "#3E4A7C", skin: "#FFD0A8", hair: HC.lilac, hairStyle: { bang: -1, long: true, bun: true } },
  teacher: { shirt: "cardigan", pants: "#5A4A3A", skin: "#C98A5E", hair: HC.teal, hairStyle: { bang: 1, long: true, bun: true }, extra: "glasses" },
  mayor: { shirt: "suit", pants: "black", skin: "#F0B892", hair: HC.brown, hairStyle: { bang: -1 }, extra: "stache", hat: true, scale: 1.06 },
  // recurring cast for the reels
  max: { shirt: "tee#3FAE4A", pants: "khaki", skin: "#C98A5E", hair: HC.black, hairStyle: { bang: -1, spiky: true }, scale: 0.82 },
  goldbag: { shirt: "suit", pants: "black", skin: "#F0B892", hair: "#C9C9D0", hairStyle: { bang: -1 }, extra: "stache", hat: true, scale: 1.12 },
  guard: { shirt: "tee#1E2433", pants: "black", skin: "#8A5A3C", hair: HC.black, hairStyle: { bang: 0 }, extra: "glasses", scale: 1.1 },
  grandma: { shirt: "cardigan", pants: "#6A5A7A", skin: "#F2C9A8", hair: "#E8E8EE", hairStyle: { bang: -1, long: true, bun: true }, extra: "glasses", scale: 0.88 },
};

// ---------- shared props ----------
function Bag() {
  const items = new Map();
  return {
    add(key, geo, mat, pos, rot, scl, col) { if (!items.has(key)) items.set(key, { geo, mat, list: [] }); const m = new THREE.Matrix4().compose(V(...pos), new THREE.Quaternion().setFromEuler(new THREE.Euler(...(rot || [0, 0, 0]))), V(...(Array.isArray(scl) ? scl : [scl || 1, scl || 1, scl || 1]))); items.get(key).list.push([m, col || "#FFFFFF"]); },
    done(S, shadow = true) { for (const { geo, mat, list } of items.values()) { const im = new THREE.InstancedMesh(geo, mat, list.length); list.forEach(([m, c], i) => { im.setMatrixAt(i, m); im.setColorAt(i, new THREE.Color(c)); }); im.castShadow = shadow; im.receiveShadow = true; im.frustumCulled = false; S.add(im); } },
  };
}
const OAK = ctex(256, 256, (g, w, h) => { g.fillStyle = "#8A5A32"; g.fillRect(0, 0, w, h); const r = rng(4); for (let i = 0; i < 70; i++) { g.strokeStyle = r() < 0.5 ? `rgba(60,32,14,${0.2 + r() * 0.35})` : `rgba(190,130,80,${0.15 + r() * 0.3})`; g.lineWidth = 1 + r() * 3; g.beginPath(); let y = r() * h; g.moveTo(0, y); for (let x = 0; x <= w; x += 16) { y += (r() - 0.5) * 4; g.lineTo(x, y); } g.stroke(); } });
const PLANKS = ctex(256, 256, (g, w, h) => { const r = rng(5); for (let y = 0; y < h; y += 32) { const v = 0.85 + r() * 0.2; g.fillStyle = `rgb(${Math.round(176 * v)},${Math.round(124 * v)},${Math.round(80 * v)})`; g.fillRect(0, y, w, 32); g.fillStyle = "rgba(0,0,0,.35)"; g.fillRect(0, y + 29, w, 3); for (let x = (y / 32 % 2) * 80 + 30; x < w; x += 160) { g.fillRect(x, y, 3, 29); } } speck(g, w, h, 0.1, 6, 1500); }, [3, 1]);
const CLAP = ctex(256, 256, (g, w, h) => { for (let y = 0; y < h; y += 32) { const gr = g.createLinearGradient(0, y, 0, y + 32); gr.addColorStop(0, "#FFFFFF"); gr.addColorStop(0.82, "#E8E4DC"); gr.addColorStop(1, "#9A958C"); g.fillStyle = gr; g.fillRect(0, y, w, 32); g.fillStyle = "#8A857C"; for (let x = 20 + ((y / 32) % 2) * 60; x < w; x += 120) { g.beginPath(); g.arc(x, y + 6, 2.5, 0, 7); g.fill(); } } speck(g, w, h, 0.04, 7, 1200); }, [2, 3]);
const BRICK = ctex(256, 256, (g, w, h) => { g.fillStyle = "#D9CFC0"; g.fillRect(0, 0, w, h); const r = rng(8); for (let y = 0; y < h; y += 21) for (let x = ((y / 21) % 2) * -24; x < w; x += 48) { const v = 0.85 + r() * 0.3; g.fillStyle = `rgb(${Math.round(178 * v)},${Math.round(74 * v)},${Math.round(56 * v)})`; g.fillRect(x + 2, y + 2, 44, 17); } speck(g, w, h, 0.1, 9, 2500); }, [6, 3]);
const DOTT = ctex(32, 32, (g) => { const gr = g.createRadialGradient(16, 16, 0, 16, 16, 16); gr.addColorStop(0, "rgba(255,255,255,1)"); gr.addColorStop(1, "rgba(255,255,255,0)"); g.fillStyle = gr; g.fillRect(0, 0, 32, 32); });
const glassCache = {};
function glassTex(curtain, cracked) {
  const k = curtain + cracked; if (glassCache[k]) return glassCache[k];
  return (glassCache[k] = ctex(128, 160, (g, w, h) => {
    const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, "#D6EEFF"); gr.addColorStop(1, "#6E9CC8"); g.fillStyle = gr; g.fillRect(0, 0, w, h);
    g.fillStyle = "rgba(40,60,90,.35)"; g.fillRect(0, h * 0.55, w, h * 0.45);
    if (curtain) { g.fillStyle = curtain; g.beginPath(); g.moveTo(0, 0); g.lineTo(34, 0); g.quadraticCurveTo(20, 80, 30, h); g.lineTo(0, h); g.fill(); g.beginPath(); g.moveTo(w, 0); g.lineTo(w - 34, 0); g.quadraticCurveTo(w - 20, 80, w - 30, h); g.lineTo(w, h); g.fill(); }
    g.fillStyle = "rgba(255,255,255,.42)"; g.beginPath(); g.moveTo(20, h); g.lineTo(70, 0); g.lineTo(92, 0); g.lineTo(42, h); g.fill();
    if (cracked) { g.fillStyle = "#1A2236"; g.beginPath(); g.arc(70, 70, 15, 0, 7); g.fill(); g.strokeStyle = "#FFFFFF"; g.lineWidth = 2.5; const r = rng(3); for (let i = 0; i < 11; i++) { const a = (i / 11) * 7 + r() * 0.4; g.beginPath(); g.moveTo(70, 70); let x = 70, y = 70; for (let s = 0; s < 4; s++) { x += Math.cos(a + (r() - 0.5) * 0.6) * (12 + r() * 14); y += Math.sin(a + (r() - 0.5) * 0.6) * (12 + r() * 14); g.lineTo(x, y); } g.stroke(); } g.beginPath(); g.arc(70, 70, 30, 0, 7); g.stroke(); }
  }));
}
function signTex(lines, bg, fg, w = 512, h = 160, size = 86) {
  return ctex(w, h, (g) => { g.fillStyle = bg; g.fillRect(0, 0, w, h); g.strokeStyle = C.ink; g.lineWidth = 12; g.strokeRect(6, 6, w - 12, h - 12); g.textAlign = "center"; g.textBaseline = "middle"; g.font = `900 ${size}px Montserrat`; g.lineWidth = size * 0.16; g.lineJoin = "round"; lines.forEach((s, i) => { const y = h / 2 + (i - (lines.length - 1) / 2) * size * 1.05 + 4; g.strokeStyle = C.ink; g.strokeText(s, w / 2, y); g.fillStyle = fg; g.fillText(s, w / 2, y); }); });
}
function addWindow(grp, x, y, z, w, h, curtain, shutter, cracked = false) {
  const white = std({ color: "#F7F4EE", roughness: 0.5 });
  M(new THREE.PlaneGeometry(w, h), std({ map: glassTex(curtain, cracked), roughness: 0.12, metalness: 0.2 }), [x, y, z + 0.02], null, grp, false);
  for (const [dx, dy, fw, fh] of [[0, h / 2, w + 0.3, 0.18], [0, -h / 2, w + 0.3, 0.18], [-w / 2, 0, 0.18, h + 0.3], [w / 2, 0, 0.18, h + 0.3], [0, 0, 0.1, h], [0, 0, w, 0.1]]) M(new THREE.BoxGeometry(fw, fh, 0.12), white, [x + dx, y + dy, z + 0.06], null, grp, false);
  M(rb(w + 0.6, 0.16, 0.36, 0.04), white, [x, y - h / 2 - 0.14, z + 0.18], null, grp, false);
  if (shutter) { const sm = std({ color: shutter, roughness: 0.6 }); for (const s of [-1, 1]) M(rb(0.5, h + 0.2, 0.08, 0.03), sm, [x + s * (w / 2 + 0.42), y, z + 0.05], null, grp, false); }
}
function keyLight(S, color, intensity, pos, target, span = 16, size = 1024) {
  const l = new THREE.DirectionalLight(color, intensity); l.position.set(...pos); l.target.position.set(...target);
  l.castShadow = true; l.shadow.mapSize.set(size, size); l.shadow.bias = -0.002; l.shadow.normalBias = 0.03;
  const c = l.shadow.camera; c.left = -span; c.right = span; c.top = span; c.bottom = -span; c.near = 1; c.far = 120;
  S.add(l); S.add(l.target); return l;
}
function follow(sun, tgt, off = [16, 30, 18]) { sun.position.set(tgt.x + off[0], tgt.y + off[1], tgt.z + off[2]); sun.target.position.copy(tgt); }
const SKY = ctex(16, 512, (g, w, h) => { const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, "#3F8FE0"); gr.addColorStop(0.55, "#8CC4F2"); gr.addColorStop(1, "#DDEFFA"); g.fillStyle = gr; g.fillRect(0, 0, w, h); });
const CLOUD = ctex(256, 128, (g, w, h) => { const r = rng(2); for (let i = 0; i < 22; i++) { const x = 40 + r() * 176, y = 70 + (r() - 0.5) * 30 - Math.sin((x / w) * Math.PI) * 26, rad = 18 + r() * 26; const gr = g.createRadialGradient(x, y, 0, x, y, rad); gr.addColorStop(0, "rgba(255,255,255,.95)"); gr.addColorStop(0.7, "rgba(255,255,255,.8)"); gr.addColorStop(1, "rgba(255,255,255,0)"); g.fillStyle = gr; g.beginPath(); g.arc(x, y, rad, 0, 7); g.fill(); } });
function daySky(S, fogDensity = 0.0075, seed = 1) {
  S.background = SKY; S.fog = new THREE.FogExp2("#CDE6F6", fogDensity);
  S.add(new THREE.HemisphereLight("#CFE8FF", "#7A9A5A", 1.25));
  const r = rng(seed);
  for (let i = 0; i < 9; i++) { const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: CLOUD, fog: false, transparent: true, depthWrite: false })); const s = 40 + r() * 40; sp.scale.set(s, s * 0.45, 1); const a = (r() - 0.5) * 2.4; sp.position.set(Math.sin(a) * 190, 55 + r() * 50, -Math.cos(a) * 190); S.add(sp); }
  const hillM = std({ color: "#6FAE5A", roughness: 1, flatShading: true });
  for (let i = 0; i < 7; i++) { const a = (i / 7 - 0.5) * 2.6 + (r() - 0.5) * 0.2; M(new THREE.SphereGeometry(40 + r() * 25, 14, 8), hillM, [Math.sin(a) * 160, -24 - r() * 8, -Math.cos(a) * 160], null, S, false).scale.y = 0.6; }
}
const GRASS = ctex(256, 256, (g, w, h) => { for (let x = 0; x < w; x += 32) { g.fillStyle = (x / 32) % 2 ? "#6DBA4E" : "#62AE45"; g.fillRect(x, 0, 32, h); } const r = rng(6); for (let i = 0; i < 2600; i++) { g.fillStyle = r() < 0.5 ? "rgba(30,80,20,.25)" : "rgba(200,240,150,.25)"; g.fillRect(r() * w, r() * h, 2, 5); } }, [30, 30]);
function ground(S, size = 400) { M(new THREE.PlaneGeometry(size, size), std({ map: GRASS, roughness: 1 }), [0, 0, -size / 4], [-Math.PI / 2, 0, 0], S, false).receiveShadow = true; }
function addTree(bag, x, z, s = 1, seed = 1, pine = false) {
  const r = rng(seed);
  bag.add("trunk", hg("trunkG", () => new THREE.CylinderGeometry(0.32, 0.45, 1, 8)), hg("trunkM", () => std({ color: "#7A5233", roughness: 0.9 })), [x, 1.6 * s, z], null, [s, 3.2 * s, s]);
  if (pine) { for (let k = 0; k < 3; k++) bag.add("cone", hg("coneG", () => new THREE.ConeGeometry(1, 1, 9)), hg("leafM", () => std({ color: "#FFFFFF", roughness: 0.8, flatShading: true })), [x, (3.2 + k * 1.8) * s, z], [0, r() * 3, 0], [(2.6 - k * 0.6) * s, 2.6 * s, (2.6 - k * 0.6) * s], ["#2F7A44", "#3A8A4E", "#2A6E3E"][k]); return; }
  const greens = ["#4FA34A", "#5DB552", "#3E9142", "#6BC25A"];
  for (let k = 0; k < 5; k++) { const a = r() * 7, d = k ? 1.1 * s : 0; bag.add("blob", hg("blobG", () => new THREE.IcosahedronGeometry(1, 1)), hg("leafM", () => std({ color: "#FFFFFF", roughness: 0.8, flatShading: true })), [x + Math.cos(a) * d, (4.6 + (k ? r() * 1.2 : 0.8)) * s, z + Math.sin(a) * d], [r(), r(), r()], (1.5 + r() * 0.6) * s, greens[(k + seed) % 4]); }
}
const PICKET = (() => { const s = new THREE.Shape(); s.moveTo(-0.11, 0); s.lineTo(0.11, 0); s.lineTo(0.11, 1.25); s.lineTo(0, 1.45); s.lineTo(-0.11, 1.25); s.closePath(); return new THREE.ExtrudeGeometry(s, { depth: 0.07, bevelEnabled: false }); })();
function addFence(bag, x0, z0, x1, z1, col = "#FFFFFF") {
  const len = Math.hypot(x1 - x0, z1 - z0), ry = Math.atan2(x1 - x0, z1 - z0) - Math.PI / 2, n = Math.floor(len / 0.5);
  const wm = hg("fenceM", () => std({ color: "#FFFFFF", roughness: 0.6 }));
  for (let i = 0; i <= n; i++) { const k = i / n; bag.add("picket", PICKET, wm, [mix(x0, x1, k), 0, mix(z0, z1, k)], [0, ry, 0], 1, col); }
  for (const y of [0.4, 1.0]) bag.add("rail", hg("railG", () => new THREE.BoxGeometry(1, 0.12, 0.06)), wm, [(x0 + x1) / 2, y, (z0 + z1) / 2 - 0.06 * Math.cos(ry)], [0, ry, 0], [len, 1, 1], col);
}
function addLamp(S, x, z, ry = 0) {
  const pm = hg("lampM", () => std({ color: "#2E4A3A", roughness: 0.5, metalness: 0.5 }));
  const g = new THREE.Group(); g.position.set(x, 0, z); g.rotation.y = ry; S.add(g);
  M(new THREE.CylinderGeometry(0.28, 0.36, 0.5, 10), pm, [0, 0.25, 0], null, g); M(new THREE.CylinderGeometry(0.12, 0.14, 7.2, 10), pm, [0, 3.8, 0], null, g);
  M(rb(0.2, 0.2, 1.4, 0.05), pm, [0, 7.3, 0.6], null, g); M(new THREE.CylinderGeometry(0.2, 0.55, 0.5, 12), pm, [0, 7.15, 1.25], null, g);
  M(new THREE.SphereGeometry(0.24, 12, 8), basic("#FFF4D6"), [0, 6.92, 1.25], null, g, false);
}
function addMailbox(S, x, z, ry, col) {
  const g = new THREE.Group(); g.position.set(x, 0, z); g.rotation.y = ry; S.add(g);
  M(rb(0.2, 2.6, 0.2, 0.04), std({ color: "#F7F4EE" }), [0, 1.3, 0], null, g);
  M(rb(0.7, 0.62, 1.2, 0.2), std({ color: col, roughness: 0.4, metalness: 0.3 }), [0, 2.85, 0], null, g);
  M(rb(0.06, 0.5, 0.14, 0.02), std({ color: "#E03030" }), [0.4, 3.05, -0.3], null, g);
}
function addCar(S, x, z, ry, col) {
  const g = new THREE.Group(); g.position.set(x, 0, z); g.rotation.y = ry; S.add(g);
  const paint = std({ color: col, roughness: 0.25, metalness: 0.35 }), glass = std({ color: "#2A3E5A", roughness: 0.08, metalness: 0.6 }), tyre = std({ color: "#1A1A1E", roughness: 0.8 }), chrome = std({ color: "#D8DDE6", metalness: 0.9, roughness: 0.2 });
  M(rb(2.3, 1.15, 4.6, 0.35), paint, [0, 1.0, 0], null, g); M(rb(2.0, 0.95, 2.4, 0.3), paint, [0, 1.95, -0.2], null, g);
  M(rb(2.06, 0.7, 2.2, 0.22), glass, [0, 2.0, -0.2], null, g);
  for (const [wx, wz] of [[-1.1, 1.45], [1.1, 1.45], [-1.1, -1.45], [1.1, -1.45]]) { M(new THREE.CylinderGeometry(0.5, 0.5, 0.36, 18), tyre, [wx, 0.5, wz], [0, 0, Math.PI / 2], g); M(new THREE.CylinderGeometry(0.26, 0.26, 0.38, 14), chrome, [wx, 0.5, wz], [0, 0, Math.PI / 2], g); }
  for (const s of [-0.7, 0.7]) M(new THREE.SphereGeometry(0.16, 10, 8), basic("#FFF6D8"), [s, 1.1, 2.3], null, g, false);
  M(rb(2.32, 0.2, 0.2, 0.05), chrome, [0, 0.62, 2.3], null, g); M(rb(2.32, 0.2, 0.2, 0.05), chrome, [0, 0.62, -2.3], null, g);
}
function addHouse(S, bag, x, z, ry, o) {
  const g = new THREE.Group(); g.position.set(x, 0, z); g.rotation.y = ry; S.add(g);
  const W2 = 8.4, H2 = 6.6, D2 = 7.2, GH = 3.3;
  const sid = std({ map: CLAP, bumpMap: CLAP, bumpScale: 1, color: o.col, roughness: 0.75 });
  M(rb(W2, H2, D2, 0.06), sid, [0, H2 / 2 + 0.3, 0], null, g);
  M(rb(W2 + 0.3, 0.5, D2 + 0.3, 0.05), std({ color: "#B9B2A6", roughness: 0.9 }), [0, 0.25, 0], null, g);
  const tri = new THREE.Shape(); tri.moveTo(-W2 / 2, 0); tri.lineTo(W2 / 2, 0); tri.lineTo(0, GH); tri.closePath();
  const gab = new THREE.Mesh(new THREE.ExtrudeGeometry(tri, { depth: D2 - 0.2, bevelEnabled: false }), sid); gab.position.set(0, H2 + 0.3, -(D2 - 0.2) / 2); gab.castShadow = gab.receiveShadow = true; g.add(gab);
  const roofM = std({ color: o.roof, roughness: 0.7 }), sl = Math.hypot(W2 / 2, GH) + 0.9, ang = Math.atan2(GH, W2 / 2);
  for (const s of [-1, 1]) M(rb(sl, 0.32, D2 + 1.2, 0.06), roofM, [s * (W2 / 4 + 0.1), H2 + 0.3 + GH / 2 + 0.2, 0], [0, 0, -s * ang], g);
  M(rb(0.9, 2.6, 0.9, 0.05), std({ map: BRICK, roughness: 0.9 }), [W2 / 2 - 1.8, H2 + GH + 0.6, -1.2], null, g);
  const fz = D2 / 2;
  addWindow(g, -2.1, 5.0, fz, 1.6, 1.8, o.curtain, o.shutter); addWindow(g, 2.1, 5.0, fz, 1.6, 1.8, o.curtain, o.shutter); addWindow(g, -2.1, 2.3, fz, 1.6, 1.8, o.curtain, o.shutter);
  M(new THREE.CircleGeometry(0.55, 20), std({ map: glassTex("", false), roughness: 0.1 }), [0, H2 + 1.4, fz + 0.03], null, g, false);
  M(new THREE.TorusGeometry(0.58, 0.09, 8, 24), std({ color: "#F7F4EE" }), [0, H2 + 1.4, fz + 0.06], null, g, false);
  const white = std({ color: "#F7F4EE", roughness: 0.5 });
  M(rb(1.7, 3.3, 0.18, 0.05), std({ color: o.door, roughness: 0.45 }), [2.0, 2.05, fz + 0.05], null, g);
  for (const y of [1.3, 2.75]) M(rb(1.1, 1.0, 0.06, 0.03), std({ color: shade(o.door, 0.8), roughness: 0.45 }), [2.0, y, fz + 0.16], null, g, false);
  M(new THREE.SphereGeometry(0.1, 10, 8), std({ color: "#D4AA4E", metalness: 0.9, roughness: 0.25 }), [2.6, 2.0, fz + 0.2], null, g, false);
  for (const [dx, dy, fw, fh] of [[-0.95, 0, 0.2, 3.6], [0.95, 0, 0.2, 3.6], [0, 1.75, 2.1, 0.22]]) M(new THREE.BoxGeometry(fw, fh, 0.2), white, [2.0 + dx, 2.0 + dy, fz + 0.08], null, g, false);
  M(rb(2.8, 0.18, 1.3, 0.04), white, [2.0, 4.15, fz + 0.6], [0.15, 0, 0], g);
  M(rb(2.4, 0.3, 1.2, 0.04), std({ color: "#A8A49C", roughness: 0.9 }), [2.0, 0.15, fz + 0.6], null, g);
  // flower box + flowers under the lower window
  M(rb(2.0, 0.4, 0.45, 0.05), std({ color: "#8A5A32", roughness: 0.8 }), [-2.1, 1.12, fz + 0.3], null, g);
  const fl = [HC.red, HC.yellow, HC.pink, "#FFFFFF", HC.purple], r = rng(o.seed || 1);
  const wp = new THREE.Vector3();
  for (let i = 0; i < 7; i++) { wp.set(-2.9 + i * 0.27, 1.42, fz + 0.32).applyAxisAngle(V(0, 1, 0), ry).add(V(x, 0, z)); bag.add("flower", hg("flG", () => new THREE.IcosahedronGeometry(0.17, 0)), hg("flM", () => std({ color: "#FFFFFF", roughness: 0.6 })), [wp.x, wp.y, wp.z], [r(), r(), r()], 1, fl[Math.floor(r() * fl.length)]); }
  // front bushes
  for (const sx of [-3.3, -0.6, 4.0]) { wp.set(sx, 0.6, fz + 0.9).applyAxisAngle(V(0, 1, 0), ry).add(V(x, 0, z)); bag.add("bush", hg("bushG", () => new THREE.IcosahedronGeometry(1, 1)), hg("leafM", () => std({ color: "#FFFFFF", roughness: 0.8, flatShading: true })), [wp.x, wp.y, wp.z], [r(), r(), r()], 0.85 + r() * 0.3, ["#3E9142", "#4FA34A"][i2(r)]); }
  return g;
}
function i2(r) { return r() < 0.5 ? 0 : 1; }

// ================= THE STREET (sunny suburb: 18 houses, lawns, fences, trees, lamps, cars, 24 townsfolk) =================
const HOUSE_COLS = ["#F7C6C6", "#C6E2F7", "#FFEFB0", "#CDEFD0", "#E2D0F7", "#FFD6AC", "#BDEDE6", "#F8F3EA", "#F7C6E4"];
const ROOFS = ["#C2453A", "#3A5A8A", "#5A3E2E", "#2E6A5A", "#7A3A6A", "#C27A2A", "#3E4A5C"];
const DOORS = ["#2F6FB0", "#C8322A", "#2E7D5B", "#F2B84B", "#6A3E9A", "#1E2433"];
const CURT = ["#FFB3C7", "#FFF1C2", "#BFE6FF", "#D9C2FF", "#FFFFFF"];
function sidewalkTex() { return ctex(256, 256, (g, w, h) => { g.fillStyle = "#D6D2CA"; g.fillRect(0, 0, w, h); speck(g, w, h, 0.1, 5, 2500); g.strokeStyle = "rgba(90,85,78,.45)"; g.lineWidth = 3; for (let y = 0; y < h; y += 64) { g.beginPath(); g.moveTo(0, y); g.lineTo(w, y); g.stroke(); } }, [1, 40]); }

function envStreet() {
  const S = new THREE.Scene(); daySky(S, 0.0062, 3); ground(S);
  const sun = keyLight(S, "#FFF1D8", 2.7, [16, 30, 8], [0, 0, -10], 24, 2048);
  const bag = Bag();
  const asphalt = ctex(256, 512, (g, w, h) => { g.fillStyle = "#50545D"; g.fillRect(0, 0, w, h); speck(g, w, h, 0.16, 3, 5000); g.fillStyle = "#FFD23F"; for (let y = 0; y < h; y += 128) { g.fillRect(w / 2 - 10, y, 8, 70); g.fillRect(w / 2 + 2, y, 8, 70); } g.fillStyle = "rgba(255,255,255,.85)"; g.fillRect(14, 0, 6, h); g.fillRect(w - 20, 0, 6, h); }, [1, 14]);
  M(new THREE.PlaneGeometry(10, 170), std({ map: asphalt, roughness: 0.85 }), [0, 0.02, -60], [-Math.PI / 2, 0, 0], S, false).receiveShadow = true;
  const sw = std({ map: sidewalkTex(), roughness: 0.9 });
  for (const s of [-1, 1]) { M(rb(3.4, 0.3, 170, 0.05), sw, [s * 6.7, 0.15, -60], null, S, false).receiveShadow = true; M(rb(0.3, 0.36, 170, 0.05), std({ color: "#BDB8AE" }), [s * 5.05, 0.18, -60], null, S, false); }
  const hs = [];
  for (const s of [-1, 1]) for (let i = 0; i < 9; i++) {
    const z = 12 - i * 12.5, k = i * 2 + (s > 0 ? 1 : 0), ry = s < 0 ? Math.PI / 2 : -Math.PI / 2;
    hs.push(addHouse(S, bag, s * 15.6, z, ry, { col: HOUSE_COLS[k % 9], roof: ROOFS[(k * 3) % 7], door: DOORS[k % 6], curtain: CURT[k % 5], shutter: k % 3 === 0 ? DOORS[(k + 2) % 6] : null, seed: k + 1 }));
    const dz = z + 2.0 * (s < 0 ? -1 : 1);
    M(rb(3.4, 0.2, 1.6, 0.04), sw, [s * 10.2, 0.1, dz], null, S, false);
    addFence(bag, s * 8.75, z + 6.2, s * 8.75, dz + 1.1); addFence(bag, s * 8.75, dz - 1.1, s * 8.75, z - 6.2);
    addMailbox(S, s * 8.2, dz + 1.6, s < 0 ? Math.PI / 2 : -Math.PI / 2, ["#2E4A7A", "#C8322A", "#2E7D5B", "#1E2433"][k % 4]);
    addTree(bag, s * 12.6, z - 6.25, 1.05 + (k % 3) * 0.12, k + 3);
    addTree(bag, s * (24 + (k % 3) * 3), z - 3, 1.3, k + 30, k % 2 === 0);
  }
  for (let z = 6; z > -100; z -= 20) for (const s of [-1, 1]) addLamp(S, s * 5.7, z + (s > 0 ? 10 : 0), s < 0 ? Math.PI / 2 : -Math.PI / 2);
  addCar(S, -3.7, -21, 0, "#E0483C"); addCar(S, 3.7, -6.5, Math.PI, "#3D86D9"); addCar(S, 3.7, -63, Math.PI, "#F2C23C"); addCar(S, -3.7, -76, 0, "#22B8A8");
  // the town hall closing the street
  const th = new THREE.Group(); th.position.set(0, 0, -116); S.add(th);
  const wM = std({ color: "#F6F1E6", roughness: 0.6 });
  M(rb(30, 11, 9, 0.1), wM, [0, 5.5, 0], null, th); M(rb(32, 1.0, 10, 0.08), std({ color: "#D9D2C4" }), [0, 11.4, 0], null, th);
  for (let i = -5; i <= 5; i++) M(new THREE.CylinderGeometry(0.5, 0.55, 9, 14), wM, [i * 2.6, 4.9, 5.2], null, th);
  M(rb(8, 7, 7, 0.08), wM, [0, 15.4, 0], null, th); M(new THREE.ConeGeometry(5.4, 6, 4), std({ color: "#2E6A5A", roughness: 0.6 }), [0, 21.9, 0], [0, Math.PI / 4, 0], th);
  const clockT = ctex(256, 256, (g, w, h) => { g.fillStyle = "#FFF8EA"; g.beginPath(); g.arc(128, 128, 120, 0, 7); g.fill(); g.lineWidth = 10; g.strokeStyle = C.ink; g.stroke(); for (let i = 0; i < 12; i++) { const a = (i / 12) * Math.PI * 2; g.fillStyle = C.ink; g.fillRect(128 + Math.sin(a) * 96 - 5, 128 - Math.cos(a) * 96 - 5, 10, 10); } g.lineCap = "round"; g.lineWidth = 12; g.beginPath(); g.moveTo(128, 128); g.lineTo(128, 56); g.moveTo(128, 128); g.lineTo(178, 140); g.stroke(); });
  M(new THREE.CircleGeometry(2.4, 32), basic("#FFFFFF", { map: clockT }), [0, 15.8, 3.53], null, th, false);
  M(new THREE.PlaneGeometry(14, 2.2), basic("#FFFFFF", { map: signTex(["TOWN HALL"], "#1E2433", "#FFD866", 768, 120, 70) }), [0, 10.0, 4.6], null, th, false);
  // a pond-side bench, a hydrant and flower planters for more street life
  const hyd = std({ color: "#E0483C", roughness: 0.4 });
  for (const [x, z] of [[5.6, -27], [-5.6, -47]]) { M(new THREE.CylinderGeometry(0.32, 0.38, 1.4, 14), hyd, [x, 0.7, z], null, S); M(new THREE.SphereGeometry(0.34, 14, 8), hyd, [x, 1.42, z], null, S); M(new THREE.CylinderGeometry(0.14, 0.14, 0.9, 10), hyd, [x, 1.0, z], [0, 0, Math.PI / 2], S); }
  bag.done(S);
  // a happy dog
  const dog = new THREE.Group(); S.add(dog); const fur = std({ color: "#C8894A", roughness: 0.8 }), dark = std({ color: "#5A3A22", roughness: 0.8 });
  M(rb(0.9, 0.8, 1.7, 0.2), fur, [0, 1.1, 0], null, dog); M(rb(0.8, 0.8, 0.8, 0.2), fur, [0, 1.75, 0.95], null, dog); M(rb(0.5, 0.36, 0.4, 0.12), std({ color: "#E8C49A" }), [0, 1.6, 1.42], null, dog);
  M(new THREE.SphereGeometry(0.1, 8, 6), basic("#111"), [0, 1.72, 1.64], null, dog); for (const s of [-1, 1]) { M(rb(0.18, 0.5, 0.3, 0.06), dark, [s * 0.42, 1.9, 0.85], null, dog); M(new THREE.SphereGeometry(0.08, 8, 6), basic("#111"), [s * 0.2, 1.95, 1.36], null, dog, false); }
  for (const [x, z] of [[-0.3, 0.6], [0.3, 0.6], [-0.3, -0.6], [0.3, -0.6]]) M(rb(0.24, 0.8, 0.24, 0.06), fur, [x, 0.4, z], null, dog);
  const dogTail = M(rb(0.14, 0.7, 0.14, 0.05), dark, [0, 1.5, -0.9], null, dog);
  return { S, sun, dog, dogTail };
}

function envKitchen() {
  const S = new THREE.Scene(); S.background = new THREE.Color("#E9DCC6"); S.fog = new THREE.FogExp2("#F2E6D2", 0.008);
  S.add(new THREE.HemisphereLight("#FFF4E0", "#9A8070", 1.15));
  const floorT = ctex(256, 256, (g, w, h) => { for (let i = 0; i < 4; i++) for (let j = 0; j < 4; j++) { g.fillStyle = (i + j) % 2 ? "#3A6A8A" : "#F3ECDF"; g.fillRect(i * 64, j * 64, 64, 64); } speck(g, w, h, 0.06, 2, 1500); }, [4, 3]);
  M(new THREE.PlaneGeometry(20, 16), std({ map: floorT, roughness: 0.4 }), [0, 0, 2], [-Math.PI / 2, 0, 0], S);
  const paper = ctex(256, 256, (g, w, h) => { for (let x = 0; x < w; x += 64) { g.fillStyle = "#F7E6C8"; g.fillRect(x, 0, 32, h); g.fillStyle = "#FBF3E4"; g.fillRect(x + 32, 0, 32, h); } const r = rng(4); for (let i = 0; i < 40; i++) { g.fillStyle = "rgba(226,87,76,.35)"; heart(g, r() * w, r() * h, 5); g.fill(); } }, [6, 3]);
  M(new THREE.PlaneGeometry(20, 11), std({ map: paper, roughness: 0.9 }), [0, 5.5, -4.2], null, S);
  for (const s of [-1, 1]) M(new THREE.PlaneGeometry(14, 11), std({ map: paper, roughness: 0.9 }), [s * 8.5, 5.5, 2], [0, -s * Math.PI / 2, 0], S);
  M(new THREE.PlaneGeometry(20, 14), std({ color: "#F4EEE4", roughness: 1 }), [0, 10.6, 2], [Math.PI / 2, 0, 0], S);
  M(rb(20, 0.5, 0.2, 0.05), std({ color: "#FFFFFF", roughness: 0.5 }), [0, 0.25, -4.1], null, S);
  const mint = std({ color: "#8FC9B8", roughness: 0.55 }), mintD = std({ color: "#7AB8A6", roughness: 0.55 }), brass = std({ color: "#C9A04A", metalness: 0.9, roughness: 0.25 });
  M(rb(13, 2.9, 1.4, 0.06), mint, [-1.5, 1.45, -3.45], null, S);
  for (let x = -7; x <= 4.5; x += 2.33) { M(rb(1.9, 2.2, 0.08, 0.04), mintD, [x, 1.5, -2.73], null, S); M(new THREE.SphereGeometry(0.09, 12, 8), brass, [x + 0.65, 2.3, -2.64], null, S); }
  M(rb(13.2, 0.26, 1.6, 0.05), std({ map: OAK, color: "#E8C090", roughness: 0.5 }), [-1.5, 3.02, -3.4], null, S);
  [["#FFFFFF", -6.6], ["#E2574C", -5.8], ["#3D7BC8", -5.1]].forEach(([col, x], i) => { const h = 1.0 - i * 0.18; M(new THREE.CylinderGeometry(0.34, 0.36, h, 24), std({ color: col, roughness: 0.3 }), [x, 3.15 + h / 2, -3.4], null, S); M(new THREE.CylinderGeometry(0.36, 0.36, 0.1, 24), std({ color: "#6B4A2E", roughness: 0.6 }), [x, 3.2 + h, -3.4], null, S); });
  // potted plant + utensil rail
  M(new THREE.CylinderGeometry(0.45, 0.35, 0.7, 16), std({ color: "#D9734A", roughness: 0.7 }), [3.6, 3.5, -3.4], null, S);
  for (let i = 0; i < 6; i++) M(new THREE.IcosahedronGeometry(0.42, 0), std({ color: "#4FA34A", roughness: 0.8, flatShading: true }), [3.6 + Math.cos(i) * 0.3, 4.1 + (i % 3) * 0.3, -3.4 + Math.sin(i) * 0.3], [i, i * 2, 0], S);
  M(new THREE.CylinderGeometry(0.04, 0.04, 4.4, 8), brass, [-1.6, 4.6, -3.95], [0, 0, Math.PI / 2], S);
  for (let i = 0; i < 5; i++) { const x = -3.4 + i * 0.9; M(rb(0.08, 1.0, 0.04, 0.02), std({ color: "#C0C6D0", metalness: 0.9, roughness: 0.25 }), [x, 4.0, -3.9], null, S); M(new THREE.SphereGeometry(0.18, 10, 8), std({ color: ["#C0C6D0", "#E2574C", "#3D7BC8", "#F2B84B", "#C0C6D0"][i], metalness: 0.4, roughness: 0.3 }), [x, 3.45, -3.9], null, S).scale.set(1, 0.6, 0.4); }
  // upper cabinets
  for (const x of [-5.6, 3.4]) { M(rb(3.8, 2.5, 0.9, 0.06), mint, [x, 7.3, -3.75], null, S); for (const dx of [-0.92, 0.92]) { M(rb(1.6, 2.0, 0.06, 0.03), mintD, [x + dx, 7.3, -3.28], null, S); M(new THREE.SphereGeometry(0.09, 12, 8), brass, [x + dx * 0.2, 6.6, -3.22], null, S); } }
  // sunny window over the sink with a tree outside
  const dayT = ctex(256, 256, (g, w, h) => { const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, "#5DA8EC"); gr.addColorStop(1, "#BFE2FA"); g.fillStyle = gr; g.fillRect(0, 0, w, h); g.fillStyle = "#FFFFFF"; for (const [x, y, r] of [[60, 60, 26], [90, 52, 30], [120, 62, 22]]) { g.beginPath(); g.arc(x, y, r, 0, 7); g.fill(); } g.fillStyle = "#6BBE55"; g.fillRect(0, 200, w, 56); g.fillStyle = "#7A5233"; g.fillRect(180, 120, 16, 90); g.fillStyle = "#4FA34A"; for (const [x, y, r] of [[188, 110, 44], [160, 130, 30], [214, 126, 32]]) { g.beginPath(); g.arc(x, y, r, 0, 7); g.fill(); } g.fillStyle = "#F7C6C6"; g.fillRect(20, 160, 70, 50); g.fillStyle = "#C2453A"; g.beginPath(); g.moveTo(14, 162); g.lineTo(55, 130); g.lineTo(96, 162); g.fill(); g.fillStyle = "rgba(255,255,255,.25)"; g.beginPath(); g.moveTo(30, h); g.lineTo(110, 0); g.lineTo(150, 0); g.lineTo(70, h); g.fill(); });
  M(new THREE.PlaneGeometry(3.2, 2.9), basic("#FFFFFF", { map: dayT }), [-1.5, 6.6, -4.14], null, S, false);
  const white = std({ color: "#FFFFFF", roughness: 0.5 });
  for (const [x, y, w, h] of [[0, 8.12, 3.6, 0.22], [0, 5.08, 3.6, 0.22], [-1.72, 6.6, 0.22, 3.25], [1.72, 6.6, 0.22, 3.25], [0, 6.6, 0.12, 3.0], [0, 6.6, 3.3, 0.12]]) M(rb(w, h, 0.14, 0.03), white, [x - 1.5, y, -4.05], null, S);
  // gingham curtains
  const ging = ctex(64, 64, (g, w, h) => { g.fillStyle = "#FFFFFF"; g.fillRect(0, 0, w, h); g.fillStyle = "rgba(226,87,76,.55)"; for (let i = 0; i < w; i += 16) { g.fillRect(i, 0, 8, h); g.fillRect(0, i, w, 8); } }, [3, 3]);
  for (const s of [-1, 1]) M(rb(0.9, 3.2, 0.1, 0.04), std({ map: ging, roughness: 0.9 }), [-1.5 + s * 2.15, 6.7, -3.95], null, S);
  const sunIn = keyLight(S, "#FFF2D8", 1.6, [-1.5, 9, -12], [0, 0, 2], 10); sunIn.castShadow = false;
  keyLight(S, "#FFF0DE", 1.9, [4, 10, 12], [0, 3, 0], 10);
  // fridge covered in drawings and magnets
  const fr = new THREE.Group(); fr.position.set(6.3, 0, -2.7); S.add(fr);
  M(rb(2.8, 6.6, 2.1, 0.22), std({ color: "#F4F6F8", roughness: 0.3, metalness: 0.1 }), [0, 3.3, 0], null, fr);
  M(new THREE.BoxGeometry(2.7, 0.05, 0.05), std({ color: "#C0C6D0" }), [0, 4.4, 1.06], null, fr, false);
  for (const y of [5.6, 2.6]) M(rb(0.14, 1.2, 0.18, 0.05), std({ color: "#C0C6D0", metalness: 0.9, roughness: 0.2 }), [-1.1, y, 1.12], null, fr);
  const draw = ctex(256, 320, (g, w, h) => { g.fillStyle = "#FFFFFF"; g.fillRect(0, 0, w, h); g.lineCap = "round"; g.lineWidth = 7; g.strokeStyle = "#3D7BC8"; g.beginPath(); g.arc(128, 110, 40, 0, 7); g.stroke(); g.fillStyle = "#7A4A26"; g.beginPath(); g.arc(128, 86, 42, Math.PI, 0); g.fill(); g.strokeStyle = "#E2574C"; g.beginPath(); g.moveTo(128, 150); g.lineTo(128, 240); g.moveTo(80, 180); g.lineTo(176, 180); g.moveTo(128, 240); g.lineTo(94, 296); g.moveTo(128, 240); g.lineTo(162, 296); g.stroke(); g.fillStyle = "#2A2230"; g.font = "900 40px Montserrat"; g.textAlign = "center"; g.fillText("ME :)", 128, 40); });
  M(new THREE.PlaneGeometry(1.0, 1.25), basic("#FFFFFF", { map: draw }), [0.3, 5.5, 1.08], [0, 0, 0.06], fr, false);
  M(new THREE.PlaneGeometry(0.9, 0.7), basic("#FFF1B8"), [0.2, 3.4, 1.08], [0, 0, -0.08], fr, false);
  for (const [x, y, c] of [[0.3, 6.1, HC.red], [0.6, 3.75, HC.blue], [-0.4, 3.0, HC.yellow], [0.9, 2.2, HC.green]]) M(new THREE.SphereGeometry(0.1, 10, 8), std({ color: c, roughness: 0.3 }), [x, y, 1.12], null, fr, false);
  // island: marble top, empty cookie plate with crumbs, milk
  M(rb(6.4, 2.8, 2.0, 0.1), std({ map: OAK, color: "#B8865E", roughness: 0.6 }), [-1.0, 1.4, 0.3], null, S);
  M(rb(6.8, 0.28, 2.5, 0.08), std({ color: "#F4F1EC", roughness: 0.2 }), [-1.0, 2.94, 0.3], null, S);
  M(new THREE.CylinderGeometry(0.75, 0.6, 0.08, 28), std({ color: "#FFFFFF", roughness: 0.2 }), [0.9, 3.12, 0.7], null, S);
  const crumbM = std({ color: "#B8823E", roughness: 0.8 }), r = rng(8);
  for (let i = 0; i < 12; i++) M(new THREE.BoxGeometry(0.07, 0.05, 0.07), crumbM, [0.9 + (r() - 0.5) * 1.0, 3.18, 0.7 + (r() - 0.5) * 1.0], [0, r() * 3, 0], S, false);
  M(new THREE.CylinderGeometry(0.22, 0.2, 0.7, 18), std({ color: "#FFFFFF", transparent: true, opacity: 0.92, roughness: 0.1 }), [-2.9, 3.43, 0.9], null, S);
  return { S };
}

function envSchool() {
  const S = new THREE.Scene(); daySky(S, 0.007, 7); ground(S);
  const sun = keyLight(S, "#FFF1D8", 2.6, [14, 28, 16], [0, 2, -6], 20, 2048);
  const bag = Bag();
  const rubber = ctex(256, 256, (g, w, h) => { g.fillStyle = "#C8584A"; g.fillRect(0, 0, w, h); speck(g, w, h, 0.25, 4, 6000); }, [4, 3]);
  M(new THREE.PlaneGeometry(34, 14), std({ map: rubber, roughness: 1 }), [0, 0.03, -3], [-Math.PI / 2, 0, 0], S, false).receiveShadow = true;
  // school building
  const sch = new THREE.Group(); sch.position.set(0, 0, -16); S.add(sch);
  M(rb(36, 11, 8, 0.08), std({ map: BRICK, roughness: 0.9 }), [0, 5.5, 0], null, sch);
  M(rb(37, 0.8, 9, 0.06), std({ color: "#F2EDE4" }), [0, 11.3, 0], null, sch); M(rb(36.6, 0.5, 8.4, 0.06), std({ color: "#F2EDE4" }), [0, 0.25, 0], null, sch);
  for (const y of [3.2, 8.0]) for (let i = 0; i < 8; i++) { const x = -15 + i * 4.3; if (y < 5 && Math.abs(x) < 3) continue; addWindow(sch, x, y, 4.0, 2.4, 2.4, y < 5 ? "#FFF1C2" : "#BFE6FF", null, y < 5 && i === 5); }
  M(rb(5.4, 5.0, 0.3, 0.05), std({ color: "#F2EDE4" }), [0, 2.7, 4.0], null, sch);
  for (const s of [-1, 1]) M(new THREE.PlaneGeometry(2.1, 4.0), std({ map: glassTex("", false), roughness: 0.1 }), [s * 1.1, 2.3, 4.17], null, sch, false);
  M(new THREE.BoxGeometry(0.16, 4.0, 0.2), std({ color: "#F2EDE4" }), [0, 2.3, 4.2], null, sch, false);
  for (let i = 0; i < 3; i++) M(rb(7 - i * 0.8, 0.3, 1.0, 0.04), std({ color: "#B9B2A6" }), [0, 0.15 + i * 0.3, 4.9 + (2 - i) * 0.8], null, sch);
  M(new THREE.PlaneGeometry(9, 1.8), basic("#FFFFFF", { map: signTex(["MAPLEWOOD SCHOOL"], "#1E2433", "#FFD866", 768, 150, 66) }), [0, 6.3, 4.06], null, sch, false);
  // flagpole
  M(new THREE.CylinderGeometry(0.1, 0.12, 14, 10), std({ color: "#D8DDE6", metalness: 0.8, roughness: 0.25 }), [12, 7, -9], null, S);
  const flagT = ctex(256, 160, (g, w, h) => { for (let i = 0; i < 5; i++) { g.fillStyle = RAINBOW[i]; g.fillRect(0, i * 32, w, 32); } });
  M(new THREE.PlaneGeometry(3.2, 2.0, 8, 1), std({ map: flagT, side: THREE.DoubleSide }), [13.65, 12.8, -9], null, S);
  // swing set (3 swings, 2 kids swinging)
  const steel = std({ color: "#3D86D9", metalness: 0.5, roughness: 0.35 }), chain = std({ color: "#B8BEC8", metalness: 0.9, roughness: 0.3 });
  const sx = -8.5, sz = -3.2;
  for (const s of [-1, 1]) for (const d of [-1, 1]) { const m = M(new THREE.CylinderGeometry(0.14, 0.14, 7.4, 10), steel, [sx + s * 5.2, 3.5, sz + d * 1.3], [d * 0.36, 0, 0], S); }
  M(new THREE.CylinderGeometry(0.17, 0.17, 10.8, 12), steel, [sx, 7.0, sz], [0, 0, Math.PI / 2], S);
  const swings = [-3.2, 0, 3.2].map((dx) => { const p = new THREE.Group(); p.position.set(sx + dx, 7.0, sz); S.add(p); for (const s of [-0.55, 0.55]) M(new THREE.CylinderGeometry(0.035, 0.035, 5.2, 6), chain, [s, -2.6, 0], null, p); M(rb(1.4, 0.14, 0.6, 0.05), std({ color: "#1E2433", roughness: 0.7 }), [0, -5.2, 0], null, p); return p; });
  // slide
  const slideG = new THREE.Group(); slideG.position.set(9.5, 0, -3.5); S.add(slideG);
  const yel = std({ color: "#FFD23F", roughness: 0.35 });
  for (const s of [-1, 1]) M(new THREE.CylinderGeometry(0.12, 0.12, 6.2, 8), std({ color: "#E0483C", metalness: 0.4, roughness: 0.4 }), [s * 0.8, 3.0, -2.0], [-0.12, 0, 0], slideG);
  for (let i = 0; i < 7; i++) M(new THREE.CylinderGeometry(0.07, 0.07, 1.6, 6), chain, [0, 0.6 + i * 0.75, -2.1 + i * 0.09], [0, 0, Math.PI / 2], slideG);
  M(rb(2.4, 0.3, 2.2, 0.06), std({ color: "#E0483C", roughness: 0.4 }), [0, 5.4, -0.9], null, slideG);
  M(rb(1.8, 0.2, 6.8, 0.08), yel, [0, 2.9, 2.2], [0.72, 0, 0], slideG);
  for (const s of [-1, 1]) M(rb(0.16, 0.5, 6.8, 0.06), yel, [s * 0.95, 3.15, 2.2], [0.72, 0, 0], slideG);
  // sandbox + bench + trees + fences
  M(rb(4.4, 0.5, 4.4, 0.06), std({ map: OAK, roughness: 0.7 }), [-1.5, 0.25, 4.6], null, S); M(new THREE.PlaneGeometry(3.8, 3.8), std({ color: "#EBD7A0", roughness: 1 }), [-1.5, 0.42, 4.6], [-Math.PI / 2, 0, 0], S, false);
  M(new THREE.CylinderGeometry(0.4, 0.3, 0.6, 14), std({ color: HC.blue, roughness: 0.4 }), [-0.8, 0.72, 4.2], null, S);
  M(rb(4.0, 0.25, 1.1, 0.05), std({ map: OAK, roughness: 0.6 }), [14, 1.4, 2], [0, -0.4, 0], S); for (const s of [-1, 1]) M(rb(0.2, 1.4, 0.9, 0.04), std({ color: "#2E4A3A" }), [14 + s * 1.6 * Math.cos(0.4), 0.7, 2 + s * 1.6 * Math.sin(0.4)], [0, -0.4, 0], S);
  for (let i = 0; i < 7; i++) addTree(bag, -24 + i * 8 + (i % 2) * 2, -28 - (i % 3) * 4, 1.4, i + 50, i % 3 === 1);
  for (const s of [-1, 1]) for (let i = 0; i < 3; i++) addTree(bag, s * (20 + i * 2), 4 - i * 8, 1.25, i * 3 + (s > 0 ? 7 : 2));
  addFence(bag, -19, 10, -19, -12); addFence(bag, 19, 10, 19, -12);
  // soccer ball by the broken window
  const ballT = ctex(128, 64, (g, w, h) => { g.fillStyle = "#FFFFFF"; g.fillRect(0, 0, w, h); g.fillStyle = "#1A1A1E"; for (let i = 0; i < 8; i++) { star(g, 8 + i * 16, (i % 2) * 30 + 16, 8, 5, 0.8); g.fill(); } });
  const ball = M(new THREE.SphereGeometry(0.5, 20, 14), std({ map: ballT, roughness: 0.5 }), [5.4, 0.5, -10.6], null, S);
  // glass shards on the ground under the window
  for (let i = 0; i < 9; i++) M(new THREE.BoxGeometry(0.22, 0.02, 0.14), std({ color: "#CFEFFF", transparent: true, opacity: 0.7, roughness: 0.05 }), [6.6 + Math.sin(i * 3) * 0.9, 0.05, -11.0 + Math.cos(i * 2) * 0.6], [0, i, 0], S, false);
  bag.done(S);
  return { S, sun, swings, ball };
}

function envFair(o = {}) {
  const S = new THREE.Scene(); daySky(S, 0.0058, 11); ground(S);
  const sun = keyLight(S, "#FFF0D2", 2.6, [-14, 30, 20], [0, 2, -6], 22, 2048);
  const bag = Bag();
  const dirt = ctex(256, 256, (g, w, h) => { g.fillStyle = "#D9B880"; g.fillRect(0, 0, w, h); speck(g, w, h, 0.2, 5, 5000); }, [6, 6]);
  M(new THREE.CircleGeometry(22, 48), std({ map: dirt, roughness: 1 }), [0, 0.03, -2], [-Math.PI / 2, 0, 0], S, false).receiveShadow = true;
  // stage
  const st = new THREE.Group(); st.position.set(0, 0, -8); S.add(st);
  M(rb(15, 1.2, 7, 0.06), std({ map: PLANKS, roughness: 0.7 }), [0, 0.6, 0], null, st);
  const skirtT = ctex(512, 64, (g, w, h) => { for (let x = 0; x < w; x += 64) { g.fillStyle = (x / 64) % 2 ? "#FFFFFF" : "#D7263D"; g.fillRect(x, 0, 64, h); } g.fillStyle = "#1E3A8A"; g.fillRect(0, 0, w, 12); });
  M(new THREE.PlaneGeometry(15, 1.15), basic("#FFFFFF", { map: skirtT }), [0, 0.6, 3.52], null, st, false);
  for (let i = 0; i < 3; i++) M(rb(3, 0.4, 0.9, 0.04), std({ map: PLANKS }), [0, 0.2 + i * 0.4, 5.2 - i * 0.8], null, st);
  // backdrop with banner + string lights
  const back = ctex(512, 256, (g, w, h) => { const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, "#1E3A8A"); gr.addColorStop(1, "#3D7BC8"); g.fillStyle = gr; g.fillRect(0, 0, w, h); const r = rng(3); g.fillStyle = "#FFD866"; for (let i = 0; i < 26; i++) { star(g, r() * w, r() * h, 6 + r() * 8); g.fill(); } });
  M(rb(15, 8, 0.4, 0.06), std({ map: back, roughness: 0.6 }), [0, 5.2, -3.4], null, st);
  M(new THREE.PlaneGeometry(10.5, 2.4), basic("#FFFFFF", { map: signTex(["TOWN FAIR"], "#D7263D", "#FFF8F2", 768, 176, 120) }), [0, 7.4, -3.17], null, st, false);
  M(new THREE.PlaneGeometry(5.6, 1.0), basic("#FFFFFF", { map: signTex([o.award || "PRIZE DAY"], "#FFD866", "#1E2433", 640, 112, 64) }), [0, 5.6, -3.17], null, st, false);
  for (const s of [-1, 1]) M(rb(0.5, 9.4, 0.5, 0.06), std({ color: "#F2EDE4" }), [s * 7.6, 4.7, -3.2], null, st);
  for (let i = 0; i <= 20; i++) { const k = i / 20, x = -7.5 + k * 15, y = 9.1 - Math.sin(k * Math.PI) * 0.8; bag.add("bulb", hg("bulbG", () => new THREE.SphereGeometry(0.14, 8, 6)), hg("bulbM", () => basic("#FFFFFF", { toneMapped: false })), [x, y, -11.0], null, 1, ["#FFE9A8", "#FFB3C7", "#BFE6FF"][i % 3]); }
  // podium with a mic
  M(rb(1.6, 2.9, 1.1, 0.08), std({ map: OAK, roughness: 0.5 }), [-3.6, 2.65, -0.6], null, st);
  M(new THREE.PlaneGeometry(1.2, 0.9), basic("#FFFFFF", { map: signTex(["★"], "#D7263D", "#FFD866", 128, 96, 70) }), [-3.6, 2.9, -0.04], null, st, false);
  M(new THREE.CylinderGeometry(0.03, 0.03, 1.0, 6), std({ color: "#222" }), [-3.6, 4.5, -0.6], [0.4, 0, 0], st); M(new THREE.SphereGeometry(0.14, 10, 8), std({ color: "#333", metalness: 0.6 }), [-3.6, 5.0, -0.4], null, st);
  // circus tent
  const tent = new THREE.Group(); tent.position.set(-17, 0, -26); S.add(tent);
  const stripes = ctex(512, 64, (g, w, h) => { for (let x = 0; x < w; x += 32) { g.fillStyle = (x / 32) % 2 ? "#FFF8F2" : "#D7263D"; g.fillRect(x, 0, 32, h); } });
  M(new THREE.CylinderGeometry(8, 8, 6, 32, 1, true), std({ map: stripes, roughness: 0.8, side: THREE.DoubleSide }), [0, 3, 0], null, tent);
  M(new THREE.ConeGeometry(8.8, 6.5, 32, 1, true), std({ map: stripes, roughness: 0.8, side: THREE.DoubleSide }), [0, 9.2, 0], null, tent);
  M(new THREE.CylinderGeometry(0.1, 0.1, 3, 6), std({ color: "#888" }), [0, 13.5, 0], null, tent);
  M(new THREE.PlaneGeometry(1.6, 1.0), std({ color: "#FFD866", side: THREE.DoubleSide }), [0.8, 14.5, 0], null, tent);
  M(new THREE.PlaneGeometry(3.2, 4.4), basic("#2A1018"), [0, 2.2, 8.02], null, tent, false);
  // ferris wheel
  const fw = new THREE.Group(); fw.position.set(17, 0, -30); S.add(fw);
  const wM = std({ color: "#F2EDE4", metalness: 0.3, roughness: 0.4 });
  for (const s of [-1, 1]) for (const d of [-1, 1]) M(new THREE.CylinderGeometry(0.28, 0.32, 12.5, 10), wM, [s * 2.6, 5.9, d * 1.2], [0, 0, s * -0.22], fw);
  const wheel = new THREE.Group(); wheel.position.set(0, 11.6, 0); fw.add(wheel);
  for (const d of [-0.9, 0.9]) { M(new THREE.TorusGeometry(9, 0.2, 8, 64), std({ color: "#FF5472", roughness: 0.4 }), [0, 0, d], null, wheel); M(new THREE.TorusGeometry(5, 0.12, 8, 48), wM, [0, 0, d], null, wheel); }
  for (let i = 0; i < 12; i++) { const a = (i / 12) * Math.PI * 2; M(new THREE.BoxGeometry(0.14, 9, 0.14), wM, [Math.sin(a) * 4.5, Math.cos(a) * 4.5, 0.9], [0, 0, -a], wheel); M(new THREE.BoxGeometry(0.14, 9, 0.14), wM, [Math.sin(a) * 4.5, Math.cos(a) * 4.5, -0.9], [0, 0, -a], wheel); }
  const gondolas = []; for (let i = 0; i < 12; i++) { const a = (i / 12) * Math.PI * 2, g = new THREE.Group(); g.position.set(Math.sin(a) * 9, Math.cos(a) * 9, 0); wheel.add(g); M(rb(1.6, 1.3, 1.5, 0.25), std({ color: RAINBOW[i % 8], roughness: 0.4 }), [0, -1.0, 0], null, g); M(new THREE.CylinderGeometry(0.05, 0.05, 0.6, 6), wM, [0, -0.2, 0], null, g); gondolas.push(g); }
  // food stalls
  const stall = (x, z, ry, name, col, prod) => {
    const g = new THREE.Group(); g.position.set(x, 0, z); g.rotation.y = ry; S.add(g);
    M(rb(4.6, 2.2, 1.6, 0.08), std({ color: "#F8F3EA", roughness: 0.6 }), [0, 1.1, 0], null, g);
    M(new THREE.PlaneGeometry(4.4, 1.4), basic("#FFFFFF", { map: signTex([name], col, "#FFF8F2", 512, 160, 72) }), [0, 1.3, 0.82], null, g, false);
    for (const s of [-1, 1]) M(new THREE.CylinderGeometry(0.1, 0.1, 5.2, 8), std({ color: "#F2EDE4" }), [s * 2.2, 2.6, 0.7], null, g);
    const aw = ctex(256, 64, (gg, w, h) => { for (let xx = 0; xx < w; xx += 32) { gg.fillStyle = (xx / 32) % 2 ? "#FFF8F2" : col; gg.fillRect(xx, 0, 32, h); } }, [2, 1]);
    M(rb(5.2, 0.18, 2.4, 0.05), std({ map: aw, roughness: 0.7 }), [0, 5.0, 0.4], [0.28, 0, 0], g);
    for (let i = 0; i < 5; i++) prod(g, -1.6 + i * 0.8);
  };
  stall(-13.5, -4, 0.75, (o.names || [])[0] || "POPCORN", (o.cols || [])[0] || "#D7263D", (g, x) => { M(new THREE.CylinderGeometry(0.28, 0.2, 0.6, 12), std({ map: stripes }), [x, 2.5, 0.2], null, g); M(new THREE.SphereGeometry(0.3, 8, 6), std({ color: "#FFF1C2", roughness: 0.9, flatShading: true }), [x, 2.9, 0.2], null, g); });
  stall(13.5, -4, -0.75, (o.names || [])[1] || "LEMONADE", (o.cols || [])[1] || "#F2B23C", (g, x) => { M(new THREE.CylinderGeometry(0.22, 0.2, 0.7, 12), std({ color: o.prod1 || "#FFE14D", transparent: !o.prod1, opacity: o.prod1 ? 1 : 0.85, roughness: 0.1 }), [x, 2.55, 0.2], null, g); });
  stall(-16, 6, 1.2, (o.names || [])[2] || "CANDY", (o.cols || [])[2] || "#F25C9B", (g, x) => { M(new THREE.CylinderGeometry(0.03, 0.03, 0.9, 6), std({ color: "#FFF" }), [x, 2.6, 0.2], null, g); M(new THREE.SphereGeometry(0.4, 10, 8), std({ color: "#FFB3D9", roughness: 1 }), [x, 3.2, 0.2], null, g); });
  stall(16, 6, -1.2, (o.names || [])[3] || "PRIZES", (o.cols || [])[3] || "#3D7BC8", (g, x) => { M(new THREE.SphereGeometry(0.35, 10, 8), std({ color: RAINBOW[Math.round(x + 4) % 8] }), [x, 2.6, 0.2], null, g); });
  // bunting over the crowd
  const flagG = (() => { const s = new THREE.Shape(); s.moveTo(-0.32, 0); s.lineTo(0.32, 0); s.lineTo(0, -0.7); s.closePath(); return new THREE.ShapeGeometry(s); })();
  const flagM = std({ color: "#FFFFFF", side: THREE.DoubleSide, roughness: 0.7 });
  const strings = [[[-7.5, 9.0, -11.2], [-13, 6.6, 10]], [[7.5, 9.0, -11.2], [13, 6.6, 10]], [[-7.5, 9.0, -11.2], [0, 7.0, 12]], [[7.5, 9.0, -11.2], [0, 7.0, 12]]];
  for (const [a, b] of strings) { const n = 20; for (let i = 1; i < n; i++) { const k = i / n, p = vmix(V(...a), V(...b), k); p.y -= Math.sin(k * Math.PI) * 1.4; bag.add("flag", flagG, flagM, [p.x, p.y, p.z], [0, Math.atan2(b[0] - a[0], b[2] - a[2]) + Math.PI / 2, 0], 1, RAINBOW[i % 8]); } }
  for (const [x, z] of [[-13, 10], [13, 10], [0, 12]]) M(new THREE.CylinderGeometry(0.12, 0.14, 7, 8), std({ color: "#F2EDE4" }), [x, 3.5, z], null, S);
  // trees + hay bales + balloons
  for (let i = 0; i < 9; i++) addTree(bag, -30 + i * 7.5, -40 - (i % 3) * 5, 1.5, i + 80, i % 3 === 0);
  for (const s of [-1, 1]) for (let i = 0; i < 3; i++) addTree(bag, s * (25 + i * 3), 8 - i * 10, 1.3, i + (s > 0 ? 90 : 95));
  for (const [x, z] of [[-9.5, 2], [9.8, 1.4], [-10.6, 3.4]]) M(rb(2.4, 1.2, 1.4, 0.2), std({ color: "#E8C66A", roughness: 1 }), [x, 0.6, z], [0, x * 0.1, 0], S);
  const balloons = [];
  for (let i = 0; i < 7; i++) { const g = new THREE.Group(); g.position.set(14.5 + (i % 3) * 0.7, 5.2 + Math.floor(i / 3) * 0.9, -2.4 + (i % 2) * 0.6); S.add(g); M(new THREE.SphereGeometry(0.55, 16, 12), std({ color: RAINBOW[i], roughness: 0.25 }), [0, 0, 0], null, g).scale.y = 1.2; M(new THREE.CylinderGeometry(0.01, 0.01, 2.6, 4), basic("#EEE"), [0, -1.9, 0], null, g, false); balloons.push(g); }
  bag.done(S);
  return { S, sun, wheel, gondolas, balloons };
}

function rr(x, y, w, h, r) { hud.beginPath(); hud.roundRect(x, y, w, h, r); }
function htext(s, x, y, size, col, o = {}) {
  hud.font = `${o.w || 900} ${size}px ${o.font || "Montserrat"}`; hud.textAlign = o.align || "center"; hud.textBaseline = "middle";
  if (o.stroke !== 0) { hud.lineWidth = o.stroke || Math.max(6, size * 0.16); hud.strokeStyle = C.ink; hud.lineJoin = "round"; hud.strokeText(s, x, y); }
  hud.fillStyle = col; hud.fillText(s, x, y);
}
function pill(label, x, y, col, txtCol = C.ink, size = 30, sc = 1) {
  if (sc <= 0) return; hud.save(); hud.translate(x, y); hud.scale(sc, sc);
  hud.font = `900 ${size}px Montserrat`; const w = hud.measureText(label).width + 48, h = size * 1.7;
  rr(-w / 2, -h / 2 + 5, w, h, h / 2); hud.fillStyle = "rgba(5,8,20,.7)"; hud.fill();
  rr(-w / 2, -h / 2, w, h, h / 2); hud.fillStyle = col; hud.fill(); hud.lineWidth = 4; hud.strokeStyle = C.ink; hud.stroke();
  htext(label, 0, 2, size, txtCol, { stroke: 0 }); hud.restore();
}
function stamp(label, x, y, col, sc, rot, size = 64, txt = C.ink) {
  if (sc <= 0) return; hud.save(); hud.translate(x, y); hud.rotate(rot); hud.scale(sc, sc);
  hud.font = `900 ${size}px Montserrat`; const w = hud.measureText(label).width + 60, h = size * 1.45;
  rr(-w / 2 + 6, -h / 2 + 10, w, h, 22); hud.fillStyle = "rgba(5,8,20,.6)"; hud.fill();
  rr(-w / 2, -h / 2, w, h, 22); hud.fillStyle = col; hud.fill(); hud.lineWidth = 7; hud.strokeStyle = C.ink; hud.stroke();
  rr(-w / 2 + 9, -h / 2 + 9, w - 18, h - 18, 15); hud.lineWidth = 3; hud.strokeStyle = C.cream; hud.stroke();
  htext(label, 0, 3, size, txt, { stroke: 0 }); hud.restore();
}
function project(obj, dy) { const p = new THREE.Vector3(); obj.getWorldPosition(p); p.y += dy; p.project(cam); return [(p.x * 0.5 + 0.5) * W, (-p.y * 0.5 + 0.5) * H]; }
function bubble(label, x, y, sc, size = 38, tail = 0) {
  if (sc <= 0) return; const lines = label.split("\n");
  hud.font = `900 ${size}px Montserrat`; const w = Math.max(...lines.map((s) => hud.measureText(s).width)) + 52, h = size * 1.25 * lines.length + 30;
  const cx = clamp(x, 60 + w / 2, 660 - w / 2), cy = Math.max(y - h / 2 - 20, 230 + h / 2);
  hud.save(); hud.translate(cx, cy); hud.scale(sc, sc);
  const tx = clamp(x - cx, -w / 2 + 30, w / 2 - 30) + tail;
  hud.beginPath(); hud.moveTo(tx - 15, h / 2 - 4); hud.lineTo(tx + 15, h / 2 - 4); hud.lineTo(tx, h / 2 + 24); hud.closePath(); hud.fillStyle = C.cream; hud.fill(); hud.lineWidth = 4; hud.strokeStyle = C.ink; hud.stroke();
  rr(-w / 2, -h / 2, w, h, 24); hud.fillStyle = C.cream; hud.fill(); hud.lineWidth = 5; hud.strokeStyle = C.ink; hud.stroke();
  lines.forEach((s, i) => htext(s, 0, 3 + (i - (lines.length - 1) / 2) * size * 1.2, size, C.ink, { stroke: 0 }));
  hud.restore();
}
function vignette(a = 0.45) { const g = hud.createRadialGradient(W / 2, H * 0.48, H * 0.3, W / 2, H * 0.48, H * 0.78); g.addColorStop(0, "rgba(5,8,20,0)"); g.addColorStop(1, `rgba(5,8,20,${a})`); hud.fillStyle = g; hud.fillRect(0, 0, W, H); }
function hudStar(x, y, r, col) { hud.save(); hud.translate(x, y); hud.beginPath(); for (let i = 0; i < 8; i++) { const a = (i / 8) * Math.PI * 2, rr2 = i % 2 ? r * 0.35 : r; hud.lineTo(Math.cos(a) * rr2, Math.sin(a) * rr2); } hud.closePath(); hud.fillStyle = col; hud.fill(); hud.restore(); }
function burst(x, y, col, t0, t, n = 12, R0 = 150) {
  const k = lin(t, t0, t0 + 0.7); if (t < t0 || k >= 1) return;
  for (let i = 0; i < n; i++) { const a = (i / n) * Math.PI * 2 + i * 0.3, d = eOut(k) * R0 * (0.7 + (i % 3) * 0.2); hud.globalAlpha = 1 - k; hudStar(x + Math.cos(a) * d, y + Math.sin(a) * d, 16 * (1 - k * 0.5), i % 2 ? col : C.cream); }
  hud.globalAlpha = 1; hud.beginPath(); hud.arc(x, y, 30 + eOut(k) * 110, 0, 7); hud.lineWidth = 8 * (1 - k); hud.strokeStyle = col; hud.stroke();
}
function lieTag(c, col, t0, t, until) {
  if (t < t0 || t >= until) return; const [x, y] = project(c.headGrp, 1.0);
  burst(x, y, col, t0, t);
  stamp("LIE!", clamp(x + 140, 110, 610), y + 80, C.red, pop(t, t0, 0.3), -0.14, 46, C.cream);
}
function confetti(t0, t, n = 70) {
  const k = t - t0; if (k < 0 || k > 2.2) return; const r = rng(77);
  for (let i = 0; i < n; i++) { const x = r() * W, sp = 380 + r() * 300, y = -40 + k * sp + r() * 120 - 120, rot = k * (4 + r() * 6); if (y > H * 0.72) continue; hud.save(); hud.translate(x + Math.sin(k * 3 + i) * 20, y); hud.rotate(rot); hud.fillStyle = RAINBOW[i % 8]; hud.globalAlpha = 1 - lin(k, 1.6, 2.2); hud.fillRect(-7, -4, 14, 8); hud.restore(); }
  hud.globalAlpha = 1;
}
function hearts(t0, t1, t) {
  if (t < t0 || t > t1 + 1) return; const r = rng(5);
  for (let i = 0; i < 14; i++) { const st = t0 + r() * (t1 - t0), k = (t - st) / 1.6; if (k < 0 || k > 1) continue; const x = (i % 2 ? 560 : 160) + (r() - 0.5) * 140 + Math.sin(k * 6 + i) * 18, y = 860 - k * 520; hud.globalAlpha = 1 - k; hud.save(); hud.translate(x, y); hud.scale(1.2, 1.2); heart(hud, 0, 0, 18); hud.fillStyle = i % 3 ? C.coral : HC.pink; hud.fill(); hud.lineWidth = 3; hud.strokeStyle = C.ink; hud.stroke(); hud.restore(); }
  hud.globalAlpha = 1;
}
// ---------- captions (one word at a time, from the voice's own word timings) ----------
const ACCOL = { c: "#4df8ff", r: "#ff5472", g: "#ffd866", p: "#ff7ac0", n: "#6dee7e", b: "#d0925a", o: "#ffae5e", v: "#b78cff" };
let TOK = [];
const bare = (w) => w.toUpperCase().replace(/[^A-Z0-9'%]/g, "");
function buildCaptions(TL, story) {
  TOK = [];
  for (const b of TL.beats) {
    const over = story.CAPS && story.CAPS[b.i];
    let toks;
    if (over) {
      let wi = 0;
      toks = over.map((s) => { const [txt, n = "1", acc = ""] = s.split("|"); const k = Number(n), w0 = b.words[wi], w1 = b.words[wi + k - 1]; if (!w0 || !w1) throw new Error("captions run past beat " + b.i); wi += k; return { txt, acc, s: w0.s, e: w1.e }; });
      if (wi !== b.words.length) throw new Error(`beat ${b.i}: captions use ${wi} words, voice has ${b.words.length}`);
    } else toks = b.words.map((w) => ({ txt: w.w.toUpperCase(), acc: (story.ACC || {})[bare(w.w)] || "", s: w.s, e: w.e }));
    toks.forEach((tk, i) => { tk.until = i + 1 < toks.length ? toks[i + 1].s : tk.e + 0.35; });
    TOK.push(...toks);
  }
  for (let i = 0; i + 1 < TOK.length; i++) TOK[i].until = Math.min(TOK[i].until, TOK[i + 1].s);
}
function caption(t) {
  const tk = TOK.find((k) => t >= k.s - 0.03 && t < k.until); if (!tk) return;
  const col = ACCOL[tk.acc] || "#FFFFFF";
  const sc = 0.82 + 0.18 * back(lin(t, tk.s - 0.03, tk.s + 0.1));
  hud.save(); hud.translate(W / 2, 995); hud.scale(sc, sc);
  let size = 62; hud.font = `900 ${size}px ${CAPFONT}`; hud.textAlign = "center"; hud.textBaseline = "middle";
  while (hud.measureText(tk.txt).width > 600 && size > 40) { size -= 2; hud.font = `900 ${size}px ${CAPFONT}`; }
  hud.fillStyle = "rgba(0,0,0,.5)"; hud.fillText(tk.txt, 3, 6);
  hud.lineWidth = 12; hud.strokeStyle = "#000"; hud.lineJoin = "round"; hud.strokeText(tk.txt, 0, 0);
  hud.fillStyle = col; hud.fillText(tk.txt, 0, 0); hud.restore();
}
// ---------- end card (the logo circle only if the owner's own picture is in assets/) ----------
let LOGO = null;
function outroCard(t, t0) {
  const g = hud.createLinearGradient(0, 0, 0, H); g.addColorStop(0, "rgba(7,13,33,.86)"); g.addColorStop(0.55, "rgba(16,30,66,.55)"); g.addColorStop(1, "rgba(26,59,102,.2)"); hud.fillStyle = g; hud.fillRect(0, 0, W, H);
  t0 += 0.1; let y0 = 380;
  if (LOGO) { const ls = pop(t, t0, 0.4); if (ls > 0) { hud.save(); hud.translate(W / 2, 300); hud.scale(ls, ls); hud.beginPath(); hud.arc(0, 0, 76, 0, 7); hud.fillStyle = C.ink; hud.fill(); hud.save(); hud.beginPath(); hud.arc(0, 0, 70, 0, 7); hud.clip(); const s = 140 / Math.min(LOGO.width, LOGO.height); hud.drawImage(LOGO, -LOGO.width * s / 2, -LOGO.height * s / 2, LOGO.width * s, LOGO.height * s); hud.restore(); hud.lineWidth = 6; hud.strokeStyle = C.cyan; hud.beginPath(); hud.arc(0, 0, 73, 0, 7); hud.stroke(); hud.restore(); } y0 = 450; }
  const ts = pop(t, t0 + 0.15, 0.4);
  if (ts > 0) { hud.save(); hud.translate(W / 2, y0); hud.scale(ts, ts); hud.rotate(-0.04); hud.font = "900 124px Montserrat"; hud.textAlign = "center"; hud.textBaseline = "middle"; hud.fillStyle = "rgba(5,8,20,.6)"; hud.fillText("FOLLOW", 6, 12); hud.lineWidth = 22; hud.strokeStyle = C.ink; hud.lineJoin = "round"; hud.strokeText("FOLLOW", 0, 0); const tg = hud.createLinearGradient(0, -60, 0, 60); tg.addColorStop(0, "#FF7A8E"); tg.addColorStop(0.5, C.coral); tg.addColorStop(1, C.tang); hud.fillStyle = tg; hud.fillText("FOLLOW", 0, 0); hud.restore(); }
  const ps = pop(t, t0 + 0.4, 0.35);
  if (ps > 0) { hud.save(); hud.translate(W / 2, y0 + 130); hud.scale(ps, ps); const lab = "@coralcorpgames"; hud.font = "900 40px Montserrat"; const w = hud.measureText(lab).width + 70, h = 80; rr(-w / 2, -h / 2 + 8, w, h, h / 2); hud.fillStyle = C.ink; hud.fill(); rr(-w / 2, -h / 2, w, h, h / 2); hud.fillStyle = C.cyan; hud.fill(); hud.lineWidth = 5; hud.strokeStyle = C.ink; hud.stroke(); htext(lab, 0, 2, 40, C.ink, { stroke: 0 }); hud.restore(); }
  const ss = pop(t, t0 + 0.65, 0.35);
  if (ss > 0) { hud.save(); hud.translate(W / 2, y0 + 225); hud.scale(ss, ss); htext("MORE \"IN THIS TOWN\" STORIES", 0, 0, 30, C.cream, { stroke: 7 }); hud.restore(); }
}
const flash = (t, tc, a = 0.4) => { const f = 1 - lin(t, tc, tc + 0.14); if (t >= tc && f > 0) { hud.fillStyle = `rgba(255,248,242,${a * f})`; hud.fillRect(0, 0, W, H); } };
const glowAfter = (t, t0) => (t < t0 ? 0 : 1.1 * Math.exp(-(t - t0) * 3.2));
function setCam(p, l, fov = 66) { cam.position.copy(p); cam.lookAt(l); if (cam.fov !== fov) { cam.fov = fov; cam.updateProjectionMatrix(); } }
const shot = (t, a, b, p0, p1, l0, l1, fov) => { const k = ease(lin(t, a, b)); setCam(vmix(p0, p1, k), l1 ? vmix(l0, l1, k) : l0, fov); return k; };
// a small HUD sticker that points at an object: a line from the pill to the object
function tagAt(obj, dy, label, t0, t, col = C.gold, dx = 160, ddy = -90, size = 26) {
  const [x, y] = project(obj, dy), a = pop(t, t0, 0.3); if (a <= 0) return;
  const px = clamp(x + dx, 150, 570), py = clamp(y + ddy, 250, 900);
  hud.strokeStyle = C.ink; hud.lineWidth = 5; hud.beginPath(); hud.moveTo(px, py); hud.lineTo(x, y); hud.stroke(); pill(label, px, py, col, C.ink, size, a);
}
// a big number counter in a pill (money, scores, timers)
function counter(label, x, y, col, sc = 1, size = 54) { pill(label, x, y, col, C.ink, size, sc); }

// ---------- boot: story = { slug, ACC, CAPS, times(B, wd, st, TL), build(), frame(t, T), overlay(t, T), badges(T), cuts(T), cues(T), warm(T) } ----------
let T = {}, TL = null;
async function boot(story) {
  TL = await (await fetch(`/output/town/${story.slug}/work/tl.json`)).json();
  const B = {}; for (const b of TL.beats) B[b.i] = b;
  const wd = (b, i) => (i < 0 ? B[b].words[B[b].words.length + i] : B[b].words[i]).s;
  const st = (i, d = 0.15) => B[i].start - d;
  T = story.times(B, wd, st, TL); T.end = TL.total; T.out = T.out ?? st(TL.beats.length, 0.2);
  buildCaptions(TL, story);
  const BAD = story.badges ? story.badges(T) : [[0, "IN THIS TOWN...", C.cream, C.ink]];
  const CUTS = story.cuts ? story.cuts(T) : [];
  await Promise.all(["900 62px Montserrat", "800 30px Montserrat"].map((f) => document.fonts.load(f)));
  try { const img = new Image(); img.src = "/assets/profile_picture.png"; await img.decode(); LOGO = img; } catch (e) { LOGO = null; }
  story.build();
  window.renderAt = (t) => {
    hud.setTransform(1, 0, 0, 1, 0, 0); hud.clearRect(0, 0, W, H);
    story.frame(t, T);
    if (t < T.out) {
      vignette();
      const b = BAD.filter((x) => x[0] <= t).pop(); if (b) pill(b[1], W / 2, 165, b[2], b[3], 28, pop(t, b[0] + 0.05, 0.3));
      if (story.overlay) story.overlay(t, T);
      for (const tc of CUTS) flash(t, tc);
    } else { outroCard(t, T.out); flash(t, T.out); }
    caption(t);
    if (window.showSafe) { hud.strokeStyle = "lime"; hud.lineWidth = 2; hud.strokeRect(60, 173, 553, 800); }
  };
  for (const t of story.warm ? story.warm(T) : [0.5]) window.renderAt(t);
  window.CUES = story.cues ? story.cues(T).filter((c) => c && isFinite(c[0])) : [];
  window.TOTAL = TL.total; window.TIMES = T; window.hasLogo = !!LOGO; window.ready = true;
}

// ---------- story helpers ----------
// tint every material on a character toward a colour (k 0..1); remembers the original colours
function tint(c, col, k) {
  const tc = new THREE.Color(col);
  c.root.traverse((m) => { if (!m.isMesh) return; for (const mt of Array.isArray(m.material) ? m.material : [m.material]) { if (!mt.color) continue; if (!mt.userData.base) mt.userData.base = mt.color.clone(); mt.color.copy(mt.userData.base).lerp(tc, k); } });
}
// give a character's shirt (torso + arms) one new texture
function reshirt(c, map) { const m = std({ map, roughness: 0.85 }); c.torso.material = m; for (const p of [c.armLPiv, c.armRPiv]) p.children[0].material = m; return m; }
const rainbowTex = () => ctex(256, 256, (g, w, h) => { RAINBOW.forEach((col, i) => { g.fillStyle = col; g.fillRect(0, (i * h) / 8, w, h / 8 + 1); }); speck(g, w, h, 0.05, 3, 800); });
// a held prop: a group in front of the chest (arms out at rx -1.3)
function held(c, y = 3.05, z = 1.25) { const g = new THREE.Group(); g.position.set(0, y, z); c.root.add(g); return g; }
// rain over the whole frame
function rainHUD(t, a = 1) {
  if (a <= 0) return; hud.fillStyle = `rgba(40,52,78,${0.32 * a})`; hud.fillRect(0, 0, W, H);
  const r = rng(13); hud.strokeStyle = `rgba(210,230,255,${0.55 * a})`; hud.lineWidth = 2.5; hud.beginPath();
  for (let i = 0; i < 160; i++) { const x = r() * (W + 200) - 100, sp = 1500 + r() * 700, y = ((r() * H + t * sp) % (H + 120)) - 60; hud.moveTo(x, y); hud.lineTo(x - 12, y + 46); }
  hud.stroke();
}
// a simple grassy outdoor scene for custom sets (sky, fog, ground, sun)
function envOutdoor(seed = 5, fog = 0.0065) { const S = new THREE.Scene(); daySky(S, fog, seed); ground(S); const sun = keyLight(S, "#FFF1D8", 2.6, [16, 30, 14], [0, 0, -8], 22, 2048); return { S, sun }; }
// rotate a character on the spot to face a point
function face(c, x, z) { c.root.rotation.y = Math.atan2(x - c.root.position.x, z - c.root.position.z); }

// a dog (scale it; head and tail returned for animation)
function makeDog(S, col = "#C8894A") {
  const dog = new THREE.Group(); if (S) S.add(dog); const fur = std({ color: col, roughness: 0.8 }), dark = std({ color: "#5A3A22", roughness: 0.8 });
  M(rb(0.9, 0.8, 1.7, 0.2), fur, [0, 1.1, 0], null, dog); const head = new THREE.Group(); head.position.set(0, 1.75, 0.95); dog.add(head);
  M(rb(0.8, 0.8, 0.8, 0.2), fur, [0, 0, 0], null, head); M(rb(0.5, 0.36, 0.4, 0.12), std({ color: "#E8C49A" }), [0, -0.15, 0.47], null, head);
  M(new THREE.SphereGeometry(0.1, 8, 6), basic("#111"), [0, -0.03, 0.69], null, head); for (const s of [-1, 1]) { M(rb(0.18, 0.5, 0.3, 0.06), dark, [s * 0.42, 0.15, -0.1], null, head); M(new THREE.SphereGeometry(0.08, 8, 6), basic("#111"), [s * 0.2, 0.2, 0.41], null, head, false); }
  const legs = [[-0.3, 0.6], [0.3, 0.6], [-0.3, -0.6], [0.3, -0.6]].map(([x, z]) => { const p = new THREE.Group(); p.position.set(x, 0.8, z); dog.add(p); M(rb(0.24, 0.8, 0.24, 0.06), fur, [0, -0.4, 0], null, p); return p; });
  const tail = M(rb(0.14, 0.7, 0.14, 0.05), dark, [0, 1.5, -0.9], null, dog);
  return { dog, head, tail, legs, step(t, sp = 12) { legs.forEach((l, i) => (l.rotation.x = Math.sin(t * sp + (i % 2) * Math.PI + (i > 1 ? Math.PI : 0)) * 0.5)); tail.rotation.z = Math.sin(t * 14) * 0.5; } };
}
// music notes rising from a point on the HUD
function notes(x, y, t0, t, col = C.cream) { for (let i = 0; i < 5; i++) { const k = ((t - t0) * 0.9 + i / 5) % 1; if (t < t0) return; const nx = x + Math.sin(k * 6 + i) * 30 + (i - 2) * 22, ny = y - k * 170; hud.globalAlpha = 1 - k; htext(i % 2 ? "\u266A" : "\u266B", nx, ny, 40, col, { stroke: 8, font: "sans-serif" }); } hud.globalAlpha = 1; }

Object.assign(window, { THREE, RoundedBoxGeometry, H, BRICK,Bag,C,CAPFONT,CAST,CLAP,CLOUD,CURT,DOORS,DOTT,GRASS,HC,HG,HOUSE_COLS,M,OAK,PANTS,PICKET,PLANKS,R,RAINBOW,ROOFS,SKINS,SKY,TEES,V,W,addCar,addFence,addHouse,addLamp,addMailbox,addTree,addWindow,back,basic,btn,bubble,burst,cam,clamp,collar,confetti,ctex,dashed,daySky,eOut,ease,envFair,envKitchen,envSchool,envStreet,ext,faceTex,follow,glassCache,glassTex,ground,heart,hearts,hg,htext,hud,hudStar,i2,idle,keyLight,legTex,lieTag,lin,makeCap,makeChar,makeHair,makeTopHat,mix,pill,plaid,pop,project,rb,rng,roundRect,rr,shade,shirtTex,shirtTex2,sidewalkTex,signTex,speck,stamp,star,std,texCache,townie,vignette,vmix,wedge, ACCOL, buildCaptions, caption, outroCard, flash, glowAfter, setCam, shot, tagAt, counter, boot, bare, tint, reshirt, rainbowTex, held, rainHUD, envOutdoor, face, makeDog, notes });
