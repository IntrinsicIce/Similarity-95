// The aura preview stage's own surfaces (stg_), drawn in colour (they're real
// surfaces, not effects): a starfield backdrop that tiles round the stage,
// and the floor disc you stand on. Nothing here is shared with any other
// part of the game.
SHEETS.stg_stars = () => {
  // 1024 x 1024, tiles round the curved backdrop; deep indigo at the top to
  // violet at the floor, soft nebula clouds, stars of every size
  const N = 1024, c = canvas(N, N), g = c.getContext("2d"), r = rng(7101);
  const bg = g.createLinearGradient(0, 0, 0, N);
  bg.addColorStop(0, "#0b0626"); bg.addColorStop(0.55, "#1c0d52"); bg.addColorStop(1, "#3a1484");
  g.fillStyle = bg; g.fillRect(0, 0, N, N);
  // nebula: wide soft clouds in pink, violet and teal, wrapped across the edge
  const cloud = (x, y, rad, col) => { for (const dx of [-N, 0, N]) { const gr = g.createRadialGradient(x + dx, y, 0, x + dx, y, rad); gr.addColorStop(0, col); gr.addColorStop(1, "rgba(0,0,0,0)"); g.fillStyle = gr; g.fillRect(x + dx - rad, y - rad, rad * 2, rad * 2); } };
  g.globalCompositeOperation = "lighter";
  for (let k = 0; k < 9; k++) cloud(r() * N, 200 + r() * 600, 160 + r() * 220, ["rgba(255,79,168,0.18)", "rgba(143,99,255,0.22)", "rgba(47,224,200,0.12)"][k % 3]);
  // stars: many tiny, some bright with a soft halo, a few with cross flares
  for (let k = 0; k < 900; k++) { const x = r() * N, y = r() * N * 0.92, s = r() < 0.9 ? 0.6 + r() * 1.2 : 1.8 + r() * 1.6;
    g.fillStyle = `rgba(255,255,255,${0.35 + r() * 0.6})`; g.beginPath(); g.arc(x, y, s, 0, Math.PI * 2); g.fill(); }
  for (let k = 0; k < 40; k++) { const x = r() * N, y = r() * N * 0.85, s = 6 + r() * 10;
    const gr = g.createRadialGradient(x, y, 0, x, y, s); gr.addColorStop(0, "rgba(255,255,255,0.95)"); gr.addColorStop(0.3, "rgba(255,240,210,0.5)"); gr.addColorStop(1, "rgba(255,240,210,0)"); g.fillStyle = gr; g.fillRect(x - s, y - s, s * 2, s * 2);
    if (k % 4 === 0) { g.strokeStyle = "rgba(255,255,255,0.6)"; g.lineWidth = 1.5; g.beginPath(); g.moveTo(x - s * 2.2, y); g.lineTo(x + s * 2.2, y); g.moveTo(x, y - s * 2.2); g.lineTo(x, y + s * 2.2); g.stroke(); } }
  // a glowing horizon where the wall meets the floor
  g.globalCompositeOperation = "source-over";
  const hz = g.createLinearGradient(0, N * 0.86, 0, N); hz.addColorStop(0, "rgba(255,120,220,0)"); hz.addColorStop(1, "rgba(255,150,230,0.55)"); g.fillStyle = hz; g.fillRect(0, N * 0.86, N, N * 0.14);
  return c;
};

SHEETS.stg_floor = () => {
  // the floor disc, 1024 across: glossy deep violet, a gold ring at the edge,
  // a ring of light dots, fine rays toward the middle, a soft spotlight pool
  const N = 1024, c = canvas(N, N), g = c.getContext("2d"), C = N / 2;
  const base = g.createRadialGradient(C - 80, C - 80, 40, C, C, C);
  base.addColorStop(0, "#5a2fc4"); base.addColorStop(0.6, "#3a1890"); base.addColorStop(1, "#22105c");
  g.fillStyle = base; g.beginPath(); g.arc(C, C, C, 0, Math.PI * 2); g.fill();
  // rays from the middle + crisp concentric stage rings
  g.globalCompositeOperation = "lighter";
  for (let k = 0; k < 24; k++) { const a = k / 24 * Math.PI * 2; g.fillStyle = k % 2 ? "rgba(255,79,168,0.13)" : "rgba(143,99,255,0.15)"; g.beginPath(); g.moveTo(C, C); g.arc(C, C, C * 0.92, a, a + Math.PI / 24); g.closePath(); g.fill(); }
  // dramatic spotlight pool with concentric showtime facets where the avatar stands
  const pool = g.createRadialGradient(C, C, 0, C, C, 240); pool.addColorStop(0, "rgba(255,244,210,0.68)"); pool.addColorStop(0.5, "rgba(255,215,140,0.22)"); pool.addColorStop(1, "rgba(255,236,190,0)"); g.fillStyle = pool; g.fillRect(C - 240, C - 240, 480, 480);
  g.globalCompositeOperation = "source-over";
  // rings: a gold edge with double pinstripes, a glowing teal inner track, and subtle diamond inlays
  const ringAt2 = (rad, w, col) => { g.strokeStyle = col; g.lineWidth = w; g.beginPath(); g.arc(C, C, rad, 0, Math.PI * 2); g.stroke(); };
  ringAt2(C - 18, 28, "#ffc93a"); ringAt2(C - 18, 5, "#fff5c4"); ringAt2(C - 44, 7, "#e89a12"); ringAt2(360, 4, "rgba(255,209,82,0.5)"); ringAt2(250, 12, "#2fe0c8"); ringAt2(250, 3, "#c4fff6");
  // marquee dots round the edge, lit
  for (let k = 0; k < 40; k++) { const a = k / 40 * Math.PI * 2, x = C + Math.cos(a) * (C - 70), y = C + Math.sin(a) * (C - 70);
    const d = g.createRadialGradient(x - 3, y - 3, 0, x, y, 11); d.addColorStop(0, "#ffffff"); d.addColorStop(0.6, "#fff1b0"); d.addColorStop(1, "rgba(255,241,176,0)"); g.fillStyle = d; g.beginPath(); g.arc(x, y, 11, 0, Math.PI * 2); g.fill(); }
  return c;
};
