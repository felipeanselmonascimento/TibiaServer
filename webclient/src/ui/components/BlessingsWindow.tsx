import type { GameSession } from "@/core/game/GameSession";
import { ART_BASE } from "../styles/artBase";
import { BLESSING_STORE_ALL_PVE, BLESSING_STORE_ALL_PVP, BLESSING_STORE_SUBACTION } from "@/core/game/Blessings";

/**
 * Janela de blessings (0x9B): lista com icone, contagem (regular + loja) e se esta' ativa,
 * painel de perdas na morte (XP PvP min/max, PvE, equipamento), skull/AoL, promocao e
 * historico. Comprar = abre a loja na categoria de blessings (OPEN_USEFUL_THINGS).
 */
export function BlessingsWindow({ session }: { session: GameSession }) {
  const b = session.blessings;
  const d = b.dialog;
  if (!d) return null;
  const owned = d.blessings.filter((e) => e.count > 0).length;
  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.closeBlessings(); }}>
      <section className="panel-box outfit-window blessings-window" data-testid="blessings-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span>Blessings</span>
          <span className={`muted bless-state-${b.visualState}`} data-testid="bless-summary">{owned}/{d.blessings.length} ativas{b.visualState === 3 ? " · todas" : ""}</span>
          <span className="spacer" />
          <button type="button" title="Fechar" onClick={() => session.closeBlessings()}>×</button>
        </header>
        <div className="bless-body">
          <ul className="bless-list" data-testid="bless-list">
            {d.blessings.map((e) => (
              <li key={e.value} className={e.count > 0 ? "on" : ""}>
                <img src={`${ART_BASE}ui/blessings/bless_${e.value}.png`} alt="" loading="lazy" />
                <span className="bless-name">{e.name}</span>
                <span className="muted">{e.count > 0 ? `x${e.count}` : "—"}{e.storeCount > 0 ? ` (loja ${e.storeCount})` : ""}</span>
                <button type="button" onClick={() => session.buyBlessing(BLESSING_STORE_SUBACTION[e.value] ?? 0)}>comprar</button>
              </li>
            ))}
          </ul>
          <div className="bless-info">
            <table className="kv"><tbody>
              <tr><td>Perda de XP/skill (PvP)</td><td>{d.pvpMinXpLoss}% – {d.pvpMaxXpLoss}%</td></tr>
              <tr><td>Perda de XP/skill (PvE)</td><td>{d.pveXpLoss}%</td></tr>
              <tr><td>Perda de equipamento</td><td>PvP {d.equipPvpLoss}% · PvE {d.equipPveLoss}%</td></tr>
              <tr><td>Promocao</td><td>{d.promoted ? `sim (+${d.promotionReduction}% de reducao)` : "nao"}</td></tr>
              {d.skull && <tr><td>Skull</td><td className="warn">vermelha/preta: perde tudo</td></tr>}
              {d.aol && <tr><td>Amulet of Loss</td><td>protege o equipamento</td></tr>}
            </tbody></table>
            <div className="bless-all">
              <button type="button" onClick={() => session.buyBlessing(BLESSING_STORE_ALL_PVE)}>Comprar todas (PvE)</button>
              <button type="button" onClick={() => session.buyBlessing(BLESSING_STORE_ALL_PVP)}>Comprar todas (PvP)</button>
            </div>
            <b>Historico</b>
            <ul className="plain bless-log" data-testid="bless-log">
              {d.logs.map((l, i) => <li key={i}><span className="muted">{new Date(l.timestamp * 1000).toLocaleString()}</span> {l.message}</li>)}
              {d.logs.length === 0 && <li className="muted">nada ainda</li>}
            </ul>
          </div>
        </div>
        <footer className="outfit-footer"><button type="button" onClick={() => session.closeBlessings()}>Fechar</button></footer>
      </section>
    </div>
  );
}
