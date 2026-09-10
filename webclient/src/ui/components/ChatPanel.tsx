import { useEffect, useRef, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import { LOOT_ITEM_COLOR } from "@/core/game/LootText";

/** Console com abas (Default, Server Log, canais, privados) e a linha de entrada. */
export function ChatPanel({ session, focusRequest, onFocusChange }: {
  session: GameSession;
  /** incrementa para focar a entrada (Enter no mapa) */
  focusRequest: number;
  onFocusChange(focused: boolean): void;
}) {
  const chat = session.chat;
  const [text, setText] = useState("");
  const [showChannels, setShowChannels] = useState(false);
  const input = useRef<HTMLInputElement>(null);
  const log = useRef<HTMLDivElement>(null);
  const tab = chat.activeTab;

  useEffect(() => { if (focusRequest > 0) input.current?.focus(); }, [focusRequest]);
  /** no celular nao ha' Enter a mao: o botao manda e devolve o foco (o teclado nao fecha) */
  const send = () => {
    if (text.trim()) session.say(text);
    setText("");
    input.current?.focus();
  };
  useEffect(() => { if (log.current) log.current.scrollTop = log.current.scrollHeight; }, [tab.lines.length, tab.id]);

  return (
    <section className="chat" data-testid="chat">
      <div className="chat-tabs">
        {chat.tabs.map((t) => (
          <button key={t.id} type="button" className={`chat-tab ${t.id === chat.activeTabId ? "active" : ""}`} onClick={() => { chat.activate(t.id); session.events.emit("changed"); }}>
            {t.name}{t.unread > 0 && <span className="badge">{t.unread}</span>}
            {t.id !== "default" && t.id !== "server" && <span className="close" onClick={(e) => { e.stopPropagation(); session.closeChatTab(t.id); }}>×</span>}
          </button>
        ))}
        <button type="button" className="chat-tab" title="Canais" onClick={() => { setShowChannels((v) => !v); session.requestChannels(); }}>+</button>
      </div>
      {showChannels && (
        <ul className="channel-list" data-testid="channel-list">
          {chat.channels.length === 0 && <li className="muted">carregando canais...</li>}
          {chat.channels.map((c) => (
            <li key={c.id}><button type="button" onClick={() => { session.joinChannel(c.id); setShowChannels(false); }}>{c.name}</button></li>
          ))}
        </ul>
      )}
      <div className="chat-log" ref={log} data-testid="chat-log">
        {tab.lines.map((l, i) => (
          <div key={i} className={`chat-line chat-${l.kind}`}>
            {/* loot: o nome de cada item sai destacado, o resto da frase na cor da linha */}
            {l.parts ? l.parts.map((p, j) => <span key={j} style={p.itemId > 0 ? { color: LOOT_ITEM_COLOR } : undefined}>{p.text}</span>) : l.text}
          </div>
        ))}
      </div>
      <div className="chat-entry">
        <input
          ref={input}
          className="chat-input"
          enterKeyHint="send"
          placeholder={tab.receiver ? `mensagem para ${tab.receiver}` : tab.channelId ? `falar em ${tab.name}` : "falar"}
          value={text}
          onChange={(e) => setText(e.target.value)}
          onFocus={() => onFocusChange(true)}
          onBlur={() => onFocusChange(false)}
          onKeyDown={(e) => {
            if (e.key === "Enter") send();
            if (e.key === "Escape") { setText(""); input.current?.blur(); }
          }}
        />
        {/* onMouseDown/onTouchStart segurados: sem isso o toque tira o foco do campo e o teclado fecha */}
        <button type="button" className="chat-send" data-testid="chat-send" title="Enviar" aria-label="Enviar"
          onMouseDown={(e) => e.preventDefault()} onTouchStart={(e) => e.preventDefault()} onClick={send}>
          <svg viewBox="0 0 16 16" width="16" height="16" aria-hidden="true"><path d="M1.5 14.5 15 8 1.5 1.5 3 7l7 1-7 1z" fill="currentColor" /></svg>
        </button>
      </div>
    </section>
  );
}
