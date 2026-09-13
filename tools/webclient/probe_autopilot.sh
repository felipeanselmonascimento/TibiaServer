#!/bin/bash
# Sonda E2E do autopilot (scripts/systems/autopilot.lua + binds Player:walkTo/setTarget/
# castSpellWords/useItemOnCreature): poe o Knight Noob 6 (@test6, level 8) no templo de
# Newhaven por SQL com 300 gp na mochila. A hunt hoje e' instanciada (teleporte direto
# para a copia; nao ha' mais fase de loja) -> waypoints -> ataque aos muglex -> loot.
# Quem cura e' o Helper, com o preset do jogador. Acompanha o
# estado pelo opcode 118 no webclient (__game.autopilot) por ~2 min e imprime a linha do
# tempo: fases, alvo, kills e ouro. No fim para e desloga.
#   bash tools/webclient/probe_autopilot.sh [segundos=120]   (PROBE_HUNT=<key> escolhe a hunt; default newhaven)
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
SECS=${1:-120}; ACCOUNT=${PROBE_ACCOUNT:-@test6}; CHAR=${PROBE_CHAR:-"Knight Noob 6"}; HUNT=${PROBE_HUNT:-newhaven}
PW=$(docker exec otbr-db-1 sh -c 'printf %s "$MARIADB_PASSWORD"')
sql(){ docker exec otbr-db-1 mariadb -N -ucanary -p"$PW" canary -e "$1"; }
PID=$(sql "select id from players where name='$CHAR'")
if [ "$(sql "select count(*) from players_online where player_id=$PID")" != "0" ]; then echo "AVISO: $CHAR esta' online; a posicao do banco seria ignorada"; exit 1; fi
BAG=$(sql "select sid from player_items where player_id=$PID and pid=3 limit 1")
[ -z "$BAG" ] && { echo "sem mochila no slot 3"; exit 1; }
# templo de Newhaven, vida/mana cheias, 300 gp na mochila, zero potion
sql "UPDATE players SET posx=32544, posy=32515, posz=7, health=healthmax, mana=manamax WHERE id=$PID;
DELETE FROM player_items WHERE player_id=$PID AND itemtype IN (266, 3031);
INSERT INTO player_items (player_id,pid,sid,itemtype,count,attributes) SELECT $PID,$BAG,COALESCE(MAX(sid),120)+1,3031,100,0x0F64 FROM player_items WHERE player_id=$PID;
INSERT INTO player_items (player_id,pid,sid,itemtype,count,attributes) SELECT $PID,$BAG,COALESCE(MAX(sid),120)+1,3031,100,0x0F64 FROM player_items WHERE player_id=$PID;
INSERT INTO player_items (player_id,pid,sid,itemtype,count,attributes) SELECT $PID,$BAG,COALESCE(MAX(sid),120)+1,3031,100,0x0F64 FROM player_items WHERE player_id=$PID;"
echo "setup: $CHAR (id $PID) no templo de Newhaven com 300 gp, bag sid $BAG"
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'
SETUP='(function(){var g=window.__game;var bag=g.player.inventory[3];if(bag&&g.containers.size===0)g.use(bag);window.__tl=[];g.events.on("changed",function(){var a=g.autopilot;var k=a.phase+"|"+a.text+"|"+a.target;if(window.__tl.length===0||window.__tl[window.__tl.length-1].k!==k)window.__tl.push({t:Math.round(performance.now()/1000),k:k,kills:a.kills,gold:a.gold})});g.autopilotRequestHunts();var p=g.player.position;return "pos "+p.x+","+p.y+","+p.z+" money? containers="+g.containers.size})()'
START='(function(){var g=window.__game;g.autopilotStart("'"$HUNT"'");return "start enviado; hunts="+JSON.stringify(g.autopilot.hunts)})()'
POLL='(function(){var g=window.__game;var a=g.autopilot;var p=g.player.position;return {t:Math.round(performance.now()/1000),pos:p.x+","+p.y+","+p.z,phase:a.phase,text:a.text,target:a.target,kills:a.kills,gold:a.gold,hp:g.player.stats.health+"/"+g.player.stats.maxHealth,srv:g.chat.tabs[1].lines.slice(-2).map(function(l){return l.text.slice(0,70)})}})()'
TL='(function(){return window.__tl.slice(-40)})()'
STOP='(function(){window.__game.autopilotStop();return "stop"})()'
BYE='(function(){window.__game.disconnect();return "logout"})()'
EVALS="$LOGIN@3;;$ENTER@8;;$SETUP@12;;$START@13"
for t in $(seq 20 10 $((SECS+10))); do EVALS="$EVALS;;$POLL@$t"; done
EVALS="$EVALS;;$TL@$((SECS+12));;$STOP@$((SECS+13));;$BYE@$((SECS+14))"
PROBE_EVALS="$EVALS" node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ $((SECS+15)) "$S/shot_autopilot.png" "$S/probe_autopilot.log" 2>&1 | grep "eval@\|EXCEPTION" | cut -c1-600
