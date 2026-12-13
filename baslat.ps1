$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
if (-not $env:OPENROUTER_API_KEY) {
    $env:OPENROUTER_API_KEY = [Environment]::GetEnvironmentVariable('OPENROUTER_API_KEY', 'User')
}
if (-not $env:OPENROUTER_API_KEY) {
    throw 'OPENROUTER_API_KEY tanımlı değil. README içindeki güvenli giriş komutunu kullanın.'
}
ruby uygulama.rb @args
exit $LASTEXITCODE
