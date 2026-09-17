#requires -Version 5.1
<#
Creates Flutter's dart_define.json from the two public client settings in .env.
Values are read as text: shell expressions and variable references are never run.
Default paths are relative to this checkout, independent of the caller's directory.
#>
[CmdletBinding()]
param(
    [string]$EnvFile,
    [string]$OutputFile
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path $PSScriptRoot -Parent
if (-not $EnvFile) { $EnvFile = Join-Path $repoRoot '.env' }
if (-not $OutputFile) { $OutputFile = Join-Path $repoRoot 'dart_define.json' }

function Stop-Configuration([string]$Message) {
    [Console]::Error.WriteLine($Message)
    exit 1
}

try {
    $lines = [IO.File]::ReadAllLines($EnvFile)
} catch {
    Stop-Configuration 'Cannot read .env. Copy .env.example to .env and fill in the public client settings.'
}

$settings = @{}
foreach ($line in $lines) {
    if ($line -cnotmatch '^\s*(?:export\s+)?(SUPABASE_URL|SUPABASE_PUBLISHABLE_KEY)\s*=\s*(.*)$') {
        continue
    }
    $name = $Matches[1]
    $value = $Matches[2].Trim()
    if ($settings.ContainsKey($name)) {
        Stop-Configuration "Duplicate setting: $name. Keep one assignment."
    }
    if ($value.StartsWith("'")) {
        if ($value -cnotmatch "^'([^']*)'\s*(?:#.*)?$") {
            Stop-Configuration "Invalid quotes in $name. Use one complete quoted value."
        }
        $value = $Matches[1]
    } elseif ($value.StartsWith('"')) {
        if ($value -cnotmatch '^"((?:\\.|[^"\\])*)"\s*(?:#.*)?$') {
            Stop-Configuration "Invalid quotes in $name. Use one complete quoted value."
        }
        # Only quote/backslash escapes are decoded; no variable or command expansion.
        $value = $Matches[1] -creplace '\\(["\\])', '$1'
    } else {
        $value = ($value -creplace '\s+#.*$', '').Trim()
    }
    $settings[$name] = $value.Trim()
}

foreach ($name in @('SUPABASE_URL', 'SUPABASE_PUBLISHABLE_KEY')) {
    if (-not $settings.ContainsKey($name) -or [string]::IsNullOrWhiteSpace($settings[$name])) {
        Stop-Configuration "Missing or empty setting: $name."
    }
}

[Uri]$parsedUrl = $null
if (-not [Uri]::TryCreate($settings['SUPABASE_URL'], [UriKind]::Absolute, [ref]$parsedUrl) -or
    [string]::IsNullOrWhiteSpace($parsedUrl.Host) -or $parsedUrl.UserInfo -or
    ($parsedUrl.Scheme -ne 'https' -and -not ($parsedUrl.Scheme -eq 'http' -and $parsedUrl.IsLoopback))) {
    Stop-Configuration 'SUPABASE_URL must use HTTPS, or HTTP for a local development server.'
}

$key = $settings['SUPABASE_PUBLISHABLE_KEY']
if ($key.StartsWith('sb_secret_', [StringComparison]::OrdinalIgnoreCase)) {
    Stop-Configuration 'Server secret keys cannot be embedded in the app. Use a publishable or legacy anon key.'
}
$segments = $key.Split('.')
if ($segments.Length -eq 3) {
    try {
        $payload = $segments[1].Replace('-', '+').Replace('_', '/')
        $payload = $payload.PadRight($payload.Length + ((4 - $payload.Length % 4) % 4), '=')
        $claims = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($payload)) | ConvertFrom-Json
    } catch {
        Stop-Configuration 'Cannot read the JWT key. Use a valid publishable or legacy anon key.'
    }
    if ($claims.role -eq 'service_role') {
        Stop-Configuration 'Service-role keys cannot be embedded in the app. Use a publishable or legacy anon key.'
    }
}

# Validation completes before opening the output, so invalid input preserves it.
try {
    $json = [ordered]@{
        SUPABASE_URL = $settings['SUPABASE_URL']
        SUPABASE_PUBLISHABLE_KEY = $key
    } | ConvertTo-Json
    [IO.File]::WriteAllText($OutputFile, $json + [Environment]::NewLine, (New-Object Text.UTF8Encoding($false)))
} catch {
    Stop-Configuration 'Cannot write dart_define.json. Check the output directory and file permissions.'
}
Write-Output 'dart_define.json written. Public client settings were not printed.'
