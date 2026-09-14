# TibiaServer — OT Server + Client (monorepo)

Projeto de servidor de Tibia (OT) que vai para produção. **Monorepo único** versionado em
https://github.com/felipeanselmonascimento/TibiaServer — toda modificação deve ser commitada aqui.

- `client/` — baseado em [mehah/otclient](https://github.com/mehah/otclient) (C++20, CMake + vcpkg, Lua/OTUI para módulos)
- `server/` — baseado em [opentibiabr/canary](https://github.com/opentibiabr/canary) (C++, CMake + vcpkg, MySQL, scripts em Lua)
- `login-server/` — fork de [opentibiabr/login-server](https://github.com/opentibiabr/login-server) (Go; login HTTP do client)
- `gauth/` — serviço próprio de login social (Google OAuth) para o client (Python/Flask)

## Proveniência (importante)

Os diretórios foram importados de clones dos projetos originais em 2026-08-02 e **não têm mais os `.git` internos**
(backup dos .git originais em `C:\Users\felip\Desktop\Tibia-git-backup\`):

- client: mehah/otclient @ `9bfac7719fd5cd2d8a2cddf2ea6219e908e129f9`
- server: opentibiabr/canary @ `f7ae4d17ed1eb58621a9bed3e0a7d912b9eb9c32` (release 3.6.1, client 15.25)
- login-server: opentibiabr/login-server @ `2612930de4d97123a397f8f2cd0d5f784094af40` (importado 2026-08-17, sem `.git` interno)

**Os forks são definitivos: não se puxa mais nada dos upstreams.** Os commits acima ficam só como
registro de origem; toda mudança daqui pra frente sai deste repo.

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

- Stack definida em `server/docker/docker-compose.yml` (`docker compose up -d` de lá sobe tudo)
- `otbr-server-1` — Canary 3.6.1, portas 7171–7175 (o servidor do docker roda da imagem oficial, **não** o
  binário desta pasta). Os **datapacks inteiros** (`server/data/` e `server/data-otservbr-global/`) são bind
  mounts do compose — editar Lua/XML/items é só `docker restart otbr-server-1`, nada de `docker cp` nem de
  declarar arquivo por arquivo no compose. `server/docker/config-overrides.lua` também é mount (bloco anexado
  ao fim do `config.lua` pelo entrypoint a cada boot — configs custom, ex. `toggleLearnSpells`, vão nesse
  arquivo). O mapa baixado fica em `server/data-otservbr-global/world/otservbr.otbm` (gitignored)
- `otbr-login-server-1` — login HTTP em `http://127.0.0.1:8088/login` (e gRPC 9090); imagem
  `elysera/login-server` buildada do fork `login-server/` (`docker compose build login-server`)
- `otbr-gauth-1` — login social Google em `http://127.0.0.1:8093` (serviço `gauth/`)
- `otbr-myaac-1` — site/painel MyAAC em http://localhost:8081
- `otbr-db-1` — MariaDB 11.4 (database `canary`)
- Conta GM: email `@god`, senha `god`, personagem **GOD** (login no client é pelo email com arroba)

## Launcher (`launcher/`) e updates do client

Launcher Tauri **só de update** (estilo RubinOT, desde 2026-08-16): atualiza os arquivos,
botão JOGAR abre o client e o launcher se fecha quando a janela do jogo aparece (EnumWindows).
**Login e seleção de personagem são do próprio client** (módulo `client_login` portado do
RubinOT — tela de login com e-mail/senha, contas salvas, character list com preview no altar).
O updater baixa `manifest.json` do serviço `updates` da stack (nginx na porta 8090, servindo a
pasta `client/` local) e busca só o que mudou — SHA256 por arquivo, download em `.tmp` com
validação antes de substituir.

```powershell
python tools/make_manifest.py        # regenerar client/manifest.json após mudar o client
cd launcher/src-tauri; cargo build   # compilar o launcher
# teste headless do updater (sem abrir janela):
$env:TIBIASERVER_CLIENT_DIR = "<pasta>"; .\target\debug\tibiaserver-launcher.exe --update-only
```

Env vars do launcher: `TIBIASERVER_LOGIN_URL` (padrão `http://127.0.0.1:8088/login`),
`TIBIASERVER_UPDATE_URL` (padrão `http://127.0.0.1:8090`), `TIBIASERVER_CLIENT_DIR` —
as duas URLs são repassadas ao client no spawn (`init.lua` lê as envs; o Map View usa a de
updates para o pacote de minimapa). O manifest cobre o binário do jogo, `init.lua`,
`otclientrc.lua`, `data/`, `modules/`, `mods/` (exclui `.log`/`.pdb`); `client/manifest.json`
é gitignored. Downloads são paralelos (8) e o updater **apaga o que não está no manifest**
(senão um binário antigo sem proteção sobrevive na pasta do player). Queda de conexão/logout
não voltam ao launcher: o client fica na própria tela de login. Os botões "Forgot password"/
"Create account" da tela saem de `Services.recoveryPassword`/`.createAccount` no `init.lua`.

**O jogo só roda pelo launcher.** `src/main.cpp` encerra em silêncio (antes de janela/assets) se
`TIBIASERVER_LAUNCHER` não vier do launcher (marca `=1` posta no spawn) — `TIBIASERVER_DEV=1`
libera em desenvolvimento. No pacote publicado o binário nem é `.exe`: `publish_client.ps1`
renomeia para `Elysera.bin` **depois** do `--encrypt` (que pula `.exe` de propósito). A guarda
tem que ser em C++: em Lua ela roda tarde e a tela de login reabria por cima. O antigo modo
"janela escondida até o onGameStart" (`shouldRenderHidden`) foi removido junto com o login no
launcher — a janela abre normal, direto na tela de login.

**ARMADILHA do pacote publicado (2026-08-21, a "Thais embaralhada"):** arquivo que o C++ lê
ANTES do `init.lua` montar o `boot.epk` **não existe** no client publicado — em dev ele está
solto no disco e funciona, então o pacote quebra em silêncio caindo nos defaults do C++. Foi o
`data/setup.otml`: o `GameConfig::init()` roda no `Client::init` (main.cpp) e o mount é no
init.lua, então o publicado rodou desde a estreia do epk no viewport default `8x6` (invisível
enquanto setup==default) e explodiu quando o aware range virou 22x18 — mapa parseado desalinhado,
Thais "escorrendo" em diagonal. Fix `697b7823`: bind `g_gameConfig.reload` chamado pelo init.lua
logo após o mount. **Qualquer leitura nova de `data/` em código de boot C++ precisa do mesmo
tratamento** — e "funciona em dev" não valida o pacote: para isso existe o
`tools/e2e/run_assettier_probe.ps1` (monta staging empacotado real e loga in-game; o log do
pacote sai em `%LOCALAPPDATA%\Elysera\client.log`, não no `otclient.log`). Assinatura de
desync de aware range no log: `no creature found to move` + `no thing at pos` contínuos em jogo.
No mesmo episódio, a outra metade do sintoma era a imagem GHCR com binário parcial por cache-hit
do BuildKit no runner (label do SHA novo, código velho) — curada com o `ARG CACHEBUST` no
`Dockerfile.elysera` (`bfd5fb73`); vale a mesma regra do rebuild local: build rápido demais no
"Build server image" = desconfiar.

## Autenticação: `authType = "session"` + login Google (2026-08-17)

O stack roda **`authType = "session"`** (config-overrides.lua): o login-server autentica a
credencial UMA vez, cria sessão em `account_sessions` e devolve um sessionKey aleatório; o game
server valida a SESSÃO (`loadBySession`, suportado pelo Canary 3.6.1 stock — **inclusive a
imagem do VPS**, sem C++ novo). Efeito colateral: as portas legadas 7174/7175 (8.60/11.00,
localhost/diagnóstico) não autenticam em modo session.

**Login Google** (contrato herdado do client do RubinOT, tudo já portado no `client_login`):
botão Gmail → `EnterGame.onGoogleClick()` abre o navegador em
`<googleLogin>/webservices/gauth/login?state=google_<hex>` e polla `/check` a cada 1s. O serviço
`gauth/` faz o OAuth (consent → callback → e-mail), acha/cria a conta e emite um token
(`account_gtokens`, sha256+validade 30d, tabelas criadas pelo próprio gauth no boot); o `/check`
devolve `{success, account:{email, ptoken, gtoken}}` UMA vez e o client faz o POST de login
normal com `password=ptoken`. O fork do `login-server/` valida o token quando o sha1 da senha
não casa (`database/account.go`); daí em diante é o fluxo de sessão normal. Conta nova via
Google nasce com senha aleatória (o jogador define uma pelo site se quiser).

- `googleLogin` do client sai do `init.lua`: base = loginUrl sem `/login` (prod, Caddy roteia
  `/webservices/gauth/*` em login.elysera.online) ou `127.0.0.1:8093` (dev); env
  `TIBIASERVER_GAUTH_URL` vence.
- **Produção precisa do OAuth client do Felipe** no `.env`: `GAUTH_GOOGLE_CLIENT_ID/SECRET` +
  `GAUTH_PUBLIC_URL=https://login.elysera.online` (redirect URI
  `<url>/webservices/gauth/callback` no console do Google Cloud).
- Teste E2E: `tools/e2e/run_gauth_probe.ps1` (gauth em modo dev fake: subir com
  `GAUTH_DEV_FAKE_EMAIL='@test3'` — NUNCA em produção). Valida senha+sessão em jogo E o fluxo
  Google inteiro.
- **Reset de senha ("Account Lost") também é pelo gauth** (2026-08-20, sem SMTP): o jogador
  prova a posse do e-mail no Google e define a senha nova na hora. `GET /webservices/gauth/recover`
  (state gerado no servidor — sem fixação) → consent → callback rende formulário com token de
  uso único (sha256 no banco, TTL 10 min) → `POST /recover/set` grava sha1 e **derruba
  `account_sessions` + `account_gtokens`** da conta. A `lost.php` do MyAAC é reescrita pelo
  entrypoint apontando pra lá (`GAUTH_RECOVER_URL`; produção =
  `https://login.elysera.online/webservices/gauth/recover` no `.env` do VPS) e o
  `Services.recoveryPassword` do `init.lua` idem. E2E: `tools/e2e/run_gauth_recover_probe.ps1`
  (11 checks, mesmo modo dev fake).
- **Via clássica por e-mail também existe** (2026-08-20, para conta cujo e-mail não é Google):
  a `lost.php` reescrita mostra os DOIS caminhos — Google + o fluxo stock do MyAAC (código por
  e-mail/recovery key) quando `core.mail_enabled` está on. O bootstrap.php aplica
  `MYAAC_MAIL_*`/`MYAAC_SMTP_*` do env em `myaac_settings` a cada boot (o `.env` é a fonte da
  verdade). Produção: Gmail com senha de app (chaves documentadas no `.env.dist`;
  `MYAAC_MAIL_ADDRESS` TEM que ser o próprio gmail autenticado, senão DMARC derruba). Teste
  local: `docker compose --profile dev up -d mailpit` (SMTP `mailpit:1025`, UI 8025) — fluxo
  inteiro validado fim a fim em 2026-08-20 (código no mailpit, sha1 trocado, code consumido).
- Armadilhas que custaram a depuração: `g_crypt.md5Encode` era stub `''` no rubinot_compat (o
  state saía `google_` vazio e o polling morria em "Invalid session") — hoje usa o
  `g_crypt.sha256` do engine; o botão Discord usa os MESMOS endpoints com state `discord_...`
  (o gauth responde "não disponível" com erro honesto); waitress não tem access log (o
  `before_request` do app.py loga; sem ele o diagnóstico fica cego).

## Produção (VPS Hostinger — Elysera)

- VPS KVM2 (2 vCPU/8 GB, Ubuntu 24.04, São Paulo): `root@179.198.108.111`, acesso por chave
  (`~/.ssh/id_ed25519` local; a `~/.ssh/tibiaserver_actions` é a do GitHub Actions, secret `VPS_SSH_KEY`)
- Stack em `/opt/tibiaserver` (clone do repo via deploy key somente-leitura) + `server/docker/.env`
  de produção (senhas fortes, `CANARY_SERVER_NAME=Elysera`, `CANARY_SERVER_IP=179.198.108.111`,
  test accounts off; o `.env` é gitignored — cópia das senhas com o Felipe)
- Domínio `elysera.online` (Hostinger, expira 2027-08-04): site https://elysera.online, login
  https://login.elysera.online/login, updates/launcher https://updates.elysera.online (Caddy no
  perfil `prod` do compose faz o HTTPS; MyAAC/updates atrás dele em 127.0.0.1). Admin `myaacadmin`
- **Deploy do server = botão no GitHub Actions** ("Deploy server": git pull + restart).
  **Deploy do client = `tools/publish_client.ps1`** (local): monta staging, **cifra** com
  `otclient --encrypt` (criptografia do mehah ligada em `src/framework/config.h` — senha/header
  no próprio arquivo, repo privado), gera manifest dos cifrados e sobe. O botão "Deploy client"
  foi aposentado (sincronizava Lua em texto puro por cima dos cifrados)
- Firewall ufw: só 22/80/7171/7172/8088/8090; 7173–7175 e 9090 amarradas no localhost no compose
  (Docker fura o ufw em porta publicada — sempre amarrar em 127.0.0.1 o que for interno)
- Backup diário do banco: `/etc/cron.daily/tibiaserver-db-backup` → `/root/db-backups/` (14 dias)
- **Cloudflare** (conta do Felipe, plano Free) na frente de site/www/login (proxied, anti-DDoS/WAF
  web); `updates` é DNS-only (arquivos grandes direto do VPS). SSL mode Full (strict). DNS do
  domínio agora mora no Cloudflare, não na Hostinger
- SSH do VPS só por chave (senha desabilitada); 8088/8090 localhost-only (acesso público só via
  Caddy/domínio). Pendência: captcha na criação de conta do MyAAC (reCAPTCHA, precisa de chaves)

**ARMADILHA do rebuild local (`docker compose build server`):** o BuildKit no Docker
Desktop/WSL pode dar cache-hit no `COPY . /srv/` com **conteúdo velho** mesmo com `src/`
editado do lado Windows — em 2026-08-14 o "rebuild" saiu com o exec do cmake **de 10/08**
(visível em `docker buildx du --verbose`: "Created at 2026-08-10 ... Last used: minutes ago").
Sintoma: build "completo" em ~2 min, `COPY . /srv/` e `RUN cmake` CACHED no `--progress=plain`.
`docker builder prune --filter type=source.local -f` NÃO resolveu (o contexto retransmitiu
69 MB e o COPY ainda casou com o registro podre). Cura de verdade: `--no-cache` (os cache
mounts do vcpkg sobrevivem; só o estágio de build recompila). Sempre conferir que o
`RUN cmake` não veio CACHED antes de confiar no binário.

### O binário do server no live — RESOLVIDO em 2026-08-20 (GHCR privado)

**Local roda `elysera/canary:latest`** (compilada de `server/docker/Dockerfile.elysera`);
**o VPS roda `ghcr.io/felipeanselmonascimento/elysera-canary:latest`** — publicada pelo
workflow **"Build server image"** (botão no Actions: builda no runner com `BUILD_JOBS=2`
e faz push com o `GITHUB_TOKEN`; pacote privado, herdado do repo). O botão "Deploy server"
faz `docker compose pull server` com token efêmero (`docker logout` no fim — nenhum PAT no
VPS; `CANARY_IMAGE` no `.env` do VPS aponta pro GHCR). **Ordem com C++ novo: Build server
image → Deploy server** (o pull falha alto se a tag não existir). Rollback: `CANARY_IMAGE`
com a tag `:<sha>` de um build anterior. Primeira leva (2026-08-20, build de ad9c4f6a,
"Elysera server online!" conferido por SSH) subiu com todos os fixes de C++ acumulados:

- crítico base somado no `0xA1` (2026-08-10)
- clamp do `nextFreeReroll` da prey (2026-08-13): o `std::max<uint32_t>(static_cast<uint32_t>
  ((ts - OTSYS_TIME())/1000), 0)` não clampa nada — o negativo já virou uint32 antes do max —
  e o cliente recebia ~4,29e9 s em vez de 0 em `sendPreyData`/`sendTaskHuntingData`
- mensagem de "sem dinheiro para a taxa" no market (2026-08-14): os dois ramos de saldo
  insuficiente do `playerCreateMarketOffer` retornavam sem log nem aviso — a oferta sumia
  em silêncio e parecia que o market inteiro estava quebrado
- **Improved Respawn Rate / doação de mapa (2026-08-15):** `Game::setAreaRespawnBoost` +
  `getRespawnBoostFactor` (`game.hpp`/`game.cpp`) e o gate de respawn em
  `spawn_monster.cpp` (`sb.interval * factor`); bind Lua `Game.setAreaRespawnBoost` em
  `game_functions.cpp`. **Só o EFEITO no respawn precisa do rebuild** — toda a doação
  (opcode 113, DB `map_area_donations`, UI) é Lua e já roda em local sem imagem nova. O
  `map_donate.lua` chama o bind sob guarda (`if not Game.setAreaRespawnBoost`), então antes
  do rebuild a área fica "boosted" no estado/UI mas os spawns não aceleram; depois do
  rebuild o efeito liga sozinho (o startup event re-aplica os boosts válidos do banco)
- **`getAttackSkill` devolvia negativo como uint16 (2026-08-15):** `weaponAttack *
  skillFactor - weaponAttack` fica negativo com skill baixa e o retorno e' `uint16_t`
  — a aba Character da Cyclopedia mostrava "65526 from Axe Fighting" (`player.cpp`
  ~544). Clampado em 0; sem o rebuild da imagem o numero doido continua no local
- **`return` faltante no `playerCyclopediaHouseBid` (2026-08-15):** quando o
  `canBidHouse` barrava o jogador (Rookgaard, já segurando outro leilão...), o aviso era
  enviado mas o lance seguia sendo processado mesmo assim (`game.cpp` ~12825). Achado no
  port da aba Houses da Cyclopedia; sem o rebuild o leilão funciona, mas aceita lance de
  quem não podia
- **forge: history com data de 1978 e convergence "Unsuccessful" (2026-08-17):** o
  `sendForgeHistory` mandava `getTimeMsNow()` (ms) truncado em u32 sem dividir por 1000
  (`protocolgame.cpp` ~7450) — a ponte do client tem heurística que corrige mesmo contra
  imagem stock; e `playerForgeFuseItems` registrava o roll normal como resultado de
  convergence fusion, que nunca rola dado (`game.cpp`: `success = convergence || roll`)
- **sorteio das raids legadas invertido (2026-08-17):** o `Raids::checkRaids`
  (`src/lua/creature/raids.cpp` ~128) calculava `interval/CHECK` (fração invertida do
  TFS) e estourava o `uint32` — o dado sempre passava e quem mandava era só a margin:
  a raid de menor margin (Gnarlhounds, 20 min) rodava em **loop eterno** e as de margin
  maior (Orshabaal, Morgaroth, Ghazbaran, todas interval2=1440) **nunca** disparavam.
  Corrigido para `CHECK/interval` (com u64); sem o rebuild o live continua no loop de
  gnarlhound. Ferumbras segue comentado no `raids.xml` (herança do upstream)

(As ressalvas "sem o rebuild..." nos itens acima eram da era pré-GHCR — tudo já está no ar.)

**Chave RSA própria desde 2026-08-20** (a default do Canary tem a privada pública no GitHub):
par em `server/docker/key.pem` (gitignored + `.dockerignore`; existe local e no VPS com
chmod 600 — backup da privada fica com o Felipe junto das senhas), montada pelo compose em
`/canary/key.pem:ro` — **sem o arquivo o boot falha de propósito**. A pública casada está no
`OTSERV_RSA` de `client/modules/gamelib/const.lua`: client publicado com chave antiga NÃO
conecta — rotação futura = trocar os dois lados + `publish_client.ps1` no mesmo corte.

### Thais do RubinOT — o que falta para o live (pronto em local)

**O mapa não vai no deploy atual.** `server/.gitignore` ignora `otservbr.otbm` e o compose usa
`CANARY_MAP_URL` do release oficial do Canary, então o VPS baixa a Thais vanilla. Subir só o
banco e o appearances põe a mobília do RubinOT dentro da planta antiga. Levar o `.otbm` por
`scp` para `/opt/tibiaserver/server/data-otservbr-global/world/`, ou publicá-lo em
`updates.elysera.online` e apontar o `CANARY_MAP_URL` para lá (mais reproduzível).

Ordem: (1) `appearances.dat` — esse é versionado e vai no git pull; (2) o `.otbm`;
(3) `tools/make_manifest.py` + `publish_client.ps1`, senão o player vê SQM vazio no lugar das
190 folhas novas.

**As casas vão VAZIAS — não rode mais o `rubinot_house_items.py`** (2026-08-13). Casa é para o
jogador mobiliar. Foi apagado do `.otbm`: a mobília movível que o cache deixou lá dentro (2.907
itens em 1.708 tiles, a lista veio do próprio `tile_store`), **todo tapete em tile de casa**
(679 `type="carpet"` + 812 dos 8 ids que o Felipe apontou + `53586 skull carpet`) e mais 21 itens
custom avulsos. O `tile_store` das 95 casas foi limpo no banco (backup em
`tools/rubinot_items/`, gitignored). Conferido no boot seguinte: **zero** `Movable item with ID …
in house` no log e `tile_store` estável em 7 linhas (casas do mapa original, que não vieram do
cache). O script continua no repo porque a receita log → blob → `tile_store` é a referência do
formato, mas rodá-lo recria a mobília — e com ela o bug do tapete abaixo. No live não há passo de
banco: sobe o mapa e pronto.

**Por que isso importa mais do que "casa bonita":** tapete não é `movable`, então o
`IOMap::loadMap` não o descarta do `.otbm` dentro de casa, e o `IOMapSerialize::loadItem` trata
`isCarpet()` no ramo que **cria item novo**. Com o mesmo tapete no mapa e no `tile_store`, nasce
um segundo a cada boot e o shutdown salva a pilha crescida: **+1 por restart, para sempre** — foi
o que deu 12.863 itens duplicados, 1.046 tiles acima do limite de 10 do protocolo e 28 portas
invisíveis. Sem tapete em casa o ciclo fica sem combustível, mas **o bug de C++ continua lá**:
volta no instante em que um tapete voltar para dentro de uma casa. Cura de raiz: não recriar
tapete que o tile já tem, em `io/iomapserialize.cpp` (~linha 239) — exige rebuild da imagem.

Pendência conhecida: a pintura não escreve o `doorId`, então porta de casa mostra "You see an
open door" em vez de "Nobody owns this house" (a API Lua do editor não expõe o campo e o
`reform()` que atribuiria está comentado no fonte dele).

**Item que bloqueia NPC — o gêmeo andável (`tools/walkable_twin.py`).** A Thais deles deita
o **2187** ("artificial tiles") no piso dos guichês de NPC. No appearances oficial ele tem
`unpass`, o Canary copia para `blockSolid` e o NPC nasce preso: Naji e Benjamin ficaram
estáticos, sem os 4 e 2 SQMs do balcão. No servidor do RubinOT esse tile anda (o cache deles
até marca `NOT_WALKABLE` — isso é o *cliente* deles; servidor e cliente divergem ali).

`blocking=false` no `items.xml` **não** serve: o 2187 aparece **27.695 vezes** no resto do mapa
como bloqueio de verdade. A saída é clonar o objeto no appearances com id novo, idêntico menos
o `unpass`, e trocar só os tiles da Thais deles:

```powershell
python tools/walkable_twin.py --id 2187 --patch `
  --map server/data-otservbr-global/world/otservbr.otbm --tiles-file <lista> --aplicar
```

Feito: 2187 → **60000** em 1.167 tiles (interseção "tem 2187 no nosso mapa" ∩ "tem 2187 no cache
deles" — os 162 que só o nosso mapa tem são do mapa original e continuam bloqueando). A arte é a
mesma (o clone aponta para os mesmos `sprite_id`), então não há folha nova; mas o `appearances.dat`
muda dos dois lados e o client publicado precisa dele. Par disso: `tools/otbm_add_items.py`
(repõe peça no topo da pilha de um tile) e `tools/otbm_remove_items.py`.

Ainda travados por item custom deles (546xx), a resolver com o mesmo `walkable_twin`: Stutch e
Harsky (32310/32312,32170,6 — 54647, 54819), King Tibianus (32311,32172,6 — 54813), Snake
(32292,32289,7 — 1299) e Orc Warrior (32358,32247,10 — 54575).

## Echo Raids (Summer Update 2026) — port próprio (2026-08-31)

Sistema inteiro em Lua no server (`server/data-otservbr-global/scripts/systems/echo_raids.lua`)
+ tabela de zonas GERADA (`scripts/lib/echo_raid_zones.lua`, `python tools/gen_echo_zones.py`
— 122 subáreas oficiais do `map.dat` no z=7 + células 256×256 com andares fundidos; regerar
após mudar spawns). Eco = item **61289** (oficial 54133), basic scrolls **61421..61444**
(oficiais 53751..53774, `add_official_items.py --id`). Warden/empowered são ícones de criatura
**8/9** (o bind `setIcon` aceita número fora do enum — sem C++ no server); o client desenha o
halo do nome em `Creature::drawInformation` (`setNameGlowColor`, cores no
`gamelib/creature.lua`, que também voltou a desenhar influenced/fiendish). GM: `/echo <monstro>
[, warden|influenced|regular]` e `/echo status`. E2E: `tools/e2e/run_echo_probe.ps1` (talkaction
de god checa `accounts.type`, não só `group_id`; o runner cuida disso). Armadilha do client: o
pool de creature information agrupa desenhos de mesmo estado num lote só — texto que precisa
ficar por cima de outro desenho da mesma criatura vai em `DrawOrder` superior.

## Linked Tasks (port RubinOT) — 2026-09-02, E2E 21/21

Port completo do sistema de tasks encadeadas do RubinOT (94 tasks em 5 rooms). Catalogo
extraido do **chunk JS do wiki deles** (`wiki.rubinot.com/en/linked-tasks` esconde tudo —
criaturas, kills, recompensas, pools dos baus, tabela dos NPCs — no `page-*.js` do
Next.js; `tools/linked_tasks/catalog.json` + `gen_data_lua.py` regeneram o Lua).

**Fluxo (conferido em fotos do RubinOT ao vivo):** guild island -> glifos azuis da sala NE
do salao terreo (32209/32210,32293,6) sobem ao **museu** (2o andar, z5, importado do cache
deles — vitrines de troféus + pilhas de ouro) -> **clicar no glow teal** (item custom
55364 em 32185,32313,5; ele fica EM CIMA da pilha de ouro bloqueante, por isso clique e
nao stepin) -> **salao da ilha-hub** (z7, regiao deles importada em 11840..12287 x
11840..12543) com **5 aneis elementais**: verde=Lothlorien, fogo=Executioner,
rosa=Morgul, preto=Corrupted, azul=N'Zoth. O anel da sala N so passa quem completou a
N-1 ("You have not finished X yet"). Cada room e uma ilha/torre flutuante tematica
(z2..z6) com uma **pedra-com-pergaminho por task** (itens 55332..55351, ja no mapa;
clicar inicia/completa) e pedestais 2187 para as criaturas expostas. Baus finais
(55298/300/302/304/306) tambem ja no mapa. A caca e nos spawns normais do mundo.

- **Mapa**: 3 merges no otservbr.otbm (regiao hub+rooms z0-7; museu z5 da guild;
  backups `.bak-merge-linkedtasks/-ltregion/-ltmuseum-0902`). Exportados do cache OTDH
  com `--custom-map` COMBINADO (rubinot_items + official_items) e SEM `--items-xml`
  (o filtro do editor descartava 41k itens oficiais validos). Os 445 objetos oficiais
  15.30+ ja vinham da rodada Thalassara.
- **Itens**: coins/baus/pedras/tapestries/boosted weapons por `add_rubinot_items.py --id`
  (baus achados por pixel-match dos gifs do wiki vs Rubinot.dat, diff 0; o .dat deles tem
  NOMES — buscar por nome antes de pixel-match). Nomes no items.xml (bloco Linked Tasks).
- **Lua**: catalogo GERADO em `lib/core/linked_tasks_data.lua` (dofile no `load.lua`
  ANTES do quest log — `057_linked_tasks.lua` le `LinkedTasks.*` no require); motor em
  `scripts/systems/linked_tasks.lua` (Actions/MoveEvents por POSICAO; startup so cria os
  forcefields de volta). Tracker ao vivo: missao com storageId = storage de KILLS.
  NPCs de loja por task coin (`npcConfig.currency`) junto ao bau das rooms 3/4/5.
  Storages crus 61310000..61310039. Kill credita todo o damage map.
- **E2E**: `tools/e2e/run_ltask_probe.ps1` — 21/21 (cadeia da Lothlorien fim a fim,
  museu->hub->aneis, banco/storages/inbox). Armadilhas de probe: `/m X` (1) cria NO tile
  do jogador e falha ("not enough room") — usar `/m X,2`; save so desce quando o server
  kicka o client morto (logout bloqueado por combate) — o runner espera players_online.
- **Displays dos pedestais FEITOS (2026-09-03):** criatura da task exposta em cima do
  pedestal (NPC parado com outfit do monstro, nome verde, sem balao), 94/94 no boot.
  Pedestal achado em runtime (bloco tipico da room a ate 3 SQMs da pedra: rooms 1/4 =
  15487, room 2 = 5733..5736, room 3 = 42993, room 5 = 15486; nearest nao usado, zero
  conflito). Pedras nomeadas no items.xml (55332..55351 = "task scroll") e todo clique
  na pedra desenrola o pergaminho nela (CONST_ME_TREASURE_MAP 194 — efeito OFICIAL,
  mesma arte/id do RubinOT, conferido frame a frame contra o gif do acervo deles).
- Pendencias: outfits reais dos 3 vendedores (placeholder 133/134/130), boosted
  exercise weapons sem o 2x (outro port), `!task bonus` = stub honesto, ordem
  pedra->task e' ordem de leitura nossa, publish_client (appearances novo).

## Animações de auto-attack melee (port do oficial 15.12) — 2026-09-02

"Show Melee Attack Animation" do Newhaven Update: a cada golpe básico o client desenha
sobre o alvo a arte oficial do golpe — efeitos **304..309** do appearances (espada/clava/
machado/bastão/lâminas pareadas/punho), os únicos com pattern 3×3 (8 direções do atacante
+ centro VAZIO, sprite 190290). A classe da arma vem do **campo 64** dos flags do
appearances oficial (1=sword 2=axe 3=club 4=fist weapon 5=bow 6=xbow 7=wand 8=arremesso);
`python tools/gen_attack_anim_data.py` gera `lib/core/attack_animations_data.lua` (661
itens; o grupo 4 desempata bastão/lâmina/punho pelo nome do items.xml). Motor em
`scripts/systems/attack_animations.lua`: EventCallback `playerOnCombat` filtra
`ORIGIN_MELEE/FIST` e manda o efeito **só ao atacante** (`sendMagicEffect(fx, player)`) —
espectador não tem como orientar o golpe. No client, `Effect::setPosition` reconhece
304..309 e troca o pattern por `(alvo − player) + 1` por eixo (fallback = centro vazio);
toggle `g_client.setDrawMeleeAttackAnimations` ligado ao checkbox `meleeAttacks` que o
client_settings do RubinOT **já tinha** (gameWindow.otui, estava inerte — ganhou `apply`).
Item custom sem campo 64 cai no weaponType do items.xml em runtime. E2E:
`tools/e2e/run_atkanim_probe.ps1` (14/14). Server é Lua puro (restart basta); client
exige rebuild + publish.

## Build do server (`server/`)

```powershell
cmake --preset windows-release
cmake --build --preset windows-release --target canary
```

- Requer MySQL/MariaDB configurado (`schema.sql`, `config.lua` a partir de `config.lua.dist`)
- Preferir o fluxo de presets CMake ao invés de `vcproj/canary.sln` (ver `server/AGENTS.md`)
- `server/config.lua` é gitignored (pode conter senha de banco) — manter `config.lua.dist` atualizado como template

## Outfits customizados (`tools/outfits/`)

Instalados: **80 dos 81** outfits do catálogo do RubinOT (`tools/outfits/rubinot_outfits.json`),
ou seja o catálogo inteiro **menos o King (2506/2505)**, que tem a capa com o "R" deles — a
lista viva é o `OUTFITS` do `add_outfit.py`. São 158 conjuntos de arte (macho e fêmea separados;
só o Brino's Magician usa o mesmo looktype nos dois), 3.548 folhas de sprite e as entradas
correspondentes em `server/data/XML/outfits.xml` e na aba **Exclusive Outfits** da loja (preço
placeholder 870). Detalhes e receita completa em `tools/outfits/README.md`; aqui fica só o mapa
e as armadilhas.

**Faixas de sprite id — não deixe encostar uma na outra** (cada instalador apaga do catalog a
faixa DELE, e só a dele):

| faixa | dono |
|---|---|
| `289.768..499.999` | outfits (`outfits/add_outfit.py`, hoje em 417.471) |
| `500.000..~890 mil` | itens custom (`add_rubinot_items.py`) |
| `900.000..999.999` | auras (`auras/add_aura.py`) |
| `1.000.000..1.999.999` | repintura de item oficial (`repaint_rubinot_item.py`) |
| `2.000.000..2.999.999` | montarias e pegadas (`mounts/add_mount.py`) |
| `3.000.000..3.999.999` | itens oficiais 15.30+ (`add_official_items.py`; objetos em 61.000..61.999) |

As montarias moraram em 400.000 até 2026-08-22 (a leva de 69 outfits passou disso e as folhas
se atropelaram), foram para 1.000.000 e colidiram com a repintura — que é dona de tudo acima de
1 milhão e apagou as folhas delas, sumindo com a arte da Loot Pouch. Daí o teto explícito nas
duas ferramentas.

**Ordem ao reinstalar outfit** — `add_outfit.py` reescreve o appearances a partir do backup dele
e derruba TUDO que os outros anexaram, então depois dele vem a cadeia inteira, nesta ordem:

```powershell
python tools/outfits/add_outfit.py
python tools/mounts/add_mount.py
python tools/auras/add_aura.py
python tools/add_rubinot_items.py --bbox 32256 32000 32511 32511
python tools/walkable_twin.py --id 2187
python tools/repaint_rubinot_item.py --id 23721      # arte da Loot Pouch
python tools/add_official_items.py                   # objetos oficiais 15.30 (Thalassara)
```

Sem isso o boot enche de `Item with id '546xx' … not exists in the appearances.dat`, o gêmeo
andável some e a Loot Pouch volta a ser a gold pouch oficial. Os outros instaladores agora
tiram só o PRÓPRIO blob do arquivo atual (`last_blob.bin`) em vez de reconstruir de um snapshot
— o do `add_mount.py` envelhecia e apagava itens/gêmeo/repintura a cada rodada.

**Id de aura ≠ looktype de outfit:** as auras moram em `3001..3008` no nosso appearances desde
2026-08-22. Antes usavam o próprio id do RubinOT e dois deles (2557 e 2764) são outfits de
verdade — o client ficava com um bloco só e o outfit perdia a camada de cor. O id do
`attachedeffects.xml`/`lookAura` continua 1..8, então mover foi de graça.

Conferência sem abrir o jogo: `tools/e2e/run_outfit_probe.ps1` (thingtype e padrões de cada
looktype pelo próprio client, sem login).

**Duas rotas para a arte, e a do `.exe` é a melhor:**

```powershell
# 1) do cliente deles instalado — EXATA (preferir esta)
python tools/outfits/fetch_rubinot_exe.py "Assassin Fire"
# 2) do renderizador do wiki — não precisa do cliente deles, mas passa por 128->64
python tools/outfits/fetch_rubinot.py "Nome Do Outfit"

# acrescentar {"name": "<slug>", "male": N, "female": M} em OUTFITS no add_outfit.py
# (com a rota do .exe, +"art": {"male": "<slug>_male", "female": "<slug>_female"},
#  que dá arte PRÓPRIA para cada sexo — sem isso os dois looktypes dividem os sprites)
python tools/outfits/add_outfit.py                            # instala TODOS os da lista
# entradas em server/data/XML/outfits.xml, depois publicar (os arquivos são
# bind mounts do compose — basta reiniciar o server):
docker restart otbr-server-1
```

A rota do `.exe` sai **pixel a pixel igual** à do cliente deles (o Citizen extraído bate
0/4096 com o nosso sprite oficial 15.25 — é o que a `calibrate()` confere a cada execução),
enquanto o wiki entrega 128x128 para reduzir: no mesmo quadro deu 543 px opacos e **zero**
semitransparente contra 684 px com **278** semitransparentes de halo da bicúbica. E de
graça vêm os **addons já isolados**, a **pose montada** (z=1) sem o truque do `mount=1651`
e o **número real de fases/durações**. Os custom moram no par DatSpr legado
(`things/rubini/Rubinot.dat` + `Rubinot1..13.spr`), não no `appearances.dat` deles — que
só tem os 1443 oficiais. Formato e armadilhas na docstring do `fetch_rubinot_exe.py`.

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

**O servidor também precisa enxergar o `appearances.dat` novo** (por isso o bind mount): ele
valida looktype contra a própria cópia; sem isso o login loga `An unregistered creature
looktype ... was blocked` e o personagem fica invisível.

## Medir a UI do cliente oficial (`tools/qv4dump.py`)

Quando a pergunta for "como é isso no Tibia oficial?", a resposta sai do binário deles, não de
foto. O cliente oficial **não é protegido** (o do RubinOT tem VMProtect, mas só em ~10% do
código — o `.text` dele também se lê inteiro; receita em `RubinOT-Assets\_tools\LEIA-ME.md`.
O que não se faz é **rodar** o cliente deles: tem driver de anti-cheat). Dois acervos:

- `C:\Users\felip\AppData\Local\Tibia\packages\Tibia\bin\client.exe` — a UI é QML **compilado**
  (unidades `qv4cdata`): 397 unidades, Qt 6.9.3.
- `C:\Users\felip\Desktop\Tibia-Global-UI\` — os 1063 arquivos do `graphics_resources.rcc` já
  extraídos (544 imagens). O `.rcc` **não** tem `.qml` em texto: só o compilado serve.

```powershell
python tools\qv4dump.py <client.exe>                        # resumo das unidades
python tools\qv4dump.py <client.exe> --grep "Height|Margin" # strings que casam
python tools\qv4dump.py <client.exe> --unit StatusBar       # filtra unidades
```

Em script o proveitoso é a API: `load(exe)` devolve as unidades, cada uma com `.strings`,
`.functions()` (nome + bytecode Moth), `.lookups()` (índice → nome resolvido em runtime).

**Receita que funciona:**

1. Achar a unidade pela `.qml` que ela contém (`[s for s in u.strings if s.endswith('.qml')]`).
2. **A lista de imagens da unidade é fechada** — `[s for s in u.strings if '/images/' in s]` diz
   exatamente qual arte aquela tela usa. Foi assim que se descobriu que a barra de status usa
   `backdrop-dark-grey` + `1pixel-down-frame` (moldura de **1 px**, não os 3 px pretos do
   `containerslot` que estavam no nosso) e que o botão de XP Boost dela é o
   `button-storexp-noborder-idle/pressed` (76x14), não o `button-store-storexp-up/down` (78x14),
   que é o da janela da loja.
3. Para uma condição ("quando usa A e quando usa B"), pegar a função `expression for <prop>` e
   ler o bytecode: `2e <idx>` / `2f <idx32>` carrega lookup, `3d <idx>` acessa propriedade, `02`
   retorna; resolver os índices em `lookups()`. Exemplo real, a altura das barras:
   `statusController.dialogStyle === StatusBarController.Large ? healthManaBarLargeHeight :
   healthManaBarSmallHeight` — ou seja, **só o layout `Large` usa a barra grande**; `Default`,
   `Parallel` e `Compact` usam a pequena. E `healthManaBarSmallHeight` é alias de
   `progressBarSmallHeight` (a função dele é um lookup só).

**ARMADILHA — cada componente mora na PRÓPRIA unidade.** A lista de imagens do arquivo da tela
**não** inclui a arte dos componentes que ela instancia. O `StatusBarHealthMana.qml` não cita
botão nenhum de proficiency, e daí se concluiu — errado, e o Felipe desmentiu com um print — que
o quadradinho não existia no oficial. Ele está em `StatusBarProficiencyButton`, unidade
`0x18f22f0`: um `TibiaButton` com `imageSourceUp = /images/icon-proficiencytree-open.png` e um
`TibiaRectangleHighlight` (`rectangle-highlight.png`) com `visible: root.isHighlighted`. Antes de
concluir "não existe", procurar o **nome do componente** nas strings e abrir a unidade dele.

**Os literais numéricos saem, sim** (`--qml`). Foi o que destravou tudo: `python tools/qv4dump.py
<exe> --unit <alvo> --qml` imprime a árvore de objetos com as medidas resolvidas.

O caminho é `offsetToQmlUnit` (cabeçalho +244) → `nObjects`/`offsetToObjects` → cada objeto tem
`nBindings` nos 16 bits altos de +44 e `offsetToBindings` em +48. Cada binding tem 24 B:
`[nomeIdx][flags][valor][string][loc][locValor]`, com o **tipo em `flags >> 16`** (2=número,
3=string com o índice em `[string]`, 7=script, 8=objeto, 9=anexada, 10=grupo). Para número,
`valor` é índice na tabela de constantes (cabeçalho +168).

**A pegadinha era a codificação da constante**: é um `QV4::Value` de 8 B, e o double vem XORado
com `0x7FF5400000000000` (não a `NaNEncodeMask` que se supõe); inteiros pequenos nem são double —
vêm com a tag `0x0003C000` nos 32 bits altos e o valor cru nos 32 baixos. A máscara saiu
resolvendo por valores conhecidos (`hoveredBonusIndex = -1`, margem do `1pixel-down-frame` = 1) e
se confirma sozinha: passa a devolver número redondo em **todas** as constantes de todas as
unidades, e dá `goldCoinId = 3031` — que era justamente o valor que o palpite antigo errava.

`Unit.expr(i)` aproxima uma expressão pelo bytecode (`2e`/`2f` abre termo, `3c`/`3d` acessa
propriedade): `preferredHeight` do quadro de bônus sai como `restingBonusLayout.height +
marginsToContent + topMarginToContent`. **Operadores não são reconstruídos**, então termo com
multiplicação precisa de olhada no bytecode (`14 <constIdx> <reg>` carrega a constante:
`marginUnrelated` é `2 * marginRelated`).

Medidas do `TibiaStyle` que já saíram: `marginRelated 5`, `marginUnrelated 10`, `marginNarrow 2`,
`dialogContentToFrameMargin 12`, `dialogFrameWidith 4` (→ `dialogMarginBorder 16`),
`rewardWallItemSize 66`, `progressBarLargeHeight 20`, `progressBarSmallHeight 14`,
`progressBarSlimHeight 5`, `healthManaBarLargeHeight 27`, `buttonWidthDefault 43`,
`buttonWidthSmall 34`, `buttonWidthBroad 64`, `buttonWidthStoreSmall 26`, `scrollBarWidth 12`,
`tableViewRowHeight 16`, `tableViewRowHeight2Lines 30`, `currencyViewWidthNarrow 26`,
`disabledOverlayOpacity 0.6`.

**Quando o binário não abrir, o screenshot abre.** As cores e o alfa do HUD saem de C++
(`ColorHelper`), não do QML — mas `%LOCALAPPDATA%\Tibia\packages\Tibia\screenshots` tem prints
do jogo, e `conf\clientoptions.json` guarda os valores das opções. Foi assim que se mediu o HUD
dos arcos de vida/mana (receita e números em `tools/healthcircle/make_arcs.py`): eles são **um
círculo só** centrado no personagem, metade esquerda para vida e direita para mana, abertura de
±45°, faixa de 10 px (opção `playerHudArcWidth`), altura = 35% da altura do mapa
(`playerHudArcHeight`) e ponta a 15,5% dessa altura do centro. Cheio entra com ~75% de alfa
(mana é azul puro `#0000FF`, shield é `TibiaStyle.purple1` `#9800C1`, vida cheia mediu `#009000`)
e o vazio é preto a ~30%.

## Versionamento

- Remoto: `origin` = https://github.com/felipeanselmonascimento/TibiaServer.git, branch `main`
- Os `.gitignore` de `client/` e `server/` (herdados dos upstreams) já excluem builds, binários, vcpkg_installed,
  assets baixados (`data/things/*/`, `data/sounds/*/`), mapa `otservbr.otbm` e `config.lua`
- Commits em Conventional Commits (`feat:`, `fix:`, `chore:`...)

## Autopilot (idle: o servidor caca com o personagem) — 2026-09-07

Primeira fatia do "idle diferenciado". `server/data-otservbr-global/scripts/systems/autopilot.lua`
(maquina de estados, tick 400 ms) + `lib/core/autopilot_hunts.lua` GERADO por
`python tools/gen_autopilot_hunts.py` (waypoints = centros de spawn do `otservbr-monster.xml`;
loja lida do `npcConfig.shop`). Exige os 4 binds C++ de `player_functions.cpp`
(`Player:castSpellWords/useItemOnCreature/walkTo/setFightModes`) — **live so' com "Build server
image" + "Deploy server"**. Comandos `!autopilot start|stop|status|list`; o webclient fala pelo
opcode estendido 118 (aba Autopilot do Helper, que manda o preset de cura/shooter junto).
E2E: `tools/webclient/probe_autopilot.sh`. Regras aprendidas: so' vender loot da sessao (nunca item
do jogador), banir alvo cuja vida nao muda em 8 s, saquear corpo adjacente mesmo em combate. NAO
testar com conta God (mana infinita, sem cooldown, monstros ignoram).

**Hunts do TibiaWiki (2026-09-13):** o catalogo do hunt finder passou de 8 para ~250 hunts
(level 15..300) com `python tools/wiki_hunts.py` -> `tools/autopilot_hunts/wiki_hunts.json`
(+ `wiki_report.txt` com o motivo de cada DUP/SKIP), que o `gen_autopilot_hunts.py` anexa
as feitas a mao (`HAND_HUNTS`). Fonte: tabela "Hunting Places" do TibiaWiki (445 hunts, level
por vocacao, `--fetch` baixa pela api.php — WebFetch da' 402 nesse site) + Mapper Coords e
CreatureList de cada pagina (`wiki_catalog.json`, versionado). Cada hunt e' ACHADA no nosso
mapa: janela 64x64 (numpy) com mais spawns dos bichos da wiki a ate' 130 SQMs do "here",
ate' 4 andares contiguos, entrada = componente conexo que alcanca mais spawns (hunt_map.py);
dedupe por 30% de area sobreposta. `hunt_map.area_index` (tools/.cache, gitignored) derrubou
a leitura do .otbm de 18 s para 1,6 s por hunt. No Lua cada hunt vai numa funcao propria
(LuaJIT: 65536 constantes por funcao) e o opcode 118 manda o catalogo PAGINADO
(`hunts|<i>/<n>|...`, 6 KB por pagina); a janela Hunts do webclient tem busca e filtro
"Meu level"/"Todas". Slots de instancia agora quebram em linhas ao chegar em x=65400.
**Instancia = a CAVERNA inteira, nao um retangulo (2026-09-14):** o Felipe viu mapa cortado ao
meio e escada que nao subia. `MapCheck.carve` le' o mapa a 96 SQMs em volta da janela, pega o
componente conexo (escadas incluidas), fica so' com andares ligados nos DOIS sentidos por
escada andavel (buraco e' so' ida; corda/escada de mao o cavebot nao usa) e a instancia vira
o retangulo do componente + 3 (teto 128x128, 6 andares; acima disso recorta e conta `cut`).
Bichos de passagem saem da conta: primeiro os citados no NOME da hunt, depois os que dao
>= 2x o level em experiencia (monster/*.lua), por ultimo todos. O gerador recalcula para
TODA hunt (ate' as feitas a mao) as **escadas mortas** (destino fora da copia) e emite
`deadStairs`; o copiador (`autopilot_instances.lua`) tira o item ou troca o chao-escada por
chao comum. **Conferencia: `python tools/check_autopilot_hunts.py`** — por hunt: spawns
alcancaveis, escadas ok/mortas, rota fechada, recorte, waypoints fora; sai 1 se algo falhar.
