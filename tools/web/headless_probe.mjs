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
const port = 9333;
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
  await send(ws, "Page.navigate", { url });
  // PROBE_CLICKS="x,y@seg;x,y@seg": cliques (CSS px) em instantes dados, para testar UI
  const clicks = (process.env.PROBE_CLICKS || "").split(";").filter(Boolean).map((c) => {
    const [xy, at] = c.split("@");
    const [x, y] = xy.split(",").map(Number);
    return { x, y, at: Number(at) };
  }).sort((a, b) => a.at - b.at);
  let elapsed = 0;
  for (const c of clicks) {
    if (c.at > elapsed) { await sleep((c.at - elapsed) * 1000); elapsed = c.at; }
    // o BrowserWindow le a posicao do ultimo mousemove: mover antes de clicar
    await send(ws, "Input.dispatchMouseEvent", { type: "mouseMoved", x: c.x, y: c.y });
    await sleep(150);
    for (const type of ["mousePressed", "mouseReleased"])
      await send(ws, "Input.dispatchMouseEvent", { type, x: c.x, y: c.y, button: "left", clickCount: 1 });
    log(`[click] ${c.x},${c.y} @${c.at}s`);
  }
  // PROBE_KEYS="w@seg;a@seg": tecla FISICA (keydown/keyup na pagina, como o teclado
  // do PC) — diferente do PROBE_TYPE, que digita no overlay de texto. Teste do WASD.
  const keys = (process.env.PROBE_KEYS || "").split(";").filter(Boolean).map((c) => {
    const [key, at] = c.split("@");
    return { key, at: Number(at) };
  }).sort((a, b) => a.at - b.at);
  for (const k of keys) {
    if (k.at > elapsed) { await sleep((k.at - elapsed) * 1000); elapsed = k.at; }
    const code = k.key.length === 1 ? "Key" + k.key.toUpperCase() : k.key;
    const vk = k.key.length === 1 ? k.key.toUpperCase().charCodeAt(0) : 0;
    await send(ws, "Input.dispatchKeyEvent", { type: "keyDown", key: k.key, code, windowsVirtualKeyCode: vk, nativeVirtualKeyCode: vk });
    await sleep(80);
    await send(ws, "Input.dispatchKeyEvent", { type: "keyUp", key: k.key, code, windowsVirtualKeyCode: vk, nativeVirtualKeyCode: vk });
    log(`[key] ${k.key} @${k.at}s`);
  }
  // PROBE_HOLD="x,y>x2,y2@seg~ms": aperta em x,y, arrasta ate x2,y2, segura ms e solta (joystick)
  if (process.env.PROBE_HOLD) {
    const m = process.env.PROBE_HOLD.match(/^(\d+),(\d+)>(\d+),(\d+)@(\d+)~(\d+)$/);
    if (m) {
      const [x1, y1, x2, y2, at, hold] = m.slice(1).map(Number);
      if (at > elapsed) { await sleep((at - elapsed) * 1000); elapsed = at; }
      await send(ws, "Input.dispatchMouseEvent", { type: "mouseMoved", x: x1, y: y1 });
      await sleep(100);
      await send(ws, "Input.dispatchMouseEvent", { type: "mousePressed", x: x1, y: y1, button: "left", clickCount: 1 });
      await sleep(100);
      await send(ws, "Input.dispatchMouseEvent", { type: "mouseMoved", x: x2, y: y2, button: "left" });
      await sleep(hold);
      await send(ws, "Input.dispatchMouseEvent", { type: "mouseReleased", x: x2, y: y2, button: "left", clickCount: 1 });
      elapsed += (hold + 200) / 1000;
      log(`[hold] ${x1},${y1} -> ${x2},${y2} por ${hold}ms @${at}s`);
    }
  }
  // PROBE_TOUCH="x,y>x2,y2@seg~ms": TOQUE de verdade (Input.dispatchTouchEvent, dedo 0):
  // encosta em x,y, arrasta ate x2,y2, segura ms e solta. PROBE_TOUCHTAP="x,y@offsetms":
  // durante o hold, um SEGUNDO dedo (id 1) toca em x,y (multi-touch, como no celular).
  if (process.env.PROBE_TOUCH) {
    const m = process.env.PROBE_TOUCH.match(/^(\d+),(\d+)>(\d+),(\d+)@(\d+)~(\d+)$/);
    if (m) {
      const [x1, y1, x2, y2, at, ms] = m.slice(1).map(Number);
      if (at > elapsed) { await sleep((at - elapsed) * 1000); elapsed = at; }
      const f0 = (x, y) => ({ x, y, id: 0, radiusX: 8, radiusY: 8, force: 1 });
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
        const f1 = { x: tx, y: ty, id: 1, radiusX: 8, radiusY: 8, force: 1 };
        await send(ws, "Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [f0(x2, y2), f1] });
        await sleep(120); held += 120;
        // solta so' o dedo 1: touchEnd com o dedo 0 ainda na lista
        await send(ws, "Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [f0(x2, y2)] });
        log(`[touch] tap 2o dedo ${tx},${ty} @+${toff}ms`);
      }
      if (ms > held) await sleep(ms - held);
      await send(ws, "Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
      log(`[touch] solto`);
      elapsed += ms / 1000;
    }
  }
  // PROBE_TYPE="texto@seg": foca o overlay do teclado (webinput.js) e digita nele
  if (process.env.PROBE_TYPE) {
    const i = process.env.PROBE_TYPE.lastIndexOf("@");
    const text = process.env.PROBE_TYPE.slice(0, i), at = process.env.PROBE_TYPE.slice(i + 1);
    if (Number(at) > elapsed) { await sleep((Number(at) - elapsed) * 1000); elapsed = Number(at); }
    await send(ws, "Runtime.evaluate", { expression: "document.getElementById('otc-text-input') && document.getElementById('otc-text-input').focus()" });
    await send(ws, "Input.insertText", { text });
    log(`[type] ${JSON.stringify(text)} @${at}s`);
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
