// assetdec com chave nova (2026-08-11 build). Uso: assetdec2 <in> <out> <hexkey32bytes>
#include <cryptopp/aes.h>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <sstream>
#include <vector>
#include <zlib.h>
using namespace CryptoPP;

int main(int argc, char** argv) {
    unsigned char KEY[32];
    for (int i = 0; i < 32; i++) sscanf(argv[3] + i*2, "%2hhx", &KEY[i]);
    std::ifstream f(argv[1], std::ios::binary);
    std::ostringstream ss; ss << f.rdbuf();
    std::string s = ss.str();
    std::vector<unsigned char> C(s.begin(), s.end());
    if (C.size() < 48 || C.size() % 16) { printf("tamanho invalido\n"); return 1; }
    AESDecryption dec(KEY, 32);
    std::vector<unsigned char> P(C.size());
    unsigned char blk[16];
    for (size_t i = 16; i < C.size(); i += 16) {
        dec.ProcessBlock(&C[i], blk);
        for (int j = 0; j < 16; j++) P[i + j] = blk[j] ^ C[i - 16 + j];
    }
    int pad = P[C.size() - 1];
    if (pad < 1 || pad > 16) { printf("padding invalido: %d\n", pad); return 1; }
    size_t plen = C.size() - pad;
    printf("%s: %zu -> %zu (pad %d)\n", argv[1], C.size(), plen, pad);
    uLongf outsz = 512u * 1024 * 1024;
    std::vector<unsigned char> out(outsz);
    int r = uncompress(out.data(), &outsz, &P[16], (uLong)(plen - 16));
    if (r != Z_OK) { printf("zlib falhou: %d\n", r); return 1; }
    printf("  descomprimido: %lu B\n", outsz);
    std::ofstream o(argv[2], std::ios::binary);
    o.write((const char*)out.data(), outsz);
    return 0;
}
