// Renders Hit 95!'s promo art (tools/promo/promo.html) to build/promo:
//   node tools/promo/shoot.js [shot ...]
// thumbnails at 1920x1080, the game icon at 1024x1024. (Renderer code from
// Delivery Chaos's tools/promo; the scenes and art are this game's own.)
const { chromium } = require("playwright");
const fs = require("fs"), path = require("path"), http = require("http");
(async () => {
  const repo = path.resolve(__dirname, "..", "..");
  const out = path.join(repo, "build", "promo");
  fs.mkdirSync(out, { recursive: true });
  const shots = process.argv.slice(2).length ? process.argv.slice(2) : ["icon", "hit", "guess"];
  const types = { ".js": "text/javascript", ".html": "text/html", ".png": "image/png", ".glb": "model/gltf-binary", ".woff2": "font/woff2" };
  const server = http.createServer((req, res) => {
    let url = decodeURIComponent(req.url.split("?")[0]);
    if (url.startsWith("/node_modules/")) url = "/tools/concept" + url;
    const file = path.join(repo, url);
    fs.readFile(file, (err, data) => { if (err) { res.writeHead(404); res.end(); return; } res.writeHead(200, { "Content-Type": types[path.extname(file)] || "application/octet-stream" }); res.end(data); });
  }).listen(0);
  const browser = await chromium.launch({ args: ["--use-gl=swiftshader", "--enable-unsafe-swiftshader"] });
  for (const shot of shots) {
    const [w, h] = shot === "icon" ? [1024, 1024] : [1920, 1080];
    const page = await browser.newPage({ viewport: { width: w, height: h } });
    page.on("pageerror", (e) => console.error("page error:", e.message));
    page.on("console", (m) => { if (m.type() === "error") console.error("console:", m.text()); });
    await page.goto(`http://localhost:${server.address().port}/tools/promo/promo.html?shot=${shot}&w=${w}&h=${h}`);
    await page.waitForFunction("window.done === true", null, { timeout: 600000 });
    const file = path.join(out, shot + ".png");
    await page.screenshot({ path: file });
    console.log(file);
    await page.close();
  }
  await browser.close(); server.close();
})();
