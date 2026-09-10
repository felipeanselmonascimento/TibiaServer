import { describe, it, expect } from "vitest";
import { Container, containerPages } from "@/core/game/Container";
import { Item } from "@/core/game/Thing";
import { ThingType, ThingCategory } from "@/core/assets/ThingTypes";
import { Chat } from "@/core/game/Chat";
import { MessageMode } from "@/core/protocol/GameParser";

const type = (id: number) => new ThingType(id, ThingCategory.Item, {}, [[2, 1, 1, 1, 1, 1, [1], 0, 0, 0, 0, 0]], `item${id}`);
const item = (id: number) => new Item(type(id));

describe("Container", () => {
  it("add/update/remove mantem slots e posicoes virtuais", () => {
    const c = new Container(3, 8, "backpack", item(2854), false, true, false, 2, 0);
    c.addItems([item(1), item(2)]);
    expect(c.items[1]!.position).toEqual({ x: 0xffff, y: 0x43, z: 1 });
    c.onAddItem(item(9), 0); // novo item entra no slot 0, empurra os outros
    expect(c.items.map((i) => i.id)).toEqual([9, 1, 2]);
    expect(c.size).toBe(3);
    c.onUpdateItem(1, item(7));
    expect(c.items[1]!.id).toBe(7);
    c.onRemoveItem(0, null);
    expect(c.items.map((i) => i.id)).toEqual([7, 2]);
    expect(c.items[0]!.stackPos).toBe(0);
  });

  it("container cheio: add empurra o ultimo para fora (e o lastItem do remove volta)", () => {
    const c = new Container(0, 2, "bag", item(2853), false, true, false, 0, 0);
    c.addItems([item(1), item(2)]);
    c.onAddItem(item(3), 0);
    expect(c.items.map((i) => i.id)).toEqual([3, 1]);
    c.onRemoveItem(0, item(2));
    expect(c.items.map((i) => i.id)).toEqual([1, 2]);
  });
});

describe("paginas do container (loot pouch/store inbox)", () => {
  /** como o Canary manda a loot pouch: 32 por pagina, `size` = total guardado */
  const pouch = (size: number, firstIndex: number) => {
    const c = new Container(2, 32, "loot pouch", item(23721), false, true, true, size, firstIndex);
    c.addItems(Array.from({ length: Math.min(32, size - firstIndex) }, (_, i) => item(3031 + i)));
    return c;
  };

  it("bolsa cheia de uma pagina so' nao mostra paginacao", () => {
    expect(containerPages(pouch(32, 0))).toEqual({ page: 0, pages: 1, total: 32 });
  });

  it("100 itens viram 4 paginas, e o firstIndex diz em qual estamos", () => {
    expect(containerPages(pouch(100, 0))).toMatchObject({ page: 0, pages: 4, total: 100 });
    expect(containerPages(pouch(100, 32))).toMatchObject({ page: 1, pages: 4 });
    expect(containerPages(pouch(100, 96))).toMatchObject({ page: 3, pages: 4 });
  });

  it("mochila comum (sem paginacao) fica com uma pagina, mesmo com muitos itens", () => {
    const c = new Container(0, 20, "backpack", item(2854), false, true, false, 20, 0);
    c.addItems(Array.from({ length: 20 }, () => item(1)));
    expect(containerPages(c)).toEqual({ page: 0, pages: 1, total: 20 });
  });

  it("bolsa vazia nao quebra a conta", () => {
    expect(containerPages(pouch(0, 0))).toEqual({ page: 0, pages: 1, total: 0 });
  });
});

describe("Chat", () => {
  it("roteia falas e mensagens para as abas certas", () => {
    const chat = new Chat();
    chat.addTalk(MessageMode.Say, "Bob", 10, "oi", 0, 0);
    chat.addTalk(MessageMode.PrivateFrom, "Ana", 5, "psiu", 0, 0);
    chat.openChannel(3, "Trade");
    chat.addTalk(MessageMode.Channel, "Carl", 1, "vendo", 3, 0);
    expect(chat.tab("default")!.lines.map((l) => l.text)).toEqual(["Bob [10]: oi"]);
    expect(chat.tab("pv:ana")!.lines[0]!.text).toBe("Ana [5]: psiu");
    expect(chat.tab("pv:ana")!.unread).toBe(1);
    expect(chat.tab("ch:3")!.lines[0]!.text).toBe("Carl [1]: vendo");
    expect(chat.addMessage(MessageMode.Status, "Sorry, not possible.", 0)).toBe("status");
    expect(chat.addMessage(MessageMode.Loot, "Loot of a rat: nothing", 0)).toBe("log");
    expect(chat.tab("server")!.lines.length).toBe(2);
    chat.closeChannel(3);
    expect(chat.tab("ch:3")).toBeUndefined();
    expect(chat.activeTabId).toBe("default");
  });
});
