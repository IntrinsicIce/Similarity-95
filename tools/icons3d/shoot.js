// Renders icon models to PNG: node tools/icons3d/shoot.js <outDir> [name,name]
// (the renderer comes from Delivery Chaos's tools/icons3d, code only; the
// models and the Showtime finish in render.html are this game's own)
const { chromium } = require("playwright");
const fs = require("fs"), path = require("path"), http = require("http");
(async () => {
  const out = path.resolve(process.argv[2] || "build/icons3d");
  fs.mkdirSync(out, { recursive: true });
  const here = __dirname, repo = path.resolve(here, "../..");
  // names: "group" (every icon in models/<group>.js), "group:name", or a
  // comma list of those; default every group file
  const args = process.argv[3] ? process.argv[3].split(",") : fs.readdirSync(path.join(here, "models")).filter((f) => f.endsWith(".js") && f !== "helpers.js").map((f) => f.slice(0, -3));
  const server = http.createServer((req, res) => {
    const url = decodeURIComponent(req.url.split("?")[0]);
    const file = url.startsWith("/node_modules/") ? path.join(repo, "tools/concept", url)
      : url.startsWith("/tex/") ? path.join(repo, "build", url) // (sheets drawn by tools/tex/draw.js)
      : path.join(here, url);
    fs.readFile(file, (err, data) => { if (err) { res.writeHead(404); res.end(); return; }
      res.writeHead(200, { "Content-Type": file.endsWith(".js") ? "text/javascript" : file.endsWith(".png") ? "image/png" : file.endsWith(".json") ? "application/json" : "text/html" }); res.end(data); });
  }).listen(0);
  const browser = await chromium.launch({ args: ["--use-gl=swiftshader", "--enable-unsafe-swiftshader"] });
  const page = await browser.newPage({ viewport: { width: 600, height: 600 } });
  page.on("pageerror", (e) => { if (e.message !== "listed") console.error("page error:", e.message); });
  const names = [];
  for (const a of args) {
    if (a.includes(":")) { names.push(a); continue; }
    await page.goto(`http://localhost:${server.address().port}/render.html?list=${a}`);
    await page.waitForFunction("window.done === true", null, { timeout: 60000 });
    for (const k of await page.evaluate("window.names")) names.push(a + ":" + k);
  }
  for (const full of names) {
    const n = full.split(":")[1];
    await page.goto(`http://localhost:${server.address().port}/render.html?model=${full}`);
    await page.waitForFunction("window.done === true", null, { timeout: 120000 });
    const url = await page.evaluate("window.result");
    fs.writeFileSync(path.join(out, n + ".png"), Buffer.from(url.split(",")[1], "base64"));
    console.log(path.join(out, n + ".png"));
  }
  await browser.close(); server.close();
})();
