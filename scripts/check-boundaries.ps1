$ErrorActionPreference = 'Stop'
$features = cargo tree --locked --target x86_64-pc-windows-msvc -e features -i slint
if ($LASTEXITCODE) { throw 'Cannot resolve production feature graph' }
if ($features -match 'feature "(mcp|live-preview|system-testing)"') {
    throw 'Development UI features in production dependencies'
}
if ((Get-Content rust-toolchain.toml -Raw) -notmatch ('channel = "' + [regex]::Escape((rustc --version).Split(' ')[1]) + '"')) {
    throw 'Active Rust version differs from rust-toolchain.toml'
}
