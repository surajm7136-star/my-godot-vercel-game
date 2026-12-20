// Usage: node gen_p3.mjs <path-to-prototype-root> > ref_p3.json
// Then run the Python step in the repo notes to write reference_p3.gd.
const proto = process.argv[2];
if (!proto) { console.error("usage: node gen_p3.mjs <prototype-root>"); process.exit(1); }
const { moveWithCollision, nearestBoxHit, rayBoxDistance } = await import(proto + "/src/game/collision.js");
const { computeMove } = await import(proto + "/src/game/movement.js");
const { createRng } = await import(proto + "/src/core/rng.js");
const rng = createRng(7);
const r = (a, b) => a + (b - a) * rng();
const boxes = [];
for (let i = 0; i < 6; i++) boxes.push({ x: r(-10, 10), z: r(-10, 10), halfX: r(0.5, 2), halfZ: r(0.5, 2), height: r(1, 3) });
const out = { boxes, move: [], ray: [], nearest: [], movement: [] };
for (let i = 0; i < 14; i++) {
  const x = r(-12, 12), z = r(-12, 12), dx = r(-2, 2), dz = r(-2, 2), rad = r(0.3, 0.7);
  const p = moveWithCollision(x, z, dx, dz, rad, boxes, 84);
  out.move.push({ x, z, dx, dz, r: rad, bound: 84, ex: p.x, ez: p.z });
}
for (let i = 0; i < 14; i++) {
  const o = { x: r(-12, 12), y: r(0, 3), z: r(-12, 12) };
  const a = r(0, Math.PI * 2), b = r(-0.6, 0.3);
  const len = Math.hypot(Math.cos(a), Math.sin(a), b);
  const d = { x: Math.cos(a) / len, y: b / len, z: Math.sin(a) / len };
  const single = rayBoxDistance(o, d, boxes[i % 6], 75);
  out.ray.push({ o, d, box: boxes[i % 6], max: 75, t: single === null ? -1 : single });
  const near = nearestBoxHit(o, d, boxes, 75);
  out.nearest.push({ o, d, max: 75, t: near === null ? -1 : near });
}
for (let i = 0; i < 14; i++) {
  const mx = r(-1.2, 1.2), my = r(-1.2, 1.2), yaw = r(-3.2, 3.2);
  const m = computeMove(mx, my, yaw, 6, 0.016);
  out.movement.push({ mx, my, yaw, speed: 6, dt: 0.016, dx: m.dx, dz: m.dz, moving: m.moving, facing: m.facing });
}
console.log(JSON.stringify(out));
