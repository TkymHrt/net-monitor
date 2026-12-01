$ErrorActionPreference = 'Stop'
$version = '1.19.1'
$digests = @{
    'slint-lsp' = '7a70df2576e76b1e5335ae661763fc90af657d4e105f528f650a74ec7c1e93e0'
    'slint-viewer' = '3963bb1346c4717c5f77b2b23179691428534f281ccb0eae1446c7fdcd6f44ac'
}
$dir = New-Item -Force -ItemType Directory ".tools/slint-$version"
foreach ($tool in $digests.Keys) {
    $zip = Join-Path $dir "$tool.zip"
    if (!(Test-Path $zip) -or (Get-FileHash $zip).Hash -ne $digests[$tool]) {
        Invoke-WebRequest "https://github.com/slint-ui/slint/releases/download/v$version/$tool-x86_64-pc-windows-msvc.zip" -OutFile $zip
    }
    if ((Get-FileHash $zip).Hash -ne $digests[$tool]) { throw "Checksum mismatch for $tool" }
    Expand-Archive $zip $dir -Force
    if (!(Test-Path "$dir/$tool.exe")) { throw "Missing $tool executable" }
}
New-Item -Force -ItemType Directory target | Out-Null
