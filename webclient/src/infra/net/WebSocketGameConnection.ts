import type { IGameConnection, GameConnectionEvents } from "@/core/net/IGameConnection";
import type { ILogger } from "@/shared/logger";

/**
 * Conexao com o game server por WebSocket binario (o Caddy/serve_web expoe o
 * Canary em /game). M1: transporte cru; o framing do Tibia (tamanho u16 +
 * checksum/sequence + XTEA) entra na proxima fatia, em Worker.
 */
export class WebSocketGameConnection implements IGameConnection {
  private socket: WebSocket | null = null;

  constructor(private readonly logger: ILogger) {}

  get isOpen(): boolean { return this.socket?.readyState === WebSocket.OPEN; }

  connect(url: string, events: GameConnectionEvents): Promise<void> {
    return new Promise((resolve, reject) => {
      const socket = new WebSocket(url, "binary");
      socket.binaryType = "arraybuffer";
      socket.onopen = () => { this.logger.info(`conectado a ${url}`); events.onOpen(); resolve(); };
      socket.onmessage = (ev) => { events.onMessage(new Uint8Array(ev.data as ArrayBuffer)); };
      socket.onerror = () => { const e = new Error("erro no WebSocket do jogo"); events.onError(e); reject(e); };
      socket.onclose = (ev) => { events.onClose(`${ev.code} ${ev.reason}`.trim()); };
      this.socket = socket;
    });
  }

  send(payload: Uint8Array): void {
    if (!this.isOpen) throw new Error("WebSocket fechado");
    this.socket!.send(payload);
  }

  close(): void { this.socket?.close(); this.socket = null; }
}
