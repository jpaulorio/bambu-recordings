$ErrorActionPreference = "Stop"
$project = Split-Path -Parent $PSScriptRoot
$scratch = Join-Path ([IO.Path]::GetTempPath()) ("bambu-web-" + [Guid]::NewGuid())
New-Item -ItemType Directory -Path $scratch | Out-Null

function Invoke-Checked($Program, [string[]]$Arguments) {
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Program failed with exit code $LASTEXITCODE"
    }
}

function Install-Runtime($Url, $Name) {
    $installer = Join-Path $scratch $Name
    Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $installer
    Invoke-Checked "powershell.exe" @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installer)
}

Push-Location $project
try {
    $bunHome = if ($env:BUN_INSTALL) { $env:BUN_INSTALL } else { Join-Path $env:USERPROFILE ".bun" }
    $env:Path = (Join-Path $bunHome "bin") + ";" + $env:Path
    if (-not (Get-Command bun -ErrorAction SilentlyContinue)) {
        Install-Runtime "https://bun.com/install.ps1" "bun-install.ps1"
    }
    Invoke-Checked "bun" @("--version")

    $python = Join-Path $project ".venv\Scripts\python.exe"
    if (-not (Test-Path $python) -or
        -not (& $python -c "import pip, sys; print(sys.version_info >= (3, 9))" 2>$null | Where-Object { $_ -eq "True" })) {
        $env:Path = (Join-Path $env:USERPROFILE ".local\bin") + ";" + $env:Path
        if (-not (Get-Command uv -ErrorAction SilentlyContinue)) {
            $env:UV_NO_MODIFY_PATH = "1"
            Install-Runtime "https://astral.sh/uv/install.ps1" "uv-install.ps1"
        }
        Invoke-Checked "uv" @("python", "install", "3.12")
        $managedPython = & uv python find --managed-python 3.12
        if ($LASTEXITCODE -ne 0) { throw "Could not locate the installed Python." }
        Invoke-Checked $managedPython @("-m", "venv", "--clear", ".venv")
    }

    Invoke-Checked $python @("-m", "pip", "install", "--disable-pip-version-check", "-r", "requirements.txt")
    Invoke-Checked $python @("scripts/validate_web.py")
    Invoke-Checked "bun" @("install", "--frozen-lockfile")
    Invoke-Checked "bun" @("run", "check")
    Invoke-Checked "bun" @("run", "build")
    Write-Host "Ready. Run bun run start and open http://127.0.0.1:3210."
}
finally {
    Pop-Location
    Remove-Item -LiteralPath $scratch -Recurse -Force
}
