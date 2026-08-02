# Outfits customizados

Pipeline para instalar outfits novos nos assets do client 15.25 e no `appearances.dat`
do servidor Canary.

```
python tools/outfits/fetch_rubinot.py "Abyssal Archmage"   # baixa os 768 sprites
# junte o outfit na lista OUTFITS do add_outfit.py
python tools/outfits/add_outfit.py                         # instala TODOS os da lista
```

## Por que existe

Os assets do client (`client/data/things/1525/`) **não são versionados** (herdado do
`.gitignore` do upstream, são ~120 MB). Este script mais os PNGs em `source/` são a
fonte da verdade: qualquer clone reconstrói os outfits customizados rodando o script.

## De onde vem a arte

`fetch_rubinot.py` baixa do renderizador oficial do wiki do RubinOT
(`/api/outfit-proxy`) — o cliente deles é cifrado, o wiki não. Os ids dos 81
outfits customizados estão em `rubinot_outfits.json`; `--list` mostra todos.

A **máscara de cor** (camada 1) é derivada: a API tinge por região, então pedir a
mesma pose com a cor neutra e depois com uma cor de sonda em UMA região revela
exatamente os pixels daquela região.

Por convenção o **looktype é o próprio id do RubinOT** (os assets oficiais do
15.25 param em 1949, então de 2000 pra cima está livre).

## Material necessário

Um outfit completo precisa de **768 sprites**, em `source/<nome>/`:

```
source/draconic/
  base/      <- camada 0: a arte
  template/  <- camada 1: máscara de cor
               amarelo = cabeça | vermelho = corpo | verde = pernas | azul = pés
```

Nomes: `<nome>_z<z>_a<addon>_d<direcao>_f<frame>.png`

| campo   | valores            | significado                                  |
|---------|--------------------|----------------------------------------------|
| z       | 0, 1               | a pé, montado (montaria)                     |
| addon   | 0, 1, 2            | corpo base, addon 1, addon 2                 |
| direcao | 1, 2, 3, 4         | Norte, Leste, Sul, Oeste (a ordem do Tibia)  |
| frame   | idle0..idle7, 0..7 | 8 quadros parado + 8 de caminhada            |

2 profundidades × 3 addons × 4 direções × 16 frames = 384 arquivos em cada pasta
(base + template = 768).

Os PNG são de **128x128 e vão inteiros** para o montador, que reduz para 64x64
(`spritetype 3`) e distribui em sheets 384x384 (36 por sheet) no formato CIP
(BMP 32bpp + LZMA raw).

## Duas armadilhas que já custaram uma rodada

**Não recortar o canvas de 128.** Calibrado contra o Citizen (type 128, que existe
nos dois lados): o canvas de 128 da API deles é EXATAMENTE o sprite de 64x64 em
2x — escala 1.000x e deslocamento (0,0) em relação ao sprite oficial. Recortar
uma janela menor (ex. 102x102 "só do conteúdo") e deixar o montador esticá-la
para 64x64 amplia o outfit ~1,25x e o tira do canto inferior-direito, que é onde
o client ancora o personagem no tile. Sintoma: personagem gigante e desalinhado.

**O grupo IDLE também anima.** Efeito de outfit (fogo, fumaça, partículas) só
continua vivo com o personagem parado se o frame group IDLE tiver várias fases —
com uma fase só ele congela, e aí o efeito aparece na janela de outfit (que
mostra a animação de caminhada) mas não no jogo. A API entrega essa animação em
`animated=1&walk=0`. 236 outfits oficiais do 15.25 fazem igual.

E os dois grupos **não usam a mesma duração de fase**: medindo os oficiais,
caminhada é 300 ms (10.210 fases) e parado é 100 ms (1.840 fases, contra 123 em
300 ms). Reaproveitar o 300 do walk no idle dá um ciclo de 2,4 s, que na tela
parece efeito em câmera lenta.

**A máscara de cor não pode ser interpolada.** O client casa a cor do pixel com o
marcador por **igualdade exata** (`Image::overwriteMask`,
`framework/graphics/image.cpp`), então reduzir a máscara com bicúbica inventa
cores intermediárias (amarelo+vermelho = `(177,88,0)`) que não são marcador
nenhum — e o client não tinge aquele pixel. Sintoma: outfit pintado em manchas e
"não muda de cor como os outros". Também não serve vizinho-mais-próximo puro
(joga fora marcação e perde ~10% de cobertura): `downscale_mask` decide cada
pixel pela **maioria do bloco**. O `add_outfit.py` recusa a instalação se sobrar
qualquer cor que não seja marcador.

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

## Montaria

O corpo montado é uma **profundidade** do próprio outfit (`pattern_depth`: z=0 a
pé, z=1 montado) — as pernas mudam de posição para sentar. Não é opcional: o
Canary recusa montar com outfit cujo appearance tenha `pattern_depth <= 1`
(`Game::outfitAppearanceSupportsMount`), e nesse caso montar responde
"Not possible", trocar de outfit **zera a montaria** e a janela de outfit nem
oferece a opção.

A arte sai da mesma API: pedir um id de montaria **inexistente** devolve o corpo
na pose montada, sozinho, sem montaria. Conferido contra o
Citizen (que tem z=1 oficial): a imagem da API cai na mesma bbox do sprite
oficial, deslocamento (0,0) — e 99% dos pixels dela aparecem iguais no composite
com uma montaria de verdade, ou seja, é exatamente a arte que o client desenha
por cima dela.

**Mas não com `mount=1`:** esse id devolve a mesma pose com a **barra de vida da
interface deles** ("HP" em texto branco + barra laranja) desenhada no primeiro
quadro da folha de caminhada para o norte. Dentro do jogo isso vira um "HP"
flutuando ao lado da cabeça do personagem ao andar para cima. É determinístico
(pedidos repetidos devolvem a mesma imagem suja) e só acontece com o id 1 — 2, 3,
7, 1651 e 9999 vêm limpos. `MOUNT_POSE` usa 1651.

## Addons

`unlocked="yes"` no XML libera o **outfit**, não os addons. Addons precisam ser
concedidos ao jogador via `player:addOutfit(lookType, addons)` em algum script
(quest, item, login). Personagens com acesso de GM recebem os dois addons
automaticamente.

## Instalado atualmente

| outfit                | looktype (male/female) | sprites           |
|-----------------------|------------------------|-------------------|
| Draconic              | 2608 / 2609            | 289768 – 290535   |
| Abyssal Archmage      | 2516 / 2524            | 290560 – 291327   |
| Special Hunter Energy | 2628 / 2629            | 291352 – 292119   |

Backups dos arquivos originais ficam em `backup/` na primeira execução — reinstalar
é idempotente (o script sempre reconstrói a partir do backup **e instala a lista
inteira**, então tirar um outfit de `OUTFITS` também o desinstala).

Os dois sexos compartilham os mesmos sprites: a arte vem do modelo masculino do
RubinOT, e o looktype feminino só aponta para ela. Para arte feminina de verdade,
rodar o `fetch_rubinot.py --sex female --slug <nome>_f` e dar um outfit próprio a ela.
