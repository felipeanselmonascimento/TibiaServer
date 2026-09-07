import type { Credentials, LoginResult } from "./AuthTypes";
import type { LoginError } from "./AuthErrors";
import type { Result } from "@/shared/result";

/** Contrato de autenticacao. A UI so' conhece isto; a implementacao HTTP vive em infra/. */
export interface ILoginService {
  login(credentials: Credentials): Promise<Result<LoginResult, LoginError>>;
}
