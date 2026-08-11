"""Traz a arte da janela de Weapon Proficiency do pacote do RubinOT.

O port de `client/mods/game_proficiency` veio so com `icons-0.png`; as folhas de
icone de perk (`icons-1`..`icons-10`), os medalhoes de nivel e alguns icones
soltos ficaram para tras -- e slot sem arte aparece como quadrado vazio no jogo.

As folhas que faltavam nao estao nomeadas em `Desktop\\RubinOT-Images`: o
`rtc_dump.py` so resolve o nome quando a string do caminho aparece inteira num
`.lua`/`.otui`, e o modulo monta `"/images/game/proficiency/" .. source` em tempo
de execucao. Elas cairam em `_unnamed/`, cujo nome de arquivo carrega o hash do
indice do RTC -- entao da para achar cada uma calculando o hash do caminho
esperado (mesma funcao do `_tools/rtc_dump.py`).

Uso:
    python tools/proficiency/fetch_perk_icons.py [--dry-run]
"""

import os
import shutil
import sys

RUBINOT_IMAGES = r'C:\Users\felip\Desktop\RubinOT-Images'
DEST = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'client', 'data', 'images')

M64 = 0xFFFFFFFFFFFFFFFF


def rtc_key(path):
    """hash do indice do RTC (identico ao `key()` de RubinOT-Assets/_tools/rtc_dump.py)"""
    h = 0x9E3779B185EBCA87
    for ch in path.replace(os.sep, '/').lower():
        h = ((h ^ ord(ch)) * 0xC2B2AE3D27D4EB4F) & M64
        h ^= h >> 33
    h = (h * 0x165667B19E3779F9) & M64
    h ^= h >> 29
    return h


# caminhos relativos a /images (sem .png)
WANTED = [
    'game/proficiency/icons-%d' % i for i in range(1, 11)
] + [
    'game/proficiency/icons-9-off',          # o perk de augment usa folha cinza separada
    'game/proficiency/border-weaponmasterytreeicons-active',
    'game/proficiency/icon-star-tiny-gold',
    'game/proficiency/full-bonus-select-bg',
    'store/icon-star-silver',
] + [
    'game/proficiency/icon-masterylevel-%d' % i for i in range(0, 8)
] + [
    'game/proficiency/icon-masterylevel-%d-%s' % (i, cor)
    for i in range(1, 8) for cor in ('silver', 'gold')
]


def index_unnamed():
    pasta = os.path.join(RUBINOT_IMAGES, '_unnamed')
    por_hash = {}
    for f in os.listdir(pasta):
        partes = f.split('_')
        if len(partes) >= 3:
            por_hash[partes[1]] = os.path.join(pasta, f)
    return por_hash


def main():
    dry = '--dry-run' in sys.argv
    unnamed = index_unnamed()

    copiados = faltando = ja_tinha = 0
    for rel in WANTED:
        destino = os.path.normpath(os.path.join(DEST, rel + '.png'))
        if os.path.exists(destino):
            ja_tinha += 1
            continue

        origem = os.path.join(RUBINOT_IMAGES, rel.replace('/', os.sep) + '.png')
        if not os.path.exists(origem):
            origem = unnamed.get('%016x' % rtc_key(rel + '.png'))

        if not origem or not os.path.exists(origem):
            print('  FALTA  %s (nao esta no pacote do RubinOT)' % rel)
            faltando += 1
            continue

        print('  copia  %s <- %s' % (rel, os.path.basename(origem)))
        if not dry:
            os.makedirs(os.path.dirname(destino), exist_ok=True)
            shutil.copyfile(origem, destino)
        copiados += 1

    print('\n%d copiados, %d ja existiam, %d nao encontrados' % (copiados, ja_tinha, faltando))


if __name__ == '__main__':
    main()
