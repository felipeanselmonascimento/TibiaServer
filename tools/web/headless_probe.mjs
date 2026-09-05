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
  "--window-size=1280,800",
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
  await send(ws, "Page.navigate", { url });
  await sleep(seconds * 1000);
  // estado final da pagina
  const title = await send(ws, "Runtime.evaluate", {
    expression: "document.getElementById('title-text')?.innerText + ' | crossOriginIsolated=' + crossOriginIsolated + ' | SAB=' + (typeof SharedArrayBuffer)",
    returnByValue: true,
  });
  log(`titulo: ${title.result.value}`);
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
