# E2E do reset de senha via gauth (/webservices/gauth/recover).
#
# Requisitos: stack docker local no ar com o gauth em modo dev fake:
#   cd server/docker
#   $env:GAUTH_DEV_FAKE_EMAIL='@test3'; docker compose up -d gauth
# (depois do teste, recriar o gauth SEM a env para desligar o fake)
#
# O probe nao precisa de client nem de navegador: o fluxo e' HTTP puro.
# Cobre: formulario emitido, senha curta rejeitada, confirmacao divergente
# rejeitada, troca efetiva (sha1 confere no banco), sessoes/gtokens da conta
# derrubados e o token de uso unico morto no replay. A senha original da conta
# e' restaurada no final.
#
# Uso:  powershell -File tools\e2e\run_gauth_recover_probe.ps1

param(
    [string]$GauthUrl = 'http://127.0.0.1:8093',
    [string]$Email = '@test3',
    [string]$DbContainer = 'otbr-db-1'
)

$ErrorActionPreference = 'Stop'
$results = @()

function Add-Result([string]$name, [bool]$ok, [string]$detail = '') {
    $script:results += [pscustomobject]@{ name = $name; ok = $ok; detail = $detail }
    $mark = if ($ok) { 'ok  ' } else { 'FAIL' }
    Write-Host ("  [{0}] {1} {2}" -f $mark, $name, $detail)
}

function Invoke-Db([string]$sql) {
    $out = docker exec $DbContainer mariadb -ucanary -pcanary canary -N -e $sql
    if ($LASTEXITCODE -ne 0) { throw "mariadb falhou: $sql" }
    if ($null -eq $out) { return '' }
    return ($out | Out-String).Trim()
}

function Get-Sha1Hex([string]$text) {
    $sha1 = [System.Security.Cryptography.SHA1]::Create()
    try {
        $bytes = $sha1.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($text))
        return (($bytes | ForEach-Object { $_.ToString('x2') }) -join '')
    } finally { $sha1.Dispose() }
}

# POST que nao explode em 4xx/5xx: devolve status + corpo
function Invoke-RecoverSet([hashtable]$form) {
    try {
        $resp = Invoke-WebRequest -UseBasicParsing -Method Post `
            -Uri "$GauthUrl/webservices/gauth/recover/set" -Body $form
        return @{ status = [int]$resp.StatusCode; body = $resp.Content }
    } catch [System.Net.WebException] {
        $r = $_.Exception.Response
        if ($null -eq $r) { throw }
        $reader = New-Object System.IO.StreamReader($r.GetResponseStream())
        return @{ status = [int]$r.StatusCode; body = $reader.ReadToEnd() }
    }
}

$accountId = Invoke-Db "SELECT id FROM accounts WHERE email='$Email' ORDER BY id LIMIT 1;"
if (-not $accountId) { Write-Error "conta com email $Email nao existe no banco" }
$originalHash = Invoke-Db "SELECT password FROM accounts WHERE id=$accountId;"
Write-Host "conta $Email = id $accountId (hash original preservado)"

try {
    # 1) GET /recover em modo dev fake rende o formulario direto
    $form = Invoke-WebRequest -UseBasicParsing -Uri "$GauthUrl/webservices/gauth/recover"
    $isForm = $form.Content -match 'name="token" value="([0-9a-f]{64})"'
    Add-Result 'formulario emitido (dev fake)' $isForm
    if (-not $isForm) {
        Write-Error "gauth nao esta em modo dev fake (GAUTH_DEV_FAKE_EMAIL='$Email')? Resposta sem token."
    }
    $token = $Matches[1]

    $noStore = "$($form.Headers['Cache-Control'])" -match 'no-store'
    Add-Result 'form com Cache-Control: no-store' $noStore

    # 2) senha curta e' recusada e o token sobrevive para corrigir
    $r = Invoke-RecoverSet @{ token = $token; password = 'abc'; confirm = 'abc' }
    Add-Result 'senha curta rejeitada' ($r.status -eq 200 -and $r.body -match 'pelo menos')

    # 3) confirmacao divergente e' recusada
    $r = Invoke-RecoverSet @{ token = $token; password = 'senhaboa123'; confirm = 'outracoisa123' }
    Add-Result 'confirmacao divergente rejeitada' ($r.status -eq 200 -and $r.body -match 'nao conferem')

    # 4) troca efetiva
    $newPass = 'probe_' + -join ((1..12) | ForEach-Object { '{0:x}' -f (Get-Random -Maximum 16) })
    $r = Invoke-RecoverSet @{ token = $token; password = $newPass; confirm = $newPass }
    Add-Result 'troca aceita' ($r.status -eq 200 -and $r.body -match 'Senha alterada')

    $dbHash = Invoke-Db "SELECT password FROM accounts WHERE id=$accountId;"
    Add-Result 'sha1 novo no banco' ($dbHash -eq (Get-Sha1Hex $newPass)) $dbHash

    $gtokens = Invoke-Db "SELECT COUNT(*) FROM account_gtokens WHERE account_id=$accountId;"
    Add-Result 'account_gtokens derrubados' ($gtokens -eq '0')
    $sessions = Invoke-Db "SELECT COUNT(*) FROM account_sessions WHERE account_id=$accountId;"
    Add-Result 'account_sessions derrubadas' ($sessions -eq '0')
    $recover = Invoke-Db "SELECT COUNT(*) FROM gauth_recover WHERE account_id=$accountId;"
    Add-Result 'tokens de reset consumidos' ($recover -eq '0')

    # 5) o token e' de uso unico: replay morre em 410
    $r = Invoke-RecoverSet @{ token = $token; password = 'outrasenha123'; confirm = 'outrasenha123' }
    Add-Result 'replay do token rejeitado (410)' ($r.status -eq 410)
    $dbHash2 = Invoke-Db "SELECT password FROM accounts WHERE id=$accountId;"
    Add-Result 'replay nao trocou a senha' ($dbHash2 -eq (Get-Sha1Hex $newPass))
} finally {
    Invoke-Db "UPDATE accounts SET password='$originalHash' WHERE id=$accountId;" | Out-Null
    Write-Host "hash original da conta restaurado"
}

$fails = @($results | Where-Object { -not $_.ok })
Write-Host ("registros: {0}   falhas: {1}" -f $results.Count, $fails.Count)
if ($fails.Count -gt 0) { exit 1 }
