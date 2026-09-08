import { useEffect, useRef, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";

/** 312000 -> "312k", 1.2e6 -> "1.2M" */
export function short(n: number): string {
  if (!Number.isFinite(n)) return "—";
  const a = Math.abs(n);
  if (a >= 1e6) return `${(n / 1e6).toFixed(a >= 1e7 ? 0 : 1)}M`;
  if (a >= 1e3) return `${(n / 1e3).toFixed(a >= 1e5 ? 0 : 1)}k`;
  return String(Math.round(n));
}

/**
 * XP por hora da sessao: media desde que o personagem ficou online (a primeira leitura de
 * experiencia > 0). Nos primeiros 60 s ainda nao ha' numero honesto e sai "—".
 */
export function useXpRate(session: GameSession): number | null {
  const start = useRef<{ exp: bigint; at: number } | null>(null);
  const [rate, setRate] = useState<number | null>(null);
  useEffect(() => {
    const t = setInterval(() => {
      const exp = session.player.stats.experience;
      if (!session.isOnline || exp <= 0n) { start.current = null; setRate(null); return; }
      if (!start.current) { start.current = { exp, at: Date.now() }; setRate(null); return; }
      const ms = Date.now() - start.current.at;
      if (ms < 60_000) { setRate(null); return; }
      setRate(Number(exp - start.current.exp) / (ms / 3_600_000));
    }, 1000);
    return () => clearInterval(t);
  }, [session]);
  return rate;
}

/** os 4 numeros da sessao (desktop, abaixo do mapa): XP/h, ouro da hunt, kills, stamina */
export function StatTiles({ session }: { session: GameSession }) {
  const xp = useXpRate(session);
  const a = session.autopilot;
  const s = session.player.stats;
  const running = session.autopilotRunning;
  const stamina = `${Math.floor(s.stamina / 60)}:${String(s.stamina % 60).padStart(2, "0")}`;
  const staminaLow = s.stamina < 14 * 60;
  return (
    <div className="tiles" data-testid="stat-tiles">
      <div className="tile sh-card"><span className="sh-label">XP por hora</span><b>{xp === null ? "—" : short(xp)}</b><small>{xp === null ? "medindo…" : `level ${s.level} · ${s.levelPercent}%`}</small></div>
      <div className="tile sh-card gold"><span className="sh-label">Ouro da hunt</span><b>{running ? short(a.gold) : "—"}</b><small>{running ? "saqueado nesta hunt" : "nenhuma hunt ativa"}</small></div>
      <div className="tile sh-card"><span className="sh-label">Kills</span><b>{running ? a.kills : "—"}</b><small>{running && a.target ? a.target : running ? "procurando alvo" : "nenhuma hunt ativa"}</small></div>
      <div className="tile sh-card"><span className="sh-label">Stamina</span><b>{stamina}</b><small className={staminaLow ? "warn" : "ok"}>{staminaLow ? "abaixo de 14 h: sem bonus" : "bonus de XP ativo"}</small></div>
    </div>
  );
}
