# Local tests. No click, screenshot, window focus or panic listener.
$ErrorActionPreference = 'Stop'
$main = Join-Path (Split-Path -Parent $PSScriptRoot) 'ManoSegura.ps1'
$tokens = $null; $errors = $null
$null = [System.Management.Automation.Language.Parser]::ParseFile($main,[ref]$tokens,[ref]$errors)
if ($errors.Count) { throw ($errors | Out-String) }
function Assert($condition, [string]$message) {
    if (-not $condition) { throw $message }
}
$previous = $env:MANOSEGURA_ASSISTANT
try {
    foreach ($assistant in 'Pi','ChatGPT','Claude','Gemini','Grok','Otro') {
        $legend = @(& $main -Assistant $assistant legend)
        Assert ($legend.Count -eq 17 -and $legend[0] -match 'sin verificar') "Leyenda: $assistant"
    }
    $env:MANOSEGURA_ASSISTANT = 'desconocido'
    $legend = @(& $main legend)
    Assert ($legend[0] -match 'Sin identificar') 'Fallback de la etiqueta'
    $env:MANOSEGURA_ASSISTANT = 'Gemini'
    $legend = @(& $main -Assistant Pi legend)
    Assert ($legend[0] -match 'Pi / ChatGPT') 'Precedencia de la etiqueta'
} finally { $env:MANOSEGURA_ASSISTANT = $previous }

$steps = '[{"cmd":"wait","args":["1"]},{"cmd":"wait","args":["1"]}]'
foreach ($json in @($steps, ('{"steps":' + $steps + '}'))) {
    $preview = @(& $main -Cmd batch -Rest @($json,'--dry-run') -Assistant Pi 6>&1 | ForEach-Object {"$_"})
    Assert ($LASTEXITCODE -eq 0) ($preview -join ' | ')
    Assert (@($preview | Where-Object { $_ -match 'Ejecutar solo estos 2 pasos' }).Count -eq 1) 'El lote tiene un solo aviso'
    Assert ([bool]($preview -match 'OK batch')) 'La simulacion termina correctamente'
}
$rejected = @(& $main -Cmd batch -Rest @('[{"cmd":"screenshot","args":["monitor"]}]','--dry-run') -Assistant Pi)
Assert ($LASTEXITCODE -eq 2 -and [bool]($rejected -match 'solicitud separada')) 'La captura de monitor no entra en un lote'
'OK: leyendas y lotes simulados sin accionar el escritorio.'
exit 0
