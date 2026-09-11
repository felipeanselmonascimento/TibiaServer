#!/bin/bash
# Sonda E2E do M3 (imbuement): eleva a conta de teste a god por SQL (como o run_imbue_probe.ps1),
# loga, fala "!imbuetest seed" (talkaction de god: semeia blade/teeth/scrolls e abre a janela
# 0xEB acao 0), escolhe a blade no inventario (0xB2 -> 0xEB acao 1), pede os pergaminhos
# (0xB2 acao 2 -> 0xEB acao 2), fecha (0xD7) e devolve a conta ao normal. Nao aplica nada.
#   PROBE_ACCOUNT=@test3 bash tools/webclient/probe_m3_imbue.sh "Knight 3"
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Knight 3"}; ACCOUNT=${PROBE_ACCOUNT:-@test3}
# a senha do banco sai do proprio container (o -pcanary chumbado falhava calado
# e o personagem nunca virava god: o seed nao rodava e a sonda "passava" sem lista)
PW=$(docker exec otbr-db-1 sh -c 'printf %s "$MARIADB_PASSWORD"')
sql() { docker exec otbr-db-1 mariadb -ucanary -p"$PW" canary -N -e "$1"; }
PID=$(sql "SELECT id FROM players WHERE name='$CHAR';")
sql "UPDATE players SET group_id=6 WHERE id=$PID; UPDATE accounts SET type=6 WHERE id=(SELECT account_id FROM players WHERE id=$PID);"
trap 'sql "UPDATE players SET group_id=1 WHERE id=$PID; UPDATE accounts SET type=1 WHERE id=(SELECT account_id FROM players WHERE id=$PID);"' EXIT
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();var t=setInterval(function(){if(window.__game){window.__game.recordPayloads=true;clearInterval(t)}},5);r("entrou com '"$CHAR"'")},200)})})()'
TRACE='(function(){var g=window.__game;if(!g)return "sem sessao";g.traceOpcodes=true;return "trace on"})()'
SEED='(function(){window.__game.talk(1,"!imbuetest seed");return "!imbuetest seed"})()'
STATE='(function(){var g=window.__game;var i=g.imbuing;return {open:i.open,dom:!!document.querySelector("[data-testid=imbuement-window]"),action:i.data&&i.data.action,hasScrolls:i.data&&i.data.hasEmptyScrolls,candidates:document.querySelectorAll("[data-testid=imb-candidates] button").length,msg:i.message}})()'
# a blade do seed (BLADE_ID do imbue_e2e.lua) vai para a mochila ou o inventario: acha pelo nome
# o seed poe a blade numa mochila nova (dentro da mochila equipada): abre a equipada, depois a que estiver dentro
OPENBP='(function(){var g=window.__game;var bp=g.player.inventory[3];if(!bp)return "sem mochila";g.use(bp);return "abre mochila "+bp.id})()'
OPENINNER='(function(){var g=window.__game;var inner=null;g.containers.forEach(function(c){c.items.forEach(function(it){if(!inner&&it.type.isContainer)inner=it})});if(!inner)return "sem mochila interna";g.use(inner);return "abre interna "+inner.id})()'
PICK='(function(){var g=window.__game;var all=[];g.player.inventory.forEach(function(it){if(it)all.push(it)});g.containers.forEach(function(c){c.items.forEach(function(it){all.push(it)})});var blade=all.find(function(it){return it.id===43864})||all.find(function(it){return /blade/i.test(it.type.name)})||all[0];if(!blade)return "sem item";g.imbuingPick(blade);return "pick "+blade.type.name+" #"+blade.id+" @"+JSON.stringify(blade.position)+" containers="+[...g.containers.values()].map(function(c){return c.name+":"+c.items.length}).join(",")})()'
PICKSTATE='(function(){var i=window.__game.imbuing;var d=i.data;return {action:d&&d.action,item:d&&d.itemId,tier:d&&d.tier,slots:d&&d.slots.map(function(s){return s?s.imbuement.name+" "+s.duration+"s":"livre"}),imbuements:d&&d.imbuements.length,byTier:d&&[0,1,2].map(function(t){return d.imbuements.filter(function(x){return x.tier===t}).length}),needed:d&&[...d.needed.entries()],first:d&&d.imbuements[0],domList:document.querySelectorAll("[data-testid=imb-list] li").length,msg:i.message}})()'
SCROLL='(function(){window.__game.imbuingScroll();return "scroll"})()'
SCROLLSTATE='(function(){var d=window.__game.imbuing.data;return {action:d&&d.action,free:d&&d.freeSlots,imbuements:d&&d.imbuements.length,firstSources:d&&d.imbuements[0]&&d.imbuements[0].sources}})()'
DUMP='(function(){return window.__game.recordedSlices([0xeb])})()'
CLOSE='(function(){window.__game.closeImbuing();return "close"})()'
AFTER='(function(){var g=window.__game;return {open:g.imbuing.open,dom:!!document.querySelector("[data-testid=imbuement-window]")}})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$TRACE@11;;$SEED@12;;$OPENBP@14;;$STATE@16;;$OPENINNER@17;;$PICK@20;;$PICKSTATE@24;;$SCROLL@25;;$SCROLLSTATE@29;;$DUMP@30;;$CLOSE@31;;$AFTER@33;;$BYE@35" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 37 "$S/shot_m3i.png" "$S/probe_m3i.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]\|Ping\|-> 0x1d\|-> 0x1e" | cut -c1-900
