/** Pub/sub tipado, sem dependencia de DOM (serve no Worker tambem). */
type AnyHandler = (...args: unknown[]) => void;

export class EventBus<Events extends Record<string, unknown[]>> {
  private readonly listeners = new Map<keyof Events, Set<AnyHandler>>();

  on<K extends keyof Events>(event: K, handler: (...args: Events[K]) => void): () => void {
    let set = this.listeners.get(event);
    if (!set) { set = new Set(); this.listeners.set(event, set); }
    const h = handler as unknown as AnyHandler;
    set.add(h);
    return () => { set.delete(h); };
  }

  emit<K extends keyof Events>(event: K, ...args: Events[K]): void {
    const set = this.listeners.get(event);
    if (!set) return;
    for (const handler of set) handler(...(args as unknown[]));
  }
}
