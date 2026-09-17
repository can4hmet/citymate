$ErrorActionPreference = 'Stop'
$helper = Join-Path (Split-Path $PSScriptRoot -Parent) 'make_dart_define.ps1'
$tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$testRoot = Join-Path $tempRoot ('citymate-dart-define-test-' + [Guid]::NewGuid().ToString('N'))
$encoding = New-Object Text.UTF8Encoding($false)
$passed = 0

function Assert-True([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw $Message }
}

function Write-Fixture([string]$Text) {
    [IO.File]::WriteAllText((Join-Path $testRoot '.env'), $Text, $encoding)
}

function Invoke-Helper {
    # Windows PowerShell represents native stderr as errors; capture expected
    # validation failures without terminating the test harness.
    $ErrorActionPreference = 'Continue'
    $script:helperOutput = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $helper `
        -EnvFile (Join-Path $testRoot '.env') -OutputFile (Join-Path $testRoot 'dart_define.json') 2>&1 | Out-String
    $script:helperExitCode = $LASTEXITCODE
}

function Assert-Rejected([string]$Text, [string]$Label, [string]$SensitiveValue = '') {
    $outputFile = Join-Path $testRoot 'dart_define.json'
    [IO.File]::WriteAllText($outputFile, 'preserve existing output', $encoding)
    Write-Fixture $Text
    Invoke-Helper
    Assert-True ($helperExitCode -ne 0) ($Label + ': expected rejection')
    Assert-True ([IO.File]::ReadAllText($outputFile) -ceq 'preserve existing output') ($Label + ': output was overwritten')
    if ($SensitiveValue) {
        Assert-True (-not $helperOutput.Contains($SensitiveValue)) ($Label + ': value appeared in diagnostics')
    }
    $script:passed++
}

function New-FakeJwt([string]$Role) {
    $payload = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes('{"role":"' + $Role + '"}')).TrimEnd('=').Replace('+', '-').Replace('/', '_')
    return 'eyJhbGciOiJIUzI1NiJ9.' + $payload + '.fake-signature'
}

try {
    Assert-True (Test-Path -LiteralPath $helper) 'Windows dart-define helper has not been implemented.'
    New-Item -ItemType Directory -Path $testRoot | Out-Null
    $fakeKey = 'sb_publishable_fake_$literal'
    Write-Fixture ("# fixture`r`n`r`nexport SUPABASE_URL = 'https://example.supabase.co' # comment`r`nSUPABASE_PUBLISHABLE_KEY=`"" + $fakeKey + "`"`r`nIGNORED=value`r`n")
    Invoke-Helper
    Assert-True ($helperExitCode -eq 0) 'Quoted CRLF fixture did not succeed.'
    $outputFile = Join-Path $testRoot 'dart_define.json'
    $json = [IO.File]::ReadAllText($outputFile) | ConvertFrom-Json
    Assert-True ($json.SUPABASE_URL -ceq 'https://example.supabase.co') 'URL was parsed incorrectly.'
    Assert-True ($json.SUPABASE_PUBLISHABLE_KEY -ceq $fakeKey) 'Key was expanded or changed.'
    Assert-True (@($json.PSObject.Properties).Count -eq 2) 'Unrelated variables were exported.'
    Assert-True (-not $helperOutput.Contains($fakeKey)) 'Successful run printed its key.'
    $bytes = [IO.File]::ReadAllBytes($outputFile)
    Assert-True (-not ($bytes.Length -ge 3 -and $bytes[0] -eq 239 -and $bytes[1] -eq 187 -and $bytes[2] -eq 191)) 'JSON contains a UTF-8 BOM.'
    $passed++

    $anon = New-FakeJwt 'anon'
    Write-Fixture ("SUPABASE_URL=http://127.0.0.1:54321`nSUPABASE_PUBLISHABLE_KEY=" + $anon)
    Invoke-Helper
    Assert-True ($helperExitCode -eq 0) 'Local URL or legacy anon key was rejected.'
    $passed++

    Assert-Rejected 'SUPABASE_URL=https://example.supabase.co' 'Missing key'
    Assert-Rejected "SUPABASE_URL=https://example.supabase.co`nSUPABASE_PUBLISHABLE_KEY='   '" 'Empty key'
    Assert-Rejected "SUPABASE_URL=http://example.supabase.co`nSUPABASE_PUBLISHABLE_KEY=sb_publishable_fake" 'Remote HTTP'
    $secret = 'sb_secret_fake_never_print_me'
    Assert-Rejected ("SUPABASE_URL=https://example.supabase.co`nSUPABASE_PUBLISHABLE_KEY=" + $secret) 'Secret key' $secret
    $serviceRole = New-FakeJwt 'service_role'
    Assert-Rejected ("SUPABASE_URL=https://example.supabase.co`nSUPABASE_PUBLISHABLE_KEY=" + $serviceRole) 'Service role JWT' $serviceRole
    Assert-Rejected "SUPABASE_URL=https://example.supabase.co`nSUPABASE_PUBLISHABLE_KEY='malformed_private_value" 'Malformed quote' 'malformed_private_value'

    $marker = Join-Path $testRoot 'must-not-exist'
    $expression = '$(New-Item -ItemType File -Path ''' + $marker + ''')'
    Write-Fixture ("SUPABASE_URL=https://example.supabase.co`nSUPABASE_PUBLISHABLE_KEY=" + $expression)
    Invoke-Helper
    Assert-True ($helperExitCode -eq 0) 'Literal expression fixture failed.'
    Assert-True (-not (Test-Path -LiteralPath $marker)) '.env content was executed.'
    $json = [IO.File]::ReadAllText($outputFile) | ConvertFrom-Json
    Assert-True ($json.SUPABASE_PUBLISHABLE_KEY -ceq $expression) 'Literal expression was modified.'
    $passed++

    # Copy only the helper into a fake checkout to prove defaults ignore the caller cwd.
    $fakeTools = Join-Path $testRoot 'checkout\tools'
    New-Item -ItemType Directory -Path $fakeTools | Out-Null
    Copy-Item -LiteralPath $helper -Destination (Join-Path $fakeTools 'make_dart_define.ps1')
    [IO.File]::WriteAllText((Join-Path $testRoot 'checkout\.env'), "SUPABASE_URL=https://example.supabase.co`nSUPABASE_PUBLISHABLE_KEY=sb_publishable_fake", $encoding)
    Push-Location $tempRoot
    try {
        $result = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $fakeTools 'make_dart_define.ps1') 2>&1 | Out-String
        Assert-True ($LASTEXITCODE -eq 0) 'Default paths failed from another cwd.'
        Assert-True (Test-Path -LiteralPath (Join-Path $testRoot 'checkout\dart_define.json')) 'Output was not written to the checkout root.'
    } finally { Pop-Location }
    $passed++

    Write-Output "$passed tests passed (PowerShell $($PSVersionTable.PSVersion))."
} finally {
    $resolvedTestRoot = [IO.Path]::GetFullPath($testRoot)
    $safePrefix = $tempRoot.TrimEnd('\') + '\citymate-dart-define-test-'
    if (-not $resolvedTestRoot.StartsWith($safePrefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Refusing cleanup outside the dedicated temporary test directory.'
    }
    if (Test-Path -LiteralPath $resolvedTestRoot) {
        Remove-Item -LiteralPath $resolvedTestRoot -Recurse -Force
    }
}
