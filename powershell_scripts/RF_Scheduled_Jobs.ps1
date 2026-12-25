
# RF_Scheduled_Jobs.ps1 - generates a listing of scheduled jobs
 
# SQL to get list of Robot Jobs:
# SELECT integer(ROBOT_JOB_NUMBER) AS CODE, RBTCMD.PRD_INSTANCE_ID,        
# RBTROB9.ROBOT_JOB_NAME, RBTROB9.ROBOT_JOB_DESC,                   
# RBTROB9.ROBOT_JOB_TYPE ,RBTCMD.CMD_SET_OID, RBTCMD.CMD_OID,       
# RBTCMD.CMD_LINE_NUMBER, RBTCMD.CMD_STRING,                        
# RBTCMD.LOCAL_SYSTEM_NAME, RBTCMD.SYSTEM_CREATED_ON,               
# RBTCMD.CMD_ERROR_HANDLING, RBTROB9.START_TIME,                    
# RBTROB9.SCHED_RUN_TIME_1, RBTROB9.SCHED_RUN_TIME_2,               
# RBTROB9.SCHED_RUN_TIME_3, RBTROB9.SCHED_RUN_TIME_4,               
# RBTROB9.SCHED_RUN_TIME_5, RBTROB9.SCHED_RUN_TIME_6,               
# RBTROB9.SCHED_RUN_TIME_7, RBTROB9.SCHED_RUN_TIME_8,               
# RBTROB9.RUN_FLAG_MON, RBTROB9.RUN_FLAG_TUE, RBTROB9.RUN_FLAG_WED, 
# RBTROB9.RUN_FLAG_THU, RBTROB9.RUN_FLAG_FRI, RBTROB9.RUN_FLAG_SAT, 
# RBTROB9.RUN_FLAG_SUN, RBTROB9.DAYNO_DAY_2, RBTROB9.DAYNO_DAY_3,   
# RBTROB9.DAYNO_DAY_4 FROM RBTROB9 left join RBTCMD on (            
# integer(ROBOT_JOB_NUMBER) = RBTCMD.CMD_OID ) 
# ORDER BY RBTROB9.ROBOT_JOB_NAME      
 
Set-StrictMode -Version Latest
 
# -------------------------------
# Configuration
# -------------------------------
$inputCsv   = "../csv_files/RF_Robot_list.csv"
$outputDir  = "../output_programs/"
$outputHtml = $outputDir + "scheduled_jobs.html"
 
# -------------------------------
# Globals
# -------------------------------
$global:robotJobs = @()
 
# -------------------------------
# Load RobotJobs.csv
# -------------------------------
function fnLoadData {
 
    # import csv file and sort
               $global:robotJobs = Import-Csv -Path $inputCsv -Delimiter ','    
               Sort-Object @{ Expression = { $_.ROBOT_JOB_NAME.Trim() } }
                              
 
    if (-not $global:robotJobs -or $global:robotJobs.Count -eq 0) {
        Write-Error "RobotJobs.csv is empty or invalid"
        exit
    }
 
    Write-Host "Loaded $($global:robotJobs.Count) robot job records"
}
 
# -------------------------------
# fnCheckNull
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
    return ''
}
 
# -------------------------------
# format time
# -------------------------------
 function Format-RunTime {
    param (
        [Parameter()]
        $TimeValue
    )

    # Handle null / empty / whitespace
    if ($null -eq $TimeValue -or $TimeValue.ToString().Trim() -eq "") {
        return "99:99"
    }

    # Try to convert to integer safely
    [int]$t = 0
    if (-not [int]::TryParse($TimeValue.ToString(), [ref]$t)) {
        return "99:99"
    }

    # Treat 0 as blank
    if ($t -eq 0) {
        return "99:99"
    }

    # Pad to 4 digits (e.g. 900 → 0900)
    $str = $t.ToString("D4")

    $hours = $str.Substring(0,2)
    $minutes = $str.Substring(2,2)

    return "$hours`:$minutes"
}
# -------------------------------
# Try to extract AS400 Program Name
# -------------------------------
function ExtractProgramName {
    param([string]$text)

    if ([string]::IsNullOrWhiteSpace($text)) { return '' }

    # 1. Standardize to Uppercase and trim
    $upperText = $text.ToUpper().Trim()
    $extracted = 'UNKNOWN'

    # 2. Rule 1: Priority - Extract from within PGM(...)
    if ($upperText -match 'PGM\s*\(\s*([^)]+)\)') {
        # This grabs everything inside the FIRST set of parentheses
        $extracted = $matches[1].Trim()
    }
    # 3. Rule 2: CALL PGM MYPROG (No parentheses)
    elseif ($upperText -match 'CALL\s+PGM\s+([A-Z0-9@#$/]+)') {
        $extracted = $matches[1].Trim()
    }
    # 4. Rule 3: CALL MYPROG (No PGM keyword)
    elseif ($upperText -match 'CALL\s+([A-Z0-9@#$/]+)') {
        $extracted = $matches[1].Trim()
    }
    # 5. Rule 4: Fallback - First token that isn't a keyword
    else {
        $tokens = $upperText.Split(" (") | Where-Object { $_ -ne '' }
        foreach ($token in $tokens) {
            if ($token -notin @('CALL', 'PGM')) {
                $extracted = $token
                break
            }
        }
    }

    # --- Final Rule: Split Library/Program and return ONLY the Program ---
    # Example: MFGLIB/ORDIMPORT -> ORDIMPORT
    if ($extracted -like '*/*') {
        return ($extracted -split '/')[-1].Trim()
    }

    return $extracted
}

 
# -------------------------------
# Generate HTML
# -------------------------------
function fnGenerateRobotPage {
 
$html = @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>Batch Jobs</title>
<link rel="stylesheet" href="../includes/style_scheduled_jobs.css">
<script src='https://ajax.googleapis.com/ajax/libs/jquery/3.7.1/jquery.min.js'></script>
  <script src='../includes/script_scheduled_jobs.js'></script>
</head>
<body>
 
<span class='menubar'>
    <span><h3>Scheduled Jobs</h3></span>
        <div class="controls">
                <button id="togglePrereq">
                    <span>Show Pre-requisite Jobs</span><br>
                </button>
                <button id="toggleHistory">
                    <span>Show Run History</span><br>
                </button>
                <button id="toggleSpecialInstructions">
                    <span>Show Special Instructions</span><br>
                </button>
                         
                <button id="copy-table">
                    Copy Table <span class="small-font">to Word or Excel</span>
                </button>

            </div>
    <span>
        <a href="../output_programs/menu.html">Menus</a>
        <a href="../output_programs/scheduled_jobs.html">Scheduled Jobs</a>
    </span>      
</span>
 
<table class="main-table" id="resultsTable">
<thead>
<tr>
    <th style="width:5%;" >Robot Job</th>
    <th style="width:10%;" >Description</th>
    <th style="width:8%;" >Type</th>
    <th style="width:20%;" >Command</th>    
    <th class="thin filter-day" data-col="4" data-tooltip="Filter by Sunday">S</th>
    <th class="thin filter-day" data-col="5" data-tooltip="Filter by Monday">M</th>
    <th class="thin filter-day" data-col="6" data-tooltip="Filter by Tuesday">T</th>
    <th class="thin filter-day" data-col="7"  data-tooltip="Filter by Wednesday">W</th>
    <th class="thin filter-day" data-col="8" data-tooltip="Filter by Thursday">T</th>
    <th class="thin filter-day" data-col="9" data-tooltip="Filter by Friday">F</th>
    <th class="thin filter-day" data-col="10" data-tooltip="Filter by Saturday">S</th>
    <th class="run_time_1" >Run Time 1</th>
    <th class="run_time_2" >Run Time 2</th>
    <th class="run_time_3" >Run Time 3</th>
    <th style="width:15%;">Program</th>    
    <th>Code/Cmd-Set/OID</th>
    <th>Seq</th>

</tr>
</thead>
<tbody>
"@
 
$seq = 0
 
foreach ($job in $global:robotJobs) {

    $seq++

    $program = ExtractProgramName (fnCheckNull $job 'CMD_STRING')

    $program_weblink = "<a href='../output-programs/not_found.html'>$program</a>"

    # ------------------------------------------------
    # Entry type to string
    # ------------------------------------------------
        $type = ""
        $prereqTypeCode = fnCheckNull $job 'ROBOT_JOB_TYPE'
        switch ($prereqTypeCode) {
            'C' { $type = 'Command' }
            'P' { $type = 'Program' }
            Default { $type = 'Other' }
        }
    # ------------------------------------------------
    #  Build prerequisite row into variable
    # ------------------------------------------------
    $prereqRow = ""
    $prereq = fnCheckNull $job 'PREREQ_JOB_NAME'
    if (![string]::IsNullOrWhiteSpace($prereq)) {
        $prereqRow = @"
<tr class='prereq-row' data-group="$(fnCheckNull $job 'ROBOT_JOB_NAME')">
  <td colspan="2"></td>
  <td colspan="2"><b>Pre-requisite job:</b> $prereq</td>
  <td colspan="7">Job Number: $(fnCheckNull $job 'PREREQ_JOB_NUMBER')</td>
  <td colspan="6">Description: $(fnCheckNull $job 'DESCRIPTION')</td>
</tr>
"@
    }

    # ------------------------------------------------
    # prepare detail line
    # ------------------------------------------------
    
$html += @"
<tr style="padding:3px;" data-group="$(fnCheckNull $job 'ROBOT_JOB_NAME')">
  
    <td>$(fnCheckNull $job 'ROBOT_JOB_NAME')</td>
    <td>$(fnCheckNull $job 'ROBOT_JOB_DESC')</td>
    <td>$type</td>
    <td>$(fnCheckNull $job 'CMD_STRING')</td>   

    <td class="thin">$(fnCheckNull $job 'RUN_FLAG_MON')</td>   
    <td class="thin">$(fnCheckNull $job 'RUN_FLAG_TUE')</td>   
    <td class="thin">$(fnCheckNull $job 'RUN_FLAG_WED')</td>   
    <td class="thin">$(fnCheckNull $job 'RUN_FLAG_THU')</td>   
    <td class="thin">$(fnCheckNull $job 'RUN_FLAG_FRI')</td>   
    <td class="thin">$(fnCheckNull $job 'RUN_FLAG_SAT')</td>   
    <td class="thin">$(fnCheckNull $job 'RUN_FLAG_SUN')</td>   
    <td class="thin">$(Format-RunTime $job.SCHED_RUN_TIME_1)</td>   
    <td class="thin">$(Format-RunTime $job.SCHED_RUN_TIME_2)</td>   
    <td class="thin">$(Format-RunTime $job.SCHED_RUN_TIME_3)</td>

  <td>$program_weblink</td>
  <td>$(fnCheckNull $job 'CODE' / ) 
      $(fnCheckNull $job 'CMD_SET_OID' / ) 
      $(fnCheckNull $job 'CMD_OID')</td>
    <td>$seq</td>
    </tr>
  $prereqRow
<tr class="special-instructions-row" data-group="$(fnCheckNull $job 'ROBOT_JOB_NAME')">
  <td colspan="17">Special Instructions</td>  
</tr>
<tr class="history-row" data-group="$(fnCheckNull $job 'ROBOT_JOB_NAME')">
  <td colspan="2">Last run" YYY-MM-DD  HH:MM</td>
  <td colspan="2">Run Time HH:MM:SS</td>
  <td colspan="10">Completion Message:</td>
  <td colspan="3"></td>
</tr>

"@
}
 
$html += @"
</tbody>
</table>
 
</body>
</html>
"@
 
$html | Out-File -Encoding UTF8 -FilePath $outputHtml
Write-Host "HTML output written to $outputHtml"
}
 
# -------------------------------
# Run
# -------------------------------
fnLoadData
fnGenerateRobotPage


