import { useEffect, useRef, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";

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
      {session.npcButtons.length > 0 && (
        <div className="npc-buttons" data-testid="npc-buttons">
          {session.npcButtons.map((b) => <button key={b.id} type="button" onClick={() => session.talkToNpc(b.text)}>{b.text}</button>)}
        </div>
      )}
      <div className="chat-log" ref={log} data-testid="chat-log">
        {tab.lines.map((l, i) => <div key={i} className={`chat-line chat-${l.kind}`}>{l.text}</div>)}
      </div>
      <input
        ref={input}
        className="chat-input"
        placeholder={tab.receiver ? `mensagem para ${tab.receiver}` : tab.channelId ? `falar em ${tab.name}` : "falar (Enter)"}
        value={text}
        onChange={(e) => setText(e.target.value)}
        onFocus={() => onFocusChange(true)}
        onBlur={() => onFocusChange(false)}
        onKeyDown={(e) => {
          if (e.key === "Enter") { session.say(text); setText(""); }
          if (e.key === "Escape") { setText(""); input.current?.blur(); }
        }}
      />
    </section>
  );
}
