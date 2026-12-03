// A table door in the Atrium's hall (build prompt 11.1): a white arch
// (posts and a round top) round a coloured double door with raised panels
// and gold handles. Origin at the floor, door centred on x, the door's face
// toward -z (the plaza). Door opening 10 wide, 16 high.
import { init, bucket, at, rbox, rod } from "./kit.js";
export function build(THREE) {
  const T = init(THREE);
  const b = bucket();
  const W = 10, H = 16, post = 1.6, depth = 1.8;
  // the posts up to the arch's spring line, the arch a half torus over the top
  for (const s of [-1, 1]) b.add("Arch", at(rbox(post, H - W / 2 + 0.6, depth, 0.5, 3), s * (W / 2 + post / 2), (H - W / 2 + 0.6) / 2, 0));
  const arc = new T.TorusGeometry(W / 2 + post / 2, post / 2, 14, 48, Math.PI);
  b.add("Arch", at(arc, 0, H - W / 2, 0, 0, 0, 0, 1, 1, depth / post));
  // a keystone
  b.add("Arch", at(rbox(1.6, 2, depth + 0.3, 0.3, 2), 0, H + post / 2 - 0.2, 0));
  // the leaves: square to the spring line, a half disc above (the fanlight)
  for (const s of [-1, 1]) {
    b.add("Leaf", at(rbox(W / 2 - 0.1, H - W / 2, 0.5, 0.12, 2), s * (W / 4), (H - W / 2) / 2, 0.2));
    for (const y of [3.2, 7.6]) b.add("Panels", at(rbox(W / 2 - 1.6, 3.4, 0.25, 0.3, 3), s * (W / 4), y, -0.12));
    b.add("Knobs", at(new T.SphereGeometry(0.32, 16, 12), s * 0.55, 5.4, -0.15));
  }
  // the fanlight: a thin half disc of glass over the leaves
  const fan = new T.CylinderGeometry(W / 2 - 0.05, W / 2 - 0.05, 0.12, 40, 1, false, -Math.PI / 2, Math.PI);
  b.add("Fanlight", at(fan, 0, H - W / 2, 0.1, Math.PI / 2, 0, 0));
  // sunburst bars over the fanlight
  for (let k = 1; k < 6; k++) { const a = (k / 6) * Math.PI; b.add("Arch", rod([0, H - W / 2, -0.12], [Math.cos(a) * (W / 2 - 0.2), H - W / 2 + Math.sin(a) * (W / 2 - 0.2), -0.12], 0.12, 8)); }
  return b.meshes();
}
