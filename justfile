set shell := ["pwsh", "-NoProfile", "-Command"]
# Without this, comments inside recipes are echoed (and run) like commands.
set ignore-comments := true

# List the recipes.
default:
  @just --list

# Full install, picker included.
install *args:
  ./install.ps1 {{args}}

# Pull this repo and the cloned config repos, update packages (topgrade if installed, else Scoop), re-apply.
update:
  git pull --ff-only
  Get-ChildItem repos -Directory -ErrorAction SilentlyContinue | ForEach-Object { git -C $_.FullName pull --ff-only }
  # Scoop skips updating AutoHotkey while the win-key script runs it; install.ps1 restarts the script.
  # home/topgrade/topgrade.toml does the same, but this also covers the plain Scoop fallback.
  Get-Process AutoHotkey* -ErrorAction SilentlyContinue | Where-Object Path -like (Join-Path ($env:SCOOP ?? "$HOME\scoop") 'apps\autohotkey\*') | Stop-Process
  if (Get-Command topgrade -ErrorAction SilentlyContinue) { topgrade } else { scoop update * }
  ./install.ps1 -unattended

# Check packages, PATH, links, environment, repos and startup items without changing anything.
doctor:
  ./doctor.ps1

# Re-open the optional package picker.
pick:
  ./install.ps1 -reselect

# Re-apply links and environment variables only.
link:
  ./install.ps1 -unattended -only links,environment

# Remove the links and environment variables and restore the backups.
[confirm]
uninstall:
  ./uninstall.ps1

# Run PSScriptAnalyzer over the repo's PowerShell files.
lint:
  if (Get-Module -ListAvailable PSScriptAnalyzer) { Get-ChildItem -Recurse -Include *.ps1,*.psm1,*.psd1 | Where-Object { $_.FullName -notmatch '[\\/](repos|\.git)[\\/]' } | ForEach-Object { Invoke-ScriptAnalyzer -Path $_.FullName -Settings ./PSScriptAnalyzerSettings.psd1 } } else { Write-Warning 'PSScriptAnalyzer is not installed: Install-Module PSScriptAnalyzer -Scope CurrentUser' }
