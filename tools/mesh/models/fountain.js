// The fountain under the Atrium's Core sculpture: a wide white basin with
// water, a stepped white plinth and a column that carries the Core.
// Origin at the floor.
import { init, bucket, at, lathe } from "./kit.js";
export function build(THREE) {
  const T = init(THREE);
  const b = bucket();
  b.add("Basin", lathe([[13.2, 0], [14.2, 0.2], [14.4, 1.2], [14.1, 1.5], [13.4, 1.5], [13.3, 0.9], [0.01, 0.9]], 72));
  b.add("Water", at(new T.CylinderGeometry(13.3, 13.3, 0.1, 64), 0, 1.12, 0));
  b.add("Plinth", lathe([[0.01, 0.9], [8.2, 0.9], [8.4, 1.4], [7.4, 2.2], [6.0, 3.6], [3.6, 4.4], [2.2, 4.7], [0.01, 4.7]], 64));
  b.add("Trim", at(new T.TorusGeometry(7.0, 0.28, 10, 64), 0, 2.6, 0, Math.PI / 2, 0, 0));
  b.add("Column", lathe([[1.2, 4.6], [0.9, 5.4], [0.75, 9.5], [1.1, 10.4], [0.01, 10.6]], 32));
  return b.meshes();
}
