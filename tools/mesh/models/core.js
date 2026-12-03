// The Core (build prompt 10.2): a faceted gem inside three gimbal rings.
// Centred on (0, 0, 0); every ring is modelled flat (in the XZ plane) so the
// client can spin each one about its own axis. Light segments on the rings
// are separate parts built in code (they fill with each score).
import { init, bucket, lathe } from "./kit.js";
function faceted(THREE, g) {
  // flat shading: every triangle its own normal
  const n = g.index ? g.toNonIndexed() : g;
  n.deleteAttribute("normal");
  n.computeVertexNormals();
  return n;
}
export function build(THREE) {
  init(THREE);
  const b = bucket();
  // the gem: an eight-sided crown and pavilion, slightly turned at the girdle
  const gem = lathe([[0, -2.7], [1.0, -1.7], [1.95, -0.25], [2.05, 0.15], [1.55, 1.15], [0.9, 1.75], [0, 1.85]], 8);
  b.add("Gem", faceted(THREE, gem));
  // a smaller inner gem that glows through
  b.add("Heart", faceted(THREE, lathe([[0, -1.4], [1.05, -0.1], [0.7, 0.8], [0, 1.0]], 8)));
  const ring = (r, tube) => { const t = new THREE.TorusGeometry(r, tube, 18, 96); t.rotateX(Math.PI / 2); return t; };
  b.add("Ring1", ring(3.4, 0.3));
  b.add("Ring2", ring(4.25, 0.3));
  b.add("Ring3", ring(5.1, 0.34));
  return b.meshes();
}
