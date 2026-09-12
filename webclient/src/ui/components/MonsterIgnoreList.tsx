import { useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import { normalizeIgnoreList } from "@/core/helper/HelperConfig";
import "./MorePanels.css";
import "./MonsterIgnoreList.css";

/**
 * Lista de "nunca atacar" do alvo automatico: o jogador digita o nome do monstro e ele
 * deixa de ser escolhido (e e' largado na hora, se estiver marcado).
 *
 * Um `*` no fim casa a familia inteira — "dragon*" pega Dragon, Dragon Lord e Dragon
 * Hatchling. A regra de casamento mora no `ignoresMonster` do HelperConfig; aqui e' so'
 * a edicao da lista.
 *
 * O botao "usar o alvo de agora" existe porque o nome do monstro no jogo nem sempre e' o
 * que o jogador imagina (ha' monstro com "The", com dois espacos, com sufixo).
 */
export function MonsterIgnoreList({ session }: { session: GameSession }) {
  const h = session.helper;
  const lista = h.config.targetIgnore;
  const [nome, setNome] = useState("");
  const alvo = h.status.targetId ? session.map.getCreatureById(h.status.targetId) : undefined;
  const atacando = session.player.attackingId ? session.map.getCreatureById(session.player.attackingId) : undefined;
  const sugestao = (alvo ?? atacando)?.name ?? "";

  // o update do engine ja' grava o preset e avisa a tela (host.changed)
  const salvar = (nova: string[]) => h.update((cfg) => { cfg.targetIgnore = normalizeIgnoreList(nova); });
  const juntar = (texto: string) => {
    const limpo = texto.trim();
    if (!limpo) return;
    salvar([...lista, limpo]);
    setNome("");
  };

  return (
    <div className="mil" data-testid="target-ignore">
      <div className="mp-add">
        <input value={nome} placeholder="nome do monstro" aria-label="nome do monstro para ignorar"
          data-testid="ignore-input" onChange={(e) => setNome(e.target.value)}
          onKeyDown={(e) => { if (e.key === "Enter") { e.preventDefault(); juntar(nome); } }} />
        <button type="button" title="Adicionar a lista" aria-label="Adicionar" data-testid="ignore-add" onClick={() => juntar(nome)}>+</button>
      </div>
      {sugestao && !lista.some((x) => x.toLowerCase() === sugestao.toLowerCase()) && (
        <button type="button" className="mil-sug" data-testid="ignore-target" onClick={() => juntar(sugestao)}>
          usar o alvo de agora: <b>{sugestao}</b>
        </button>
      )}
      {lista.length === 0
        ? <p className="mp-vazio">Nenhum monstro ignorado. O alvo automático pode marcar qualquer um.</p>
        : (
          <ul className="mil-chips">
            {lista.map((n) => (
              <li key={n.toLowerCase()}>
                <span>{n}</span>
                <button type="button" className="vip-x" title={`Voltar a atacar ${n}`} aria-label={`Remover ${n}`}
                  onClick={() => salvar(lista.filter((x) => x !== n))}>×</button>
              </li>
            ))}
          </ul>
        )}
      <p className="mil-dica">Um <b>*</b> no fim pega a família: <code>dragon*</code> ignora Dragon, Dragon Lord e Dragon Hatchling. Eles continuam contando na Postura, só não viram alvo.</p>
    </div>
  );
}
