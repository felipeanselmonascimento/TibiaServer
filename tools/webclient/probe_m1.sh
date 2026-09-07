#!/bin/bash
# Sonda E2E do client web nativo (M1): abre o Vite (localhost:5173), loga na @test2,
# entra com o personagem, anda com as teclas e tira screenshot + log em $PROBE_OUT.
#   bash tools/webclient/probe_m1.sh [segundos=40] ["Knight 2"] ["ArrowRight@22;ArrowLeft@24"]
# Precisa: stack docker no ar, serve_web.py na 8096, `npm run dev` no webclient.
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
SECS=${1:-40}; CHAR=${2:-"Knight 2"}; ACCOUNT=${PROBE_ACCOUNT:-@test2}; KEYS=${3:-"ArrowRight@22;ArrowRight@24;ArrowDown@26;ArrowLeft@28"}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem: "+document.body.innerText.slice(0,200);li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'
STATE='(function(){var q=function(s){var e=document.querySelector(s);return e?e.textContent:null};return {state:q("[data-testid=session-state]"),stats:q("[data-testid=hud-stats]"),console:q("[data-testid=console]")}})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
TRACE='(function(){if(window.__game){window.__game.traceOpcodes=true;return "trace on"}return "sem sessao"})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$TRACE@12;;$STATE@18;;$STATE@30;;$BYE@$((SECS-2))" PROBE_KEYS="$KEYS" PROBE_EVAL="$STATE" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ "$SECS" "$S/shot.png" "$S/probe.log" 2>&1 | grep -v "^\[attach\]\|console.debug" | tail -80
