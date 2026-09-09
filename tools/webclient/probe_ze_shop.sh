#!/bin/bash
# Sonda E2E da "Vendinha do ZE" (NPC do salao da guild, 32187,32311,6).
# Confere que a loja abre com os 895 itens de compra (157 herdados do Rashid +
# 738 do Yasir) e que o jogador VENDE de verdade, conferindo a mensagem do
# servidor. Vende o que estiver na mochila e couber na lista.
#
# ARMADILHA: o 0xB8 (player goods) chega vários segundos depois da venda; ler o
# goods logo apos o sellItem faz parecer que a venda falhou. Quem manda e' a
# mensagem "Sold Nx <item> for N gold." do 0xB4 — por isso os 4 s entre acao e
# leitura aqui.
#
# Pre-requisito: o personagem tem de estar ao lado do NPC e carregar algum item
# da lista (no banco: update players set posx=32187,posy=32309,posz=6 ...).
#   PROBE_ACCOUNT=@test3 bash tools/webclient/probe_ze_shop.sh "Knight 3"
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Knight 3"}; ACCOUNT=${PROBE_ACCOUNT:-@test3}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'
SCAN='(function(){var g=window.__game;if(!g)return "sem sessao";var p=g.player.position;var v=[];for(var dy=-6;dy<=6;dy++)for(var dx=-6;dx<=6;dx++){var t=g.map.getTile({x:p.x+dx,y:p.y+dy,z:p.z});if(t)t.things.forEach(function(th){if(th.name&&!th.isItem&&th.name.indexOf("ZE")>=0)v.push(th.name+"@"+dx+","+dy)})}return {pos:p.x+","+p.y+","+p.z,npc:v.length?v:"NPC FORA DE ALCANCE"}})()'
HI='(function(){window.__game.talk(1,"hi");return "hi"})()'
TRADE='(function(){window.__game.talkToNpc("trade");return "trade"})()'
SHOP='(function(){var g=window.__game;var t=g.npcTrade;if(!t)return {ERRO:"a loja nao abriu"};var v=[];t.goods.forEach(function(q,id){v.push([id,q])});window.__vend=v.map(function(p){var it=t.items.find(function(i){return i.itemId===p[0]});return {id:p[0],qtd:p[1],nome:it&&it.name,preco:it&&it.sellPrice}}).filter(function(x){return x.preco>0});return {npc:t.npcName,itens:t.items.length,esperado:895,daListaDoRashid:t.items.some(function(i){return i.name==="magic plate armor"}),daListaDoYasir:t.items.some(function(i){return i.name==="bat wing"}),podeVender:window.__vend}})()'
SELL1='(function(){var a=(window.__vend||[])[0];if(!a)return "nada vendavel na mochila";window.__a1=a;window.__game.sellItem(a.id,1,1,true);return "vende 1x "+a.nome+" (esperado "+a.preco+" gold)"})()'
CHECK1='(function(){var a=window.__a1;var l=document.body.innerText.split("\n").filter(function(x){return /^Sold /.test(x)});return {vendeu:a?l.some(function(x){return x.indexOf(a.nome)>=0}):null,mensagens:l.slice(-3)}})()'
SELL2='(function(){var a=(window.__vend||[])[1];if(!a)return "so tinha um item vendavel";window.__a2=a;window.__game.sellItem(a.id,1,1,true);return "vende 1x "+a.nome+" (esperado "+a.preco+" gold)"})()'
CHECK2='(function(){var g=window.__game;var a=window.__a2;var l=document.body.innerText.split("\n").filter(function(x){return /^Sold /.test(x)});var v=[];g.npcTrade.goods.forEach(function(q,id){v.push([id,q])});return {vendeu:a?l.some(function(x){return x.indexOf(a.nome)>=0}):null,mensagens:l.slice(-3),goodsAgora:v}})()'
CLOSE='(function(){window.__game.closeNpcTrade();return {fechou:!window.__game.npcTrade}})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$SCAN@12;;$HI@13;;$TRADE@15;;$SHOP@18;;$SELL1@19;;$CHECK1@24;;$SELL2@25;;$CHECK2@30;;$CLOSE@31;;$BYE@33" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 36 "$S/shot_ze.png" "$S/probe_ze.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]\|Ping\|console.debug\|console.info" | cut -c1-1200
