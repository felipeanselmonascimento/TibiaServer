import { useEffect, useRef, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { NpcButtonId, partesDaFala, type NpcButton } from "@/core/game/NpcChat";
import { Icon } from "../shell/icons";
import { OutfitPreview } from "./OutfitWindow";
import { Direction } from "@/core/game/Position";
import { useIsMobile } from "../shell/useMediaQuery";
import { InkFit } from "./InkFit";
import "./NpcDialog.css";

/**
 * Arte DOS BOTOES do client: `data/images/game/npcicons/icons-npcdialog.png`
 * (455x70 = 13 icones de 35 px; a linha de baixo e' o estado pressionado). O X de
 * cada icone e o texto sao os do QUICK_BUTTONS do mods/game_npcdialog — nada
 * inventado aqui: a palavra que aparece e' a que o servidor mandou no 0x1C, que e'
 * a mesma que o clique fala.
 */
const SHEET = `${import.meta.env.BASE_URL}ui/npc/icons-npcdialog.png`;
const CLIP: Record<number, number> = {
  [NpcButtonId.Yes]: 0,
  [NpcButtonId.No]: 35,
  [NpcButtonId.Bye]: 70,
  [NpcButtonId.Trade]: 105,
  [NpcButtonId.TradePotion]: 140,
  [NpcButtonId.TradeEquipment]: 175,
  [NpcButtonId.Withdraw]: 210,
  [NpcButtonId.DepositAll]: 245,
  [NpcButtonId.Balance]: 280,
  [NpcButtonId.Sail]: 315,
  [NpcButtonId.AdventurerStone]: 420,
};

/**
 * Icone de 35 px na folha. No desktop ele sai a 20 (cabe ao lado da palavra); no
 * celular o botao e' SO' o icone, entao vale desenhar no tamanho NATIVO — 35 e' o
 * unico tamanho sem reamostrar pixel art, e a 20 dentro de uma bolinha de 40 ele
 * virava um borrao escuro. Ao encolher, a POSICAO do recorte encolhe junto.
 */
const ICON = 35;
const SHEET_W = 455;
const SHEET_H = 70;

function Chip({ button, onClick, draw }: { button: NpcButton; onClick(): void; draw: number }) {
  const clip = CLIP[button.id];
  const K = draw / ICON;
  return (
    <button type="button" className={`npc-chip${button.id === NpcButtonId.Bye ? " bye" : ""}${clip === undefined ? " no-ico" : ""}`}
      onClick={onClick} title={button.text} aria-label={button.text}>
      {clip !== undefined && (
        <i
          className="npc-chip-ico"
          style={{
            backgroundImage: `url(${SHEET})`,
            backgroundSize: `${SHEET_W * K}px ${SHEET_H * K}px`,
            backgroundPosition: `-${clip * K}px 0`,
            width: draw, height: draw, flexBasis: draw,
            ["--npc-ico-y" as string]: `${ICON * K}px`,
          }}
        />
      )}
      {button.text}
    </button>
  );
}


/**
 * Janela de conversa com NPC. O 0x1C manda os botoes (o texto de cada um e' a
 * palavra que o NPC entende) e e' ele quem abre e fecha a janela; a fala do NPC
 * so' vira balao. Digitar aqui fala no canal do NPC (TALKTYPE_PRIVATE_PN).
 */
export function NpcDialog({ session, scene, onFocusChange }: {
  session: GameSession;
  scene: MapScene;
  onFocusChange(focused: boolean): void;
}) {
  const chat = session.npcChat;
  // celular: botao so' de icone, entao ele sai no tamanho nativo da folha (35)
  const draw = useIsMobile() ? 35 : 20;
  const [text, setText] = useState("");
  const log = useRef<HTMLDivElement>(null);
  const npc = chat.npcIds.map((id) => session.map.getCreatureById(id)).find((c) => c);
  useEffect(() => { if (log.current) log.current.scrollTop = log.current.scrollHeight; }, [chat.version]);

  const send = () => {
    const value = text.trim();
    if (!value) return;
    setText("");
    session.talkToNpc(value);
  };
  const name = npc?.name || chat.npcName || "NPC";

  return (
    <section className="npc-dialog" data-testid="npc-dialog" onMouseDown={(e) => e.stopPropagation()}>
      <header>
        <InkFit className="npc-face" key={npc ? npc.outfit.lookType : "sem-npc"}>
          {npc ? <OutfitPreview scene={scene} outfit={npc.outfit} mounted={false} walking={false} direction={Direction.South} scale={1} />
            : <span className="npc-initial">{name.slice(0, 1).toUpperCase()}</span>}
        </InkFit>
        <div className="npc-head">
          <div className="npc-name">{name}</div>
          <div className="npc-sub">conversa</div>
        </div>
        <button type="button" className="npc-close" aria-label="encerrar conversa" data-testid="npc-close" onClick={() => session.closeNpcChat()}>
          <Icon name="x" size={16} />
        </button>
      </header>
      <div className="npc-log" ref={log} data-testid="npc-log">
        {chat.lines.length === 0 && <div className="npc-log-empty">Diga algo ou use uma das respostas abaixo.</div>}
        {chat.lines.map((l, i) => (
          <div key={i} className={`npc-bubble from-${l.who}`}>
            <span className="who">{l.who === "npc" ? l.name : "Você"}</span>
            {l.who === "npc"
              ? partesDaFala(l.text).map((p, j) => (p.chave
                ? <button type="button" key={j} className="npc-key" title={`falar "${p.texto}"`} onClick={() => session.talkToNpc(p.texto)}>{p.texto}</button>
                : <span key={j}>{p.texto}</span>))
              : l.text}
          </div>
        ))}
      </div>
      {chat.buttons.length > 0 && (
        <div className="npc-chips" data-testid="npc-buttons">
          {chat.buttons.map((b) => <Chip key={b.id} button={b} draw={draw} onClick={() => session.npcButton(b)} />)}
        </div>
      )}
      <div className="npc-ask">
        <input
          value={text}
          placeholder={`falar com ${name}...`}
          data-testid="npc-input"
          onFocus={() => onFocusChange(true)}
          onBlur={() => onFocusChange(false)}
          onChange={(e) => setText(e.target.value)}
          onKeyDown={(e) => { e.stopPropagation(); if (e.key === "Enter") send(); if (e.key === "Escape") e.currentTarget.blur(); }}
        />
        <button type="button" onClick={send} aria-label="enviar"><Icon name="send" size={15} /></button>
      </div>
    </section>
  );
}
