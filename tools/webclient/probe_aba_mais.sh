#!/bin/bash
# Sonda E2E da aba "Mais" (VIP, Opcoes e Hotkeys) no desktop e no celular.
#
# Os tres painieis passaram a dividir a mesma pele (components/MorePanels.css): cartao
# dobravel com cabecalho de verdade no lugar do triangulo do <details>, chip de contagem,
# controle segmentado e campos altos. A sonda cobre o que da' para errar sem aparecer: o
# <details> abrindo e fechando, o segmentado trocando a luz do mapa, as 36 hotkeys
# divididas nos 3 grupos (o nome inteiro "Shift+F12" nao cabe no chip, por isso o grupo)
# e o VIP entrando e saindo da lista.
#
#   bash tools/webclient/probe_aba_mais.sh
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-abamais}"; mkdir -p "$S"
ACCOUNT=${PROBE_ACCOUNT:-@test14}; CHAR=${PROBE_CHAR:-"Knight 14"}
FALHAS=0
ok(){ echo "  OK: $1"; }
falha(){ echo "  FALHOU: $1"; FALHAS=$((FALHAS+1)); }
tem(){ case "$1" in *"$2"*) ok "$3";; *) falha "$3 -- nao aconteceu";; esac; }
# numero de um campo do JSON, sem backreference de sed (grep -o basta)
num(){ echo "$1" | grep -o "\"$2\":[0-9]*" | grep -o '[0-9]*$'; }

PW=$(docker exec otbr-db-1 sh -c 'printf %s "$MARIADB_PASSWORD"')
sql(){ docker exec otbr-db-1 mariadb -N -ucanary -p"$PW" canary -e "$1" 2>/dev/null; }
PID=$(sql "select id from players where name='$CHAR'")
[ -z "$PID" ] && { echo "personagem $CHAR nao existe"; exit 1; }
[ "$(sql "select count(*) from players_online where player_id=$PID")" != "0" ] && { echo "$CHAR esta' online"; exit 1; }

LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado"})()'
ENTER='(function(){var li=[].slice.call(document.querySelectorAll("[data-testid=character-list] li button")).find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou")},200)})})()'
# desktop: aba Mais da coluna da direita; celular: gaveta Mais do trilho
ABRE='(function(){var b=document.querySelector("[data-testid=tab-more]");if(b){b.click();return "gaveta"}
  var t=[].slice.call(document.querySelectorAll(".sh-rtab")).find(function(x){return /mais/i.test(x.textContent)});
  if(t){t.click();return "aba"}return "nao achei como abrir"})()'
MEDE='(function(){var g=window.__game;
  g.hotkeys.set({key:"F1",text:"exura",itemId:0,mode:"text"});
  g.hotkeys.set({key:"Shift+F2",text:"utani hur",itemId:0,mode:"text"});
  g.hotkeys.set({key:"Ctrl+F3",text:"",itemId:3031,mode:"use"});
  g.events.emit("changed");
  var vip=document.querySelector("[data-testid=vip]"),hk=document.querySelector("[data-testid=hotkeys]"),op=document.querySelector("[data-testid=options]");
  if(!vip||!hk||!op)return "PAINEL FALTANDO";
  var sum=hk.querySelector("summary");sum.click();var abriu=hk.open;sum.click();var fechou=!hk.open;sum.click();
  return new Promise(function(r){setTimeout(function(){
    var alt=function(el){return el?Math.round(el.getBoundingClientRect().height):0};
    r({abriu:abriu,fechou:fechou,
      grupos:hk.querySelectorAll(".hk-grupo").length,
      titulos:[].slice.call(hk.querySelectorAll(".hk-grupo > .mp-sub")).map(function(x){return x.textContent}),
      linhas:hk.querySelectorAll(".hk-row").length, marcadas:hk.querySelectorAll(".hk-row.set").length,
      chipHk:(hk.querySelector(".fold-chip")||{}).textContent, tecla1:(hk.querySelector(".hk-key")||{}).textContent,
      semTriangulo:getComputedStyle(sum).listStyleType==="none",
      altSeg:alt(op.querySelector(".seg button")), altCampo:alt(hk.querySelector(".hk-text")), altAdd:alt(vip.querySelector(".mp-add input")),
      modo:!!hk.querySelector(".hk-row.set button[aria-haspopup], .hk-row.set select, .hk-row.set [role=combobox]")})},350)})})()'
LUZ='(function(){document.querySelector("[data-testid=ambient-claro]").click();
  return new Promise(function(r){setTimeout(function(){
    var todas=[].slice.call(document.querySelectorAll("[data-testid=options-ambient] button")).map(function(b){return b.textContent.trim()+(b.className.indexOf("on")>=0?"*":"")});
    var ligado=document.querySelector("[data-testid=ambient-claro]").className.indexOf("on")>=0;
    document.querySelector("[data-testid=ambient-escuro]").click();
    setTimeout(function(){r({claroLigado:ligado,botoes:todas,voltou:document.querySelector("[data-testid=ambient-escuro]").className.indexOf("on")>=0})},250)},250)})})()'
VIP='(function(){window.__game.addVip("'"$CHAR"'");
  return new Promise(function(r){setTimeout(function(){
    var lista=document.querySelectorAll("[data-testid=vip] .vip-list li");
    var nome=lista[0]?lista[0].querySelector("span").textContent:"";
    var x=document.querySelector("[data-testid=vip] .vip-list .vip-x");if(x)x.click();
    setTimeout(function(){r({entrou:lista.length,nome:nome,saiu:document.querySelectorAll("[data-testid=vip] .vip-list li").length})},300)},500)})})()'
BYE='(function(){if(window.__game)window.__game.disconnect();return "fim"})()'

rodada(){ # $1 nome  $2 flags de tela  $3 altura minima de controle
  local NOME=$1 MIN=$3
  echo "$NOME:"
  env $2 PROBE_EVALS="$LOGIN@8;;$ENTER@16;;$ABRE@40;;$MEDE@42;;$LUZ@45;;$VIP@47;;$BYE@50" \
    node "$(dirname "$0")/../web/headless_probe.mjs" "http://localhost:5173/" 52 "$S/shot_$NOME.png" "$S/$NOME.log" >"$S/out_$NOME.txt" 2>&1
  local M L V
  M=$(grep -o "\[eval@42s\].*" "$S/out_$NOME.txt"); L=$(grep -o "\[eval@45s\].*" "$S/out_$NOME.txt"); V=$(grep -o "\[eval@47s\].*" "$S/out_$NOME.txt")
  echo "  $M" | cut -c1-430; echo "  $L" | cut -c1-240; echo "  $V" | cut -c1-200
  case "$M" in *"PAINEL FALTANDO"*|"") falha "a aba Mais nao montou os tres painieis"; return;; esac
  tem "$M" '"abriu":true,"fechou":true' "o cabecalho do cartao abre e fecha no clique"
  tem "$M" '"semTriangulo":true' "o triangulo nativo do <details> esta escondido"
  tem "$M" '"grupos":3' "as hotkeys estao nos 3 grupos (sozinhas/shift/ctrl)"
  tem "$M" '"titulos":["Sozinhas","Com Shift","Com Ctrl"]' "titulos dos grupos"
  tem "$M" '"linhas":36,"marcadas":3' "36 teclas, as 3 usadas marcadas"
  tem "$M" '"tecla1":"F1"' "o chip mostra so a tecla, sem o prefixo do grupo"
  tem "$M" '"modo":true' "a linha com item ganha o seletor de modo"
  tem "$L" '"claroLigado":true' "o segmentado acende a opcao escolhida"
  tem "$L" '"voltou":true' "e volta ao Escuro no segundo clique"
  # a lista VIP e' do SERVIDOR e guarda o que sobrou de sondas antigas: comparar a
  # diferenca, nao o zero
  local EN SA
  EN=$(num "$V" entrou); SA=$(num "$V" saiu)
  if [ -n "$EN" ] && [ -n "$SA" ] && [ "$EN" -ge 1 ] && [ "$SA" = "$((EN - 1))" ]; then ok "VIP entra na lista ($EN) e sai pelo x ($SA)"
  else falha "VIP nao entrou/saiu como esperado (entrou $EN, sobrou $SA)"; fi
  local AS AC AA ruim=0
  AS=$(num "$M" altSeg); AC=$(num "$M" altCampo); AA=$(num "$M" altAdd)
  for v in "$AS" "$AC" "$AA"; do if [ -z "$v" ] || [ "$v" -lt "$MIN" ]; then ruim=1; fi; done
  if [ "$ruim" = "0" ]; then ok "controles com altura de toque (seg ${AS}px, campo ${AC}px, add ${AA}px; minimo $MIN)"
  else falha "controle abaixo de ${MIN}px (seg ${AS}, campo ${AC}, add ${AA})"; fi
  sleep 8   # o server segura o personagem em memoria depois do logout
}

rodada desktop "PROBE_SIZE=1400,980" 30
rodada celular "PROBE_SIZE=900,420 PROBE_EMULATE=844x390@2" 38

echo
[ "$FALHAS" = "0" ] && echo "sonda da aba Mais: tudo verde" || { echo "sonda da aba Mais: $FALHAS falha(s)"; exit 1; }
