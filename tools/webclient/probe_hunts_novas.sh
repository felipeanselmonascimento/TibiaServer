#!/bin/bash
# Sonda E2E das hunts novas do autopilot (faixa 100-130 de sorcerer, 2026-09-13):
# Banuta, The Spike, Asura Palace, Krailos, Glooth Bandits e Wyrms.
#
# Para cada uma: liga pelo mesmo caminho do botao (autopilotStart), espera a fase `hunt`,
# confere que o personagem caiu DENTRO da copia (x >= 40000) e no andar certo, conta os
# monstros a vista e desliga, conferindo a volta ao ponto de PARTIDA (o servidor devolve
# para onde o jogador ligou a hunt; o templo da hunt so' vale quando ele liga de dentro de
# uma copia) e que ninguem MORREU no caminho — morte deixa o client parado na tela de morte
# com a fase "hunt" congelada, e foi assim que a Asura Palace do andar 10 enganou.
#
# Usa um Knight level 500 comum (grupo 1): conta god nao serve, monstro ignora god.
#
#   bash tools/webclient/probe_hunts_novas.sh [banuta,spike,...]
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-hunts}"; mkdir -p "$S"
ACCOUNT=${PROBE_ACCOUNT:-@test8}; CHAR=${PROBE_CHAR:-"Knight 8"}
LISTA=${1:-banuta,spike,asura,krailos,glooth,wyrms}
FALHAS=0
ok(){ echo "  OK: $1"; }
falha(){ echo "  FALHOU: $1"; FALHAS=$((FALHAS+1)); }

PW=$(docker exec otbr-db-1 sh -c 'printf %s "$MARIADB_PASSWORD"')
sql(){ docker exec otbr-db-1 mariadb -N -ucanary -p"$PW" canary -e "$1" 2>/dev/null; }
PID=$(sql "select id from players where name='$CHAR'")
[ -z "$PID" ] && { echo "personagem $CHAR nao existe"; exit 1; }
[ "$(sql "select count(*) from players_online where player_id=$PID")" != "0" ] && { echo "$CHAR esta' online"; exit 1; }
[ "$(sql "select group_id from players where id=$PID")" != "1" ] && { echo "$CHAR nao e' grupo 1 (god nao serve para cacar)"; exit 1; }
# parte do templo de Thais com vida cheia
sql "UPDATE players SET posx=32369, posy=32241, posz=7, health=healthmax, mana=manamax WHERE id=$PID;"
MORTES_ANTES=$(sql "select count(*) from player_deaths where player_id=$PID")

LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado"})()'
ENTER='(function(){var li=[].slice.call(document.querySelectorAll("[data-testid=character-list] li button")).find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou")},200)})})()'
# o autopilot entrega a luta ao HELPER: sem preset de cura o personagem apanha parado ate'
# morrer (o Knight morreu para glooth bandit assim). exura med ico 80% + exura gran ico 50%.
CATALOGO='(function(){var g=window.__game;g.helper.setEnabled(true);g.helper.update(function(c){c.spells[0]={percent:80,id:239};c.spells[1]={percent:50,id:158}});g.autopilotRequestHunts();return new Promise(function(r){setTimeout(function(){r({hunts:g.autopilot.hunts.map(function(h){return h.key+":"+h.minLevel+"-"+h.maxLevel})})},2500)})})()'

# uma rodada por hunt: liga, espera a fase hunt, mede, desliga e espera a volta
rodada(){ # $1 = chave da hunt
  echo '(function(){var g=window.__game;var chave="'"$1"'";
  var espera=function(teste,max){return new Promise(function(r){var n=0;var t=setInterval(function(){n++;if(teste()||n>max){clearInterval(t);r(n<=max)}},500)})};
  g.autopilotStart(chave);
  return espera(function(){return g.autopilot.phase==="hunt"},60).then(function(chegou){
    return new Promise(function(r){setTimeout(function(){
      var p=g.player.position;var bichos={};
      g.map.allCreatures().forEach(function(c){if(c.creatureType===1&&c.position.z===p.z&&g.map.isOnMap(c))bichos[c.name]=(bichos[c.name]||0)+1});
      var dentro={chave:chave,chegou:chegou,fase:g.autopilot.phase,texto:g.autopilot.text,pos:p.x+","+p.y+","+p.z,instancia:p.x>=40000,bichos:bichos};
      g.autopilotStop();
      espera(function(){return g.autopilot.phase==="stopped"&&g.player.position.x<40000},40).then(function(voltou){
        var q=g.player.position;dentro.voltou=voltou;dentro.volta=q.x+","+q.y+","+q.z;r(dentro)})},2500)})})})()'
}

IFS=',' read -ra HUNTS <<< "$LISTA"
EVALS="$LOGIN@8;;$ENTER@16;;$CATALOGO@34"
T=38
for h in "${HUNTS[@]}"; do EVALS="$EVALS;;$(rodada "$h")@$T"; T=$((T+55)); done
EVALS="$EVALS;;(function(){if(window.__game)window.__game.disconnect();return \"fim\"})()@$T"
DUR=$((T+4))
echo "rodando ${#HUNTS[@]} hunt(s) em ~${DUR}s"
PROBE_SIZE="1280,800" PROBE_EVALS="$EVALS" node "$(dirname "$0")/../web/headless_probe.mjs" "http://localhost:5173/" "$DUR" "$S/shot.png" "$S/probe.log" >"$S/out.txt" 2>&1

grep -o "\[eval@34s\].*" "$S/out.txt" | cut -c1-400
declare -A ANDAR=( [banuta]=15 [spike]=15 [asura]=9 [krailos]=11 [glooth]=12 [wyrms]=14 )
T=38
for h in "${HUNTS[@]}"; do
  L=$(grep -o "\[eval@${T}s\].*" "$S/out.txt")
  echo "$h:"; echo "  $L" | cut -c1-420
  case "$L" in *'"chegou":true'*) ok "fase hunt";; *) falha "nao chegou na fase hunt";; esac
  case "$L" in *'"instancia":true'*) ok "caiu dentro da copia";; *) falha "fora da instancia";; esac
  Z=$(echo "$L" | grep -o '"pos":"[0-9]*,[0-9]*,[0-9]*"' | grep -o '[0-9]*"$' | tr -d '"')
  if [ "$Z" = "${ANDAR[$h]}" ]; then ok "andar ${ANDAR[$h]}"; else falha "andar $Z (esperado ${ANDAR[$h]})"; fi
  case "$L" in *'"bichos":{}'*|"") falha "nenhum monstro a vista";; *) ok "monstros nasceram";; esac
  case "$L" in *'"voltou":true'*) ok "desligou e saiu da copia";; *) falha "nao saiu da copia ao desligar";; esac
  T=$((T+55))
done
sleep 8
MORTES=$(( $(sql "select count(*) from player_deaths where player_id=$PID") - MORTES_ANTES ))
if [ "$MORTES" = "0" ]; then ok "ninguem morreu nas hunts"; else
  falha "$MORTES morte(s): $(sql "select concat(killed_by,' (level ',level,')') from player_deaths where player_id=$PID order by time desc limit $MORTES" | tr '
' ';')"; fi
echo
[ "$FALHAS" = "0" ] && echo "sonda das hunts novas: tudo verde" || { echo "sonda das hunts novas: $FALHAS falha(s)"; exit 1; }
