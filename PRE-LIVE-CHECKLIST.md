# Checklist de segurança — resolver ANTES de ir pro live

Itens levantados em 2026-08-02 durante o desenvolvimento do launcher. Nada disso bloqueia o
desenvolvimento local, mas **tudo aqui é obrigatório antes de abrir o servidor ao público**.

## 1. HTTPS no login
- Hoje o launcher e o client falam com o login-server em `http://127.0.0.1:8088` (texto puro)
- Em produção, colocar TLS na frente do login-server (nginx/caddy como proxy reverso com certificado)
- Atualizar a URL no launcher (`TIBIASERVER_LOGIN_URL` / `DEFAULT_LOGIN_URL` em `launcher/src-tauri/src/main.rs`)
  e no client (`Servers_init` em `client/init.lua`) para `https://...`

## 2. Remover/trocar contas padrão do banco
- [ ] `god` / senha `god` (conta God, type 6) — trocar senha forte ou remover
- [ ] `test1` até `test15` (contas de teste)
- [ ] `dawn` (conta de teste)
- [ ] `myaacadmin` — trocar a senha do painel MyAAC
- [ ] Revisar `schema.sql` / seeds para não recriar essas contas no deploy

## 3. Token de sessão em vez de senha (melhoria)
- Hoje o launcher passa email+senha para o client via variáveis de ambiente do processo
  (`TIBIASERVER_EMAIL`/`TIBIASERVER_PASSWORD`) — legível por processos do mesmo usuário
- Ideal: login-server emitir token de uso único; launcher passa só o token; client troca por sessão
- Exige mudança no login-server e no protocolo — planejar com calma

## 4. CSP do launcher
- `launcher/src-tauri/tauri.conf.json` está com `"csp": null`
- Ao adicionar conteúdo remoto (notícias do site, imagens), configurar CSP restritiva

## 5. Exposição de rede / deploy
- docker-compose atual publica 7171-7175, 8088, 8081, 9090 em `0.0.0.0` (ok para dev)
- Produção: firewall, expor só o necessário, rate limiting no login (o login-server já tem 2/5),
  fail2ban ou equivalente, backups automáticos do MariaDB
- Trocar TODAS as senhas padrão do stack docker (root do MariaDB, etc.)
- Gerar `key.pem` próprio (não usar a chave RSA padrão da comunidade OT)

## 6. Client/assets
- Revisar `client/init.lua` antes de distribuir: URLs de produção, remover entradas de dev
- Assinar o `otclient.exe` e o launcher (code signing) para evitar alertas do Windows/antivírus
