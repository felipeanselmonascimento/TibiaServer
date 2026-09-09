#!/bin/bash
# Sonda E2E da "Vendinha do ZE": loga ao lado do NPC (salao da guild), pede trade,
# confere que a loja abre com os 895 itens (157 herdados do Rashid + 738 do Yasir) e
# VENDE de verdade um item de cada lista, conferindo o saldo de ouro antes/depois.
# O personagem precisa estar ao lado do NPC (32187,32311,6) e carregar os itens.
#   PROBE_ACCOUNT=@test3 bash tools/webclient/probe_ze_shop.sh "Knight 3"
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Knight 3"}; ACCOUNT=${PROBE_ACCOUNT:-@test3}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'
SCAN='(function(){var g=window.__game;if(!g)return "sem sessao";var p=g.player.position;var v=[];for(var dy=-6;dy<=6;dy++)for(var dx=-6;dx<=6;dx++){var t=g.map.getTile({x:p.x+dx,y:p.y+dy,z:p.z});if(t)t.things.forEach(function(th){if(th.name&&!th.isItem&&th.name.indexOf("ZE")>=0)v.push(th.name+"@"+dx+","+dy)})}return {pos:p.x+","+p.y+","+p.z,npc:v}})()'
HI='(function(){window.__game.talk(1,"hi");return "hi"})()'
TRADE='(function(){window.__game.talkToNpc("trade");return "trade"})()'
SHOP='(function(){var g=window.__game;var t=g.npcTrade;if(!t)return {loja:null,erro:"nao abriu"};var v=[];t.goods.forEach(function(q,id){v.push([id,q])});return {npc:t.npcName,itens:t.items.length,rashid:t.items.some(function(i){return i.name==="magic plate armor"}),yasir:t.items.some(function(i){return i.name==="bat wing"}),vendaveis:v,ouro:g.player.resources.get(0)}})()'
SELL1='(function(){window.__game.sellItem(3441,0,1,true);return "vende bone shield (Rashid, 80)"})()'
SELL2='(function(){window.__game.sellItem(5894,0,1,true);return "vende bat wing (Yasir, 50)"})()'
SELL3='(function(){window.__game.sellItem(10296,0,1,true);return "vende acorn (Yasir, 10)"})()'
AFTER='(function(){var g=window.__game;var t=g.npcTrade;var v=[];if(t)t.goods.forEach(function(q,id){v.push([id,q])});return {ouro:g.player.resources.get(0),sobrou:v,chat:g.chat.tab("default").lines.slice(-4).map(function(l){return l.text})}})()'
CLOSE='(function(){window.__game.closeNpcTrade();return {fechou:!window.__game.npcTrade}})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$SCAN@12;;$HI@13;;$TRADE@15;;$SHOP@18;;$SELL1@19;;$SELL2@21;;$SELL3@23;;$AFTER@26;;$CLOSE@27;;$BYE@29" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 32 "$S/shot_ze.png" "$S/probe_ze.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]\|Ping\|console.debug" | cut -c1-1200
