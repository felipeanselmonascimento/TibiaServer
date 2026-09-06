#!/usr/bin/env python3
"""Build do client web (Emscripten) de ponta a ponta, pelo container de dev.

    python tools/web/build_web.py            # sync + build incremental + deploy
    python tools/web/build_web.py --relink   # forca relink (mudou so' Lua/data/mods)
    python tools/web/build_web.py --things   # (re)gera o pacote things.data (546 MB -> 350 MB)
    python tools/web/build_web.py --serve    # depois do deploy, sobe o serve_web.py

Passos:
  1. garante a imagem `otclient-web-dev` (client/Dockerfile.browser.dev) e o container
     `otclient-web-dev` (fonte por bind mount em /src, build dir num volume nomeado);
  2. /opt/webdev/sync.sh  — rsync /src -> /workspace + browser/lua-overrides por cima;
  3. /opt/webdev/build.sh — cmake (1a vez) + ninja otclient. Com --relink apaga
     bin/otclient.html e .data antes, porque o ninja NAO sabe que o .data depende de
     data/ modules/ mods/;
  4. --things: file_packager dos assets 15.25 num pacote separado (fica fora do
     --preload-file do CMake de proposito — veja Dockerfile.browser.dockerignore);
  5. copia bin/otclient.{html,js,wasm,data} (+ things.*) para client/build-emscripten-web/
     e gera dev.html (autostart quando o runtime inicializa + things.js antes do
     otclient.js + sem o onAbort que o ASSERTIONS rejeita).

Armadilha do Git Bash: docker exec com caminho /opt/... vira C:/Program Files/Git/opt
sem MSYS_NO_PATHCONV=1 — aqui a chamada e' pelo subprocess, sem shell, entao nao sofre.
"""
import argparse
import re
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CLIENT = ROOT / "client"
IMAGE = "otclient-web-dev"
CONTAINER = "otclient-web-dev"
VOLUME = "otclient-web-build"
BIN = "/workspace/build-emscripten/bin"
OUT = CLIENT / "build-emscripten-web"
THINGS_VERSION = "1525"


def run(cmd, check=True, capture=False):
    print("$", " ".join(cmd), flush=True)
    return subprocess.run(cmd, check=check, text=True, capture_output=capture)


def dexec(*args, check=True, capture=False):
    return run(["docker", "exec", CONTAINER, *args], check=check, capture=capture)


def ensure_container():
    have = run(["docker", "images", "-q", IMAGE], capture=True).stdout.strip()
    if not have:
        run(["docker", "build", "-t", IMAGE, "-f", "Dockerfile.browser.dev", "."], check=True)
    state = run(["docker", "inspect", "-f", "{{.State.Running}}", CONTAINER], check=False, capture=True)
    if state.returncode != 0:
        run(["docker", "run", "-d", "--name", CONTAINER,
             "-v", f"{CLIENT.as_posix()}:/src:ro", "-v", f"{VOLUME}:/workspace/build-emscripten",
             IMAGE, "sleep", "infinity"])
    elif state.stdout.strip() != "true":
        run(["docker", "start", CONTAINER])


def make_icons():
    """icon-192/512.png a partir do brasao (tools/branding/elysera_crest.png), fundo preto."""
    try:
        from PIL import Image
    except ImportError:
        print("aviso: PIL ausente, sem icones do PWA")
        return
    crest = Image.open(ROOT / "tools/branding/elysera_crest.png").convert("RGBA")
    for size in (192, 512):
        bg = Image.new("RGBA", (size, size), (0, 0, 0, 255))
        pad = size // 10
        c = crest.copy()
        c.thumbnail((size - 2 * pad, size - 2 * pad))
        bg.alpha_composite(c, ((size - c.width) // 2, (size - c.height) // 2))
        bg.convert("RGB").save(OUT / f"icon-{size}.png")


# O loader do file_packager (--use-preload-cache) aceita o pacote guardado no
# IndexedDB so' pelo uuid: um blob gravado pela metade (iOS matou a aba no
# "Gravando no cache", 2026-09-06 03:20) passa por valido e o primeiro arquivo
# lido vira lixo ("OTML error in gamelib.otmod: indentation with tabs"). Confere
# o tamanho contra o remote_package_size e, se nao bater, baixa de novo.
CACHE_CHECK_RE = re.compile(
    r"if\s*\(useCached\)\s*\{\s*await processPackageData\(await fetchCachedPackage\(db,\s*PACKAGE_PATH\s*\+\s*PACKAGE_NAME,\s*pkgMetadata\)\);?\s*\}\s*else\s*\{")
CACHE_CHECK_JS = (
    'if(useCached){var cachedPkg=await fetchCachedPackage(db,PACKAGE_PATH+PACKAGE_NAME,pkgMetadata);'
    'if(cachedPkg&&cachedPkg.byteLength===REMOTE_PACKAGE_SIZE){await processPackageData(cachedPkg)}'
    'else{console.warn("preload cache: "+PACKAGE_NAME+" com "+(cachedPkg&&cachedPkg.byteLength)+" bytes, esperado "+REMOTE_PACKAGE_SIZE+" - baixando de novo");useCached=false}}'
    'if(!useCached){')


def patch_preload_cache_check(path):
    js = path.read_text(encoding="utf-8")
    if "cachedPkg.byteLength===REMOTE_PACKAGE_SIZE" in js:
        return
    js2, n = CACHE_CHECK_RE.subn(CACHE_CHECK_JS, js, count=1)
    if n != 1:
        sys.exit(f"{path.name}: loader do file_packager mudou, ponto do cache check nao encontrado")
    path.write_text(js2, encoding="utf-8", newline="\n")


def make_dev_html():
    html = (OUT / "otclient.html").read_text(encoding="utf-8")
    anchor = 'document.getElementById("start").style.display="block"'
    if anchor not in html:
        sys.exit("otclient.html mudou: ancora do botao Start nao encontrada")
    autostart = (',window.__started||(window.__started=1,(function w(){'
                 '(typeof runtimeInitialized!=="undefined"&&runtimeInitialized)?startGame():setTimeout(w,100)})())')
    dev = html.replace(anchor, anchor + autostart, 1)
    script = "<script async src=otclient.js>"
    if script not in dev:
        sys.exit("otclient.html mudou: tag do otclient.js nao encontrada")
    dev = dev.replace(script, "<script src=loading.js></script><script src=webinput.js></script><script src=assets.js></script><script src=things.js></script>" + script, 1)
    dev = dev.replace("onAbort:", "onAbort_ignored:")
    # URLs de login/updates/gauth = a origem da pagina (serve_web.py e o Caddy fazem
    # reverse proxy em /login, /updates/, /gauth/) — o init.lua le essas envs, e o
    # emscripten expoe getenv() pelo objeto ENV preenchido no preRun.
    env_prerun = ('function(){ENV.TIBIASERVER_LOGIN_URL=location.origin+"/login";'
                  'ENV.TIBIASERVER_UPDATE_URL=location.origin+"/updates";'
                  'ENV.TIBIASERVER_GAUTH_URL=location.origin+"/gauth";'
                  'ENV.TIBIASERVER_THINGS_URL=location.origin+"/things/1525";'
                  # ?mobile / ?mobile=0 forca o modo mobile (teste no PC); ?autologin=email:senha
                  # so' automatiza o que o usuario digitaria (sonda web-only, browser/lua-overrides)
                  'var q=new URLSearchParams(location.search);'
                  'if(q.has("mobile"))ENV.TIBIASERVER_MOBILE=(q.get("mobile")==="0")?"0":"1";'
                  'if(q.get("autologin"))ENV.TIBIASERVER_AUTOLOGIN=q.get("autologin");'
                  'if(q.has("dump"))ENV.TIBIASERVER_AUTOLOGIN_DUMP="1";'
                  'if(q.get("dumpat"))ENV.TIBIASERVER_AUTOLOGIN_DUMPAT=q.get("dumpat");'
                  'if(q.get("lua"))ENV.TIBIASERVER_AUTOLOGIN_LUA=q.get("lua");'
                  # ?open=modulo.funcao[,modulo.funcao]: a sonda chama ao entrar em jogo
                  'if(q.get("open"))ENV.TIBIASERVER_AUTOLOGIN_OPEN=q.get("open");'
                  # ?stats: fps/ping/densidade a cada 2 s no log (ver no ?console do celular)
                  'if(q.has("stats"))ENV.TIBIASERVER_WEB_STATS="1";'
                  'if(q.has("joydbg"))ENV.TIBIASERVER_JOYDBG="1";'
                  'if(q.has("stay"))ENV.TIBIASERVER_AUTOLOGIN_STAY="1"},')
    if "preRun:[" not in dev:
        sys.exit("otclient.html mudou: preRun nao encontrado")
    dev = dev.replace("preRun:[", "preRun:[" + env_prerun, 1)
    # PWA: "Adicionar a Tela de Inicio" abre em tela cheia (sem barras do Safari);
    # o manifest pede paisagem (Android respeita; iOS ignora orientation, mas o
    # standalone ja tira as barras). Icones gerados do brasao (tools/branding).
    pwa = ('<link rel="manifest" href="manifest.webmanifest">'
           '<meta name="apple-mobile-web-app-capable" content="yes">'
           '<meta name="mobile-web-app-capable" content="yes">'
           '<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">'
           '<meta name="apple-mobile-web-app-title" content="Elysera">'
           '<link rel="apple-touch-icon" href="icon-192.png">'
           '<meta name="theme-color" content="#000000">')
    dev = dev.replace("<title>", pwa + "<title>", 1)
    (OUT / "dev.html").write_text(dev, encoding="utf-8", newline="\n")
    # a pagina normal (botao Start) tambem precisa dos things e das URLs
    plain = html.replace(script, "<script src=loading.js></script><script src=webinput.js></script><script src=assets.js></script><script src=things.js></script>" + script, 1).replace("onAbort:", "onAbort_ignored:")
    plain = plain.replace("preRun:[", "preRun:[" + env_prerun, 1)
    plain = plain.replace("<title>", pwa + "<title>", 1)
    (OUT / "manifest.webmanifest").write_text(
        '{"name":"Elysera","short_name":"Elysera","start_url":"dev.html","scope":"./","display":"fullscreen",'
        '"orientation":"landscape","background_color":"#000000","theme_color":"#000000",'
        '"icons":[{"src":"icon-192.png","sizes":"192x192","type":"image/png"},'
        '{"src":"icon-512.png","sizes":"512x512","type":"image/png"}]}', encoding="utf-8")
    make_icons()
    (OUT / "otclient.html").write_text(plain, encoding="utf-8", newline="\n")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--relink", action="store_true", help="apaga bin/otclient.html e .data antes (mudou Lua/data/mods)")
    ap.add_argument("--things", action="store_true", help="(re)gera things.data/things.js")
    ap.add_argument("--assets", action="store_true", help="(re)gera assets.data/assets.js (data/images + data/fonts)")
    ap.add_argument("--serve", action="store_true", help="sobe tools/web/serve_web.py no fim")
    ap.add_argument("--no-build", action="store_true", help="so' deploy do que ja esta no container")
    args = ap.parse_args()

    os.chdir(CLIENT)
    ensure_container()

    if not args.no_build:
        dexec("/opt/webdev/sync.sh")
        if args.relink:
            dexec("rm", "-f", f"{BIN}/otclient.html", f"{BIN}/otclient.data")
        dexec("/opt/webdev/build.sh")

    if args.things:
        dexec("bash", "-lc",
              f"source /opt/emsdk/emsdk_env.sh >/dev/null 2>&1; cd {BIN} && "
              f"python3 /opt/emsdk/upstream/emscripten/tools/file_packager.py things.data "
              f"--preload /src/data/things/{THINGS_VERSION}@/data/things/{THINGS_VERSION} "
              # folhas .lzma, hdmap.bin, minimap etc. ficam FORA: o client busca sob demanda
              # de /things/1525/ (ensureLazyThingsFile no resourcemanager.cpp)
              f"--exclude '*.lzma' '*hdmap.bin' '*.bak-flag' '*.jpg' "
              f"--js-output=things.js --use-preload-cache --no-node")

    if args.assets:
        # imagens + fontes (75 MB) num pacote proprio: sai do otclient.data (que fica
        # com Lua/OTUI/styles, ~10 MB, e muda a cada deploy) e so' rebaixa quando a arte muda
        dexec("bash", "-lc",
              f"source /opt/emsdk/emsdk_env.sh >/dev/null 2>&1; cd {BIN} && "
              f"python3 /opt/emsdk/upstream/emscripten/tools/file_packager.py assets.data "
              f"--preload /src/data/images@/data/images --preload /src/data/fonts@/data/fonts "
              f"--js-output=assets.js --use-preload-cache --no-node")

    OUT.mkdir(exist_ok=True)
    files = ["otclient.html", "otclient.js", "otclient.wasm", "otclient.data"]
    if args.things or not (OUT / "things.data").exists():
        files += ["things.data", "things.js"]
    if args.assets or not (OUT / "assets.data").exists():
        files += ["assets.data", "assets.js"]
    for f in files:
        run(["docker", "cp", f"{CONTAINER}:{BIN}/{f}", str(OUT / f)])
    for f in ("otclient.js", "assets.js", "things.js"):
        if (OUT / f).exists():
            patch_preload_cache_check(OUT / f)
    # teclado do celular: <input> real sobre o campo focado (tools/web/webinput.js)
    (OUT / "webinput.js").write_bytes((ROOT / "tools/web/webinput.js").read_bytes())
    # tela de carregamento (brasao + barra) e o brasao com fundo transparente
    (OUT / "loading.js").write_bytes((ROOT / "tools/web/loading.js").read_bytes())
    (OUT / "logo.png").write_bytes((ROOT / "tools/branding/elysera_crest.png").read_bytes())
    make_dev_html()
    print(f"\nok: {OUT}")
    print("  dev.html      = autostart (abre direto na tela de login)")
    print("  otclient.html = botao Start")

    if args.serve:
        os.execv(sys.executable, [sys.executable, str(ROOT / "tools/web/serve_web.py"), "--root", str(OUT)])


if __name__ == "__main__":
    main()
