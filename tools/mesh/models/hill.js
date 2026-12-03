// A smooth green hill for the Atrium's horizon: a low rounded dome of
// radius 1 and height 1 (scaled in code).
import { init, bucket } from "./kit.js";
export function build(THREE) {
  const T = init(THREE);
  const b = bucket();
  const prof = []; for (let i = 0; i <= 14; i++) { const t = i / 14; prof.push(new T.Vector2(Math.max(0.001, Math.cos(t * Math.PI / 2)), Math.sin(t * Math.PI / 2))); }
  b.add("Hill", new T.LatheGeometry(prof, 48));
  return b.meshes();
}
