// node tools/mesh/view/shoot.js <glb> <out.png> [view] [coloursJson | key=<Kind>] [dist]
const { chromium } = require("playwright"); const fs = require("fs"), path = require("path"), http = require("http");
(async () => {
  const [glb, out, view, colours, dist, lookY] = process.argv.slice(2);
  const root = path.resolve(__dirname, ".."), repo = path.resolve(root, "..", "..");
  const server = http.createServer((req, res) => { const u = decodeURIComponent(req.url.split("?")[0]);
    const file = u.startsWith("/build/") ? path.join(repo, u) : path.join(root, u);
    fs.readFile(file, (e, d) => { if (e) { res.writeHead(404); res.end(); return; } res.writeHead(200, { "Content-Type": file.endsWith(".js") ? "text/javascript" : file.endsWith(".html") ? "text/html" : "application/octet-stream" }); res.end(d); }); }).listen(0);
  const b = await chromium.launch({ args: ["--use-gl=swiftshader", "--enable-unsafe-swiftshader"] }); const pg = await b.newPage({ viewport: { width: 1200, height: 900 } });
  pg.on("pageerror", (e) => console.error("page error:", e.message));
  const q = new URLSearchParams({ glb, view: view || "front", dist: dist || "1", lookY: lookY || "1.2" }); if (colours && colours.startsWith("key=")) q.set("key", colours.slice(4)); else q.set("colours", colours ? fs.readFileSync(colours, "utf8") : "{}");
  await pg.goto(`http://localhost:${server.address().port}/view/view.html?${q}`); await pg.waitForFunction("window.done === true", null, { timeout: 120000 });
  console.log(JSON.stringify(await pg.evaluate("window.tris")));
  await pg.screenshot({ path: out }); await b.close(); server.close();
})();
