#!/bin/bash
# Sonda E2E da postura "manter distancia" do Helper (webclient) com monstros DE VERDADE:
# dois clients headless no servidor local — um GM (@test9 Knight 9, elevado so' durante a
# sonda) que limpa a arena (/kill), spawna 3 ondas de monstros em volta de si e limpa de
# novo no fim; e o personagem de teste (padrao @test2 Druid 2) com Helper ligado (auto
# target + stance "distance"). O client do jogador grava a 100 ms: posicao (prevista e do
# servidor), monstros a vista, motivo da postura, vida. No fim `kite_report.py` le o log
# e imprime as metricas: colado, parado-e-colado, reversoes (o "perdidao"), mortes.
#   bash tools/webclient/probe_kite.sh [segundos=90] [monstro=Minotaur] [n=8]
#   env: PROBE_CHAR, PROBE_ACCOUNT, KEEP (SQMs), ARENA_X/Y/Z
# Exige: vite em http://localhost:5173 (npm run dev em webclient/) e a stack otbr.
# ARMADILHA: tile de login ocupado (monstro/corpo) manda o personagem para o templo em
# silencio — por isso o GM limpa ANTES de o jogador logar, e o setup avisa se caiu fora.
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
SECS=${1:-90}; MON=${2:-Minotaur}; N=${3:-8}
ACCOUNT=${PROBE_ACCOUNT:-@test2}; CHAR=${PROBE_CHAR:-"Druid 2"}
GM_ACCOUNT=@test9; GM_CHAR="Knight 9"
AX=${ARENA_X:-32440}; AY=${ARENA_Y:-32220}; AZ=${ARENA_Z:-7}
KEEP=${KEEP:-3}
PW=$(docker exec otbr-db-1 sh -c 'printf %s "$MARIADB_PASSWORD"')
sql(){ docker exec otbr-db-1 mariadb -N -ucanary -p"$PW" canary -e "$1"; }
PID=$(sql "select id from players where name='$CHAR'")
GID=$(sql "select id from players where name='$GM_CHAR'")
for id in $PID $GID; do
  if [ "$(sql "select count(*) from players_online where player_id=$id")" != "0" ]; then echo "AVISO: player $id esta' online (linha orfa? veja o log do server e DELETE FROM players_online)"; exit 1; fi
done
sql "UPDATE players SET posx=$AX, posy=$AY, posz=$AZ, health=healthmax, mana=manamax WHERE id=$PID;
UPDATE players SET posx=$((AX+2)), posy=$((AY+2)), posz=$AZ, group_id=6 WHERE id=$GID;
UPDATE accounts SET type=6 WHERE id=(SELECT account_id FROM players WHERE id=$GID);"
# restaura so' depois do GM sair (o save do logout escreve o group_id da memoria por cima)
restore(){ for i in $(seq 1 40); do [ "$(sql "select count(*) from players_online where player_id=$GID")" = "0" ] && break; sleep 3; done; sql "UPDATE players SET group_id=1 WHERE id=$GID; UPDATE accounts SET type=1 WHERE id=(SELECT account_id FROM players WHERE id=$GID);"; echo "GM restaurado (esperou $((i*3)) s)"; }
trap restore EXIT
echo "setup: $CHAR (id $PID) em $AX,$AY,$AZ; GM $GM_CHAR (id $GID) ao lado; $MON x$N em 3 ondas; keep=$KEEP"

login(){ echo '(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$1"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'; }
enter(){ echo '(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$1"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$1"'")},200)})})()'; }
BYE='(function(){window.__game.disconnect();return "logout"})()'

# ---- GM: /kill das sobras (9 SQMs), 3 ondas em volta de si (raio 3), /kill no fim ----
SPAWN='(function(){var g=window.__game;g.say("/m '"$MON"','"$N"',,3");return "onda: '"$MON"' x'"$N"' em "+g.player.position.x+","+g.player.position.y})()'
KILL='(function(){var g=window.__game;g.say("/kill '"$MON"'");return new Promise(function(r){setTimeout(function(){r("kill: "+g.chat.tabs[1].lines.slice(-1).map(function(l){return l.text.slice(0,60)}))},800)})})()'
T1=32; T2=$((32+SECS/3)); T3=$((32+2*SECS/3)); TEND=$((SECS+38))
GM_EVALS="$(login $GM_ACCOUNT)@3;;$(enter "$GM_CHAR")@8;;$KILL@12;;$KILL@14;;$SPAWN@$T1;;$SPAWN@$T2;;$SPAWN@$T3;;$KILL@$((TEND+2));;$KILL@$((TEND+4));;$BYE@$((TEND+6))"

# ---- jogador (entra depois da limpeza): Helper em manter distancia + amostrador a 100 ms ----
SETUP='(function(){var tries=0;return new Promise(function(done){var iv=setInterval(function(){var g=window.__game;tries++;if(!(g&&g.isOnline&&g.map.getTile(g.player.position))&&tries<100)return;clearInterval(iv);try{done(setup(g));}catch(e){done("ERRO setup: "+e.message);}},200);});function setup(g){var h=g.helper;h.update(function(c){c.stance={mode:"distance",distance:'"$KEEP"',fleeBelow:0,avoid:"none",danger:1};c.stanceRules=[];c.autoTargetEnabled=true;c.autoTargetMode=1;c.magicShooterEnabled=false;});h.setEnabled(true);window.__tl=[];window.__t0=performance.now();window.__timer=setInterval(function(){var p=g.player;var me=p.visualPosition;var mons=[];g.map.allCreatures().forEach(function(c){if(c===p||c.creatureType!==1||c.healthPercent<=0||c.position.z!==me.z)return;var dx=c.position.x-me.x,dy=c.position.y-me.y;if(Math.abs(dx)<=8&&Math.abs(dy)<=6)mons.push([dx,dy,c.id]);});window.__tl.push({t:Math.round(performance.now()-window.__t0),x:me.x,y:me.y,sx:p.position.x,sy:p.position.y,hp:p.stats.health,tg:p.attackingId,m:mons,r:h.status.reasons.posture,lock:Math.max(0,Math.round(p.walkLockedUntil-performance.now())),pw:p.preWalks.length});},100);var p=g.player.position;var arena=(p.x==='"$AX"'&&p.y==='"$AY"');return (arena?"":"*** FORA DA ARENA (tile de login ocupado?) *** ")+"helper: "+JSON.stringify(h.config.stance)+" autoTarget="+h.config.autoTargetEnabled+" pos="+p.x+","+p.y+","+p.z+" pz="+g.player.isInPz+" tries="+tries;}})()'
TERRAIN='(function(){var g=window.__game;var me=g.player.position;var rows=[];for(var dy=-8;dy<=8;dy++){var s="";for(var dx=-9;dx<=9;dx++){var t=g.map.getTile({x:me.x+dx,y:me.y+dy,z:me.z});var ch="?";if(t&&t.ground){ch=".";var cr=false;t.things.forEach(function(th){if(th.isItem&&th.type&&th.type.isNotWalkable)ch="#";if(th.isCreature&&th!==g.player)cr=true;});if(cr&&ch==".")ch="M";}if(dx===0&&dy===0)ch="@";s+=ch;}rows.push(s);}return rows.join("|")})()'
POLL='(function(){var g=window.__game;var p=g.player;var tl=window.__tl;var last=tl[tl.length-1];return {t:Math.round(performance.now()/1000),pos:p.position.x+","+p.position.y,hp:p.stats.health+"/"+p.stats.maxHealth,mons:last?last.m.length:0,posture:g.helper.status.reasons.posture,target:g.helper.status.reasons.target,srv:g.chat.tabs[1].lines.slice(-2).map(function(l){return l.text.slice(0,80)})}})()'
DUMP='(function(){clearInterval(window.__timer);return "TL"+JSON.stringify(window.__tl)})()'
P_EVALS="$(login $ACCOUNT)@17;;$(enter "$CHAR")@22;;$SETUP@25;;$TERRAIN@28"
for t in $(seq 30 10 $((SECS+30))); do P_EVALS="$P_EVALS;;$POLL@$t"; done
P_EVALS="$P_EVALS;;$DUMP@$((SECS+32));;$TERRAIN@$((SECS+33));;$BYE@$((SECS+35))"

HP="$(dirname "$0")/../web/headless_probe.mjs"
PROBE_PORT=9334 PROBE_EVALS="$GM_EVALS" node "$HP" http://localhost:5173/ $((TEND+8)) "$S/shot_kite_gm.png" "$S/probe_kite_gm.log" > "$S/probe_kite_gm.out" 2>&1 &
GMPID=$!
sleep 1
PROBE_PORT=9333 PROBE_EVALS="$P_EVALS" node "$HP" http://localhost:5173/ $((SECS+37)) "$S/shot_kite.png" "$S/probe_kite.log" 2>&1 | grep "eval@\|EXCEPTION" | grep -v '"TL\[' | cut -c1-400
wait $GMPID
grep "eval@" "$S/probe_kite_gm.out" | cut -c1-200
python "$(dirname "$0")/kite_report.py" "$S/probe_kite.log" "$KEEP"
