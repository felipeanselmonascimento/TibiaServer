#!/bin/bash
# Sonda E2E da hunt "Yalahar - Cults" — a primeira hunt do autopilot com MAIS DE UM ANDAR.
#
# O que ela prova, em jogo:
#   1. a instancia copia os TRES andares do templo (z=9, 10 e 11) e o jogador entra no de cima;
#   2. a rota que o servidor manda tem nodes dos tres andares, com os tiles de escada na
#      sequencia (o gerador tira isso do .otbm, tools/hunt_map.py);
#   3. a ESCADA funciona na copia, NOS DOIS SENTIDOS: pisando no tile o servidor desce o
#      personagem para o z=10 e, no tile de baixo, o traz de volta para o z=9;
#   4. os spawns do XML nascem nos andares de baixo tambem;
#   5. parar devolve o jogador ao templo de Yalahar e libera o slot.
#
# O personagem de teste anda ate' a escada com o Helper em modo so'-cura (alvo e rota
# desligados): e' a unica forma de medir a escada em tempo util, porque num salao fechado com
# 45 cultistas a rota do cavebot fica em "lutando" e o boneco nao sai do lugar. Se ele morrer
# depois das checagens, tudo bem — a linha do tempo de andares ja' guardou o que interessa.
#
#   bash tools/webclient/probe_cults.sh
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
ACCOUNT=${PROBE_ACCOUNT:-@test7}; CHAR=${PROBE_CHAR:-"Druid 7"}
PW=$(docker exec otbr-db-1 sh -c 'printf %s "$MARIADB_PASSWORD"')
sql(){ docker exec otbr-db-1 mariadb -N -ucanary -p"$PW" canary -e "$1"; }
PID=$(sql "select id from players where name='$CHAR'")
[ -z "$PID" ] && { echo "personagem $CHAR nao existe"; exit 1; }
if [ "$(sql "select count(*) from players_online where player_id=$PID")" != "0" ]; then echo "AVISO: $CHAR esta' online; a posicao do banco seria ignorada"; exit 1; fi
BAG=$(sql "select sid from player_items where player_id=$PID and pid=3 limit 1")
[ -z "$BAG" ] && { echo "sem mochila no slot 3"; exit 1; }
# templo de Yalahar, vida/mana cheias e potions na mochila (sem cura o personagem de teste
# morre no primeiro bolo de cultistas e a sonda nao mede nada)
sql "UPDATE players SET posx=32787, posy=31276, posz=7, health=healthmax, mana=manamax WHERE id=$PID;
DELETE FROM player_items WHERE player_id=$PID AND itemtype IN (23375, 23373);
INSERT INTO player_items (player_id,pid,sid,itemtype,count,attributes) SELECT $PID,$BAG,COALESCE(MAX(sid),120)+1,23375,100,0x0F64 FROM player_items WHERE player_id=$PID;
INSERT INTO player_items (player_id,pid,sid,itemtype,count,attributes) SELECT $PID,$BAG,COALESCE(MAX(sid),120)+1,23375,100,0x0F64 FROM player_items WHERE player_id=$PID;
INSERT INTO player_items (player_id,pid,sid,itemtype,count,attributes) SELECT $PID,$BAG,COALESCE(MAX(sid),120)+1,23373,100,0x0F64 FROM player_items WHERE player_id=$PID;"
echo "setup: $CHAR (id $PID) no templo de Yalahar, 200 supreme health + 100 ultimate mana na bag $BAG"

LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'
# guarda a LINHA DO TEMPO de andares e o maximo de monstros visto em cada um: e' nela que a
# prova da escada fica registrada, mesmo que o personagem morra logo depois
SETUP='(function(){var g=window.__game;window.__z=[];window.__seen={};window.__checks={};var lz=null;g.events.on("changed",function(){if(!window.__game)return;var p=g.player.position;if(lz!==p.z){lz=p.z;window.__z.push({t:Math.round(performance.now()/1000),z:p.z,x:p.x,y:p.y,kills:g.autopilot.kills})}var byz={};[...g.map.allCreatures()].forEach(function(c){if(c.id!==g.player.id&&c.position.x>=40000)byz[c.position.z]=(byz[c.position.z]||0)+1});Object.keys(byz).forEach(function(z){window.__seen[z]=Math.max(window.__seen[z]||0,byz[z])})});var bag=g.player.inventory[3];if(bag&&g.containers.size===0)g.use(bag);g.helper.update(function(c){c.potions[0]={percent:95,priority:0,id:23375};c.potions[1]={percent:70,priority:1,id:23375};c.potions[2]={percent:80,priority:1,id:23373};c.spells[0]={percent:90,id:3};c.spells[1]={percent:60,id:82};c.magicShooterEnabled=true;var sp=c.shooterProfiles[c.selectedShooterProfile].spells;sp[0]={id:118,castMode:0,selfCast:false,forceCast:false,outOfCycle:false,repeatEvery:0,priority:1,creatures:4,percent:5};sp[1]={id:56,castMode:0,selfCast:false,forceCast:false,outOfCycle:false,repeatEvery:0,priority:2,creatures:3,percent:5};sp[2]={id:43,castMode:0,selfCast:false,forceCast:false,outOfCycle:false,repeatEvery:0,priority:3,creatures:1,percent:5}});g.autopilotRequestHunts();return "pronto"})()'
START='(function(){window.__game.autopilotStart("yalahar_cults");return "start yalahar_cults"})()'
# CHECK 1: entrou na copia, no andar de cima, com a rota dos tres andares
CHECK1='(function(){var g=window.__game;if(!g)return "sem sessao";var a=g.autopilot;var p=g.player.position;var r=a.route;var zs={};r.forEach(function(n){zs[n.z]=(zs[n.z]||0)+1});var c=window.__checks;c["fase hunt"]=a.phase==="hunt";c["dentro da instancia"]=p.x>=40000;c["entrou no andar de cima"]=p.z===9;c["rota nos 3 andares"]=zs[9]>0&&zs[10]>0&&zs[11]>0;c["rota volta pela escada"]=r.length>0&&r[r.length-1].z===10;return {fase:a.phase,pos:p.x+","+p.y+","+p.z,nodes:r.length,nodesPorAndar:zs,hunt:a.hunt}})()'
# piloto: leva o personagem ate' a escada de descida e, ao mudar de andar, ate' a de subida
NUDGE='(function(){var g=window.__game;if(!g)return "sem sessao";var r=g.autopilot.route;var i=-1;for(var k=0;k<r.length-1;k++){if(r[k].z!==r[k+1].z){i=k;break}}if(i<0)return "rota sem escada";g.helper.update(function(c){c.route.follow=false;c.autoTargetEnabled=false});window.__pilot&&clearInterval(window.__pilot);window.__plan=[r[i],r[r.length-1]];window.__step=0;window.__z0=g.player.position.z;window.__pilot=setInterval(function(){if(!window.__game)return;var p=g.player.position;var t=window.__plan[window.__step];if(!t)return;if(p.z!==window.__z0){window.__step++;window.__z0=p.z;return}g.cancelAttackAndFollow();g.autoWalkTo(t,{optimistic:true,quiet:true})},700);return "piloto: desce em "+r[i].x+","+r[i].y+","+r[i].z+" e sobe em "+r[r.length-1].x+","+r[r.length-1].y+","+r[r.length-1].z})()'
PUSH='(function(){var g=window.__game;if(!g)return "sem sessao (morreu ou caiu)";var p=g.player.position;var t=window.__plan&&window.__plan[window.__step];return {pos:p.x+","+p.y+","+p.z,alvo:t?t.x+","+t.y+","+t.z:"-",passo:window.__step,hp:g.player.stats.health}})()'
# CHECK 2/3: a escada nos dois sentidos, lida da linha do tempo (vale mesmo se ele ja' morreu)
CHECK23='(function(){var z=window.__z;var c=window.__checks;var desceu=-1,subiu=-1;for(var i=1;i<z.length;i++){if(desceu<0&&z[i].z===10&&z[i-1].z===9)desceu=i;if(desceu>=0&&i>desceu&&z[i].z===9&&z[i-1].z===10)subiu=i}c["desceu a escada (z9->z10)"]=desceu>=0;c["subiu de volta (z10->z9)"]=subiu>=0;c["spawn no z=9"]=(window.__seen["9"]||0)>0;c["spawn abaixo do z=9"]=(window.__seen["10"]||0)>0||(window.__seen["11"]||0)>0;return {andares:z,monstrosPorAndar:window.__seen}})()'
STOP='(function(){var g=window.__game;window.__pilot&&clearInterval(window.__pilot);if(!g)return "sem sessao";g.autopilotStop();return "stop"})()'
CHECK4='(function(){var g=window.__game;var c=window.__checks;if(g){var p=g.player.position;c["stop tira da instancia"]=p.x<40000;c["stop volta ao templo"]=p.x===32787&&p.y===31276}var ok=0,tot=0,fail=[];Object.keys(c).forEach(function(k){if(typeof c[k]==="boolean"){tot++;if(c[k])ok++;else fail.push(k)}});return {resultado:ok+"/"+tot,falhou:fail,checks:c}})()'
BYE='(function(){window.__game&&window.__game.disconnect();return "logout"})()'

EVALS="$LOGIN@3;;$ENTER@8;;$SETUP@12;;$START@14;;$CHECK1@20;;$NUDGE@22"
for t in $(seq 30 15 195); do EVALS="$EVALS;;$PUSH@$t"; done
EVALS="$EVALS;;$CHECK23@205;;$STOP@209;;$CHECK4@213;;$BYE@215"
PROBE_EVALS="$EVALS" node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 220 "$S/shot_cults.png" "$S/probe_cults.log" 2>&1 | grep "eval@\|EXCEPTION" | cut -c1-700
echo "--- log do servidor (instancia) ---"
docker logs --since 4m otbr-server-1 2>&1 | grep -i "autopilot] instancia" | tail -4
