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

#include "crypt.h"

#ifndef USE_PRECOMPILED_HEADERS
#include <algorithm>
#include <array>
#include <cstddef>
#include <cstdint>
#include <cstring>
#include <functional>
#include <iomanip>
#include <ranges>
#include <sstream>
#include <stdexcept>
#include <string>
#include <utility>
#include <zlib.h>
#endif

#include <cppcodec/base64_rfc4648.hpp>
#include <openssl/evp.h>
#include <openssl/hmac.h>
#include <openssl/kdf.h>
#include <openssl/rand.h>

#include "framework/core/graphicalapplication.h"
#include "framework/core/resourcemanager.h"
#include "framework/platform/platform.h"
#include "framework/stdext/math.h"

#ifndef USE_GMP
#ifndef OPENSSL_API_COMPAT
#define OPENSSL_API_COMPAT 0x10100000L
#endif
#ifndef OPENSSL_SUPPRESS_DEPRECATED
#define OPENSSL_SUPPRESS_DEPRECATED
#endif
#include <openssl/bn.h>
#include <openssl/rsa.h>
#endif

constexpr std::size_t CHECKSUM_BYTES = sizeof(uint32_t);

Crypt g_crypt;

Crypt::Crypt()
{
#ifdef USE_GMP
    mpz_init(m_p);
    mpz_init(m_q);
    mpz_init(m_d);
    mpz_init(m_e);
    mpz_init(m_n);
#else
    m_rsa = RSA_new();
#endif
}

Crypt::~Crypt()
{
#ifdef USE_GMP
    mpz_clear(m_p);
    mpz_clear(m_q);
    mpz_clear(m_n);
    mpz_clear(m_d);
    mpz_clear(m_e);
#else
    RSA_free(m_rsa);
#endif
}

std::string Crypt::base64Encode(const std::string& decoded_string) {
    return cppcodec::base64_rfc4648::encode(decoded_string);
}

std::string Crypt::base64Decode(const std::string_view& encoded_string) {
    try {
        return cppcodec::base64_rfc4648::decode<std::string>(encoded_string);
    } catch (const std::invalid_argument&) {
        return {};
    }
}

void Crypt::xorCrypt(std::string& buffer, const std::string& key)
{
    if (key.empty())
        return;

    const size_t keySize = key.size();
    for (size_t i = 0; i < buffer.size(); ++i)
        buffer[i] ^= key[i % keySize];
}

std::string Crypt::genUUID() {
    return uuids::to_string(uuids::uuid_random_generator{ stdext::random_gen() }());
}

bool Crypt::setMachineUUID(std::string uuidstr)
{
    if (uuidstr.empty())
        return false;

    uuidstr = _decrypt(uuidstr, false);

    if (uuidstr.length() != 36)
        return false;

    m_machineUUID = uuids::uuid::from_string(uuidstr).value();

    return true;
}

std::string Crypt::getMachineUUID()
{
    if (m_machineUUID.is_nil()) {
        m_machineUUID = uuids::uuid_random_generator{ stdext::random_gen() }();
    }
    return _encrypt(uuids::to_string(m_machineUUID), false);
}

std::string Crypt::getCryptKey(const bool useMachineUUID) const
{
    static const uuids::uuid default_uuid{};
    const uuids::uuid& uuid = useMachineUUID ? m_machineUUID : default_uuid;

    const uuids::uuid u = uuids::uuid_name_generator(uuid)(
        g_app.getCompactName() + g_platform.getCPUName() + g_platform.getOSName() + g_resources.getUserDir()
    );

    const std::size_t hash = std::hash<uuids::uuid>{}(u);

    return std::string(reinterpret_cast<const char*>(&hash), sizeof(hash));
}

std::string Crypt::_encrypt(const std::string& decrypted_string, const bool useMachineUUID)
{
    const uint32_t sum = stdext::computeChecksum(
        { reinterpret_cast<const uint8_t*>(decrypted_string.data()),
          decrypted_string.size() });

    std::string tmp(CHECKSUM_BYTES, '\0');
    tmp.append(decrypted_string);

    stdext::writeULE32(reinterpret_cast<uint8_t*>(tmp.data()), sum);

    const auto key = getCryptKey(useMachineUUID);
    xorCrypt(tmp, key);
    return base64Encode(tmp);
}

std::string Crypt::_decrypt(const std::string& encrypted_string, const bool useMachineUUID)
{
    std::string decoded = base64Decode(encrypted_string);
    if (decoded.size() < CHECKSUM_BYTES)
        return {};

    const auto key = getCryptKey(useMachineUUID);
    xorCrypt(decoded, key);

    const uint32_t readsum =
        stdext::readULE32(reinterpret_cast<const uint8_t*>(decoded.data()));
    decoded.erase(0, CHECKSUM_BYTES);

    const uint32_t sum = stdext::computeChecksum(
        { reinterpret_cast<const uint8_t*>(decoded.data()), decoded.size() });

    return (readsum == sum) ? std::move(decoded) : std::string();
}

void Crypt::rsaSetPublicKey(const std::string& n, const std::string& e)
{
#ifdef USE_GMP
    mpz_set_str(m_n, n.data(), 10);
    mpz_set_str(m_e, e.data(), 10);
#else
    BIGNUM* bn = nullptr, * be = nullptr;
    BN_dec2bn(&bn, n.data());
    BN_dec2bn(&be, e.data());
    RSA_set0_key(m_rsa, bn, be, nullptr);
#endif
}

void Crypt::rsaSetPrivateKey(const std::string& p, const std::string& q, const std::string& d)
{
#ifdef USE_GMP
    mpz_set_str(m_p, p.data(), 10);
    mpz_set_str(m_q, q.data(), 10);
    mpz_set_str(m_d, d.data(), 10);

    // n = p * q
    mpz_mul(m_n, m_p, m_q);
#else
#if OPENSSL_VERSION_NUMBER < 0x10100005L
    BN_dec2bn(&m_rsa->p, p.data());
    BN_dec2bn(&m_rsa->q, q.data());
    BN_dec2bn(&m_rsa->d, d.data());
    // clear rsa cache
    if (m_rsa->_method_mod_p) {
        BN_MONT_CTX_free(m_rsa->_method_mod_p);
        m_rsa->_method_mod_p = nullptr;
    }
    if (m_rsa->_method_mod_q) {
        BN_MONT_CTX_free(m_rsa->_method_mod_q);
        m_rsa->_method_mod_q = nullptr;
    }
#else
    BIGNUM* bp = nullptr, * bq = nullptr, * bd = nullptr;
    BN_dec2bn(&bp, p.data());
    BN_dec2bn(&bq, q.data());
    BN_dec2bn(&bd, d.data());
    RSA_set0_key(m_rsa, nullptr, nullptr, bd);
    RSA_set0_factors(m_rsa, bp, bq);
#endif
#endif
}

bool Crypt::rsaEncrypt(uint8_t* msg, int size)
{
    if (size != rsaGetSize())
        return false;

#ifdef USE_GMP
    mpz_t c, m;
    mpz_init(c);
    mpz_init(m);
    mpz_import(m, size, 1, 1, 0, 0, msg);

    // c = m^e mod n
    mpz_powm(c, m, m_e, m_n);

    size_t count = (mpz_sizeinbase(m, 2) + 7) / 8;
    memset((char*)msg, 0, size - count);
    mpz_export((char*)msg + (size - count), nullptr, 1, 1, 0, 0, c);

    mpz_clear(c);
    mpz_clear(m);

    return true;
#else
    return RSA_public_encrypt(size, msg, msg, m_rsa, RSA_NO_PADDING) != -1;
#endif
}

bool Crypt::rsaDecrypt(uint8_t* msg, int size)
{
    if (size != rsaGetSize())
        return false;

#ifdef USE_GMP
    mpz_t c, m;
    mpz_init(c);
    mpz_init(m);
    mpz_import(c, size, 1, 1, 0, 0, msg);

    // m = c^d mod n
    mpz_powm(m, c, m_d, m_n);

    size_t count = (mpz_sizeinbase(m, 2) + 7) / 8;
    memset((char*)msg, 0, size - count);
    mpz_export((char*)msg + (size - count), nullptr, 1, 1, 0, 0, m);

    mpz_clear(c);
    mpz_clear(m);

    return true;
#else
    return RSA_private_decrypt(size, msg, msg, m_rsa, RSA_NO_PADDING) != -1;
#endif
}

int Crypt::rsaGetSize()
{
#ifdef USE_GMP
    size_t count = (mpz_sizeinbase(m_n, 2) + 7) / 8;
    return ((int)count / 128) * 128;
#else
    return RSA_size(m_rsa);
#endif
}

std::string Crypt::crc32(const std::string& decoded_string, const bool upperCase)
{
    uint32_t crc = ::crc32(0, nullptr, 0);
    crc = ::crc32(crc, reinterpret_cast<const Bytef*>(decoded_string.data()), decoded_string.size());
    std::string result = stdext::dec_to_hex(crc);
    if (upperCase)
        std::ranges::transform(result, result.begin(), toupper);
    else
        std::ranges::transform(result, result.begin(), tolower);
    return result;
}

std::string Crypt::sha256(const std::string& decoded_string)
{
    std::array<unsigned char, EVP_MAX_MD_SIZE> digest{};
    unsigned int digestLength = 0;

    EVP_MD_CTX* context = EVP_MD_CTX_new();
    if (!context)
        return "";

    const bool ok = EVP_DigestInit_ex(context, EVP_sha256(), nullptr) == 1 &&
                    EVP_DigestUpdate(context, decoded_string.data(), decoded_string.size()) == 1 &&
                    EVP_DigestFinal_ex(context, digest.data(), &digestLength) == 1;
    EVP_MD_CTX_free(context);

    if (!ok)
        return "";

    std::ostringstream ss;
    ss << std::hex << std::setfill('0');
    for (unsigned int i = 0; i < digestLength; ++i)
        ss << std::setw(2) << static_cast<int>(digest[i]);

    return ss.str();
}

std::string Crypt::hkdfSha256(const std::string& master, const std::string& salt,
                              const std::string& info, const size_t length)
{
    if (length == 0)
        return "";

    EVP_PKEY_CTX* pctx = EVP_PKEY_CTX_new_id(EVP_PKEY_HKDF, nullptr);
    if (!pctx)
        return "";

    std::string out(length, '\0');
    size_t outLen = length;

    const bool ok =
        EVP_PKEY_derive_init(pctx) == 1 &&
        EVP_PKEY_CTX_set_hkdf_md(pctx, EVP_sha256()) == 1 &&
        EVP_PKEY_CTX_set1_hkdf_salt(pctx,
            reinterpret_cast<const unsigned char*>(salt.data()),
            static_cast<int>(salt.size())) == 1 &&
        EVP_PKEY_CTX_set1_hkdf_key(pctx,
            reinterpret_cast<const unsigned char*>(master.data()),
            static_cast<int>(master.size())) == 1 &&
        EVP_PKEY_CTX_add1_hkdf_info(pctx,
            reinterpret_cast<const unsigned char*>(info.data()),
            static_cast<int>(info.size())) == 1 &&
        EVP_PKEY_derive(pctx,
            reinterpret_cast<unsigned char*>(out.data()), &outLen) == 1;

    EVP_PKEY_CTX_free(pctx);

    if (!ok || outLen != length)
        return "";

    return out;
}

// Layout of a sealed blob: [12-byte nonce][ciphertext][16-byte Poly1305 tag].
static constexpr int CHACHA_NONCE_LEN = 12;
static constexpr int CHACHA_TAG_LEN = 16;

std::string Crypt::chacha20Poly1305Encrypt(const std::string& key, const std::string& plaintext)
{
    if (key.size() != 32)
        return "";

    // Nonce DETERMINISTICO (estilo SIV): HMAC-SHA256(key||dominio, plaintext)
    // truncado em 12 bytes, em vez de RAND_bytes. Mesmo (chave, conteudo) =>
    // mesmo ciphertext => o SHA256 do manifest so muda quando o ARQUIVO muda.
    // Com nonce aleatorio, cada publish re-cifrava os 12.701 arquivos com
    // bytes novos e o updater rebaixava os ~675 MB inteiros em todo update.
    // Nonce so repete com plaintext identico — que da ciphertext identico,
    // vazando apenas "nao mudou", que o manifest ja expoe de graca. Encrypt
    // roda so no builder (--encrypt/--pack); o leitor tira o nonce do proprio
    // blob, entao clients ja publicados continuam decifrando normalmente.
    unsigned char nonce[CHACHA_NONCE_LEN];
    {
        const std::string nonceKey = key + "elysera-det-nonce-v1";
        unsigned char mac[EVP_MAX_MD_SIZE];
        unsigned int macLen = 0;
        if (!HMAC(EVP_sha256(),
                  nonceKey.data(), static_cast<int>(nonceKey.size()),
                  reinterpret_cast<const unsigned char*>(plaintext.data()), plaintext.size(),
                  mac, &macLen) || macLen < CHACHA_NONCE_LEN)
            return "";
        std::memcpy(nonce, mac, CHACHA_NONCE_LEN);
    }

    EVP_CIPHER_CTX* ctx = EVP_CIPHER_CTX_new();
    if (!ctx)
        return "";

    std::string cipher(plaintext.size(), '\0');
    unsigned char tag[CHACHA_TAG_LEN];
    int len = 0;
    int cipherLen = 0;
    bool ok =
        EVP_EncryptInit_ex(ctx, EVP_chacha20_poly1305(), nullptr,
            reinterpret_cast<const unsigned char*>(key.data()), nonce) == 1;

    if (ok && !plaintext.empty()) {
        ok = EVP_EncryptUpdate(ctx,
            reinterpret_cast<unsigned char*>(cipher.data()), &len,
            reinterpret_cast<const unsigned char*>(plaintext.data()),
            static_cast<int>(plaintext.size())) == 1;
        cipherLen = len;
    }

    ok = ok && EVP_EncryptFinal_ex(ctx,
            reinterpret_cast<unsigned char*>(cipher.data()) + cipherLen, &len) == 1;
    cipherLen += len;
    ok = ok && EVP_CIPHER_CTX_ctrl(ctx, EVP_CTRL_AEAD_GET_TAG, CHACHA_TAG_LEN, tag) == 1;

    EVP_CIPHER_CTX_free(ctx);

    if (!ok)
        return "";

    std::string sealed;
    sealed.reserve(CHACHA_NONCE_LEN + cipherLen + CHACHA_TAG_LEN);
    sealed.append(reinterpret_cast<const char*>(nonce), CHACHA_NONCE_LEN);
    sealed.append(cipher.data(), cipherLen);
    sealed.append(reinterpret_cast<const char*>(tag), CHACHA_TAG_LEN);
    return sealed;
}

bool Crypt::chacha20Poly1305Decrypt(const std::string& key, const std::string& sealed, std::string& out)
{
    if (key.size() != 32 || sealed.size() < static_cast<size_t>(CHACHA_NONCE_LEN + CHACHA_TAG_LEN))
        return false;

    const auto* nonce = reinterpret_cast<const unsigned char*>(sealed.data());
    const auto* cipher = reinterpret_cast<const unsigned char*>(sealed.data()) + CHACHA_NONCE_LEN;
    const size_t cipherLen = sealed.size() - CHACHA_NONCE_LEN - CHACHA_TAG_LEN;
    auto* tag = const_cast<unsigned char*>(
        reinterpret_cast<const unsigned char*>(sealed.data()) + sealed.size() - CHACHA_TAG_LEN);

    EVP_CIPHER_CTX* ctx = EVP_CIPHER_CTX_new();
    if (!ctx)
        return false;

    std::string plain(cipherLen, '\0');
    int len = 0;
    int plainLen = 0;
    bool ok =
        EVP_DecryptInit_ex(ctx, EVP_chacha20_poly1305(), nullptr,
            reinterpret_cast<const unsigned char*>(key.data()), nonce) == 1;

    if (ok && cipherLen > 0) {
        ok = EVP_DecryptUpdate(ctx,
            reinterpret_cast<unsigned char*>(plain.data()), &len, cipher,
            static_cast<int>(cipherLen)) == 1;
        plainLen = len;
    }

    ok = ok && EVP_CIPHER_CTX_ctrl(ctx, EVP_CTRL_AEAD_SET_TAG, CHACHA_TAG_LEN, tag) == 1;
    // EVP_DecryptFinal_ex returns <= 0 when the Poly1305 tag fails to verify:
    // this is where a tampered or wrong-key blob is rejected.
    ok = ok && EVP_DecryptFinal_ex(ctx,
            reinterpret_cast<unsigned char*>(plain.data()) + plainLen, &len) == 1;
    plainLen += len;

    EVP_CIPHER_CTX_free(ctx);

    if (!ok)
        return false;

    plain.resize(plainLen);
    out = std::move(plain);
    return true;
}
