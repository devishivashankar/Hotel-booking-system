Write-Host ""
Write-Host "Creating Transfer Package..." -ForegroundColor Cyan
Write-Host "============================================================"
Write-Host ""

# Create ZIP file
$sourcePath = Get-Location
$destinationPath = Join-Path $env:USERPROFILE "Desktop\hotel_management_system.zip"

Write-Host "Creating ZIP package..." -ForegroundColor Yellow
Write-Host "  Source: $sourcePath"
Write-Host "  Destination: $destinationPath"

try {
    Compress-Archive -Path $sourcePath\* -DestinationPath $destinationPath -Force
    Write-Host ""
    Write-Host "SUCCESS! Package created." -ForegroundColor Green
    Write-Host ""
    Write-Host "Package location:" -ForegroundColor Cyan
    Write-Host "  $destinationPath" -ForegroundColor White
    Write-Host ""
    Write-Host "What's included:" -ForegroundColor Yellow
    Write-Host "  - app.py (main application)"
    Write-Host "  - database.sql (complete schema)"
    Write-Host "  - requirements.txt (dependencies)"
    Write-Host "  - templates/ (all HTML files)"
    Write-Host "  - static/ (CSS, images)"
    Write-Host "  - SETUP_INSTRUCTIONS.md (setup guide)"
    Write-Host "  - ADMIN_TESTING_GUIDE.md (admin guide)"
    Write-Host "  - HOW_TO_ADD_HOTELS.md (hotel guide)"
    Write-Host ""
    Write-Host "Next steps:" -ForegroundColor Cyan
    Write-Host "  1. Copy the ZIP file to USB drive or cloud storage"
    Write-Host "  2. Send to your friend"
    Write-Host "  3. Your friend should extract and follow SETUP_INSTRUCTIONS.md"
    Write-Host ""
    Write-Host "NOTE: Database backup not included (pg_dump not found)" -ForegroundColor Yellow
    Write-Host "Your friend will start with a fresh database using database.sql" -ForegroundColor Yellow
    Write-Host ""
} catch {
    Write-Host "ERROR: Failed to create ZIP package" -ForegroundColor Red
    Write-Host $_.Exception.Message
}
