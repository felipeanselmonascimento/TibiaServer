import { create } from "zustand";
import type { Character, Session, World } from "@/core/auth/AuthTypes";

export type SessionStatus = "idle" | "authenticating" | "authenticated" | "error";

export interface SessionState {
  status: SessionStatus;
  errorMessage: string | null;
  session: Session | null;
  characters: Character[];
  worlds: World[];
  selectedCharacter: Character | null;
  setAuthenticating(): void;
  setAuthenticated(session: Session, characters: Character[], worlds: World[]): void;
  setError(message: string): void;
  selectCharacter(character: Character | null): void;
  logout(): void;
}

/** Estado da sessao. Nao chama servico nenhum: quem autentica e' o caso de uso (ui/hooks). */
export const useSessionStore = create<SessionState>((set) => ({
  status: "idle",
  errorMessage: null,
  session: null,
  characters: [],
  worlds: [],
  selectedCharacter: null,
  setAuthenticating: () => set({ status: "authenticating", errorMessage: null }),
  setAuthenticated: (session, characters, worlds) =>
    set({ status: "authenticated", session, characters, worlds, errorMessage: null, selectedCharacter: null }),
  setError: (message) => set({ status: "error", errorMessage: message }),
  selectCharacter: (character) => set({ selectedCharacter: character }),
  logout: () => set({ status: "idle", session: null, characters: [], worlds: [], selectedCharacter: null, errorMessage: null }),
}));
