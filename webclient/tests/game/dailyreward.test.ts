import { describe, it, expect } from "vitest";
import { OutputMessage } from "@/core/protocol/OutputMessage";
import { GameParser } from "@/core/protocol/GameParser";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { DailyReward } from "@/core/game/DailyReward";

const things = new ThingTypes({ version: "t", objects: [], outfits: [], effects: [], missiles: [] });

/** um dia "escolha N da lista" (redeemMode 1) como o servidor monta em readDailyReward */
function pickDay(m: OutputMessage, toSelect: number, items: Array<[number, string, number]>): void {
  m.addU8(1).addU8(toSelect).addU8(items.length);
  for (const [id, name, weight] of items) m.addU16(id).addString(name).addU32(weight);
}

/** um dia de pacote fixo (redeemMode 2): 1 = item, 2 = prey wildcard, 3 = xp boost */
function bundleDay(m: OutputMessage): void {
  m.addU8(2).addU8(3);
  m.addU8(1).addU16(3031).addString("a gold coin").addU8(50);
  m.addU8(2).addU8(5);
  m.addU8(3).addU16(30);
}

function parse(events: ConstructorParameters<typeof GameParser>[0]["events"], bytes: Uint8Array): void {
  new GameParser({ map: new GameMap(), player: new LocalPlayer(), things, now: () => 0, otcr: true, events }).parse(bytes);
}

describe("reward wall: os tres pacotes da reward shrine", () => {
  it("0xE4 traz os 7 dias (free + premium), os bonus da area de descanso e o dia de hoje sai da streak", () => {
    const dr = new DailyReward();
    const m = new OutputMessage(2048);
    m.addU8(0xe4).addU8(7);
    for (let d = 0; d < 7; d++) {
      pickDay(m, d + 1, [[266, "a health potion", 270], [268, "a mana potion", 280]]); // free
      bundleDay(m);                                                                    // premium
    }
    m.addU8(2).addString("Regeneracao de vida").addU8(2).addString("Regeneracao de mana").addU8(3);
    m.addU8(1);
    parse({ onDailyReward: (d) => dr.setData(d) }, m.toBytes());

    expect(dr.data!.days).toBe(7);
    expect(dr.data!.freeRewards).toHaveLength(7);
    expect(dr.data!.premiumRewards).toHaveLength(7);
    expect(dr.data!.freeRewards[2]).toMatchObject({ redeemMode: 1, itemsToSelect: 3 });
    expect(dr.data!.freeRewards[2]!.selectableItems[1]).toMatchObject({ itemId: 268, name: "a mana potion", weight: 280 });
    expect(dr.data!.premiumRewards[0]!.bundleItems).toEqual([
      { bundleType: 1, itemId: 3031, name: "a gold coin", count: 50 },
      { bundleType: 2, itemId: 0, name: "Prey Wildcards", count: 5 },
      { bundleType: 3, itemId: 30, name: "XP Boost", count: 0 },
    ]);
    expect(dr.data!.bonuses).toEqual([{ name: "Regeneracao de vida", id: 2 }, { name: "Regeneracao de mana", id: 3 }]);
    expect(dr.data!.maxUnlockableDragons).toBe(1);
  });

  it("0xE2 com o dia ainda por coletar: abre a janela e diz onde a streak esta'", () => {
    const dr = new DailyReward();
    const m = new OutputMessage(64);
    m.addU8(0xe2).addU8(1).addU32(0).addU8(3).addU8(0).addU8(2).addU32(1700000000).addU16(4).addU16(12);
    parse({ onOpenRewardWall: (w) => dr.setWall(w) }, m.toBytes());
    expect(dr.open).toBe(true);
    expect(dr.claimed).toBe(false);
    expect(dr.wall).toMatchObject({ bonusShrine: 1, dayStreakDay: 3, timeLeft: 1700000000, tokens: 4, dayStreakLevel: 12 });
    expect(dr.dayIndex).toBe(3);
  });

  it("0xE2 com o dia ja' coletado traz o texto do servidor (o ramo do pacote e' outro)", () => {
    const dr = new DailyReward();
    const m = new OutputMessage(128);
    m.addU8(0xe2).addU8(1).addU32(1700003600).addU8(2).addU8(1).addString("Sorry, you have already taken your daily reward.").addU8(1).addU16(7).addU16(9);
    parse({ onOpenRewardWall: (w) => dr.setWall(w) }, m.toBytes());
    expect(dr.claimed).toBe(true);
    expect(dr.wall!.errorMessage).toContain("already taken");
    expect(dr.wall!.tokens).toBe(7);
    expect(dr.wall!.dayStreakLevel).toBe(9);
  });

  it("0xE5 traz o historico e 0xE3 fecha a parede", () => {
    const dr = new DailyReward();
    const m = new OutputMessage(256);
    m.addU8(0xe5).addU8(2)
      .addU32(1700000000).addU8(0).addString("Collected 50x gold coin").addU16(3)
      .addU32(1699913600).addU8(1).addString("Collected 5x prey wildcard").addU16(2);
    dr.open = true;
    parse({ onRewardHistory: (h) => dr.setHistory(h), onCloseRewardWall: () => dr.close() }, m.toBytes());
    expect(dr.history).toHaveLength(2);
    expect(dr.history[0]).toMatchObject({ description: "Collected 50x gold coin", daystreak: 3, premium: false });
    expect(dr.history[1]!.premium).toBe(true);
    parse({ onCloseRewardWall: () => dr.close() }, new OutputMessage(4).addU8(0xe3).toBytes());
    expect(dr.open).toBe(false);
  });

  it("a coluna do dia segue o premium do jogador", () => {
    const dr = new DailyReward();
    dr.setData({
      days: 2,
      freeRewards: [{ redeemMode: 1, itemsToSelect: 1, selectableItems: [], bundleItems: [] }, { redeemMode: 1, itemsToSelect: 2, selectableItems: [], bundleItems: [] }],
      premiumRewards: [{ redeemMode: 2, itemsToSelect: 0, selectableItems: [], bundleItems: [] }, { redeemMode: 2, itemsToSelect: 0, selectableItems: [], bundleItems: [] }],
      bonuses: [], maxUnlockableDragons: 0,
    });
    dr.setWall({ bonusShrine: 1, nextRewardTime: 0, dayStreakDay: 1, wasDailyRewardTaken: 0, errorMessage: "", tokens: 0, timeLeft: 0, dayStreakLevel: 0 });
    expect(dr.day(false)!.itemsToSelect).toBe(2);
    expect(dr.day(true)!.redeemMode).toBe(2);
    dr.close();
    expect(dr.open).toBe(false);
  });
});
