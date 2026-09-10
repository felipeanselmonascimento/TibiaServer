#!/bin/bash
# Sonda E2E das PAGINAS do container. A loot pouch (e a store inbox) do Canary mostram
# 32 itens por vez e guardam milhares (`Container::hasPagination`, maxSize 32 +
# LOOTPOUCH_MAXLIMIT). O webclient desenhava so' a pagina atual, sem nenhum sinal de que
# havia mais — 32 slots ocupados davam a impressao de bolsa cheia. Agora ha' abas de
# pagina (opcode 0xCC, ClientSeekInContainer) e a contagem do total.
#
# Setup por SQL (personagem OFFLINE): 40 moedas de 1 gp dentro da loot pouch, para a
# bolsa ter 2 paginas. E' idempotente — cada rodada zera as moedas de 1 gp e repoe.
#   bash tools/webclient/probe_container_pages.sh ["Knight Noob 2"] [@test2]
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-contpages}"; mkdir -p "$S"
CHAR=${1:-"Knight Noob 2"}; ACCOUNT=${2:-${PROBE_ACCOUNT:-@test2}}
export PROBE_SIZE=${PROBE_SIZE:-900,420}
export PROBE_UA="Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

PW=$(docker exec otbr-db-1 sh -c 'printf %s "$MARIADB_PASSWORD"')
sql(){ docker exec otbr-db-1 mariadb -N -ucanary -p"$PW" canary -e "$1"; }
PID=$(sql "select id from players where name='$CHAR'")
[ -z "$PID" ] && { echo "sem personagem $CHAR"; exit 1; }
[ "$(sql "select count(*) from players_online where player_id=$PID")" != "0" ] && { echo "AVISO: $CHAR esta' online; o banco seria ignorado"; exit 1; }
POUCH=$(sql "select sid from player_items where player_id=$PID and itemtype=23721 limit 1")
[ -z "$POUCH" ] && { echo "sem loot pouch (itemtype 23721) em $CHAR"; exit 1; }
Q="DELETE FROM player_items WHERE player_id=$PID AND pid=$POUCH AND itemtype=3031 AND count=1;"
for i in $(seq 1 40); do Q="$Q INSERT INTO player_items (player_id,pid,sid,itemtype,count,attributes) SELECT $PID,$POUCH,COALESCE(MAX(sid),200)+1,3031,1,0x0F01 FROM player_items WHERE player_id=$PID;"; done
sql "$Q"
echo "setup: loot pouch sid $POUCH de $CHAR com $(sql "select count(*) from player_items where player_id=$PID and pid=$POUCH") itens"

LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado"})()'
ENTER='(function(){var li=[].slice.call(document.querySelectorAll("[data-testid=character-list] li button")).find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'

# purse (store inbox) -> loot pouch aberta numa janela propria.
# ATENCAO: usar um container que JA' esta' aberto FECHA ele (Actions::useItem e' um
# interruptor) — e o Canary lembra os containers abertos entre logins. Por isso cada
# passo so' usa o item se a janela ainda nao estiver aberta.
ABRE='(function(){var g=window.__game;
  window.__acha=function(re){var out=null;g.containers.forEach(function(c){if(re.test(c.name))out=c});return out};
  window.__pouch=function(){return window.__acha(/loot pouch/i)};
  window.__abas=function(){var c=window.__pouch();if(!c)return null;
    var f=document.querySelector("[data-testid=container-pages-"+c.id+"]");
    return {existe:!!f,abas:f?f.querySelectorAll(".pg-tabs button").length:0,
      atual:f?(f.querySelector(".pg-tabs button.on")||{}).textContent:null,
      contagem:(document.querySelector("[data-testid=container-count-"+c.id+"]")||{}).textContent||null}};
  var purse=g.player.inventory[11]; if(!purse)return "sem purse";
  // no celular os paineis de container existem apenas com a gaveta MOCHILA aberta
  var aba=document.querySelector("[data-testid=tab-bag]"); if(aba)aba.click();
  if(!window.__acha(/store inbox/i))g.use(purse);
  return new Promise(function(r){setTimeout(function(){
    var inbox=window.__acha(/store inbox/i);
    if(!inbox)return r("store inbox nao abriu");
    var p=inbox.items.filter(function(i){return i.type.isContainer})[0];
    if(!p&&!window.__pouch())return r("sem loot pouch dentro da purse");
    if(!window.__pouch())g.use(p);
    setTimeout(function(){var c=window.__pouch();r(c?{nome:c.name,capacidade:c.capacity,total:c.size,primeiro:c.firstIndex,paginado:c.hasPages,itensNaTela:c.items.length,ui:window.__abas()}:"loot pouch nao abriu")},1200)},1200)})})()'

# clica na aba da pagina 2 e confere que o SERVIDOR respondeu com o firstIndex novo
PAGINA2='(function(){var c=window.__pouch();if(!c)return "sem pouch";
  var b=document.querySelector("[data-testid=container-page-"+c.id+"-1]");if(!b)return "sem aba 2";
  var idsAntes=c.items.map(function(i){return i.id+":"+i.count}).join(",");
  b.click();
  return new Promise(function(r){setTimeout(function(){var n=window.__pouch();
    r({primeiroAntes:c.firstIndex,primeiroDepois:n.firstIndex,virou:n.firstIndex===32,
      itensNaTela:n.items.length,mudouConteudo:n.items.map(function(i){return i.id+":"+i.count}).join(",")!==idsAntes,ui:window.__abas()})},2000)})})()'

VOLTA='(function(){var c=window.__pouch();var b=document.querySelector("[data-testid=container-page-"+c.id+"-0]");if(!b)return "sem aba 1";b.click();
  return new Promise(function(r){setTimeout(function(){var n=window.__pouch();r({primeiro:n.firstIndex,voltou:n.firstIndex===0,ui:window.__abas()})},2000)})})()'

# mochila comum (backpack) nao ganha paginacao nenhuma
COMUM='(function(){var g=window.__game;
  if(!window.__acha(/backpack|bag/i))g.use(g.player.inventory[3]);
  return new Promise(function(r){setTimeout(function(){var c=window.__acha(/backpack|bag/i);
    if(!c)return r("nenhuma mochila comum aberta");
    r({nome:c.name,paginado:c.hasPages,itens:c.items.length,rodape:!!document.querySelector("[data-testid=container-pages-"+c.id+"]"),semPaginacao:!c.hasPages&&!document.querySelector("[data-testid=container-pages-"+c.id+"]")})},1500)})})()'

BYE='(function(){window.__game.disconnect();return "fim"})()'

PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$ABRE@16;;$PAGINA2@21;;$VOLTA@26;;$COMUM@31;;$BYE@33" \
  node "$(dirname "$0")/../web/headless_probe.mjs" "http://localhost:5173/?ui=mobile" 35 "$S/shot.png" "$S/contpages.log" 2>&1 \
  | grep "eval@\|EXCEPTION" | cut -c1-460
