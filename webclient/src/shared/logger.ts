export type LogLevel = "debug" | "info" | "warn" | "error";

export interface ILogger {
  debug(message: string, ...args: unknown[]): void;
  info(message: string, ...args: unknown[]): void;
  warn(message: string, ...args: unknown[]): void;
  error(message: string, ...args: unknown[]): void;
}

/** Logger de console com prefixo por area; trocavel por um remoto sem tocar quem loga. */
export class ConsoleLogger implements ILogger {
  constructor(private readonly scope: string) {}
  debug(message: string, ...args: unknown[]): void { console.debug(`[${this.scope}] ${message}`, ...args); }
  info(message: string, ...args: unknown[]): void { console.info(`[${this.scope}] ${message}`, ...args); }
  warn(message: string, ...args: unknown[]): void { console.warn(`[${this.scope}] ${message}`, ...args); }
  error(message: string, ...args: unknown[]): void { console.error(`[${this.scope}] ${message}`, ...args); }
}
