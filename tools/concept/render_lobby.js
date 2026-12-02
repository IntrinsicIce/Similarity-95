// node tools/concept/render_lobby.js [outDir]
const { chromium } = require("playwright");
const path = require("path");
const fs = require("fs");
(async () => {
	const out = path.resolve(process.argv[2] ?? path.join(__dirname, "../../build/concept"));
	fs.mkdirSync(out, { recursive: true });
	const browser = await chromium.launch({ args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--allow-file-access-from-files"] });
	for (const v of ["front", "doors"]) {
		const page = await browser.newPage({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: 2 });
		page.on("pageerror", (e) => console.log("error:", e.message));
		await page.goto("file://" + path.join(__dirname, `lobby.html?view=${v}`));
		await page.waitForFunction(() => window.done, null, { timeout: 240000 });
		const file = path.join(out, `lobby_${v}.png`);
		await page.screenshot({ path: file });
		console.log(file);
		await page.close();
	}
	await browser.close();
})();
