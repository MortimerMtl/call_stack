
// When you click on a day of week, then all toggles should be hidden and the re-applied only for day selected
// # When you click on toggle, when day of week is selected, then only show values for that day of week.


// script_scheduled_jobs.js

// Toggles:
//  1. hide/show pre-requisite jobs
//  2. hide/show run history
//  3. hide/show special instructions
// 
//  Filters:
//  Click on Day of week to only show day of week
// 


$(document).ready(function () {

    $(".prereq-row").hide();
    $(".history-row").hide();
    $(".special-instructions-row").hide();
     
    // ------------------------------------------------------------
    // 1. togggle job pre-requisites
    // ------------------------------------------------------------

        $("#togglePrereq").click(function () {

            $(".prereq-row").each(function () {

                var $row = $(this);
                var group = $row.data("group");

                var $mainRow = $("#resultsTable tbody tr")
                    .not(".prereq-row, .history-row, .special-instructions-row")
                    .filter("[data-group='" + group + "']");

                if ($mainRow.is(":visible")) {
                    $row.toggle();
                }
            });

            var $label = $(this).find("span");

            if ($label.text().trim() === "Show Pre-requisite Jobs") {
                $label.text("Hide Pre-requisite Jobs");
            } else {
                $label.text("Show Pre-requisite Jobs");
            }
        });

    // ------------------------------------------------------------
    // 2.  togggle job history 
    // ------------------------------------------------------------

        $("#toggleHistory").click(function () {

            $(".history-row").each(function () {

                var $row = $(this);
                var group = $row.data("group");

                var $mainRow = $("#resultsTable tbody tr")
                    .not(".prereq-row, .history-row, .special-instructions-row")
                    .filter("[data-group='" + group + "']");

                if ($mainRow.is(":visible")) {
                    $row.toggle();
                }
            });

            var $label = $(this).find("span");

            if ($label.text().trim() === "Show Run History") {
                $label.text("Hide Run History");
            } else {
                $label.text("Show Run History");
            }
        });

    // ------------------------------------------------------------
    // 4.  togggle special instructions
    // ------------------------------------------------------------

    $("#toggleSpecialInstructions").click(function () {

        $(".special-instructions-row").each(function () {

            var $row = $(this);
            var group = $row.data("group");

            var $mainRow = $("#resultsTable tbody tr")
                .not(".prereq-row, .history-row, .special-instructions-row")
                .filter("[data-group='" + group + "']");

            if ($mainRow.is(":visible")) {
                $row.toggle();
            }
        });

        var $label = $(this).find("span");

        if ($label.text().trim() === "Show Special Instructions") {
            $label.text("Hide Special Instructions");
        } else {
            $label.text("Show Special Instructions");
        }
    });

    // ------------------------------------------------------------
    // 3.  filter by day
    // ------------------------------------------------------------

$(".filter-day").click(function () {
    var colIndex = parseInt($(this).data("col"), 10);
    var $tbody = $("#resultsTable tbody");
    var $allRows = $tbody.find("tr");
    
    // 1. UI Updates (Fast)
    $("#resultsTable th, #resultsTable td").removeClass("active-col");
    $(this).addClass("active-col");

    // 2. Hide everything initially
    $allRows.hide();

    // 3. Process Main Rows
    // Filter out the sub-rows to process only the primary records
    var $mainRows = $allRows.not(".prereq-row, .history-row, .special-instructions-row");

    $mainRows.each(function () {
        var $mainRow = $(this);
        var group = $mainRow.data("group");
        var cellText = $mainRow.find("td").eq(colIndex).text().trim();

        if (cellText === "Y") {
            // Show the main row and all related rows in this group
            // We use a selector scoped to the table for speed
            $allRows.filter("[data-group='" + group + "']").not(".prereq-row, .history-row, .special-instructions-row").show();
            
            // Highlight the specific cell
            $mainRow.find("td").eq(colIndex).addClass("active-col");
        }
    });

    // 4. Global UI resets
    $("#togglePrereq span").text("Show Pre-requisite Jobs");
    $("#toggleHistory span").text("Show Run History");
    $("#toggleSpecialInstructions span").text("Show Special Instructions");

    // 5. SORT ONCE at the very end
    sortByRunTime1();
});

function sortByRunTime1() {
    var $tbody = $("#resultsTable tbody");
    var groups = [];
    var seenGroups = new Set();

    // Only look at visible main rows to build the sort list
    $tbody.find("tr:visible").not(".prereq-row, .history-row, .special-instructions-row")
        .each(function () {
            var $mainRow = $(this);
            var group = $mainRow.data("group");
            
            if (seenGroups.has(group)) return;
            seenGroups.add(group);

            var runTimeText = $mainRow.find("td").eq(11).text().trim();
            var parts = runTimeText.split(":");
            var runMinutes = 0;

            if (parts.length === 2) {
                runMinutes = (parseInt(parts[0], 10) * 60) + parseInt(parts[1], 10);
            }

            groups.push({
                runMinutes: runMinutes,
                $rows: $tbody.find("tr[data-group='" + group + "']")
            });
        });

    // Sort the array
    groups.sort(function (a, b) {
        return a.runMinutes - b.runMinutes;
    });

    // Detach and Append (Much faster than moving elements while attached)
    var $fragment = $(document.createDocumentFragment());
    groups.forEach(function (g) {
        $fragment.append(g.$rows);
    });
    $tbody.append($fragment);
}

    // ------------------------------------------------------------
    // 4. Sort by Run Time
    // ------------------------------------------------------------
    
        function sortByRunTime1() {

            var $tbody = $("#resultsTable tbody");

            var groups = [];

            $("#resultsTable tbody tr")
                .not(".prereq-row, .history-row, .special-instructions-row")
                .each(function () {

                    var $mainRow = $(this);
                    var group = $mainRow.data("group");

                    // get Run Time 1 (column index 11)
                    var runTimeText = $mainRow.find("td").eq(11).text().trim();

                    // convert "HH:MM" → minutes for proper sort
                    var parts = runTimeText.split(":");
                    var runMinutes = 0;

                    if (parts.length === 2) {
                        runMinutes = (parseInt(parts[0], 10) * 60) + parseInt(parts[1], 10);
                    }

                    groups.push({
                        group: group,
                        runMinutes: runMinutes,
                        $rows: $("#resultsTable tbody tr[data-group='" + group + "']")
                    });
                });

            // sort ascending
            groups.sort(function (a, b) {
                return a.runMinutes - b.runMinutes;
            });

            // re-append in sorted order
            groups.forEach(function (g) {
                $tbody.append(g.$rows);
            });
        }

    // ------------------------------------------------------------
    // 4. Copy Table Logic (Updated for TR/TD)
    // ------------------------------------------------------------
               
    $('#copy-table').on('click', function () {    
        let output = '';
        const $table = $('.main-table');
 
        // Headers
        $table.find('thead tr:visible').each(function() {
            const cells = [];
            $(this).find('th:visible').each(function() {
                cells.push($(this).text().trim());
            });
            output += cells.join('\t') + '\r\n';
        });
 
        // Rows
        $table.find('tbody tr:visible').each(function() {
            const cells = [];
            $(this).find('td:visible').each(function() {
                // Clean text to avoid breaking Excel rows
                let text = $(this).text().trim().replace(/\s+/g, ' ');
                cells.push(text);
            });
            output += cells.join('\t') + '\r\n';
        });
 
        navigator.clipboard.writeText(output).then(() => {
            alert('Table copied! Paste into Excel or Word.');
        });
    });

});
