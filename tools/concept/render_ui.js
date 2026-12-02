// node tools/concept/render_ui.js [outDir] — UI style boards for each concept, and a font comparison.
const { chromium } = require("playwright");
const path = require("path");
const fs = require("fs");
(async () => {
	const out = path.resolve(process.argv[2] ?? path.join(__dirname, "../../build/concept"));
	fs.mkdirSync(out, { recursive: true });
	const browser = await chromium.launch();
	const jobs = [..."ABCD"].map((c) => [`concept=${c}`, `ui_${c}.png`]).concat([["concept=C&fonts=2", "ui_C_fonts2.png"], ["concept=A&fonts=2", "ui_A_fonts2.png"]]);
	for (const [qs, name] of jobs) {
		const page = await browser.newPage({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: 2 });
		page.on("pageerror", (e) => console.log("error:", e.message));
		await page.goto("file://" + path.join(__dirname, `ui_board.html?${qs}`));
		await page.waitForFunction(() => window.done, null, { timeout: 30000 });
		await page.screenshot({ path: path.join(out, name) });
		console.log(name);
		await page.close();
	}
	await browser.close();
})();
