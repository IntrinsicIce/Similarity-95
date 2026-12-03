// The chamber's shell (build prompt 10.1), in chamber space (origin at the
// floor's centre, +y up): smooth surfaces that face the inside of the room.
//   Dome       a shallow dome from 44 up to 56, open at the oculus (radius 9)
//   Arcs       twelve light arcs down the dome (coloured in code? one colour)
//   UpperWall  the round wall from the gallery (18) up to the dome (44)
//   Deck       the gallery floor, radius 32 to 40, at 18 (top face)
//   Soffit     the gallery's underside, seen from the floor (at 16.8)
//   Fascia     the gallery's front edge facing the Core, 16.8 to 18
import { init, bucket, at, rod } from "./kit.js";
let T;
// turn a geometry's faces to point the other way
function flip(g) {
  const n = g.index ? g.toNonIndexed() : g.clone();
  const p = n.attributes.position.array;
  for (let i = 0; i < p.length; i += 9) for (let k = 0; k < 3; k++) { const t = p[i + 3 + k]; p[i + 3 + k] = p[i + 6 + k]; p[i + 6 + k] = t; }
  n.deleteAttribute("normal"); n.deleteAttribute("uv"); n.computeVertexNormals();
  return n;
}
// make a surface of revolution face the axis (inside of the room)
function inward(g) {
  const n = g.index ? g.toNonIndexed() : g.clone();
  n.deleteAttribute("uv"); n.computeVertexNormals();
  const pos = n.attributes.position, nor = n.attributes.normal;
  // sample a vertex away from the axis
  let i = 0; while (Math.hypot(pos.getX(i), pos.getZ(i)) < 1) i++;
  const out = pos.getX(i) * nor.getX(i) + pos.getZ(i) * nor.getZ(i);
  return out > 0 ? flip(n) : n;
}
function faceUp(g, up = true) {
  const n = g.index ? g.toNonIndexed() : g.clone();
  n.deleteAttribute("uv"); n.computeVertexNormals();
  return (n.attributes.normal.getY(0) > 0) === up ? n : flip(n);
}
export function build(THREE) {
  T = init(THREE);
  const b = bucket();
  const prof = [];
  for (let i = 0; i <= 16; i++) { const t = i / 16; prof.push(new T.Vector2(40 - 31 * t, 44 + 12 * Math.sin((t * Math.PI) / 2))); }
  b.add("Dome", inward(new T.LatheGeometry(prof, 120)));
  for (let k = 0; k < 12; k++) {
    const a = (k / 12) * Math.PI * 2 + Math.PI / 12;
    const pts = [];
    for (let i = 0; i <= 12; i++) { const t = i / 12; const r = 39.4 - 30.6 * t, y = 44 + 12 * Math.sin((t * Math.PI) / 2) - 0.35; pts.push([Math.cos(a) * r, y, -Math.sin(a) * r]); }
    for (let i = 0; i < 12; i++) b.add("Arcs", rod(pts[i], pts[i + 1], 0.18, 8));
  }
  b.add("UpperWall", inward(at(new T.CylinderGeometry(40, 40, 26, 120, 1, true), 0, 31, 0)));
  // (each flat ring gets a small lip, so its box has some height)
  b.add("Deck", faceUp(at(new T.RingGeometry(32, 40.2, 120, 1), 0, 18, 0, -Math.PI / 2, 0, 0), true), inward(at(new T.CylinderGeometry(40.2, 40.2, 0.3, 120, 1, true), 0, 18.15, 0)));
  b.add("Soffit", faceUp(at(new T.RingGeometry(32, 40.2, 120, 1), 0, 16.8, 0, -Math.PI / 2, 0, 0), false), inward(at(new T.CylinderGeometry(40.2, 40.2, 0.3, 120, 1, true), 0, 16.95, 0)));
  b.add("Fascia", inward(at(new T.CylinderGeometry(32, 32, 1.2, 120, 1, true), 0, 17.4, 0)));
  return b.meshes();
}
