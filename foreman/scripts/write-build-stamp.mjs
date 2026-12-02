// WP-09-06: writes dist/BUILD.json after tsc, so every build says what source it was built from (src/buildstamp.ts
// holds the hashing; this script runs the compiled copy that tsc has just written). Used by `npm run build` and `pretest`.
import path from "node:path";
import { fileURLToPath } from "node:url";

const pkgRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const { stampBuild } = await import(new URL("../dist/buildstamp.js", import.meta.url).href);
const s = stampBuild(pkgRoot);
console.log(`foreman build ${s.srcHash.slice(0, 12)} ${s.builtAt} (${Object.keys(s.files).length} source files)`);
