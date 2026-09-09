#!/bin/bash
# Sonda E2E da "Vendinha do ZE": loga ao lado do NPC (salao da guild), diz hi/trade,
# confere que a loja abre com os 895 itens (157 do Rashid + 738 do Yasir) e VENDE de
# verdade um item que o personagem carrega, conferindo o ouro antes/depois.
#   PROBE_ACCOUNT=@test3 bash tools/webclient/probe_ze_shop.sh "Knight 3"
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Knight 3"}; ACCOUNT=${PROBE_ACCOUNT:-@test3}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'
SCAN='(function(){var g=window.__game;if(!g)return "sem sessao";var p=g.player.position;var npcs=[];for(var dy=-6;dy<=6;dy++)for(var dx=-6;dx<=6;dx++){var t=g.map.getTile({x:p.x+dx,y:p.y+dy,z:p.z});if(t)t.things.forEach(function(th){if(th.name&&!th.isItem)npcs.push(th.name+"@"+dx+","+dy)})}return {pos:p.x+","+p.y+","+p.z,volta:npcs}})()'
HI='(function(){window.__game.talk(1,"hi");return "hi"})()'
TRADE='(function(){window.__game.talk(1,"trade");return "trade"})()'
STATE='(function(){var g=window.__game;var t=g.npcTrade;if(!t)return {loja:null,chat:g.chat.tab("server").lines.slice(-3).map(function(l){return l.text})};var g2=[];t.goods.forEach(function(v,k){g2.push([k,v])});return {npc:t.npcName,itens:t.items.length,primeiros:t.items.slice(0,2).map(function(i){return i.name+"="+i.sellPrice}),temRashid:t.items.some(function(i){return i.name==="magic plate armor"}),temYasir:t.items.some(function(i){return i.name==="dragon claw"}),vendaveis:g2.length,goods:g2.slice(0,8)}})()'
PICK='(function(){var g=window.__game;var t=g.npcTrade;if(!t)return "sem loja";var alvo=null;t.goods.forEach(function(qtd,id){if(alvo)return;var it=t.items.find(function(i){return i.itemId===id&&i.sellPrice>0});if(it)alvo={id:id,qtd:qtd,nome:it.name,preco:it.sellPrice}});window.__alvo=alvo;return alvo||"nada vendavel na mochila"})()'
GOLD='(function(){var g=window.__game;var t=g.npcTrade;var ouro=0;[3031,3035,3043].forEach(function(id){var n=t&&t.goods.get(id);if(n)ouro+=n*(id===3031?1:id===3035?100:10000)});return {ouroEmMoedas:ouro,cap:g.player.capacity}})()'
SELL='(function(){var a=window.__alvo;if(!a)return "sem alvo";window.__game.sellItem(a.id,0,1,true);return "vendendo 1x "+a.nome+" por "+a.preco})()'
AFTER='(function(){var g=window.__game;var t=g.npcTrade;var a=window.__alvo;var ouro=0;[3031,3035,3043].forEach(function(id){var n=t&&t.goods.get(id);if(n)ouro+=n*(id===3031?1:id===3035?100:10000)});return {alvo:a,restou:t?t.goods.get(a.id):null,ouroEmMoedas:ouro,chat:g.chat.tab("server").lines.slice(-3).map(function(l){return l.text}),tela:g.screen&&g.screen.messages?g.screen.messages.slice(-3).map(function(m){return m.text}):null}})()'
CLOSE='(function(){window.__game.closeNpcTrade();return {fechou:!window.__game.npcTrade}})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$SCAN@12;;$HI@13;;$TRADE@15;;$STATE@18;;$PICK@19;;$GOLD@20;;$SELL@21;;$AFTER@24;;$CLOSE@25;;$BYE@27" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 30 "$S/shot_ze.png" "$S/probe_ze.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]\|Ping\|-> 0x1d\|-> 0x1e" | cut -c1-1200
