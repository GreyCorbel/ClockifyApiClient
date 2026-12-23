@{
    # Hlavní skriptový modul, ke kterému se tento manifest vztahuje
    RootModule = 'ClockifyApi.psm1'

    # Číslo verze modulu
    ModuleVersion = '1.0.0'

    # Unikátní identifikátor modulu (GUID)
    GUID = '7c9e6679-7425-40de-944b-e07fc1f90ae7'

    # Autor modulu
    Author = 'L. Mokry'

    # Název společnosti nebo autora
    CompanyName = 'Nezávislý vývoj'

    # Autorská práva
    Copyright = '(c) 2026. Všechna práva vyhrazena.'

    # Popis funkcí a účelu tohoto modulu
    Description = 'PowerShell modul pro vytěžování dat z Clockify REST API (vhodné i pro Free účty). Umožňuje inicializaci relace pomocí API klíče, výpis pracovních prostorů (workspaces), uživatelů, projektů a automaticky stránkovaný export časových záznamů do formátu JSON nebo CSV.'

    # Minimální verze PowerShellu vyžadovaná tímto modulem (kompatibilní s PS 5.1 i PS 7+)
    PowerShellVersion = '5.1'

    # Funkce, které modul exportuje do relace (zrychluje automatické načítání v PowerShellu)
    FunctionsToExport = @(
        'Initialize-Clockify',
        'Get-ClockifyWorkspaces',
        'Get-ClockifyUsers',
        'Get-ClockifyProjects',
        'Export-ClockifyEntries'
    )

    # Rutiny (cmdlets), proměnné a aliasy k exportu (prázdné pole zrychluje načítání)
    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @()

    # Další metadata pro katalog nebo galerii modulů
    PrivateData = @{
        PSData = @{
            Tags = @('Clockify', 'TimeTracking', 'API', 'Export', 'CSV', 'JSON')
        }
    }
}
