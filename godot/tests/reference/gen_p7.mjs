// Usage: node gen_p7.mjs <path-to-prototype-root> > p7_character.json
// Runs the prototype's character schema, validation, codec, outfit and rules modules in Node 22 (pure ESM, no three.js).
// reference_p7.gd checks the Godot port against this output. Do not edit the JSON by hand.
const proto = process.argv[2];
if (!proto) { console.error("usage: node gen_p7.mjs <prototype-root>"); process.exit(1); }
const schema = await import(proto + "/src/character/schema.js");
const app = await import(proto + "/src/character/appearance.js");
const codec = await import(proto + "/src/character/codec.js");
const outfits = await import(proto + "/src/character/outfits.js");
const rules = await import(proto + "/src/character/rules.js");
const { createRng } = await import(proto + "/src/core/rng.js");

const rng = createRng(7);
function randomAppearance() {
  const a = {};
  for (const f of schema.FIELDS) {
    if (f.type === "range") a[f.key] = f.min + rng() * (f.max - f.min);
    else if (f.type === "enum") a[f.key] = f.options[Math.floor(rng() * f.options.length)];
    else a[f.key] = f.palette[Math.floor(rng() * f.palette.length)];
  }
  return a;
}

const cases = [];
for (let i = 0; i < 40; i++) {
  const a = i === 0 ? app.createDefaultAppearance() : randomAppearance();
  const encoded = codec.encodeAppearance(a);
  const decoded = codec.decodeAppearance(encoded);
  cases.push({
    appearance: app.sanitizeAppearance(a),
    encoded,
    decoded: decoded.ok ? decoded.appearance : null,
    body: rules.computeBody(app.sanitizeAppearance(a)),
    hidden: [...rules.hiddenParts(app.sanitizeAppearance(a))].sort(),
    sleeves: rules.sleevesOf(app.sanitizeAppearance(a)),
    legs: rules.legsOf(app.sanitizeAppearance(a)),
  });
}

const junk = {
  height: 9, muscle: -4, skinTone: 0xffffff + 5, eyeShape: "square", hairStyle: "bald", faceWidth: "1.0",
  headwear: "helmet", mask: "balaclava", top: "jacket", bottom: "shorts", extra: true,
};
const sanitizeCases = [
  { input: junk, output: app.sanitizeAppearance(junk) },
  { input: null, output: app.sanitizeAppearance(null) },
  { input: { bodyType: "heavy", chest: 2, waist: 0.2, hairColor: 0x1234 }, output: app.sanitizeAppearance({ bodyType: "heavy", chest: 2, waist: 0.2, hairColor: 0x1234 }) },
];
const validateCases = [
  { input: junk, errors: app.validateAppearance(junk) },
  { input: app.createDefaultAppearance(), errors: app.validateAppearance(app.createDefaultAppearance()) },
];

const bad = ["", "zz", "01", cases[0].encoded.slice(0, -2), cases[0].encoded + "00", "02" + cases[0].encoded.slice(2), cases[0].encoded.slice(0, 2) + "FF" + cases[0].encoded.slice(4), cases[0].encoded.toUpperCase()];
const decodeBad = bad.map((input) => ({ input, result: codec.decodeAppearance(input) }));

const presets = outfits.OUTFIT_PRESETS.map((p) => ({
  id: p.id,
  category: p.category,
  name: p.name,
  outfit: p.outfit,
  applied: outfits.applyOutfit(app.createDefaultAppearance(), p.outfit),
  applied_encoded: codec.encodeAppearance(outfits.applyOutfit(app.createDefaultAppearance(), p.outfit)),
}));

process.stdout.write(JSON.stringify({
  fields: schema.FIELDS,
  skin_tones: schema.SKIN_TONES, hair_colors: schema.HAIR_COLORS, eye_colors: schema.EYE_COLORS, fabric_colors: schema.FABRIC_COLORS,
  encoded_length: codec.ENCODED_LENGTH,
  finishes: rules.FINISHES,
  default_appearance: app.createDefaultAppearance(),
  cases, sanitize_cases: sanitizeCases, validate_cases: validateCases, decode_bad: decodeBad, presets,
  face_presets: schema.FACE_PRESETS,
}));
