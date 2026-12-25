# Copyright (c) 2026 ITP Systems
# Licensed under the MIT License
#
# Powershell script RF_top_level_programs.ps1
#
# Goal: generate a list of all top level programs by library
#
# languages : powershell, javascript, jquery, css
#
# Input files: 
#  - csv_files/RF_ALL_OBJ.csv -> 
#  - csv_files/RF_PGM_REF.csv -> 
#  (files contain column headers)

# to run: in powershell type .\RF_top_level_programs.ps1
#
# Processing:
# Read file RF_ALL_OBJ.csv into hash array $allPgmHash keyed on Program Name ODOBNM 
# Read file RF_PGM_REF.csv into hash array $programReferencesHash where WHOTYP is *PGM or *SRVPGM

# for each record where allPgmHash.ODOBTP = '*PGM' :
#  find all occurences of allPgmHash.ODOBNM program in hash programReferencesHash (where allPgmHash.ODOBNM = programReferences.WHFNAM)
#  to do this we want to iterate through all child to parent records until we reach program that does not have parent record
#  WHFNAM is child program. WHPNAM is parent program

#  if this top program has not already been writen to hash, then write to hash
#  each program may have 1 or more top level programs

# output: to html file
# grouped headers by first 2 characters
# program name as clickable link
# lookup metadata from $allPgmHash
# library + description inline

Set-StrictMode -Version Latest

# -------------------------------------------------------
# Input / Output
# -------------------------------------------------------
$RF_ALL_OBJ = '../csv_files/RF_ALL_OBJ.csv'
$RF_PGM_REF = '../csv_files/RF_PGM_REF.csv'

$outputLocation = '../output_programs/'

# -------------------------------------------------------
# Hash tables
# -------------------------------------------------------
$script:allPgmHash        = @{}
$script:programReferencesHash = @{}


# -------------------------------------------------------
# Ensure output folder exists
# -------------------------------------------------------
if (-not (Test-Path $outputLocation)) {
    New-Item -ItemType Directory -Path $outputLocation | Out-Null
}

# -------------------------------------------------------
# Load all objects
#
# Keyed by parent program name (ODOBNM)
# -------------------------------------------------------
function fnLoadAllPrograms {

    $csv = Import-Csv $RF_ALL_OBJ

    # Keep only program-like objects
    $filtered = $csv | Where-Object {
        $_.ODOBTP -in @('*PGM', '*SRVPGM')
    }

    foreach ($row in $filtered) {

        $key = "$($row.ODOBNM)".Trim()

        if (-not $script:allPgmHash.ContainsKey($key)) {
            $script:allPgmHash[$key] = @()
        }

        $script:allPgmHash[$key] += $row
    }

    Write-Host "Loaded programs: $($script:allPgmHash.Count)"
}


# -------------------------------------------------------
# Load program references
# Keep only rows where WHOTYP is *PGM or *SRVPGM# 
# Keyed by WHFNAM - child record
# -------------------------------------------------------
function fnLoadProgramReferences {

    $csv = Import-Csv $RF_PGM_REF

    # Keep only program/service program references
    # capture child to parent relationships

    $filtered = $csv | Where-Object {
        $_.WHOTYP -in @('*PGM', '*SRVPGM')
    }

    foreach ($row in $filtered) {

        $key = "$($row.WHFNAM)".Trim()    # child record

        if (-not $script:programReferencesHash.ContainsKey($key)) {
            $script:programReferencesHash[$key] = @()
        }

        $script:programReferencesHash[$key] += $row
    }

    Write-Host "Loaded program references: $($script:programReferencesHash.Count)"
}


# -------------------------------------------------------
# Print $allPgmHash
# -------------------------------------------------------
function fnDumpAllPrograms {

    Write-Host "`n=== ALL PROGRAMS ==="

    foreach ($key in ($script:allPgmHash.Keys | Sort-Object)) {

        $items = $script:allPgmHash[$key]

        Write-Host "`n[$key] -> $($items.Count) record(s)"

        foreach ($row in $items) {
            Write-Host ("  {0} | {1} | {2}" -f `
                $row.ODLBNM,
                $row.ODOBNM,
                $row.ODOBTP)
        }
    }
}
# -------------------------------------------------------
# Print program References
# -------------------------------------------------------
function fnDumpProgramReferences {

    Write-Host "`n=== PROGRAM REFERENCES ==="

    foreach ($key in ($script:programReferencesHash.Keys | Sort-Object)) {

        $items = $script:programReferencesHash[$key]

        Write-Host "`n[$key] -> $($items.Count) reference(s)"

        foreach ($row in $items) {
            Write-Host ("  {0} -> {1} ({2})" -f `
                $row.WHPNAM,
                $row.WHFNAM,
                $row.WHLNAM)
        }
    }
}


# -------------------------------------------------------
# Print top level programs
# -------------------------------------------------------
function fnDumpTopLevelPrograms{
    param (
        [hashtable]$topLevelHash
    )

    Write-Host "`n=== TOP LEVEL PROGRAMS ==="

    foreach ($k in ($topLevelHash.Keys | Sort-Object)) {

        Write-Host "`nTOP: $k"

        foreach ($child in $topLevelHash[$k] | Sort-Object -Unique) {
            Write-Host "   -> $child"
        }
    }
}

# -------------------------------------------------------
# Get Top Level Parents 
# -------------------------------------------------------
function fnGetTopLevelParents {

    param (
        [string]$program,
        [int]$depth = 0,
        [hashtable]$visited = @{}
    )

    # -------------------------------------------------------
    # Stop condition: max depth
    # -------------------------------------------------------
    if ($depth -ge 8) {
        return @($program)
    }

    # -------------------------------------------------------
    # Stop condition: circular reference
    # -------------------------------------------------------
    if ($visited.ContainsKey($program)) {
        return @()
    }

    $visited[$program] = $true

    # -------------------------------------------------------
    # No parent → this is a top-level program
    # -------------------------------------------------------
    if (-not $script:programReferencesHash.ContainsKey($program)) {
        return @($program)
    }

    $results = @()

    foreach ($ref in $script:programReferencesHash[$program]) {

        $parent = "$($ref.WHPNAM)".Trim()

        if ($parent -and $parent -ne $program) {

            $results += fnGetTopLevelParents `
                -program $parent `
                -depth ($depth + 1) `
                -visited $visited
        }
    }

    return $results | Select-Object -Unique
}

# -------------------------------------------------------
# Build Top Level Program List 
# -------------------------------------------------------
function fnBuildTopLevelProgramList {

    $topLevelHash = @{}

    foreach ($key in $script:allPgmHash.Keys) {

        $tops = fnGetTopLevelParents `
            -program $key `
            -depth 0 `
            -visited @{}

        foreach ($t in $tops) {

            if (-not $topLevelHash.ContainsKey($t)) {
                $topLevelHash[$t] = @()
            }

            $topLevelHash[$t] += $key
        }
    }

    return $topLevelHash
}

# -------------------------------------------------------
# Build Top Level Program List 
# -------------------------------------------------------
function fnGenerateTopLevelHtmlIndex {

    param (
        [hashtable]$topLevelHash,
        [string]$outputFile = "$outputLocation/index_top_level_programs.html"
    )

    $html = @"
<!DOCTYPE html>
<html>
<head>
<meta charset='UTF-8'>
<title>Top Level Programs</title>

<link rel='stylesheet' href='../includes/style.css'>

</head>
<body>

<div class="menubar">
    <div class="title">Top Level Programs</div>
    <nav>
        <a href="index.html">Home</a>
    </nav>
</div>

<div class="top_level_list">

<div class="row header">
    <div class="col-name">Program</div>
    <div class="col-meta">Library / Description</div>
</div>

"@

    $currentGroup = ""

    foreach ($name in ($topLevelHash.Keys | Sort-Object)) {

        $prefix = $name.Substring(0,2).ToUpper()

        if ($prefix -ne $currentGroup) {

            $currentGroup = $prefix

            $html += "<div class='row header'><div class='col-name'>$currentGroup</div><div class='col-meta'></div></div>`n"
        }

        # lookup metadata
        $meta = $null
        if ($script:allPgmHash.ContainsKey($name)) {
            $meta = $script:allPgmHash[$name][0]
        }

        $library = if ($meta) { $meta.ODLBNM } else { "" }
        $desc    = if ($meta) { $meta.ODOBTX } else { "" }

        $html += "<div class='row'>"

        # clickable program link (new window)
        $html += "<div class='col-name'>"
        $html += "<a href='$name.html' target='_blank'>$name</a>"
        $html += "</div>"
        $html += "<div class='col-meta'>[$library] $desc</div>"

        $html += "</div>`n"
    }

    $html += @"

</div>

</body>
</html>
"@

    $html | Out-File -Encoding UTF8 $outputFile
    Write-Host "Created $outputFile"
}

# -------------------------------------------------------
# MAIN
# -------------------------------------------------------

fnLoadAllPrograms
fnLoadProgramReferences
Write-Host ""
Write-Host "Initialization complete."

## fnDumpAllPrograms
## fnDumpProgramReferences

$top = fnBuildTopLevelProgramList
fnGenerateTopLevelHtmlIndex -topLevelHash $top



