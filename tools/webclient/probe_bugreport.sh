#!/bin/bash
# Sonda E2E do "Reportar bug": login, clica o botao da sidebar, escreve um texto com carimbo
# unico, envia (0xE6), confere a confirmacao animada na janela e, depois do logout, procura o
# carimbo no arquivo que o Player:onReportBug grava (server/data/reports/bugs/<nome>/report.txt,
# bind mount do compose — aparece direto no disco local).
#   PROBE_ACCOUNT=@test2 bash tools/webclient/probe_bugreport.sh "Sorcerer 2"
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Sorcerer 2"}; ACCOUNT=${PROBE_ACCOUNT:-@test2}
STAMP="probe-$(date +%s)"
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'
OPEN='(function(){var b=document.querySelector("[data-testid=bugreport-button]");if(!b)return "sem botao Reportar bug";if(b.disabled)return "botao desabilitado (offline?)";b.click();return new Promise(function(r){setTimeout(function(){r("janela aberta="+!!document.querySelector("[data-testid=bugreport-dialog]"))},150)})})()'
TYPE='(function(){var d=document.querySelector("[data-testid=bugreport-dialog]");if(!d)return "sem janela";var ta=d.querySelector("[data-testid=bugreport-text]");var s=Object.getOwnPropertyDescriptor(HTMLTextAreaElement.prototype,"value").set;s.call(ta,"sonda '"$STAMP"': a escada do depot nao sobe");ta.dispatchEvent(new Event("input",{bubbles:true}));var btn=d.querySelector("[data-testid=bugreport-send]");return {texto:ta.value.length,enviarHabilitado:!btn.disabled,posicao:d.querySelector(".bug-meta span").textContent}})()'
SEND='(function(){var b=document.querySelector("[data-testid=bugreport-send]");if(!b)return "sem botao enviar";b.click();return "enviar clicado"})()'
CONFIRM='(function(){var d=document.querySelector("[data-testid=bugreport-dialog]");if(!d)return "janela ja fechou (rapido demais?)";var b=d.querySelector(".bug-done b");return {sent:d.getAttribute("data-sent"),confirmacao:!!document.querySelector("[data-testid=bugreport-sent]"),texto:b?b.textContent:null,semX:!d.querySelector(".md-close")}})()'
CLOSED='(function(){return {fechouSozinha:!document.querySelector("[data-testid=bugreport-dialog]"),online:window.__game&&window.__game.isOnline}})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$OPEN@12;;$TYPE@13;;$SEND@14;;$CONFIRM@15;;$CLOSED@18;;$BYE@19" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 21 "$S/shot_bugreport.png" "$S/probe_bugreport.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]\|Ping\|-> 0x1d\|-> 0x1e" | cut -c1-600

# o arquivo do servidor: nome com espacos vira "_" (Player:onReportBug)
FILE="$(dirname "$0")/../../server/data/reports/bugs/${CHAR// /_}/report.txt"
sleep 2
if grep -q "$STAMP" "$FILE" 2>/dev/null; then
  echo "SERVIDOR OK: carimbo $STAMP gravado em $FILE:"; grep -B2 -A1 "$STAMP" "$FILE" | sed 's/^/    /'
else
  echo "SERVIDOR FALHOU: carimbo $STAMP nao apareceu em $FILE"; exit 1
fi
