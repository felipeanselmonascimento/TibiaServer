#!/bin/bash
# Sonda E2E do View/Use armado AGINDO NO ITEM DA MOCHILA (celular). O modo da coluna
# esquerda ("toque para olhar") so' valia para o toque no MAPA: tocar num item da
# mochila com o View ligado nao fazia nada — o slot so' respondia a duplo clique
# (mouse) e a segurar (menu do item). Aqui os quatro caminhos sao exercitados, com
# o `send` da sessao grampeado para ler o opcode que saiu (0x8c Look, 0x82 UseItem):
#   1) View armado + TOQUE curto no item -> manda Look, desarma o modo
#   2) View armado + CLIQUE de mouse     -> idem, pelo onClick do slot (desktop)
#   3) Sem modo armado, toque curto      -> nao manda nada (arrasto/menu seguem valendo)
#   4) Use armado + toque no item        -> manda UseItem, desarma o modo
# O `?ui=mobile` e' obrigatorio: headless nao tem `pointer: coarse`.
#   bash tools/webclient/probe_tapmode_bag.sh ["Knight Noob 2"] [@test2]
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-tapmode}"; mkdir -p "$S"
CHAR=${1:-"Knight Noob 2"}; ACCOUNT=${2:-${PROBE_ACCOUNT:-@test2}}
export PROBE_SIZE=${PROBE_SIZE:-900,420}
export PROBE_UA="Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado"})()'
ENTER='(function(){var li=[].slice.call(document.querySelectorAll("[data-testid=character-list] li button")).find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'

# gaveta MOCHILA aberta + helpers no window (grampo do send, toque curto, estado do modo)
BAG='(function(){
  var g=window.__game;
  var envio=g.send.bind(g); g.__sent=[]; g.send=function(b){g.__sent.push(b[0]);return envio(b)};
  window.__tap={
    limpa:function(){g.__sent.length=0},
    enviados:function(){return g.__sent.filter(function(o){return o!==0x1d&&o!==0x1e}).map(function(o){return "0x"+o.toString(16)})},
    mandou:function(op){return g.__sent.indexOf(op)>=0},
    armado:function(){var b=document.querySelector("[data-testid=tap-look]"),u=document.querySelector("[data-testid=tap-use]");return {look:!!b&&b.className.indexOf("active")>=0,use:!!u&&u.className.indexOf("active")>=0}},
    arma:function(qual){var b=document.querySelector("[data-testid=tap-"+qual+"]");if(!b)return false;if(b.className.indexOf("active")<0)b.click();return true},
    icones:function(){return [].slice.call(document.querySelectorAll(".container .slot .item-icon"))},
    toque:function(el){var r=el.getBoundingClientRect(),x=r.left+r.width/2,y=r.top+r.height/2;
      function ev(type,ativo){var t=new Touch({identifier:1,target:el,clientX:x,clientY:y,pageX:x,pageY:y});var e=new TouchEvent(type,{bubbles:true,cancelable:true,touches:ativo?[t]:[],targetTouches:ativo?[t]:[],changedTouches:[t]});el.dispatchEvent(e);return e}
      ev("touchstart",true);return ev("touchend",false)},
    espera:function(ms,f){return new Promise(function(r){setTimeout(function(){r(f())},ms)})},
    /* arma o modo, ESPERA o React repintar: o onTap do icone e um closure novo */
    passo:function(modo,acao){var t=window.__tap,ic=t.icones();if(!ic.length)return Promise.resolve("sem item na mochila");
      if(modo)t.arma(modo);
      return t.espera(300,function(){t.limpa();return acao(ic)}).then(function(ev){
        return t.espera(600,function(){return {opcodes:t.enviados(),cliqueEngolido:!!(ev&&ev.defaultPrevented),modoDepois:t.armado()}})})}
  };
  var b=document.querySelector("[data-testid=tab-bag]");if(!b)return "sem aba mochila";b.click();
  return new Promise(function(r){setTimeout(function(){r({gaveta:!!document.querySelector("[data-testid=mobile-sheet]"),icones:window.__tap.icones().length,botoesDeModo:!!document.querySelector("[data-testid=tap-look]")})},400)})})()'

# 1) View armado + TOQUE curto no ultimo item da mochila
TOQUE_LOOK='window.__tap.passo("look",function(ic){return window.__tap.toque(ic[ic.length-1])}).then(function(r){return {toqueOlhou:r.opcodes.indexOf("0x8c")>=0,cliqueEngolido:r.cliqueEngolido,desarmou:!r.modoDepois.look,opcodes:r.opcodes}})'
# 2) View armado + CLIQUE de mouse no slot (o caminho do desktop)
CLIQUE_LOOK='window.__tap.passo("look",function(ic){ic[0].dispatchEvent(new MouseEvent("click",{bubbles:true,cancelable:true}));return null}).then(function(r){return {cliqueOlhou:r.opcodes.indexOf("0x8c")>=0,desarmou:!r.modoDepois.look,opcodes:r.opcodes}})'
# 3) sem modo armado o toque curto nao faz nada (nem menu, nem pacote)
TOQUE_SOLTO='window.__tap.passo(null,function(ic){return window.__tap.toque(ic[ic.length-1])}).then(function(r){return {mudo:r.opcodes.length===0,cliqueEngolido:r.cliqueEngolido,menuAberto:!!document.querySelector("[data-testid=context-menu]"),opcodes:r.opcodes}})'
# 4) Use armado + toque curto: item comum manda UseItem; multiuso arma o "usar com" (regra do client)
TOQUE_USE='(function(){var g=window.__game,c=g.containers.values().next().value,i=0,esperado="usa";
  for(var k=0;k<c.items.length;k++){var t=c.items[k].type;if(!t.isContainer&&!t.isMultiUse){i=k;break}if(k===c.items.length-1){i=0;esperado=c.items[0].type.isContainer?"abre":"usar com"}}
  var alvo=c.items[i];
  return window.__tap.passo("use",function(){var s=[].slice.call(document.querySelectorAll("[data-testid=container-"+c.id+"] .slot"));return window.__tap.toque(s[i].querySelector(".item-icon"))}).then(function(r){
    var usou=r.opcodes.indexOf("0x82")>=0,pediuAlvo=!!document.querySelector("[data-testid=use-with-hint]");
    return {item:alvo.id+" "+(alvo.type.name||""),esperado:esperado,toqueUsou:usou,pediuAlvo:pediuAlvo,agiu:esperado==="usar com"?pediuAlvo:usou,cliqueEngolido:r.cliqueEngolido,desarmou:!r.modoDepois.use,opcodes:r.opcodes}})})()'

BYE='(function(){if(window.__game)window.__game.disconnect();return "fim"})()'

PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$BAG@18;;$TOQUE_LOOK@20;;$CLIQUE_LOOK@24;;$TOQUE_SOLTO@28;;$TOQUE_USE@31;;$BYE@35" \
  node "$(dirname "$0")/../web/headless_probe.mjs" "http://localhost:5173/?ui=mobile" 37 "$S/shot.png" "$S/tapmode.log" 2>&1 \
  | grep -v "vite\|DevTools\|favicon\|\[attach\]" | cut -c1-400
