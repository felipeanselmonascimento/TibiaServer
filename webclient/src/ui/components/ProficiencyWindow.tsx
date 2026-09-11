import { useEffect, useMemo, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { Item } from "@/core/game/Thing";
import { perkTexto, type PerkChoice, type ProficiencyTable } from "@/core/game/Proficiency";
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

  const nomeDaArma = (id: number) => scene.things.get(id, ThingCategory.Item)?.name || `#${id}`;
  const icone = (id: number) => {
    const tipo = scene.things.get(id, ThingCategory.Item);
    if (!tipo) return null;
    return <ItemIcon item={new Item(tipo)} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={32} draggable={false} center />;
  };
  const escolhaDoNivel = (level: number) => escolhas.find((e) => e.level === level)?.index;
  const escolher = (level: number, index: number) => {
    const resto = escolhas.filter((e) => e.level !== level);
    setRascunho([...resto, { level, index }].sort((a, b) => a.level - b.level));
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
                  {arvore.niveis.map((perks, i) => {
                    const level = i + 1;
                    const liberado = level <= nivel;
                    const escolhido = escolhaDoNivel(level);
                    return (
                      <div key={level} className={`prof-nivel${liberado ? "" : " trancado"}`}>
                        <span className="prof-nivel-n">{level}</span>
                        <div className="prof-perks">
                          {perks.map((perk, idx) => (
                            <button type="button" key={idx} disabled={!liberado}
                              className={`prof-perk${escolhido === idx ? " on" : ""}`}
                              onClick={() => liberado && escolher(level, idx)}>
                              {perkTexto(perk, (id) => session.helper.catalog.get(id)?.name)}
                            </button>
                          ))}
                        </div>
                      </div>
                    );
                  })}
                </div>
              </>
            )}
          </div>
        </div>

        <footer className="outfit-footer">
          {mudou && <span className="muted prof-aviso">escolha nova — salve para o servidor aplicar</span>}
          <button type="button" disabled={!mudou} className={mudou ? "ok" : ""}
            onClick={() => { if (arma) { session.saveProficiency(arma, escolhas); setRascunho(null); } }}>Salvar</button>
          <button type="button" onClick={() => session.closeProficiency()}>Fechar</button>
        </footer>
      </section>
    </div>
  );
}
