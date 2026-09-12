import { useEffect, useMemo, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { Item } from "@/core/game/Thing";
import { Direction } from "@/core/game/Position";
import { OutfitPainter } from "@/render/canvas/OutfitPainter";
import { PreviewQueue } from "@/render/canvas/PreviewQueue";
import {
  comma, titleCase, BOUNTY_INFO, DIFFICULTIES, DIFFICULTY_INFO, DIFFICULTY_NAME, MAX_REROLL_TOKENS, TALISMAN_INFO,
  TALISMAN_NAME, TALISMAN_TRACKS, TaskBoardState, WEEKLY_PROGRESS_MAX,
  type BountyOffer, type Difficulty, type PoolCreature, type PrefList, type ShopOffer,
  type TalismanTrack, type TaskBoardSnapshot, type TaskTab, type WeeklyDelivery, type WeeklyKill,
} from "@/core/game/TaskBoard";
import { OutfitPreview } from "./OutfitWindow";
import { ItemIcon } from "./ItemIcon";
import { InkFit } from "./InkFit";
import "./TaskBoardWindow.css";

/**
 * Task Board: Bounty Tasks, Weekly Tasks e Hunting Task Shop — as mesmas tres abas do
 * client de PC (`client/mods/game_taskboard/`), falando o mesmo opcode 115 com o mesmo
 * servidor.
 *
 * Regra que vale para a janela inteira: **nenhum botao mexe no estado local**. Cada
 * acao manda o comando e espera o snapshot novo que o servidor devolve sempre — ate'
 * quando recusa (o motivo chega como mensagem de texto do jogo). Foi assim que o
 * client de PC evitou a UI mentindo sobre saldo.
 */
export function TaskBoardWindow({ session, scene }: { session: GameSession; scene: MapScene }) {
  const tb = session.taskBoard;
  const s = tb.snapshot;
  /** um painter para a janela inteira: cada folha de sprite e' decodificada UMA vez */
  const painter = useMemo(() => new OutfitPainter(scene.things, scene.sheets, scene.sheetUrl, scene.auras), [scene]);
  const fila = useMemo(() => new PreviewQueue(painter), [painter]);
  /** pergunta antes do que gasta (compra do shop e expansao semanal), como o client de PC */
  const [confirmar, setConfirmar] = useState<{ texto: string; ok: () => void } | null>(null);

  const fechar = () => session.closeTaskBoard();

  return (
    <div className="modal-backdrop" data-testid="taskboard-backdrop" onMouseDown={fechar}>
      <section className="panel-box outfit-window task-window" data-testid="taskboard-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span className="cyclo-title">Task Board</span>
          <nav className="cyclo-tabs" data-testid="taskboard-tabs">
            {(["bounty", "weekly", "shop"] as TaskTab[]).map((t) => (
              <button key={t} type="button" className={tb.tab === t ? "on" : ""} data-testid={`taskboard-tab-${t}`} onClick={() => session.taskBoardTab(t)}>
                {t === "bounty" ? "Bounty" : t === "weekly" ? "Semanais" : "Loja"}
                {t === "weekly" && s?.weekly.choicePending && <b className="task-sino" title="escolha de dificuldade pendente">!</b>}
              </button>
            ))}
          </nav>
          <span className="spacer" />
          <button type="button" className="cyclo-x" data-testid="taskboard-close" onClick={fechar}>✕</button>
        </header>

        {!s ? (
          <div className="task-body task-carregando muted" data-testid="taskboard-loading">carregando o quadro de tarefas...</div>
        ) : (
          <div className="task-body" data-testid="taskboard-body">
            {tb.tab === "bounty" && <AbaBounty session={session} scene={scene} s={s} painter={painter} />}
            {tb.tab === "weekly" && <AbaWeekly session={session} scene={scene} s={s} painter={painter} fila={fila} pedir={setConfirmar} />}
            {tb.tab === "shop" && <AbaShop session={session} scene={scene} s={s} painter={painter} fila={fila} pedir={setConfirmar} />}
          </div>
        )}

        <footer className="outfit-footer task-saldos">
          <Saldo rotulo="Bounty Points" valor={s?.bal.bp ?? 0} testid="taskboard-bp" />
          <Saldo rotulo="Hunting Task Points" valor={s?.bal.htp ?? 0} testid="taskboard-htp" />
          <Saldo rotulo="Soulseals" valor={s?.bal.ss ?? 0} testid="taskboard-ss" />
          <span className="spacer" />
          <button type="button" data-testid="taskboard-fechar" onClick={fechar}>Fechar</button>
        </footer>

        {tb.prefOpen && s && <PreferredOverlay session={session} scene={scene} s={s} painter={painter} fila={fila} />}
        {s?.weekly.choicePending && tb.tab === "weekly" && <EscolhaSemanal session={session} s={s} />}
        {confirmar && (
          <div className="task-confirm" data-testid="taskboard-confirm">
            <div className="task-confirm-caixa">
              <p>{confirmar.texto}</p>
              <div className="task-confirm-acoes">
                <button type="button" className="ok" data-testid="taskboard-confirm-ok" onClick={() => { confirmar.ok(); setConfirmar(null); }}>Confirmar</button>
                <button type="button" data-testid="taskboard-confirm-cancel" onClick={() => setConfirmar(null)}>Cancelar</button>
              </div>
            </div>
          </div>
        )}
      </section>
    </div>
  );
}

function Saldo({ rotulo, valor, testid }: { rotulo: string; valor: number; testid: string }) {
  return <i className="task-saldo" title={rotulo} data-testid={testid}><span>{rotulo}</span><b>{comma(valor)}</b></i>;
}

/** miniatura de criatura: um quadro so', pintado pela fila (a lista tem centenas) */
function Criatura({ scene, look, colors, size = 48, painter, fila, animada }: {
  scene: MapScene; look: number; colors?: string | undefined; size?: number;
  painter: OutfitPainter; fila?: PreviewQueue; animada?: boolean;
}) {
  if (!look) return <span className="task-criatura-vazia" aria-hidden="true" />;
  const outfit = TaskBoardState.outfitOf(look, colors);
  return (
    <InkFit className="task-criatura" zoom={size / 32} alvo={size}>
      <OutfitPreview
        scene={scene} outfit={outfit} mounted={false} walking={false} direction={Direction.South}
        scale={1} centered painter={painter} animate={animada ?? false} {...(fila && !animada ? { queue: fila } : {})}
      />
    </InkFit>
  );
}

/** icone de item pelo id do servidor (celula de delivery e cards da loja) */
function ItemArte({ scene, id, size = 32 }: { scene: MapScene; id: number; size?: number }) {
  const tipo = id ? scene.things.get(id, ThingCategory.Item) : undefined;
  if (!tipo) return null;
  return <ItemIcon item={new Item(tipo)} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={size} draggable={false} center />;
}

// ===================================================================== bounty

function AbaBounty({ session, scene, s, painter }: { session: GameSession; scene: MapScene; s: TaskBoardSnapshot; painter: OutfitPainter }) {
  const tb = session.taskBoard;
  const tokens = s.bal.rt;
  const cheio = tokens >= MAX_REROLL_TOKENS;
  const ativa = s.bounty.active;
  /** com uma task ativa o client de PC esconde as outras duas ofertas */
  const ofertas = ativa > 0 ? [{ oferta: s.bounty.offers[ativa - 1], indice: ativa }] : s.bounty.offers.map((oferta, i) => ({ oferta, indice: i + 1 }));

  return (
    <div className="task-bounty">
      <div className="task-setup" data-testid="taskboard-setup">
        <i className="task-ajuda" title={BOUNTY_INFO} data-testid="taskboard-ajuda">?</i>
        <label className="task-dif">
          <span>Dificuldade</span>
          <select
            value={s.bounty.difficulty} data-testid="taskboard-dificuldade"
            onChange={(e) => session.taskBoardDifficulty(e.target.value as Difficulty)}
          >
            {s.diffs.map((d) => (
              <option key={d.id} value={d.id} disabled={!d.ok}>
                {DIFFICULTY_NAME[d.id]}{d.ok ? "" : ` (level ${d.level})`}
              </option>
            ))}
          </select>
        </label>
        {s.bounty.difficulty !== s.bounty.rolledFor && (
          <span className="task-aviso" data-testid="taskboard-aviso-dif">
            as ofertas na mesa sao {DIFFICULTY_NAME[s.bounty.rolledFor]}: a troca vale no proximo sorteio
          </span>
        )}
        <span className="spacer" />
        <button type="button" data-testid="taskboard-preferred" onClick={() => session.taskBoardPreferred(true)}>
          Lista de preferencias
        </button>
        <button
          type="button" data-testid="taskboard-reroll" disabled={tokens <= 0} onClick={() => session.taskBoardReroll()}
          title={tokens > 0 ? "sorteia 3 ofertas novas por 1 token (abandona a task ativa)" : "voce nao tem Reroll Tokens"}
        >
          Sortear de novo
        </button>
        <i className={`task-tokens${cheio ? " cheio" : ""}`} data-testid="taskboard-tokens" title={cheio ? `voce nao pode guardar mais de ${MAX_REROLL_TOKENS} tokens` : "Reroll Tokens"}>
          {tokens}/{MAX_REROLL_TOKENS} tokens
        </i>
        <button
          type="button" data-testid="taskboard-daily" disabled={s.daily || cheio} onClick={() => session.taskBoardDaily()}
          title={s.daily ? "ja' resgatado hoje" : cheio ? "seus tokens estao no maximo" : "pegue o token gratis do dia"}
        >
          Token do dia
        </button>
      </div>

      <div className={`task-ofertas${ativa > 0 ? " uma" : ""}`} data-testid="taskboard-ofertas">
        {ofertas.map(({ oferta, indice }) => oferta && (
          <CardBounty
            key={indice} oferta={oferta} indice={indice} ativa={ativa === indice}
            scene={scene} painter={painter} session={session}
          />
        ))}
        {ofertas.length === 0 && <p className="muted">nenhuma oferta no quadro</p>}
      </div>

      <div className="task-talisman" data-testid="taskboard-talisman">
        <h4>Bounty Talisman <i className="task-ajuda" title={TALISMAN_INFO}>?</i> <span className="muted">vale contra a criatura da sua task ativa</span></h4>
        <div className="task-trilhas">
          {TALISMAN_TRACKS.map((t) => <Trilha key={t} track={t} s={s} session={session} />)}
        </div>
      </div>
    </div>
  );
}

const TIER_NOME = { normal: "", silver: "Silver", gold: "Gold" } as const;

function CardBounty({ oferta, indice, ativa, scene, painter, session }: {
  oferta: BountyOffer; indice: number; ativa: boolean; scene: MapScene; painter: OutfitPainter; session: GameSession;
}) {
  const pronta = oferta.done >= oferta.need;
  const pct = Math.min(100, Math.round((oferta.done / Math.max(1, oferta.need)) * 100));
  return (
    <article className={`task-card tier-${oferta.tier}${ativa ? " ativa" : ""}`} data-testid={`taskboard-oferta-${indice}`}>
      <header title={oferta.tier === "normal" ? undefined : `task ${TIER_NOME[oferta.tier]}: recompensa maior!`}>
        {oferta.tier !== "normal" && <b className="task-tier">{TIER_NOME[oferta.tier]}</b>}
        <span className="task-nome">{titleCase(oferta.name)}</span>
      </header>
      <div className="task-card-arte">
        <Criatura scene={scene} look={oferta.look} colors={oferta.colors} size={64} painter={painter} animada />
      </div>
      <p className="task-kills" data-testid={`taskboard-kills-${indice}`}>{oferta.done} / {oferta.need} mortes</p>
      <div className="task-barra"><i style={{ width: `${pct}%` }} /></div>
      <ul className="task-premios">
        <li>{comma(oferta.xp)} XP</li>
        <li>{comma(oferta.pts)} Bounty Points</li>
        {oferta.tokens > 0 && <li>{oferta.tokens} Reroll Token{oferta.tokens > 1 ? "s" : ""}</li>}
      </ul>
      {ativa ? (
        <button
          type="button" className="ok" data-testid={`taskboard-claim-${indice}`} disabled={!pronta}
          title={pronta ? "receba sua recompensa" : "termine a task primeiro"} onClick={() => session.taskBoardClaim()}
        >
          Receber
        </button>
      ) : (
        <button type="button" data-testid={`taskboard-select-${indice}`} title="comece esta Bounty Task" onClick={() => session.taskBoardSelect(indice)}>
          Escolher
        </button>
      )}
    </article>
  );
}

function Trilha({ track, s, session }: { track: TalismanTrack; s: TaskBoardSnapshot; session: GameSession }) {
  const info = s.talisman[track];
  if (!info) return null;
  const maximo = info.cost <= 0;
  const pode = s.bal.bp >= info.cost;
  return (
    <div className="task-trilha" data-testid={`taskboard-talisman-${track}`}>
      <b>{TALISMAN_NAME[track]}</b>
      <span className="task-pct">{info.pct.toFixed(2)}%</span>
      {maximo ? (
        <button type="button" disabled title="esta trilha esta' no maximo">No maximo</button>
      ) : (
        <button
          type="button" disabled={!pode} data-testid={`taskboard-upgrade-${track}`}
          title={pode ? `custa ${info.cost} Bounty Points` : "Bounty Points insuficientes"}
          onClick={() => session.taskBoardTalisman(track)}
        >
          Subir para {info.nextPct.toFixed(2)}% <i>{info.cost} BP</i>
        </button>
      )}
    </div>
  );
}

// ===================================================================== semanais

function AbaWeekly({ session, scene, s, painter, fila, pedir }: {
  session: GameSession; scene: MapScene; s: TaskBoardSnapshot; painter: OutfitPainter; fila: PreviewQueue;
  pedir: (p: { texto: string; ok: () => void }) => void;
}) {
  const w = s.weekly;
  const feitas = session.taskBoard.weeklyDone;
  const xpKill = w.kills[0]?.xp ?? 0;
  const xpEntrega = w.deliveries[0]?.xp ?? 0;

  return (
    <div className="task-weekly">
      <div className="task-grades">
        <section className="task-grade" data-testid="taskboard-kills">
          <h4>Tarefas de caca <span className="muted">{feitas.kills}/{w.kills.length}</span></h4>
          <div className="task-celulas">
            {w.kills.map((k, i) => <CelulaKill key={i} k={k} scene={scene} painter={painter} fila={fila} />)}
          </div>
          {!w.killsExp && (
            <button
              type="button" className="task-expandir" data-testid="taskboard-expandir-kill"
              title={`libera 3 tarefas de caca por semana, para sempre, por ${comma(w.expCost)} gold do banco`}
              onClick={() => pedir({ texto: `Liberar 3 tarefas semanais de caca para sempre por ${comma(w.expCost)} gold do banco?`, ok: () => session.taskBoardWeeklyUnlock("kill") })}
            >
              + 3 tarefas por {comma(w.expCost)} gold
            </button>
          )}
        </section>

        <section className="task-grade" data-testid="taskboard-deliveries">
          <h4>Tarefas de entrega <span className="muted">{feitas.deliveries}/{w.deliveries.length}</span></h4>
          <div className="task-celulas">
            {w.deliveries.map((d, i) => <CelulaEntrega key={i} d={d} indice={i + 1} scene={scene} session={session} />)}
          </div>
          {!w.deliveryExp && (
            <button
              type="button" className="task-expandir" data-testid="taskboard-expandir-delivery"
              title={`libera 3 tarefas de entrega por semana, para sempre, por ${comma(w.expCost)} gold do banco`}
              onClick={() => pedir({ texto: `Liberar 3 tarefas semanais de entrega para sempre por ${comma(w.expCost)} gold do banco?`, ok: () => session.taskBoardWeeklyUnlock("delivery") })}
            >
              + 3 tarefas por {comma(w.expCost)} gold
            </button>
          )}
        </section>
      </div>

      <p className="task-xp-info" data-testid="taskboard-xp-info">
        {xpKill === xpEntrega
          ? `Cada tarefa paga ${comma(xpKill)} XP na hora.`
          : `Cada caca paga ${comma(xpKill)} XP e cada entrega paga ${comma(xpEntrega)} XP, na hora.`}
      </p>

      <div className="task-rodape-semana">
        <section className="task-progresso" data-testid="taskboard-progresso">
          <h4>Progresso da semana</h4>
          <div className="task-multi">
            {w.factors.map((f, i) => (
              <span key={i} className={w.mult === f ? "on" : ""}>x{f}<i>{i === 0 ? 0 : w.thresholds[i - 1]}</i></span>
            ))}
          </div>
          <div className="task-barra grande">
            <i style={{ width: `${Math.min(100, (w.completed / WEEKLY_PROGRESS_MAX) * 100)}%` }} />
          </div>
          <p className="muted">{w.completed} de {WEEKLY_PROGRESS_MAX} tarefas concluidas — multiplicador atual <b>x{w.mult}</b></p>
        </section>

        <section className="task-premio-semana" data-testid="taskboard-premio-semana">
          <h4>Recompensa da virada</h4>
          <i title={contaHtp(s)}>Hunting Task Points <b>{comma(w.pendingHtp)}</b></i>
          <i title="1 Soulseal por tarefa concluida; use no Soulpit">Soulseals <b>{comma(w.completed)}</b></i>
          <p className={w.days <= 1 ? "urgente" : "muted"} data-testid="taskboard-dias">
            {w.days} dia{w.days > 1 ? "s" : ""} ate' a virada
          </p>
        </section>
      </div>
    </div>
  );
}

/** a mesma conta que o client de PC mostra no tooltip do HTP pendente */
function contaHtp(s: TaskBoardSnapshot): string {
  const w = s.weekly;
  const valorKill = w.kills[0]?.htp ?? 25;
  const valorEntrega = w.deliveries[0]?.htp ?? 75;
  return [
    "Hunting Task Points:",
    `  ${w.killsDone} x ${valorKill} (tarefas de caca)`,
    `+ ${w.delivDone} x ${valorEntrega} (tarefas de entrega)`,
    `x ${w.mult} (por concluir tarefas)`,
    `= ${comma(w.pendingHtp)} Hunting Task Points`,
  ].join("\n");
}

function CelulaKill({ k, scene, painter, fila }: { k: WeeklyKill; scene: MapScene; painter: OutfitPainter; fila: PreviewQueue }) {
  const pronta = k.claimed || k.done >= k.need;
  const qualquer = k.name === "any";
  return (
    <div className={`task-celula${pronta ? " pronta" : ""}`} title={`${qualquer ? "Qualquer criatura" : titleCase(k.name)}: derrote ${k.need}.\nRecompensa: ${comma(k.xp)} XP na hora, ${k.htp} Hunting Task Points na virada.`}>
      <b>{qualquer ? "Qualquer criatura" : titleCase(k.name)}</b>
      <div className="task-celula-arte">
        {qualquer ? <span className="task-any">?</span> : <Criatura scene={scene} look={k.look} colors={k.colors} size={40} painter={painter} fila={fila} />}
      </div>
      <span className="task-conta">{k.done} <i>de</i> {k.need}{pronta && <b className="ok">✓</b>}</span>
    </div>
  );
}

function CelulaEntrega({ d, indice, scene, session }: { d: WeeklyDelivery; indice: number; scene: MapScene; session: GameSession }) {
  const pronta = d.claimed || d.done >= d.need;
  return (
    <div className={`task-celula${pronta ? " pronta" : ""}`} title={`Entregue ${d.need} ${d.itemName}.\nRecompensa: ${comma(d.xp)} XP na hora, ${d.htp} Hunting Task Points na virada.`}>
      <b>{titleCase(d.itemName)}</b>
      <div className="task-celula-arte"><ItemArte scene={scene} id={d.item} size={32} /></div>
      <span className="task-conta">{d.done} <i>de</i> {d.need}{pronta && <b className="ok">✓</b>}</span>
      {!pronta && (
        <button
          type="button" data-testid={`taskboard-deliver-${indice}`} disabled={d.avail <= 0}
          title={d.avail > 0 ? `entregue os ${d.itemName} que voce carrega (${d.avail})` : `voce nao esta' carregando nenhum ${d.itemName}`}
          onClick={() => session.taskBoardDeliver(indice)}
        >
          Entregar{d.avail > 0 ? ` (${d.avail})` : ""}
        </button>
      )}
    </div>
  );
}

/**
 * Escolha da dificuldade da semana. Aparece sozinha quando o servidor manda
 * `choicePending` — na primeira abertura (sem resultados) e na virada da semana
 * (com o resumo da semana que fechou).
 */
function EscolhaSemanal({ session, s }: { session: GameSession; s: TaskBoardSnapshot }) {
  const r = s.weekly.results;
  return (
    <div className="task-overlay" data-testid="taskboard-escolha">
      <div className="task-overlay-caixa">
        <h3>Progresso semanal</h3>
        {r && (
          <div className="task-resultados" data-testid="taskboard-resultados">
            <p>Voce concluiu {r.kills} / {r.kt} tarefas de caca.</p>
            <p>Voce concluiu {r.deliveries} / {r.dt} tarefas de entrega.</p>
            <p className="total">Total recebido: {comma(r.htp)} Hunting Task Points e {comma(r.ss)} Soulseals</p>
          </div>
        )}
        <p className="task-overlay-titulo">Escolha a dificuldade das suas proximas tarefas.</p>
        <div className="task-escolhas">
          {DIFFICULTIES.map((d) => {
            const info = s.diffs.find((x) => x.id === d);
            const ok = info?.ok ?? false;
            return (
              <button
                key={d} type="button" disabled={!ok} data-testid={`taskboard-escolha-${d}`}
                title={`${DIFFICULTY_INFO[d]}${info && info.level > 0 ? ` (requer level ${info.level})` : ""}`}
                onClick={() => session.taskBoardWeeklyChoice(d)}
              >
                {DIFFICULTY_NAME[d]}
                {!ok && info && <i>level {info.level}</i>}
              </button>
            );
          })}
        </div>
      </div>
    </div>
  );
}

// ===================================================================== loja

const CATEGORIA: Record<ShopOffer["cat"], string> = {
  mount: "Montaria", outfit: "Outfit", decoration: "Decoracao", boost: "Bonus",
};

function AbaShop({ session, scene, s, painter, fila, pedir }: {
  session: GameSession; scene: MapScene; s: TaskBoardSnapshot; painter: OutfitPainter; fila: PreviewQueue;
  pedir: (p: { texto: string; ok: () => void }) => void;
}) {
  const [cat, setCat] = useState<ShopOffer["cat"] | "todas">("todas");
  const ofertas = cat === "todas" ? s.shop : s.shop.filter((o) => o.cat === cat);
  return (
    <div className="task-shop">
      <div className="task-shop-filtros">
        {(["todas", "mount", "outfit", "decoration", "boost"] as const).map((c) => (
          <button key={c} type="button" className={cat === c ? "on" : ""} onClick={() => setCat(c)}>
            {c === "todas" ? "Todas" : CATEGORIA[c]}
          </button>
        ))}
      </div>
      <div className="task-shop-grade" data-testid="taskboard-shop">
        {ofertas.map((o) => <CardLoja key={o.id} o={o} s={s} scene={scene} painter={painter} fila={fila} session={session} pedir={pedir} />)}
        {ofertas.length === 0 && <p className="muted">nenhuma oferta nesta categoria</p>}
      </div>
    </div>
  );
}

function CardLoja({ o, s, scene, painter, fila, session, pedir }: {
  o: ShopOffer; s: TaskBoardSnapshot; scene: MapScene; painter: OutfitPainter; fila: PreviewQueue;
  session: GameSession; pedir: (p: { texto: string; ok: () => void }) => void;
}) {
  /** mesma ordem de precedencia do client de PC: trancado, ja' tem, sem saldo */
  const esgotado = o.promo > 0 ? s.promoTotal >= 50 : o.owned && !o.repeatable;
  const semSaldo = s.bal.htp < o.price;
  const motivo = o.locked ? o.locked : esgotado ? "nao disponivel" : semSaldo ? "Hunting Task Points insuficientes" : "";

  return (
    <article className="task-loja-card" data-testid={`taskboard-oferta-loja-${o.id}`}>
      <header>
        <span>{o.name}</span>
        <i className={`task-cat ${o.cat}`}>{CATEGORIA[o.cat]}</i>
      </header>
      <div className="task-loja-corpo">
        <div className="task-loja-arte">
          <PreviaLoja o={o} s={s} scene={scene} painter={painter} fila={fila} />
        </div>
        <p className="task-loja-desc">{o.desc}</p>
      </div>
      <div className="task-loja-pe">
        <i className="task-preco">{comma(o.price)} HTP</i>
        <button
          type="button" className="ok" data-testid={`taskboard-comprar-${o.id}`} disabled={!!motivo} title={motivo}
          onClick={() => pedir({ texto: `Comprar "${o.name}" por ${comma(o.price)} Hunting Task Points?`, ok: () => session.taskBoardBuy(o.id) })}
        >
          Comprar
        </button>
      </div>
    </article>
  );
}

/** a previa segue a MESMA cadeia exclusiva do client de PC: montaria, outfit, promo, item */
function PreviaLoja({ o, s, scene, painter, fila }: { o: ShopOffer; s: TaskBoardSnapshot; scene: MapScene; painter: OutfitPainter; fila: PreviewQueue }) {
  if (o.cat === "mount" && o.clientId > 0) return <Criatura scene={scene} look={o.clientId} size={56} painter={painter} fila={fila} />;
  if (o.look > 0) {
    const outfit = { ...TaskBoardState.outfitOf(o.look), addons: o.addon };
    return (
      <InkFit className="task-criatura" zoom={1.7} alvo={56}>
        <OutfitPreview scene={scene} outfit={outfit} mounted={false} walking={false} direction={Direction.South} scale={1} centered painter={painter} animate={false} queue={fila} />
      </InkFit>
    );
  }
  if (o.promo > 0) return <span className="task-promo" data-testid="taskboard-promo">{s.promoTotal} / 50</span>;
  if (o.itemId2 > 0) return <span className="task-duplo"><ItemArte scene={scene} id={o.itemId} /><ItemArte scene={scene} id={o.itemId2} /></span>;
  if (o.itemId > 0) return <ItemArte scene={scene} id={o.itemId} size={40} />;
  return null;
}

// ===================================================================== preferred list

/** quantas linhas da lista de criaturas sao desenhadas de uma vez (o pool tem centenas) */
const LINHAS_POR_PAGINA = 60;

/**
 * Lista de preferencias: `preferred` e' rolada 5x mais, `unwanted` nunca. Sao 5 linhas,
 * cada uma com os DOIS slots, e destravar uma linha custa Bounty Points.
 *
 * A lista de criaturas vem da mensagem `pool|` (o bestiario inteiro, fora do snapshot),
 * entao ela pode ter centenas de nomes: a busca filtra e so' um pedaco e' desenhado,
 * com as miniaturas indo pela fila compartilhada.
 */
function PreferredOverlay({ session, scene, s, painter, fila }: {
  session: GameSession; scene: MapScene; s: TaskBoardSnapshot; painter: OutfitPainter; fila: PreviewQueue;
}) {
  const tb = session.taskBoard;
  const [busca, setBusca] = useState("");
  const [pagina, setPagina] = useState(LINHAS_POR_PAGINA);
  useEffect(() => setPagina(LINHAS_POR_PAGINA), [busca]);

  const filtro = busca.trim().toLowerCase();
  const achadas = useMemo(
    () => (filtro ? tb.pool.filter((c) => c.name.toLowerCase().includes(filtro)) : tb.pool),
    [tb.pool, filtro],
  );
  const mostradas = achadas.slice(0, pagina);

  const escolher = (nome: string) => session.taskBoardPick(nome);
  const fechar = () => session.taskBoardPreferred(false);

  return (
    <div className="task-overlay" data-testid="taskboard-preferred-overlay">
      <div className="task-overlay-caixa larga">
        <h3>Lista de preferencias</h3>
        <div className="task-pref-corpo">
          <div className="task-pref-lista">
            <input
              className="outfit-filter" placeholder="buscar criatura..." value={busca} data-testid="taskboard-pref-busca"
              onChange={(e) => setBusca(e.target.value)}
            />
            <ul data-testid="taskboard-pref-criaturas">
              {mostradas.map((c) => (
                <li key={c.name} className={tb.prefSelected === c.name ? "selected" : ""} onClick={() => escolher(c.name)}>
                  <Criatura scene={scene} look={c.look} colors={c.colors} size={28} painter={painter} fila={fila} />
                  <span>{c.name}</span>
                </li>
              ))}
              {mostradas.length === 0 && <li className="vazia muted">{tb.pool.length === 0 ? "a lista ainda nao chegou do servidor" : "nenhuma criatura com esse nome"}</li>}
            </ul>
            {achadas.length > mostradas.length && (
              <button type="button" className="task-mais" onClick={() => setPagina((p) => p + LINHAS_POR_PAGINA)}>
                mostrar mais ({achadas.length - mostradas.length})
              </button>
            )}
          </div>

          <div className="task-pref-slots">
            <div className="task-pref-cabeca">
              <b title="sao roladas 5x mais">Preferidas</b>
              <b title="nunca sao roladas">Indesejadas</b>
            </div>
            {[1, 2, 3, 4, 5].map((slot) => (
              <LinhaPref
                key={slot} slot={slot} s={s} tb={tb} scene={scene} painter={painter} fila={fila} session={session}
              />
            ))}
          </div>
        </div>
        <div className="task-overlay-pe">
          <span className="muted">selecionada: <b>{tb.prefSelected || "nenhuma"}</b></span>
          <span className="spacer" />
          <button type="button" data-testid="taskboard-pref-fechar" onClick={fechar}>Fechar</button>
        </div>
      </div>
    </div>
  );
}

function LinhaPref({ slot, s, tb, scene, painter, fila, session }: {
  slot: number; s: TaskBoardSnapshot; tb: GameSession["taskBoard"]; scene: MapScene;
  painter: OutfitPainter; fila: PreviewQueue; session: GameSession;
}) {
  const destravada = slot <= s.prefs.unlocked;
  if (!destravada) {
    const custo = s.prefs.costs[slot - 1] ?? 0;
    const proxima = slot === s.prefs.unlocked + 1;
    const pode = proxima && s.bal.bp >= custo;
    return (
      <div className="task-pref-linha travada" data-testid={`taskboard-pref-linha-${slot}`}>
        <span className="muted">Linha extra</span>
        <button
          type="button" disabled={!pode} data-testid={`taskboard-pref-unlock-${slot}`}
          title={!proxima ? "destrave as linhas anteriores primeiro" : pode ? `destrave esta linha por ${custo} Bounty Points` : "Bounty Points insuficientes"}
          onClick={() => session.taskBoardPrefUnlock()}
        >
          Destravar <i>{comma(custo)} BP</i>
        </button>
      </div>
    );
  }
  return (
    <div className="task-pref-linha" data-testid={`taskboard-pref-linha-${slot}`}>
      <LadoPref lista="preferred" slot={slot} s={s} tb={tb} scene={scene} painter={painter} fila={fila} session={session} />
      <LadoPref lista="unwanted" slot={slot} s={s} tb={tb} scene={scene} painter={painter} fila={fila} session={session} />
    </div>
  );
}

function LadoPref({ lista, slot, s, tb, scene, painter, fila, session }: {
  lista: PrefList; slot: number; s: TaskBoardSnapshot; tb: GameSession["taskBoard"]; scene: MapScene;
  painter: OutfitPainter; fila: PreviewQueue; session: GameSession;
}) {
  const nome = (lista === "preferred" ? s.prefs.preferred : s.prefs.unwanted)[slot - 1] ?? "";
  const criatura: PoolCreature | undefined = nome ? tb.poolCreature(nome) : undefined;
  const podeLimpar = s.bal.bp >= s.prefs.clearCost;
  return (
    <div className={`task-pref-slot${nome ? " cheio" : ""}`} data-testid={`taskboard-pref-${lista}-${slot}`}>
      <div className="task-pref-arte" title={nome || "slot vazio"}>
        {criatura ? <Criatura scene={scene} look={criatura.look} colors={criatura.colors} size={36} painter={painter} fila={fila} /> : <span className="task-criatura-vazia" />}
      </div>
      <span className="task-pref-nome">{nome || "vazio"}</span>
      {nome ? (
        <button
          type="button" disabled={!podeLimpar} data-testid={`taskboard-pref-clear-${lista}-${slot}`}
          title={podeLimpar ? `limpar ${nome} por ${s.prefs.clearCost} Bounty Points` : "Bounty Points insuficientes"}
          onClick={() => session.taskBoardPrefClear(lista, slot)}
        >
          Limpar
        </button>
      ) : (
        <button
          type="button" data-testid={`taskboard-pref-assign-${lista}-${slot}`} disabled={!tb.prefSelected}
          title={tb.prefSelected ? `colocar ${tb.prefSelected} neste slot` : "escolha uma criatura na lista primeiro"}
          onClick={() => session.taskBoardPrefAssign(lista, slot, tb.prefSelected)}
        >
          Colocar
        </button>
      )}
    </div>
  );
}
