// Renders the match sounds in assets/audio/sfx/premium. Nothing is sampled,
// so there is no licence to keep. Run: node tools/sounds/render.mjs
import { writeFileSync, mkdirSync } from 'node:fs';
// Same noise every run, so the files only change when a recipe does.
let seed = 7;
Math.random = () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; };
const SR = 44100;
const mk = (sec, f, sr = SR) => { const a = new Float32Array(Math.floor(sec * sr)); for (let i = 0; i < a.length; i++) a[i] = f(i / sr, i); return a; };
const nz = () => Math.random() * 2 - 1;
const TAU = Math.PI * 2;
const modal = (modes, sec, click, thud) => { let hp = 0, last = 0; return mk(sec, (t) => { let s = 0; for (const [f, g, d] of modes) s += Math.sin(TAU * f * t) * g * Math.exp(-t * d); const n = nz(); hp = 0.7 * (hp + n - last); last = n; s += hp * click * Math.exp(-t * 900); s += Math.sin(TAU * (90 * t + 1.6 * (1 - Math.exp(-t * 40)))) * thud * Math.exp(-t * 26); return s * Math.min(1, t / 0.0004); }); };
const NEW = {
release: () => { let lp = 0; return mk(0.55, (t) => { lp += 0.09 * (nz() - lp); const sw = lp * 1.5 * Math.sin(Math.PI * Math.min(1, t / 0.2)) * (t < 0.2 ? 1 : 0); const u = t - 0.17; const land = u > 0 ? Math.sin(TAU * 74 * u) * 0.75 * Math.exp(-u * 22) + lp * 1.6 * Math.exp(-u * 16) : 0; return sw * 0.5 + land; }); },
roll: (sec = 3.4) => { let b = 0, lo = 0, lo2 = 0, ph = 0, tick = 0; return mk(sec, (t) => { const v = Math.pow(1 - t / sec, 0.7); ph += TAU * (1.2 + 7 * v) / SR; const n = nz(); lo += (0.02 + 0.10 * v) * (n - lo); lo2 += 0.012 * (n - lo2); b += 0.4 * (n - b); if (Math.random() < 0.0006 * (0.3 + v)) tick = 0.5; tick *= 0.985; const wob = 0.78 + 0.22 * Math.sin(ph); return (lo * 0.75 * wob + lo2 * 2.2 * wob + (n - b) * tick * 0.16) * (0.25 + 0.75 * v) * Math.min(1, t / 0.08) * Math.min(1, (sec - t) / 0.25); }); },
soft: () => modal([[1180, 0.30, 95], [1910, 0.17, 130], [3020, 0.08, 190], [520, 0.16, 70]], 0.3, 0.12, 0.18),
hard: () => modal([[1120, 0.40, 62], [1790, 0.30, 85], [2870, 0.18, 120], [4310, 0.10, 170], [470, 0.26, 48]], 0.45, 0.42, 0.55),
jack: () => modal([[2140, 0.34, 58], [3380, 0.2, 80], [5150, 0.1, 120], [890, 0.16, 60]], 0.4, 0.3, 0.16),
bank: () => { let lp = 0; const m = modal([[196, 0.5, 24], [318, 0.3, 32], [545, 0.14, 48]], 0.5, 0.1, 0.5); return m.map((s, i) => { lp += 0.12 * (nz() - lp); return s + lp * 0.7 * Math.exp(-i / SR * 30); }); },
good: () => mk(1.3, (t) => { let s = 0; [[587.3, 0], [880, 0.09], [1174.7, 0.18]].forEach(([f, d]) => { const u = t - d; if (u > 0) s += (Math.sin(TAU * f * u) * 0.24 + Math.sin(TAU * f * 2.756 * u) * 0.05 * Math.exp(-u * 9)) * Math.exp(-u * 4.2) * Math.min(1, u / 0.003); }); return s; }),
tension: () => mk(3.2, (t) => { let s = 0; for (let k = 0; k < 4; k++) for (const o of [0, 0.19]) { const u = t - k * 0.8 - o; if (u > 0) s += Math.sin(TAU * (48 * u + 0.7 * (1 - Math.exp(-u * 30)))) * (o ? 0.5 : 0.8) * Math.exp(-u * 17); } return s + Math.sin(TAU * 146.8 * t) * 0.05 * (t / 3.2) + Math.sin(TAU * 155.6 * t) * 0.04 * (t / 3.2); }).map((s, i, a) => s * Math.min(1, (a.length - i) / 4000)),
rankup: () => mk(2.6, (t) => { let s = 0; [[293.7, 0], [440, 0.13], [587.3, 0.26], [740, 0.52], [880, 0.52], [1174.7, 0.52], [146.8, 0.52]].forEach(([f, d]) => { const u = t - d; if (u > 0) { const e = Math.min(1, u / 0.012) * Math.exp(-u * (d > 0.4 ? 1.7 : 4)); for (let h = 1; h < 6; h++) s += Math.sin(TAU * f * h * u) * 0.12 / (h * h * 0.8 + 0.2) * e; } }); return s * Math.min(1, (2.6 - t) / 0.2); })
};
const ting = (f, sec) => mk(sec, (t) => (Math.sin(TAU * f * t) * 0.62 + Math.sin(TAU * f * 1.498 * t) * 0.16) * Math.min(1, t / 0.004) * Math.exp(-t * 14), O);
// A soft hush under a running bowl: no flutter, no ticks and no hiss, because
// a phone speaker drops the low end and plays only what is left on top. The
// tail is folded into the head so the loop has no seam.
const loop = () => {
  const sec = 6, fold = 1, warm = SR; let a = 0, b = 0, c = 0, slow = 0;
  const pole = (hz) => 1 - Math.exp(-TAU * hz / SR);
  const top = pole(620), low = pole(150), drift = pole(0.5);
  const step = () => { const n = nz(); a += top * (n - a); b += top * (a - b); c += low * (b - c); slow += drift * (nz() - slow); return (b - c * 0.55) * (1 + Math.max(-0.12, Math.min(0.12, slow * 14))); };
  for (let i = 0; i < warm; i++) step();
  const raw = mk(sec + fold, step);
  const n = SR * sec, f = SR * fold, out = raw.slice(0, n);
  for (let i = 0; i < f; i++) { const k = i / f; out[i] = raw[i] * Math.sqrt(k) + raw[n + i] * Math.sqrt(1 - k); }
  return out;
};
const PEAK = { release: 0.7, soft: 0.6, hard: 0.9, jack: 0.75, bank: 0.75, good: 0.6, tension: 0.8, rankup: 0.8, roll: 0.5 };
const dir = new URL('../../assets/audio/sfx/premium/', import.meta.url);
mkdirSync(dir, { recursive: true });
for (const [name, peak] of Object.entries(PEAK)) {
  const s = name === 'roll' ? loop() : NEW[name]();
  let top = 0; for (const v of s) top = Math.max(top, Math.abs(v));
  const out = Buffer.alloc(44 + s.length * 2);
  out.write('RIFF', 0); out.writeUInt32LE(36 + s.length * 2, 4); out.write('WAVEfmt ', 8);
  out.writeUInt32LE(16, 16); out.writeUInt16LE(1, 20); out.writeUInt16LE(1, 22); out.writeUInt32LE(SR, 24);
  out.writeUInt32LE(SR * 2, 28); out.writeUInt16LE(2, 32); out.writeUInt16LE(16, 34);
  out.write('data', 36); out.writeUInt32LE(s.length * 2, 40);
  const fade = name === 'roll' ? 0 : 400;
  for (let i = 0; i < s.length; i++) out.writeInt16LE(Math.round(s[i] / top * peak * Math.min(1, fade ? (s.length - i) / fade : 1) * 32767), 44 + i * 2);
  writeFileSync(new URL(name + '.wav', dir), out);
}
