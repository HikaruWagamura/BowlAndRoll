// Renders the Crock and Hole sounds and the crowd bed. Nothing is sampled.
// Run: node tools/sounds/render_board.mjs
import { writeFileSync, mkdirSync } from 'node:fs';
let seed = 11;
Math.random = () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; };
const SR = 44100, TAU = Math.PI * 2, nz = () => Math.random() * 2 - 1;
const mk = (sec, f) => { const a = new Float32Array(Math.floor(sec * SR)); for (let i = 0; i < a.length; i++) a[i] = f(i / SR, i); return a; };
const modal = (modes, sec, click, thud) => { let hp = 0, last = 0; return mk(sec, (t) => { let s = 0; for (const [f, g, d] of modes) s += Math.sin(TAU * f * t) * g * Math.exp(-t * d); const n = nz(); hp = 0.7 * (hp + n - last); last = n; return (s + hp * click * Math.exp(-t * 700) + Math.sin(TAU * (105 * t + 1.2 * (1 - Math.exp(-t * 45)))) * thud * Math.exp(-t * 30)) * Math.min(1, t / 0.0004); }); };
const crowd = (sec, env, bright) => { const V = Array.from({ length: 26 }, () => ({ f: 110 + 190 * Math.random(), a: 480 + 620 * Math.random(), r: 1.5 + 4.5 * Math.random(), p: Math.random() * 9, y1: 0, y2: 0, z1: 0, z2: 0, ph: 0 })); return mk(sec, (t) => { let s = 0; const e = env(t); for (const v of V) { v.ph += v.f * (1 + 0.28 * bright * e + 0.05 * Math.sin(t * v.r * 2 + v.p)) / SR; const src = ((v.ph % 1) * 2 - 1) * 0.55 + nz() * (0.5 + 0.7 * bright); const gate = Math.max(0, Math.sin(t * v.r + v.p) * 0.6 + 0.4 + bright * 0.5); const c = 2 * 0.985 * Math.cos(TAU * v.a * (1 + 0.5 * bright) / SR), y = src * 0.028 + c * v.y1 - 0.9702 * v.y2; v.y2 = v.y1; v.y1 = y; const c2 = 2 * 0.97 * Math.cos(TAU * v.a * 2.4 / SR), z = src * 0.02 + c2 * v.z1 - 0.9409 * v.z2; v.z2 = v.z1; v.z1 = z; s += (y + z * 0.6) * gate; } return s * 0.085 * e * Math.min(1, t / 0.05) * Math.min(1, (sec - t) / 0.4); }); };
const RECIPE = {
click: () => modal([[1650, 0.34, 85], [2720, 0.26, 105], [4180, 0.13, 150], [820, 0.22, 75]], 0.28, 0.45, 0.22),
peg: () => modal([[2960, 0.24, 26], [4710, 0.12, 38], [1420, 0.2, 90], [690, 0.18, 80]], 0.5, 0.3, 0.1),
rail: () => modal([[172, 0.5, 26], [296, 0.28, 36], [610, 0.1, 60]], 0.4, 0.1, 0.45),
drop: () => modal([[240, 0.4, 34], [520, 0.2, 50]], 0.3, 0.12, 0.3),
flick: () => modal([[980, 0.2, 110], [1900, 0.12, 150]], 0.2, 0.35, 0.3),
hole: () => { const a = RECIPE.click(), b = modal([[318, 0.55, 17], [585, 0.28, 24], [930, 0.14, 34]], 0.7, 0.16, 0.5); return mk(0.9, (t, i) => (i < a.length ? a[i] * 0.45 : 0) + (i >= 4200 ? (b[i - 4200] || 0) : 0) + (i >= 10200 ? (b[i - 10200] || 0) * 0.3 : 0)); },
slideOnce: () => { let lo = 0, b = 0; return mk(2.2, (t) => { const v = 1 - t / 2.2, n = nz(); b += (0.10 + 0.25 * v) * (n - b); lo += 0.03 * (n - lo); return (b - lo) * 0.62 * (0.12 + 0.88 * v) * Math.min(1, t / 0.02) * Math.min(1, v * 8); }); },
murmur: () => crowd(5, () => 0.42, 0), hush: () => crowd(4.5, (t) => t < 1.1 ? 0.45 : 0.45 * Math.exp(-(t - 1.1) * 2.6) + 0.035, 0),
cheer: () => crowd(3.4, (t) => (t < 0.5 ? 0.3 + 1.4 * t : Math.exp(-(t - 0.5) * 0.75)) * 1.05, 1),
old: () => mk(0.09, (t) => (Math.sin(TAU * 180 * t) * 0.72 + nz() * 0.28) * Math.exp(-t * 36) * 0.5)
};
// Fold the tail into the head so a loop has no seam.
const looped = (raw, sec, fold) => { const n = Math.floor(SR * sec), f = Math.floor(SR * fold), out = raw.slice(0, n); for (let i = 0; i < f; i++) { const k = i / f; out[i] = raw[i] * Math.sqrt(k) + raw[n + i] * Math.sqrt(1 - k); } return out; };
const slide = () => { let lo = 0, b = 0; return looped(mk(2.4, () => { const n = nz(); b += 0.4 * (n - b); lo += 0.03 * (n - lo); return b - lo; }), 2, 0.4); };
const bed = () => { const a = crowd(15.4, () => 0.42, 0); const start = Math.floor(SR * 0.2); return looped(a.slice(start), 14, 0.7); };
const WANT = { click: [RECIPE.click, 0.85], peg: [RECIPE.peg, 0.7], rail: [RECIPE.rail, 0.8], drop: [RECIPE.drop, 0.7], flick: [RECIPE.flick, 0.7], hole: [RECIPE.hole, 0.85], slide: [slide, 0.5], murmur: [bed, 0.6], swell: [RECIPE.cheer, 0.75] };
const dir = new URL('../../assets/audio/sfx/board/', import.meta.url);
mkdirSync(dir, { recursive: true });
for (const [name, [make, peak]] of Object.entries(WANT)) {
  let s = make(); let rate = SR;
  if (name === 'murmur' || name === 'swell') { const h = new Float32Array(s.length >> 1); for (let i = 0; i < h.length; i++) h[i] = (s[2 * i] + s[2 * i + 1]) / 2; s = h; rate = SR / 2; }
  let top = 0; for (const v of s) top = Math.max(top, Math.abs(v));
  const out = Buffer.alloc(44 + s.length * 2);
  out.write('RIFF', 0); out.writeUInt32LE(36 + s.length * 2, 4); out.write('WAVEfmt ', 8);
  out.writeUInt32LE(16, 16); out.writeUInt16LE(1, 20); out.writeUInt16LE(1, 22); out.writeUInt32LE(rate, 24);
  out.writeUInt32LE(rate * 2, 28); out.writeUInt16LE(2, 32); out.writeUInt16LE(16, 34);
  out.write('data', 36); out.writeUInt32LE(s.length * 2, 40);
  const fade = name === 'slide' || name === 'murmur' ? 0 : 400;
  for (let i = 0; i < s.length; i++) out.writeInt16LE(Math.round(s[i] / top * peak * Math.min(1, fade ? (s.length - i) / fade : 1) * 32767), 44 + i * 2);
  writeFileSync(new URL(name + '.wav', dir), out);
}
