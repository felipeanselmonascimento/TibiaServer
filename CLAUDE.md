# TibiaServer — OT Server + Client (monorepo)

Projeto de servidor de Tibia (OT) que vai para produção. **Monorepo único** versionado em
https://github.com/felipeanselmonascimento/TibiaServer — toda modificação deve ser commitada aqui.

- `client/` — baseado em [mehah/otclient](https://github.com/mehah/otclient) (C++20, CMake + vcpkg, Lua/OTUI para módulos)
- `server/` — baseado em [opentibiabr/canary](https://github.com/opentibiabr/canary) (C++, CMake + vcpkg, MySQL, scripts em Lua)

## Proveniência (importante)

Os diretórios foram importados de clones dos projetos originais em 2026-08-02 e **não têm mais os `.git` internos**
(backup dos .git originais em `C:\Users\felip\Desktop\Tibia-git-backup\`):

- client: mehah/otclient @ `9bfac7719fd5cd2d8a2cddf2ea6219e908e129f9`
- server: opentibiabr/canary @ `f7ae4d17ed1eb58621a9bed3e0a7d912b9eb9c32` (release 3.6.1, client 15.25)

Para trazer updates do upstream no futuro, aplicar diffs a partir desses commits.

Cada pasta tem seu `AGENTS.md` com políticas herdadas do upstream (estilo de commit, build, PCH) — as regras de
branch/push dos upstreams não se aplicam mais; o remoto é só o TibiaServer.

## Ambiente desta máquina (Windows 11)

- **Visual Studio Build Tools 2022** em `C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools` (MSVC 14.44, CMake 3.31 e Ninja embutidos — nenhum deles está no PATH global)
- **vcpkg** em `C:\Users\felip\vcpkg` (`VCPKG_ROOT` deve apontar para lá; não é setado globalmente)
- Para compilar, inicialize o Developer Shell antes de qualquer comando cmake:

```powershell
& "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\Common7\Tools\Launch-VsDevShell.ps1" -Arch amd64 -SkipAutomaticLocation
$env:VCPKG_ROOT = "C:\Users\felip\vcpkg"
```

## Build do client (`client/`)

```powershell
cmake --preset windows-release
cmake --build --preset windows-release
```

- Binário gerado: `client/otclient.exe` (na raiz do repo, junto de `init.lua`, `data/`, `modules/` — é dali que ele roda)
- Presets em `client/CMakePresets.json`: `windows-release` (padrão), `windows-debug`, `windows-tests`
- Assets do client 15.25 instalados em `client/data/things/1525/` e `client/data/sounds/1525/` (não versionados — vêm de https://github.com/dudantas/tibia-client releases; o client também baixa sozinho pela tela de login)
- `client/init.lua` está configurado com um único servidor: `http://127.0.0.1:8088/login` (login HTTP, protocolo 1525)

## Servidor local (docker, stack `otbr`)

- `otbr-server-1` — Canary 3.6.1, portas 7171–7175 (o servidor do docker roda da imagem oficial, **não** desta pasta)
- `otbr-login-server-1` — login HTTP em `http://127.0.0.1:8088/login` (e gRPC 9090)
- `otbr-myaac-1` — site/painel MyAAC em http://localhost:8081
- `otbr-db-1` — MariaDB 11.4 (database `canary`)
- Conta GM: email `@god`, senha `god`, personagem **GOD** (login no client é pelo email com arroba)

## Build do server (`server/`)

```powershell
cmake --preset windows-release
cmake --build --preset windows-release --target canary
```

- Requer MySQL/MariaDB configurado (`schema.sql`, `config.lua` a partir de `config.lua.dist`)
- Preferir o fluxo de presets CMake ao invés de `vcproj/canary.sln` (ver `server/AGENTS.md`)
- `server/config.lua` é gitignored (pode conter senha de banco) — manter `config.lua.dist` atualizado como template

## Outfits customizados (`tools/outfits/`)

Instalados: **Draconic** (2608/2609), **Abyssal Archmage** (2516/2524) e
**Special Hunter Energy** (2628/2629) — arte vinda do RubinOT. Detalhes e receita completa
em `tools/outfits/README.md`; aqui fica só o mapa e as armadilhas.

```powershell
python tools/outfits/fetch_rubinot.py --list                  # os 81 outfits disponíveis
python tools/outfits/fetch_rubinot.py "Nome Do Outfit"        # baixa os 768 PNG de origem
# acrescentar {"name": "<slug>", "male": N, "female": M} em OUTFITS no add_outfit.py
python tools/outfits/add_outfit.py                            # instala TODOS os da lista
# entradas em server/data/XML/outfits.xml, depois publicar:
docker cp server/data/items/appearances.dat otbr-server-1:/canary/data/items/appearances.dat
docker cp server/data/XML/outfits.xml       otbr-server-1:/canary/data/XML/outfits.xml
docker restart otbr-server-1
```

Um outfit = **768 sprites** (2 profundidades × 3 addons × 4 direções × 16 quadros × 2 camadas),
22 sheets CIP, dois looktypes. Por convenção o looktype é o **próprio id do RubinOT** (os
oficiais do 15.25 param em 1949). Os assets do client não são versionados: a fonte da verdade
é `tools/outfits/source/` + os scripts, e reinstalar é idempotente.

**De onde vem a arte:** o cliente do RubinOT é cifrado, mas o wiki deles expõe o renderizador
oficial em `wiki.rubinot.com/api/outfit-proxy`. Ele devolve PNG 128x128 — que, calibrado
contra o Citizen (type 128, que existe dos dois lados), é **exatamente o sprite de 64x64 em
2x**, mesma âncora, deslocamento (0,0). Esse foi o método que resolveu quase tudo aqui:
**quando algo não bate, comparar com um outfit oficial que exista nos dois lados**.

Armadilhas, todas custaram uma rodada de tentativa e erro:

- **Não recortar o canvas de 128.** Recortar "só o conteúdo" e deixar o montador esticar
  amplia o outfit (~1,25x) e o tira do canto inferior-direito, que é onde o client ancora o
  personagem no tile. Sintoma: personagem gigante e desalinhado.
- **O grupo IDLE também anima** (`animated=1&walk=0` na API): com uma fase só, o efeito do
  outfit congela quando o personagem está parado — e aí ele aparece na janela de outfit (que
  mostra a caminhada) mas não no jogo. E as durações **não** são iguais nos dois grupos:
  medido nos oficiais, caminhada 300 ms e parado 100 ms.
- **A máscara de cor não pode ser interpolada.** O client casa a cor do marcador por igualdade
  exata (`Image::overwriteMask`), então bicúbica inventa cores que não são marcador e aqueles
  pixels nunca são tingidos — outfit pintado em manchas. `downscale_mask` decide por maioria
  do bloco; o instalador recusa qualquer cor que não seja marcador.
- **Addons são camadas empilhadas, não composites.** A API entrega `addons=1` como corpo
  inteiro já com o addon; o client desenha yPattern 0, 1 e 2 um sobre o outro, então guardar o
  composite faz o addon 2 apagar o addon 1. O script isola a peça de cada addon por diferença.
- **Montaria exige `pattern_depth = 2`** (z=0 a pé, z=1 montado). O Canary recusa montar com
  `pattern_depth <= 1` (`Game::outfitAppearanceSupportsMount`): montar responde "Not possible",
  trocar de outfit zera a montaria e a janela nem oferece a opção. A pose montada sai da API
  pedindo um id de montaria **inexistente** — mas **nunca `mount=1`**, que vem com a barra de
  vida da interface deles ("HP" + barra laranja) desenhada no 1º quadro da folha do norte, e
  isso vira um "HP" flutuando sobre a cabeça no jogo. Usar 1651.

**Sempre publicar o `appearances.dat` no container junto.** O servidor valida looktype contra a
própria cópia; sem isso o login loga `An unregistered creature looktype ... was blocked` e o
personagem fica invisível.

## Versionamento

- Remoto: `origin` = https://github.com/felipeanselmonascimento/TibiaServer.git, branch `main`
- Os `.gitignore` de `client/` e `server/` (herdados dos upstreams) já excluem builds, binários, vcpkg_installed,
  assets baixados (`data/things/*/`, `data/sounds/*/`), mapa `otservbr.otbm` e `config.lua`
- Commits em Conventional Commits (`feat:`, `fix:`, `chore:`...)
