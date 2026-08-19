/*
 * Elysera asset container (.epk) — camada 1b da proteção do client.
 *
 * Empacota data/, modules/, mods/ (já cifrados pela camada 1) num BLOB ÚNICO com
 * ÍNDICE CIFRADO. Hoje um atacante vê a árvore inteira (nome + tamanho de cada
 * arquivo) e sabe onde está o map_donate.lua ou qual blob é um outfit. No
 * container ele vê só um blob opaco: o índice (nomes → offsets) é AEAD, então
 * nem a lista de arquivos vaza.
 *
 * O container é montado como um archiver custom do PhysFS (PHYSFS_registerArchiver),
 * que o otclient já usa para todos os assets. Cada blob é o arquivo cifrado da
 * camada 1 (header + AEAD). O ARCHIVER decifra na leitura (ele conhece a keyPath
 * canônica de cada blob pelo índice) e serve texto puro — o ResourceManager não
 * precisa saber do container. Isso resolve o problema de o mesmo arquivo ser
 * pedido por vários caminhos virtuais (o PHYSFS_getRealDir de um arquivo do .epk
 * apontaria pro container, não pra pasta, e a keyPath não seria reconstruível).
 *
 * Formato:
 *   [MAGIC 8B "ELYSPK\x01\x00"]
 *   [indexSealedLen: uint64 LE]
 *   [indexSealed: AEAD(nonce||cipher||tag), chave = HKDF(master, salt, INDEX_INFO)]
 *   [blobRegion: arquivos cifrados da camada 1 concatenados]
 *
 * Índice (texto puro antes do AEAD), binário LE:
 *   [entryCount: uint32]
 *   repete entryCount:
 *     [pathLen: uint16][path bytes]      caminho virtual de lookup (lowercase)
 *     [keyLen:  uint16][keyPath bytes]   keyPath canônica do blob (lowercase)
 *     [blobOffset: uint64]               relativo ao início da blobRegion
 *     [blobSize:   uint64]
 * Várias entradas apontam pro MESMO (offset,size,keyPath): um arquivo físico
 * ("data/fonts/ttf/verdana.ttf") fica acessível também pelo caminho que o mount
 * de data/ strippava ("fonts/ttf/verdana.ttf"), sem duplicar bytes. A keyPath é
 * sempre a do arquivo físico (o que a camada 1 usou pra cifrar).
 */

#pragma once

#include <cstdint>
#include <string>

namespace epk {

inline constexpr char MAGIC[8] = { 'E', 'L', 'Y', 'S', 'P', 'K', '\x01', '\x00' };
inline constexpr int MAGIC_LEN = 8;
// info do HKDF que deriva a chave do índice (distinta das chaves por-arquivo).
inline constexpr const char* INDEX_INFO = "__epk_index__";

} // namespace epk
