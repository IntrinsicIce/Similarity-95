// Entry for lobby.html: the Atrium concept render.
import * as THREE from "three";
import { RoomEnvironment } from "three/addons/environments/RoomEnvironment.js";
import { EffectComposer } from "three/addons/postprocessing/EffectComposer.js";
import { RenderPass } from "three/addons/postprocessing/RenderPass.js";
import { UnrealBloomPass } from "three/addons/postprocessing/UnrealBloomPass.js";
import { OutputPass } from "three/addons/postprocessing/OutputPass.js";
import { buildLobby } from "./lib/lobby.js";
import { polar } from "./lib/kit.js";

const q = new URLSearchParams(location.search);
const W = window.innerWidth;
const H = window.innerHeight;
await document.fonts.ready;
await Promise.all(["900 40px Rubik", "800 20px Nunito"].map((f) => document.fonts.load(f)));
const renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
renderer.setPixelRatio(window.devicePixelRatio);
renderer.setSize(W, H);
renderer.toneMapping = THREE.NoToneMapping;
renderer.outputColorSpace = THREE.SRGBColorSpace;
document.body.prepend(renderer.domElement);
const scene = new THREE.Scene();
const pmrem = new THREE.PMREMGenerator(renderer);
scene.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
scene.environmentIntensity = 0.45;
buildLobby(scene);
const cam = new THREE.PerspectiveCamera(58, W / H, 0.5, 3000);
const view = q.get("view") ?? "front";
if (view === "front") {
	cam.position.copy(polar(268, 92, 36));
	cam.lookAt(polar(90, 30, 12));
} else {
	cam.position.copy(polar(120, 48, 9));
	cam.lookAt(polar(250, 30, 6));
}
const composer = new EffectComposer(renderer);
composer.setPixelRatio(window.devicePixelRatio);
composer.setSize(W, H);
composer.addPass(new RenderPass(scene, cam));
composer.addPass(new UnrealBloomPass(new THREE.Vector2(W, H), 0.4, 0.5, 1.15));
composer.addPass(new OutputPass());
composer.render();
document.getElementById("label").innerHTML = `THE ATRIUM · LOBBY<small>${view === "front" ? "Golden-hour plaza · the chamber hall with six table doors and pads · the Core sculpture" : "From the doors · kiosks round the Core sculpture · a world beyond"}</small>`;
document.getElementById("scale").innerHTML = "True scale · avatars 5 studs tall · doors 10 × 16 studs";
window.done = true;
