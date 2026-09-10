import type { GameSession } from "@/core/game/GameSession";

const SKILLS = ["Fist", "Club", "Sword", "Axe", "Distance", "Shielding", "Fishing"];
/** client id da vocacao (PLAYER_PROFESSION do appearances.proto; promovida = +10) */
const VOCATIONS: Record<number, string> = { 0: "None", 1: "Knight", 2: "Paladin", 3: "Sorcerer", 4: "Druid", 5: "Monk", 11: "Elite Knight", 12: "Royal Paladin", 13: "Master Sorcerer", 14: "Elder Druid", 15: "Exalted Monk" };

/**
 * Experiencia + skills (0xA0/0xA1). Vida e mana NAO ficam aqui: elas ja' estao no
 * chip do personagem, sempre a vista — repetidas dentro da mochila so' gastavam a
 * altura que a lista de skills precisa.
 */
export function StatusPanel({ session }: { session: GameSession }) {
  const p = session.player;
  const s = p.stats;
  return (
    <section className="panel-box status" data-testid="status">
      {/* o level fica no titulo do detalhe logo abaixo; aqui so' o quanto falta */}
      <div className="xp" title={`level ${s.level} · ${s.levelPercent}% para o proximo`} data-testid="bar-xp">
        <div className="xp-top"><span>Experiência</span><b>{s.levelPercent}%</b></div>
        <div className="xp-track"><i style={{ width: `${s.levelPercent}%` }} /></div>
      </div>
      <details className="skills">
        <summary><b>Level {s.level}</b><span>{VOCATIONS[p.vocation] ?? p.vocation}</span></summary>
        <table>
          <tbody>
            <tr><td>Hitpoints</td><td>{s.health} / {s.maxHealth}</td></tr>
            <tr><td>Mana</td><td>{s.mana} / {s.maxMana}</td></tr>
            <tr><td>Experience</td><td>{s.experience.toString()}</td></tr>
            <tr><td>Magic Level</td><td>{s.magicLevel} ({s.magicLevelPercent}%)</td></tr>
            {p.skills.map((sk, i) => <tr key={i}><td>{SKILLS[i]}</td><td>{sk.level} ({sk.percent}%)</td></tr>)}
            <tr><td>Soul</td><td>{s.soul}</td></tr>
            <tr><td>Capacity</td><td>{s.freeCapacity} / {s.totalCapacity}</td></tr>
            <tr><td>Stamina</td><td>{Math.floor(s.stamina / 60)}:{String(s.stamina % 60).padStart(2, "0")}</td></tr>
            <tr><td>Speed</td><td>{p.speed}</td></tr>
          </tbody>
        </table>
      </details>
    </section>
  );
}
