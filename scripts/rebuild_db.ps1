param(
    [string]$DbHost = "localhost",
    [int]$Port = 5432,
    [string]$DbName = "hotel",
    [string]$User = "hotel_app",
    [string]$Password = "strong_password",
    [ValidateSet("rebuild","seed")]
    [string]$Action = "seed", # default to seed to be safe
    [string]$SeedFile = ""
)

# Resolve paths relative to this script
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RootDir = Split-Path -Parent $ScriptDir
$DatabaseSql = Join-Path $RootDir "database.sql"
$DefaultSeed = Join-Path $RootDir "seeds/dream_hotels_seed.sql"

# Resolve psql command (PATH or common install dirs)
$PsqlCmd = "psql"
$PsqlFound = Get-Command $PsqlCmd -ErrorAction SilentlyContinue
if (-not $PsqlFound) {
    $candidates = @(
        "C:\\Program Files\\PostgreSQL\\*\\bin\\psql.exe",
        "C:\\Program Files (x86)\\PostgreSQL\\*\\bin\\psql.exe"
    )
    $psqlPaths = @()
    foreach ($glob in $candidates) {
        $found = Get-ChildItem -Path $glob -ErrorAction SilentlyContinue
        if ($found) { $psqlPaths += $found }
    }
    if ($psqlPaths.Count -gt 0) {
        $PsqlCmd = ($psqlPaths | Sort-Object FullName -Descending | Select-Object -First 1).FullName
        Write-Host "Using psql at: $PsqlCmd"
    } else {
        Write-Error "psql not found. Install PostgreSQL client or add psql to PATH."
        exit 1
    }
}

if ($Action -eq "rebuild") {
    if (-not (Test-Path $DatabaseSql)) { Write-Error "database.sql not found at $DatabaseSql"; exit 1 }
    Write-Host "Rebuilding database '$DbName' on ${DbHost}:$Port as $User ..."
    $env:PGPASSWORD = $Password
    & $PsqlCmd -h $DbHost -p $Port -U $User -d $DbName -f $DatabaseSql
    $LASTEXITCODE = $?
    Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
}
elseif ($Action -eq "seed") {
    $SeedToRun = if ($SeedFile) { $SeedFile } else { $DefaultSeed }
    if (-not (Test-Path $SeedToRun)) { Write-Error "Seed file not found at $SeedToRun"; exit 1 }
    Write-Host "Seeding Dream hotels into '$DbName' on ${DbHost}:$Port as $User ..."
    $env:PGPASSWORD = $Password
    & $PsqlCmd -h $DbHost -p $Port -U $User -d $DbName -f $SeedToRun
    $LASTEXITCODE = $?
    Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
}
else {
    Write-Host "Usage: .\\rebuild_db.ps1 [-DbHost localhost] [-Port 5432] [-DbName hotel] [-User hotel_app] [-Password strong_password] [-Action rebuild|seed] [-SeedFile path]"
    exit 1
}