import { useEffect, useLayoutEffect, useMemo, useRef, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import { ResourceType } from "@/core/game/LocalPlayer";
import {
  AFFINITIES, AFFINITY_NAME, canAddPoints, canRemovePoints, ChangeState, convictionText,
  dedicationText, domainPoints, GemAction, FragmentType, GemQuality, isFull, QUALITY_NAME,
  revelationStage, VOCATION_NAME, VR_NAME, vesselResonance, WheelState, WHEEL_SLOTS,
  type WheelGem, type WheelPreset, type WheelSlotDef, type WheelTab, type WheelTable,
} from "@/core/game/Wheel";
import "./WheelWindow.css";

/** o tabuleiro nasce no tamanho do client de PC e a tela inteira e' escalada para caber */
const LADO = 522;
const CENTRO = LADO / 2;
/** cor de cada dominio (quadrante) */
const COR_DOMINIO: Record<number, string> = { 1: "#4caf50", 2: "#e05252", 3: "#4a90d9", 4: "#9b59b6" };
/** saldos de gema e fragmento (server_definitions.hpp) */
const RES = { lesserGem: 0x51, regularGem: 0x52, greaterGem: 0x53, lesserFrag: 0x54, greaterFrag: 0x55 };

const ouro = (v: number) => Math.round(v).toLocaleString("pt-BR");

/** a tabela da roda e' gerada (tools/webclient/gen_wheel_data.py) e buscada na 1a abertura */
function useTabela(): { tabela: WheelTable | null; erro: string } {
  const [estado, setEstado] = useState<{ tabela: WheelTable | null; erro: string }>({ tabela: cacheTabela, erro: "" });
  useEffect(() => {
    // ja' no cache: pode ter chegado DEPOIS do useState inicial (o efeito roda duas
    // vezes no modo estrito do React, e a 2a via caia neste return sem avisar a tela —
    // a janela ficava presa em "carregando a tabela da roda")
    if (cacheTabela) { setEstado((e) => (e.tabela ? e : { tabela: cacheTabela, erro: "" })); return; }
    let vivo = true;
    fetch(`${import.meta.env.BASE_URL}data/wheel.json`)
      .then((r) => (r.ok ? r.json() : Promise.reject(new Error(`HTTP ${r.status}`))))
      .then((t: WheelTable) => { cacheTabela = t; if (vivo) setEstado({ tabela: t, erro: "" }); })
      .catch((e: Error) => { if (vivo) setEstado({ tabela: null, erro: e.message }); });
    return () => { vivo = false; };
  }, []);
  return estado;
}
let cacheTabela: WheelTable | null = null;

/**
 * Escala que faz o tabuleiro de 522 caber na caixa. E' o que resolve a roda no celular:
 * o desenho continua nas coordenadas do client de PC e so' o conjunto encolhe, entao os
 * alvos de toque encolhem junto e nao existe um segundo layout para manter.
 */
function useEscala(lado: number) {
  const caixa = useRef<HTMLDivElement>(null);
  const [k, setK] = useState(1);
  useLayoutEffect(() => {
    const el = caixa.current;
    if (!el) return;
    const medir = () => {
      const r = el.getBoundingClientRect();
      if (r.width > 0 && r.height > 0) setK(Math.min(1, Math.min(r.width / lado, r.height / lado)));
    };
    medir();
    const ro = new ResizeObserver(medir);
    ro.observe(el);
    return () => ro.disconnect();
  }, [lado]);
  return { caixa, k };
}

/** caminho SVG de uma fatia de coroa (o slot da roda) */
function setor(r0: number, r1: number, g0: number, g1: number): string {
  const rad = (g: number) => (g * Math.PI) / 180;
  const p = (r: number, g: number) => `${(CENTRO + r * Math.cos(rad(g))).toFixed(2)} ${(CENTRO + r * Math.sin(rad(g))).toFixed(2)}`;
  const grande = g1 - g0 > 180 ? 1 : 0;
  if (r0 <= 0) return `M ${CENTRO} ${CENTRO} L ${p(r1, g0)} A ${r1} ${r1} 0 ${grande} 1 ${p(r1, g1)} Z`;
  return `M ${p(r0, g0)} L ${p(r1, g0)} A ${r1} ${r1} 0 ${grande} 1 ${p(r1, g1)} L ${p(r0, g1)} A ${r0} ${r0} 0 ${grande} 0 ${p(r0, g0)} Z`;
}

/**
 * Wheel of Destiny: a roda de pontos, o Gem Atelier, o Workshop de grades e os presets —
 * as mesmas telas do client de PC (`client/mods/game_wheel/`), no mesmo protocolo.
 *
 * Como no Task Board, nenhuma acao adivinha resultado: o servidor reenvia a roda inteira
 * depois de cada uma. O que existe de local e' o RASCUNHO de pontos, que so' vira verdade
 * no Aplicar (e o proprio servidor auto-aplica quando o jogador esta' longe do templo).
 */
export function WheelWindow({ session }: { session: GameSession }) {
  const w = session.wheel;
  const d = w.data;
  const { tabela, erro } = useTabela();
  const fechar = () => session.closeWheel();

  const gold = (session.player.resources.get(ResourceType.BankBalance) ?? 0) + (session.player.resources.get(ResourceType.GoldEquipped) ?? 0);

  return (
    <div className="modal-backdrop" data-testid="wheel-backdrop" onMouseDown={fechar}>
      <section className="panel-box outfit-window wheel-window" data-testid="wheel-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span className="cyclo-title">Wheel of Destiny</span>
          {d?.canUse && <span className="wheel-voc">{VOCATION_NAME[d.vocation] ?? "?"}</span>}
          <nav className="cyclo-tabs" data-testid="wheel-tabs">
            {(["wheel", "atelier", "vessel", "presets"] as WheelTab[]).map((t) => (
              <button key={t} type="button" className={w.tab === t ? "on" : ""} data-testid={`wheel-tab-${t}`} onClick={() => session.wheelTab(t)}>
                {t === "wheel" ? "Roda" : t === "atelier" ? "Gemas" : t === "vessel" ? "Mods" : "Presets"}
              </button>
            ))}
          </nav>
          <span className="spacer" />
          <button type="button" className="cyclo-x" data-testid="wheel-close" onClick={fechar}>✕</button>
        </header>

        {!d ? (
          <div className="wheel-body wheel-vazio muted" data-testid="wheel-loading">abrindo a roda...</div>
        ) : !d.canUse ? (
          <div className="wheel-body wheel-vazio" data-testid="wheel-bloqueada">
            <p>A Wheel of Destiny pede um personagem <b>acima do level 50</b>, <b>promovido</b> e com <b>Premium</b> ativo.</p>
          </div>
        ) : erro ? (
          <div className="wheel-body wheel-vazio muted">nao consegui carregar a tabela da roda ({erro})</div>
        ) : !tabela ? (
          <div className="wheel-body wheel-vazio muted">carregando a tabela da roda...</div>
        ) : (
          <div className="wheel-body" data-testid="wheel-body">
            {w.tab === "wheel" && <AbaRoda session={session} tabela={tabela} />}
            {w.tab === "atelier" && <AbaAtelier session={session} tabela={tabela} />}
            {w.tab === "vessel" && <AbaWorkshop session={session} tabela={tabela} />}
            {w.tab === "presets" && <AbaPresets session={session} tabela={tabela} />}
          </div>
        )}

        <footer className="outfit-footer wheel-pe">
          <i className="wheel-saldo" title="ouro (banco + carregado)">Ouro <b>{ouro(gold)}</b></i>
          <i className="wheel-saldo" title="Lesser Fragments">Frag. menor <b>{ouro(session.player.resources.get(RES.lesserFrag) ?? 0)}</b></i>
          <i className="wheel-saldo" title="Greater Fragments">Frag. maior <b>{ouro(session.player.resources.get(RES.greaterFrag) ?? 0)}</b></i>
          {d?.canUse && <i className="wheel-saldo pontos" data-testid="wheel-pontos">Pontos <b>{w.freePoints} / {w.totalPoints}</b></i>}
          <span className="spacer" />
          {d?.canUse && (
            <>
              <button
                type="button" data-testid="wheel-desfazer" disabled={!w.dirty}
                onClick={() => { w.discard(); session.events.emit("changed"); }}
              >
                Desfazer
              </button>
              <button
                type="button" data-testid="wheel-zerar" disabled={d.changeState !== ChangeState.Full}
                title={d.changeState === ChangeState.Full ? "zera todos os pontos (aplique depois)" : "so' dentro do templo da' para tirar pontos"}
                onClick={() => { w.clearPoints(); session.events.emit("changed"); }}
              >
                Zerar
              </button>
              <button
                type="button" className="ok" data-testid="wheel-aplicar" disabled={!w.dirty || d.changeState === ChangeState.ReadOnly}
                onClick={() => session.saveWheel(w.pontos, w.vessels)}
              >
                Aplicar
              </button>
            </>
          )}
          <button type="button" data-testid="wheel-fechar" onClick={fechar}>Fechar</button>
        </footer>
      </section>
    </div>
  );
}

// ===================================================================== aba da roda

function AbaRoda({ session, tabela }: { session: GameSession; tabela: WheelTable }) {
  const w = session.wheel;
  const d = w.data!;
  const pontos = w.pontos;
  const { caixa, k } = useEscala(LADO);
  const sel = w.selectedSlot;
  const def = sel ? tabela.slots[sel - 1] : undefined;
  const porDominio = useMemo(() => domainPoints(tabela, pontos), [tabela, pontos, w.version]); // eslint-disable-line react-hooks/exhaustive-deps

  const escolher = (slot: number) => { w.selectedSlot = slot; w.version++; session.events.emit("changed"); };
  const mexer = (delta: number) => {
    if (!def) return;
    w.changePoints(def.slot - 1, delta, def.maxPoints);
    session.events.emit("changed");
    // longe do templo o servidor auto-aplica cada ponto, igual ao client de PC
    if (d.changeState === ChangeState.AddOnly && delta > 0) session.saveWheel(w.pontos, w.vessels);
  };

  return (
    <div className="wheel-roda">
      <div className="wheel-tabuleiro" ref={caixa}>
        <div className="wheel-placa" style={{ width: LADO, height: LADO, transform: `translate(-50%, -50%) scale(${k})` }}>
          <img className="wheel-fundo" src={`${import.meta.env.BASE_URL}ui/wheel/backdrop_skillwheel.png`} alt="" draggable={false} />
          <svg viewBox={`0 0 ${LADO} ${LADO}`} width={LADO} height={LADO} data-testid="wheel-svg">
            {tabela.slots.map((s) => {
              const p = pontos[s.slot - 1] ?? 0;
              const frac = Math.min(1, p / s.maxPoints);
              const g0 = s.slice * s.angle;
              const g1 = g0 + s.angle;
              const cheio = p >= s.maxPoints;
              const podeSomar = canAddPoints(tabela, s.slot, pontos, w.freePoints);
              return (
                <g key={s.slot} className={`wheel-slot${sel === s.slot ? " sel" : ""}${cheio ? " cheio" : ""}${podeSomar ? " livre" : ""}`}
                   onClick={() => escolher(s.slot)} data-testid={`wheel-slot-${s.slot}`}>
                  <path d={setor(s.inner, s.radius, g0, g1)} fill={COR_DOMINIO[s.domain]} fillOpacity={0.10} stroke="#0b0e14" strokeWidth={1.5} />
                  {frac > 0 && (
                    <path d={setor(s.inner, s.inner + (s.radius - s.inner) * frac, g0, g1)} fill={COR_DOMINIO[s.domain]} fillOpacity={cheio ? 0.85 : 0.55} pointerEvents="none" />
                  )}
                  {sel === s.slot && <path d={setor(s.inner, s.radius, g0, g1)} fill="none" stroke="#fff" strokeWidth={2} pointerEvents="none" />}
                </g>
              );
            })}
            {/* os quatro vessels, um por dominio, na diagonal do quadrante */}
            {AFFINITIES.map((a) => {
              const dom = a + 1;
              const vr = vesselResonance(tabela, dom, pontos);
              const gema = w.vessels[a] ?? -1;
              const ang = [225, 315, 135, 45][a]!;
              const x = CENTRO + 236 * Math.cos((ang * Math.PI) / 180);
              const y = CENTRO + 236 * Math.sin((ang * Math.PI) / 180);
              return (
                <g key={a} className="wheel-vessel" data-testid={`wheel-vessel-${a}`} onClick={() => session.wheelTab("atelier")}>
                  <circle cx={x} cy={y} r={17} fill="#0b0e14" stroke={COR_DOMINIO[dom]} strokeWidth={2} strokeOpacity={gema >= 0 ? 1 : 0.35} />
                  <text x={x} y={y + 4} textAnchor="middle" fill={gema >= 0 ? "#e8c15c" : "#5d6b80"} fontSize={12}>{vr === 0 ? "—" : "I".repeat(vr)}</text>
                </g>
              );
            })}
          </svg>
          {/*
            O desenho de cada fatia. A folha `icons-skillwheel-mediumperks` e' uma tira
            de 30x30 e o recorte de cada slot vem da tabela gerada (WheelIcons do client
            de PC, por vocacao). Vao como divs por cima do SVG — recortar sprite dentro
            de <image> exigiria um clipPath por icone. O icone acende quando a fatia
            enche, que e' quando a conviccao liga.
          */}
          {tabela.slots.map((s) => {
            const rec = tabela.icons[String(d.vocation)]?.[s.slot - 1]?.icon;
            if (!rec) return null;
            const [ix, iy, iw, ih] = rec as [number, number, number, number];
            const g = (s.slice + 0.5) * s.angle;
            const r = (s.inner + s.radius) / 2;
            const x = CENTRO + r * Math.cos((g * Math.PI) / 180);
            const y = CENTRO + r * Math.sin((g * Math.PI) / 180);
            return (
              <span
                key={s.slot} className={`wheel-icone${isFull(s, pontos) ? " on" : ""}`} data-testid={`wheel-icone-${s.slot}`}
                onClick={() => escolher(s.slot)}
                style={{
                  left: x - iw / 2, top: y - ih / 2, width: iw, height: ih,
                  backgroundImage: `url(${import.meta.env.BASE_URL}ui/wheel/icons-skillwheel-mediumperks.png)`,
                  backgroundPosition: `-${ix}px -${iy}px`,
                }}
              />
            );
          })}
        </div>
      </div>

      <aside className="wheel-lado">
        <section className="wheel-cartao" data-testid="wheel-detalhe">
          {!def ? (
            <p className="muted">toque numa fatia da roda para ver o que ela da'.</p>
          ) : (
            <>
              <h4>Fatia {def.slot} <span className="muted">dominio {def.domain} · anel {def.ring}</span></h4>
              <div className="wheel-barra"><i style={{ width: `${Math.min(100, ((pontos[def.slot - 1] ?? 0) / def.maxPoints) * 100)}%`, background: COR_DOMINIO[def.domain] }} /></div>
              <p className="wheel-conta" data-testid="wheel-detalhe-pontos">{pontos[def.slot - 1] ?? 0} / {def.maxPoints}</p>
              <p className="wheel-ded"><b>Dedicacao</b><br />{dedicationText(tabela, def, pontos[def.slot - 1] ?? 0, d.vocation) || "—"}</p>
              {(() => {
                const c = convictionText(tabela, def, d.vocation);
                const ligada = isFull(def, pontos);
                return (
                  <p className={`wheel-conv${ligada ? " on" : ""}`}>
                    <b>Conviccao</b> {!ligada && <i className="muted">(precisa encher a fatia)</i>}<br />
                    <b className="nome">{c.titulo}</b>
                    {c.linhas.map((l, i) => <span key={i}>{l}</span>)}
                  </p>
                );
              })()}
              <div className="wheel-botoes">
                <button type="button" data-testid="wheel-menos-max" disabled={!canRemovePoints(tabela, def.slot, pontos, d.changeState)} onClick={() => mexer(-def.maxPoints)}>− Max</button>
                <button type="button" data-testid="wheel-menos" disabled={!canRemovePoints(tabela, def.slot, pontos, d.changeState)} onClick={() => mexer(-1)}>−1</button>
                <button type="button" data-testid="wheel-mais" disabled={!canAddPoints(tabela, def.slot, pontos, w.freePoints)} onClick={() => mexer(1)}>+1</button>
                <button type="button" data-testid="wheel-mais-max" disabled={!canAddPoints(tabela, def.slot, pontos, w.freePoints)} onClick={() => mexer(def.maxPoints)}>+ Max</button>
              </div>
              {d.changeState !== ChangeState.Full && <p className="wheel-aviso">Para TIRAR pontos e' preciso estar no templo de uma cidade.</p>}
            </>
          )}
        </section>

        <section className="wheel-cartao" data-testid="wheel-revelacao">
          <h4>Revelation</h4>
          {AFFINITIES.map((a) => {
            const dom = a + 1;
            const p = porDominio[dom] ?? 0;
            const estagio = revelationStage(tabela, p);
            const proximo = tabela.revelation.stages[estagio] ?? tabela.revelation.stages[2]!;
            return (
              <div key={a} className="wheel-dom" data-testid={`wheel-dominio-${dom}`}>
                <span className="ponto" style={{ background: COR_DOMINIO[dom] }} />
                <span className="nome">{AFFINITY_NAME[a]}</span>
                <span className="est">{estagio === 0 ? "travado" : `estagio ${estagio} (+${tabela.revelation.bonus[estagio - 1]})`}</span>
                <span className="pts">{p} / {proximo}</span>
                <span className="vr">{VR_NAME[vesselResonance(tabela, dom, pontos)]}</span>
              </div>
            );
          })}
        </section>
      </aside>
    </div>
  );
}

// ===================================================================== gem atelier

/**
 * Texto do modificador de uma gema, com os buracos preenchidos: o `@` e' o primeiro
 * valor e o `#` o segundo — e' assim que o client de PC monta ("+@ Hit Points" vira
 * "+100 Hit Points"). O grade multiplica o valor.
 */
function nomeDoMod(tabela: WheelTable, id: number | undefined, grade = 0, escala: number[] = []): string {
  if (id === undefined) return "";
  const m = tabela.gemMods[String(id)];
  if (!m) return `mod ${id}`;
  const fator = grade > 0 ? (escala[grade - 1] ?? 1) : 1;
  const n = (v: number) => String(Math.round(v * fator * 100) / 100);
  return m.text.replace(/@/g, n(m.v1)).replace(/#/g, n(m.v2)).split("\n").join(" · ");
}

/** texto do mod SUPREMO da gema (a tabela dele e' por vocacao) */
function supremoTexto(tabela: WheelTable, vocacao: number, id: number, grade: number): string {
  const m = tabela.supremeMods[String(vocacao)]?.[String(id)];
  if (!m) return `mod supremo ${id}`;
  return `${textoDoMod(m.text, m.base, grade, tabela.costs.gradeScale)}${m.desc ? ` (${m.desc})` : ""}`;
}

function AbaAtelier({ session, tabela }: { session: GameSession; tabela: WheelTable }) {
  const w = session.wheel;
  const d = w.data!;
  const [afinidade, setAfinidade] = useState<number | -1>(-1);
  const [qualidade, setQualidade] = useState<number | -1>(-1);
  const [soTrancadas, setSoTrancadas] = useState(false);
  const [confirmar, setConfirmar] = useState<{ texto: string; ok: () => void } | null>(null);

  const gold = (session.player.resources.get(ResourceType.BankBalance) ?? 0) + (session.player.resources.get(ResourceType.GoldEquipped) ?? 0);
  const estoque = [
    session.player.resources.get(RES.lesserGem) ?? 0,
    session.player.resources.get(RES.regularGem) ?? 0,
    session.player.resources.get(RES.greaterGem) ?? 0,
  ];

  const lista = d.gems.filter((g) =>
    (afinidade < 0 || g.affinity === afinidade) && (qualidade < 0 || g.quality === qualidade) && (!soTrancadas || g.locked));
  const sel = w.selectedGem !== null ? d.gems[w.selectedGem] : undefined;
  const escolher = (i: number) => { w.selectedGem = i; w.version++; session.events.emit("changed"); };

  const noVessel = (g: WheelGem) => w.vessels[g.affinity] === g.index;

  return (
    <div className="wheel-atelier">
      <section className="wheel-revelar" data-testid="wheel-revelar">
        <h4>Revelar gema</h4>
        {[0, 1, 2].map((q) => {
          const custo = tabela.costs.reveal[q] ?? 0;
          const semOuro = gold < custo;
          const semGema = (estoque[q] ?? 0) <= 0;
          const cheio = d.gems.length >= tabela.maxRevealedGems;
          const motivo = semGema ? `voce nao tem gemas ${QUALITY_NAME[q]} por revelar`
            : semOuro ? `precisa de ${ouro(custo)} de ouro`
            : cheio ? `o limite e' ${tabela.maxRevealedGems} gemas reveladas` : "";
          return (
            <div key={q} className="wheel-revel-linha">
              <span className="q">{QUALITY_NAME[q]}</span>
              <span className="muted">x{estoque[q] ?? 0}</span>
              <span className="custo">{ouro(custo)}</span>
              <button
                type="button" data-testid={`wheel-revelar-${q}`} disabled={!!motivo} title={motivo}
                onClick={() => session.wheelGemAction(GemAction.Reveal, q)}
              >
                Revelar
              </button>
            </div>
          );
        })}
        <p className="muted wheel-nota">Lesser da' 1 mod basico; Regular da' 2; Greater da' 2 basicos e 1 supremo.</p>
      </section>

      <section className="wheel-gemas">
        <div className="wheel-filtros">
          <select value={afinidade} onChange={(e) => setAfinidade(Number(e.target.value))} data-testid="wheel-filtro-afinidade">
            <option value={-1}>todas as afinidades</option>
            {AFFINITIES.map((a) => <option key={a} value={a}>{AFFINITY_NAME[a]}</option>)}
          </select>
          <select value={qualidade} onChange={(e) => setQualidade(Number(e.target.value))} data-testid="wheel-filtro-qualidade">
            <option value={-1}>todas as qualidades</option>
            {[0, 1, 2].map((q) => <option key={q} value={q}>{QUALITY_NAME[q]}</option>)}
          </select>
          <label className="wheel-check"><input type="checkbox" checked={soTrancadas} onChange={(e) => setSoTrancadas(e.target.checked)} /> so' trancadas</label>
          <span className="muted">{lista.length} de {d.gems.length}</span>
        </div>
        <ul className="wheel-lista-gemas" data-testid="wheel-lista-gemas">
          {lista.map((g) => (
            <li key={g.index} className={`${w.selectedGem === g.index ? "selected" : ""}${w.revealedGem === g.index ? " nova" : ""}`}
                data-testid={`wheel-gema-${g.index}`} onClick={() => escolher(g.index)}>
              <span className="bolha" style={{ background: COR_DOMINIO[g.affinity + 1] }} />
              <span className="q">{QUALITY_NAME[g.quality]}</span>
              <span className="mods">{[g.basic1, g.basic2, g.supreme].filter((x) => x !== undefined).map((m) => nomeDoMod(tabela, m, d.basicGrades[m ?? 0] ?? 0, tabela.costs.gradeScale)).join(" · ")}</span>
              {g.locked && <span className="cad" title="trancada">🔒</span>}
              {noVessel(g) && <span className="eq" title="equipada">★</span>}
            </li>
          ))}
          {lista.length === 0 && <li className="vazia muted">nenhuma gema com esses filtros</li>}
        </ul>
      </section>

      <section className="wheel-cartao wheel-gema-detalhe" data-testid="wheel-gema-ficha">
        {!sel ? (
          <p className="muted">toque numa gema para ver os mods dela.</p>
        ) : (
          <>
            <h4>Gema {QUALITY_NAME[sel.quality]} <span style={{ color: COR_DOMINIO[sel.affinity + 1] }}>{AFFINITY_NAME[sel.affinity]}</span></h4>
            <ol className="wheel-mods">
              <li>{nomeDoMod(tabela, sel.basic1, d.basicGrades[sel.basic1] ?? 0, tabela.costs.gradeScale)}</li>
              {sel.basic2 !== undefined && <li>{nomeDoMod(tabela, sel.basic2, d.basicGrades[sel.basic2] ?? 0, tabela.costs.gradeScale)}</li>}
              {sel.supreme !== undefined && <li className="sup">{supremoTexto(tabela, d.vocation, sel.supreme, d.supremeGrades[sel.supreme] ?? 0)}</li>}
            </ol>
            <p className="muted">
              Mods ligados: {Math.min(vesselResonance(tabela, sel.affinity + 1, w.pontos), sel.quality + 1)} de {sel.quality + 1} —{" "}
              {VR_NAME[vesselResonance(tabela, sel.affinity + 1, w.pontos)]}
            </p>
            <div className="wheel-gema-acoes">
              <button type="button" data-testid="wheel-gema-lock" onClick={() => session.wheelGemAction(GemAction.ToggleLock, sel.index)}>
                {sel.locked ? "Destrancar" : "Trancar"}
              </button>
              {noVessel(sel) ? (
                <button type="button" data-testid="wheel-gema-tirar" onClick={() => { w.setVessel(sel.affinity, -1); session.events.emit("changed"); }}>Tirar do vessel</button>
              ) : (
                <button type="button" data-testid="wheel-gema-por" onClick={() => { w.setVessel(sel.affinity, sel.index); session.events.emit("changed"); }}>Por no vessel</button>
              )}
              <button
                type="button" data-testid="wheel-gema-switch"
                disabled={sel.locked || noVessel(sel) || gold < (tabela.costs.switch[sel.quality] ?? 0)}
                title={`troca o dominio por ${ouro(tabela.costs.switch[sel.quality] ?? 0)} de ouro`}
                onClick={() => setConfirmar({ texto: `Trocar o dominio desta gema por ${ouro(tabela.costs.switch[sel.quality] ?? 0)} de ouro?`, ok: () => session.wheelGemAction(GemAction.SwitchDomain, sel.index) })}
              >
                Trocar dominio
              </button>
              <button
                type="button" className="perigo" data-testid="wheel-gema-destruir" disabled={sel.locked || noVessel(sel)}
                title={sel.locked ? "destranque antes" : noVessel(sel) ? "tire do vessel antes" : "vira fragmentos"}
                onClick={() => setConfirmar({ texto: "Destruir esta gema? Ela vira fragmentos.", ok: () => session.wheelGemAction(GemAction.Destroy, sel.index) })}
              >
                Destruir
              </button>
            </div>
            {(sel.locked || noVessel(sel)) && <p className="muted wheel-nota">gema trancada ou no vessel nao pode ser trocada nem destruida.</p>}
          </>
        )}
        {w.dirty && <p className="wheel-aviso">o vessel so' muda de verdade quando voce clicar em Aplicar.</p>}
      </section>

      {confirmar && (
        <div className="wheel-confirm" data-testid="wheel-confirm">
          <div className="wheel-confirm-caixa">
            <p>{confirmar.texto}</p>
            <div className="wheel-confirm-acoes">
              <button type="button" className="ok" data-testid="wheel-confirm-ok" onClick={() => { confirmar.ok(); setConfirmar(null); }}>Confirmar</button>
              <button type="button" data-testid="wheel-confirm-cancel" onClick={() => setConfirmar(null)}>Cancelar</button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

// ===================================================================== workshop (grades)

/** o texto do mod ja' com o valor do grade aplicado (x1.10 / x1.20 / x1.50) */
function textoDoMod(tpl: string, base: number, grade: number, escala: number[]): string {
  const fator = grade > 0 ? (escala[grade - 1] ?? 1) : 1;
  const valor = Math.round(base * fator * 100) / 100;
  return tpl.replace(/%s/g, String(valor)).replace(/%%/g, "%");
}

function AbaWorkshop({ session, tabela }: { session: GameSession; tabela: WheelTable }) {
  const w = session.wheel;
  const d = w.data!;
  const [supremo, setSupremo] = useState(false);
  const [busca, setBusca] = useState("");

  const gold = (session.player.resources.get(ResourceType.BankBalance) ?? 0) + (session.player.resources.get(ResourceType.GoldEquipped) ?? 0);
  const fragMenor = session.player.resources.get(RES.lesserFrag) ?? 0;
  const fragMaior = session.player.resources.get(RES.greaterFrag) ?? 0;

  const mods: Array<[string, { text: string; base: number; desc?: string }]> = supremo
    ? Object.entries(tabela.supremeMods[String(d.vocation)] ?? {})
    : Object.entries(tabela.basicMods);

  const filtro = busca.trim().toLowerCase();
  const linhas = mods
    .map(([id, m]) => ({ id: Number(id), ...(m as { text: string; base: number; desc?: string }) }))
    .filter((m) => !filtro || m.text.toLowerCase().includes(filtro) || (m.desc ?? "").toLowerCase().includes(filtro))
    .sort((a, b) => a.id - b.id);

  return (
    <div className="wheel-workshop">
      <div className="wheel-filtros">
        <div className="cyclo-tabs">
          <button type="button" className={!supremo ? "on" : ""} data-testid="wheel-mods-basicos" onClick={() => setSupremo(false)}>Mods basicos</button>
          <button type="button" className={supremo ? "on" : ""} data-testid="wheel-mods-supremos" onClick={() => setSupremo(true)}>Mods supremos</button>
        </div>
        <input className="outfit-filter" placeholder="buscar mod..." value={busca} onChange={(e) => setBusca(e.target.value)} data-testid="wheel-busca-mod" />
        <span className="muted">frag. menor {ouro(fragMenor)} · maior {ouro(fragMaior)}</span>
      </div>
      <ul className="wheel-lista-mods" data-testid="wheel-lista-mods">
        {linhas.map((m) => {
          const grade = (supremo ? d.supremeGrades[m.id] : d.basicGrades[m.id]) ?? 0;
          const custos = supremo ? tabela.costs.enhanceSupreme : tabela.costs.enhanceBasic;
          const custo = custos[grade];
          const noMaximo = !custo;
          const [precoOuro, precoFrag] = custo ?? [0, 0];
          const fragmentos = supremo ? fragMaior : fragMenor;
          const motivo = noMaximo ? "grade maximo"
            : gold < precoOuro ? `precisa de ${ouro(precoOuro)} de ouro`
            : fragmentos < precoFrag ? `precisa de ${precoFrag} fragmentos` : "";
          return (
            <li key={m.id} data-testid={`wheel-mod-${supremo ? "s" : "b"}-${m.id}`}>
              <span className="grade" data-grade={grade}>{"I".repeat(grade + 1)}</span>
              <span className="txt">
                {textoDoMod(m.text, m.base, grade, tabela.costs.gradeScale)}
                {m.desc && !m.text.includes(m.desc) ? <i className="muted"> · {m.desc}</i> : null}
              </span>
              {!noMaximo && <span className="custo muted">{ouro(precoOuro)} + {precoFrag}</span>}
              <button
                type="button" disabled={!!motivo} title={motivo} data-testid={`wheel-enhance-${supremo ? "s" : "b"}-${m.id}`}
                onClick={() => session.wheelGemAction(GemAction.ImproveGrade, supremo ? FragmentType.Greater : FragmentType.Lesser, m.id)}
              >
                {noMaximo ? "no maximo" : "Melhorar"}
              </button>
            </li>
          );
        })}
      </ul>
    </div>
  );
}

// ===================================================================== presets

function AbaPresets({ session, tabela }: { session: GameSession; tabela: WheelTable }) {
  const w = session.wheel;
  const d = w.data!;
  const [lista, setLista] = useState<WheelPreset[]>(() => w.loadPresets());
  const [nome, setNome] = useState("");
  const [codigo, setCodigo] = useState("");
  const [aviso, setAviso] = useState("");

  const guardar = (novo: WheelPreset[]) => { setLista(novo); w.savePresets(novo); };
  const daVocacao = lista.filter((p) => p.vocation === d.vocation);

  const criar = (slots: number[]) => {
    const limpo = nome.trim();
    if (limpo.length < 2) { setAviso("o nome precisa de pelo menos 2 letras"); return; }
    if (lista.some((p) => p.name.toLowerCase() === limpo.toLowerCase())) { setAviso("ja' existe um preset com esse nome"); return; }
    guardar([...lista, { name: limpo, vocation: d.vocation, slots }]);
    setNome(""); setCodigo(""); setAviso("");
  };

  return (
    <div className="wheel-presets">
      <section className="wheel-cartao">
        <h4>Novo preset</h4>
        <input className="outfit-filter" placeholder="nome do preset" value={nome} onChange={(e) => setNome(e.target.value)} data-testid="wheel-preset-nome" />
        <div className="wheel-preset-acoes">
          <button type="button" data-testid="wheel-preset-atual" onClick={() => criar([...w.pontos])}>Guardar a roda atual</button>
          <button type="button" data-testid="wheel-preset-vazio" onClick={() => criar(new Array<number>(WHEEL_SLOTS).fill(0))}>Guardar vazio</button>
        </div>
        <input className="outfit-filter" placeholder="colar codigo de importacao" value={codigo} onChange={(e) => setCodigo(e.target.value)} data-testid="wheel-preset-codigo" />
        <button
          type="button" data-testid="wheel-preset-importar"
          onClick={() => {
            const slots = WheelState.importCode(codigo);
            if (!slots) { setAviso("codigo invalido para esta roda"); return; }
            criar(slots);
          }}
        >
          Importar codigo
        </button>
        {aviso && <p className="wheel-aviso" data-testid="wheel-preset-aviso">{aviso}</p>}
      </section>

      <section className="wheel-cartao">
        <h4>Presets de {VOCATION_NAME[d.vocation]}</h4>
        <ul className="wheel-lista-presets" data-testid="wheel-lista-presets">
          {daVocacao.map((p) => {
            const total = p.slots.reduce((a, b) => a + b, 0);
            const cabe = total <= w.totalPoints;
            return (
              <li key={p.name} data-testid={`wheel-preset-${p.name}`}>
                <span className="nome">{p.name}</span>
                <span className="muted">{total} pts</span>
                <button
                  type="button" disabled={!cabe} title={cabe ? "poe este preset na roda (aplique depois)" : "o preset pede mais pontos do que voce tem"}
                  data-testid={`wheel-preset-usar-${p.name}`}
                  onClick={() => { w.draft = [...p.slots]; w.version++; session.events.emit("changed"); session.wheelTab("wheel"); }}
                >
                  Usar
                </button>
                <button
                  type="button" data-testid={`wheel-preset-copiar-${p.name}`} title="copia o codigo para a area de transferencia"
                  onClick={() => { void navigator.clipboard?.writeText(WheelState.exportCode(p)); setAviso(`codigo de "${p.name}" copiado`); }}
                >
                  Exportar
                </button>
                <button type="button" className="perigo" data-testid={`wheel-preset-apagar-${p.name}`} onClick={() => guardar(lista.filter((x) => x !== p))}>Apagar</button>
              </li>
            );
          })}
          {daVocacao.length === 0 && <li className="vazia muted">nenhum preset guardado para esta vocacao</li>}
        </ul>
        <p className="muted wheel-nota">
          Os presets ficam neste navegador. O codigo exportado tem o prefixo da vocacao, como no client de PC,
          entao da' para levar de um lado para o outro. Sao {tabela.slots.length} fatias por preset.
        </p>
      </section>
    </div>
  );
}

/** exportado so' para o teste da geometria (o mesmo caminho que a roda desenha) */
export { setor as setorDaRoda };

/** slots de um dominio, para o teste (evita reimportar a tabela na sonda) */
export function slotsDoDominio(tabela: WheelTable, dominio: number): WheelSlotDef[] {
  return tabela.slots.filter((s) => s.domain === dominio);
}

/** qualidade legivel (usada pela sonda) */
export const QUALIDADES = GemQuality;
