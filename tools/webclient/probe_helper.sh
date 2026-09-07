#!/bin/bash
# Sonda E2E do Helper (port do mods/game_helper). SEM conta elevada: God tem mana infinita,
# nao recebe cooldown (0xA4/0xA5) e os monstros o ignoram — nada disso serve para testar.
# Fase 1: Knight 3 (@test3) posto por SQL no spawn de cobras ao sul de Thais, mochila aberta,
#   auto target + shooter (exori) + cura (exura ico) + potion ligados por __game.helper;
#   confere ataque (0xA1), exori/exura ico ditos (chat), potion usada (0x84) e cooldowns.
# Fase 2: mesmo char no templo de Thais (32369,32241,7 = PZ): o bit de PZ le' true e target/shooter desligam sozinhos.
# No fim devolve o char ao templo por SQL (depois do logout).
#   bash tools/webclient/probe_helper.sh
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
PID=37; ACCOUNT=@test3; CHAR="Knight 3"
PW=$(docker exec otbr-db-1 sh -c 'printf %s "$MARIADB_PASSWORD"')
sql(){ docker exec otbr-db-1 mariadb -N -ucanary -p"$PW" canary -e "$1"; }
# o save de logout chega DEPOIS de a linha sumir de players_online e sobrescreve UPDATE de posicao
# (armadilha 15 da memoria): esperar o "has logged out" do server, nao so' o players_online
# em combate o logout e' recusado: o char fica online sem client ate' o kick (~60 s) e SO' ENTAO
# o save grava a posicao — por isso esperamos uma linha nova de "has logged out" no log do server
# (armadilha 15 da memoria) antes de mexer no banco
LOGOUTS=$(docker logs otbr-server-1 2>&1 | grep -c "$CHAR has logged out")
waitOffline(){ for i in $(seq 1 90); do local n=$(docker logs otbr-server-1 2>&1 | grep -c "$CHAR has logged out"); if [ "$n" -gt "$LOGOUTS" ]; then LOGOUTS=$n; sleep 2; return; fi; sleep 1; done; echo "AVISO: logout nao confirmado"; }
# grava a posicao e CONFERE 2 s depois (o save de logout chega depois de players_online zerar
# e sobrescreve o UPDATE — armadilha 15 da memoria); repete ate' pegar
place(){ for i in 1 2 3 4 5 6; do sql "UPDATE players SET posx=$1, posy=$2, posz=$3 WHERE id=$PID"; sleep 2; [ "$(sql "select posx from players where id=$PID")" = "$1" ] && return; done; echo "AVISO: posicao nao pegou"; }
# 10 ultimate health potions dentro da mochila (sid da bag = 102) — as sondas anteriores gastam
restock(){ sql "DELETE FROM player_items WHERE player_id=$PID AND itemtype=7643; INSERT INTO player_items (player_id,pid,sid,itemtype,count,attributes) SELECT $PID,102,COALESCE(MAX(sid),120)+1,7643,10,0x0F0A FROM player_items WHERE player_id=$PID"; }
trap 'waitOffline; place 32369 32241 7' EXIT
[ "$(sql "select count(*) from players_online where player_id=$PID")" = "0" ] || waitOffline
sql "UPDATE players SET mana=manamax, health=healthmax WHERE id=$PID"
place 32364 32282 7
restock
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'
SETUP='(function(){var g=window.__game,h=g.helper;g.recordPayloads=true;window.__out={};var send=g.send.bind(g);g.send=function(b){var o="0x"+b[0].toString(16);window.__out[o]=(window.__out[o]||0)+1;return send(b)};var bag=g.player.inventory[3];if(bag&&g.containers.size===0)g.use(bag);var p=g.player.position;return {pos:p.x+","+p.y+","+p.z,pz:g.player.isInPz,running:h.running,mana:g.player.stats.mana,monsters:[...g.map.allCreatures()].filter(function(c){return c.creatureType===1}).map(function(c){return c.name}).join(",")}})()'
CONFIG='(function(){var g=window.__game,h=g.helper;var exori=h.catalog.spells.find(function(s){return s.words==="exori"}).id;var ico=h.catalog.spells.find(function(s){return s.words==="exura ico"}).id;window.__out={};h.update(function(c){c.autoTargetEnabled=true;c.autoTargetMode=1;c.magicShooterEnabled=true;var p=c.shooterProfiles[c.selectedShooterProfile];p.spells[0].id=exori;p.spells[0].creatures=1;p.spells[0].forceCast=true;p.spells[0].percent=1;c.spells[0].id=ico;c.spells[0].percent=100;c.potions[0].id=7643;c.potions[0].percent=100;c.potions[0].priority=0});return {pot:h.inventoryCount(7643),containers:g.containers.size}})()'
CHECK='(function(){var g=window.__game,h=g.helper;var t=g.map.getCreatureById(g.player.attackingId);var said=g.chat.tabs[0].lines.map(function(l){return l.text});return {out:window.__out,attacking:t?t.name:null,last:h.status.lastAction,target:h.config.autoTargetEnabled,shooter:h.config.magicShooterEnabled,exori:said.filter(function(t){return /: exori$/.test(t)}).length,ico:said.filter(function(t){return /exura ico$/.test(t)}).length,a4:g.recordedSlices([0xa4]).length,a5:g.recordedSlices([0xa5]).length,cd:g.player.spellCooldowns.size,gcd:g.player.groupCooldowns.size,pot:h.inventoryCount(7643),mana:g.player.stats.mana,monsters:[...g.map.allCreatures()].filter(function(c){return c.creatureType===1&&c.healthPercent>0}).length,srv:g.chat.tabs[1].lines.slice(-3).map(function(l){return l.text.slice(0,50)})}})()'
RESET='(function(){var h=window.__game.helper;h.update(function(c){c.autoTargetEnabled=false;c.magicShooterEnabled=false;c.spells[0].id=0;c.potions[0].id=0;c.shooterProfiles[c.selectedShooterProfile].spells[0].id=0});return "config limpa"})()'
BYE='(function(){window.__game.disconnect();return "logout"})()'
if [ "${PROBE_PHASE:-12}" != "2" ]; then
echo "== fase 1: spawn de cobras"
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$SETUP@11;;$CONFIG@12;;$CHECK@17;;$CHECK@22;;$RESET@22.5;;$BYE@23" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 24 "$S/shot_helper.png" "$S/probe_helper.log" 2>&1 | grep "eval@\|EXCEPTION" | cut -c1-700
fi
# Fase 2 com OUTRO personagem: o Knight 3 fica preso online depois da luta (logout recusado em
# combate e o kick por ping nao vem — cada login seguinte so' reconecta ao Player em memoria,
# ignorando posicao do banco). Um char de level baixo que esta' offline entra direto no templo.
echo "== fase 2: templo (PZ)"
PZ_ACCOUNT=${PROBE_PZ_ACCOUNT:-@test6}; PZ_CHAR=${PROBE_PZ_CHAR:-"Knight Noob 6"}
PZ_PID=$(sql "select id from players where name='$PZ_CHAR'")
if [ "$(sql "select count(*) from players_online where player_id=$PZ_PID")" != "0" ]; then echo "AVISO: $PZ_CHAR esta' online, fase 2 pulada"; exit 0; fi
sql "UPDATE players SET posx=32369, posy=32241, posz=7 WHERE id=$PZ_PID"
LOGIN2='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$PZ_ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER2='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$PZ_CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$PZ_CHAR"'")},200)})})()'
PZON='(function(){var g=window.__game,h=g.helper;window.__pz0=g.player.isInPz;h.update(function(c){c.autoTargetEnabled=true;c.magicShooterEnabled=true});return "ligados no templo, pz="+window.__pz0})()'
PZ='(function(){var g=window.__game,h=g.helper;var p=g.player.position;return {pos:p.x+","+p.y+","+p.z,pz:g.player.isInPz,states:g.player.states.toString(2),target:h.config.autoTargetEnabled,shooter:h.config.magicShooterEnabled,last:h.status.lastAction,saved:!!localStorage.getItem("elysera.helper."+g.player.id)}})()'
PROBE_EVALS="$LOGIN2@3;;$ENTER2@8;;$PZON@11;;$PZ@12;;$RESET@12.5;;$BYE@13"   node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 14 "$S/shot_helper_pz.png" "$S/probe_helper_pz.log" 2>&1 | grep "eval@1" | cut -c1-400
