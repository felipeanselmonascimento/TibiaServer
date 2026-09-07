import type { IGameConnection } from "../net/IGameConnection";
import { FrameDecoder, FrameEncoder, FrameReader, type Inflate } from "../protocol/framing/FrameCodec";
import { randomXteaKey } from "../protocol/crypto/xtea";
import { buildLoginPacket } from "../protocol/LoginPacket";
import { GameParser, type TalkEvent } from "../protocol/GameParser";
import { OutputMessage } from "../protocol/OutputMessage";
import { ClientOpcode, serverOpcodeName } from "../protocol/opcodes";
import type { ThingTypes } from "../assets/ThingTypes";
import { GameMap } from "./GameMap";
import { LocalPlayer } from "./LocalPlayer";
import { Direction, type DirectionValue } from "./Position";
import { EventBus } from "../events/EventBus";
import type { ILogger } from "@/shared/logger";

export type SessionState = "idle" | "connecting" | "handshake" | "pending" | "online" | "closed" | "error";

export interface ConsoleLine { kind: "server" | "talk" | "system"; text: string; at: number }

export type GameSessionEvents = {
  state: [SessionState, string | undefined];
  console: [ConsoleLine];
  stats: [];
  map: [];
};

export interface GameSessionOptions {
  connection: IGameConnection;
  things: ThingTypes;
  inflate: Inflate;
  logger: ILogger;
  now?: () => number;
}

const WALK_OPCODE: Record<DirectionValue, number> = {
  [Direction.North]: ClientOpcode.WalkNorth,
  [Direction.East]: ClientOpcode.WalkEast,
  [Direction.South]: ClientOpcode.WalkSouth,
  [Direction.West]: ClientOpcode.WalkWest,
  [Direction.NorthEast]: ClientOpcode.WalkNorthEast,
  [Direction.SouthEast]: ClientOpcode.WalkSouthEast,
  [Direction.SouthWest]: ClientOpcode.WalkSouthWest,
  [Direction.NorthWest]: ClientOpcode.WalkNorthWest,
};

const TURN_OPCODE: Partial<Record<DirectionValue, number>> = {
  [Direction.North]: ClientOpcode.TurnNorth,
  [Direction.East]: ClientOpcode.TurnEast,
  [Direction.South]: ClientOpcode.TurnSouth,
  [Direction.West]: ClientOpcode.TurnWest,
};

/**
 * Uma sessao com o game server: liga transporte, framing, handshake (challenge ->
 * login RSA -> XTEA + sequencia) e parser ao modelo (GameMap/LocalPlayer).
 * O servidor e' a autoridade: andar = mandar o opcode e esperar o 0x6D.
 */
export class GameSession {
  readonly map = new GameMap();
  readonly player = new LocalPlayer();
  readonly events = new EventBus<GameSessionEvents>();
  readonly console: ConsoleLine[] = [];
  state: SessionState = "idle";
  private readonly encoder = new FrameEncoder();
  private readonly decoder: FrameDecoder;
  private readonly reader = new FrameReader();
  private readonly parser: GameParser;
  private readonly connection: IGameConnection;
  private readonly logger: ILogger;
  private readonly now: () => number;
  private sessionKey = "";
  private characterName = "";
  private pingTimer: ReturnType<typeof setInterval> | null = null;
  private unknownOpcodes = new Set<number>();
  /** loga todo opcode recebido/enviado (diagnostico; ligar pelo devtools: __game.traceOpcodes = true) */
  traceOpcodes = false;
  /** ultimos payloads decifrados (diagnostico/fixtures): ligar com __game.recordPayloads = true */
  recordPayloads = false;
  readonly recordedPayloads: Uint8Array[] = [];

  constructor(opts: GameSessionOptions) {
    this.connection = opts.connection;
    this.logger = opts.logger;
    this.now = opts.now ?? (() => Date.now());
    this.decoder = new FrameDecoder(opts.inflate);
    this.parser = new GameParser({
      map: this.map,
      player: this.player,
      things: opts.things,
      now: this.now,
      events: {
        onChallenge: (ts, rand) => this.sendLogin(ts, rand),
        onPendingGame: () => { this.setState("pending"); this.send(new OutputMessage(2).addU8(ClientOpcode.EnterGame).toBytes()); },
        onEnterGame: () => this.setState("online"),
        onLoginSuccess: (id) => this.logger.info(`login ok, player id ${id}`),
        onLoginError: (m) => { this.pushConsole("system", m); this.setState("error", m); },
        onLoginAdvice: (m) => this.pushConsole("system", m),
        onLoginWait: (m, s) => this.setState("error", `${m} (${s}s)`),
        onSessionEnd: (reason) => this.setState("closed", `sessao encerrada (${reason})`),
        onPing: () => this.send(new OutputMessage(2).addU8(ClientOpcode.PingBack).toBytes()),
        onTextMessage: (_mode, text) => this.pushConsole("server", text),
        onTalk: (t: TalkEvent) => this.pushConsole("talk", `${t.name}${t.level ? ` [${t.level}]` : ""}: ${t.text}`),
        onMapDescription: () => this.events.emit("map"),
        onStatsChanged: () => this.events.emit("stats"),
        onDeath: () => this.pushConsole("system", "Voce morreu."),
        onOpcode: (opcode, offset, length) => { if (this.traceOpcodes) this.logger.debug(`<- ${serverOpcodeName(opcode)} @${offset} (${length} bytes)`); },
        onUnknownOpcode: (opcode, offset, payload, trace) => {
          if (!this.unknownOpcodes.has(opcode)) {
            this.unknownOpcodes.add(opcode);
            const lo = Math.max(0, offset - 24);
            const hex = Array.from(payload.subarray(lo, Math.min(payload.length, offset + 40)), (b) => b.toString(16).padStart(2, "0")).join(" ");
            this.logger.warn(`opcode nao portado ${serverOpcodeName(opcode)} @${offset}/${payload.length}; resto do pacote descartado [antes: ${trace}] bytes[${lo}..]: ${hex}`);
          }
        },
      },
    });
  }

  async connect(url: string, sessionKey: string, characterName: string): Promise<void> {
    this.sessionKey = sessionKey;
    this.characterName = characterName;
    this.setState("connecting");
    await this.connection.connect(url, {
      onOpen: () => this.setState("handshake"),
      onMessage: (chunk) => this.onChunk(chunk),
      onClose: (reason) => { this.stopPing(); if (this.state !== "error") this.setState("closed", reason); },
      onError: (e) => this.setState("error", e.message),
    });
  }

  disconnect(): void {
    if (this.connection.isOpen && this.state === "online") {
      this.send(new OutputMessage(2).addU8(ClientOpcode.LeaveGame).toBytes());
    }
    this.stopPing();
    this.connection.close();
  }

  walk(direction: DirectionValue): void {
    if (this.state !== "online") return;
    this.send(new OutputMessage(2).addU8(WALK_OPCODE[direction]).toBytes());
  }

  turn(direction: DirectionValue): void {
    const opcode = TURN_OPCODE[direction];
    if (this.state !== "online" || opcode === undefined) return;
    this.send(new OutputMessage(2).addU8(opcode).toBytes());
  }

  stopWalking(): void {
    if (this.state !== "online") return;
    this.send(new OutputMessage(2).addU8(ClientOpcode.Stop).toBytes());
  }

  say(text: string): void {
    if (this.state !== "online" || !text) return;
    // 0x96 [mode u8 = 1 say][texto]
    this.send(new OutputMessage(64).addU8(ClientOpcode.Talk).addU8(1).addString(text).toBytes());
  }

  private onChunk(chunk: Uint8Array): void {
    let frames: Uint8Array[];
    try {
      frames = this.reader.push(chunk);
    } catch (e) {
      this.logger.error(`framing: ${(e as Error).message}`);
      this.connection.close();
      return;
    }
    for (const frame of frames) {
      try {
        const { payload } = this.decoder.decode(frame);
        if (this.recordPayloads) { this.recordedPayloads.push(payload.slice()); if (this.recordedPayloads.length > 64) this.recordedPayloads.shift(); }
        this.parser.parse(payload);
      } catch (e) {
        this.logger.error(`pacote descartado: ${(e as Error).message}`);
      }
    }
    this.events.emit("map");
  }

  private sendLogin(timestamp: number, random: number): void {
    const key = randomXteaKey();
    const packet = buildLoginPacket({
      sessionKey: this.sessionKey,
      characterName: this.characterName,
      xteaKey: key,
      challengeTimestamp: timestamp,
      challengeRandom: random,
    });
    this.send(packet);
    this.encoder.enableXtea(key);
    this.encoder.enableSequence();
    this.decoder.enableXtea(key);
    this.decoder.enableSequence();
    this.startPing();
  }

  private send(payload: Uint8Array): void {
    if (!this.connection.isOpen) return;
    if (this.traceOpcodes) this.logger.debug(`-> 0x${payload[0]!.toString(16).padStart(2, "0")} (${payload.length} bytes)`);
    this.connection.send(this.encoder.encode(payload));
  }

  private startPing(): void {
    this.stopPing();
    this.pingTimer = setInterval(() => {
      if (this.state === "online") this.send(new OutputMessage(2).addU8(ClientOpcode.Ping).toBytes());
    }, 5000);
  }

  private stopPing(): void {
    if (this.pingTimer) clearInterval(this.pingTimer);
    this.pingTimer = null;
  }

  private setState(state: SessionState, detail?: string): void {
    this.state = state;
    this.logger.info(`sessao: ${state}${detail ? ` — ${detail}` : ""}`);
    this.events.emit("state", state, detail);
  }

  private pushConsole(kind: ConsoleLine["kind"], text: string): void {
    const line = { kind, text, at: this.now() };
    this.console.push(line);
    if (this.console.length > 200) this.console.shift();
    this.events.emit("console", line);
  }
}
