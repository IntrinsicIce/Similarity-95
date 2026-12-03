// Builds a model module (models/<name>.js, export build(THREE) -> [Mesh]) into a .glb.
//   node tools/mesh/export.js <name> <out.glb>
const { chromium } = require("playwright");
const fs = require("fs"), path = require("path"), http = require("http");
(async () => {
  const [name, out] = process.argv.slice(2);
  const root = __dirname;
  const server = http.createServer((req, res) => {
    const file = path.join(root, decodeURIComponent(req.url.split("?")[0]));
    fs.readFile(file, (err, data) => { if (err) { res.writeHead(404); res.end(); return; }
      res.writeHead(200, { "Content-Type": file.endsWith(".js") ? "text/javascript" : "text/html" }); res.end(data); });
  }).listen(0);
  const browser = await chromium.launch();
  const page = await browser.newPage();
  page.on("pageerror", (e) => console.error("page error:", e.message));
  await page.goto(`http://localhost:${server.address().port}/export.html?model=/models/${name}.js`);
  await page.waitForFunction("window.done === true", null, { timeout: 60000 });
  const err = await page.evaluate("window.error");
  if (err) throw new Error(err);
  fs.writeFileSync(out, Buffer.from(await page.evaluate("window.result"), "base64"));
  console.log(out, fs.statSync(out).size, "bytes");
  // each piece's box (centre and size, in the model's own space)
  fs.writeFileSync(out.replace(/\.glb$/, ".json"), JSON.stringify(await page.evaluate("window.boxes"), null, 1));
  await browser.close(); server.close();
})();
