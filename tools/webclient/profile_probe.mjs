// Sonda de ENGASGADAS do webclient: o que o F12 > Performance gravaria, sem abrir o F12.
// Abre o Chrome headless por CDP, loga, instrumenta a pagina (longtask + tempo de cada
// rAF + contadores: bytes parseados, folhas carregadas, eventos "changed"), liga o CPU
// profiler do V8 (Profiler.start), anda pelo mapa por autowalk ~25 s e no fim imprime:
//   1) os frames longos vistos pela pagina (com o que aconteceu neles)
//   2) do CPU profile, as janelas de 16,7 ms mais ocupadas e QUAIS funcoes (self time)
//      dominam cada uma, com a pilha do sample mais pesado
//   3) top self-time geral + tempo de GC
//   PROBE_ACCOUNT=@test3 PROBE_CHAR="Knight 3" node tools/webclient/profile_probe.mjs [segundos=25]
//   PROBE_GPU=1 -> sem SwiftShader (usa a GPU real; headless=new aceita)
import { spawn } from "node:child_process";
import { mkdtempSync, existsSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const seconds = Number(process.argv[2] || 25);
const url = process.env.PROBE_URL || "http://localhost:5173/";
const ACCOUNT = process.env.PROBE_ACCOUNT || "@test3";
const CHAR = process.env.PROBE_CHAR || "Knight 3";
const outDir = process.env.PROBE_OUT || join(process.env.TEMP || tmpdir(), "elysera-webclient-probe");
const port = 9334;
const chrome = ["C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe", "C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe"].find((p) => existsSync(p));
if (!chrome) { console.error("sem chrome"); process.exit(2); }
const args = ["--headless=new", `--remote-debugging-port=${port}`, `--user-data-dir=${mkdtempSync(join(tmpdir(), "elyprof-"))}`,
  `--window-size=${process.env.PROBE_SIZE || "1280,800"}`, "--no-first-run", "--no-default-browser-check", "--disable-extensions",
  ...(process.env.PROBE_GPU ? ["--ignore-gpu-blocklist"] : ["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"]), "about:blank"];
const proc = spawn(chrome, args, { stdio: "ignore" });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let nextId = 1; const pending = new Map();
function send(ws, method, params = {}) { const id = nextId++; ws.send(JSON.stringify({ id, method, params })); return new Promise((res, rej) => pending.set(id, { res, rej })); }
async function evalJs(ws, expr) { const r = await send(ws, "Runtime.evaluate", { expression: expr, awaitPromise: true, returnByValue: true }); if (r.exceptionDetails) throw new Error(r.exceptionDetails.text + " " + (r.exceptionDetails.exception?.description || "")); return r.result.value; }

// ---- codigo que roda DENTRO da pagina (string, sem template literal para nao brigar com o CDP)
const INSTRUMENT = String.raw`(function(){
  var g=window.__game,R=window.__renderer;
  var S=window.__prof={frames:[],longtasks:[],bytes:0,packets:0,changed:0,map:0,stats:0,moves:0,opcodes:{},sheets:function(){return R&&R.sheets?R.sheets.loaded:-1}};
  var op=g.parser.parse.bind(g.parser);g.parser.parse=function(b){S.bytes+=b.length;S.packets++;var o=b[0];S.opcodes[o]=(S.opcodes[o]||0)+1;return op(b)};
  g.events.on("changed",function(){S.changed++});g.events.on("map",function(){S.map++});g.events.on("stats",function(){S.stats++});
  var opm=g.parser.events.onLocalPlayerMoved;g.parser.events.onLocalPlayerMoved=function(){S.moves++;if(opm)return opm.apply(this,arguments)};
  try{new PerformanceObserver(function(l){for(var e of l.getEntries())S.longtasks.push({t:Math.round(e.startTime),dur:Math.round(e.duration)})}).observe({entryTypes:["longtask"]})}catch(e){}
  var last=performance.now();S.t0=last;var snap={bytes:0,packets:0,changed:0,map:0,stats:0,moves:0,sheets:S.sheets(),opc:{}};
  function tick(){var now=performance.now();var dt=now-last;
    if(dt>34){var d={t:Math.round(now-S.t0),dur:Math.round(dt),bytes:S.bytes-snap.bytes,packets:S.packets-snap.packets,changed:S.changed-snap.changed,map:S.map-snap.map,stats:S.stats-snap.stats,moves:S.moves-snap.moves,sheets:S.sheets()-snap.sheets};
      var opc={};for(var k in S.opcodes){var v=S.opcodes[k]-(snap.opc[k]||0);if(v)opc["0x"+Number(k).toString(16)]=v}d.opcodes=opc;S.frames.push(d)}
    snap={bytes:S.bytes,packets:S.packets,changed:S.changed,map:S.map,stats:S.stats,moves:S.moves,sheets:S.sheets(),opc:Object.assign({},S.opcodes)};last=now;requestAnimationFrame(tick)}
  requestAnimationFrame(tick);
  function free(t){if(!t||!t.ground)return false;for(var x of t.things){if(x.isItem){if(x.type.isNotWalkable)return false}else if(!x.passable)return false}return true}
  S.walker=setInterval(function(){var p=g.player.position;var c=[];
    for(var dy=-8;dy<=8;dy++)for(var dx=-8;dx<=8;dx++){var d=Math.max(Math.abs(dx),Math.abs(dy));if(d<5)continue;var q={x:p.x+dx,y:p.y+dy,z:p.z};if(free(g.map.getTile(q)))c.push(q)}
    for(var i=0;i<6&&c.length;i++){var q=c.splice(Math.floor(Math.random()*c.length),1)[0];if(g.autoWalkTo(q))break}},2500);
  return "instrumentado"})()`;
const COLLECT = String.raw`(function(){var S=window.__prof;clearInterval(S.walker);return {frames:S.frames,longtasks:S.longtasks,bytes:S.bytes,packets:S.packets,changed:S.changed,map:S.map,stats:S.stats,moves:S.moves,sheets:S.sheets(),dom:document.querySelectorAll("*").length,elapsed:Math.round(performance.now()-S.t0)}})()`;
const GLINFO = String.raw`(function(){var gl=document.createElement("canvas").getContext("webgl2");var d=gl&&gl.getExtension("WEBGL_debug_renderer_info");return "renderer: "+(d?gl.getParameter(d.UNMASKED_RENDERER_WEBGL):"?")})()`;
const login = (acc) => String.raw`(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","` + acc + String.raw`");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado"})()`;
const enter = (ch) => String.raw`(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("` + ch + String.raw`")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com ` + ch + String.raw`")},200)})})()`;

try {
  let targets; for (let i = 0; i < 50; i++) { try { targets = await (await fetch(`http://127.0.0.1:${port}/json`)).json(); break; } catch { await sleep(200); } }
  const page = targets.find((t) => t.type === "page");
  const ws = new WebSocket(page.webSocketDebuggerUrl);
  await new Promise((r) => (ws.onopen = r));
  const errors = [];
  ws.onmessage = (ev) => { const m = JSON.parse(ev.data); if (m.id && pending.has(m.id)) { const p = pending.get(m.id); pending.delete(m.id); m.error ? p.rej(new Error(JSON.stringify(m.error))) : p.res(m.result); } else if (m.method === "Runtime.exceptionThrown") errors.push(m.params.exceptionDetails.text); };
  await send(ws, "Runtime.enable"); await send(ws, "Page.enable");
  await send(ws, "Page.navigate", { url }); await sleep(2500);
  console.log(await evalJs(ws, login(ACCOUNT)));
  await sleep(4000);
  console.log(await evalJs(ws, enter(CHAR)));
  for (let i = 0; i < 40; i++) { await sleep(500); if (await evalJs(ws, "!!(window.__game && window.__game.state==='online')")) break; }
  await sleep(1500);
  console.log(await evalJs(ws, GLINFO));
  console.log(await evalJs(ws, INSTRUMENT));

  await send(ws, "Profiler.enable"); await send(ws, "Profiler.setSamplingInterval", { interval: 250 }); await send(ws, "Profiler.start");
  if (process.env.PROBE_STRESS) {
    // conta elevada (SQL fora daqui): monstros em volta + teleportes para cidades novas (mapa cheio + folhas)
    const say = (t) => evalJs(ws, `(function(){window.__game.say(${JSON.stringify(t)});return 1})()`);
    const plan = [[500, "/m Troll,15"], [7000, "/pos 32360, 31782, 7"], [12000, "/m Troll,15"], [17000, "/pos 32957, 32076, 7"], [21000, "/pos 32649, 31925, 11"]];
    let at = 0; for (const [t, cmd] of plan) { await sleep(t - at); at = t; console.log(`  [stress] ${cmd}`); await say(cmd); }
    await sleep(Math.max(0, seconds * 1000 - at));
  } else await sleep(seconds * 1000);
  const { profile } = await send(ws, "Profiler.stop");
  const S = await evalJs(ws, COLLECT);
  await evalJs(ws, "(function(){window.__game.disconnect();return 1})()").catch(() => {});
  writeFileSync(join(outDir, "cpuprofile.json"), JSON.stringify(profile));

  // ---- 1) frames longos vistos pela pagina
  console.log(`\n== ${S.elapsed} ms andando: ${S.moves} passos, ${S.packets} pacotes/${S.bytes} bytes, changed=${S.changed} map=${S.map} stats=${S.stats}, folhas carregadas=${S.sheets}, DOM=${S.dom} nos`);
  console.log(`== frames > 34 ms: ${S.frames.length} (longtasks: ${S.longtasks.length}, total ${S.longtasks.reduce((a, l) => a + l.dur, 0)} ms)`);
  for (const f of S.frames.slice(0, 40)) console.log(`  t=${String(f.t).padStart(6)} ${String(f.dur).padStart(4)} ms | pacotes ${f.packets} (${f.bytes} B) ${JSON.stringify(f.opcodes)} | changed ${f.changed} map ${f.map} stats ${f.stats} passos ${f.moves} folhas +${f.sheets}`);

  // ---- 2) CPU profile: janelas de 16,7 ms mais ocupadas e quem domina
  const nodes = new Map(profile.nodes.map((n) => [n.id, n]));
  const parent = new Map(); for (const n of profile.nodes) for (const c of n.children || []) parent.set(c, n.id);
  const key = (n) => { const cf = n.callFrame; const u = cf.url.split("/").slice(-2).join("/"); return `${cf.functionName || "(anon)"} ${u}:${cf.lineNumber + 1}`; };
  const isIdle = (n) => ["(idle)", "(program)", "(root)"].includes(n.callFrame.functionName);
  const selfTotal = new Map(); let gc = 0, busy = 0;
  const FRAME = 16667; const buckets = new Map(); let t = 0;
  for (let i = 0; i < profile.samples.length; i++) {
    const n = nodes.get(profile.samples[i]); const dt = profile.timeDeltas[i] || 0; t += dt;
    if (isIdle(n)) continue;
    busy += dt; if (n.callFrame.functionName === "(garbage collector)") gc += dt;
    const k = key(n); selfTotal.set(k, (selfTotal.get(k) || 0) + dt);
    const b = Math.floor(t / FRAME); let bk = buckets.get(b); if (!bk) buckets.set(b, bk = { busy: 0, self: new Map(), heaviest: null });
    bk.busy += dt; bk.self.set(k, (bk.self.get(k) || 0) + dt); if (!bk.heaviest || dt > bk.heaviest.dt) bk.heaviest = { dt, id: n.id };
  }
  const long = [...buckets.entries()].filter(([, b]) => b.busy > 34000).sort((a, b) => b[1].busy - a[1].busy);
  console.log(`\n== CPU profile: ${(t / 1000).toFixed(0)} ms, ocupado ${(busy / 1000).toFixed(0)} ms (${(100 * busy / t).toFixed(0)}%), GC ${(gc / 1000).toFixed(0)} ms; janelas de 16,7 ms com > 34 ms ocupados: ${long.length}`);
  for (const [b, bk] of long.slice(0, 12)) {
    const top = [...bk.self.entries()].sort((a, c) => c[1] - a[1]).slice(0, 4).map(([k, v]) => `${(v / 1000).toFixed(1)}ms ${k}`).join(" | ");
    console.log(`  @${((b * FRAME) / 1000).toFixed(0).padStart(6)} ms  ${(bk.busy / 1000).toFixed(0).padStart(4)} ms: ${top}`);
    const stack = []; for (let id = bk.heaviest.id; id && stack.length < 14; id = parent.get(id)) { const n = nodes.get(id); if (!isIdle(n)) stack.push(key(n)); }
    console.log(`      pilha: ${stack.join(" <- ")}`);
  }
  console.log(`\n== top self-time geral:`);
  for (const [k, v] of [...selfTotal.entries()].sort((a, b) => b[1] - a[1]).slice(0, 25)) console.log(`  ${(v / 1000).toFixed(0).padStart(6)} ms  ${k}`);
  if (errors.length) console.log(`\n== excecoes: ${errors.length}: ${errors.slice(0, 5).join(" | ")}`);
  console.log(`\ncpuprofile: ${join(outDir, "cpuprofile.json")} (abre no F12 > Performance/JavaScript Profiler > Load)`);
} finally { proc.kill(); }
