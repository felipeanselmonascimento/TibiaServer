import { useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { Item } from "@/core/game/Thing";
import { ResourceType } from "@/core/game/LocalPlayer";
import { FORGE_BONUS_NAMES, ForgeAction, type ForgeItem } from "@/core/game/Forge";
import { ItemIcon } from "./ItemIcon";

type Tab = "fusion" | "transfer" | "convert" | "history";
const gp = (v: bigint | number) => `${v.toLocaleString("en-US")} gp`;

/**
 * Exaltation Forge (0x86 config, 0x87 itens, 0x8A resultado, 0x88 historico -> 0xBF/0xC0):
 * fusao (dois iguais do mesmo tier; core melhora a chance, dust reduz a perda), transferencia
 * de tier (doador -> receptor da mesma classe), conversao dust/sliver/core e limite de dust.
 */
export function ForgeWindow({ session, scene }: { session: GameSession; scene: MapScene }) {
  const forge = session.forge;
  const cfg = forge.config; const d = forge.data;
  const [tab, setTab] = useState<Tab>("fusion");
  const [pick, setPick] = useState<ForgeItem | null>(null);
  const [convergence, setConvergence] = useState(false);
  const [donor, setDonor] = useState<ForgeItem | null>(null);
  const [receiver, setReceiver] = useState<ForgeItem | null>(null);
  const [improve, setImprove] = useState(false);
  const [tierLoss, setTierLoss] = useState(false);
  if (!d) return null;
  const res = (t: number) => session.player.resources.get(t) ?? 0;
  const dust = res(ResourceType.ForgeDust); const slivers = res(ResourceType.ForgeSliver); const cores = res(ResourceType.ForgeCores);
  const icon = (id: number, size = 28) => { const t = scene.things.get(id, ThingCategory.Item); return t ? <ItemIcon item={new Item(t)} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={size} draggable={false} /> : null; };
  const name = (id: number) => scene.things.get(id, ThingCategory.Item)?.name ?? `#${id}`;
  const classOf = (id: number) => scene.things.get(id, ThingCategory.Item)?.classification ?? 0;
  const itemRow = (it: ForgeItem, selected: boolean, onClick: () => void, extra = "") => (
    <li key={`${it.id}-${it.tier}`} className={selected ? "selected" : ""} onClick={onClick}>{icon(it.id)}<span>{name(it.id)} <b>T{it.tier}</b> x{it.count}{extra}</span></li>
  );
  const fusionList = convergence ? d.convergenceFusion.flat() : d.fusion;
  const transferList = convergence ? d.convergenceTransfers : d.transfers;
  const receiversFor = (dn: ForgeItem | null) => dn ? (transferList.find((t) => t.donors.some((x) => x.id === dn.id && x.tier === dn.tier))?.receivers ?? []) : [];
  const chance = cfg ? cfg.baseSuccessRate + (improve ? cfg.bonusSuccessRate : 0) : 0;

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.closeForge(); }}>
      <section className="panel-box outfit-window forge-window" data-testid="forge-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span>Exaltation Forge</span>
          {(["fusion", "transfer", "convert", "history"] as Tab[]).map((t) => <button key={t} type="button" className={tab === t ? "on" : ""} onClick={() => { setTab(t); if (t === "history") session.forgeHistory(0); }}>{{ fusion: "Fusao", transfer: "Transferencia", convert: "Conversao", history: "Historico" }[t]}</button>)}
          <span className="muted" data-testid="forge-resources">dust {dust}/{d.dustLevel} · slivers {slivers} · cores {cores}</span>
          <span className="spacer" />
          <button type="button" title="Fechar" onClick={() => session.closeForge()}>×</button>
        </header>
        {forge.result && (
          <div className={`store-msg ${forge.result.success ? "ok" : "error"}`} data-testid="forge-result">
            {forge.result.action === ForgeAction.Fusion ? "Fusao" : "Transferencia"} {forge.result.success ? "bem-sucedida" : "falhou"}: {name(forge.result.leftId)} T{forge.result.leftTier} · {name(forge.result.rightId)} T{forge.result.rightTier}
            {forge.result.action === ForgeAction.Fusion && forge.result.bonus > 0 && <> · bonus: {FORGE_BONUS_NAMES[forge.result.bonus]}{forge.result.bonus === 2 ? ` (${forge.result.coreCount})` : ""}</>}
            <button type="button" onClick={() => { forge.result = null; session.events.emit("changed"); }}>ok</button>
          </div>
        )}
        {(tab === "fusion" || tab === "transfer") && cfg && cfg.convergenceFusion.length > 0 && (
          <label className="forge-conv"><input type="checkbox" checked={convergence} onChange={(e) => { setConvergence(e.target.checked); setPick(null); setDonor(null); setReceiver(null); }} /> convergencia (sem risco, mais caro)</label>
        )}
        {tab === "fusion" && (
          <div className="forge-body">
            <ul className="outfit-list forge-list" data-testid="forge-fusion">
              {fusionList.map((it) => itemRow(it, pick?.id === it.id && pick?.tier === it.tier, () => setPick(it)))}
              {fusionList.length === 0 && <li className="muted">nada para fundir (precisa de 2 iguais do mesmo tier)</li>}
            </ul>
            <div className="forge-side">
              {pick ? (
                <>
                  <div>{icon(pick.id, 40)} <b>{name(pick.id)}</b> T{pick.tier} → T{pick.tier + 1}</div>
                  <div>Preco: <b>{gp(convergence ? (cfg?.convergenceFusion.find((p) => p.tier === pick.tier)?.price ?? 0n) : forge.price(classOf(pick.id), pick.tier))}</b></div>
                  <div>Dust: {convergence ? cfg?.convergenceFusionDust : cfg?.fusionDust}</div>
                  {!convergence && (
                    <>
                      <div>Chance: <b>{chance}%</b></div>
                      <label><input type="checkbox" checked={improve} onChange={(e) => setImprove(e.target.checked)} /> usar {forge.coresFor(pick.tier)} core(s) (+{cfg?.bonusSuccessRate}%)</label>
                      <label><input type="checkbox" checked={tierLoss} onChange={(e) => setTierLoss(e.target.checked)} /> reduzir perda de tier ({forge.coresFor(pick.tier)} core(s), {cfg?.tierLossReduction}%)</label>
                    </>
                  )}
                  <button type="button" className="btn-ok" data-testid="forge-fuse" onClick={() => session.forgeFusion(pick.id, pick.tier, convergence, improve, tierLoss)}>Fundir</button>
                </>
              ) : <div className="muted">escolha um item</div>}
            </div>
          </div>
        )}
        {tab === "transfer" && (
          <div className="forge-body">
            <ul className="outfit-list forge-list" data-testid="forge-donors">
              {transferList.flatMap((t) => t.donors).map((it) => itemRow(it, donor?.id === it.id && donor?.tier === it.tier, () => { setDonor(it); setReceiver(null); }))}
              {transferList.length === 0 && <li className="muted">nenhum doador (precisa de tier 2+)</li>}
            </ul>
            <ul className="outfit-list forge-list">
              {receiversFor(donor).map((it) => itemRow(it, receiver?.id === it.id, () => setReceiver(it)))}
              {donor && receiversFor(donor).length === 0 && <li className="muted">sem receptor da mesma classe</li>}
            </ul>
            <div className="forge-side">
              {donor && receiver ? (
                <>
                  <div>{name(donor.id)} T{donor.tier} → {name(receiver.id)} T{donor.tier - 1}</div>
                  <div>Preco: <b>{gp(convergence ? (cfg?.convergenceTransfer.find((p) => p.tier === donor.tier)?.price ?? 0n) : forge.price(classOf(donor.id), donor.tier - 1))}</b> · dust {convergence ? cfg?.convergenceTransferDust : cfg?.transferDust}</div>
                  <button type="button" className="btn-ok" onClick={() => session.forgeTransfer(donor.id, donor.tier, receiver.id, convergence)}>Transferir</button>
                </>
              ) : <div className="muted">escolha doador e receptor</div>}
            </div>
          </div>
        )}
        {tab === "convert" && cfg && (
          <div className="forge-convert">
            <div><b>Dust → Sliver</b> <span className="muted">{cfg.dustToSliverCost} dust → {cfg.sliverAmount} slivers</span> <button type="button" disabled={dust < cfg.dustToSliverCost} onClick={() => session.forgeConvert(ForgeAction.DustToSliver)}>converter</button></div>
            <div><b>Sliver → Core</b> <span className="muted">{cfg.sliverToCoreCost} slivers → 1 exaltation core</span> <button type="button" disabled={slivers < cfg.sliverToCoreCost} onClick={() => session.forgeConvert(ForgeAction.SliverToCore)}>converter</button></div>
            <div><b>Aumentar limite de dust</b> <span className="muted">{d.dustLevel} → {d.dustLevel + 1} (max {cfg.maxDust}); custa {cfg.dustPercentUpgrade}% do limite atual</span> <button type="button" disabled={d.dustLevel >= cfg.maxDust} onClick={() => session.forgeConvert(ForgeAction.IncreaseLimit)}>aumentar</button></div>
          </div>
        )}
        {tab === "history" && (
          <div className="forge-history">
            {!forge.history && <div className="muted">carregando...</div>}
            {forge.history && (
              <>
                <ul className="plain" data-testid="forge-history">
                  {forge.history.entries.map((h, i) => <li key={i}><span className="muted">{new Date(h.createdAt * 1000).toLocaleString()}</span> {h.description}{h.bonus ? " ★" : ""}</li>)}
                  {forge.history.entries.length === 0 && <li className="muted">sem historico</li>}
                </ul>
                {forge.history.lastPage > 1 && <div className="store-pages">{Array.from({ length: forge.history.lastPage }, (_, p) => <button key={p} type="button" className={forge.history!.page === p ? "on" : ""} onClick={() => session.forgeHistory(p)}>{p + 1}</button>)}</div>}
              </>
            )}
          </div>
        )}
        <footer className="outfit-footer"><button type="button" onClick={() => session.closeForge()}>Fechar</button></footer>
      </section>
    </div>
  );
}
