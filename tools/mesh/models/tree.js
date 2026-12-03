// A round topiary tree in a white pot (the Atrium's edge): a lumpy ball of
// leaves on a short trunk. Origin at the floor.
import { init, bucket, at, lathe, ell } from "./kit.js";
export function build(THREE) {
  const T = init(THREE);
  const b = bucket();
  b.add("Pot", lathe([[0.01, 0], [1.6, 0], [1.9, 0.3], [2.2, 2.1], [2.35, 2.3], [2.2, 2.45], [0.01, 2.45]], 32));
  b.add("Soil", at(new T.CylinderGeometry(2.05, 2.05, 0.1, 28), 0, 2.35, 0));
  b.add("Trunk", at(new T.CylinderGeometry(0.32, 0.45, 4.2, 12), 0, 4.3, 0));
  // the crown: a big ball with smaller balls pushing out of it
  b.add("Crown", ell(0, 8.6, 0, 3.4, 3.2, 3.4));
  const r = (() => { let s = 7; return () => ((s = (s * 16807) % 2147483647) / 2147483647); })();
  for (let i = 0; i < 9; i++) { const a = r() * Math.PI * 2, e = (r() - 0.3) * 1.2; b.add("Crown", ell(Math.cos(a) * 2.5 * Math.cos(e), 8.6 + Math.sin(e) * 2.4, Math.sin(a) * 2.5 * Math.cos(e), 1.6, 1.5, 1.6)); }
  return b.meshes();
}
