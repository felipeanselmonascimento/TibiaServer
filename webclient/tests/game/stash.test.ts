import { describe, it, expect } from "vitest";
import { OutputMessage } from "@/core/protocol/OutputMessage";
import { GameParser } from "@/core/protocol/GameParser";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { Stash } from "@/core/game/Stash";
import { encodeStashStow, encodeStashWithdraw } from "@/core/protocol/ClientMessages";

const things = new ThingTypes({ version: "t", objects: [], outfits: [], effects: [], missiles: [] });

describe("supply stash: 0x29 lista e 0x28 acoes", () => {
  it("parseia u16 n + n x (u16 id, u32 count) e abre a janela; o pacote seguinte continua sendo lido", () => {
    const stash = new Stash();
    let deaths = 0;
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things, now: () => 0, otcr: true, events: {
      onSupplyStash: (entries) => stash.set(entries), onDeath: () => { deaths++; },
    } });
    const m = new OutputMessage(64);
    m.addU8(0x29).addU16(2).addU16(3031).addU32(150000).addU16(3035).addU32(7);
    m.addU8(0x28).addU8(1).addU8(0); // Death logo atras: antes o 0x29 derrubava o resto do pacote
    parser.parse(m.toBytes());
    expect(stash.open).toBe(true);
    expect(stash.entries).toEqual([{ id: 3031, count: 150000 }, { id: 3035, count: 7 }]);
    expect(stash.total).toBe(150007);
    expect(stash.countOf(3035)).toBe(7);
    expect(deaths).toBe(1);
  });

  it("0x2A: stash/market liberados; 'stash indisponivel' fecha a janela (o jogador saiu do tile do depot)", () => {
    const stash = new Stash();
    let market: boolean | null = null;
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things, now: () => 0, otcr: true, events: {
      onSupplyStash: (e) => stash.set(e),
      onSpecialContainers: (s, m) => { stash.available = s; market = m; if (!s) stash.close(); },
    } });
    parser.parse(new OutputMessage(8).addU8(0x2a).addU8(1).addU8(1).toBytes());
    expect(stash.available).toBe(true); expect(market).toBe(true);
    parser.parse(new OutputMessage(8).addU8(0x29).addU16(1).addU16(3031).addU32(5).toBytes());
    expect(stash.open).toBe(true);
    parser.parse(new OutputMessage(8).addU8(0x2a).addU8(0).addU8(0).toBytes());
    expect(stash.available).toBe(false); expect(stash.open).toBe(false);
  });

  it("stash vazia = lista vazia mas janela aberta", () => {
    const stash = new Stash();
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things, now: () => 0, otcr: true, events: { onSupplyStash: (e) => stash.set(e) } });
    parser.parse(new OutputMessage(8).addU8(0x29).addU16(0).toBytes());
    expect(stash.open).toBe(true);
    expect(stash.entries).toEqual([]);
  });

  it("retirar: acao 3 + u16 id + u32 count + u8 stackpos", () => {
    expect([...encodeStashWithdraw(3031, 70000)]).toEqual([0x28, 0x03, 0xd7, 0x0b, 0x70, 0x11, 0x01, 0x00, 0x00]);
  });

  it("guardar: acao + posicao do inventario + id + stackpos; so' o stow item leva count", () => {
    const pos = { x: 0xffff, y: 0x40, z: 3 };
    expect([...encodeStashStow(0, pos, 3035, 3, 42)]).toEqual([0x28, 0x00, 0xff, 0xff, 0x40, 0x00, 0x03, 0xdb, 0x0b, 0x03, 42]);
    expect([...encodeStashStow(2, pos, 3035, 3)]).toEqual([0x28, 0x02, 0xff, 0xff, 0x40, 0x00, 0x03, 0xdb, 0x0b, 0x03]);
    expect([...encodeStashStow(1, pos, 2853, 0)]).toEqual([0x28, 0x01, 0xff, 0xff, 0x40, 0x00, 0x03, 0x25, 0x0b, 0x00]);
  });
});
