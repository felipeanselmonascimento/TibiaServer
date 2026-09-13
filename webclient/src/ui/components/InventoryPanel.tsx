import type { MouseEvent } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import type { Item } from "@/core/game/Thing";
import { inventorySlotPosition } from "@/core/game/Container";
import type { Position } from "@/core/game/Position";
import { INVENTORY_SLOT_PURSE } from "@/core/game/LocalPlayer";
import { ItemIcon } from "./ItemIcon";
import { Icon } from "../shell/icons";
import { acceptItemDrag } from "../dnd";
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
export function InventoryPanel({ session, scene, onItemMenu, onUse, onTap, resolveDragged, onDropMove }: {
  session: GameSession;
  scene: MapScene;
  onItemMenu(e: MouseEvent, item: Item): void;
  /** mesma regra do client: container abre, multiuso pede alvo, o resto usa */
  onUse(item: Item): void;
  /** um toque: so' age se houver View/Use armado (celular) ou "usar com" pendente */
  onTap(item: Item, container?: undefined, e?: MouseEvent): boolean;
  resolveDragged(e: React.DragEvent): Item | null;
  /** move o item solto: quantas unidades vao e' regra do GameScreen (Shift = 1, Ctrl = pergunta) */
  onDropMove(e: React.DragEvent, item: Item, to: Position): void;
}) {
  const p = session.player;
  const purse = p.inventory[INVENTORY_SLOT_PURSE];
  const purseOpen = [...session.containers.values()].some((c) => /store inbox/i.test(c.name));
  const purseFlash = session.gifts.purseFlashUntil > Date.now();
  // Capacidade: o servidor manda o LIVRE no 0xA0 e o total no 0xA1, os dois em oz.
  // O numero e a barra falam da MESMA coisa — quanto ainda cabe: a barra cheia e' mochila
  // vazia e vai secando conforme o jogador carrega. (Antes o numero era o livre e a barra
  // o ocupado, duas referencias na mesma linha; o Felipe estranhou, com razao.)
  const livre = p.stats.freeCapacity, total = p.stats.totalCapacity;
  // god tem capacidade infinita (u32 cheio no fio): nao ha' fracao para desenhar
  const infinita = !Number.isFinite(total);
  const comBarra = total > 0 && !infinita;
  const sobra = comBarra ? Math.min(100, Math.max(0, (livre / total) * 100)) : 0;
  const apertado = comBarra && livre / total < 0.15;
  return (
    <section className="panel-box inventory" data-testid="inventory">
      <header><Icon name="outfit" size={13} />Equipamento</header>
      {(comBarra || infinita) && (
        <>
          <div className="inv-cap-linha">
            <span className="inv-sub">Capacidade</span>
            <span className={`inv-cap ${apertado ? "warn" : ""}`} title={infinita ? "capacidade infinita" : `${livre} oz livres de ${total}`} data-testid="inventory-cap">
              {infinita ? "∞" : `${fmtOz(livre)} oz livres`}
            </span>
          </div>
          {comBarra && <div className={`inv-capbar ${apertado ? "warn" : ""}`} aria-hidden="true"><i style={{ width: `${sobra}%` }} /></div>}
        </>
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
              onClick={(e) => { if (item && onTap(item, undefined, e)) e.preventDefault(); }}
              onDoubleClick={() => item && onUse(item)}
              onContextMenu={(e) => { e.preventDefault(); if (item) onItemMenu(e, item); }}
              onDragOver={acceptItemDrag}
              onDrop={(e) => {
                e.preventDefault();
                const dragged = resolveDragged(e);
                if (dragged && slot) onDropMove(e, dragged, inventorySlotPosition(slot));
              }}>
              {slot && !item && <i className="slot-art" style={{ backgroundImage: `url(${ART}inventory-${SLOT_ART[slot]}.png)` }} />}
              {item && <ItemIcon item={item} sheets={scene.sheets} sheetUrl={scene.sheetUrl} onTap={() => onTap(item)} />}
            </div>
          );
        })}
      </div>
      <div className="inv-combate">
        <span className="inv-sub">Combate</span>
        {/* par EXCLUSIVO, igual ao chaseModeRadioGroup do client: um dos dois sempre aceso,
            nunca os dois e nunca nenhum — por isso o clique ATRIBUI em vez de alternar */}
        <div className="fight-modes" role="radiogroup" aria-label="Perseguicao">
          <button type="button" role="radio" aria-checked={p.chaseMode !== 1} className={p.chaseMode !== 1 ? "on" : ""}
            title="Ficar parado enquanto luta" data-testid="fm-stand" onClick={() => session.setFightModes(0, p.safeFight)}>
            <i className="fm-ico fm-ico-stand" />Parado
          </button>
          <button type="button" role="radio" aria-checked={p.chaseMode === 1} className={p.chaseMode === 1 ? "on" : ""}
            title="Perseguir o alvo" data-testid="fm-chase" onClick={() => session.setFightModes(1, p.safeFight)}>
            <i className="fm-ico fm-ico-chase" />Perseguir
          </button>
        </div>
        {/* modo seguro e' interruptor SOLTO no client (checkbox, nao entra no radio group) */}
        <div className="fight-modes">
          <button type="button" className={p.safeFight ? "on" : ""} aria-pressed={p.safeFight} data-testid="fm-safe"
            title={p.safeFight ? "Modo seguro ligado: voce so' ataca quem o seu modo PvP permite" : "Modo seguro desligado: voce pode atacar qualquer um, arriscando skull e bloqueio de PZ"}
            onClick={() => session.setFightModes(p.chaseMode, !p.safeFight)}>
            <i className="fm-ico fm-ico-safe" />Seguro
          </button>
          <button type="button" className="fm-stop" title="Parar de atacar e de seguir" data-testid="fm-stop"
            onClick={() => session.cancelAttackAndFollow()}><Icon name="stop" size={13} />Parar</button>
        </div>
      </div>
    </section>
  );
}
