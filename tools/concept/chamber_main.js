// Entry for chamber.html: reads ?concept=A&view=wide and renders one frame.
import * as THREE from "three";
import { RoomEnvironment } from "three/addons/environments/RoomEnvironment.js";
import { EffectComposer } from "three/addons/postprocessing/EffectComposer.js";
import { RenderPass } from "three/addons/postprocessing/RenderPass.js";
import { UnrealBloomPass } from "three/addons/postprocessing/UnrealBloomPass.js";
import { OutputPass } from "three/addons/postprocessing/OutputPass.js";
import { THEMES } from "./lib/themes.js";
import { buildChamber, podiumAngles, L } from "./lib/chamber.js";
import { polar } from "./lib/kit.js";
import { VIEWS, stateFor } from "./lib/views.js";

const q = new URLSearchParams(location.search);
const t = THEMES[q.get("concept") ?? "A"];
const view = VIEWS[q.get("view") ?? "wide"];
const W = window.innerWidth;
const H = window.innerHeight;

await document.fonts.ready;
await Promise.all(["900 40px Rubik", "800 40px Rubik", "800 20px Nunito"].map((f) => document.fonts.load(f)));

const renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
renderer.setPixelRatio(window.devicePixelRatio);
renderer.setSize(W, H);
renderer.toneMapping = THREE.NoToneMapping;
renderer.outputColorSpace = THREE.SRGBColorSpace;
document.body.prepend(renderer.domElement);

const scene = new THREE.Scene();
scene.background = new THREE.Color(t.background);
const pmrem = new THREE.PMREMGenerator(renderer);
scene.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
scene.environmentIntensity = t.envIntensity;

const state = stateFor(view, t);
const built = buildChamber(scene, t, state);
const cam = new THREE.PerspectiveCamera(view.fov, W / H, 0.1, 400);
const { pos, look } = view.camera(built, state);
cam.position.copy(pos);
cam.lookAt(look);

const composer = new EffectComposer(renderer);
composer.setPixelRatio(window.devicePixelRatio);
composer.setSize(W, H);
composer.addPass(new RenderPass(scene, cam));
composer.addPass(new UnrealBloomPass(new THREE.Vector2(W, H), t.bloom.strength, t.bloom.radius, t.bloom.threshold));
composer.addPass(new OutputPass());
composer.render();

document.getElementById("label").innerHTML = `${t.key} · ${t.name}<small>${view.title}</small>`;
document.getElementById("scale").innerHTML = view.scaleNote;
window.done = true;
