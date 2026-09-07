import type { GameSession } from "@/core/game/GameSession";

const SKILLS = ["Fist", "Club", "Sword", "Axe", "Distance", "Shielding", "Fishing"];
/** client id da vocacao (PLAYER_PROFESSION do appearances.proto; promovida = +10) */
const VOCATIONS: Record<number, string> = { 0: "None", 1: "Knight", 2: "Paladin", 3: "Sorcerer", 4: "Druid", 5: "Monk", 11: "Elite Knight", 12: "Royal Paladin", 13: "Master Sorcerer", 14: "Elder Druid", 15: "Exalted Monk" };

/** Barras de vida/mana + skills (0xA0/0xA1). */
export function StatusPanel({ session }: { session: GameSession }) {
  const p = session.player;
  const s = p.stats;
  const hp = s.maxHealth ? Math.round((s.health / s.maxHealth) * 100) : 0;
  const mp = s.maxMana ? Math.round((s.mana / s.maxMana) * 100) : 0;
  return (
    <section className="panel-box status" data-testid="status">
      <div className="bar bar-hp" title={`HP ${s.health}/${s.maxHealth}`}><span style={{ width: `${hp}%` }} /><label>{s.health}/{s.maxHealth}</label></div>
      <div className="bar bar-mp" title={`MP ${s.mana}/${s.maxMana}`}><span style={{ width: `${mp}%` }} /><label>{s.mana}/{s.maxMana}</label></div>
      <details className="skills">
        <summary>Level {s.level} ({s.levelPercent}%) · {VOCATIONS[p.vocation] ?? p.vocation}</summary>
        <table>
          <tbody>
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
