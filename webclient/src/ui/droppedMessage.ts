/**
 * Texto da janela de "Conexao perdida".
 *
 * O `detail` da sessao serve para DIAGNOSTICO (vai pro log e pro chip de estado do
 * HUD) e por isso carrega coisa que o jogador nao tem o que fazer com ela: codigo de
 * fechamento do WebSocket ("1006"), "erro no WebSocket do jogo", o reason cru do
 * 0x14. Aqui so' passa o que o SERVIDOR escreveu para ser lido — o aviso de login
 * ("Your character is already logged in", "Account is banished..."). Tudo que for
 * transporte cai no texto padrao.
 */

const PADRAO = "Perdemos o contato com o servidor. Seu personagem pode continuar no mundo por alguns segundos.";

/** ruido de transporte: code do onClose, erro de socket, reason cru */
const TECNICO = [
  /^\d{3,4}\b/,                       // "1006", "1000 ", "4000 ..." (code do WebSocket)
  /websocket/i,
  /^conex(a|ã)o (fechada|perdida)/i,
];

export function droppedMessage(detail?: string): string {
  const texto = (detail ?? "").trim();
  if (!texto) return PADRAO;
  // "sessao encerrada (...)": o motivo entre parenteses e' codigo, nao serve ao jogador
  if (/^sess(a|ã)o encerrada/i.test(texto)) return "O servidor encerrou a sua sessão.";
  if (TECNICO.some((re) => re.test(texto))) return PADRAO;
  return texto;
}

export { PADRAO as DROPPED_DEFAULT_MESSAGE };
