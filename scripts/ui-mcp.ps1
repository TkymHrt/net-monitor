param([int]$Port = 9316)

function Invoke-UiTool($name, $arguments = @{}, [string]$ImagePath) {
    $body = @{jsonrpc='2.0'; id=1; method='tools/call'; params=@{name=$name; arguments=$arguments}}
    $reply = Invoke-RestMethod "http://127.0.0.1:$port/mcp" -Method Post -ContentType 'application/json' -Headers @{Accept='application/json, text/event-stream'} -Body ($body | ConvertTo-Json -Depth 8) -TimeoutSec 5
    if ($reply.error -or $reply.result.isError) { throw ($reply | ConvertTo-Json -Depth 5) }
    if ($ImagePath) {
        [IO.File]::WriteAllBytes($ImagePath, [Convert]::FromBase64String($reply.result.content[0].data))
        return
    }
    $reply.result.content[0].text | ConvertFrom-Json
}
