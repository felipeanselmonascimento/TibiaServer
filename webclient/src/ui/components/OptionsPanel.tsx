import { Icon } from "../shell/icons";
import "./MorePanels.css";

/**
 * Opcoes do jogador guardadas no proprio browser (nada vai para o servidor).
 *
 * Por enquanto so' a LUZ: no Tibia a tela escurece por dois motivos — o ciclo
 * dia/noite do mundo (o servidor manda o nivel de luz) e o andar, porque abaixo
 * do nivel do mar o client joga a luz do mundo fora e trata caverna como noite
 * fechada. O piso de luz ambiente (o `minimumAmbientLight` do OTClient) vale por
 * cima dos dois, entao "sempre claro" tambem clareia caverna.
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

export function OptionsPanel({ ambient, onAmbient }: { ambient: AmbientPreset; onAmbient(id: AmbientPreset): void }) {
  const atual = AMBIENT_PRESETS.find((p) => p.id === ambient) ?? AMBIENT_PRESETS[0];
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
    </section>
  );
}
