// TibiaServer Launcher — valida o login no login-server e abre o otclient
// já autenticado (o client pula a tela de login via variáveis de ambiente).
#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

use serde_json::{json, Value};
use sha2::{Digest, Sha256};
use std::path::{Path, PathBuf};
use std::process::Command;
use tauri::Emitter;

const DEFAULT_LOGIN_URL: &str = "http://127.0.0.1:8088/login";
const DEFAULT_UPDATE_URL: &str = "http://127.0.0.1:8090";

/// Config opcional gravado ao lado do exe (`launcher.json`) — é como a versão
/// distribuída aos players aponta para produção. Ordem de precedência:
/// env var > launcher.json > padrão local de desenvolvimento.
fn file_config() -> Option<Value> {
    let exe = std::env::current_exe().ok()?;
    let text = std::fs::read_to_string(exe.parent()?.join("launcher.json")).ok()?;
    // editores/PowerShell costumam salvar UTF-8 com BOM — remover antes do parse
    serde_json::from_str(text.trim_start_matches('\u{feff}')).ok()
}

fn config_url(env_key: &str, json_key: &str, default: &str) -> String {
    if let Ok(v) = std::env::var(env_key) {
        return v;
    }
    if let Some(s) = file_config().as_ref().and_then(|c| c.get(json_key)).and_then(Value::as_str) {
        return s.to_string();
    }
    default.to_string()
}

fn login_url() -> String {
    config_url("TIBIASERVER_LOGIN_URL", "login_url", DEFAULT_LOGIN_URL)
}

fn update_url() -> String {
    config_url("TIBIASERVER_UPDATE_URL", "update_url", DEFAULT_UPDATE_URL)
}

/// Nomes do binário do jogo: em produção é `Elysera.bin` (não é .exe de
/// propósito — só o launcher o executa); em desenvolvimento é o otclient.exe
/// recém-compilado.
const CLIENT_BINARIES: [&str; 2] = ["Elysera.bin", "otclient.exe"];

/// Procura o binário do jogo: 1) override por env; 2) subindo os diretórios a
/// partir do executável do launcher (funciona em dev, rodando de
/// launcher/src-tauri/target/..., e em produção com o launcher na raiz).
fn find_client_exe() -> Option<PathBuf> {
    if let Ok(dir) = std::env::var("TIBIASERVER_CLIENT_DIR") {
        for name in CLIENT_BINARIES {
            let p = PathBuf::from(&dir).join(name);
            if p.exists() {
                return Some(p);
            }
        }
    }

    let exe = std::env::current_exe().ok()?;
    let mut dir = exe.parent()?.to_path_buf();
    loop {
        for name in CLIENT_BINARIES {
            let candidate = dir.join("client").join(name);
            if candidate.exists() {
                return Some(candidate);
            }
        }
        match dir.parent() {
            Some(parent) => dir = parent.to_path_buf(),
            None => return None,
        }
    }
}

// ------------------------------------------------------------------ updater

#[derive(serde::Deserialize, Clone)]
struct ManifestFile {
    path: String,
    size: u64,
    sha256: String,
}

#[derive(serde::Deserialize)]
struct Manifest {
    files: Vec<ManifestFile>,
}

/// Pasta onde o client vive (e é atualizado): 1) override por env — usada
/// mesmo vazia, é a primeira instalação; 2) o client existente achado pelo
/// find_client_exe; 3) ./client ao lado do launcher.
fn client_root() -> PathBuf {
    if let Ok(dir) = std::env::var("TIBIASERVER_CLIENT_DIR") {
        return PathBuf::from(dir);
    }
    if let Some(exe) = find_client_exe() {
        if let Some(dir) = exe.parent() {
            return dir.to_path_buf();
        }
    }
    std::env::current_exe()
        .ok()
        .and_then(|e| e.parent().map(|p| p.join("client")))
        .unwrap_or_else(|| PathBuf::from("client"))
}

fn sha256_hex(path: &Path) -> Option<String> {
    let mut f = std::fs::File::open(path).ok()?;
    let mut hasher = Sha256::new();
    std::io::copy(&mut f, &mut hasher).ok()?;
    Some(hasher.finalize().iter().map(|b| format!("{b:02x}")).collect())
}

/// Percent-encoda um caminho do manifest para a URL: mantém '/', encoda o
/// resto do que não é unreserved (RFC 3986) — cobre '#', '?', '%', espaço…
fn encode_path(rel: &str) -> String {
    rel.bytes()
        .map(|b| match b {
            b'A'..=b'Z' | b'a'..=b'z' | b'0'..=b'9' | b'-' | b'.' | b'_' | b'~' | b'/' => {
                (b as char).to_string()
            }
            _ => format!("%{b:02X}"),
        })
        .collect()
}

/// O manifest só pode conter caminhos relativos simples — qualquer coisa com
/// `..`, raiz absoluta ou letra de drive é recusada.
fn safe_join(root: &Path, rel: &str) -> Result<PathBuf, String> {
    let suspicious = Path::new(rel).is_absolute()
        || rel.contains("..")
        || rel.contains(':')
        || rel.starts_with(['/', '\\']);
    if suspicious {
        return Err(format!("Caminho suspeito no manifest: {rel}"));
    }
    Ok(root.join(rel))
}

/// Compara os arquivos locais com o manifest e baixa o que mudou. `notify`
/// recebe o progresso (fases "check" e "download"). Devolve quantos arquivos
/// foram atualizados.
async fn run_update(
    root: &Path,
    base: &str,
    notify: &(dyn Fn(Value) + Send + Sync),
) -> Result<u32, String> {
    // Checkout de desenvolvimento NUNCA é atualizado: o prune apagaria src/,
    // cmake/, docs/ e tudo mais que não faz parte do pacote do jogo (já
    // aconteceu — 588 arquivos do repo deletados). Pasta de player não tem
    // fontes; se tem, é o repo, e o updater não pode tocar nela.
    if root.join("CMakeLists.txt").exists() || root.join("src").is_dir() {
        notify(json!({ "phase": "skip", "reason": "dev-checkout" }));
        return Ok(0);
    }

    let http = reqwest::Client::new();
    let manifest: Manifest = http
        .get(format!("{base}/manifest.json"))
        .send()
        .await
        .map_err(|e| format!("Servidor de updates inacessível: {e}"))?
        .error_for_status()
        .map_err(|e| format!("Servidor de updates respondeu erro: {e}"))?
        .json()
        .await
        .map_err(|e| format!("manifest.json inválido: {e}"))?;

    // fase 1: conferir o que precisa ser baixado (tamanho e depois hash)
    let total = manifest.files.len();
    let mut pending: Vec<&ManifestFile> = Vec::new();
    for (i, mf) in manifest.files.iter().enumerate() {
        let local = safe_join(root, &mf.path)?;
        let same_size = local.metadata().map(|m| m.len() == mf.size).unwrap_or(false);
        let up_to_date = same_size && sha256_hex(&local).as_deref() == Some(mf.sha256.as_str());
        if !up_to_date {
            pending.push(mf);
        }
        if (i + 1) % 500 == 0 || i + 1 == total {
            notify(json!({ "phase": "check", "done": i + 1, "total": total }));
        }
    }

    // fase 2: baixar em paralelo (8 conexões — milhares de arquivos pequenos
    // pagam latência por requisição; sequencial passava mais tempo esperando
    // ida-e-volta do que baixando). Progresso agregado por BYTES do total.
    let progress = DownloadProgress {
        notify,
        files_total: pending.len(),
        bytes_total: pending.iter().map(|f| f.size).sum(),
        bytes_done: std::sync::atomic::AtomicU64::new(0),
        files_done: std::sync::atomic::AtomicU64::new(0),
        last_emit: std::sync::Mutex::new(std::time::Instant::now()),
    };
    let files_total = progress.files_total;
    progress.emit(true);

    use futures_util::StreamExt;
    let pending_owned: Vec<ManifestFile> = pending.iter().map(|f| (*f).clone()).collect();
    let results: Vec<Result<(), String>> = futures_util::stream::iter(pending_owned.into_iter().map(|mf| {
        let http = &http;
        let progress = &progress;
        async move {
            let local = safe_join(root, &mf.path)?;
            if let Some(dir) = local.parent() {
                std::fs::create_dir_all(dir).map_err(|e| format!("Criando {}: {e}", dir.display()))?;
            }

            let mut resp = http
                .get(format!("{base}/{}", encode_path(&mf.path)))
                .send()
                .await
                .and_then(|r| r.error_for_status())
                .map_err(|e| format!("Baixando {}: {e}", mf.path))?;

            // sufixo ANEXADO (nao trocar a extensao: "a.png" e "a.otfont"
            // colidiriam no mesmo tmp e os downloads paralelos se atropelam)
            let tmp = local.with_file_name(format!(
                "{}.tibiaserver-tmp",
                local.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default()
            ));
            let mut out = std::fs::File::create(&tmp).map_err(|e| format!("Criando {}: {e}", tmp.display()))?;
            let mut hasher = Sha256::new();
            while let Some(chunk) = resp.chunk().await.map_err(|e| format!("Baixando {}: {e}", mf.path))? {
                std::io::Write::write_all(&mut out, &chunk).map_err(|e| format!("Gravando {}: {e}", mf.path))?;
                hasher.update(&chunk);
                progress.bytes_done.fetch_add(chunk.len() as u64, std::sync::atomic::Ordering::Relaxed);
                progress.emit(false);
            }
            drop(out);

            let got: String = hasher.finalize().iter().map(|b| format!("{b:02x}")).collect();
            if got != mf.sha256 {
                let _ = std::fs::remove_file(&tmp);
                return Err(format!("Hash inválido em {} — tente de novo.", mf.path));
            }
            if local.exists() {
                std::fs::remove_file(&local)
                    .map_err(|e| format!("Substituindo {} (o jogo está aberto?): {e}", mf.path))?;
            }
            std::fs::rename(&tmp, &local).map_err(|e| format!("Instalando {}: {e}", mf.path))?;

            progress.files_done.fetch_add(1, std::sync::atomic::Ordering::Relaxed);
            progress.emit(false);
            Ok(())
        }
    }))
    .buffer_unordered(8)
    .collect()
    .await;

    progress.emit(true);
    for r in results {
        r?;
    }

    prune_unknown_files(root, &manifest);
    Ok(files_total as u32)
}

/// Remove da pasta do jogo tudo que não está no manifest. Sem isso, arquivos de
/// versões antigas ficam para trás — inclusive um binário anterior que rodaria
/// fora do launcher. Logs e temporários são preservados.
fn prune_unknown_files(root: &Path, manifest: &Manifest) {
    let known: std::collections::HashSet<PathBuf> = manifest
        .files
        .iter()
        .filter_map(|f| safe_join(root, &f.path).ok())
        .collect();

    fn walk(dir: &Path, known: &std::collections::HashSet<PathBuf>) {
        let Ok(entries) = std::fs::read_dir(dir) else { return };
        for entry in entries.flatten() {
            let path = entry.path();
            if path.is_dir() {
                walk(&path, known);
                // diretório que ficou vazio some junto
                let _ = std::fs::remove_dir(&path);
            } else {
                let name = path.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
                let keep_anyway = name.ends_with(".log")
                    || name.ends_with(".tibiaserver-tmp")
                    || name == "manifest.json"
                    || name == "launcher.json";
                if !keep_anyway && !known.contains(&path) {
                    let _ = std::fs::remove_file(&path);
                }
            }
        }
    }
    walk(root, &known);
}

/// Progresso agregado do download paralelo, com eventos limitados a ~10/s.
struct DownloadProgress<'a> {
    notify: &'a (dyn Fn(Value) + Send + Sync),
    files_total: usize,
    bytes_total: u64,
    bytes_done: std::sync::atomic::AtomicU64,
    files_done: std::sync::atomic::AtomicU64,
    last_emit: std::sync::Mutex<std::time::Instant>,
}

impl DownloadProgress<'_> {
    fn emit(&self, force: bool) {
        let mut last = self.last_emit.lock().unwrap();
        if force || last.elapsed().as_millis() >= 100 {
            *last = std::time::Instant::now();
            (self.notify)(json!({
                "phase": "download",
                "files_done": self.files_done.load(std::sync::atomic::Ordering::Relaxed),
                "files_total": self.files_total,
                "bytes_done": self.bytes_done.load(std::sync::atomic::Ordering::Relaxed),
                "bytes_total": self.bytes_total,
            }));
        }
    }
}

/// Roda a atualização do client, emitindo progresso para a UI no evento
/// "update-progress". Devolve quantos arquivos foram atualizados.
#[tauri::command]
async fn update_client(app: tauri::AppHandle) -> Result<u32, String> {
    let root = client_root();
    std::fs::create_dir_all(&root).map_err(|e| format!("Criando {}: {e}", root.display()))?;
    run_update(&root, &update_url(), &move |v| {
        let _ = app.emit("update-progress", v);
    })
    .await
}

async fn fetch_login(email: &str, password: &str) -> Result<Value, String> {
    let http = reqwest::Client::new();
    let resp = http
        .post(login_url())
        .json(&json!({ "type": "login", "email": email, "password": password }))
        .send()
        .await
        .map_err(|e| format!("Não foi possível conectar ao servidor de login: {e}"))?;

    let body: Value = resp
        .json()
        .await
        .map_err(|e| format!("Resposta inválida do servidor de login: {e}"))?;

    if let Some(msg) = body.get("errorMessage").and_then(Value::as_str) {
        return Err(msg.to_string());
    }
    if body.get("playdata").is_none() {
        return Err("Resposta inesperada do servidor de login.".into());
    }
    Ok(body)
}

/// Valida a conta e devolve o playdata (mundos + personagens) para o launcher.
#[tauri::command]
async fn login(email: String, password: String) -> Result<Value, String> {
    if email.trim().is_empty() || password.is_empty() {
        return Err("Preencha email e senha.".into());
    }
    let body = fetch_login(&email, &password).await?;
    Ok(body["playdata"].clone())
}

/// Abre um link do site no navegador padrão (só https, por segurança).
#[tauri::command]
fn open_url(url: String) -> Result<(), String> {
    if !url.starts_with("https://") {
        return Err("URL inválida.".into());
    }
    Command::new("rundll32")
        .args(["url.dll,FileProtocolHandler", &url])
        .spawn()
        .map_err(|e| format!("Falha ao abrir o navegador: {e}"))?;
    Ok(())
}

/// Abre o client direto no jogo com o personagem escolhido.
#[tauri::command]
async fn play(email: String, password: String, character: String) -> Result<(), String> {
    if character.trim().is_empty() {
        return Err("Escolha um personagem.".into());
    }

    let exe = find_client_exe()
        .ok_or("Arquivos do jogo não encontrados — reabra o launcher para baixá-los.")?;
    let workdir = exe.parent().ok_or("Caminho do client inválido.")?.to_path_buf();

    let mut cmd = Command::new(&exe);
    cmd.current_dir(workdir)
        .env("TIBIASERVER_EMAIL", &email)
        .env("TIBIASERVER_PASSWORD", &password)
        .env("TIBIASERVER_CHARACTER", &character)
        .env("TIBIASERVER_LOGIN_URL", login_url());

    // the client uses this to reopen the launcher after a logout
    if let Ok(launcher) = std::env::current_exe() {
        cmd.env("TIBIASERVER_LAUNCHER_PATH", launcher);
    }

    cmd.spawn()
        .map_err(|e| format!("Falha ao abrir o client: {e}"))?;

    Ok(())
}

/// Credenciais herdadas quando o launcher é reaberto pelo client após um
/// logout — permitem pular a tela de login e ir direto aos personagens.
#[tauri::command]
fn initial_credentials() -> Option<(String, String)> {
    let email = std::env::var("TIBIASERVER_EMAIL").ok()?;
    let password = std::env::var("TIBIASERVER_PASSWORD").ok()?;
    if email.is_empty() {
        return None;
    }
    Some((email, password))
}

#[tauri::command]
fn quit(app: tauri::AppHandle) {
    app.exit(0);
}

fn main() {
    // Modo headless (testes e CI): atualiza o client e sai, sem abrir janela.
    if std::env::args().any(|a| a == "--update-only") {
        let root = client_root();
        std::fs::create_dir_all(&root).expect("criando a pasta do client");
        let printed = std::sync::atomic::AtomicU64::new(0);
        let result = tauri::async_runtime::block_on(run_update(&root, &update_url(), &move |v| {
            if v["phase"] == "download" {
                let mb = v["bytes_done"].as_u64().unwrap_or(0) / 10_000_000;
                if mb > printed.swap(mb, std::sync::atomic::Ordering::Relaxed) {
                    println!(
                        "{}/{} arquivos — {:.1}/{:.1} MB",
                        v["files_done"], v["files_total"],
                        v["bytes_done"].as_u64().unwrap_or(0) as f64 / 1e6,
                        v["bytes_total"].as_u64().unwrap_or(0) as f64 / 1e6
                    );
                }
            }
        }));
        match result {
            Ok(n) => println!("ok: {n} arquivo(s) atualizado(s) em {}", root.display()),
            Err(e) => {
                eprintln!("erro: {e}");
                std::process::exit(1);
            }
        }
        return;
    }

    tauri::Builder::default()
        .invoke_handler(tauri::generate_handler![
            login,
            play,
            quit,
            initial_credentials,
            update_client,
            open_url
        ])
        .run(tauri::generate_context!())
        .expect("erro ao iniciar o launcher");
}
