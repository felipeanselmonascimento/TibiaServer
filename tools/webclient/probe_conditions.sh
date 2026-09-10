#!/bin/bash
# Sonda E2E dos icones de condicao (0xA2) do lado da vida/mana. Loga um druida que fica
# no templo de Thais (protection zone) e faz ele lancar magias para ACENDER icone novo:
#   utani hur -> haste, utamo vita -> magic shield
# Confere os tres lados: o u64 do servidor, a lista do dominio (PlayerConditions) e o que
# esta' desenhado na tela (inclusive se a arte 9x9 carregou — caminho errado da' 0x0).
#   bash tools/webclient/probe_conditions.sh ["Druid 5"] [@test5]
# O personagem tem que estar OFFLINE: com ele online o Canary responde "You may only
# login with 1 character" e a sonda fica em pos 0,0,0 sem dizer o porque.
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-conditions}"; mkdir -p "$S"
CHAR=${1:-"Druid 5"}; ACCOUNT=${2:-${PROBE_ACCOUNT:-@test5}}
export PROBE_SIZE=${PROBE_SIZE:-900,420}
export PROBE_UA="Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado"})()'
ENTER='(function(){var li=[].slice.call(document.querySelectorAll("[data-testid=character-list] li button")).find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'

# estado: u64 cru, o que o dominio diz e o que esta' no DOM (com o tamanho natural da arte)
ESTADO='(function(){var g=window.__game;if(!g)return "sem sessao";var im=[].slice.call(document.querySelectorAll("[data-testid=condition-icons] img"));return {states:g.player.states.toString(),dominio:g.player.conditions.map(function(c){return c.key}),tela:im.map(function(i){return i.getAttribute("data-cond")}),arte:im.map(function(i){return i.naturalWidth+"x"+i.naturalHeight}).join(" "),tooltip:im.map(function(i){return i.title}),pos:g.player.visualPosition}})()'
HASTE='(function(){window.__game.talk(1,"utani hur");return "utani hur"})()'
SHIELD='(function(){window.__game.talk(1,"utamo vita");return "utamo vita"})()'
BYE='(function(){if(window.__game)window.__game.disconnect();return "fim"})()'

PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$ESTADO@18;;$HASTE@20;;$ESTADO@23;;$SHIELD@25;;$ESTADO@28;;$BYE@30" \
  node "$(dirname "$0")/../web/headless_probe.mjs" "http://localhost:5173/?ui=mobile" 32 "$S/shot.png" "$S/probe.log" 2>&1 | grep "eval@\|screenshot" | cut -c1-600
