import type { MouseEvent } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import type { Item } from "@/core/game/Thing";
import { inventorySlotPosition } from "@/core/game/Container";
import { ItemIcon } from "./ItemIcon";
import { acceptItemDrag, readItemDrag } from "../dnd";

const SLOT_NAMES = ["", "Cabeca", "Colar", "Mochila", "Armadura", "Mao direita", "Mao esquerda", "Pernas", "Pes", "Anel", "Municao"];
/** layout classico 3 colunas: [neck, head, back] / [left, body, right] / [ring, legs, ammo] / [feet] */
const LAYOUT = [2, 1, 3, 6, 4, 5, 9, 7, 10, 0, 8, 0];

export function InventoryPanel({ session, scene, onItemMenu, resolveDragged }: {
  session: GameSession;
  scene: MapScene;
  onItemMenu(e: MouseEvent, item: Item): void;
  resolveDragged(e: React.DragEvent): Item | null;
}) {
  const p = session.player;
  return (
    <section className="panel-box inventory" data-testid="inventory">
      <header>Inventario <span className="muted">cap {p.stats.freeCapacity}</span></header>
      <div className="inventory-grid">
        {LAYOUT.map((slot, i) => {
          const item = slot ? p.inventory[slot] : null;
          return (
            <div key={i} className={`slot ${slot ? "" : "slot-empty"}`} title={slot ? SLOT_NAMES[slot] : ""} data-slot={slot || undefined}
              onDoubleClick={() => item && session.use(item)}
              onContextMenu={(e) => { e.preventDefault(); if (item) onItemMenu(e, item); }}
              onDragOver={acceptItemDrag}
              onDrop={(e) => {
                e.preventDefault();
                const dragged = resolveDragged(e);
                if (dragged && slot) session.move(dragged, inventorySlotPosition(slot), readItemDrag(e)?.count ?? 1);
              }}>
              {item && <ItemIcon item={item} sheets={scene.sheets} sheetUrl={scene.sheetUrl} />}
            </div>
          );
        })}
      </div>
      <div className="fight-modes">
        <button type="button" className={p.chaseMode === 1 ? "on" : ""} title="Perseguir alvo" onClick={() => session.setFightModes(p.chaseMode === 1 ? 0 : 1, p.safeFight)}>chase</button>
        <button type="button" className={p.safeFight ? "on" : ""} title="Modo seguro" onClick={() => session.setFightModes(p.chaseMode, !p.safeFight)}>safe</button>
        <button type="button" title="Parar ataque/seguir" onClick={() => session.cancelAttackAndFollow()}>stop</button>
      </div>
    </section>
  );
}
