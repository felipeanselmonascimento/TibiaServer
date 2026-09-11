import { useCallback, useEffect, useRef, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Direction } from "@/core/game/Position";
import { OutfitPreview } from "./OutfitWindow";
import { InkFit } from "./InkFit";
import { useServices } from "../ServicesContext";
import "./BestiaryTrackerPanel.css";

const SETTING = "tracker.pos";
/** margem para o cartao nunca sumir todo fora da tela */
const MARGEM = 24;

function carregaPos(raw: string | null): { x: number; y: number } | null {
  if (!raw) return null;
  try {
    const p = JSON.parse(raw) as { x: number; y: number };
    return typeof p?.x === "number" && typeof p?.y === "number" ? p : null;
  } catch { return null; }
}

/**
 * Bestiary tracker (0xB9) FLUTUANDO sobre o mapa: uma janelinha com o bicho, o
 * quanto falta para o proximo marco e a barra de progresso. O jogador arrasta ela
 * para onde quiser (mouse ou dedo) e a posicao fica salva no browser dele.
 *
 * Some sozinha quando nao ha' criatura marcada — quem marca e' a caixa "Mostrar no
 * tracker" da janela do bestiario, que e' o que o servidor responde no 0xB9.
 */
export function BestiaryTrackerPanel({ session, scene }: { session: GameSession; scene: MapScene }) {
  const { settings } = useServices();
  const list = session.bestiary.tracker;
  const card = useRef<HTMLDivElement>(null);
  const [pos, setPos] = useState<{ x: number; y: number } | null>(() => carregaPos(settings.get(SETTING)));
  const [aberto, setAberto] = useState(true);
  const arrasto = useRef<{ dx: number; dy: number } | null>(null);

  /** mantem o cartao dentro da area de jogo (tela girou, janela mudou de tamanho) */
  const encaixa = useCallback((p: { x: number; y: number }) => {
    const el = card.current;
    const pai = el?.offsetParent as HTMLElement | null;
    if (!el || !pai) return p;
    return {
      x: Math.max(0, Math.min(p.x, pai.clientWidth - Math.min(el.offsetWidth, pai.clientWidth) )),
      y: Math.max(0, Math.min(p.y, pai.clientHeight - MARGEM)),
    };
  }, []);

  useEffect(() => {
    const onResize = () => setPos((p) => (p ? encaixa(p) : p));
    window.addEventListener("resize", onResize);
    return () => window.removeEventListener("resize", onResize);
  }, [encaixa]);

  const onPointerDown = (e: React.PointerEvent) => {
    const el = card.current;
    const pai = el?.offsetParent as HTMLElement | null;
    if (!el || !pai) return;
    const caixa = el.getBoundingClientRect();
    const base = pai.getBoundingClientRect();
    arrasto.current = { dx: e.clientX - caixa.x, dy: e.clientY - caixa.y };
    (e.target as HTMLElement).setPointerCapture(e.pointerId);
    e.preventDefault();
    const mover = (ev: PointerEvent) => {
      const d = arrasto.current;
      if (!d) return;
      setPos(encaixa({ x: ev.clientX - base.x - d.dx, y: ev.clientY - base.y - d.dy }));
    };
    const soltar = () => {
      arrasto.current = null;
      window.removeEventListener("pointermove", mover);
      window.removeEventListener("pointerup", soltar);
      setPos((p) => { if (p) settings.set(SETTING, JSON.stringify(p)); return p; });
    };
    window.addEventListener("pointermove", mover);
    window.addEventListener("pointerup", soltar);
  };

  if (list.length === 0) return null;
  // sem posicao salva: canto superior esquerdo da area de jogo, abaixo do chip
  const estilo = pos ? { left: pos.x, top: pos.y } : { left: 8, bottom: 120 };
  return (
    <div className={`tracker-float${aberto ? "" : " fechado"}`} ref={card} style={estilo} data-testid="bestiary-tracker">
      <header onPointerDown={onPointerDown}>
        <span className="tracker-grip" aria-hidden="true">⠿</span>
        <b>Bestiário</b>
        <span className="muted">{list.length}</span>
        <button type="button" className="tracker-toggle" title={aberto ? "Encolher" : "Abrir"}
          onPointerDown={(e) => e.stopPropagation()} onClick={() => setAberto((v) => !v)}>{aberto ? "–" : "+"}</button>
      </header>
      {aberto && (
        <ul>
          {list.map((t) => {
            const race = scene.races.get(t.raceId);
            const next = t.stages.find((s) => s > t.kills) ?? t.stages[2] ?? 0;
            const pct = t.completed ? 100 : Math.min(100, next > 0 ? (t.kills / next) * 100 : 0);
            return (
              <li key={t.raceId}>
                <InkFit className="tracker-art" key={t.raceId}>
                  {race && <OutfitPreview scene={scene} outfit={race.outfit} mounted={false} walking={false} direction={Direction.South} scale={1} animate={false} />}
                </InkFit>
                <div className="tracker-info">
                  <b>{scene.races.nameOf(t.raceId)}</b>
                  <div className="tracker-bar"><i style={{ width: `${pct}%` }} /></div>
                </div>
                <span className="tracker-kills">{t.completed ? "✓" : `${t.kills}/${next}`}</span>
              </li>
            );
          })}
        </ul>
      )}
    </div>
  );
}
