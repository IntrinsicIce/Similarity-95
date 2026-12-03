// A lobby kiosk (build prompt 11.1): a rounded white counter with a coloured
// band, a pole and a scalloped parasol in the kiosk's colour. Origin at the
// floor, the counter's front toward -z.
import { init, bucket, at, rbox, lathe } from "./kit.js";
export function build(THREE) {
  const T = init(THREE);
  const b = bucket();
  b.add("Counter", at(rbox(8, 3.6, 4.6, 0.9, 4), 0, 1.8, 0));
  b.add("Band", at(rbox(8.16, 0.9, 4.76, 0.4, 3), 0, 2.6, 0));
  b.add("Top", at(rbox(8.6, 0.35, 5.2, 0.17, 3), 0, 3.75, 0));
  b.add("Pole", at(new T.CylinderGeometry(0.22, 0.22, 7.4, 14), 0, 7.6, 1.2));
  // the parasol: a shallow cone with a scalloped rim (lathed, then waved)
  const can = lathe([[0.05, 1.7], [1.5, 1.35], [3.6, 0.6], [5.4, 0.0], [5.5, -0.15]], 48);
  const pos = can.attributes.position;
  for (let i = 0; i < pos.count; i++) { const x = pos.getX(i), z = pos.getZ(i), r = Math.hypot(x, z); if (r > 4.5) { const a = Math.atan2(z, x); pos.setY(i, pos.getY(i) - 0.12 * (1 - Math.cos(a * 12)) * (r - 4.5)); } }
  can.computeVertexNormals();
  b.add("Canopy", at(can, 0, 10.6, 1.2));
  // its underside, so it reads from below
  const u = can.toNonIndexed(); const p2 = u.attributes.position.array;
  for (let i = 0; i < p2.length; i += 9) for (let k = 0; k < 3; k++) { const t = p2[i + 3 + k]; p2[i + 3 + k] = p2[i + 6 + k]; p2[i + 6 + k] = t; }
  u.deleteAttribute("normal"); u.deleteAttribute("uv"); u.computeVertexNormals();
  b.add("CanopyUnder", at(u, 0, 10.58, 1.2));
  b.add("Finial", at(new T.SphereGeometry(0.42, 16, 12), 0, 12.4, 1.2));
  return b.meshes();
}
