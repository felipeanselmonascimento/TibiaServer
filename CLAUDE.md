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

## Versionamento

- Remoto: `origin` = https://github.com/felipeanselmonascimento/TibiaServer.git, branch `main`
- Os `.gitignore` de `client/` e `server/` (herdados dos upstreams) já excluem builds, binários, vcpkg_installed,
  assets baixados (`data/things/*/`, `data/sounds/*/`), mapa `otservbr.otbm` e `config.lua`
- Commits em Conventional Commits (`feat:`, `fix:`, `chore:`...)
