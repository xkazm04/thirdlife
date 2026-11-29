// G-shield step 0: a newcomer's key stream for the Create pack (only keys the screen names: RMB, LMB, Q, F, C, G; WASD).
// A newcomer reacts late and mashes: walks at the rival, holds the shield when told, clicks, tries each lit key once.
const ev = []; const k = (f, key, d) => ev.push([f, 'key', key, d]); const b = (f, btn, d) => ev.push([f, 'button', btn, d]);
k(40, 'W', 1); k(130, 'W', 0);
b(170, 'right', 1);                       // "Hold RIGHT MOUSE: shield up"
for (let f = 260; f < 700; f += 45) { b(f, 'left', 1); b(f + 6, 'left', 0); }   // "click LEFT MOUSE" while holding
b(720, 'right', 0);
let f = 760;
const dirs = ['W', 'A', 'W', 'D', 'S', 'W'];
for (let i = 0; f < 3500; i++) {
  const d = dirs[i % dirs.length]; k(f, d, 1); k(f + 50, d, 0);
  for (let j = 0; j < 4; j++) { b(f + 10 + j * 22, 'left', 1); b(f + 15 + j * 22, 'left', 0); }
  b(f + 110, 'right', 1); b(f + 170, 'right', 0);
  if (i === 2) { k(f + 190, 'F', 1); k(f + 196, 'F', 0); }
  if (i === 4) { k(f + 190, 'Q', 1); k(f + 196, 'Q', 0); }
  if (i === 6) { k(f + 190, 'G', 1); k(f + 196, 'G', 0); }
  if (i === 8) { k(f + 190, 'C', 1); k(f + 196, 'C', 0); }
  if (i === 10) { k(f + 190, 'Shift', 1); k(f + 196, 'Shift', 0); }
  f += 220;
}
ev.sort((a, c) => a[0] - c[0]);
process.stdout.write(JSON.stringify(ev));
