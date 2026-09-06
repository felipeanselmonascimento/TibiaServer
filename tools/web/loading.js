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

  var labels = { download: "Baixando recursos", cache: "Gravando no cache", init: "Iniciando", modules: "Preparando o jogo", ready: "Pronto" };
  var fill, status, pct, err;
  var progress = 0;   // 0..100
  var phase = "download";
  var done = false;
  var dots = 0;
  var lastActivity = Date.now(); // ultimo sinal de progresso (watchdog por inatividade)
  var bytesText = "";          // "12.3 / 98.2 MB" durante o download
  var maxTotal = 0;            // maior total agregado visto (os pacotes entram em degraus)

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
  // ?noloading: diagnostico — nao cobre a pagina (a sonda headless ve o canvas)
  var disabled = /[?&]noloading(=|&|$)/.test(location.search);
  if (!disabled) { if (document.body) mount(); else document.addEventListener("DOMContentLoaded", mount); }

  function render() {
    if (!fill) return;
    fill.style.width = Math.min(100, progress).toFixed(1) + "%";
    pct.textContent = Math.floor(Math.min(100, progress)) + "%" + (bytesText ? "  ·  " + bytesText : "");
    status.textContent = labels[phase] + (phase === "ready" ? "" : ".".repeat(dots));
  }
  setInterval(function () { dots = (dots + 1) % 4; if (!done) render(); }, 500);

  function setProgress(p, ph) {
    lastActivity = Date.now();
    if (ph) phase = ph;
    if (p > progress) progress = p;
    render();
  }

  // --- ganchos ---------------------------------------------------------------
  window.otcLoading = {
    onStatus: function (text) {
      var m = /Downloading data\.\.\. \((\d+)\/(\d+)\)/.exec(text || "");
      if (m) {
        // O Emscripten ja' SOMA loaded/total de todos os pacotes (assets.data,
        // things.data, otclient.data), mas cada pacote entra na soma quando o
        // proprio download comeca: o total cresce em degraus e a razao cai. Guardar
        // o maior total visto evita a barra voltar ("baixou tudo e recomecou").
        var got = +m[1], total = Math.max(1, +m[2]);
        if (total > maxTotal) maxTotal = total;
        bytesText = (got / 1048576).toFixed(1) + " / " + (maxTotal / 1048576).toFixed(1) + " MB";
        // Safari conta `loaded` descomprimido contra `total` comprimido: a razao
        // passa de 1. Teto em 80 e, com tudo baixado, a fase vira "gravando no
        // cache" (o IndexedDB do --use-preload-cache e' o gargalo no iOS).
        if (got >= maxTotal) { bytesText = ""; setProgress(80, "cache"); }
        else { lastActivity = Date.now(); phase = "download"; progress = Math.max(progress, Math.min(80, 80 * (got / maxTotal))); render(); }
        return;
      }
      if (/Running\.\.\./.test(text)) setProgress(85, "init");
    },
    onRunDeps: function (left) { lastActivity = Date.now(); if (left === 0 && (phase === "download" || phase === "cache")) { bytesText = ""; setProgress(82, "init"); } },
    started: function () { setProgress(90, "modules"); },
    // o client (g_platform.webCall) pode sinalizar vida durante a carga dos modulos
    alive: function () { lastActivity = Date.now(); },
    // chamado pelo client (g_platform.webCall("loginReady") em EnterGame.show)
    loginReady: function () {
      console.log("otcLoading.loginReady");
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
  // --- relatorio de crash: erro fatal do runtime (abort/trap/excecao nao tratada)
  // vira um painel vermelho com a mensagem (da' para tirar print no celular) e
  // fica guardado no localStorage; na proxima carga a mensagem da ultima queda
  // aparece no rodape da tela de carregamento e no console.
  (function () {
    var KEY = "otc-last-crash";
    var shown = false;
    // ultimas linhas de erro/fatal do console (o "Uncaught unwind" e' so' o
    // exit() do runtime; a causa — um g_logger.fatal — sai no console antes)
    var recent = [];
    ["log", "error", "warn"].forEach(function (k) {
      var orig = console[k];
      console[k] = function () {
        try {
          var line = Array.prototype.map.call(arguments, function (a) { return typeof a === "string" ? a : (a && a.message) || String(a); }).join(" ");
          if (/fatal|error|exception|abort|unwind/i.test(line) && !/Unable to load texture|favicon|WEBPROBE/.test(line)) {
            recent.push(line.slice(0, 300)); if (recent.length > 8) recent.shift();
          }
        } catch (_) {}
        return orig.apply(console, arguments);
      };
    });
    // Pacotes pre-carregados ficam no IndexedDB (--use-preload-cache) e o loader
    // do Emscripten so' confere o uuid do pacote, nao o tamanho: um blob gravado
    // pela metade (iOS matou a aba no "Gravando no cache", 2026-09-06 03:20)
    // passa por valido e o primeiro arquivo lido vira lixo ("OTML error in
    // gamelib.otmod: indentation with tabs"). Apagar o banco forca o download.
    function wipeCache(cb) {
      var done = false;
      function finish() { if (!done) { done = true; cb(); } }
      // deleteDatabase fica BLOQUEADO enquanto a propria pagina tem o banco aberto
      // (o loader do Emscripten deixa aberto) e a versao anterior recarregava no
      // onblocked: a pagina nova reabria o blob podre antes da exclusao. Limpar os
      // object stores por transacao nao bloqueia; a exclusao fica so' de brinde.
      setTimeout(finish, 6000);
      try {
        var req = indexedDB.open("EM_PRELOAD_CACHE", 1);
        req.onsuccess = function () {
          var db = req.result;
          try {
            var names = Array.prototype.slice.call(db.objectStoreNames);
            if (!names.length) { db.close(); finish(); return; }
            var tx = db.transaction(names, "readwrite");
            names.forEach(function (n) { tx.objectStore(n).clear(); });
            tx.oncomplete = function () {
              db.close();
              try { indexedDB.deleteDatabase("EM_PRELOAD_CACHE"); } catch (_) {}
              finish();
            };
            tx.onerror = tx.onabort = function () { db.close(); finish(); };
          } catch (_) { try { db.close(); } catch (__) {} finish(); }
        };
        req.onerror = req.onblocked = finish;
      } catch (_) { finish(); }
    }
    function wipeAndReload() {
      try {
        var hist = JSON.parse(localStorage.getItem("otc-cache-wipes") || "[]");
        hist.push(Date.now());
        localStorage.setItem("otc-cache-wipes", JSON.stringify(hist.slice(-5)));
      } catch (_) {}
      wipeCache(function () { location.reload(); });
    }
    // no maximo 2 limpezas automaticas em 10 min: se a causa for outra, nao entra em loop
    function autoWipeAllowed() {
      try {
        var hist = JSON.parse(localStorage.getItem("otc-cache-wipes") || "[]");
        var now = Date.now();
        return hist.filter(function (t) { return now - t < 10 * 60 * 1000; }).length < 2;
      } catch (_) { return false; }
    }
    window.otcWipeCache = wipeAndReload;
    function panel(msg) {
      if (shown) return; shown = true;
      var el = document.createElement("div");
      el.id = "otc-crash";
      el.style.cssText = "position:fixed;left:0;right:0;bottom:0;z-index:40;background:rgba(80,0,0,.92);color:#ffd0d0;" +
        "font:12px monospace;padding:10px 12px;max-height:45%;overflow:auto;white-space:pre-wrap;border-top:2px solid #f08080";
      var text = document.createElement("div");
      text.textContent = "O jogo parou (" + new Date().toLocaleTimeString() + "):\n" + msg;
      var reload = document.createElement("div");
      reload.style.cssText = "margin-top:10px;padding:8px 0;color:#fff;font-weight:bold;cursor:pointer";
      reload.textContent = "[toque aqui para recarregar]";
      reload.addEventListener("click", function () { location.reload(); });
      var wipe = document.createElement("div");
      wipe.style.cssText = "padding:8px 0;color:#ffe08a;cursor:pointer";
      wipe.textContent = "[limpar o cache do jogo e recarregar (baixa tudo de novo)]";
      wipe.addEventListener("click", function (ev) { ev.stopPropagation(); wipeAndReload(); });
      el.appendChild(text); el.appendChild(reload); el.appendChild(wipe);
      document.body.appendChild(el);
    }
    function crash(msg) {
      msg = String(msg || "erro desconhecido").slice(0, 1500);
      if (/^Uncaught unwind$|^unwind$/.test(msg)) msg = "o runtime encerrou (exit) \u2014 veja a causa nas linhas abaixo";
      if (recent.length) msg += "\n--- ultimas mensagens de erro ---\n" + recent.join("\n");
      try { localStorage.setItem(KEY, JSON.stringify({ t: Date.now(), msg: msg, ua: navigator.userAgent })); } catch (_) {}
      console.error("[crash] " + msg);
      // assinatura de pacote corrompido no cache: limpa e recarrega sozinho, UMA vez
      // por aba (sessionStorage) para nao entrar em loop se a causa for outra
      if (autoWipeAllowed() && /Unable to discover module|OTML error|indentation with tabs|Unable to read package|Unable to load package/i.test(msg)) {
        if (document.body) panel("cache do jogo corrompido \u2014 limpando e recarregando...\n\n" + msg);
        wipeAndReload();
        return;
      }
      if (document.body) panel(msg); else document.addEventListener("DOMContentLoaded", function () { panel(msg); });
    }
    window.otcCrash = crash;
    window.addEventListener("error", function (ev) {
      var m = ev && (ev.message || (ev.error && ev.error.message));
      if (!m) return;
      // erros de recurso (img/script) chegam sem message; ignora ruido de rede
      if (/ResizeObserver|Script error\.?$/.test(m)) return;
      crash(m + (ev.error && ev.error.stack ? "\n" + String(ev.error.stack).slice(0, 600) : ""));
    });
    window.addEventListener("unhandledrejection", function (ev) {
      var r = ev && ev.reason;
      crash("unhandledrejection: " + (r && (r.stack || r.message) || r));
    });
    // NAO embrulhar Module.onAbort: o runtime (INCOMING_MODULE_JS_API) aborta na
    // largada se o campo existir vindo da pagina — foi o que derrubou o iPhone em
    // 2026-09-05 21:21. O abort chega como RuntimeError em window.onerror.
    // ultima queda (se houve): mostra no rodape e no console, depois limpa
    try {
      var last = localStorage.getItem(KEY);
      if (last) {
        localStorage.removeItem(KEY);
        var o = JSON.parse(last);
        var when = new Date(o.t).toLocaleString();
        console.warn("[crash] ultima sessao caiu em " + when + ": " + o.msg);
        var showLast = function () {
          if (!err) return;
          err.style.display = "block";
          err.style.color = "#e0a060";
          err.textContent = "Ultima sessao caiu em " + when + ":\n" + o.msg.slice(0, 300);
        };
        if (err) showLast(); else document.addEventListener("DOMContentLoaded", function () { setTimeout(showLast, 0); });
      }
    } catch (_) {}
  })();

  // --- celular em pe': o jogo e' feito para paisagem (so' ~200-440 px logicos de
  // largura em retrato). Em vez de layout vertical, um aviso por cima de tudo
  // (inclusive desta tela de carregamento) pedindo para virar o aparelho; some
  // sozinho ao girar. Vale em aparelho de toque ou com ?mobile (teste no PC);
  // ?mobile=0 desliga.
  (function () {
    var q = location.search;
    if (/[?&]mobile=0(&|$)/.test(q)) return;
    var touch = ("ontouchstart" in window) || (navigator.maxTouchPoints || 0) > 0;
    var forced = /[?&]mobile(=|&|$)/.test(q);
    var coarse = window.matchMedia && window.matchMedia("(pointer: coarse)").matches;
    if (!forced && !(touch && coarse)) return;
    var ov = document.createElement("div");
    ov.id = "otc-rotate";
    ov.innerHTML =
      '<style>' +
      '#otc-rotate{position:fixed;inset:0;z-index:30;display:none;flex-direction:column;align-items:center;justify-content:center;' +
      'background:radial-gradient(ellipse at 50% 40%,#1a1420 0%,#07060a 70%,#000 100%);color:#e8d9b0;text-align:center;' +
      'font-family:Georgia,"Times New Roman",serif;user-select:none;-webkit-user-select:none;padding:6vw}' +
      '#otc-rotate.on{display:flex}' +
      '#otc-rotate .phone{width:min(22vw,90px);height:min(38vw,156px);border:3px solid #f0c75e;border-radius:12px;position:relative;' +
      'box-shadow:0 0 18px rgba(240,199,94,.35);animation:otcRot 2.2s ease-in-out infinite}' +
      '#otc-rotate .phone:after{content:"";position:absolute;left:50%;bottom:6px;width:26%;height:4px;margin-left:-13%;border-radius:2px;background:#f0c75e}' +
      '@keyframes otcRot{0%,15%{transform:rotate(0)}55%,85%{transform:rotate(-90deg)}100%{transform:rotate(0)}}' +
      '#otc-rotate .t1{margin-top:5vh;font-size:min(6vw,26px);letter-spacing:.12em;color:#f0c75e;text-shadow:0 0 12px rgba(240,199,94,.45)}' +
      '#otc-rotate .t2{margin-top:1.2vh;font-size:min(3.8vw,15px);color:#9a8a6a;letter-spacing:.1em}' +
      '</style>' +
      '<div class="phone"></div>' +
      '<div class="t1">Vire o celular para a horizontal</div>' +
      '<div class="t2">Rotate your phone to landscape</div>';
    function portrait() { return window.innerHeight > window.innerWidth; }
    function update() { ov.classList.toggle("on", portrait()); }
    function attach() { if (!ov.parentNode) document.body.appendChild(ov); update(); }
    if (document.body) attach(); else document.addEventListener("DOMContentLoaded", attach);
    window.addEventListener("resize", update);
    window.addEventListener("orientationchange", function () { setTimeout(update, 150); });
    if (window.matchMedia) { try { window.matchMedia("(orientation: portrait)").addEventListener("change", update); } catch (_) {} }
  })();

  // rede de seguranca por INATIVIDADE (nao por tempo total: no celular os ~100 MB
  // levam mais de 90 s e a versao antiga acusava erro com o download ainda andando):
  // so' avisa se nada progredir por 120 s. A fase de modulos nao emite progresso,
  // entao o `started` tambem conta como atividade e o prazo dela e' o mesmo.
  var INACTIVITY_MS = 120000;
  setInterval(function () {
    if (done) return;
    var idle = Date.now() - lastActivity;
    if (idle > INACTIVITY_MS) {
      window.otcLoading.error("sem resposta ha " + Math.round(idle / 1000) + " s (fase: " + labels[phase] + "). Recarregue a pagina.");
    }
  }, 5000);
})();
