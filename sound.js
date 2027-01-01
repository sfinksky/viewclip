// Musik und Töne entstehen im Browser, es wird nichts geladen. Musik ist am Anfang aus.
const Sound = (() => {
  const read = (k, d) => { try { return (localStorage.getItem(k) ?? d) === "1"; } catch (e) { return d === "1"; } };
  const keep = (k, v) => { try { localStorage.setItem(k, v ? "1" : "0"); } catch (e) {} };
  const on = { music: read("vcMusic", "0"), fx: read("vcFx", "1") };
  const hz = m => 440 * 2 ** ((m - 69) / 12), BEAT = 60 / 74;
  const CHORDS = [[53,57,60,64,67],[52,55,59,62,67],[50,53,57,60,64],[48,52,55,59,62]], TOP = [72,74,76,79,81,84];
  let ac, bed, next = 0, bar = 0;
  function start() {
    const A = window.AudioContext || window.webkitAudioContext;
    if (!ac && A) {
      ac = new A(); bed = ac.createGain(); bed.gain.value = 0;
      const soft = ac.createBiquadFilter(); soft.type = "lowpass"; soft.frequency.value = 2200;
      bed.connect(soft).connect(ac.destination); setInterval(play, 400);
    }
    if (ac && ac.state !== "running") ac.resume().catch(() => {});
    return ac;
  }
  function note(m, at, len, vol, out) {
    const o = ac.createOscillator(), g = ac.createGain(); o.frequency.value = hz(m);
    g.gain.setValueAtTime(0, at); g.gain.linearRampToValueAtTime(vol, at + .008); g.gain.exponentialRampToValueAtTime(.0001, at + len);
    o.connect(g).connect(out); o.start(at); o.stop(at + len + .05);
  }
  function play() {
    if (!on.music || ac.state !== "running" || next > ac.currentTime + 1.5) return;
    if (next < ac.currentTime) next = ac.currentTime + .1;
    const c = CHORDS[bar++ % 4];
    c.forEach((m, k) => note(m, next + k * .025, BEAT * 3.6, .09, bed));
    note(c[0] - 12, next, BEAT * 2.2, .2, bed); note(c[0] - 12, next + BEAT * 2.6, BEAT * 1.2, .14, bed);
    for (const k of [1, 1.62, 2, 3, 3.62]) if (Math.random() < .4) note(TOP[Math.floor(Math.random() * 6)], next + k * BEAT, 1.4, .05, bed);
    next += BEAT * 4;
  }
  const level = v => bed && bed.gain.setTargetAtTime(on.music ? v : 0, ac.currentTime, .3);
  return {
    on,
    toggle(k) { on[k] = !on[k]; keep(k === "fx" ? "vcFx" : "vcMusic", on[k]); if (on[k]) start(); level(.5); },
    tap(notes = [67]) { if ((on.fx || on.music) && start()) { level(.5); if (on.fx) notes.forEach((m, k) => { note(m, ac.currentTime + .005 + k * .08, .14, .22, ac.destination); note(m + 19, ac.currentTime + .005 + k * .08, .04, .06, ac.destination); }); } },
    duck(quiet) { level(quiet ? .1 : .5); }
  };
})();
document.addEventListener("click", e => {
  const b = e.target.closest("button,a,summary");
  if (b && b.id !== "fx" && b.id !== "music") Sound.tap(b.matches(".btn") ? [60, 67] : [67]);
}, true);
