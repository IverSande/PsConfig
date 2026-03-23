function localpack {
    param(
        [string]$ProjectPath = ".",
        [string]$OutputDirectory = "$env:USERPROFILE\LocalNugets",
        [string]$Configuration = "Release",
        [string]$VersionSuffix = "-local",
        [bool]$Clean = $true,
        [string]$Version = $null,
        [switch]$Install
    )

    if ($Install) {
        Write-Output "Checking if 'Local Packages' feed already exists"
        $nugetConfigPath = "$env:APPDATA\NuGet\NuGet.Config"
        if (-not (Test-Path -Path $nugetConfigPath)) {
            Write-Output "Creating NuGet.Config file at $nugetConfigPath"
            [xml]$nugetConfig = New-Object xml
            $nugetConfig.LoadXml("<configuration><packageSources></packageSources></configuration>")
        }
        else {
            [xml]$nugetConfig = Get-Content -Path $nugetConfigPath -Raw | Out-String
        }

        $packageSources = $nugetConfig.configuration.packageSources
        if (-not $packageSources) {
            $packageSources = $nugetConfig.CreateElement("packageSources")
            $nugetConfig.configuration.AppendChild($packageSources) | Out-Null
        }

        $localSource = $packageSources.SelectSingleNode("add[@key='Local Packages']")
        if ($localSource) {
            Write-Output "'Local Packages' feed already exists. No changes made."
        }
        else {
            Write-Output "Adding $OutputDirectory as a local NuGet feed called 'Local Packages'"
            $newSource = $packageSources.CreateElement("add")
            $newSource.SetAttribute("key", "Local Packages")
            $newSource.SetAttribute("value", $OutputDirectory)
            $packageSources.AppendChild($newSource) | Out-Null
            $nugetConfig.Save($nugetConfigPath)
            Write-Output "Local Packages feed added to NuGet.Config"
        }
        return
    }

    $projectFile = Get-ChildItem -Path $ProjectPath -Filter *.csproj | Select-Object -First 1
    if (-not $projectFile) {
        Write-Error "No .csproj file found in the specified path: $ProjectPath"
        return
    }

    $projectName = [System.IO.Path]::GetFileNameWithoutExtension($projectFile.Name)

    $nugetCachePath = "$env:USERPROFILE\.nuget\packages\$projectName"

    if (Test-Path -Path $nugetCachePath) {
        Write-Output "Deleting existing NuGet package directory: $nugetCachePath"
        Remove-Item -Recurse -Force -Path $nugetCachePath
    }
    else {
        Write-Output "No existing package directory found for $projectName in ~/.nuget/packages."
    }

    if ($Clean) {
        dotnet clean $ProjectPath --configuration $Configuration
    }

    $versionArg = $Version ? "/p:Version=$Version" : ""

    if (-not $Version) {
        $csprojContent = Get-Content -Path $projectFile.FullName
        $csprojVersion = [regex]::Match($csprojContent, '<Version>(.*?)</Version>').Groups[1].Value
        if ($csprojVersion) {
            $Version = $csprojVersion
            $Version = $Version -replace "\$\(.+?\)", ""
            Write-Output "Version determined from .csproj file: $Version"
        }
        else {
            Write-Output "No version found in .csproj file. Using default version suffix."
        }
    }
    else {
        Write-Output "Version provided as input: $Version"
    }

    if ($Version -and $VersionSuffix) {
        $Version = "$Version$VersionSuffix"
    }

    Write-Output "Packing `"$projectName $Version`" to $OutputDirectory"
    dotnet pack $ProjectPath -o $OutputDirectory -p:IncludeSymbols=true -p:SymbolPackageFormat=snupkg --configuration $Configuration $versionArg --version-suffix $VersionSuffix
}
