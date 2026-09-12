#!/bin/bash
# Sonda E2E da janela de "Conexao perdida" (a antiga "DESCONECTADO").
#
# Duas coisas para provar:
#  1. o jogador NAO ve' mais o texto de transporte ("erro no WebSocket do jogo",
#     "1006", "sessao encerrada (1000)"). O detail cru continua no log e no chip de
#     estado do HUD — na janela entra so' o que o SERVIDOR escreveu para ser lido.
#  2. a janela nova esta' montada e usavel: titulo, mensagem, os dois botoes com
#     area de toque >= 44 px, e o Reconectar de fato refaz a sessao.
#
# A queda e' simulada fechando o socket por baixo (`__game.connection.close()`), que e'
# exatamente o caminho do 1006 do celular: onClose sem endedByServer.
#
#   bash tools/webclient/probe_desconectado.sh
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-desconectado}"; mkdir -p "$S"
ACCOUNT=${PROBE_ACCOUNT:-@test11}; CHAR=${PROBE_CHAR:-"Rook Noob 11"}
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
# derruba o socket como o celular derruba: onClose com code, sem logout de verdade
QUEDA='(function(){var g=window.__game;if(!g)return "sem sessao";if(g.state!=="online")return "nao entrou: "+g.state;g.connection.close();return "socket fechado (online antes)"})()'
JANELA='(function(){var o=document.querySelector("[data-testid=dropped-overlay]");if(!o)return "SEM JANELA";
  var t=(o.querySelector("h3")||{}).textContent||"",m=(o.querySelector("p")||{}).textContent||"";
  var b1=o.querySelector("[data-testid=dropped-reconnect]"),b2=o.querySelector("[data-testid=dropped-leave]");
  var r=function(e){var x=e.getBoundingClientRect();return Math.round(x.width)+"x"+Math.round(x.height)};
  var cx=o.querySelector(".dropped-box").getBoundingClientRect();
  return {titulo:t,msg:m,estado:(document.querySelector("[data-testid=session-state]")||{}).textContent||"",
    botoes:[b1?r(b1):"-",b2?r(b2):"-"],icone:!!o.querySelector(".dropped-icon svg"),
    cartaoCabe:Math.round(cx.height)<=window.innerHeight,cartao:r(o.querySelector(".dropped-box")),tela:window.innerWidth+"x"+window.innerHeight}})()'
RECONECTA='(function(){var b=document.querySelector("[data-testid=dropped-reconnect]");if(!b)return "SEM BOTAO";b.click();
  return new Promise(function(r){setTimeout(function(){var o=document.querySelector("[data-testid=dropped-overlay]");
    r({aindaCaido:!!o,estado:window.__game?window.__game.state:"?",msgNova:o?(o.querySelector("p")||{}).textContent:""})},6000)})})()'
BYE='(function(){if(window.__game)window.__game.disconnect();return "fim"})()'

# celular em paisagem, que e' onde a janela velha estourava (viewport ~660x300 CSS)
for MODO in "1280,900 desktop" "700,360 paisagem"; do
  set -- $MODO; SIZE=$1; NOME=$2
  echo "$NOME ($SIZE):"
  PROBE_SIZE="$SIZE" PROBE_EVALS="$LOGIN@6;;$ENTER@12;;$QUEDA@20;;$JANELA@22;;$RECONECTA@23;;$BYE@33" \
    node "$(dirname "$0")/../web/headless_probe.mjs" "http://localhost:5173/" 35 "$S/shot_$NOME.png" "$S/$NOME.log" >"$S/out_$NOME.txt" 2>&1
  grep -o '\[eval@20s\].*' "$S/out_$NOME.txt" | cut -c1-120
  L=$(grep -o '\[eval@22s\].*' "$S/out_$NOME.txt")
  echo "  $L" | cut -c1-400
  R=$(grep -o '\[eval@23s\].*' "$S/out_$NOME.txt")
  echo "  $R" | cut -c1-200

  case "$L" in
    *"SEM JANELA"*|"") falha "a janela de queda nao apareceu"; continue;;
  esac
  case "$L" in *"Conexão perdida"*) ok "titulo novo";; *) falha "titulo errado";; esac
  # so' o campo "msg" (o chip de estado do HUD mostra o detail cru de proposito)
  MSG=$(echo "$L" | sed -n 's/.*"msg":"\([^"]*\)".*/\1/p')
  case "$MSG" in
    *WebSocket*|*1006*|*1000*|*"sessao encerrada ("*|*"sessão encerrada ("*) falha "texto tecnico na mensagem: $MSG";;
    "") falha "mensagem vazia";;
    *) ok "mensagem limpa: $MSG";;
  esac
  case "$L" in *'"icone":true'*) ok "icone desenhado";; *) falha "sem icone";; esac
  case "$L" in *'"cartaoCabe":true'*) ok "o cartao cabe na tela";; *) falha "o cartao estoura a tela";; esac
  ALT=$(echo "$L" | grep -o '"botoes":\["[0-9]*x[0-9]*' | grep -o 'x[0-9]*$' | tr -d x)
  if [ -n "$ALT" ] && [ "$ALT" -ge 44 ]; then ok "botao com ${ALT}px de altura (toque)"; else falha "botao de ${ALT}px (< 44)"; fi
  case "$R" in
    *'"aindaCaido":false'*) ok "Reconectar refez a sessao";;
    *'"estado":"online"'*) ok "Reconectar refez a sessao";;
    *) falha "Reconectar nao saiu da janela ($R)";;
  esac
  sleep 8   # o server segura o personagem em memoria depois do logout
done

echo
[ "$FALHAS" = "0" ] && echo "sonda da janela de queda: tudo verde" || { echo "sonda da janela de queda: $FALHAS falha(s)"; exit 1; }
