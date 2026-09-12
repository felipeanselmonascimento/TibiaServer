#!/bin/bash
# Sonda E2E da MENSAGEM DE LOOT. Do protocolo 12 em diante o Canary marca cada item
# na frase — "Loot of a rat: {3031|a gold coin}" (Container::getContentDescription) —
# para o client pintar o nome. O webclient nao tratava a marcacao e o jogador lia as
# chaves e os ids crus, na tela e no console.
#
# A sonda liga a hunt de verdade, espera um bicho morrer e confere a frase nos DOIS
# lugares: console (linha de loot) e tela (spans do screen message), sem chave e sem id.
#   bash tools/webclient/probe_mensagem_de_loot.sh ["Knight Noob 3"] [@test3]
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-loot}"; mkdir -p "$S"
CHAR=${1:-"Knight Noob 3"}; ACCOUNT=${2:-${PROBE_ACCOUNT:-@test3}}
export PROBE_SIZE=${PROBE_SIZE:-900,420}
export PROBE_UA="Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado"})()'
ENTER='(function(){var li=[].slice.call(document.querySelectorAll("[data-testid=character-list] li button")).find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'

LIGA='(function(){var g=window.__game;g.autopilotStart("newhaven");return new Promise(function(r){setTimeout(function(){r({fase:g.autopilot.phase})},4000)})})()'

# espera o primeiro loot e fotografa a frase nos dois lugares (com a COR de cada item:
# faixa de preco do Colourise Loot Value, ver core/game/ItemValue.ts)
LOOT='(function(){var g=window.__game;return new Promise(function(r){var n=0;var t=setInterval(function(){n++;
  var linha=null;
  g.chat.tabs.forEach(function(tab){tab.lines.forEach(function(l){if(l.kind==="loot"&&/^Loot of/.test(l.text))linha=l})});
  if(linha){clearInterval(t);
    var tela=[].slice.call(document.querySelectorAll("[data-testid=screen-messages] span")).map(function(e){return e.textContent}).join("");
    r({console:linha.text,
       partesDeItem:(linha.parts||[]).filter(function(p){return p.itemId>0}).map(function(p){return p.itemId+"="+p.text}),
       semChaveNoConsole:linha.text.indexOf("{")<0&&linha.text.indexOf("|")<0,
       naTela:tela,semChaveNaTela:tela.indexOf("{")<0&&tela.indexOf("|")<0,
       cores:(linha.parts||[]).filter(function(p){return p.itemId>0}).map(function(p){return p.text+"="+g.itemNameColor(p.itemId)}),
       coresNaTela:[].slice.call(document.querySelectorAll("[data-testid=screen-messages] span")).map(function(e){return e.style.color}).filter(Boolean),
       kills:g.autopilot.kills})}
  else if(n>70){clearInterval(t);r({achou:false,kills:g.autopilot.kills})}},1000)})})()'

STOP='(function(){window.__game.autopilotStop();return "parando"})()'
BYE='(function(){window.__game.disconnect();return "fim"})()'

PROBE_EVALS="$LOGIN@3;;$ENTER@10;;$LIGA@18;;$LOOT@24;;$STOP@95;;$BYE@98" \
  node "$(dirname "$0")/../web/headless_probe.mjs" "http://localhost:5173/?ui=mobile" 100 "$S/shot.png" "$S/loot.log" 2>&1 \
  | grep "eval@\|EXCEPTION" | cut -c1-460
