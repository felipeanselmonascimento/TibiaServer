import { describe, expect, it } from "vitest";
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";

/**
 * Arte de `public/` nao pode ser pedida por caminho ABSOLUTO.
 *
 * O client roda em duas bases: "/" em dev e "/beta/" no beta. Um `/ui/...` ou
 * `/background.png` funciona em dev e some no beta — sem erro na tela, so' o
 * desenho faltando (foi assim que o icone da bless, o botao da store inbox, o
 * presente, as magias do Helper e o fundo da tela de login ficaram quebrados no ar).
 * No TS use `import.meta.env.BASE_URL`; no CSS, as variaveis de `styles/artBase.ts`.
 */
const RAIZ = join(__dirname, "..", "..", "src");

function arquivos(dir: string): string[] {
  return readdirSync(dir).flatMap((nome) => {
    const caminho = join(dir, nome);
    if (statSync(caminho).isDirectory()) return arquivos(caminho);
    return /\.(ts|tsx|css)$/.test(nome) ? [caminho] : [];
  });
}

describe("caminhos da arte de public/", () => {
  it("nenhum url() ou src absoluto", () => {
    const culpados: string[] = [];
    for (const caminho of arquivos(RAIZ)) {
      const texto = readFileSync(caminho, "utf8");
      texto.split("\n").forEach((linha, i) => {
        if (/^\s*(\/\/|\/\*|\*)/.test(linha)) return; // comentario (um deles cita o padrao errado de proposito)
        // url(/x) e url("/x") no CSS; "/ui/x", `/ui/x` e "/background.png" no TS
        const absoluto = /url\(\s*["']?\/(?!\/)/.test(linha) || /["'`]\/(ui\/|background\.png|logo\.png)/.test(linha);
        if (absoluto) culpados.push(`${caminho.slice(RAIZ.length + 1)}:${i + 1}: ${linha.trim().slice(0, 90)}`);
      });
    }
    expect(culpados).toEqual([]);
  });
});
