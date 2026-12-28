# Filme un plan de la démo sur la carte graphique logicielle de Windows, sans toucher
# à la vraie carte, avec la moitié des cœurs (voir tools/video/prise.gd).
#     prise.ps1 "cuisine"                                     le journal du morceau, sans fenêtre
#     prise.ps1 "cuisine 26.2 7.2 2.95 docs/video/prises/pense"   les images du plan
# -Carte 0 : la vraie carte, bien plus rapide ; chargeur branché et accord de Clément.
# Un seul Godot à la fois. Laisser une minute au PC entre deux prises. Une prise
# coupée (Max) reprend où elle en était quand on relance la même commande.
param([string]$Suite, [int]$Max = 110, [int]$Coeurs = 0x3F, [int]$Carte = 1, [string]$Journal = "docs/video/morceaux/prise.log")
if (Get-Process | Where-Object { $_.ProcessName -match 'Godot_v4|^blender$' }) { "Godot ou Blender est ouvert : on ne filme pas."; exit 1 }
$mots = $Suite.Trim().Split(" ")
if ($mots.Count -eq 5) {
    $faites = @(Get-ChildItem (Join-Path $mots[4] "*.jpg") -ErrorAction Ignore).Count
    $en_tout = [math]::Ceiling([double]::Parse($mots[2], [cultureinfo]::InvariantCulture) * 30 / [double]::Parse($mots[3], [cultureinfo]::InvariantCulture) - 0.001)
    if ($faites -ge $en_tout) { "Déjà filmé : $faites images."; exit 0 }
    if ($faites -gt 1) { $Suite += " " + ($faites - 1) }
}
$G = if ($env:GODOT) { $env:GODOT } else { "C:/Users/cleme/Documents/ProjetJeux/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64.exe" }
$rendu = if ($mots.Count -gt 1) { "--gpu-index $Carte --disable-vsync --position -6000,-6000 --resolution 160x90" } else { "--headless" }
Remove-Item $Journal -ErrorAction Ignore
$p = Start-Process -FilePath $G -ArgumentList "--path . --audio-driver Dummy --log-file $Journal --fixed-fps 30 $rendu -s res://tools/video/prise.gd -- $Suite" -PassThru -WindowStyle Hidden
$debut = Get-Date
$fini = $false
while (-not $fini -and ((Get-Date) - $debut).TotalSeconds -lt $Max) {
    $fini = $p.WaitForExit(700)
    # Godot se met en priorité haute au démarrage : on le ramène à la normale.
    if (-not $fini) { try { $p.Refresh(); $p.PriorityClass = "Normal"; $p.ProcessorAffinity = $Coeurs } catch {} }
}
if (-not $fini) { Stop-Process -Id $p.Id -Force -Confirm:$false; "COUPÉ à $Max s" }
Get-Content $Journal -Encoding utf8 | Where-Object { $_ -match '^\[ *\d+\.\d\]|SCRIPT ERROR|Parse Error|prise\.gd' } | Select-Object -Last 70
