// Tela de carregamento do client web (Elysera): brasao + "Carregando" + barra.
// Cobre a pagina desde o primeiro byte ate a tela de login aparecer; some com
// fade quando o client chama g_platform.webCall("loginReady") (EnterGame.show).
//
// Fases (peso na barra):
//   0-80%  download dos pacotes (Module.setStatus "Downloading data... (a/b)")
//   80-90% inicializacao do runtime ("Running..." / run dependencies)
//   90-99% modulos do jogo (ate o loginReady)
// Carregado antes do otclient.js (tools/web/build_web.py injeta a tag); o
// Module da pagina ja existe aqui, entao da' para embrulhar o setStatus do shell.
(function () {
  var root = document.createElement("div");
  root.id = "otc-loading";
  root.innerHTML =
    '<style>' +
    '#otc-loading{position:fixed;inset:0;z-index:20;background:radial-gradient(ellipse at 50% 35%,#1a1420 0%,#07060a 70%,#000 100%);' +
    'display:flex;flex-direction:column;align-items:center;justify-content:center;color:#e8d9b0;' +
    'font-family:Georgia,"Times New Roman",serif;user-select:none;-webkit-user-select:none;transition:opacity .8s ease}' +
    '#otc-loading.done{opacity:0;pointer-events:none}' +
    '#otc-loading .logo{width:min(44vh,240px);height:min(44vh,240px);background:url(logo.png) center/contain no-repeat;' +
    'filter:drop-shadow(0 0 18px rgba(255,190,80,.35));animation:otcPulse 2.6s ease-in-out infinite}' +
    '@keyframes otcPulse{0%,100%{transform:scale(1);filter:drop-shadow(0 0 14px rgba(255,190,80,.25))}50%{transform:scale(1.03);filter:drop-shadow(0 0 26px rgba(255,200,100,.5))}}' +
    '#otc-loading .name{margin-top:1.2vh;font-size:min(5vh,30px);letter-spacing:.35em;color:#f0c75e;text-shadow:0 0 12px rgba(240,199,94,.45)}' +
    '#otc-loading .sub{font-size:min(2.2vh,13px);letter-spacing:.3em;color:#9a8a6a;margin-top:.2vh}' +
    '#otc-loading .status{margin-top:3vh;font-size:min(2.6vh,15px);letter-spacing:.12em;color:#d8c9a0;min-height:1.4em}' +
    '#otc-loading .bar{margin-top:1.4vh;width:min(70vw,420px);height:6px;border-radius:3px;background:rgba(255,255,255,.08);overflow:hidden;' +
    'box-shadow:inset 0 0 0 1px rgba(240,199,94,.25)}' +
    '#otc-loading .fill{height:100%;width:0%;border-radius:3px;background:linear-gradient(90deg,#8a5a12,#f0c75e 60%,#fff2c2);' +
    'box-shadow:0 0 10px rgba(240,199,94,.6);transition:width .35s ease}' +
    '#otc-loading .pct{margin-top:1vh;font-size:min(2.2vh,13px);color:#9a8a6a;letter-spacing:.2em}' +
    '#otc-loading .err{margin-top:2vh;max-width:80vw;font:12px monospace;color:#f08080;white-space:pre-wrap;display:none}' +
    '</style>' +
    '<div class="logo"></div>' +
    '<div class="status">Carregando</div>' +
    '<div class="bar"><div class="fill"></div></div>' +
    '<div class="pct">0%</div>' +
    '<div class="err"></div>';

  var labels = { download: "Baixando recursos", init: "Iniciando", modules: "Preparando o jogo", ready: "Pronto" };
  var fill, status, pct, err;
  var progress = 0;   // 0..100
  var phase = "download";
  var done = false;
  var dots = 0;

  function mount() {
    if (root.parentNode) return;
    document.body.appendChild(root);
    fill = root.querySelector(".fill");
    status = root.querySelector(".status");
    pct = root.querySelector(".pct");
    err = root.querySelector(".err");
    // o texto de status do shell (canto superior esquerdo) e o botao Start ficam escondidos
    var t = document.getElementById("title-text"); if (t) t.style.display = "none";
    var b = document.getElementById("start"); if (b) b.style.visibility = "hidden";
    render();
  }
  if (document.body) mount(); else document.addEventListener("DOMContentLoaded", mount);

  function render() {
    if (!fill) return;
    fill.style.width = Math.min(100, progress).toFixed(1) + "%";
    pct.textContent = Math.floor(Math.min(100, progress)) + "%";
    status.textContent = labels[phase] + (phase === "ready" ? "" : ".".repeat(dots));
  }
  setInterval(function () { dots = (dots + 1) % 4; if (!done) render(); }, 500);

  function setProgress(p, ph) {
    if (ph) phase = ph;
    if (p > progress) progress = p;
    render();
  }

  // --- ganchos ---------------------------------------------------------------
  window.otcLoading = {
    onStatus: function (text) {
      var m = /Downloading data\.\.\. \((\d+)\/(\d+)\)/.exec(text || "");
      if (m) { setProgress(80 * (+m[1] / Math.max(1, +m[2])), "download"); return; }
      if (/Running\.\.\./.test(text)) setProgress(85, "init");
    },
    onRunDeps: function (left) { if (left === 0 && phase === "download") setProgress(82, "init"); },
    started: function () { setProgress(90, "modules"); },
    // chamado pelo client (g_platform.webCall("loginReady") em EnterGame.show)
    loginReady: function () {
      if (done) return;
      done = true;
      setProgress(100, "ready");
      setTimeout(function () { root.classList.add("done"); }, 250);
      setTimeout(function () { if (root.parentNode) root.parentNode.removeChild(root); }, 1400);
    },
    error: function (msg) {
      if (!err) return;
      err.style.display = "block";
      err.textContent = "Erro ao carregar: " + msg;
      status.textContent = "Falha";
    }
  };
  window.otcHooks = window.otcHooks || {};
  window.otcHooks.loginReady = window.otcLoading.loginReady;

  // embrulha o setStatus / monitorRunDependencies / onAbort do shell (Module ja existe)
  if (typeof Module === "object") {
    var origStatus = Module.setStatus, origDeps = Module.monitorRunDependencies;
    Module.setStatus = function (t) { window.otcLoading.onStatus(t); if (origStatus) return origStatus(t); };
    Module.monitorRunDependencies = function (n) { window.otcLoading.onRunDeps(n); if (origDeps) return origDeps(n); };
  }
  // startGame() do shell = callMain: marca a fase de modulos
  var origStart = window.startGame;
  if (typeof origStart === "function") {
    window.startGame = function () { window.otcLoading.started(); return origStart.apply(this, arguments); };
  }
  window.addEventListener("error", function (ev) {
    if (!done && ev && ev.message) window.otcLoading.error(ev.message);
  });
  // rede de seguranca: se o client nunca avisar (erro de modulo), some em 90 s
  setTimeout(function () { if (!done) { window.otcLoading.error("o jogo nao respondeu a tempo"); } }, 90000);
})();
