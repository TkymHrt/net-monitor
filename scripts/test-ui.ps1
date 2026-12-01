$ErrorActionPreference = 'Stop'
$env:SLINT_EMIT_DEBUG_INFO = '1'
cargo build --locked --profile dev-mcp --features slint/mcp
if ($LASTEXITCODE) { throw 'MCP build failed' }

$listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
$listener.Start()
$port = $listener.LocalEndpoint.Port
$listener.Stop()
$env:SLINT_MCP_HOST = '127.0.0.1'
$env:SLINT_MCP_PORT = "$port"
$env:SLINT_BACKEND = 'headless'
. "$PSScriptRoot/ui-mcp.ps1" -Port $port
$metadata = cargo metadata --locked --no-deps --format-version 1 | ConvertFrom-Json
$process = Start-Process (Join-Path $metadata.target_directory 'dev-mcp/net-monitor.exe') -PassThru -WindowStyle Hidden
try {
    $deadline = [DateTime]::UtcNow.AddSeconds(20)
    do {
        if ($process.HasExited) { throw 'Headless app exited during startup' }
        try { $windows = Invoke-UiTool list_windows @{} } catch [System.Net.Http.HttpRequestException] {}
        if (!$windows.windowHandles) { Start-Sleep -Milliseconds 200 }
    } until ($windows.windowHandles -or [DateTime]::UtcNow -gt $deadline)
    if (!$windows.windowHandles) { throw 'No MCP window' }
    $window = @{windowHandle=$windows.windowHandles[0]}
    $root = (Invoke-UiTool get_window_properties $window).rootElementHandle
    $tree = @{elementHandle=$root}
    $before = Invoke-UiTool get_element_tree $tree | ConvertTo-Json -Depth 12
    if (!$before.Contains('イベントはありません')) { throw 'Initial event state missing' }
    $filter = Invoke-UiTool find_elements_by_id ($window + @{elementsId='MonitorWindow::warnings'})
    Invoke-UiTool click_element @{elementHandle=$filter.elementHandles[0]} | Out-Null
    $after = Invoke-UiTool get_element_tree $tree | ConvertTo-Json -Depth 12
    if (!$after.Contains('警告はありません')) { throw 'Filter did not change the displayed state' }
    Write-Output 'MCP verified the initial and filtered event views.'
} finally {
    if (!$process.HasExited) { $process.Kill(); $process.WaitForExit() }
}
