#!/bin/bash
# Weapon Proficiency: abre a janela (0xB3 acao 1), confere que o servidor respondeu
# com as armas (0xC4), que a tabela do client carregou e que a arvore aparece.
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Knight 4"}; ACCOUNT=${PROBE_ACCOUNT:-@test4}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login";})()'
ENTER='(function(){var li=[].slice.call(document.querySelectorAll("[data-testid=character-list] li button")).filter(function(l){return l.textContent.indexOf("'"$CHAR"'")===0})[0];if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou")},200)})})()'
ABRE='(function(){window.__game.openProficiency();return "pediu 0xB3 acao 1"})()'
ESTADO='(function(){var p=window.__game.proficiency;var armas=[];p.weapons.forEach(function(w){armas.push({id:w.weaponId,xp:w.experience,perks:w.perks.length,nivel:p.level(w.weaponId)})});return {janela:!!document.querySelector("[data-testid=proficiency-window]"),tabela:!!p.table,armas:armas.slice(0,6),total:armas.length}})()'
ARVORE='(function(){var el=document.querySelector("[data-testid=prof-arvore]");if(!el)return "sem painel";var linhas=el.querySelectorAll(".prof-nivel").length;var perks=[].slice.call(el.querySelectorAll(".prof-perk")).slice(0,4).map(function(b){return b.textContent+(b.disabled?" [trancado]":"")});return {niveis:linhas, primeiros:perks, texto:el.textContent.slice(0,110)}})()'
ESCOLHE='(function(){var b=[].slice.call(document.querySelectorAll(".prof-perk")).filter(function(x){return !x.disabled})[0];if(!b)return "nenhum nivel liberado";b.click();return "escolheu: "+b.textContent})()'
SALVA='(function(){var b=[].slice.call(document.querySelectorAll("[data-testid=proficiency-window] .outfit-footer button")).filter(function(x){return x.textContent==="Salvar"})[0];if(!b)return "sem botao";if(b.disabled)return "salvar desabilitado (nada mudou)";b.click();return "salvou"})()'
CONFERE='(function(){var p=window.__game.proficiency;var w=p.weapons.get(p.selected);return {selecionada:p.selected, perks:w?w.perks:null}})()'
BYE='(function(){if(window.__game)window.__game.disconnect();return "logout"})()'
PROBE_EVALS="$LOGIN@4;;$ENTER@10;;$ABRE@22;;$ESTADO@26;;$ARVORE@28;;$ESCOLHE@30;;$SALVA@32;;$CONFERE@35;;$BYE@38" \
  node /c/Users/felip/Desktop/Tibia/tools/web/headless_probe.mjs http://localhost:5173/ 37 "$S/shot_prof.png" "$S/probe_prof.log" 2>&1 | grep -E "eval@(22|26|28|30|32|35)"
echo "foto: $S/shot_prof.png"
