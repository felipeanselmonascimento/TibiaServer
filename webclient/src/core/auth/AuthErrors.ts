export type LoginErrorKind = "invalid_credentials" | "network" | "server" | "malformed";

export class LoginError extends Error {
  constructor(public readonly kind: LoginErrorKind, message: string, public readonly code?: number) {
    super(message);
    this.name = "LoginError";
  }
}
