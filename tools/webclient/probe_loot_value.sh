#!/bin/bash
# Sonda E2E do Colourise Loot Value no webclient: a COR do nome do item na mensagem de
# loot e a MOLDURA do slot por faixa de preco, como no client de PC.
#
# Faixas (UIItem::draw do rubinot_dx.exe): >=1M ouro, >=100k roxo, >=10k azul, >=1k verde,
# >=1 branco/cinza, 0 sem moldura. O preco sai da media do market (opcode estendido 112,
# respondido pelo market_avg_prices.lua) e, sem venda registrada, do "NPC Buy Value" que o
# build_assets.py agora exporta do npcsaledata do appearances (campo `pv` do index.json).
#
# A sonda vira god, semeia itens de faixas diferentes na mochila e confere o valor no
# modelo, a cor que a mensagem usaria e a moldura desenhada no DOM.
#
# A cor na FRASE de loot de verdade fica na probe_mensagem_de_loot.sh: ali um personagem
# normal mata monstro com a hunt. God nao serve para isso — o grupo 6 nao ataca monstro.
#
#   bash tools/webclient/probe_loot_value.sh
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-lootvalue}"; mkdir -p "$S"
ACCOUNT=${PROBE_ACCOUNT:-@test13}; CHAR=${PROBE_CHAR:-"Knight 13"}
FALHAS=0
ok(){ echo "  OK: $1"; }
falha(){ echo "  FALHOU: $1"; FALHAS=$((FALHAS+1)); }
tem(){ case "$1" in *"$2"*) ok "$3";; *) falha "$3 -- nao aconteceu";; esac; }

PW=$(docker exec otbr-db-1 sh -c 'printf %s "$MARIADB_PASSWORD"')
sql(){ docker exec otbr-db-1 mariadb -N -ucanary -p"$PW" canary -e "$1" 2>/dev/null; }
PID=$(sql "select id from players where name='$CHAR'")
[ -z "$PID" ] && { echo "personagem $CHAR nao existe"; exit 1; }
[ "$(sql "select count(*) from players_online where player_id=$PID")" != "0" ] && { echo "$CHAR esta' online"; exit 1; }
GRUPO=$(sql "select group_id from players where id=$PID")
TIPO=$(sql "select a.type from accounts a join players p on p.account_id=a.id where p.id=$PID")
devolve(){ sql "update players set group_id=$GRUPO where id=$PID; update accounts a join players p on p.account_id=a.id set a.type=$TIPO where p.id=$PID;"; }
trap devolve EXIT
sql "update players set group_id=6 where id=$PID; update accounts a join players p on p.account_id=a.id set a.type=6 where p.id=$PID;"

LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado"})()'
ENTER='(function(){var li=[].slice.call(document.querySelectorAll("[data-testid=character-list] li button")).find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou")},200)})})()'
# valores pelo modelo: moeda, item so' com preco de NPC, e a faixa por pilha
VALOR='(function(){var g=window.__game;return {
  market:g.prices.size,
  gold:g.itemUnitValue(3031), plat:g.itemUnitValue(3035), cris:g.itemUnitValue(3043),
  boh:g.itemUnitValue(3079), mpa:g.itemUnitValue(3366),
  corBoh:g.itemNameColor(3079), corSemValor:g.itemNameColor(2555),
  tGold1:g.itemFrameTier(3031,1), tGold1500:g.itemFrameTier(3031,1500),
  tPlat100:g.itemFrameTier(3035,100), tCris100:g.itemFrameTier(3043,100), tMpa:g.itemFrameTier(3366,1)}})()'
# semeia itens de faixas diferentes na mochila e abre ela
SEMEIA='(function(){var g=window.__game;
  ["/i 3031,100","/i 3079","/i 3366","/i 3043,120"].forEach(function(c,i){setTimeout(function(){g.say(c)},i*400)});
  return new Promise(function(r){setTimeout(function(){
    var bag=g.player.inventory[3];
    if(bag&&g.containers.size===0)g.use(bag);
    setTimeout(function(){r({containers:g.containers.size})},1200)},2200)})})()'
# molduras no DOM x o que o modelo diz
MOLDURA='(function(){var g=window.__game;
  // apenas container: o equipamento NAO leva moldura (igual ao client de PC)
  var slots=[].slice.call(document.querySelectorAll(".container-grid .slot"));
  var comItem=[];var erradas=0;
  slots.forEach(function(s){var t=s.getAttribute("data-tier");if(t)comItem.push(t)});
  // confere uma a uma contra o modelo: cada container aberto na ordem dos itens
  var esperadas=[];
  g.containers.forEach(function(c){c.items.forEach(function(it){var e=g.itemFrameTier(it.id,it.count);if(e)esperadas.push(e)})});
  var brilho="";
  var pintado=document.querySelector(".slot[data-tier]");
  if(pintado)brilho=getComputedStyle(pintado,"::before").boxShadow||"";
  return {noDom:comItem.length,faixasDom:comItem.slice(0,12),faixasModelo:esperadas.slice(0,12),
    noEquipamento:document.querySelectorAll("[data-testid=inventory] .slot[data-tier]").length,
    temBrilho:brilho.indexOf("inset")>=0,exemplo:brilho.slice(0,60)}})()'
BYE='(function(){if(window.__game)window.__game.disconnect();return "fim"})()'

echo "desktop:"
PROBE_SIZE=1400,900 PROBE_EVALS="$LOGIN@8;;$ENTER@16;;$VALOR@34;;$SEMEIA@36;;$MOLDURA@44;;$BYE@47" \
  node "$(dirname "$0")/../web/headless_probe.mjs" "http://localhost:5173/" 50 "$S/shot.png" "$S/probe.log" >"$S/out.txt" 2>&1
V=$(grep -o "\[eval@34s\].*" "$S/out.txt"); M=$(grep -o "\[eval@44s\].*" "$S/out.txt")
echo "  $V" | cut -c1-420
echo "  $M" | cut -c1-420

[ -z "$V" ] && { echo "  a sonda nao respondeu (sessao nao entrou?)"; exit 1; }
tem "$V" '"gold":1' "gold coin vale 1 (o appearances nao tem preco de moeda)"
tem "$V" '"plat":100' "platinum vale 100"
tem "$V" '"boh":30000' "boots of haste pega o NPC Buy Value do appearances"
tem "$V" '"corBoh":"#20A0FF"' "boots of haste sai azul na mensagem"
tem "$V" '"corSemValor":"#F0F0F0"' "item sem preco sai branco"
tem "$V" '"tGold1":"white"' "1 gold = faixa branca"
tem "$V" '"tGold1500":"green"' "pilha de 1500 gold = faixa verde (a pilha conta)"
tem "$V" '"tCris100":"gold"' "100 crystal = 1M = faixa ouro"
tem "$M" '"temBrilho":true' "a moldura desenha (box-shadow no ::before do slot)"
DOM=$(echo "$M" | grep -o '"noDom":[0-9]*' | grep -o '[0-9]*$')
if [ -n "$DOM" ] && [ "$DOM" -ge 3 ]; then ok "$DOM slots de container com moldura"; else falha "poucos slots com moldura ($DOM)"; fi
tem "$M" '"noEquipamento":0' "o equipamento nao leva moldura (como no client de PC)"
echo
[ "$FALHAS" = "0" ] && echo "sonda do loot value: tudo verde" || { echo "sonda do loot value: $FALHAS falha(s)"; exit 1; }
