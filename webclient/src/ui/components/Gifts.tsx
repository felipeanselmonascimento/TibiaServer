import { useEffect, useRef, useState } from "react";
import type { GameSession, Gift } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Item } from "@/core/game/Thing";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { ItemIcon } from "./ItemIcon";
import "./Gifts.css";

const ART = `${import.meta.env.BASE_URL}ui/gifts/`;
/** mesma ordem de OPTIONS no level_reward_gift.lua (indice 1..7) */
const WEAPONS = [
  { item: 28557, name: "Exercise Wand", voc: "Sorcerer" },
  { item: 28556, name: "Exercise Rod", voc: "Druid" },
  { item: 28555, name: "Exercise Bow", voc: "Paladin" },
  { item: 28552, name: "Exercise Sword", voc: "Knight" },
  { item: 28554, name: "Exercise Club", voc: "Knight" },
  { item: 28553, name: "Exercise Axe", voc: "Knight" },
  { item: 50293, name: "Exercise Wraps", voc: "Monk" },
];
const POUCH_ID = 23721;

if (typeof Image !== "undefined") for (const n of ["reward-up", "reward-down"]) new Image().src = `${ART}${n}.png`;

function ItemPic({ id, scene, size = 32 }: { id: number; scene: MapScene; size?: number }) {
  const type = scene.things.get(id, ThingCategory.Item);
  if (!type) return null;
  return <span className="gift-item" style={{ width: size, height: size }}><ItemIcon item={new Item(type)} sheets={scene.sheets} sheetUrl={(f) => scene.sheetUrl(f)} draggable={false} /></span>;
}

/**
 * Caixa de presente no canto inferior direito do mapa (port do rubinotRewardPanel do
 * RubinOT: arte reward-up/down 50x50 + brilho animado). Aparece enquanto o servidor
 * tiver presente pendente; toca o "plin" na primeira vez que aparece na sessao.
 */
export function GiftButton({ session }: { session: GameSession }) {
  const n = session.gifts.pending.length;
  const played = useRef(false);
  useEffect(() => {
    if (played.current) return;
    played.current = true;
    try { const a = new Audio(`${ART}notify.ogg`); a.volume = 0.6; void a.play().catch(() => { /* autoplay bloqueado ate' o 1o clique */ }); } catch { /* sem audio */ }
  }, []);
  return (
    <button type="button" className={`gift-btn ${session.gifts.open ? "down" : ""}`} data-testid="gift-button" title={n === 1 ? "Voce tem um presente" : `Voce tem ${n} presentes`} aria-label="Presentes" onClick={() => session.openGifts()}>
      <span className="gift-glow" />
      <span className="gift-art" />
      {n > 1 && <span className="gift-badge">{n}</span>}
    </button>
  );
}

function PouchGift({ session, scene }: { session: GameSession; scene: MapScene }) {
  return (
    <section className="gift-card" data-testid="gift-pouch">
      <div className="gift-card-pic"><ItemPic id={POUCH_ID} scene={scene} size={48} /></div>
      <div className="gift-card-body">
        <div className="gift-card-kicker">Presente</div>
        <div className="gift-card-name">Loot Pouch</div>
        <p className="gift-card-desc">A bolsa do seu loot. Tudo que voce mata cai nela sozinho, de longe, e ela fica na sua purse. Sem custo.</p>
      </div>
      <button type="button" className="gift-take" data-testid="gift-take-pouch" onClick={() => session.giftTake("pouch")}>Pegar</button>
    </section>
  );
}

function ExerciseGift({ session, scene, gift }: { session: GameSession; scene: MapScene; gift: Extract<Gift, { key: "exercise" }> }) {
  const [picked, setPicked] = useState<number>(gift.recommended);
  const chosen = WEAPONS[picked - 1];
  return (
    <section className="gift-card exercise" data-testid="gift-exercise">
      <div className="gift-card-body wide">
        <div className="gift-card-kicker">Presente de level 15</div>
        <div className="gift-card-name">Escolha uma exercise weapon</div>
        <p className="gift-card-desc">Uma arma de treino com <b>{gift.charges.toLocaleString("pt-BR")}</b> cargas, presa ao seu personagem. A da sua vocacao vem marcada.</p>
        <div className="gift-slots">
          {WEAPONS.map((w, i) => {
            const idx = i + 1;
            const rec = idx === gift.recommended;
            return (
              <button type="button" key={w.item} className={`gift-slot ${picked === idx ? "sel" : ""} ${rec ? "rec" : ""}`} title={`${w.name} (${w.voc})`} data-testid={`gift-weapon-${idx}`} onClick={() => setPicked(idx)}>
                <ItemPic id={w.item} scene={scene} size={40} />
                {rec && <span className="gift-rec">Recomendada</span>}
              </button>
            );
          })}
        </div>
        <div className="gift-card-foot">
          <span className="gift-chosen">{chosen ? `${chosen.name} · ${chosen.voc}` : ""}</span>
          <span className="spacer" />
          <button type="button" className="gift-take" data-testid="gift-claim-weapon" onClick={() => session.giftClaimWeapon(picked)}>Pegar</button>
        </div>
      </div>
    </section>
  );
}

/** Janela de presentes: um card por presente pendente; pegar entrega na purse. */
export function GiftsWindow({ session, scene }: { session: GameSession; scene: MapScene }) {
  const g = session.gifts;
  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.closeGifts(); }}>
      <section className="gifts" data-testid="gifts-window" onMouseDown={(e) => e.stopPropagation()}>
        <header className="gifts-head">
          <span className="gifts-art" />
          <div className="gifts-brand"><span className="gifts-title">Presentes</span><span className="gifts-sub">{g.pending.length === 1 ? "1 presente esperando por voce" : `${g.pending.length} presentes esperando por voce`}</span></div>
          <span className="spacer" />
          <button type="button" className="ghost close" title="Fechar" onClick={() => session.closeGifts()}>×</button>
        </header>
        <div className="gifts-list">
          {g.pending.map((gift) => gift.key === "pouch" ? <PouchGift key="pouch" session={session} scene={scene} /> : <ExerciseGift key="exercise" session={session} scene={scene} gift={gift} />)}
          {g.pending.length === 0 && <div className="gifts-empty">Nada pendente. O que voce pegou esta' na sua purse.</div>}
        </div>
        <div className="gifts-foot">O que voce pega vai para a <b>purse</b>, o botao abaixo dos pes no inventario.</div>
      </section>
    </div>
  );
}
