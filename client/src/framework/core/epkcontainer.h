/*
 * Elysera asset container (.epk) — camada 1b/3 da proteção do client.
 *
 * Empacota um conjunto de arquivos num BLOB ÚNICO com ÍNDICE CIFRADO. Esconde a
 * árvore (nomes/tamanhos) e cifra cada arquivo. Dois containers, por TIER:
 *
 *   - boot.epk   (tier BOOT):  corelib, client_*, data/ (UI) e o que a tela de
 *                login precisa. Cifrado com a chave EMBUTIDA no binário. Montado
 *                no startup.
 *   - assets.epk (tier ASSET): os módulos game_* de valor (store, wheel, forge,
 *                cyclopedia...). Cifrado com uma chave REMOTA que NÃO está no
 *                pacote — vem do login server depois de autenticar (camada 3).
 *                Montado só APÓS o login. Sem a chave, indecifrável.
 *
 * O archiver decifra na leitura e serve texto puro — o ResourceManager não vê o
 * container. Cada arquivo é indexado por vários caminhos-alias (completo "data/x"
 * + strippado "x") apontando pro mesmo blob, reproduzindo os mounts de pasta.
 *
 * Formato:
 *   [MAGIC 8B "ELYSPK\x02\x00"]
 *   [tierByte 1B]  0 = boot (chave embutida), 1 = asset (chave remota)
 *   [indexSealedLen: uint64 LE]
 *   [indexSealed: AEAD(nonce||cipher||tag), chave = HKDF(masterDoTier, salt, INDEX_INFO)]
 *   [blobRegion: cada arquivo selado individualmente]
 *
 * Índice (texto puro antes do AEAD), binário LE:
 *   [entryCount: uint32]
 *   repete entryCount:
 *     [pathLen: uint16][path]      caminho virtual de lookup (lowercase)
 *     [keyLen:  uint16][keyPath]   keyPath canônica do blob (lowercase)
 *     [blobOffset: uint64]         relativo ao início da blobRegion
 *     [blobSize:   uint64]         tamanho do blob SELADO (nonce||cipher||tag)
 * Cada blob = AEAD(HKDF(masterDoTier, salt, keyPath), texto_puro). Sem header
 * de camada 1 — o índice delimita e o tier define o master.
 */

#pragma once

#include <cstdint>
#include <string>

namespace epk {

inline constexpr char MAGIC[8] = { 'E', 'L', 'Y', 'S', 'P', 'K', '\x02', '\x00' };
inline constexpr int MAGIC_LEN = 8;
// info do HKDF que deriva a chave do índice (distinta das chaves por-arquivo).
inline constexpr const char* INDEX_INFO = "__epk_index__";

inline constexpr uint8_t TIER_BOOT = 0;
inline constexpr uint8_t TIER_ASSET = 1;

} // namespace epk
