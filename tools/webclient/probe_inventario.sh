#!/bin/bash
# Sonda E2E do painel de equipamento (InventoryPanel) no celular e no desktop.
#
# Confere o que a UI nova promete: slot grande o suficiente para o dedo, arte do slot
# vazio ainda visivel, barra de capacidade coerente com o que o servidor mandou
# (livre do 0xA0, total do 0xA1), os botoes de combate rotulados em portugues e com
# alvo de toque, e a grade DENTRO da gaveta (a slim tem 264 px).
#
# Modos de combate: PARADO e PERSEGUIR sao um par exclusivo (o chaseModeRadioGroup do
# client: um sempre aceso, nunca os dois, nunca nenhum) e SEGURO e' interruptor solto
# (checkbox no client). A sonda clica nos tres e confere o estado no `player` E o pacote
# que saiu — o 0xA0 do perfil 15.25 leva chase, secure e pvp, SEM fight mode.
# Os icones sao mascaras da arte do .exe: confere que a mascara carregou (nao e' 404).
#
#   bash tools/webclient/probe_inventario.sh
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-inventario}"; mkdir -p "$S"
ACCOUNT=${PROBE_ACCOUNT:-@test3}; CHAR=${PROBE_CHAR:-"Knight 3"}
FALHAS=0
ok(){ echo "  OK: $1"; }
falha(){ echo "  FALHOU: $1"; FALHAS=$((FALHAS+1)); }

PW=$(docker exec otbr-db-1 sh -c 'printf %s "$MARIADB_PASSWORD"')
sql(){ docker exec otbr-db-1 mariadb -N -ucanary -p"$PW" canary -e "$1" 2>/dev/null; }
PID=$(sql "select id from players where name='$CHAR'")
[ -z "$PID" ] && { echo "personagem $CHAR nao existe"; exit 1; }
[ "$(sql "select count(*) from players_online where player_id=$PID")" != "0" ] && { echo "$CHAR esta' online"; exit 1; }

LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado"})()'
ENTER='(function(){var li=[].slice.call(document.querySelectorAll("[data-testid=character-list] li button")).find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou")},200)})})()'
# no celular o painel mora na gaveta da mochila; no desktop, na aba Mochila da coluna
ABRE='(function(){var b=document.querySelector("[data-testid=tab-bag]");if(b){b.click();return "gaveta aberta"}
  var t=[].slice.call(document.querySelectorAll(".sh-rtab")).find(function(x){return /mochila/i.test(x.textContent)});
  if(t){t.click();return "aba aberta"}return "nao achei como abrir"})()'
MEDE='(function(){var inv=document.querySelector("[data-testid=inventory]");if(!inv)return "SEM PAINEL";
  var g=inv.querySelector(".inventory-grid"),s1=inv.querySelector(".slot[data-slot=\"4\"]"),art=inv.querySelector(".slot-art");
  var bar=inv.querySelector(".inv-capbar > i"),chip=inv.querySelector("[data-testid=inventory-cap]");
  var bt=function(id){var b=inv.querySelector("[data-testid="+id+"]");return b?{txt:b.textContent.trim(),alt:Math.round(b.getBoundingClientRect().height),on:b.className.indexOf("on")>=0}:null};
  var ico=inv.querySelector(".fm-ico-chase");
  var mask=ico?(getComputedStyle(ico).maskImage||getComputedStyle(ico).webkitMaskImage||""):"";
  var pai=inv.closest(".m-drawer,.sh-rbody")||inv.parentElement;
  var st=window.__game.player.stats;
  return {slot:s1?Math.round(s1.getBoundingClientRect().width):0,
    grade:g?Math.round(g.getBoundingClientRect().width):0, cabe:g?Math.round(g.getBoundingClientRect().width)<=Math.round(pai.getBoundingClientRect().width):false,
    arteVisivel:art?Number(getComputedStyle(art).opacity)>0.2:false, artes:inv.querySelectorAll(".slot-art").length,
    barra:bar?bar.style.width:"-", chip:chip?chip.textContent.trim():"-", livre:st.freeCapacity, total:st.totalCapacity,
    barraBate:bar&&isFinite(st.totalCapacity)?Math.abs(parseFloat(bar.style.width)-(st.freeCapacity/st.totalCapacity*100))<0.5:false,
    stand:bt("fm-stand"), chase:bt("fm-chase"), safe:bt("fm-safe"), stop:bt("fm-stop"),
    mascara:/ui\/combat\/chase\.png/.test(mask),
    purse:!!inv.querySelector("[data-testid=inventory-purse]")}})()'
# grava o que sai no fio para conferir o 0xA0 (chase, secure, pvp)
ESPIA='(function(){var g=window.__game;window.__fio=[];var o=g.send?null:null;var enc=g.encoder;
  var origem=Object.getPrototypeOf(g).send||g.send;
  g.send=function(p){if(p[0]===0xa0)window.__fio.push([].slice.call(p).join(","));return origem.call(g,p)};
  return "espiando"})()'
# clica nos modos com FOLGA entre os passos: o React redesenha fora do tick do clique
# (a primeira versao lia as classes no mesmo tick e via sempre o estado velho)
CLICA='(function(){var inv=document.querySelector("[data-testid=inventory]");var g=window.__game;
  var toca=function(id){inv.querySelector("[data-testid="+id+"]").click()};
  var estado=function(){var b=function(id){return inv.querySelector("[data-testid="+id+"]").className.indexOf("on")>=0};
    return {chase:g.player.chaseMode,safe:g.player.safeFight,parado:b("fm-stand"),perseguir:b("fm-chase"),seguro:b("fm-safe")}};
  var passos=[];var roteiro=["fm-chase","fm-chase","fm-stand","fm-safe"];
  return new Promise(function(pronto){
    var i=0;(function passo(){
      if(i>=roteiro.length){pronto({passos:passos,fio:window.__fio});return}
      toca(roteiro[i++]);
      setTimeout(function(){passos.push(estado());passo()},220);
    })();
  })})()'
BYE='(function(){if(window.__game)window.__game.disconnect();return "fim"})()'

rodada(){ # $1 nome  $2 flags de tela
  local NOME=$1
  echo "$NOME:"
  env $2 PROBE_EVALS="$LOGIN@6;;$ENTER@12;;$ABRE@20;;$MEDE@22;;$ESPIA@23;;$CLICA@24;;$BYE@27" \
    node "$(dirname "$0")/../web/headless_probe.mjs" "http://localhost:5173/" 29 "$S/shot_$NOME.png" "$S/$NOME.log" >"$S/out_$NOME.txt" 2>&1
  local L; L=$(grep -o '\[eval@22s\].*' "$S/out_$NOME.txt")
  echo "  $L" | cut -c1-460
  case "$L" in *"SEM PAINEL"*|"") falha "o painel de equipamento nao apareceu"; return;; esac
  local SLOT; SLOT=$(echo "$L" | sed -n 's/.*"slot":\([0-9]*\).*/\1/p')
  local MIN=40; case "$NOME" in celular) MIN=44;; esac
  if [ -n "$SLOT" ] && [ "$SLOT" -ge "$MIN" ]; then ok "slot de ${SLOT}px (minimo $MIN)"; else falha "slot de ${SLOT}px (< $MIN)"; fi
  case "$L" in *'"cabe":true'*) ok "a grade cabe no painel";; *) falha "a grade estoura o painel";; esac
  case "$L" in *'"arteVisivel":true'*) ok "arte do slot vazio visivel";; *) falha "arte do slot vazio apagada";; esac
  case "$L" in *'"barra":"-"'*) falha "sem barra de capacidade";; *) ok "barra de capacidade desenhada";; esac
  # a barra e o numero tem que falar do MESMO: o que ainda cabe
  case "$L" in *'"barraBate":true'*) ok "a barra mostra o que sobra, igual ao numero";; *) falha "a barra nao bate com o livre do servidor";; esac
  case "$L" in *"oz livres"*) ok "o numero diz a unidade e que e' o que sobra";; *) falha "o numero da capacidade esta' sem rotulo";; esac
  case "$L" in *Perseguir*) ok "rotulos em portugues";; *) falha "botoes de combate sem rotulo novo";; esac
  local ALT; ALT=$(echo "$L" | sed -n 's/.*"chase":{"txt":"[^"]*","alt":\([0-9]*\).*/\1/p')
  local MINB=34; case "$NOME" in celular) MINB=42;; esac
  if [ -n "$ALT" ] && [ "$ALT" -ge "$MINB" ]; then ok "botao de combate com ${ALT}px"; else falha "botao de combate com ${ALT}px (< $MINB)"; fi
  case "$L" in *'"purse":true'*) ok "purse no lugar";; *) falha "a purse sumiu";; esac
  case "$L" in *'"mascara":true'*) ok "icone do .exe carregado como mascara";; *) falha "a mascara do icone nao carregou";; esac
  local C; C=$(grep -o '\[eval@24s\].*' "$S/out_$NOME.txt")
  echo "  $C" | cut -c1-460
  # roteiro: 1 perseguir, 2 perseguir de novo, 3 parado, 4 seguro
  tem(){ case "$C" in *"$1"*) ok "$2";; *) falha "$2 — nao aconteceu";; esac; }
  tem '{"chase":1,"safe":true,"parado":false,"perseguir":true,"seguro":true}' "perseguir acende e parado apaga"
  local N; N=$(echo "$C" | grep -o '"perseguir":true' | wc -l)
  if [ "$N" -ge 2 ]; then ok "clicar em perseguir de novo NAO desliga (radio: nunca nenhum)"; else falha "o 2o clique em perseguir desligou o par"; fi
  tem '{"chase":0,"safe":true,"parado":true,"perseguir":false,"seguro":true}' "parado volta e perseguir apaga"
  tem '{"chase":0,"safe":false,"parado":true,"perseguir":false,"seguro":false}' "seguro e' solto (desliga sem mexer no par)"
  # 0xA0 = 160; corpo chase, secure, pvp (perfil 15.25 nao manda fight mode)
  tem '"160,1,1,0"' "0xA0 de perseguir: chase=1 secure=1"
  tem '"160,0,1,0"' "0xA0 de parado: chase=0 secure=1"
  tem '"160,0,0,0"' "0xA0 de seguro desligado: secure=0"
  sleep 8   # o server segura o personagem em memoria depois do logout
}

rodada desktop "PROBE_SIZE=1400,900"
rodada celular "PROBE_SIZE=900,420 PROBE_EMULATE=844x390@2"

echo
[ "$FALHAS" = "0" ] && echo "sonda do inventario: tudo verde" || { echo "sonda do inventario: $FALHAS falha(s)"; exit 1; }
