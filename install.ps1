<#
.SYNOPSIS
    Installs the s&box Claude Bridge into your project's Editor/ClaudeBridge folder.

.DESCRIPTION
    s&box 26.12 removed the library system: nothing in a project's Libraries/ folder is
    compiled any more. The bridge is editor code, so it now lives in the project's own
    Editor/ folder (the project's editor project), in Editor/ClaudeBridge/. Never put it in
    s&box's global addons folder.

    This installer:
      1. Locates your s&box project (auto-detects or use -ProjectPath)
      2. Replaces <Project>/Editor/ClaudeBridge/ with the repo's sbox-bridge-addon/Editor/*.cs
      3. Refuses if another bridge copy is already under Editor/ (it would compile twice)
      4. Disables an old Libraries/*claudebridge* copy by renaming its .sbproj (deletes nothing)
      5. Optionally cleans up any old broken install under sbox/addons/

.EXAMPLE
    .\install.ps1
    # Auto-detects the project (works if you have exactly one in Documents\s&box projects)

.EXAMPLE
    .\install.ps1 -ProjectPath "D:\sbox-projects\my-game"

.EXAMPLE
    .\install.ps1 -ListProjects
    # Lists all projects it can see, then exits

.EXAMPLE
    .\install.ps1 -Lean
    # Verification tools only; leaves out the toolsets in sbox-bridge-addon\lean-exclude.txt

.EXAMPLE
    .\install.ps1 -RemoveStaleAddons
    # Also deletes any old install under <sbox>/addons/sbox-bridge-addon
#>

param(
    [string]$ProjectPath = "",
    [switch]$ListProjects,
    [switch]$RemoveStaleAddons,
    [switch]$Lean
)

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "=== s&box Claude Bridge Installer ===" -ForegroundColor Cyan
Write-Host ""

# ── Locate the s&box projects directory ────────────────────────────
$projectsRoot = Join-Path $env:USERPROFILE "Documents\s&box projects"

if ($ListProjects) {
    if (-not (Test-Path $projectsRoot)) {
        Write-Host "No projects directory at: $projectsRoot" -ForegroundColor Yellow
        exit 1
    }
    Write-Host "Projects under $projectsRoot :" -ForegroundColor Cyan
    Get-ChildItem $projectsRoot -Directory | ForEach-Object {
        $sbproj = Get-ChildItem $_.FullName -Filter "*.sbproj" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($sbproj) { Write-Host ("  {0}" -f $_.Name) -ForegroundColor White }
    }
    exit 0
}

# ── Auto-detect the project if none was passed ─────────────────────
if (-not $ProjectPath) {
    if (-not (Test-Path $projectsRoot)) {
        Write-Host "Could not find $projectsRoot" -ForegroundColor Red
        Write-Host "Specify your project explicitly:" -ForegroundColor Yellow
        Write-Host '  .\install.ps1 -ProjectPath "C:\path\to\your\sbox\project"' -ForegroundColor White
        exit 1
    }

    $candidates = @()
    Get-ChildItem $projectsRoot -Directory | ForEach-Object {
        $sbproj = Get-ChildItem $_.FullName -Filter "*.sbproj" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($sbproj) { $candidates += $_ }
    }

    if ($candidates.Count -eq 0) {
        Write-Host "No s&box projects found under $projectsRoot" -ForegroundColor Red
        Write-Host "Open s&box and create or load a project first, then re-run." -ForegroundColor Yellow
        exit 1
    }

    if ($candidates.Count -eq 1) {
        $ProjectPath = $candidates[0].FullName
        Write-Host ("Auto-detected project: {0}" -f $candidates[0].Name) -ForegroundColor Green
    }
    else {
        Write-Host "Multiple s&box projects found. Pick one and pass it explicitly:" -ForegroundColor Yellow
        $candidates | ForEach-Object {
            Write-Host ("  -ProjectPath ""{0}""" -f $_.FullName) -ForegroundColor White
        }
        exit 1
    }
}

# ── Validate the project ───────────────────────────────────────────
if (-not (Test-Path $ProjectPath)) {
    Write-Host "Project path not found: $ProjectPath" -ForegroundColor Red
    exit 1
}

# Full path: the duplicate check below compares it with FullName, so "..\game" or "C:/game" must match too.
$ProjectPath = (Get-Item -LiteralPath $ProjectPath).FullName.TrimEnd('\')

$sbprojFile = Get-ChildItem $ProjectPath -Filter "*.sbproj" -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $sbprojFile) {
    Write-Host "No .sbproj found in: $ProjectPath" -ForegroundColor Red
    Write-Host "This does not look like an s&box project folder." -ForegroundColor Yellow
    exit 1
}

Write-Host ("Project: {0}" -f $sbprojFile.BaseName) -ForegroundColor Green
Write-Host ("Path:    {0}" -f $ProjectPath) -ForegroundColor Green
Write-Host ""

# ── Locate addon source ───────────────────────────────────────────
$scriptDir   = Split-Path -Parent $MyInvocation.MyCommand.Path
$addonEditor = Join-Path $scriptDir "sbox-bridge-addon\Editor"

if (-not (Test-Path (Join-Path $addonEditor "MyEditorMenu.cs"))) {
    Write-Host "Cannot find sbox-bridge-addon\Editor\MyEditorMenu.cs beside install.ps1." -ForegroundColor Red
    Write-Host "Run this script from the root of the sbox-claude repo." -ForegroundColor Yellow
    exit 1
}

# ── Install into <Project>/Editor/ClaudeBridge ────────────────────
# s&box 26.12 removed the library system: Libraries/ is no longer compiled. The project's own
# Editor/ folder (its editor project, subfolders included) is where editor code compiles now.
$editorRoot = Join-Path $ProjectPath "Editor"
$destDir    = Join-Path $editorRoot "ClaudeBridge"

# A second bridge copy anywhere else under Editor/ would compile twice (CS0101/CS0229 ambiguity
# errors, and then none of the project's code loads). Refuse rather than guess which to delete.
$otherCopies = @(Get-ChildItem $editorRoot -Recurse -Filter "MyEditorMenu.cs" -ErrorAction SilentlyContinue |
    Where-Object { -not $_.FullName.StartsWith($destDir + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase) })
if ($otherCopies.Count -gt 0) {
    Write-Host "Another copy of the bridge is already in this project's Editor folder:" -ForegroundColor Red
    $otherCopies | ForEach-Object { Write-Host ("  {0}" -f $_.DirectoryName) -ForegroundColor White }
    Write-Host "Delete that folder (or move it out of the project), then re-run." -ForegroundColor Yellow
    exit 1
}

# Replace the folder wholesale so files removed upstream don't linger and compile.
if (Test-Path $destDir) { Remove-Item -Recurse -Force $destDir }
$copied = 0
# Lean: skip the scene-building toolset wrappers; handlers stay, the tools just aren't exposed.
$leanSkip = @()
if ($Lean) {
    $leanSkip = @(Get-Content (Join-Path $scriptDir "sbox-bridge-addon\lean-exclude.txt") |
        Where-Object { $_ -and -not $_.StartsWith("#") } | ForEach-Object { Join-Path $addonEditor "Mcp\$_" })
}
Get-ChildItem $addonEditor -Recurse -File -Filter "*.cs" | Where-Object { $_.FullName -notmatch '\\(bin|obj)\\' -and $leanSkip -notcontains $_.FullName } | ForEach-Object {
    $target = Join-Path $destDir $_.FullName.Substring($addonEditor.Length).TrimStart('\')
    New-Item -ItemType Directory -Force -Path (Split-Path $target) | Out-Null
    Copy-Item $_.FullName $target -Force
    $copied++
}
Write-Host ("Installed {0} files into {1}" -f $copied, $destDir) -ForegroundColor Green
if ($Lean) { Write-Host "Lean install: scene-building toolsets left out (re-run without -Lean for all tools)." -ForegroundColor Yellow }
Write-Host ""

# ── Disable a stale Libraries/ copy ───────────────────────────────
# 26.12 ignores Libraries/, but an older engine would compile it next to Editor/ClaudeBridge and
# fail on duplicate types. Renaming the .sbproj disables it on every engine and deletes nothing.
$libsDir = Join-Path $ProjectPath "Libraries"
if (Test-Path $libsDir) {
    Get-ChildItem $libsDir -Directory | Where-Object { $_.Name -like "*claudebridge*" } | ForEach-Object {
        Get-ChildItem $_.FullName -Filter "*.sbproj" | ForEach-Object {
            Move-Item $_.FullName ($_.FullName + ".disabled") -Force
            Write-Host ("Disabled old library copy: {0} (safe to delete that folder)" -f $_.DirectoryName) -ForegroundColor Yellow
        }
    }
}

# ── Detect and warn about old wrong-location installs ─────────────
$badInstalls = @()
$drives = @("C", "D", "E", "F", "A", "G", "H")
foreach ($d in $drives) {
    $paths = @(
        "${d}:\SteamLibrary\steamapps\common\sbox\addons\sbox-bridge-addon",
        "${d}:\Program Files\Steam\steamapps\common\sbox\addons\sbox-bridge-addon",
        "${d}:\Program Files (x86)\Steam\steamapps\common\sbox\addons\sbox-bridge-addon"
    )
    foreach ($p in $paths) {
        if (Test-Path $p) { $badInstalls += $p }
    }
}

if ($badInstalls.Count -gt 0) {
    Write-Host "Found prior install in s&box's global addons folder (these never compile):" -ForegroundColor Yellow
    $badInstalls | ForEach-Object { Write-Host ("  {0}" -f $_) -ForegroundColor White }
    if ($RemoveStaleAddons) {
        $badInstalls | ForEach-Object {
            Remove-Item -Recurse -Force $_
            Write-Host ("Removed: {0}" -f $_) -ForegroundColor Green
        }
    } else {
        Write-Host "Re-run with -RemoveStaleAddons to delete them." -ForegroundColor Yellow
    }
    Write-Host ""
}

# ── Done ──────────────────────────────────────────────────────────
Write-Host "Installation successful." -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "  1. With the project open in s&box, the editor recompiles the Editor folder by itself." -ForegroundColor White
Write-Host "     If the bridge tools don't appear, restart the editor once." -ForegroundColor White
Write-Host "  2. Connect Claude Code (one-time), either the plugin:" -ForegroundColor White
Write-Host "       /plugin marketplace add LouSputthole/Sbox-Claude" -ForegroundColor Green
Write-Host "       /plugin install sbox-claude" -ForegroundColor Green
Write-Host "     or manually:  claude mcp add sbox -- npx -y sbox-mcp-server@3.0.1 --cli" -ForegroundColor Green
Write-Host "  3. Start Claude Code in the project folder and ask: 'check the bridge status'" -ForegroundColor White
Write-Host ""
Write-Host "If the bridge tools are missing, ask for compile_status (or the lifeline's" -ForegroundColor Yellow
Write-Host "get_compile_errors), or look in <sbox>\logs\sbox-dev.log for compile errors, and report" -ForegroundColor Yellow
Write-Host "them at https://github.com/lousputthole/sbox-claude/issues" -ForegroundColor Yellow
Write-Host ""
