#!/bin/bash
# Sonda E2E do M3 (janela de outfit): login, pede a janela (0xD2), confere o 0xC8 parseado e
# a janela no DOM, troca a cor da cabeca pelo clique na paleta + OK (0xD3), confere o eco
# do servidor (0x8E) no outfit do jogador, restaura o outfit original e grava os payloads
# do 0xC8 em base64 (fixture).
#   bash tools/webclient/probe_m3_outfit.sh ["Knight 2"]
# Saida: $PROBE_OUT/probe_m3.log + shot_m3.png (padrao $TEMP/elysera-webclient-probe)
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Knight 2"}; ACCOUNT=${PROBE_ACCOUNT:-@test2}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();var t=setInterval(function(){if(window.__game){window.__game.recordPayloads=true;clearInterval(t)}},5);r("entrou com '"$CHAR"'")},200)})})()'
TRACE='(function(){var g=window.__game;if(!g)return "sem sessao";g.traceOpcodes=true;return "trace on"})()'
REQ='(function(){var g=window.__game;window.__orig=JSON.parse(JSON.stringify(g.player.outfit));document.querySelector("[data-testid=outfit-button]").click();return "requestOutfit; outfit atual "+JSON.stringify(window.__orig)})()'
STATE='(function(){var g=window.__game;var w=g.outfitWindow;if(!w)return "SEM outfitWindow";return {dom:!!document.querySelector("[data-testid=outfit-window]"),name:(document.querySelector("[data-testid=outfit-name]")||{}).textContent,current:w.current,outfits:w.outfits.length,store:w.outfits.filter(function(o){return o.mode===1}).length,mounts:w.mounts.length,familiars:w.familiars.length,mounted:w.mounted,wings:w.wings.length,auras:w.auras.length,effects:w.effects.length,shaders:w.shaders.length,first:w.outfits.slice(0,3).map(function(o){return o.name+"/"+o.addons}),preview:(function(){var c=document.querySelector("[data-testid=outfit-preview]");if(!c)return null;var d=c.getContext("2d").getImageData(0,0,c.width,c.height).data;var n=0;for(var i=3;i<d.length;i+=4)if(d[i])n++;return n+" px opacos"})()}})()'
PICK='(function(){var head=document.querySelectorAll("[data-testid=outfit-colors] button")[100];head.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=outfit-ok]").click();r("cor 100 na cabeca + OK")},100)})})()'
CHECK='(function(){var g=window.__game;return {closed:!g.outfitWindow&&!document.querySelector("[data-testid=outfit-window]"),outfit:g.player.outfit,ok:g.player.outfit.head===100,server:g.chat.tab("server").lines.slice(-3).map(function(l){return l.text})}})()'
# o servidor leva ~2 s para responder o 0xD2 (7 KB): espera a janela chegar antes de mandar o 0xD3 de volta
RESTORE='(function(){var g=window.__game;var o=window.__orig;g.requestOutfit();return new Promise(function(r){var n=0;var t=setInterval(function(){n++;var w=g.outfitWindow;if(w||n>40){clearInterval(t);g.changeOutfit(o,!!(w&&w.mounted));r((w?"restaurado ":"SEM janela; restaurado as cegas ")+JSON.stringify(o))}},100)})})()'
VERIFY='(function(){var g=window.__game;return {restored:g.player.outfit.head===window.__orig.head&&g.player.outfit.lookType===window.__orig.lookType,outfit:g.player.outfit}})()'
DUMP='(function(){var g=window.__game;return g.recordedPayloads.filter(function(p){return p[0]===0xc8}).map(function(p){var s="";for(var i=0;i<p.length;i++)s+=String.fromCharCode(p[i]);return btoa(s)})})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$TRACE@11;;$REQ@12;;$STATE@17;;$PICK@18;;$CHECK@21;;$RESTORE@22;;$VERIFY@28;;$DUMP@29;;$BYE@31" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 33 "$S/shot_m3.png" "$S/probe_m3.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]\|Ping\|-> 0x1d\|-> 0x1e" | cut -c1-600
