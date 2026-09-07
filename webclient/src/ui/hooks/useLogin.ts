import { useCallback } from "react";
import { useServices } from "../ServicesContext";
import { useSessionStore } from "@/state/sessionStore";
import type { Credentials } from "@/core/auth/AuthTypes";

/** Caso de uso "entrar": orquestra servico + store. A tela so' chama `login()`. */
export function useLogin() {
  const { loginService, settings } = useServices();
  const status = useSessionStore((s) => s.status);
  const errorMessage = useSessionStore((s) => s.errorMessage);
  const setAuthenticating = useSessionStore((s) => s.setAuthenticating);
  const setAuthenticated = useSessionStore((s) => s.setAuthenticated);
  const setError = useSessionStore((s) => s.setError);

  const login = useCallback(async (credentials: Credentials) => {
    setAuthenticating();
    const result = await loginService.login(credentials);
    if (!result.ok) {
      setError(result.error.message);
      return false;
    }
    if (credentials.stayLoggedIn) settings.set("email", credentials.email); else settings.remove("email");
    setAuthenticated(result.value.session, result.value.characters, result.value.worlds);
    return true;
  }, [loginService, settings, setAuthenticating, setAuthenticated, setError]);

  return { login, status, errorMessage, rememberedEmail: settings.get("email") ?? "" };
}
