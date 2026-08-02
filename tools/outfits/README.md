# Outfits customizados

Pipeline para instalar outfits novos nos assets do client 15.25 e no `appearances.dat`
do servidor Canary.

```
python tools/outfits/add_outfit.py
```

## Por que existe

Os assets do client (`client/data/things/1525/`) **não são versionados** (herdado do
`.gitignore` do upstream, são ~120 MB). Este script mais os PNGs em `source/` são a
fonte da verdade: qualquer clone reconstrói os outfits customizados rodando o script.

## Material necessário

Um outfit completo precisa de **216 sprites**, em `source/<nome>/`:

```
source/draconic/
  base/      <- camada 0: a arte
  template/  <- camada 1: máscara de cor
               amarelo = cabeça | vermelho = corpo | verde = pernas | azul = pés
```

Nomes: `<nome>_a<addon>_d<direcao>_f<frame>.png`

| campo   | valores            | significado                                  |
|---------|--------------------|----------------------------------------------|
| addon   | 0, 1, 2            | corpo base, addon 1, addon 2                 |
| direcao | 1, 2, 3, 4         | Norte, Leste, Sul, Oeste (a ordem do Tibia)  |
| frame   | idle, 0..7         | parado + 8 quadros de caminhada              |

3 addons × 4 direções × 9 frames = 108 arquivos em cada pasta (base + template = 216).

Sprites são redimensionados para 64x64 (`spritetype 3`) e distribuídos em sheets
384x384 (36 por sheet) no formato CIP (BMP 32bpp + LZMA raw).

## A parte que exige cuidado

A ordem dos `sprite_id` no protobuf **não é livre**. O client indexa assim
(`ThingType::getSpriteIndex`, `client/src/client/thingtype.cpp`):

```
índice = (((fase * patternZ + z) * patternY + addon) * patternX + direção) * layers + camada
```

O laço mais externo é a fase e o mais interno é a camada. Emitir fora dessa ordem
faz o outfit renderizar o sprite errado — ou sumir — ao virar/andar. `sprite_order()`
no script implementa exatamente essa ordem.

## Depois de rodar o script

1. Adicionar as entradas em `server/data/XML/outfits.xml` (`type` é o sexo: 0 = female, 1 = male):
   ```xml
   <outfit type="1" looktype="2608" name="Draconic" premium="no" unlocked="yes" enabled="yes" />
   <outfit type="0" looktype="2609" name="Draconic" premium="no" unlocked="yes" enabled="yes" />
   ```
2. Publicar no container e reiniciar:
   ```powershell
   docker cp server/data/items/appearances.dat otbr-server-1:/canary/data/items/appearances.dat
   docker cp server/data/XML/outfits.xml       otbr-server-1:/canary/data/XML/outfits.xml
   docker restart otbr-server-1
   ```

O servidor valida looktypes contra o **próprio** `appearances.dat` — se ele não for
atualizado junto, o login loga
`An unregistered creature looktype ... was blocked` e o personagem fica invisível.

## Addons

`unlocked="yes"` no XML libera o **outfit**, não os addons. Addons precisam ser
concedidos ao jogador via `player:addOutfit(lookType, addons)` em algum script
(quest, item, login). Personagens com acesso de GM recebem os dois addons
automaticamente.

## Instalado atualmente

| outfit   | looktype (male/female) | sprites            |
|----------|------------------------|--------------------|
| Draconic | 2608 / 2609            | 289768 – 289983    |

Backups dos arquivos originais ficam em `backup/` na primeira execução — reinstalar
é idempotente (o script sempre reconstrói a partir do backup).
