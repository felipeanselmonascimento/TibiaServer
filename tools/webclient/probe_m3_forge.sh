#!/bin/bash
# Sonda E2E do M3 (forja): eleva a conta a god por SQL, loga, fala "!forgetest seed" (talkaction de
# god em data/scripts/talkactions/god/forge_e2e.lua: 2 blades t1 + blade t2 + cudgel + dust, e abre
# a forja: 0x86 + 0x87), confere fusao/transferencia no DOM, pede o historico (0xC0 -> 0x88),
# converte dust em sliver (0xBF acao 2 -> 0x87 de volta + saldo) e fecha. Nao funde nem transfere.
#   PROBE_ACCOUNT=@test3 bash tools/webclient/probe_m3_forge.sh "Knight 3"
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Knight 3"}; ACCOUNT=${PROBE_ACCOUNT:-@test3}
# ARMADILHA: elevar a conta no banco NAO basta se o servidor ja' carregou essa conta
# nesta execucao — o tipo da conta fica em cache e o talkaction de god e' recusado em
# silencio (nem a mensagem de uso aparece). Se o seed nao rodar, reinicie o servidor
# depois do UPDATE: `docker restart otbr-server-1`.
#
# A senha do banco sai do proprio container (o -pcanary chumbado falhava calado e o
# personagem nunca virava god: o seed nao rodava e a sonda "passava" sem lista).
PW=$(docker exec otbr-db-1 sh -c 'printf %s "$MARIADB_PASSWORD"')
sql() { docker exec otbr-db-1 mariadb -ucanary -p"$PW" canary -N -e "$1"; }
PID=$(sql "SELECT id FROM players WHERE name='$CHAR';")
sql "UPDATE players SET group_id=6 WHERE id=$PID; UPDATE accounts SET type=6 WHERE id=(SELECT account_id FROM players WHERE id=$PID);"
trap 'sql "UPDATE players SET group_id=1 WHERE id=$PID; UPDATE accounts SET type=1 WHERE id=(SELECT account_id FROM players WHERE id=$PID);"' EXIT
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();var t=setInterval(function(){if(window.__game){window.__game.recordPayloads=true;clearInterval(t)}},5);r("entrou com '"$CHAR"'")},200)})})()'
TRACE='(function(){var g=window.__game;if(!g)return "sem sessao";g.traceOpcodes=true;return "trace on; config no login="+!!g.forge.config})()'
SEED='(function(){window.__game.talk(1,"!forgetest seed");return "!forgetest seed"})()'
STATE='(function(){var g=window.__game;var f=g.forge;var c=f.config;var d=f.data;return {open:f.open,dom:!!document.querySelector("[data-testid=forge-window]"),config:c&&{classes:c.classes.map(function(x){return x.classId+":"+x.tiers.length}),cores:c.fusionCores.length,conv:[c.convergenceFusion.length,c.convergenceTransfer.length],dust:[c.dustToSliverCost,c.sliverAmount,c.sliverToCoreCost,c.dustLevel,c.maxDust],rates:[c.baseSuccessRate,c.bonusSuccessRate,c.tierLossReduction]},data:d&&{fusion:d.fusion,conv:d.convergenceFusion.length,transfers:d.transfers.map(function(t){return {donors:t.donors,receivers:t.receivers}}),dustLevel:d.dustLevel},res:[g.player.resources.get(70),g.player.resources.get(71),g.player.resources.get(72)],domFusion:document.querySelectorAll("[data-testid=forge-fusion] li").length,text:(document.querySelector("[data-testid=forge-resources]")||{}).textContent}})()'
HIST='(function(){window.__game.forgeHistory(0);return "historico"})()'
HISTSTATE='(function(){var f=window.__game.forge;return {history:f.history&&{page:f.history.page,last:f.history.lastPage,n:f.history.entries.length,first:f.history.entries[0]}}})()'
CONVERT='(function(){window.__game.forgeConvert(2);return "dust -> sliver"})()'
CONVSTATE='(function(){var g=window.__game;return {res:[g.player.resources.get(70),g.player.resources.get(71),g.player.resources.get(72)],open:g.forge.open,server:g.chat.tab("server").lines.slice(-2).map(function(l){return l.text})}})()'
DUMP='(function(){return window.__game.recordedSlices([0x86,0x87,0x88])})()'
CLOSE='(function(){window.__game.closeForge();return "close"})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$TRACE@11;;$SEED@12;;$STATE@16;;$HIST@17;;$HISTSTATE@21;;$CONVERT@22;;$CONVSTATE@26;;$DUMP@27;;$CLOSE@28;;$BYE@30" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 32 "$S/shot_m3f.png" "$S/probe_m3f.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]\|Ping\|-> 0x1d\|-> 0x1e" | cut -c1-1000
