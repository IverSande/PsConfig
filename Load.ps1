# PsConfig Loader
# This script loads all PowerShell configuration from the PsConfig directory

$PsConfigRoot = $PSScriptRoot

# Load all functions
Get-ChildItem -Path "$PsConfigRoot\Functions\*.ps1" | ForEach-Object {
    . $_.FullName
}

# Load aliases
. "$PsConfigRoot\Aliases.ps1"
