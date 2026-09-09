import { describe, it, expect } from "vitest";
import { NpcChat, NpcButtonId } from "@/core/game/NpcChat";

const window = { npcIds: [7], buttons: [{ id: NpcButtonId.Yes, text: "yes" }, { id: NpcButtonId.Bye, text: "bye" }] };

/** regras do mod game_npcdialog: quem abre/fecha e' o 0x1C, a fala so' entra como linha */
describe("NpcChat", () => {
  it("so' o pacote abre a janela; fala de NPC sozinha nao abre", () => {
    const c = new NpcChat();
    c.addNpcLine("Naji", "Hello!", 0);
    expect(c.open).toBe(false);
    expect(c.lines.length).toBe(1);
    c.setWindow(window, 10);
    expect(c.open).toBe(true);
    expect(c.buttons.map((b) => b.text)).toEqual(["yes", "bye"]);
  });

  it("despedida atrasada nao reabre a janela fechada no bye", () => {
    const c = new NpcChat();
    c.setWindow(window, 0);
    c.close(1000, true); // clique no bye
    c.addNpcLine("Naji", "Good bye.", 2000); // chega ~1 s depois
    expect(c.open).toBe(false);
    expect(c.lines.some((l) => l.text === "Good bye.")).toBe(false);
    // passados os 3 s de silencio a fala volta a entrar
    c.addNpcLine("Naji", "Hello again!", 4100);
    expect(c.lines.some((l) => l.text === "Hello again!")).toBe(true);
  });

  it("troca de NPC zera a conversa; o mesmo NPC so' troca os botoes", () => {
    const c = new NpcChat();
    c.setWindow(window, 0);
    c.addPlayerLine("Knight 2", "hi", 0);
    c.setWindow({ npcIds: [7], buttons: [{ id: NpcButtonId.Trade, text: "trade" }] }, 100);
    expect(c.lines.length).toBe(1);
    expect(c.buttons[0]!.text).toBe("trade");
    c.setWindow({ npcIds: [9], buttons: [] }, 200);
    expect(c.lines.length).toBe(0);
  });

  it("fechar pelo servidor nao silencia a proxima conversa", () => {
    const c = new NpcChat();
    c.setWindow(window, 0);
    c.close(500, false);
    expect(c.muted(600)).toBe(false);
    c.addNpcLine("Naji", "Hi!", 600);
    expect(c.lines.length).toBe(1);
  });
});
