#!/bin/bash
# Sonda E2E do M3 (quest log): login, pede o quest log (0xF0), confere a janela, clica na
# 1a quest (0xF1) e na 1a missao, liga o rastreio dela (0xD0) e confere o tracker no
# painel; desliga de volta e grava os payloads 0xF0/0xF1/0xD0 em base64 (fixture).
#   PROBE_ACCOUNT=@test3 bash tools/webclient/probe_m3_questlog.sh "Knight 3"
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Knight 3"}; ACCOUNT=${PROBE_ACCOUNT:-@test3}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();var t=setInterval(function(){if(window.__game){window.__game.recordPayloads=true;clearInterval(t)}},5);r("entrou com '"$CHAR"'")},200)})})()'
TRACE='(function(){var g=window.__game;if(!g)return "sem sessao";g.traceOpcodes=true;window.__tracked0=g.questLog.trackedIds();return "trace on; tracker inicial "+JSON.stringify(window.__tracked0)+" vagas "+g.questLog.remainingSlots})()'
REQ='(function(){document.querySelector("[data-testid=quests-button]").click();return "requestQuestLog"})()'
STATE='(function(){var g=window.__game;var l=g.questLog;return {open:g.questLogOpen,dom:!!document.querySelector("[data-testid=questlog-window]"),quests:l.quests.length,done:l.quests.filter(function(q){return q.completed}).length,first:l.quests.slice(0,4).map(function(q){return q.name+(q.completed?" (ok)":"")})}})()'
PICK='(function(){var li=document.querySelector("[data-testid=questlog-list] li");if(!li)return "sem quest";li.click();return "clicou "+li.textContent})()'
LINE='(function(){var g=window.__game;var l=g.questLog;var q=l.quests[0];var ms=l.lines.get(q.id);return {quest:q.name,missions:ms?ms.map(function(m){return m.id+":"+m.name}):null,desc:(document.querySelector("[data-testid=questlog-desc]")||{}).textContent}})()'
TRACK='(function(){var cb=document.querySelector("[data-testid=questlog-missions] li input");if(!cb)return "sem missao";cb.click();return "toggle tracker da 1a missao"})()'
TRACKED='(function(){var g=window.__game;var l=g.questLog;return {tracked:l.tracked.map(function(t){return t.missionId+":"+t.missionName}),remaining:l.remainingSlots,panel:!!document.querySelector("[data-testid=quest-tracker]"),panelText:(document.querySelector("[data-testid=quest-tracker]")||{}).textContent}})()'
RESTORE='(function(){var g=window.__game;g.setTrackedMissions(window.__tracked0);return "tracker restaurado para "+JSON.stringify(window.__tracked0)})()'
VERIFY='(function(){var g=window.__game;return {tracked:g.questLog.trackedIds(),same:JSON.stringify(g.questLog.trackedIds())===JSON.stringify(window.__tracked0)}})()'
DUMP='(function(){var g=window.__game;return g.recordedPayloads.filter(function(p){return p[0]===0xf0||p[0]===0xf1||p[0]===0xd0}).map(function(p){var s="";for(var i=0;i<p.length;i++)s+=String.fromCharCode(p[i]);return btoa(s)})})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
# o quests.lua do Canary responde devagar (0xF1 ~3 s, 0xD0 ate 7 s): as checagens ficam folgadas
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$TRACE@11;;$REQ@12;;$STATE@16;;$PICK@17;;$LINE@22;;$TRACK@23;;$TRACKED@31;;$RESTORE@32;;$VERIFY@40;;$DUMP@41;;$BYE@43" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 45 "$S/shot_m3q.png" "$S/probe_m3q.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]\|Ping\|-> 0x1d\|-> 0x1e" | cut -c1-600
