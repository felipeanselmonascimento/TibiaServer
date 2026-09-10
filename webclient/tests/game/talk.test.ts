import { describe, it, expect } from "vitest";
import { GameMap } from "@/core/game/GameMap";
import { Chat } from "@/core/game/Chat";
import { MessageMode } from "@/core/protocol/GameParser";
import { talkColor, talkDuration, talkHeader, talkOnMap, MIN_STATIC_TEXT_DURATION } from "@/core/game/Talk";

const pos = { x: 100, y: 100, z: 7 };

describe("fala na tela (balao)", () => {
  it("so' o que se fala em voz alta vira balao; privado e canal ficam so' no console", () => {
    for (const m of [MessageMode.Say, MessageMode.Whisper, MessageMode.Yell, MessageMode.Spell, MessageMode.BarkLow, MessageMode.Potion]) {
      expect(talkOnMap(m)).toBe(true);
    }
    for (const m of [MessageMode.PrivateFrom, MessageMode.Channel, MessageMode.Loot, MessageMode.Look]) {
      expect(talkOnMap(m)).toBe(false);
    }
  });

  it("cabecalho e cor por modo, como no client de PC", () => {
    expect(talkHeader("Trabsin", MessageMode.Say)).toBe("Trabsin says:");
    expect(talkHeader("Trabsin", MessageMode.Spell)).toBe("Trabsin casts:");
    expect(talkHeader("Trabsin", MessageMode.Yell)).toBe("Trabsin yells:");
    expect(talkHeader("Rat", MessageMode.BarkLow)).toBe(""); // monstro sai so' com o texto
    expect(talkColor(MessageMode.Say)).toBe(0xefef00);
    expect(talkColor(MessageMode.BarkLow)).toBe(0xfe6500);
    expect(talkColor(MessageMode.NpcFrom)).toBe(0x5ff7f7);
  });

  it("texto curto dura o minimo, texto longo cresce 60 ms por letra e grito dobra", () => {
    expect(talkDuration("oi", MessageMode.Say)).toBe(MIN_STATIC_TEXT_DURATION);
    expect(talkDuration("x".repeat(100), MessageMode.Say)).toBe(6000);
    expect(talkDuration("oi", MessageMode.Yell)).toBe(MIN_STATIC_TEXT_DURATION * 2);
  });

  it("falas seguidas do mesmo dono entram no MESMO balao; outro modo abre outro", () => {
    const map = new GameMap();
    map.addStaticText(pos, "Trabsin", MessageMode.Say, "Trabsin says:", 0xefef00, "oi", 3000);
    map.addStaticText(pos, "Trabsin", MessageMode.Say, "Trabsin says:", 0xefef00, "tudo bem?", 4000);
    expect(map.staticTexts.length).toBe(1);
    expect(map.staticTexts[0]!.compose()).toBe("Trabsin says:\noi\ntudo bem?");

    map.addStaticText(pos, "Trabsin", MessageMode.Spell, "Trabsin casts:", 0xefef00, "utani hur", 5000);
    expect(map.staticTexts.length).toBe(2);
  });

  it("cada linha morre na sua hora e o balao vazio some", () => {
    const map = new GameMap();
    map.addStaticText(pos, "Trabsin", MessageMode.Say, "Trabsin says:", 0xefef00, "oi", 3000);
    map.addStaticText(pos, "Trabsin", MessageMode.Say, "Trabsin says:", 0xefef00, "ainda aqui", 9000);
    map.expire(3000, () => 1, 1, 1);
    expect(map.staticTexts[0]!.compose()).toBe("Trabsin says:\nainda aqui");
    map.expire(9000, () => 1, 1, 1);
    expect(map.staticTexts.length).toBe(0);
  });

  it("o balao guarda no maximo 10 linhas", () => {
    const map = new GameMap();
    for (let i = 0; i < 14; i++) map.addStaticText(pos, "Trabsin", MessageMode.Say, "Trabsin says:", 0xefef00, `linha ${i}`, 99999);
    expect(map.staticTexts[0]!.messages.length).toBe(10);
    expect(map.staticTexts[0]!.messages[0]!.text).toBe("linha 4");
  });
});

describe("abas de Magias e NPCs", () => {
  it("magia sai da conversa e vai para a aba Magias", () => {
    const chat = new Chat();
    chat.addTalk(MessageMode.Spell, "Trabsin", 67, "utani gran hur", 0, 0);
    expect(chat.tab("default")!.lines.length).toBe(0);
    const spells = chat.tab("spells")!;
    expect(spells.name).toBe("Magias");
    expect(spells.lines[0]!.text).toBe("Trabsin [67]: utani gran hur");
  });

  it("os dois lados da conversa com NPC vao para a aba NPCs", () => {
    const chat = new Chat();
    chat.addTalk(MessageMode.NpcFrom, "Guide Edna", 0, "Ask me.", 0, 0);
    chat.addTalk(MessageMode.NpcTo, "Trabsin", 67, "hi", 0, 0);
    const npcs = chat.tab("npcs")!;
    expect(npcs.name).toBe("NPCs");
    expect(npcs.lines.map((l) => l.text)).toEqual(["Guide Edna: Ask me.", "Trabsin [67]: hi"]);
    expect(chat.tab("default")!.lines.length).toBe(0);
  });

  it("as abas novas nascem depois do Server Log e podem ser fechadas", () => {
    const chat = new Chat();
    chat.addTalk(MessageMode.Spell, "Trabsin", 67, "exura", 0, 0);
    chat.addTalk(MessageMode.NpcFrom, "Edna", 0, "oi", 0, 0);
    expect(chat.tabs.map((t) => t.id)).toEqual(["default", "server", "npcs", "spells"]);
    chat.closeTab("spells");
    expect(chat.tab("spells")).toBeUndefined();
  });

  it("fala normal continua na conversa", () => {
    const chat = new Chat();
    chat.addTalk(MessageMode.Say, "Amigo", 30, "bom dia", 0, 0);
    expect(chat.tab("default")!.lines[0]!.text).toBe("Amigo [30]: bom dia");
  });
});
