import { useEffect, useRef, useState } from "react";
import type { PointerEvent as ReactPointerEvent } from "react";
import { Direction, type DirectionValue } from "@/core/game/Position";
import type { GameSession } from "@/core/game/GameSession";

const RADIUS = 54; // metade do aro (108 px)
const DEAD = 14;   // zona morta no centro, em px
const KNOB_MAX = 30; // ate' onde o botao anda

/** angulo (rad, y para baixo) -> 8 direcoes do jogo */
function dirOf(dx: number, dy: number): DirectionValue {
  const a = Math.atan2(dy, dx); // -pi..pi, 0 = leste
  const oct = Math.round(a / (Math.PI / 4)) & 7;
  return [Direction.East, Direction.SouthEast, Direction.South, Direction.SouthWest, Direction.West, Direction.NorthWest, Direction.North, Direction.NorthEast][oct]!;
}

/**
 * Joystick de toque (celular): arrastar dentro do aro escolhe uma das 8 direcoes; segurar anda
 * sem parar no ritmo do servidor (um passo por canWalk, como a tecla segurada). Mesmo testid
 * do antigo d-pad para as sondas.
 */
export function TouchStick({ session }: { session: GameSession }) {
  const held = useRef<DirectionValue | null>(null);
  const [knob, setKnob] = useState<{ x: number; y: number; live: boolean }>({ x: 0, y: 0, live: false });
  useEffect(() => {
    let raf = 0;
    const tick = () => {
      raf = requestAnimationFrame(tick);
      const dir = held.current;
      if (dir === null) return;
      if (session.canWalk()) session.walk(dir, { turnIfBlocked: true });
    };
    raf = requestAnimationFrame(tick);
    const release = () => { held.current = null; setKnob({ x: 0, y: 0, live: false }); };
    window.addEventListener("blur", release);
    return () => { cancelAnimationFrame(raf); window.removeEventListener("blur", release); };
  }, [session]);

  const update = (e: ReactPointerEvent<HTMLDivElement>) => {
    const r = e.currentTarget.getBoundingClientRect();
    const dx = e.clientX - (r.left + r.width / 2);
    const dy = e.clientY - (r.top + r.height / 2);
    const len = Math.hypot(dx, dy);
    if (len < DEAD) { held.current = null; setKnob({ x: 0, y: 0, live: true }); return; }
    const k = Math.min(len, KNOB_MAX) / len;
    setKnob({ x: dx * k, y: dy * k, live: true });
    const dir = dirOf(dx, dy);
    if (held.current !== dir) {
      const first = held.current === null;
      held.current = dir;
      if (first) { session.helper.noteManualAction(); session.walk(dir, { turnIfBlocked: true }); }
    }
  };
  const down = (e: ReactPointerEvent<HTMLDivElement>) => {
    e.preventDefault();
    e.currentTarget.setPointerCapture?.(e.pointerId);
    update(e);
  };
  const up = (e: ReactPointerEvent<HTMLDivElement>) => {
    e.preventDefault();
    held.current = null;
    setKnob({ x: 0, y: 0, live: false });
  };
  return (
    <div className={`m-stick${knob.live ? " live" : ""}`} data-testid="touch-pad" aria-label="andar"
      onPointerDown={down} onPointerMove={(e) => { if (knob.live) update(e); }} onPointerUp={up} onPointerCancel={up}
      onContextMenu={(e) => e.preventDefault()} style={{ width: RADIUS * 2, height: RADIUS * 2 }}>
      <div className="m-stick-knob" style={{ transform: `translate(${knob.x}px, ${knob.y}px)` }} />
    </div>
  );
}
