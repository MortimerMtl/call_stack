# ============================================================
# Copyright (c) 2026 ITP Systems
# Licensed under the MIT License
#
# RF_flow_chart.ps1
#
# Purpose:
#   Generate IBM i program/file hierarchy diagrams using
#   Graphviz.
#   These scripts require installation of Graphviz library[](https://graphviz.org/)
#   You may need administator rights for this.
#   ref: https://tinyurl.com/mrunvptd
#
#   A separate set of files is generated for EACH top-level
#   program listed in RF_program_list.csv.
#
# Input:
#
#   ../csv_files/RF_program_list.csv
#       List of top-level programs to analyse
#
#   ../csv_files/RF_PGM_REF.csv
#       Output from DSPPGMREF
#
#   ../csv_files/RF_ALL_OBJ.csv
#       Output from DSPOBJD
#
# Output:
#
#   ../output_charts_graphviz/<PROGRAM>.dot
#   ../output_charts_graphviz/<PROGRAM>.svg
#   ../output_charts_graphviz/<PROGRAM>.png
#   ../output_charts_graphviz/<PROGRAM>.html   (diagram + lists of programs/files)
#
# Requirements:
#
#   Windows PowerShell 5.1+
#   Graphviz 15.x +
#
# Test Graphviz with:
#
#   dot -V
#
# ============================================================

Set-StrictMode -Version Latest

# ============================================================
# CONFIGURATION
# ============================================================

# Maximum program hierarchy depth
$maxDepth = 8

# Input files
$RF_programList = "../csv_files/RF_program_list.csv"
$RF_PGM_REF     = "../csv_files/RF_PGM_REF.csv"
$RF_ALL_OBJ     = "../csv_files/RF_ALL_OBJ.csv"

# Output directory

$outputLocation = "C:\powershell\deliverables\output_charts"

if (-not (Test-Path $outputLocation)) {
    New-Item -ItemType Directory -Path $outputLocation | Out-Null
}

# Include files in diagram ($true/$false)
# $includeFilesInDiagram = $false
$includeFilesInDiagram = $true

# ============================================================
# IBM i OBJECT TYPES
# ============================================================

$programTypes = @(
    "*PGM",
    "*SRVPGM"
)

# ============================================================
# IBM i SYSTEM OBJECTS TO IGNORE
# ============================================================

$objectExcludes = @(
    "QRNXIO",
    "QRNXUTIL",
    "QRYMAX",
    "QSYRUSRI",
    "QWVRCSTK",
    "QRNXIE",
    "QLEAWI",
    "QMHRCVPM",
    "QUSRJOBI",
    "QMHSNDM"
)

# ============================================================
# DATA STRUCTURES
# ============================================================

# Program -> programs it calls
$programCallsHash = @{}

# Program -> files/objects it uses
$programFilesHash = @{}

# Object name -> RF_ALL_OBJ information
$allObjDataHash = @{}

# List of top-level programs
$allProgramList = @()


# ============================================================
# GRAPHVIZ DATA
# ============================================================

# Nodes for CURRENT top-level program
$script:graphNodes = @{}

# Edges for CURRENT top-level program
$script:graphEdges = @{}

# Used objects for CURRENT top-level program (for HTML lists)
$script:usedPrograms = @{}
$script:usedFiles    = @{}
$script:sortedFiles  = @{}

# ============================================================
# ESCAPE TEXT FOR GRAPHVIZ
# ============================================================

function Escape-DotText {

    param(
        [AllowNull()]
        [string]$Text
    )

    if ($null -eq $Text) {
        return ""
    }

    # Remove CR/LF
    $Text = $Text -replace "`r", ""
    $Text = $Text -replace "`n", ""

    # Escape backslash
    $Text = $Text -replace '\\', '\\\\'

    # Escape quotes
    $Text = $Text -replace '"', '\"'

    return $Text.Trim()
}


# ============================================================
# ESCAPE TEXT FOR HTML
# ============================================================

function Escape-Html {

    param(
        [AllowNull()]
        [string]$Text
    )

    if ($null -eq $Text) {
        return ""
    }

    $Text = $Text -replace '&', '&amp;'
    $Text = $Text -replace '<', '&lt;'
    $Text = $Text -replace '>', '&gt;'
    $Text = $Text -replace '"', '&quot;'
    $Text = $Text -replace "'", '&#39;'

    return $Text
}


# ============================================================
# SAFE PROPERTY READ
# ============================================================

function Get-PropertyValue {
    param(
        [object]$Object,
        [string]$PropertyName
    )

    if ($null -eq $Object) {
        return ""
    }

    if ($Object.PSObject.Properties[$PropertyName]) {

        $value = $Object.$PropertyName

        if ($null -ne $value) {
            return [string]$value
        }
    }

    return ""
}


# ============================================================
# GET OBJECT METADATA
# ============================================================

function Get-ObjectMetadata {

    param(
        [string]$ObjectName
    )

    if ($allObjDataHash.ContainsKey($ObjectName)) {

        $data = $allObjDataHash[$ObjectName]

        # In case Group-Object or CSV produces an array
        if ($data -is [array]) {

            if ($data.Count -gt 0) {
                return $data[0]
            }

            return $null
        }

        return $data
    }

    return $null
}


# ============================================================
# LOAD RF_PGM_REF.CSV
# ============================================================

function Load-ProgramReferences {

    if (-not (Test-Path $RF_PGM_REF)) {
        throw "File not found: $RF_PGM_REF"
    }

    Write-Host ""
    Write-Host "Loading RF_PGM_REF.csv ..."

    # @() guarantees an array even if CSV has only one record
    $rows = @(
        Import-Csv `
            -Path $RF_PGM_REF `
            -Delimiter ','
    )

    foreach ($row in $rows) {

        $caller = ""

        if ($null -ne $row.WHPNAM) {
            $caller = $row.WHPNAM.Trim()
        }

        $target = ""

        if ($null -ne $row.WHFNAM) {
            $target = $row.WHFNAM.Trim()
        }

        $type = ""

        if ($null -ne $row.WHOTYP) {
            $type = $row.WHOTYP.Trim().ToUpper()
        }


        # Ignore blank records

        if ([string]::IsNullOrWhiteSpace($caller)) {
            continue
        }

        if ([string]::IsNullOrWhiteSpace($target)) {
            continue
        }


        # Ignore selected IBM system objects

        if ($objectExcludes -contains $target) {
            continue
        }

        # Program / Service Program

        if (Test-IsProgramReference $Type) {

            if (-not $programCallsHash.ContainsKey($caller)) {
                $programCallsHash[$caller] = @()
            }

            $programCallsHash[$caller] += $row
        }

        # File / Other Object

        else {

            if (-not $programFilesHash.ContainsKey($caller)) {
                $programFilesHash[$caller] = @()
            }

            $programFilesHash[$caller] += $row
        }
    }

    Write-Host ""
}


# ============================================================
# LOAD RF_ALL_OBJ.CSV
# ============================================================

function Load-AllObjects {

    if (-not (Test-Path $RF_ALL_OBJ)) {
        throw "File not found: $RF_ALL_OBJ"
    }

    Write-Host ""
    Write-Host "Loading RF_ALL_OBJ.csv ..."

    # @() guarantees an array
    $rows = @(
        Import-Csv `
            -Path $RF_ALL_OBJ `
            -Delimiter ','
    )

    foreach ($row in $rows) {

        $name = ""

        if ($null -ne $row.ODOBNM) {
            $name = $row.ODOBNM.Trim()
        }

        if ([string]::IsNullOrWhiteSpace($name)) {
            continue
        }


        # Keep first object with this name

        if (-not $allObjDataHash.ContainsKey($name)) {
            $allObjDataHash[$name] = $row
        }
    }
}


# ============================================================
# LOAD RF_PROGRAM_LIST.CSV
# ============================================================

function Load-ProgramList {

    if (-not (Test-Path $RF_programList)) {
        throw "File not found: $RF_programList"
    }

    Write-Host ""
    Write-Host "Loading RF_program_list.csv ..."
    Write-Host "  Path: $RF_programList"

    # Force array even when only one row exists
    $rows = @(
        Import-Csv `
            -Path $RF_programList `
            -Delimiter ','
    )

    Write-Host "  CSV rows found: $($rows.Count)"

    if ($rows.Count -eq 0) {

        Write-Warning "RF_program_list.csv contains no records."

        return
    }

    # Clear list
    $script:allProgramList = @()

    foreach ($row in $rows) {

        # Make sure Program column exists
        if (-not $row.PSObject.Properties["Program"]) {

            Write-Error `
                "RF_program_list.csv does not contain a 'Program' column."

            Write-Host ""
            Write-Host "Available columns are:"

            foreach ($property in $row.PSObject.Properties) {
                Write-Host "  $($property.Name)"
            }

            throw "Program column not found."
        }


        $program = ""

        if ($null -ne $row.Program) {

            $program = ([string]$row.Program).Trim()
        }


        # Ignore blank program names

        if ([string]::IsNullOrWhiteSpace($program)) {

            continue
        }


        # Avoid duplicates

        if ($script:allProgramList -notcontains $program) {

            $script:allProgramList += $program
        }
    }


    # --------------------------------------------------------
    # Display programs found
    # --------------------------------------------------------

    Write-Host ""
    Write-Host "Top-level programs found:"
    Write-Host "-------------------------"

    $number = 1

    foreach ($program in $script:allProgramList) {

        Write-Host ("  {0}. {1}" -f $number, $program)

        $number++
    }

    Write-Host ""
    Write-Host "Total top-level programs: $($script:allProgramList.Count)"

}


# ============================================================
# DETERMINE OBJECT TYPE
# ============================================================

# ============================================================
# DETERMINE OBJECT TYPE
# ============================================================

function Get-ObjectType {

    param(
        [string]$ObjectName,
        [string]$ReferenceType
    )

    # Normalize reference type
    $ReferenceType = $ReferenceType.Trim().ToUpper()

    # Get DSPOBJD information
    $metadata = Get-ObjectMetadata $ObjectName

    if ($null -ne $metadata) {

        # Object attribute from DSPOBJD
        $attribute = Get-PropertyValue `
            -Object $metadata `
            -PropertyName "ODOBAT"

        $attribute = $attribute.Trim().ToUpper()


        # ====================================================
        # PROGRAM / SERVICE PROGRAM
        # ====================================================

        if ($ReferenceType -eq "*PGM" -or
            $ReferenceType -eq "*SRVPGM") {

            # Service Program
            if ($attribute -eq "SRVPGM") {
                return "*SRVPGM"
            }

            # CL Program
            if ($attribute -eq "CLP" -or
                $attribute -eq "CL") {
                return "CL Pgm"
            }

            # RPGLE Program
            if ($attribute -eq "RPGLE") {
                return "RPGLE Pgm"
            }

            # RPG Program
            if ($attribute -eq "RPG") {
                return "RPG Pgm"
            }

            # If the program type cannot be determined,
            # retain the original IBM i reference type.
            return $ReferenceType
        }


        # ====================================================
        # FILES
        # ====================================================

        # Physical File
        if ($attribute -eq "PF") {
            return "PF"
        }

        # Logical File
        if ($attribute -eq "LF") {
            return "LF"
        }

        # Display File
        if ($attribute -eq "DSPF") {
            return "DSPF"
        }

        return "N/A"
    }


    # ========================================================
    # NO DSPOBJD METADATA
    # ========================================================

    if ($ReferenceType -eq "*FILE") {
        return "FILE"
    }

    return $ReferenceType
}

# ============================================================
# GRAPHVIZ NODE STYLE
# ============================================================

function Get-NodeStyle {

    param(
        [string]$Type
    )

    switch ($Type.ToUpper()) {

        # ====================================================
        # PROGRAMS
        # ====================================================

        "*PGM" {

            return @{
                Shape = "box"
                Fill  = "#D9EAF7"
                Style = "rounded,filled"
            }
        }

        "CL PGM" {

            return @{
                Shape = "box"
                Fill  = "#D9EAF7"
                Style = "rounded,filled"
            }
        }

        "RPGLE PGM" {

            return @{
                Shape = "box"
                Fill  = "#D9EAF7"
                Style = "rounded,filled"
            }
        }

        "DSPF" {

            return @{
                Shape = "box"
                Fill  = "#D9EAD3"
                Style = "rounded,filled"
            }
        }

        "RPG PGM" {

            return @{
                Shape = "box"
                Fill  = "#D9EAF7"
                Style = "rounded,filled"
            }
        }


        # ====================================================
        # SERVICE PROGRAM
        # ====================================================

        "*SRVPGM" {

            return @{
                Shape = "box"
                Fill  = "#E4D5F5"
                Style = "rounded,filled"
            }
        }


        # ====================================================
        # PHYSICAL FILE
        # ====================================================

        "PF" {

            return @{
                Shape = "cylinder"
                Fill  = "#d4b1b1"
                Style = "filled"
            }
        }


        # ====================================================
        # LOGICAL FILE
        # ====================================================

        "LF" {

            return @{
                Shape = "cylinder"
                Fill  = "#e8c4c4"
                Style = "filled"
            }
        }


        # ====================================================
        # GENERIC FILE
        # ====================================================

        "FILE" {

            return @{
                Shape = "cylinder"
                Fill  = "#F4CCCC"
                Style = "filled"
            }
        }


        # ====================================================
        # ANYTHING ELSE
        # ====================================================

        default {

            return @{
                Shape = "ellipse"
                Fill  = "#E8E8E8"
                Style = "filled"
            }
        }
    }
}


# ============================================================
# ADD GRAPHVIZ NODE
# ============================================================

function Add-GraphNode {

    param(
        [string]$ObjectName,
        [string]$Type,
        [int]$Depth = 1
    )

    # Don't create duplicate nodes

    if ($script:graphNodes.ContainsKey($ObjectName)) {
        return
    }

    # ========================================================
    # TRACK FOR HTML LISTS
    # ========================================================

    if ($Type -in @(
        "*PGM",
        "*SRVPGM",
        "CL Pgm",
        "RPG Pgm",
        "RPGLE Pgm"
    )) {
        $script:usedPrograms[$ObjectName] = $Type
    }
    else {
        $script:usedFiles[$ObjectName] = $Type
    }
    

    # ========================================================
    # GET METADATA
    # ========================================================

    $metadata = Get-ObjectMetadata $ObjectName

    $library = ""
    $description = ""

    if ($null -ne $metadata) {

        $description = Escape-Html (
            Get-PropertyValue `
                -Object $metadata `
                -PropertyName "ODOBTX"
        )

        $library = Escape-Html (
            Get-PropertyValue `
                -Object $metadata `
                -PropertyName "ODLBNM"
        )
    }


    # Escape values for Graphviz

    $nameText = Escape-DotText $ObjectName
    $typeText = Escape-DotText $Type
    $libraryText = Escape-DotText $library
    $descriptionText = Escape-DotText $description


    # Build node label

    $label = $nameText

    if (-not [string]::IsNullOrWhiteSpace($descriptionText)) {
        $label += "\n$descriptionText"
    }

    $label += "\n$typeText"

    if (-not [string]::IsNullOrWhiteSpace($libraryText)) {
        $label += "\n$libraryText"
    }


    # Get style

    $style = Get-NodeStyle $Type


    # Add node  

    $script:graphNodes[$ObjectName] = @"
    "$nameText" [
        label="$label",
        shape="$($style.Shape)",
        style="$($style.Style)",
        fillcolor="$($style.Fill)"
    ];
"@
}


# ============================================================
# GET FILE USAGE DESCRIPTION
# ============================================================

function Get-UsageDescription {

    param(
        [string]$UsageCode  
    )

    if ([string]::IsNullOrWhiteSpace($UsageCode)) {
        return ""
    }

    switch ($UsageCode.Trim()) {

        "3" {
            return "Upd"
        }

        "5" {
            return "Outp/Upd"
        }

        "7" {
            return "Outp/Upd"
        }

        default {
            return ""
        }
    }
}
# ============================================================
# ADD GRAPHVIZ EDGE
# ============================================================

function Add-GraphEdge {

    param(
        [string]$From,
        [string]$To,
        [string]$Relationship,
        [string]$UsageCode 
    )


    if ($null -eq $UsageCode) {
        $UsageCode = " "
    }

    # Unique edge ID

    $key = "$From|$To|$Relationship"

    if ($script:graphEdges.ContainsKey($key)) {
        return
    }


    $fromText = Escape-DotText $From
    $toText   = Escape-DotText $To


    # Program CALL

    if ($Relationship -eq "CALL") {

        $script:graphEdges[$key] = @"
    "$fromText" -> "$toText" [
        style="solid",
        color="#555555",
        arrowhead="normal"
    ];
"@
    }


    # File USE

    else {

        $usageLabel = Get-UsageDescription $UsageCode
        $usageLabel = Escape-DotText $usageLabel


        $script:graphEdges[$key] = @"
        "$fromText" -> "$toText" [
           style="dashed",
           color="#999999",
           arrowhead="vee",
           label="$usageLabel"
    ];
"@
    }
}


# ============================================================
# RENDER PROGRAM
# ============================================================

function Render-Program {

    param(
        [string]$ProgramName,
        [int]$Depth = 1,
        [hashtable]$Path = @{}
    )


    # Maximum depth

    if ($Depth -gt $maxDepth) {

        Write-Host "  Maximum depth reached: $ProgramName"

        return
    }


    # Detect circular reference

    if ($Path.ContainsKey($ProgramName)) {

        Write-Host "  Circular reference detected: $ProgramName"

        return
    }


    # Create new path

    $newPath = @{}

    foreach ($key in $Path.Keys) {
        $newPath[$key] = $true
    }

    $newPath[$ProgramName] = $true


    # Determine program type

    $programType = "*PGM"

    $metadata = Get-ObjectMetadata $ProgramName

    if ($null -ne $metadata) {

        $programType = Get-ObjectType `
            -ObjectName $ProgramName `
            -ReferenceType "*PGM"

    }
    else {

        $programType = "*PGM"

    }

    # Add current program
    Add-GraphNode `
        -ObjectName $ProgramName `
        -Type $programType `
        -Depth $Depth


    # ========================================================
    # FILES USED BY PROGRAM
    # ========================================================

    if ($includeFilesInDiagram) {

        if ($programFilesHash.ContainsKey($ProgramName)) {

            foreach ($row in $programFilesHash[$ProgramName]) {

                $fileName = ""

                if ($null -ne $row.WHFNAM) {
                    $fileName = $row.WHFNAM.Trim()
                }

                if ([string]::IsNullOrWhiteSpace($fileName)) {
                    continue
                }

                if ($objectExcludes -contains $fileName) {
                    continue
                }

                $referenceType = ""

                if ($null -ne $row.WHOTYP) {
                    $referenceType = $row.WHOTYP.Trim().ToUpper()
                }

                # Determine file type
                $fileType = Get-ObjectType `
                    -ObjectName $fileName `
                    -ReferenceType $referenceType

                # Add file node
                Add-GraphNode `
                    -ObjectName $fileName `
                    -Type $fileType `
                    -Depth ($Depth + 1)

                # Program -> File
                $usageCode = ""

                if ($null -ne $row.WHFUSG) {
                    $usageCode = $row.WHFUSG.Trim()
                }

                Add-GraphEdge `
                    -From $ProgramName `
                    -To $fileName `
                    -Relationship "USE" `
                    -UsageCode $usageCode
            }
        }
    }


    # ========================================================
    # PROGRAMS CALLED BY PROGRAM
    # ========================================================

    if ($programCallsHash.ContainsKey($ProgramName)) {

        foreach ($row in $programCallsHash[$ProgramName]) {

            $childProgram = ""

            if ($null -ne $row.WHFNAM) {
                $childProgram = $row.WHFNAM.Trim()
            }

            if ([string]::IsNullOrWhiteSpace($childProgram)) {
                continue
            }

            if ($objectExcludes -contains $childProgram) {
                continue
            }

            # Determine actual child program type

            $childReferenceType = "*PGM"

            if ($null -ne $row.WHOTYP) {
                $childReferenceType = $row.WHOTYP.Trim().ToUpper()
            }

            $childType = Get-ObjectType `
                -ObjectName $childProgram `
                -ReferenceType $childReferenceType

            # Add child program

            Add-GraphNode `
                -ObjectName $childProgram `
                -Type $childType `
                -Depth ($Depth + 1)


            # Parent -> Child CALL

            Add-GraphEdge `
                -From $ProgramName `
                -To $childProgram `
                -Relationship "CALL"  

            # Recurse

            Render-Program `
                -ProgramName $childProgram `
                -Depth ($Depth + 1) `
                -Path $newPath
        }
    }
}

# ============================================================
# TEST IF REFERENCE IS A PROGRAM
# ============================================================

function Test-IsProgramReference {

    param(
        [string]$ReferenceType
    )

    if ([string]::IsNullOrWhiteSpace($ReferenceType)) {
        return $false
    }

    return $ReferenceType.Trim().ToUpper() -in @(
        "*PGM",
        "*SRVPGM",
        "CL PGM",
        "RPGLE PGM",
        "RPG PGM"
    )
}

# ============================================================
# BUILD GRAPHVIZ DOCUMENT
# ============================================================

function Build-Graphviz {

    param(
        [string]$ProgramName
    )


    # --------------------------------------------------------
    # Start DOT document
    # --------------------------------------------------------

    $dot = @"
digraph ProgramHierarchy {

    graph [
        rankdir=TB,
        bgcolor="white",
        pad=0.5,
        nodesep=0.5,
        ranksep=0.8,
        splines=polyline,
        concentrate=false
    ];

    node [
        fontname="Arial",
        fontsize=10,
        margin="0.15,0.10"
    ];

    edge [
        fontname="Arial",
        fontsize=8,
        arrowsize=0.7
    ];

"@


    # --------------------------------------------------------
    # Nodes
    # --------------------------------------------------------

    foreach ($node in $script:graphNodes.Values) {

        $dot += $node
        $dot += "`r`n"
    }


    # --------------------------------------------------------
    # Edges
    # --------------------------------------------------------

    foreach ($edge in $script:graphEdges.Values) {

        $dot += $edge
        $dot += "`r`n"
    }


    # --------------------------------------------------------
    # Legend
    # --------------------------------------------------------

    $dot += @"

    subgraph cluster_legend {
    
        label="IBM i Object Types";        
        fontsize=10;
        fontname="Arial";
        color="#CCCCCC";
        rankdir=LR;
        ranksep=0.015;
        nodesep=0.015;

        legend_program [
            label="Program",
            shape="box",
            style="rounded,filled",
            fillcolor="#D9EAF7"
        ];

        legend_srvpgm [
            label="Service Program",
            shape="box",
            style="rounded,filled",
            fillcolor="#E4D5F5"
        ];

        legend_pf [
            label="Physical File",
            shape="cylinder",
            style="filled",
            fillcolor="#F4CCCC"
        ];

        legend_lf [
            label="Logical File",
            shape="cylinder",
            style="filled",
            fillcolor="#e8c4c4"
        ];

        legend_dspf [
            label="Display File",
            shape="cylinder",
            style="filled",
            fillcolor="#D9EAD3"
        ];        

        legend_call [
            label="Solid = Program CALL",
            shape="plaintext"
        ];

        legend_use [
            label="Dashed = File USE",
            shape="plaintext"
        ];

        legend_program -> legend_srvpgm [
            style="invis"
        ];

        legend_srvpgm -> legend_pf [
            style="invis"
        ];

        legend_pf -> legend_lf [
            style="invis"
        ];

        legend_lf -> legend_dspf [
            style="invis"
        ];

        legend_dspf -> legend_call [
            style="invis"
        ];

        legend_call -> legend_use [
            style="invis"
        ];
    }

}
"@

    return $dot
}


# ============================================================
# BUILD HTML PAGE
# ============================================================

function Build-HtmlPage {

    param(
        [string]$ProgramName,
        [string]$SvgFileName
    )

    $safeName = Escape-Html $ProgramName

   # Get program metadata
    $metadata = Get-ObjectMetadata $ProgramName

    $description = ""
    $library = ""

    ## get description for main program - mmc
    if ($null -ne $metadata) {
        $description = Get-PropertyValue `
            -Object $metadata `
            -PropertyName "ODOBTX"
    }
    
    ## get library for main program - mmc
    if ($null -ne $metadata) {
        $library = Get-PropertyValue `
            -Object $metadata `
            -PropertyName "ODLBNM"
    }
    

    $html = @"
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>IBM i Hierarchy - $safeName</title>
    <style>
        body {
            font-family: Arial, Helvetica, sans-serif;
            margin: 20px;
            color: #222;
            background: #fafafa;
        }
        .header {
            display: flex;
            justify-content: space-between;
            align-items: flex-start;

            width: 100%;
            margin-bottom: 20px;
            padding-bottom: 10px;

            border-bottom: 2px solid #7FA9C4;
        }

        .header-info {
            text-align: left;
        }
        .header h1 {
            margin: 0;
            font-size: 1.6em;
            color: #1a3a5c;
        }
        .header a {
            color: #0066cc;
            text-decoration: none;
            font-weight: bold;
            font-size: 1.05em;
            padding: 6px 14px;
            border: 1px solid #0066cc;
            border-radius: 4px;
            background: #fff;
        }
        .header a:hover {
            background: #0066cc;
            color: #fff;
        }
.program-name {
    font-size: 1.6em;
    font-weight: bold;
    color: #1a3a5c;
    margin-bottom: 4px;
}

.description {
    font-size: 0.95em;
    color: #555;
    line-height: 1.4;
}

.library {
    font-size: 0.85em;
    color: #777;
    margin-top: 2px;
}

.index-link {
    color: #0066cc;
    text-decoration: none;
    font-weight: bold;
    font-size: 1.05em;
    margin-left: 20px;
}

.index-link:hover {    
    color: #fff;
}

.diagram {
    margin: 25px 0;
    background: #fff;
    padding: 15px;
    border: 1px solid #ddd;
    border-radius: 6px;
    box-shadow: 0 1px 3px rgba(0,0,0,0.08);

    overflow: visible;
}

.diagram img {
    display: block;

    width: auto;
    height: auto;

    max-width: none;

    /* Prevent browser from shrinking the graph */
    min-width: 1200px;
}
        
        .lists {
            display: flex;
            gap: 40px;
            margin-top: 40px;
            flex-wrap: wrap;
        }
        .list-box {
            flex: 1;
            min-width: 280px;
            background: #fff;
            padding: 18px 22px;
            border: 1px solid #ddd;
            border-radius: 6px;
            box-shadow: 0 1px 3px rgba(0,0,0,0.06);
        }
        .list-box h2 {
            margin-top: 0;
            margin-bottom: 12px;
            padding-bottom: 6px;
            border-bottom: 2px solid #7FA9C4;
            color: #1a3a5c;
            font-size: 1.25em;
        }
        .list-box ul {
            list-style-type: disc;
            padding-left: 22px;
            margin: 0;
        }
        .list-box li {
            margin: 5px 0;
            line-height: 1.4;
        }
        .type {
            color: #666;
            font-size: 0.88em;
        }
        .count {
            color: #888;
            font-size: 0.9em;
            font-weight: normal;
        }
    </style>
</head>
<body>
    <div class="header">
        <div class="header-info">
            <div class="program-name">$safeName</div>
            <div class="description">$description</div>
            <div class="library">$library</div>            
        </div>

        <a class="index-link" href="../output_programs/$safeName.html">Return</a>
        
    </div>

    <div class="diagram">
        <img src="$SvgFileName" alt="Program / File hierarchy for $safeName" />
    </div>

    <div class="lists">
        <div class="list-box">
            <h2>Programs used <span class="count">($($script:usedPrograms.Count))</span></h2>
            <ul>
"@

##-------

# Sorted programs
$sortedPrograms = $script:usedPrograms.Keys | Sort-Object

if ($sortedPrograms.Count -eq 0) {
    $html += "<li><em>None</em></li>`n"
}
else {
    foreach ($p in $sortedPrograms) {
        $type = Escape-Html $script:usedPrograms[$p]
        $name = Escape-Html $p

        $desc = ""
        $metadata = Get-ObjectMetadata $p
        if ($null -ne $metadata) {
            ## description
            $desc = Escape-Html (Get-PropertyValue -Object $metadata -PropertyName "ODOBTX")
        }

        if ([string]::IsNullOrWhiteSpace($desc)) {
            $html += "<li><strong>$name</strong>&nbsp;
                     <span class=`"type`">($type)</span></li>`n"
        }
        else {
            $html += "<li><strong>$name</strong>&nbsp;
            <span class=`"type`">($type)</span>&nbsp;
            <span class=`"desc`">$desc</span></li>`n"
        }
    }
}

$html += @"
            </ul>
        </div>

        <div class="list-box">
            <h2>Files used <span class="count">($($script:usedFiles.Count))</span></h2>
            <ul>
"@

# Sorted files, allow user to configure to suppress files

if ($includeFilesInDiagram) {
    $sortedFiles = $script:usedFiles.Keys | Sort-Object
}


if ($sortedFiles.Count -eq 0) {
    $html += "                <li><em>None</em></li>`n"
}
else {
    foreach ($f in $sortedFiles) {
        $type = Escape-Html $script:usedFiles[$f]
        $name = Escape-Html $f

        $desc = ""
        $metadata = Get-ObjectMetadata $f
        if ($null -ne $metadata) {
            $desc = Escape-Html (Get-PropertyValue -Object $metadata -PropertyName "ODOBTX")
        }

        if ([string]::IsNullOrWhiteSpace($desc)) {
            $html += "<li><strong>$name</strong> 
            <span class=`"type`">($type)</span></li>`n"
        }
        else {
            $html += "<li><strong>$name</strong> 
            <span class=`"type`">($type)</span>
            <span class=`"desc`">$desc</span></li>`n"
        }
    }
}

##----- 
    $html += @"
            </ul>
        </div>
    </div>
</body>
</html>
"@

    return $html
}


# ============================================================
# CHECK GRAPHVIZ
# ============================================================

Write-Host ""
Write-Host "==============================================="
Write-Host " IBM i Program / File Hierarchy"
Write-Host "==============================================="
Write-Host ""


$dotCommand = Get-Command `
    dot.exe `
    -ErrorAction SilentlyContinue


if (-not $dotCommand) {

    Write-Error @"

Graphviz was not found.

Make sure Graphviz is installed and dot.exe
is available in PATH.

Test with:

    dot -V

"@

    exit 1
}


Write-Host "Graphviz:"
& dot.exe -V

Write-Host ""


# ============================================================
# CREATE OUTPUT DIRECTORY
# ============================================================

if (-not (Test-Path $outputLocation)) {

    New-Item `
        -ItemType Directory `
        -Path $outputLocation `
        -Force |
        Out-Null
}


# ============================================================
# LOAD INPUT DATA
# ============================================================

try {

    Load-ProgramReferences

    Load-AllObjects

    Load-ProgramList

}
catch {

    Write-Error $_.Exception.Message

    exit 1
}


# ============================================================
# SHOW PROGRAMS TO PROCESS (once)
# ============================================================

Write-Host ""
Write-Host "==============================================="
Write-Host " PROGRAMS TO PROCESS"
Write-Host "==============================================="
Write-Host "Count: $($allProgramList.Count)"
Write-Host ""

foreach ($p in $allProgramList) {
    Write-Host "  $p"
}

Write-Host ""


# ============================================================
# PROCESS EACH TOP-LEVEL PROGRAM
# ============================================================

foreach ($program in $allProgramList) {

    # Make safe filename

    $safeProgramName =
        $program -replace '[\\/:*?"<>|]', '_'


    # Output files

    Write-Host ""
    Write-Host "Writing to $outputLocation"


    $outputDot = Join-Path `
        $outputLocation `
        "$safeProgramName.dot"

    $outputSvg = Join-Path `
        $outputLocation `
        "$safeProgramName.svg"

    $outputPng = Join-Path `
        $outputLocation `
        "$safeProgramName.png"

    $outputHtml = Join-Path `
        $outputLocation `
        "$safeProgramName.html"


    # --------------------------------------------------------
    # IMPORTANT:
    #
    # Reset graph for every top-level program.
    #
    # Otherwise nodes from the previous program would remain.
    # --------------------------------------------------------

    $script:graphNodes    = @{}
    $script:graphEdges    = @{}
    $script:usedPrograms  = @{}
    $script:usedFiles     = @{}


    # Render this program

    Render-Program `
        -ProgramName $program `
        -Depth 1 `
        -Path @{}


    # ========================================================
    # BUILD DOT
    # ========================================================

    $dot = Build-Graphviz `
        -ProgramName $program

    # Write UTF-8 WITHOUT BOM.
    # Graphviz does not handle the PowerShell 5.1 UTF-8 BOM correctly.
    [System.IO.File]::WriteAllText(
        $outputDot,
        $dot,
        (New-Object System.Text.UTF8Encoding($false))
    )

    Write-Host ""
    Write-Host "  DOT:"
    Write-Host "    $outputDot"


    # ========================================================
    # CREATE SVG
    # ========================================================

    Write-Host ""
    Write-Host "  Creating SVG..."


    & dot.exe `
        -Tsvg `
        $outputDot `
        -o $outputSvg


    if ($LASTEXITCODE -ne 0) {

        Write-Warning `
            "Graphviz failed creating SVG for $program"

        continue
    }


    Write-Host "  SVG:"
    Write-Host "    $outputSvg"


    # ========================================================
    # CREATE PNG
    # ========================================================

    Write-Host ""
    Write-Host "  Creating PNG..."


    & dot.exe `
        -Tpng `
        $outputDot `
        -o $outputPng


    if ($LASTEXITCODE -ne 0) {

        Write-Warning `
            "Graphviz failed creating PNG for $program"

        continue
    }


    Write-Host "  PNG:"
    Write-Host "    $outputPng"


    # ========================================================
    # CREATE HTML
    # ========================================================

    Write-Host ""
    Write-Host "  Creating HTML..."

    $html = Build-HtmlPage `
        -ProgramName $program `
        -SvgFileName "$safeProgramName.svg"

    $html |
        Set-Content `
            -Path $outputHtml `
            -Encoding UTF8


    Write-Host "  HTML:"
    Write-Host "    $outputHtml"


    # Done

    Write-Host ""
    Write-Host "  Completed: $program"
}


# ============================================================
# FINAL SUMMARY
# ============================================================

Write-Host ""
Write-Host "==============================================="
Write-Host " All Program Hierarchies Generated"
Write-Host "==============================================="
Write-Host ""

Write-Host "Output directory:"
Write-Host "  $outputLocation"

Write-Host ""

if (Test-Path $outputLocation) {

    $files = @(Get-ChildItem `
        -Path $outputLocation `
        -File)

    Write-Host "Files found: $($files.Count)"
    Write-Host ""

    foreach ($file in $files) {
        Write-Host "  $($file.FullName)"
    }

}
else {

    Write-Warning "Output directory does not exist:"
    Write-Warning $outputLocation
}

Write-Host ""
Write-Host "Done."