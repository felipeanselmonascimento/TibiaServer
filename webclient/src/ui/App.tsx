import { useState } from "react";
import { useSessionStore } from "@/state/sessionStore";
import { LoginScreen } from "./screens/LoginScreen";
import { CharacterListScreen } from "./screens/CharacterListScreen";
import { GameScreen } from "./screens/GameScreen";

type Route = "auth" | "game";

/** Roteamento por estado (sem router): login -> personagens -> jogo. */
export function App() {
  const status = useSessionStore((s) => s.status);
  const [route, setRoute] = useState<Route>("auth");

  if (route === "game" && status === "authenticated") {
    return <GameScreen onLeave={() => setRoute("auth")} />;
  }
  if (status === "authenticated") {
    return <CharacterListScreen onEnter={() => setRoute("game")} />;
  }
  return <LoginScreen />;
}
