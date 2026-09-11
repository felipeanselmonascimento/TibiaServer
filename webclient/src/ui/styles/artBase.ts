/**
 * Põe a base do site em variáveis CSS, para o estilo achar a arte de `public/`.
 *
 * O `url()` de uma folha de estilo NAO passa pelo Vite e nao conhece a `base`: um
 * caminho absoluto como `/ui/gifts/reward-up.png` funciona em dev (base "/") e vira
 * 404 no /beta/ — sem erro na tela, so' o desenho sumindo (foi o que aconteceu com
 * o icone da bless, o botao da store inbox, o presente, as magias do Helper e o
 * fundo da tela de login). Caminho RELATIVO tambem nao serve: o CSS publicado mora
 * em /beta/assets/, entao resolveria para /beta/assets/ui/...
 *
 * Entao a base entra aqui, uma vez, e o CSS usa `var(--art-...)` — que guarda o
 * `url(...)` inteiro, e por isso serve tambem em `background:` e em `mask:`.
 */
const ARTE: Record<string, string> = {
  "--art-fundo": "background.png",
  "--art-spell-icons": "ui/helper/spell-icons-32x32.png",
  "--art-gift-up": "ui/gifts/reward-up.png",
  "--art-gift-down": "ui/gifts/reward-down.png",
  "--art-inbox-up": "ui/inventory/button-store-inbox-up.png",
  "--art-inbox-down": "ui/inventory/button-store-inbox-down.png",
};

/** prefixo da arte solta de `public/` (respeita a `base` do build) */
export const ART_BASE = import.meta.env.BASE_URL;

export function aplicaBaseDaArte(raiz: HTMLElement = document.documentElement): void {
  for (const [nome, arquivo] of Object.entries(ARTE)) {
    raiz.style.setProperty(nome, `url("${ART_BASE}${arquivo}")`);
  }
}
