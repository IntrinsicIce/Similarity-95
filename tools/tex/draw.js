// Draws every texture in sheets.js on a canvas in headless Chromium and
// writes build/tex/<name>.png.
//   node tools/tex/draw.js [onlyName]
const { chromium } = require("playwright");
const fs = require("fs"), path = require("path");
(async () => {
  const only = process.argv[2] || "";
  const out = path.resolve(__dirname, "..", "..", "build", "tex");
  fs.mkdirSync(out, { recursive: true });
  const code = fs.readFileSync(path.join(__dirname, "sheets.js"), "utf8");
  const b = await chromium.launch();
  const page = await b.newPage();
  page.on("pageerror", (e) => console.error("page error:", e.message));
  await page.setContent("<html><body></body></html>");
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
