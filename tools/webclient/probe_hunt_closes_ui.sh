#!/bin/bash
# Sonda E2E: ao CHEGAR na hunt o webclient tira as janelas da frente. O autopilot
# prepara uma copia da area ("preparando a hunt 40%") e so' entao teleporta o
# personagem para dentro, ja' no meio dos bichos — quem ligou a hunt pela janela
# Hunts caia lutando atras dela. A regra do client: fase de preparo -> "hunt"
# fecha gaveta, janela Hunts, Helper e menu.
#
# A sonda liga a hunt PELO BOTAO da janela (como o jogador faz), guarda o estado da
# tela no instante da chegada e confere que nada ficou por cima do mapa. No fim para
# a hunt (o servidor teleporta de volta) e desloga.
#   bash tools/webclient/probe_hunt_closes_ui.sh ["Knight Noob 2"] [@test2] [segundos=75]
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-huntui}"; mkdir -p "$S"
CHAR=${1:-"Knight Noob 2"}; ACCOUNT=${2:-${PROBE_ACCOUNT:-@test2}}; SECS=${3:-75}
export PROBE_SIZE=${PROBE_SIZE:-900,420}
export PROBE_UA="Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado"})()'
ENTER='(function(){var li=[].slice.call(document.querySelectorAll("[data-testid=character-list] li button")).find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'

# tela: o que esta' por cima do mapa agora
TELA='function(){return {gaveta:!!document.querySelector("[data-testid=mobile-sheet]"),janelaHunts:!!document.querySelector("[data-testid=hunts-window]"),helper:!!document.querySelector("[data-testid=helper-window]"),menu:!!document.querySelector("[data-testid=context-menu]")}}'

# abre a gaveta "Mais" e, dentro dela, a janela Hunts (o caminho do jogador no celular)
ABRE='(function(){
  window.__tela='"$TELA"';
  var g=window.__game;
  g.autopilotRequestHunts();
  window.__hist=[];
  g.events.on("changed",function(){
    var f=g.autopilot.phase;
    if(window.__hist[window.__hist.length-1]!==f)window.__hist.push(f);
    // chegada na hunt: fotografa a tela DEPOIS do React repintar
    if(f==="hunt"&&!window.__chegada){window.__chegada="esperando";setTimeout(function(){window.__chegada=window.__tela()},400)}
  });
  var m=document.querySelector("[data-testid=tab-more]");if(!m)return "sem aba mais";m.click();
  return new Promise(function(r){setTimeout(function(){
    var b=document.querySelector("[data-testid=hunts-open]");if(!b)return r("sem botao de hunts");
    b.click();
    setTimeout(function(){r({tela:window.__tela(),hunts:g.autopilot.hunts.map(function(h){return h.key})})},500)},500)})})()'

# liga a hunt pelo botao da janela, com a janela e a gaveta abertas
LIGA='(function(){var b=document.querySelector("[data-testid=autopilot-start]");if(!b)return "sem botao ligar";
  var antes=window.__tela(); b.click();
  return new Promise(function(r){setTimeout(function(){r({telaAoLigar:antes,fase:window.__game.autopilot.phase,texto:window.__game.autopilot.text})},400)})})()'

POLL='(function(){var a=window.__game.autopilot,p=window.__game.player.position;return {fase:a.phase,texto:a.text.slice(0,40),pos:p.x+","+p.y+","+p.z,tela:window.__tela(),chegada:window.__chegada}})()'
VEREDITO='(function(){var c=window.__chegada,t=window.__tela();
  return {fases:window.__hist,chegouNaHunt:window.__hist.indexOf("hunt")>=0,telaNaChegada:c,
    limpou:!!c&&c!=="esperando"&&!c.gaveta&&!c.janelaHunts&&!c.helper&&!c.menu,telaAgora:t}})()'
STOP='(function(){window.__game.autopilotStop();return "parando a hunt"})()'
BYE='(function(){window.__game.disconnect();return "fim"})()'

EVALS="$LOGIN@3;;$ENTER@8;;$ABRE@16;;$LIGA@19"
for t in $(seq 24 6 $((SECS-8))); do EVALS="$EVALS;;$POLL@$t"; done
EVALS="$EVALS;;$VEREDITO@$((SECS-6));;$STOP@$((SECS-4));;$BYE@$((SECS-1))"
PROBE_EVALS="$EVALS" node "$(dirname "$0")/../web/headless_probe.mjs" "http://localhost:5173/?ui=mobile" $SECS "$S/shot.png" "$S/huntui.log" 2>&1 \
  | grep "eval@\|EXCEPTION" | cut -c1-400
