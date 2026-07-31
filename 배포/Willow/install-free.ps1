[CmdletBinding()]
param(
    [string]$InstallPath = 'C:\WILLOW',
    [switch]$DryRun,
    [switch]$SkipOpenDCL,
    [switch]$ElevatedPhase
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$SourceRoot = (Resolve-Path -LiteralPath $PSScriptRoot).Path
$InstallPath = [System.IO.Path]::GetFullPath($InstallPath)
$FreeStartupPath = Join-Path $InstallPath 'WILLOW_FREE.LSP'

$OpenDCLVersion = '9.3.3.1'
$OpenDCLDisplayVersion = [version]'9.3.301'
$OpenDCLProductCode = '{4624C162-6B6D-48EE-9B56-8E7A9E8CB32A}'
$OpenDCLUrl = 'https://downloads.sourceforge.net/project/opendcl/Development/OpenDCL.Runtime.9.3.3.1.msi'
$OpenDCLSha256 = 'FF58FA78E8473D0DF279ACA2471F9A7919BFEA721609240630A1A2632D8490CB'

function Write-Step {
    param([string]$Message)
    Write-Host ('[Willow Free] ' + $Message)
}

function Test-Administrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Ensure-Directory {
    param([string]$Path)
    if (Test-Path -LiteralPath $Path) {
        return
    }
    if ($DryRun) {
        Write-Step ('Would create directory: {0}' -f $Path)
        return
    }
    New-Item -ItemType Directory -Path $Path -Force | Out-Null
}

function Copy-WillowFile {
    param(
        [string]$Source,
        [string]$Destination,
        [switch]$PreserveExisting
    )
    if (-not (Test-Path -LiteralPath $Source -PathType Leaf)) {
        throw "Required source file is missing: $Source"
    }
    if ([string]::Equals(
        [System.IO.Path]::GetFullPath($Source),
        [System.IO.Path]::GetFullPath($Destination),
        [StringComparison]::OrdinalIgnoreCase
    )) {
        return
    }
    if ($PreserveExisting -and (Test-Path -LiteralPath $Destination -PathType Leaf)) {
        Write-Step ('Preserving user data: {0}' -f $Destination)
        return
    }
    if ($DryRun) {
        Write-Step ('Would copy: {0} -> {1}' -f $Source, $Destination)
        return
    }
    Copy-Item -LiteralPath $Source -Destination $Destination -Force
}

function Install-WillowFiles {
    Ensure-Directory $InstallPath

    $rootFiles = @(
        'WIL_HISTORY.VLX',
        'WIL_INSTALL.VLX',
        'WIL_LINECONFIG.CFG',
        'WIL_LINECONFIG.VLX',
        'WIL_LICENSE_FREE.LSP',
        'WILLOW_FREE.LSP',
        'WIL_SHORTCUT_FREE.LSP',
        'WIL_SHORTCUT_FREE.DCL',
        'WIL_SHORTCUT_MODULES.DAT'
    )
    foreach ($name in $rootFiles) {
        Copy-WillowFile -Source (Join-Path $SourceRoot $name) -Destination (Join-Path $InstallPath $name)
    }

    $folderSpecs = @(
        [pscustomobject]@{ Name = 'BMP'; Patterns = @('*'); Preserve = $false },
        [pscustomobject]@{ Name = 'LSP'; Patterns = @('*.VLX', '*.fas'); Preserve = $false },
        [pscustomobject]@{ Name = 'MENU'; Patterns = @('willow.CUIX', 'willow.mnr', 'willow.mnu', 'willow.cui', 'willow.mnl'); Preserve = $false },
        [pscustomobject]@{ Name = 'SLB'; Patterns = @('*.SLB'); Preserve = $false },
        [pscustomobject]@{ Name = 'MEMORY'; Patterns = @('*.DAT'); Preserve = $true }
    )
    foreach ($spec in $folderSpecs) {
        $sourceDirectory = Join-Path $SourceRoot $spec.Name
        $destinationDirectory = Join-Path $InstallPath $spec.Name
        if (-not (Test-Path -LiteralPath $sourceDirectory -PathType Container)) {
            throw "Required source directory is missing: $sourceDirectory"
        }
        Ensure-Directory $destinationDirectory
        $copiedNames = @{}
        foreach ($pattern in $spec.Patterns) {
            foreach ($file in Get-ChildItem -LiteralPath $sourceDirectory -File -Filter $pattern) {
                $copyKey = $file.Name.ToLowerInvariant()
                if ($copiedNames.ContainsKey($copyKey)) {
                    continue
                }
                $copiedNames[$copyKey] = $true
                Copy-WillowFile -Source $file.FullName -Destination (Join-Path $destinationDirectory $file.Name) -PreserveExisting:$spec.Preserve
            }
        }
    }
}

function Backup-LegacyLicenseFiles {
    $legacyNames = @(
        'WIL_LICENSE.VLX',
        'WIL_LICENSE.fas',
        'WIL_LICENSE.prv',
        'WIL_LICENSECHE.FAS'
    )
    $existing = @(
        foreach ($name in $legacyNames) {
            $candidate = Join-Path $InstallPath $name
            if (Test-Path -LiteralPath $candidate -PathType Leaf) {
                $candidate
            }
        }
    )
    if ($existing.Count -eq 0) {
        return
    }

    $backupDirectory = Join-Path $InstallPath ('_legacy-license-backup\' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
    if ($DryRun) {
        foreach ($file in $existing) {
            Write-Step ('Would move legacy license file to backup: {0}' -f $file)
        }
        return
    }
    Ensure-Directory $backupDirectory
    foreach ($file in $existing) {
        Move-Item -LiteralPath $file -Destination $backupDirectory -Force
    }
    Write-Step ('Legacy license files backed up to: {0}' -f $backupDirectory)
}

function Backup-LegacyBootstrapFiles {
    $legacyNames = @(
        'WILLOW.VLX',
        'WIL_SHORTCUT.VLX'
    )
    $existing = @(
        foreach ($name in $legacyNames) {
            $candidate = Join-Path $InstallPath $name
            if (Test-Path -LiteralPath $candidate -PathType Leaf) {
                $candidate
            }
        }
    )
    if ($existing.Count -eq 0) {
        return
    }

    $backupDirectory = Join-Path $InstallPath ('_legacy-module-backup\' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
    if ($DryRun) {
        foreach ($file in $existing) {
            Write-Step ('Would move obsolete bootstrap module to backup: {0}' -f $file)
        }
        return
    }
    Ensure-Directory $backupDirectory
    foreach ($file in $existing) {
        Move-Item -LiteralPath $file -Destination $backupDirectory -Force
    }
    Write-Step ('Obsolete bootstrap modules backed up to: {0}' -f $backupDirectory)
}

function Get-OpenDCLInstalledVersion {
    $uninstallKey = "HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\$OpenDCLProductCode"
    if (-not (Test-Path -LiteralPath $uninstallKey)) {
        return $null
    }
    $displayVersion = (Get-ItemProperty -LiteralPath $uninstallKey -Name DisplayVersion -ErrorAction SilentlyContinue).DisplayVersion
    if ([string]::IsNullOrWhiteSpace($displayVersion)) {
        return $null
    }
    try {
        return [version]$displayVersion
    }
    catch {
        return $null
    }
}

function Install-OpenDCLRuntime {
    $installedVersion = Get-OpenDCLInstalledVersion
    if ($installedVersion -and $installedVersion -ge $OpenDCLDisplayVersion) {
        Write-Step ('OpenDCL Runtime {0} is already installed.' -f $installedVersion)
        return
    }
    if ($SkipOpenDCL) {
        Write-Warning 'OpenDCL installation was skipped. Legacy modules that depend on it may not work.'
        return
    }
    if ($DryRun) {
        Write-Step ('Would download, verify, and install OpenDCL Runtime {0}.' -f $OpenDCLVersion)
        return
    }

    $bundledMsi = Join-Path $SourceRoot ('third_party\OpenDCL.Runtime.{0}.msi' -f $OpenDCLVersion)
    if (Test-Path -LiteralPath $bundledMsi -PathType Leaf) {
        $msiPath = $bundledMsi
    }
    else {
        $msiPath = Join-Path ([System.IO.Path]::GetTempPath()) ('OpenDCL.Runtime.{0}.msi' -f $OpenDCLVersion)
        Write-Step ('Downloading official OpenDCL Runtime {0}...' -f $OpenDCLVersion)
        & curl.exe -L --fail --retry 3 --output $msiPath $OpenDCLUrl
        if ($LASTEXITCODE -ne 0) {
            throw "OpenDCL download failed with exit code $LASTEXITCODE."
        }
    }

    $actualHash = (Get-FileHash -LiteralPath $msiPath -Algorithm SHA256).Hash
    if ($actualHash -ne $OpenDCLSha256) {
        throw "OpenDCL SHA256 verification failed. Expected $OpenDCLSha256, got $actualHash."
    }
    $signature = Get-AuthenticodeSignature -LiteralPath $msiPath
    if ($signature.Status -ne 'Valid' -or -not $signature.SignerCertificate -or $signature.SignerCertificate.Subject -notmatch 'CN=ManuSoft') {
        throw 'OpenDCL Authenticode signature verification failed.'
    }

    $logPath = Join-Path $InstallPath 'opendcl-install.log'
    $arguments = '/i "{0}" /qn /norestart /L*v "{1}"' -f $msiPath, $logPath
    $process = Start-Process -FilePath 'msiexec.exe' -ArgumentList $arguments -Wait -PassThru -WindowStyle Hidden
    if ($process.ExitCode -notin @(0, 3010)) {
        throw "OpenDCL installation failed with exit code $($process.ExitCode). See $logPath."
    }
    Write-Step ('OpenDCL Runtime {0} installed.' -f $OpenDCLVersion)
}

function Get-AutoCADProfilePaths {
    $autoCadRoot = 'HKCU:\Software\Autodesk\AutoCAD'
    if (-not (Test-Path -LiteralPath $autoCadRoot)) {
        return @()
    }
    $result = @()
    foreach ($release in Get-ChildItem -LiteralPath $autoCadRoot -ErrorAction SilentlyContinue) {
        if ($release.PSChildName -notlike 'R*') {
            continue
        }
        foreach ($product in Get-ChildItem -LiteralPath $release.PSPath -ErrorAction SilentlyContinue) {
            if ($product.PSChildName -notlike 'ACAD-*') {
                continue
            }
            $profilesPath = Join-Path $product.PSPath 'Profiles'
            if (-not (Test-Path -LiteralPath $profilesPath)) {
                continue
            }
            foreach ($profile in Get-ChildItem -LiteralPath $profilesPath -ErrorAction SilentlyContinue) {
                $result += $profile.PSPath
            }
        }
    }
    return $result
}

function Get-RegistryValueSafe {
    param([string]$Path, [string]$Name)
    if (-not (Test-Path -LiteralPath $Path)) {
        return $null
    }
    try {
        return (Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction Stop).$Name
    }
    catch {
        return $null
    }
}

function Get-StartupValues {
    param([string]$StartupKey)
    if (-not (Test-Path -LiteralPath $StartupKey)) {
        return @()
    }
    $properties = (Get-ItemProperty -LiteralPath $StartupKey).PSObject.Properties
    return @(
        foreach ($property in $properties) {
            if ($property.Name -match '^\d+Startup$') {
                [pscustomobject]@{ Name = $property.Name; Value = [string]$property.Value }
            }
        }
    )
}

function Merge-PathList {
    param([AllowNull()][string]$CurrentValue, [string[]]$RequiredPaths)
    $items = New-Object System.Collections.Generic.List[string]
    if (-not [string]::IsNullOrWhiteSpace($CurrentValue)) {
        foreach ($item in ($CurrentValue -split ';')) {
            $trimmed = $item.Trim()
            if (-not [string]::IsNullOrWhiteSpace($trimmed)) {
                $items.Add($trimmed)
            }
        }
    }
    foreach ($required in $RequiredPaths) {
        $exists = $false
        foreach ($item in $items) {
            if ([string]::Equals($item.TrimEnd('\'), $required.TrimEnd('\'), [StringComparison]::OrdinalIgnoreCase)) {
                $exists = $true
                break
            }
        }
        if (-not $exists) {
            $items.Add($required)
        }
    }
    return ($items -join ';')
}

function Get-OpenDCLSearchPaths {
    $paths = New-Object System.Collections.Generic.List[string]
    $knownPaths = New-Object System.Collections.Generic.HashSet[string] ([StringComparer]::OrdinalIgnoreCase)

    $commonProgramFilesX86 = [Environment]::GetEnvironmentVariable('CommonProgramFiles(x86)')
    if ([string]::IsNullOrWhiteSpace($commonProgramFilesX86)) {
        $programFilesX86 = [Environment]::GetFolderPath([Environment+SpecialFolder]::ProgramFilesX86)
        if (-not [string]::IsNullOrWhiteSpace($programFilesX86)) {
            $commonProgramFilesX86 = Join-Path $programFilesX86 'Common Files'
        }
    }
    if (-not [string]::IsNullOrWhiteSpace($commonProgramFilesX86)) {
        $defaultPath = Join-Path $commonProgramFilesX86 'OpenDCL'
        if ((Test-Path -LiteralPath $defaultPath -PathType Container) -and $knownPaths.Add($defaultPath)) {
            $paths.Add($defaultPath)
        }
    }

    $autoCadRoots = @(
        'HKLM:\SOFTWARE\Autodesk\AutoCAD',
        'HKLM:\SOFTWARE\WOW6432Node\Autodesk\AutoCAD'
    )
    foreach ($autoCadRoot in $autoCadRoots) {
        if (-not (Test-Path -LiteralPath $autoCadRoot)) {
            continue
        }
        foreach ($release in Get-ChildItem -LiteralPath $autoCadRoot -ErrorAction SilentlyContinue) {
            if ($release.PSChildName -notlike 'R*') {
                continue
            }
            foreach ($product in Get-ChildItem -LiteralPath $release.PSPath -ErrorAction SilentlyContinue) {
                if ($product.PSChildName -notlike 'ACAD-*') {
                    continue
                }
                $openDclKey = Join-Path $product.PSPath 'Applications\OpenDCL'
                $loader = Get-RegistryValueSafe -Path $openDclKey -Name 'Loader'
                if ([string]::IsNullOrWhiteSpace($loader)) {
                    continue
                }
                $loaderDirectory = Split-Path -Parent $loader
                if (
                    -not [string]::IsNullOrWhiteSpace($loaderDirectory) -and
                    (Test-Path -LiteralPath $loaderDirectory -PathType Container) -and
                    $knownPaths.Add($loaderDirectory)
                ) {
                    $paths.Add($loaderDirectory)
                }
            }
        }
    }
    return @($paths)
}

function Ensure-RegistryKey {
    param([string]$Path)
    if (Test-Path -LiteralPath $Path) {
        return
    }
    if (-not $DryRun) {
        New-Item -Path $Path -Force | Out-Null
    }
}

function Set-RegistryValue {
    param(
        [string]$Path,
        [string]$Name,
        [string]$Value,
        [Microsoft.Win32.RegistryValueKind]$Type
    )
    if ($DryRun) {
        Write-Step ('Would set registry value: {0}\{1}' -f $Path, $Name)
        return
    }
    Ensure-RegistryKey $Path
    New-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -PropertyType $Type -Force | Out-Null
}

function Configure-AutoCADProfiles {
    $profilePaths = @(Get-AutoCADProfilePaths)
    if ($profilePaths.Count -eq 0) {
        Write-Warning 'No AutoCAD user profile was found. Start AutoCAD once, then run this installer again.'
        return
    }

    $supportPaths = @(
        $InstallPath,
        (Join-Path $InstallPath 'LSP'),
        (Join-Path $InstallPath 'BMP'),
        (Join-Path $InstallPath 'MEMORY'),
        (Join-Path $InstallPath 'MENU'),
        (Join-Path $InstallPath 'SLB')
    )
    $trustedPaths = @($supportPaths)
    $openDclPaths = @(Get-OpenDCLSearchPaths)
    if ($openDclPaths.Count -gt 0) {
        $trustedPaths += $openDclPaths
        foreach ($openDclPath in $openDclPaths) {
            Write-Step ('OpenDCL trusted path: {0}' -f $openDclPath)
        }
    }
    else {
        Write-Warning 'OpenDCL runtime folder was not found. Willow paths will still be configured.'
    }
    $willowStartupNames = @(
        'WILLOW.VLX',
        'WIL_HISTORY.VLX',
        'WIL_INSTALL.VLX',
        'WIL_LICENSE.VLX',
        'WIL_LICENSE.FAS',
        'WIL_LICENSECHE.FAS',
        'WIL_LINECONFIG.VLX',
        'WIL_SHORTCUT.VLX',
        'WILLOW_FREE.LSP'
    )

    $states = @(
        foreach ($profilePath in $profilePaths) {
            $generalKey = Join-Path $profilePath 'General'
            $variablesKey = Join-Path $profilePath 'Variables'
            $startupKey = Join-Path $profilePath 'Dialogs\Appload\Startup'
            [pscustomobject]@{
                ProfilePath = $profilePath
                GeneralKey = $generalKey
                VariablesKey = $variablesKey
                StartupKey = $startupKey
                ACAD = Get-RegistryValueSafe -Path $generalKey -Name 'ACAD'
                TRUSTEDPATHS = Get-RegistryValueSafe -Path $variablesKey -Name 'TRUSTEDPATHS'
                StartupValues = @(Get-StartupValues -StartupKey $startupKey)
            }
        }
    )

    if (-not $DryRun) {
        $backupRoot = Join-Path ([Environment]::GetFolderPath([Environment+SpecialFolder]::LocalApplicationData)) 'WillowFree'
        $backupDirectory = Join-Path $backupRoot 'install-backups'
        Ensure-Directory $backupDirectory
        $backupPath = Join-Path $backupDirectory ('install-backup-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json')
        [pscustomobject]@{
            CreatedAt = (Get-Date).ToString('o')
            InstallPath = $InstallPath
            Profiles = $states
        } | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $backupPath -Encoding UTF8
        Write-Step ('AutoCAD profile backup written to: {0}' -f $backupPath)
    }

    foreach ($state in $states) {
        $newAcad = Merge-PathList -CurrentValue $state.ACAD -RequiredPaths $supportPaths
        $newTrusted = Merge-PathList -CurrentValue $state.TRUSTEDPATHS -RequiredPaths $trustedPaths
        Set-RegistryValue -Path $state.GeneralKey -Name 'ACAD' -Value $newAcad -Type ExpandString
        Set-RegistryValue -Path $state.VariablesKey -Name 'TRUSTEDPATHS' -Value $newTrusted -Type String

        $usedNumbers = New-Object System.Collections.Generic.HashSet[int]
        foreach ($startup in $state.StartupValues) {
            if ($startup.Name -match '^(\d+)Startup$') {
                [void]$usedNumbers.Add([int]$Matches[1])
            }
            $baseName = [System.IO.Path]::GetFileName($startup.Value.Trim('"')).ToUpperInvariant()
            if ($willowStartupNames -contains $baseName) {
                if ($DryRun) {
                    Write-Step ('Would remove old Willow startup entry: {0}' -f $startup.Value)
                }
                else {
                    Remove-ItemProperty -LiteralPath $state.StartupKey -Name $startup.Name -ErrorAction SilentlyContinue
                }
                if ($startup.Name -match '^(\d+)Startup$') {
                    [void]$usedNumbers.Remove([int]$Matches[1])
                }
            }
        }

        $startupNumber = 1
        while ($usedNumbers.Contains($startupNumber)) {
            $startupNumber++
        }
        [void]$usedNumbers.Add($startupNumber)
        $highestStartupNumber = ($usedNumbers | Measure-Object -Maximum).Maximum
        $startupName = "$($startupNumber)Startup"
        if ($DryRun) {
            Write-Step ('Would add free startup entry: {0}' -f $FreeStartupPath)
            Write-Step ('Would set NumStartup to: {0}' -f $highestStartupNumber)
        }
        else {
            Ensure-RegistryKey $state.StartupKey
            New-ItemProperty -LiteralPath $state.StartupKey -Name $startupName -Value $FreeStartupPath -PropertyType String -Force | Out-Null
            New-ItemProperty -LiteralPath $state.StartupKey -Name 'NumStartup' -Value ([string]$highestStartupNumber) -PropertyType String -Force | Out-Null
        }
    }
}

try {
    Write-Step ('Source: {0}' -f $SourceRoot)
    Write-Step ('Target: {0}' -f $InstallPath)
    if ($DryRun) {
        Write-Step 'Dry-run mode: no files or registry values will be changed.'
    }

    if (-not $DryRun -and -not $ElevatedPhase -and -not (Test-Administrator)) {
        Write-Step 'Administrator permission is required for the program files and OpenDCL.'
        Write-Step 'Requesting elevation for the machine installation phase...'
        $arguments = '-NoProfile -ExecutionPolicy Bypass -File "{0}" -InstallPath "{1}" -ElevatedPhase' -f $PSCommandPath, $InstallPath
        if ($SkipOpenDCL) {
            $arguments += ' -SkipOpenDCL'
        }
        $process = Start-Process -FilePath 'powershell.exe' -ArgumentList $arguments -Verb RunAs -Wait -PassThru
        if ($process.ExitCode -ne 0) {
            throw "Elevated installation failed with exit code $($process.ExitCode)."
        }

        Write-Step 'Configuring AutoCAD for the Windows user who started the installer...'
        Configure-AutoCADProfiles
        Write-Step 'Installation completed.'
        Write-Host 'Close every AutoCAD window, start AutoCAD again, and run WILLOW_FREE_STATUS.'
        exit 0
    }

    Install-WillowFiles
    Backup-LegacyLicenseFiles
    Backup-LegacyBootstrapFiles
    Install-OpenDCLRuntime
    if (-not $ElevatedPhase) {
        Configure-AutoCADProfiles
    }

    if ($ElevatedPhase) {
        Write-Step 'Machine installation phase completed.'
    }
    else {
        Write-Step 'Installation completed.'
        Write-Host 'Close every AutoCAD window, start AutoCAD again, and run WILLOW_FREE_STATUS.'
    }
    exit 0
}
catch {
    Write-Error $_
    exit 1
}
