import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Item } from "@/core/game/Thing";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { Icon } from "../shell/icons";
import { ItemIcon } from "./ItemIcon";
import "./MorePanels.css";
import "./LootFilterPanel.css";

/**
 * "Loot ignorado" (aba Opcoes / Mais): a lista do LootFilter — o que a Loot Pouch e o
 * quick loot deixam no corpo. Entra pelo menu do item ("Nao pegar com a Loot Pouch");
 * aqui da' para tirar um a um ou limpar tudo.
 */
export function LootFilterPanel({ session, scene }: { session: GameSession; scene: MapScene }) {
  const ids = session.lootFilter.list();
  return (
    <details className="panel-box lootfilter fold" data-testid="lootfilter">
      <summary>
        <Icon name="bag" size={13} />Loot ignorado
        <span className={`fold-chip ${ids.length > 0 ? "on" : ""}`}>{ids.length === 0 ? "nenhum" : `${ids.length} ${ids.length === 1 ? "item" : "itens"}`}</span>
        <Icon name="chev" size={14} className="fold-chev" />
      </summary>
      <div className="fold-body">
        <p className="opt-hint lf-hint">A Loot Pouch e o quick loot deixam estes itens no corpo. Para adicionar, clique com o direito num item e escolha "Não pegar com a Loot Pouch".</p>
        {ids.length === 0 ? (
          <p className="mp-vazio">Nenhum item ignorado: a pouch pega tudo.</p>
        ) : (
          <ul className="lf-lista" data-testid="lootfilter-list">
            {ids.map((id) => {
              const type = scene.things.get(id, ThingCategory.Item);
              return (
                <li key={id} data-item-id={id}>
                  <span className="lf-ico">{type && <ItemIcon item={new Item(type)} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={28} draggable={false} />}</span>
                  <span className="lf-nome">{type?.name || `item ${id}`}</span>
                  <button type="button" className="lf-x" title="Voltar a pegar" data-testid={`lootfilter-remove-${id}`} onClick={() => session.setLootSkip(id, false)}>×</button>
                </li>
              );
            })}
          </ul>
        )}
        {ids.length > 0 && (
          <button type="button" className="sh-btn lf-limpar" data-testid="lootfilter-clear" onClick={() => session.clearLootSkip()}>Limpar a lista</button>
        )}
      </div>
    </details>
  );
}
