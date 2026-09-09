import { useEffect, useMemo, useRef, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { OUTFIT_COLORS, OUTFIT_COLOR_COLUMNS, type AttachedChoice, type Outfit, type OutfitWindowData } from "@/core/game/Outfit";
import { Direction } from "@/core/game/Position";
import { OutfitPainter, OUTFIT_PREVIEW_SIZE, OUTFIT_STAGE_SIZE } from "@/render/canvas/OutfitPainter";
import type { PreviewQueue } from "@/render/canvas/PreviewQueue";
import { outfitColorCss } from "@/render/outfitColor";
import "./OutfitWindow.css";

type Part = "head" | "body" | "legs" | "feet";
type Tab = "outfit" | "mount" | "wings" | "aura" | "effect" | "shader";

const PARTS: Array<[Part, string]> = [["head", "Cabeca"], ["body", "Corpo"], ["legs", "Pernas"], ["feet", "Pes"]];
const TAB_NAMES: Record<Tab, string> = { outfit: "Outfits", mount: "Montarias", wings: "Asas", aura: "Auras", effect: "Efeitos", shader: "Shaders" };
/** as 4 direcoes na ordem do protocolo, com a seta que o jogador reconhece */
const DIRS: Array<[number, string]> = [[Direction.North, "↑"], [Direction.East, "→"], [Direction.South, "↓"], [Direction.West, "←"]];

/**
 * Preview do outfit (canvas 2D, sem Pixi). Por padrao anima por rAF enquanto alguma
 * folha carrega ou a pose roda; `walking` cicla o grupo Moving.
 *
 * `scale` fica em 2 por padrao porque meia duzia de telas (bestiario, prey, loja,
 * dialogo de NPC, Helper) contam com os 128px — so' o editor pede maior.
 *
 * Duas saidas para quem desenha MUITO boneco de uma vez (a vitrine da loja):
 *
 * - `painter`: um OutfitPainter compartilhado. Cada painter tem o proprio cache de
 *   folhas, entao um por card significa decodificar o mesmo PNG de 384x384 uma vez
 *   por card — era isso que travava a loja com 80 ofertas na tela.
 * - `animate={false}`: pinta UM quadro e para. Repinta so' quando uma folha nova
 *   chega (`painter.onLoad`) ou quando as props mudam. Um card de vitrine parado nao
 *   precisa de um rAF eterno por boneco.
 * - `queue`: pinta pela fila (um boneco por vez) em vez de disputar o cache de folhas
 *   com todos os outros. Sem ela, uma parede de miniaturas nao termina nenhuma.
 */
export function OutfitPreview({ scene, outfit, mounted, walking, direction, scale = 2, centered = false, frame = OUTFIT_PREVIEW_SIZE, painter: shared, animate = true, queue }: { scene: MapScene; outfit: Outfit; mounted: boolean; walking: boolean; direction: number; scale?: number; centered?: boolean; frame?: number; painter?: OutfitPainter; animate?: boolean; queue?: PreviewQueue }) {
  const canvas = useRef<HTMLCanvasElement>(null);
  const own = useMemo(() => (shared ? null : new OutfitPainter(scene.things, scene.sheets, scene.sheetUrl, scene.auras)), [scene, shared]);
  const painter = shared ?? own!;
  useEffect(() => {
    const ctx = canvas.current?.getContext("2d");
    if (!ctx) return;
    ctx.imageSmoothingEnabled = false;
    const pose = { direction, walking, mounted };
    if (animate) {
      let raf = requestAnimationFrame(function tick() {
        painter.paint(ctx, outfit, pose, Date.now(), centered, frame);
        raf = requestAnimationFrame(tick);
      });
      return () => cancelAnimationFrame(raf);
    }
    // quadro unico: pela fila quando ha' muitos bonecos na tela...
    if (queue) return queue.pinta(ctx, outfit, pose, centered, frame);
    // ...ou direto, repintando a cada folha que chegar, ate' sair completo
    if (painter.paint(ctx, outfit, pose, Date.now(), centered, frame)) return;
    let off: (() => void) | null = null;
    off = painter.onLoad(() => { if (painter.paint(ctx, outfit, pose, Date.now(), centered, frame)) { off?.(); off = null; } });
    return () => off?.();
  }, [painter, queue, animate, outfit, mounted, walking, direction, centered, frame]);
  return <canvas ref={canvas} className="outfit-preview" width={frame} height={frame} style={{ width: frame * scale, height: frame * scale }} data-testid="outfit-preview" />;
}

/**
 * Janela de outfit (0xC8 -> 0xD3): preview a esquerda, paleta de 133 cores por parte,
 * addons, montaria e — no modo OTCR — wings/auras/effects/shaders. Entradas com
 * mode=1 sao da loja (aparecem apagadas). OK manda o 0xD3; Cancelar so' fecha.
 */
export function OutfitWindow({ session, scene }: { session: GameSession; scene: MapScene }) {
  const data = session.outfitWindow;
  if (!data) return null;
  return <OutfitEditor key={data.current.lookType} data={data} session={session} scene={scene} />;
}

function OutfitEditor({ data, session, scene }: { data: OutfitWindowData; session: GameSession; scene: MapScene }) {
  const [outfit, setOutfit] = useState<Outfit>({ ...data.current });
  const [mounted, setMounted] = useState(data.mounted && data.current.mount !== 0);
  const [part, setPart] = useState<Part>("head");
  const [tab, setTab] = useState<Tab>("outfit");
  const [filter, setFilter] = useState("");
  const [walking, setWalking] = useState(false);
  const [direction, setDirection] = useState<number>(Direction.South);

  /**
   * Numa tela baixa a paleta e' quem rola (o palco e os addons ficam), e a cor da parte
   * escolhida podia estar em qualquer uma das 7 linhas — o jogador trocava de parte e
   * nao via qual cor estava valendo. `block: "nearest"` mexe so' no que rola de verdade.
   */
  const selectedColor = useRef<HTMLButtonElement>(null);
  useEffect(() => { selectedColor.current?.scrollIntoView({ block: "nearest", inline: "nearest" }); }, [part]);

  const choice = data.outfits.find((o) => o.id === outfit.lookType);
  const mountChoice = data.mounts.find((m) => m.id === outfit.mount);
  const canAddon = (bit: number) => !!choice && (choice.addons & bit) !== 0;
  const set = (patch: Partial<Outfit>) => setOutfit((o) => ({ ...o, ...patch }));
  /**
   * Provar e' de graca: qualquer outfit da lista entra no preview, inclusive os da loja
   * (mode 1), e os addons ligam mesmo sem o jogador ter. O que NAO da' e' vestir — o
   * Canary valida `canWear` e simplesmente ignora o 0xD3, o que na tela vira "cliquei em
   * OK e nao aconteceu nada". Por isso o botao desliga com o motivo escrito.
   */
  const pickOutfit = (id: number) => set({ lookType: id });
  const naoTem = [
    choice?.mode === 1 ? "este outfit" : "",
    (outfit.addons & 1) !== 0 && !canAddon(1) ? "o addon 1" : "",
    (outfit.addons & 2) !== 0 && !canAddon(2) ? "o addon 2" : "",
    mountChoice?.mode === 1 ? "esta montaria" : "",
  ].filter(Boolean);
  const soProva = naoTem.length > 0;
  const q = filter.trim().toLowerCase();
  const match = (name: string) => !q || name.toLowerCase().includes(q);
  const count: Record<Tab, number> = {
    outfit: data.outfits.length, mount: data.mounts.length, wings: data.wings.length,
    aura: data.auras.length, effect: data.effects.length, shader: data.shaders.length,
  };
  /**
   * Aba vazia nao vira aba. O servidor manda a lista de wings/effects/shaders vazia
   * (nao existe nenhum instalado), e tres abas que so' dizem "nenhum disponivel"
   * empurravam Auras para fora da tira no celular. Outfits fica sempre — e' o assunto
   * da janela, e o servidor sempre manda pelo menos o outfit atual.
   */
  const tabs = (Object.keys(TAB_NAMES) as Tab[]).filter((t) => t === "outfit" || count[t] > 0);
  // a lista da aba aberta pode esvaziar num 0xC8 novo: sem isto a aba some e sobra area em branco
  const aba = tabs.includes(tab) ? tab : "outfit";

  const attachedList = (list: AttachedChoice[], value: number, field: "wings" | "aura" | "effect") => (
    <ul className="of-list" data-testid={`outfit-list-${field}`}>
      <li className={value === 0 ? "selected" : ""} onClick={() => set({ [field]: 0 })}><span className="nome">Nenhum</span></li>
      {list.filter((e) => match(e.name)).map((e) => (
        <li key={e.id} className={value === e.id ? "selected" : ""} onClick={() => set({ [field]: e.id })}><span className="nome">{e.name}</span></li>
      ))}
      {list.length === 0 && <li className="vazio">nenhum disponivel</li>}
    </ul>
  );

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.closeOutfitWindow(); }}>
      <section className="panel-box outfit-window outfit-editor" data-testid="outfit-window" onMouseDown={(e) => e.stopPropagation()}>
        <div className="of-head">
          <span className="of-title">Outfit</span>
          <span className="of-now" data-testid="outfit-name">{choice?.name ?? `#${outfit.lookType}`}</span>
          <span className="of-spacer" />
          <button type="button" className="of-close" title="Fechar" onClick={() => session.closeOutfitWindow()}>×</button>
        </div>

        <div className="of-body">
          <div className="of-col of-left">
            {/*
              Os controles do palco sao IRMAOS dele, nao filhos: no desktop a barra e'
              absoluta sobre o palco (mesmo visual de sempre), e no celular deitado ela
              vira uma linha normal embaixo — flutuando, ela tapava o boneco num palco
              de 100px e as setas caiam fora da coluna, cortadas.
            */}
            <div className="of-stage-wrap">
              <div className="of-stage">
                <OutfitPreview scene={scene} outfit={outfit} mounted={mounted} walking={walking} direction={direction} scale={2} centered frame={OUTFIT_STAGE_SIZE} />
              </div>
              <div className="of-stage-bar">
                {/* virar o boneco: as 4 direcoes de uma vez, em vez de um botao que so' cicla */}
                <div className="of-dirs">
                  {DIRS.map(([d, seta]) => (
                    <button key={d} type="button" className={direction === d ? "on" : ""} title={`virar ${seta}`} onClick={() => setDirection(d)}>{seta}</button>
                  ))}
                </div>
                <button type="button" className={`of-tool${walking ? " on" : ""}`} onClick={() => setWalking((w) => !w)}>Andar</button>
              </div>
            </div>

            <div className="of-parts">
              {PARTS.map(([p, label]) => (
                <button key={p} type="button" className={part === p ? "on" : ""} onClick={() => setPart(p)}>
                  <span className="of-swatch" style={{ background: outfitColorCss(outfit[p]) }} />
                  {label}
                </button>
              ))}
            </div>
            <div className="outfit-colors" data-testid="outfit-colors" style={{ gridTemplateColumns: `repeat(${OUTFIT_COLOR_COLUMNS}, auto)`, justifyContent: "center" }}>
              {Array.from({ length: OUTFIT_COLORS }, (_, c) => (
                <button key={c} ref={outfit[part] === c ? selectedColor : undefined} type="button" className={outfit[part] === c ? "on" : ""} style={{ background: outfitColorCss(c) }} title={`${c}`} onClick={() => set({ [part]: c })} />
              ))}
            </div>

            <div className="of-toggles">
              <button type="button" className={`of-toggle${(outfit.addons & 1) !== 0 ? " on" : ""}${canAddon(1) ? "" : " prova"}`} title={canAddon(1) ? "" : "voce nao tem — so' para ver"} onClick={() => set({ addons: outfit.addons ^ 1 })}><span className="dot" />Addon 1</button>
              <button type="button" className={`of-toggle${(outfit.addons & 2) !== 0 ? " on" : ""}${canAddon(2) ? "" : " prova"}`} title={canAddon(2) ? "" : "voce nao tem — so' para ver"} onClick={() => set({ addons: outfit.addons ^ 2 })}><span className="dot" />Addon 2</button>
              <button type="button" className={`of-toggle${mounted ? " on" : ""}${mountChoice && mountChoice.mode === 1 ? " prova" : ""}`} disabled={outfit.mount === 0} onClick={() => setMounted((m) => !m)}><span className="dot" />Montado</button>
            </div>
          </div>

          <div className="of-col of-right">
            <div className="of-tabs">
              {tabs.map((t) => (
                <button key={t} type="button" className={aba === t ? "on" : ""} onClick={() => { setTab(t); setFilter(""); }}>
                  {TAB_NAMES[t]}<span className="n">{count[t]}</span>
                </button>
              ))}
            </div>
            <input className="of-search" placeholder={`buscar em ${TAB_NAMES[aba].toLowerCase()}...`} value={filter} onChange={(e) => setFilter(e.target.value)} />
            {aba === "outfit" && (
              <ul className="of-list" data-testid="outfit-list">
                {data.outfits.filter((o) => match(o.name)).map((o) => (
                  <li key={o.id} className={`${outfit.lookType === o.id ? "selected" : ""} ${o.mode === 1 ? "store" : ""}`} title={o.mode === 1 ? "Da loja — clique para ver como fica" : `#${o.id}`}
                    onClick={() => pickOutfit(o.id)}>
                    <span className="nome">{o.name}</span>
                    {o.mode === 1 && <span className="tag">loja</span>}
                    {o.mode !== 1 && o.addons > 0 && <span className="tag addon">{o.addons === 3 ? "1+2" : o.addons === 2 ? "2" : "1"}</span>}
                  </li>
                ))}
                {data.outfits.length === 0 && <li className="vazio">nenhum outfit</li>}
              </ul>
            )}
            {aba === "mount" && (
              <ul className="of-list" data-testid="outfit-list-mount">
                <li className={outfit.mount === 0 ? "selected" : ""} onClick={() => { set({ mount: 0 }); setMounted(false); }}><span className="nome">Nenhuma</span></li>
                {data.mounts.filter((m) => match(m.name)).map((m) => (
                  <li key={m.id} className={`${outfit.mount === m.id ? "selected" : ""} ${m.mode === 1 ? "store" : ""}`} title={m.mode === 1 ? "Da loja — clique para ver como fica" : `#${m.id}`}
                    onClick={() => { set({ mount: m.id }); setMounted(true); }}>
                    <span className="nome">{m.name}</span>
                    {m.mode === 1 && <span className="tag">loja</span>}
                  </li>
                ))}
                {data.mounts.length === 0 && <li className="vazio">nenhuma montaria</li>}
              </ul>
            )}
            {aba === "wings" && attachedList(data.wings, outfit.wings, "wings")}
            {aba === "aura" && attachedList(data.auras, outfit.aura, "aura")}
            {aba === "effect" && attachedList(data.effects, outfit.effect, "effect")}
            {aba === "shader" && (
              <ul className="of-list" data-testid="outfit-list-shader">
                <li className={outfit.shader === "" ? "selected" : ""} onClick={() => set({ shader: "" })}><span className="nome">Nenhum</span></li>
                {data.shaders.filter((e) => match(e.name)).map((e) => (
                  <li key={e.id} className={outfit.shader === e.name ? "selected" : ""} onClick={() => set({ shader: e.name })}><span className="nome">{e.name}</span></li>
                ))}
                {data.shaders.length === 0 && <li className="vazio">nenhum disponivel</li>}
              </ul>
            )}
          </div>
        </div>

        <footer className="of-foot">
          {soProva && <span className="of-prova" data-testid="outfit-prova">prova: voce ainda nao tem {naoTem.join(", ")}</span>}
          <button type="button" onClick={() => session.closeOutfitWindow()}>Cancelar</button>
          <button type="button" className="btn-ok" data-testid="outfit-ok" disabled={soProva} title={soProva ? "so' da' para vestir o que voce tem" : ""}
            onClick={() => session.changeOutfit(outfit, mounted && outfit.mount !== 0)}>OK</button>
        </footer>
      </section>
    </div>
  );
}
