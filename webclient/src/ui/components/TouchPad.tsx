import { useEffect, useRef } from "react";
import type { PointerEvent as ReactPointerEvent } from "react";
import { Direction, type DirectionValue } from "@/core/game/Position";
import type { GameSession } from "@/core/game/GameSession";
import "./TouchPad.css";

/**
 * Controle de andar por toque (celular): 8 setas em cruz no canto do mapa. Segurar a seta
 * anda sem parar no ritmo do servidor (mesmo ticker da tecla segurada: um passo por
 * canWalk). So' aparece em tela pequena / ponteiro grosso (CSS).
 */
const PAD: Array<{ dir: DirectionValue; label: string; cls: string }> = [
  { dir: Direction.NorthWest, label: "↖", cls: "nw" }, { dir: Direction.North, label: "↑", cls: "n" }, { dir: Direction.NorthEast, label: "↗", cls: "ne" },
  { dir: Direction.West, label: "←", cls: "w" }, { dir: Direction.East, label: "→", cls: "e" },
  { dir: Direction.SouthWest, label: "↙", cls: "sw" }, { dir: Direction.South, label: "↓", cls: "s" }, { dir: Direction.SouthEast, label: "↘", cls: "se" },
];

export function TouchPad({ session }: { session: GameSession }) {
  const held = useRef<DirectionValue | null>(null);
  useEffect(() => {
    let raf = 0;
    const tick = () => {
      raf = requestAnimationFrame(tick);
      const dir = held.current;
      if (dir === null) return;
      if (session.canWalk()) session.walk(dir);
    };
    raf = requestAnimationFrame(tick);
    const release = () => { held.current = null; };
    window.addEventListener("pointerup", release);
    window.addEventListener("pointercancel", release);
    window.addEventListener("blur", release);
    return () => { cancelAnimationFrame(raf); window.removeEventListener("pointerup", release); window.removeEventListener("pointercancel", release); window.removeEventListener("blur", release); };
  }, [session]);
  const press = (dir: DirectionValue) => (e: ReactPointerEvent) => {
    e.preventDefault();
    (e.currentTarget as HTMLElement).setPointerCapture?.(e.pointerId);
    held.current = dir;
    session.helper.noteManualAction();
    session.walk(dir);
  };
  return (
    <div className="touch-pad mobile-only" data-testid="touch-pad">
      {PAD.map((b) => (
        <button key={b.cls} type="button" className={`tp ${b.cls}`} aria-label={`andar ${b.cls}`} onPointerDown={press(b.dir)} onContextMenu={(e) => e.preventDefault()}>{b.label}</button>
      ))}
    </div>
  );
}
