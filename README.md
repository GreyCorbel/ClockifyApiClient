# Clockify PowerShell modul

PowerShell 7 modul pro práci s [Clockify API](https://docs.clockify.me/). Umožňuje získat workspaces, uživatele, projekty a exportovat časové záznamy uživatele do CSV nebo JSON. Všechny seznamové funkce automaticky procházejí stránkování API.

## Požadavky

- PowerShell 7+
- Clockify API klíč (Clockify → Preferences → Advanced → Manage API keys) (https://app.clockify.me/manage-api-keys)

## Omezení
- free účty mají omezení na Clockify API na 30req/hodina

## Instalace
- V powershell 7+ modul nakopírujte do C:\Program Files\PowerShell\7\Modules\ClockifyApi\1.0.0
```powershell
Import-Module Clockify.psm1 -force
```

(Název souboru upravte podle toho, jak modul uložíte.)

## Inicializace

API klíč a základní URL se uloží do globálních proměnných `$Global:ClockifyApiKey` a `$Global:ClockifyBaseUri`. Každá funkce má navíc volitelný parametr `-ApiKey`, který má přednost.

```powershell
Initialize-Clockify -ApiKey "VAS_KLIC"
# volitelně jiná instance API:
Initialize-Clockify -ApiKey "VAS_KLIC" -BaseUri "https://api.clockify.me/api/v1"
```

## Funkce

| Funkce | Popis |
|---|---|
| `Initialize-Clockify` | Uloží API klíč a základní URL. |
| `Get-ClockifyWorkspaces` | Vrátí všechny pracovní prostory. |
| `Get-ClockifyUsers -WorkspaceId` | Vrátí všechny uživatele ve workspace. |
| `Get-ClockifyProjects -WorkspaceId [-IncludeArchived]` | Vrátí projekty; archivované jen s přepínačem. |
| `Export-ClockifyEntries` | Exportuje časové záznamy uživatele za období. |

### Export-ClockifyEntries

Parametry: `-WorkspaceId`, `-UserId`, `-From`, `-To` (povinné), `-Project` (ID projektu, volitelné), `-ExportCsv`, `-ApiKey`.

- Bez `-ExportCsv` vrací JSON (`ConvertTo-Json -Depth 10`).
- S `-ExportCsv` vrací CSV řádky (oddělovač `;`) se sloupci:
  `Id`, `Description`, `Project`, `ProjectId`, `Client`, `Task`, `Tags`, `Billable`, `StartDate`, `StartTime`, `EndDate`, `EndTime`, `DurationIso`, `Hours`.
  Časy jsou v lokálním čase.

## Příklady

```powershell
Initialize-Clockify -ApiKey "VAS_KLIC"

$ws   = (Get-ClockifyWorkspaces)[0].id
$user = (Get-ClockifyUsers -WorkspaceId $ws)[0].id

# CSV do schránky (Set-Clipboard správně zachová diakritiku, clip.exe ne)
Export-ClockifyEntries -WorkspaceId $ws -UserId $user `
    -From (Get-Date "2026-12-01") -To (Get-Date "2026-12-31") -ExportCsv |
    Set-Clipboard

# CSV do souboru (UTF-8 s BOM pro Excel)
Export-ClockifyEntries -WorkspaceId $ws -UserId $user `
    -From (Get-Date "2026-12-01") -To (Get-Date "2026-12-31") -ExportCsv |
    Out-File .\entries.csv -Encoding utf8BOM
```

## Poznámky

- Při odesílání výstupu do `clip.exe` se rozbije diakritika; používejte `Set-Clipboard`.
- Neukončené (běžící) záznamy mají prázdný konec a `Hours = 0`.
