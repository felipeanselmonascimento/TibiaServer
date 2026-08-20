/*
 * Copyright (c) 2010-2026 OTClient <https://github.com/edubart/otclient>
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in
 * all copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
 * THE SOFTWARE.
 */

#pragma once
#include <obfuscate.h>

static constexpr float DEFAULT_DISPLAY_DENSITY = 1.f;

// APPEARANCES
#define BYTES_IN_SPRITE_SHEET 384 * 384 * 4
#define LZMA_UNCOMPRESSED_SIZE BYTES_IN_SPRITE_SHEET + 122
#define LZMA_HEADER_SIZE LZMA_PROPS_SIZE + 8
#define SPRITE_SHEET_WIDTH_BYTES 384 * 4

// ENCRYPTION SYSTEM
// Enable client encryption
#define ENABLE_ENCRYPTION 1
// Enable client encryption maker/builder.
// You can compile it once and use this executable to only encrypt client files once with command --encrypt which will be using password below.
// Ligado tambem no exe distribuido: --encrypt so CIFRA (nao existe --decrypt),
// entao nao da poder extra a ninguem — e nos poupa um segundo build.
#define ENABLE_ENCRYPTION_BUILDER 1
// for security reasons make sure you are using password with at last 100+ characters
#define ENCRYPTION_PASSWORD AY_OBFUSCATE("LB67Y38M15j89uOQaAvx3AFxqQ6Y20gO858mvLmLkjtCrYTzjPHKPCVL5JRI7jUAZVAEwlfOXjMTQDFR6HymsV86kwql4eOAPsmVYOC8u2wqzC42D9L0vsRE")
// do not insert special characters in the header (ONLY UPPERCASE LETTERS, LOWERCASE LETTERS AND NUMBERS) | example: #define ENCRYPTION_HEADER AY_OBFUSCATE("21UsO5ARfRnIScs415BNMab")
#define ENCRYPTION_HEADER AY_OBFUSCATE("d7fgkWLymO8v5btS6M0YZIcF")

// --- Elysera protection, camada 1: ChaCha20-Poly1305 + HKDF por arquivo -------
// Enable AEAD encryption (ChaCha20-Poly1305) with a per-file key derived via
// HKDF-SHA256(master, salt, info=asset virtual path). Mata known-plaintext (cada
// arquivo tem chave e nonce proprios) e o tool generico de otclient (a cifra XOR
// posicional some). Header proprio ("d7fgkW... " continua so p/ detectar arquivo
// cifrado; o corpo depois do header agora e' nonce||ciphertext||tag).
// 0 volta a cifra XOR legada (compat/rollback). Requer o builder recifrar.
#define ENABLE_ENCRYPTION_AEAD 1
// Master secret p/ derivar as chaves por arquivo (boot-tier). 100+ chars, sem
// casar com a senha XOR legada. TROCAR antes do live e rotacionar a cada publish
// sensivel.
//
// CAMADA 4 (anti-tamper): o segredo NAO fica num literal unico — vem em tres
// partes montadas em runtime (bootMasterKey), e o resultado ainda e' amarrado ao
// HASH DA SECAO .text do proprio binario (textSectionHash). Patchar um byte de
// codigo -> hash diferente -> master diferente -> NADA decifra. Nao e' um `if`
// que se NOPa: a chave E' funcao dos bytes do codigo. Auto-consistente: o MESMO
// binario sela (--pack/--encrypt) e abre os assets, e o .text e' byte-identico
// depois do rename p/ Elysera.bin (o --encrypt pula .exe; rename nao muda bytes).
#define ENCRYPTION_MASTER_KEY_A AY_OBFUSCATE("vHNdWs02wO65HVmTjic6w7HAlHJCotKKyNlmaqPE")
#define ENCRYPTION_MASTER_KEY_B AY_OBFUSCATE("2drz8RrgO3L37gUGDHVgdLiYvxWz0WCxrI0VZnoR")
#define ENCRYPTION_MASTER_KEY_C AY_OBFUSCATE("EbDq5hd6wPYADL0Nnlr7PNTQbrVnrTccDk1xIbVS")
// Salt fixo do HKDF (nao e' segredo, mas amarra as chaves a este projeto).
#define ENCRYPTION_HKDF_SALT AY_OBFUSCATE("elysera-uAdjkogHLBeBrN6Ok9XS2VKP-v2")

// DISCORD RPC (https://discord.com/developers/applications)
// Enable Discord Rich Presence
#ifndef ENABLE_DISCORD_RPC
#define ENABLE_DISCORD_RPC 0 // 1 to enable | 0 to disable
#endif
#define RPC_API_KEY "1060650448522051664" // Your API Key
// RPC Configs (https://youtu.be/zCHYtRlD58g) step by step to config your rich presence
#define SHOW_CHARACTER_NAME_RPC 1 // 1 to enable | 0 to disable
#define SHOW_CHARACTER_LEVEL_RPC 1 // 1 to enable | 0 to disable
#define SHOW_CHARACTER_WORLD_RPC 1 // 1 to enable | 0 to disable
#define OFFLINE_RPC_TEXT "Selecting Character..." // Message at client startup | offline character
#define STATE_RPC_TEXT "github.com/mehah/otclient" // State Text
#define RPC_LARGE_IMAGE "rpc-logo" // Large Image Name (Imported to API)
#define RPC_LARGE_TEXT "OTClient - Redemption" // Large Text (Text showed at tooltip large image)
