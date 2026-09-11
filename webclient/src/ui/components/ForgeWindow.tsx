import { useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { Item } from "@/core/game/Thing";
import { ResourceType } from "@/core/game/LocalPlayer";
import { FORGE_BONUS_NAMES, ForgeAction, type ForgeItem } from "@/core/game/Forge";
import { ItemIcon } from "./ItemIcon";
import "./ForgeWindow.css";

type Tab = "fusion" | "transfer" | "convert" | "history";
const ABAS: Array<[Tab, string]> = [["fusion", "Fusão"], ["transfer", "Transferência"], ["convert", "Conversão"], ["history", "Histórico"]];
const gp = (v: bigint | number) => `${v.toLocaleString("pt-BR")} gp`;

/**
 * Exaltation Forge (0x86 config, 0x87 itens, 0x8A resultado, 0x88 historico -> 0xBF/0xC0).
 *
 * Fundir/transferir NAO exigem estar ao lado da bigorna: o servidor so' checa
 * exaustao de UI, espaco na mochila, os itens e o custo. O que dependia da bigorna
 * era a LISTA, e agora o client pede pelo opcode estendido 119.
 *
 * Tem tudo o que o client de PC tem: fusao (com convergencia, core para melhorar a
 * chance e dust para reduzir a perda de tier), transferencia de tier (doador ->
 * receptor da mesma classe, com convergencia), as tres conversoes (dust -> sliver,
 * sliver -> core, aumentar o limite de dust) e o historico paginado.
 */
export function ForgeWindow({ session, scene }: { session: GameSession; scene: MapScene }) {
  const forge = session.forge;
  const cfg = forge.config;
  const d = forge.data;
  const [tab, setTab] = useState<Tab>("fusion");
  const [pick, setPick] = useState<ForgeItem | null>(null);
  const [convergence, setConvergence] = useState(false);
  const [donor, setDonor] = useState<ForgeItem | null>(null);
  const [receiver, setReceiver] = useState<ForgeItem | null>(null);
  const [improve, setImprove] = useState(false);
  const [tierLoss, setTierLoss] = useState(false);

  const res = (t: number) => session.player.resources.get(t) ?? 0;
  const dust = res(ResourceType.ForgeDust);
  const slivers = res(ResourceType.ForgeSliver);
  const cores = res(ResourceType.ForgeCores);
  const icon = (id: number, size = 28) => {
    const t = scene.things.get(id, ThingCategory.Item);
    return t ? <ItemIcon item={new Item(t)} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={size} draggable={false} center /> : null;
  };
  const name = (id: number) => scene.things.get(id, ThingCategory.Item)?.name ?? `#${id}`;
  const classOf = (id: number) => scene.things.get(id, ThingCategory.Item)?.classification ?? 0;
  const linha = (it: ForgeItem, selected: boolean, onClick: () => void) => (
    <li key={`${it.id}-${it.tier}`} className={selected ? "selected" : ""} onClick={onClick}>
      {icon(it.id)}
      <span>{name(it.id)}</span>
      <em className="forge-tier">T{it.tier}</em>
      <em className="forge-qtd">x{it.count}</em>
    </li>
  );
  const fusionList = convergence ? (d?.convergenceFusion ?? []).flat() : d?.fusion ?? [];
  const transferList = convergence ? d?.convergenceTransfers ?? [] : d?.transfers ?? [];
  const receiversFor = (dn: ForgeItem | null) => dn ? (transferList.find((t) => t.donors.some((x) => x.id === dn.id && x.tier === dn.tier))?.receivers ?? []) : [];
  const chance = cfg ? cfg.baseSuccessRate + (improve ? cfg.bonusSuccessRate : 0) : 0;
  const limparEscolhas = () => { setPick(null); setDonor(null); setReceiver(null); };

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.closeForge(); }}>
      <section className="panel-box outfit-window forge-window" data-testid="forge-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span className="cyclo-title">Exaltation Forge</span>
          <div className="cyclo-tabs">
            {ABAS.map(([id, rotulo]) => (
              <button key={id} type="button" className={tab === id ? "on" : ""}
                onClick={() => { setTab(id); if (id === "history") session.forgeHistory(0); }}>{rotulo}</button>
            ))}
          </div>
          <span className="spacer" />
          <div className="cyclo-chips" data-testid="forge-resources">
            <i>dust <b>{dust}</b>/{d?.dustLevel ?? cfg?.dustLevel ?? 0}</i>
            <i>slivers <b>{slivers}</b></i>
            <i>cores <b>{cores}</b></i>
          </div>
          <button type="button" className="cyclo-x" title="Fechar" onClick={() => session.closeForge()}>×</button>
        </header>

        {forge.result && (
          <div className={`forge-msg ${forge.result.success ? "ok" : "erro"}`} data-testid="forge-result">
            <span>
              {forge.result.action === ForgeAction.Fusion ? "Fusão" : "Transferência"} {forge.result.success ? "deu certo" : "falhou"}
              {": "}{name(forge.result.leftId)} T{forge.result.leftTier} · {name(forge.result.rightId)} T{forge.result.rightTier}
              {forge.result.action === ForgeAction.Fusion && forge.result.bonus > 0 && <> · bônus: {FORGE_BONUS_NAMES[forge.result.bonus]}{forge.result.bonus === 2 ? ` (${forge.result.coreCount})` : ""}</>}
            </span>
            <button type="button" onClick={() => { forge.result = null; session.events.emit("changed"); }}>ok</button>
          </div>
        )}

        {!d && tab !== "history" && (
          <div className="forge-vazio">
            <b>A lista ainda não chegou.</b>
            <span>Ela vem do servidor quando a janela abre. Se continuar vazia, o servidor está sem o script novo: use a bigorna uma vez que ela carrega. Fundir e transferir não exigem estar perto da forja — isso o servidor nunca checou.</span>
          </div>
        )}

        {(tab === "fusion" || tab === "transfer") && (cfg?.convergenceFusion.length ?? 0) > 0 && (
          <button type="button" className={`forge-conv${convergence ? " on" : ""}`}
            onClick={() => { setConvergence((v) => !v); limparEscolhas(); }}>
            {convergence ? "✓ " : ""}convergência <span className="muted">sem risco, mais caro</span>
          </button>
        )}

        {tab === "fusion" && d && (
          <div className="forge-body">
            <ul className="outfit-list forge-list" data-testid="forge-fusion">
              {fusionList.map((it) => linha(it, pick?.id === it.id && pick?.tier === it.tier, () => setPick(it)))}
              {fusionList.length === 0 && <li className="muted">nada para fundir (precisa de 2 iguais, do mesmo tier)</li>}
            </ul>
            <div className="forge-side">
              {pick ? (
                <>
                  <div className="forge-alvo">{icon(pick.id, 40)}<div><b>{name(pick.id)}</b><span className="muted">T{pick.tier} → T{pick.tier + 1}</span></div></div>
                  <div className="forge-kv"><span>Preço</span><b>{gp(convergence ? (cfg?.convergenceFusion.find((p) => p.tier === pick.tier)?.price ?? 0n) : forge.price(classOf(pick.id), pick.tier))}</b></div>
                  <div className="forge-kv"><span>Dust</span><b>{convergence ? cfg?.convergenceFusionDust : cfg?.fusionDust}</b></div>
                  {!convergence && (
                    <>
                      <div className="forge-kv"><span>Chance</span><b className="gold">{chance}%</b></div>
                      <label className="forge-opcao"><input type="checkbox" checked={improve} onChange={(e) => setImprove(e.target.checked)} />
                        <span>usar {forge.coresFor(pick.tier)} core(s) <em>+{cfg?.bonusSuccessRate}% de chance</em></span></label>
                      <label className="forge-opcao"><input type="checkbox" checked={tierLoss} onChange={(e) => setTierLoss(e.target.checked)} />
                        <span>reduzir perda de tier <em>{forge.coresFor(pick.tier)} core(s), −{cfg?.tierLossReduction}%</em></span></label>
                    </>
                  )}
                  <button type="button" className="forge-ok" data-testid="forge-fuse"
                    onClick={() => session.forgeFusion(pick.id, pick.tier, convergence, improve, tierLoss)}>Fundir</button>
                </>
              ) : <div className="muted">escolha um item à esquerda</div>}
            </div>
          </div>
        )}

        {tab === "transfer" && d && (
          <div className="forge-body">
            <ul className="outfit-list forge-list" data-testid="forge-donors">
              <li className="forge-cabeca muted">doador (perde o tier)</li>
              {transferList.flatMap((t) => t.donors).map((it) => linha(it, donor?.id === it.id && donor?.tier === it.tier, () => { setDonor(it); setReceiver(null); }))}
              {transferList.length === 0 && <li className="muted">nenhum doador (precisa de tier 2+)</li>}
            </ul>
            <ul className="outfit-list forge-list">
              <li className="forge-cabeca muted">receptor</li>
              {receiversFor(donor).map((it) => linha(it, receiver?.id === it.id, () => setReceiver(it)))}
              {donor && receiversFor(donor).length === 0 && <li className="muted">sem receptor da mesma classe</li>}
              {!donor && <li className="muted">escolha o doador primeiro</li>}
            </ul>
            <div className="forge-side">
              {donor && receiver ? (
                <>
                  <div className="forge-alvo">{icon(donor.id, 40)}<div><b>{name(donor.id)}</b><span className="muted">T{donor.tier} → T{donor.tier - 1}</span></div></div>
                  <div className="forge-alvo">{icon(receiver.id, 40)}<div><b>{name(receiver.id)}</b><span className="muted">recebe T{donor.tier - 1}</span></div></div>
                  <div className="forge-kv"><span>Preço</span><b>{gp(convergence ? (cfg?.convergenceTransfer.find((p) => p.tier === donor.tier)?.price ?? 0n) : forge.price(classOf(donor.id), donor.tier - 1))}</b></div>
                  <div className="forge-kv"><span>Dust</span><b>{convergence ? cfg?.convergenceTransferDust : cfg?.transferDust}</b></div>
                  <button type="button" className="forge-ok" onClick={() => session.forgeTransfer(donor.id, donor.tier, receiver.id, convergence)}>Transferir</button>
                </>
              ) : <div className="muted">escolha doador e receptor</div>}
            </div>
          </div>
        )}

        {tab === "convert" && cfg && (
          <div className="forge-convert">
            <div className="forge-card">
              <b>Dust → Sliver</b>
              <span className="muted">{cfg.dustToSliverCost} dust viram {cfg.sliverAmount} slivers</span>
              <button type="button" disabled={dust < cfg.dustToSliverCost} onClick={() => session.forgeConvert(ForgeAction.DustToSliver)}>converter</button>
            </div>
            <div className="forge-card">
              <b>Sliver → Core</b>
              <span className="muted">{cfg.sliverToCoreCost} slivers viram 1 exaltation core</span>
              <button type="button" disabled={slivers < cfg.sliverToCoreCost} onClick={() => session.forgeConvert(ForgeAction.SliverToCore)}>converter</button>
            </div>
            <div className="forge-card">
              <b>Aumentar o limite de dust</b>
              <span className="muted">{d?.dustLevel ?? cfg.dustLevel} → {(d?.dustLevel ?? cfg.dustLevel) + 1} (máximo {cfg.maxDust}); custa {cfg.dustPercentUpgrade}% do limite atual</span>
              <button type="button" disabled={(d?.dustLevel ?? cfg.dustLevel) >= cfg.maxDust} onClick={() => session.forgeConvert(ForgeAction.IncreaseLimit)}>aumentar</button>
            </div>
          </div>
        )}

        {tab === "history" && (
          <div className="forge-history">
            {!forge.history && <div className="muted">carregando...</div>}
            {forge.history && (
              <>
                <ul className="plain" data-testid="forge-history">
                  {forge.history.entries.map((h, i) => (
                    <li key={i}>
                      <span className="muted">{new Date(h.createdAt * 1000).toLocaleString("pt-BR")}</span>
                      <span>{h.description}</span>
                      {h.bonus && <em className="forge-bonus" title="saiu com bônus">★</em>}
                    </li>
                  ))}
                  {forge.history.entries.length === 0 && <li className="muted">sem histórico</li>}
                </ul>
                {forge.history.lastPage > 1 && (
                  <div className="forge-paginas">
                    {Array.from({ length: forge.history.lastPage }, (_, p) => (
                      <button key={p} type="button" className={forge.history!.page === p ? "on" : ""} onClick={() => session.forgeHistory(p)}>{p + 1}</button>
                    ))}
                  </div>
                )}
              </>
            )}
          </div>
        )}

        <footer className="outfit-footer">
          <button type="button" onClick={() => session.closeForge()}>Fechar</button>
        </footer>
      </section>
    </div>
  );
}
