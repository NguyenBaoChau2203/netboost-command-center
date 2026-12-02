#Requires -Version 5.1
[CmdletBinding()]
param(
    [string]$OutputPath = ''
)

$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$guiSourceDir = Join-Path $repoRoot 'src\gui'
$iconPath = Join-Path $repoRoot 'assets\brand\netboost-mochi-cat.ico'
$pngPath = Join-Path $repoRoot 'assets\brand\netboost-mochi-cat.png'

if ([string]::IsNullOrWhiteSpace($OutputPath)) {
    $resolvedOutputPath = Join-Path $repoRoot 'bin\NetBoost.Gui.exe'
} elseif ([IO.Path]::IsPathRooted($OutputPath)) {
    $resolvedOutputPath = [IO.Path]::GetFullPath($OutputPath)
} else {
    $resolvedOutputPath = [IO.Path]::GetFullPath((Join-Path (Get-Location).Path $OutputPath))
}

if ([IO.Path]::GetExtension($resolvedOutputPath) -ine '.exe') {
    throw 'The GUI output path must use the .exe extension.'
}

foreach ($requiredFile in @($iconPath, $pngPath)) {
    if (-not (Test-Path -LiteralPath $requiredFile -PathType Leaf)) {
        throw "Required GUI build input was not found: $requiredFile"
    }
}

$sourceFiles = @(Get-ChildItem -LiteralPath $guiSourceDir -Filter '*.cs' -File -ErrorAction Stop | Sort-Object Name | Select-Object -ExpandProperty FullName)
if ($sourceFiles.Count -eq 0) {
    throw "No C# source files were found under: $guiSourceDir"
}

$outputDirectory = Split-Path -Parent $resolvedOutputPath
if (-not (Test-Path -LiteralPath $outputDirectory -PathType Container)) {
    [void](New-Item -ItemType Directory -Path $outputDirectory -Force)
}

if (Test-Path -LiteralPath $resolvedOutputPath) {
    Remove-Item -LiteralPath $resolvedOutputPath -Force
}

$runtimeDir = [Runtime.InteropServices.RuntimeEnvironment]::GetRuntimeDirectory()
$wpfDir = Join-Path $runtimeDir 'WPF'
$referencedAssemblies = @(
    'System.dll',
    'System.Core.dll',
    'System.Drawing.dll',
    'System.Xaml.dll',
    'System.Web.Extensions.dll',
    (Join-Path $wpfDir 'WindowsBase.dll'),
    (Join-Path $wpfDir 'PresentationCore.dll'),
    (Join-Path $wpfDir 'PresentationFramework.dll')
)

foreach ($asm in $referencedAssemblies) {
    if ([IO.Path]::IsPathRooted($asm) -and -not (Test-Path -LiteralPath $asm -PathType Leaf)) {
        throw "Required WPF assembly was not found: $asm"
    }
}

$compilerParameters = New-Object System.CodeDom.Compiler.CompilerParameters
$compilerParameters.GenerateExecutable = $true
$compilerParameters.GenerateInMemory = $false
$compilerParameters.OutputAssembly = $resolvedOutputPath
$compilerParameters.CompilerOptions = '/target:winexe /win32icon:"{0}" /resource:"{1}",netboost-mochi-cat.png /optimize+ /platform:anycpu /utf8output /codepage:65001' -f $iconPath, $pngPath
foreach ($asm in $referencedAssemblies) {
    [void]$compilerParameters.ReferencedAssemblies.Add($asm)
}

$provider = New-Object Microsoft.CSharp.CSharpCodeProvider
try {
    $compilerResult = $provider.CompileAssemblyFromFile($compilerParameters, [string[]]$sourceFiles)
} finally {
    $provider.Dispose()
}

if ($compilerResult.Errors.HasErrors) {
    $messages = @($compilerResult.Errors | ForEach-Object {
        '{0}({1},{2}): {3} {4}' -f $_.FileName, $_.Line, $_.Column, $_.ErrorNumber, $_.ErrorText
    })
    throw "GUI compilation failed:`n$($messages -join "`n")"
}

if (-not (Test-Path -LiteralPath $resolvedOutputPath -PathType Leaf)) {
    throw "GUI compilation did not produce the expected EXE: $resolvedOutputPath"
}

$version = [Diagnostics.FileVersionInfo]::GetVersionInfo($resolvedOutputPath)
[pscustomobject]@{
    OutputPath = $resolvedOutputPath
    Version = $version.ProductVersion
    Bytes = (Get-Item -LiteralPath $resolvedOutputPath).Length
    IconPath = $iconPath
    MascotPath = $pngPath
}
