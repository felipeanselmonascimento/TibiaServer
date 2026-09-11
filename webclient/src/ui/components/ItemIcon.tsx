import { useEffect, useState, type CSSProperties } from "react";
import type { Item } from "@/core/game/Thing";
import type { SheetIndex } from "@/core/assets/SheetIndex";
import type { SpriteRef } from "@/core/assets/AssetTypes";
import { itemPatterns } from "@/render/pixi/PixiMapRenderer";
import { makeGhost, startItemTouchDrag, startMouseDrag } from "../dnd";

/** tinta ja' medida, por celula da folha (varias telas pedem o mesmo sprite) */
const TINTA = new Map<string, { dx: number; dy: number; lado: number }>();

/**
 * Quanto a tinta do sprite esta' fora do centro da celula, em pixels da celula.
 *
 * A celula de um item de 2x2 tem 64 px e a arte dentro dela fica ancorada no canto
 * (assim ela casa com o tile no jogo): num quadro grande, tipo o card da loja, o
 * desenho aparece jogado para um lado — foi o Podium of Tenacity "fora do meio".
 * Aqui a folha e' lida UMA vez por celula e o resultado fica em cache.
 */
function useTinta(ref: SpriteRef | undefined, url: string, ativo: boolean) {
  const chave = ref && ativo ? `${ref.file}:${ref.x}:${ref.y}` : "";
  const [tinta, setTinta] = useState(() => (chave ? TINTA.get(chave) ?? null : null));
  useEffect(() => {
    if (!chave || !ref) return;
    const pronto = TINTA.get(chave);
    if (pronto) { setTinta(pronto); return; }
    let vivo = true;
    const img = new Image();
    img.src = url;
    const medir = () => {
      let centro = { dx: 0, dy: 0, lado: 0 };
      try {
        const c = document.createElement("canvas");
        c.width = ref.w; c.height = ref.h;
        const ctx = c.getContext("2d", { willReadFrequently: true });
        if (!ctx) return;
        ctx.drawImage(img, ref.x, ref.y, ref.w, ref.h, 0, 0, ref.w, ref.h);
        const { data } = ctx.getImageData(0, 0, ref.w, ref.h);
        let x0 = ref.w, y0 = ref.h, x1 = -1, y1 = -1;
        for (let y = 0; y < ref.h; y++) {
          for (let x = 0; x < ref.w; x++) {
            if (data[(y * ref.w + x) * 4 + 3]! <= 8) continue;
            if (x < x0) x0 = x;
            if (x > x1) x1 = x;
            if (y < y0) y0 = y;
            if (y > y1) y1 = y;
          }
        }
        if (x1 < 0) return; // celula vazia: nao mexe
        centro = { dx: ref.w / 2 - (x0 + x1 + 1) / 2, dy: ref.h / 2 - (y0 + y1 + 1) / 2, lado: Math.max(x1 - x0 + 1, y1 - y0 + 1) };
      } catch {
        return; // folha de outra origem: o canvas fica "sujo" e nao da' para ler
      }
      TINTA.set(chave, centro);
      if (vivo) setTinta(centro);
    };
    if (img.complete) medir(); else img.addEventListener("load", medir, { once: true });
    return () => { vivo = false; };
  }, [chave, ref, url]);
  return tinta;
}

/**
 * Icone de item para a UI (inventario/containers) recortado da folha PNG por CSS —
 * sem Pixi. Sprites 64x64 sao encolhidos para o slot de 32. Arrastavel (dnd.ts) —
 * com mouse pelo HTML5 DnD, no celular pelo gesto de segurar-e-arrastar.
 *
 * `center` centra pela TINTA em vez da celula: serve para quadro grande (card da
 * loja), onde a ancora de canto da arte salta aos olhos. Nos slots do inventario
 * fica desligado — la' a celula tem o tamanho do slot e o canto e' o certo.
 */
export function ItemIcon({ item, sheets, sheetUrl, size = 32, draggable = true, center = false, alvo, onTap }: { item: Item; sheets: SheetIndex; sheetUrl(file: string): string; size?: number; draggable?: boolean; center?: boolean; /** deixa a tinta com esse tamanho (o maior lado, em px da tela) */ alvo?: number; onTap?: () => boolean }) {
  const group = item.type.groups[0];
  const [px, py, pz] = group ? itemPatterns(item, group) : [0, 0, 0];
  const ref = group ? sheets.resolve(item.type.spriteId(group, 0, px, py, pz, 0)) : undefined;
  const tinta = useTinta(ref, ref ? sheetUrl(ref.file) : "", center);
  if (!group) return null;
  const drag = draggable && !item.type.isNotMoveable;
  if (!ref) return <span className="item-icon item-icon-missing" title={item.type.name}>{item.id}</span>;
  const scale = size / Math.max(ref.w, ref.h);
  const style: CSSProperties = {
    width: size,
    height: size,
    backgroundImage: `url(${sheetUrl(ref.file)})`,
    backgroundPosition: `${-ref.x * scale}px ${-ref.y * scale}px`,
    backgroundRepeat: "no-repeat",
    backgroundSize: `${384 * scale}px ${384 * scale}px`,
    imageRendering: "pixelated",
    // a tinta vai para o meio e, com `alvo`, sai do tamanho pedido. A ordem importa:
    // o `scale` e' aplicado antes (em volta do centro), entao o empurrao vai multiplicado.
    ...(tinta
      ? (() => {
          const z = alvo && tinta.lado > 0 ? Math.min(alvo / (tinta.lado * scale), 3) : 1;
          const dx = Math.round(tinta.dx * scale * z);
          const dy = Math.round(tinta.dy * scale * z);
          return { transform: `translate(${dx}px, ${dy}px) scale(${z})` };
        })()
      : null),
  };
  return (
    <span
      className="item-icon" style={style} title={item.type.name}
      // arrasto de mouse feito por nos (nao o DnD do HTML5): so' assim da' para
      // trocar o cursor pela garrinha enquanto o item esta' no ar
      onMouseDown={drag ? (e) => {
        // o elemento tem que ser guardado AGORA: o React zera o currentTarget quando
        // o handler retorna, e o fantasma so' e' montado depois, no primeiro movimento
        const slot = e.currentTarget as HTMLElement;
        startMouseDrag(e, { position: item.position, id: item.id, stackPos: item.stackPos, count: item.count }, (x, y) => makeGhost(slot, x, y));
      } : undefined}
      onTouchStart={drag ? (e) => startItemTouchDrag(e, item, onTap) : undefined}
    >
      {item.type.isStackable && item.count > 1 && <span className="item-count">{item.count}</span>}
    </span>
  );
}
