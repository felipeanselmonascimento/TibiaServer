import { describe, it, expect } from "vitest";
import { droppedMessage, DROPPED_DEFAULT_MESSAGE } from "@/ui/droppedMessage";

describe("droppedMessage", () => {
  it("engole o erro de socket e o code do onClose", () => {
    expect(droppedMessage("erro no WebSocket do jogo")).toBe(DROPPED_DEFAULT_MESSAGE);
    expect(droppedMessage("1006")).toBe(DROPPED_DEFAULT_MESSAGE);
    expect(droppedMessage("1000 going away")).toBe(DROPPED_DEFAULT_MESSAGE);
    expect(droppedMessage("conexao fechada (1006)")).toBe(DROPPED_DEFAULT_MESSAGE);
  });

  it("sem detail nenhum tambem cai no padrao", () => {
    expect(droppedMessage()).toBe(DROPPED_DEFAULT_MESSAGE);
    expect(droppedMessage("   ")).toBe(DROPPED_DEFAULT_MESSAGE);
  });

  it("o 0x14 perde o reason cru entre parenteses", () => {
    expect(droppedMessage("sessao encerrada (1000)")).toBe("O servidor encerrou a sua sessão.");
    expect(droppedMessage("sessao encerrada")).toBe("O servidor encerrou a sua sessão.");
  });

  it("aviso escrito pelo servidor chega inteiro ao jogador", () => {
    expect(droppedMessage("Your character is already logged in.")).toBe("Your character is already logged in.");
    expect(droppedMessage("Account is banished until 2026-10-01.")).toBe("Account is banished until 2026-10-01.");
    expect(droppedMessage("Too many players online. (5s)")).toBe("Too many players online. (5s)");
  });
});
