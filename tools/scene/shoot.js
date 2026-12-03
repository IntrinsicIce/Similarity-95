// Renders every scene JSON in a folder (from tools/scene_shot.luau) to PNG.
//   node tools/scene/shoot.js build/scenes [top] [OnlyThisScene]
const { chromium } = require("playwright");
const fs = require("fs");
const path = require("path");
const http = require("http");
(async () => {
  const dir = path.resolve(process.argv[2] || "build/scenes");
  const view = process.argv[3] || ""; // "top" for a top-down view, "hq" for a promo-quality frame
  const only = process.argv[4] || ""; // just this scene
  const root = path.resolve(__dirname, "..");
  // a tiny file server (module imports and fetch need http)
  const server = http.createServer((req, res) => {
    const url = decodeURIComponent(req.url.split("?")[0]);
    const file = url.startsWith("/scenes/") ? path.join(dir, url.slice(8))
      : url.startsWith("/build/") ? path.join(root, "..", url) // (the van's meshes: build/mesh/van.glb)
      : path.join(root, url);
    fs.readFile(file, (err, data) => {
      if (err) { res.writeHead(404); res.end(); return; }
      const type = file.endsWith(".js") ? "text/javascript" : file.endsWith(".json") ? "application/json" : "text/html";
      res.writeHead(200, { "Content-Type": type });
      res.end(data);
    });
  }).listen(0);
  const port = server.address().port;
  const browser = await chromium.launch({ args: ["--use-gl=swiftshader", "--enable-unsafe-swiftshader"] });
  const hq = view === "hq";
  const page = await browser.newPage({ viewport: hq ? { width: 2560, height: 1440 } : { width: 1280, height: 720 } });
  page.on("pageerror", (e) => console.error("page error:", e.message));
  for (const f of fs.readdirSync(dir).filter((f) => f.endsWith(".json") && (!only || f.startsWith(only))).sort()) {
    await page.goto(`http://localhost:${port}/scene/render.html?scene=/scenes/${f}&view=${hq ? "" : view}${hq ? "&hq=1" : ""}`);
    await page.waitForFunction("window.done === true", null, { timeout: hq ? 600000 : 120000 });
    const out = path.join(dir, f.replace(".json", view ? "_" + view + ".png" : ".png"));
    await page.screenshot({ path: out });
    console.log(out);
  }
  await browser.close();
  server.close();
})();
