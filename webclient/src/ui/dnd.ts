import type { DragEvent, TouchEvent } from "react";
import type { Item } from "@/core/game/Thing";
import type { Position } from "@/core/game/Position";

/**
 * Arrastar-e-soltar de itens (HTML5 DnD). O dado transportado e' a posicao de
 * origem do item (mapa, inventario ou container) + id/stackpos/count; quem
 * recebe resolve o item de novo pelo modelo — nada de referencia viva no DataTransfer.
 */
export const ITEM_MIME = "application/x-elysera-item";

export interface DragPayload { position: Position; id: number; stackPos: number; count: number }

export function startItemDrag(e: DragEvent, item: Item): void {
  const payload: DragPayload = { position: item.position, id: item.id, stackPos: item.stackPos, count: item.count };
  e.dataTransfer.setData(ITEM_MIME, JSON.stringify(payload));
  // copyMove, nao "move": com Ctrl segurado o navegador pede "copy" e, se so' "move" e'
  // permitido, o drop NEM DISPARA (era por isso que Ctrl + arrastar nao abria a quantidade)
  e.dataTransfer.effectAllowed = "copyMove";
}

export function readItemDrag(e: DragEvent): DragPayload | null {
  // no toque o evento e' sintetico: pode nao ter DataTransfer (Safari antigo) — dai vale a carga em voo
  let raw = "";
  try { raw = e.dataTransfer?.getData(ITEM_MIME) ?? ""; } catch { raw = ""; }
  if (!raw) return inFlight;
  try { return JSON.parse(raw) as DragPayload; } catch { return null; }
}

export function acceptItemDrag(e: DragEvent): void {
  if (e.dataTransfer.types.includes(ITEM_MIME)) { e.preventDefault(); e.dataTransfer.dropEffect = e.ctrlKey ? "copy" : "move"; }
}

/* ------------------------------------------------------------------ *
 * Toque (celular)                                                      *
 *                                                                      *
 * O HTML5 DnD nao existe no touch: no iPhone segurar um item so' abria  *
 * o menu nativo do Safari ("Copiar imagem") e nada se movia. Aqui o     *
 * gesto e' nosso: segurar ~220 ms levanta um fantasma do item que segue *
 * o dedo e soltar dispara o MESMO evento `drop` do mouse no elemento    *
 * embaixo do dedo — os onDrop dos paineis e do mapa nao mudam.          *
 * Soltar sem arrastar abre o menu do item (`contextmenu` sintetico),    *
 * que e' de onde sai o "Largar no chao". Um TOQUE curto (o dedo saiu     *
 * antes do fantasma subir) vai para o `onTap` — e' o View/Use armado     *
 * agindo no item; quando ele consome o toque, o clique de compatibilidade*
 * do iOS e' engolido para a acao nao sair duas vezes.                    *
 * ------------------------------------------------------------------ */

/** tempo de aperto ate' o item "descolar" do slot */
const HOLD_MS = 220;
/** folga em px: dedo que anda antes disso e' rolagem do painel, nao arrasto */
const SLOP = 10;

/** carga do arrasto de toque em voo (o DataTransfer sintetico pode faltar) */
let inFlight: DragPayload | null = null;

/**
 * Enquanto tem item no ar o cursor vira a "garrinha" do cliente oficial
 * (data/cursors/cip-pointing.png). A classe fica no <body> porque o cursor tem que
 * valer sobre QUALQUER coisa por baixo — mapa, painel, slot.
 */
function maoNoCursor(ligada: boolean): void {
  document.body.classList.toggle("arrastando-item", ligada);
}

const ghostTransform = (x: number, y: number): string => `translate(${x}px, ${y}px) translate(-50%, -50%) scale(1.35)`;

export function makeGhost(el: HTMLElement, x: number, y: number): HTMLElement {
  const rect = el.getBoundingClientRect();
  const ghost = el.cloneNode(true) as HTMLElement;
  ghost.removeAttribute("title");
  ghost.classList.add("drag-ghost");
  ghost.style.width = `${rect.width}px`;
  ghost.style.height = `${rect.height}px`;
  ghost.style.position = "fixed";
  ghost.style.left = "0";
  ghost.style.top = "0";
  ghost.style.transform = ghostTransform(x, y);
  document.body.appendChild(ghost);
  return ghost;
}

/**
 * Fantasma de um item que NAO tem elemento na tela (o do chao): monta o mesmo
 * quadradinho do inventario a partir do recorte da folha de sprites.
 */
export function makeSpriteGhost(css: { file: string; x: number; y: number; w: number; h: number }, url: string, x: number, y: number, size = 34): HTMLElement {
  const escala = size / Math.max(css.w, css.h);
  const ghost = document.createElement("span");
  ghost.className = "item-icon drag-ghost";
  Object.assign(ghost.style, {
    width: `${size}px`, height: `${size}px`,
    backgroundImage: `url(${url})`,
    backgroundPosition: `${-css.x * escala}px ${-css.y * escala}px`,
    backgroundSize: `${384 * escala}px ${384 * escala}px`,
    imageRendering: "pixelated",
    position: "fixed", left: "0", top: "0",
    transform: ghostTransform(x, y),
  } as Partial<CSSStyleDeclaration>);
  document.body.appendChild(ghost);
  return ghost;
}

/** solta o item no que estiver embaixo do dedo/ponteiro; `keys` = Shift/Ctrl do mouse (1 unidade / pergunta) */
function dropItemAt(x: number, y: number, payload: DragPayload, keys: { shiftKey: boolean; ctrlKey: boolean } = { shiftKey: false, ctrlKey: false }): void {
  const target = document.elementFromPoint(x, y);
  if (!target) return;
  let data: DataTransfer | null = null;
  try { data = new DataTransfer(); data.setData(ITEM_MIME, JSON.stringify(payload)); } catch { data = null; }
  const init = { bubbles: true, cancelable: true, clientX: x, clientY: y, shiftKey: keys.shiftKey, ctrlKey: keys.ctrlKey };
  const event = typeof DragEvent === "function"
    ? new DragEvent("drop", { ...init, dataTransfer: data })
    : new MouseEvent("drop", init);
  inFlight = payload;
  try { target.dispatchEvent(event); } finally { inFlight = null; }
}

function openItemMenu(el: HTMLElement, x: number, y: number): void {
  el.dispatchEvent(new MouseEvent("contextmenu", { bubbles: true, cancelable: true, clientX: x, clientY: y }));
}

/** @param onTap toque curto (sem segurar); devolve true se consumiu o toque */
export function startItemTouchDrag(e: TouchEvent, item: Item, onTap?: () => boolean): void {
  if (e.touches.length !== 1) return;
  const el = e.currentTarget as HTMLElement;
  const first = e.touches[0];
  if (!first) return;
  const start = { x: first.clientX, y: first.clientY };
  const payload: DragPayload = { position: item.position, id: item.id, stackPos: item.stackPos, count: item.count };
  let ghost: HTMLElement | null = null;
  let dragged = false;
  let at = start;

  // enquanto o dedo esta' no item, o menu nativo do sistema fica de fora: no
  // Android o long-press dispara `contextmenu` no meio do arrasto; o menu do
  // item quem abre somos nos, no touchend, e so' se o dedo nao andou
  const blockNative = (ev: Event): void => { ev.preventDefault(); ev.stopPropagation(); };

  const stop = (): void => {
    window.clearTimeout(timer);
    document.removeEventListener("touchmove", onMove);
    document.removeEventListener("touchend", onEnd);
    document.removeEventListener("touchcancel", stop);
    document.removeEventListener("contextmenu", blockNative, true);
    ghost?.remove();
    ghost = null;
    maoNoCursor(false);
  };

  function onMove(ev: globalThis.TouchEvent): void {
    const touch = ev.touches[0];
    if (!touch) return;
    at = { x: touch.clientX, y: touch.clientY };
    const far = Math.abs(at.x - start.x) > SLOP || Math.abs(at.y - start.y) > SLOP;
    if (!ghost) { if (far) stop(); return; } // ainda nao levantou: o dedo esta' rolando o painel
    if (far) dragged = true;
    ev.preventDefault(); // com o item no ar a pagina nao rola junto
    ghost.style.transform = ghostTransform(at.x, at.y);
  }

  function onEnd(ev: globalThis.TouchEvent): void {
    const held = !!ghost;
    const { x, y } = at;
    if (held) ev.preventDefault(); // sem click/dblclick sintetico depois do gesto
    stop();
    if (!held) {
      // toque curto: so' age se o View/Use estiver armado — senao e' o clique de sempre
      if (onTap?.()) ev.preventDefault();
      return;
    }
    if (dragged) dropItemAt(x, y, payload);
    else openItemMenu(el, x, y);
  }

  const timer = window.setTimeout(() => {
    ghost = makeGhost(el, at.x, at.y);
    maoNoCursor(true);
    navigator.vibrate?.(8);
  }, HOLD_MS);

  document.addEventListener("contextmenu", blockNative, true);
  document.addEventListener("touchmove", onMove, { passive: false });
  document.addEventListener("touchend", onEnd, { passive: false });
  document.addEventListener("touchcancel", stop);
}

/**
 * Arrasto de MOUSE feito por nos, com fantasma e cursor proprios.
 *
 * Nao da' para usar o DnD do HTML5 aqui por dois motivos: o mapa e' um canvas (nao
 * ha' elemento por item para marcar `draggable`) e, durante um arrasto nativo, o
 * navegador manda no cursor — a garrinha nunca apareceria. O que chega em quem
 * recebe continua sendo um evento `drop`, igual ao do toque, entao os paineis nao
 * mudam.
 *
 * @param criaGhost monta o fantasma na posicao do ponteiro (null = arrasta sem arte)
 * @param onClique chamado quando o mouse subiu sem arrastar (o clique de sempre)
 */
export function startMouseDrag(
  ev: { clientX: number; clientY: number; button: number; preventDefault(): void },
  payload: DragPayload,
  criaGhost: (x: number, y: number) => HTMLElement | null,
  onClique?: () => void,
): void {
  if (ev.button !== 0) return;
  const start = { x: ev.clientX, y: ev.clientY };
  let ghost: HTMLElement | null = null;
  let at = start;

  const stop = (): void => {
    document.removeEventListener("mousemove", onMove);
    document.removeEventListener("mouseup", onUp);
    ghost?.remove();
    ghost = null;
    maoNoCursor(false);
  };

  function onMove(e: MouseEvent): void {
    at = { x: e.clientX, y: e.clientY };
    if (!ghost) {
      // so' vira arrasto depois de andar: mouse parado e' clique (andar/usar/atacar)
      if (Math.abs(at.x - start.x) <= SLOP && Math.abs(at.y - start.y) <= SLOP) return;
      ghost = criaGhost(at.x, at.y);
      maoNoCursor(true);
      if (!ghost) return;
    }
    e.preventDefault();
    ghost.style.transform = ghostTransform(at.x, at.y);
  }

  function onUp(e: MouseEvent): void {
    const arrastou = !!ghost;
    stop();
    if (!arrastou) { onClique?.(); return; }
    e.preventDefault();
    dropItemAt(at.x, at.y, payload, { shiftKey: e.shiftKey, ctrlKey: e.ctrlKey });
  }

  document.addEventListener("mousemove", onMove);
  document.addEventListener("mouseup", onUp);
}

/**
 * Arrasto de TOQUE de um item que nao esta' na tela (o do chao). Mesmo gesto do
 * inventario — segurar e arrastar —, so' que o fantasma vem do sprite.
 */
export function startPayloadTouchDrag(
  e: TouchEvent,
  payload: DragPayload,
  criaGhost: (x: number, y: number) => HTMLElement | null,
): void {
  if (e.touches.length !== 1) return;
  const first = e.touches[0];
  if (!first) return;
  const start = { x: first.clientX, y: first.clientY };
  let ghost: HTMLElement | null = null;
  let dragged = false;
  let at = start;

  const stop = (): void => {
    window.clearTimeout(timer);
    document.removeEventListener("touchmove", onMove);
    document.removeEventListener("touchend", onEnd);
    document.removeEventListener("touchcancel", stop);
    ghost?.remove();
    ghost = null;
    maoNoCursor(false);
  };

  function onMove(ev: globalThis.TouchEvent): void {
    const touch = ev.touches[0];
    if (!touch) return;
    at = { x: touch.clientX, y: touch.clientY };
    const far = Math.abs(at.x - start.x) > SLOP || Math.abs(at.y - start.y) > SLOP;
    if (!ghost) { if (far) stop(); return; } // andou antes de levantar: e' toque no mapa
    if (far) dragged = true;
    ev.preventDefault();
    ghost.style.transform = ghostTransform(at.x, at.y);
  }

  function onEnd(ev: globalThis.TouchEvent): void {
    const held = !!ghost;
    const { x, y } = at;
    if (held) ev.preventDefault();
    stop();
    if (held && dragged) dropItemAt(x, y, payload);
  }

  const timer = window.setTimeout(() => {
    ghost = criaGhost(at.x, at.y);
    maoNoCursor(true);
    navigator.vibrate?.(8);
  }, HOLD_MS);

  document.addEventListener("touchmove", onMove, { passive: false });
  document.addEventListener("touchend", onEnd, { passive: false });
  document.addEventListener("touchcancel", stop);
}
