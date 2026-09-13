import { useEffect, useMemo, useState } from "react";
import type { GameSession, AutopilotHunt } from "@/core/game/GameSession";
import { useIsMobile } from "../shell/useMediaQuery";
import "./controls.css";
import "./HuntsWindow.css";

export const PHASE_LABEL: Record<string, string> = {
  stopped: "Parado", loading: "Preparando a hunt", start: "Ligando", shop: "Na loja", travel: "Indo ao spawn", hunt: "Cacando", loot: "Saqueando", flee: "Fugindo",
};
/** rotulo curto (pill do painel esquerdo, trilho de fases) */
export const PHASE_SHORT: Record<string, string> = { stopped: "Parado", loading: "Preparando", start: "Ligando", shop: "Loja", travel: "Caminho", hunt: "Caca", loot: "Loot", flee: "Fugindo" };

const FALLBACK: AutopilotHunt = { key: "newhaven", name: "Newhaven", minLevel: 1, maxLevel: 30, town: "NEWHAVEN", description: "", monsters: [] };
const titleCase = (s: string) => s.toLowerCase().replace(/(^|\s)\S/g, (m) => m.toUpperCase());
const fold = (s: string) => s.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "");

/** busca livre por nome, cidade ou monstro (sem acento e sem caixa) */
export function matchHunt(h: AutopilotHunt, query: string): boolean {
  const q = fold(query.trim());
  if (!q) return true;
  return fold(h.name).includes(q) || fold(h.town).includes(q) || h.monsters.some((m) => fold(m).includes(q));
}

/** situacao da hunt para este personagem: no level sugerido, abaixo ou acima (so' informa; o servidor nao barra) */
function fit(h: AutopilotHunt, level: number): "ok" | "low" | "high" {
  if (h.maxLevel > 0 && level > h.maxLevel) return "high";
  if (h.minLevel > 0 && level < h.minLevel) return "low";
  return "ok";
}

/**
 * Janela Hunts: a lista de hunts que o autopilot sabe fazer (o SERVIDOR caca com o
 * personagem — scripts/systems/autopilot.lua). O jogador escolhe uma, ve' o que ela e'
 * (level, cidade, monstros) e liga; com a hunt rodando, o lado direito vira o painel vivo
 * (fase, alvo, kills, ouro). Quem cura e' o Helper, com o preset dele.
 */
export function HuntsWindow({ session, onClose }: { session: GameSession; onClose(): void }) {
  const a = session.autopilot;
  const running = session.autopilotRunning;
  const level = session.player.stats.level;
  const hunts = a.hunts.length ? a.hunts : [FALLBACK];
  const [picked, setPicked] = useState<string>(a.hunt || "");
  // CELULAR: lista e detalhe nao cabem lado a lado e o detalhe (com o botao "Ligar hunt") ficava
  // escondido embaixo da lista rolavel — o Felipe nao achava onde clicar para cacar. No celular
  // e' uma tela por vez: tocar no card abre o detalhe, "Voltar" traz a lista; com hunt ativa
  // abre direto no painel vivo.
  const mobile = useIsMobile();
  const [showDetail, setShowDetail] = useState(false);
  const pick = (key: string) => { setPicked(key); if (mobile) setShowDetail(true); };
  // 300+ hunts (TibiaWiki, level 15 a 300): a lista abre so' com as do level do personagem e
  // tem busca por nome/cidade/monstro; "Todas" mostra o catalogo inteiro, em ordem de level
  const [query, setQuery] = useState("");
  const [onlyFit, setOnlyFit] = useState(true);
  const shown = useMemo(() => {
    const fits = hunts.filter((h) => fit(h, level) === "ok");
    const base = onlyFit && fits.length > 0 ? fits : hunts;
    return base.filter((h) => matchHunt(h, query));
  }, [hunts, level, onlyFit, query]);
  const [, setTick] = useState(0);
  useEffect(() => { session.autopilotRequestHunts(); }, [session]);
  useEffect(() => { const t = setInterval(() => setTick((n) => n + 1), 500); return () => clearInterval(t); }, []);
  // com a hunt rodando, o detalhe segue a que esta' em andamento; parado, a primeira que serve para o level
  useEffect(() => {
    if (running && a.hunt) { setPicked(a.hunt); return; }
    if (!hunts.some((h) => h.key === picked)) setPicked((hunts.find((h) => fit(h, level) === "ok") ?? hunts[0]!).key);
  }, [running, a.hunt, hunts, picked, level]);
  // filtro/busca mudou e a escolhida sumiu da lista: o detalhe segue a primeira que aparece
  useEffect(() => {
    if (running || shown.length === 0 || shown.some((h) => h.key === picked)) return;
    setPicked(shown[0]!.key);
  }, [running, shown, picked]);
  const current = hunts.find((h) => h.key === picked) ?? hunts[0]!;
  const currentFit = fit(current, level);
  const isActive = running && a.hunt === current.key;
  const listVisible = !mobile || (!showDetail && !running);
  const detailVisible = !mobile || showDetail || running;

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) onClose(); }}>
      <section className={`hu ${running ? "on" : "off"}`} data-testid="hunts-window" onMouseDown={(e) => e.stopPropagation()}>
        <header className="hu-head">
          <div className="hu-brand"><span className="hu-title">Hunts</span><span className="hu-sub">{session.player.name} · level {level}</span></div>
          <span className={`hu-state ${running ? "on" : ""}`}><span className="hu-state-dot" />{running ? `${PHASE_LABEL[a.phase] ?? a.phase}` : "nenhuma hunt ativa"}</span>
          <span className="spacer" />
          <button type="button" className="ghost close" title="Fechar" onClick={onClose}>×</button>
        </header>

        <div className={`hu-body ${mobile ? "mobile" : ""}`}>
          {listVisible && <div className="hu-list" data-testid="hunts-list">
            <div className="hu-list-h"><span>Escolha a hunt</span><span className="hint">{shown.length} de {hunts.length}</span></div>
            <div className="hu-filters">
              <input className="hu-search" data-testid="hunts-search" placeholder="Buscar hunt, cidade ou monstro" value={query} onChange={(e) => setQuery(e.target.value)} />
              <div className="hu-seg" role="group">
                <button type="button" className={onlyFit ? "on" : ""} data-testid="hunts-only-fit" onClick={() => setOnlyFit(true)}>Meu level</button>
                <button type="button" className={onlyFit ? "" : "on"} data-testid="hunts-all" onClick={() => setOnlyFit(false)}>Todas</button>
              </div>
            </div>
            <div className="hu-scroll" data-testid="hunts-scroll">
            {shown.length === 0 && <div className="hu-note" data-testid="hunts-empty">Nenhuma hunt com esse filtro.</div>}
            {shown.map((h) => {
              const f = fit(h, level);
              const active = running && a.hunt === h.key;
              return (
                <button
                  type="button"
                  key={h.key}
                  className={`hu-card ${picked === h.key ? "picked" : ""} ${active ? "active" : ""} fit-${f}`}
                  data-testid={`hunt-card-${h.key}`}
                  onClick={() => pick(h.key)}
                >
                  <span className="hu-card-top">
                    <span className="hu-card-name">{h.name}</span>
                    {active && <span className="hu-card-live"><span className="hu-state-dot" />ativa</span>}
                  </span>
                  <span className="hu-card-meta">
                    <span className={`hu-lv ${f}`}>lv {h.minLevel}{h.maxLevel > 0 ? `-${h.maxLevel}` : "+"}</span>
                    {h.town && <span className="hu-town">{titleCase(h.town)}</span>}
                  </span>
                </button>
              );
            })}
            </div>
          </div>}

          {detailVisible && <div className={`hu-detail ${isActive ? "live" : ""}`} data-testid="hunt-detail">
            <div className="hu-detail-top">
              {mobile && !running && <button type="button" className="ghost hu-back" data-testid="hunts-back" onClick={() => setShowDetail(false)}>‹ Voltar à lista</button>}
              <div className="hu-kicker">{isActive ? "O servidor esta' cacando com voce" : "Hunt"}</div>
              <div className="hu-name">{current.name}</div>
            </div>
            {/* no celular as tags vao DEPOIS do botao (CSS order): "Ligar hunt" aparece sem rolar */}
            <div className="hu-tags">
                <span className={`hu-lv big ${currentFit}`}>level sugerido {current.minLevel}{current.maxLevel > 0 ? ` a ${current.maxLevel}` : "+"}</span>
                {current.town && titleCase(current.town) !== current.name && <span className="hu-tag">{titleCase(current.town)}</span>}
                {current.monsters.map((m) => <span key={m} className="hu-tag">{m}</span>)}
            </div>

            {isActive ? (
              <div className="hu-live">
                <div className="hu-now"><span className="hu-state-dot" /><span>{a.text || PHASE_LABEL[a.phase] || a.phase}</span></div>
                <div className="hu-stats">
                  <div className="hu-stat"><span className="k">Alvo</span><b>{a.target || "—"}</b></div>
                  <div className="hu-stat"><span className="k">Kills</span><b>{a.kills}</b></div>
                  <div className="hu-stat gold"><span className="k">Ouro lootado</span><b>{a.gold.toLocaleString("pt-BR")} gp</b></div>
                </div>
                <button type="button" className="hu-stop" data-testid="autopilot-stop" onClick={() => session.autopilotStop()}>Parar hunt</button>
              </div>
            ) : (
              <div className="hu-actions">
                {running && <div className="hu-note warn">Outra hunt esta' em andamento. Pare a atual para trocar.</div>}
                <button type="button" className="hu-go" data-testid="autopilot-start" disabled={running} onClick={() => session.autopilotStart(current.key)}>Ligar hunt</button>
                {/* a unica coisa que o jogador PRECISA saber antes de ligar: a area e' so' dele */}
                <div className="hu-note solo" data-testid="hunt-solo-note">Hunt instanciada: a área é uma cópia sua, só você caça lá. Para caçar em party, vá andando até o local.</div>
              </div>
            )}
          </div>}
        </div>
      </section>
    </div>
  );
}
