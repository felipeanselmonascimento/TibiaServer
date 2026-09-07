import { useState, type ReactNode } from "react";
import type { GameSession } from "@/core/game/GameSession";
import { AUTO_TARGET_MODES, POTIONS, defaultShooterProfile, type HelperConfig } from "@/core/helper/HelperConfig";
import type { SpellInfo } from "@/core/helper/SpellCatalog";

const PERCENTS = [5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100];

function Num({ value, onChange, min = 0, max = 100, width = 52, testId }: { value: number; onChange(v: number): void; min?: number; max?: number; width?: number; testId?: string }) {
  return <input type="number" className="hp-num" style={{ width }} min={min} max={max} value={value} data-testid={testId} onChange={(e) => onChange(Math.max(min, Math.min(max, Number(e.target.value) || 0)))} />;
}

function SpellSelect({ value, spells, onChange, testId }: { value: number; spells: SpellInfo[]; onChange(id: number): void; testId?: string }) {
  return (
    <select className="hp-spell" value={value} data-testid={testId} onChange={(e) => onChange(Number(e.target.value))}>
      <option value={0}>— nenhuma —</option>
      {spells.map((s) => <option key={s.id} value={s.id}>{s.name} ({s.words})</option>)}
    </select>
  );
}

function Section({ title, children, right }: { title: string; children: ReactNode; right?: ReactNode }) {
  return (
    <section className="hp-section">
      <header><span>{title}</span><span className="spacer" />{right}</header>
      {children}
    </section>
  );
}

/**
 * Janela do Helper (port do mods/game_helper do .exe): cura por spell/potion, mana training,
 * auto haste, ferramentas, sio em amigo, shooter com presets e auto target. Toda alteracao
 * vai direto para `session.helper.update` (que persiste no browser por personagem).
 */
export function HelperWindow({ session, onClose }: { session: GameSession; onClose(): void }) {
  const h = session.helper;
  const c = h.config;
  const upd = (fn: (c: HelperConfig) => void) => h.update(fn);
  const healing = h.healingSpells();
  const offensive = h.offensiveSpells();
  const profile = h.profile;
  const profileNames = Object.keys(c.shooterProfiles);
  const [io, setIo] = useState<string | null>(null);

  const newProfile = () => {
    const name = window.prompt("Nome do preset:", `Preset ${profileNames.length + 1}`)?.trim();
    if (!name || c.shooterProfiles[name]) return;
    upd((cfg) => { cfg.shooterProfiles[name] = defaultShooterProfile(); cfg.selectedShooterProfile = name; });
  };
  const renameProfile = () => {
    const name = window.prompt("Novo nome:", c.selectedShooterProfile)?.trim();
    if (!name || name === c.selectedShooterProfile || c.shooterProfiles[name]) return;
    upd((cfg) => { cfg.shooterProfiles[name] = cfg.shooterProfiles[cfg.selectedShooterProfile]!; delete cfg.shooterProfiles[cfg.selectedShooterProfile]; cfg.selectedShooterProfile = name; });
  };
  const removeProfile = () => {
    if (profileNames.length <= 1 || !window.confirm(`Apagar o preset "${c.selectedShooterProfile}"?`)) return;
    upd((cfg) => { delete cfg.shooterProfiles[cfg.selectedShooterProfile]; cfg.selectedShooterProfile = Object.keys(cfg.shooterProfiles)[0]!; });
  };

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) onClose(); }}>
      <section className="panel-box outfit-window helper-window" data-testid="helper-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span>Helper</span>
          <span className="muted">{session.player.name}</span>
          <button type="button" className={`hp-master ${h.enabled ? "on" : "off"}`} data-testid="helper-master" onClick={() => h.setEnabled(!h.enabled)}>{h.enabled ? "Ligado" : "Desligado"}</button>
          <span className="muted hp-last" data-testid="helper-last">{h.status.lastAction}</span>
          <span className="spacer" />
          <button type="button" onClick={() => setIo(io === null ? h.toJSON() : null)}>Exportar/Importar</button>
          <button type="button" title="Fechar" onClick={onClose}>×</button>
        </header>
        {io !== null && (
          <div className="hp-io">
            <textarea value={io} onChange={(e) => setIo(e.target.value)} spellCheck={false} />
            <div className="actions">
              <button type="button" onClick={() => { void navigator.clipboard?.writeText(io); }}>Copiar</button>
              <button type="button" onClick={() => { h.load(io); h.update(() => { /* persiste */ }); setIo(null); }}>Aplicar</button>
              <button type="button" onClick={() => setIo(null)}>Fechar</button>
            </div>
          </div>
        )}
        <div className="hp-body">
          <div className="hp-col">
            <Section title="Cura por spell">
              <table className="hp-table"><tbody>
                {c.spells.map((s, i) => (
                  <tr key={i}>
                    <td><SpellSelect value={s.id} spells={healing} testId={`heal-spell-${i}`} onChange={(id) => upd((cfg) => { cfg.spells[i]!.id = id; })} /></td>
                    <td>vida ≤ <Num value={s.percent} testId={`heal-percent-${i}`} onChange={(v) => upd((cfg) => { cfg.spells[i]!.percent = v; })} />%</td>
                  </tr>
                ))}
              </tbody></table>
            </Section>
            <Section title="Potions">
              <table className="hp-table"><tbody>
                {c.potions.map((p, i) => (
                  <tr key={i}>
                    <td>
                      <select className="hp-spell" value={p.id} data-testid={`potion-${i}`} onChange={(e) => upd((cfg) => { const id = Number(e.target.value); cfg.potions[i]!.id = id; if (POTIONS.find((x) => x.id === id)?.type === "mana") cfg.potions[i]!.priority = 2; else if (cfg.potions[i]!.priority === 2) cfg.potions[i]!.priority = 0; })}>
                        <option value={0}>— nenhuma —</option>
                        {POTIONS.map((x) => <option key={x.id} value={x.id}>{x.name}</option>)}
                      </select>
                    </td>
                    <td>{p.priority === 2 ? "mana" : "vida"} ≤ <Num value={p.percent} testId={`potion-percent-${i}`} onChange={(v) => upd((cfg) => { cfg.potions[i]!.percent = v; })} />%</td>
                    <td>
                      {p.priority !== 2 && (
                        <select value={p.priority} title="ordem entre potions de vida" onChange={(e) => upd((cfg) => { cfg.potions[i]!.priority = Number(e.target.value); })}>
                          <option value={0}>1a</option><option value={1}>2a</option>
                        </select>
                      )}
                    </td>
                  </tr>
                ))}
              </tbody></table>
              <div className="muted hp-hint">Conta o que esta' equipado e nas mochilas abertas.</div>
            </Section>
            <Section title="Mana training" right={<label><input type="checkbox" checked={c.training[0]?.enabled ?? false} onChange={(e) => upd((cfg) => { cfg.training[0]!.enabled = e.target.checked; if (e.target.checked) cfg.haste[0]!.enabled = false; })} /> ligar</label>}>
              <SpellSelect value={c.training[0]?.id ?? 0} spells={healing} onChange={(id) => upd((cfg) => { cfg.training[0]!.id = id; })} />
              <span> mana ≥ </span>
              <select value={c.training[0]?.percent ?? 0} onChange={(e) => upd((cfg) => { cfg.training[0]!.percent = Number(e.target.value); })}>
                {[0, ...PERCENTS].map((v) => <option key={v} value={v}>{v}%</option>)}
              </select>
            </Section>
            <Section title="Auto haste" right={<label><input type="checkbox" data-testid="haste-enable" checked={c.haste[0]?.enabled ?? false} onChange={(e) => upd((cfg) => { cfg.haste[0]!.enabled = e.target.checked; if (e.target.checked) cfg.training[0]!.enabled = false; })} /> ligar</label>}>
              <SpellSelect value={c.haste[0]?.id ?? 0} spells={healing.filter((s) => s.duration > 0)} testId="haste-spell" onChange={(id) => upd((cfg) => { cfg.haste[0]!.id = id; })} />
              <label className="hp-inline"><input type="checkbox" checked={c.haste[0]?.safecast ?? false} onChange={(e) => upd((cfg) => { cfg.haste[0]!.safecast = e.target.checked; })} /> tambem em PZ</label>
            </Section>
            <Section title="Outras ferramentas">
              <label className="hp-inline"><input type="checkbox" checked={c.autoChangeGold} onChange={(e) => upd((cfg) => { cfg.autoChangeGold = e.target.checked; })} /> trocar moedas</label>
              <label className="hp-inline"><input type="checkbox" checked={c.autoEatFood} onChange={(e) => upd((cfg) => { cfg.autoEatFood = e.target.checked; })} /> comer sozinho</label>
              <label className="hp-inline"><input type="checkbox" checked={c.autoReconnect} onChange={(e) => upd((cfg) => { cfg.autoReconnect = e.target.checked; })} /> reconectar sozinho</label>
            </Section>
            <Section title="Cura em amigo (party)">
              <table className="hp-table"><tbody>
                {c.friendhealing.map((f, i) => (
                  <tr key={`s${i}`}>
                    <td>sio</td>
                    <td><input className="hp-name" placeholder="nome" value={f.name} onChange={(e) => upd((cfg) => { cfg.friendhealing[i]!.name = e.target.value; })} /></td>
                    <td>vida ≤ <Num value={f.percent} onChange={(v) => upd((cfg) => { cfg.friendhealing[i]!.percent = v; })} />%</td>
                    <td><input type="checkbox" checked={f.enabled} onChange={(e) => upd((cfg) => { cfg.friendhealing[i]!.enabled = e.target.checked; })} /></td>
                  </tr>
                ))}
                {c.gransiohealing.map((f, i) => (
                  <tr key={`g${i}`}>
                    <td>gran sio</td>
                    <td><input className="hp-name" placeholder="nome" value={f.name} onChange={(e) => upd((cfg) => { cfg.gransiohealing[i]!.name = e.target.value; })} /></td>
                    <td>vida ≤ <Num value={f.percent} onChange={(v) => upd((cfg) => { cfg.gransiohealing[i]!.percent = v; })} />%</td>
                    <td><input type="checkbox" checked={f.enabled} onChange={(e) => upd((cfg) => { cfg.gransiohealing[i]!.enabled = e.target.checked; })} /></td>
                  </tr>
                ))}
              </tbody></table>
            </Section>
          </div>
          <div className="hp-col hp-col-wide">
            <Section title="Shooter" right={<label><input type="checkbox" data-testid="shooter-enable" checked={c.magicShooterEnabled} onChange={(e) => upd((cfg) => { cfg.magicShooterEnabled = e.target.checked; })} /> ligar</label>}>
              <div className="hp-row">
                <span>Preset</span>
                <select value={c.selectedShooterProfile} data-testid="shooter-preset" onChange={(e) => upd((cfg) => { cfg.selectedShooterProfile = e.target.value; })}>
                  {profileNames.map((n) => <option key={n} value={n}>{n}</option>)}
                </select>
                <button type="button" onClick={newProfile}>Novo</button>
                <button type="button" onClick={renameProfile}>Renomear</button>
                <button type="button" onClick={removeProfile} disabled={profileNames.length <= 1}>Apagar</button>
              </div>
              <div className="hp-row">
                <label className="hp-inline"><input type="checkbox" checked={c.magicShooterStrictOrder} onChange={(e) => upd((cfg) => { cfg.magicShooterStrictOrder = e.target.checked; })} /> ordem estrita</label>
                <label className="hp-inline"><input type="checkbox" checked={c.magicShooterHotkeyPriority} onChange={(e) => upd((cfg) => { cfg.magicShooterHotkeyPriority = e.target.checked; })} /> hotkey tem prioridade</label>
              </div>
              <table className="hp-table hp-shooter"><thead><tr><th>Spell</th><th>mana ≥</th><th>bichos</th><th>prio</th><th>opcoes</th></tr></thead><tbody>
                {profile.spells.map((s, i) => (
                  <tr key={i} className={h.status.turnSlot === i && c.magicShooterEnabled ? "turn" : ""}>
                    <td><SpellSelect value={s.id} spells={offensive} testId={`shooter-spell-${i}`} onChange={(id) => upd((cfg) => { cfg.shooterProfiles[cfg.selectedShooterProfile]!.spells[i]!.id = id; })} /></td>
                    <td><Num value={s.percent} width={46} onChange={(v) => upd((cfg) => { cfg.shooterProfiles[cfg.selectedShooterProfile]!.spells[i]!.percent = v; })} /></td>
                    <td><Num value={s.creatures} width={40} min={1} max={20} testId={`shooter-creatures-${i}`} onChange={(v) => upd((cfg) => { cfg.shooterProfiles[cfg.selectedShooterProfile]!.spells[i]!.creatures = v; })} /></td>
                    <td><Num value={s.priority} width={40} min={1} max={9} onChange={(v) => upd((cfg) => { cfg.shooterProfiles[cfg.selectedShooterProfile]!.spells[i]!.priority = v; })} /></td>
                    <td className="hp-opts">
                      <label title="solta mesmo com 1 bicho"><input type="checkbox" checked={s.forceCast} onChange={(e) => upd((cfg) => { cfg.shooterProfiles[cfg.selectedShooterProfile]!.spells[i]!.forceCast = e.target.checked; })} />forcar</label>
                      <label title="fora da rotacao (ordem estrita)"><input type="checkbox" checked={s.outOfCycle} onChange={(e) => upd((cfg) => { cfg.shooterProfiles[cfg.selectedShooterProfile]!.spells[i]!.outOfCycle = e.target.checked; })} />fora do ciclo</label>
                      <label title="repete a cada N voltas">a cada <Num value={s.repeatEvery} width={36} max={9} onChange={(v) => upd((cfg) => { cfg.shooterProfiles[cfg.selectedShooterProfile]!.spells[i]!.repeatEvery = v; })} /></label>
                      {h.catalog.get(s.id)?.castOnPosition && (
                        <select value={s.castMode} onChange={(e) => upd((cfg) => { cfg.shooterProfiles[cfg.selectedShooterProfile]!.spells[i]!.castMode = Number(e.target.value); })}>
                          <option value={0}>no alvo</option><option value={1}>na posicao do alvo</option><option value={2}>em mim</option>
                        </select>
                      )}
                    </td>
                  </tr>
                ))}
              </tbody></table>
              <table className="hp-table hp-shooter"><thead><tr><th>Runa</th><th>bichos</th><th>opcoes</th></tr></thead><tbody>
                {profile.runes.map((r, i) => (
                  <tr key={i}>
                    <td>
                      <select className="hp-spell" value={r.id} data-testid={`shooter-rune-${i}`} onChange={(e) => upd((cfg) => { cfg.shooterProfiles[cfg.selectedShooterProfile]!.runes[i]!.id = Number(e.target.value); })}>
                        <option value={0}>— nenhuma —</option>
                        {h.catalog.runes.map((x) => <option key={x.itemId} value={x.itemId}>{x.name}{h.hasItem(x.itemId) ? "" : " (sem)"}</option>)}
                      </select>
                    </td>
                    <td><Num value={r.creatures} width={40} min={1} max={20} onChange={(v) => upd((cfg) => { cfg.shooterProfiles[cfg.selectedShooterProfile]!.runes[i]!.creatures = v; })} /></td>
                    <td className="hp-opts">
                      <label><input type="checkbox" checked={r.forceCast} onChange={(e) => upd((cfg) => { cfg.shooterProfiles[cfg.selectedShooterProfile]!.runes[i]!.forceCast = e.target.checked; })} />forcar</label>
                      {h.catalog.rune(r.id)?.area && (
                        <select value={r.castMode} onChange={(e) => upd((cfg) => { cfg.shooterProfiles[cfg.selectedShooterProfile]!.runes[i]!.castMode = Number(e.target.value); })}>
                          <option value={0}>melhor alvo</option><option value={1}>na posicao do alvo</option><option value={2}>em mim</option>
                        </select>
                      )}
                    </td>
                  </tr>
                ))}
              </tbody></table>
            </Section>
            <Section title="Auto target" right={<label><input type="checkbox" data-testid="target-enable" checked={c.autoTargetEnabled} onChange={(e) => upd((cfg) => { cfg.autoTargetEnabled = e.target.checked; })} /> ligar</label>}>
              <select value={c.autoTargetMode} data-testid="target-mode" onChange={(e) => upd((cfg) => { cfg.autoTargetMode = Number(e.target.value); })}>
                {AUTO_TARGET_MODES.map((m) => <option key={m.value} value={m.value}>{m.label}</option>)}
              </select>
              <span className="muted hp-hint"> alvo: {h.status.targetName || "—"}</span>
              <div className="muted hp-hint">Shooter e auto target desligam sozinhos ao entrar em zona de protecao.</div>
            </Section>
          </div>
        </div>
      </section>
    </div>
  );
}
