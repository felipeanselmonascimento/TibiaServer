/*
 * Archiver PhysFS do container .epk — camada 1b da proteção do client.
 * Ver epkcontainer.h para o formato.
 *
 * O container inteiro é lido para a RAM no openArchive (sem things/sounds ele é
 * pequeno — só código e UI). O índice cifrado é decifrado uma vez e vira dois
 * mapas em memória: path→(offset,size) e dir→filhos (para o enumerate). Cada
 * openRead devolve um PHYSFS_Io que serve a fatia do blob direto do buffer.
 */

#include "epkarchiver.h"
#include "epkcontainer.h"
#include "resourcemanager.h"
#include "framework/util/crypt.h"

#include <physfs.h>

#include "framework/config.h"

#include <algorithm>
#include <cctype>
#include <cstring>
#include <memory>
#include <set>
#include <string>
#include <unordered_map>
#include <vector>

namespace {

struct Entry
{
    uint64_t offset;      // blob AEAD relativo ao início da blobRegion
    uint64_t size;        // tamanho do blob SELADO (nonce||cipher||tag)
    std::string keyPath;  // keyPath canônica com que o blob foi selado
};

struct EpkArchive
{
    std::vector<uint8_t> data;   // container inteiro em RAM
    uint64_t blobRegion = 0;     // offset absoluto onde a blobRegion começa
    bool assetTier = false;      // false=boot (chave embutida), true=asset (chave remota)
    std::unordered_map<std::string, Entry> files;              // path de lookup → blob
    std::unordered_map<std::string, std::set<std::string>> dirs; // dir → nomes imediatos
};

// Io sobre um buffer de TEXTO PURO já decifrado (compartilhado entre duplicatas).
struct EpkIo
{
    std::shared_ptr<const std::string> plain;
    uint64_t pos = 0;
};

uint64_t readLE64(const uint8_t* p)
{
    uint64_t v = 0;
    for (int i = 0; i < 8; ++i)
        v |= static_cast<uint64_t>(p[i]) << (8 * i);
    return v;
}

uint32_t readLE32(const uint8_t* p)
{
    uint32_t v = 0;
    for (int i = 0; i < 4; ++i)
        v |= static_cast<uint32_t>(p[i]) << (8 * i);
    return v;
}

uint16_t readLE16(const uint8_t* p)
{
    return static_cast<uint16_t>(p[0] | (p[1] << 8));
}

std::string normalizeDir(const std::string& d)
{
    std::string s = d;
    std::replace(s.begin(), s.end(), '\\', '/');
    while (!s.empty() && s.front() == '/') s.erase(s.begin());
    while (!s.empty() && s.back() == '/') s.pop_back();
    // O índice é lowercased (NTFS é case-insensitive); os pedidos vêm em case
    // variado (Cinzel-Regular.ttf, t_ownOffers.lua). Dobra pra bater.
    std::transform(s.begin(), s.end(), s.begin(),
                   [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
    return s; // "" = raiz
}

// Registra o path e todos os diretórios ancestrais no mapa de dirs.
void indexDirs(EpkArchive* a, const std::string& path)
{
    std::string parent;
    size_t start = 0;
    while (true) {
        const size_t slash = path.find('/', start);
        if (slash == std::string::npos) {
            a->dirs[parent].insert(path.substr(start));
            break;
        }
        const std::string name = path.substr(start, slash - start);
        a->dirs[parent].insert(name);
        parent = parent.empty() ? name : parent + "/" + name;
        start = slash + 1;
    }
}

// ---- PHYSFS_Io callbacks ----------------------------------------------------

PHYSFS_sint64 ioRead(PHYSFS_Io* io, void* buf, PHYSFS_uint64 len)
{
    auto* s = static_cast<EpkIo*>(io->opaque);
    const uint64_t remaining = s->plain->size() - s->pos;
    const uint64_t n = len < remaining ? len : remaining;
    if (n > 0) {
        std::memcpy(buf, s->plain->data() + s->pos, static_cast<size_t>(n));
        s->pos += n;
    }
    return static_cast<PHYSFS_sint64>(n);
}

int ioSeek(PHYSFS_Io* io, PHYSFS_uint64 offset)
{
    auto* s = static_cast<EpkIo*>(io->opaque);
    if (offset > s->plain->size()) {
        PHYSFS_setErrorCode(PHYSFS_ERR_PAST_EOF);
        return 0;
    }
    s->pos = offset;
    return 1;
}

PHYSFS_sint64 ioTell(PHYSFS_Io* io)
{
    return static_cast<PHYSFS_sint64>(static_cast<EpkIo*>(io->opaque)->pos);
}

PHYSFS_sint64 ioLength(PHYSFS_Io* io)
{
    return static_cast<PHYSFS_sint64>(static_cast<EpkIo*>(io->opaque)->plain->size());
}

PHYSFS_Io* makeIo(std::shared_ptr<const std::string> plain, uint64_t pos);

PHYSFS_Io* ioDuplicate(PHYSFS_Io* io)
{
    auto* s = static_cast<EpkIo*>(io->opaque);
    return makeIo(s->plain, s->pos);
}

void ioDestroy(PHYSFS_Io* io)
{
    delete static_cast<EpkIo*>(io->opaque);
    delete io;
}

PHYSFS_Io* makeIo(std::shared_ptr<const std::string> plain, uint64_t pos)
{
    auto* s = new EpkIo{ std::move(plain), pos };
    auto* io = new PHYSFS_Io{};
    io->version = 0;
    io->opaque = s;
    io->read = ioRead;
    io->write = nullptr;      // read-only
    io->seek = ioSeek;
    io->tell = ioTell;
    io->length = ioLength;
    io->duplicate = ioDuplicate;
    io->flush = nullptr;
    io->destroy = ioDestroy;
    return io;
}

// ---- PHYSFS_Archiver callbacks ---------------------------------------------

void* epkOpenArchive(PHYSFS_Io* io, const char* name, int forWrite, int* claimed)
{
    if (forWrite)
        return nullptr;

    const PHYSFS_sint64 total = io->length(io);
    if (total < epk::MAGIC_LEN + 1 + 8)
        return nullptr;

    std::vector<uint8_t> buf(static_cast<size_t>(total));
    if (!io->seek(io, 0))
        return nullptr;
    // lê o container inteiro
    PHYSFS_uint64 got = 0;
    while (got < static_cast<PHYSFS_uint64>(total)) {
        const PHYSFS_sint64 r = io->read(io, buf.data() + got, static_cast<PHYSFS_uint64>(total) - got);
        if (r <= 0)
            return nullptr;
        got += static_cast<PHYSFS_uint64>(r);
    }

    if (std::memcmp(buf.data(), epk::MAGIC, epk::MAGIC_LEN) != 0)
        return nullptr;

    // A partir daqui é (provavelmente) nosso container — reivindica.
    *claimed = 1;

    // [MAGIC][tierByte][indexSealedLen u64][indexSealed][blobRegion]
    const uint8_t tierByte = buf[epk::MAGIC_LEN];
    const bool assetTier = (tierByte == epk::TIER_ASSET);
    const uint64_t indexSealedLen = readLE64(buf.data() + epk::MAGIC_LEN + 1);
    const uint64_t headerLen = epk::MAGIC_LEN + 1 + 8;
    if (headerLen + indexSealedLen > static_cast<uint64_t>(total))
        return nullptr;

    const std::string sealed(reinterpret_cast<const char*>(buf.data() + headerLen),
                             static_cast<size_t>(indexSealedLen));
    // Chave do ÍNDICE depende do tier. No asset-tier, se o login ainda não
    // entregou a chave remota, deriveKey devolve "" e o mount falha (esperado —
    // o container só monta depois do login).
    const std::string key = ResourceManager::deriveKey(epk::INDEX_INFO, assetTier);
    std::string index;
    if (key.size() != 32 || !g_crypt.chacha20Poly1305Decrypt(key, sealed, index))
        return nullptr; // sem chave / chave errada / container adulterado

    auto* a = new EpkArchive();
    a->data = std::move(buf);
    a->blobRegion = headerLen + indexSealedLen;
    a->assetTier = assetTier;
    a->dirs[""]; // garante a raiz

    // parse do índice
    const uint8_t* p = reinterpret_cast<const uint8_t*>(index.data());
    const uint8_t* end = p + index.size();
    if (end - p < 4) { delete a; return nullptr; }
    const uint32_t count = readLE32(p); p += 4;
    for (uint32_t i = 0; i < count; ++i) {
        if (end - p < 2) { delete a; return nullptr; }
        const uint16_t plen = readLE16(p); p += 2;
        if (end - p < plen + 2) { delete a; return nullptr; }
        std::string path(reinterpret_cast<const char*>(p), plen); p += plen;
        const uint16_t klen = readLE16(p); p += 2;
        if (end - p < klen + 16) { delete a; return nullptr; }
        std::string keyPath(reinterpret_cast<const char*>(p), klen); p += klen;
        const uint64_t off = readLE64(p); p += 8;
        const uint64_t sz = readLE64(p); p += 8;
        if (a->blobRegion + off + sz > static_cast<uint64_t>(a->data.size())) { delete a; return nullptr; }
        a->files[path] = Entry{ off, sz, std::move(keyPath) };
        indexDirs(a, path);
    }

    return a;
}

PHYSFS_EnumerateCallbackResult epkEnumerate(void* opaque, const char* dirname,
                                            PHYSFS_EnumerateCallback cb,
                                            const char* origdir, void* cbdata)
{
    auto* a = static_cast<EpkArchive*>(opaque);
    const auto it = a->dirs.find(normalizeDir(dirname ? dirname : ""));
    if (it == a->dirs.end())
        return PHYSFS_ENUM_OK; // dir vazio/inexistente: nada a enumerar
    for (const auto& child : it->second) {
        const PHYSFS_EnumerateCallbackResult r = cb(cbdata, origdir, child.c_str());
        if (r != PHYSFS_ENUM_OK)
            return r;
    }
    return PHYSFS_ENUM_OK;
}

PHYSFS_Io* epkOpenRead(void* opaque, const char* fnm)
{
    auto* a = static_cast<EpkArchive*>(opaque);
    const auto it = a->files.find(normalizeDir(fnm ? fnm : ""));
    if (it == a->files.end()) {
        PHYSFS_setErrorCode(PHYSFS_ERR_NOT_FOUND);
        return nullptr;
    }

    // blob = AEAD(HKDF(masterDoTier, salt, keyPath), texto_puro). Decifra AQUI
    // com a keyPath do índice e serve texto puro — o ResourceManager não vê o
    // container. O master vem do tier (boot=embutido, asset=remoto).
    const uint8_t* blob = a->data.data() + a->blobRegion + it->second.offset;
    const std::string sealed(reinterpret_cast<const char*>(blob), static_cast<size_t>(it->second.size));

#if ENABLE_ENCRYPTION_AEAD == 1
    const std::string key = ResourceManager::deriveKey(it->second.keyPath, a->assetTier);
    std::string plain;
    if (key.size() != 32 || !g_crypt.chacha20Poly1305Decrypt(key, sealed, plain)) {
        PHYSFS_setErrorCode(PHYSFS_ERR_CORRUPT);
        return nullptr;
    }
    return makeIo(std::make_shared<const std::string>(std::move(plain)), 0);
#else
    return makeIo(std::make_shared<const std::string>(sealed), 0);
#endif
}

PHYSFS_Io* epkOpenWrite(void*, const char*) { PHYSFS_setErrorCode(PHYSFS_ERR_READ_ONLY); return nullptr; }
PHYSFS_Io* epkOpenAppend(void*, const char*) { PHYSFS_setErrorCode(PHYSFS_ERR_READ_ONLY); return nullptr; }
int epkRemove(void*, const char*) { PHYSFS_setErrorCode(PHYSFS_ERR_READ_ONLY); return 0; }
int epkMkdir(void*, const char*) { PHYSFS_setErrorCode(PHYSFS_ERR_READ_ONLY); return 0; }

int epkStat(void* opaque, const char* fn, PHYSFS_Stat* stat)
{
    auto* a = static_cast<EpkArchive*>(opaque);
    const std::string path = normalizeDir(fn ? fn : "");

    std::memset(stat, 0, sizeof(*stat));
    stat->modtime = -1;
    stat->createtime = -1;
    stat->accesstime = -1;
    stat->readonly = 1;

    if (const auto it = a->files.find(path); it != a->files.end()) {
        // openRead serve o PLAINTEXT (blob menos nonce+tag do AEAD). Reporta o
        // tamanho decifrado pra bater com o que o leitor de fato recebe.
#if ENABLE_ENCRYPTION_AEAD == 1
        constexpr uint64_t overhead = 12 + 16; // nonce + tag ChaCha20-Poly1305
        stat->filesize = static_cast<PHYSFS_sint64>(
            it->second.size >= overhead ? it->second.size - overhead : it->second.size);
#else
        stat->filesize = static_cast<PHYSFS_sint64>(it->second.size);
#endif
        stat->filetype = PHYSFS_FILETYPE_REGULAR;
        return 1;
    }
    if (a->dirs.find(path) != a->dirs.end()) {
        stat->filesize = -1;
        stat->filetype = PHYSFS_FILETYPE_DIRECTORY;
        return 1;
    }
    PHYSFS_setErrorCode(PHYSFS_ERR_NOT_FOUND);
    return 0;
}

void epkCloseArchive(void* opaque)
{
    delete static_cast<EpkArchive*>(opaque);
}

PHYSFS_Archiver g_epkArchiver = {
    0,
    {
        "EPK",
        "Elysera encrypted asset container",
        "Elysera",
        "https://elysera.online",
        0 // sem symlinks
    },
    epkOpenArchive,
    epkEnumerate,
    epkOpenRead,
    epkOpenWrite,
    epkOpenAppend,
    epkRemove,
    epkMkdir,
    epkStat,
    epkCloseArchive
};

bool g_registered = false;

} // namespace

namespace epk {

bool registerArchiver()
{
    if (g_registered)
        return true;
    g_registered = PHYSFS_registerArchiver(&g_epkArchiver) != 0;
    return g_registered;
}

} // namespace epk
