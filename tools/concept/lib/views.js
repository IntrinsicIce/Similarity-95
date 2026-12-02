// Camera positions and game moments for each render.
import * as THREE from "three";
import { polar } from "./kit.js";
import { L } from "./chamber.js";

const SPECTATORS = [
	{ angle: 186, shirt: 0xffffff, pants: 0x30344a, hair: 0x2a1a10, pose: "lean", face: "think" },
	{ angle: 168, shirt: 0xff9f1c, pants: 0x1c2a4a, hair: 0x111111, pose: "cheer", face: "wow" },
	{ angle: 262, shirt: 0x7a4dff, pants: 0x30344a, hair: 0xd9a441, pose: "lean", face: "smile" },
	{ angle: 318, shirt: 0x2ec4b6, pants: 0x22263a, hair: 0x5a2d12, pose: "lean", face: "think" },
	{ angle: 92, shirt: 0xff5d8f, pants: 0x22263a, hair: 0x111111, pose: "cheer", face: "wow" },
	{ angle: 140, shirt: 0xffe066, pants: 0x30344a, hair: 0x3b2414, pose: "lean", face: "smile" },
];

const BASE = {
	players: 6,
	setter: 0,
	round: 1,
	stage: 1,
	points: [3, 2, 1, 4, 0, 2],
	spectators: SPECTATORS,
};

const CLUES_HOT = [
	{ word: "BARK", score: 61.3 },
	{ word: "LEASH", score: 83.4 },
	{ word: "FETCH", score: 88.0 },
	{ word: "KENNEL", score: 91.2 },
];
const CLUES_95 = [...CLUES_HOT.slice(1), { word: "PUPPY", score: 96.4 }];

export const VIEWS = {
	wide: {
		title: "Wide from the gallery · clue phase, a SO CLOSE 91.2%",
		fov: 66,
		scaleNote: "True scale · avatars 5 studs tall · floor 80 studs across · Core 16 up",
		state: { clues: CLUES_HOT, latest: CLUES_HOT[3], cluesLeft: 4, timeText: "0:41", timeFrac: 0.55, locked: [3] },
		camera: (b) => {
			const pos = polar(228.75, 39.2, L.galleryY + 8.5);
			const look = polar(20, 6, 9.5);
			return { pos, look };
		},
	},
	guesser: {
		title: "A guesser's view · the raised setter and the Core · the 95% jackpot",
		fov: 66,
		scaleNote: "Camera at the guesser's podium (eye height) · setter's lift raised 5 studs",
		state: { clues: CLUES_95, latest: CLUES_95[3], cluesLeft: 3, timeText: "0:27", timeFrac: 0.36, jackpot: true, hideSeat: 2, locked: [], poses: { 1: "cheer", 4: "cheer" }, faces: { 1: "wow", 3: "wow", 4: "wow" } },
		camera: (b) => {
			const a = b.angles[2];
			const pos = polar(a, L.podR + 1.2, 6.2);
			const setter = polar(b.angles[0], L.podR, L.setterRise + 4.5);
			const core = new THREE.Vector3(0, L.coreY + 2.5, 0);
			const look = setter.clone().lerp(core, 0.5);
			return { pos, look };
		},
	},
};

export function stateFor(view, t) {
	return { ...BASE, ...view.state };
}
