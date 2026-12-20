// Usage: node gen_p5.mjs <path-to-prototype-root> > p5_city.json
// Runs the prototype's city layout, building/prop planners, spatial index and generateCity in Node 22
// and prints the results as JSON. reference_p5.gd checks the Godot port against this file.
const proto = process.argv[2];
if (!proto) { console.error("usage: node gen_p5.mjs <prototype-root>"); process.exit(1); }

const SEED = 4242;
const layout = await import(proto + "/src/city/layout.js");
const { generateCity } = await import(proto + "/src/city/generate.js");
const { createRng } = await import(proto + "/src/core/rng.js");

const first = createRng(SEED);
const rngFirst = [];
for (let i = 0; i < 20; i++) rngFirst.push(first());

const city = generateCity(createRng(SEED));
// The prototype spatial index stamps a "_q" query field onto each box. Strip it so only data is compared.
const clean = (o) => { const { _q, ...rest } = o; return rest; };
const nb = city.buildings.length;
const solid = city.obstacleList.slice(nb, -4).map(clean);
const walls = city.obstacleList.slice(-4).map(clean);

// generateCity does not return its reachable mask, so rebuild it the same way generate.js does.
const navgrid = await import(proto + "/src/city/navgrid.js");
const reachMask = navgrid.reachableMask(city.nav, layout.lineCoord(3), layout.lineCoord(3));
let reachCount = 0;
for (const v of reachMask) reachCount += v;
let blockedCount = 0;
for (const v of city.nav.blocked) blockedCount += v;

const queries = [
  [-100, -100, 100, 100], [0, 0, 20, 20], [-374, -374, -300, -300], [200, -50, 260, 50],
  [-10, 300, 10, 374], [-60, -60, 60, 60], [120, 120, 130, 130],
];
const queryCounts = queries.map(([a, b, c, d]) => city.obstacles.query(a, b, c, d).length);

const chunkPoints = [[-360, -360], [0, 0], [359, 359], [-400, 500], [120, -120]];
const chunks = chunkPoints.map(([x, z]) => ({ x, z, ...layout.chunkOf(x, z) }));

const out = {
  seed: SEED,
  rng_first: rngFirst,
  line_coords: [0, 1, 2, 3, 4, 5, 6].map((i) => layout.lineCoord(i)),
  road_widths: [0, 1, 2, 3, 4, 5, 6].map((i) => layout.roadWidth(i)),
  bound: layout.BOUND,
  blocks: layout.allBlocks(),
  chunks,
  zones: layout.makeZones(),
  buildings: city.buildingSpecs,
  building_boxes: city.buildings.map(clean),
  props: city.props.map((p) => ({
    type: p.type, x: p.x, z: p.z, rot: p.rot, scale: p.scale,
    variant: p.variant ?? -1, length: p.length ?? 0,
  })),
  solid,
  walls,
  spatial_queries: queries,
  spatial_counts: queryCounts,
  nav: { w: city.nav.w, h: city.nav.h, blocked: blockedCount, reach: reachCount },
  player_spawns: city.playerSpawns,
  enemy_spawns: city.enemySpawns.map(([x, z]) => ({ x, z })),
  pickups: city.pickupSpecs.map((p) => ({ x: p.x, z: p.z, type: p.type })),
};
process.stdout.write(JSON.stringify(out));
