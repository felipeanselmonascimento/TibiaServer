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

#ifndef USE_PRECOMPILED_HEADERS
#include <cstdint>
#include <string>
#include <string_view>
#endif

#include <stduuid/uuid.h>

#ifdef USE_GMP
#include <gmp.h>
#else
#ifndef OPENSSL_API_COMPAT
#define OPENSSL_API_COMPAT 0x10100000L
#endif
#ifndef OPENSSL_SUPPRESS_DEPRECATED
#define OPENSSL_SUPPRESS_DEPRECATED
#endif
#include <openssl/rsa.h>
#endif

class Crypt
{
public:
    Crypt();
    ~Crypt();

    std::string base64Encode(const std::string& decoded_string);
    std::string base64Decode(const std::string_view& encoded_string);
    /**
     * @brief Applies the XOR cipher to the provided buffer in place.
     * @param buffer The data to encrypt or decrypt.
     * @param key The repeating key used for the XOR operation.
     */
    void xorCrypt(std::string& buffer, const std::string& key);
    std::string encrypt(const std::string& decrypted_string) { return _encrypt(decrypted_string, true); }
    std::string decrypt(const std::string& encrypted_string) { return _decrypt(encrypted_string, true); }
    std::string genUUID();
    bool setMachineUUID(std::string uuidstr);
    std::string getMachineUUID();

    void rsaSetPublicKey(const std::string& n, const std::string& e);
    void rsaSetPrivateKey(const std::string& p, const std::string& q, const std::string& d);
    bool rsaEncrypt(uint8_t* msg, int size);
    bool rsaDecrypt(uint8_t* msg, int size);
    int rsaGetSize();

    std::string crc32(const std::string& decoded_string, bool upperCase);
    std::string sha256(const std::string& decoded_string);

    /**
     * @brief HKDF-SHA256 key derivation (RFC 5869).
     * @param master The input keying material (master secret).
     * @param salt Optional salt; may be empty.
     * @param info Context/application-specific info (here: the asset's virtual path).
     * @param length Number of bytes of output keying material to produce.
     * @return Derived key of @p length bytes, or empty string on failure.
     */
    std::string hkdfSha256(const std::string& master, const std::string& salt,
                           const std::string& info, size_t length);

    /**
     * @brief ChaCha20-Poly1305 AEAD encrypt. Prepends the 12-byte nonce and
     *        appends the 16-byte auth tag: output = nonce || ciphertext || tag.
     * @param key 32-byte key.
     * @param plaintext Data to encrypt.
     * @return Sealed blob, or empty string on failure.
     */
    std::string chacha20Poly1305Encrypt(const std::string& key, const std::string& plaintext);

    /**
     * @brief ChaCha20-Poly1305 AEAD decrypt of a blob produced by
     *        chacha20Poly1305Encrypt (nonce || ciphertext || tag).
     * @param key 32-byte key.
     * @param sealed The sealed blob.
     * @param out Receives the decrypted plaintext on success.
     * @return true if the tag verified and decryption succeeded.
     */
    bool chacha20Poly1305Decrypt(const std::string& key, const std::string& sealed, std::string& out);

private:
    std::string _encrypt(const std::string& decrypted_string, bool useMachineUUID);
    std::string _decrypt(const std::string& encrypted_string, bool useMachineUUID);
    std::string getCryptKey(bool useMachineUUID) const;

    uuids::uuid m_machineUUID;

#ifdef USE_GMP
    mpz_t m_p, m_q, m_n, m_e, m_d;
#else
    RSA* m_rsa;
#endif
};

extern Crypt g_crypt;
