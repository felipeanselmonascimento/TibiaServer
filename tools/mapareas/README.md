# Áreas do mapa da cyclopedia (aba Map + doação / Improved Respawn Rate)

Pipeline que alimenta a **aba Map** da cyclopedia: nome de cada subárea (painel
"Subarea"), quais áreas são doáveis e o retângulo clicável de cada uma. A doação em si
(gold → total por área → boost de respawn) é servida pelo servidor —
`server/data/scripts/creaturescripts/others/map_donate.lua` (opcode **113**, tabela
`map_area_donations`) e o efeito C++ em `Game::setAreaRespawnBoost` /
`spawn_monster.cpp` (pendência do live, ver CLAUDE.md).

## Fonte da verdade

- **`areas.json`** — a tabela de áreas/subáreas extraída do `map.dat` do RubinOT
  (452 entradas: 28 cidades `type=1` + 424 subáreas `type=2`). É o arquivo commitado;
  os geradores leem daqui, sem precisar do cliente deles.

## Regenerar os dados (rotina normal)

```powershell
python tools/mapareas/gen_areas.py         # areas.json -> client/data/rubinot_areas.lua
python tools/mapareas/gen_regions.py       # regions.lua -> client/data/rubinot_regions.lua
python tools/mapareas/gen_server_areas.py  # -> server/data/libs/tables/map_areas.lua
```

- `rubinot_areas.lua` (client): `id -> {name, type, children}`. Lido pelos getters
  `g_things.getAreaById/getAreaNameById/getSubAreaById` (em `data/rubinot_compat.lua`).
- `rubinot_regions.lua` (client): os 175 retângulos clicáveis, cada um com
  `areaId = subarea`. `RealMap.setRegion` (gamelib/core/realmap.lua) pendura o clique.
- `map_areas.lua` (server): retângulo + nome de cada subárea. Valida a doação e
  localiza os spawns do boost. Carregado por `data/libs/tables/load.lua`.

Os três são versionados; só rode os geradores quando `areas.json` ou o `regions.lua`
mudarem. Publicar o client depois (`tools/make_manifest.py` + `publish_client.ps1`).

## Reextrair `areas.json` (só quando o RubinOT atualizar o mapa)

O `map.dat` deles é **AES-256-CBC + zlib** com cabeçalho de 16 B (IV não guardado — em
CBC decifra-se a partir do bloco 1). **A chave gira a cada build** — reache com o
`keyhunt2` do acervo (oráculo de padding PKCS#7 varrendo o `.exe`):

```powershell
# 1) achar a chave nova (segundos)
cd C:\Users\felip\Desktop\RubinOT-Assets\_tools
.\keyhunt2.exe "C:\Program Files (x86)\RubinOT 2.0\bin\x64\rubinot_dx.exe" `
               "C:\Program Files (x86)\RubinOT 2.0\bin\things\rubini\assets\map.dat" 8
# build 2026-08-11: 1a565c563cea852a9084388260943b3c81c08ad6a04841ecedd8f384dd0add95

# 2) decifrar o map.dat (g++ -O2 assetdec2.cpp -lcryptopp -lz)
./assetdec2.exe ".../assets/map.dat" map.bin <hexkey32bytes>

# 3) extrair a tabela de areas -> areas.json
python tools/mapareas/extract_areas.py map.bin tools/mapareas/areas.json
```

Esquema do `map.dat` (protobuf, lista repetida no campo #1): cada entrada é
`#1 id, #2 nome, #3 tipo (1=cidade, 2=subárea), #4 filhos (ids das subáreas de uma
cidade), #5 centro {x,y,z}`. O `pbdump.py` despeja a árvore crua para conferência.

> `staticmapdata.dat` (tile render) e `staticdata.dat` (bestiary) **não** têm nomes de
> área — é o `map.dat` mesmo. O `staticmapdata` decifrado bate byte a byte com o oficial
> do 15.25 (é só tile data).

## Como as 175 regiões casam com as 452 áreas

O nome do arquivo de cada região em `regions.lua` traz `...subarea-NNNN-hash.png`; esse
`NNNN` é o id da subárea em `areas.json` (casou 175/175). É a chave do join —
`gen_regions.py` e `gen_server_areas.py` extraem dele o `areaId`.
