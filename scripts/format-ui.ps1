param([switch]$Check)
$ErrorActionPreference = 'Stop'
foreach ($file in Get-ChildItem ui -Recurse -Filter *.slint) {
    $path = $file.FullName
    try {
        if ($Check) {
            $path = (Join-Path ([IO.Path]::GetTempPath()) (([guid]::NewGuid()).ToString() + '.slint'))
            Copy-Item $file.FullName $path -Force
        }
        slint-lsp format -i $path
        if ($LASTEXITCODE) { throw "Formatter failed on $file" }
        if ($Check -and (Get-FileHash $path).Hash -ne (Get-FileHash $file.FullName).Hash) {
            throw "Run mise run fmt for $file"
        }
    } finally {
        if ($Check -and $path -ne $file.FullName) { Remove-Item -LiteralPath $path }
    }
}
