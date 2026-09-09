import { describe, it, expect } from "vitest";
import { ScreenMessages, parseColored, TextColors } from "@/core/game/ScreenMessages";
import { MessageMode } from "@/core/protocol/GameParser";

/** porte da tabela MessageTypes do gamelib/const.lua: cada modo no seu rotulo/cor */
describe("ScreenMessages", () => {
  it("look sai verde no alto e some depois de 5 s", () => {
    const s = new ScreenMessages();
    expect(s.display(MessageMode.Look, "You see a wooden bench.", 1000)).toBe(true);
    const [msg] = s.active(1000);
    expect(msg!.target).toBe("highCenter");
    expect(msg!.spans[0]!.color).toBe(TextColors.green);
    expect(s.active(5999).length).toBe(1);
    expect(s.active(6001).length).toBe(0);
  });

  it("cada modo no seu rotulo; dano/exp ficam so' no console", () => {
    const s = new ScreenMessages();
    s.display(MessageMode.Warning, "aviso", 0);
    s.display(MessageMode.Game, "evento", 0);
    s.display(MessageMode.Failure, "Sorry, not possible.", 0);
    expect(s.active(10).map((m) => m.target)).toEqual(["middleCenter", "lowCenter", "status"]);
    expect(s.display(MessageMode.DamageDealed, "12", 0)).toBe(false);
    expect(s.display(MessageMode.Say, "oi", 0)).toBe(false);
  });

  it("aviso vermelho fica 30 s e a mensagem nova troca a do mesmo rotulo", () => {
    const s = new ScreenMessages();
    s.display(MessageMode.Warning, "primeiro", 0);
    expect(s.active(29_000)[0]!.spans[0]!.text).toBe("primeiro");
    s.display(MessageMode.Warning, "segundo", 29_000);
    expect(s.active(29_500).map((m) => m.spans[0]!.text)).toEqual(["segundo"]);
    expect(s.active(60_000).length).toBe(0);
  });

  it("marcador de cor do loot vira spans", () => {
    const spans = parseColored('Loot of a rat: [color=#FF0000]nothing[/color] hoje', TextColors.white);
    expect(spans.map((s) => s.text)).toEqual(["Loot of a rat: ", "nothing", " hoje"]);
    expect(spans[1]!.color).toBe("#FF0000");
    expect(spans[0]!.color).toBe(TextColors.white);
  });
});
