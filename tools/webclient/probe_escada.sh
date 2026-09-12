#!/bin/bash
# Sonda E2E: o personagem NAO pode sumir ao subir ou descer escada.
#
# O servidor manda toda troca de andar como TELEPORTE — `Map::moveCreature` reprova z em
# `areInRange<1, 1, 0>`, entao sai `RemoveTileThing` (0x6C) + descricao de mapa INTEIRA
# (0x64, ~17 KB), nunca 0xBE/0xBF. O webclient punha o jogador no andar novo mas deixava o
# `player.walk` apontando para o tile do andar velho, e a camera do renderer segue o
# `walk.to`: a camera ficava no andar de tras, o laco de desenho nunca visitava o tile do
# jogador e ele nao era desenhado em andar NENHUM ate' a animacao velha vencer — um passo
# inteiro de sumico (~340 ms num personagem de level 1, mais em chao pesado).
#
# A sonda instrumenta o `drawCreature` do renderer e conta os QUADROS em que o jogador nao
# foi desenhado, nos dois sentidos, com click-to-walk (que e' o pior caso: `autoWalkTo` nao
# faz prewalk, entao o 0x6D recria a animacao um instante antes do teleporte chegar).
# Regra do OTClient (`Creature::onAppear`): so' e' passo se for adjacente E no mesmo andar.
#
#   bash tools/webclient/probe_escada.sh
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-escada}"; mkdir -p "$S"
PW=$(docker exec otbr-db-1 sh -c 'printf %s "$MARIADB_PASSWORD"')
sql(){ docker exec otbr-db-1 mariadb -N -ucanary -p"$PW" canary -e "$1" 2>/dev/null; }
FALHAS=0

# $1 conta  $2 personagem  $3 x,y,z de onde ele parte  $4 x,y,z do tile de escada
rodada(){
  local ACCOUNT=$1 CHAR=$2 DE=$3 ESCADA=$4
  local PID; PID=$(sql "select id from players where name='$CHAR'")
  [ -z "$PID" ] && { echo "  personagem $CHAR nao existe"; FALHAS=$((FALHAS+1)); return; }
  [ "$(sql "select count(*) from players_online where player_id=$PID")" != "0" ] && { echo "  $CHAR esta' online"; FALHAS=$((FALHAS+1)); return; }
  local X=${DE%%,*} R=${DE#*,}; local Y=${R%%,*} Z=${R#*,}
  local EX=${ESCADA%%,*} ER=${ESCADA#*,}; local EY=${ER%%,*} EZ=${ER#*,}
  sql "UPDATE players SET posx=$X, posy=$Y, posz=$Z, health=healthmax, mana=manamax WHERE id=$PID;"

  local LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado"})()'
  local ENTER='(function(){var li=[].slice.call(document.querySelectorAll("[data-testid=character-list] li button")).find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou")},200)})})()'
  # marca todo quadro em que o JOGADOR foi desenhado (o renderer chama drawCreature por criatura)
  local HOOK='(function(){var g=window.__game,R=window.__renderer;var orig=R.drawCreature||Object.getPrototypeOf(R).drawCreature;
    if(!orig)return "sem drawCreature";window.__seen=false;window.__q=[];window.__t0=Date.now();
    R.drawCreature=function(c){if(c===g.player)window.__seen=true;return orig.apply(R,arguments)};
    (function loop(){requestAnimationFrame(function(){var pl=g.player;
      window.__q.push([Date.now()-window.__t0,window.__seen?1:0,pl.position.z,R.last&&R.last.cam?R.last.cam.z:-1].join(" "));
      window.__seen=false;loop()})})();
    return {z0:g.player.position.z,de:g.player.position.x+","+g.player.position.y,passoMs:g.parser.stepDuration(g.player,{x:'"$EX"',y:'"$EY"',z:'"$EZ"'})}})()'
  local PASSO='(function(){window.__q=[];window.__t0=Date.now();var ok=window.__game.autoWalkTo({x:'"$EX"',y:'"$EY"',z:'"$EZ"'});return "click-to-walk="+ok})()'
  local VEREDITO='(function(){var g=window.__game,q=window.__q,inv=[];for(var i=0;i<q.length;i++)if(q[i].split(" ")[1]==="0")inv.push(q[i]);
    return {andarFinal:g.player.position.z,quadros:q.length,invisiveis:inv.length,primeiro:inv[0]||"-",ultimo:inv[inv.length-1]||"-"}})()'
  local BYE='(function(){window.__game.disconnect();return "fim"})()'
  PROBE_EVALS="$LOGIN@6;;$ENTER@12;;$HOOK@19;;$PASSO@21;;$VEREDITO@27;;$BYE@29" \
    node "$(dirname "$0")/../web/headless_probe.mjs" "http://localhost:5173/" 31 "$S/shot_$CHAR.png" "$S/$CHAR.log" >"$S/out_$CHAR.txt" 2>&1
  local L; L=$(grep "eval@19s\|eval@27s" "$S/out_$CHAR.txt" | tr '\n' ' ')
  echo "  $L"
  # o server guarda o personagem em memoria um tempo depois do logout: `UPDATE players`
  # logo apos outra sonda pode ser sobrescrito e a rodada comecaria no andar errado
  local Z0; Z0=$(grep -o '"z0":[0-9]*' "$S/out_$CHAR.txt" | head -1 | cut -d: -f2)
  if [ "$Z0" != "$Z" ]; then echo "  FALHOU: entrou no andar $Z0 em vez de $Z (posicao do banco sobrescrita; esperar o logout e repetir)"; FALHAS=$((FALHAS+1)); return; fi
  local INV; INV=$(grep -o '"invisiveis":[0-9]*' "$S/out_$CHAR.txt" | head -1 | cut -d: -f2)
  local ZF; ZF=$(grep -o '"andarFinal":[0-9]*' "$S/out_$CHAR.txt" | head -1 | cut -d: -f2)
  if [ "$ZF" != "$EZ2" ] && [ -n "$EZ2" ]; then echo "  FALHOU: nao trocou de andar (andar final $ZF)"; FALHAS=$((FALHAS+1)); return; fi
  if [ -z "$INV" ]; then echo "  FALHOU: sonda nao respondeu"; FALHAS=$((FALHAS+1)); return; fi
  if [ "$INV" != "0" ]; then echo "  FALHOU: $INV quadros sem o personagem na tela"; FALHAS=$((FALHAS+1)); return; fi
  echo "  OK: nenhum quadro sem o personagem"
}

echo "descendo a escada de Thais (7 -> 8):"
EZ2=8 rodada "${DESC_ACCOUNT:-@test12}" "${DESC_CHAR:-Rook Noob 12}" 32332,32256,7 32332,32255,7
echo "subindo a escada de Thais (8 -> 7):"
EZ2=7 rodada "${ASC_ACCOUNT:-@test13}" "${ASC_CHAR:-Rook Noob 13}" 32328,32201,8 32328,32200,8
echo
[ "$FALHAS" = "0" ] && echo "sonda da escada: 2/2" || { echo "sonda da escada: $FALHAS falha(s)"; exit 1; }
