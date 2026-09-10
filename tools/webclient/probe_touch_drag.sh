#!/bin/bash
# Sonda E2E do arrastar item NO TOQUE (celular). No iPhone o HTML5 DnD nao existe:
# segurar um item na mochila so' abria o menu do Safari e nada saia do lugar. Aqui o
# gesto proprio e' exercitado com TouchEvent de verdade:
#   1) segurar ~300 ms levanta o fantasma
#   2) arrastar ate' o centro do mapa e soltar poe o item no chao
#   3) segurar e soltar no lugar abre o menu do item ("Largar no chao"), que tambem larga
# Cada item largado e' recolhido de volta para a mochila no fim do passo.
#   bash tools/webclient/probe_touch_drag.sh ["Knight Noob 2"] [@test2]
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-touchdrag}"; mkdir -p "$S"
CHAR=${1:-"Knight Noob 2"}; ACCOUNT=${2:-${PROBE_ACCOUNT:-@test2}}
export PROBE_SIZE=${PROBE_SIZE:-900,420}
export PROBE_UA="Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado"})()'
ENTER='(function(){var li=[].slice.call(document.querySelectorAll("[data-testid=character-list] li button")).find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'

# gaveta MOCHILA aberta (no celular os slots so' existem com ela aberta)
BAG='(function(){var b=document.querySelector("[data-testid=tab-bag]");if(!b)return "sem aba mochila";b.click();return new Promise(function(r){setTimeout(function(){r({gaveta:!!document.querySelector("[data-testid=mobile-sheet]"),icones:document.querySelectorAll(".container .slot .item-icon").length})},400)})})()'

# helpers de toque + o gesto inteiro; guarda o resultado em window.__probe
GESTO='(function(){
  var g=window.__game, icons=[].slice.call(document.querySelectorAll(".container .slot .item-icon"));
  if(!icons.length) return "sem item na mochila";
  var el=icons[icons.length-1], c=g.containers.values().next().value, item=c.items[c.items.length-1];
  var r=el.getBoundingClientRect(), host=document.querySelector("[data-testid=map-host]").getBoundingClientRect();
  var from={x:r.left+r.width/2,y:r.top+r.height/2}, to={x:host.left+host.width/2,y:host.top+host.height/2};
  function send(type,x,y,ativo){var t=new Touch({identifier:1,target:el,clientX:x,clientY:y,pageX:x,pageY:y});var e=new TouchEvent(type,{bubbles:true,cancelable:true,touches:ativo?[t]:[],targetTouches:ativo?[t]:[],changedTouches:[t]});el.dispatchEvent(e);return e}
  window.__probe={id:item.id,count:item.count,antes:c.items.length,pos:g.player.visualPosition};
  send("touchstart",from.x,from.y,true);
  var cedo=!!document.querySelector(".drag-ghost");
  return new Promise(function(res){setTimeout(function(){
    var tarde=!!document.querySelector(".drag-ghost");
    var meio=send("touchmove",(from.x+to.x)/2,(from.y+to.y)/2,true);
    send("touchmove",to.x,to.y,true);
    var fantasmaNoAr=!!document.querySelector(".drag-ghost");
    send("touchend",to.x,to.y,false);
    setTimeout(function(){res({item:window.__probe.id,fantasmaCedo:cedo,fantasmaDepoisDeSegurar:tarde,fantasmaNoAr:fantasmaNoAr,fantasmaLimpo:!document.querySelector(".drag-ghost"),rolagemBloqueada:meio.defaultPrevented,menuAberto:!!document.querySelector("[data-testid=context-menu]")})},400)},320)})})()'

# o item tem que estar no chao, em volta do jogador, e ter saido da mochila
CHAO='(function(){var g=window.__game,p=g.player.visualPosition,alvo=window.__probe.id,onde=null;for(var dx=-1;dx<=1;dx++)for(var dy=-1;dy<=1;dy++){var t=g.map.getTile({x:p.x+dx,y:p.y+dy,z:p.z});if(!t)continue;t.things.forEach(function(th){if(th.isItem&&th.id===alvo)onde=(p.x+dx)+","+(p.y+dy)+","+p.z})}var c=g.containers.values().next().value;return {item:alvo,noChao:onde,mochilaAntes:window.__probe.antes,mochilaAgora:c.items.length,saiuDaMochila:c.items.length===window.__probe.antes-1}})()'
# devolve o item para a mochila (slot 0 do container 0)
VOLTA='(function(){var g=window.__game,p=g.player.visualPosition,alvo=window.__probe.id,achado=null;for(var dx=-1;dx<=1&&!achado;dx++)for(var dy=-1;dy<=1&&!achado;dy++){var t=g.map.getTile({x:p.x+dx,y:p.y+dy,z:p.z});if(!t)continue;t.things.forEach(function(th){if(th.isItem&&th.id===alvo&&!achado)achado=th})}if(!achado)return "nao achei no chao";g.move(achado,{x:65535,y:64,z:0},window.__probe.count);return "devolvido "+alvo})()'

# segurar e soltar no lugar: menu do item com o "Largar no chao"
MENU='(function(){
  var icons=[].slice.call(document.querySelectorAll(".container .slot .item-icon"));
  if(!icons.length) return "sem item na mochila";
  var g=window.__game, el=icons[icons.length-1], c=g.containers.values().next().value, item=c.items[c.items.length-1];
  var r=el.getBoundingClientRect(), x=r.left+r.width/2, y=r.top+r.height/2;
  function send(type,x,y,ativo){var t=new Touch({identifier:1,target:el,clientX:x,clientY:y,pageX:x,pageY:y});el.dispatchEvent(new TouchEvent(type,{bubbles:true,cancelable:true,touches:ativo?[t]:[],targetTouches:ativo?[t]:[],changedTouches:[t]}))}
  window.__probe={id:item.id,count:item.count,antes:c.items.length,pos:g.player.visualPosition};
  send("touchstart",x,y,true);
  return new Promise(function(res){setTimeout(function(){
    send("touchend",x+2,y+1,false);
    setTimeout(function(){var m=document.querySelector("[data-testid=context-menu]");res({item:window.__probe.id,menu:!!m,dentroDaTela:m?JSON.stringify([Math.round(m.getBoundingClientRect().right)<=window.innerWidth,Math.round(m.getBoundingClientRect().bottom)<=window.innerHeight]):null,opcoes:m?[].slice.call(m.querySelectorAll("button")).map(function(b){return b.textContent}):[]})},250)},320)})})()'
LARGAR='(function(){var b=[].slice.call(document.querySelectorAll("[data-testid=context-menu] button")).find(function(x){return x.textContent.indexOf("Largar no chao")>=0});if(!b)return "sem Largar no chao";b.click();return "cliquei em Largar no chao"})()'
BYE='(function(){if(window.__game)window.__game.disconnect();return "fim"})()'

PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$BAG@18;;$GESTO@20;;$CHAO@23;;$VOLTA@25;;$MENU@28;;$LARGAR@31;;$CHAO@34;;$VOLTA@36;;$BYE@38" \
  node "$(dirname "$0")/../web/headless_probe.mjs" "http://localhost:5173/?ui=mobile" 40 "$S/shot.png" "$S/probe.log" 2>&1 | grep "eval@\|screenshot" | cut -c1-700
