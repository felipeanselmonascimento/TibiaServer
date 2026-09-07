import { describe, it, expect } from "vitest";
import { OutputMessage } from "@/core/protocol/OutputMessage";
import { InputMessage } from "@/core/protocol/InputMessage";
import { GameParser } from "@/core/protocol/GameParser";
import { encodeChangeOutfit, encodeToggleMount } from "@/core/protocol/ClientMessages";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import type { OutfitWindowData } from "@/core/game/Outfit";
import { outfitColor } from "@/render/outfitColor";

const GROUP = (): [number, number, number, number, number, number, number[], 0, number, number, number, number] => [0, 4, 3, 2, 2, 1, [1], 0, 0, 0, 0, 0];
const things = new ThingTypes({
  version: "t", objects: [], effects: [], missiles: [],
  outfits: [[128, {}, [GROUP()]], [136, {}, [GROUP()]], [1224, {}, [GROUP()]], [688, {}, [GROUP()]]],
});

/** 0xC8 como o Canary 15.25 manda em modo OTCR (sendOutfitWindow + sendOutfitWindowCustomOTCR) */
function outfitWindowPacket(): Uint8Array {
  const m = new OutputMessage(512).addU8(0xc8);
  // AddOutfit: looktype 128, cores, addons, montaria 0 (sem cores) + bloco OTCR (wings/aura/effect/shader)
  m.addU16(128).addU8(78).addU8(69).addU8(58).addU8(76).addU8(3).addU16(0).addU16(0).addU16(3).addU16(0).addString("");
  m.addU8(1).addU8(2).addU8(3).addU8(4); // cores da montaria (so' porque lookMount == 0)
  m.addU16(0); // familiar atual
  m.addU16(3); // outfits
  m.addU16(128).addString("Citizen").addU8(3).addU8(0);
  m.addU16(136).addString("Hunter").addU8(1).addU8(0);
  m.addU16(1224).addString("Store Outfit").addU8(3).addU8(1).addU32(0); // mode 1 = loja (offerId)
  m.addU16(1); // montarias
  m.addU16(688).addString("Rapid Boar").addU8(0);
  m.addU16(0); // familiars
  m.addU8(0).addU8(0).addU8(0); // try outfit / mounted / randomize
  m.addU8(1).addU16(1).addString("Angel Wings"); // wings
  m.addU8(2).addU16(3).addString("Blue Aura").addU16(5).addString("Red Aura"); // auras
  m.addU8(0); // effects
  m.addU8(1).addU16(7).addString("Rainbow"); // shaders
  return m.toBytes();
}

describe("janela de outfit: 0xC8 -> 0xD3", () => {
  it("parseia o 0xC8 do modo OTCR com listas, modos e attached effects", () => {
    let data: OutfitWindowData | null = null;
    const unknown: number[] = [];
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things, now: () => 0, otcr: true, events: {
      onOpenOutfitWindow: (d) => { data = d; }, onUnknownOpcode: (op) => unknown.push(op),
    } });
    parser.parse(outfitWindowPacket());
    expect(unknown).toEqual([]);
    expect(data).not.toBeNull();
    const d = data!;
    expect(d.current).toMatchObject({ lookType: 128, head: 78, body: 69, legs: 58, feet: 76, addons: 3, mount: 0, aura: 3, shader: "" });
    expect(d.mountColors).toEqual([1, 2, 3, 4]);
    expect(d.outfits.map((o) => [o.id, o.name, o.addons, o.mode])).toEqual([[128, "Citizen", 3, 0], [136, "Hunter", 1, 0], [1224, "Store Outfit", 3, 1]]);
    expect(d.mounts).toEqual([{ id: 688, name: "Rapid Boar", mode: 0 }]);
    expect(d.mounted).toBe(false);
    expect(d.wings).toEqual([{ id: 1, name: "Angel Wings" }]);
    expect(d.auras.map((a) => a.name)).toEqual(["Blue Aura", "Red Aura"]);
    expect(d.effects).toEqual([]);
    expect(d.shaders).toEqual([{ id: 7, name: "Rainbow" }]);
  });

  it("o 0xD3 sai na ordem que o parseSetOutfit do Canary le (tipo 0, OTCR)", () => {
    const bytes = encodeChangeOutfit({ lookType: 136, lookTypeEx: 0, head: 1, body: 2, legs: 3, feet: 4, addons: 1, mount: 688, wings: 1, aura: 5, effect: 0, shader: "Rainbow" }, true, 0, [9, 8, 7, 6]);
    const m = new InputMessage(bytes);
    expect(m.getU8()).toBe(0xd3);
    expect(m.getU8()).toBe(0); // outfitType normal
    expect(m.getU16()).toBe(136);
    expect([m.getU8(), m.getU8(), m.getU8(), m.getU8()]).toEqual([1, 2, 3, 4]);
    expect(m.getU8()).toBe(1); // addons
    expect(m.getU16()).toBe(688); // lookMount
    expect([m.getU8(), m.getU8(), m.getU8(), m.getU8()]).toEqual([9, 8, 7, 6]); // cores da montaria
    expect(m.getU8()).toBe(1); // setMount
    expect(m.getU16()).toBe(0); // familiar
    expect(m.getU8()).toBe(0); // randomize
    expect(m.getU16()).toBe(1); // wings
    expect(m.getU16()).toBe(5); // aura
    expect(m.getU16()).toBe(0); // effect
    expect(m.getString()).toBe("Rainbow"); // shader pelo nome
    expect(m.eof()).toBe(true);
    expect([...encodeToggleMount(true)]).toEqual([0xd4, 1]);
  });

  it("paleta de cores: cinzas na coluna 0, 133 entradas, fora da faixa vira 0", () => {
    expect(outfitColor(0)).toEqual([255, 255, 255]);
    expect(outfitColor(19)).toEqual([218, 218, 218]);
    expect(outfitColor(114)).toEqual([0, 0, 0].map(() => Math.floor((1 - 114 / 19 / 7) * 255)));
    expect(outfitColor(76)).toEqual([109, 109, 109]); // coluna 0 da linha 4 ainda e' cinza
    const red = outfitColor(77); // linha 4 (s=1,i=1), 1a matiz: vermelho com um toque de verde
    expect(red[0]).toBe(255); expect(red[2]).toBe(0); expect(red[1]).toBeGreaterThan(0);
    expect(outfitColor(133)).toEqual(outfitColor(0));
  });
});
