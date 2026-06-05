function sm {
    $ModelDir = "C:\models"
    
    # On liste uniquement les cerveaux (exclusion des mmproj)
    $Models = @(Get-ChildItem -Path $ModelDir -Filter *.gguf -Recurse -File | Where-Object { $_.Name -notmatch "^mmproj-"})

    if ($Models.Count -eq 0) { 
        Write-Warning "Aucun fichier .gguf trouve dans $ModelDir"
        return 
    }

    Write-Host "`n Modeles disponibles :" -ForegroundColor Cyan
    for ($i = 0; $i -lt $Models.Count; $i++) {
        $ParentFolder = $Models[$i].Directory.Name
        Write-Host "  [$i] [$ParentFolder] $($Models[$i].Name)" -ForegroundColor Yellow
    }

    $Selection = Read-Host "`n Entrez le numero du modele a lancer"
    
    if ($Selection -match "^\d+$" -and $Selection -ge 0 -and $Selection -lt $Models.Count) {
        $SelectedModel = $Models[$Selection]
        $ModelPath = $SelectedModel.FullName
        
        # --- AUTO-DETECTION MULTIMODALE ---
        $MmprojFile = Get-ChildItem -Path $SelectedModel.Directory.FullName -Filter "mmproj-*.gguf" -File | Select-Object -First 1
        $VisionString = ""
        if ($MmprojFile) {
            Write-Host "`n 👁️  [Auto-Detect] Module Vision trouve et active : $($MmprojFile.Name)" -ForegroundColor Magenta
            $VisionString = "--mmproj `"$($MmprojFile.FullName)`""
        }

        Write-Host "`n Options de lancement :" -ForegroundColor Cyan
        $gpuLayers = Read-Host " Nombre de couches GPU (-ngl) [Defaut: 30]"
        if ([string]::IsNullOrWhiteSpace($gpuLayers)) { $gpuLayers = "30" }

        $contextSize = Read-Host " Taille du contexte (-c) [Defaut: 4096]"
        if ([string]::IsNullOrWhiteSpace($contextSize)) { $contextSize = "4096" }

        Write-Host "`n Demarrage de llama-server..." -ForegroundColor Green
        
        # Construction de la commande dynamique avec -b 512 pour le turbo
        $Cmd = "llama-server -m `"$ModelPath`" $VisionString --port 5001 --host 0.0.0.0 -c $contextSize -ngl $gpuLayers -fa on -ctk q8_0 -ctv q8_0 -t 8 -tb 8 -b 512"
        
        # Execution
        Invoke-Expression $Cmd
    } else {
        Write-Warning "Selection invalide."
    }
}