# RF_Menu.ps1 - generates main menu listing in HTML 
 
# Set-StrictMode - this will catch silent errors and some bad practises. Remove before putting into production
Set-StrictMode -Version Latest
 
$menus  = [Object]  
$inputCsv  = "../csv_files/RF_MENUS.csv"
$outputDir = "../output_programs/"
$outputHtml = $outputDir + "menu.html"

$RF_ALL_OBJ = '../csv_files/RF_ALL_OBJ.csv'
$RF_MENUS  = "../csv_files/RF_MENUS.csv"

# ------------------------------------------------------------ 
# Load csv file containing List of programs we want to analyse
# ------------------------------------------------------------
function fnLoadListOfProgramsToAnalyse_csv {
    # -------------------------------
    # Configuration
    # -------------------------------
    if (-not (Test-Path $outputDir)) {
                    New-Item -ItemType Directory -Path $outputDir | Out-Null
    }

    # -------------------------------
    # Load RF_MENUS
    # -------------------------------
    if (-not (Test-Path $RF_MENUS)) {
                    Write-Error "File not found: $RF_MENUS"
                    exit
    }

    ## $menus = Import-Csv  $RF_MENUS -Delimiter ','
    
    $global:menus = Import-Csv -Path $RF_MENUS -Delimiter ','
    


    if (-not $global:menus -or $global:menus.Count -eq 0) {
                    Write-Error "RF_MENUS.csv is empty or invalid"
                    exit
    }

    Write-Host "Loaded $($global:menus.Count) menu records"
}
# -----------------------------------------------------------------------------------------------
# Load csv file containing all object descriptions (DSPOBJD) into hash array allObjDataHash
# -----------------------------------------------------------------------------------------------
function fnLoadAllObjData_csv {
 
    $Path = $RF_ALL_OBJ
               
    if (-not (Test-Path $Path)) {
        Write-Error "File not found: $Path"
        return
    }
 
    # Import CSV
    $csv = Import-Csv -Path $Path -Delimiter ','
  
    if ($csv.Count -eq 0) {
        Write-Warning "File '$Path' is empty or invalid."
        return
    }
 
    Write-Host " Loaded $($csv.Count) records from $Path"
 
    # Create a grouped hashtable by ODOBNM
    $global:allObjDataHash = $csv | Group-Object -Property 'ODOBNM' -AsHashtable -AsString
 
    Write-Host "Created hashtable with $($global:allObjDataHash.Keys.Count) unique ODOBNM entries."
}
 
# -------------------------------
# function fnCheckNull 
# -------------------------------
function fnCheckNull {
    param(
        [object]$object,
        [string]$propertyName
    )
 
    if (-not $object -or -not $propertyName) { return '' }
 
    if ($object.PSObject.Properties[$propertyName]) {
        $val = $object.$propertyName
        if ($null -ne $val -and $val -ne '') {
            return $val
        }
    }
    return ""
}
  
# -------------------------------
# function ExtractProgramName 
# -------------------------------
# try to extract program  name from CALL  
 
function ExtractProgramName {
    param([string]$text)
 
    if (-not $text -or -not $text.Trim()) { return '' }
 
    # Replace backtick (`), single quote ('), double quote (")
    # \u0060 is the backtick in Unicode
    $cleaned = $text -replace '[\u0060''"]', ' '
 
    # Find sequences of letters, numbers, @ or #
    $matches = [regex]::Matches($cleaned, '[A-Za-z0-9@#]+')
 
    if ($matches.Count -eq 0) { return '' }
 
    # PS 2.0-safe sort by length descending
    $longest = $matches |
        Sort-Object -Property @{Expression={$_.Value.Length}} -Descending |
        Select-Object -First 1
 
    return $longest.Value
}

# -----------------------------------------------------------------------------------------
# fnGetObjectMetadata - returns a record of descriptive data based on object Name passed in
# ------------------------------------------------------------------------------------------
function fnGetObjectMetadata {
    param ($objectName)
    return $global:allObjDataHash[$objectName]
}
 
function fnGenerateMenuPage  {

# -------------------------------
# HTML Header
# -------------------------------
$html = @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>Menu Definitions</title>
<link rel="stylesheet" href="../includes/style.css">
</head>
<body>
<span class='menubar'>
    <span><h3>Menu Listing</h3></span>

    <span><a href="menu.html">Menus</a>&nbsp;&nbsp;&nbsp;
    <a href="scheduled_jobs.html">Batch jobs</a></span>
</span>

<table class="table main-table main-table-menu" id='resultsTable'>
<thead>
<tr>
<th>Application/Menu</th>
<th>Menu Item</th>
<th>Program Name</th>
<th>Description (EN / DE)</th>
<th>Complete Call</th>
</tr>
</thead>
<tbody>
"@

# -------------------------------
# Render Rows
# -------------------------------

$last_MenuCode = ""
$last_MenuName = ""

foreach ($row in $global:menus) {

    # New menu header
    if ($row.MenuCode -ne $last_MenuCode -or
        $row.MenuName -ne $last_MenuName ) {

$html += @"
<tr class='menu-header'>
  <td colspan='6'>
    $(fnCheckNull $row 'MenuCode') /
    $(fnCheckNull $row 'MenuName')<br>
    $(fnCheckNull $row 'MenuEng')
  </td>
</tr>
"@
        $last_MenuCode = $row.MenuCode
        $last_MenuName = $row.MenuName
    }

# Extract program name from ProgramCall column
$programCall = fnCheckNull $row 'ProgramCall'
$program = ExtractProgramName $programCall


$objectInfo = fnGetObjectMetadata $program
if ($null -ne $objectInfo) {
    $weblink =  "<a href='$program.html'>$program</a>" 
}
else{
    $weblink =  "$program"  
}


$html += @"
<tr>
  <td></td>
  <td>$(fnCheckNull $row 'MenuItemNo')</td>
  <td>$weblink</td>
  <td>
    $(fnCheckNull $row 'MenuEng') /
    $(fnCheckNull $row 'MenuDE')     
  </td>  
  <td>$(fnCheckNull $row 'ProgramCall')</td>  
</tr>
"@
}

# -------------------------------
# HTML Footer
# -------------------------------
$html += @"
</tbody>
</table>
</body>
</html>
"@

# -------------------------------
# Write Output
# -------------------------------
$html | Out-File -Encoding UTF8 -FilePath $outputHtml
Write-Host "HTML output written to $outputHtml"
}


# -------------------------------
# Main program
# -------------------------------

fnLoadListOfProgramsToAnalyse_csv

fnLoadAllObjData_csv

fnGenerateMenuPage