$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$BASE_URL = "https://coding.dashscope.aliyuncs.com/apps/anthropic"
$MODEL = "kimi-k2.5"
$API_KEY = $env:ANTHROPIC_API_KEY

if ([string]::IsNullOrWhiteSpace($API_KEY)) {
  $API_KEY = Read-Host "Enter your API key"
}

if ([string]::IsNullOrWhiteSpace($API_KEY)) {
  throw "A valid API key is required."
}

function Get-WingetExe {
  $cmd = Get-Command winget -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }

  $pkg = Get-AppxPackage -Name Microsoft.DesktopAppInstaller -ErrorAction SilentlyContinue |
    Sort-Object Version -Descending | Select-Object -First 1
  if ($pkg) {
    $exe = Join-Path $pkg.InstallLocation "winget.exe"
    if (Test-Path $exe) { return $exe }
  }

  return $null
}

$winget = Get-WingetExe
if (-not $winget) {
  Write-Host "[0/10] winget not found, installing..."
  $vclibs = Join-Path $env:TEMP "Microsoft.VCLibs.x64.14.00.Desktop.appx"
  $appins = Join-Path $env:TEMP "Microsoft.DesktopAppInstaller.msixbundle"

  Invoke-WebRequest -Uri "https://aka.ms/Microsoft.VCLibs.x64.14.00.Desktop.appx" -OutFile $vclibs
  try {
    Add-AppxPackage -Path $vclibs
  } catch {
    Write-Host "VCLibs install skipped or already present."
  }

  Invoke-WebRequest -Uri "https://aka.ms/getwinget" -OutFile $appins
  Add-AppxPackage -Path $appins

  Start-Sleep -Seconds 2
  $winget = Get-WingetExe
}

if (-not $winget) {
  throw "winget installation failed. Please check Windows policy settings and try again."
}

Write-Host "[1/10] Refreshing winget sources..."
try {
  & $winget source remove msstore | Out-Null
} catch {
  Write-Host "msstore source remove skipped."
}
& $winget source update | Out-Null

Write-Host "[2/10] Installing Node.js LTS..."
& $winget install -e --id OpenJS.NodeJS.LTS --source winget --accept-source-agreements --accept-package-agreements

Write-Host "[3/10] Installing Git for Windows..."
& $winget install -e --id Git.Git --source winget --accept-source-agreements --accept-package-agreements

$gitInstalled =
  (Test-Path "C:\Program Files\Git\cmd\git.exe") -or
  (Test-Path "C:\Program Files\Git\bin\git.exe") -or
  (Get-Command git -ErrorAction SilentlyContinue)

if (-not $gitInstalled) {
  Write-Host "winget Git install failed. Trying the domestic mirror..."
  Write-Host "Git installer download may take a few minutes. Please keep this window open."
  $gitInstaller = Join-Path $env:TEMP "Git-Setup.exe"
  Invoke-WebRequest -Uri "https://npmmirror.com/mirrors/git-for-windows/v2.44.0.windows.1/Git-2.44.0-64-bit.exe" -OutFile $gitInstaller
  Write-Host "Download complete. Installing Git silently..."
  Start-Process -FilePath $gitInstaller -ArgumentList "/VERYSILENT /NORESTART /NOCANCEL /SP- /CLOSEAPPLICATIONS /RESTARTAPPLICATIONS /COMPONENTS=""icons,ext\reg\shellhere,assoc,assoc_sh""" -Wait -NoNewWindow
}

Write-Host "[4/10] Refreshing PATH in the current session..."
$paths = @(
  "$env:ProgramFiles\nodejs",
  "$env:LOCALAPPDATA\Programs\nodejs",
  "C:\Program Files\Git\bin",
  "C:\Program Files\Git\cmd",
  "$env:APPDATA\npm"
)

foreach ($p in $paths) {
  if ((Test-Path $p) -and ($env:Path -notlike "*$p*")) {
    $env:Path += ";$p"
  }
}

$npmCmd = (Get-Command npm.cmd -ErrorAction SilentlyContinue).Source
if (-not $npmCmd) {
  foreach ($candidate in @("$env:ProgramFiles\nodejs\npm.cmd", "$env:LOCALAPPDATA\Programs\nodejs\npm.cmd")) {
    if (Test-Path $candidate) {
      $npmCmd = $candidate
      break
    }
  }
}

if (-not $npmCmd) {
  throw "npm.cmd not found. Reopen PowerShell and run the script again."
}

Write-Host "[5/10] Installing Claude Code..."
& $npmCmd config set registry https://registry.npmmirror.com | Out-Null
& $npmCmd config set fund false | Out-Null
& $npmCmd config set audit false | Out-Null
& $npmCmd i -g "@anthropic-ai/claude-code" --registry=https://registry.npmmirror.com

Write-Host "[6/10] Detecting Git Bash..."
$bashExe = @(
  "C:\Program Files\Git\bin\bash.exe",
  "C:\Program Files\Git\usr\bin\bash.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1

if (-not $bashExe) {
  throw "Git Bash (bash.exe) was not found."
}

Write-Host "[7/10] Writing environment variables..."
$vars = @{
  ANTHROPIC_BASE_URL = $BASE_URL
  ANTHROPIC_API_KEY = $API_KEY
  ANTHROPIC_MODEL = $MODEL
  CLAUDE_CODE_GIT_BASH_PATH = $bashExe
}

foreach ($k in $vars.Keys) {
  [Environment]::SetEnvironmentVariable($k, $vars[$k], "User")
  Set-Item "Env:$k" $vars[$k]
}

Write-Host "[8/10] Writing ~/.claude.json ..."
$cfgPath = Join-Path $env:USERPROFILE ".claude.json"
if (Test-Path $cfgPath) {
  try {
    $cfg = Get-Content $cfgPath -Raw | ConvertFrom-Json
  } catch {
    $cfg = [pscustomobject]@{}
  }
} else {
  $cfg = [pscustomobject]@{}
}

if ($cfg.PSObject.Properties.Name -contains "hasCompletedOnboarding") {
  $cfg.hasCompletedOnboarding = $true
} else {
  $cfg | Add-Member -NotePropertyName "hasCompletedOnboarding" -NotePropertyValue $true
}

$cfg | ConvertTo-Json -Depth 100 | Set-Content -Path $cfgPath -Encoding UTF8

Write-Host "[9/10] Disabling the PowerShell shim..."
$ps1Shim = Join-Path $env:APPDATA "npm\claude.ps1"
$ps1Bak = Join-Path $env:APPDATA "npm\claude.ps1.disabled"
if (Test-Path $ps1Shim) {
  if (Test-Path $ps1Bak) {
    Remove-Item $ps1Bak -Force
  }
  Rename-Item $ps1Shim "claude.ps1.disabled" -Force
}

Write-Host "[10/10] Verifying install..."
$claudeCmd = Join-Path $env:APPDATA "npm\claude.cmd"
if (-not (Test-Path $claudeCmd)) {
  $claudeCmd = (Get-Command claude.cmd -ErrorAction SilentlyContinue).Source
}

if (-not $claudeCmd) {
  throw "claude.cmd not found."
}

node -v
& $npmCmd -v
& $claudeCmd --version

Write-Host ""
Write-Host "Done. Close and reopen PowerShell, then run:"
Write-Host "claude --version"
Write-Host "claude"
