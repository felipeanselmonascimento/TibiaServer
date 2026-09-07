import { describe, it, expect } from "vitest";
import { OutputMessage } from "@/core/protocol/OutputMessage";
import { InputMessage } from "@/core/protocol/InputMessage";
import { GameParser } from "@/core/protocol/GameParser";
import { encodeTrackedQuests } from "@/core/protocol/ClientMessages";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { QuestLog, type QuestEntry, type QuestMission, type TrackedMission } from "@/core/game/QuestLog";

const things = new ThingTypes({ version: "t", objects: [], outfits: [], effects: [], missiles: [] });

describe("quest log: 0xF0/0xF1/0xD0", () => {
  it("parseia lista, missoes e tracker (lista inteira + update) como o quests.lua do Canary manda", () => {
    const log = new QuestLog();
    let line: [number, QuestMission[]] | null = null;
    const updates: TrackedMission[] = [];
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things, now: () => 0, events: {
      onQuestLog: (q: QuestEntry[]) => log.setQuests(q),
      onQuestLine: (id, m) => { line = [id, m]; log.setLine(id, m); },
      onQuestTracker: (r, m) => log.setTracked(r, m),
      onQuestTrackerUpdate: (m) => { updates.push(m); log.updateTracked(m); },
    } });
    const m = new OutputMessage(512)
      .addU8(0xf0).addU16(2).addU16(1).addString("The Explorer Society").addU8(0).addU16(45).addString("Targuna").addU8(1)
      .addU8(0xf1).addU16(45).addU8(2).addU16(7001).addString("Camilla's Gift").addString("Talk to Camilla.").addU16(7002).addString("Lost Treasure").addString("Find the chest.")
      .addU8(0xd0).addU8(1).addU8(9).addU8(1).addU16(7001).addU16(45).addString("Targuna").addString("Camilla's Gift").addString("Talk to Camilla.")
      .addU8(0xd0).addU8(0).addU16(45).addU16(7001).addString("Targuna").addString("Camilla's Gift").addString("Done.");
    parser.parse(m.toBytes());
    expect(log.quests).toEqual([{ id: 1, name: "The Explorer Society", completed: false }, { id: 45, name: "Targuna", completed: true }]);
    expect(line![0]).toBe(45);
    expect(log.lines.get(45)!.map((x) => x.id)).toEqual([7001, 7002]);
    expect(log.remainingSlots).toBe(9);
    expect(log.isTracked(7001)).toBe(true);
    expect(log.isTracked(7002)).toBe(false);
    expect(updates.length).toBe(1);
    expect(log.tracked[0]!.description).toBe("Done."); // o update trocou no lugar, sem duplicar
    expect(log.tracked.length).toBe(1);
  });

  it("0xD0 do client: n + ids u16 + 2 toggles + byte extra (o que o questtrack.lua le)", () => {
    const bytes = encodeTrackedQuests([7001, 7002], true, false);
    const m = new InputMessage(bytes);
    expect(m.getU8()).toBe(0xd0);
    expect(m.getU8()).toBe(2);
    expect([m.getU16(), m.getU16()]).toEqual([7001, 7002]);
    expect([m.getU8(), m.getU8(), m.getU8()]).toEqual([1, 0, 0]);
    expect(m.eof()).toBe(true);
  });
});
