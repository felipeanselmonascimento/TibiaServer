import { describe, expect, it } from "vitest";
import { InputMessage } from "@/core/protocol/InputMessage";
import { encodeQuickLootBlackWhitelist } from "@/core/protocol/ClientMessages";
import { LOOT_SKIP_PREFIX, LootFilter, type KeyValueStore } from "@/core/game/LootFilter";

function memStore(): KeyValueStore & { data: Map<string, string> } {
  const data = new Map<string, string>();
  return { data, getItem: (k) => data.get(k) ?? null, setItem: (k, v) => { data.set(k, v); } };
}

describe("filtro de loot (0x91 QuickLootBlackWhitelist)", () => {
  it("pacote como o parseQuickLootBlackWhitelist le: filtro u8, n u16, ids u16", () => {
    const m = new InputMessage(encodeQuickLootBlackWhitelist(0, [3031, 3492, 238]));
    expect(m.getU8()).toBe(0x91);
    expect(m.getU8()).toBe(0);
    expect(m.getU16()).toBe(3);
    expect([m.getU16(), m.getU16(), m.getU16()]).toEqual([3031, 3492, 238]);
  });

  it("lista vazia = 'pega tudo' (modo skipped sem ids)", () => {
    expect([...encodeQuickLootBlackWhitelist(0, [])]).toEqual([0x91, 0, 0, 0]);
  });

  it("persiste por personagem, ordenada, e avisa a cada mudanca", () => {
    const store = memStore();
    const f = new LootFilter(store);
    let avisos = 0;
    f.onChange = () => { avisos++; };
    f.load("Sorcerer 2");
    expect(f.size).toBe(0);
    expect(f.toggle(3492)).toBe(true);
    f.add(238);
    f.add(238); // repetido nao conta
    expect(f.list()).toEqual([238, 3492]);
    expect(avisos).toBe(2);
    expect(store.data.get(LOOT_SKIP_PREFIX + "sorcerer 2")).toBe("[238,3492]");

    // outro personagem nao ve a lista; voltar ao primeiro recarrega
    f.load("Knight 3");
    expect(f.size).toBe(0);
    f.load("sorcerer 2");
    expect(f.has(3492)).toBe(true);

    expect(f.toggle(3492)).toBe(false);
    f.clear();
    expect(f.size).toBe(0);
    expect(store.data.get(LOOT_SKIP_PREFIX + "sorcerer 2")).toBe("[]");
  });

  it("lista corrompida no storage comeca vazia em vez de quebrar", () => {
    const store = memStore();
    store.setItem(LOOT_SKIP_PREFIX + "x", "{nao e' lista");
    const f = new LootFilter(store);
    f.load("X");
    expect(f.size).toBe(0);
  });
});
