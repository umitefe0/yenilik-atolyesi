$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
if (-not $env:OPENROUTER_API_KEY) {
    $env:OPENROUTER_API_KEY = [Environment]::GetEnvironmentVariable('OPENROUTER_API_KEY', 'User')
}
if (-not $env:OPENROUTER_API_KEY) {
    throw 'OPENROUTER_API_KEY tanımlı değil. README içindeki güvenli giriş komutunu kullanın.'
}
$rubyCommand = Get-Command ruby -ErrorAction SilentlyContinue
if ($rubyCommand) {
    $rubyPath = $rubyCommand.Source
} else {
    $rubyPath = Join-Path $PSScriptRoot '..\..\work\runtime\rubyinstaller-3.4.13-1-x64\bin\ruby.exe'
    if (-not (Test-Path -LiteralPath $rubyPath)) {
        throw 'Ruby 3.4 bulunamadi. Ruby 3.4 kurup PATH ortam degiskenine ekleyin.'
    }
}
& $rubyPath uygulama.rb @args
exit $LASTEXITCODE
