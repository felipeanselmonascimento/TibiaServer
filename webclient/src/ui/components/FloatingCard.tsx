import { useCallback, useEffect, useRef, useState, type CSSProperties, type ReactNode } from "react";
import { useServices } from "../ServicesContext";
import "./FloatingCard.css";

/** margem minima visivel: o cartao nunca sai inteiro da area de jogo */
const MARGEM = 24;

function lePos(raw: string | null): { x: number; y: number } | null {
  if (!raw) return null;
  try {
    const p = JSON.parse(raw) as { x: number; y: number };
    return typeof p?.x === "number" && typeof p?.y === "number" ? p : null;
  } catch { return null; }
}

/**
 * Cartao que flutua sobre o mapa e o jogador arrasta para onde quiser (mouse ou
 * dedo — pointer events). A posicao fica salva no browser por `id`, e e'
 * reencaixada na area de jogo quando a tela muda de tamanho (girar o celular
 * deixaria o cartao fora da borda). Tem botao de encolher, que guarda so' o
 * cabecalho sem desligar nada.
 */
export function FloatingCard({ id, title, count, inicial, className, children }: {
  id: string;
  title: string;
  count?: number;
  /** onde nasce enquanto o jogador nao arrastou */
  inicial: CSSProperties;
  /** classe extra do cartao (largura propria, por exemplo) */
  className?: string;
  children: ReactNode;
}) {
  const { settings } = useServices();
  const chave = `float.${id}`;
  const card = useRef<HTMLDivElement>(null);
  const [pos, setPos] = useState<{ x: number; y: number } | null>(() => lePos(settings.get(chave)));
  const [aberto, setAberto] = useState(true);

  const encaixa = useCallback((p: { x: number; y: number }) => {
    const el = card.current;
    const pai = el?.offsetParent as HTMLElement | null;
    if (!el || !pai) return p;
    return {
      x: Math.max(0, Math.min(p.x, Math.max(0, pai.clientWidth - el.offsetWidth))),
      y: Math.max(0, Math.min(p.y, Math.max(0, pai.clientHeight - MARGEM))),
    };
  }, []);

  useEffect(() => {
    const onResize = () => setPos((p) => (p ? encaixa(p) : p));
    window.addEventListener("resize", onResize);
    return () => window.removeEventListener("resize", onResize);
  }, [encaixa]);

  const onPointerDown = (e: React.PointerEvent) => {
    const el = card.current;
    const pai = el?.offsetParent as HTMLElement | null;
    if (!el || !pai) return;
    const caixa = el.getBoundingClientRect();
    const base = pai.getBoundingClientRect();
    const dx = e.clientX - caixa.x;
    const dy = e.clientY - caixa.y;
    e.preventDefault();
    const mover = (ev: PointerEvent) => setPos(encaixa({ x: ev.clientX - base.x - dx, y: ev.clientY - base.y - dy }));
    const soltar = () => {
      window.removeEventListener("pointermove", mover);
      window.removeEventListener("pointerup", soltar);
      setPos((p) => { if (p) settings.set(chave, JSON.stringify(p)); return p; });
    };
    window.addEventListener("pointermove", mover);
    window.addEventListener("pointerup", soltar);
  };

  return (
    <div className={`float-card${className ? ` ${className}` : ""}`} ref={card} style={pos ? { left: pos.x, top: pos.y } : inicial} data-testid={`float-${id}`}>
      <header onPointerDown={onPointerDown}>
        <span className="float-grip" aria-hidden="true">⠿</span>
        <b>{title}</b>
        {count !== undefined && <span className="muted">{count}</span>}
        <button type="button" className="float-toggle" title={aberto ? "Encolher" : "Abrir"}
          onPointerDown={(e) => e.stopPropagation()} onClick={() => setAberto((v) => !v)}>{aberto ? "–" : "+"}</button>
      </header>
      {aberto && <div className="float-body">{children}</div>}
    </div>
  );
}

/**
 * Relogio local de uma contagem que vem do servidor: ele manda o que falta de
 * vez em quando, e aqui o numero anda de segundo em segundo entre um pacote e
 * outro (senao o tempo da prey fica congelado na tela). Cada valor novo do
 * servidor reinicia a base.
 */
export function useCountdown(segundos: number): number {
  const base = useRef({ segundos, em: Date.now() });
  const [, setTick] = useState(0);
  useEffect(() => { base.current = { segundos, em: Date.now() }; setTick((t) => t + 1); }, [segundos]);
  useEffect(() => {
    const id = setInterval(() => setTick((t) => t + 1), 1000);
    return () => clearInterval(id);
  }, []);
  return Math.max(0, base.current.segundos - Math.floor((Date.now() - base.current.em) / 1000));
}
