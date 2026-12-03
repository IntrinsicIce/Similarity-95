// A podium lectern (build prompt 10.1): a white pill body 3.5 high with a
// slanted top in the player's colour and a coloured band at its foot. The
// player stands on its +z side, facing -z (the Core). Origin at the floor.
import { init, bucket, rbox, at } from "./kit.js";
export function build(THREE) {
  init(THREE);
  const b = bucket();
  b.add("Body", at(rbox(3.0, 3.0, 2.0, 0.85, 5), 0, 1.5, 0));
  b.add("Band", at(rbox(3.12, 0.38, 2.12, 0.19, 3), 0, 0.35, 0));
  // the top leans 14 degrees toward the player (+z side lower)
  b.add("Top", at(rbox(3.5, 0.42, 2.45, 0.2, 3), 0, 3.25, 0.1, -0.244, 0, 0));
  // the nameplate's frame on the face toward the Core (-z)
  b.add("Frame", at(rbox(2.7, 1.15, 0.16, 0.08, 2), 0, 2.05, -1.02));
  return b.meshes();
}
