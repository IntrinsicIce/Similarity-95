// Renders the concept chamber shots with headless Chromium (software WebGL).
//   node tools/concept/render.js [concepts=ABC] [views=wide,guesser] [outDir]
const { chromium } = require("playwright");
const path = require("path");
const fs = require("fs");

(async () => {
	const concepts = (process.argv[2] ?? "ABC").split("");
	const views = (process.argv[3] ?? "wide,guesser").split(",");
	const out = path.resolve(process.argv[4] ?? path.join(__dirname, "../../build/concept"));
	fs.mkdirSync(out, { recursive: true });
	const browser = await chromium.launch({
		args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--allow-file-access-from-files", "--ignore-gpu-blocklist"],
	});
	for (const c of concepts) {
		for (const v of views) {
			const page = await browser.newPage({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: 2 });
			page.on("pageerror", (e) => console.log(`[${c}/${v}] error:`, e.message));
			page.on("console", (m) => m.type() === "error" && console.log(`[${c}/${v}] console:`, m.text()));
			const t0 = Date.now();
			await page.goto("file://" + path.join(__dirname, `chamber.html?concept=${c}&view=${v}`));
			await page.waitForFunction(() => window.done, null, { timeout: 240000 });
			const file = path.join(out, `chamber_${c}_${v}.png`);
			await page.screenshot({ path: file });
			console.log(file, `${((Date.now() - t0) / 1000).toFixed(1)}s`);
			await page.close();
		}
	}
	await browser.close();
})();
