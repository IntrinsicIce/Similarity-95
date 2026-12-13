// Captures the vertical launch short (tools/promo/short.html) frame by frame:
//   node tools/promo/short.js <outdir> [fps] [duration] [from] [to]
// Frames are window.renderAt(t) at t = i / fps, saved as <outdir>/f00000.jpg.
// `--stills t1,t2,...` saves only those times (as s_<t>.png) for checking.
const { chromium } = require("playwright");
const fs = require("fs"), path = require("path"), http = require("http");
(async () => {
  const repo = path.resolve(__dirname, "..", "..");
  const args = process.argv.slice(2);
  const stillsAt = args.indexOf("--stills");
  const stills = stillsAt >= 0 ? args.splice(stillsAt, 2)[1].split(",").map(Number) : null;
  const out = path.resolve(args[0] || "brag-output/work/frames");
  const fps = Number(args[1] || 30), dur = Number(args[2] || 23);
  const from = Number(args[3] || 0), to = Number(args[4] || Math.round(fps * dur));
  fs.mkdirSync(out, { recursive: true });
  const types = { ".js": "text/javascript", ".html": "text/html", ".png": "image/png", ".glb": "model/gltf-binary", ".woff2": "font/woff2" };
  const server = http.createServer((req, res) => {
    let url = decodeURIComponent(req.url.split("?")[0]);
    if (url.startsWith("/node_modules/")) url = "/tools/concept" + url;
    const file = path.join(repo, url);
    fs.readFile(file, (err, data) => { if (err) { res.writeHead(404); res.end(); return; } res.writeHead(200, { "Content-Type": types[path.extname(file)] || "application/octet-stream" }); res.end(data); });
  }).listen(0);
  const browser = await chromium.launch({ args: ["--use-gl=swiftshader", "--enable-unsafe-swiftshader"] });
  const page = await browser.newPage({ viewport: { width: 1080, height: 1920 } });
  page.on("pageerror", (e) => { console.error("page error:", e.message); process.exit(1); });
  page.on("console", (m) => { if (m.type() === "error") console.error("console:", m.text()); });
  await page.goto(`http://localhost:${server.address().port}/tools/promo/${process.env.PAGE || "short.html"}`);
  await page.waitForFunction("window.ready === true", null, { timeout: 600000 });
  const shot = async (t, file, type) => { await page.evaluate((tt) => window.renderAt(tt), t); await page.screenshot({ path: file, type, quality: type === "jpeg" ? 95 : undefined }); };
  const t0 = Date.now();
  if (stills) { for (const t of stills) await shot(t, path.join(out, `s_${t.toFixed(2)}.png`), "png"); }
  else for (let i = from; i < to; i++) { await shot(i / fps, path.join(out, `f${String(i).padStart(5, "0")}.jpg`), "jpeg"); if (i % 60 === 0) console.log("frame", i, ((Date.now() - t0) / 1000).toFixed(1) + "s"); }
  console.log("done", ((Date.now() - t0) / 1000).toFixed(1) + "s");
  await browser.close(); server.close();
})();
