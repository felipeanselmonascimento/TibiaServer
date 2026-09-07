/**
 * Contrato da conexao com o game server. A implementacao (WebSocket + XTEA em
 * Worker) fica em infra/; o resto do client so' ve bytes de mensagem prontos.
 */
export interface GameConnectionEvents {
  onOpen(): void;
  onMessage(payload: Uint8Array): void;
  onClose(reason: string): void;
  onError(error: Error): void;
}

export interface IGameConnection {
  connect(url: string, events: GameConnectionEvents): Promise<void>;
  send(payload: Uint8Array): void;
  close(): void;
  readonly isOpen: boolean;
}
