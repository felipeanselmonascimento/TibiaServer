#!/bin/bash
# Sonda E2E da opcao "Luz do mapa" (piso de luz ambiente, o minimumAmbientLight do
# OTClient). A tela do webclient escurece por DOIS motivos: o ciclo dia/noite do
# mundo (o servidor manda 250 de dia e 40 de noite) e o ANDAR — abaixo do nivel do
# mar o client joga a luz do mundo fora e trata caverna como noite fechada. O piso
# escolhido pelo jogador vale por cima dos dois.
#
# Para o efeito aparecer sem levar o personagem para uma caverna, a sonda finge
# NOITE mexendo em `__game.map.light` (so' no modelo do client, nada e' enviado) e
# le a camada de luz do renderer (`__renderer`, exposto em dev).
#   1) noite com "Escuro"       -> camada de luz VISIVEL
#   2) botao "Sempre claro"     -> camada some, valor salvo no browser
#   3) botao "Penumbra"         -> camada volta, com piso 0.6
#   4) volta para "Escuro"      -> igual ao comeco
#   bash tools/webclient/probe_ambient_light.sh ["Knight Noob 2"] [@test2]
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-ambient}"; mkdir -p "$S"
CHAR=${1:-"Knight Noob 2"}; ACCOUNT=${2:-${PROBE_ACCOUNT:-@test2}}
export PROBE_SIZE=${PROBE_SIZE:-900,420}
export PROBE_UA="Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado"})()'
ENTER='(function(){var li=[].slice.call(document.querySelectorAll("[data-testid=character-list] li button")).find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'

# noite fingida + gaveta "Mais" aberta + helpers
NOITE='(function(){
  var g=window.__game;
  g.map.light={intensity:40,color:215};
  window.__luz={
    estado:function(){var r=window.__renderer;return {piso:r.minAmbient,camada:!!(r.lightSprite&&r.lightSprite.visible),salvo:localStorage.getItem("elysera.options.ambient")}},
    escolhe:function(id){var b=document.querySelector("[data-testid=ambient-"+id+"]");if(!b)return false;b.click();return true},
    espera:function(ms,f){return new Promise(function(r){setTimeout(function(){r(f())},ms)})},
    passo:function(id){var t=window.__luz;if(id&&!t.escolhe(id))return Promise.resolve("sem botao "+id);return t.espera(500,function(){return t.estado()})}
  };
  var b=document.querySelector("[data-testid=tab-more]");if(!b)return "sem aba mais";b.click();
  return new Promise(function(r){setTimeout(function(){r({gaveta:!!document.querySelector("[data-testid=mobile-sheet]"),opcoes:!!document.querySelector("[data-testid=options-ambient]"),noite:g.map.light.intensity})},500)})})()'

ESCURO='window.__luz.passo(null).then(function(e){return {passo:"noite com Escuro",piso:e.piso,camadaDeLuz:e.camada,esperado:"camada visivel"}})'
CLARO='window.__luz.passo("claro").then(function(e){return {passo:"Sempre claro",piso:e.piso,camadaDeLuz:e.camada,salvo:e.salvo,clareou:e.camada===false&&e.piso===1}})'
PENUMBRA='window.__luz.passo("penumbra").then(function(e){return {passo:"Penumbra",piso:e.piso,camadaDeLuz:e.camada,salvo:e.salvo,meioTermo:e.camada===true&&e.piso===0.6}})'
VOLTA='window.__luz.passo("escuro").then(function(e){return {passo:"volta ao Escuro",piso:e.piso,camadaDeLuz:e.camada,salvo:e.salvo,voltou:e.camada===true&&e.piso===0}})'
BYE='(function(){if(window.__game)window.__game.disconnect();return "fim"})()'

PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$NOITE@18;;$ESCURO@20;;$CLARO@23;;$PENUMBRA@26;;$VOLTA@29;;$BYE@32" \
  node "$(dirname "$0")/../web/headless_probe.mjs" "http://localhost:5173/?ui=mobile" 34 "$S/shot.png" "$S/ambient.log" 2>&1 \
  | grep -v "vite\|DevTools\|favicon\|\[attach\]" | cut -c1-400
