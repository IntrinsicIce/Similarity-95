// Shared shapes for Hit 95!: rounded blocks and thin rings that code scales
// to any size (shared/Meshes.round, Meshes.ring). Pieces:
//   RoundBox  a unit block with a small bevel (0.14)
//   SoftBox   a unit block with a big bevel (0.34)
//   Torus     a ring of radius 1, lying flat (tube 0.03): floor rings, rails
//   TorusFat  a ring of radius 1, tube 0.09: the Core's gimbal look elsewhere
//   TorusThin a ring of radius 1, tube 0.012: the gallery rail at radius 32
import { init, bucket, rbox } from "./kit.js";
export function build(THREE) {
  init(THREE);
  const b = bucket();
  b.add("RoundBox", rbox(1, 1, 1, 0.14, 3));
  b.add("SoftBox", rbox(1, 1, 1, 0.34, 4));
  const t = new THREE.TorusGeometry(1, 0.03, 10, 120); t.rotateX(Math.PI / 2);
  b.add("Torus", t);
  const f = new THREE.TorusGeometry(1, 0.09, 14, 120); f.rotateX(Math.PI / 2);
  b.add("TorusFat", f);
  const n = new THREE.TorusGeometry(1, 0.012, 12, 160); n.rotateX(Math.PI / 2);
  b.add("TorusThin", n);
  return b.meshes();
}
