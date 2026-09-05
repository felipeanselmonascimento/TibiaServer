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

#include "declarations.h"

 // @bindsingleton g_resources
class ResourceManager
{
public:
    // @dontbind
    void init(const char* argv0);
    // @dontbind
    void terminate();

    bool discoverWorkDir(const std::string& existentFile);
    bool setupUserWriteDir(const std::string& appWriteDirName);
    void setUserDirOverride(const std::string& path) { m_userDirOverride = path; }
    bool setWriteDir(const std::string& writeDir, bool create = false);

    bool addSearchPath(const std::string& path, bool pushFront = false);
    bool removeSearchPath(const std::string& path);
    void searchAndAddPackages(const std::string& packagesDir, const std::string& packageExt);

    bool fileExists(const std::string& fileName);
    // client web: adianta o download de um asset lazy (folha de sprite) sem esperar; no-op no desktop
    void prefetchFile(const std::string& fileName);
    bool fileExistsInWorkDir(const std::string& fileName);
    bool directoryExists(const std::string& directoryName);

    // @dontbind
    void readFileStream(const std::string& fileName, std::iostream& out);
    std::string readFileContents(const std::string& fileName);
    std::string readFileContentsFromWorkDir(const std::string& fileName);
    // @dontbind
    bool writeFileBuffer(const std::string& fileName, const uint8_t* data, uint32_t size, bool createDirectory = false);
    bool writeFileContents(const std::string& fileName, const std::string& data);
    // @dontbind
    bool writeFileStream(const std::string& fileName, std::iostream& in);

    // String_view Support
    FileStreamPtr openFile(const std::string& fileName);
    FileStreamPtr appendFile(const std::string& fileName) const;
    FileStreamPtr createFile(const std::string& fileName) const;
    bool deleteFile(const std::string& fileName);

    // repara o clientoptions.json a partir do .bak quando ele esta' corrompido;
    // devolve true se restaurou algo (a aba Import Config pede reinicio depois)
    bool importConfigData();
    bool exportAllOptions();

    bool makeDir(const std::string& directory);
    std::list<std::string> listDirectoryFiles(const std::string& directoryPath = "", bool fullPath = false, bool raw = false, bool recursive = false);
    std::vector<std::string> getDirectoryFiles(const std::string& path, bool filenameOnly, bool recursive);

    std::string resolvePath(const std::string& path);
    std::string getRealDir(const std::string& path);
    std::string getRealPath(const std::string& path);
    std::string getBaseDir();
    std::string getUserDir();
    std::string getWriteDir() { return m_writeDir; }
    std::string getWorkDir() { return m_workDir; }
    std::deque<std::string> getSearchPaths() { return m_searchPaths; }

    std::string guessFilePath(const std::string& filename, const std::string& type);
    bool isFileType(const std::string& filename, const std::string& type);
    std::string getFileName(const std::string& filePath);
    ticks_t getFileTime(const std::string& filename);

    std::string encrypt(const std::string& data, const std::string& password);
    std::string decrypt(const std::string& data);
    static uint8_t* decrypt(uint8_t* data, int32_t size);
    void runEncryption(const std::string& password);

#if ENABLE_ENCRYPTION_AEAD == 1
    // Canonical key path: strips leading "./" or "/" and normalizes separators.
    // Case-sensitive. The builder feeds a disk-relative path ("./modules/x");
    // the reader feeds a workdir-relative path rebuilt by assetKeyPathFromVirtual.
    static std::string assetKeyPath(const std::string& path);
    // Reader side: a PhysFS virtual path ("/client/x.otmod") can be served by any
    // of several mounts (data/, workdir, modules/, mods/ are all mounted at root),
    // so it does NOT carry the workdir-relative prefix the builder used. Rebuild
    // that prefix via PHYSFS_getRealDir(mount) + strip workDir, yielding the same
    // "modules/x.otmod" the builder derived. Falls back to plain normalization
    // when PhysFS has no mount for the path (e.g. the headless self-test).
    static std::string assetKeyPathFromVirtual(const std::string& virtualPath);
    // Per-file key = HKDF-SHA256(master, salt, info=keyPath), 32 bytes. O master
    // depende do TIER (camada 3): boot-tier usa a chave EMBUTIDA (ENCRYPTION_
    // MASTER_KEY); asset-tier usa a chave REMOTA entregue pelo login server e
    // guardada em runtime (setAssetTierKey). Sem a chave remota, deriveKey do
    // asset-tier devolve "" e o asset-tier fica indecifravel — o objetivo da
    // camada 3: a pasta baixada, sozinha, nao abre o conteudo de valor.
    static std::string deriveAssetKey(const std::string& keyPath);          // boot-tier
    static std::string deriveKey(const std::string& keyPath, bool assetTier);
    // Camada 4 (anti-tamper): master do boot-tier = HKDF(segredo espalhado +
    // hash do .text do binario). textSectionHash() faz o parse do PE em disco e
    // devolve o sha256 hex da secao .text ("" fora do Windows / se o parse
    // falhar). bootMasterKey() monta o segredo das 3 partes, funde o textHash e
    // faz cache. Patchou o codigo -> textHash muda -> master muda -> nao decifra.
    static std::string textSectionHash();
    static std::string bootMasterKey();
    // AEAD seal (builder, disk path) / unseal (reader, virtual path) de um corpo
    // no BOOT-tier (arquivos soltos: init.lua, otclientrc.lua).
    static std::string aeadEncrypt(const std::string& plain, const std::string& diskPath);
    static bool aeadDecrypt(const std::string& sealed, const std::string& virtualPath, std::string& out);

    // Chave do asset-tier (camada 3), setada em runtime pelo fluxo de login.
    // Aceita hex (64 chars) ou 32 bytes crus. Vazia ate o login entregar.
    void setAssetTierKey(const std::string& key);
    bool hasAssetTierKey() const { return !m_assetTierKey.empty(); }
    void clearAssetTierKey() { m_assetTierKey.clear(); }
#endif
    void save_string_into_file(const std::string& contents, const std::string& name);

    std::string fileChecksum(const std::string& path);
    std::string fileSha256(const std::string& path);
    std::string fileSha256InWorkDir(const std::string& path);
    bool writeDownloadedFile(const std::string& path, std::string destinationPath, bool decompressLzma);
    bool writeDownloadedFileToWorkDir(const std::string& path, std::string destinationPath, bool decompressLzma);
    bool extractDownloadedArchive(const std::string& path, std::string destinationPath, const std::string& entryPrefix, bool stripPrefix);
    bool extractDownloadedArchiveToWorkDir(const std::string& path, std::string destinationPath, const std::string& entryPrefix, bool stripPrefix);
    bool extractDownloadedZip(const std::string& path, std::string destinationPath, const std::string& entryPrefix, bool stripPrefix);
    bool writeFileContentsToWorkDir(const std::string& fileName, const std::string& data);
    std::unordered_map<std::string, std::string> filesChecksums();
    std::string selfChecksum();
    void updateFiles(const std::set<std::string>& files);
    void updateExecutable(std::string fileName);
    bool launchCorrect(const std::vector<std::string>& args);
    std::string createArchive(const std::unordered_map<std::string, std::string>& files);
    std::unordered_map<std::string, std::string> decompressArchive(std::string dataOrPath);

    std::string getBinaryPath() { return m_binaryPath.string(); }

protected:
    std::vector<std::string> discoverPath(const std::filesystem::path& path, bool filenameOnly, bool recursive);

private:
    std::string m_workDir;
    std::string m_writeDir;
    std::string m_userDirOverride;
    std::filesystem::path m_binaryPath;
#if ENABLE_ENCRYPTION_AEAD == 1
    std::string m_assetTierKey;  // chave remota do asset-tier (camada 3), 32 bytes crus
#endif
    std::deque<std::string> m_searchPaths;
};

extern ResourceManager g_resources;
