#!/bin/bash
# Sonda do shell novo (2026-09-08): loga na @test2, entra com o personagem e tira screenshot
# do layout — desktop (1440x900), celular deitado (900x420 + UA de iPhone) ou em pe (portrait, 390x844). Tambem cospe o tamanho
# do map-host e o estado do renderer para diagnosticar "desenhando o mundo" preso.
#   bash tools/webclient/probe_shell.sh desktop|mobile|portrait [segundos=30] ["Knight 2"] [eval extra @s]
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-shell-$1}"; mkdir -p "$S"
MODE=${1:-desktop}; SECS=${2:-30}; CHAR=${3:-"Knight 2"}; ACCOUNT=${PROBE_ACCOUNT:-@test2}; EXTRA=${4:-}
UA_IPHONE="Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
if [ "$MODE" = "portrait" ]; then
  export PROBE_SIZE=390,844 PROBE_UA="$UA_IPHONE"
elif [ "$MODE" = "mobile" ]; then
  URLQ="?ui=mobile"   # o headless nao tem pointer: coarse; a URL forca o modo celular
  export PROBE_SIZE=${PROBE_SIZE:-900,420} PROBE_UA="Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
else
  export PROBE_SIZE=${PROBE_SIZE:-1440,900}
fi
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem: "+document.body.innerText.slice(0,200);li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'
STATE='(function(){var q=function(s){var e=document.querySelector(s);return e?e.textContent:null};var h=document.querySelector("[data-testid=map-host]");var r=h?h.getBoundingClientRect():null;var rr=window.__renderer;return {state:q("[data-testid=session-state]"),stats:q("[data-testid=hud-stats]"),host:r?[Math.round(r.width),Math.round(r.height)]:null,ready:rr?rr.isReady():null,frames:rr?rr.frames:null,pending:rr&&rr.sheets?rr.sheets.pending:null,loading:!!document.querySelector("[data-testid=loading-overlay]"),mobile:!!document.querySelector("[data-testid=tab-bar]"),rects:[".shell",".map-card",".tiles",".chat-card",".sh-right",".m-drawer",".m-rail",".m-top",".m-stick",".m-actions",".m-rotate"].map(function(sel){var e=document.querySelector(sel);if(!e)return null;var b=e.getBoundingClientRect();return sel+"="+Math.round(b.width)+"x"+Math.round(b.height)+"@"+Math.round(b.left)+","+Math.round(b.top)}).filter(Boolean).join(" ")}})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
EVALS="$LOGIN@3;;$ENTER@8;;$STATE@16;;$STATE@$((SECS-4))"
[ -n "$EXTRA" ] && EVALS="$EVALS;;$EXTRA"
PROBE_EVALS="$EVALS" PROBE_EVAL="$STATE" \
  node "$(dirname "$0")/../web/headless_probe.mjs" "http://localhost:5173/$URLQ" "$SECS" "$S/shot.png" "$S/probe.log" 2>&1 | grep -v "^\[attach\]\|console.debug\|favicon" | tail -40
