import type { Position, RouteNode } from "@/core/game/Position";

/**
 * Rota por NODES, como o cavebot do ElfBot NG: cada ponto e' uma referencia, nao um trilho.
 * "Skip nearby nodes: N" = chegar a N SQMs de um node conta como cumprido, e se depois de
 * uma luta houver um node mais a frente a N SQMs, pula direto para o seguinte dele. A rota
 * pausa enquanto o personagem tem alvo; sem alvo, retoma do node mais sensato.
 */
export interface RouteConfig {
  follow: boolean;
  /** 1..5 SQMs */
  skipNearby: number;
}
export const DEFAULT_ROUTE_CONFIG: RouteConfig = { follow: true, skipNearby: 2 };

export const chebyshev = (a: Position, b: Position): number => Math.max(Math.abs(a.x - b.x), Math.abs(a.y - b.y));

/**
 * Proximo node a mirar. "Skip nearby nodes: N" do cavebot do ElfBot: o node da vez conta como
 * cumprido quando o personagem ja' esta' a ate' N SQMs dele, e o seguinte idem — entao a rota
 * anda em ORDEM, so' consumindo de uma vez os nodes que ele ja' alcancou em sequencia.
 *
 * Antes esta funcao varria a lista INTEIRA (dando a volta) e ficava com o ULTIMO node dentro do
 * raio. Num circuito que desce e volta pelo mesmo corredor isso trava a rota: um node do caminho
 * de VOLTA, a 1-2 SQMs de onde o personagem esta' na ida, era visto por ultimo e roubava a
 * decisao — "o seguinte dele" ficava para tras. Na hunt de Yalahar eram 15 desvios em 50 nodes:
 * ping-pong entre dois nodes, node mirando a si mesmo e, no pior caso, pular os andares 10 e 11.
 */
export function nextNodeIndex(nodes: RouteNode[], index: number, me: Position, skipNearby: number): number {
  const n = nodes.length;
  if (n === 0) return 0;
  let i = index % n;
  for (let k = 0; k < n; k++) {
    const node = nodes[i]!;
    if (node.z !== me.z || chebyshev(me, node) > skipNearby) break;
    i = (i + 1) % n;
  }
  return i;
}

/**
 * Hunt com ESCADA: o node da vez pode estar em outro andar. O A* do client so' enxerga o
 * andar em que o personagem esta', entao mirar um node de outro andar da' "sem caminho" —
 * o motor ficava 3,5 s parado antes de pular. A escada em si e' um node normal: quem pisa
 * nela ja' muda de andar pelo servidor, e do outro lado basta continuar de onde parou.
 * Esta funcao anda o indice PARA FRENTE ate' o primeiro node do andar atual (-1 se a rota
 * inteira estiver em outro andar).
 */
export function indexOnFloor(nodes: RouteNode[], index: number, z: number): number {
  const n = nodes.length;
  for (let k = 0; k < n; k++) {
    const i = (index + k) % n;
    if (nodes[i]!.z === z) return i;
  }
  return -1;
}

/**
 * ANCORA DE ANDAR. Um node pode declarar `back`: o tile da escada que leva ao andar dele.
 * Se o cavebot esta' mirando esse node e o personagem NAO esta' naquele andar (nao pisou na
 * escada, foi empurrado de volta, desceu por engano), o certo e' voltar ate' a escada — e nao
 * reordenar o circuito com `indexOnFloor`, que pode jogar a rota para o outro lado da volta e
 * pular andares inteiros. Devolve para onde ir, ou undefined quando nao ha' nada a corrigir.
 */
export function floorAnchor(node: RouteNode | undefined, me: Position): Position | undefined {
  if (!node?.back || node.z === me.z) return undefined;
  return node.back;
}

export interface RouteTick {
  /** para onde andar agora (undefined = nada a fazer) */
  walkTo?: Position;
  /** texto para a UI */
  status: string;
  /** index do node mirado */
  index: number;
}

/** motor da rota: guarda o node atual, o relogio de "travou" e decide quando reemitir o caminho */
export class RouteEngine {
  index = 0;
  private lastPos: Position | null = null;
  private lastMoveAt = 0;
  private lastWalkAt = 0;
  private lastWalkIndex = -1;
  private lastWalkAnchored = false;
  readonly STUCK_MS = 3500;
  readonly REISSUE_MS = 1500;

  constructor(private readonly now: () => number) {}

  reset(): void { this.index = 0; this.lastPos = null; this.lastMoveAt = 0; this.lastWalkAt = 0; this.lastWalkIndex = -1; this.lastWalkAnchored = false; }

  /** `busy` = com alvo ou esperando o Helper marcar: a rota pausa e o relogio de travado zera */
  tick(nodes: RouteNode[], me: Position, cfg: RouteConfig, busy: boolean): RouteTick {
    const t = this.now();
    if (!cfg.follow || nodes.length === 0) { this.lastPos = null; return { status: nodes.length ? "rota desligada" : "sem rota", index: this.index }; }
    if (busy) { this.lastPos = null; this.lastWalkIndex = -1; return { status: "lutando", index: this.index }; }
    this.index = nextNodeIndex(nodes, this.index, me, cfg.skipNearby);
    // o node da vez exige um andar e o personagem nao esta' nele: volta para a escada
    // declarada. O indice fica onde esta', entao assim que ele mudar de andar a rota
    // continua do mesmo ponto. Se ele empacar em cima da escada, o relogio de travado
    // abaixo pula o node como sempre — a ancora nao congela a cacada.
    const anchor = floorAnchor(nodes[this.index], me);
    // acabou de subir/descer uma escada: pega o proximo node DESTE andar (senao o A* nao
    // acha caminho e o motor perde 3,5 s achando que travou)
    if (!anchor && nodes[this.index]!.z !== me.z) {
      const here = indexOnFloor(nodes, this.index, me.z);
      if (here === -1) { this.lastPos = null; return { status: "a rota esta' em outro andar", index: this.index }; }
      // consome tambem os nodes que ele ja' alcancou NESTE andar (cair em cima do primeiro
      // deles e' o normal depois de uma escada), senao a rota manda andar ate' o proprio tile
      this.index = nextNodeIndex(nodes, here, me, cfg.skipNearby);
      this.lastWalkIndex = -1;
      this.lastPos = { ...me };
      this.lastMoveAt = t;
    }
    // travou: posicao nao muda ha' STUCK_MS -> pula o node
    if (this.lastPos && this.lastPos.x === me.x && this.lastPos.y === me.y && this.lastPos.z === me.z) {
      if (t - this.lastMoveAt > this.STUCK_MS) {
        this.index = (this.index + 1) % nodes.length;
        this.lastMoveAt = t; this.lastWalkIndex = -1;
        return { status: `travou: pulando para o node ${this.index + 1}`, index: this.index };
      }
    } else { this.lastPos = { ...me }; this.lastMoveAt = t; }
    const node = anchor ?? nodes[this.index]!;
    const status = anchor
      ? `fora do andar do node ${this.index + 1}: voltando a escada`
      : `indo ao node ${this.index + 1}/${nodes.length}`;
    // reemite o caminho quando o node muda ou a cada REISSUE_MS (o autowalk do servidor consome a fila)
    if (this.lastWalkIndex !== this.index || this.lastWalkAnchored !== !!anchor || t - this.lastWalkAt >= this.REISSUE_MS) {
      this.lastWalkIndex = this.index; this.lastWalkAnchored = !!anchor; this.lastWalkAt = t;
      return { walkTo: node, status, index: this.index };
    }
    return { status, index: this.index };
  }
}
