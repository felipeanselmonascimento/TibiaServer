import { useEffect, useRef, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import "./ModalDialogWindow.css";

/**
 * Janela modal do servidor (0xFA, `ModalWindow` do Lua): titulo, texto, uma lista de
 * escolhas opcional e os botoes que o script pediu. E' assim que a estatua de treino
 * (monumento de offline training, item 52963) pergunta qual skill treinar — o pacote
 * chegava e era descartado, entao o jogador usava a estatua e NAO APARECIA NADA.
 *
 * O servidor fica esperando a resposta: fechar tambem responde, com o botao de escape.
 * Enter aciona o botao de enter, Esc o de escape.
 */
export function ModalDialogWindow({ session }: { session: GameSession }) {
  const data = session.modalDialog;
  const [choice, setChoice] = useState<number | null>(null);
  const selected = useRef<HTMLLIElement>(null);

  const value = choice ?? data?.choices[0]?.id ?? 0;
  // sem botao nenhum a janela seria uma armadilha (o script trava esperando resposta)
  const buttons = data && data.buttons.length > 0 ? data.buttons : [{ id: data?.escapeButton ?? 0, text: "Fechar" }];
  /**
   * Rede de seguranca: ha' script que passa INDICE em vez do id do botao no
   * setDefaultEnterButton/EscapeButton (o `addButton` numera a partir de 1). Id que nao
   * existe vira o primeiro botao no Enter e o ULTIMO no Escape — por convencao o
   * "Close", nunca o botao que faz alguma coisa.
   */
  const has = (id: number) => buttons.some((b) => b.id === id);
  const enterId = data && has(data.enterButton) ? data.enterButton : buttons[0]!.id;
  const escapeRaw = data && has(data.escapeButton) ? data.escapeButton : buttons[buttons.length - 1]!.id;
  /**
   * Fechar NUNCA aciona o mesmo botao do Enter quando ha' mais de um. Sem isso, um
   * script com o escape apontando para o botao de ACAO faz o X e o toque fora
   * confirmarem: no monumento de treino, fechar a janela deslogava o jogador treinando.
   */
  const escapeId = buttons.length > 1 && escapeRaw === enterId
    ? buttons[buttons.length - 1]!.id === enterId ? buttons[0]!.id : buttons[buttons.length - 1]!.id
    : escapeRaw;

  useEffect(() => {
    if (!data) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") { e.preventDefault(); session.answerModal(escapeId, value); }
      else if (e.key === "Enter") { e.preventDefault(); session.answerModal(enterId, value); }
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [session, data, value, enterId, escapeId]);

  useEffect(() => { selected.current?.scrollIntoView({ block: "nearest" }); }, [value]);

  if (!data) return null;
  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.answerModal(escapeId, value); }}>
      <section className="panel-box md-window" data-testid="modal-dialog" onMouseDown={(e) => e.stopPropagation()}>
        <div className="md-head">
          <span className="md-title" data-testid="modal-dialog-title">{data.title}</span>
          <span className="md-spacer" />
          <button type="button" className="md-close" title="Fechar" onClick={() => session.answerModal(escapeId, value)}>×</button>
        </div>
        {data.message && <p className="md-message">{data.message}</p>}
        {data.choices.length > 0 && (
          <ul className="md-choices" data-testid="modal-dialog-choices">
            {data.choices.map((c) => (
              <li key={c.id} ref={value === c.id ? selected : undefined} className={value === c.id ? "selected" : ""}
                onClick={() => setChoice(c.id)}
                onDoubleClick={() => session.answerModal(enterId, c.id)}>{c.text}</li>
            ))}
          </ul>
        )}
        <footer className="md-foot">
          {buttons.map((b) => (
            <button key={b.id} type="button" className={b.id === enterId ? "btn-ok" : ""}
              data-testid={`modal-dialog-button-${b.id}`}
              onClick={() => session.answerModal(b.id, value)}>{b.text}</button>
          ))}
        </footer>
      </section>
    </div>
  );
}
