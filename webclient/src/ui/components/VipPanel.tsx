import { useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import { Icon } from "../shell/icons";
import "./MorePanels.css";

/** Lista VIP (0xD2/0xD3): online em verde; adicionar por nome, remover no x. */
export function VipPanel({ session }: { session: GameSession }) {
  const [name, setName] = useState("");
  const entries = [...session.vip.values()].sort((a, b) => (b.status - a.status) || a.name.localeCompare(b.name));
  const online = entries.filter((e) => e.status > 0).length;
  return (
    <details className="panel-box vip fold" data-testid="vip">
      <summary>
        <Icon name="user" size={13} />VIP
        <span className={`fold-chip ${online > 0 ? "on" : ""}`}>{entries.length === 0 ? "vazia" : `${online} de ${entries.length} online`}</span>
        <Icon name="chev" size={14} className="fold-chev" />
      </summary>
      <div className="fold-body">
        {entries.length === 0
          ? <p className="mp-vazio">Ninguém na lista ainda. Adicione pelo nome do personagem.</p>
          : (
            <ul className="vip-list">
              {entries.map((e) => (
                <li key={e.id} className={e.status > 0 ? "online" : "offline"} title={e.description}>
                  <i className="vip-dot" aria-hidden="true" />
                  <span>{e.name}</span>
                  <button type="button" className="vip-x" title={`Remover ${e.name}`} aria-label={`Remover ${e.name}`} onClick={() => session.removeVip(e.id)}>×</button>
                </li>
              ))}
            </ul>
          )}
        <form className="mp-add" onSubmit={(e) => { e.preventDefault(); session.addVip(name.trim()); setName(""); }}>
          <input value={name} onChange={(e) => setName(e.target.value)} placeholder="adicionar pelo nome" aria-label="nome do personagem" />
          <button type="submit" title="Adicionar a lista VIP" aria-label="Adicionar">+</button>
        </form>
      </div>
    </details>
  );
}
