import { useEffect, useRef, useState, type ReactNode } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { NpcButtonId, type NpcButton } from "@/core/game/NpcChat";
import { Icon } from "../shell/icons";
import { OutfitPreview } from "./OutfitWindow";
import { Direction } from "@/core/game/Position";
import { useIsMobile } from "../shell/useMediaQuery";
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
 * Retrato do NPC centrado NA MARRA. Nao da' para centrar pela caixa: o quadro do
 * painter tem o tamanho da ARTE (32 ou 64) e varios outfits desenham o boneco num
 * canto dela — o Naji, por exemplo, e' arte de 64x64 com um bonequinho de 32 no
 * canto inferior-direito. Entao aqui se mede a TINTA (os pixels opacos do canvas)
 * uma vez, depois que o desenho sai completo, e desloca o canvas para o centro da
 * caixinha. Serve para qualquer outfit, pequeno ou grande.
 */
function NpcFace({ children }: { children: ReactNode }) {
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
          const k = Math.min(1, caixa.width / larguraTinta, caixa.height / alturaTinta);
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
      if (++tentativas < 180) raf = requestAnimationFrame(tick); // ainda carregando as folhas
    };
    raf = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(raf);
    // mede UMA vez por outfit: quem troca o NPC troca a `key` e remonta
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);
  return <div className="npc-face" ref={box}>{children}</div>;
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
        <NpcFace key={npc ? npc.outfit.lookType : "sem-npc"}>
          {npc ? <OutfitPreview scene={scene} outfit={npc.outfit} mounted={false} walking={false} direction={Direction.South} scale={1} />
            : <span className="npc-initial">{name.slice(0, 1).toUpperCase()}</span>}
        </NpcFace>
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
