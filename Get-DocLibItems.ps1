# ---------------------------------------------
# Connect to SharePoint Online and list items
# ---------------------------------------------

param(
    [Parameter(Mandatory = $true)]
    [string]$SiteUrl,

    [Parameter(Mandatory = $true)]
    [string]$LibraryName
  ,
  [switch]$UseInteractive
)

# Load PnP.PowerShell (if not already loaded)
Import-Module PnP.PowerShell -ErrorAction Stop

Write-Host "Connecting to $SiteUrl ..." -ForegroundColor Cyan

# Connect: prefer DeviceLogin for unattended flows, allow Interactive fallback
if ($UseInteractive) {
  Connect-PnPOnline -Url $SiteUrl -Interactive `
  -ClientId "88bf2f42-e0dd-4c31-be38-fbe9722a1195" `
  -Tenant "6fb1f540-d7c7-496f-b98c-71e213078e92"
} else {
  try {
    Connect-PnPOnline `
      -Url $SiteUrl `
      -ClientId "88bf2f42-e0dd-4c31-be38-fbe9722a1195" `
      -Tenant "6fb1f540-d7c7-496f-b98c-71e213078e92" `
      -DeviceLogin -ErrorAction Stop
  } catch {
    Write-Host "Device login failed: $($_.Exception.Message)" -ForegroundColor Yellow
    Write-Host "Falling back to interactive login..." -ForegroundColor Yellow
    Connect-PnPOnline -Url $SiteUrl -Interactive
  }
}

Write-Host "Connected. Retrieving items from '$LibraryName'..." -ForegroundColor Green

# --- Diagnostics: print connection info and token scopes to help troubleshoot 403s ---
try {
  $conn = Get-PnPConnection
  Write-Host "Connection info:" -ForegroundColor Cyan
  $info = [ordered]@{
    Url = $conn.Url
    ClientId = $conn.ClientId
    Tenant = $conn.Tenant
    ConnectionMethod = $conn.ConnectionMethod
  }
  $info.GetEnumerator() | ForEach-Object { Write-Host " - $($_.Key): $($_.Value)" }

  try {
    $token = Get-PnPAccessToken -ErrorAction Stop
    Write-Host "Access token acquired (masked): *****" -ForegroundColor Cyan
    $handler = New-Object System.IdentityModel.Tokens.Jwt.JwtSecurityTokenHandler
    $jwt = $handler.ReadJwtToken($token)
    $upn = $jwt.Payload.upn
    if (-not $upn) { $upn = $jwt.Payload.preferred_username }
    Write-Host "Token user: $upn" -ForegroundColor Cyan
    if ($jwt.Payload.scp) { Write-Host "Token scopes: $($jwt.Payload.scp)" -ForegroundColor Cyan }
    if ($jwt.Payload.roles) { Write-Host "Token roles: $($jwt.Payload.roles)" -ForegroundColor Cyan }
  } catch {
    Write-Host "Could not acquire/parse access token: $($_.Exception.Message)" -ForegroundColor Yellow
  }

  try {
    $list = Get-PnPList -Identity $LibraryName -ErrorAction Stop
    Write-Host "List retrieved: Title=$($list.Title) Hidden=$($list.Hidden) ItemCount=$($list.ItemCount)" -ForegroundColor Cyan
  } catch {
    Write-Host "Get-PnPList failed: $($_.Exception.Message)" -ForegroundColor Yellow
  }
} catch {
  Write-Host "Unable to read PnP connection details: $($_.Exception.Message)" -ForegroundColor Yellow
}

# Get items from the document library (with error handling)
try {
  $items = Get-PnPListItem -List $LibraryName -ErrorAction Stop
} catch {
  Write-Host "Error retrieving list items: $($_.Exception.Message)" -ForegroundColor Red
  if ($_.Exception.Message -match 'Forbidden') {
    Write-Host "The request was forbidden. Possible causes:" -ForegroundColor Yellow
    Write-Host " - The Azure AD app (ClientId) lacks required SharePoint permissions or admin consent." -ForegroundColor Yellow
    Write-Host " - The authenticated account doesn't have access to the site or library." -ForegroundColor Yellow
    Write-Host "Try re-running with `-UseInteractive` to sign in with a user, or grant the app the appropriate delegated permissions (e.g., Sites.Read.All) and admin consent." -ForegroundColor Yellow
  }
  Write-Host "Found 0 items." -ForegroundColor Yellow
  Write-Host "----------------------------------------"
  Write-Host "Done." -ForegroundColor Cyan
  exit 1
}

Write-Host "Found $($items.Count) items." -ForegroundColor Yellow

foreach ($item in $items) {
    Write-Host "----------------------------------------"
    Write-Host "ID: $($item.Id)"
    Write-Host "Name: $($item.FieldValues.FileLeafRef)"
    Write-Host "Path: $($item.FieldValues.FileRef)"
    Write-Host "Modified: $($item.FieldValues.Modified)"
    Write-Host "Modified By: $($item.FieldValues.Editor.Email)"
}

Write-Host "----------------------------------------"
Write-Host "Done." -ForegroundColor Cyan
