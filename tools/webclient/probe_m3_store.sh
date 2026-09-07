#!/bin/bash
# Sonda E2E do M3 (loja): login, abre a loja (0xFA -> 0xFB categorias + 0xFC Home), abre a 1a
# categoria com ofertas, busca "boost", abre o historico e fecha. NAO compra nada. Grava os
# payloads 0xFB/0xFC/0xFD em base64 (fixture).
#   PROBE_ACCOUNT=@test3 bash tools/webclient/probe_m3_store.sh "Knight 3"
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Knight 3"}; ACCOUNT=${PROBE_ACCOUNT:-@test3}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();var t=setInterval(function(){if(window.__game){window.__game.recordPayloads=true;clearInterval(t)}},5);r("entrou com '"$CHAR"'")},200)})})()'
TRACE='(function(){var g=window.__game;if(!g)return "sem sessao";g.traceOpcodes=true;return "trace on; imagesUrl="+g.store.imagesUrl+" packet="+g.store.coinsPacketSize})()'
OPEN='(function(){document.querySelector("[data-testid=store-button]").click();return "openStore"})()'
STATE='(function(){var g=window.__game;var s=g.store;return {open:s.open,dom:!!document.querySelector("[data-testid=store-window]"),categories:s.categories.length,roots:s.roots().map(function(c){return c.name}),page:s.page&&{name:s.page.name,offers:s.page.offers.length,banners:s.page.banners.length,first:s.page.offers.slice(0,3).map(function(o){return o.name+" "+o.show+" "+(o.icon||o.itemId||o.outfitId||o.mountId)+" "+o.subOffers.map(function(x){return x.price}).join("/")})},coins:[s.coins,s.transferableCoins],domOffers:document.querySelectorAll("[data-testid=store-offer]").length,imgs:[...document.querySelectorAll("[data-testid=store-window] img")].slice(0,3).map(function(i){return i.src})}})()'
CAT='(function(){var g=window.__game;var c=g.store.roots().find(function(c){return c.name!=="Home"});g.storeCategory(c.name);return "categoria "+c.name})()'
CATSTATE='(function(){var s=window.__game.store;return {page:s.page&&s.page.name,offers:s.page&&s.page.offers.length,reasons:s.page&&s.page.disableReasons,first:s.page&&s.page.offers.slice(0,4).map(function(o){return o.name+" show"+o.show+" "+o.subOffers.map(function(x){return x.price+(x.disabled?"(off)":"")+(x.state?" s"+x.state:"")}).join("/")}),domOffers:document.querySelectorAll("[data-testid=store-offer]").length}})()'
SEARCH='(function(){window.__game.storeSearch("boost");return "search boost"})()'
SEARCHSTATE='(function(){var s=window.__game.store;return {page:s.page&&s.page.name,offers:s.page&&s.page.offers.length,tooMany:s.page&&s.page.tooManyResults,error:s.lastError}})()'
HIST='(function(){window.__game.storeHistory(1);return "historico"})()'
HISTSTATE='(function(){var s=window.__game.store;return {history:s.history,error:s.lastError}})()'
CLOSE='(function(){window.__game.closeStore();return "close"})()'
DUMP='(function(){var g=window.__game;return g.recordedPayloads.filter(function(p){return p[0]===0xfb||p[0]===0xfc||p[0]===0xfd||p[0]===0xdf||p[0]===0xf2}).map(function(p){var s="";for(var i=0;i<p.length;i++)s+=String.fromCharCode(p[i]);return btoa(s)})})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$TRACE@11;;$OPEN@12;;$STATE@16;;$CAT@17;;$CATSTATE@21;;$SEARCH@22;;$SEARCHSTATE@26;;$HIST@27;;$HISTSTATE@31;;$DUMP@32;;$CLOSE@33;;$BYE@35" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 37 "$S/shot_m3s.png" "$S/probe_m3s.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]\|Ping\|-> 0x1d\|-> 0x1e" | cut -c1-900
