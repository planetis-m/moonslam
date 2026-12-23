// Compiles all shaders of the game to SPIR-V, into gfx/shaders/spv. From the
// game's folder:
//   npm install --ignore-scripts --prefix <folder> @webgpu/glslang@0.0.15
//   node gfx/shaders/build.mjs <folder> [--out=<another folder>]
// It takes a few seconds, says what is wrong in which file, writes only what
// changed and removes what no source makes any more.
//
// What there is to compile:
// - `*.vert.glsl` and `*.frag.glsl` here, in the variants listed below
// - those in picture/shaders, one shader each: the effects
// - looks/: materials, see `readLook`
// `parts/` holds what they share. `#include "<part>.glsl"` takes a part in once,
// however often it is asked for. The script adds the version, and VERT or FRAG.
import { existsSync, mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const effects = join(here, "../../picture/shaders");
const folder = process.argv.slice(2).find((a) => !a.startsWith("--"));
const target = resolve(process.argv.find((a) => a.startsWith("--out="))?.slice(6) ??
  join(here, "spv"));

function stop(why) {
  console.error(why);
  process.exit(1);
}
if (!folder) stop("usage: node build.mjs <folder with @webgpu/glslang> [--out=<folder>]");
if (!existsSync(join(folder, "node_modules/@webgpu/glslang")))
  stop(`no compiler in ${folder}. To get it:\n` +
    `  npm install --ignore-scripts --prefix ${folder} @webgpu/glslang@0.0.15`);
// The compiler keeps the console that it finds.
let said = [];
console.log = console.warn = (text) => said.push(text);
const glslang = createRequire(join(resolve(folder), "x.js"))("@webgpu/glslang")();

// Each variant is a list of defines; "" is the plain one.
const variants = {
  "body.vert": ["", "SKIN", "CHEAP"], "body.frag": ["CHEAP"],
  "depth.vert": ["", "SKIN", "EYE", "SKIN EYE"], "who.vert": ["", "SKIN"],
  "tiles.frag": ["", "SPREAD"], "present.frag": ["", "COPY", "SHRINK"],
};

// -----------------------------------------------------------------------------
// Sources

// The text with its parts in place of the includes; `seen` are those it has.
function expand(text, seen, file) {
  return text.replace(/^#include "(.+)"$/gm, (_, name) => {
    if (seen.has(name)) return "";
    seen.add(name);
    const part = join(here, "parts", name);
    if (!existsSync(part)) stop(`${file}: there is no part ${name}`);
    return expand(readFileSync(part, "utf8"), seen, name);
  });
}

// A look (looks/<name>.glsl) is up to eight sections, each after a line such as
// `//// detail`: vertex head, before (the bones), move, both heads (for the
// vertex and the fragment shader), head, detail, own, which replaces how the
// surface is lit. It gets fragment shaders of its own if it has one of the last
// three, and vertex shaders if it moves the vertices. Words in its comments
// leave out what it never needs:
//   SKINNED  only for shapes with bones
//   CHEAP    for crowds, lit per figure
//   PENLESS  no contour lines
//   PLAIN    never outlined, never fades; it can be painted in
function readLook(name) {
  const file = join(here, "looks", `${name}.glsl`);
  if (!existsSync(file)) stop(`families.nim: there is no look ${name}`);
  const pieces = readFileSync(file, "utf8").split(/^\/\/\/\/ (.+)$/m);
  const look = { name, text: pieces.join("\n") };
  for (let i = 1; i < pieces.length; i += 2) look[pieces[i]] = pieces[i + 1];
  const both = look["both heads"] ?? "";
  for (const head of ["vertex head", "head"])
    if (both || look[head]) look[head] = both + (look[head] ?? "");
  look.says = (word) => look.text.includes(word);
  return look;
}
// Its heads with their parts, but without what the shader has already.
const headOf = (look, head, base) => expand(look[head] ?? "", new Set(base), look.name);
const partsOf = (file) => {
  const seen = new Set();
  expand(readFileSync(join(here, file), "utf8"), seen, file);
  return seen;
};
const surfaceParts = partsOf("body.frag.glsl"), vertexParts = partsOf("body.vert.glsl");

// -----------------------------------------------------------------------------
// Families: many looks in one shader

// Gives what a look defines its number, so that names don't clash, and undoes
// its macros after `body`, which holds its code.
function numbered(head, codes, i, body) {
  let outer = head;  // without what is inside braces
  while (/\{[^{}]*\}/.test(outer)) outer = outer.replace(/\{[^{}]*\}/g, ";");
  const defined = new Set([
    ...outer.matchAll(/(?:^|[;}\n])\s*(?:const\s+)?(?:void|float|int|bool|[iu]?vec\d|mat\d)\s+(\w+)\s*[(=;[]/g),
    ...outer.matchAll(/\bstruct\s+(\w+)/g),
    ...outer.matchAll(/\b(\w+)\[\d+\]\s*=/g)].map((m) => m[1]));
  const rename = (code) => [...defined].reduce((c, word) =>
    c.replace(new RegExp(`(?<!\\.)\\b${word}\\b`, "g"), `${word}N${i}`), code);
  const macros = [...(head + codes.join("")).matchAll(/^\s*#define (\w+)/gm)]
    .map((m) => `#undef ${m[1]}\n`).join("");
  return `${rename(head)}\n${body(...codes.map(rename))}\n${macros}`;
}

// One look with the code of many; `uKind` picks its colours.
function joinLooks(names) {
  let head = "", cases = "";
  names.forEach((name, i) => {
    if (name === "plain") return;
    const look = readLook(name);
    if (look.own) stop(`${name} can't be in a family, it lights itself`);
    head += numbered(headOf(look, "head", surfaceParts), [look.detail ?? ""], i, (detail) =>
      `void detail${i}(inout Surf s, int m, int id) {\n${detail}\n}`);
    cases += `case ${i}: detail${i}(s, m, id); break;\n`;
  });
  return { expanded: true, head, detail: `switch (int(uKind + .5)) {\n${cases}default: break; }` };
}
// The same for how they move; `uMover` picks.
function joinMovers(names, forLines) {
  const at = "inout vec3 p, inout vec3 n, inout vec3 g";
  let head = "", before = "", move = "";
  names.forEach((name, i) => {
    if (name === "still") return;
    const look = readLook(name);
    if (forLines && look.says("PENLESS")) return;
    head += numbered(headOf(look, "vertex head", vertexParts),
      [look.before ?? "", look.move ?? ""], i, (first, then) =>
        `void before${i}(${at}, int part) {\n${first}\n}
void move${i}(${at}) {\n${then}\n}`);
    before += `case ${i}: before${i}(p, n, g, part); break;\n`;
    move += `case ${i}: move${i}(p, n, g); break;\n`;
  });
  const pick = (cases) => `switch (int(uMover + .5)) {\n${cases}default: break; }`;
  return { expanded: true, "vertex head": head, before: pick(before), move: pick(move) };
}
const families = new Map([...readFileSync(join(here, "../families.nim"), "utf8")
  .matchAll(/^  (\w+) = \[([^\]]*)\]/gm)].map((m) =>
    [m[1].toLowerCase(), [...m[2].matchAll(/"(\w+)"/g)].map((n) => n[1])]));
const moverFamilies = { moving: "", clothing: "SKIN" };
const inFamily = new Set([...families].filter(([f]) => !(f in moverFamilies))
  .flatMap(([, members]) => members));
const inMovers = new Set(Object.keys(moverFamilies).flatMap((f) => families.get(f)));

// -----------------------------------------------------------------------------
// Compiling

// Leaves out the names that glslang keeps for debuggers and the functions
// that nothing calls; it writes all the parts into every file.
function strip(code) {
  const pieces = [], functions = new Map();
  let current = null;
  for (let i = 5; i < code.length; i += code[i] >>> 16) {
    const op = code[i] & 0xffff, words = code.subarray(i, i + (code[i] >>> 16));
    if (op >= 3 && op <= 8) continue;                   // OpSource .. OpLine
    if (op === 54) {                                    // OpFunction
      current = { words: [], calls: [] };
      functions.set(words[2], current);
      pieces.push(current);
    }
    if (current) {
      current.words.push(...words);
      if (op === 57) current.calls.push(words[3]);      // OpFunctionCall
      if (op === 56) current = null;                    // OpFunctionEnd
    } else pieces.push({ words: [...words], entry: op === 15 && words[2] });
  }
  const used = new Set();
  const visit = (id) => {
    const f = functions.get(id);
    if (!used.has(f)) { used.add(f); f.calls.forEach(visit); }
  };
  visit(pieces.find((p) => p.entry).entry);
  const all = new Set(functions.values());
  return Uint32Array.from([...code.subarray(0, 5),
    ...pieces.filter((p) => !all.has(p) || used.has(p)).flatMap((p) => p.words)]);
}

let failed = 0;
const made = new Set();
mkdirSync(target, { recursive: true });

// `name` is a file without `.glsl`, such as "body.vert"; the result is called
// body[.<look>][.<define>].vert.spv.
function compile(name, variant = "", look = {}, from = here) {
  const cut = name.lastIndexOf("."), base = name.slice(0, cut), stage = name.slice(cut + 1);
  const defines = variant.split(" ").filter(Boolean), seen = new Set();
  const text = expand(readFileSync(join(from, `${name}.glsl`), "utf8"), seen, name);
  const head = (which) => look.expanded ? look[which] ?? "" : headOf(look, which, seen);
  const source = `#version 450\n${[stage.toUpperCase(), ...defines]
    .map((d) => `#define ${d}\n`).join("")}` + text
    .replace("@HEAD", () => head("vertex head"))
    .replaceAll("@BEFORE", () => look.before ?? "")
    .replaceAll("@MOVE", () => look.move ?? "")
    .replace("@LOOKHEAD", () => head("head"))
    .replace("@DETAIL", () => look.detail ?? "")
    .replace("@OWN", () => look.own ?? (defines.includes("CHEAP") ?
      "col = mix(easy(s), s.lit, s.glow);" : "col = press(s);"));
  const out = [base, ...(look.name ? [look.name] : []),
    ...defines.map((d) => d.toLowerCase()), stage, "spv"].join(".");
  if (made.has(out)) stop(`${out} is made twice`);
  made.add(out);
  said = [];
  try {
    const code = strip(glslang.compileGLSL(source, stage === "vert" ? "vertex" : "fragment", false));
    const bytes = Buffer.from(code.buffer, code.byteOffset, code.byteLength);
    const file = join(target, out);
    if (!existsSync(file) || !readFileSync(file).equals(bytes)) writeFileSync(file, bytes);
  } catch (e) {
    failed++;
    console.error(`${out}: ${said.length ? "" : e.message ?? e}`);
    for (const [, line, why] of said.join("\n").matchAll(/ERROR: 0:(\d+): (.*)/g))
      if (!why.includes("compilation terminated"))
        console.error(`  ${why.trim()}, in: ${source.split("\n")[line - 1].trim()}`);
  }
}
const sources = (from) => readdirSync(from).filter((f) => /\.(vert|frag)\.glsl$/.test(f))
  .map((f) => f.slice(0, -5));

for (const name of sources(here))
  for (const variant of variants[name] ?? [""]) compile(name, variant);
for (const name of sources(effects)) compile(name, "", {}, effects);
for (const file of readdirSync(join(here, "looks"))) {
  const name = file.slice(0, -5), look = readLook(name);
  const cheap = look.says("CHEAP"), plain = look.says("PLAIN");
  if (!inFamily.has(name) && (look.head || look.detail || look.own))
    compile("body.frag", cheap ? "CHEAP" : plain ? "" : "GHOST", look);
  if ((look.move || look.before) && !inMovers.has(name)) {
    const wanted = [["body.vert", cheap ? "CHEAP" : ""], ["depth.vert", ""]];
    if (!plain) wanted.push(["depth.vert", "EYE"], ["who.vert", ""]);
    for (const [shader, variant] of wanted)
      compile(shader, `${look.says("SKINNED") ? "SKIN" : ""} ${variant}`, look);
    // Pen lines follow only the bones of what moves after them.
    if (!look.says("PENLESS") && (look.before || !look.says("SKINNED")))
      compile("line.vert", "", look);
  }
}
for (const [name, members] of families) {
  if (name in moverFamilies) {
    const look = { name, ...joinMovers(members, false) }, skin = moverFamilies[name];
    for (const [shader, variant] of [["body.vert", ""], ["depth.vert", ""],
      ["depth.vert", "EYE"], ["who.vert", ""]])
      compile(shader, `${skin} ${variant}`, look);
    compile("line.vert", "", { name, ...joinMovers(members, true) });
  } else compile("body.frag", "GHOST", { name, ...joinLooks(members) });
}
for (const file of readdirSync(target)) if (!made.has(file)) rmSync(join(target, file));
if (failed) stop(`${failed} of ${made.size} shaders failed`);
