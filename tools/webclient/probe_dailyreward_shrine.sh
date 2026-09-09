#!/bin/bash
# Sonda E2E do caminho REAL do jogador: tocar na reward shrine do mapa (a mesma coisa que o
# botao Use do celular faz — tile.topUseThing -> session.use) e ver a parede abrir.
# O servidor responde 0xE4 + 0xE2 sem nenhuma mensagem: antes deste port o client engolia
# o pacote no opcode desconhecido e o toque no altar nao fazia NADA.
# Exige o personagem A ATE 6 SQM de um altar (o Canary devolve o jogador ao templo se a
# posicao salva nao for "colocavel", entao mudar posx/posy no banco nem sempre pega).
#   PROBE_ACCOUNT=@test3 bash tools/webclient/probe_dailyreward_shrine.sh "Knight 3"
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Knight 3"}; ACCOUNT=${PROBE_ACCOUNT:-@test3}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'
# acha o altar na pilha do tile e usa o MESMO alvo do toque no mapa (Tile::getTopUseThing)
USE='(function(){var g=window.__game;var ids=[25720,25721,25722,25723,25802,25803];var me=g.player.visualPosition;for(var dy=-6;dy<=6;dy++)for(var dx=-6;dx<=6;dx++){var p={x:me.x+dx,y:me.y+dy,z:me.z};var t=g.map.getTile(p);if(!t)continue;var hit=t.things.find(function(th){return th.isItem&&ids.indexOf(th.id)>=0});if(hit){var top=t.topUseThing;g.use(top);return {altar:hit.id,em:p,topUseThing:top&&top.id,mesmoAlvo:top===hit}}}return {erro:"nenhum altar a 6 SQM",em:me}})()'
STATE='(function(){var g=window.__game;var dr=g.dailyReward;return {open:dr.open,dom:!!document.querySelector("[data-testid=dailyreward-window]"),days:document.querySelectorAll("[data-testid=dr-days] li").length,shrine:dr.wall&&dr.wall.bonusShrine,claimed:dr.claimed,streak:(document.querySelector("[data-testid=dr-streak]")||{}).textContent,tabela:!!dr.data,collect:!(document.querySelector("[data-testid=dr-collect]")||{disabled:true}).disabled}})()'
BYE='(function(){window.__game.closeRewardWall();if(window.__game){window.__game.disconnect();return "logout enviado"}})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$USE@12;;$STATE@16;;$BYE@18" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 20 "$S/shot_drs.png" "$S/probe_drs.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]\|Ping" | cut -c1-900
