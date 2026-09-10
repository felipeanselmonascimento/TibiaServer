import { MessageMode } from "../protocol/GameParser";
import { hasLootMarkup, parseLootText, stripLootMarkup, type LootPart } from "./LootText";

export type ChatLineKind = "say" | "whisper" | "yell" | "monster" | "npc" | "private" | "channel" | "info" | "status" | "loot" | "look" | "warning";

export interface ChatLine {
  kind: ChatLineKind;
  text: string;
  at: number;
  /** loot: a frase quebrada em pedacos, com o nome de cada item apontando o id */
  parts?: LootPart[];
}

export interface ChatTab {
  /** "default" | "server" | "ch:<id>" | "pv:<nome>" */
  id: string;
  name: string;
  channelId: number;
  receiver: string;
  lines: ChatLine[];
  unread: number;
}

export interface ChannelInfo { id: number; name: string }

const MAX_LINES = 300;

/** Abas e linhas do console; sem regra de rede (quem manda falar e' a sessao). */
export class Chat {
  readonly tabs: ChatTab[] = [
    { id: "default", name: "Default", channelId: 0, receiver: "", lines: [], unread: 0 },
    { id: "server", name: "Server Log", channelId: 0, receiver: "", lines: [], unread: 0 },
  ];
  activeTabId = "default";
  /** ultima lista de canais que o servidor mandou (0xAB) */
  channels: ChannelInfo[] = [];
  version = 0;

  get activeTab(): ChatTab { return this.tab(this.activeTabId) ?? this.tabs[0]!; }
  tab(id: string): ChatTab | undefined { return this.tabs.find((t) => t.id === id); }

  /**
   * Aba NOSSA (nao e' canal do servidor): Magias e NPCs, como no client de PC, que
   * tira a magia da conversa ("Nearby Chat") e poe num canal proprio, e abre a aba
   * NPCs na primeira fala de NPC. Nasce na primeira mensagem e da' para fechar.
   */
  private localTab(id: string, name: string): ChatTab {
    let tab = this.tab(id);
    if (!tab) {
      tab = { id, name, channelId: 0, receiver: "", lines: [], unread: 0 };
      // depois do Server Log, antes dos canais do servidor
      this.tabs.splice(2, 0, tab);
      this.version++;
    }
    return tab;
  }

  /** canal aberto pelo servidor (0xAC); so' vira a aba ativa se o jogador pediu (join) */
  openChannel(channelId: number, name: string, activate = false): ChatTab {
    const id = `ch:${channelId}`;
    let tab = this.tab(id);
    if (!tab) { tab = { id, name, channelId, receiver: "", lines: [], unread: 0 }; this.tabs.push(tab); }
    if (activate) this.activeTabId = id;
    this.version++;
    return tab;
  }

  openPrivate(name: string, activate = false): ChatTab {
    const id = `pv:${name.toLowerCase()}`;
    let tab = this.tab(id);
    if (!tab) { tab = { id, name, channelId: 0, receiver: name, lines: [], unread: 0 }; this.tabs.push(tab); }
    if (activate) this.activeTabId = id;
    this.version++;
    return tab;
  }

  closeTab(id: string): void {
    if (id === "default" || id === "server") return;
    const idx = this.tabs.findIndex((t) => t.id === id);
    if (idx < 0) return;
    this.tabs.splice(idx, 1);
    if (this.activeTabId === id) this.activeTabId = "default";
    this.version++;
  }

  closeChannel(channelId: number): void { this.closeTab(`ch:${channelId}`); }

  activate(id: string): void {
    const tab = this.tab(id);
    if (!tab) return;
    this.activeTabId = id;
    tab.unread = 0;
    this.version++;
  }

  push(tabId: string, kind: ChatLineKind, text: string, at: number): void {
    const tab = this.tab(tabId) ?? this.tabs[0]!;
    // `text` fica SEMPRE sem marcacao (e' o que sonda, busca e log leem); as partes
    // vao junto so' para a UI pintar o nome do item
    const parts = hasLootMarkup(text) ? parseLootText(text) : undefined;
    tab.lines.push(parts ? { kind, text: stripLootMarkup(text), at, parts } : { kind, text, at });
    if (tab.lines.length > MAX_LINES) tab.lines.shift();
    if (tab.id !== this.activeTabId) tab.unread++;
    this.version++;
  }

  /** fala de criatura (0xAA) roteada por modo */
  addTalk(mode: number, name: string, level: number, text: string, channelId: number, at: number): void {
    const who = level > 0 ? `${name} [${level}]` : name;
    switch (mode) {
      case MessageMode.Say: this.push("default", "say", `${who}: ${text}`, at); return;
      // magia tem canal proprio (SPELL_CHANNEL do client de PC): a conversa nao vira
      // uma parede de "exura vita" e da' para acompanhar o que os outros lancam
      case MessageMode.Spell: this.push(this.localTab("spells", "Magias").id, "say", `${who}: ${text}`, at); return;
      case MessageMode.Whisper: this.push("default", "whisper", `${who} whispers: ${text}`, at); return;
      case MessageMode.Yell: this.push("default", "yell", `${who} yells: ${text}`, at); return;
      case MessageMode.BarkLow: case MessageMode.BarkLoud: this.push("default", "monster", `${name}: ${text}`, at); return;
      // fala de NPC (dos dois lados) na aba NPCs, como o client de PC
      case MessageMode.NpcFrom: case MessageMode.NpcFromStartBlock:
        this.push(this.localTab("npcs", "NPCs").id, "npc", `${name}: ${text}`, at); return;
      case MessageMode.NpcTo:
        this.push(this.localTab("npcs", "NPCs").id, "say", `${who}: ${text}`, at); return;
      case MessageMode.Potion: this.push("default", "npc", `${name}: ${text}`, at); return;
      case MessageMode.PrivateFrom: case MessageMode.GamemasterPrivateFrom:
        this.openPrivate(name); this.push(`pv:${name.toLowerCase()}`, "private", `${who}: ${text}`, at); return;
      case MessageMode.PrivateTo: this.push(`pv:${name.toLowerCase()}`, "private", `${who}: ${text}`, at); return;
      case MessageMode.Channel: case MessageMode.ChannelHighlight: case MessageMode.ChannelManagement: case MessageMode.GamemasterChannel: {
        const tab = this.tab(`ch:${channelId}`);
        this.push(tab ? tab.id : "default", "channel", `${who}: ${text}`, at);
        return;
      }
      case MessageMode.GamemasterBroadcast: this.push("default", "warning", `${who}: ${text}`, at); return;
      default: this.push("default", "say", `${who}: ${text}`, at);
    }
  }

  /** mensagem do servidor (0xB4): default + server log; status/failure so' status */
  addMessage(mode: number, text: string, at: number): "status" | "log" {
    switch (mode) {
      case MessageMode.Status: case MessageMode.Failure:
        this.push("server", "status", text, at);
        return "status";
      case MessageMode.Look: case MessageMode.HotkeyUse: this.push("default", "look", text, at); break;
      case MessageMode.Loot: case MessageMode.Report: case MessageMode.Transaction: case MessageMode.Market:
        this.push("default", "loot", text, at); break;
      case MessageMode.Warning: case MessageMode.GameHighlight: case MessageMode.Attention:
        this.push("default", "warning", text, at); break;
      case MessageMode.Guild: case MessageMode.Party: case MessageMode.PartyManagement:
        this.push("default", "channel", text, at); break;
      default: this.push("default", "info", text, at);
    }
    this.push("server", "info", text, at);
    return "log";
  }
}
