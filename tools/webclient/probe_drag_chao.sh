#!/bin/bash
# Arrastar item do CHAO (mouse e toque) e a garrinha no cursor.
#   1. larga o elmo no tile do jogador
#   2. arrasta do mapa ate' o slot da cabeca com MOUSE -> volta para o inventario
#   3. larga de novo e repete com TOQUE (segurar 220 ms e arrastar)
# Confere em cada passo que o fantasma sobe, que o <body> ganha a classe do cursor e
# que o item realmente mudou de lugar no modelo.
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Knight 4"}; ACCOUNT=${PROBE_ACCOUNT:-@test4}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login";})()'
ENTER='(function(){var li=[].slice.call(document.querySelectorAll("[data-testid=character-list] li button")).filter(function(l){return l.textContent.indexOf("'"$CHAR"'")===0})[0];if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou")},200)})})()'
ABA='(function(){var t=[].slice.call(document.querySelectorAll("button")).filter(function(b){return b.textContent==="Mochila"})[0];if(t)t.click();return "aba mochila"})()'
LARGA='(function(){var g=window.__game;var it=g.player.inventory[1];if(!it)return "slot da cabeca vazio";g.move(it,g.player.position,1);return "larguei "+it.type.name+" no chao"})()'
MOUSE='(function(){
  var host=document.querySelector("[data-testid=map-host]");var r=host.getBoundingClientRect();
  var de={x:Math.round(r.left+r.width/2),y:Math.round(r.top+r.height/2)};
  var slot=document.querySelector("[data-testid=inventory] .slot[data-slot=\"1\"]");
  if(!slot)return "sem slot de cabeca";
  var d=slot.getBoundingClientRect();var para={x:Math.round(d.left+d.width/2),y:Math.round(d.top+d.height/2)};
  function ev(tipo,x,y,em){em.dispatchEvent(new MouseEvent(tipo,{bubbles:true,cancelable:true,clientX:x,clientY:y,button:0}));}
  ev("mousedown",de.x,de.y,host); ev("mousemove",de.x+20,de.y+15,document);
  var meio={garrinha:document.body.classList.contains("arrastando-item"),fantasma:!!document.querySelector(".drag-ghost"),cursor:getComputedStyle(document.body).cursor.slice(0,40)};
  ev("mousemove",para.x,para.y,document); ev("mouseup",para.x,para.y,document);
  return {durante:meio, limpou:!document.querySelector(".drag-ghost")&&!document.body.classList.contains("arrastando-item")};
})()'
CONFERE='(function(){var g=window.__game;var t=g.map.getTile(g.player.position);var top=t&&t.topMoveThing;return {slot1:(g.player.inventory[1]||{type:{}}).type.name||"vazio", noChao:(top&&top.isItem?top.type.name:"nada")}})()'
TOQUE='(function(){
  var host=document.querySelector("[data-testid=map-host]");var r=host.getBoundingClientRect();
  var de={x:Math.round(r.left+r.width/2),y:Math.round(r.top+r.height/2)};
  var slot=document.querySelector("[data-testid=inventory] .slot[data-slot=\"1\"]");
  var d=slot.getBoundingClientRect();var para={x:Math.round(d.left+d.width/2),y:Math.round(d.top+d.height/2)};
  function t1(x,y){return new Touch({identifier:1,target:host,clientX:x,clientY:y});}
  function ev(tipo,x,y,em){var t=t1(x,y);em.dispatchEvent(new TouchEvent(tipo,{bubbles:true,cancelable:true,touches:tipo==="touchend"?[]:[t],targetTouches:tipo==="touchend"?[]:[t],changedTouches:[t]}));}
  ev("touchstart",de.x,de.y,host);
  return new Promise(function(fim){setTimeout(function(){
    var levantou={garrinha:document.body.classList.contains("arrastando-item"),fantasma:!!document.querySelector(".drag-ghost")};
    ev("touchmove",para.x,para.y,document);
    setTimeout(function(){ev("touchend",para.x,para.y,document);fim({depoisDoHold:levantou, limpou:!document.querySelector(".drag-ghost")});},60);
  },320)});
})()'
BYE='(function(){if(window.__game)window.__game.disconnect();return "logout"})()'
PROBE_EVALS="$LOGIN@4;;$ENTER@10;;$ABA@21;;$LARGA@24;;$MOUSE@27;;$CONFERE@31;;$LARGA@33;;$TOQUE@36;;$CONFERE@41;;$BYE@44" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 43 "$S/shot_drag_chao.png" "$S/probe_drag_chao.log" 2>&1 | grep -E "eval@(24|27|31|33|36|41)"
