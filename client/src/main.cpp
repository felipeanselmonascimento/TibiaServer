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

#include "client/client.h"
#include "client/gameconfig.h"
#include "framework/core/epkarchiver.h"
#include "framework/core/epkcontainer.h"
#include "framework/core/graphicalapplication.h"
#include "framework/core/resourcemanager.h"
#include "framework/luaengine/luainterface.h"
#include "framework/platform/platform.h"
#include "framework/util/crypt.h"

#include <physfs.h>

#include <cctype>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <vector>
#ifdef ANDROID
#include <android/log.h>
#define ALOGD(...) __android_log_print(ANDROID_LOG_DEBUG, "OTClientMobile", __VA_ARGS__)
#else
#define ALOGD(...)
#endif
#ifdef FRAMEWORK_EDITOR
#include "tools/datdump.h"
#endif
#include <iostream>
#include <ctime>
#include <algorithm>
#include <cstdlib>

#ifndef ANDROID
#if ENABLE_DISCORD_RPC == 1
#include "client/game.h"
#include "client/localplayer.h"
#include <framework/discord/discord.h>
#endif
#endif

#ifdef FRAMEWORK_NET
#include <framework/net/protocolhttp.h>
#endif

#ifdef _WIN32
// Em notebooks hibridos (NVIDIA Optimus / AMD switchable) o contexto OpenGL
// abre por padrao na GPU integrada — driver da Intel Arc chegou a derrubar a
// maquina (bugcheck 0x119) ao redimensionar a janela. Estes exports pedem a
// GPU dedicada diretamente ao driver.
extern "C" {
    __declspec(dllexport) unsigned long NvOptimusEnablement = 0x00000001;
    __declspec(dllexport) int AmdPowerXpressRequestHighPerformance = 1;
}
#endif

#ifdef ANDROID
extern "C" {
#endif

namespace {

bool shouldShowHelp(const std::vector<std::string>& args)
{
    for (const auto& arg : args) {
        if (arg == "--help" || arg == "-h" || arg == "/?")
            return true;
    }
    return false;
}

std::string parseUserDir(const std::vector<std::string>& args)
{
    static const std::string prefix = "--user-dir=";
    for (const auto& arg : args) {
        if (arg.starts_with(prefix))
            return arg.substr(prefix.size());
    }
    return {};
}

void printHelp(const std::string& executableName)
{
    std::cout << "Usage: " << executableName << " [options]\n\n"
                 "General options:\n"
                 "  --help, -h, /?              Show this help message and exit\n"
                 "  --user-dir=<path>           Use <path> for configs/profiles instead of the default user dir\n"
                 "  --encrypt <password>        Encrypt assets (requires ENABLE_ENCRYPTION == 1 && ENABLE_ENCRYPTION_BUILDER == 1 build)\n\n"
                 "DAT debugging:\n"
                 "  --dump-dat-to-json=<path|ver> Dump the specified Tibia DAT file or version as JSON (requires FRAMEWORK_EDITOR build)\n"
                 "    --dump-dat-output=<path>    Write JSON to file instead of stdout\n"
                 "    --dump-dat-compact          Emit compact (single-line) JSON\n";
}

std::string buildStartupTimestamp()
{
    std::time_t now = std::time(nullptr);
    std::tm localTime{};
#ifdef _WIN32
    localtime_s(&localTime, &now);
#else
    localtime_r(&now, &localTime);
#endif

    char buffer[64];
    if (std::strftime(buffer, sizeof(buffer), "%b %d %Y %H:%M:%S", &localTime) == 0) {
        return "unknown";
    }

    return buffer;
}

} // namespace

int main(const int argc, const char* argv[])
{
    std::vector<std::string> args(argv, argv + argc);

    // O jogo so roda pelo launcher, que se marca com TIBIASERVER_LAUNCHER=1 ao
    // abrir o client (o login e' feito aqui dentro, na tela de login do proprio
    // jogo — estilo RubinOT). Aberto de qualquer outra forma, encerra em
    // silencio — antes de criar janela ou carregar assets — para que "clicar no
    // arquivo" nao faca absolutamente nada. TIBIASERVER_DEV=1 libera em
    // desenvolvimento. No browser (Emscripten) nao ha launcher nem env: a
    // pagina e' o launcher.
#if !defined(ANDROID) && !defined(__EMSCRIPTEN__)
    {
        const char* launcherMark = std::getenv("TIBIASERVER_LAUNCHER");
        const char* devMode = std::getenv("TIBIASERVER_DEV");
        const bool fromLauncher = launcherMark != nullptr && launcherMark[0] != '\0' && launcherMark[0] != '0';
        const bool isDev = devMode != nullptr && devMode[0] != '\0' && devMode[0] != '0';
        const bool isEncryptRun = std::find(args.begin(), args.end(), "--encrypt") != args.end();
        const bool isVerifyRun = std::find(args.begin(), args.end(), "--verify-encryption") != args.end();
        const bool isProbeRun = std::find(args.begin(), args.end(), "--verify-tree") != args.end()
                             || std::find(args.begin(), args.end(), "--pack") != args.end()
                             || std::find(args.begin(), args.end(), "--epk-read") != args.end();
        if (!fromLauncher && !isDev && !isEncryptRun && !isVerifyRun && !isProbeRun)
            return 0;
    }
#endif

    g_logger.info("Application started at {}", buildStartupTimestamp());

    // process args encoding
    g_platform.init(args);
    ALOGD("main: platform init done");

    // initialize resources
#ifdef ANDROID
    // Unzip Android assets/data.zip
        ALOGD("main: starting unZipAssetData...");
        g_androidManager.unZipAssetData();
        ALOGD("main: unZipAssetData complete");
        g_resources.init(nullptr);
        ALOGD("main: resources init done");
#else
    g_resources.init(args[0].data());
#endif

    // a --user-dir override isolates all persisted state (configs, remember
    // password, bot profiles) under a caller-chosen dir; set before init.lua
    // resolves the write dir via setupUserWriteDir. see #1540
    if (const auto userDir = parseUserDir(args); !userDir.empty()) {
        g_resources.setUserDirOverride(userDir);
    }

#if ENABLE_ENCRYPTION == 1 && ENABLE_ENCRYPTION_BUILDER == 1
    if (std::find(args.begin(), args.end(), "--encrypt") != args.end()) {
        g_lua.init();
        g_resources.runEncryption(args.size() >= 3 ? args[2] : std::string(ENCRYPTION_PASSWORD));
        g_logger.info("Encryption complete");
        std::printf("Encryption complete\n");
        std::fflush(stdout);
#ifdef WIN32
        // MessageBox só no uso manual; em DEV/headless (publish scriptado) ele
        // travaria o processo esperando um clique.
        if (std::getenv("TIBIASERVER_DEV") == nullptr)
            MessageBoxA(NULL, "Encryption complete", "Success", 0);
#endif
        return 0;
    }
#endif

#if ENABLE_ENCRYPTION_AEAD == 1
    // Self-test do round-trip da camada 1: prova que a chave derivada pelo
    // BUILDER (caminho de disco "./data/x") bate com a do LEITOR (caminho
    // virtual "/data/x") — o unico ponto onde o desenho quebra em silencio.
    // Roda headless (sem janela/assets), imprime PASS/FAIL e sai. Faz parte do
    // pipeline de publish: build -> --verify-encryption -> encrypt -> manifest.
    if (std::find(args.begin(), args.end(), "--verify-encryption") != args.end()) {
        const std::string sample = "return { foo = 42, bar = \"elysera\", n = 1337 }\n";
        bool allOk = true;
        const std::pair<std::string, std::string> cases[] = {
            { "./data/test.lua", "/data/test.lua" },
            { ".\\data\\things\\1525\\sample.dat", "/data/things/1525/sample.dat" },
            { "./modules/game_things/things.lua", "modules/game_things/things.lua" },
        };
        for (const auto& [buildPath, readPath] : cases) {
            const std::string sealed = ResourceManager::aeadEncrypt(sample, buildPath);
            std::string plain;
            const bool ok = !sealed.empty() &&
                            ResourceManager::aeadDecrypt(sealed, readPath, plain) &&
                            plain == sample;
            allOk = allOk && ok;
            std::printf("[verify-encryption] %-45s <-> %-35s : %s\n",
                        buildPath.c_str(), readPath.c_str(), ok ? "PASS" : "FAIL");
        }
        // Buffer GRANDE (2 MB) — pega bug de cripto dependente de tamanho.
        {
            std::string big;
            big.reserve(2 * 1024 * 1024);
            for (size_t i = 0; i < 2u * 1024 * 1024; ++i)
                big.push_back(static_cast<char>((i * 2654435761u) & 0xFF));
            const std::string sealed = ResourceManager::aeadEncrypt(big, "./data/big.bin");
            std::string plain;
            const bool ok = !sealed.empty() &&
                            ResourceManager::aeadDecrypt(sealed, "data/big.bin", plain) &&
                            plain == big;
            allOk = allOk && ok;
            std::printf("[verify-encryption] large-buffer(2MB) round-trip : %s (sealed=%zu)\n",
                        ok ? "PASS" : "FAIL", sealed.size());
        }
        // Chave errada / dado adulterado tem que FALHAR (tag Poly1305).
        {
            const std::string sealed = ResourceManager::aeadEncrypt(sample, "./data/a.lua");
            std::string plain;
            const bool rejectedWrongPath = !ResourceManager::aeadDecrypt(sealed, "/data/b.lua", plain);
            std::string tampered = sealed;
            if (!tampered.empty()) tampered[tampered.size() / 2] ^= 0x01;
            const bool rejectedTamper = !ResourceManager::aeadDecrypt(tampered, "/data/a.lua", plain);
            allOk = allOk && rejectedWrongPath && rejectedTamper;
            std::printf("[verify-encryption] reject wrong-key:%s  reject-tamper:%s\n",
                        rejectedWrongPath ? "PASS" : "FAIL",
                        rejectedTamper ? "PASS" : "FAIL");
        }
        std::printf("[verify-encryption] RESULT: %s\n", allOk ? "ALL PASS" : "FAILURE");
        std::fflush(stdout);
        return allOk ? 0 : 1;
    }

    // Pipeline: --verify-tree <dir>
    // Anda o dir como o builder (caminhos de disco), decifra cada arquivo com
    // header e reporta os que falham. Roda com CWD no <dir>.
    if (auto it = std::find(args.begin(), args.end(), "--verify-tree"); it != args.end()) {
        const auto idx = std::distance(args.begin(), it);
        const std::string root = (idx + 1 < static_cast<long>(args.size())) ? args[idx + 1] : ".";
        const std::string hdr(ENCRYPTION_HEADER);
        int total = 0, sealed = 0, failed = 0;
        for (const auto& e : std::filesystem::recursive_directory_iterator(root)) {
            if (!e.is_regular_file()) continue;
            const std::string fp = e.path().string();
            std::ifstream f(fp, std::ios::binary);
            std::string d((std::istreambuf_iterator<char>(f)), std::istreambuf_iterator<char>());
            ++total;
            if (d.size() < hdr.size() || d.compare(0, hdr.size(), hdr) != 0) continue;
            ++sealed;
            // keypath = caminho relativo ao root, normalizado como o builder
            std::string rel = std::filesystem::relative(e.path(), root).string();
            const std::string keypath = ResourceManager::assetKeyPath(rel);
            std::string out;
            if (!ResourceManager::aeadDecrypt(d.substr(hdr.size()), "/" + keypath, out)) {
                // aeadDecrypt usa PhysFS; sem mount cai no fallback assetKeyPath("/"+keypath)=keypath
                ++failed;
                std::printf("[verify-tree] FAIL %s (keypath=%s size=%zu)\n", rel.c_str(), keypath.c_str(), d.size());
            }
        }
        std::printf("[verify-tree] total=%d sealed=%d failed=%d\n", total, sealed, failed);
        std::fflush(stdout);
        return failed ? 1 : 0;
    }

    // Pipeline: --pack <root> <out.epk> <tier> <assetModulesCsv>
    // Empacota arquivos PLANOS (bytecode, nao cifrados) num container .epk com
    // indice cifrado, selando cada blob com a chave do TIER.
    //   tier=boot : data/ (menos things/sounds) + mods/ + modules/ EXCETO os
    //               modulos asset-tier. Chave embutida. Monta no boot.
    //   tier=asset: SO os modulos asset-tier (game_* de valor). Chave remota
    //               (setAssetTierKey deve estar setada). Monta apos o login.
    // <assetModulesCsv> = lista de nomes de modulo asset-tier (ex "game_store,
    // game_wheel"). No boot pula modules/<m>/; no asset inclui so eles.
    if (auto it = std::find(args.begin(), args.end(), "--pack"); it != args.end()) {
        const auto idx = std::distance(args.begin(), it);
        if (idx + 3 >= static_cast<long>(args.size())) {
            std::printf("uso: --pack <root> <out.epk> <boot|asset> <assetModulesCsv>\n");
            return 2;
        }
        const std::filesystem::path root = args[idx + 1];
        const std::filesystem::path outPath = args[idx + 2];
        const std::string tierArg = args[idx + 3];
        const std::string assetCsv = (idx + 4 < static_cast<long>(args.size())) ? args[idx + 4] : "";
        const bool assetTier = (tierArg == "asset");

        // Chave do asset-tier vem do ambiente (o publish gera aleatoria e a
        // registra pro login server). Sem ela nao da pra selar o asset-tier.
        if (assetTier) {
            const char* ak = std::getenv("TIBIASERVER_ASSET_KEY");
            if (!ak || ak[0] == '\0') {
                std::printf("[pack] TIBIASERVER_ASSET_KEY nao setada (asset-tier)\n");
                return 2;
            }
            g_resources.setAssetTierKey(ak);
        }

        auto le = [](uint64_t v, int bytes, std::string& s) {
            for (int i = 0; i < bytes; ++i) s.push_back(static_cast<char>((v >> (8 * i)) & 0xFF));
        };
        auto lower = [](std::string s) {
            std::transform(s.begin(), s.end(), s.begin(),
                           [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
            return s;
        };
        // conjunto de modulos asset-tier (lowercase)
        std::vector<std::string> assetMods;
        for (size_t p = 0; p < assetCsv.size();) {
            const auto c = assetCsv.find(',', p);
            const auto tok = lower(assetCsv.substr(p, c == std::string::npos ? std::string::npos : c - p));
            if (!tok.empty()) assetMods.push_back(tok);
            if (c == std::string::npos) break;
            p = c + 1;
        }
        auto isAssetModulePath = [&](const std::string& rel) {
            // asset-tier: os modulos de feature do RubinOT vivem em mods/ (e alguns
            // em modules/). Casa o nome do modulo (1o componente apos modules//mods/).
            std::string after;
            if (rel.starts_with("modules/")) after = rel.substr(std::string("modules/").size());
            else if (rel.starts_with("mods/")) after = rel.substr(std::string("mods/").size());
            else return false;
            const auto slash = after.find('/');
            const auto mod = (slash == std::string::npos) ? after : after.substr(0, slash);
            for (const auto& m : assetMods) if (m == mod) return true;
            return false;
        };

        std::string blobs, indexBody;
        uint32_t entryCount = 0;
        int packedFiles = 0;

        for (const char* top : { "data", "modules", "mods" }) {
            const std::filesystem::path base = root / top;
            if (!std::filesystem::is_directory(base)) continue;
            for (const auto& e : std::filesystem::recursive_directory_iterator(base)) {
                if (!e.is_regular_file()) continue;
                const std::string rel = lower(std::filesystem::relative(e.path(), root).generic_string());
                if (rel.starts_with("data/things/") || rel.starts_with("data/sounds/"))
                    continue; // things/sounds ficam soltos

                // roteia por tier: asset-tier pega SO os modulos asset; boot pega o resto.
                const bool belongsToAsset = isAssetModulePath(rel);
                if (assetTier != belongsToAsset)
                    continue;

                std::ifstream f(e.path(), std::ios::binary);
                std::string data((std::istreambuf_iterator<char>(f)), std::istreambuf_iterator<char>());

                // sela o blob com a chave do tier (keyPath = rel)
                const std::string key = ResourceManager::deriveKey(rel, assetTier);
                if (key.size() != 32) {
                    std::printf("[pack] sem chave para o tier %s (rel=%s)\n", tierArg.c_str(), rel.c_str());
                    return 1;
                }
                const std::string sealedBlob = g_crypt.chacha20Poly1305Encrypt(key, data);
                if (sealedBlob.empty() && !data.empty()) {
                    std::printf("[pack] falha ao selar blob %s\n", rel.c_str());
                    return 1;
                }
                const uint64_t off = blobs.size();
                blobs += sealedBlob;
                ++packedFiles;

                // aliases: caminho completo + strippado (reproduz mounts de pasta)
                std::vector<std::string> aliases = { rel };
                if (const auto slash = rel.find('/'); slash != std::string::npos)
                    aliases.push_back(rel.substr(slash + 1));
                for (const auto& a : aliases) {
                    le(a.size(), 2, indexBody);         indexBody += a;
                    le(rel.size(), 2, indexBody);       indexBody += rel;
                    le(off, 8, indexBody);
                    le(sealedBlob.size(), 8, indexBody);
                    ++entryCount;
                }
            }
        }

        std::string index;
        le(entryCount, 4, index);
        index += indexBody;

        const std::string ikey = ResourceManager::deriveKey(epk::INDEX_INFO, assetTier);
        const std::string sealedIndex = g_crypt.chacha20Poly1305Encrypt(ikey, index);
        if (sealedIndex.empty()) { std::printf("[pack] falha ao cifrar indice\n"); return 1; }

        std::string container(epk::MAGIC, epk::MAGIC_LEN);
        container.push_back(static_cast<char>(assetTier ? epk::TIER_ASSET : epk::TIER_BOOT));
        le(sealedIndex.size(), 8, container);
        container += sealedIndex;
        container += blobs;

        std::ofstream of(outPath, std::ios::binary | std::ios::trunc);
        of.write(container.data(), static_cast<std::streamsize>(container.size()));
        of.close();

        std::printf("[pack] tier=%s %d arquivos, %u entradas, container=%zu bytes -> %s\n",
                    tierArg.c_str(), packedFiles, entryCount, container.size(), outPath.string().c_str());
        std::fflush(stdout);
        return 0;
    }

    // Diagnóstico: --epk-read <container.epk> <path>
    // Monta o .epk e lê um arquivo por dentro do PhysFS (valida o archiver).
    if (auto it = std::find(args.begin(), args.end(), "--epk-read"); it != args.end()) {
        const auto idx = std::distance(args.begin(), it);
        if (idx + 2 >= static_cast<long>(args.size())) {
            std::printf("uso: --epk-read <container.epk> <path>\n");
            return 2;
        }
        epk::registerArchiver();
        // asset-tier precisa da chave remota (via env) pra montar
        if (const char* ak = std::getenv("TIBIASERVER_ASSET_KEY"); ak && ak[0] != '\0')
            g_resources.setAssetTierKey(ak);
        if (!PHYSFS_mount(args[idx + 1].c_str(), nullptr, 0)) {
            std::printf("[epk-read] mount falhou: %s\n", PHYSFS_getErrorByCode(PHYSFS_getLastErrorCode()));
            return 1;
        }
        const std::string path = args[idx + 2];
        PHYSFS_File* f = PHYSFS_openRead(path.c_str());
        if (!f) {
            std::printf("[epk-read] openRead('%s') falhou: %s\n", path.c_str(),
                        PHYSFS_getErrorByCode(PHYSFS_getLastErrorCode()));
            return 1;
        }
        const auto len = PHYSFS_fileLength(f);
        std::string buf(static_cast<size_t>(len), 0);
        PHYSFS_readBytes(f, buf.data(), len);
        PHYSFS_close(f);
        // O archiver já serve texto puro (sem header). Sucesso = leu algo que
        // NÃO começa com o header de cifra.
        const std::string hdr(ENCRYPTION_HEADER);
        const bool stillEncrypted = buf.size() >= hdr.size() && buf.compare(0, hdr.size(), hdr) == 0;
        std::printf("[epk-read] path='%s' plainSize=%lld stillEncrypted=%d ok=%d\n",
                    path.c_str(), static_cast<long long>(len), stillEncrypted ? 1 : 0,
                    (len > 0 && !stillEncrypted) ? 1 : 0);
        std::fflush(stdout);
        return (len > 0 && !stillEncrypted) ? 0 : 1;
    }
#endif

    if (g_resources.launchCorrect(args)) {
        return 0; // started other executable
    }

    // find script init.lua and run it
    ALOGD("main: discovering work dir...");
    if (!g_resources.discoverWorkDir("init.lua"))
        g_logger.fatal("Unable to find work directory, the application cannot be initialized.");
    ALOGD("main: work dir found: %s", g_resources.getWorkDir().c_str());

    if (shouldShowHelp(args)) {
        printHelp(args[0]);
        return 0;
    }

#ifdef FRAMEWORK_EDITOR
    if (const auto dumpRequest = datdump::parseRequest(args); dumpRequest) {
        return datdump::run(*dumpRequest) ? 0 : 1;
    }
#endif

    // initialize application framework and otclient
    ALOGD("main: initializing app framework...");
    const auto drawEvents = ApplicationDrawEventsPtr(&g_client, [](ApplicationDrawEvents*) {});
    g_app.init(args, new GraphicalApplicationContext(g_gameConfig.getSpriteSize(), drawEvents));
    ALOGD("main: app framework initialized");

#ifndef ANDROID
#if ENABLE_DISCORD_RPC == 1
    std::function<bool()> canUpdate = []() -> bool { return g_game.isOnline(); };
    std::function<void(std::string&)> onUpdate = [](std::string& info) {
#if SHOW_CHARACTER_NAME_RPC == 1
            info = "Name: " + g_game.getCharacterName();
#endif
#if SHOW_CHARACTER_LEVEL_RPC == 1
            const auto& level = std::to_string(g_game.getLocalPlayer()->getLevel());
            info += info.empty() ? "Level: " + level : "[" + level + "]";
#endif
#if SHOW_CHARACTER_WORLD_RPC == 1
            if (!info.empty()) info += "\n";
            info += "World: " + g_game.getWorldName();
#endif
    };
    g_discord.init(canUpdate, onUpdate);
#endif
#endif

    ALOGD("main: initializing client...");
    g_client.init(args);
#ifdef FRAMEWORK_NET
    g_http.init();
#endif

    ALOGD("main: running init.lua...");
    if (!g_lua.safeRunScript("init.lua"))
        g_logger.fatal("Unable to run script init.lua!");
    ALOGD("main: init.lua executed successfully");

    // the run application main loop
    g_app.run();

    // unload modules
    g_app.deinit();

    // terminate everything and free memory
    g_client.terminate();
    g_app.terminate();
#ifdef FRAMEWORK_NET
    g_http.terminate();
#endif
    return 0;
}
#ifdef ANDROID
}
#endif
