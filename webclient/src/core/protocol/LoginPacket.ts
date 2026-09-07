import { OutputMessage } from "./OutputMessage";
import { ClientOpcode } from "./opcodes";
import { rsaEncrypt, rsaSize, ELYSERA_RSA_MODULUS } from "./crypto/rsa";
import type { XteaKey } from "./crypto/xtea";

/**
 * Constantes do protocolo que este client fala. Espelho do que o OTClient manda
 * para o Canary com versao 1525 (features.lua + protocolgamesend.cpp).
 *
 * OS 11 = CLIENTOS_OTCLIENT_WINDOWS: o Canary liga o modo OTCR (sendClientLoginPreamble):
 * 0x43 com as features do config (101 item shader, 102/103 creature shader e attached
 * effects, 118 wings/auras/effects/shader no outfit), 0x32 0x00 de preambulo, string de
 * shader em TODO item, bloco custom em TODO outfit e u16 de duracao do passo no 0x6D.
 * E' o wire do nosso OTClient — o que destrava auras e os mods Lua do RubinOT.
 * OS 5 (client oficial) da' o wire stock, sem nada disso.
 */
export const PROTOCOL = {
  clientVersion: 1525,
  protocolVersion: 1525,
  os: 11,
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
