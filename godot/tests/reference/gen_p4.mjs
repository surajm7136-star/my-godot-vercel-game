// Usage: node gen_p4.mjs <path-to-prototype-root>
// Runs the prototype's navigation grid, A* and enemy AI and prints JSON for make_reference_p4.py.
const proto = process.argv[2];
if (!proto) { console.error("usage: node gen_p4.mjs <prototype-root>"); process.exit(1); }
const { buildNavGrid, findPath, lineClear, nearestWalkable } = await import(proto + "/src/city/navgrid.js");
const { stepEnemy, createEnemy } = await import(proto + "/src/game/enemyAI.js");
const { createRng } = await import(proto + "/src/core/rng.js");

const rng = createRng(11);
const r = (a, b) => a + (b - a) * rng();
const boxes = [];
for (let i = 0; i < 28; i++) boxes.push({ x: r(-70, 70), z: r(-70, 70), halfX: r(1, 4), halfZ: r(1, 4), height: r(2, 8) });
const bounds = { minX: -84, maxX: 84, minZ: -84, maxZ: 84 };
const nav = buildNavGrid(boxes, bounds);
let blockedCount = 0;
for (const v of nav.blocked) blockedCount += v;

const cfg = { health: 60, radius: 0.5, aggroRange: 27, attackRange: 2.2, attackDamage: 9, attackCooldownMs: 1100, speedMin: 1.4, speedVar: 0.45 };
const out = { boxes, w: nav.w, h: nav.h, blocked: blockedCount, paths: [], clear: [], nearest: [], sims: [] };

for (let i = 0; i < 12; i++) {
  const s = [r(-75, 75), r(-75, 75)], g = [r(-75, 75), r(-75, 75)];
  const p = findPath(nav, s[0], s[1], g[0], g[1], { maxExpand: 40000 });
  out.paths.push({ s, g, path: p === null ? null : p.map((q) => [q[0], q[1]]) });
}
for (let i = 0; i < 12; i++) {
  const a = [r(-75, 75), r(-75, 75)], b = [r(-75, 75), r(-75, 75)];
  out.clear.push({ a, b, clear: lineClear(nav, a[0], a[1], b[0], b[1]) });
}
for (let i = 0; i < 8; i++) {
  const p = [r(-80, 80), r(-80, 80)];
  const n = nearestWalkable(nav, p[0], p[1], 6);
  out.nearest.push({ p, n: n === null ? null : [n[0], n[1]] });
}

function runSim(useNav, start, roll1, roll2, dt, steps) {
  const seq = [roll1, roll2];
  const e = createEnemy(start[0], start[1], cfg, () => seq.shift());
  let dmg = 0, attacks = 0;
  const samples = {};
  for (let s = 0; s < steps; s++) {
    const target = { x: 4 * Math.cos(0.02 * s), z: 4 * Math.sin(0.02 * s) };
    const d = stepEnemy(e, target, dt, s * 50, boxes, cfg, 84, useNav ? nav : null);
    dmg += d;
    if (d > 0) attacks++;
    if ([49, 99, 149, 199].includes(s)) samples[s] = [e.x, e.z];
  }
  return { start, roll1, roll2, dt, steps, useNav, x: e.x, z: e.z, yaw: e.yaw, dmg, attacks, samples };
}
out.sims.push(runSim(true, [-15, -10], 0.3, 0.6, 0.05, 200));
out.sims.push(runSim(true, [-20, 15], 0.9, 0.1, 0.05, 200));
out.sims.push(runSim(false, [-10, -6], 0.5, 0.5, 0.05, 200));
console.log(JSON.stringify(out));
