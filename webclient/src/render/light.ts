/** teto do escurecimento: nem na noite fechada a tela fica 100% preta */
const MAX_DARKNESS = 0.85;

/**
 * Quanto a tela escurece (0 = dia claro, 0.85 = breu), pela regra do OTClient
 * (`MapView::updateLight`): abaixo do nivel do mar a luz do MUNDO nao vale nada —
 * caverna e' noite fechada sempre — e por cima de tudo entra um PISO de luz
 * ambiente escolhido pelo jogador (`minimumAmbientLight`), que e' o que permite
 * "deixar sempre de dia" sem mexer no servidor.
 */
export function ambientDarkness(worldIntensity: number, underground: boolean, minAmbient: number): number {
  const floor = Math.round(Math.min(1, Math.max(0, minAmbient)) * 255);
  const intensity = Math.max(floor, underground ? 0 : worldIntensity);
  return Math.min(MAX_DARKNESS, Math.max(0, 1 - intensity / 255));
}
