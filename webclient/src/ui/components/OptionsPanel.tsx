import { Icon } from "../shell/icons";
import { MOUSE_PRESETS, type MousePreset } from "../input/mouseControls";
import "./MorePanels.css";

/**
 * Opcoes do jogador guardadas no proprio browser (nada vai para o servidor).
 *
 * LUZ: no Tibia a tela escurece por dois motivos — o ciclo dia/noite do mundo (o
 * servidor manda o nivel de luz) e o andar, porque abaixo do nivel do mar o client
 * joga a luz do mundo fora e trata caverna como noite fechada. O piso de luz ambiente
 * (o `minimumAmbientLight` do OTClient) vale por cima dos dois, entao "sempre claro"
 * tambem clareia caverna.
 *
 * MOUSE: o "Mouse Preset" da aba Controls do client de PC (Classic / Regular / Left
 * Smart-Click). As regras de cada combinacao estao em ui/input/mouseControls.ts; so'
 * aparece no desktop — o toque do celular tem a regra propria dele. O "Loot:" que fica ao
 * lado no client de PC nao veio: todo mundo nasce com a loot pouch.
 */
export const AMBIENT_PRESETS = [
  { id: "escuro", label: "Escuro", value: 0, hint: "como o Tibia: caverna e noite fechadas" },
  { id: "penumbra", label: "Penumbra", value: 0.6, hint: "escurece so' um pouco" },
  { id: "claro", label: "Sempre claro", value: 1, hint: "sem escuridao nenhuma" },
] as const;

export type AmbientPreset = (typeof AMBIENT_PRESETS)[number]["id"];

/** id salvo -> piso de luz; qualquer coisa estranha volta para o padrao do Tibia */
export function ambientValue(id: string | null): number {
  return AMBIENT_PRESETS.find((p) => p.id === id)?.value ?? 0;
}

export interface MouseOptions {
  preset: MousePreset;
  onPreset(id: MousePreset): void;
}

/** rotulos curtos para os botoes (o nome inteiro do client de PC fica no title) */
const PRESET_SHORT: Record<MousePreset, string> = { classic: "Classic", regular: "Regular", smart: "Smart-Click" };

export function OptionsPanel({ ambient, onAmbient, mouse }: { ambient: AmbientPreset; onAmbient(id: AmbientPreset): void; mouse?: MouseOptions | undefined }) {
  const atual = AMBIENT_PRESETS.find((p) => p.id === ambient) ?? AMBIENT_PRESETS[0];
  const preset = mouse ? (MOUSE_PRESETS.find((p) => p.id === mouse.preset) ?? MOUSE_PRESETS[0]!) : null;
  return (
    <section className="panel-box options" data-testid="options">
      <header><Icon name="settings" size={13} />Opções</header>
      <div className="opt-bloco">
        <span className="mp-sub">Luz do mapa</span>
        <div className="seg" data-testid="options-ambient" role="radiogroup" aria-label="Luz do mapa">
          {AMBIENT_PRESETS.map((p) => (
            <button key={p.id} type="button" role="radio" aria-checked={p.id === ambient} className={p.id === ambient ? "on" : ""}
              title={p.hint} data-testid={`ambient-${p.id}`} onClick={() => onAmbient(p.id)}>{p.label}</button>
          ))}
        </div>
        <p className="opt-hint">{atual.hint}</p>
      </div>
      {mouse && preset && (
        <div className="opt-bloco" data-testid="options-mouse">
          <span className="mp-sub">Mouse Preset</span>
          <div className="seg" data-testid="options-mouse-preset" role="radiogroup" aria-label="Mouse Preset">
            {MOUSE_PRESETS.map((p) => (
              <button key={p.id} type="button" role="radio" aria-checked={p.id === mouse.preset} className={p.id === mouse.preset ? "on" : ""}
                title={p.label} data-testid={`mouse-${p.id}`} onClick={() => mouse.onPreset(p.id)}>{PRESET_SHORT[p.id]}</button>
            ))}
          </div>
          <ul className="opt-hint opt-lista" data-testid="options-mouse-hint">
            {preset.hint.map((h) => <li key={h}>{h}</li>)}
          </ul>
        </div>
      )}
    </section>
  );
}
