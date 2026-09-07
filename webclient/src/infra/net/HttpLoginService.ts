import type { ILoginService } from "@/core/auth/ILoginService";
import type { Credentials, LoginResult } from "@/core/auth/AuthTypes";
import { LoginError } from "@/core/auth/AuthErrors";
import { ok, err, type Result } from "@/shared/result";
import type { ILogger } from "@/shared/logger";

/**
 * Login pelo login-server (fork opentibiabr/login-server em login-server/):
 * POST <loginUrl> com JSON {type:"login", email, password, ...}. Resposta OK traz
 * session/playdata; erro traz {errorCode, errorMessage}. Mesmo contrato que o
 * client_login do OTClient usa.
 */
export class HttpLoginService implements ILoginService {
  constructor(
    private readonly loginUrl: string,
    private readonly fetchFn: typeof fetch,
    private readonly logger: ILogger,
  ) {}

  async login(credentials: Credentials): Promise<Result<LoginResult, LoginError>> {
    const body = {
      type: "login",
      email: credentials.email,
      password: credentials.password,
      stayloggedin: credentials.stayLoggedIn,
      clienttype: 0,
      clientversion: "15.25",
    };
    let response: Response;
    try {
      response = await this.fetchFn(this.loginUrl, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(body),
      });
    } catch (e) {
      this.logger.warn("login: falha de rede", e);
      return err(new LoginError("network", "Nao foi possivel falar com o servidor de login."));
    }

    let json: unknown;
    try {
      json = await response.json();
    } catch {
      return err(new LoginError("malformed", `Resposta invalida do login (HTTP ${response.status}).`));
    }

    if (isErrorPayload(json)) {
      const kind = json.errorCode === 3 ? "invalid_credentials" : "server";
      return err(new LoginError(kind, json.errorMessage || "Login recusado.", json.errorCode));
    }
    if (!isSuccessPayload(json)) {
      return err(new LoginError("malformed", "Resposta do login sem sessao/personagens."));
    }
    return ok({
      session: json.session,
      characters: json.playdata.characters,
      worlds: json.playdata.worlds,
      assetKey: json.assetkey ?? "",
    });
  }
}

interface ErrorPayload { errorCode: number; errorMessage: string }
interface SuccessPayload {
  session: LoginResult["session"];
  playdata: { characters: LoginResult["characters"]; worlds: LoginResult["worlds"] };
  assetkey?: string;
}

function isErrorPayload(v: unknown): v is ErrorPayload {
  return typeof v === "object" && v !== null && "errorCode" in v && typeof (v as ErrorPayload).errorCode === "number";
}

function isSuccessPayload(v: unknown): v is SuccessPayload {
  if (typeof v !== "object" || v === null) return false;
  const o = v as Partial<SuccessPayload>;
  return typeof o.session?.sessionkey === "string" && Array.isArray(o.playdata?.characters) && Array.isArray(o.playdata?.worlds);
}
