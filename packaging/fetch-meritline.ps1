# Downloads the pinned Meritline release into a Windows release folder:
#   <target>\bin\mods\Achievements.dll and its license/notice files.
# The engine's built-in mods loader picks up bin\mods\Achievements.dll at startup.
#
# Meritline: https://github.com/iamdopamine/Meritline (v1.6.0)
# Code is MIT licensed. Achievement names and conditions are based on
# community GTA Wiki content (CC BY-SA 3.0); achievement artwork belongs to
# its respective copyright holders. Notice files are installed beside the DLL.

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$TargetDir,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$releaseTag = 'v1.6.0'
$baseUrl = "https://github.com/iamdopamine/Meritline/releases/download/$releaseTag"
$pinned = [ordered]@{
    'Achievements.dll'        = '7835657778bcb8a937870736f707af32d21a57dd2bceff053882e760b8f5ccf3'
    'Achievements.dll.sha256' = '7ac404cad95ac3769e92fd8bbd9731ef0144e9e9117fb8bce780fe27d75d97c6'
    'LICENSE-MinHook.txt'     = '0e7920fd261ee46765dd19db37dfb675c490dd96569944941d84003e84e9906d'
    'LICENSE-OpenSans.txt'    = 'cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30'
    'NOTICE-OpenSans.txt'     = 'f0314a70cf089bab5d1b4a6967f06486cd241433ff4f0207a3ce499fbddfaeb1'
    'OFL-Montserrat.txt'      = '8b7141c03fa4f8d44e6345d5d4931709290f0f67875e452e95ac1fd3a027802e'
    'OFL-Oswald.txt'          = '0fd731a904b729a4e02eaf5e8ebd06783edd9abe400e8882760160230675b652'
    'release-tag.txt'         = '01537f435b1bdac289b1928f483b55275926048ac80d284f074e867ffd1174cd'
}

function Get-Sha256([string]$Path) {
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

# Windows PowerShell 5.1 may default to older TLS versions on some systems.
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
}
catch {
}

$releaseRoot = (Resolve-Path -LiteralPath $TargetDir -ErrorAction Stop).Path
$modsDir = Join-Path $releaseRoot 'bin\mods'
$tmpDir = Join-Path ([IO.Path]::GetTempPath()) ('meritline-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmpDir | Out-Null

try {
    $downloaded = @{}
    foreach ($name in $pinned.Keys) {
        $dest = Join-Path $tmpDir $name
        $url = "$baseUrl/$name"
        Write-Host "Fetching $name from Meritline $releaseTag..."
        Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing
        $actual = Get-Sha256 $dest
        if ($actual -ne $pinned[$name]) {
            throw "SHA-256 mismatch for ${name}: expected $($pinned[$name]), got $actual"
        }
        $downloaded[$name] = $dest
    }

    New-Item -ItemType Directory -Force -Path $modsDir | Out-Null
    foreach ($name in $pinned.Keys) {
        $dest = Join-Path $modsDir $name
        if (Test-Path -LiteralPath $dest) {
            $existing = Get-Sha256 $dest
            if ($existing -eq $pinned[$name]) {
                Write-Host "Already present: bin\mods\$name"
                continue
            }
            if (-not $Force) {
                throw "bin\mods\$name differs from the pinned Meritline $releaseTag file (use -Force to replace it)."
            }
        }
        Copy-Item -LiteralPath $downloaded[$name] -Destination $dest -Force
        Write-Host "Installed bin\mods\$name ($($pinned[$name]))"
    }
    Write-Host "Meritline $releaseTag installed into $modsDir"
}
finally {
    if (Test-Path -LiteralPath $tmpDir) {
        Remove-Item -LiteralPath $tmpDir -Recurse -Force
    }
}
