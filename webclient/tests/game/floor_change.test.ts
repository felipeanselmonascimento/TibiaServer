import { describe, it, expect } from "vitest";
import { OutputMessage } from "@/core/protocol/OutputMessage";
import { GameParser } from "@/core/protocol/GameParser";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import type { RawAppearanceIndex } from "@/core/assets/AssetTypes";
import { Direction } from "@/core/game/Position";

/**
 * Troca de andar. O servidor manda ESCADA COMO TELEPORTE (`Map::moveCreature` reprova z
 * em `areInRange<1,1,0>`): 0x6C do tile antigo + descricao de mapa INTEIRA no andar novo,
 * nunca 0xBE/0xBF. Regra do OTClient (`Creature::onAppear`): so' e' passo se for adjacente
 * E no mesmo andar; o resto para a animacao. Sem isso a camera do renderer fica no
 * `walk.to` do andar velho e o jogador nao e' desenhado em andar nenhum.
 */
const GROUP = (): [number, number, number, number, number, number, number[], 0, number, number, number, number] =>
  [2, 1, 1, 1, 1, 1, [1], 0, 0, 0, 0, 0];
const INDEX: RawAppearanceIndex = {
  version: "t",
  objects: [[100, { g: 120 }, [GROUP()]]],
  outfits: [[128, {}, [GROUP()]]],
  effects: [], missiles: [],
};

function makeParser() {
  const map = new GameMap();
  map.awareRange = { left: 1, top: 1, right: 1, bottom: 1 }; // 3x3
  const player = new LocalPlayer();
  player.id = 0x10000001;
  const parser = new GameParser({ map, player, things: new ThingTypes(INDEX), now: () => 1000, events: {} });
  return { map, player, parser };
}

/** chao + (opcional) o jogador conhecido por id */
function tile(out: OutputMessage, withPlayer = false) {
  out.addU16(100);
  if (withPlayer) {
    out.addU16(0x61).addU32(0).addU32(0x10000001).addU8(0).addString("Tester");
    out.addU8(100).addU8(2);
    out.addU16(128).addU8(1).addU8(2).addU8(3).addU8(4).addU8(0);
    out.addU16(0).addU8(0).addU8(0).addU16(220).addU8(0).addU8(0).addU8(0)
      .addU8(0).addU8(0).addU8(1).addU8(0).addU8(0xff).addU8(0).addU8(1);
  }
  out.addU16(0xff00);
}

/**
 * 0x64 com o jogador no centro do andar `z`. Ordem dos andares como no
 * `setMapDescription`: subterraneo manda z-2..z+2, superficie manda 7..0.
 */
function fullMap(z: number, x = 1000, y = 1000): Uint8Array {
  const out = new OutputMessage(4096);
  out.addU8(0x64).addU16(x).addU16(y).addU8(z);
  const floors = z > 7 ? [z - 2, z - 1, z, z + 1, z + 2] : [7, 6, 5, 4, 3, 2, 1, 0];
  for (const nz of floors) {
    if (nz !== z) { out.addU16(0xff08); continue; } // 9 tiles pulados
    for (let nx = 0; nx < 3; nx++) for (let ny = 0; ny < 3; ny++) tile(out, nx === 1 && ny === 1);
  }
  return out.toBytes();
}

describe("troca de andar (escada)", () => {
  it("teleporte para outro andar para o passo e a previsao (regra do Creature::onAppear)", () => {
    const { map, player, parser } = makeParser();
    parser.parse(fullMap(7));
    expect(player.position).toEqual({ x: 1000, y: 1000, z: 7 });

    // prewalk para o norte (o que o client faz ao pisar na escada) + o passo em curso
    const to = { x: 1000, y: 999, z: 7 };
    player.walk = { from: { ...player.position }, to, direction: Direction.North, startedAt: 1000, duration: 359 };
    player.preWalks.push(to);
    player.predictedPosition = to;

    // servidor: 0x6C do tile antigo e mapa inteiro no andar 8
    parser.parse(new OutputMessage(16).addU8(0x6c).addU16(1000).addU16(1000).addU8(7).addU8(1).toBytes());
    parser.parse(fullMap(8));

    expect(player.position).toEqual({ x: 1000, y: 1000, z: 8 });
    expect(map.isOnMap(player)).toBe(true);
    expect(player.walk).toBeNull();            // camera volta a seguir o jogador
    expect(player.predictedPosition).toBeNull();
    expect(player.preWalks).toEqual([]);
    expect(player.visualPosition).toEqual({ x: 1000, y: 1000, z: 8 });
  });

  it("subir tambem: o passo nao sobrevive ao teleporte", () => {
    const { player, parser } = makeParser();
    parser.parse(fullMap(8));
    player.walk = { from: { x: 1000, y: 1001, z: 8 }, to: { x: 1000, y: 1000, z: 8 }, direction: Direction.North, startedAt: 1000, duration: 359 };
    parser.parse(new OutputMessage(16).addU8(0x6c).addU16(1000).addU16(1000).addU8(8).addU8(1).toBytes());
    parser.parse(fullMap(7));
    expect(player.position.z).toBe(7);
    expect(player.walk).toBeNull();
  });

  it("passo normal no mesmo andar continua animando", () => {
    const { map, player, parser } = makeParser();
    parser.parse(fullMap(7));
    player.speed = 220;
    // 0x6D de um passo para leste (sem prewalk: e' o caso do click-to-walk)
    const move = new OutputMessage(32).addU8(0x6d).addU16(1000).addU16(1000).addU8(7).addU8(1).addU16(1001).addU16(1000).addU8(7);
    parser.parse(move.toBytes());
    expect(player.position).toEqual({ x: 1001, y: 1000, z: 7 });
    expect(player.walk).not.toBeNull();
    expect(player.walk!.to).toEqual({ x: 1001, y: 1000, z: 7 });
    expect(map.isOnMap(player)).toBe(true);
  });

  it("prewalk confirmado pelo 0x6D segue animando (nao vira teleporte)", () => {
    const { player, parser } = makeParser();
    parser.parse(fullMap(7));
    player.speed = 220;
    const to = { x: 1000, y: 999, z: 7 };
    player.walk = { from: { ...player.position }, to, direction: Direction.North, startedAt: 1000, duration: 359 };
    player.preWalks.push(to);
    player.predictedPosition = to;
    const move = new OutputMessage(32).addU8(0x6d).addU16(1000).addU16(1000).addU8(7).addU8(1).addU16(1000).addU16(999).addU8(7);
    parser.parse(move.toBytes());
    expect(player.walk).not.toBeNull();
    expect(player.walk!.startedAt).toBe(1000); // a mesma animacao, so' confirmada
    expect(player.predictedPosition).toBeNull();
  });
});
