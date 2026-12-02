// Builds the round chamber from build prompt 10.1 at true scale (studs) in one
// of the three concept looks. Every size here comes from the layout table so
// the renders can be checked against an avatar.
import * as THREE from "three";
import { Reflector } from "three/addons/objects/Reflector.js";
import {
	TAU,
	deg,
	polar,
	faceCentre,
	rbox,
	mat,
	glow,
	canvasTex,
	roundRect,
	outlinedText,
	band,
	avatar,
} from "./kit.js";

export const L = {
	floorR: 40,
	daisR: 7,
	daisH: 0.8,
	coreY: 16,
	rings: [9, 12, 15, 18],
	podR: 25,
	liftR: 3.5,
	lecternH: 3.5,
	setterRise: 5,
	wallH: 18,
	panels: 24,
	doorW: 10,
	doorH: 16,
	galleryY: 18,
	galleryInner: 32,
	balustradeH: 3.5,
	displayLo: 29,
	displayHi: 37,
	domeLo: 44,
	domeHi: 56,
	oculusR: 9,
};

// Podiums sit at the centres of wall panels, so each colour strip is centred
// on a panel and the entrance fills the panel in a gap between two podiums.
export function podiumAngles(n) {
	const step = 360 / n;
	return Array.from({ length: n }, (_, i) => 7.5 + i * step);
}
export function entranceAngle(n) {
	const step = 360 / n;
	// Middle of the gap between podium 0 and 1, snapped to a panel centre.
	return 7.5 + Math.round(step / 2 / 15) * 15;
}

// --- Textures ---------------------------------------------------------------

function panelTexture(p, w = 512, h = 1024) {
	return canvasTex(w, h, (g) => {
		const grad = g.createLinearGradient(0, 0, w * 0.4, h);
		grad.addColorStop(0, p.light);
		grad.addColorStop(0.35, p.base);
		grad.addColorStop(1, p.deep);
		g.fillStyle = grad;
		g.fillRect(0, 0, w, h);
		// Raised inset panel: soft bevel lit from the upper left.
		const m = w * 0.09;
		roundRect(g, m, m, w - 2 * m, h - 2 * m, w * 0.08);
		g.fillStyle = p.deep;
		g.globalAlpha = 0.35;
		g.fill();
		g.globalAlpha = 1;
		roundRect(g, m + 6, m + 6, w - 2 * m - 12, h - 2 * m - 12, w * 0.07);
		const ig = g.createLinearGradient(0, m, w * 0.3, h - m);
		ig.addColorStop(0, p.light);
		ig.addColorStop(0.5, p.base);
		ig.addColorStop(1, p.deep);
		g.fillStyle = ig;
		g.fill();
		g.lineWidth = 5;
		g.strokeStyle = p.rim;
		g.globalAlpha = 0.55;
		g.beginPath();
		g.moveTo(m + 10, h - m - 40);
		g.lineTo(m + 10, m + 30);
		g.quadraticCurveTo(m + 10, m + 10, m + 40, m + 10);
		g.lineTo(w - m - 40, m + 10);
		g.stroke();
		g.globalAlpha = 1;
		// Gloss streak.
		const gl = g.createLinearGradient(0, 0, w, 0);
		gl.addColorStop(0, "rgba(255,255,255,0)");
		gl.addColorStop(0.25, "rgba(255,255,255,0.10)");
		gl.addColorStop(0.32, "rgba(255,255,255,0)");
		g.fillStyle = gl;
		g.fillRect(m, m, w - 2 * m, h - 2 * m);
	});
}

function floorTexture(t) {
	const f = t.floor;
	return canvasTex(2048, 2048, (g, w, h) => {
		const cx = w / 2;
		const cy = h / 2;
		const R = w / 2;
		const s = R / L.floorR; // px per stud
		if (f.kind === "candy") {
			for (let i = 0; i < 24; i++) {
				g.beginPath();
				g.moveTo(cx, cy);
				g.arc(cx, cy, R, deg(i * 15), deg(i * 15 + 15));
				g.closePath();
				g.fillStyle = i % 2 ? f.a : f.b;
				g.fill();
			}
			// Soft shading towards the walls.
			const rg = g.createRadialGradient(cx, cy, R * 0.2, cx, cy, R);
			rg.addColorStop(0, "rgba(255,255,255,0.25)");
			rg.addColorStop(1, "rgba(80,20,140,0.35)");
			g.fillStyle = rg;
			g.fillRect(0, 0, w, h);
			// Big candy ring band under the podiums.
			g.lineWidth = 7 * s;
			g.strokeStyle = f.inlay;
			g.beginPath();
			g.arc(cx, cy, 25 * s, 0, TAU);
			g.stroke();
			g.lineWidth = 0.6 * s;
			g.strokeStyle = "#ffffff";
			for (const r of [21.3, 28.7]) {
				g.beginPath();
				g.arc(cx, cy, r * s, 0, TAU);
				g.stroke();
			}
			// Star dots.
			g.fillStyle = "#ffffff";
			for (let i = 0; i < 48; i++) {
				const a = deg(i * 7.5 + 3.75);
				const r = 33 * s;
				g.beginPath();
				g.arc(cx + Math.cos(a) * r, cy + Math.sin(a) * r, 0.45 * s, 0, TAU);
				g.fill();
			}
			return;
		}
		if (f.kind === "slate") {
			const rg = g.createRadialGradient(cx, cy, 0, cx, cy, R);
			rg.addColorStop(0, "#3a4258");
			rg.addColorStop(1, "#20242f");
			g.fillStyle = rg;
			g.fillRect(0, 0, w, h);
			g.strokeStyle = f.line;
			g.globalAlpha = 0.35;
			g.lineWidth = 0.1 * s;
			for (let i = 0; i < 24; i++) {
				const a = deg(i * 15);
				g.beginPath();
				g.moveTo(cx + Math.cos(a) * 19.5 * s, cy + Math.sin(a) * 19.5 * s);
				g.lineTo(cx + Math.cos(a) * 39.6 * s, cy + Math.sin(a) * 39.6 * s);
				g.stroke();
			}
			for (const r of [21, 29, 34]) {
				g.beginPath();
				g.arc(cx, cy, r * s, 0, TAU);
				g.stroke();
			}
			g.globalAlpha = 1;
			return;
		}
		g.fillStyle = f.kind === "glass" ? "#05060d" : "#f4f7fc";
		g.fillRect(0, 0, w, h);
		if (f.kind === "glass") {
			const rg = g.createRadialGradient(cx, cy, 0, cx, cy, R);
			rg.addColorStop(0, "#121a3d");
			rg.addColorStop(0.5, "#070a1c");
			rg.addColorStop(1, "#04050c");
			g.fillStyle = rg;
			g.fillRect(0, 0, w, h);
			// Fine gold inlay: radial spokes between rings, a band under podiums.
			g.strokeStyle = f.line;
			g.globalAlpha = 0.55;
			g.lineWidth = 0.12 * s;
			for (let i = 0; i < 48; i++) {
				const a = deg(i * 7.5);
				g.beginPath();
				g.moveTo(cx + Math.cos(a) * 19 * s, cy + Math.sin(a) * 19 * s);
				g.lineTo(cx + Math.cos(a) * 21 * s, cy + Math.sin(a) * 21 * s);
				g.stroke();
				g.beginPath();
				g.moveTo(cx + Math.cos(a) * 29 * s, cy + Math.sin(a) * 29 * s);
				g.lineTo(cx + Math.cos(a) * 39.5 * s, cy + Math.sin(a) * 39.5 * s);
				g.stroke();
			}
			g.lineWidth = 0.18 * s;
			for (const r of [21, 29, 34, 39.4]) {
				g.beginPath();
				g.arc(cx, cy, r * s, 0, TAU);
				g.stroke();
			}
			g.globalAlpha = 1;
		} else {
			// White ceramic with faint circuit traces.
			const rg = g.createRadialGradient(cx, cy, 0, cx, cy, R);
			rg.addColorStop(0, "#ffffff");
			rg.addColorStop(1, "#e2eaf6");
			g.fillStyle = rg;
			g.fillRect(0, 0, w, h);
			g.strokeStyle = "#b9e9ff";
			g.lineWidth = 0.14 * s;
			g.globalAlpha = 0.8;
			for (let i = 0; i < 36; i++) {
				const a = deg(i * 10 + 5);
				const r0 = 19.5 * s;
				const r1 = (i % 3 === 0 ? 39 : i % 3 === 1 ? 34 : 30) * s;
				g.beginPath();
				g.moveTo(cx + Math.cos(a) * r0, cy + Math.sin(a) * r0);
				g.lineTo(cx + Math.cos(a) * r1, cy + Math.sin(a) * r1);
				const a2 = a + deg(3);
				g.lineTo(cx + Math.cos(a2) * (r1 + 0.8 * s), cy + Math.sin(a2) * (r1 + 0.8 * s));
				g.stroke();
				g.fillStyle = "#8fe9ff";
				g.beginPath();
				g.arc(cx + Math.cos(a2) * (r1 + 0.8 * s), cy + Math.sin(a2) * (r1 + 0.8 * s), 0.35 * s, 0, TAU);
				g.fill();
			}
			g.globalAlpha = 1;
			g.lineWidth = 0.25 * s;
			g.strokeStyle = "#d4e2f3";
			for (const r of [21, 29, 39.4]) {
				g.beginPath();
				g.arc(cx, cy, r * s, 0, TAU);
				g.stroke();
			}
		}
	});
}

// The ring display content for one 60° copy (four segments).
function displayTexture(t, state) {
	const d = t.display;
	const W = 2048;
	const H = 392;
	return canvasTex(W, H, (g) => {
		g.fillStyle = d.bg;
		g.fillRect(0, 0, W, H);
		const font = t.font;
		// Left block: the setter and the stage.
		const setterCol = "#" + new THREE.Color(t.players[state.setter]).getHexString();
		roundRect(g, 24, 28, 470, H - 56, 28);
		g.fillStyle = d.panel;
		g.fill();
		g.fillStyle = setterCol;
		roundRect(g, 24, 28, 22, H - 56, 11);
		g.fill();
		outlinedText(g, `${t.names[state.setter]} IS SETTING`, 270, 120, {
			font: `900 58px ${font}`,
			color: d.text,
			strokeWidth: 8,
		});
		outlinedText(g, `STAGE ${state.stage}  ·  ROUND ${state.round}`, 270, 205, {
			font: `800 44px ${font}`,
			color: d.accent,
			strokeWidth: 7,
		});
		outlinedText(g, `CLUES LEFT ${state.cluesLeft}`, 270, 285, {
			font: `800 40px ${font}`,
			color: d.dim,
			strokeWidth: 6,
		});
		// Middle: the clue history with scores and bars.
		const x0 = 530;
		const cw = 1120;
		const rows = state.clues.slice(-4);
		const rh = (H - 56) / 4;
		rows.forEach((c, i) => {
			const y = 28 + i * rh;
			const b = band(c.score, t.bands);
			roundRect(g, x0, y + 6, cw, rh - 12, 18);
			g.fillStyle = d.panel;
			g.fill();
			// Bar.
			roundRect(g, x0 + 360, y + rh / 2 - 14, 520, 28, 14);
			g.fillStyle = "rgba(255,255,255,0.12)";
			g.fill();
			roundRect(g, x0 + 360, y + rh / 2 - 14, (520 * c.score) / 100, 28, 14);
			g.fillStyle = b.color;
			g.fill();
			outlinedText(g, c.word, x0 + 30, y + rh / 2 + 2, {
				font: `900 48px ${font}`,
				align: "left",
				color: d.text,
				strokeWidth: 7,
			});
			outlinedText(g, `${c.score.toFixed(1)}%`, x0 + cw - 30, y + rh / 2 + 2, {
				font: `900 50px ${font}`,
				align: "right",
				color: b.color,
				strokeWidth: 8,
			});
		});
		// Right: the timer ring.
		const tx = 1820;
		const ty = H / 2;
		g.lineWidth = 26;
		g.strokeStyle = "rgba(255,255,255,0.15)";
		g.beginPath();
		g.arc(tx, ty, 130, 0, TAU);
		g.stroke();
		g.strokeStyle = d.accent;
		g.lineCap = "round";
		g.beginPath();
		g.arc(tx, ty, 130, -Math.PI / 2, -Math.PI / 2 + TAU * state.timeFrac);
		g.stroke();
		outlinedText(g, state.timeText, tx, ty + 4, { font: `900 84px ${font}`, color: d.text, strokeWidth: 9 });
	});
}

function nameplateTexture(t, i, state) {
	const col = "#" + new THREE.Color(t.players[i]).getHexString();
	return canvasTex(512, 192, (g, w, h) => {
		roundRect(g, 6, 6, w - 12, h - 12, 36);
		g.fillStyle = col;
		g.fill();
		roundRect(g, 18, 18, w - 36, h - 36, 28);
		g.fillStyle = "rgba(10,10,30,0.82)";
		g.fill();
		outlinedText(g, t.names[i], w / 2, 80, { font: `900 74px ${t.font}`, color: "#ffffff", strokeWidth: 8 });
		const pts = state.points[i];
		outlinedText(g, `${pts} PTS`, w / 2, 148, { font: `800 40px ${t.font}`, color: col, strokeWidth: 6 });
	});
}

function billboardTexture(t, clue) {
	const b = band(clue.score, t.bands);
	return canvasTex(1024, 512, (g, w, h) => {
		outlinedText(g, clue.word, w / 2, 150, {
			font: `900 120px ${t.font}`,
			color: "#ffffff",
			strokeWidth: 16,
			strokeColor: "#120c2a",
		});
		outlinedText(g, `${clue.score.toFixed(1)}%`, w / 2, 330, {
			font: `900 200px ${t.font}`,
			color: b.color,
			strokeWidth: 20,
			strokeColor: "#120c2a",
			glow: b.color,
			glowBlur: 30,
		});
		if (clue.score >= 90) {
			outlinedText(g, b.label, w / 2, 465, {
				font: `900 64px ${t.font}`,
				color: clue.score >= 95 ? "#fff6c8" : "#ffd0a8",
				strokeWidth: 10,
				strokeColor: "#120c2a",
			});
		}
	});
}

// --- Build ------------------------------------------------------------------

export function buildChamber(scene, t, state) {
	const root = new THREE.Group();
	scene.add(root);
	const n = state.players;
	const angles = podiumAngles(n);
	const doorAt = entranceAngle(n);

	// Floor.
	if (t.reflect > 0) {
		const refl = new Reflector(new THREE.CircleGeometry(L.floorR, 96), {
			textureWidth: 1024,
			textureHeight: 1024,
			color: 0x777777,
		});
		refl.rotation.x = -Math.PI / 2;
		refl.position.y = -0.02;
		root.add(refl);
	}
	const floor = new THREE.Mesh(
		new THREE.CircleGeometry(L.floorR, 128),
		mat(0xffffff, {
			map: floorTexture(t),
			roughness: t.floor.kind === "glass" ? 0.08 : 0.25,
			clearcoat: 1,
			transparent: t.reflect > 0,
			opacity: 1 - t.reflect,
			envMapIntensity: 0.6,
		}),
	);
	floor.rotation.x = -Math.PI / 2;
	floor.rotation.z = 0;
	root.add(floor);

	// Floor light rings (inside the lifts).
	L.rings.forEach((r, i) => {
		const c = t.ringSet ? t.ringSet[i % t.ringSet.length] : i % 2 && t.ringAlt ? t.ringAlt[0] : t.ring[0];
		const width = t.core.chunky ? 0.6 : 0.32;
		const ring = new THREE.Mesh(new THREE.RingGeometry(r - width / 2, r + width / 2, 160), glow(c, t.ring[1] * 0.75));
		ring.rotation.x = -Math.PI / 2;
		ring.position.y = 0.04;
		root.add(ring);
	});

	// Dais.
	const dais = new THREE.Mesh(
		new THREE.CylinderGeometry(L.daisR, L.daisR + 0.3, L.daisH, 96),
		mat(t.dais.color, { roughness: 0.2, clearcoat: 1 }),
	);
	dais.position.y = L.daisH / 2;
	root.add(dais);
	const daisTrim = new THREE.Mesh(new THREE.TorusGeometry(L.daisR + 0.02, 0.12, 8, 128), glow(t.dais.trim, 1.6));
	daisTrim.rotation.x = Math.PI / 2;
	daisTrim.position.y = L.daisH;
	root.add(daisTrim);

	buildWalls(root, t, angles, doorAt);
	buildGallery(root, t, state);
	buildDisplay(root, t, state);
	buildDome(root, t);
	const core = buildCore(root, t, state);
	buildPodiums(root, t, state, angles);
	if (t.extras.includes("marquee")) buildMarquee(root, t);
	if (t.extras.includes("cannons")) buildCannons(root, t, angles);
	if (t.extras.includes("holoGrid")) buildHolo(root, t);
	if (t.extras.includes("stairs")) buildStairs(root, t, doorAt);
	if (t.extras.includes("lounges")) buildLounges(root, t, doorAt);
	if (t.extras.includes("lamps")) buildLamps(root, t, doorAt);
	if (state.jackpot) buildJackpot(root, t);

	// Light.
	const hemi = new THREE.HemisphereLight(t.hemi[0], t.hemi[1], t.hemi[2]);
	scene.add(hemi);
	const coreLight = new THREE.PointLight(t.core.light, (t.coreLightI ?? 380) * (state.jackpot ? 1.6 : 1), 70, 1.6);
	coreLight.position.set(0, L.coreY - 7.5, 0);
	scene.add(coreLight);
	// A spotlight on every podium from the gallery fascia behind it, and a
	// stronger one on the raised setter. Nobody stands in a dark spot.
	angles.forEach((a, i) => {
		const isSetter = i === state.setter;
		const sp = new THREE.SpotLight(t.spot.color, t.spot.intensity * (isSetter ? 1.8 : 1), 60, deg(isSetter ? 16 : 20), 0.6, 1.4);
		sp.position.copy(polar(a, 14, 40));
		sp.target.position.copy(polar(a, L.podR, isSetter ? L.setterRise : 0));
		scene.add(sp, sp.target);
		if (t.extras.includes("spotBeams")) {
			// A faint visible cone so the spotlights read in the dark room.
			const from = polar(a, 14, 40);
			const to = polar(a, L.podR, isSetter ? L.setterRise : 0);
			const len = from.distanceTo(to);
			const cone = new THREE.Mesh(
				new THREE.CylinderGeometry(0.4, isSetter ? 4.2 : 3.6, len, 32, 1, true),
				glow(0xffe2a8, 1, { transparent: true, opacity: isSetter ? 0.055 : 0.03, additive: true, side: THREE.DoubleSide }),
			);
			cone.position.copy(from).add(to).multiplyScalar(0.5);
			cone.lookAt(to);
			cone.rotateX(Math.PI / 2);
			root.add(cone);
		}
	});
	return { root, core, angles, doorAt };
}

function buildWalls(root, t, angles, doorAt) {
	const step = 360 / L.panels;
	const seamW = 0.2;
	const set = t.panelSet;
	const texCache = new Map();
	const tex = (p) => {
		if (!texCache.has(p)) texCache.set(p, panelTexture(p));
		return texCache.get(p);
	};
	for (let i = 0; i < L.panels; i++) {
		const a0 = i * step;
		const centre = a0 + step / 2;
		const isDoor = Math.abs(((centre - doorAt + 540) % 360) - 180) < 0.1;
		const p = set ? set[i % set.length] : t.panel;
		const thetaStart = deg(a0 + 90) + deg(0.6); // three.js cylinders start at +Z
		const thetaLen = deg(step - 1.2);
		if (!isDoor) {
			const lower = new THREE.Mesh(
				new THREE.CylinderGeometry(L.floorR, L.floorR, L.wallH, 8, 1, true, thetaStart, thetaLen),
				mat(0xffffff, { map: tex(p), side: THREE.BackSide, ...t.panelMat }),
			);
			lower.position.y = L.wallH / 2;
			root.add(lower);
		}
		const upper = new THREE.Mesh(
			new THREE.CylinderGeometry(L.floorR, L.floorR, L.domeLo - L.wallH, 8, 1, true, thetaStart, thetaLen),
			mat(0xffffff, { map: tex(t.upperPanel), side: THREE.BackSide, ...t.panelMat }),
		);
		upper.position.y = (L.wallH + L.domeLo) / 2;
		root.add(upper);
		// Light seams between panels.
		const seamCol = t.seamAlt && i % 2 ? t.seamAlt : t.seam;
		const seam = new THREE.Mesh(new THREE.BoxGeometry(seamW, L.wallH, seamW), glow(seamCol[0], seamCol[1]));
		seam.position.copy(polar(a0, L.floorR - 0.15, L.wallH / 2));
		root.add(seam);
		const seamUp = new THREE.Mesh(new THREE.BoxGeometry(0.14, L.domeLo - L.wallH, 0.14), glow(seamCol[0], 0.55));
		seamUp.position.copy(polar(a0, L.floorR - 0.1, (L.domeLo + L.wallH) / 2));
		root.add(seamUp);
	}
	// Horizontal trim lines on the lower wall.
	for (const y of [0.25, 6, 12]) {
		const trim = new THREE.Mesh(new THREE.TorusGeometry(L.floorR - 0.12, y === 0.25 ? 0.25 : 0.09, 6, 192), glow(t.seam[0], y === 0.25 ? 1.1 : 0.8));
		trim.rotation.x = Math.PI / 2;
		trim.position.y = y;
		root.add(trim);
	}
	// Colour strips behind each podium.
	angles.forEach((a, i) => {
		const strip = new THREE.Mesh(rbox(1.6, 15.5, 0.4, 0.2), glow(t.players[i], 1.25));
		strip.position.copy(polar(a, L.floorR - 0.35, 9));
		faceCentre(strip, a);
		root.add(strip);
		const halo = new THREE.Mesh(
			new THREE.PlaneGeometry(5, 17),
			glow(t.players[i], 0.6, { transparent: true, opacity: 0.22, additive: true }),
		);
		halo.position.copy(polar(a, L.floorR - 0.3, 9));
		faceCentre(halo, a);
		halo.rotateY(Math.PI);
		root.add(halo);
	});
	// The grand entrance: a sculpted portal 10 wide, 16 high.
	const door = new THREE.Group();
	door.position.copy(polar(doorAt, L.floorR - 0.5, 0));
	faceCentre(door, doorAt);
	const frameMat = mat(t.lectern.color, { roughness: 0.2, clearcoat: 1 });
	const postL = new THREE.Mesh(rbox(1.4, 17, 1.6, 0.5), frameMat);
	postL.position.set(-5.7, 8.5, 0);
	const postR = postL.clone();
	postR.position.x = 5.7;
	const lintel = new THREE.Mesh(rbox(12.8, 1.6, 1.6, 0.5), frameMat);
	lintel.position.set(0, 16.8, 0);
	door.add(postL, postR, lintel);
	// The doorway: a deep lit tunnel, brighter at its rim.
	const doorTex = canvasTex(256, 512, (g, w, h) => {
		const lg = g.createLinearGradient(0, 0, 0, h);
		lg.addColorStop(0, "#000000");
		lg.addColorStop(1, "#000000");
		g.fillStyle = lg;
		g.fillRect(0, 0, w, h);
		for (let k = 0; k < 6; k++) {
			const m = 10 + k * 18;
			g.strokeStyle = `rgba(255,255,255,${0.5 - k * 0.07})`;
			g.lineWidth = 6;
			roundRect(g, m, m, w - 2 * m, h - m - 4, 14);
			g.stroke();
		}
		const rg = g.createRadialGradient(w / 2, h * 0.7, 10, w / 2, h * 0.7, h * 0.6);
		rg.addColorStop(0, "rgba(255,255,255,0.35)");
		rg.addColorStop(1, "rgba(255,255,255,0)");
		g.fillStyle = rg;
		g.fillRect(0, 0, w, h);
	});
	const doorGlow = new THREE.Mesh(new THREE.PlaneGeometry(10, 16), glow(t.seam[0], 0.8, { map: doorTex }));
	doorGlow.position.set(0, 8, 0.2);
	doorGlow.rotation.y = Math.PI;
	door.add(doorGlow);
	const edgeMat = glow(t.seam[0], 1.3);
	for (const [w, h, x, y] of [
		[0.22, 16, -5.05, 8],
		[0.22, 16, 5.05, 8],
		[10.3, 0.22, 0, 16.05],
	]) {
		const e = new THREE.Mesh(new THREE.BoxGeometry(w, h, 0.22), edgeMat);
		e.position.set(x, y, -0.85);
		door.add(e);
	}
	root.add(door);
}

function buildGallery(root, t, state) {
	const g = t.gallery;
	const slab = new THREE.Mesh(
		new THREE.LatheGeometry(
			[
				new THREE.Vector2(L.galleryInner, L.galleryY - 1.2),
				new THREE.Vector2(L.floorR, L.galleryY - 1.2),
				new THREE.Vector2(L.floorR, L.galleryY),
				new THREE.Vector2(L.galleryInner, L.galleryY),
				new THREE.Vector2(L.galleryInner, L.galleryY - 1.2),
			],
			192,
		),
		mat(g.color, { roughness: 0.25, clearcoat: 0.9, side: THREE.DoubleSide }),
	);
	root.add(slab);
	// Fascia light line and downlights under the balcony.
	const fascia = new THREE.Mesh(new THREE.TorusGeometry(L.galleryInner - 0.05, 0.14, 6, 192), glow(g.fascia, 1.3));
	fascia.rotation.x = Math.PI / 2;
	fascia.position.y = L.galleryY - 0.6;
	root.add(fascia);
	const dl = new THREE.InstancedMesh(new THREE.CircleGeometry(0.45, 16), glow(g.under, 1.3), 48);
	const m4 = new THREE.Matrix4();
	for (let i = 0; i < 48; i++) {
		const p = polar(i * 7.5, 36, L.galleryY - 1.22);
		m4.makeRotationX(Math.PI / 2);
		m4.setPosition(p);
		dl.setMatrixAt(i, m4);
	}
	root.add(dl);
	// Glass balustrade with a top rail and posts.
	const glass = new THREE.Mesh(
		new THREE.CylinderGeometry(L.galleryInner, L.galleryInner, L.balustradeH, 192, 1, true),
		mat(g.glass, { transparent: true, opacity: 0.16, roughness: 0.05, clearcoat: 1, side: THREE.DoubleSide, depthWrite: false }),
	);
	glass.position.y = L.galleryY + L.balustradeH / 2;
	root.add(glass);
	const rail = new THREE.Mesh(new THREE.TorusGeometry(L.galleryInner, t.core.chunky ? 0.32 : 0.18, 10, 192), mat(g.rail, { metalness: t.key === "A" ? 0.9 : 0.1, roughness: 0.2, emissive: g.rail, emissiveIntensity: 0.35 }));
	rail.rotation.x = Math.PI / 2;
	rail.position.y = L.galleryY + L.balustradeH;
	root.add(rail);
	const postGeo = t.core.chunky ? new THREE.CapsuleGeometry(0.28, L.balustradeH - 0.6, 4, 10) : new THREE.CylinderGeometry(0.1, 0.1, L.balustradeH, 8);
	for (let i = 0; i < 48; i++) {
		const post = new THREE.Mesh(postGeo, mat(g.rail, { metalness: t.key === "A" ? 0.9 : 0.1, roughness: 0.25 }));
		post.position.copy(polar(i * 7.5, L.galleryInner, L.galleryY + L.balustradeH / 2));
		root.add(post);
	}
	// Spectators.
	const spectators = state.spectators ?? [];
	spectators.forEach((s) => {
		const av = avatar({ shirt: s.shirt, pants: s.pants, hair: s.hair, pose: s.pose, face: s.face });
		av.position.copy(polar(s.angle, s.r ?? 34, L.galleryY));
		faceCentre(av, s.angle);
		root.add(av);
	});
}

function buildDisplay(root, t, state) {
	const tex = displayTexture(t, state);
	const step = 360 / L.panels;
	const r = L.floorR - 0.4;
	const chord = 2 * r * Math.sin(deg(step / 2));
	const h = L.displayHi - L.displayLo;
	for (let i = 0; i < L.panels; i++) {
		const centre = i * step + step / 2;
		const k = i % 4; // which quarter of a 60° copy
		const tx = tex.clone();
		tx.needsUpdate = true;
		tx.repeat.set(0.25, 1);
		// Segments run clockwise as seen from the centre, so text reads left
		// to right: a larger angle is further left.
		tx.offset.set((3 - k) * 0.25, 0);
		const seg = new THREE.Mesh(new THREE.PlaneGeometry(chord + 0.02, h), glow(0xffffff, 0.98, { map: tx }));
		seg.position.copy(polar(centre, r, (L.displayLo + L.displayHi) / 2));
		faceCentre(seg, centre);
		seg.rotateY(Math.PI);
		root.add(seg);
	}
	for (const y of [L.displayLo - 0.35, L.displayHi + 0.35]) {
		const band = new THREE.Mesh(new THREE.TorusGeometry(r - 0.05, t.core.chunky ? 0.45 : 0.22, 8, 192), glow(t.display.accent === "#00e5ff" ? 0xff2bd6 : t.seam[0], 1.15));
		band.rotation.x = Math.PI / 2;
		band.position.y = y;
		root.add(band);
	}
}

function buildDome(root, t) {
	const pts = [];
	for (let i = 0; i <= 24; i++) {
		const u = (i / 24) * (Math.PI / 2);
		pts.push(new THREE.Vector2(L.oculusR + (L.floorR - L.oculusR) * Math.cos(u), L.domeLo + (L.domeHi - L.domeLo) * Math.sin(u)));
	}
	const dome = new THREE.Mesh(new THREE.LatheGeometry(pts, 192), mat(t.dome.color, { roughness: 0.3, clearcoat: 0.7, side: THREE.DoubleSide }));
	root.add(dome);
	// Ribs following the dome curve.
	const curvePts = pts.map((p) => new THREE.Vector3(p.x - 0.15, p.y - 0.1, 0));
	const ribGeo = new THREE.TubeGeometry(new THREE.CatmullRomCurve3(curvePts), 48, 0.1, 6, false);
	for (let i = 0; i < 24; i++) {
		const rib = new THREE.Mesh(ribGeo, glow(t.ringSet ? t.ringSet[i % 4] : t.dome.rib, t.dome.ribI * 0.7));
		rib.rotation.y = deg(i * 15);
		root.add(rib);
	}
	const oculus = new THREE.Mesh(new THREE.TorusGeometry(L.oculusR, 0.45, 12, 128), glow(t.dome.oculus, 1.6));
	oculus.rotation.x = Math.PI / 2;
	oculus.position.y = L.domeHi;
	root.add(oculus);
	const sky = new THREE.Mesh(new THREE.CircleGeometry(L.oculusR, 64), glow(t.dome.sky, 0.9));
	sky.rotation.x = Math.PI / 2;
	sky.position.y = L.domeHi + 1.5;
	root.add(sky);
}

function buildCore(root, t, state) {
	const c = t.core;
	const g = new THREE.Group();
	g.position.y = L.coreY;
	root.add(g);
	const clue = state.latest;
	const b = band(clue.score, t.bands);
	const bandCol = new THREE.Color(b.color);
	// Faceted gem: cold blue -> amber -> white-gold with the score.
	const gemCol = clue.score >= 95 ? new THREE.Color(c.gem) : new THREE.Color(c.gem).lerp(bandCol, 0.55);
	const gemGeo = new THREE.OctahedronGeometry(2.3, 1);
	gemGeo.scale(1, 1.45, 1);
	const gem = new THREE.Mesh(
		gemGeo,
		c.holo
			? mat(0xffffff, { flatShading: true, roughness: 0.05, iridescence: 1, transmission: 0.35, thickness: 2, emissive: gemCol, emissiveIntensity: 0.45, clearcoat: 1 })
			: mat(gemCol, { flatShading: true, roughness: 0.1, metalness: 0.2, emissive: gemCol, emissiveIntensity: clue.score >= 95 ? 0.7 : 0.32, clearcoat: 1 }),
	);
	g.add(gem);
	const inner = new THREE.Mesh(new THREE.OctahedronGeometry(1.2, 0), glow(gemCol, 1.15));
	inner.scale.y = 1.45;
	g.add(inner);
	// Glow halo sprite.
	const haloTex = canvasTex(256, 256, (cg, w, h) => {
		const rg = cg.createRadialGradient(w / 2, h / 2, 0, w / 2, h / 2, w / 2);
		rg.addColorStop(0, "rgba(255,255,255,0.9)");
		rg.addColorStop(0.25, "rgba(255,255,255,0.35)");
		rg.addColorStop(1, "rgba(255,255,255,0)");
		cg.fillStyle = rg;
		cg.fillRect(0, 0, w, h);
	});
	const halo = new THREE.Sprite(new THREE.SpriteMaterial({ map: haloTex, color: gemCol, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, opacity: 0.25 }));
	halo.scale.set(10, 10, 1);
	g.add(halo);
	// Three gimbal rings with light segments that fill with the score.
	const tube = c.chunky ? 0.5 : 0.34;
	const ringDefs = [
		{ r: 3.5, rot: [deg(38), deg(20), 0] },
		{ r: 4.3, rot: [deg(-30), deg(-40), deg(10)] },
		{ r: 5.1, rot: [deg(82), 0, deg(30)] },
	];
	const fill = Math.min(1, clue.score / 100);
	ringDefs.forEach((d) => {
		const ring = new THREE.Group();
		ring.rotation.set(...d.rot);
		ring.add(new THREE.Mesh(new THREE.TorusGeometry(d.r, tube, 16, 128), mat(c.ring, { metalness: c.ringMetal, roughness: 0.18, clearcoat: 1 })));
		const segs = 28;
		for (let s = 0; s < segs; s++) {
			const on = s / segs < fill;
			const a = (s / segs) * TAU;
			const seg = new THREE.Mesh(rbox(0.55, 0.32, tube * 0.9, 0.08, 2), on ? glow(bandCol, 1.25) : mat(c.segOff, { roughness: 0.4 }));
			seg.position.set(Math.cos(a) * d.r, Math.sin(a) * d.r, tube * 0.75);
			seg.rotation.z = a + Math.PI / 2;
			ring.add(seg);
			const seg2 = seg.clone();
			seg2.position.z = -tube * 0.75;
			ring.add(seg2);
		}
		g.add(ring);
	});
	// The latest clue on a billboard just above the Core (faces the camera).
	const bb = new THREE.Sprite(new THREE.SpriteMaterial({ map: billboardTexture(t, clue), transparent: true, depthWrite: false, toneMapped: false }));
	bb.scale.set(14, 7, 1);
	bb.position.y = 9.6;
	g.add(bb);
	return g;
}

function buildPodiums(root, t, state, angles) {
	angles.forEach((a, i) => {
		const isSetter = i === state.setter;
		const rise = isSetter ? L.setterRise : 0;
		const pod = new THREE.Group();
		pod.position.copy(polar(a, L.podR, 0));
		faceCentre(pod, a);
		root.add(pod);
		const col = t.players[i];
		// Lift: a round platform flush with the floor; the setter's rises 5.
		const liftH = 0.3 + rise;
		const lift = new THREE.Mesh(new THREE.CylinderGeometry(L.liftR, L.liftR, liftH, 64), mat(t.lift.color, { roughness: 0.2, clearcoat: 1 }));
		lift.position.y = liftH / 2 - 0.28;
		pod.add(lift);
		const edge = new THREE.Mesh(new THREE.TorusGeometry(L.liftR, 0.11, 8, 96), glow(isSetter ? t.lift.edge : col, 1.4));
		edge.rotation.x = Math.PI / 2;
		edge.position.y = rise + 0.03;
		pod.add(edge);
		if (isSetter) {
			for (let k = 1; k <= 3; k++) {
				const band = new THREE.Mesh(new THREE.TorusGeometry(L.liftR + 0.02, 0.08, 6, 96), glow(col, 1.6));
				band.rotation.x = Math.PI / 2;
				band.position.y = (rise * k) / 4;
				pod.add(band);
			}
		}
		// Lectern on the inner edge (local -Z points at the centre).
		const lec = new THREE.Group();
		lec.position.set(0, rise, -(L.liftR - 1.0));
		pod.add(lec);
		const body = new THREE.Mesh(t.lecternShape === "pillar" ? rbox(1.7, 3.1, 1.5, 0.12, 2) : t.core.chunky ? rbox(3.0, 3.1, 1.6, 0.7, 4) : rbox(2.8, 3.1, 1.4, 0.35, 4), mat(t.lectern.color, { roughness: 0.2, clearcoat: 1 }));
		body.position.y = 1.55;
		lec.add(body);
		const topW = t.lecternShape === "pillar" ? 2.2 : 3.4;
		const top = new THREE.Mesh(rbox(topW, 0.32, 2.0, 0.14), mat(t.lectern.top, { roughness: 0.2, clearcoat: 1 }));
		top.position.set(0, 3.35, 0.1);
		top.rotation.x = deg(-14);
		lec.add(top);
		const trim = new THREE.Mesh(rbox(topW + 0.02, 0.12, 2.02, 0.05), glow(col, 1.3));
		trim.position.set(0, 3.17, 0.1);
		trim.rotation.x = deg(-14);
		lec.add(trim);
		// Nameplate on the front, facing the room.
		const plate = new THREE.Mesh(new THREE.PlaneGeometry(2.5, 0.94), glow(0xffffff, 0.95, { map: nameplateTexture(t, i, state) }));
		plate.position.set(0, 2.15, -(t.lectern === undefined ? 0.71 : t.lecternShape === "pillar" ? 0.76 : t.core.chunky ? 0.81 : 0.71));
		if (t.lecternShape === "pillar") plate.scale.set(0.62, 0.62, 1);
		plate.rotation.y = Math.PI;
		lec.add(plate);
		// Lock-in light (green once a guesser has locked in).
		if (state.locked?.includes(i)) {
			const lamp = new THREE.Mesh(new THREE.SphereGeometry(0.3, 16, 12), glow(0x3dff7a, 2.2));
			lamp.position.set(0, 3.75, -0.4);
			lec.add(lamp);
		}
		// The player, standing behind the lectern facing the Core.
		if (!(state.hideSeat === i)) {
			const av = avatar({
				shirt: col,
				pants: 0x23263a,
				hair: [0x3b2414, 0x111111, 0xd9a441, 0x6b3a1e, 0x1a1a2a, 0xb34a2a][i % 6],
				pose: isSetter ? "point" : (state.poses?.[i] ?? "lean"),
				face: isSetter ? "smile" : state.faces?.[i] ?? "think",
			});
			av.position.set(0, rise, 0.9);
			pod.add(av);
		}
	});
}

function buildMarquee(root, t) {
	const r = L.floorR - 0.75;
	const count = 220;
	const geo = new THREE.SphereGeometry(0.2, 10, 8);
	for (const y of [L.displayLo - 0.95, L.displayHi + 0.95]) {
		const warm = new THREE.InstancedMesh(geo, glow(0xfff1b8, 2.4), count);
		const m4 = new THREE.Matrix4();
		for (let i = 0; i < count; i++) {
			m4.makeTranslation(polar((i / count) * 360, r, y));
			warm.setMatrixAt(i, m4);
		}
		root.add(warm);
	}
	// Bulbs round the gallery fascia too.
	const fasc = new THREE.InstancedMesh(geo, glow(0xfff1b8, 2.2), 180);
	const m4 = new THREE.Matrix4();
	for (let i = 0; i < 180; i++) {
		m4.makeTranslation(polar((i / 180) * 360, L.galleryInner - 0.2, L.galleryY - 0.25));
		fasc.setMatrixAt(i, m4);
	}
	root.add(fasc);
}

function buildCannons(root, t, angles) {
	// Chunky confetti cannons on the gallery rail, between podiums.
	angles.forEach((a, i) => {
		const ca = a + 180 / angles.length;
		const g = new THREE.Group();
		g.position.copy(polar(ca, L.galleryInner + 1.6, L.galleryY));
		faceCentre(g, ca);
		const base = new THREE.Mesh(new THREE.CylinderGeometry(1.0, 1.2, 1.0, 24), mat(0xffffff, { roughness: 0.3 }));
		base.position.y = 0.5;
		const barrel = new THREE.Mesh(new THREE.CylinderGeometry(0.75, 0.55, 3.0, 24), mat(t.ringSet[i % 4], { roughness: 0.25 }));
		barrel.position.set(0, 2.0, -0.6);
		barrel.rotation.x = deg(-40);
		const mouth = new THREE.Mesh(new THREE.TorusGeometry(0.75, 0.18, 10, 24), mat(0xffd23f, { roughness: 0.2 }));
		mouth.position.set(0, 3.15, -1.55);
		mouth.rotation.x = deg(50);
		g.add(base, barrel, mouth);
		root.add(g);
	});
}

function buildHolo(root, t) {
	// Thin hologram scan rings floating round the Core's column.
	for (const [y, r, c] of [
		[6, 8.5, 0x00e5ff],
		[9.5, 7.2, 0xff2bd6],
	]) {
		const ring = new THREE.Mesh(new THREE.TorusGeometry(r, 0.05, 6, 160), glow(c, 1.6, { transparent: true, opacity: 0.8 }));
		ring.rotation.x = Math.PI / 2;
		ring.position.y = y;
		root.add(ring);
	}
	const col = new THREE.Mesh(
		new THREE.CylinderGeometry(L.daisR - 0.5, L.daisR - 0.5, 9, 64, 1, true),
		glow(0x7feeff, 0.6, { transparent: true, opacity: 0.08, additive: true, side: THREE.DoubleSide }),
	);
	col.position.y = 0.8 + 4.5;
	root.add(col);
}

function buildJackpot(root, t) {
	const gold = 0xffd75e;
	// The 95% beam up through the oculus.
	const beam = new THREE.Mesh(
		new THREE.CylinderGeometry(1.8, 1.8, L.domeHi + 4 - L.coreY, 48, 1, true),
		glow(gold, 1.1, { transparent: true, opacity: 0.16, additive: true, side: THREE.DoubleSide }),
	);
	beam.position.y = (L.domeHi + 4 + L.coreY) / 2;
	root.add(beam);
	const coreBeam = new THREE.Mesh(new THREE.CylinderGeometry(0.55, 0.55, L.domeHi + 4 - L.coreY, 24, 1, true), glow(0xfff6d0, 1.5, { transparent: true, opacity: 0.6, additive: true }));
	coreBeam.position.y = beam.position.y;
	root.add(coreBeam);
	// Shockwave across the floor rings.
	const wave = new THREE.Mesh(new THREE.RingGeometry(15.2, 16.6, 160), glow(gold, 2.2, { transparent: true, opacity: 0.85, additive: true }));
	wave.rotation.x = -Math.PI / 2;
	wave.position.y = 0.08;
	root.add(wave);
	// Confetti in the air.
	const cols = [0xffd23f, 0xff4fa3, 0x2fe0c8, 0x8f63ff, 0xffffff, 0xff7a1a];
	let seed = 7;
	const rnd = () => {
		seed = (seed * 16807) % 2147483647;
		return seed / 2147483647;
	};
	const geo = new THREE.PlaneGeometry(0.35, 0.6);
	cols.forEach((c) => {
		const inst = new THREE.InstancedMesh(geo, glow(c, 1.15, { side: THREE.DoubleSide }), 70);
		const m4 = new THREE.Matrix4();
		const q = new THREE.Quaternion();
		for (let i = 0; i < 70; i++) {
			const a = rnd() * 360;
			const r = 2 + rnd() * 20;
			const y = 6 + rnd() * 26;
			q.setFromEuler(new THREE.Euler(rnd() * 6, rnd() * 6, rnd() * 6));
			m4.compose(polar(a, r, y), q, new THREE.Vector3(1, 1, 1));
			inst.setMatrixAt(i, m4);
		}
		root.add(inst);
	});
}

function buildStairs(root, t, doorAt) {
	// Two curved stairs sweep up from beside the entrance to the gallery.
	const steps = 20;
	const rise = L.galleryY / steps;
	const r0 = 29.4;
	const r1 = 32.4;
	const arc = 52;
	const stepMat = mat(t.lectern.color, { roughness: 0.3, metalness: 0.3, clearcoat: 0.6 });
	const noseMat = glow(t.seam[0], 1.1);
	for (const dir of [-1, 1]) {
		const start = doorAt + dir * 9;
		for (let k = 0; k < steps; k++) {
			const a = start + dir * (k + 0.5) * (arc / steps);
			const top = (k + 1) * rise;
			const tread = ((arc / steps) * Math.PI * ((r0 + r1) / 2)) / 180;
			const step = new THREE.Mesh(new THREE.BoxGeometry(r1 - r0, 0.5, tread + 0.05), stepMat);
			step.position.copy(polar(a, (r0 + r1) / 2, top - 0.25));
			step.rotation.y = deg(a);
			root.add(step);
			const nose = new THREE.Mesh(new THREE.BoxGeometry(r1 - r0, 0.08, 0.1), noseMat);
			nose.position.copy(polar(a - dir * (arc / steps) * 0.45, (r0 + r1) / 2, top + 0.02));
			nose.rotation.y = deg(a);
			root.add(nose);
		}
		// Stringer under the treads and a rail on the inner edge.
		const pts = [];
		const rail = [];
		for (let k = 0; k <= 24; k++) {
			const u = k / 24;
			const a = start + dir * u * arc;
			pts.push(polar(a, r0 - 0.15, u * L.galleryY - 0.9));
			rail.push(polar(a, r0 + 0.05, u * L.galleryY + 3.1));
		}
		root.add(new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 64, 0.35, 8), stepMat));
		root.add(new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(rail), 64, 0.1, 8), glow(t.seam[0], 1.0)));
		const glassPts = rail.map((p) => p.clone());
		for (let k = 0; k < 24; k += 3) {
			const post = new THREE.Mesh(new THREE.CylinderGeometry(0.06, 0.06, 3.2, 6), stepMat);
			post.position.copy(glassPts[k]).add(new THREE.Vector3(0, -1.6, 0));
			root.add(post);
		}
	}
}

function buildLounges(root, t, doorAt) {
	// Lit lounges behind glass on the gallery level, every third panel.
	const tex = canvasTex(512, 512, (g, w, h) => {
		const lg = g.createLinearGradient(0, 0, 0, h);
		lg.addColorStop(0, "#ffe2b0");
		lg.addColorStop(0.5, "#e9a95c");
		lg.addColorStop(1, "#7a4b2a");
		g.fillStyle = lg;
		g.fillRect(0, 0, w, h);
		// Shelves and a sofa silhouette.
		g.fillStyle = "rgba(60,30,20,0.55)";
		for (let i = 0; i < 4; i++) g.fillRect(40, 120 + i * 70, 160, 10);
		roundRect(g, 260, 360, 200, 70, 20);
		g.fill();
		g.fillStyle = "rgba(255,255,255,0.8)";
		g.fillRect(60, 30, w - 120, 14);
		// Mullions.
		g.fillStyle = "#222838";
		g.fillRect(0, 0, w, 14);
		g.fillRect(0, h - 14, w, 14);
		g.fillRect(0, 0, 14, h);
		g.fillRect(w - 14, 0, 14, h);
		g.fillRect(w / 2 - 6, 0, 12, h);
	});
	const step = 360 / L.panels;
	const r = L.floorR - 0.3;
	const chord = 2 * r * Math.sin(deg(step / 2)) - 1.6;
	for (let i = 0; i < L.panels; i++) {
		if (i % 3 !== 1) continue;
		const centre = i * step + step / 2;
		const win = new THREE.Mesh(new THREE.PlaneGeometry(chord, 7.5), glow(0xffffff, 0.95, { map: tex }));
		win.position.copy(polar(centre, r, 23.6));
		faceCentre(win, centre);
		win.rotateY(Math.PI);
		root.add(win);
	}
}

function buildLamps(root, t, doorAt) {
	const step = 360 / L.panels;
	const bulbMat = glow(0xffc070, 2.0);
	const capMat = mat(0x1e2230, { roughness: 0.4, metalness: 0.8 });
	const haloTex = canvasTex(128, 128, (g, w, h) => {
		const rg = g.createRadialGradient(w / 2, h / 2, 0, w / 2, h / 2, w / 2);
		rg.addColorStop(0, "rgba(255,200,120,0.9)");
		rg.addColorStop(1, "rgba(255,200,120,0)");
		g.fillStyle = rg;
		g.fillRect(0, 0, w, h);
	});
	for (let i = 0; i < L.panels; i++) {
		const centre = i * step + step / 2;
		for (const y of [13.2, 40.5]) {
			if (y < 18 && Math.abs(((centre - doorAt + 540) % 360) - 180) < 1) continue;
			const g = new THREE.Group();
			g.position.copy(polar(centre, L.floorR - 0.9, y));
			faceCentre(g, centre);
			const cap = new THREE.Mesh(new THREE.CylinderGeometry(0.25, 0.55, 0.4, 16), capMat);
			cap.position.y = 0.35;
			const bulb = new THREE.Mesh(new THREE.SphereGeometry(0.3, 12, 10), bulbMat);
			const cage = new THREE.Mesh(new THREE.TorusGeometry(0.42, 0.04, 6, 16), capMat);
			cage.rotation.x = Math.PI / 2;
			const arm = new THREE.Mesh(new THREE.BoxGeometry(0.12, 0.12, 0.9), capMat);
			arm.position.set(0, 0.5, 0.45);
			g.add(cap, bulb, cage, arm);
			const halo = new THREE.Sprite(new THREE.SpriteMaterial({ map: haloTex, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, opacity: 0.6 }));
			halo.scale.set(2.6, 2.6, 1);
			g.add(halo);
			root.add(g);
		}
	}
}
