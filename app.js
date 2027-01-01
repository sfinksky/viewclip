const $ = id => document.getElementById(id);
const el = (tag, props = {}, ...kids) => { const e = Object.assign(document.createElement(tag), props); e.append(...kids); return e; };
const PARTS = ["reaction", "hook", "story", "end"];
const PAGES = ["suchen", "idee", "skript"];
const WPS = 2.5; // gesprochene Wörter pro Sekunde

/* ---------- Speicher ---------- */
const load = (k, d) => { try { return JSON.parse(localStorage.getItem(k)) ?? d; } catch (e) { return d; } };
const store = (k, v) => { try { localStorage.setItem(k, JSON.stringify(v)); return true; } catch (e) { return false; } };
const blank = () => ({ title: "", link: "", notes: "", pic: "", conf: "auto", react: "auto", lang, reaction: "", hook: "", story: "", end: "", scenes: {}, pack: null });
let ideas = load("vcIdeas", []);
ideas = Array.isArray(ideas) && ideas.length ? ideas.map(x => ({ ...blank(), ...x })) : [blank()];
let at = Math.min(Math.max(0, +load("vcAt", 0) || 0), ideas.length - 1);
let found = load("vcFound", []);
if (!Array.isArray(found)) found = [];
const cur = () => ideas[at];
function save() { const ok = store("vcIdeas", ideas); store("vcAt", at); if (!ok) toast(t("full")); return ok; }
const isEmpty = v => !v.title && !v.link && !v.notes && !v.pic && !hasScript(v);
const hasScript = v => PARTS.some(p => v[p].trim());
function addIdea(v) { if (isEmpty(cur())) ideas[at] = v; else { ideas.push(v); at = ideas.length - 1; } save(); }

let toastT;
function toast(s) { $("toast").textContent = s; $("toast").classList.add("on"); clearTimeout(toastT); toastT = setTimeout(() => $("toast").classList.remove("on"), 3200); }
async function copy(text, quiet) { try { await navigator.clipboard.writeText(text); if (!quiet) toast(t("copied")); } catch (e) { if (!quiet) toast(t("copyBad")); } }

/* ---------- Seiten ---------- */
function route() {
  const h = location.hash.slice(1), page = PAGES.includes(h) ? h : "start";
  stopSpeech();
  document.querySelectorAll(".page").forEach(p => p.hidden = p.id !== "p-" + page);
  document.querySelectorAll("#menu a").forEach(a => a.hash === "#" + page ? a.setAttribute("aria-current", "page") : a.removeAttribute("aria-current"));
  draw();
  const target = page === "start" && h && h !== "start" && $(h);
  if (target) target.scrollIntoView(); else scrollTo({ top: 0, behavior: "instant" });
}
const go = h => { if (location.hash === "#" + h) route(); else location.hash = h; };
addEventListener("hashchange", route);

/* ---------- Sprache ---------- */
function translate() {
  document.documentElement.lang = lang;
  document.querySelectorAll("[data-t]").forEach(e => e.textContent = t(e.dataset.t));
  $("wish").placeholder = t("wishEx");
  for (const k of ["music", "fx"]) { $(k).setAttribute("aria-label", t(k)); $(k).title = t(k); $(k).setAttribute("aria-pressed", Sound.on[k]); }
}
$("lang").onchange = e => { lang = e.target.value; try { localStorage.setItem("vcLang", lang); } catch (x) {} stopSpeech(); translate(); draw(); film(); };
for (const k of ["music", "fx"]) $(k).onclick = () => { Sound.toggle(k); translate(); if (k === "fx") Sound.tap(); };

/* ---------- Beispiel im Handy ---------- */
const DEMO = STORIES[0].lines.filter((l, n) => [1, 3, 7, 8, 9, 10, 11].includes(n));
let demoN = 0;
function film() {
  const l = DEMO[demoN], from = DEMO.slice(0, demoN).length * 3;
  $("cap").children[0].textContent = from + "–" + (from + 3) + " s";
  $("cap").children[1].textContent = pick5(l[2]);
  $("shot-note").lastElementChild.textContent = pick5(l[3]);
  $("track").firstElementChild.style.width = (demoN + 1) / DEMO.length * 100 + "%";
}
if (!matchMedia("(prefers-reduced-motion:reduce)").matches) setInterval(() => { if (!document.hidden && !$("p-start").hidden) { demoN = (demoN + 1) % DEMO.length; film(); } }, 3000);

/* ---------- Auswahl: Konflikt und Reaktion ---------- */
function options(box, v, animal, changed) {
  box.replaceChildren(...[["conf", "conflict"], ["react", "reaction"]].map(([key, name]) => {
    const row = el("div");
    for (const [val, label] of [["on", "with"], ["off", "without"], ["auto", "auto"]]) {
      const b = el("button", { className: "chip", textContent: t(label), disabled: key === "react" && animal && val === "on" });
      b.setAttribute("aria-pressed", v[key] === val);
      b.onclick = () => { v[key] = val; options(box, v, animal, changed); changed?.(key); };
      row.append(b);
    }
    row.setAttribute("role", "group"); row.setAttribute("aria-label", t(name));
    const o = el("div", { className: "opt" }, el("b", { textContent: t(name) }), row);
    if (key === "react" && animal) o.append(el("small", { textContent: t("animal") }));
    return o;
  }));
}

/* ---------- Suchen ---------- */
const ytLink = q => "https://www.youtube.com/results?search_query=" + encodeURIComponent(q);
const safeUrl = u => { try { const x = new URL(u); return /^https?:$/.test(x.protocol) ? x.href : ""; } catch (e) { return ""; } };
let chosen, choice = { conf: "auto", react: "auto" };
function drawCards() {
  const all = [...found.map(f => ({ ...f, cat: t("found") })), ...STORIES.map(s => ({ story: s, title: pick5(s.title), text: pick5(s.text), cat: pick5(s.cat), q: s.yt }))];
  $("cards").replaceChildren(...all.map(c => { const b = el("button", { className: "card" }, el("small", { textContent: c.cat }), el("b", { textContent: c.title }), el("span", { textContent: c.text })); b.onclick = () => openPick(c); return b; }));
}
function openPick(c) {
  chosen = c; const animal = c.story?.who === "a";
  if (animal && choice.react === "on") choice.react = "auto";
  $("pick-t").textContent = c.title; $("pick-p").textContent = c.text;
  $("yt").href = safeUrl(c.link) || ytLink(c.q || c.title);
  $("take").textContent = t(c.story ? "take" : "write");
  options($("pick-o"), choice, animal);
  $("pick").showModal();
}
// Setzt aus einer fertigen Geschichte das passende Skript zusammen
function build(s, v) {
  const conf = v.conf !== "off", react = s.who !== "a" && v.react !== "off";
  const lines = s.lines.filter(l => (l[1] === "" || !!l[1] === conf) && (l[0] !== "r" || react));
  const end = pick5(react ? ENDS[s.who] : ENDS.none), part = k => lines.filter(l => l[0] === k).map(l => pick5(l[2])).join(" ");
  Object.assign(v, { lang, reaction: part("r"), hook: part("h"), story: part("s"), end, scenes: Object.fromEntries([...lines.map(l => [pick5(l[2]), pick5(l[3])]), [end, pick5(ENDS.scene)]]), old: null,
    pack: { titles: [pick5(s.title)], desc: pick5(s.text), tags: s.tags } });
}
$("take").onclick = () => {
  const c = chosen, v = { ...blank(), ...choice, title: c.title, notes: c.text, link: safeUrl(c.link), from: c.story?.id || "" };
  if (c.story) build(c.story, v);
  addIdea(v); $("pick").close(); go("skript");
  if (!c.story) askWrite();
};
$("find").onclick = () => askAI("aiFind", `Suche im Web 5 erstaunliche, wahre Geschichten, die sich für kurze Videos (Shorts, Reels, TikTok) eignen. Mische die Themen: Sport, Rettung, Tiere, Rekorde, Zufälle. Jede hat eine klare Hauptperson oder ein Tier und eine starke Auflösung. Keine Gewalt, kein Klatsch. Nur belegte Fakten, keine erfundenen Links. Nicht nochmal: ${[...STORIES.map(s => s.title[0]), ...found.map(f => f.title)].slice(-25).join("; ")}.
text: 3 bis 4 Sätze, wer, wo, was passiert, wie es ausgeht. link: direkter Video-Link, den du wirklich gesehen hast, sonst leer. q: 3 bis 6 englische Suchwörter für YouTube.
${answerAs('{"stories":[{"title":"","text":"","link":"","q":""}]}')}`, r => {
  const list = (Array.isArray(r) ? r : r.stories || []).filter(x => x && x.title && x.text).map(x => ({ title: String(x.title), text: String(x.text), link: safeUrl(x.link), q: String(x.q || "") }));
  if (!list.length) return false;
  found = [...list, ...found].slice(0, 20); store("vcFound", found); drawCards(); scrollTo({ top: 0 });
});

/* ---------- Idee ---------- */
function drawIdea() {
  const v = cur();
  $("ideas").replaceChildren(...ideas.map((x, n) => { const b = el("button", { className: "chip", textContent: x.title || t("noName") }); b.setAttribute("aria-pressed", n === at); b.onclick = () => { at = n; save(); draw(); }; return b; }));
  const add = el("button", { className: "chip new", textContent: "+ " + t("newIdea") }); add.onclick = () => { addIdea(blank()); draw(); $("title").focus(); }; $("ideas").append(add);
  for (const k of ["title", "link", "notes"]) $(k).value = v[k];
  drawLink(); $("pic").hidden = $("picdel").hidden = !v.pic; if (v.pic) $("pic").src = v.pic; else $("pic").removeAttribute("src");
  $("pic").alt = v.title; disarm();
}
function drawLink() { const u = safeUrl(cur().link); $("watch").hidden = !u; if (u) $("watch").href = u; }
for (const k of ["title", "link", "notes"]) $(k).oninput = e => { cur()[k] = e.target.value; save(); if (k === "link") drawLink(); if (k === "title") $("ideas").children[at].textContent = e.target.value || t("noName"); };
// Bild verkleinern, damit es in den Browser-Speicher passt
$("file").onchange = async e => {
  const f = e.target.files[0], v = cur(); e.target.value = ""; if (!f) return;
  const url = URL.createObjectURL(f), img = new Image(), before = v.pic;
  try {
    img.src = url; await img.decode();
    const k = Math.min(1, 720 / Math.max(img.naturalWidth, img.naturalHeight)), c = el("canvas", { width: Math.round(img.naturalWidth * k), height: Math.round(img.naturalHeight * k) });
    const x = c.getContext("2d"); x.fillStyle = "#fff"; x.fillRect(0, 0, c.width, c.height); x.drawImage(img, 0, 0, c.width, c.height);
    v.pic = c.toDataURL("image/jpeg", .8); if (!save()) v.pic = before; draw();
  } catch (x) { toast(t("picBad")); }
  URL.revokeObjectURL(url);
};
$("picdel").onclick = () => { cur().pic = ""; save(); draw(); };
$("towrite").onclick = () => go("skript");
function disarm() { for (const k of ["del", "delall"]) { delete $(k).dataset.sure; $(k).textContent = t(k === "del" ? "del" : "delAll"); } }
function twice(b, act) { b.onclick = () => { if (b.dataset.sure) { act(); save(); draw(); } else { disarm(); b.dataset.sure = 1; b.textContent = t("sure"); } }; }
twice($("del"), () => { ideas.splice(at, 1); if (!ideas.length) ideas = [blank()]; at = Math.max(0, at - 1); });
twice($("delall"), () => { ideas = [blank()]; at = 0; });

/* ---------- Skript ---------- */
const words = s => s.split(/\s+/).filter(Boolean).length;
const fullText = v => PARTS.map(p => v[p].trim()).filter(Boolean);
// Trennt in Sätze. "24. Dezember" und "3.5" bleiben zusammen
const sentences = s => s.replace(/\s+/g, " ").split(/(?<=[^\d\s][.!?…]+["“”»]?) /).map(x => x.trim()).filter(Boolean);
function timeline(v) { let w = 0; return PARTS.flatMap(p => sentences(v[p])).map(text => { const from = Math.round(w / WPS); w += words(text); return { text, span: from + "–" + Math.max(from + 1, Math.round(w / WPS)) + " s", scene: v.scenes[text] || "" }; }); }
function drawScript() {
  const v = cur(), s = STORIES.find(x => x.id === v.from);
  $("sname").textContent = v.title || t("noName");
  options($("opts"), v, s?.who === "a", () => { if (s && !v.edited) build(s, v); save(); drawScript(); });
  PARTS.forEach(p => $(p).value = v[p]);
  $("undo").hidden = !v.old; drawPlan(); drawPack();
}
function drawPlan() {
  const v = cur(), n = words(fullText(v).join(" ")), sec = Math.round(n / WPS), rows = timeline(v);
  $("len").textContent = t("len").replace("#", n).replace("~", sec) + (sec > 45 ? ", " + t("long") : "");
  $("meter").firstElementChild.style.width = Math.min(100, sec / 40 * 100) + "%";
  $("scenes").replaceChildren(...rows.map(r => {
    const a = el("textarea", { rows: 1, value: r.scene, placeholder: t("sceneNo") }); a.setAttribute("aria-label", t("sceneWord") + ": " + r.text);
    a.oninput = () => { v.scenes[r.text] = a.value; save(); };
    return el("li", {}, el("time", { textContent: r.span }), el("b", { textContent: r.text }), a);
  }));
  if (!rows.length) $("scenes").append(el("p", { textContent: t("planNo") }));
  $("copyplan").hidden = !rows.length;
}
function drawPack() {
  const k = cur().pack, rows = k ? [...k.titles.map(x => ["fTitle", x]), ["desc", k.desc], [null, k.tags]].filter(r => r[1]) : [];
  $("packlist").replaceChildren(...rows.map(([name, text]) => { const b = el("button", { className: "btn light", textContent: t("copyOne") }); b.onclick = () => copy(text); return el("div", { className: "pk" }, el("div", {}, el("small", { textContent: name ? t(name) : "Hashtags" }), text), b); }));
  if (!rows.length) $("packlist").append(el("p", { textContent: t("packNo") }));
}
PARTS.forEach(p => $(p).oninput = e => { const v = cur(); v[p] = e.target.value; v.edited = true; save(); drawPlan(); });
$("copy").onclick = () => hasScript(cur()) ? copy(fullText(cur()).join("\n\n")) : toast(t("needScript"));
$("copyplan").onclick = () => copy(timeline(cur()).map(r => r.span + ": " + r.text + "\n→ " + (r.scene || "–")).join("\n\n"));

let talking = 0;
function stopSpeech() { talking++; window.speechSynthesis?.cancel(); $("speak").textContent = t("speak"); $("speak").dataset.on = ""; Sound.duck(false); }
$("speak").onclick = () => {
  if ($("speak").dataset.on) return stopSpeech();
  if (!window.speechSynthesis) return toast(t("noVoice"));
  const v = cur(); if (!hasScript(v)) return toast(t("needScript"));
  stopSpeech(); const run = talking, list = timeline(v);
  $("speak").textContent = t("stop"); $("speak").dataset.on = 1; Sound.duck(true);
  list.forEach((r, n) => { const u = new SpeechSynthesisUtterance(r.text); u.lang = { de: "de-DE", en: "en-GB", fr: "fr-FR", it: "it-IT", es: "es-ES" }[v.lang] || "de-DE"; u.onerror = () => { if (run === talking) stopSpeech(); }; if (n === list.length - 1) u.onend = () => { if (run === talking) stopSpeech(); }; speechSynthesis.speak(u); });
};

/* ---------- KI: Auftrag geht an Claude, die Antwort wird hier eingefügt ---------- */
const NAMES = { de: "Deutsch", en: "Englisch", fr: "Französisch", it: "Italienisch", es: "Spanisch" };
const answerAs = json => `Schreibe alle Texte auf ${NAMES[lang]}. Antworte nur mit gültigem JSON in einem Codeblock, ohne Text davor oder danach. Anführungszeichen in Texten weglassen. Format: ${json}`;
const RULES = `REGELN
- Zusammen 80 bis 100 Wörter, etwa 40 Sekunden. Jeder Satz 4 bis 12 Wörter und genau eine Sache, die man in einem Clip zeigen kann.
- reaction: ein ruhiger Satz, was die Person gerade gemacht hat (Muster: Dieser Mann hat gerade ... geschafft). Bei Tieren leer.
- hook: ein Satz, der neugierig macht und das Ende nicht verrät.
- story: 8 bis 11 kurze Sätze, Gegenwart. Jeder bringt etwas Neues, der Ausgang bleibt bis kurz vor Schluss offen.
- end: ein kurzer Satz, der zum Anfang zurückführt. Mit Reaktion im Stil: Und das war seine Reaktion.
- Ton ruhig und professionell wie in einer guten Doku. Keine Ausrufezeichen, keine Floskeln, keine Moral.
- Nur belegte Fakten. Fehlt ein Detail, lass es weg.
- scenes: zu jedem Satz aus reaction, hook, story und end der Reihe nach genau eine Szene, höchstens 12 Wörter, was man im Bild sieht.
- titles: 3 Titel unter 60 Zeichen. desc: 2 kurze Sätze. tags: 5 Hashtags, der erste #Shorts.`;
const FORMAT = '{"reaction":"","hook":"","story":"","end":"","scenes":["",""],"titles":["","",""],"desc":"","tags":""}';
const wants = v => `Konflikt: ${{ on: "mit klarem Konflikt, aber keinen erfinden", off: "ohne Konflikt, ruhig und erstaunlich", auto: "entscheide selbst, was besser passt" }[v.conf]}. Reaktion: ${{ on: "mit Reaktion", off: "ohne Reaktion, reaction bleibt leer", auto: "entscheide selbst, bei Tieren ohne" }[v.react]}.`;
function takeScript(v) {
  return r => {
    if (!r || !r.hook || !r.story) return false;
    const s = x => (Array.isArray(x) ? x.join(" ") : String(x ?? "")).trim();
    if (hasScript(v)) v.old = Object.fromEntries([...PARTS, "scenes", "pack", "lang"].map(k => [k, v[k]]));
    PARTS.forEach(p => v[p] = s(r[p])); v.lang = lang; v.edited = true; v.scenes = {};
    const clips = Array.isArray(r.scenes) ? r.scenes : [], rows = timeline(v);
    // Nur zuordnen, wenn es gleich viele sind, sonst stünde die falsche Szene beim Satz
    if (clips.length === rows.length) rows.forEach((x, n) => v.scenes[x.text] = s(clips[n]));
    v.pack = { titles: [r.titles].flat().map(s).filter(Boolean).slice(0, 3), desc: s(r.desc), tags: s(r.tags) };
    save(); draw(); toast(t("done"));
  };
}
function askWrite() {
  const v = cur(); if (!v.title.trim() && !v.link.trim() && !v.notes.trim()) { toast(t("needIdea")); return go("idee"); }
  askAI("aiWrite", `Schreib ein Skript für ein kurzes Hochformat-Video über diese wahre Geschichte. Suche im Web nach weiteren Fakten dazu.
Titel: ${v.title}
Link: ${v.link}
Notizen: ${v.notes.slice(0, 1500)}
${wants(v)}
${RULES}
${answerAs(FORMAT)}`, takeScript(v));
}
$("write").onclick = askWrite;
$("improve").onclick = () => {
  const v = cur(), w = $("wish").value.trim();
  if (!hasScript(v)) return toast(t("needScript")); if (!w) { toast(t("needWish")); return $("wish").focus(); }
  const take = takeScript(v);
  askAI("better", `Verbessere dieses Skript für ein kurzes Video. Wunsch: ${w}
Ändere nur, was der Wunsch verlangt. Erfinde keine Fakten. Der Wunsch geht vor, sonst gelten die Regeln.
Skript: ${JSON.stringify(Object.fromEntries(PARTS.map(p => [p, v[p]])))}
${wants(v)}
${RULES}
${answerAs(FORMAT)}`, r => { const ok = take(r); if (ok !== false) $("wish").value = ""; return ok; });
};
$("undo").onclick = () => { const v = cur(); if (!v.old) return; Object.assign(v, v.old); v.old = null; save(); draw(); };

let onAnswer, prompt = "";
function askAI(title, text, done) {
  prompt = text; onAnswer = done; $("ai-t").textContent = t(title); $("ai-in").value = $("ai-msg").textContent = "";
  $("ai-go").href = "https://claude.ai/new?q=" + encodeURIComponent(text); $("ai").showModal();
}
$("ai-go").onclick = () => { copy(prompt, true); };
function parse(s) {
  const a = s.search(/[{[]/), b = Math.max(s.lastIndexOf("}"), s.lastIndexOf("]")); if (a < 0 || b < a) return null;
  try { return JSON.parse(s.slice(a, b + 1)); } catch (e) { return null; }
}
$("ai-ok").onclick = () => { const r = parse($("ai-in").value); if (!r || onAnswer(r) === false) { $("ai-msg").textContent = t("aiBad"); return; } $("ai").close(); Sound.tap([60, 64, 67, 72]); };
document.querySelectorAll("[data-close]").forEach(b => b.onclick = () => b.closest("dialog").close());

function draw() { drawCards(); drawIdea(); drawScript(); }
$("lang").value = lang; translate(); film(); route();
