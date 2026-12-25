# Copyright (c) 2026 ITP Systems
# Licensed under the MIT License
#
# Powershell script RF_PGM_REF.ps1
#
# Goal: generate a series of HTML files representing all files found in specified libraries
#
# languages : powershell, javascript, jquery, css
#
# Input files: 
#  - csv_files/RF_ALL_OBJ.csv -> output from DSPOBJ 
#  - csv_files/RF_FILE_FIELDS.csv -> output from DSPFFD

# 
# to run: in powershell type .\RF_FILE_FIELDS.ps1
#
# Processing:
# Read file RF_ALL_OBJ.csv into hash array FileHash
# Read file RF_FILE_FIELDS.csv into hash array  FileFieldHash
# for each record where FileHash.ODOBAT = 'PF' :
# Read all corresponding records in FileFieldHash.WHFILE 
# Write all fields in a table, one html file per table

# Data Types 
# A	Alphanumeric string (most common)
# B	Binary	Integer stored in binary format
# S	Zoned Decimal	Numeric, stored as character digits
# P	Packed Decimal	Compact numeric (2 digits per byte)
# F	Floating Point	Approximate numeric (scientific)
# L	Date	Date field
# T	Time	Time field
# Z	Timestamp (not in your list but common)	Date + Time
# O	Object	Used internally (rare in DDS)
# J	DBCS	Double-byte character set (Japanese/Asian text)
# E	UCS-2	Unicode character data
# H	Graphic	Double-byte graphic string

 # -------------------------------------------------------------------------------------
 #  /* Program:       UTLC504                                         */
 #  /* Description:   List all fields in files                        */
 #  /* Parms          TLIB - library analysed                         */
 #  /*                FLIB - lib to store files                       */
 #  /* Example:       CALL PGM(UTLC504) PARM('FASTBREED' 'TORONTO221')*/
 #
 #  PGM PARM(&TLib &FLib)
 #
 #  DCLF FILE(UTLP501)
 #  DCL VAR(&LOOP) TYPE(*LGL) VALUE('1')
 #  DCL VAR(&Flib) TYPE(*CHAR) LEN(10)
 #  DCL VAR(&TLib) TYPE(*CHAR) LEN(10)
 #
 #  DLTOBJ OBJ(&Flib/UTLP504) OBJTYPE(*FILE)
 #  MONMSG     MSGID(CPF0000)
 #
 #  DLTOBJ OBJ(QADSPFFD/QTEMP) OBJTYPE(*FILE)
 #  MONMSG     MSGID(CPF0000)
 #
 #
 # /* In case we don't have permission to use QSYS.QADSPFFD */
 # DSPFFD FILE(QADSPFFD) OUTPUT(*OUTFILE)  +
 #       OUTFILE(QTEMP/QADSPFFD) OUTMBR(*FIRST *ADD)
 #
 #  CRTDUPOBJ  OBJ(QADSPFFD) FROMLIB(QTEMP) OBJTYPE(*FILE) +
 #             TOLIB(&FLIB) NEWOBJ(UTLP504)
 #
 #  OVRDBF     FILE(QADSPFFD) TOFILE(&FLib/UTLP504)
 #
 #  DOWHILE  COND(&LOOP)
 #       RCVF
 #       MONMSG MSGID(CPF0864) EXEC(LEAVE)
 #
 #         IF COND(&ODOBAT *EQ 'PF') THEN(DO)
 #             DSPFFD     FILE(&ODLBNM/&ODOBNM) OUTPUT(*OUTFILE) +
 #                          OUTFILE(&FLIB/UTLP504) OUTMBR(*FIRST *ADD)
 #            MONMSG MSGID(CPF0000)
 #         ENDDO
 #    ENDDO
 #
 #  ENDPGM
 # -------------------------------------------------------------------------------------
 # CL programs for extraction
 #   /* Program:       UTLC505                                       
 #   /* Description:   List all logicals, Keys on logicals           
 #   /* Parms          FLIB - lib to store files                     
 #   /*                                                              
 #   /* Create work files before Compiling                           
 #   /*     DSPDBR FILE(QADSPDBR) OUTPUT(*OUTFILE)  +                
 #   /*        OUTFILE(<YOURLIB>/UTLP505) OUTMBR(*FIRST *ADD)        
 #   /*                                                              
 #   /*      DSPFD FILE(QADBLDNC)  TYPE(*ACCPTH)  OUTPUT(*OUTFILE)   
 #   /*        OUTFILE(<YOURLIB>/UTLP506) OUTMBR(*FIRST *ADD)        
 #   /*                                                              
 #   /* Usage example:                                               
 #   /*      ADDLIBLE <each library needed>                          
 #   /*      CALL PGM(UTLC505) PARM('TORONTO221')                    
 # 
 #     PGM PARM(&FLib)                                         
                                                          
 #    DCLF FILE(UTLP501)                                      
 #    DCL VAR(&LOOP) TYPE(*LGL) VALUE('1')                    
 #    DCL VAR(&FLib) TYPE(*CHAR) LEN(10)                      
 #                                                           
 #   CLRPFM  UTLP505                                         
 #   MONMSG     MSGID(CPF0000)                               
 #                                                           
 #   CLRPFM  UTLP506                                         
 #   MONMSG     MSGID(CPF0000)                               
 #                                                           
 #   DOWHILE  COND(&LOOP)                                    
 #     RCVF                                               
 #        MONMSG MSGID(CPF0864) EXEC(LEAVE)                  
 #        /* capture logicals on Physical */                            
 #        IF COND(&ODOBAT *EQ 'PF') THEN(DO)                            
 #                                                                      
 #            DSPDBR FILE(&ODOBNM) OUTPUT(*OUTFILE) +                   
 #                   OUTFILE(&FLIB/UTLP505) OUTMBR(*FIRST *ADD)         
 #            MONMSG MSGID(CPF0000)                                     
 #        ENDDO                                                         
 #                                                                      
 #        /* capture keys on logicals (access pasth) */                 
 #        IF COND(&ODOBAT *EQ 'LF') THEN(DO)                            
 #            DSPFD      FILE(&ODOBNM) TYPE(*ACCPTH) OUTPUT(*OUTFILE) + 
 #                         FILEATR(*LF) OUTFILE(&FLIB/UTLP506) +        
 #                         OUTMBR(*FIRST *ADD)                          
 #            MONMSG MSGID(CPF0000)                                     
 #                                                                      
 #        ENDDO   
 #    ENDDO       
 #                
 #  ENDPGM                                                                            
 # -------------------------------------------------------------------------------------

Set-StrictMode -Version Latest

# ========================== CONFIG ==========================
$RF_ALL_OBJ          = '../csv_files/RF_ALL_OBJ.csv'
$RF_FILE_FIELDS      = '../csv_files/RF_FILE_FIELDS.csv'
$RF_LOGICALS         = '../csv_files/RF_LOGICALS.csv'
$RF_LF_ACCESS_PATHS  = '../csv_files/RF_LF_ACCESS_PATHS.csv'
$outputLocation      = '../output_files/'

# Script-level variables
$script:allObjHash       = @{}
$script:fileFieldsHash   = @{}
$script:fieldMetaHash    = @{}
$script:fileLogicalsHash = @{}
$script:fileAccessPathHash = @{}
$script:fileIndexList    = @()

# Ensure output folder exists
if (-not (Test-Path $outputLocation)) {
    New-Item -ItemType Directory -Path $outputLocation -Force | Out-Null
}

# =========================================================
# Helper Functions
# =========================================================

# =========================================================
# Convert dates
# =========================================================

function fnConvertDate {
    param (
        $century,   # Can be null or empty
        $dateStr    # YYMMDD as string
    )

    if (-not $dateStr) { return "" }

    $dateStr = "$dateStr".Trim()
    if ($dateStr.Length -ne 6) { 
        # Fallback: try old combined format
        return fnConvertLegacyDate $dateStr 
    }

    $yy = $dateStr.Substring(0,2)
    $mm = $dateStr.Substring(2,2)
    $dd = $dateStr.Substring(4,2)

    $year = if ($century -eq '1') { "20$yy" } else { "19$yy" }

    try {
        return "$year-$mm-$dd"
    }
    catch {
        return "$year-$mm-$dd"
    }
}

# Legacy support (for WHDTTM, WHCRTD etc.)
function fnConvertLegacyDate {
    param ($val)
    # Your original logic for CYYMMDD or other formats
    if (-not $val) { return "" }
    $val = "$val".Trim()

    if ($val.Length -ge 7) {
        $c  = $val.Substring(0,1)
        $yy = $val.Substring(1,2)
        $mm = $val.Substring(3,2)
        $dd = $val.Substring(5,2)
        $year = if ($c -eq '1') { "20$yy" } else { "19$yy" }
        return "$year-$mm-$dd"
    }
    return $val
}

# =========================================================
# Helper Function: get Type
# =========================================================

function fnGetType {
    param ($t)
    switch ($t) {
        'A' { 'Alpha' }
        'B' { 'Binary Int' }
        'S' { 'Zoned Decimal' }
        'P' { 'Packed Decimal' }
        'F' { 'Floating Point' }
        'L' { 'Date' }
        'T' { 'Time' }
        'Z' { 'Timestamp' }
        'O' { 'Object' }
        'J' { 'DBCS' }
        'E' { 'UCS-2' }
        'H' { 'Graphic' }
        default { $t }
    }
}

# -------------------------------------------------------
# Format numeric length/decimal
# -------------------------------------------------------
function fnFormatLenDec {
    param (
        [string]$type,
        [string]$len,
        [string]$dec
    )

    if (-not $len) { return "" }

    # numeric types that support decimals
    $numericTypes = @('S','P','B','F')

    if ($numericTypes -contains $type) {
        if ($dec) {
            return "$len,$dec"
        }
        return "$len"
    }

    # non-numeric → suppress decimals
    return "$len"
}

# -------------------------------------------------------
# Get objet description
# -------------------------------------------------------
function fnGetObjectDesc {
    param([string]$objName)
    if ($script:allObjHash.ContainsKey($objName)) {
        return $script:allObjHash[$objName][0].ODOBTX
    }
    return ""
}

# =========================================================
# Load Data
# =========================================================

function fnLoadAllObj {
    $csv = Import-Csv $RF_ALL_OBJ
    $script:allObjHash = $csv | Group-Object ODOBNM -AsHashtable -AsString
}

function fnLoadFileFields {
    $csv = Import-Csv $RF_FILE_FIELDS

    $script:fileFieldsHash = $csv | Group-Object WHFILE -AsHashtable -AsString

    $script:fieldMetaHash = @{}
    foreach ($r in $csv) {
        if (-not $script:fieldMetaHash.ContainsKey($r.WHFLDI)) {
            $script:fieldMetaHash[$r.WHFLDI] = $r
        }
    }
}

function fnLoadLogicalFiles {
    $csv = Import-Csv $RF_LOGICALS
    $script:fileLogicalsHash = $csv | Group-Object WHRFI -AsHashtable -AsString
}

function fnLoadAccessPath {
    $csv = Import-Csv $RF_LF_ACCESS_PATHS
    $script:fileAccessPathHash = $csv | Group-Object APFILE -AsHashtable -AsString
}

# =========================================================
# Generate Logical Files Section
# =========================================================

function fnGenerateLogicalSection {
    param (
        [string]$fileName,
        [object]$header
    )

    $logicals = $script:fileLogicalsHash[$fileName]
    if (-not $logicals) { return "" }

    $html = @"
<h3>Logical Files using $($header.WHFILE)</h3>
<table class='main-table'>
<thead>
    <tr>
        <th>Logical File</th>
        <th>Description</th>
        <th>Library</th>
        <th>Member</th>
        <th>Access Path Keys</th>
    </tr>
</thead>
<tbody>
"@

    foreach ($lf in $logicals) {
        $lfName = $lf.WHREFI
        $lfDesc = fnGetObjectDesc $lfName
        $keysHtml = @()

        if ($script:fileAccessPathHash.ContainsKey($lfName)) {
            foreach ($k in $script:fileAccessPathHash[$lfName]) {
                if (-not $k.APKEYF) { continue }

                $meta = $script:fieldMetaHash[$k.APKEYF]

                $type = if ($meta) { fnGetType $meta.WHFLDT } else { "" }
                $len  = if ($meta) { fnFormatLenDec $meta.WHFLDT $meta.WHFLDB $meta.WHFLDP } else { "" }
                $desc = if ($meta) { $meta.WHFTXT } else { "" }

                $dir = switch ($k.APKSEQ) {
                    'A' { 'ASC' }
                    'D' { 'DESC' }
                    default { '' }
                }

                $keysHtml += "<div class='key-row'><b>$($k.APKEYF)</b> - $desc <span class='type'>$type $len $dir</span></div>"
            }
        }

        $keyText = if ($keysHtml.Count -gt 0) { $keysHtml -join "<br>" } else { "<em>(no keys defined)</em>" }

        $html += @"
<tr>
    <td><strong>$lfName</strong></td>
    <td>$lfDesc</td>
    <td>$($lf.WHRELI)</td>
    <td>$($lf.WHREMB)</td>
    <td>$keyText</td>
</tr>
"@
    }

    $html += "</tbody></table>"
    return $html
}

# =========================================================
# Generate HTML for index file
# =========================================================

function fnGenerateHtmlForFile {
    param ($fileName)

    $fields = $script:fileFieldsHash[$fileName]
    if (-not $fields) { return }

    $header = $fields[0]
    $isoDate = fnConvertDate $header.WHDTTM
    $createDate = fnConvertDate $header.WHCRTD

    $html = @"
<!DOCTYPE html>
<html>
<head>
<meta charset='UTF-8'>
<title>$fileName - Fields</title>
<link rel='stylesheet' href='../includes/style.css'>

<style>
body { 
    margin: 15px; 
    font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; 
    line-height: 1.5;
}

.menubar {
    display: flex; 
    justify-content: space-between; 
    align-items: center;
    background: #f0f4f8; 
    padding: 10px 15px; 
    border-radius: 6px; 
    margin-bottom: 15px;
}

.compact-header {
    background: #f7f9fc; 
    border: 1px solid #d0d7e2; 
    border-radius: 6px;
    padding: 12px; 
    margin-bottom: 20px;
}
.compact-row { 
    display: flex; 
    gap: 25px; 
    flex-wrap: wrap; 
    font-size: 14px;
}

.main-table {
    border-collapse: collapse;
    margin: 15px 0;
    font-size: 14px;
}

.main-table th, .main-table td {
    border: 1px solid #d0d7e2;
    padding: 8px 10px;
    text-align: left;
    vertical-align: top;
}

/* STICKY HEADER */
.main-table thead {
    position: sticky;
    top: 0;
    z-index: 100;
    background: #f7f9fc;
}

.main-table th {
    background: #f7f9fc;
    position: sticky;
    top: 0;
    box-shadow: 0 2px 4px rgba(0,0,0,0.1);
    font-weight: 600;
}

.name { font-weight: 600; width: 140px; }
.altname { width: 140px; color: #555; }
.desc { min-width: 220px; }
.type, .field_length { text-align: center; width: 110px; }
.ref_file { font-size: 13px; color: #0066cc; }

/* Key rows in logical section */
.key-row { padding: 3px 0; border-bottom: 1px dashed #eee; }
</style>
</head>
<body>

<div class="menubar">
    <h3>File Field Analysis</h3>
    <a href="File_Fields.html">File Index</a>
    <a href="../output_programs/menu.html">Menu</a>
    <a href="../output_programs/scheduled_jobs.html">Scheduled Jobs</a>
    <a href="../output_programs/index_top_level_programs.html">Top level Programs</a>    
</div>

<div class="compact-header">
    <div class="compact-row">
        <div><b>File:</b> $($header.WHFILE)</div>
        <div><b>Library:</b> $($header.WHLIB)</div>
        <div><b>Description:</b> $($header.WHTEXT)</div>
    </div>
    <div class="compact-row">
        <div><b>Format:</b> $($header.WHNAME)</div>
        <div><b>Fields:</b> $($header.WHFLDN)</div>
        <div><b>Created:</b> $createDate</div>
        <div><b>Retrieved:</b> $isoDate</div>
    </div>
</div>

<h3>Fields</h3>
<table class="main-table">
<thead>
<tr>
    <th>Field</th>
    <th>Long Name</th>
    <th>Description</th>
    <th>Type</th>
    <th>Len,Dec</th>
    <th>Column Headings</th>
    <th>Ref File</th>
</tr>
</thead>
<tbody>
"@

    foreach ($f in $fields) {
        $type = fnGetType $f.WHFLDT
        $len  = fnFormatLenDec $f.WHFLDT $f.WHFLDB $f.WHFLDP

        $html += @"
<tr>
    <td class='name'>$($f.WHFLDI)</td>
    <td class='altname'>$($f.WHFLDE)</td>
    <td class='desc'>$($f.WHFTXT)</td>
    <td class='type'>$type</td>
    <td class='field_length'>$len</td>
    <td>$($f.WHCHD1)/$($f.WHCHD2)/$($f.WHCHD3)</td>
    <td class='ref_file'>$($f.WHRLIB)/$($f.WHRFIL)</td>
</tr>
"@
    }

    $html += "</tbody></table>"

    # Logical Files Section
    $html += fnGenerateLogicalSection $fileName $header

    $html += "</body></html>"

    $outFile = "$outputLocation$fileName.html"
    $html | Out-File -Encoding UTF8 $outFile

    $script:fileIndexList += $fileName
    Write-Host "✅ Generated: $fileName.html"
}


# =========================================================
# Generate Index Page - Single Big Table + 2-Char Sub-Headers
# =========================================================

function fnGenerateIndex {
    $sorted = $script:fileIndexList | Sort-Object

    $html = @"
<!DOCTYPE html>
<html>
<head>
<meta charset='UTF-8'>
<title>File Fields Index</title>
<link rel='stylesheet' href='../includes/style.css'>

<style>
body { 
    font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; 
    margin: 15px; 
    line-height: 1.5;
}

.menubar {
    display: flex; 
    justify-content: space-between; 
    align-items: center;
    background: #f0f4f8; 
    padding: 10px 15px; 
    border-radius: 6px; 
    margin-bottom: 15px;
}

h2 { margin: 10px 0 15px 0; }

.index-table {     
    border-collapse: collapse; 
    font-size: 14px;
}

.index-table th, .index-table td { 
    border: 1px solid #d0d7e2; 
    padding: 8px 10px; 
    vertical-align: top;
}

.index-table thead {
    position: sticky;
    top: 0;
    z-index: 100;
    background: #f7f9fc;
}

.index-table th {
    background: #f7f9fc;
    position: sticky;
    top: 0;
    box-shadow: 0 2px 5px rgba(0,0,0,0.15);
    font-weight: 600;
}

.sub-header {
    background: #e0e7f5;
    font-weight: bold;
    font-size: 15px;
    text-align: center;
    padding: 10px 8px;
    border-top: 2px solid #3b82f6;
    border-bottom: 2px solid #3b82f6;
}

.file-link { color: #1a56db; font-weight: 600; text-decoration: none; }
.file-link:hover { text-decoration: underline; }
.num-align { text-align: right; }
</style>
</head>
<body>

<div class="menubar">
    <h3>File Field Index</h3>
    <a href="../output_programs/menu.html">Menu</a>
    <a href="../output_programs/scheduled_jobs.html">Scheduled Jobs</a>
    <a href="../output_programs/index_top_level_programs.html">Top level Programs</a>    
    File Index

</div>

<h2>All Physical Files</h2>

<table class='index-table'>
<thead>
    <tr>
        <th>File</th>
        <th>Description</th>
        <th>Library</th>
        <th>Created</th>
        <th>Last Used</th>
        <th class='num-align'>Size (Bytes)</th>
        <th class='num-align'>Logicals</th>
    </tr>
</thead>
<tbody>
"@

    $currentGroup = ""

    foreach ($f in $sorted) {
        $obj = $script:allObjHash[$f][0]

        # PowerShell 5.1 compatible null checks
        $desc = if ($obj.ODOBTX) { $obj.ODOBTX } else { "" }
        $lib  = if ($obj.ODLBNM) { $obj.ODLBNM } else { "" }
    

        $created  = fnConvertDate $obj.ODCCEN $obj.ODCDAT
        $lastUsed = fnConvertDate $obj.ODUCEN $obj.ODUDAT
        $created  = ""
        $lastUsed = ""

        $size = if ($obj.ODOBSZ -as [int64]) { 
                    "{0:N0}" -f [int64]$obj.ODOBSZ 
                } else { 
                    "0" 
                }

        $lfCount = if ($script:fileLogicalsHash.ContainsKey($f)) { 
                        $script:fileLogicalsHash[$f].Count -1
                   } else { 
                        0 
                   }
        if ($lfCount -eq 0) {
            $lfCount = ""
        }




        $prefix = $f.Substring(0, 2).ToUpper()

        # Sub-header (2 characters)
        if ($prefix -ne $currentGroup) {
            if ($currentGroup -ne "") {
                $html += "<tr><td colspan='7' style='height:6px;border:none;'></td></tr>"
            }
            $currentGroup = $prefix
            $html += @"
<tr class='sub-header'>
    <th colspan='7'>$prefix Files</th>
</tr>
"@
        }

        $html += @"
<tr>
    <td><a class='file-link' href='$f.html'>$f</a></td>
    <td>$desc</td>
    <td>$lib</td>
    <td>$created</td>
    <td>$lastUsed</td>
    <td class='num-align'>$size</td>
    <td class='num-align'>$lfCount</td>
</tr>
"@
    }

    $html += "</tbody></table></body></html>"

    $html | Out-File -Encoding UTF8 "$outputLocation/File_Fields.html"
    Write-Host " Index page created: File_Fields.html" -ForegroundColor Green
}

# =========================================================
# MAIN EXECUTION
# =========================================================

Write-Host "Loading data..." -ForegroundColor Cyan

fnLoadAllObj
fnLoadFileFields
fnLoadLogicalFiles
fnLoadAccessPath

Write-Host "Generating HTML files..." -ForegroundColor Cyan

$totalFiles = ($script:allObjHash.Keys | Where-Object { $script:allObjHash[$_][0].ODOBAT -eq 'PF' }).Count
$i = 0

foreach ($k in $script:allObjHash.Keys) {
    $o = $script:allObjHash[$k][0]
    if ($o.ODOBAT -eq 'PF') {
        $i++
        Write-Progress -Activity "Generating HTML Reports" -Status $k -PercentComplete ($i / $totalFiles * 100)
        fnGenerateHtmlForFile $k
    }
}

fnGenerateIndex

Write-Host "`n All done! HTML files generated in $outputLocation" -ForegroundColor Green