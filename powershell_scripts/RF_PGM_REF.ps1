# Copyright (c) 2026 ITP Systems
# Licensed under the MIT License
#
# Powershell script RF_PGM_REF.ps1
#
# Goal: generate a series of HTML files representing program flows based on input data from AS400
#
# languages : powershell, javascript, jquery, css
#
# Input files: 
#  - csv_files/RF_program_list.csv -> list of all programs to analyse: add programs you want to analyse to this list
#  - csv_files/RF_ALL_OBJ.csv -> output from DSPOBJ 
#  - csv_files/RF_PGM_REF.csv -> output from DSPPGMREF 
# 
# to run: in powershell type .\RF_PGM_REF.ps1
#
# Processing:
# Read file RF_PGM_REF.csv into hash array 
# Filters rows where the second column (WHPNAM) matches the provided program name
# for each case where WHOTYP = '*PGM' or '*SRVPGM' filter rows where the second column (WHPNAM) 
#   matches the program name provided as parameter using Program Name (field WHFNAM) as key:
# Repeat this process up to a depth of 10 levels, building a hierarchical display with nested numbering. 
# For each matching row, if WHOTYP = '*PGM', then do a second-level filter on WHFNAM using that WHFNAM value as the new key
# Display those sub-results below the main row with sub-numbering like 1.1, 1.2, 2.1 etc.
# For each row where WHOTYP = '*PGM', find all rows where field WHPNAM match of that row
# If a program (*PGM or *SRVPGM) shows up more than twice in WHFNAM, then after second time processing, print "See above" and skip to next record.
#  Prevent execssive cycles by capping how many times each program is processed.  
# If WHOTYP = '*PGM' or '*SRVPGM ' then call function fnRenderProgram recusively using field WHFNAM as key
#
# Output to file named: <PROGRAM>.html
# Indicate hierachchy by indenting the numbering (eg: 1, 1.2, 1.2.1 etc)
# Use a different background color for each level of hierarchy — gradient range from #60B2FE (top level) to #C0E5FE (deepest level).
 
# In detail of page, replace Usage codes (WHFUSG) with the following descriptions. Add class usageCode to the div that enclodes this text.
# 1 - In             2 - Output
# 3 - In/Out         4 - Update
# 5 - In/Upd         6 - Output/Update
# 7 - In/Out/Upd     8 - Not specified
# 0 - Not available
 
# In detail of page, replace the WHOTYP codes with description below and add a data-type attribute to the first <div> in each .row, 
# *PGM = Program
# *DTAARA = DataArea
# *FILE = File
# *SRVPGM = ServicePgm
 
 
#Javascrip/Jquery
# Defaults: at initial load show only top heirarchy of objects, other levels should be hidden
 
# Javascrip Actions 
# 1. Add button and hide/show feature for each heirarchical group.
#    use "+" and "-" symbols to allow user to hide/show
#
# 2. Add toggle button and js code to 1) Show all, 2) Show only top level 
#
# 3 Add button and code to toggle:
#            3.1 Show all 
#            3.2 Show only programs
#            3.2 Show only programs and files identified as 
#
# 4. Button that shows only programs and output files 
#  Add button and code that target only objects currently shown: 
#            Show only programs (data-type="Program") and these "data-usages" only: 
#         Out      Update
#         In/Out   Out/Upd 
#         In/Upd   In/Out/Upd     
 
# There is an additional file called RF_ALL_OBJ.csv 
# Read this file into memory. For each value of WHFNAM in RF_PGM_REF.csv lookup the corresponding record in RF_ALL_OBJ.csv to get additional object information
# temp table to QTEMP/RF_TEMP 
# Step 1 
# SELECT RRN(A) AS RRN,
#          ROW_NUMBER() OVER (PARTITION BY WHLIB, WHPNAM ORDER BY WHLIB, WHPNAM) AS SEQNUM
#   FROM RF_PGM_REF A
 
# Step 2
# UPDATE RF_PGM_REF A
# SET WHFNUM = (
#   SELECT SEQNUM
#   FROM QTEMP/RF_TEMP B
#   WHERE RRN(A) = B.RRN
# )
 
# Fields in RF_PGM_REF.csv + description: 
# External      Field Text                                        
# 1.Field Name  Description
# 2.WHLIB       Library
# 3.WHPNAM      Program
# 4.WHTEXT      Text 'description'
# 5.WHFNUM      Number of objects referenced
# 6.WHDTTM      Retrieval date:  century/date/time
# 7.WHFNAM      Object referenced: 1=*EXPR
# 8.WHLNAM      Library referenced: 1=*EXPR
# 9.WHSNAM      File name in source program: =*EXPR
# 10.WHRFNO     Number of record formats referenced. -1=See WHRFNB
# 11.WHFUSG     1=I,2=O,3=I/O,4=U,5=I/U,6=O/U,7=I/O/U,8=Not specified,0=Not available
# 12.WHRFNM     Record format referenced
# 13.WHRFSN     Format level identifier
# 14.WHRFFN     Number of fields
# 15.WHOBJT     Object type: F=File, P=Program, D=Data area
# 16.WHOTYP     Object type
# 17.WHSYSN     System Name (Source System, if file is DDM)            
# 18.WHSPKG     PGM=P, SQLPKG=S, SRVPGM=V, MODULE=M, QRYDFN=Q
# 19.WHRFNB     Number of record formats referenced.
 
# for RF_ALL_OBJ
# ODDCEN          Display century: 0=19xx, 1=         
# ODDDAT          Display date (Job date form         
# ODDTIM          Display time (HHMMSS)               
# ODLBNM          Library                              
# ODOBNM          Object                              
# ODOBTP          Object type                         
# ODOBAT          Object attribute                    
# ODOBFR          Storage freed: 0=Not freed,         
# ODOBSZ          Object size: 9,999,999,999=         
# ODOBTX          Text description                    
# ODOBLK          Object locked: 0=Not locked         
# ODOBDM          Object damaged: 0=Not damag         
# ODCCEN          Creation century: 0=19xx, 1         
# ODCDAT          Creation date (MMDDYY)              
# ODCTIM          Creation time (HHMMSS)           
# ODOBOW          Object owner                     
# ODSCEN          Save century: 0=19xx, 1=20x      
# ODSDAT          Save date (MMDDYY)               
# ODSTIM          Save time (HHMMSS)               
# ODSCMD          Save command                     
# ODSSZE          Saved size                       
# ODSRCF          Source file name                    
# ODSRCL          Source file library                 
# ODSRCM          Source file member                  
# ODSRCC          Source change century: 0=19         
# ODSRCD          Source change date (YYMMDD)     
# ODSRCT          Source change time (HHMMSS)     
# ODOBLV          Object level                    
# ODJRST          Currently journaled: 0=No,    
# ODJRNM          Journal name                  
# ODJRLB          Journal library               
# ODJRIM          Journal images: 0=*AFTER, 1   
# ODJREN          Journal entries omitted: 0=   
# ODJRCN          Journal century: 0=19xx, 1=   
# ODJRDT          Journal date (MMDDYY)         
# ODJRTI          Journal time (HHMMSS)         
 

# Bugs/Improvements
# -----------------
# The +/- buttons in javascript are a bit wonky due to interaction with Program/All object toggle button. Could use a painful re-write
# Duplicatre object names:
#   Assumption: only single occurence of each object name should exists in csv files.  
#   We should probably use library/object as primary key, but this will create other headaches
#   If you capture objects with same name from multiple libraries, you may want to remove duplicate object names from lists
#   If you have identical object names for objects that perform different tasks, you are evil.
#
 
# Set-StrictMode - this will catch silent errors and some bad practises. Usually removed before putting into production environment
Set-StrictMode -Version Latest
 
# stop interating at specific program depth (eg: 8)
$max_depth = 8 

# set to true if you want to write to pdf. note: will slow down process, and generated PDF is not as pretty as you might hope,
$writeToPDF = $False

# for Web: $False - Suitable for using in Sharepoint or copying in Word directly:  strips out javascript, buttons, and moves css into body of document
$forWeb = $True

# Define which object types are considered 'programs'
$programTypes = @("*PGM", "*SRVPGM")
 
# Exclude specific object types from report
$objectExcludes = @("QRNXIO", "QRNXUTIL", "QRYMAX", "QSYRUSRI", "QWVRCSTK", "QRNXIE", "QLEAWI", 'QMHRCVPM', 'QUSRJOBI', 'QMHSNDM' )
 
#  Unique Backgroup Colors for each level of hierarchy
$colors = @(
    "#a9c9ff", "#b4d1ff", "#bfd8ff", "#cadfff",
    "#d5e6ff", "#e0edff", "#ebf3ff", "#f2f7ff",
    "#f7faff", "#fcfdff" 
)
 
# HTML buffer - global scope varaible
$script:html_rows = ""
 
# css and javascript to include - either by link, or directly (css)
$script:includeCss = ""

# Track how many times each WHFNAM has been processed (to prevent infinite loops)
$processedCount = @{}
 
# Hash table of All programs
$programCallsHash = @{}
 
# Hash table of All files
$programFilesHash = @{}
 
# Hash table of All top level programs from CSV file, sorted by name
$allProgramListHash = @{}
 
# Hash table of all objects (DSPOBJD) from CSV file
$allObjDataHash = @{}
 
$repeatedPrograms = @{}

	 
# define some files used
$RF_programList_csv = '../csv_files/RF_program_list.csv'
$RF_ALL_OBJ = '../csv_files/RF_ALL_OBJ.csv'
$RF_PGM_REF = '../csv_files/RF_PGM_REF.csv'
$outputLocation = '../output_programs/'
 
# -----------------------------------------------------------------------------------------------
# Load csv file containing all program references (DSPPGMREF) into hash array programCallsHash
# all files references into hash array programFilesHash
# -----------------------------------------------------------------------------------------------
function fnLoadPgmRefData_csv {
    try {
        $pgmRefData_csv = Import-Csv -Path $RF_PGM_REF -Delimiter ','
    }
    catch {
        Write-Host "Error loading RF_PGM_REF.csv: $_"
        exit
    }
    Write-Host "Loaded: Program Reference File loaded:"  $pgmRefData_csv.Count "Lines"
               
    foreach ($row in $pgmRefData_csv) {
        $caller = $row.WHPNAM.Trim()
        $type = $row.WHOTYP.Trim().ToUpper()
 
        # capture programs (*PGM, *SRVPGM) and files references seperately
        if ($programTypes -contains $type) {
            if (-not $programCallsHash.ContainsKey($caller)) {
                $programCallsHash[$caller] = @()
            }                               
            $programCallsHash[$caller] += $row   # append row
        }
        else {
            if (-not $programFilesHash.ContainsKey($caller)) {
                $programFilesHash[$caller] = @()
            } 
            $programFilesHash[$caller] += $row   # append row
        }
    }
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
    $script:allObjDataHash = $csv | Group-Object -Property 'ODOBNM' -AsHashtable -AsString
 
    Write-Host "Created hashtable with $($script:allObjDataHash.Keys.Count) unique ODOBNM entries."
}
 
# -----------------------------------------------------------------------------------------------
# Load csv file containing all objects to analyse, single record for now
# -----------------------------------------------------------------------------------------------
function fnProgramList_csv {

    $Path = $RF_programList_csv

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

    # Create an **ordered hashtable** by Program
    $script:allProgramListHash = [ordered]@{}

    foreach ($row in $csv) {
        $key = $row.Program
        if (-not $script:allProgramListHash.Contains($key)) {			
            # Initialize list for this Program
            $script:allProgramListHash[$key] = @()
        }
        # Append row to preserve original order
        $script:allProgramListHash[$key] += $row
    }

    Write-Host "Created ordered hashtable with $($script:allProgramListHash.Keys.Count) unique Program entries."
}
 
# -----------------------------------------------------------------------------------------------
# Load css file 
# -----------------------------------------------------------------------------------------------
function fnLoadStyleSheet_css {
 
	# Define the file path (adjust as needed)
	$cssFile = "..\includes\style.css"

	try {
		# Validate that the file exists
		if (-not (Test-Path -Path $cssFile -PathType Leaf)) {
			throw "File not found: $filePath"
		}

		# Read the entire file content into a single string variable
		$script:includeCss = Get-Content -Path $cssFile -Raw -ErrorAction Stop

		# Output confirmation
		Write-Host "File successfully read into variable `\$includeCss`."
			Write-Host " Loaded $($csv.Count) css records from $includeCss"
		
	}
	catch {
		Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
	
	}
}
 
# --------------------------------------------------------------------------------
function fnRenderProgram {
    param (
        [string]$programKey,
        [int]$depth = 1,
        [string]$numberingPrefix = "1",
        [hashtable]$repeatedPrograms
                              
    )
               
    #---------------------------------------------------------------
    # Get and print associated files and other non-program objects
    #---------------------------------------------------------------
    if ($programFilesHash.ContainsKey($programKey)) {
        $files = $programFilesHash[$programKey]
 
        $max_depth_reached = 'False'
        $index = 1 
 
        $childNumbering = "" 
        $childNumbering = "$numberingPrefix.$index"                                
 
        foreach ($file_row in $files) {
            $hasChildFiles = $False
            $hasChildCalls = $False
 
                                            
            $objectInfo = fnGetObjectMetadata -objectName $file_row.WHFNAM
                      
            fnPrintHtmlRow `
                -row $file_row `
                -depth $depth `
                -objectInfo $objectInfo `
                -hasChildCalls $hasChildCalls `
                -hasChildFiles $hasChildFiles `
                -program_number $childNumbering `
                -max_depth_reached $max_depth_reached `
                -repeatedPrograms $repeatedPrograms `
                -parent_id $numberingPrefix
        }
    }
               
    #-----------------------------------------------------
    # Then print and recurse into child programs
    #-----------------------------------------------------
    if ($programCallsHash.ContainsKey($programKey)) {
        if ($objectExcludes -contains $programKey) {
            return
        }
        $depth = $depth + 1
 
        # we want to read all child program objects and see if
        # 1. one or more files used in programs
        # 2. one or more programs used in programs
 
        $children = $programCallsHash[$programKey]
        $index = 1
        $hasChildFiles = $False;
        $hasChildCalls = $False;
                              
        foreach ($row in $children) {
                                            
            # get additional information child object 
            $childProgramName = $row.WHFNAM.Trim()
 
            # get additional info about object
            $objectInfo = fnGetObjectMetadata $childProgramName
                              
            # Exclude specific objects 
            if ($objectExcludes -contains $childProgramName) {
                continue 
            }
 
            # To avoid printing same program repeatedly. 
            # count number of times we have seen this program used.                                            
            if (-not $repeatedPrograms.ContainsKey($programKey)) {
                $repeatedPrograms[$programKey] = 1
                Write-Host      $programKey $repeatedPrograms[$programKey] 
            }
            else {
                $repeatedPrograms[$programKey]++
                Write-Host      $programKey $repeatedPrograms[$programKey] 
            }
                                            
            # if we have seen this program three times or more already, then skip
            if ($repeatedPrograms[$childProgramName] -ge 3 ) {
                continue
            }                                           
            # if we have seen this program before, flag as repeat
            if ($repeatedPrograms[$childProgramName] -eq 2 ) {
                #$objectInfo.ODOBTX = $objectInfo.ODOBTX + "<b> This is second time this program is used. We will skip next time.</b>"                                                         
            }                                           
                                            
            # object has one or more associated files on program list
            $hasChildFiles = $programFilesHash.ContainsKey($childProgramName)
                                            
            # object has one or more associated calls on program list
            $hasChildCalls = $programCallsHash.ContainsKey($childProgramName)
                                            
            # object type
            $type = fnGetType $row.WHOTYP
 
            $max_depth_reached = 'False'
            if ($depth -ge $max_depth) {
                $max_depth_reached = 'True'
            }
 
            # Build new numbering prefix 
            $childNumbering = "$numberingPrefix.$index" 
 
            fnPrintHtmlRow `
                -row $row `
                -depth $depth `
                -objectInfo $objectInfo `
                -hasChildCalls $hasChildCalls `
                -hasChildFiles $hasChildFiles `
                -program_number $childNumbering `
                -max_depth_reached $max_depth_reached `
                -repeatedPrograms $repeatedPrograms `
                -parent_id $numberingPrefix   
               
            if ($max_depth_reached -eq 'True') {
                return
            }                                           
                                            
            fnRenderProgram `
                -programKey $childProgramName `
                -depth $depth `
                -numberingPrefix $childNumbering `
                -repeatedPrograms $RepeatedPrograms
 
            $index++
        }
    }
}
 
# --------------------------------------------------------------------------------
# Header HTML for ProgramList.html
# --------------------------------------------------------------------------------
function fnProgramListHeader{
# Start building HTML
return @"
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
            <a href="menu.html">Menus</a>
            <a href="scheduled_jobs.html">Scheduled Jobs</a>
            <a href="../output_files/File_Fields">Files</a>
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
# --------------------------------------------------------------------------------
function fnPrintHtmlHeader {
    param ($programName)
 
    $objectInfo = fnGetObjectMetadata -objectName $programName   
	
	$htmlIncludes = ""
	if ($forWeb -eq $True){

		$htmlIncludes = 
		"<link rel='stylesheet' href='../includes/style.css'>
		<script src='https://ajax.googleapis.com/ajax/libs/jquery/3.7.1/jquery.min.js'></script>
		<script src='../includes/script.js'></script>"		
		
		$buttons = @"
		<div class='controls'>
		<button id='toggleDepthBtn'>
			<span>Current Program Depth = 2</span><br>
			<span class='small-font'>Click to show greater depth </span>
		</button>

		<button id='toggleObjectTypes'>
				<span>Currently showing only Programs</span><br/>
				<span class='small-font'>Click to show all objects</span>
		</button>

		<button id='copy-table'>
			Copy Table <span class='small-font'>to Word or Excel</span>
		</button>
		</div>
"@
		}
		else{
			$htmlIncludes = "<style> $includeCss </style>"
			$buttons=  " "
		}
 
@"
<!DOCTYPE html>
<html lang='en'>
<head>
  <meta charset='UTF-8'>
  <title>Program $PROGRAM Hierarchy</title>
  $htmlIncludes
</head>
<body>
 
<div class="header-container">
    <div class="menubar">
        <div class="title">Program Hierarchy Analysis</div>
        <nav>
            <a href="../output_charts_graphviz/$(fnCheckNull $objectInfo 'ODOBNM').html">Graphviz Chart </a>
            <a href="../output_charts_mermaid/$(fnCheckNull $objectInfo 'ODOBNM').html">Mermaid Chart</a>
            <a href="menu.html">Menus</a>
            <a href="scheduled_jobs.html">Scheduled Jobs</a>
            <a href="../output_files/File_Fields.html">Files</a>
        </nav>
    </div>

    <div class="header-info">
        <div class="top-banner">
            <div class="program-info">
                <strong>Program:</strong> $(fnCheckNull $objectInfo 'ODOBNM') &nbsp;|&nbsp;
                <strong>Library:</strong> $(fnCheckNull $objectInfo 'ODLBNM') &nbsp;|&nbsp;
                <strong>Description:</strong> $(fnCheckNull $objectInfo 'ODOBTX')
            </div>
		$buttons
        </div>
    </div>
</div> 
<table class='table main-table' id='resultsTable'>
  <thead>
    <tr class='header'>
        <th class='cell-toggle'></th>
        <th class='cell-no cell-no-without-indent toggle-indent clickable'>No.</th>
                              <th class='cell-no cell-no-with-indent toggle-indent clickable'>No.</th>
        <th class='cell-obj'>Object</th>      
        <th class='cell-obj'>Child Object</th>      
        <th class='cell-desc'>Description</th>      
        <th class='cell-lib'>Library</th>                       
        <th class='cell-type cell-hide'>Type</th>
        <th class='cell-attr cell-hide'>Attr</th>
        <th class='cell-usage cell-hide'>Usage</th>
        <th class='cell-size cell-hide'>Size</th>
        <th class='cell-created cell-hide'>Created</th>
        <th class='cell-owner cell-hide'>Owner</th>
        <th class='cell-modified cell-hide'>Modified</th>
        <th class='cell-last cell-hide'>Last Used</th>
        <th class='cell-days cell-hide'>Days</th>
        <th class='cell-days cell-hide'>Source</th>
    </tr>
  </thead>
  <tbody>
"@
}
 
# --------------------------------------------------------------------------------
function fnPrintHtmlRow {
    param (
        [object]$row ,
        [int]$depth = 1 , 
        [array]$objectInfo = @(),
        [bool]$hasChildCalls = $False ,
        [bool]$hasChildFiles = $False ,
        [string]$program_number = 1 ,
        [string]$max_depth_reached = 'False',
        [hashtable]$repeatedPrograms,
        [string]$parent_id = $null
    )
 #!!!
    # determine line number shown on screen
    if ($row.WHOTYP -in $programTypes) {
        $programNumberShownToUser = $program_number
$row
        $parent = $row.WHFNAM 
        $child = ""
    }
    else {
        $programNumberShownToUser = '' 
        $parent = $row.WHPNAM + ' &rarr; '        
        $child = $row.WHFNAM   
    }
               
    $maxDepthMessage = ''
    if ($max_depth_reached -eq 'True') {
        $maxDepthMessage = "<br><b>Maximum depth reached.  Not going any further.</b></b>"
    }
 
    # print message on this call because we have already seen it at least once, except on is it appears on first or second level
    $repeatedProgramMessage = ""
    $repeat_program_boolean = 'False'
    if (($repeatedPrograms[$row.WHFNAM] -ge 2) -and - ($depth -gt 2)) {
        $repeatedProgrammessage = " <br><b> We have already documented this program at least once in this stack. <br>Subsequent occurences will be suppressed.</b>"
        $repeat_program_boolean = 'True'
    }
 
    ## button or span 
    $isProgram = $row.WHOTYP -in $programTypes
    $tag = "span"
    if ($isProgram) {
        $category = "Program"
        if ( ($hasChildCalls -eq 'True') -or ($hasChildFiles -eq 'True')) {
            $tag = "button"
        }
    }
    else {
        $category = "File"                      
    }
 
    # Show toggle button with (+) when program has children
    # Show toggle button without (+) when program has no children
    # Show no toggle button if not program object    
    $toggleClass = "toggle-button "
               
    $plusMinus = '&nbsp;'
               
    # show heirarchy arrows
    if ($isProgram) {
        $indent = '&nbsp;' * $depth + '&rdsh; '
    }
    else {
        $indent = '&nbsp;' * $depth 
    }
 
    if ($hasChildCalls) {
        $toggleClass += 'toggle-calls '          
        $plusMinus = '+'
        # except first program
        if ($depth -eq 1) {
            $plusMinus = '-'           
        }                            
    }
               
    if ($hasChildFiles) {
        $toggleClass += 'toggle-files'             
    }
               
    # if max depth, leave character blank and use span tag
    if ($max_depth_reached -eq 'True') {
        $plusMinus = ' '        
        $tag = "span"
    }
               
    # --- Get and prepare fields ---
    $odobtx = fnCheckNull $objectInfo 'ODOBTX'  # Description
    $odobow = fnCheckNull $objectInfo 'ODOBOW'
    $odobsz = fnCheckNull $objectInfo 'ODOBSZ' 
    $oducnt = fnCheckNull $objectInfo 'ODUCNT'
    $odobat = fnCheckNull $objectInfo 'ODOBAT'
 
    $odldat = fnConvertMMDDYYToDate (fnCheckNull $objectInfo 'ODLDAT')
    $odudat = fnConvertMMDDYYToDate (fnCheckNull $objectInfo 'ODUDAT')
    $odcdat = fnConvertMMDDYYToDate (fnCheckNull $objectInfo 'ODCDAT')
#!!!               
    $html_row = @"
    <tr class='table-row' 
        data-usage='$(fnGetUsageDescription $row.WHFUSG)'
        data-depth='$depth' 
        data-repeat-program='$repeat_program_boolean' 
        data-program-number='$program_number'
        data-parent-id='$parent_id'
        data-category='$category'
        data-type='$(fnGetType $row.WHOTYP)'
        data-calls='$hasChildCalls'
        data-files='$hasChildFiles'
        style='background-color: $($colors[$depth])'>
        <td class='cell-toggle'><$tag class='$toggleClass' data-id='$programNumberShownToUser'>$plusMinus</$tag></td>
        <td class='cell-no-without-indent'>$programNumberShownToUser</td>
            <td class='cell-no-with-indent'><span class='courier-text hide-by-default'> $indent</span> $programNumberShownToUser</td>
            <td>$parent</td>
            <td>$child</td>
        <td class='cell-desc'>$odobtx $maxDepthMessage $repeatedProgramMessage</td>                  
        <td>$($row.WHLNAM)</td>                     
        <td>$(fnGetType $($row.WHOTYP))</td>
        <td>$(fnCheckNull $objectInfo 'ODOBAT')</td>
        <td>$(fnGetUsageDescription $($row.WHFUSG))</td>         
        <td>$(fnCheckNull $objectInfo 'ODOBSZ')</td>
        <td>$odcdat</td>
        <td>$(fnCheckNull $objectInfo 'ODOBOW')</td>      
        <td>$odldat</td>
        <td>$odudat</td>
        <td>$(fnCheckNull $objectInfo 'ODUCNT')</td>        
        <td class='small'><a href="file_NA.html">$(fnCheckNull $objectInfo 'ODOBAT')</a></td>
    </tr>
"@
    $script:html_rows += $html_row
}
 
 
# -----------------------------------------------------------------------------------------
# fnGetObjectMetadata - returns a record of descriptive data based on object Name passed in
# ------------------------------------------------------------------------------------------
function fnGetObjectMetadata {
    param ($objectName)
    return $script:allObjDataHash[$objectName]
}
 
 
# --------------------------------------------------------------------------------
# fnGetUsageDescription - Get Files Object Usage Description
# --------------------------------------------------------------------------------
function fnGetUsageDescription {
    param ([string]$code)
    switch ($code) {
        ' ' { return "" }
        '1' { return "In" }
        '2' { return "Out" }
        '3' { return "In/Out" }
        '4' { return "Upd" }
        '5' { return "In/Upd" }
        '6' { return "Out/Upd" }
        '7' { return "In/Out/Upd" }
        '8' { return "Not specified" }
        '0' { return "" }
        default { return "Unknown" }
    }
}
# --------------------------------------------------------------------------------
# fnGetType - Get Object type description
# --------------------------------------------------------------------------------
function fnGetType {
    param ([string]$code)
    switch ($code) {
        '' { return "" }
        '*PGM' { return "Program" }
        '*DTAARA' { return "Data Area" }
        '*FILE' { return "File" }
        '*SRVPGM' { return "SrvPgm" }
        default { return $code }
    }
}
 
function fnAlreadySeen {
    param ($programName)
               
    # Check if the key exists, if not, it defaults to 0 and then adds 1
    if (-not $alreadySeen.ContainsKey($programName)) {
        $alreadySeen[$programName] = 1
        Write-Host      $programName $alreadySeen[$programName] 
    }
    else {
        $alreadySeen[$programName]++
        // Write-Host $programName $alreadySeen[$programName] 
    }
}
 
 
# --------------------------------------------------------------------------------
# fnConvertMMDDYYToDate - convert date from MMDDYY to ISO Date
# --------------------------------------------------------------------------------
function fnConvertMMDDYYToDate {
    param ([string]$mmddyy)
    if ($mmddyy.Length -ne 6) { return " " }
    $month = $mmddyy.Substring(0, 2)
    $day = $mmddyy.Substring(2, 2)
    $year = $mmddyy.Substring(4, 2)
    $yearFull = if ([int]$year -ge 50) { "19$year" } else { "20$year" }
    return "{0}-{1}-{2}" -f $yearFull, $month, $day
}
 
 
# --------------------------------------------------------------------------------
# fnCheckNull - check for nul values
# --------------------------------------------------------------------------------
function fnCheckNull {
    param(
        [object]$object,
        [string]$propertyName
    )
 
    # Guard clause: no input
    if (-not $object -or -not $propertyName) {
        return ''
    }
 
    # If the object is an array, take the first element
    if ($object -is [System.Array]) {
        if ($object.Count -eq 0) { return '' }
        $object = $object[0]
    }
 
    # If the object is a hashtable
    if ($object -is [hashtable]) {
        if ($object.ContainsKey($propertyName) -and $null -ne $object[$propertyName]) {
            return $object[$propertyName]
        }
        else {
            return ''
        }
    }
 
    # If the object is a PSCustomObject (from Import-Csv)
    if ($object.PSObject.Properties[$propertyName]) {
        $val = $object.$propertyName
        if ($null -ne $val -and $val -ne '') {
            return $val
        }
        else {
            return ''
        }
    }
 
    # Default fallback
    return ''
}
 
# --------------------------------------------------------------------------------
# print HTML Footer, with list of repeated programs
# --------------------------------------------------------------------------------
function fnPrintHtmlFooter {             
               
    $nl = [Environment]::NewLine          
               
    $footer = "</body></table><br>`n"
    $footer += "<span class='' id='repeat-button'>Repeating Programs</span><br>$nl"
    $footer += "<table id='footer-table'><tbody>`n"
    $footer += "<tr><td>Program Name</td><td>Times Repeated</td></tr>$nl"
    # print list of repeated programs
    foreach ($program in $repeatedPrograms.GetEnumerator()) {
        $footer += "<tr class='table-row'><td> $($program.Key)</td> <td> $($program.Value)</td></tr>$nl"
    }
    $footer += "</tbody></table>$nl"
    $footer += "<br/><br/><br></body></html>$nl"
    return $footer
}
 
# -----------------------------------------------------------
# Main Processing
# -----------------------------------------------------------
 
# load program reference data
fnLoadPgmRefData_csv
 
# load object description data
fnLoadAllObjData_csv
 
# load list of programs to analyse
fnProgramList_csv

# load css file 
fnLoadStyleSheet_css
               
foreach ($PROGRAM in $script:allProgramListHash.Keys) {

    # clear list of repeated programs
    $repeatedPrograms.Clear()
               
    # clear Global HTML buffer
    $script:html_rows = ""

    # Fake-up first record
    $row = [PSCustomObject]@{
        WHFNAM = $PROGRAM
        WHLNAM = ''
        WHOTYP = '*PGM'
        WHFUSG = '0'
    }    
 
    $objectInfo = fnGetObjectMetadata $PROGRAM

    # make list of programs for programList.html
    $ProgramListHtml += "<p><a href='../output_programs/$($program).html'>$program</a>"     
    $ProgramListHtml += " - $(fnCheckNull $objectInfo 'ODOBTX')"

    # PROGRAM has one or more associated program on program list?
    $hasChildCalls = $programCallsHash.ContainsKey($PROGRAM)
 
    # PROGRAM have one or more associated files on program list?
    $hasChildFiles = $programFilesHash.ContainsKey($PROGRAM)
 
    # print first row
    fnPrintHtmlRow  -row $row `
        -depth 1 `
        -objectInfo $objectInfo `
        -hasChildCalls $hasChildCalls `
        -hasChildFiles $hasChildFiles `
        -program_number '1' `
        -max_depth_reached 'False' `
        -repeatedPrograms $repeatedPrograms `
        -parent_id '0'
                                                             
    # Start rendering children of top level program 
    fnRenderProgram -programKey $PROGRAM `
        -repeatedPrograms $repeatedPrograms
 
    $HtmlHeader = fnPrintHtmlHeader -programName $PROGRAM
 
    $htmlFooter = fnPrintHtmlFooter
 
    # concatenate header, detail and footer
    $html = $HtmlHeader + $script:html_rows + $htmlFooter

    ################## Write to HTML ##############################
    $outputFile = $outputLocation + "$PROGRAM.html"
 
    $html | Out-File -Encoding UTF8 -FilePath $outputFile

    Write-Host "HTML output written to $outputFile"

    ################## Write to PDF ##############################
    # use Word COM object to convert HTML to PDF - assumes you have MS Word installed
    # This is slow and a bit rough, with room for improvement 
    if ( $writeToPDF) { 
        $word = New-Object -ComObject Word.Application
        $htmlOutputFile = "c:/powershell/dev/output_programs/$PROGRAM.html"
        $doc = $word.Documents.Open($htmlOutputFile)
        $pdfFile = "c:/powershell/dev/output-programs/$PROGRAM.pdf"
        $doc.SaveAs([ref] $pdfFile, [ref] 17)  # 17 = wdFormatPDF
        $doc.Close()
        $word.Quit()
        Write-Host "PDF output written to $pdfFile"
    }
               
    Write-Host ""
}

    # Write programList.html file
    $fullHtml = (fnProgramListHeader) + $ProgramListHtml

    Set-Content -Path "../menu.html" `
        -Value $fullHtml `
        -Encoding UTF8