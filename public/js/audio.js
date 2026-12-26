// Musik dan efek suara, dibuat langsung dengan WebAudio.
let ac, master, music, on = true, timer, step = 0, next = 0, heat = 0, noise;
const hz = m => 440 * 2 ** ((m - 69) / 12);
export function setSound(v) { on = v; if (master) master.gain.setTargetAtTime(v ? .8 : 0, ac.currentTime, .03); }
export const setHeat = v => { heat = v; };
export function wake() {
  if (ac) { if (ac.state === 'suspended') ac.resume(); return; }
  try { ac = new (window.AudioContext || window.webkitAudioContext)(); } catch { return; }
  master = ac.createGain(); master.gain.value = on ? .8 : 0; const cp = ac.createDynamicsCompressor(); master.connect(cp).connect(ac.destination); music = ac.createGain(); music.gain.value = .34; music.connect(master);
  noise = ac.createBuffer(1, ac.sampleRate, ac.sampleRate); const d = noise.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
}
function tone(f, t, len, vol, type = 'square', to, out = master) { if (!ac) return; const o = ac.createOscillator(), g = ac.createGain(); o.type = type; o.frequency.setValueAtTime(f, t); if (to) o.frequency.exponentialRampToValueAtTime(to, t + len); g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(vol, t + .006); g.gain.exponentialRampToValueAtTime(.0008, t + len); o.connect(g).connect(out); o.start(t); o.stop(t + len + .03); }
function hiss(t, len, vol, f, type = 'highpass', out = master, q = 1) { if (!ac) return; const s = ac.createBufferSource(), b = ac.createBiquadFilter(), g = ac.createGain(); s.buffer = noise; b.type = type; b.frequency.value = f; b.Q.value = q; g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(.0008, t + len); s.connect(b).connect(g).connect(out); s.start(t, Math.random() * .5); s.stop(t + len + .02); }
// Bas berjalan 4 bar, Dm - Bb - Gm - A
const BASS = [38, 0, 41, 45, 0, 48, 45, 41, 34, 0, 38, 41, 0, 45, 41, 38, 31, 0, 34, 38, 0, 41, 38, 34, 33, 0, 37, 40, 0, 43, 40, 37], CH = [[62, 65, 69, 72], [58, 62, 65, 69], [55, 58, 62, 65], [57, 61, 64, 67]], LEAD = [74, 0, 0, 77, 0, 76, 0, 72, 0, 0, 74, 0, 69, 0, 0, 0, 70, 0, 0, 74, 0, 72, 0, 70, 69, 0, 73, 0, 76, 0, 79, 0];
function tick() {
  const bpm = heat ? 138 : 112, e = 30 / bpm;
  while (next < ac.currentTime + .14) {
    const i = step % 32, sw = i % 2 ? e * .22 : 0, t = next + sw, b = BASS[i], c = CH[i >> 3];
    if (b) { tone(hz(b), t, e * 1.25, .5, 'triangle', 0, music); tone(hz(b), t, e * .5, .12, 'sawtooth', 0, music); }
    if (i % 8 === 0 || i % 8 === 5) tone(120, t, .16, .7, 'sine', 42, music); if (i % 4 === 2) hiss(t, .14, .34, 1500, 'bandpass', music, .7); hiss(t, i % 2 ? .03 : .06, heat ? .2 : .13, 8000, 'highpass', music);
    if (i % 8 === 3 || i % 8 === 6) for (const n of c) tone(hz(n), t, .2, .075, 'square', 0, music);
    if ((step >> 5) % 2 || heat) { const n = LEAD[i]; if (n) tone(hz(n + (heat ? 12 : 0)), t, e * 1.6, .1, 'sawtooth', 0, music); }
    next += e; step++;
  }
}
export function startMusic() { wake(); if (!ac || timer) return; next = ac.currentTime + .05; step = 0; timer = setInterval(tick, 40); }
export function stopMusic() { clearInterval(timer); timer = 0; }
export function sfx(k, vol = 1) {
  if (!ac || !on) return; const t = ac.currentTime, v = vol;
  if (k === 'click') { tone(620, t, .05, .2 * v); hiss(t, .03, .2 * v, 4000); }
  if (k === 'buy') [0, 4, 7, 12].forEach((n, i) => tone(hz(72 + n), t + i * .055, .16, .2 * v));
  if (k === 'swing') hiss(t, .13, .3 * v, 1800, 'bandpass');
  if (k === 'hit') { hiss(t, .16, .9 * v, 900, 'bandpass'); tone(240, t, .16, .5 * v, 'square', 60); }
  if (k === 'dash') hiss(t, .22, .4 * v, 2600, 'bandpass', master, 2);
  if (k === 'lift') { hiss(t, .3, .5 * v, 3200); tone(hz(64), t, .1, .25 * v); tone(hz(71), t + .09, .2, .25 * v); }
  if (k === 'card') { hiss(t, .35, .6 * v, 2400); [50, 57, 62, 65, 69].forEach((n, i) => tone(hz(n), t + .05 + i * .02, .7, .17 * v, 'sawtooth')); tone(90, t + .04, .4, .8 * v, 'sine', 35); }
  if (k === 'steal') [62, 65, 69, 74, 77, 81].forEach((n, i) => { tone(hz(n), t + i * .06, .35, .16 * v, 'sawtooth'); tone(hz(n + 12), t + i * .06, .2, .08 * v); });
  if (k === 'alarm') for (let i = 0; i < 4; i++) tone(i % 2 ? 660 : 880, t + i * .12, .11, .26 * v);
  if (k === 'no') { tone(170, t, .1, .25 * v); tone(130, t + .1, .16, .25 * v); }
  if (k === 'ink') { tone(300, t, .3, .5 * v, 'sine', 50); hiss(t, .25, .5 * v, 500, 'lowpass'); }
  if (k === 'magic') [74, 81, 86, 93].forEach((n, i) => tone(hz(n), t + i * .045, .22, .16 * v, 'triangle'));
  if (k === 'roar') { tone(170, t, .5, .5 * v, 'sawtooth', 55); hiss(t, .45, .6 * v, 700, 'lowpass'); }
  if (k === 'tick') tone(1200, t, .04, .14 * v);
  if (k === 'end') [50, 57, 62, 66, 69, 74].forEach(n => tone(hz(n), t, 1.6, .13 * v, 'sawtooth'));
}
