// Draws every texture in sheets.js on a canvas in headless Chromium and
// writes build/tex/<name>.png.
//   node tools/tex/draw.js [onlyName]
const { chromium } = require("playwright");
const fs = require("fs"), path = require("path");
(async () => {
  const only = process.argv[2] || "";
  const out = path.resolve(__dirname, "..", "..", "build", "tex");
  fs.mkdirSync(out, { recursive: true });
  // sheets.js first (it defines SHEETS and the helpers), then auras.js
  const code = ["sheets.js", "auras.js", "auras2.js", "podiums.js", "clues.js", "corefx.js", "pads.js", "sculpture.js", "stage.js"].map((f) => fs.readFileSync(path.join(__dirname, f), "utf8")).join("\n");
  const b = await chromium.launch();
  const page = await b.newPage();
  page.on("pageerror", (e) => console.error("page error:", e.message));
  // the game's fonts for lettering (bash tools/fetch_fonts.sh)
  const fontDir = path.resolve(__dirname, "..", "..", ".cache", "fonts");
  const faces = fs.existsSync(fontDir) ? fs.readdirSync(fontDir).filter((f) => /\.(woff2|ttf)$/.test(f)) : [];
  const css = faces.map((f) => `@font-face{font-family:"${f.replace(/[-_.].*$/, "")}";font-weight:${(f.match(/-(\d+)/) || [0, 400])[1]};src:url(data:font/${f.endsWith("ttf") ? "ttf" : "woff2"};base64,${fs.readFileSync(path.join(fontDir, f)).toString("base64")})}`).join("");
  await page.setContent(`<html><head><style>${css}</style></head><body><span style="font-family:Rubik">a</span><span style="font-family:Nunito">a</span></body></html>`);
  await page.evaluate("document.fonts.ready");
  await page.addScriptTag({ content: code });
  const names = await page.evaluate("Object.keys(SHEETS)");
  for (const n of names) {
    if (only && n !== only) continue;
    const data = await page.evaluate((n) => { const c = SHEETS[n](); return c.toDataURL("image/png"); }, n);
    fs.writeFileSync(path.join(out, n + ".png"), Buffer.from(data.split(",")[1], "base64"));
    console.log(n);
  }
  await b.close();
})();
