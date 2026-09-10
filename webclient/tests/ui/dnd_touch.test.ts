import { describe, it, expect, vi, beforeEach, afterEach } from "vitest";
import type { TouchEvent } from "react";
import { Item } from "@/core/game/Thing";
import { ThingType, ThingCategory } from "@/core/assets/ThingTypes";
import { startItemTouchDrag, readItemDrag, type DragPayload } from "@/ui/dnd";

const type = (id: number) => new ThingType(id, ThingCategory.Item, {}, [[2, 1, 1, 1, 1, 1, [1], 0, 0, 0, 0, 0]], `item${id}`);

function gold(count = 42): Item {
  const it = new Item(type(3031));
  it.count = count;
  it.position = { x: 0xffff, y: 0x43, z: 2 };
  it.stackPos = 2;
  return it;
}

/** o toque do React so' e' lido em touches[0]/currentTarget */
const touchStart = (el: HTMLElement, x: number, y: number) =>
  ({ touches: [{ clientX: x, clientY: y }], currentTarget: el }) as unknown as TouchEvent;

function fire(name: string, x: number, y: number): Event {
  const ev = new Event(name, { bubbles: true, cancelable: true });
  Object.assign(ev, { touches: [{ clientX: x, clientY: y }] });
  document.dispatchEvent(ev);
  return ev;
}

describe("arrastar item no toque", () => {
  let icon: HTMLElement;
  let zone: HTMLElement;
  let dropped: DragPayload | null;
  let menus: number;

  beforeEach(() => {
    vi.useFakeTimers();
    dropped = null;
    menus = 0;
    document.body.innerHTML = "";
    const slot = document.createElement("div");
    icon = document.createElement("span");
    icon.className = "item-icon";
    slot.appendChild(icon);
    slot.addEventListener("contextmenu", () => { menus++; });
    zone = document.createElement("div");
    zone.addEventListener("drop", (e) => { dropped = readItemDrag(e as never); });
    document.body.append(slot, zone);
    document.elementFromPoint = () => zone;
  });
  afterEach(() => { vi.useRealTimers(); });

  it("segurar levanta o fantasma, soltar no alvo manda o drop com a carga do item", () => {
    startItemTouchDrag(touchStart(icon, 10, 10), gold());
    expect(document.querySelector(".drag-ghost")).toBeNull(); // ainda nao: e' um toque comum
    vi.advanceTimersByTime(250);
    expect(document.querySelector(".drag-ghost")).not.toBeNull();

    const move = fire("touchmove", 300, 200);
    expect(move.defaultPrevented).toBe(true); // a pagina nao rola com o item no ar
    fire("touchend", 300, 200);

    expect(dropped).toEqual({ position: { x: 0xffff, y: 0x43, z: 2 }, id: 3031, stackPos: 2, count: 42 });
    expect(document.querySelector(".drag-ghost")).toBeNull();
    expect(menus).toBe(0);
  });

  it("dedo que anda antes de segurar e' rolagem do painel: nada de arrasto", () => {
    startItemTouchDrag(touchStart(icon, 10, 10), gold());
    const move = fire("touchmove", 10, 90);
    expect(move.defaultPrevented).toBe(false);
    vi.advanceTimersByTime(250);
    expect(document.querySelector(".drag-ghost")).toBeNull();
    fire("touchend", 10, 90);
    expect(dropped).toBeNull();
  });

  it("segurar e soltar no lugar abre o menu do item (onde mora o 'Largar no chao')", () => {
    startItemTouchDrag(touchStart(icon, 10, 10), gold());
    vi.advanceTimersByTime(250);
    fire("touchend", 12, 11);
    expect(menus).toBe(1);
    expect(dropped).toBeNull();
    expect(document.querySelector(".drag-ghost")).toBeNull();
  });

  it("menu nativo do sistema fica de fora enquanto o dedo esta' no item", () => {
    startItemTouchDrag(touchStart(icon, 10, 10), gold());
    const native = new Event("contextmenu", { bubbles: true, cancelable: true });
    icon.dispatchEvent(native);
    expect(native.defaultPrevented).toBe(true);
    expect(menus).toBe(0); // o menu do item so' abre no touchend, e so' se o dedo nao andou
    fire("touchend", 10, 10);
    expect(menus).toBe(0); // gesto solto antes de segurar: nem arrasto nem menu
    const later = new Event("contextmenu", { bubbles: true, cancelable: true });
    icon.dispatchEvent(later);
    expect(later.defaultPrevented).toBe(false); // fora do gesto o clique direito volta a valer
  });

  it("toque curto avisa o onTap e engole o clique de compatibilidade quando ele age", () => {
    let taps = 0;
    startItemTouchDrag(touchStart(icon, 10, 10), gold(), () => { taps++; return true; });
    const end = fire("touchend", 11, 10); // dedo saiu antes do fantasma subir
    expect(taps).toBe(1);
    expect(end.defaultPrevented).toBe(true); // sem click sintetico: a acao nao sai duas vezes
    expect(menus).toBe(0);
    expect(dropped).toBeNull();
  });

  it("sem View/Use armado o toque curto nao consome nada: o clique de sempre passa", () => {
    let taps = 0;
    startItemTouchDrag(touchStart(icon, 10, 10), gold(), () => { taps++; return false; });
    const end = fire("touchend", 11, 10);
    expect(taps).toBe(1);
    expect(end.defaultPrevented).toBe(false);
  });

  it("segurar ignora o onTap: quem manda e' o menu do item", () => {
    let taps = 0;
    startItemTouchDrag(touchStart(icon, 10, 10), gold(), () => { taps++; return true; });
    vi.advanceTimersByTime(250);
    fire("touchend", 12, 11);
    expect(taps).toBe(0);
    expect(menus).toBe(1);
  });

  it("um gesto so' escuta o documento: touchend limpa os listeners", () => {
    startItemTouchDrag(touchStart(icon, 10, 10), gold());
    vi.advanceTimersByTime(250);
    fire("touchend", 300, 200);
    dropped = null;
    fire("touchmove", 320, 220);
    fire("touchend", 320, 220);
    expect(dropped).toBeNull();
  });
});
