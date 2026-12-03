// A sculpting kit for the enemy meshes (tools/mesh/models/<enemy>.js).
// Every model works in the enemy's own space (+y up, -z the way it faces)
// and fills a bucket of named pieces: each name becomes one MeshPart that
// shared/EnemyMeshes colours, so a piece is one colour/material.
import { mergeGeometries } from "three/addons/utils/BufferGeometryUtils.js";
import { RoundedBoxGeometry } from "three/addons/geometries/RoundedBoxGeometry.js";

let T;
export function init(THREE) { T = THREE; return T; }

// pieces collected by name, turned into meshes at the end; each part keeps
// its own smooth normals (recomputing after the merge shades flat)
export function bucket() {
  const parts = new Map();
  const b = {
    add(name, ...geos) { if (!parts.has(name)) parts.set(name, []); parts.get(name).push(...geos); return b; },
    meshes() {
      const out = [];
      for (const [name, geos] of parts) {
        const g = mergeGeometries(geos.map((x) => { if (!x.attributes.normal) x.computeVertexNormals(); for (const k of Object.keys(x.attributes)) if (k !== "position" && k !== "normal") x.deleteAttribute(k); return x.index ? x.toNonIndexed() : x; }), false);
        const m = new T.Mesh(g, new T.MeshStandardMaterial({ color: 0xffffff })); m.name = name; out.push(m);
      }
      return out;
    },
  };
  return b;
}

// a geometry moved, turned (XYZ) and scaled into place
export function at(g, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0, sx = 1, sy = 1, sz = 1) {
  const m = new T.Matrix4().compose(new T.Vector3(x, y, z), new T.Quaternion().setFromEuler(new T.Euler(rx, ry, rz)), new T.Vector3(sx, sy, sz));
  return g.clone().applyMatrix4(m);
}
export const sphere = (r, ws = 28, hs = 20) => new T.SphereGeometry(r, ws, hs);
// an ellipsoid of radii (a, b, c) at a point
export const ell = (x, y, z, a, b, c, rx = 0, ry = 0, rz = 0, seg = 28) => at(new T.SphereGeometry(1, seg, Math.round(seg * 0.7)), x, y, z, rx, ry, rz, a, b, c);
export const rbox = (w, h, d, r, seg = 4) => new RoundedBoxGeometry(w, h, d, seg, Math.min(r, w / 2 - 0.001, h / 2 - 0.001, d / 2 - 0.001));
export const box = (x, y, z, w, h, d, r, rx = 0, ry = 0, rz = 0) => at(rbox(w, h, d, r), x, y, z, rx, ry, rz);
// a rod between two points
export function rod(a, b, r, seg = 12) {
  const A = new T.Vector3(...a), B = new T.Vector3(...b);
  const g = new T.CylinderGeometry(r, r, A.distanceTo(B), seg, 1);
  const q = new T.Quaternion().setFromUnitVectors(new T.Vector3(0, 1, 0), B.clone().sub(A).normalize());
  return g.applyMatrix4(new T.Matrix4().compose(A.clone().add(B).multiplyScalar(0.5), q, new T.Vector3(1, 1, 1)));
}
// a capsule between two points (a rod with round ends)
export const limb = (a, b, r, seg = 14) => [rod(a, b, r, seg), at(sphere(r, seg, 10), ...a), at(sphere(r, seg, 10), ...b)];
// a cone standing on y = 0 at a point, pointing along its own +y
export const cone = (x, y, z, r, h, rx = 0, ry = 0, rz = 0, seg = 18) => at(new T.ConeGeometry(r, h, seg), x, y, z, rx, ry, rz);
// a disc / short cylinder whose axis is along x (wheels, coins, lids)
export function drum(x, y, z, r, w, seg = 28, axis = "x") {
  const g = new T.CylinderGeometry(r, r, w, seg);
  if (axis === "x") g.rotateZ(Math.PI / 2); else if (axis === "z") g.rotateX(Math.PI / 2);
  return at(g, x, y, z);
}
// a lathed body: profile [[radius, y], ...] turned about y
export function lathe(profile, seg = 32) { return new T.LatheGeometry(profile.map(([r, y]) => new T.Vector2(Math.max(0.001, r), y)), seg); }
// a smooth tube along points with a radius that changes along it (r(t), t 0..1)
export function tube(points, r, segs = 24, sides = 16, cap = true) {
  const curve = new T.CatmullRomCurve3(points.map((p) => new T.Vector3(...p)));
  const frames = curve.computeFrenetFrames(segs, false);
  const pos = [], idx = [];
  for (let i = 0; i <= segs; i++) {
    const t = i / segs, P = curve.getPointAt(t), N = frames.normals[i], B = frames.binormals[i], rad = typeof r === "function" ? r(t) : r;
    for (let j = 0; j < sides; j++) { const a = (j / sides) * Math.PI * 2; pos.push(P.x + rad * (Math.cos(a) * N.x + Math.sin(a) * B.x), P.y + rad * (Math.cos(a) * N.y + Math.sin(a) * B.y), P.z + rad * (Math.cos(a) * N.z + Math.sin(a) * B.z)); }
  }
  for (let i = 0; i < segs; i++) for (let j = 0; j < sides; j++) { const a = i * sides + j, b = i * sides + (j + 1) % sides, c = (i + 1) * sides + j, d = (i + 1) * sides + (j + 1) % sides; idx.push(a, c, b, b, c, d); }
  const g = new T.BufferGeometry(); g.setAttribute("position", new T.Float32BufferAttribute(pos, 3)); g.setIndex(idx); g.computeVertexNormals();
  const out = [g];
  if (cap) { const e0 = curve.getPointAt(0), e1 = curve.getPointAt(1), r0 = typeof r === "function" ? r(0) : r, r1 = typeof r === "function" ? r(1) : r; out.push(at(sphere(r0, sides, 10), e0.x, e0.y, e0.z), at(sphere(r1, sides, 10), e1.x, e1.y, e1.z)); }
  return out;
}
// cartoon eyes on a face: whites and pupils (and optional brows), looking ahead
export function eyes(b, cx, cy, cz, gap, r, o = {}) {
  for (const s of [-1, 1]) {
    b.add(o.white || "Eyes", ell(cx + s * gap, cy, cz, r, r * (o.tall || 1.1), r * 0.65));
    b.add(o.pupil || "Pupils", ell(cx + s * (gap - r * 0.12), cy - r * 0.05, cz - r * 0.5, r * 0.5, r * 0.55, r * 0.35));
    if (o.brows) b.add(o.brow || "Brows", box(cx + s * gap, cy + r * 1.35, cz - r * 0.1, r * 2.1, r * 0.5, r * 0.5, r * 0.22, 0, 0, s * -(o.angry ?? 0.35)));
  }
}
// a fat rubber wheel with a hub, axis along x
export function wheel(b, x, y, z, r, w, tyre = "Tyres", hub = "Hubs") {
  const t = new T.TorusGeometry(r - w * 0.35, w * 0.5, 12, 28); t.rotateY(Math.PI / 2);
  b.add(tyre, at(t, x, y, z)); b.add(hub, drum(x, y, z, r * 0.62, w * 0.85, 20));
}
// a wooden barrel, axis along y, with two hoops
export function barrel(b, x, y, z, r, h, rx = 0, rz = 0, wood = "Barrels", hoop = "Hoops") {
  const prof = []; for (let i = 0; i <= 12; i++) { const t = i / 12; prof.push([r * (0.84 + 0.16 * Math.sin(Math.PI * t)), -h / 2 + t * h]); }
  b.add(wood, at(lathe(prof, 24), x, y, z, rx, 0, rz));
  for (const k of [-0.3, 0.3]) { const g = new T.TorusGeometry(r * (0.84 + 0.16 * Math.sin(Math.PI * (0.5 + k))) + 0.04, 0.07, 8, 28); g.rotateX(Math.PI / 2); b.add(hoop, at(g, x, y + k * h * Math.cos(rx) * Math.cos(rz), z, rx, 0, rz)); }
}
// a little pirate figure standing on y = 0 at (x, z), facing -z (scale k)
export function pirate(b, x, y, z, k = 1, o = {}) {
  const P = (n) => (o.prefix || "") + n;
  b.add(P("Pants"), ...limb([x - 0.32 * k, y + 0.25 * k, z], [x - 0.32 * k, y + 1.0 * k, z], 0.26 * k), ...limb([x + 0.32 * k, y + 0.25 * k, z], [x + 0.32 * k, y + 1.0 * k, z], 0.26 * k));
  b.add(P("Boots"), ell(x - 0.32 * k, y + 0.16 * k, z - 0.12 * k, 0.3 * k, 0.2 * k, 0.42 * k), ell(x + 0.32 * k, y + 0.16 * k, z - 0.12 * k, 0.3 * k, 0.2 * k, 0.42 * k));
  b.add(P("Shirt"), at(lathe([[0.6, 0], [0.72, 0.3], [0.7, 0.9], [0.55, 1.3], [0.2, 1.42]], 24), x, y + 1.0 * k, z, 0, 0, 0, k, k, k));
  for (const hh of [0.3, 0.75]) { const g = new T.TorusGeometry(0.72, 0.09, 8, 28); g.rotateX(Math.PI / 2); b.add(P("Stripes"), at(g, x, y + (1.0 + hh) * k, z, 0, 0, 0, k, k, k)); }
  b.add(P("Belt"), at(drum(0, 0, 0, 0.74, 0.18, 24, "y"), x, y + 1.08 * k, z, 0, 0, 0, k, k, k));
  const armR = o.armUp ? [x + 0.95 * k, y + 2.5 * k, z - 0.3 * k] : [x + 0.95 * k, y + 1.4 * k, z - 0.5 * k];
  b.add(P("Shirt"), ...limb([x - 0.72 * k, y + 2.05 * k, z], [x - 0.9 * k, y + 1.4 * k, z - 0.4 * k], 0.2 * k), ...limb([x + 0.72 * k, y + 2.05 * k, z], armR, 0.2 * k));
  b.add(P("Skin"), ell(x - 0.9 * k, y + 1.36 * k, z - 0.45 * k, 0.2 * k, 0.2 * k, 0.2 * k), ell(...armR.map((v, i) => i === 1 ? v + 0.05 * k : v), 0.2 * k, 0.2 * k, 0.2 * k));
  const hy = y + 2.85 * k;
  b.add(P("Skin"), ell(x, hy, z, 0.56 * k, 0.6 * k, 0.56 * k), ell(x, hy - 0.08 * k, z - 0.52 * k, 0.14 * k, 0.16 * k, 0.12 * k));
  b.add(P("Bandana"), at(lathe([[0.6, 0], [0.6, 0.18], [0.5, 0.36], [0.2, 0.46]], 24), x, hy + 0.12 * k, z, 0, 0, 0, k, k, k), cone(x + 0.1 * k, hy + 0.15 * k, z + 0.62 * k, 0.16 * k, 0.5 * k, 1.9, 0, 0.3));
  b.add(P("Pupils"), ell(x - 0.2 * k, hy + 0.06 * k, z - 0.5 * k, 0.09 * k, 0.11 * k, 0.06 * k));
  b.add(P("Patch"), ell(x + 0.2 * k, hy + 0.06 * k, z - 0.5 * k, 0.16 * k, 0.15 * k, 0.07 * k), rod([x - 0.55 * k, hy + 0.3 * k, z - 0.15 * k], [x + 0.55 * k, hy - 0.05 * k, z - 0.15 * k], 0.035 * k, 6));
  if (o.beard) b.add(P("Beard"), ell(x, hy - 0.42 * k, z - 0.32 * k, 0.42 * k, 0.32 * k, 0.28 * k));
}
// a bucket that turns everything added to it by `angle` about the vertical
// line through (cx, cz) (e.g. a pirate facing +z instead of -z)
export function turned(b, angle, cx = 0, cz = 0) {
  const m = new T.Matrix4().makeTranslation(cx, 0, cz).multiply(new T.Matrix4().makeRotationY(angle)).multiply(new T.Matrix4().makeTranslation(-cx, 0, -cz));
  return { add(name, ...geos) { b.add(name, ...geos.map((g) => g.clone().applyMatrix4(m))); return this; } };
}
