# Cleanup Script - Remove Unnecessary Files Before Transfer
# Run this script to prepare your project for transfer

Write-Host ""
Write-Host "CLEANING UP PROJECT FOR TRANSFER" -ForegroundColor Cyan
Write-Host "============================================================"

# List of files to delete
$filesToDelete = @(
    "check_password.py",
    "get_admin_info.py",
    "reset_admin_password.py",
    "reset_rahul_password.py",
    "migrate_passwords.py",
    "apply_rls.py",
    "test_rls.py",
    "create_missing_view.py"
)

# Delete testing scripts
Write-Host ""
Write-Host "Deleting testing scripts..." -ForegroundColor Yellow
foreach ($file in $filesToDelete) {
    if (Test-Path $file) {
        Remove-Item $file -Force
        Write-Host "  Deleted: $file" -ForegroundColor Green
    } else {
        Write-Host "  Not found: $file" -ForegroundColor Gray
    }
}

# Delete Python cache
Write-Host ""
Write-Host "Deleting Python cache..." -ForegroundColor Yellow
if (Test-Path "__pycache__") {
    Remove-Item -Recurse -Force "__pycache__"
    Write-Host "  Deleted: __pycache__/" -ForegroundColor Green
} else {
    Write-Host "  Not found: __pycache__/" -ForegroundColor Gray
}

# Delete .pyc files
Write-Host ""
Write-Host "Deleting .pyc files..." -ForegroundColor Yellow
$pycFiles = Get-ChildItem -Recurse -Filter "*.pyc" -ErrorAction SilentlyContinue
if ($pycFiles.Count -gt 0) {
    $pycFiles | Remove-Item -Force
    Write-Host "  Deleted: $($pycFiles.Count) .pyc file(s)" -ForegroundColor Green
} else {
    Write-Host "  No .pyc files found" -ForegroundColor Gray
}

Write-Host ""
Write-Host "============================================================"
Write-Host "CLEANUP COMPLETE!" -ForegroundColor Green
Write-Host ""
Write-Host "Your project is now ready for transfer." -ForegroundColor Cyan
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "  1. Export database: pg_dump -U hotel_app -d hotel > hotel_backup.sql"
Write-Host "  2. Create ZIP: Compress-Archive -Path . -DestinationPath hotel_system.zip"
Write-Host "  3. Transfer to friend laptop"
Write-Host "  4. Share SETUP_INSTRUCTIONS.md"
Write-Host ""
