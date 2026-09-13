import { useMemo, useState, type DragEvent } from "react";
import type { GameSession } from "@/core/game/GameSession";
import { Item } from "@/core/game/Thing";
import { ThingCategory } from "@/core/assets/ThingTypes";
import type { MapScene } from "@/render/IMapRenderer";
import { ItemIcon } from "./ItemIcon";
import { acceptItemDrag } from "../dnd";
import "./StashWindow.css";

/**
 * Supply Stash (0x29). Flutua sobre o mapa SEM escurecer o resto — a mochila continua
 * clicavel, porque guardar e' pelo menu do item (Guardar na stash) ou arrastando o item
 * ate' aqui, como no client de PC. Retirar: clica no item, escolhe a quantidade, Retirar.
 * O servidor manda o 0x29 de novo depois de cada guardar/retirar, entao a lista se
 * atualiza sozinha.
 */
export function StashWindow({ session, scene, resolveDragged }: { session: GameSession; scene: MapScene; resolveDragged(e: DragEvent): Item | null }) {
  const stash = session.stash;
  const [filtro, setFiltro] = useState("");
  const [sel, setSel] = useState<number | null>(null);
  const [qtd, setQtd] = useState(0);

  const entries = useMemo(() => {
    const q = filtro.trim().toLowerCase();
    return stash.entries
      .map((e) => ({ ...e, type: scene.things.get(e.id, ThingCategory.Item) }))
      .filter((e) => !q || (e.type?.name ?? String(e.id)).toLowerCase().includes(q));
  }, [stash.entries, filtro, scene]);

  const selecionado = sel === null ? null : entries.find((e) => e.id === sel) ?? null;
  const max = selecionado?.count ?? 0;
  const escolhe = (id: number, count: number) => { setSel(id); setQtd(count); };
  const retira = (n: number) => { if (selecionado && n > 0) session.stashWithdraw(selecionado.id, Math.min(n, max)); };

  const onDrop = (e: DragEvent) => {
    e.preventDefault();
    const item = resolveDragged(e);
    if (!item || item.position.x !== 0xffff) return; // so' o que o jogador carrega
    if (item.type.isContainer) session.stowContainer(item); else session.stowItem(item);
  };

  return (
    <section className="panel-box stash-window" data-testid="stash-window" onDragOver={acceptItemDrag} onDrop={onDrop}>
      <header>
        <span className="stash-title">Supply Stash</span>
        <span className="muted" data-testid="stash-total">{stash.entries.length} tipos · {stash.total.toLocaleString("pt-BR")} itens</span>
        <span className="spacer" />
        <button type="button" title="Fechar" data-testid="stash-close" onClick={() => session.closeStash()}>×</button>
      </header>
      <input className="stash-search" type="search" placeholder="Procurar" value={filtro} onChange={(e) => setFiltro(e.target.value)} />
      {!stash.available && <p className="stash-empty stash-warn" data-testid="stash-unavailable">Fique em cima do tile em frente ao locker para guardar ou retirar.</p>}
      {entries.length === 0
        ? <p className="stash-empty muted">{stash.entries.length === 0 ? "Nada guardado. Arraste um item ate' aqui ou use \"Guardar na stash\" no menu do item." : "Nada com esse nome."}</p>
        : (
          <div className="stash-grid" data-testid="stash-grid">
            {entries.map((e) => (
              <button key={e.id} type="button" className={`stash-slot${e.id === sel ? " on" : ""}`} title={e.type?.name ?? `#${e.id}`}
                data-testid={`stash-item-${e.id}`} onClick={() => escolhe(e.id, e.count)} onDoubleClick={() => { escolhe(e.id, e.count); session.stashWithdraw(e.id, e.count); }}>
                {e.type && <ItemIcon item={new Item(e.type)} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={32} draggable={false} />}
                <b className="stash-count">{e.count > 9999 ? `${Math.floor(e.count / 1000)}k` : e.count}</b>
              </button>
            ))}
          </div>
        )}
      {selecionado && (
        <div className="stash-withdraw" data-testid="stash-withdraw">
          <span className="stash-name">{selecionado.type?.name ?? `#${selecionado.id}`} <span className="muted">({max})</span></span>
          <input type="range" min={1} max={max} value={Math.min(Math.max(qtd, 1), max)} onChange={(e) => setQtd(Number(e.target.value))} />
          <input type="number" min={1} max={max} value={qtd} data-testid="stash-qty" onChange={(e) => setQtd(Math.max(0, Math.min(max, Number(e.target.value) || 0)))} />
          <button type="button" className="btn-ok" data-testid="stash-withdraw-btn" disabled={qtd <= 0 || !stash.available} onClick={() => retira(qtd)}>Retirar</button>
        </div>
      )}
    </section>
  );
}
