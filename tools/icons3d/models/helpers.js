// Shared shapes for the icon models (each icon still builds its own object).
import { RoundedBoxGeometry } from "three/addons/geometries/RoundedBoxGeometry.js";

export function gloss(T, color, o = {}) {
  return new T.MeshPhysicalMaterial({ color, roughness: o.rough ?? 0.22, metalness: o.metal ?? 0, clearcoat: o.coat ?? 1, clearcoatRoughness: 0.06, emissive: o.emissive ?? 0x000000, emissiveIntensity: o.ei ?? 0.6, flatShading: o.flat ?? false, transparent: o.opacity != null, opacity: o.opacity ?? 1, side: o.side ?? T.FrontSide });
}
// Shiny metal that stays bright (fully metallic surfaces go dark olive with
// little to reflect): part metal, a clear coat and a touch of its own colour.
export function metal(T, color, rough = 0.2) {
  return new T.MeshPhysicalMaterial({ color, metalness: 0.35, roughness: rough, clearcoat: 1, clearcoatRoughness: 0.05, emissive: color, emissiveIntensity: 0.12 });
}
export function glow(T, color, ei = 0.9) {
  return new T.MeshPhysicalMaterial({ color, emissive: color, emissiveIntensity: ei, roughness: 0.25, clearcoat: 1 });
}
export function flat(T, color) { return new T.MeshBasicMaterial({ color }); }
export function rbox(T, w, h, d, r, mat) { return new T.Mesh(new RoundedBoxGeometry(w, h, d, 5, Math.min(r, w / 2 - 0.01, h / 2 - 0.01, d / 2 - 0.01)), mat); }
export function at(o, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) { o.position.set(x, y, z); o.rotation.set(rx, ry, rz); return o; }

// An extruded 2D shape with a rounded bevel (the chunky sticker-toy look).
export function extrude(T, shape, depth, mat, bevel = 0.08) {
  const g = new T.ExtrudeGeometry(shape, { depth, bevelEnabled: true, bevelThickness: bevel, bevelSize: bevel, bevelSegments: 4, curveSegments: 24 });
  g.center();
  return new T.Mesh(g, mat);
}
// A star outline: n points, outer and inner radius.
export function starShape(T, n, r1, r2) {
  const s = new T.Shape();
  for (let i = 0; i < n * 2; i++) {
    const a = (i / (n * 2)) * Math.PI * 2 + Math.PI / 2, r = i % 2 ? r2 : r1;
    if (i === 0) s.moveTo(Math.cos(a) * r, Math.sin(a) * r); else s.lineTo(Math.cos(a) * r, Math.sin(a) * r);
  }
  s.closePath(); return s;
}
// A flame / teardrop: wide round bottom, curling to a point at the top.
export function flameShape(T, w, h, lean = 0.15) {
  const s = new T.Shape();
  s.moveTo(0, -h * 0.45);
  s.bezierCurveTo(w * 0.62, -h * 0.45, w * 0.7, h * 0.05, w * 0.18 + lean * w, h * 0.55);
  s.bezierCurveTo(w * 0.25, h * 0.2, 0, h * 0.18, -w * 0.12, h * 0.05);
  s.bezierCurveTo(-w * 0.2, h * 0.25, -w * 0.05, h * 0.35, -w * 0.08, h * 0.42);
  s.bezierCurveTo(-w * 0.7, h * 0.1, -w * 0.65, -h * 0.45, 0, -h * 0.45);
  return s;
}
// A lightning bolt.
export function boltShape(T, w, h) {
  const s = new T.Shape();
  const p = [[0.15, 0.5], [-0.35, -0.02], [-0.02, -0.02], [-0.18, -0.5], [0.38, 0.1], [0.04, 0.1], [0.24, 0.5]];
  p.forEach(([x, y], i) => (i ? s.lineTo(x * w, y * h) : s.moveTo(x * w, y * h)));
  s.closePath(); return s;
}
// A four-point sparkle (two crossed, flattened diamonds).
export function sparkle(T, size, mat) {
  const g = new T.Group();
  const a = new T.Mesh(new T.OctahedronGeometry(1, 0), mat); a.scale.set(size * 0.32, size, size * 0.3); g.add(a);
  const b = new T.Mesh(new T.OctahedronGeometry(1, 0), mat); b.scale.set(size, size * 0.32, size * 0.3); g.add(b);
  return g;
}
// A feather: a long leaf shape.
export function featherShape(T, w, h) {
  const s = new T.Shape();
  s.moveTo(0, -h / 2);
  s.quadraticCurveTo(w, -h * 0.1, w * 0.25, h / 2);
  s.quadraticCurveTo(0, h * 0.42, -w * 0.25, h / 2);
  s.quadraticCurveTo(-w, -h * 0.1, 0, -h / 2);
  return s;
}

// Chunky 3D lettering (helvetiker bold from three's examples), centred.
import { FontLoader } from "three/addons/loaders/FontLoader.js";
import { TextGeometry } from "three/addons/geometries/TextGeometry.js";
let fontP = null;
export async function text3d(T, str, size, depth, mat, bevel = 0.04) {
  fontP = fontP || new FontLoader().loadAsync("/node_modules/three/examples/fonts/helvetiker_bold.typeface.json");
  const font = await fontP;
  const g = new TextGeometry(str, { font, size, depth, curveSegments: 10, bevelEnabled: true, bevelThickness: bevel, bevelSize: bevel * 0.8, bevelSegments: 3 });
  g.center();
  return new T.Mesh(g, mat);
}
// A lathe from [radius, y] pairs (bottles, flasks, lamps, domes).
export function lathe(T, pts, mat, seg = 48) {
  return new T.Mesh(new T.LatheGeometry(pts.map(([r, y]) => new T.Vector2(r, y)), seg), mat);
}
// A torus ring lying in the XY plane.
export function ring(T, r, tube, mat) { return new T.Mesh(new T.TorusGeometry(r, tube, 16, 64), mat); }
// A faceted gem (the Core's shape): an octahedron squashed a little.
export function gem(T, r, mat) { const m = new T.Mesh(new T.OctahedronGeometry(r, 0), mat); m.scale.set(0.82, 1.1, 0.82); return m; }
// A tube along a list of points.
export function tube(T, pts, r, mat, seg = 64) {
  const c = new T.CatmullRomCurve3(pts.map((p) => new T.Vector3(...p)));
  return new T.Mesh(new T.TubeGeometry(c, seg, r, 12, false), mat);
}
