import { OutputMessage } from "./OutputMessage";
import { ClientOpcode } from "./opcodes";
import { rsaEncrypt, rsaSize, ELYSERA_RSA_MODULUS } from "./crypto/rsa";
import type { XteaKey } from "./crypto/xtea";

/**
 * Constantes do protocolo que este client fala. Espelho do que o OTClient manda
 * para o Canary com versao 1525 (features.lua + protocolgamesend.cpp).
 *
 * OS 5 = "novo Windows" (o que o client oficial manda). Com OS >= 10 o Canary
 * liga o modo OTCR (item shader em todo item, 0x43 com features, 0x6D com
 * duracao do passo) — fica para quando o client web quiser auras/effects.
 */
export const PROTOCOL = {
  clientVersion: 1525,
  protocolVersion: 1525,
  os: 5,
  assetIdentifier: "",
} as const;

export interface LoginPacketParams {
  sessionKey: string;
  characterName: string;
  xteaKey: XteaKey;
  challengeTimestamp: number;
  challengeRandom: number;
  rsaModulus?: string;
}

/**
 * Monta o payload do 0x0A (ClientPendingGame) com o bloco RSA de 128 bytes:
 *   [0][xtea x4][gm=0][sessionKey][characterName][ts u32][rand u8][zeros...]
 */
export function buildLoginPacket(p: LoginPacketParams): Uint8Array {
  const modulus = p.rsaModulus ?? ELYSERA_RSA_MODULUS;
  const msg = new OutputMessage(512);
  msg.addU8(ClientOpcode.PendingGame);
  msg.addU16(PROTOCOL.os);
  msg.addU16(PROTOCOL.protocolVersion);
  msg.addU32(PROTOCOL.clientVersion);
  msg.addString(String(PROTOCOL.clientVersion));
  msg.addString(PROTOCOL.assetIdentifier);
  msg.addU8(0); // preview state

  const rsa = new OutputMessage(256);
  rsa.addU8(0); // 1o byte do bloco RSA precisa ser 0
  for (const k of p.xteaKey) rsa.addU32(k);
  rsa.addU8(0); // gamemaster flag
  rsa.addString(p.sessionKey);
  rsa.addString(p.characterName);
  rsa.addU32(p.challengeTimestamp >>> 0);
  rsa.addU8(p.challengeRandom);
  const size = rsaSize(modulus);
  if (rsa.length > size) throw new RangeError("bloco de login maior que o RSA");
  const block = new Uint8Array(size);
  block.set(rsa.toBytes());
  msg.addBytes(rsaEncrypt(block, modulus));
  return msg.toBytes();
}
