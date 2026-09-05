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

  function forwardKey(key, code, keyCode) {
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
      if (ev.key === "Enter") { forwardKey("Enter", "Enter", 13); ev.preventDefault(); }
      else if (ev.key === "Escape") { forwardKey("Escape", "Escape", 27); ev.preventDefault(); }
      else if (ev.key === "Tab") { forwardKey("Tab", "Tab", 9); ev.preventDefault(); }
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
    document.body.appendChild(el);
    return el;
  }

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
  ["keydown", "keypress", "keyup"].forEach(function (type) {
    window.addEventListener(type, function (ev) {
      if (el && ev.target === el) ev.stopImmediatePropagation();
    }, true);
  });

  window.otcTextInput = {
    // x,y,w,h em pixels do canvas (o BrowserWindow usa o tamanho CSS do canvas, 1:1)
    show: function (x, y, w, h, isPassword, text, scale) {
      scale = scale || 1; // px logicos do client -> px CSS
      if (window.otcTextInputDebug) console.log("otcTextInput.show", x, y, w, h, isPassword, JSON.stringify(text));
      hud("show " + x + "," + y + " " + w + "x" + h + (isPassword ? " senha" : "") + " canvas=" + (canvas() ? Math.round(canvas().getBoundingClientRect().width) + "x" + Math.round(canvas().getBoundingClientRect().height) : "?"));
      var e = ensure();
      var r = canvas() ? canvas().getBoundingClientRect() : { left: 0, top: 0 };
      e.style.left = (r.left + x * scale) + "px";
      e.style.top = (r.top + y * scale) + "px";
      e.style.width = Math.max(w * scale, 1) + "px";
      e.style.height = Math.max(h * scale, 1) + "px";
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
    hide: function () {
      if (window.otcTextInputDebug) console.log("otcTextInput.hide", visible);
      hud("hide (visivel=" + visible + ")");
      if (!el || !visible) return;
      visible = false;
      el.style.display = "none";
      if (document.activeElement === el) el.blur();
    }
  };
})();
