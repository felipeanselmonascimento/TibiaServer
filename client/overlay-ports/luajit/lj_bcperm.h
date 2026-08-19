/*
 * Permutação de opcodes do bytecode LuaJIT  camada 2b da proteção do client.
 *
 * NÃO mexe na VM (a numeração interna dos opcodes fica padrão, então o
 * interpretador em assembly e o JIT  que dependem de faixas contíguas  não
 * quebram). Só o FORMATO SERIALIZADO muda: lj_bcwrite permuta o byte do opcode
 * ao gerar o dump (o `luajit -b` do publish), lj_bcread desfaz ao carregar. Um
 * decompilador público (ljd/luajit-decomp) lê o dump com a numeração errada e
 * produz lixo; o client, com a tabela inversa embutida, carrega normal.
 *
 * Bijeção de 0..255 (cobre qualquer valor de byte de opcode). Gerada com semente
 * fixa; trocar a semente = novo par perm/inv (client e o luajit -b do publish
 * PRECISAM sair do mesmo fonte, senão o bytecode não carrega).
 */
#ifndef LJ_BCPERM_H
#define LJ_BCPERM_H

#include <stdint.h>

/* Flag no header do BCDUMP marcando dump com opcodes permutados. bcwrite sempre
 * seta; bcread so desfaz a permutacao se o flag estiver presente. Assim bytecode
 * pre-existente (locales compilados com luajit stock, sem o flag) e o libbc (sem
 * header) carregam intactos. Bit livre: BCDUMP_F_KNOWN vai ate 0x08; 0x10 livre. */
#define BCDUMP_F_ELYPERM 0x10

/* aplicada na ESCRITA do dump (lj_bcwrite) */
static const uint8_t LJ_BCPERM[256] = {
  207, 140, 202, 129, 161,  64, 239, 219, 102, 224, 105, 111,  57,  24, 245, 121,
   60,  67,  37, 187,  92,  26,   3, 213,  32, 164, 189,  58, 118,  71, 203, 248,
   88, 240,  40,  19,  49,  16, 199, 141, 110, 163, 123, 194, 211,  38, 101, 113,
   59, 217,  29, 242,  47, 184, 166, 223, 134,  78, 162, 135, 139, 145,  14, 131,
  181,  91, 182,  50,  68, 153,  83,  89,  51, 180,   4, 178, 144, 198, 125,  87,
  169, 222,  66, 208,  15,  12, 231,  98, 190,  53, 115, 132,  76,  77, 170, 188,
   80, 243, 156,  23,  97, 147, 165, 146,  30, 232, 104, 167, 218,  11, 142, 229,
  126, 150, 247,   8,  17, 136, 197,  27,  65, 221, 210, 168,   9,  52,  90,  39,
  119, 251, 120, 236,  42, 191, 172, 244,  41,   0,  69, 128, 209, 235, 103, 238,
  107,  28,  82,  99, 174, 157,  62, 175, 100,  43,  22, 206, 116, 127,  10,  85,
   84, 117, 138, 193, 124,   7,  31, 250, 255, 214, 241,  18, 226, 112, 149,  55,
  230,  56,   1,  20, 108,  96,  93, 205, 148, 227, 253,  73, 160, 152, 212, 176,
  254, 192,  86,   5,  44, 215, 220, 216, 228, 196, 233, 143,  21, 171, 185,  63,
   79,  81, 154, 249, 159,  95,  33, 246, 173, 106, 201,  75,  13, 151,  35, 183,
  114, 109,  25,  72,  74, 133,  54, 200,  61, 130,  70, 252, 137,   6, 204,  46,
  158,   2,  36, 195, 237, 225,  94,  48,  34, 179, 155, 234, 177, 186,  45, 122,
};

/* inversa, aplicada na LEITURA do dump (lj_bcread) */
static const uint8_t LJ_BCINVPERM[256] = {
  137, 178, 241,  22,  74, 195, 237, 165, 115, 124, 158, 109,  85, 220,  62,  84,
   37, 116, 171,  35, 179, 204, 154,  99,  13, 226,  21, 119, 145,  50, 104, 166,
   24, 214, 248, 222, 242,  18,  45, 127,  34, 136, 132, 153, 196, 254, 239,  52,
  247,  36,  67,  72, 125,  89, 230, 175, 177,  12,  27,  48,  16, 232, 150, 207,
    5, 120,  82,  17,  68, 138, 234,  29, 227, 187, 228, 219,  92,  93,  57, 208,
   96, 209, 146,  70, 160, 159, 194,  79,  32,  71, 126,  65,  20, 182, 246, 213,
  181, 100,  87, 147, 152,  46,   8, 142, 106,  10, 217, 144, 180, 225,  40,  11,
  173,  47, 224,  90, 156, 161,  28, 128, 130,  15, 255,  42, 164,  78, 112, 157,
  139,   3, 233,  63,  91, 229,  56,  59, 117, 236, 162,  60,   1,  39, 110, 203,
   76,  61, 103, 101, 184, 174, 113, 221, 189,  69, 210, 250,  98, 149, 240, 212,
  188,   4,  58,  41,  25, 102,  54, 107, 123,  80,  94, 205, 134, 216, 148, 151,
  191, 252,  75, 249,  73,  64,  66, 223,  53, 206, 253,  19,  95,  26,  88, 133,
  193, 163,  43, 243, 201, 118,  77,  38, 231, 218,   2,  30, 238, 183, 155,   0,
   83, 140, 122,  44, 190,  23, 169, 197, 199,  49, 108,   7, 198, 121,  81,  55,
    9, 245, 172, 185, 200, 111, 176,  86, 105, 202, 251, 141, 131, 244, 143,   6,
   33, 170,  51,  97, 135,  14, 215, 114,  31, 211, 167, 129, 235, 186, 192, 168,
};

#endif
