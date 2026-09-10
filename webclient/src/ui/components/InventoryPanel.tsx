import type { MouseEvent } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import type { Item } from "@/core/game/Thing";
import { inventorySlotPosition } from "@/core/game/Container";
import { INVENTORY_SLOT_PURSE } from "@/core/game/LocalPlayer";
import { ItemIcon } from "./ItemIcon";
import { acceptItemDrag, readItemDrag } from "../dnd";
import "./InventoryPanel.css";

const SLOT_NAMES = ["", "Cabeca", "Colar", "Mochila", "Armadura", "Mao direita", "Mao esquerda", "Pernas", "Pes", "Anel", "Municao"];
/** arte oficial (Tibia 15) do slot vazio, em public/ui/inventory/ */
const SLOT_ART = ["", "head", "neck", "back", "torso", "right-hand", "left-hand", "legs", "feet", "finger", "hip"];
/** layout classico 3 colunas: [neck, head, back] / [left, body, right] / [ring, legs, ammo] / [-, feet, purse] */
const LAYOUT = [2, 1, 3, 6, 4, 5, 9, 7, 10, 0, 8, -1];

const ART = `${import.meta.env.BASE_URL}ui/inventory/`;
if (typeof Image !== "undefined") for (const n of ["button-store-inbox-up", "button-store-inbox-down", ...SLOT_ART.filter(Boolean).map((a) => `inventory-${a}`)]) new Image().src = `${ART}${n}.png`;

/**
 * Inventario com a arte oficial: cada slot vazio mostra o icone da peca; embaixo dos
 * pes fica a PURSE (Store Inbox, slot 11) — o botao oficial de 34x12 — que abre a
 * caixa onde chegam as compras da loja e onde a Loot Pouch mora.
 */
export function InventoryPanel({ session, scene, onItemMenu, onUse, onTap, resolveDragged }: {
  session: GameSession;
  scene: MapScene;
  onItemMenu(e: MouseEvent, item: Item): void;
  /** mesma regra do client: container abre, multiuso pede alvo, o resto usa */
  onUse(item: Item): void;
  /** um toque: so' age se houver View/Use armado (celular) ou "usar com" pendente */
  onTap(item: Item): boolean;
  resolveDragged(e: React.DragEvent): Item | null;
}) {
  const p = session.player;
  const purse = p.inventory[INVENTORY_SLOT_PURSE];
  const purseOpen = [...session.containers.values()].some((c) => /store inbox/i.test(c.name));
  const purseFlash = session.gifts.purseFlashUntil > Date.now();
  return (
    <section className="panel-box inventory" data-testid="inventory">
      <header>Inventario <span className="muted">cap {p.stats.freeCapacity}</span></header>
      <div className="inventory-grid">
        {LAYOUT.map((slot, i) => {
          if (slot === -1) {
            return (
              <div key={i} className="slot slot-purse-cell">
                <button
                  type="button"
                  className={`purse-btn ${purseOpen ? "on" : ""} ${purseFlash ? "flash" : ""}`}
                  title={purse ? "Purse (Store Inbox): compras da loja e a Loot Pouch" : "Purse"}
                  aria-label="Abrir purse"
                  data-testid="inventory-purse"
                  disabled={!purse}
                  onClick={() => { if (!purse) return; if (!onTap(purse)) onUse(purse); }}
                />
              </div>
            );
          }
          const item = slot ? p.inventory[slot] : null;
          return (
            <div key={i} className={`slot ${slot ? "" : "slot-empty"} ${item ? "filled" : ""}`} title={slot ? SLOT_NAMES[slot] : ""} data-slot={slot || undefined}
              style={slot && !item ? { backgroundImage: `url(${ART}inventory-${SLOT_ART[slot]}.png)` } : undefined}
              onClick={(e) => { if (item && onTap(item)) e.preventDefault(); }}
              onDoubleClick={() => item && onUse(item)}
              onContextMenu={(e) => { e.preventDefault(); if (item) onItemMenu(e, item); }}
              onDragOver={acceptItemDrag}
              onDrop={(e) => {
                e.preventDefault();
                const dragged = resolveDragged(e);
                if (dragged && slot) session.move(dragged, inventorySlotPosition(slot), readItemDrag(e)?.count ?? 1);
              }}>
              {item && <ItemIcon item={item} sheets={scene.sheets} sheetUrl={scene.sheetUrl} onTap={() => onTap(item)} />}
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
