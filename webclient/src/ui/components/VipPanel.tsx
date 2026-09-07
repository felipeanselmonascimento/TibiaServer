import { useState } from "react";
import type { GameSession } from "@/core/game/GameSession";

/** Lista VIP (0xD2/0xD3): online em verde; adicionar por nome, remover no x. */
export function VipPanel({ session }: { session: GameSession }) {
  const [name, setName] = useState("");
  const entries = [...session.vip.values()].sort((a, b) => (b.status - a.status) || a.name.localeCompare(b.name));
  return (
    <details className="panel-box vip" data-testid="vip">
      <summary>VIP <span className="muted">{entries.filter((e) => e.status > 0).length}/{entries.length}</span></summary>
      <ul className="vip-list">
        {entries.map((e) => (
          <li key={e.id} className={e.status > 0 ? "online" : "offline"} title={e.description}>
            <span>{e.name}</span>
            <button type="button" title="Remover" onClick={() => session.removeVip(e.id)}>×</button>
          </li>
        ))}
      </ul>
      <form className="vip-add" onSubmit={(e) => { e.preventDefault(); session.addVip(name.trim()); setName(""); }}>
        <input value={name} onChange={(e) => setName(e.target.value)} placeholder="nome" />
        <button type="submit">+</button>
      </form>
    </details>
  );
}
