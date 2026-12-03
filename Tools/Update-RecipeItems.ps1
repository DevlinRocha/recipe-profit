param(
    [Parameter(Mandatory)]
    [string] $SourcePath
)

$ErrorActionPreference = 'Stop'
$recipeItems = [System.Collections.Generic.SortedDictionary[int, int]]::new()
$ambiguousItems = [System.Collections.Generic.HashSet[int]]::new()
$inRecipeItems = $false
$foundEnd = $false

foreach ($line in Get-Content -LiteralPath $SourcePath) {
    if (-not $inRecipeItems) {
        $inRecipeItems = $line -ceq 'ns.RecipeItems = {'
        continue
    }

    if ($line -ceq '}') {
        $foundEnd = $true
        break
    }
    if ($line -notmatch '^\[(\d+)\]=\{(\d+(?:,\d+)*)?\},$') {
        throw "Unexpected row in the upstream RecipeItems table: $line"
    }
    if (-not $Matches[2]) {
        continue
    }

    $spellID = [int] $Matches[1]
    foreach ($value in $Matches[2].Split(',')) {
        $itemID = [int] $value
        if ($recipeItems.ContainsKey($itemID) -and $recipeItems[$itemID] -ne $spellID) {
            [void] $ambiguousItems.Add($itemID)
        }
        $recipeItems[$itemID] = $spellID
    }
}

if (-not $foundEnd -or $recipeItems.Count -eq 0) {
    throw 'Could not read a complete RecipeItems table.'
}

$output = @(
    '-- Generated from ForeverRecipes Data/Recipes.lua by Tools/Update-RecipeItems.ps1.'
    '-- Copyright (C) 2026 Ismail and ForeverRecipes contributors. See README.md for provenance.'
    '-- SPDX-License-Identifier: GPL-3.0-only'
    'local _, addon = ...'
    ''
    'addon.RecipeItems = {'
    foreach ($entry in $recipeItems.GetEnumerator()) {
        if (-not $ambiguousItems.Contains($entry.Key)) {
            '    [{0}] = {1},' -f $entry.Key, $entry.Value
        }
    }
    '}'
)

$destination = Join-Path $PSScriptRoot '..\RecipeItems.lua'
$output | Set-Content -LiteralPath $destination -Encoding ascii
