import { useEffect, useRef, type ReactNode } from "react";

/**
 * Encaixa o desenho de um canvas na caixa: centrado e no maior tamanho que couber.
 *
 * Nao da' para resolver isso com CSS. O quadro que o painter usa tem o tamanho da
 * ARTE (32 ou 64) e muitos outfits desenham a criatura num CANTO dele — o Naji e'
 * arte de 64x64 com um bonequinho de 32 no canto inferior-direito, e um escorpiao
 * na lista de prey some dentro do quadro de 64. Entao aqui se mede a TINTA (os
 * pixels opacos) uma vez, quando o desenho sai completo, e o canvas e' deslocado e
 * escalado para essa tinta cair no meio da caixa. So' ENCOLHE quando nao cabe;
 * nunca aumenta, que borraria o pixel art.
 *
 * Use uma `key` que mude junto com o desenho: a medida e' feita uma vez por
 * montagem.
 *
 * `zoom` (padrao 1) deixa AMPLIAR bicho pequeno ate' esse fator — so' em passo
 * INTEIRO, que com `image-rendering: pixelated` sai limpo; fracao borra.
 *
 * `alvo` troca a regra: em vez de ampliar por passo, escala para a tinta ficar com
 * ESSE tamanho (o maior lado, em px), seja a arte de 32, 64 ou 128 — e' o que deixa
 * uma fileira de cartoes com todos os desenhos do mesmo tamanho. Ai a escala pode
 * ser quebrada; com `image-rendering: pixelated` nao borra (o navegador repete o
 * pixel), so' deixa uma coluna aqui e ali 1 px mais larga. `zoom` vira o TETO.
 */
export function InkFit({ className, children, zoom = 1, alvo }: { className?: string; children: ReactNode; zoom?: number; alvo?: number }) {
  const box = useRef<HTMLDivElement>(null);
  useEffect(() => {
    const el = box.current;
    if (!el) return;
    let raf = 0;
    let tentativas = 0;
    const tick = () => {
      const canvas = el.querySelector("canvas");
      const ctx = canvas?.getContext("2d", { willReadFrequently: true });
      if (canvas && ctx) {
        canvas.style.transform = "none"; // mede sempre no estado cru (1 px do canvas = 1 px na tela)
        const { data } = ctx.getImageData(0, 0, canvas.width, canvas.height);
        let x0 = canvas.width, y0 = canvas.height, x1 = -1, y1 = -1;
        for (let y = 0; y < canvas.height; y++) {
          for (let x = 0; x < canvas.width; x++) {
            if (data[(y * canvas.width + x) * 4 + 3]! <= 8) continue;
            if (x < x0) x0 = x;
            if (x > x1) x1 = x;
            if (y < y0) y0 = y;
            if (y > y1) y1 = y;
          }
        }
        if (x1 >= 0) {
          // A escala segue a TINTA, nao o canvas: um quadro de 64 com um boneco de 32
          // dentro deixava o retrato minusculo. So' encolhe se o boneco nao couber
          // (NPC de 2 tiles), e nunca AUMENTA — pixel art esticada fica borrada.
          const caixa = el.getBoundingClientRect();
          const quadro = canvas.getBoundingClientRect(); // ainda sem transform: 1 px do canvas = 1 px na tela
          const larguraTinta = x1 - x0 + 1;
          const alturaTinta = y1 - y0 + 1;
          const cabe = Math.min(caixa.width / larguraTinta, caixa.height / alturaTinta);
          let k: number;
          if (alvo) {
            k = Math.min(alvo / Math.max(larguraTinta, alturaTinta), cabe, zoom);
          } else {
            const bruto = Math.min(zoom, cabe);
            k = bruto > 1 ? Math.floor(bruto) : bruto; // passo inteiro: pixel art ampliada em fracao borra
          }
          // onde a tinta cai depois de escalar em volta do CENTRO do canvas...
          const tintaX = quadro.x + quadro.width / 2 + ((x0 + x1 + 1) / 2 - canvas.width / 2) * k;
          const tintaY = quadro.y + quadro.height / 2 + ((y0 + y1 + 1) / 2 - canvas.height / 2) * k;
          // ...e o empurrao que falta para ela cair no centro da caixinha
          const dx = caixa.x + caixa.width / 2 - tintaX;
          const dy = caixa.y + caixa.height / 2 - tintaY;
          canvas.style.transform = `translate(${dx}px, ${dy}px) scale(${k})`;
          return; // a tinta nao anda entre quadros: mede uma vez e pronto
        }
      }
      if (++tentativas < 600) raf = requestAnimationFrame(tick); // ainda carregando as folhas (ate' ~10 s)
    };
    raf = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(raf);
    // mede UMA vez por outfit: quem troca o NPC troca a `key` e remonta
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);
  return <div className={className} ref={box}>{children}</div>;
}
