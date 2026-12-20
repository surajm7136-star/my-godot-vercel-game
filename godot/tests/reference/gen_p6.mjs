// Usage: node gen_p6.mjs <path-to-prototype-root> > p6_ground.json
// Runs the prototype's ground and road geometry (src/city/roadGeometry.js) in Node 22. MeshBuilder.floor is wrapped
// to record every rectangle in call order, so reference_p6.gd can compare the Godot port rectangle by rectangle.
const proto = process.argv[2];
if (!proto) { console.error("usage: node gen_p6.mjs <prototype-root>"); process.exit(1); }
const { MeshBuilder } = await import(proto + "/src/city/meshBuilder.js");
const { buildRoadMesh } = await import(proto + "/src/city/roadGeometry.js");
const { allBlocks } = await import(proto + "/src/city/layout.js");

const rects = [];
const original = MeshBuilder.prototype.floor;
MeshBuilder.prototype.floor = function (xa, za, xb, zb, y, color, uvs) {
  rects.push({ xa, za, xb, zb, y, color });
  return original.call(this, xa, za, xb, zb, y, color, uvs);
};
const mesh = buildRoadMesh(allBlocks());
MeshBuilder.prototype.floor = original;
process.stdout.write(JSON.stringify({ rects, triangles: mesh.triangleCount }));
