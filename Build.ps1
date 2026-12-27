param([switch]$SyncOnly)

$ErrorActionPreference = 'Stop'
$project = Join-Path $PSScriptRoot 'metro'
$output = Join-Path $PSScriptRoot 'build'
$folder = [IO.Directory]::CreateDirectory($output)
if ($folder.Attributes -band [IO.FileAttributes]::ReparsePoint) {
    throw "Expected a local build directory: $output"
}

function Get-MetroReleases {
    Get-ChildItem -LiteralPath $output -File -Filter 'LuitesMetro-*.exe' |
        Where-Object { $_.Name -cmatch '^LuitesMetro-[0-9]+\.exe$' } |
        Sort-Object { [int]$_.BaseName.Split('-')[1] } -Descending
}

function Confirm-MetroExport([string]$path) {
    # The Windows preset embeds the PCK. A bare export template lacks its footer.
    $file = [IO.File]::OpenRead($path)
    try {
        $null = $file.Seek(-4, [IO.SeekOrigin]::End)
        $magic = [byte[]]::new(4)
        if ($file.Read($magic, 0, 4) -ne 4 -or [Text.Encoding]::ASCII.GetString($magic) -cne 'GDPC') {
            throw "Missing embedded Godot pack: $path"
        }
    } finally {
        $file.Dispose()
    }
}

$mediaType = '(?:png|jpe?g|webp|gif|mp4|webm)'

# Walk only generated preview directories, never links or the sprite work files.
function Get-MetroPreviews([string]$relative) {
    $dir = Join-Path $PSScriptRoot $relative
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) { return }
    if ((Get-Item -LiteralPath $dir -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { return }
    foreach ($item in Get-ChildItem -LiteralPath $dir -Force) {
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
        if ($item.PSIsContainer) {
            if ($relative -eq 'build' -and $item.Name -notmatch '^(previews(-\d+)?|trench|sprite_frames)$') { continue }
            if ($relative -eq 'metro/.godot/render_checks/coat' -and $item.Name -notmatch '^(movie|rev\d+)$') { continue }
            Get-MetroPreviews "$relative/$($item.Name)"
        } elseif ($item.Extension -match "^\.$mediaType$") {
            if ($relative -match '/coat/rev\d+' -and $item.Name -notlike '*-look.png') { continue }
            $item
        }
    }
}

function Clear-MetroPreviews {
    $paths = @{}
    $names = @{}
    # Inline links, reference definitions, HTML media and inline code such as shot150.png.
    # Stop at the end of each link, including when a non-image link comes first.
    $patterns = @(
        "(?im)(?:\]\(\s*<?|^[ \t]*\[[^\]\r\n]+\]:\s*<?|\b(?:src|href)\s*=\s*[\x22\x27])((?:[^()<>\r\n\x22]|\([^()\r\n]*\))+?\.$mediaType)(?=[?#\s>)\x22\x27]|$)"
        "(?i)\x60([^\x60\r\n]+\.$mediaType)\x60"
    )
    # Include nested READMEs, versioned notes and design drafts without a version.
    $notes = Get-ChildItem -LiteralPath $PSScriptRoot -File -Recurse -Filter '*.md' |
        Where-Object { $_.Name -match '^(README.*|.*-v\d.*|.*\u8bbe\u8ba1\u7a3f.*)\.md$' }
    foreach ($note in $notes) {
        $text = [IO.File]::ReadAllText($note.FullName)
        foreach ($pattern in $patterns) {
            foreach ($match in [regex]::Matches($text, $pattern)) {
                $target = [Uri]::UnescapeDataString($match.Groups[1].Value)
                if ($target -match '^res://') { $target = Join-Path $project $target.Substring(6) }
                if ($target -match '^(?:\w+://|//)') { continue }
                if ($match.Value[0] -eq [char]96 -and $target -notmatch '[/\\]') {
                    $names[$target] = $true
                    continue
                }
                $full = [IO.Path]::GetFullPath([IO.Path]::Combine($note.DirectoryName, $target))
                $paths[$full] = $true
            }
        }
    }

    $previews = @(Get-MetroPreviews 'build')
    $cache = Join-Path $project '.godot'
    if ((Test-Path -LiteralPath $cache -PathType Container) -and
        -not ((Get-Item -LiteralPath $project).Attributes -band [IO.FileAttributes]::ReparsePoint) -and
        -not ((Get-Item -LiteralPath $cache -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        $previews += @(Get-MetroPreviews 'metro/.godot/render_checks')
    }
    $count = 0
    foreach ($file in $previews) {
        if ($paths.ContainsKey($file.FullName) -or $names.ContainsKey($file.Name)) { continue }
        [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($file.FullName, 'OnlyErrorDialogs', 'SendToRecycleBin', 'ThrowException')
        $count++
    }
    # Remove only empty numbered preview folders. Never recurse when removing them.
    foreach ($dir in Get-ChildItem -LiteralPath $output -Directory -Filter 'previews-*') {
        if ($dir.Name -notmatch '^previews-\d+$' -or ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)) { continue }
        if (-not (Get-ChildItem -LiteralPath $dir.FullName -Force)) { [IO.Directory]::Delete($dir.FullName, $false) }
    }
    Write-Host "Previews: $($previews.Count - $count) referenced, $count recycled."
}

$releases = @(Get-MetroReleases)
if (-not $SyncOnly) {
    $godot = $env:GODOT
    if (-not $godot) { $godot = 'D:\Godot\Godot_v4.6.3-stable_win64_console.exe' }
    $settings = Join-Path $project 'project.godot'
    $original = [IO.File]::ReadAllText($settings)
    $versionLine = '(?m)^config/version="([0-9]+)"(?=\r?$)'
    if ($original -cnotmatch $versionLine) { throw 'Missing numeric config/version in project.godot' }
    # A fresh checkout has no EXEs. Rebuild its recorded version first,
    # then count up from the newest local release without rolling back.
    $number = [int]$Matches[1]
    if ($releases.Count) {
        $number = [Math]::Max($number, 1 + [int]$releases[0].BaseName.Split('-')[1])
    }
    $version = '{0:D2}' -f $number
    $name = "LuitesMetro-$version"
    $pending = Join-Path $output "$name.$PID.pending.exe"
    $stamped = $original -creplace $versionLine, ('config/version="{0}"' -f $version)
    try {
        [IO.File]::WriteAllText($settings, $stamped)
        & $godot --headless --path $project --export-release 'Windows Desktop' $pending | Out-Host
        if ($LASTEXITCODE -ne 0) { throw "Godot exit code $LASTEXITCODE" }
        Confirm-MetroExport $pending
        [IO.File]::Move($pending, (Join-Path $output "$name.exe"))
    } catch {
        if ([IO.File]::ReadAllText($settings) -ceq $stamped) {
            [IO.File]::WriteAllText($settings, $original)
        }
        throw
    } finally {
        if (Test-Path -LiteralPath $pending -PathType Leaf) { Remove-Item -LiteralPath $pending }
    }
    $releases = @(Get-MetroReleases)
} elseif ($releases.Count) {
    Confirm-MetroExport $releases[0].FullName
}
if (-not $releases.Count) { throw 'No numbered Windows release found.' }

$latest = $releases[0].BaseName
$launcher = Join-Path $output "$latest-Seed0.cmd"
if (-not (Test-Path -LiteralPath $launcher -PathType Leaf)) {
    @('@echo off', ('"%~dp0{0}.exe" -- --seed=0' -f $latest)) | Set-Content -LiteralPath $launcher -Encoding ascii
}

# Only update playable links. Versioned screenshots belong to the original notes.
$docs = @(Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot 'docs') -File -Recurse -Filter '*.md')
$docs += Get-Item -LiteralPath (Join-Path $project 'README.md')
foreach ($doc in $docs) {
    $before = [IO.File]::ReadAllText($doc.FullName)
    $after = $before -creplace '(\((?:\.\./)*build/)LuitesMetro-[0-9]+(?=(?:\.exe|-Seed0\.cmd)\))', ('$1' + $latest)
    if ($after -cne $before) { [IO.File]::WriteAllText($doc.FullName, $after) }
}

Add-Type -AssemblyName Microsoft.VisualBasic
foreach ($old in ($releases | Select-Object -Skip 2)) {
    if (Get-Process -Name $old.BaseName -ErrorAction SilentlyContinue) {
        Write-Warning "Still running, keeping $($old.Name) until next build."
        continue
    }
    $scriptPath = Join-Path $output ($old.BaseName + '-Seed0.cmd')
    foreach ($path in @($old.FullName, $scriptPath)) {
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { continue }
        $item = Get-Item -LiteralPath $path -Force
        if ($item.DirectoryName -ne $folder.FullName -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Unexpected build file: $path"
        }
        [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($path, 'OnlyErrorDialogs', 'SendToRecycleBin', 'ThrowException')
    }
}
Clear-MetroPreviews
Write-Host "Latest release: $latest.exe"
