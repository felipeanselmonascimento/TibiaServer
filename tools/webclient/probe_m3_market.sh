#!/bin/bash
# Sonda E2E do M3 (market): login no depot de Thais, USA o objeto de market vizinho (0xF6 de
# volta), navega um item (0xF5 -> 0xF9 + 0xF8), abre "minhas ofertas" e historico, e sai
# (0xF4 -> 0xF7). Nao cria oferta (custa taxa e muda o banco). Grava os payloads em base64.
#   PROBE_ACCOUNT=@test3 bash tools/webclient/probe_m3_market.sh "Knight 3"
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Knight 3"}; ACCOUNT=${PROBE_ACCOUNT:-@test3}; ITEM=${PROBE_MARKET_ITEM:-3492}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();var t=setInterval(function(){if(window.__game){window.__game.recordPayloads=true;clearInterval(t)}},5);r("entrou com '"$CHAR"'")},200)})})()'
TRACE='(function(){var g=window.__game;if(!g)return "sem sessao";g.traceOpcodes=true;var p=g.player.position;var found=[];for(var dy=-3;dy<=3;dy++)for(var dx=-3;dx<=3;dx++){var t=g.map.getTile({x:p.x+dx,y:p.y+dy,z:p.z});if(t)t.things.forEach(function(th){if(th.isItem&&th.id===12903)found.push(dx+","+dy)})}return "trace on; markets a ate 3 sqm: "+JSON.stringify(found)+" pos "+p.x+","+p.y+","+p.z})()'
OPEN='(function(){var ok=window.__game.openMarket();return "openMarket -> "+ok})()'
STATE='(function(){var g=window.__game;var m=g.market;return {open:m.open,dom:!!document.querySelector("[data-testid=market-window]"),offers:m.offersCount,depot:m.depotItems.length,depotFirst:m.depotItems.slice(0,3),items:document.querySelectorAll("[data-testid=market-items] li").length,status:g.chat.tab("server").lines.slice(-2).map(function(l){return l.text})}})()'
BROWSE='(function(){window.__game.marketBrowseItem('"$ITEM"');return "browse '"$ITEM"'"})()'
OFFERS='(function(){var g=window.__game;var m=g.market;return {browsing:m.browsing,buy:m.buyOffers.length,sell:m.sellOffers.length,first:m.sellOffers.slice(0,2).map(function(o){return o.playerName+" "+o.amount+"x"+o.price}),detail:m.detail&&{item:m.detail.itemId,desc:m.detail.descriptions,buyStats:m.detail.buyStats.length,sellStats:m.detail.sellStats.length}}})()'
OWN='(function(){var g=window.__game;g.marketBrowseOwn();return new Promise(function(r){setTimeout(function(){g.marketBrowseHistory();r("own + history pedidos")},800)})})()'
OWNSTATE='(function(){var m=window.__game.market;return {own:m.ownOffers.length,history:m.history.length,historyFirst:m.history.slice(0,2)}})()'
LEAVE='(function(){window.__game.leaveMarket();return "leave"})()'
AFTER='(function(){var g=window.__game;return {open:g.market.open,dom:!!document.querySelector("[data-testid=market-window]")}})()'
DUMP='(function(){var g=window.__game;return g.recordedPayloads.filter(function(p){return p[0]>=0xf6&&p[0]<=0xf9}).map(function(p){var s="";for(var i=0;i<p.length;i++)s+=String.fromCharCode(p[i]);return btoa(s)})})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$TRACE@11;;$OPEN@12;;$BROWSE@14;;$STATE@18;;$OFFERS@19;;$OWN@20;;$OWNSTATE@25;;$LEAVE@26;;$AFTER@29;;$DUMP@30;;$BYE@32" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 34 "$S/shot_m3m.png" "$S/probe_m3m.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]\|Ping\|-> 0x1d\|-> 0x1e" | cut -c1-900
