export interface IMapRenderer {
  mount(container: HTMLElement): Promise<void>;
  resize(width: number, height: number): void;
  destroy(): void;
}
