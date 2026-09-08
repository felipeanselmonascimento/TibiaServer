import { useEffect, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import "./VocationWindow.css";

/** a ordem e' a do client oficial (e a do RubinOT): Knight primeiro; id = base id da vocacao no servidor */
export const VOCATIONS = [
  { id: 4, key: "knight", name: "Knight" },
  { id: 1, key: "sorcerer", name: "Sorcerer" },
  { id: 2, key: "druid", name: "Druid" },
  { id: 3, key: "paladin", name: "Paladin" },
  { id: 9, key: "monk", name: "Monk" },
] as const;

const IMG = `${import.meta.env.BASE_URL}ui/vocation/`;
/** tabuleiro na medida do .otui do desktop: pergaminho 504x44 + 10 px + 5 cards de 179x359 */
const BOARD_W = 895, BOARD_H = 44 + 10 + 359;

// a arte entra no cache antes da janela aparecer (senao o primeiro paint sai em branco)
if (typeof Image !== "undefined") for (const v of VOCATIONS) for (const k of ["card_", "info_", "banner_", "button_"]) new Image().src = `${IMG}${k}${v.key}.png`;

/**
 * Escolha de vocacao da Newhaven (port do modules/game_vocationselection do client desktop,
 * opcode estendido 117). A ARTE FAZ QUASE TUDO: card, painel de spells/gear, estandarte e
 * botoes ja vem com o texto pintado; aqui so' se troca a imagem e se cuida do fluxo.
 *
 * Fluxo igual ao do RubinOT: "Select X" nao escolhe — acende o "Confirm" logo abaixo, e so'
 * ele manda a escolha. Evita virar Knight para sempre com um clique errado. Quem decide de
 * verdade e' o servidor (valida sem vocacao + na ilha); esta janela so' pergunta, e por isso
 * nao tem botao de fechar: o jogador esta' no altar e precisa escolher.
 */
export function VocationWindow({ session }: { session: GameSession }) {
  const [picked, setPicked] = useState<number | null>(null);
  const [hover, setHover] = useState<number | null>(null);
  const [scale, setScale] = useState(1);
  // tabuleiro de 895 px encolhe para caber em tela pequena (celular deitado)
  useEffect(() => {
    const fit = () => setScale(Math.min(1, (window.innerWidth - 24) / BOARD_W, (window.innerHeight - 24) / BOARD_H));
    fit();
    window.addEventListener("resize", fit);
    return () => window.removeEventListener("resize", fit);
  }, []);
  return (
    <div className="modal-backdrop vocation-backdrop">
      {/* a caixa de layout tem o tamanho JA' escalado: com o tabuleiro cru (895x413) maior que a
          tela, a trilha do grid crescia ate' ele e o centro ia parar fora da tela (celular deitado) */}
      <div className="voc-fit" style={{ width: Math.round(BOARD_W * scale), height: Math.round(BOARD_H * scale) }}>
      <div className="voc-board" data-testid="vocation-window" style={{ width: BOARD_W, height: BOARD_H, transform: `scale(${scale})` }}>
        <img className="voc-goal" src={`${IMG}goal_banner.png`} alt="Your goal: reach level 8 and head for the main continent." draggable={false} />
        <div className="voc-cards">
          {VOCATIONS.map((v) => {
            const chosen = picked === v.id;
            // no toque nao ha hover: o card escolhido tambem mostra o painel de spells/gear
            const showInfo = hover === v.id || chosen;
            return (
              <div
                key={v.id}
                className={`voc-card ${chosen ? "chosen" : ""}`}
                data-testid={`vocation-card-${v.key}`}
                onMouseEnter={() => setHover(v.id)}
                onMouseLeave={() => setHover((h) => (h === v.id ? null : h))}
              >
                <img className="voc-backdrop" src={`${IMG}card_${v.key}.png`} alt={v.name} draggable={false} />
                {showInfo && <img className="voc-info" src={`${IMG}info_${v.key}.png`} alt="" draggable={false} />}
                <img className="voc-banner" src={`${IMG}banner_${v.key}.png`} alt="" draggable={false} />
                <button
                  type="button"
                  className="voc-btn voc-select"
                  style={{ backgroundImage: `url(${IMG}button_${v.key}.png)` }}
                  title={`Select ${v.name}`}
                  aria-label={`Select ${v.name}`}
                  disabled={chosen}
                  data-testid={`vocation-select-${v.key}`}
                  onClick={() => setPicked(v.id)}
                />
                {chosen && (
                  <button
                    type="button"
                    className="voc-btn voc-confirm"
                    style={{ backgroundImage: `url(${IMG}button_confirm.png)` }}
                    title="Confirm"
                    aria-label={`Confirm ${v.name}`}
                    data-testid="vocation-confirm"
                    onClick={() => session.pickVocation(v.id)}
                  />
                )}
              </div>
            );
          })}
        </div>
      </div>
      </div>
    </div>
  );
}
