#!/bin/bash
# Sonda E2E do auto haste na paralisia: eleva o personagem a god (SQL, devolvido no fim), liga o
# Helper com auto haste (utani hur), espera a 1a haste sair, aplica paralyze com !paralyzetest
# (talkactions/god/paralyze_e2e.lua) e mede quanto tempo o Helper leva para relancar a haste.
#   PROBE_ACCOUNT=@test3 PROBE_CHAR="Sorcerer 3" bash tools/webclient/probe_paralyze.sh
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-paralyze}"; mkdir -p "$S"
ACCOUNT=${PROBE_ACCOUNT:-@test3}; CHAR=${PROBE_CHAR:-"Sorcerer 3"}
PW=$(docker exec otbr-db-1 sh -c 'printf %s "$MARIADB_PASSWORD"')
sql(){ docker exec otbr-db-1 mariadb -N -ucanary -p"$PW" canary -e "$1" 2>/dev/null; }
PID=$(sql "select id from players where name='$CHAR'")
[ -z "$PID" ] && { echo "personagem $CHAR nao existe"; exit 1; }
[ "$(sql "select count(*) from players_online where player_id=$PID")" != "0" ] && { echo "$CHAR esta' online"; exit 1; }
GRUPO=$(sql "select group_id from players where id=$PID")
TIPO=$(sql "select a.type from accounts a join players p on p.account_id=a.id where p.id=$PID")
devolve(){ sql "update players set group_id=$GRUPO where id=$PID; update accounts a join players p on p.account_id=a.id set a.type=$TIPO where p.id=$PID;"; }
trap devolve EXIT
sql "update players set group_id=6 where id=$PID; update accounts a join players p on p.account_id=a.id set a.type=6 where p.id=$PID;"

LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'
HASTE='(function(){var g=window.__game;var id=g.helper.catalog.byName("Haste").id;g.helper.setEnabled(true);g.helper.update(function(c){c.haste=[{enabled:true,safecast:true,id:id}]});return new Promise(function(r){setTimeout(function(){var casts=g.helper.status.log.filter(function(l){return l.kind==="haste"});r({hasteId:id,casts:casts.length,states:g.player.states.toString(2),hasted:(g.player.states&(1n<<6n))!==0n})},2500)})})()'
PARALYZE='(function(){var g=window.__game;var t0=Date.now();var tl=[];var last=null;var seenCasts=g.helper.status.log.filter(function(l){return l.kind==="haste"}).length;g.traceOpcodes=true;g.say("!paralyzetest");return new Promise(function(r){var iv=setInterval(function(){var st=g.player.states.toString(2);if(st!==last){tl.push((Date.now()-t0)+"ms states="+st);last=st}var casts=g.helper.status.log.filter(function(l){return l.kind==="haste"});while(seenCasts<casts.length){tl.push((Date.now()-t0)+"ms CAST "+casts[seenCasts].text);seenCasts++}if(Date.now()-t0>9000){clearInterval(iv);r({timeline:tl,server:g.chat.tab("server").lines.slice(-4).map(function(l){return l.text}),def:g.chat.tab("default").lines.slice(-4).map(function(l){return l.text})})}},40)})})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$HASTE@12;;$PARALYZE@16;;$BYE@27" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 29 "$S/shot.png" "$S/probe.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]\|Ping\|-> 0x1d\|-> 0x1e" | cut -c1-700
