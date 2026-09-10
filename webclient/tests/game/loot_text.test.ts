import { describe, it, expect } from "vitest";
import { parseLootText, stripLootMarkup, hasLootMarkup, LOOT_ITEM_COLOR } from "@/core/game/LootText";
import { Chat } from "@/core/game/Chat";
import { ScreenMessages } from "@/core/game/ScreenMessages";
import { MessageMode } from "@/core/protocol/GameParser";

/** exatamente o que o Canary manda (Container::getContentDescription) */
const LOOT = "Loot of an adept of the cult: {3031|a gold coin}, {11492|a rope belt}.";

describe("mensagem de loot", () => {
  it("a frase perde as chaves e os ids, e cada item vira um pedaco com o id", () => {
    expect(stripLootMarkup(LOOT)).toBe("Loot of an adept of the cult: a gold coin, a rope belt.");
    expect(parseLootText(LOOT)).toEqual([
      { text: "Loot of an adept of the cult: ", itemId: 0 },
      { text: "a gold coin", itemId: 3031 },
      { text: ", ", itemId: 0 },
      { text: "a rope belt", itemId: 11492 },
      { text: ".", itemId: 0 },
    ]);
  });

  it("palavra-chave de NPC entre chaves NAO e' item e fica intacta", () => {
    const npc = "Ask me about a {mission} or the {city}.";
    expect(hasLootMarkup(npc)).toBe(false);
    expect(stripLootMarkup(npc)).toBe(npc);
  });

  it("mensagem sem loot passa inteira", () => {
    expect(hasLootMarkup("You see a rope belt.")).toBe(false);
    expect(parseLootText("You see a rope belt.")).toEqual([{ text: "You see a rope belt.", itemId: 0 }]);
  });

  it("loot vazio (nothing) e um item so' tambem saem certos", () => {
    expect(stripLootMarkup("Loot of a rat: nothing.")).toBe("Loot of a rat: nothing.");
    expect(parseLootText("Loot of a rat: {3031|3 gold coins}.")).toEqual([
      { text: "Loot of a rat: ", itemId: 0 },
      { text: "3 gold coins", itemId: 3031 },
      { text: ".", itemId: 0 },
    ]);
  });

  it("no console a linha guarda o texto limpo e as partes para pintar", () => {
    const chat = new Chat();
    chat.addMessage(MessageMode.Loot, LOOT, 0);
    const line = chat.tab("default")!.lines[0]!;
    expect(line.text).toBe("Loot of an adept of the cult: a gold coin, a rope belt.");
    expect(line.parts!.filter((p) => p.itemId > 0).map((p) => p.text)).toEqual(["a gold coin", "a rope belt"]);
  });

  it("na tela a frase fica na cor do modo e o nome do item destacado", () => {
    const screen = new ScreenMessages();
    expect(screen.display(MessageMode.Loot, LOOT, 0)).toBe(true);
    const spans = screen.active(0)[0]!.spans;
    expect(spans.map((s) => s.text).join("")).toBe("Loot of an adept of the cult: a gold coin, a rope belt.");
    expect(spans.find((s) => s.text === "a gold coin")!.color).toBe(LOOT_ITEM_COLOR);
    expect(spans[0]!.color).not.toBe(LOOT_ITEM_COLOR);
  });
});
