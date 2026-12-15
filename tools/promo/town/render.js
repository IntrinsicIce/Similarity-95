// Renders one "In this town..." reel: node tools/promo/town/render.js <slug> test|test 2|stills t1,t2|full
// (one persistent headless Chrome via puppeteer-core, JPEG frames piped into FFmpeg; also writes work/cues.json for audio.py).
const puppeteer = require("puppeteer-core");
const http = require("http"), fs = require("fs"), path = require("path");
const { spawn, execFileSync } = require("child_process");

const REPO = path.resolve(__dirname, "..", "..", "..");
const SLUG = process.argv[2]; const WORK = path.join(REPO, "output", "town", SLUG, "work");
const CHROME = process.env.CHROME || "/opt/pw-browsers/chromium-1243/chrome-linux64/chrome";
const FPS = 30;
const TYPES = { ".js": "text/javascript", ".mjs": "text/javascript", ".html": "text/html", ".png": "image/png", ".json": "application/json", ".woff2": "font/woff2" };

function serve() {
  return new Promise((ok) => {
    const server = http.createServer((req, res) => {
      const url = decodeURIComponent(req.url.split("?")[0]);
      const file = path.join(REPO, path.normalize(url).replace(/^(\.\.[/\\])+/, ""));
      if (!file.startsWith(REPO)) { res.writeHead(403); return res.end(); }
      fs.readFile(file, (err, data) => {
        if (err) { res.writeHead(404); return res.end(); }
        res.writeHead(200, { "Content-Type": TYPES[path.extname(file)] || "application/octet-stream" }); res.end(data);
      });
    }).listen(0, "127.0.0.1", () => ok(server));
  });
}

(async () => {
  const [mode = "test", arg] = process.argv.slice(3);
  fs.mkdirSync(WORK, { recursive: true });
  const server = await serve();
  const browser = await puppeteer.launch({
    executablePath: CHROME, headless: true,
    args: ["--no-sandbox", "--disable-setuid-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-webgl", "--ignore-gpu-blocklist", "--window-size=720,1280"],
    defaultViewport: { width: 720, height: 1280, deviceScaleFactor: 1 },
  });
  const page = await browser.newPage();
  page.on("pageerror", (e) => { console.error("page error:", e.message); process.exit(1); });
  page.on("console", (m) => { if (m.type() === "error" && !/404/.test(m.text())) console.error("console:", m.text()); });
  await page.goto(`http://127.0.0.1:${server.address().port}/tools/promo/town/scene.html?r=${SLUG}${process.env.DBG ? "&dbg=1" : ""}${mode === "audit" ? "&audit=1" : ""}`);
  await page.waitForFunction("window.ready === true", { timeout: 600000 });
  const total = await page.evaluate(() => window.TOTAL); fs.writeFileSync(path.join(WORK, "cues.json"), JSON.stringify(await page.evaluate(() => window.CUES)));
  const shot = async (t, opts) => { await page.evaluate((tt) => window.renderAt(tt), t); return page.screenshot(opts); };
  const t0 = Date.now();

  if (mode === "test" || mode === "stills") {
    const auto = (k) => Array.from({ length: 8 }, (_, i) => +((total - 0.4) * (k * 8 + i + 0.5) / 16).toFixed(2)); const times = mode === "test" ? auto(arg === "2" ? 1 : 0) : arg.split(",").map(Number);
    const dir = path.join(WORK, mode === "test" ? "qa" : "stills"); fs.mkdirSync(dir, { recursive: true });
    const files = [];
    for (const t of times) { const f = path.join(dir, `s_${t.toFixed(2)}.png`); await shot(t, { path: f, type: "png" }); files.push(f); }
    if (mode === "test") {
      const sheet = path.join(WORK, arg === "2" ? "three_qa_sheet2.png" : "three_qa_sheet.png");
      execFileSync("python3", ["-c", `
import sys
from PIL import Image, ImageDraw
fs = sys.argv[2:]; W, H = 360, 640
o = Image.new("RGB", (W * 4, (H + 26) * 2), (24, 24, 30)); d = ImageDraw.Draw(o)
for i, f in enumerate(fs):
    x, y = (i % 4) * W, (i // 4) * (H + 26)
    o.paste(Image.open(f).convert("RGB").resize((W, H)), (x, y + 26)); d.text((x + 6, y + 6), f.split("/")[-1], fill=(255, 255, 255))
o.save(sys.argv[1])`, sheet, ...files]);
      console.log("sheet", sheet);
    }
  } else if (mode === "audit") {
    // run every frame without drawing; list characters whose head tilt would have piled up under the old idle()
    const drift = await page.evaluate((n) => { for (let i = 0; i < n; i++) window.renderAt(i / 30); return window.DRIFT; }, Math.round(total * FPS));
    console.log("DRIFT", JSON.stringify(drift));
  } else if (mode === "full") {
    const n = Math.round(total * FPS), out = path.join(WORK, "video.mp4");
    const ff = spawn("ffmpeg", ["-y", "-v", "error", "-f", "image2pipe", "-vcodec", "mjpeg", "-framerate", String(FPS), "-i", "-",
      "-vf", "scale=1080:1920:flags=lanczos", "-c:v", "libx264", "-profile:v", "high", "-pix_fmt", "yuv420p", "-crf", "18", "-r", String(FPS),
      "-movflags", "+faststart", out], { stdio: ["pipe", "inherit", "inherit"] });
    for (let i = 0; i < n; i++) {
      const buf = await shot(i / FPS, { type: "jpeg", quality: 94 });
      if (!ff.stdin.write(buf)) await new Promise((r) => ff.stdin.once("drain", r));
      if (i % 30 === 0) console.log(`frame ${i}/${n} ${((Date.now() - t0) / 1000).toFixed(0)}s`);
    }
    ff.stdin.end(); await new Promise((r) => ff.on("close", r));
    console.log("video", out, n, "frames");
  }
  console.log("done", ((Date.now() - t0) / 1000).toFixed(1) + "s");
  await browser.close(); server.close();
})();
