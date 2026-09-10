#!/bin/bash
# Sonda E2E da FALA: (1) o que e' dito aparece como balao sobre a cabeca (o StaticText
# do OTClient, que o webclient nao tinha — a fala so' entrava no console), (2) magia vai
# para a aba Magias e NPC para a aba NPCs, (3) o botao de enviar do chat manda a
# mensagem no toque (no celular nao ha' Enter a mao).
# A foto do fim mostra o balao em cima do personagem.
#   bash tools/webclient/probe_fala_na_tela.sh ["Knight Noob 3"] [@test3]
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-fala}"; mkdir -p "$S"
CHAR=${1:-"Knight Noob 3"}; ACCOUNT=${2:-${PROBE_ACCOUNT:-@test3}}
export PROBE_SIZE=${PROBE_SIZE:-900,420}
export PROBE_UA="Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

# mana cheia (personagem OFFLINE): sem isso o passo da magia vira loteria — knight de
# teste tem mana curta e o "exura ico" so' sai se ela estiver la'
PW=$(docker exec otbr-db-1 sh -c 'printf %s "$MARIADB_PASSWORD"')
sql(){ docker exec otbr-db-1 mariadb -N -ucanary -p"$PW" canary -e "$1"; }
PID=$(sql "select id from players where name='$CHAR'")
[ -z "$PID" ] && { echo "sem personagem $CHAR"; exit 1; }
[ "$(sql "select count(*) from players_online where player_id=$PID")" != "0" ] && { echo "AVISO: $CHAR esta' online; o banco seria ignorado"; exit 1; }
sql "UPDATE players SET mana=manamax, health=healthmax WHERE id=$PID"
echo "setup: $CHAR com mana cheia ($(sql "select manamax from players where id=$PID"))"

LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado"})()'
ENTER='(function(){var li=[].slice.call(document.querySelectorAll("[data-testid=character-list] li button")).find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'

# abre a gaveta do chat e escreve no campo, mandando pelo BOTAO (nao pelo Enter)
BOTAO='(function(){var g=window.__game;
  window.__balao=function(){var b=g.map.staticTexts.map(function(t){return {onde:t.position.x+","+t.position.y,texto:t.compose(),cor:"0x"+t.color.toString(16)}});return b};
  window.__abas=function(){return [].slice.call(document.querySelectorAll(".chat-tab")).map(function(b){return b.textContent.replace("x","").trim()})};
  var aba=document.querySelector("[data-testid=tab-chat]"); if(!aba)return "sem aba de chat"; aba.click();
  return new Promise(function(r){setTimeout(function(){
    var campo=document.querySelector(".chat-input"), botao=document.querySelector("[data-testid=chat-send]");
    if(!campo||!botao)return r({campo:!!campo,botao:!!botao,erro:"sem campo ou botao"});
    var set=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;
    set.call(campo,"bom dia elysera"); campo.dispatchEvent(new Event("input",{bubbles:true}));
    botao.click();
    setTimeout(function(){r({mandouPeloBotao:campo.value==="",balaos:window.__balao(),abas:window.__abas(),
      abaAtiva:g.chat.activeTabId,eco:g.chat.tabs.map(function(t){return t.id+": "+(t.lines.length?t.lines[t.lines.length-1].text.slice(0,40):"-")})})},1500)},600)})})()'

# magia: o eco volta como Spell -> balao amarelo "casts:" + aba Magias
MAGIA='(function(){var g=window.__game;g.talk(1,"exura ico"); // magia que o knight de teste tem (nivel 8)
  return new Promise(function(r){setTimeout(function(){
    var b=window.__balao(), spell=b.filter(function(x){return x.texto.indexOf("casts:")>=0})[0];
    r({balaoDeMagia:spell||null,abas:window.__abas(),
       linhasMagias:g.chat.tab("spells")?g.chat.tab("spells").lines.map(function(l){return l.text}):null,
       linhasDefault:g.chat.tab("default").lines.map(function(l){return l.text}).slice(-2),
       recusa:g.chat.tab("server").lines.slice(-1).map(function(l){return l.text})})},1800)})})()'

# o balao morre sozinho (minimo 3 s)
SOME='(function(){return new Promise(function(r){setTimeout(function(){r({balaos:window.__balao()})},7000)})})()'
BYE='(function(){window.__game.disconnect();return "fim"})()'

PROBE_EVALS="$LOGIN@3;;$ENTER@10;;$BOTAO@22;;$MAGIA@28;;$SOME@34;;$BYE@43" \
  node "$(dirname "$0")/../web/headless_probe.mjs" "http://localhost:5173/?ui=mobile" 45 "$S/shot.png" "$S/fala.log" 2>&1 \
  | grep "eval@\|EXCEPTION" | cut -c1-500
