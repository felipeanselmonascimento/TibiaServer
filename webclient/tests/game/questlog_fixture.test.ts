import { describe, it, expect } from "vitest";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { GameParser } from "@/core/protocol/GameParser";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { QuestLog } from "@/core/game/QuestLog";

/**
 * Replay dos 0xD0 (tracker do login), 0xF0 e 0xF1 REAIS do Knight 3 (@test3), gravados
 * por tools/webclient/probe_m3_questlog.sh. Nao precisa dos assets: os opcodes nao
 * tocam em thing types.
 */
const fixturePath = join(process.cwd(), "tests/fixtures/questlog_knight3.json");

describe("replay do quest log real (Knight 3)", () => {
  it("parseia tracker, lista e missoes sem sobrar byte", () => {
    const fixture = JSON.parse(readFileSync(fixturePath, "utf-8")) as { payloads: string[]; expect: { quests: number; completed: number; questId: number; missions: number; trackedAtLogin: number } };
    const log = new QuestLog();
    const unknown: string[] = [];
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things: new ThingTypes({ version: "t", objects: [], outfits: [], effects: [], missiles: [] }), now: () => 0, otcr: true, events: {
      onQuestLog: (q) => log.setQuests(q), onQuestLine: (id, m) => log.setLine(id, m),
      onQuestTracker: (r, m) => { if (log.tracked.length === 0) log.setTracked(r, m); },
      onUnknownOpcode: (op, off, _p, trace) => unknown.push(`${op}@${off} ${trace}`),
    } });
    for (const b64 of fixture.payloads) parser.parse(Uint8Array.from(Buffer.from(b64, "base64")));
    expect(unknown).toEqual([]);
    expect(log.quests.length).toBe(fixture.expect.quests);
    expect(log.quests.filter((q) => q.completed).length).toBe(fixture.expect.completed);
    expect(log.quests[0]!.name).toBe("Bigfoot's Burden");
    const missions = log.lines.get(fixture.expect.questId)!;
    expect(missions.length).toBe(fixture.expect.missions);
    expect(missions[0]).toMatchObject({ id: 1038, name: "Recruitment: Gnomish Warfare (completed)" });
    expect(missions.every((m) => m.description.length > 0)).toBe(true);
    expect(log.tracked.length).toBe(fixture.expect.trackedAtLogin);
    expect(log.tracked[0]).toMatchObject({ missionId: 11017, questName: "Bloody Tusks Quest" });
    expect(log.remainingSlots).toBe(19);
  });
});
