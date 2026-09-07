import { useEffect, useMemo, useRef, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { OUTFIT_COLORS, OUTFIT_COLOR_COLUMNS, type AttachedChoice, type Outfit, type OutfitWindowData } from "@/core/game/Outfit";
import { Direction } from "@/core/game/Position";
import { OutfitPainter, OUTFIT_PREVIEW_SIZE } from "@/render/canvas/OutfitPainter";
import { outfitColorCss } from "@/render/outfitColor";

type Part = "head" | "body" | "legs" | "feet";
type Tab = "outfit" | "mount" | "wings" | "aura" | "effect" | "shader";

const PARTS: Array<[Part, string]> = [["head", "Cabeca"], ["body", "Corpo"], ["legs", "Pernas"], ["feet", "Pes"]];
const PREVIEW_SCALE = 2;

/**
 * Preview animado do outfit (canvas 2D, sem Pixi). Redesenha por rAF enquanto
 * alguma folha carrega ou a pose anima; `walking` cicla o grupo Moving.
 */
export function OutfitPreview({ scene, outfit, mounted, walking, direction }: { scene: MapScene; outfit: Outfit; mounted: boolean; walking: boolean; direction: number }) {
  const canvas = useRef<HTMLCanvasElement>(null);
  const painter = useMemo(() => new OutfitPainter(scene.things, scene.sheets, scene.sheetUrl), [scene]);
  useEffect(() => {
    const ctx = canvas.current?.getContext("2d");
    if (!ctx) return;
    ctx.imageSmoothingEnabled = false;
    let raf = 0;
    const frame = () => {
      painter.paint(ctx, outfit, { direction, walking, mounted }, Date.now());
      raf = requestAnimationFrame(frame);
    };
    raf = requestAnimationFrame(frame);
    return () => cancelAnimationFrame(raf);
  }, [painter, outfit, mounted, walking, direction]);
  return <canvas ref={canvas} className="outfit-preview" width={OUTFIT_PREVIEW_SIZE} height={OUTFIT_PREVIEW_SIZE} style={{ width: OUTFIT_PREVIEW_SIZE * PREVIEW_SCALE, height: OUTFIT_PREVIEW_SIZE * PREVIEW_SCALE }} data-testid="outfit-preview" />;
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

  const choice = data.outfits.find((o) => o.id === outfit.lookType);
  const canAddon = (bit: number) => !!choice && (choice.addons & bit) !== 0;
  const set = (patch: Partial<Outfit>) => setOutfit((o) => ({ ...o, ...patch }));
  const pickOutfit = (id: number, addons: number) => set({ lookType: id, addons: outfit.addons & addons });
  const q = filter.trim().toLowerCase();
  const match = (name: string) => !q || name.toLowerCase().includes(q);

  const attachedList = (list: AttachedChoice[], value: number, field: "wings" | "aura" | "effect") => (
    <ul className="outfit-list" data-testid={`outfit-list-${field}`}>
      <li className={value === 0 ? "selected" : ""} onClick={() => set({ [field]: 0 })}>Nenhum</li>
      {list.filter((e) => match(e.name)).map((e) => (
        <li key={e.id} className={value === e.id ? "selected" : ""} onClick={() => set({ [field]: e.id })}>{e.name}</li>
      ))}
      {list.length === 0 && <li className="muted">nenhum disponivel</li>}
    </ul>
  );

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.closeOutfitWindow(); }}>
      <section className="panel-box outfit-window" data-testid="outfit-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span>Outfit</span>
          <span className="spacer" />
          <button type="button" title="Fechar" onClick={() => session.closeOutfitWindow()}>×</button>
        </header>
        <div className="outfit-body">
          <div className="outfit-left">
            <div className="outfit-preview-box">
              <OutfitPreview scene={scene} outfit={outfit} mounted={mounted} walking={walking} direction={direction} />
            </div>
            <div className="outfit-preview-tools">
              <button type="button" title="Girar" onClick={() => setDirection((d) => (d + 1) % 4)}>↻</button>
              <label><input type="checkbox" checked={walking} onChange={(e) => setWalking(e.target.checked)} /> Andar</label>
            </div>
            <div className="outfit-name" data-testid="outfit-name">{choice?.name ?? `#${outfit.lookType}`}</div>
            <div className="outfit-parts">
              {PARTS.map(([p, label]) => (
                <button key={p} type="button" className={part === p ? "on" : ""} onClick={() => setPart(p)}>{label}</button>
              ))}
            </div>
            <div className="outfit-colors" data-testid="outfit-colors" style={{ gridTemplateColumns: `repeat(${OUTFIT_COLOR_COLUMNS}, 14px)` }}>
              {Array.from({ length: OUTFIT_COLORS }, (_, c) => (
                <button key={c} type="button" className={outfit[part] === c ? "on" : ""} style={{ background: outfitColorCss(c) }} title={`${c}`} onClick={() => set({ [part]: c })} />
              ))}
            </div>
            <div className="outfit-addons">
              <label><input type="checkbox" disabled={!canAddon(1)} checked={(outfit.addons & 1) !== 0} onChange={(e) => set({ addons: e.target.checked ? outfit.addons | 1 : outfit.addons & ~1 })} /> Addon 1</label>
              <label><input type="checkbox" disabled={!canAddon(2)} checked={(outfit.addons & 2) !== 0} onChange={(e) => set({ addons: e.target.checked ? outfit.addons | 2 : outfit.addons & ~2 })} /> Addon 2</label>
              <label><input type="checkbox" disabled={data.mounts.length === 0 || outfit.mount === 0} checked={mounted} onChange={(e) => setMounted(e.target.checked)} /> Montado</label>
            </div>
          </div>
          <div className="outfit-right">
            <div className="outfit-tabs">
              {(["outfit", "mount", "wings", "aura", "effect", "shader"] as Tab[]).map((t) => (
                <button key={t} type="button" className={tab === t ? "on" : ""} onClick={() => { setTab(t); setFilter(""); }}>
                  {{ outfit: "Outfits", mount: "Montarias", wings: "Asas", aura: "Auras", effect: "Efeitos", shader: "Shaders" }[t]}
                </button>
              ))}
            </div>
            <input className="outfit-filter" placeholder="filtrar..." value={filter} onChange={(e) => setFilter(e.target.value)} />
            {tab === "outfit" && (
              <ul className="outfit-list" data-testid="outfit-list">
                {data.outfits.filter((o) => match(o.name)).map((o) => (
                  <li key={o.id} className={`${outfit.lookType === o.id ? "selected" : ""} ${o.mode === 1 ? "store" : ""}`} title={o.mode === 1 ? "Disponivel na loja" : `#${o.id}`}
                    onClick={() => o.mode !== 1 && pickOutfit(o.id, o.addons)}>
                    <span>{o.name}</span>
                    <span className="muted">{o.mode === 1 ? "loja" : o.addons === 3 ? "1+2" : o.addons === 2 ? "2" : o.addons === 1 ? "1" : ""}</span>
                  </li>
                ))}
              </ul>
            )}
            {tab === "mount" && (
              <ul className="outfit-list" data-testid="outfit-list-mount">
                <li className={outfit.mount === 0 ? "selected" : ""} onClick={() => { set({ mount: 0 }); setMounted(false); }}>Nenhuma</li>
                {data.mounts.filter((m) => match(m.name)).map((m) => (
                  <li key={m.id} className={`${outfit.mount === m.id ? "selected" : ""} ${m.mode === 1 ? "store" : ""}`} title={m.mode === 1 ? "Disponivel na loja" : `#${m.id}`}
                    onClick={() => { if (m.mode === 1) return; set({ mount: m.id }); setMounted(true); }}>
                    <span>{m.name}</span>
                    {m.mode === 1 && <span className="muted">loja</span>}
                  </li>
                ))}
                {data.mounts.length === 0 && <li className="muted">nenhuma montaria</li>}
              </ul>
            )}
            {tab === "wings" && attachedList(data.wings, outfit.wings, "wings")}
            {tab === "aura" && attachedList(data.auras, outfit.aura, "aura")}
            {tab === "effect" && attachedList(data.effects, outfit.effect, "effect")}
            {tab === "shader" && (
              <ul className="outfit-list" data-testid="outfit-list-shader">
                <li className={outfit.shader === "" ? "selected" : ""} onClick={() => set({ shader: "" })}>Nenhum</li>
                {data.shaders.filter((e) => match(e.name)).map((e) => (
                  <li key={e.id} className={outfit.shader === e.name ? "selected" : ""} onClick={() => set({ shader: e.name })}>{e.name}</li>
                ))}
                {data.shaders.length === 0 && <li className="muted">nenhum disponivel</li>}
              </ul>
            )}
          </div>
        </div>
        <footer className="outfit-footer">
          <button type="button" className="btn-ok" data-testid="outfit-ok" onClick={() => session.changeOutfit(outfit, mounted && outfit.mount !== 0)}>OK</button>
          <button type="button" onClick={() => session.closeOutfitWindow()}>Cancelar</button>
        </footer>
      </section>
    </div>
  );
}
