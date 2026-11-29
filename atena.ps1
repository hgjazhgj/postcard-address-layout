#requires -Version 5.1

<#
.SYNOPSIS
    住所録 CSV と差出人情報のテキストファイルから、はがきの宛名を組版します。既定では TeX ファイルと PDF を出力します。
.EXAMPLE
    .\atena.ps1 -Layout vertical
.EXAMPLE
    .\atena.ps1 -Layout horizontal -CsvPath .\address-example.csv -SenderPath .\sender-example.txt -TexOnly
#>
param(
    [Parameter(Mandatory)][string]$Layout,
    [string]$CsvPath = (Join-Path $PSScriptRoot 'address.csv'),
    [switch]$TexOnly,
    [string]$SenderPath = (Join-Path $PSScriptRoot 'sender.txt'),
    [string]$SenderImage,
    [string]$SenderImageBox,
    [string]$SenderImagePosition
)
$ErrorActionPreference = 'Stop'

$Layout = [IO.Path]::GetFileName($Layout).ToLowerInvariant()

$texEscapes = @{
    '\' = '\textbackslash{}'; '{' = '\{'; '}' = '\}'; '%' = '\%'
    '&' = '\&'; '#' = '\#'; '_' = '\_'; '$' = '\$'
    '^' = '\textasciicircum{}'; '~' = '\textasciitilde{}'
}
function ConvertTo-TexText ([string]$Value) {
    # 入力に含まれる TeX の特殊文字をエスケープし、改行を \PostcardBreak{} に置き換える。
    [regex]::Replace($Value, '[\\{}%&#_$^~]|\r\n|\r|\n', {
        param($m)
        if ($texEscapes.ContainsKey($m.Value)) { return $texEscapes[$m.Value] }
        return '\PostcardBreak{}'
    })
}

function Get-PostalDigits ([string]$Value) {
    ($Value -replace '[-〒‐‑−－]', '').Trim()
}

$optionalFields = [ordered]@{
    '会社' = 'company'; '部署' = 'department'; '役職' = 'title'
    '名2' = 'givenII'; '敬称2' = 'honorII'
}
function New-CardCommand ($Row) {
    $postal = Get-PostalDigits $Row.'郵便番号'
    $options = foreach ($column in $optionalFields.Keys) {
        if (-not [string]::IsNullOrWhiteSpace($Row.$column)) {
            $optionalFields[$column] + '={' + (ConvertTo-TexText $Row.$column) + '}'
        }
    }
    $command = '\postcard' + $Layout
    if ($options) { $command += '[' + ($options -join ',') + ']' }
    $command += '{' + $postal + '}'
    foreach ($column in '住所1','住所2','氏','名','敬称') {
        $command += '{' + (ConvertTo-TexText $Row.$column) + '}'
    }
    return $command
}

$cards = @(Import-Csv -LiteralPath $CsvPath -Encoding UTF8 | ForEach-Object { New-CardCommand $_ })

$senderLines = @()
if ($PSBoundParameters.ContainsKey('SenderPath') -or (Test-Path -LiteralPath $SenderPath)) {
    $senderLines = @(Get-Content -LiteralPath $SenderPath -Encoding UTF8)
}
# 差出人の各行は郵便番号、住所1、住所2、氏名の順に読む。空行は空欄として扱う。
$job = "postcard-$Layout-print"
$senderCommand = '\postcardsender'
$imageName = $null
if ($Layout -eq 'horizontal' -and $SenderImage) {
    $extension = [IO.Path]::GetExtension($SenderImage).ToLowerInvariant()
    $imageName = "$job$extension"
    $senderCommand += "[$imageName]"
    if ($SenderImageBox -or $SenderImagePosition) { $senderCommand += "[$SenderImageBox]" }
    if ($SenderImagePosition) { $senderCommand += '[' + $SenderImagePosition.ToLowerInvariant() + ']' }
}
$senderCommand += '{' + (Get-PostalDigits $senderLines[0]) + '}'
foreach ($i in 1..3) {
    $senderCommand += '{' + (ConvertTo-TexText $senderLines[$i]) + '}'
}

$source = @('% atena.ps1 が生成したファイルです。', '\documentclass{article}',
    "\usepackage{postcard-$Layout}", $senderCommand, '\begin{document}') + $cards + '\end{document}'
$stageName = "$job-build-" + [guid]::NewGuid().ToString('N')
$stage = Join-Path $PSScriptRoot $stageName
[void][IO.Directory]::CreateDirectory($stage)
try {
    $outputs = @("$job.tex")
    if ($imageName) {
        Copy-Item -LiteralPath $SenderImage -Destination (Join-Path $stage $imageName)
        $outputs += $imageName
    }
    $texFile = Join-Path $stage "$job.tex"
    [IO.File]::WriteAllLines($texFile, [string[]]$source, [Text.UTF8Encoding]::new($false))
    if (-not $TexOnly) {
        $engine = (Get-Command lualatex -CommandType Application).Source
        $savedCache, $savedVar, $savedInputs = $env:TEXMFCACHE, $env:TEXMFVAR, $env:TEXINPUTS
        Push-Location -LiteralPath $stage
        try {
            $separator = [IO.Path]::PathSeparator
            $env:TEXINPUTS = ".$separator..$separator$savedInputs"
            if (-not $savedCache -or -not $savedVar) {
                $cache = [IO.Directory]::CreateDirectory((Join-Path ([IO.Path]::GetTempPath()) 'postcard-tex-cache')).FullName
                if (-not $savedCache) { $env:TEXMFCACHE = $cache }
                if (-not $savedVar) { $env:TEXMFVAR = $cache }
            }
            $engineOptions = @('-interaction=nonstopmode', '-halt-on-error', '-file-line-error')
            if ($imageName -and $extension -eq '.svg') { $engineOptions += '-shell-escape' }
            & $engine @engineOptions "$job.tex"
            if ($LASTEXITCODE -ne 0) { throw "LuaLaTeX 编译失败（退出码 $LASTEXITCODE）。" }
            $outputs += "$job.pdf"
            if (Test-Path -LiteralPath "${job}_svg-raw.pdf") { $outputs += "${job}_svg-raw.pdf" }
        }
        finally {
            $env:TEXMFCACHE, $env:TEXMFVAR, $env:TEXINPUTS = $savedCache, $savedVar, $savedInputs
            Pop-Location
        }
    }

    # 同じレイアウトを並行して生成しても、画像・TeX・PDF は一組で公開する。
    $mutex = [Threading.Mutex]::new($false, "Local\AtenaPublish-$Layout")
    try {
        try { [void]$mutex.WaitOne() } catch [Threading.AbandonedMutexException] {}
        foreach ($name in $outputs) {
            $target = Join-Path $PSScriptRoot $name
            if (Test-Path -LiteralPath $target) {
                Copy-Item -LiteralPath $target -Destination (Join-Path $stage "$name.bak")
            }
        }
        $attempted = @()
        try {
            foreach ($name in $outputs) {
                $attempted += $name
                Copy-Item -LiteralPath (Join-Path $stage $name) -Destination (Join-Path $PSScriptRoot $name) -Force
            }
            # 今回変換しなかった SVG に、同名の別の画像のキャッシュを使わせない。
            if ($imageName -and $extension -eq '.svg' -and $outputs -notcontains "${job}_svg-raw.pdf") {
                $cachedImage = Join-Path $PSScriptRoot "${job}_svg-raw.pdf"
                if (Test-Path -LiteralPath $cachedImage) { Remove-Item -LiteralPath $cachedImage -Force }
            }
        } catch {
            foreach ($name in $attempted) {
                $target = Join-Path $PSScriptRoot $name
                $backup = Join-Path $stage "$name.bak"
                if (Test-Path -LiteralPath $backup) { Copy-Item -LiteralPath $backup -Destination $target -Force }
                elseif (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target -Force }
            }
            throw
        }
    } finally {
        $mutex.ReleaseMutex()
        $mutex.Dispose()
    }
}
finally {
    # 今回作成した一時ディレクトリの直下にあるファイルを削除する。
    Get-ChildItem -LiteralPath $stage -File -Force | Remove-Item -Force
    Remove-Item -LiteralPath $stage -Force
}
Write-Output "已生成 $($cards.Count) 张明信片的 $job.tex。"
if (-not $TexOnly) { Write-Output (Join-Path $PSScriptRoot "$job.pdf") }
