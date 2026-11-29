#requires -Version 5.1

<#
.SYNOPSIS
    住所録から指定した国宛ての国際郵便はがきを作成します。
.EXAMPLE
    .\atena-international.ps1
.EXAMPLE
    $from = "Koji Tadokoro`nRoom 514, Bldg. 114`n1-1 Chiyoda, Chiyoda-ku`nTokyo 191-9810"
    .\atena-international.ps1 -Country 'JAPAN' -CsvPath .\address-example.csv -FromText $from -FromImage .\doc\logo-example.png
#>
param(
    [string]$CsvPath = (Join-Path $PSScriptRoot 'address.csv'),
    [string]$FromText = '',
    [string]$FromImage,
    [string]$Country,
    [string]$FromImageBox
)
$ErrorActionPreference = 'Stop'

$texEscapes = @{
    '\' = '\textbackslash{}'; '{' = '\{'; '}' = '\}'; '%' = '\%'
    '&' = '\&'; '#' = '\#'; '_' = '\_'; '$' = '\$'
    '^' = '\textasciicircum{}'; '~' = '\textasciitilde{}'
}
function ConvertTo-TexText ([string]$Value) {
    [regex]::Replace($Value, '[\\{}%&#_$^~]|\r\n|\r|\n', {
        param($match)
        if ($texEscapes.ContainsKey($match.Value)) { return $texEscapes[$match.Value] }
        return '\PostcardBreak{}'
    })
}

$job = 'postcard-international-print'
$stage = Join-Path $PSScriptRoot ("$job-build-" + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($stage)
try {
    $fromCommand = '\postcardfrom'
    $engineOptions = @('-interaction=nonstopmode', '-halt-on-error', '-file-line-error')
    $outputs = @("$job.tex", "$job.pdf")
    if ($FromImage) {
        $imageSource = (Get-Item -LiteralPath $FromImage).FullName
        $extension = [IO.Path]::GetExtension($imageSource).ToLowerInvariant()
        $imageName = "$job$extension"
        if ($extension -eq '.svg') {
            if (-not (Get-Command inkscape -CommandType Application -ErrorAction SilentlyContinue)) {
                throw 'SVG を使うには Inkscape をインストールし、inkscape を PATH に追加してください。'
            }
            $engineOptions += '-shell-escape'
        }
        Copy-Item -LiteralPath $imageSource -Destination (Join-Path $stage $imageName)
        $outputs += $imageName
        $fromCommand += "[$imageName]"
        if ($FromImageBox) { $fromCommand += "[$FromImageBox]" }
    }

    $fromCommand += '{' + (ConvertTo-TexText $FromText) + '}'
    if ($PSBoundParameters.ContainsKey('Country')) {
        $countryText = ConvertTo-TexText ($Country -replace '\r\n?|\n', ' ')
        $fromCommand += "[{$countryText}]"
    }
    $columns = '氏','名','敬称','郵便番号','住所1','住所2'
    $cards = @(foreach ($row in (Import-Csv -LiteralPath $CsvPath -Encoding UTF8)) {
        $arguments = foreach ($column in $columns) { '{' + (ConvertTo-TexText $row.$column) + '}' }
        '\postcardinternational' + ($arguments -join '')
    })
    $source = @('\documentclass{article}', '\usepackage{postcard-international}',
                $fromCommand, '\begin{document}') + $cards + '\end{document}'
    [IO.File]::WriteAllLines((Join-Path $stage "$job.tex"), [string[]]$source, [Text.UTF8Encoding]::new($false))

    $oldCache, $oldVar, $oldInputs = $env:TEXMFCACHE, $env:TEXMFVAR, $env:TEXINPUTS
    Push-Location -LiteralPath $stage
    try {
        # まず今回の差出人画像を探し、続いて親ディレクトリの共通素材を探します。
        $separator = [IO.Path]::PathSeparator
        $env:TEXINPUTS = ".$separator..$separator$oldInputs"
        if (-not $oldCache -or -not $oldVar) {
            $cache = [IO.Directory]::CreateDirectory((Join-Path ([IO.Path]::GetTempPath()) 'postcard-tex-cache')).FullName
            if (-not $oldCache) { $env:TEXMFCACHE = $cache }
            if (-not $oldVar) { $env:TEXMFVAR = $cache }
        }
        & lualatex @engineOptions "$job.tex"
        if ($LASTEXITCODE -ne 0) { throw "LuaLaTeX の処理に失敗しました（終了コード $LASTEXITCODE）。" }
        if (Test-Path -LiteralPath "${job}_svg-raw.pdf") { $outputs += "${job}_svg-raw.pdf" }
    } finally {
        $env:TEXMFCACHE, $env:TEXMFVAR, $env:TEXINPUTS = $oldCache, $oldVar, $oldInputs
        Pop-Location
    }

    # 複数の実行が同時に終わっても、画像・TeX・PDF を同じ組として公開します。
    $mutex = [Threading.Mutex]::new($false, 'Local\AtenaInternationalPublish')
    try {
        try { [void]$mutex.WaitOne() } catch [Threading.AbandonedMutexException] {}
        $backups = @()
        $published = @()
        try {
            foreach ($name in $outputs) {
                $target = Join-Path $PSScriptRoot $name
                if (Test-Path -LiteralPath $target) {
                    Move-Item -LiteralPath $target -Destination (Join-Path $stage "$name.bak")
                    $backups += $name
                }
                Move-Item -LiteralPath (Join-Path $stage $name) -Destination $target
                $published += $name
            }
            if ($FromImage -and $extension -eq '.svg' -and $outputs -notcontains "${job}_svg-raw.pdf") {
                $cachedImage = Join-Path $PSScriptRoot "${job}_svg-raw.pdf"
                if (Test-Path -LiteralPath $cachedImage) { Remove-Item -LiteralPath $cachedImage -Force }
            }
        } catch {
            foreach ($name in $published) { Remove-Item -LiteralPath (Join-Path $PSScriptRoot $name) }
            foreach ($name in $backups) {
                Move-Item -LiteralPath (Join-Path $stage "$name.bak") -Destination (Join-Path $PSScriptRoot $name)
            }
            throw
        } finally {
            $mutex.ReleaseMutex()
        }
    } finally {
        $mutex.Dispose()
    }
} finally {
    Get-ChildItem -LiteralPath $stage -File -Force | Remove-Item -Force
    Remove-Item -LiteralPath $stage
}
Write-Output ("{0} 件の宛先を出力しました。" -f $cards.Count)
Write-Output (Join-Path $PSScriptRoot "$job.pdf")
