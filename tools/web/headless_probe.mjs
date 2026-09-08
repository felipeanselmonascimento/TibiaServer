// Sonda headless do client web: abre a pagina no Chrome (headless, SwiftShader),
// captura o console (o g_logger do client sai em console.log via Module.print)
// por N segundos e tira um screenshot no fim. Tudo por CDP com o WebSocket
// nativo do Node (>= 22), sem dependencia.
//
//   node tools/web/headless_probe.mjs http://127.0.0.1:8096/dev.html 60 out.png [out.log]
//
// Flags do Chrome: SharedArrayBuffer exige COOP/COEP (o serve_web.py manda);
// WebGL2 sem GPU vem do SwiftShader (--use-angle=swiftshader).
import { spawn, execSync } from "node:child_process";
import { writeFileSync, mkdtempSync, existsSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [url, secondsArg, shotPath, logPath] = process.argv.slice(2);
if (!url) {
  console.error("uso: headless_probe.mjs <url> [segundos=30] [screenshot.png] [log.txt]");
  process.exit(2);
}
const seconds = Number(secondsArg || 30);
const port = Number(process.env.PROBE_PORT || 9333); // PROBE_PORT: duas sondas ao mesmo tempo (ex.: GM + jogador)
const chromeCandidates = [
  "C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe",
  "C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe",
  "C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe",
];
const chrome = chromeCandidates.find((p) => existsSync(p));
if (!chrome) {
  console.error("nenhum Chrome/Edge encontrado");
  process.exit(2);
}
const profile = mkdtempSync(join(tmpdir(), "otcweb-probe-"));
const args = [
  "--headless=new",
  `--remote-debugging-port=${port}`,
  `--user-data-dir=${profile}`,
  `--window-size=${process.env.PROBE_SIZE || "1280,800"}`,
  ...(process.env.PROBE_UA ? [`--user-agent=${process.env.PROBE_UA}`] : []),
  ...(process.env.PROBE_DPR ? [`--force-device-scale-factor=${process.env.PROBE_DPR}`] : []),
  "--use-angle=swiftshader",
  "--enable-unsafe-swiftshader",
  "--ignore-gpu-blocklist",
  "--autoplay-policy=no-user-gesture-required",
  "--no-first-run",
  "--no-default-browser-check",
  "--disable-extensions",
  "--ignore-certificate-errors", // certificado local (tools/web/certs) sem CA no sistema
  "about:blank",
];
const proc = spawn(chrome, args, { stdio: "ignore" });
const lines = [];
const log = (s) => {
  lines.push(s);
  console.log(s);
};

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function getTargets() {
  for (let i = 0; i < 50; i++) {
    try {
      const r = await fetch(`http://127.0.0.1:${port}/json`);
      return await r.json();
    } catch {
      await sleep(200);
    }
  }
  throw new Error("chrome nao abriu a porta de debug");
}

let nextId = 1;
const pending = new Map();
function send(ws, method, params = {}) {
  const id = nextId++;
  ws.send(JSON.stringify({ id, method, params }));
  return new Promise((resolve, reject) => pending.set(id, { resolve, reject }));
}

function fmtArg(a) {
  if (a.value !== undefined) return typeof a.value === "string" ? a.value : JSON.stringify(a.value);
  if (a.description) return a.description;
  return a.type;
}

try {
  const targets = await getTargets();
  const page = targets.find((t) => t.type === "page");
  const ws = new WebSocket(page.webSocketDebuggerUrl);
  await new Promise((r) => (ws.onopen = r));
  ws.onmessage = (ev) => {
    const msg = JSON.parse(ev.data);
    if (msg.method === "Target.attachedToTarget") {
      const sid = msg.params.sessionId;
      const t = msg.params.targetInfo;
      log(`[attach] ${t.type} ${t.url.slice(-40)}`);
      ws.send(JSON.stringify({ id: nextId++, sessionId: sid, method: "Runtime.enable" }));
      return;
    }
    if (msg.id && pending.has(msg.id)) {
      const p = pending.get(msg.id);
      pending.delete(msg.id);
      msg.error ? p.reject(new Error(JSON.stringify(msg.error))) : p.resolve(msg.result);
      return;
    }
    const t = ((Date.now() - t0) / 1000).toFixed(1).padStart(6);
    if (msg.method === "Runtime.consoleAPICalled") {
      log(`[${t}] console.${msg.params.type}: ${msg.params.args.map(fmtArg).join(" ")}`);
    } else if (msg.method === "Runtime.exceptionThrown") {
      const d = msg.params.exceptionDetails;
      const where = msg.sessionId ? "worker" : "page";
      log(`[${t}] EXCEPTION(${where}): ${d.text} ${d.exception?.description || ""}`);
      if (d.stackTrace) for (const f of d.stackTrace.callFrames.slice(0, 25)) log(`    at ${f.functionName || "?"} (${f.url.slice(-30)}:${f.lineNumber}:${f.columnNumber})`);
      // CppException do emscripten: o tipo/what() ficam em propriedades do objeto
      if (d.exception?.objectId && d.exception.className === "CppException") {
        // tipo + what() via helper exportado (-sEXPORT_EXCEPTION_HANDLING_HELPERS=1);
        // callFunctionOn amarra `this` ao objeto da excecao (que guarda excPtr)
        const id2 = nextId++;
        pending.set(id2, { resolve: (r) => log(`    what: ${r.result?.value ?? r.result?.description}`), reject: (e) => log(`    what: (falhou ${e.message})`) });
        ws.send(JSON.stringify({ id: id2, sessionId: msg.sessionId, method: "Runtime.callFunctionOn", params: {
          objectId: d.exception.objectId, returnByValue: true,
          functionDeclaration: "function(){ var g = (typeof getExceptionMessage === 'function') ? getExceptionMessage : (typeof Module !== 'undefined' && Module.getExceptionMessage); if (!g) return 'sem helper'; var m = g(this.excPtr); return Array.isArray(m) ? m.join(': ') : String(m); }" } }));
      }
      if (d.exception?.objectId) {
        const id = nextId++;
        pending.set(id, { resolve: (r) => {
          for (const pr of r.result || []) if (["message", "name", "excPtr", "stack"].includes(pr.name)) log(`    ${pr.name}: ${String(pr.value?.value ?? pr.value?.description ?? "").slice(0, 600)}`);
        }, reject: () => {} });
        ws.send(JSON.stringify({ id, sessionId: msg.sessionId, method: "Runtime.getProperties", params: { objectId: d.exception.objectId, ownProperties: true } }));
      }
    } else if (msg.method === "Log.entryAdded") {
      const e = msg.params.entry;
      log(`[${t}] ${e.source}/${e.level}: ${e.text} ${e.url || ""}`);
    } else if (msg.method === "Inspector.targetCrashed") {
      log(`[${t}] *** TARGET CRASHED ***`);
    }
  };
  const t0 = Date.now();
  await send(ws, "Runtime.enable");
  await send(ws, "Log.enable");
  await send(ws, "Page.enable");
  // o jogo roda em workers (PROXY_TO_PTHREAD): anexar a cada um para receber
  // console/excecoes com stack de dentro deles (o pai so ve "worker sent an error")
  await send(ws, "Target.setAutoAttach", { autoAttach: true, waitForDebuggerOnStart: false, flatten: true });
  await send(ws, "Page.addScriptToEvaluateOnNewDocument", { source: "window.otcTextInputDebug = true;" });
  // PROBE_LATENCY=ms: latencia de rede emulada (CDP) — simula o RTT ate' o VPS para
  // medir folha lazy/download sem sair do servidor local
  if (process.env.PROBE_LATENCY) {
    await send(ws, "Network.enable");
    await send(ws, "Network.emulateNetworkConditions", { offline: false, latency: Number(process.env.PROBE_LATENCY), downloadThroughput: -1, uploadThroughput: -1 });
  }
  // PROBE_EMULATE=LxA[@dpr]: viewport de celular de verdade (Emulation.setDeviceMetricsOverride +
  // touch): o --window-size sozinho nao desce de ~500 px de largura no Chrome headless
  if (process.env.PROBE_EMULATE) {
    const m = /^(\d+)x(\d+)(?:@([\d.]+))?$/.exec(process.env.PROBE_EMULATE);
    if (m) {
      await send(ws, "Emulation.setDeviceMetricsOverride", { width: Number(m[1]), height: Number(m[2]), deviceScaleFactor: Number(m[3] || 1), mobile: true });
      await send(ws, "Emulation.setTouchEmulationEnabled", { enabled: true, maxTouchPoints: 5 });
    }
  }
  await send(ws, "Page.navigate", { url });
  // ---- acoes agendadas: TODAS num so' cronograma, ordenado por @seg -------------
  // (antes cada grupo rodava na ordem do codigo — cliques, teclas, toques, hold, type —
  // e o "@seg" so' esperava dentro do grupo: um Enter@24 disparava antes do CHAT@18.)
  const actions = [];
  const f0 = (x, y, id) => ({ x, y, id: id || 0, radiusX: 8, radiusY: 8, force: 1 });
  // PROBE_CLICKS="x,y@seg;x,y@seg": cliques de MOUSE (CSS px)
  for (const c of (process.env.PROBE_CLICKS || "").split(";").filter(Boolean)) {
    const [xy, at] = c.split("@"); const [x, y] = xy.split(",").map(Number);
    actions.push({ at: Number(at), run: async () => {
      // o BrowserWindow le a posicao do ultimo mousemove: mover antes de clicar
      await send(ws, "Input.dispatchMouseEvent", { type: "mouseMoved", x, y });
      await sleep(150);
      for (const type of ["mousePressed", "mouseReleased"])
        await send(ws, "Input.dispatchMouseEvent", { type, x, y, button: "left", clickCount: 1 });
      log(`[click] ${x},${y} @${at}s`);
    } });
  }
  // PROBE_KEYS="w@seg;Enter@seg": tecla FISICA (keydown/keyup no elemento focado)
  for (const c of (process.env.PROBE_KEYS || "").split(";").filter(Boolean)) {
    const [key, at] = c.split("@");
    actions.push({ at: Number(at), run: async () => {
      const code = key.length === 1 ? "Key" + key.toUpperCase() : key;
      const vk = key.length === 1 ? key.toUpperCase().charCodeAt(0) : (key === "Enter" ? 13 : 0);
      const extra = key === "Enter" ? { text: "\r", unmodifiedText: "\r" } : {};
      await send(ws, "Input.dispatchKeyEvent", Object.assign({ type: "keyDown", key, code, windowsVirtualKeyCode: vk, nativeVirtualKeyCode: vk }, extra));
      await sleep(80);
      await send(ws, "Input.dispatchKeyEvent", { type: "keyUp", key, code, windowsVirtualKeyCode: vk, nativeVirtualKeyCode: vk });
      log(`[key] ${key} @${at}s`);
    } });
  }
  // PROBE_TOUCHES="x,y~ms@seg;...": toques de UM dedo (encosta, segura ms, solta);
  // ms 10 = tap, 600 = toque longo (menu de contexto no celular)
  for (const c of (process.env.PROBE_TOUCHES || "").split(";").filter(Boolean)) {
    const m = c.match(/^(\d+),(\d+)~(\d+)@([\d.]+)$/);
    if (!m) continue;
    const x = +m[1], y = +m[2], ms = +m[3], at = +m[4];
    actions.push({ at, run: async () => {
      await send(ws, "Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [f0(x, y)] });
      await sleep(ms);
      await send(ws, "Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
      log(`[touches] ${x},${y} por ${ms}ms @${at}s`);
    } });
  }
  // PROBE_HOLD="x,y>x2,y2@seg~ms": MOUSE: aperta, arrasta, segura ms, solta (joystick no PC)
  {
    const m = (process.env.PROBE_HOLD || "").match(/^(\d+),(\d+)>(\d+),(\d+)@(\d+)~(\d+)$/);
    if (m) {
      const [x1, y1, x2, y2, at, hold] = m.slice(1).map(Number);
      actions.push({ at, run: async () => {
        await send(ws, "Input.dispatchMouseEvent", { type: "mouseMoved", x: x1, y: y1 });
        await sleep(100);
        await send(ws, "Input.dispatchMouseEvent", { type: "mousePressed", x: x1, y: y1, button: "left", clickCount: 1 });
        await sleep(100);
        await send(ws, "Input.dispatchMouseEvent", { type: "mouseMoved", x: x2, y: y2, button: "left" });
        await sleep(hold);
        await send(ws, "Input.dispatchMouseEvent", { type: "mouseReleased", x: x2, y: y2, button: "left", clickCount: 1 });
        log(`[hold] ${x1},${y1} -> ${x2},${y2} por ${hold}ms @${at}s`);
      } });
    }
  }
  // PROBE_TOUCH="x,y>x2,y2@seg~ms": TOQUE (dedo 0) que encosta, arrasta e segura;
  // PROBE_TOUCHTAP="x,y@offsetms": durante o hold um SEGUNDO dedo (id 1) toca em x,y
  {
    const m = (process.env.PROBE_TOUCH || "").match(/^(\d+),(\d+)>(\d+),(\d+)@(\d+)~(\d+)$/);
    if (m) {
      const [x1, y1, x2, y2, at, ms] = m.slice(1).map(Number);
      actions.push({ at, run: async () => {
        await send(ws, "Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [f0(x1, y1)] });
        const steps = 8;
        for (let i = 1; i <= steps; i++) {
          await sleep(40);
          await send(ws, "Input.dispatchTouchEvent", { type: "touchMove", touchPoints: [f0(x1 + (x2 - x1) * i / steps, y1 + (y2 - y1) * i / steps)] });
        }
        log(`[touch] ${x1},${y1} -> ${x2},${y2} por ${ms}ms @${at}s`);
        let held = 0;
        const tap = (process.env.PROBE_TOUCHTAP || "").match(/^(\d+),(\d+)@(\d+)$/);
        if (tap) {
          const [tx, ty, toff] = tap.slice(1).map(Number);
          await sleep(Math.min(toff, ms)); held += Math.min(toff, ms);
          await send(ws, "Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [f0(x2, y2), f0(tx, ty, 1)] });
          await sleep(120); held += 120;
          // solta so' o dedo 1: touchEnd com o dedo 0 ainda na lista
          await send(ws, "Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [f0(x2, y2)] });
          log(`[touch] tap 2o dedo ${tx},${ty} @+${toff}ms`);
        }
        if (ms > held) await sleep(ms - held);
        await send(ws, "Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
        log(`[touch] solto`);
      } });
    }
  }
  // PROBE_TYPE="texto@seg": foca o overlay do teclado (webinput.js) e digita nele
  if (process.env.PROBE_TYPE) {
    const i = process.env.PROBE_TYPE.lastIndexOf("@");
    const text = process.env.PROBE_TYPE.slice(0, i), at = Number(process.env.PROBE_TYPE.slice(i + 1));
    actions.push({ at, run: async () => {
      await send(ws, "Runtime.evaluate", { expression: "document.getElementById('otc-text-input') && document.getElementById('otc-text-input').focus()" });
      await send(ws, "Input.insertText", { text });
      log(`[type] ${JSON.stringify(text)} @${at}s`);
    } });
  }
  // PROBE_EVALS="expr@seg;;expr@seg": avalia JS na pagina em instantes agendados
  // (separador ";;" porque a expressao pode conter ";"); o resultado vai para o log
  for (const c of (process.env.PROBE_EVALS || "").split(";;").filter(Boolean)) {
    const i = c.lastIndexOf("@");
    const expr = c.slice(0, i), at = Number(c.slice(i + 1));
    actions.push({ at, run: async () => {
      const ev = await send(ws, "Runtime.evaluate", { expression: expr, returnByValue: true, awaitPromise: true });
      if (ev.exceptionDetails) log(`[eval@${at}s] EXCEPTION: ${ev.exceptionDetails.text} ${ev.exceptionDetails.exception?.description || ""}`.slice(0, 600));
      else log(`[eval@${at}s] ${ev.result ? JSON.stringify(ev.result.value) : JSON.stringify(ev)}`);
    } });
  }
  actions.sort((a, b) => a.at - b.at);
  let elapsed = 0;
  // t0 = instante do Page.navigate (o mesmo relogio dos timestamps do log)
  for (const a of actions) {
    const now = (Date.now() - t0) / 1000;
    if (a.at > now) await sleep((a.at - now) * 1000);
    await a.run();
    elapsed = (Date.now() - t0) / 1000;
  }
  if (seconds > elapsed) await sleep((seconds - elapsed) * 1000);
  // overlay do teclado (tools/web/webinput.js), se existir
  const ov = await send(ws, "Runtime.evaluate", { returnByValue: true, expression:
    "(function(){var e=document.getElementById('otc-text-input'); if(!e) return 'sem overlay'; var r=e.getBoundingClientRect(); return 'overlay type='+e.type+' display='+e.style.display+' rect='+[r.left,r.top,r.width,r.height].map(Math.round).join(',')+' value='+JSON.stringify(e.value)+' focused='+(document.activeElement===e);})()" });
  log(`teclado: ${ov.result.value}`);
  // estado final da pagina
  const title = await send(ws, "Runtime.evaluate", {
    expression: "document.getElementById('title-text')?.innerText + ' | crossOriginIsolated=' + crossOriginIsolated + ' | SAB=' + (typeof SharedArrayBuffer)",
    returnByValue: true,
  });
  log(`titulo: ${title.result.value}`);
  // PROBE_EVAL="<expressao JS>": avalia na pagina no fim e loga o resultado
  if (process.env.PROBE_EVAL) {
    const ev = await send(ws, "Runtime.evaluate", { expression: process.env.PROBE_EVAL, returnByValue: true, awaitPromise: true });
    log(`eval: ${ev.result ? JSON.stringify(ev.result.value) : JSON.stringify(ev)}`);
  }
  if (shotPath) {
    const shot = await send(ws, "Page.captureScreenshot", { format: "png" });
    writeFileSync(shotPath, Buffer.from(shot.data, "base64"));
    log(`screenshot: ${shotPath}`);
  }
  ws.close();
} catch (e) {
  log(`ERRO da sonda: ${e.message}`);
} finally {
  if (logPath) writeFileSync(logPath, lines.join("\n") + "\n");
  proc.kill();
  try {
    execSync(`taskkill /F /T /PID ${proc.pid}`, { stdio: "ignore" });
  } catch {}
}
