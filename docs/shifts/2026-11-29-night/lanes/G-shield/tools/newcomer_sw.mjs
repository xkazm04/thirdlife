// G-shield step 5: a newcomer's key stream for Shield wall (only keys its key line names: W A S D, LMB, RMB, SPACE, E,
// SHIFT). A newcomer reacts late and mashes: walks at the raider, clicks, raises the shield late, tries each named key.
//   node newcomer_sw.mjs [frames] > devices.json
const N = +(process.argv[2] || 3600);
const ev = []; const k = (f, key, d) => ev.push([f, 'key', key, d]); const b = (f, btn, d) => ev.push([f, 'button', btn, d]);
let f = 200;                                       // reads the key card first
const dirs = ['W', 'W', 'A', 'W', 'D', 'S', 'W'];
for (let i = 0; f < N - 200; i++) {
  const d = dirs[i % dirs.length]; k(f, d, 1); k(f + 40 + (i % 3) * 15, d, 0);
  for (let j = 0; j < 3; j++) { b(f + 20 + j * 26, 'left', 1); b(f + 26 + j * 26, 'left', 0); }   // mashes light
  k(f + 120, 'Space', 1); k(f + 175, 'Space', 0);                                                  // shield up, late
  if (i % 4 === 1) { b(f + 190, 'right', 1); b(f + 200, 'right', 0); }                           // a heavy now and then
  if (i % 5 === 2) { k(f + 190, 'E', 1); k(f + 196, 'E', 0); }                                    // tries the bash
  if (i % 7 === 3) { k(f + 205, 'Shift', 1); k(f + 211, 'Shift', 0); }                            // a roll
  f += 230;
}
ev.sort((a, c) => a[0] - c[0]);
process.stdout.write(JSON.stringify(ev));
