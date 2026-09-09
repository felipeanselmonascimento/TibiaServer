#!/bin/bash
# Sonda E2E do reward wall: login, abre a parede pelo botao do painel (0xD8 -> 0xE4 + 0xE2),
# confere a tabela dos 7 dias, o dia de hoje e a janela no DOM, e pede o historico (0xD9 -> 0xE5).
# O caminho da reward shrine no mapa e' o MESMO no servidor (DailyReward.loadDailyReward).
#   PROBE_ACCOUNT=@test3 bash tools/webclient/probe_dailyreward.sh "Knight 3"
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Knight 3"}; ACCOUNT=${PROBE_ACCOUNT:-@test3}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();var t=setInterval(function(){if(window.__game){window.__game.recordPayloads=true;clearInterval(t)}},5);r("entrou com '"$CHAR"'")},200)})})()'
TRACE='(function(){var g=window.__game;if(!g)return "sem sessao";g.traceOpcodes=true;return "trace on"})()'
OPEN='(function(){document.querySelector("[data-testid=dailyreward-button]").click();return "openRewardWall"})()'
STATE='(function(){var g=window.__game;var dr=g.dailyReward;var d=dr.data;var w=dr.wall;return {open:dr.open,dom:!!document.querySelector("[data-testid=dailyreward-window]"),days:document.querySelectorAll("[data-testid=dr-days] li").length,streak:(document.querySelector("[data-testid=dr-streak]")||{}).textContent,claimed:dr.claimed,wall:w,table:d&&{days:d.days,free:d.freeRewards.length,premium:d.premiumRewards.length,bonuses:d.bonuses.length,today:dr.day(g.player.premium)},pick:document.querySelectorAll("[data-testid=dr-pick] li").length,bundle:document.querySelectorAll("[data-testid=dr-bundle] li").length,collect:!(document.querySelector("[data-testid=dr-collect]")||{disabled:true}).disabled}})()'
HIST='(function(){document.querySelector("[data-testid=dr-history]").click();return "requestRewardHistory"})()'
HISTSTATE='(function(){var dr=window.__game.dailyReward;return {rows:dr.history.length,dom:!!document.querySelector("[data-testid=dr-history-list]"),first:dr.history[0]}})()'
DUMP='(function(){var g=window.__game;return g.recordedPayloads.filter(function(p){return p[0]===0xe4||p[0]===0xe2||p[0]===0xe5}).map(function(p){var s="";for(var i=0;i<p.length;i++)s+=String.fromCharCode(p[i]);return p[0].toString(16)+":"+btoa(s).slice(0,120)})})()'
CLOSE='(function(){window.__game.closeRewardWall();return {open:window.__game.dailyReward.open,dom:!!document.querySelector("[data-testid=dailyreward-window]")}})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$TRACE@11;;$OPEN@12;;$STATE@16;;$HIST@17;;$HISTSTATE@19;;$DUMP@20;;$CLOSE@21;;$BYE@23" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 25 "$S/shot_dr.png" "$S/probe_dr.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]\|Ping\|-> 0x1d\|-> 0x1e" | cut -c1-900
