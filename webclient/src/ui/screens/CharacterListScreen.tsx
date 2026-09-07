import { useSessionStore } from "@/state/sessionStore";
import { Button } from "../components/Button";

export function CharacterListScreen({ onEnter }: { onEnter(): void }) {
  const characters = useSessionStore((s) => s.characters);
  const worlds = useSessionStore((s) => s.worlds);
  const selected = useSessionStore((s) => s.selectedCharacter);
  const select = useSessionStore((s) => s.selectCharacter);
  const logout = useSessionStore((s) => s.logout);
  const worldName = (id: number) => worlds.find((w) => w.id === id)?.name ?? "?";

  return (
    <main className="screen screen-characters">
      <div className="panel panel-characters">
        <h1 className="title">Personagens</h1>
        <ul className="character-list" data-testid="character-list">
          {characters.map((c) => (
            <li key={c.name}>
              <button type="button" className={`character ${selected?.name === c.name ? "is-selected" : ""}`}
                onClick={() => select(c)} onDoubleClick={() => { select(c); onEnter(); }}>
                <span className="character-name">{c.name}</span>
                <span className="character-meta">Level {c.level} · {c.vocation} · {worldName(c.worldid)}</span>
              </button>
            </li>
          ))}
          {characters.length === 0 && <li className="muted">Nenhum personagem nesta conta.</li>}
        </ul>
        <div className="actions">
          <Button variant="secondary" type="button" onClick={logout}>Sair</Button>
          <Button type="button" disabled={!selected} onClick={onEnter} data-testid="enter-game">Entrar no jogo</Button>
        </div>
      </div>
    </main>
  );
}
