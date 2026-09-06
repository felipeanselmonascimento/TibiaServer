// Teclado do celular para o client web (iOS/Android).
//
// O client desenha os campos de texto no canvas (WebGL): para o navegador nao
// existe <input> nenhum, entao o teclado virtual nunca sobe. Aqui um <input>
// REAL fica posicionado exatamente sobre o UITextEdit focado (o C++ manda
// posicao/tipo/texto via otcTextInput.show — uitextedit.cpp, EMSCRIPTEN): o toque
// cai no input de verdade (teclado nativo, autofill de senha) e o que e' digitado
// volta para o client por ccall("otc_web_text_set"). Enter/Escape/Tab sao
// reenviados como KeyboardEvent na window, que e' onde o BrowserWindow escuta.
//
// Carregado ANTES do otclient.js (tools/web/build_web.py injeta a tag), porque o
// listener de captura da window abaixo precisa ser registrado antes dos do
// emscripten: assim ele consegue engolir (stopImmediatePropagation) as teclas
// digitadas no input, senao cada letra entraria duas vezes (input + keypress).
(function () {
  var el = null;
  var syncing = false;
  var visible = false;

  function canvas() { return document.getElementById("canvas"); }

  var lastEnterAt = 0;
  function forwardKey(key, code, keyCode) {
    if (keyCode === 13) {
      // Enter chega por mais de um caminho no iOS (keydown do teclado virtual E o
      // submit do <form> pela tecla "ir"): um so' vale por vez
      var now = Date.now();
      if (now - lastEnterAt < 300) return;
      lastEnterAt = now;
    }
    console.log("otcTextInput.forwardKey " + key);
    var opts = { key: key, code: code, keyCode: keyCode, which: keyCode, charCode: keyCode === 13 ? 13 : 0, bubbles: true };
    window.dispatchEvent(new KeyboardEvent("keydown", opts));
    if (keyCode === 13) window.dispatchEvent(new KeyboardEvent("keypress", opts));
    window.dispatchEvent(new KeyboardEvent("keyup", opts));
  }

  function ensure() {
    if (el) return el;
    el = document.createElement("input");
    el.id = "otc-text-input";
    el.setAttribute("autocapitalize", "off");
    el.setAttribute("autocorrect", "off");
    el.setAttribute("spellcheck", "false");
    el.setAttribute("enterkeyhint", "go");
    // opacity ~0 e nao display:none: o iOS so' foca (e mostra teclado) elemento visivel.
    // font-size >= 16px evita o zoom automatico do Safari ao focar.
    el.style.cssText = "position:fixed;z-index:5;margin:0;padding:0;border:0;outline:0;" +
      "background:transparent;color:transparent;caret-color:transparent;opacity:0.02;" +
      "font-size:16px;display:none;-webkit-appearance:none;appearance:none;";
    el.addEventListener("input", function () {
      if (syncing) return;
      try { Module.ccall("otc_web_text_set", null, ["string"], [el.value]); } catch (e) { console.error("otc_web_text_set", e); }
    });
    el.addEventListener("keydown", function (ev) {
      if (ev.key === "Enter" || ev.keyCode === 13) { forwardKey("Enter", "Enter", 13); ev.preventDefault(); }
      else if (ev.key === "Escape") { forwardKey("Escape", "Escape", 27); ev.preventDefault(); }
      else if (ev.key === "Tab") { forwardKey("Tab", "Tab", 9); ev.preventDefault(); }
    });
    // a tecla "ir"/return do teclado do iPhone nem sempre vem como keydown Enter num
    // <input> solto; dentro de um <form> ela SEMPRE dispara submit
    el.addEventListener("keyup", function (ev) {
      if (ev.key === "Enter" || ev.keyCode === 13) { forwardKey("Enter", "Enter", 13); ev.preventDefault(); }
    });
    // o shell.html faz preventDefault() em todo touchstart/touchend do documento
    // (anti-scroll/zoom): isso cancelaria o toque no input e o iOS nao abriria o
    // teclado. Parar a propagacao aqui mantem o comportamento nativo do input.
    ["touchstart", "touchmove", "touchend", "mousedown", "mouseup", "click"].forEach(function (t) {
      el.addEventListener(t, function (ev) { ev.stopPropagation(); });
    });
    if (debug) {
      el.style.opacity = "1";
      el.style.background = "rgba(255,0,0,0.35)";
      el.style.border = "2px solid red";
      el.style.color = "#fff";
      el.style.caretColor = "#fff";
      el.addEventListener("focus", function () { hud("input FOCUS (teclado deve abrir)"); });
      el.addEventListener("blur", function () { hud("input blur"); });
    }
    var form = document.createElement("form");
    form.id = "otc-text-form";
    form.setAttribute("action", "#");
    form.style.cssText = "margin:0;padding:0;border:0";
    form.addEventListener("submit", function (ev) { ev.preventDefault(); forwardKey("Enter", "Enter", 13); });
    form.appendChild(el);
    document.body.appendChild(form);
    return el;
  }

  // iOS so' abre o teclado quando o focus() acontece DENTRO do handler do toque, na
  // thread principal. O foco vindo do Lua (thread do jogo) chega depois, fora do
  // gesto: a linha do chat ganha o cursor mas o teclado nao sobe — e o <input> por
  // cima dela tem ~9 px CSS de altura, o dedo cai no canvas ao lado. Toque que
  // termina no overlay visivel ou PERTO dele (14 px de folga) foca o input aqui
  // mesmo; se ja' estava focado sem teclado (foco do Lua), blur+focus dentro do
  // gesto forca o teclado. Em captura na window: roda antes do preventDefault do
  // shell (anti-scroll), que cancelaria o toque.
  window.addEventListener("touchend", function (ev) {
    if (!el || !visible) return;
    var t = ev.changedTouches && ev.changedTouches[0];
    if (!t) return;
    var r = el.getBoundingClientRect();
    // folga so' na VERTICAL (a linha do chat tem ~9 px CSS de altura): folga
    // horizontal alcancava a coluna USE/.../CHAT e o canto do joystick (x < 46),
    // e cada toque ali focava o input — teclado subindo, tela rolando, tudo
    // desalinhado ("ficou ruim de clicar")
    var slopY = 10;
    if (t.clientX < r.left || t.clientX > r.right || t.clientY < r.top - slopY || t.clientY > r.bottom + slopY) return;
    try {
      if (document.activeElement === el) el.blur();
      el.focus({ preventScroll: true });
    } catch (_) {}
    console.log("otcTextInput.focus via toque");
    hud("focus via toque");
  }, true);

  // Girar o celular: o iOS dispara o resize DURANTE a rotacao, com o tamanho CSS de
  // ANTES, e depois nao manda outro — o BrowserWindow (applyCanvasSize) media o canvas
  // errado, o backing store ficava no tamanho velho e a tela aparecia esticada/
  // embacada ate' girar de novo. Re-dispara resize (sintetico, marcado para nao
  // realimentar) depois que a rotacao assenta; o C++ re-mede e, se nada mudou, ignora.
  (function () {
    var pending = [];
    function replay() {
      pending.forEach(clearTimeout); pending = [];
      [200, 600, 1200].forEach(function (ms) {
        pending.push(setTimeout(function () {
          var ev = new Event("resize");
          ev.otcSynthetic = true;
          window.dispatchEvent(ev);
        }, ms));
      });
    }
    window.addEventListener("resize", function (ev) { if (!ev.otcSynthetic) replay(); });
    window.addEventListener("orientationchange", replay);
    if (window.visualViewport) window.visualViewport.addEventListener("resize", replay);
  })();

  // ?console na URL: espelha o console.log/error (g_logger do client) num painel na
  // tela — o unico jeito de ler o log do jogo no iPhone sem cabo/Mac.
  if (/[?&]console/.test(location.search)) {
    var box = document.createElement("div");
    box.style.cssText = "position:fixed;left:0;right:0;bottom:0;max-height:45%;overflow:hidden;z-index:8;" +
      "color:#9f9;background:rgba(0,0,0,.75);font:11px monospace;padding:3px;pointer-events:none;white-space:pre-wrap;";
    document.addEventListener("DOMContentLoaded", function () { document.body.appendChild(box); });
    var lines = [];
    var ansi = new RegExp("\\x1b\\[[0-9;]*m", "g");
    var noise = /status: Downloading|monitor run deps|UIGraph|login_screen\.ogg|anniversary/;
    function push(kind, args) {
      var msg = Array.prototype.map.call(args, function (a) { return typeof a === "string" ? a : (a && a.message) || JSON.stringify(a); }).join(" ");
      msg = msg.replace(ansi, "");
      if (noise.test(msg)) return;
      lines.push(kind + " " + msg.slice(0, 220));
      if (lines.length > 40) lines.shift();
      box.textContent = lines.join("\n");
    }
    ["log", "error", "warn"].forEach(function (k) {
      var orig = console[k];
      console[k] = function () { push(k === "log" ? "" : k.toUpperCase(), arguments); return orig.apply(console, arguments); };
    });
    window.addEventListener("error", function (ev) { push("EXC", [ev.message || String(ev)]); });
  }

  // ?kbdebug na URL: overlay pintado de vermelho + status na tela (sem console no iPhone)
  var debug = /kbdebug/.test(location.search);
  var hudEl = null;
  function hud(msg) {
    if (!debug) return;
    if (!hudEl) {
      hudEl = document.createElement("div");
      hudEl.style.cssText = "position:fixed;left:4px;bottom:4px;z-index:9;color:#0f0;background:rgba(0,0,0,.7);font:12px monospace;padding:4px;pointer-events:none;max-width:95vw;white-space:pre-wrap;";
      document.body.appendChild(hudEl);
    }
    var t = ((performance.now() / 1000) | 0) + "s ";
    hudEl.textContent = (hudEl.textContent + "\n" + t + msg).split("\n").slice(-8).join("\n");
  }
  if (debug) {
    document.addEventListener("touchstart", function (ev) {
      var t = ev.touches[0];
      hud("touch " + Math.round(t.clientX) + "," + Math.round(t.clientY) + " alvo=" + (ev.target.id || ev.target.tagName) + " overlay=" + (el && visible ? el.style.left + "," + el.style.top + " " + el.style.width + "x" + el.style.height : "nenhum"));
    }, true);
  }

  // teclas digitadas no input nao podem chegar ao BrowserWindow (escuta na window
  // em fase de captura): registrado aqui, antes do runtime, roda primeiro e engole.
  // (Enter/Escape/Tab sao tratados AQUI, antes do stopImmediatePropagation: em
  // captura na window ele impede que o evento chegue aos listeners do proprio
  // <input> — o handler de keydown do elemento nunca rodava e a tecla "ir"/Enter
  // do teclado do celular nao mandava a mensagem.)
  ["keydown", "keypress", "keyup"].forEach(function (type) {
    window.addEventListener(type, function (ev) {
      if (!el || ev.target !== el) return;
      if (type === "keydown") {
        if (ev.key === "Enter" || ev.keyCode === 13) { forwardKey("Enter", "Enter", 13); ev.preventDefault(); }
        else if (ev.key === "Escape") { forwardKey("Escape", "Escape", 27); ev.preventDefault(); }
        else if (ev.key === "Tab") { forwardKey("Tab", "Tab", 9); ev.preventDefault(); }
      }
      ev.stopImmediatePropagation();
    }, true);
  });

  window.otcTextInput = {
    // x,y,w,h em pixels do canvas (o BrowserWindow usa o tamanho CSS do canvas, 1:1)
    show: function (x, y, w, h, isPassword, text, scale) {
      scale = scale || 1; // px logicos do client -> px CSS
      if (window.otcTextInputDebug) console.log("otcTextInput.show", x, y, w, h, isPassword, JSON.stringify(text), "scale=" + scale.toFixed(4));
      hud("show " + x + "," + y + " " + w + "x" + h + (isPassword ? " senha" : "") + " scale=" + scale.toFixed(3) + " canvas=" + (canvas() ? Math.round(canvas().getBoundingClientRect().width) + "x" + Math.round(canvas().getBoundingClientRect().height) : "?"));
      var e = ensure();
      var r = canvas() ? canvas().getBoundingClientRect() : { left: 0, top: 0 };
      // no celular o campo pode ter ~9 px CSS (linha do chat): o dedo nao acerta o
      // <input>, cai no canvas ao lado e o teclado nao sobe. Alvo minimo de 44 px,
      // crescendo para CIMA (a base continua na linha); o input e' invisivel, entao o
      // tamanho so' importa para o toque.
      var cssH = Math.max(h * scale, 1);
      var minH = /Mobi|Android|iPhone|iPad/.test(navigator.userAgent) ? 44 : 1;
      var extra = Math.max(0, minH - cssH);
      e.style.left = (r.left + x * scale) + "px";
      e.style.top = (r.top + y * scale - extra) + "px";
      e.style.width = Math.max(w * scale, 1) + "px";
      e.style.height = (cssH + extra) + "px";
      var type = isPassword ? "password" : "text";
      if (e.type !== type) e.type = type;
      e.setAttribute("autocomplete", isPassword ? "current-password" : "off");
      if (e.value !== text) { syncing = true; e.value = text; syncing = false; }
      if (!visible) {
        e.style.display = "block";
        visible = true;
        // fora de um gesto o iOS pode nao abrir o teclado; ai o proximo toque, que
        // ja cai no input, abre. Dentro da janela de ativacao recente costuma abrir.
        try { e.focus({ preventScroll: true }); } catch (_) {}
      }
    },
    hide: function (reason) {
      if (window.otcTextInputDebug) console.log("otcTextInput.hide", visible, reason || "");
      hud("hide (visivel=" + visible + ") " + (reason || ""));
      if (!el || !visible) return;
      visible = false;
      el.style.display = "none";
      if (document.activeElement === el) el.blur();
    }
  };
})();

// --- abrir link (Google login, Create account, Forgot password): o client chama
// g_platform.openUrl -> aqui. window.open fora do gesto do usuario e' bloqueado
// (iOS sempre; Chrome as vezes): nesse caso um botao na pagina, que o toque abre.
window.otcOpenUrl = function (url) {
  var w = null;
  try { w = window.open(url, "_blank", "noopener"); } catch (_) {}
  if (w) return;
  var old = document.getElementById("otc-open-url");
  if (old) old.remove();
  var box = document.createElement("div");
  box.id = "otc-open-url";
  box.style.cssText = "position:fixed;left:50%;top:50%;transform:translate(-50%,-50%);z-index:35;" +
    "background:rgba(10,8,14,.96);border:2px solid #f0c75e;border-radius:12px;padding:18px 22px;color:#e8d9b0;" +
    "font-family:Georgia,serif;text-align:center;max-width:86vw;box-shadow:0 0 24px rgba(240,199,94,.35)";
  var host = "";
  try { host = new URL(url).host; } catch (_) { host = url; }
  box.innerHTML =
    '<div style="font-size:15px;margin-bottom:12px;letter-spacing:.06em">Abrir <b>' + host + '</b> em outra aba?</div>' +
    '<a id="otc-open-url-go" href="' + url.replace(/"/g, "&quot;") + '" target="_blank" rel="noopener" ' +
    'style="display:inline-block;background:#d99a1e;color:#1a0f00;font-weight:bold;padding:12px 26px;border-radius:8px;text-decoration:none;font-size:16px;margin-right:10px">ABRIR</a>' +
    '<a id="otc-open-url-no" href="#" style="display:inline-block;color:#9a8a6a;padding:12px 10px;text-decoration:none;font-size:14px">cancelar</a>';
  document.body.appendChild(box);
  var close = function () { if (box.parentNode) box.parentNode.removeChild(box); };
  document.getElementById("otc-open-url-go").addEventListener("click", function () { setTimeout(close, 300); });
  document.getElementById("otc-open-url-no").addEventListener("click", function (ev) { ev.preventDefault(); close(); });
  // o toque no botao nao pode cair no preventDefault do shell (touchstart/touchend)
  ["touchstart", "touchmove", "touchend", "mousedown", "mouseup", "click"].forEach(function (t) {
    box.addEventListener(t, function (ev) { ev.stopPropagation(); });
  });
};
