import type { MouseEvent } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import type { Item } from "@/core/game/Thing";
import { inventorySlotPosition } from "@/core/game/Container";
import { INVENTORY_SLOT_PURSE } from "@/core/game/LocalPlayer";
import { ItemIcon } from "./ItemIcon";
import { Icon } from "../shell/icons";
import { acceptItemDrag, readItemDrag } from "../dnd";
import "./InventoryPanel.css";

const SLOT_NAMES = ["", "Cabeca", "Colar", "Mochila", "Armadura", "Mao direita", "Mao esquerda", "Pernas", "Pes", "Anel", "Municao"];
/** arte oficial (Tibia 15) do slot vazio, em public/ui/inventory/ */
const SLOT_ART = ["", "head", "neck", "back", "torso", "right-hand", "left-hand", "legs", "feet", "finger", "hip"];
/** layout classico 3 colunas: [neck, head, back] / [left, body, right] / [ring, legs, ammo] / [-, feet, purse] */
const LAYOUT = [2, 1, 3, 6, 4, 5, 9, 7, 10, 0, 8, -1];

const ART = `${import.meta.env.BASE_URL}ui/inventory/`;
/** oz na etiqueta: milhar com ponto, e "k" acima de 10 mil para nao estourar o chip */
const fmtOz = (oz: number) => (oz >= 10000 ? `${(oz / 1000).toFixed(1).replace(".", ",")}k` : oz.toLocaleString("pt-BR"));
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
  // capacidade: o servidor manda livre (0xA0) e total (0xA1) em oz; a barra mostra o USADO
  const livre = p.stats.freeCapacity, total = p.stats.totalCapacity;
  const usado = total > 0 ? Math.min(100, Math.max(0, ((total - livre) / total) * 100)) : 0;
  const apertado = total > 0 && livre / total < 0.15;
  return (
    <section className="panel-box inventory" data-testid="inventory">
      <header>
        <Icon name="outfit" size={13} />Equipamento
        <span className="spacer" />
        <span className={`inv-cap ${apertado ? "warn" : ""}`} title={total > 0 ? `${livre} oz livres de ${total}` : "capacidade livre"} data-testid="inventory-cap">
          <Icon name="bag" size={12} />{fmtOz(livre)}
        </span>
      </header>
      {total > 0 && (
        <div className={`inv-capbar ${apertado ? "warn" : ""}`} aria-hidden="true"><i style={{ width: `${usado}%` }} /></div>
      )}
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
              onClick={(e) => { if (item && onTap(item)) e.preventDefault(); }}
              onDoubleClick={() => item && onUse(item)}
              onContextMenu={(e) => { e.preventDefault(); if (item) onItemMenu(e, item); }}
              onDragOver={acceptItemDrag}
              onDrop={(e) => {
                e.preventDefault();
                const dragged = resolveDragged(e);
                if (dragged && slot) session.move(dragged, inventorySlotPosition(slot), readItemDrag(e)?.count ?? 1);
              }}>
              {slot && !item && <i className="slot-art" style={{ backgroundImage: `url(${ART}inventory-${SLOT_ART[slot]}.png)` }} />}
              {item && <ItemIcon item={item} sheets={scene.sheets} sheetUrl={scene.sheetUrl} onTap={() => onTap(item)} />}
            </div>
          );
        })}
      </div>
      <div className="inv-combate">
        <span className="inv-sub">Combate</span>
        <div className="fight-modes">
          <button type="button" className={p.chaseMode === 1 ? "on" : ""} title="Perseguir o alvo" data-testid="fm-chase"
            onClick={() => session.setFightModes(p.chaseMode === 1 ? 0 : 1, p.safeFight)}><Icon name="route" size={13} />Perseguir</button>
          <button type="button" className={p.safeFight ? "on" : ""} title="Nao atacar jogador sem skull" data-testid="fm-safe"
            onClick={() => session.setFightModes(p.chaseMode, !p.safeFight)}><Icon name="shield" size={13} />Seguro</button>
          <button type="button" className="fm-stop" title="Parar de atacar e de seguir" data-testid="fm-stop"
            onClick={() => session.cancelAttackAndFollow()}><Icon name="stop" size={13} />Parar</button>
        </div>
      </div>
    </section>
  );
}
