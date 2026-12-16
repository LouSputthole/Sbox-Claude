<#
.SYNOPSIS
    Compiles sbox-bridge-addon/Editor against the installed s&box engine, without the editor.

.DESCRIPTION
    Uses the engine's own Roslyn, Sandbox.Generator and .NET runtime (bin/dotnet), with the
    reference set Project.UpdateEditorCompiler gives a project's Editor/ folder. The editor-package
    assemblies (toolbase, moviemaker, ...) come from <engine>/.source2/precompile, which the editor
    fills on its first start after an engine update. Prints every error and warning, then a count
    line; exit code 0 = compiles. Read-only for the engine and any project.

.EXAMPLE
    .\scripts\compile-check\compile-check.ps1 -EnginePath "A:\SteamLibrary\steamapps\common\sbox"
#>
param(
    [string]$EnginePath = $env:FACEPUNCH_ENGINE,
    [string]$SourcePath = (Join-Path $PSScriptRoot "..\..\sbox-bridge-addon\Editor")
)
$ErrorActionPreference = "Stop"

if (-not $EnginePath) {
    $EnginePath = @(
        "C:\Program Files (x86)\Steam\steamapps\common\sbox",
        "A:\SteamLibrary\steamapps\common\sbox", "D:\SteamLibrary\steamapps\common\sbox",
        "E:\SteamLibrary\steamapps\common\sbox"
    ) | Where-Object { Test-Path (Join-Path $_ "bin\managed\Sandbox.Tools.dll") } | Select-Object -First 1
}
if (-not $EnginePath -or -not (Test-Path (Join-Path $EnginePath "bin\managed\Sandbox.Tools.dll"))) {
    throw "s&box not found; pass -EnginePath <s&box folder>"
}
$managed = Join-Path $EnginePath "bin\managed"
$dotnet  = Join-Path $EnginePath "bin\dotnet\dotnet.exe"
$runtime = Get-ChildItem (Join-Path $EnginePath "bin\dotnet\shared\Microsoft.NETCore.App") -Directory | Sort-Object Name | Select-Object -Last 1

# Any installed SDK's csc can build the driver; it only needs reference paths, not a target pack.
$csc = Get-ChildItem "$env:ProgramFiles\dotnet\sdk\*\Roslyn\bincore\csc.dll" -ErrorAction SilentlyContinue | Select-Object -Last 1
if (-not $csc) { throw "No .NET SDK found (need any SDK's Roslyn\bincore\csc.dll to build the driver)" }

$out = Join-Path ([IO.Path]::GetTempPath()) "sbox-bridge-compile-check"
New-Item -ItemType Directory -Force -Path $out | Out-Null
$exe = Join-Path $out "CompileCheck.dll"

$refs = @(Get-ChildItem $runtime.FullName -Filter "System*.dll" | Where-Object { $_.Name -notlike "*.Native.dll" }) + @(Get-ChildItem $runtime.FullName -Filter "netstandard.dll") |
    ForEach-Object { "-r:$($_.FullName)" }
$refs += "-r:$managed\Microsoft.CodeAnalysis.dll", "-r:$managed\Microsoft.CodeAnalysis.CSharp.dll", "-r:$managed\Sandbox.Generator.dll"
& dotnet $csc.FullName -nologo -noconfig -nostdlib -target:exe -langversion:latest -out:$exe @refs (Join-Path $PSScriptRoot "CompileCheck.cs") | Out-Host
if ($LASTEXITCODE -ne 0) { throw "driver build failed" }
@"
{ "runtimeOptions": { "tfm": "net$($runtime.Name.Split('.')[0]).0", "framework": { "name": "Microsoft.NETCore.App", "version": "$($runtime.Name)" } } }
"@ | Set-Content -Encoding ascii (Join-Path $out "CompileCheck.runtimeconfig.json")

& $dotnet $exe $EnginePath (Resolve-Path $SourcePath).Path
exit $LASTEXITCODE
