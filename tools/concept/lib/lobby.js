// The Atrium (build prompt 11.1): a bright open-air round plaza in golden-hour
// light, the chamber hall's curved front with six doors and pads, a giant Core
// sculpture in the middle, kiosks round it, and a world beyond.
import * as THREE from "three";
import { TAU, deg, polar, faceCentre, rbox, mat, glow, canvasTex, roundRect, outlinedText, avatar } from "./kit.js";

const PAL = {
	stone: "#f3e3c8",
	stoneDark: "#e2c9a2",
	trim: 0xffffff,
	teal: 0x19c6c0,
	coral: 0xff6b5a,
	gold: 0xffc23d,
	violet: 0x7a5cff,
	hall: 0xf7efe2,
	hallDeep: 0x2a3a7a,
};

function skyTexture() {
	return canvasTex(64, 1024, (g, w, h) => {
		const lg = g.createLinearGradient(0, 0, 0, h);
		lg.addColorStop(0, "#2f6fd6");
		lg.addColorStop(0.38, "#7fb8f0");
		lg.addColorStop(0.47, "#ffd9a8");
		lg.addColorStop(0.5, "#ffb98a");
		lg.addColorStop(0.55, "#e9a37c");
		lg.addColorStop(1, "#c88a6a");
		g.fillStyle = lg;
		g.fillRect(0, 0, w, h);
	});
}

function plazaTexture() {
	return canvasTex(2048, 2048, (g, w, h) => {
		const cx = w / 2;
		const s = w / 2 / 100; // 100 studs radius
		g.fillStyle = "#8fd16a";
		g.fillRect(0, 0, w, h);
		// Paving rings.
		for (let r = 70; r > 0; r -= 4) {
			g.beginPath();
			g.arc(cx, cx, r * s, 0, TAU);
			g.fillStyle = (r / 4) % 2 ? PAL.stone : PAL.stoneDark;
			g.fill();
		}
		// Radial joints.
		g.strokeStyle = "rgba(170,130,90,0.35)";
		g.lineWidth = 0.15 * s;
		for (let i = 0; i < 72; i++) {
			const a = deg(i * 5);
			g.beginPath();
			g.moveTo(cx + Math.cos(a) * 14 * s, cx + Math.sin(a) * 14 * s);
			g.lineTo(cx + Math.cos(a) * 70 * s, cx + Math.sin(a) * 70 * s);
			g.stroke();
		}
		// Teal inlay ring and a coral star path towards the hall.
		g.lineWidth = 1.4 * s;
		g.strokeStyle = "#19c6c0";
		g.beginPath();
		g.arc(cx, cx, 26 * s, 0, TAU);
		g.stroke();
		g.lineWidth = 0.6 * s;
		g.strokeStyle = "#ffffff";
		g.beginPath();
		g.arc(cx, cx, 70 * s, 0, TAU);
		g.stroke();
	});
}

function signTexture(lines, accent) {
	return canvasTex(1024, 320, (g, w, h) => {
		roundRect(g, 8, 8, w - 16, h - 16, 48);
		g.fillStyle = "#1b1f4a";
		g.fill();
		g.lineWidth = 12;
		g.strokeStyle = accent;
		g.stroke();
		outlinedText(g, lines[0], w / 2, 108, { font: "900 92px Rubik", color: "#ffffff", strokeWidth: 10 });
		outlinedText(g, lines[1], w / 2, 222, { font: "900 74px Rubik", color: accent, strokeWidth: 9 });
	});
}

function kioskSign(text, accent) {
	return canvasTex(512, 160, (g, w, h) => {
		roundRect(g, 6, 6, w - 12, h - 12, 40);
		g.fillStyle = accent;
		g.fill();
		outlinedText(g, text, w / 2, h / 2 + 4, { font: "900 64px Rubik", color: "#ffffff", strokeWidth: 10 });
	});
}

function coreSculpture(root) {
	const g = new THREE.Group();
	root.add(g);
	const plinth = new THREE.Mesh(new THREE.CylinderGeometry(9, 11, 3, 64), mat(0xffffff, { roughness: 0.3 }));
	plinth.position.y = 1.5;
	g.add(plinth);
	const pool = new THREE.Mesh(new THREE.CylinderGeometry(14, 14, 0.8, 64, 1, true), mat(0xffffff, { roughness: 0.3, side: THREE.DoubleSide }));
	pool.position.y = 0.4;
	g.add(pool);
	const water = new THREE.Mesh(new THREE.RingGeometry(11, 14, 64), mat(0x3fd8ff, { roughness: 0.05, clearcoat: 1, emissive: 0x0a6a88, emissiveIntensity: 0.5 }));
	water.rotation.x = -Math.PI / 2;
	water.position.y = 0.6;
	g.add(water);
	const core = new THREE.Group();
	core.position.y = 14;
	core.scale.setScalar(1.8);
	g.add(core);
	const gemGeo = new THREE.OctahedronGeometry(2.3, 1);
	gemGeo.scale(1, 1.45, 1);
	core.add(new THREE.Mesh(gemGeo, mat(0xffe6a0, { flatShading: true, roughness: 0.1, metalness: 0.3, emissive: 0xffb84a, emissiveIntensity: 0.35 })));
	const rings = [
		[3.5, [deg(38), deg(20), 0], PAL.teal],
		[4.3, [deg(-30), deg(-40), deg(10)], PAL.coral],
		[5.1, [deg(82), 0, deg(30)], PAL.gold],
	];
	for (const [r, rot, c] of rings) {
		const ring = new THREE.Mesh(new THREE.TorusGeometry(r, 0.38, 16, 96), mat(c, { roughness: 0.2, metalness: 0.4 }));
		ring.rotation.set(...rot);
		core.add(ring);
	}
	// Column holding it up.
	const col = new THREE.Mesh(new THREE.CylinderGeometry(0.9, 1.4, 6, 32), mat(0xffffff, { roughness: 0.3 }));
	col.position.y = 6;
	g.add(col);
}

function hall(root) {
	// The chamber hall: a big drum with a dome, its front curving round the
	// north side of the plaza with six doors and a pad before each.
	const R = 62;
	const a0 = 45;
	const a1 = 135;
	const H = 34;
	const facade = new THREE.Mesh(
		new THREE.CylinderGeometry(R, R, H, 96, 1, true, deg(a0 + 90), deg(a1 - a0)),
		mat(PAL.hall, { roughness: 0.4, clearcoat: 0.4, side: THREE.DoubleSide }),
	);
	facade.position.y = H / 2;
	root.add(facade);
	// Drum and dome behind the facade.
	const drumC = polar(90, R + 52, 0);
	const drum = new THREE.Mesh(new THREE.CylinderGeometry(48, 48, 40, 96), mat(PAL.hall, { roughness: 0.4 }));
	drum.position.copy(drumC).setY(20);
	root.add(drum);
	const dome = new THREE.Mesh(new THREE.SphereGeometry(48, 64, 32, 0, TAU, 0, Math.PI / 2), mat(PAL.hallDeep, { roughness: 0.25, clearcoat: 1 }));
	dome.scale.y = 0.45;
	dome.position.copy(drumC).setY(40);
	root.add(dome);
	const oculus = new THREE.Mesh(new THREE.TorusGeometry(9, 0.8, 12, 64), mat(PAL.gold, { metalness: 0.6, roughness: 0.2 }));
	oculus.rotation.x = Math.PI / 2;
	oculus.position.copy(drumC).setY(61.5);
	root.add(oculus);
	// Cornice bands.
	for (const [y, c, t] of [
		[H, PAL.gold, 0.9],
		[22, 0xffffff, 0.5],
		[0.6, 0xffffff, 0.6],
	]) {
		const band = new THREE.Mesh(new THREE.TorusGeometry(R - 0.4, t, 8, 96, deg(a1 - a0)), mat(c, { roughness: 0.3, metalness: c === PAL.gold ? 0.5 : 0 }));
		band.rotation.x = Math.PI / 2;
		band.rotation.z = -deg(a1);
		band.position.y = y;
		root.add(band);
	}
	const signs = [
		["FULL · 3/6 · ~20 MIN", "STARTING 9"],
		["QUICK · 2/6 · ~10 MIN", "WAITING"],
		["FULL · 5/6 · ~28 MIN", "LIVE · WATCH"],
		["OPEN TABLE", "STAND HERE"],
		["QUICK · 4/6 · ~12 MIN", "STARTING 4"],
		["OPEN TABLE", "STAND HERE"],
	];
	const accents = ["#19c6c0", "#ff6b5a", "#ffc23d", "#7a5cff", "#3ee07a", "#ff6bd5"];
	for (let i = 0; i < 6; i++) {
		const a = a0 + 9 + i * ((a1 - a0 - 18) / 5);
		const g = new THREE.Group();
		g.position.copy(polar(a, R - 0.6, 0));
		faceCentre(g, a);
		root.add(g);
		const frame = mat(0xffffff, { roughness: 0.25, clearcoat: 1 });
		const accent = new THREE.Color(accents[i]);
		for (const x of [-6, 6]) {
			const post = new THREE.Mesh(rbox(2, 18, 2, 0.6), frame);
			post.position.set(x, 9, -0.6);
			g.add(post);
		}
		const arch = new THREE.Mesh(new THREE.TorusGeometry(6, 1, 12, 32, Math.PI), frame);
		arch.position.set(0, 18, -0.6);
		g.add(arch);
		const doorTex = canvasTex(256, 512, (cg, w, h) => {
			const lg = cg.createLinearGradient(0, 0, 0, h);
			lg.addColorStop(0, "#" + accent.clone().multiplyScalar(0.5).getHexString());
			lg.addColorStop(1, "#" + accent.getHexString());
			cg.fillStyle = lg;
			cg.fillRect(0, 0, w, h);
			cg.strokeStyle = "rgba(255,255,255,0.6)";
			cg.lineWidth = 8;
			cg.beginPath();
			cg.moveTo(w / 2, 0);
			cg.lineTo(w / 2, h);
			cg.stroke();
			for (const y of [0.3, 0.7]) {
				roundRect(cg, 30, h * y - 60, w / 2 - 50, 120, 20);
				cg.stroke();
				roundRect(cg, w / 2 + 20, h * y - 60, w / 2 - 50, 120, 20);
				cg.stroke();
			}
		});
		const door = new THREE.Mesh(new THREE.PlaneGeometry(10, 16), mat(0xffffff, { map: doorTex, roughness: 0.25, clearcoat: 1 }));
		door.position.set(0, 8, -0.3);
		door.rotation.y = Math.PI;
		g.add(door);
		const sign = new THREE.Mesh(new THREE.PlaneGeometry(13, 4.06), glow(0xffffff, 1.0, { map: signTexture(signs[i], accents[i]) }));
		sign.position.set(0, 27.5, -1.2);
		sign.rotation.y = Math.PI;
		g.add(sign);
		// The pad: stand here to join this table.
		const pad = new THREE.Mesh(new THREE.CylinderGeometry(6, 6, 0.4, 64), mat(0xffffff, { roughness: 0.3 }));
		pad.position.set(0, 0.2, -9);
		g.add(pad);
		const padRing = new THREE.Mesh(new THREE.TorusGeometry(5.6, 0.3, 8, 64), glow(accent, 1.4));
		padRing.rotation.x = Math.PI / 2;
		padRing.position.set(0, 0.42, -9);
		g.add(padRing);
		const padTop = new THREE.Mesh(new THREE.CircleGeometry(5.2, 48), mat(accent, { roughness: 0.3, emissive: accent, emissiveIntensity: 0.25 }));
		padTop.rotation.x = -Math.PI / 2;
		padTop.position.set(0, 0.42, -9);
		g.add(padTop);
		const count = [3, 2, 0, 0, 4, 1][i];
		for (let k = 0; k < count; k++) {
			const av = avatar({ shirt: [0xff6b5a, 0x19c6c0, 0xffc23d, 0x7a5cff][k % 4], pants: 0x2a2f45, hair: 0x3b2414, face: "smile" });
			av.position.set(-3 + k * 2.2, 0.4, -9 + (k % 2) * 1.5);
			av.rotation.y = Math.PI + (k - 1) * 0.3;
			g.add(av);
		}
	}
}

function kiosks(root) {
	const list = [
		{ a: 200, name: "DAILY WORD", c: "#ff6b5a" },
		{ a: 232, name: "CORE LAB", c: "#19c6c0" },
		{ a: 268, name: "CRATES", c: "#7a5cff" },
		{ a: 304, name: "WORD BOOK", c: "#3ea0ff" },
		{ a: 336, name: "STORE", c: "#ffb020" },
		{ a: 170, name: "LEADERBOARD", c: "#3ee07a" },
	];
	for (const k of list) {
		const g = new THREE.Group();
		g.position.copy(polar(k.a, 38, 0));
		faceCentre(g, k.a);
		root.add(g);
		const col = new THREE.Color(k.c);
		const base = new THREE.Mesh(rbox(8, 4, 5, 1.2, 3), mat(0xffffff, { roughness: 0.3 }));
		base.position.y = 2;
		g.add(base);
		const stripe = new THREE.Mesh(rbox(8.1, 0.8, 5.1, 0.4, 2), mat(col, { roughness: 0.3 }));
		stripe.position.y = 3.2;
		g.add(stripe);
		for (const x of [-3.4, 3.4]) {
			const post = new THREE.Mesh(new THREE.CylinderGeometry(0.3, 0.3, 5, 12), mat(0xffffff));
			post.position.set(x, 6.5, 1.5);
			g.add(post);
		}
		const canopy = new THREE.Mesh(new THREE.CylinderGeometry(0.1, 5.8, 2.4, 32, 1, false), mat(col, { roughness: 0.35 }));
		canopy.scale.z = 0.7;
		canopy.position.set(0, 10, 0.6);
		g.add(canopy);
		const sign = new THREE.Mesh(new THREE.PlaneGeometry(7, 2.2), glow(0xffffff, 1.0, { map: kioskSign(k.name, k.c) }));
		sign.position.set(0, 2.2, -2.56);
		sign.rotation.y = Math.PI;
		g.add(sign);
	}
	// Aura mannequins on plinths.
	for (let i = 0; i < 3; i++) {
		const a = 146 - i * 8;
		const p = new THREE.Mesh(new THREE.CylinderGeometry(2, 2.3, 1.6, 32), mat(0xffffff));
		p.position.copy(polar(a, 46, 0.8));
		root.add(p);
		const av = avatar({ shirt: [0x7a5cff, 0xff6b5a, 0x19c6c0][i], pants: 0x23263a, hair: 0x111111, pose: "cheer", face: "wow" });
		av.position.copy(polar(a, 46, 1.6));
		faceCentre(av, a);
		root.add(av);
		const aura = new THREE.Mesh(new THREE.SphereGeometry(4, 24, 16), glow([0xb48cff, 0xffa08a, 0x7ff0ea][i], 1.1, { transparent: true, opacity: 0.25, additive: true }));
		aura.scale.y = 1.4;
		aura.position.copy(polar(a, 46, 4.6));
		root.add(aura);
	}
}

function world(root) {
	// Grass to the horizon, rolling hills and a skyline.
	const grass = new THREE.Mesh(new THREE.CircleGeometry(900, 64), mat(0x7cc85a, { roughness: 0.9, clearcoat: 0 }));
	grass.rotation.x = -Math.PI / 2;
	grass.position.y = -0.05;
	root.add(grass);
	let seed = 11;
	const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);
	for (let i = 0; i < 26; i++) {
		const a = rnd() * 360;
		const r = 320 + rnd() * 220;
		const hill = new THREE.Mesh(new THREE.SphereGeometry(60 + rnd() * 70, 24, 12), mat(i % 2 ? 0x6ab84e : 0x84cf62, { roughness: 0.9, clearcoat: 0 }));
		hill.scale.y = 0.35;
		hill.position.copy(polar(a, r, -8));
		root.add(hill);
	}
	const towerCols = [0xf6efe6, 0xdfe9f7, 0xffe4cc, 0xcfe0ff];
	for (let i = 0; i < 46; i++) {
		const a = 190 + rnd() * 160;
		const r = 230 + rnd() * 60;
		const h = 30 + rnd() * 70;
		const w = 12 + rnd() * 14;
		const tower = new THREE.Mesh(rbox(w, h, w, 2, 2), mat(towerCols[i % 4], { roughness: 0.4 }));
		tower.position.copy(polar(a, r, h / 2));
		root.add(tower);
	}
	// Trees round the plaza edge.
	for (let i = 0; i < 28; i++) {
		const a = i * (360 / 28) + 6;
		if (a > 40 && a < 140) continue;
		const trunk = new THREE.Mesh(new THREE.CylinderGeometry(0.5, 0.7, 5, 10), mat(0x8a5a3a, { roughness: 0.8 }));
		trunk.position.copy(polar(a, 66, 2.5));
		root.add(trunk);
		const crown = new THREE.Mesh(new THREE.SphereGeometry(4, 20, 14), mat(i % 3 ? 0x4fbf5a : 0x6fd36a, { roughness: 0.7, clearcoat: 0.2 }));
		crown.position.copy(polar(a, 66, 7.5));
		root.add(crown);
		const planter = new THREE.Mesh(new THREE.CylinderGeometry(2.4, 2, 1.6, 20), mat(0xffffff, { roughness: 0.3 }));
		planter.position.copy(polar(a, 66, 0.8));
		root.add(planter);
	}
}

export function buildLobby(scene) {
	const root = new THREE.Group();
	scene.add(root);
	const sky = new THREE.Mesh(new THREE.SphereGeometry(1200, 32, 16), new THREE.MeshBasicMaterial({ map: skyTexture(), side: THREE.BackSide, toneMapped: false }));
	root.add(sky);
	const sun = new THREE.Mesh(new THREE.CircleGeometry(40, 48), glow(0xfff0c8, 1.6));
	sun.position.copy(polar(250, 1100, 120));
	sun.lookAt(0, 0, 0);
	root.add(sun);
	const plaza = new THREE.Mesh(new THREE.CircleGeometry(100, 128), mat(0xffffff, { map: plazaTexture(), roughness: 0.6, clearcoat: 0.1 }));
	plaza.rotation.x = -Math.PI / 2;
	root.add(plaza);
	world(root);
	hall(root);
	coreSculpture(root);
	kiosks(root);
	// Players milling about.
	const walkers = [
		[210, 20], [250, 24], [300, 18], [330, 28], [160, 22], [190, 30], [280, 30], [20, 30],
	];
	walkers.forEach(([a, r], i) => {
		const av = avatar({ shirt: [0xff6b5a, 0x19c6c0, 0xffc23d, 0x7a5cff, 0x3ee07a, 0xff6bd5][i % 6], pants: 0x2a2f45, hair: [0x3b2414, 0x111111, 0xd9a441][i % 3], face: "smile" });
		av.position.copy(polar(a, r, 0));
		av.rotation.y = rnd2(i) * TAU;
		root.add(av);
	});
	// Golden-hour light: a low warm sun and a blue sky fill.
	scene.add(new THREE.HemisphereLight(0xbfdcff, 0xd9a878, 0.62));
	const dir = new THREE.DirectionalLight(0xffd29a, 1.45);
	dir.position.copy(polar(250, 200, 70));
	scene.add(dir);
	return root;
}

function rnd2(i) {
	return ((i * 7919) % 97) / 97;
}
