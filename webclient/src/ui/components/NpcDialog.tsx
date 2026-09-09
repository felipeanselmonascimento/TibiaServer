import { useEffect, useRef, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { NpcButtonId, type NpcButton } from "@/core/game/NpcChat";
import { Icon, type IconName } from "../shell/icons";
import { OutfitPreview } from "./OutfitWindow";
import { Direction } from "@/core/game/Position";
import "./NpcDialog.css";

/** icone e rotulo curto por botao do servidor (BUTTON do npc_dialog.lua) */
const CHIP: Record<number, { icon: IconName; label?: string }> = {
  [NpcButtonId.Trade]: { icon: "store", label: "Negociar" },
  [NpcButtonId.TradePotion]: { icon: "flask", label: "Poções" },
  [NpcButtonId.TradeEquipment]: { icon: "shield", label: "Equipamento" },
  [NpcButtonId.Sail]: { icon: "route", label: "Viajar" },
  [NpcButtonId.DepositAll]: { icon: "coin", label: "Depositar tudo" },
  [NpcButtonId.Withdraw]: { icon: "coin", label: "Sacar" },
  [NpcButtonId.Balance]: { icon: "coin", label: "Saldo" },
  [NpcButtonId.Yes]: { icon: "check", label: "Sim" },
  [NpcButtonId.No]: { icon: "x", label: "Não" },
  [NpcButtonId.Bye]: { icon: "logout", label: "Tchau" },
  [NpcButtonId.AdventurerStone]: { icon: "quest", label: "Adventurer stone" },
};

function Chip({ button, onClick }: { button: NpcButton; onClick(): void }) {
  const chip = CHIP[button.id];
  return (
    <button type="button" className={`npc-chip${button.id === NpcButtonId.Bye ? " bye" : ""}`} onClick={onClick} title={button.text}>
      {chip && <Icon name={chip.icon} size={13} />}
      {chip?.label ?? button.text}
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
        <div className="npc-face">
          {npc ? <OutfitPreview scene={scene} outfit={npc.outfit} mounted={false} walking={false} direction={Direction.South} />
            : <span className="npc-initial">{name.slice(0, 1).toUpperCase()}</span>}
        </div>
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
            {l.text}
          </div>
        ))}
      </div>
      {chat.buttons.length > 0 && (
        <div className="npc-chips" data-testid="npc-buttons">
          {chat.buttons.map((b) => <Chip key={b.id} button={b} onClick={() => session.npcButton(b)} />)}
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
