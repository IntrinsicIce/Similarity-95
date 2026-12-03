// Renders an HTML file to a PNG with headless Chromium (Playwright).
//   node tools/render_html.js page.html out.png [width] [height]
const { chromium } = require("playwright");
(async () => {
	const [src, out, w = "1280", h = "720"] = process.argv.slice(2);
	const browser = await chromium.launch();
	const page = await browser.newPage({ viewport: { width: +w, height: +h }, deviceScaleFactor: 1 });
	await page.goto("file://" + require("path").resolve(src));
	await page.waitForTimeout(1500);
	await page.screenshot({ path: out });
	await browser.close();
	console.log(out);
})();
