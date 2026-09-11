import { useEffect, useMemo, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { Item } from "@/core/game/Thing";
import { MODIFY_COST, MODIFY_MIN_LEVEL, perkTexto, type PerkChoice, type ProficiencyTable } from "@/core/game/Proficiency";
import { ResourceType } from "@/core/game/LocalPlayer";
import { ItemIcon } from "./ItemIcon";
import "./ProficiencyWindow.css";

/** a tabela e' grande (100 KB) e so' serve nesta janela: busca na 1a abertura e fica */
function useTabela(session: GameSession): { pronta: boolean; erro: string } {
  const [estado, setEstado] = useState({ pronta: session.proficiency.table !== null, erro: "" });
  useEffect(() => {
    if (session.proficiency.table) return;
    let vivo = true;
    fetch(`${import.meta.env.BASE_URL}data/proficiencies.json`)
      .then((r) => (r.ok ? r.json() : Promise.reject(new Error(`HTTP ${r.status}`))))
      .then((t: ProficiencyTable) => { if (!vivo) return; session.proficiency.table = t; setEstado({ pronta: true, erro: "" }); })
      .catch((e: Error) => { if (vivo) setEstado({ pronta: false, erro: e.message }); });
    return () => { vivo = false; };
  }, [session]);
  return estado;
}

/**
 * Weapon Proficiency (0xC4/0x5C, acoes pelo 0xB3).
 *
 * A arma ganha experiencia batendo; cada nivel abre uma fileira de bonus e o jogador
 * escolhe UM de cada fileira. O servidor guarda a escolha (acao 0x03) e aplica quando
 * a arma esta' na mao. A esquerda ficam as armas que o jogador ja' treinou (as que o
 * servidor mandou), a direita a arvore da escolhida.
 */
export function ProficiencyWindow({ session, scene }: { session: GameSession; scene: MapScene }) {
  const prof = session.proficiency;
  const { pronta, erro } = useTabela(session);
  const [rascunho, setRascunho] = useState<PerkChoice[] | null>(null);
  /** celula que o jogador tocou querendo desfazer (pergunta antes de tirar) */
  const [remover, setRemover] = useState<PerkChoice | null>(null);
  /** celula que o jogador quer TROCAR pelo Modify (pergunta antes, porque gasta dust) */
  const [trocar, setTrocar] = useState<PerkChoice | null>(null);

  const armas = useMemo(
    () => [...prof.weapons.values()].sort((a, b) => b.experience - a.experience),
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [prof.version],
  );
  const arma = prof.selected && prof.weapons.has(prof.selected) ? prof.selected : armas[0]?.weaponId ?? 0;
  const estado = arma ? prof.weapons.get(arma) : undefined;
  const arvore = pronta && arma ? prof.tree(arma) : undefined;
  const nivel = arma ? prof.level(arma) : 0;
  const progresso = arma ? prof.progress(arma) : null;
  const escolhas = rascunho ?? estado?.perks ?? [];
  const mudou = rascunho !== null && JSON.stringify(rascunho) !== JSON.stringify(estado?.perks ?? []);

  const trocasFeitas = arma ? (prof.mods.get(arma)?.length ?? 0) : 0;
  const custoTroca = MODIFY_COST[Math.min(trocasFeitas, MODIFY_COST.length - 1)] ?? 0;
  const dust = session.player.resources.get(ResourceType.ForgeDust) ?? 0;

  const nomeDaArma = (id: number) => scene.things.get(id, ThingCategory.Item)?.name || `#${id}`;
  const icone = (id: number) => {
    const tipo = scene.things.get(id, ThingCategory.Item);
    if (!tipo) return null;
    return <ItemIcon item={new Item(tipo)} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={32} draggable={false} center />;
  };
  const escolhaDoNivel = (level: number) => escolhas.find((e) => e.level === level)?.index;
  /** ja' esta' no servidor (nao e' rascunho) */
  const salvo = (level: number, index: number) => (estado?.perks ?? []).some((e) => e.level === level && e.index === index);
  const escolher = (level: number, index: number) => {
    setRemover(null);
    // tocar de novo no que ja' esta' escolhido pergunta se quer tirar, em vez de
    // trocar em silencio por outro
    if (escolhaDoNivel(level) === index) { setRemover({ level, index }); return; }
    const resto = escolhas.filter((e) => e.level !== level);
    setRascunho([...resto, { level, index }].sort((a, b) => a.level - b.level));
  };
  const tirar = (level: number) => {
    setRascunho(escolhas.filter((e) => e.level !== level));
    setRemover(null);
  };
  /** experiencia que abre a fileira (nivel do fio, base zero) */
  const limiar = (level: number) => {
    const par = prof.table?.itens[String(arma)];
    return (par && prof.table?.xp[par[1]]?.[level]) || 0;
  };

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.closeProficiency(); }}>
      <section className="panel-box outfit-window prof-window" data-testid="proficiency-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span className="cyclo-title">Proficiência</span>
          <div className="cyclo-chips">
            <i>armas <b>{armas.length}</b></i>
            {arma > 0 && <i>nível <b>{nivel}</b>/{arvore?.niveis.length ?? "?"}</i>}
          </div>
          <span className="spacer" />
          <button type="button" className="cyclo-x" title="Fechar" onClick={() => session.closeProficiency()}>×</button>
        </header>

        <div className="prof-body">
          <ul className="outfit-list prof-armas" data-testid="prof-armas">
            {armas.map((w) => (
              <li key={w.weaponId} className={w.weaponId === arma ? "selected" : ""}
                onClick={() => { prof.selected = w.weaponId; setRascunho(null); session.events.emit("changed"); }}>
                {icone(w.weaponId)}
                <span>{nomeDaArma(w.weaponId)}</span>
                <em className="count has">{prof.level(w.weaponId)}</em>
              </li>
            ))}
            {armas.length === 0 && <li className="muted">nenhuma arma treinada ainda</li>}
          </ul>

          <div className="prof-arvore" data-testid="prof-arvore">
            {!pronta && !erro && <div className="sheet-empty muted">carregando a tabela...</div>}
            {erro && <div className="sheet-empty muted">não deu para carregar a tabela ({erro})</div>}
            {pronta && armas.length === 0 && (
              <div className="sheet-empty muted">Bata com uma arma para começar a treinar a proficiência dela.</div>
            )}
            {pronta && arma > 0 && !arvore && <div className="sheet-empty muted">esta arma não tem árvore de proficiência</div>}
            {pronta && arvore && estado && (
              <>
                <div className="prof-topo">
                  <div className="prof-nome">
                    {icone(arma)}
                    <div>
                      <b>{nomeDaArma(arma)}</b>
                      <span className="muted">{arvore.nome}</span>
                    </div>
                  </div>
                  <div className="prof-xp">
                    {progresso
                      ? <>
                        <div className="prog-top"><span>nível {nivel}</span><span><b>{progresso.atual.toLocaleString("pt-BR")}</b> / {progresso.alvo.toLocaleString("pt-BR")}</span></div>
                        <div className="prog-bar"><i style={{ width: `${Math.min(100, (progresso.atual / Math.max(1, progresso.alvo)) * 100)}%` }} /></div>
                      </>
                      : <div className="prog-top"><span>nível máximo</span><span><b>{estado.experience.toLocaleString("pt-BR")}</b> de experiência</span></div>}
                  </div>
                </div>

                <div className="prof-niveis">
                  {arvore.niveis.map((perks, level) => {
                    // `level` e' o do fio (base zero); na tela a fileira se chama level+1
                    const liberado = level < nivel;
                    const escolhido = escolhaDoNivel(level);
                    const falta = Math.max(0, limiar(level) - estado.experience);
                    return (
                      <div key={level} className={`prof-nivel${liberado ? " aberto" : " trancado"}`}>
                        <span className="prof-nivel-n" title={liberado ? `nível ${level + 1} alcançado` : `nível ${level + 1} trancado`}>
                          {liberado ? level + 1 : "🔒"}
                        </span>
                        <div className="prof-perks">
                          {perks.map((_perk, idx) => {
                            const perk = prof.perkAt(arma, level, idx) ?? _perk;
                            const trocada = !!prof.modOf(arma, level, idx);
                            return (
                            <span key={idx} className="prof-celula">
                              <button type="button" disabled={!liberado}
                                className={`prof-perk${escolhido === idx ? " on" : ""}${escolhido === idx && !salvo(level, idx) ? " rascunho" : ""}${trocada ? " trocada" : ""}`}
                                title={!liberado ? `abre no nível ${level + 1}` : escolhido === idx ? "tocar de novo para tirar" : "escolher"}
                                onClick={() => liberado && escolher(level, idx)}>
                                {escolhido === idx && <em className="prof-marca">{salvo(level, idx) ? "✓" : "•"}</em>}
                                {perkTexto(perk, (id) => session.helper.catalog.get(id)?.name)}
                              </button>
                              {liberado && (trocada
                                ? <button type="button" className="prof-troca" title="voltar ao bônus original (de graça)"
                                  onClick={() => session.restoreProficiencyPerk(arma, level, idx)}>↺</button>
                                : <button type="button" className="prof-troca" title={`trocar por outro bônus — ${MODIFY_COST[trocasFeitas] ?? MODIFY_COST[1]} dust`}
                                  onClick={() => setTrocar({ level, index: idx })}>⟳</button>)}
                            </span>
                            );
                          })}
                        </div>
                        {!liberado && (
                          <span className="prof-falta">{falta > 0 ? `faltam ${falta.toLocaleString("pt-BR")}` : "trancado"}</span>
                        )}
                        {trocar?.level === level && (
                          <div className="prof-remover">
                            <span>Trocar por outro bônus? Custa <b>{custoTroca.toLocaleString("pt-BR")}</b> dust (você tem {dust.toLocaleString("pt-BR")})</span>
                            <button type="button" className="sim" disabled={dust < custoTroca || nivel < MODIFY_MIN_LEVEL}
                              onClick={() => { session.modifyProficiencyPerk(arma, trocar.level, trocar.index); setTrocar(null); }}>Trocar</button>
                            <button type="button" onClick={() => setTrocar(null)}>Cancelar</button>
                          </div>
                        )}
                        {remover?.level === level && (
                          <div className="prof-remover">
                            <span>Tirar esta escolha?</span>
                            <button type="button" className="sim" onClick={() => tirar(level)}>Tirar</button>
                            <button type="button" onClick={() => setRemover(null)}>Cancelar</button>
                          </div>
                        )}
                      </div>
                    );
                  })}
                </div>
              </>
            )}
          </div>
        </div>

        <footer className="outfit-footer">
          <span className="muted prof-aviso">
            {mudou ? "escolha nova — salve para o servidor aplicar" : (estado?.perks.length ?? 0) > 0 ? `${estado?.perks.length} escolha(s) salvas no servidor` : ""}
          </span>
          <button type="button" disabled={!mudou} className={mudou ? "ok" : ""}
            onClick={() => { if (arma) { session.saveProficiency(arma, escolhas); setRascunho(null); setRemover(null); } }}>Salvar</button>
          <button type="button" onClick={() => session.closeProficiency()}>Fechar</button>
        </footer>
      </section>
    </div>
  );
}
