import { useEffect, useRef } from "react";
import type { GameSession } from "@/core/game/GameSession";
import { positionKey } from "@/core/game/Position";

const SIZE = 160; // px
const RADIUS = 40; // tiles visiveis para cada lado (2 px por tile)

/** Minimapa desenhado das cores de automap que o proprio mapa conhece (GameMap.minimapColors). */
export function MinimapPanel({ session, version }: { session: GameSession; version: number }) {
  const canvas = useRef<HTMLCanvasElement>(null);
  useEffect(() => {
    const c = canvas.current;
    if (!c) return;
    const ctx = c.getContext("2d")!;
    const p = session.player.visualPosition;
    ctx.fillStyle = "#000";
    ctx.fillRect(0, 0, SIZE, SIZE);
    const scale = SIZE / (RADIUS * 2 + 1);
    const img = ctx.createImageData(SIZE, SIZE);
    const d = img.data;
    for (let py = 0; py < SIZE; py++) {
      const ty = p.y - RADIUS + Math.floor(py / scale);
      for (let px = 0; px < SIZE; px++) {
        const tx = p.x - RADIUS + Math.floor(px / scale);
        const color = session.map.minimapColors.get(positionKey({ x: tx, y: ty, z: p.z }));
        if (color === undefined) continue;
        const i = (py * SIZE + px) * 4;
        d[i] = Math.floor(color / 36) % 6 * 51;
        d[i + 1] = Math.floor(color / 6) % 6 * 51;
        d[i + 2] = (color % 6) * 51;
        d[i + 3] = 255;
      }
    }
    ctx.putImageData(img, 0, 0);
    ctx.fillStyle = "#fff";
    const cx = Math.floor(RADIUS * scale);
    ctx.fillRect(cx, cx, Math.ceil(scale), Math.ceil(scale));
  }, [session, version]);
  const p = session.player.visualPosition;
  return (
    <section className="panel-box minimap" data-testid="minimap">
      <canvas ref={canvas} width={SIZE} height={SIZE} title={`${p.x},${p.y},${p.z}`}
        onClick={(e) => {
          const rect = e.currentTarget.getBoundingClientRect();
          const scale = SIZE / (RADIUS * 2 + 1);
          const tx = p.x - RADIUS + Math.floor((e.clientX - rect.left) / scale);
          const ty = p.y - RADIUS + Math.floor((e.clientY - rect.top) / scale);
          session.autoWalkTo({ x: tx, y: ty, z: p.z });
        }} />
    </section>
  );
}
