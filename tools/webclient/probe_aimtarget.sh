#!/bin/bash
# Sonda E2E do "aim at target" (magia direcional sai na direcao do monstro marcado).
#
# O recurso e' do PROPRIO Canary: `applyInstantSpellDirection` (src/creatures/combat/spells.cpp)
# troca a direcao da spell pela do alvo, mas SO' para as spells que o client inscreveu pelo
# opcode 0xC8 (`parseAimAtTarget`), e o conjunto vive so' na memoria do Player. O webclient
# passou a inscrever todas as direcionais ao entrar no jogo (GameSession.sendAimAtTarget).
#
# Teste A/B no MESMO login, sem depender de onde o rato parou: o personagem vira para o lado
# OPOSTO ao alvo e solta `exevo frigo hur` duas vezes — com o 0xC8 desligado e com ele ligado.
# A onda e' medida pelos efeitos que o servidor manda por tile (combatTileEffects roda em tile
# vazio tambem), interceptando `GameMap.addEffect` na pagina.
#   bash tools/webclient/probe_aimtarget.sh
#   env: PROBE_ACCOUNT (@test8), PROBE_CHAR ("Druid 8"), ARENA_X/Y/Z
# Exige: vite em http://localhost:5173 (npm run dev em webclient/) e a stack otbr de pe'.
# O personagem e' elevado a GM so' durante a sonda (precisa de /m e /kill) e restaurado no fim.
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
ACCOUNT=${PROBE_ACCOUNT:-@test8}; CHAR=${PROBE_CHAR:-"Druid 8"}
AX=${ARENA_X:-32440}; AY=${ARENA_Y:-32220}; AZ=${ARENA_Z:-7}
PW=$(docker exec otbr-db-1 sh -c 'printf %s "$MARIADB_PASSWORD"')
sql(){ docker exec otbr-db-1 mariadb -N -ucanary -p"$PW" canary -e "$1"; }
PID=$(sql "select id from players where name='$CHAR'")
[ -z "$PID" ] && { echo "personagem '$CHAR' nao existe"; exit 1; }
if [ "$(sql "select count(*) from players_online where player_id=$PID")" != "0" ]; then echo "AVISO: $CHAR esta' online; a posicao do banco seria ignorada"; exit 1; fi
sql "UPDATE players SET posx=$AX, posy=$AY, posz=$AZ, health=healthmax, mana=manamax, group_id=6 WHERE id=$PID;
UPDATE accounts SET type=6 WHERE id=(SELECT account_id FROM players WHERE id=$PID);"
# o save do logout escreve o group_id da memoria por cima: so' restaura depois que ele sair
restore(){ for i in $(seq 1 40); do [ "$(sql "select count(*) from players_online where player_id=$PID")" = "0" ] && break; sleep 3; done; sql "UPDATE players SET group_id=1 WHERE id=$PID; UPDATE accounts SET type=1 WHERE id=(SELECT account_id FROM players WHERE id=$PID);"; echo "GM restaurado"; }
trap restore EXIT
echo "setup: $CHAR (id $PID) em $AX,$AY,$AZ como GM temporario"

login(){ echo '(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$1"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'; }
enter(){ echo '(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$1"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$1"'")},200)})})()'; }
BYE='(function(){window.__game.disconnect();return "logout"})()'

SETUP='(function(){var tries=0;return new Promise(function(done){var iv=setInterval(function(){var g=window.__game;tries++;if(!(g&&g.isOnline&&g.map.getTile(g.player.position))&&tries<100)return;clearInterval(iv);var m=g.map;var orig=m.addEffect.bind(m);window.__fx=[];m.addEffect=function(e,pos){window.__fx.push({x:pos.x,y:pos.y,z:pos.z});return orig(e,pos)};g.helper.setEnabled(false);var p=g.player.position;done("setup ok pos="+p.x+","+p.y+","+p.z+" voc="+g.player.vocation+" pz="+g.player.isInPz+" tries="+tries)},200)})})()'
CLEAN='(function(){window.__game.say("/kill Cyclops");return "kill"})()'
SPAWN='(function(){var g=window.__game;g.say("/m Cyclops,3,,3");return new Promise(function(r){setTimeout(function(){var n=0;g.map.allCreatures().forEach(function(c){if(c!==g.player&&c.creatureType===1&&c.healthPercent>0)n++});r({bichos:n,srv:g.chat.tabs[1].lines.slice(-2).map(function(l){return l.text.slice(0,60)})})},1500)})})()'

# --- experimento: vira de COSTAS para o alvo e solta a onda duas vezes (0xC8 off / on) ---
RUN='(function(){
var g=window.__game,p=g.player;
var SIDE=["N","E","S","W"];
function wait(ms){return new Promise(function(r){setTimeout(r,ms)})}
function side(from,to){var dx=to.x-from.x,dy=to.y-from.y;if(Math.abs(dx)>Math.abs(dy))return dx>0?"E":"W";return dy>0?"S":"N"}
function fxSides(){var f=window.__fx,me=p.position,s={n:0,N:0,E:0,S:0,W:0};f.forEach(function(e){if(e.x===me.x&&e.y===me.y)return;s[side(me,e)]++;s.n++});return s}
function linhas(n){var out=[];try{g.chat.tabs.forEach(function(t){t.lines.slice(-n).forEach(function(l){out.push(t.name+": "+String(l.text).slice(0,70))})})}catch(e){out.push("erro chat "+e.message)}return out}
function dom(s){var b="",v=0;["N","E","S","W"].forEach(function(k){if(s[k]>v){v=s[k];b=k}});return b}
function estado(){return {mana:p.stats.mana,alvo:p.attackingId,cd:Math.max(0,Math.round((p.spellCooldowns.get(121)||0)-performance.now())),grupo:Math.max(0,Math.round((p.groupCooldowns.get(1)||0)-performance.now()))}}
function vivos(){var l=[];g.map.allCreatures().forEach(function(c){if(c!==p&&c.creatureType===1&&c.healthPercent>0&&c.position.z===p.position.z)l.push(c)});return l}
return (async function(){
  var mons=vivos();
  for(var t=0;t<16&&!mons.length;t++){g.say("/m Cyclops,3,,3");await wait(1200);mons=vivos()}
  if(!mons.length)return{erro:"nenhum monstro no mapa",log:linhas(3)};
  // alvo = o mais LONGE (nao morre no punho e da um lado limpo), mas dentro da tela
  var d=function(c){return Math.max(Math.abs(c.position.x-p.position.x),Math.abs(c.position.y-p.position.y))};
  mons=mons.filter(function(c){return d(c)<=5});
  mons.sort(function(a,b){return d(b)-d(a)});
  var alvo=mons[0];
  g.attack(alvo.id);await wait(500);
  var ladoAlvo=side(p.position,alvo.position);
  var costas=SIDE[(SIDE.indexOf(ladoAlvo)+2)%4];
  var out={alvo:alvo.name,dist:d(alvo),ladoAlvo:ladoAlvo,olhandoPara:costas};
  // A: sem o 0xC8 — a onda tem que sair para onde o personagem OLHA
  g.sendAimAtTarget(false);g.turn(SIDE.indexOf(costas));await wait(700);
  out.antesA=estado();window.__fx=[];g.say("exevo frigo hur");await wait(1200);
  out.semAim={dir:SIDE[p.direction]||p.direction,fx:fxSides(),depois:estado()};
  await wait(5000);
  // B: com o 0xC8 — mesma direcao do personagem, onda tem que virar para o ALVO
  g.sendAimAtTarget(true);g.turn(SIDE.indexOf(costas));await wait(700);
  out.ladoAlvoB=side(p.position,alvo.position);
  out.antesB=estado();window.__fx=[];g.say("exevo frigo hur");await wait(1200);
  out.comAim={dir:SIDE[p.direction]||p.direction,fx:fxSides(),depois:estado()};
  out.log=linhas(4);
  var checks=[
    ["personagem de costas para o alvo nas duas rodadas",out.semAim.dir===costas&&out.comAim.dir===costas],
    ["alvo marcado nas duas rodadas",out.antesA.alvo>0&&out.antesB.alvo>0],
    ["sem aim: a onda saiu",out.semAim.fx.n>=8],
    ["sem aim: onda para onde o personagem olha ("+costas+")",dom(out.semAim.fx)===costas],
    ["com aim: a onda saiu",out.comAim.fx.n>=8],
    ["com aim: onda para o lado do alvo ("+out.ladoAlvoB+")",dom(out.comAim.fx)===out.ladoAlvoB],
    ["com aim: quase nada nas costas ("+costas+")",out.comAim.fx[costas]<=2],
    ["as duas ondas cobriram o mesmo tanto de tile",Math.abs(out.semAim.fx.n-out.comAim.fx.n)<=2]
  ];
  out.checks=checks;out.ok=checks.filter(function(c){return c[1]}).length+"/"+checks.length;
  return out;
})()})()'

HP="$(dirname "$0")/../web/headless_probe.mjs"
EVALS="$(login $ACCOUNT)@3;;$(enter "$CHAR")@8;;$SETUP@13;;$CLEAN@15;;$SPAWN@17;;$RUN@21;;$CLEAN@48;;$BYE@50"
PROBE_PORT=9337 PROBE_EVALS="$EVALS" node "$HP" http://localhost:5173/ 53 "$S/shot_aimtarget.png" "$S/probe_aimtarget.log" 2>&1 | grep "eval@\|EXCEPTION" | cut -c1-1200
echo
python - "$S/probe_aimtarget.log" <<'PY'
import json,re,sys
txt=open(sys.argv[1],encoding='utf-8',errors='replace').read()
m=[x for x in re.findall(r'\[eval@21s\] (.*)', txt)]
if not m: print("sem resultado do experimento (veja o log)"); sys.exit(1)
try: d=json.loads(m[-1])
except Exception: print(m[-1][:400]); sys.exit(1)
if 'erro' in d: print("ERRO:", d['erro']); sys.exit(1)
print("alvo %s ao %s; personagem olhando para %s" % (d['alvo'], d['ladoAlvo'], d['olhandoPara']))
print("  antes A: %s" % d.get('antesA'))
print("  sem aim: %s" % d['semAim'])
print("  antes B: %s" % d.get('antesB'))
print("  com aim: %s" % d['comAim'])
for l in d.get('log',[]): print("   | "+l)
for nome, ok in d['checks']: print(("  [ok] " if ok else "  [FALHOU] ")+nome)
print("\n%s checks" % d['ok'])
sys.exit(0 if d['ok'].split('/')[0]==d['ok'].split('/')[1] else 1)
PY
