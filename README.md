## Overview
Sample PowerShell script using PnP PowerShell to retreive document library items.

## Install PowerShell on MacOS
```
brew install --cask powershell
pwsh
$PSVersionTable
```

## Intall PnPPs
```
Install-Module PnP.PowerShell -Scope CurrentUser
Get-Module -ListAvailable PnP.PowerShell
```

## VS Code PowerShell Extension
Search for PowerShell from MS and install it

./Get-DocLibItems.ps1 -SiteUrl "https://6h2p34.sharepoint.com/sites/PubTeam" -LibraryName "Documents"

## Create Entra ID App
Create AAD App: PnP.PowerShell Custom Auth
Public client/native with redirect URIs:
```
https://login.microsoftonline.com/common/oauth2/nativeclient
http://localhost:*
```

## Clear cache token
rm -rf ~/.pnp/pnpmanagement
rm -rf ~/.IdentityService
rm -rf ~/.local/share/Microsoft/IdentityCache

## Run
Interactive sign in:
```
./Get-DocLibItems.ps1 -SiteUrl "https://6h2p34.sharepoint.com/sites/PubTeam" -LibraryName "Documents" -UseInteractive
```

Device sign in:
```
./Get-DocLibItems.ps1 -SiteUrl "https://6h2p34.sharepoint.com/sites/PubTeam" -LibraryName "Documents"
```

VS Code: F5