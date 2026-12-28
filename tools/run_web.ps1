# Local development only. The registered debug token stays in your Windows
# user profile, outside the repository. Never share this file or debug build.
param([switch]$Configure, [string]$FirebaseDefinesFile)
$ErrorActionPreference = 'Stop'
$dir = Join-Path $env:LOCALAPPDATA 'ZaraiSaathi'
$file = Join-Path $dir 'local-debug-defines.json'
if ($Configure -or $FirebaseDefinesFile -or -not (Test-Path $file)) {
    Write-Host 'Use an EXISTING registered web App Check debug token from Firebase Console.'
    $site = Read-Host 'Public reCAPTCHA Enterprise site key (Enter for existing ZaraiSaathi key)'
    if ([string]::IsNullOrWhiteSpace($site)) { $site = '6LeRRlIuAAAAAE0-WrT3h470pXdqrGKCKf_kUnne' }
    $secret = Read-Host 'Registered debug token (private; press Enter only to generate a browser token)' -AsSecureString
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secret)
    try { $token = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr).Trim() }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    # Preserve any existing compile-time Firebase options. FlutterFire-generated
    # lib/firebase_options.dart also works without a separate config file.
    $values = @{}
    $sources = @()
    if (Test-Path $file) { $sources += $file }
    if ($FirebaseDefinesFile) {
        $sources += (Resolve-Path $FirebaseDefinesFile).Path
    }
    foreach ($source in $sources) {
        $config = Get-Content -Raw -Path $source | ConvertFrom-Json
        foreach ($property in $config.PSObject.Properties) {
            if ($property.Name -like 'FIREBASE_*') {
                $values[$property.Name] = [string]$property.Value
            }
        }
    }
    $values.APPCHECK_DEBUG = 'true'
    $values.APPCHECK_WEB_ENTERPRISE = 'true'
    $values.APPCHECK_WEB_SITE_KEY = $site.Trim()
    $values.APPCHECK_DEBUG_TOKEN = $token
    $defines = $values | ConvertTo-Json
    [IO.File]::WriteAllText($file, $defines, (New-Object System.Text.UTF8Encoding($false)))
    Remove-Variable defines,values,config -ErrorAction SilentlyContinue
    Remove-Variable token -ErrorAction SilentlyContinue
}
Push-Location (Split-Path $PSScriptRoot -Parent)
try {
    # One fixed origin across sessions. Never use this script for hosting.
    flutter run -d chrome --web-hostname localhost --web-port 52871 "--dart-define-from-file=$file"
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} finally { Pop-Location }
