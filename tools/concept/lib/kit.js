// Shared helpers for the concept renders: canvas textures, materials and a
// blocky Roblox-style avatar (5.2 studs tall, the size of a real R15 rig).
// 1 unit = 1 stud.
import * as THREE from "three";
import { RoundedBoxGeometry } from "three/addons/geometries/RoundedBoxGeometry.js";

export const TAU = Math.PI * 2;
export const deg = (d) => (d * Math.PI) / 180;

// A point on the floor plan: angle in degrees (0 = +X, counter-clockwise
// seen from above), radius in studs.
export function polar(angleDeg, r, y = 0) {
	const a = deg(angleDeg);
	return new THREE.Vector3(Math.cos(a) * r, y, -Math.sin(a) * r);
}

// Turns an object at polar(angle, r) to face the centre of the room.
export function faceCentre(obj, angleDeg) {
	obj.rotation.y = deg(angleDeg) + Math.PI / 2;
}

export function rbox(w, h, d, radius = 0.2, segs = 3) {
	return new RoundedBoxGeometry(w, h, d, segs, Math.min(radius, w / 2.01, h / 2.01, d / 2.01));
}

export function mat(color, o = {}) {
	return new THREE.MeshPhysicalMaterial({
		color,
		roughness: o.roughness ?? 0.35,
		metalness: o.metalness ?? 0,
		clearcoat: o.clearcoat ?? 0.6,
		clearcoatRoughness: o.clearcoatRoughness ?? 0.15,
		emissive: o.emissive ?? 0x000000,
		emissiveIntensity: o.emissiveIntensity ?? 1,
		transparent: o.transparent ?? false,
		opacity: o.opacity ?? 1,
		side: o.side ?? THREE.FrontSide,
		map: o.map ?? null,
		flatShading: o.flatShading ?? false,
		envMapIntensity: o.envMapIntensity ?? 1,
		iridescence: o.iridescence ?? 0,
		transmission: o.transmission ?? 0,
		thickness: o.thickness ?? 0,
		ior: o.ior ?? 1.5,
		depthWrite: o.depthWrite ?? true,
	});
}

// Unlit glowing material; intensity above 1 blooms.
export function glow(color, intensity = 1.6, o = {}) {
	const c = new THREE.Color(color).multiplyScalar(intensity);
	return new THREE.MeshBasicMaterial({
		color: c,
		transparent: o.transparent ?? false,
		opacity: o.opacity ?? 1,
		side: o.side ?? THREE.FrontSide,
		blending: o.additive ? THREE.AdditiveBlending : THREE.NormalBlending,
		depthWrite: o.depthWrite ?? !o.additive,
		map: o.map ?? null,
		toneMapped: false,
	});
}

export function canvasTex(w, h, draw, o = {}) {
	const c = document.createElement("canvas");
	c.width = w;
	c.height = h;
	const g = c.getContext("2d");
	draw(g, w, h);
	const t = new THREE.CanvasTexture(c);
	t.colorSpace = THREE.SRGBColorSpace;
	t.anisotropy = 8;
	if (o.repeat) {
		t.wrapS = t.wrapT = THREE.RepeatWrapping;
		t.repeat.set(o.repeat[0], o.repeat[1]);
	}
	return t;
}

export function roundRect(g, x, y, w, h, r) {
	g.beginPath();
	g.moveTo(x + r, y);
	g.arcTo(x + w, y, x + w, y + h, r);
	g.arcTo(x + w, y + h, x, y + h, r);
	g.arcTo(x, y + h, x, y, r);
	g.arcTo(x, y, x + w, y, r);
	g.closePath();
}

// Chunky outlined display text, the way the game's UI draws it.
export function outlinedText(g, text, x, y, o = {}) {
	g.save();
	g.font = o.font ?? "900 64px Rubik";
	g.textAlign = o.align ?? "center";
	g.textBaseline = o.baseline ?? "middle";
	g.lineJoin = "round";
	if (o.stroke !== false) {
		g.strokeStyle = o.strokeColor ?? "#14102a";
		g.lineWidth = o.strokeWidth ?? 10;
		g.strokeText(text, x, y);
	}
	if (o.glow) {
		g.shadowColor = o.glow;
		g.shadowBlur = o.glowBlur ?? 24;
	}
	g.fillStyle = o.color ?? "#ffffff";
	g.fillText(text, x, y);
	g.restore();
}

// Score band colours: colour, number and bar always shown together.
export function band(score, palette) {
	if (score >= 95) return { key: "gold", color: palette.gold, label: "LOCKED IN!" };
	if (score >= 85) return { key: "hot", color: palette.hot, label: score >= 90 ? "SO CLOSE" : "HOT" };
	if (score >= 50) return { key: "warm", color: palette.warm, label: "WARM" };
	return { key: "cold", color: palette.cold, label: "COLD" };
}

// --- Avatar -----------------------------------------------------------------

function faceTexture(kind) {
	return canvasTex(256, 256, (g, w, h) => {
		g.fillStyle = "#ffd9a8";
		g.fillRect(0, 0, w, h);
		g.fillStyle = "#1b1530";
		const eye = (x) => {
			g.beginPath();
			g.ellipse(x, 104, 15, 24, 0, 0, TAU);
			g.fill();
			g.fillStyle = "#fff";
			g.beginPath();
			g.arc(x + 5, 94, 6, 0, TAU);
			g.fill();
			g.fillStyle = "#1b1530";
		};
		eye(92);
		eye(164);
		g.lineWidth = 12;
		g.lineCap = "round";
		g.strokeStyle = "#1b1530";
		g.beginPath();
		if (kind === "wow") {
			g.ellipse(128, 176, 20, 26, 0, 0, TAU);
			g.fill();
		} else if (kind === "think") {
			g.moveTo(100, 176);
			g.quadraticCurveTo(128, 166, 156, 180);
			g.stroke();
		} else {
			g.arc(128, 150, 44, deg(25), deg(155));
			g.stroke();
		}
	});
}

const SKIN = 0xffcf9e;

export function avatar(o = {}) {
	const g = new THREE.Group();
	const shirt = mat(o.shirt ?? 0x3a7bff, { roughness: 0.6, clearcoat: 0.1 });
	const pants = mat(o.pants ?? 0x2a2f45, { roughness: 0.7, clearcoat: 0.05 });
	const skin = mat(SKIN, { roughness: 0.55, clearcoat: 0.2 });
	const add = (geo, m, x, y, z) => {
		const mesh = new THREE.Mesh(geo, m);
		mesh.position.set(x, y, z);
		g.add(mesh);
		return mesh;
	};
	add(rbox(0.95, 2, 0.95, 0.12), pants, -0.5, 1, 0);
	add(rbox(0.95, 2, 0.95, 0.12), pants, 0.5, 1, 0);
	add(rbox(2, 2, 1, 0.14), shirt, 0, 3, 0);
	const armL = add(rbox(0.95, 2, 0.95, 0.12), shirt, -1.5, 3, 0);
	const armR = add(rbox(0.95, 2, 0.95, 0.12), shirt, 1.5, 3, 0);
	if (o.pose === "cheer") {
		armL.rotation.z = deg(-150);
		armL.position.set(-1.9, 4.4, 0);
		armR.rotation.z = deg(150);
		armR.position.set(1.9, 4.4, 0);
	} else if (o.pose === "lean") {
		armL.rotation.x = deg(-55);
		armL.position.set(-1.5, 3.3, -0.7);
		armR.rotation.x = deg(-55);
		armR.position.set(1.5, 3.3, -0.7);
	} else if (o.pose === "point") {
		armR.rotation.x = deg(-90);
		armR.position.set(1.5, 3.6, -0.9);
	}
	// Head: rounded block with a drawn face on the front (-Z is forward).
	const headGeo = rbox(1.3, 1.25, 1.3, 0.35, 4);
	const head = add(headGeo, skin, 0, 4.65, 0);
	const face = new THREE.Mesh(
		new THREE.PlaneGeometry(1.1, 1.1),
		new THREE.MeshStandardMaterial({ map: faceTexture(o.face), roughness: 0.6, transparent: false }),
	);
	face.position.set(0, 4.65, -0.66);
	face.rotation.y = Math.PI;
	g.add(face);
	if (o.hair) {
		add(rbox(1.42, 0.45, 1.42, 0.2), mat(o.hair, { roughness: 0.5 }), 0, 5.28, 0.04);
	}
	head.userData.isHead = true;
	return g;
}
