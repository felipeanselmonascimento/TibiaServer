# ElfBot NG 4.5.9 — Targeting e Cavebot lidos do binário

Análise estática (sem executar nada) de `elfbot.dll` (código) + `elfload.dll` (24 diálogos = a UI),
extraídos do `elfbot-ng-4.5.9-setup.exe` (Inno Setup) com `innoextract`. Endereços são do
`elfbot.dll` carregado em `0x10000000`. Dumps: `strings.txt`, `dialogs.txt` nesta pasta.

## Estruturas

**Entrada de monstro** (0x140 bytes, lista em `0x101d5e78..0x101dfe78`): nome em +0x0; contagem
"vistos na tela agora" em +0x22 (recalculada a cada ciclo); Count configurado em +0x21 (bit 0 =
"exatamente N", senão "pelo menos N", com N = (byte>>1)+1); **4 settings** de 0x38 bytes em
+0x60, +0x98, +0xd0, +0x108.

**Setting** (0x38 bytes): +0x4 MonsterAttacks (0 Don't avoid, 1 Avoid wave, 2 Avoid beam);
+0x8/+0xc HP% mín/máx (qualquer ordem); +0x10 **Stance** (índice 0..16 abaixo); +0x14 bits 0..5 =
ActionSpell (0 No Action, 1 Hmm, 2 Stalagmite, 3 Icicle, 4 SD, 5 Expl, 6 Vis Strike, 7 Mort, 8 Flam,
9 Frigo, 10 Tera, 11 Hur, 12 San, 13 Con, 14.. runas de área/waves) e bits 6+ = ActionAttack
(0 No Action, 1 Attack, 2 Follow); +0x18 Ring; +0x19 AttackMode (0 No change, 1..3 Stand
Off/Bal/Def, 4..6 Chase Off/Bal/Def → pacote 0xA0); +0x1b/+0x1d/+0x1f parâmetros de spell.

**Escolha do setting** (`0x10012d79`): o 1º dos 4 cujo intervalo de HP% contém o HP% atual do alvo.
**Escolha da entrada** (`0x10012827`): nome igual (ou `category`, `others`, `invisible`) E a regra
de Count contra o total desse monstro na tela. Ou seja, "Dragon" pode ter uma entrada para
Count ≥1 e outra para Count ≥3, cada uma com 4 settings por faixa de HP.

## Seleção de alvo (dispatcher `0x10012edb`, pesos dos sliders)

Para cada monstro visível, no mesmo andar, alcançável (se "Target must be reachable": A*
`0x1000d2da`) e/ou com linha de tiro (se "must be shootable": `0x10011678`), nota =

| termo | fórmula |
|---|---|
| está me atacando | +50000 |
| List order | (N − posição) × ListOrder × 10 / N |
| Health | (100 − hp%) × Health / 10 |
| Proximity | (17 − dist) × Proximity × 30 / 48, dist = |dx|+|dy| (diagonal colada conta 1) |
| Danger | Danger do setting × slider Danger |
| Random | aleatório em [0, 20 × Random) |
| Stick | bônus fixo se for o alvo atual |

Maior nota vence. Depois: aplica AttackMode (0xA0), troca anel, executa ActionAttack (attack/
follow) e o ActionSpell com cooldown = AttackFrequency (`0x101dfe94`); strikes (6..13) só com o alvo
a ≤3 SQMs (Hur ≤5, San ≤4); waves/beams (0x1a..0x1f) só depois de virar para o alvo (pacote
0x6F..0x72). Strike e ReachStrike não usam esse caminho: atacam por conta própria.

## O mapa de custos (`0x10013f16`, grade 18×14, jogador em (8,6))

Antes de mover, o bot monta uma grade de custo por tile: −1 = bloqueado (sem chão, item
bloqueante, magic wall/wild growth), −2 = criatura, 700 = campo de fogo/energia/veneno grande,
450 = campo pequeno, 1 = livre. Para cada monstro escolhido:

- `0x1000e100` **campo de perigo**: BFS a partir do monstro somando custos por distância
  (tabela `0x10053d69` × Danger do setting / 5).
- `0x100115bc` **Avoid wave / Avoid beam**: soma custo × (7×Danger/5 + 7) nas máscaras
  `0x10052f78` (wave) / `0x100530bc` (beam) na direção que o monstro olha.

Os "buscadores de direção" são BFS sobre essa grade (`AllowDiagonal` em `0x10052784`) e
devolvem em `ebx` a direção do 1º passo (1 N, 2 E, 3 S, 4 W, 5 NE, 6 SE, 7 SW, 8 NW):
`0x1000ffb0(tx,ty,1)` = tile mais barato **colado** ao alvo; `0x1000f40a(tx,ty,R)` = aproximar
até ficar a ≤R; `0x1000e6b9(tx,ty,R)` = reposicionar mantendo ≤R (sai se já está no canto
diagonal exato). O passo em si é `0x10014825`: eixos por pacote de walk (`0x10015204`), diagonais
por walk-to (`0x100147eb`), com cooldown `0x100f0dc4` = 10 ticks.

## As 17 stances (switch em `0x10013b0c`, handler por índice)

| # | nome | o que o código faz |
|---|---|---|
| 0 | No Movement | nada (só o ataque/spell do setting) |
| 1 | Melee - Strike | `0x10014f10`: fica **ortogonalmente** colado (N/E/S/W), vira para o alvo (0x6F..0x72) e re-emite attack + ActionSpell a cada 100 ticks; na diagonal, dá 1 passo para alinhar num tile livre |
| 2 | Melee - Parry | `0x1001242d(…,0)`: conta monstros na área 5×5; **só age com ≥3 em volta** (≥1 colado): dá 1 passo para o lado oposto ao centro de massa deles (eixo mais desequilibrado primeiro, desempate aleatório, depois diagonais). É "não deixar cercar", não "ficar na diagonal" |
| 3 | Dist - Away | `0x10014e64`: **mais perto que R → chama o passo com direção não inicializada = não anda**; exatamente a R → `e6b9` (reposiciona mantendo R, fugindo de campos/waves); mais longe → `f40a` (aproxima até R) |
| 4 | Melee - Reach | `0x10013e4d`: se não está a ≤1, A* até o alvo e 1 passo; colado, para |
| 5 | Melee - ParryReach | Parry; sem ninguém colado → Reach |
| 6 | Melee - Approach | `ffb0(…,1)` sempre: aproxima pelo tile colado mais barato (evita campos/waves), sem parar de recalcular |
| 7 | Melee - Circle | só quando colado: `ffb0(…,1)` → muda para **outro** tile colado mais barato (gira em volta / sai de wave) |
| 8 | Melee - ReachCircle | colado → Circle; longe → Reach |
| 9 | Melee - ReachStrike | colado → Strike; longe → Reach |
| 10 | Dist - Wait | não aproxima; quando o alvo entra em R (flag `0x100f0e24`) passa a agir como Dist - Away |
| 11 | Lose Target | `0x10014aed`: passo com direção não inicializada → **não anda** (igual a No Movement) |
| 12 | Lure Target | `0x10014a6e`: com o alvo a ≤R, anda para o **waypoint atual do cavebot** (`0x10052778`) em modo lure (`0x1005277c`=1); não ataca por si |
| 13 | Dist - Straight | mais perto → não anda; a R → gate por direção (inoperante pelo mesmo motivo); longe → Reach (A*) |
| 14 | Dist - Lure | preâmbulo: anda pelos waypoints até o alvo chegar a ≤2 SQMs (flag `0x100f0e28`); daí age como Dist - Away |
| 15 | Dist - WaitStraight | Wait + Straight |
| 16 | Dist - WaitLure | Wait + Lure |

**Achado importante:** em todas as stances "Dist", o ramo "monstro mais perto que Range distance"
chama `0x10014825` com `ecx=ebx` sem ninguém ter posto uma direção em `ebx` (o valor é um
ponteiro sobrado do preâmbulo), e a rotina só anda com 1..8 → **o 4.5.9 não recua de monstro
colado**; ele só reposiciona quando está exatamente no alcance e aproxima quando está longe. Bate
com o help interno: "an advanced cavebot with various AI behaviours … will be finished in the
next major release".

## Opções gerais

- **Range distance** (2..9, guardado −2 em `0x101dfe90`), **Attack frequency** (`0x101dfe94`,
  cooldown em ticks do ataque/spell), **Sync spell with attacks** (`0x101dfea3`: spell só quando
  faltam ≥5 ticks do cooldown), **Ignore other's monsters**, **Ignore anti-bot monsters**,
  **Allow diagonal movement** (`0x101dfe9e` → `0x10052784`), Blocked tiles (lista, "only on label").
- **Cavebot**: tipos Walk, Stand, Node, Action, Rope, Ladder, Shovel, Lure; "Emplacement"
  (Center/N/E/S/W/NE/NW/SE/SW); Skip nearby nodes (N sq); Follow waypoints; Use Rope/Shovel;
  Label + `gotolabel`; arquivo `.elfc` `[Waypoints]` = `<tipo> x y z`.
