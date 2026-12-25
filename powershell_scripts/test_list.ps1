# Initialize
#$global:ProgramListRows = @()

# define file
$RF_programList_csv = '../csv_files/RF_program_list.csv'
$RF_ALL_OBJ = '../csv_files/RF_ALL_OBJ.csv'


# Hash tables
$programCallsHash = @{}

## -------------------------------------------------------------------------------------
function fnLoadProgramList_csv {

    $Path = $RF_programList_csv

    if (-not (Test-Path $Path)) {
        Write-Error "File not found: $Path"
        return
    }

    $csv = Import-Csv -Path $Path -Delimiter ','

    if ($csv.Count -eq 0) {
        Write-Warning "File '$Path' is empty or invalid."
        return
    }

    # Group by Program column (change if column name differs)
    $script:programCallsHash = $csv | Group-Object -Property Program -AsHashtable -AsString

    Write-Host "Loaded $($programCallsHash.Keys.Count) unique programs."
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
## -------------------------------------------------------------------------------------
function fnProgramList{
# Start building HTML
$html = @"
<!DOCTYPE html>
<html lang='en'>
<head>
  <meta charset='UTF-8'>
  <title>Program Hierarchy</title>
  <link rel='stylesheet' href='../includes/style.css'>
  <script src='https://ajax.googleapis.com/ajax/libs/jquery/3.7.1/jquery.min.js'></script>
  <script src='../includes/script.js'></script>
</head>
<body>
 
<div class="header-container">
    <div class="menubar">
        <div class="title">Program Hierarchy Analysis</div>
        <nav>
            <a href="menus.html">Menus</a>
            <a href="batchJobs.html">Batch Jobs</a>
        </nav>
    </div>

    <div class="header-info">
        </div>
    </div>
</div> 

<html>
<head>
    <title>Program List</title>
</head>
<body>
    <h1>Program Calls</h1>
"@
}
## -------------------------------------------------------------------------------------

# load program list 
fnLoadProgramList_csv

# load object description data
fnLoadAllObjData_csv


# Loop through hashtable
foreach ($program in $programCallsHash.Keys | Sort-Object) {
    $description = ""
    if ($allObjDataHash.ContainsKey($program)) {
        $description = $allObjDataHash[$program].ODOBTX
    }
    $html += "<p><a href='../programs/$($program).html'>$program</a>"
    $html += " - $description</p>"
}

# Close HTML
$html += @"
</body>
</html>
"@

# Write file
Set-Content -Path "../programs/programList.html" -Value $html -Encoding UTF8