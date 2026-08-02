// TibiaServer Launcher — valida o login no login-server e abre o otclient
// já autenticado (o client pula a tela de login via variáveis de ambiente).
#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

use serde_json::{json, Value};
use std::path::PathBuf;
use std::process::Command;

const DEFAULT_LOGIN_URL: &str = "http://127.0.0.1:8088/login";

fn login_url() -> String {
    std::env::var("TIBIASERVER_LOGIN_URL").unwrap_or_else(|_| DEFAULT_LOGIN_URL.to_string())
}

/// Procura o otclient.exe: 1) override por env; 2) subindo os diretórios a
/// partir do executável do launcher (funciona em dev, rodando de
/// launcher/src-tauri/target/..., e em produção com o launcher na raiz).
fn find_client_exe() -> Option<PathBuf> {
    if let Ok(dir) = std::env::var("TIBIASERVER_CLIENT_DIR") {
        let p = PathBuf::from(dir).join("otclient.exe");
        if p.exists() {
            return Some(p);
        }
    }

    let exe = std::env::current_exe().ok()?;
    let mut dir = exe.parent()?.to_path_buf();
    loop {
        let candidate = dir.join("client").join("otclient.exe");
        if candidate.exists() {
            return Some(candidate);
        }
        match dir.parent() {
            Some(parent) => dir = parent.to_path_buf(),
            None => return None,
        }
    }
}

#[tauri::command]
async fn login_and_play(email: String, password: String) -> Result<String, String> {
    if email.trim().is_empty() || password.is_empty() {
        return Err("Preencha email e senha.".into());
    }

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

    let exe = find_client_exe()
        .ok_or("client/otclient.exe não encontrado — compile o client primeiro.")?;
    let workdir = exe.parent().ok_or("Caminho do client inválido.")?.to_path_buf();

    Command::new(&exe)
        .current_dir(workdir)
        .env("TIBIASERVER_EMAIL", &email)
        .env("TIBIASERVER_PASSWORD", &password)
        .spawn()
        .map_err(|e| format!("Falha ao abrir o client: {e}"))?;

    Ok("ok".into())
}

#[tauri::command]
fn quit(app: tauri::AppHandle) {
    app.exit(0);
}

fn main() {
    tauri::Builder::default()
        .invoke_handler(tauri::generate_handler![login_and_play, quit])
        .run(tauri::generate_context!())
        .expect("erro ao iniciar o launcher");
}
