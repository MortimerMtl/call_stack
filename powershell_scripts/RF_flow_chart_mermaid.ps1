# ============================================================
# Copyright (c) 2026 ITP Systems
# Licensed under the MIT License
#
# RF_flow_chart.ps1
#
# Creates one interactive Mermaid.js HTML hierarchy per
# top-level IBM i program. 
# ============================================================

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ------------------------- Configuration -------------------------

$maxDepth = 8
$includeFilesInDiagram = $true

$programListFile = "../csv_files/RF_program_list.csv"
$programRefFile  = "../csv_files/RF_PGM_REF.csv"
$allObjectsFile  = "../csv_files/RF_ALL_OBJ.csv"
$outputLocation  = "../output_charts_mermaid"

$objectExcludes = @(
    "QRNXIO", "QRNXUTIL", "QRYMAX", "QSYRUSRI", "QWVRCSTK",
    "QRNXIE", "QLEAWI", "QMHRCVPM", "QUSRJOBI", "QMHSNDM"
)

# ------------------------- Helper functions -------------------------

function Get-Value {
    param($Object, [string]$Property)

    if ($null -ne $Object -and $Object.PSObject.Properties[$Property]) {
        if ($null -ne $Object.$Property) {
            return ([string]$Object.$Property).Trim()
        }
    }
    return ""
}

function ConvertTo-Html {
    param([AllowNull()][string]$Text)

    if ($null -eq $Text) { return "" }
    return [System.Net.WebUtility]::HtmlEncode($Text)
}

function ConvertTo-MermaidText {
    param([AllowNull()][string]$Text)

    if ($null -eq $Text) { return "" }

    # Mermaid supports HTML entities in labels. Replace line breaks
    # and quotes so object descriptions cannot break the diagram.
    $Text = $Text -replace "`r|`n", " "
    $Text = $Text -replace '&', '&amp;'
    $Text = $Text -replace '<', '&lt;'
    $Text = $Text -replace '>', '&gt;'
    $Text = $Text -replace '"', '#quot;'
    return $Text.Trim()
}

function Get-ObjectType {
    param([string]$ObjectName, [string]$ReferenceType)

    $metadata = $objectData[$ObjectName]
    $attribute = Get-Value $metadata "ODOBAT"
    $attribute = $attribute.ToUpper()

    if ($ReferenceType -in @("*PGM", "*SRVPGM", "CL PGM", "RPG PGM", "RPGLE PGM")) {
        switch ($attribute) {
            "SRVPGM" { return "*SRVPGM" }
            { $_ -in @("CL", "CLP") } { return "CL Pgm" }
            "RPG"    { return "RPG Pgm" }
            "RPGLE"  { return "RPGLE Pgm" }
            default  { return $ReferenceType }
        }
    }

    switch ($attribute) {
        "PF"   { return "PF" }
        "LF"   { return "LF" }
        "DSPF" { return "DSPF" }
        default {
            if ($ReferenceType -eq "*FILE") { return "FILE" }
            return $ReferenceType
        }
    }
}

function Get-UsageDescription {
    param([string]$UsageCode)

    switch ($UsageCode.Trim()) {
        "3" { return "Upd" }
        "5" { return "Outp/Upd" }
        "7" { return "Outp/Upd" }
        default { return "" }
    }
}

function Add-DiagramNode {
    param([string]$Name, [string]$Type)

    if ($nodeIds.ContainsKey($Name)) { return $nodeIds[$Name] }

    $id = "N$($nodeIds.Count + 1)"
    $nodeIds[$Name] = $id

    $metadata = $objectData[$Name]
    $description = Get-Value $metadata "ODOBTX"
    $library = Get-Value $metadata "ODLBNM"

    $labelParts = @($Name)
    if ($description) { $labelParts += $description }
    if ($Type) { $labelParts += $Type }
    if ($library) { $labelParts += "Library: $library" }

    $label = (($labelParts | ForEach-Object { ConvertTo-MermaidText $_ }) -join "<br/>")
    $script:diagramNodes.Add("$id[`"$label`"]")

    if ($Type -eq "*SRVPGM") {
        $script:nodeClasses[$id] = "serviceProgram"
    }
    elseif ($Type -in @("PF", "LF", "DSPF", "FILE")) {
        $script:nodeClasses[$id] = "fileObject"
    }
    else {
        $script:nodeClasses[$id] = "program"
    }

    if ($Type -in @("*PGM", "*SRVPGM", "CL Pgm", "RPG Pgm", "RPGLE Pgm")) {
        $script:usedPrograms[$Name] = $Type
    }
    else {
        $script:usedFiles[$Name] = $Type
    }

    return $id
}

function Add-DiagramEdge {
    param(
        [string]$From,
        [string]$To,
        [ValidateSet("CALL", "USE")][string]$Relationship,
        [string]$UsageCode = ""
    )

    $fromId = Add-DiagramNode $From (Get-ObjectType $From "*PGM")
    $toId = $nodeIds[$To]
    $key = "$fromId|$toId|$Relationship"

    if ($edgeKeys.ContainsKey($key)) { return }
    $edgeKeys[$key] = $true

    if ($Relationship -eq "CALL") {
        $script:diagramEdges.Add("$fromId --> $toId")
    }
    else {
        $usage = Get-UsageDescription $UsageCode
        if ($usage) {
            $script:diagramEdges.Add("$fromId -. `"$usage`" .-> $toId")
        }
        else {
            $script:diagramEdges.Add("$fromId -.-> $toId")
        }
    }
}

function Visit-Program {
    param(
        [string]$ProgramName,
        [int]$Depth = 1,
        [hashtable]$Path = @{}
    )

    if ($Depth -gt $maxDepth -or $Path.ContainsKey($ProgramName)) { return }

    $newPath = @{}
    foreach ($key in $Path.Keys) { $newPath[$key] = $true }
    $newPath[$ProgramName] = $true

    $programType = Get-ObjectType $ProgramName "*PGM"
    [void](Add-DiagramNode $ProgramName $programType)

    # Files referenced by this program
    if ($includeFilesInDiagram -and $fileReferences.ContainsKey($ProgramName)) {
        foreach ($row in $fileReferences[$ProgramName]) {
            $fileName = Get-Value $row "WHFNAM"
            if (-not $fileName -or $fileName -in $objectExcludes) { continue }

            $referenceType = (Get-Value $row "WHOTYP").ToUpper()
            $fileType = Get-ObjectType $fileName $referenceType
            [void](Add-DiagramNode $fileName $fileType)
            Add-DiagramEdge $ProgramName $fileName "USE" (Get-Value $row "WHFUSG")
        }
    }

    # Programs and service programs called by this program
    if ($programReferences.ContainsKey($ProgramName)) {
        foreach ($row in $programReferences[$ProgramName]) {
            $child = Get-Value $row "WHFNAM"
            if (-not $child -or $child -in $objectExcludes) { continue }

            $referenceType = (Get-Value $row "WHOTYP").ToUpper()
            $childType = Get-ObjectType $child $referenceType
            [void](Add-DiagramNode $child $childType)

            $fromId = $nodeIds[$ProgramName]
            $toId = $nodeIds[$child]
            $key = "$fromId|$toId|CALL"
            if (-not $edgeKeys.ContainsKey($key)) {
                $edgeKeys[$key] = $true
                $script:diagramEdges.Add("$fromId --> $toId")
            }

            Visit-Program $child ($Depth + 1) $newPath
        }
    }
}

function Build-HtmlPage {
    param([string]$ProgramName)

    $metadata = $objectData[$ProgramName]
    $description = ConvertTo-Html (Get-Value $metadata "ODOBTX")
    $library = ConvertTo-Html (Get-Value $metadata "ODLBNM")
    $safeName = ConvertTo-Html $ProgramName

    $diagram = @(
        "flowchart TD"
        $diagramNodes
        $diagramEdges
        "classDef program fill:#D9EAF7,stroke:#52758A,color:#222;"
        "classDef serviceProgram fill:#E4D5F5,stroke:#8064A2,color:#222;"
        "classDef fileObject fill:#F4CCCC,stroke:#A66,color:#222;"
    ) -join "`n"

    $diagramHtml = ConvertTo-Html $diagram

    $programItems = foreach ($name in ($usedPrograms.Keys | Sort-Object)) {
        $type = ConvertTo-Html $usedPrograms[$name]
        $desc = ConvertTo-Html (Get-Value $objectData[$name] "ODOBTX")
        "<li><strong>$(ConvertTo-Html $name)</strong> <span class='type'>($type)</span> $desc</li>"
    }
    if (-not $programItems) { $programItems = "<li><em>None</em></li>" }

    $fileItems = foreach ($name in ($usedFiles.Keys | Sort-Object)) {
        $type = ConvertTo-Html $usedFiles[$name]
        $desc = ConvertTo-Html (Get-Value $objectData[$name] "ODOBTX")
        "<li><strong>$(ConvertTo-Html $name)</strong> <span class='type'>($type)</span> $desc</li>"
    }
    if (-not $fileItems) { $fileItems = "<li><em>None</em></li>" }

    return @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>IBM i Hierarchy - $safeName</title>
<script type="module">
  import mermaid from 'https://cdn.jsdelivr.net/npm/mermaid@11/dist/mermaid.esm.min.mjs';
  mermaid.initialize({ startOnLoad: true, theme: 'default', flowchart: { useMaxWidth: false } });
</script>
<style>
body { font-family: Arial, sans-serif; margin: 20px; color: #222; background: #fafafa; }
header { display: flex; justify-content: space-between; gap: 20px; border-bottom: 2px solid #7FA9C4; padding-bottom: 12px; }
h1 { margin: 0 0 5px; color: #1a3a5c; font-size: 1.6em; }
.description { color: #555; }
.library { color: #777; font-size: .9em; margin-top: 3px; }
a { color: #06c; }
.diagram { overflow: auto; background: white; padding: 20px; margin: 25px 0; border: 1px solid #ddd; border-radius: 6px; }
.mermaid { min-width: max-content; }
.lists { display: flex; flex-wrap: wrap; gap: 25px; margin-top: 30px; }
.list-box { flex: 1; min-width: 280px; background: white; padding: 18px 22px; border: 1px solid #ddd; border-radius: 6px; }
h2 { color: #1a3a5c; font-size: 1.2em; border-bottom: 2px solid #7FA9C4; padding-bottom: 7px; }
li { margin: 6px 0; line-height: 1.4; }
.type { color: #666; font-size: .9em; }
</style>
</head>
<body>
<header>
  <div>
    <h1>$safeName</h1>
    <div class="description">$description</div>
    <div class="library">$library</div>
  </div>
  <a href="../output_programs/$safeName.html">Return</a>
</header>

<div class="diagram">
<pre class="mermaid">
$diagramHtml
</pre>
</div>

<div class="lists">
  <section class="list-box">
    <h2>Programs used ($($usedPrograms.Count))</h2>
    <ul>
      $($programItems -join "`n      ")
    </ul>
  </section>
  <section class="list-box">
    <h2>Files used ($($usedFiles.Count))</h2>
    <ul>
      $($fileItems -join "`n      ")
    </ul>
  </section>
</div>
</body>
</html>
"@
}

# ------------------------- Load input data -------------------------

foreach ($file in @($programListFile, $programRefFile, $allObjectsFile)) {
    if (-not (Test-Path $file)) { throw "Input file not found: $file" }
}

$programs = @(Import-Csv $programListFile)
$references = @(Import-Csv $programRefFile)
$objects = @(Import-Csv $allObjectsFile)

$objectData = @{}
foreach ($row in $objects) {
    $name = Get-Value $row "ODOBNM"
    if ($name -and -not $objectData.ContainsKey($name)) { $objectData[$name] = $row }
}

$programReferences = @{}
$fileReferences = @{}

foreach ($row in $references) {
    $caller = Get-Value $row "WHPNAM"
    $target = Get-Value $row "WHFNAM"
    $type = (Get-Value $row "WHOTYP").ToUpper()

    if (-not $caller -or -not $target -or $target -in $objectExcludes) { continue }

    $destination = if ($type -in @("*PGM", "*SRVPGM", "CL PGM", "RPG PGM", "RPGLE PGM")) {
        $programReferences
    } else {
        $fileReferences
    }

    if (-not $destination.ContainsKey($caller)) { $destination[$caller] = @() }
    $destination[$caller] += $row
}

$topPrograms = @(
    $programs |
    ForEach-Object { Get-Value $_ "Program" } |
    Where-Object { $_ } |
    Select-Object -Unique
)

if (-not (Test-Path $outputLocation)) {
    New-Item -ItemType Directory -Path $outputLocation -Force | Out-Null
}

# ------------------------- Generate one page per program -------------------------

Write-Host "Generating Mermaid.js program hierarchies..."

foreach ($program in $topPrograms) {
    Write-Host "  Processing $program"

    # Reset data for each top-level program
    $nodeIds = @{}
    $edgeKeys = @{}
    $diagramNodes = [System.Collections.Generic.List[string]]::new()
    $diagramEdges = [System.Collections.Generic.List[string]]::new()
    $nodeClasses = @{}
    $usedPrograms = @{}
    $usedFiles = @{}

    Visit-Program $program

    # Add Mermaid class assignments
    foreach ($id in $nodeClasses.Keys) {
        $className = $nodeClasses[$id]
        $diagramNodes.Add("class $id $className")
    }

    $safeFileName = $program -replace '[\\/:*?"<>|]', '_'
    $outputHtml = Join-Path $outputLocation "$safeFileName.html"

    Build-HtmlPage $program |
        Set-Content -Path $outputHtml -Encoding UTF8

    Write-Host "    Created: $outputHtml"
}

Write-Host ""
Write-Host "Completed. HTML files are in: $outputLocation"
