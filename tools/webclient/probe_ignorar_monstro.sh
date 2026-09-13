#!/bin/bash
# Sonda E2E da lista "nunca atacar" do Helper (alvo automatico ignora por NOME).
#
# Pedido do Felipe: digitar o nome de um monstro e o alvo automatico nunca marcar ele.
# A regra mora no `ignoresMonster` (HelperConfig) e e' aplicada no `checkAutoTarget`
# (HelperEngine); a edicao e' o componente MonsterIgnoreList, que aparece na secao Ataca sozinho
# do desktop e na secao "Ataca sozinho" do celular.
#
# Aqui a prova e' de ponta a ponta, COM MONSTRO DE VERDADE: um god invoca dois bichos ao
# lado do personagem, o nome de um deles entra na lista, e a sonda confere que o `attack`
# sai para o OUTRO. Depois o nome do alvo vivo entra na lista e o Helper tem que largar.
#
#   bash tools/webclient/probe_ignorar_monstro.sh
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-ignorar}"; mkdir -p "$S"
ACCOUNT=${PROBE_ACCOUNT:-@test15}; CHAR=${PROBE_CHAR:-"Knight Noob 15"}
FALHAS=0
ok(){ echo "  OK: $1"; }
falha(){ echo "  FALHOU: $1"; FALHAS=$((FALHAS+1)); }
tem(){ case "$1" in *"$2"*) ok "$3";; *) falha "$3 -- nao aconteceu";; esac; }

PW=$(docker exec otbr-db-1 sh -c 'printf %s "$MARIADB_PASSWORD"')
sql(){ docker exec otbr-db-1 mariadb -N -ucanary -p"$PW" canary -e "$1" 2>/dev/null; }
PID=$(sql "select id from players where name='$CHAR'")
[ -z "$PID" ] && { echo "personagem $CHAR nao existe"; exit 1; }
[ "$(sql "select count(*) from players_online where player_id=$PID")" != "0" ] && { echo "$CHAR esta' online"; exit 1; }
# god por SQL para poder usar /m (a trap devolve ao fim, como no probe do imbuement)
GRUPO=$(sql "select group_id from players where id=$PID")
TIPO=$(sql "select a.type from accounts a join players p on p.account_id=a.id where p.id=$PID")
devolve(){ sql "update players set group_id=$GRUPO where id=$PID; update accounts a join players p on p.account_id=a.id set a.type=$TIPO where p.id=$PID;"; }
trap devolve EXIT
sql "update players set group_id=6 where id=$PID; update accounts a join players p on p.account_id=a.id set a.type=6 where p.id=$PID;"

LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado"})()'
ENTER='(function(){var li=[].slice.call(document.querySelectorAll("[data-testid=character-list] li button")).find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou")},200)})})()'
# dois bichos ao lado: o Rat fica na lista, o Cave Rat e' quem deve ser atacado
INVOCA='(function(){var g=window.__game;g.say("/m Rat,2");setTimeout(function(){g.say("/m Cave Rat,3")},700);
  return new Promise(function(r){setTimeout(function(){
    var nomes=[];g.map.allCreatures().forEach(function(c){if(c.creatureType===1)nomes.push(c.name+"#"+c.id)});
    r({monstros:nomes})},2500)})})()'
# a lista pela INTERFACE (o campo e o +), nao por config crua
DIGITA='(function(){var box=document.querySelector("[data-testid=target-ignore]");if(!box)return "SEM CAIXA";
  var inp=box.querySelector("[data-testid=ignore-input]"),add=box.querySelector("[data-testid=ignore-add]");
  var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;
  s.call(inp,"  rat  ");inp.dispatchEvent(new Event("input",{bubbles:true}));add.click();
  return new Promise(function(r){setTimeout(function(){
    var g=window.__game;
    g.helper.setEnabled(true);
    g.helper.update(function(c){c.autoTargetEnabled=true;c.autoTargetMode=1});
    r({config:g.helper.config.targetIgnore.slice(),
       chips:[].slice.call(box.querySelectorAll(".mil-chips li span")).map(function(x){return x.textContent})})},400)})})()'
ALVO='(function(){var g=window.__game;var c=g.player.attackingId?g.map.getCreatureById(g.player.attackingId):null;
  return {atacando:c?c.name:"",motivo:g.helper.status.reasons.target||""}})()'
# agora o nome do alvo VIVO entra na lista: o Helper tem que largar na hora
LARGA='(function(){var g=window.__game;var c=g.player.attackingId?g.map.getCreatureById(g.player.attackingId):null;
  if(!c)return "sem alvo para largar";
  var nome=c.name;
  g.helper.update(function(cfg){cfg.targetIgnore=cfg.targetIgnore.concat([nome])});
  return new Promise(function(r){setTimeout(function(){
    var d=g.player.attackingId?g.map.getCreatureById(g.player.attackingId):null;
    r({largou:nome,agora:d?d.name:"",motivo:g.helper.status.reasons.target||""})},1500)})})()'
LIMPA='(function(){var g=window.__game;g.helper.update(function(c){c.targetIgnore=[]});g.helper.setEnabled(false);g.say("/m 0");return "limpo"})()'
BYE='(function(){if(window.__game)window.__game.disconnect();return "fim"})()'

rodada(){ # $1 nome  $2 flags de tela  $3 como abrir a caixa
  local NOME=$1 ABRE=$3
  echo "$NOME:"
  env $2 PROBE_EVALS="$LOGIN@8;;$ENTER@16;;$ABRE@38;;$INVOCA@41;;$DIGITA@45;;$ALVO@49;;$LARGA@51;;$LIMPA@54;;$BYE@56" \
    node "$(dirname "$0")/../web/headless_probe.mjs" "http://localhost:5173/" 58 "$S/shot_$NOME.png" "$S/$NOME.log" >"$S/out_$NOME.txt" 2>&1
  local I D A L
  I=$(grep -o "\[eval@41s\].*" "$S/out_$NOME.txt"); D=$(grep -o "\[eval@45s\].*" "$S/out_$NOME.txt")
  A=$(grep -o "\[eval@49s\].*" "$S/out_$NOME.txt"); L=$(grep -o "\[eval@51s\].*" "$S/out_$NOME.txt")
  echo "  $I" | cut -c1-200; echo "  $D" | cut -c1-200; echo "  $A" | cut -c1-200; echo "  $L" | cut -c1-200
  case "$D" in *"SEM CAIXA"*|"") falha "a caixa de ignorar nao apareceu nessa tela"; return;; esac
  tem "$I" 'Rat' "o god invocou os bichos"
  tem "$D" '"config":["rat"]' "o nome entrou na lista pelo campo (com espaco em volta aparado)"
  tem "$D" '"chips":["rat"]' "a etiqueta apareceu na tela"
  tem "$A" '"atacando":"Cave Rat"' "atacou o Cave Rat e pulou o Rat da lista"
  tem "$L" '"largou":"Cave Rat"' "o alvo vivo entrou na lista"
  tem "$L" '"agora":""' "o Helper largou o alvo que virou ignorado"
  # o motivo nao pode mais dizer "atacando" (o texto antigo ficava na tela depois de
  # largar). Qual dos motivos aparece depende do que sobrou por perto: pode ser a lista
  # de ignorados ou monstro sem linha de visao (bicho de sonda antiga vagando pelo mapa)
  case "$L" in
    *'"motivo":"atacando'*) falha "o motivo ficou preso no alvo antigo";;
    *ignorados*|*"linha de visao"*|*"nenhum monstro"*) ok "o motivo explica por que nao ha' alvo";;
    *) falha "motivo inesperado depois de largar";;
  esac
  sleep 10   # o server segura o personagem em memoria depois do logout
}

# desktop: item Helper na sidebar -> secao Ataca sozinho; celular: gaveta Helper -> Ataca sozinho
ABRE_DESK='(function(){var b=[].slice.call(document.querySelectorAll(".sb-item")).find(function(x){return /helper/i.test(x.textContent)});if(!b)return "sem item helper";b.click();
  return new Promise(function(r){setTimeout(function(){var t=[].slice.call(document.querySelectorAll("[role=tab]")).find(function(x){return /ataca sozinho/i.test(x.textContent)});if(t)t.click();setTimeout(function(){r("ataca sozinho")},300)},400)})})()'
ABRE_CEL='(function(){var b=document.querySelector("[data-testid=tab-helper]");if(!b)return "sem gaveta";b.click();
  return new Promise(function(r){setTimeout(function(){
    var f=[].slice.call(document.querySelectorAll(".hq-fn-txt")).find(function(x){return /ataca sozinho/i.test(x.textContent)});
    if(f)f.click();setTimeout(function(){r("secao alvo")},300)},400)})})()'

rodada desktop "PROBE_SIZE=1400,980" "$ABRE_DESK"
rodada celular "PROBE_SIZE=900,420 PROBE_EMULATE=844x390@2" "$ABRE_CEL"

echo
[ "$FALHAS" = "0" ] && echo "sonda de ignorar monstro: tudo verde" || { echo "sonda de ignorar monstro: $FALHAS falha(s)"; exit 1; }
