// script.js
$(document).ready(function () {

    // ------------------------------------------------------------
    // CONSTANTS AND DEFAULTS
    // ------------------------------------------------------------
    const maxDepth = 8;
    let currentDepth = 2;
    let showProgramsOnly = true;
    let increasing = true;

    // Cache children by parent program number
    const childrenByParent = {};

    $('.main-table tbody tr[data-parent-id]').each(function () {
        const parentId = String($(this).data('parent-id') || '');
        if (!childrenByParent[parentId]) {
            childrenByParent[parentId] = $();
        }
        childrenByParent[parentId] = childrenByParent[parentId].add(this);
    });

    // Initialize buttons with default state          
    updateVisibility();

    // ------------------------------------------------------------
    // 1. Row (+/-) toggle for expanding/collapsing
    // ------------------------------------------------------------
    // Default depth on load = 2
    // default value in class "cell-toggle" should be plus (+)
    // when user clicks on class "table-row", either hide or show next level of hierarchy
    // when user clicks class "cell-toggle" toggle to (+) to (-)
    // This feature should be regardless of current maximum dept shown

    $('.main-table').on('click', '.toggle-button', function (e) {
        e.stopPropagation();

        const $btn = $(this);
        const $row = $btn.closest('tr');

        const programNumber = String($row.data('program-number') || '');
        const category = $row.data('category');

        if (!programNumber || category !== 'Program') return;

        const hasCalls = $btn.hasClass('toggle-calls');
        const hasFiles = $btn.hasClass('toggle-files');
        const rowDepth = Number($row.data('depth'));

        if ((showProgramsOnly && !hasCalls) ||
            (!showProgramsOnly && !(hasCalls || hasFiles))) {
            return;
        }

        const expanded = $btn.text().trim() === '-';
        const show = !expanded;

        // current depth < maxDepth and has children 
        if (rowDepth < maxDepth && (hasCalls || hasFiles)) {
            $btn.text(show ? '-' : '+');

            toggleChildrenByParent(programNumber, show);
        } else {
            $btn.html('&nbsp;'); // disable toggle beyond max depth
        }

    });


    function toggleChildrenByParent(parentProgramNumber, show) {

        const $children = childrenByParent[parentProgramNumber];
        if (!$children || !$children.length) return;

        if (show) {
            // ---- SHOW  ----
            if (showProgramsOnly) {
                $children.filter(function () {
                    return $(this).data('category') === 'Program';
                }).show();
            } else {
                $children.show();
            }

        } else {
            // ---- HIDE  ----
            $children.hide();

            $children.each(function () {
                const $childBtn = $(this).find('.toggle-button');
                if (!$childBtn.length) return;

                const hasCalls = $childBtn.hasClass('toggle-calls');
                const hasFiles = $childBtn.hasClass('toggle-files');

                // Apply same skip logic as click handler
                if ((showProgramsOnly && !hasCalls) ||
                    (!showProgramsOnly && !(hasCalls || hasFiles))) {
                    return; // skip resetting this button
                }

                $childBtn.text('+');
            });

            // Recursive hide
            $children.each(function () {
                const childProgramNumber = String($(this).data('program-number') || '');
                if (childProgramNumber) {
                    toggleChildrenByParent(childProgramNumber, false);
                }
            });
        }
    }

    // ------------------------------------------------------------
    // 2. Global Depth Toggle
    // ------------------------------------------------------------
    function updateVisibility() {

        // Select all rows in the table body
        $('table.main-table tbody tr').each(function () {
            const $row = $(this);
            const depth = parseInt($row.data('depth'));
            const type = $row.data('type');

            const withinDepth = depth <= currentDepth;
            const matchesType = !showProgramsOnly || type === 'Program';

            if (withinDepth && matchesType) {
                $row.show();
            } else {
                $row.hide();
            }
        });
    }

    $('#toggleDepthBtn').click(function () {
        if (increasing) {
            currentDepth++;
            if (currentDepth >= maxDepth) increasing = false;
        } else {
            currentDepth--;
            if (currentDepth <= 1) increasing = true;
        }
        updateVisibility();
        updateButtonText();
    });

    function updateButtonText() {
        $('#toggleDepthBtn').html(`Current Program Depth = ${currentDepth} <br><span class='small-font'> Click to show ${increasing ? 'greater' : 'lesser'} depth</span>`);
    }

    // ------------------------------------------------------------
    // 3. Toggle Object Types (Programs vs All)
    // ------------------------------------------------------------
    // When user clicks id="toggleObjectTypes", toggle from rows with only Programs 
    //   (data-type='Program') to rows with all data types 
    // By default, on load, show Programs only
    // This toggle shoould take priority over "toggleDepthBtn" 

    $('#toggleObjectTypes').on('click', function () {
        showProgramsOnly = !showProgramsOnly;

        $(this).html(showProgramsOnly
            ? "Currently showing only Programs<br><span class='small-font'>Click to show all objects</span>"
            : "Currently showing all Objects<br><span class='small-font'>Click to show only Program objects</span>"
        );

        updateVisibility();
    });

    // ------------------------------------------------------------
    // 4. Copy Table Logic (Updated for TR/TD)
    // ------------------------------------------------------------

    $('#copy-table').on('click', function () {
        let output = '';
        const $table = $('.main-table');

        // Headers
        $table.find('thead tr:visible').each(function () {
            const cells = [];
            $(this).find('th:visible').each(function () {
                cells.push($(this).text().trim());
            });
            output += cells.join('\t') + '\r\n';
        });

        // Rows
        $table.find('tbody tr:visible').each(function () {
            const cells = [];
            $(this).find('td:visible').each(function () {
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

    // ------------------------------------------------------------
    // 6. Allow Hide/Restore Columns 
    // ------------------------------------------------------------
    const hiddenColumns = [];

    // Hide column
    $('table.main-table thead th.cell-hide').on('click', function () {
        const index = $(this).index();
        hiddenColumns.push(index);

        $(this).hide();
        $('table.main-table tbody tr').each(function () {
            $(this).find('td').eq(index).hide();
        });
        $('.restoreColumn').text("(+) Restore Column");
    });

    // Restore column
    $('.restoreColumn').on('click', function () {
        if (hiddenColumns.length === 0) {
            $(this).text("");
            return;
        }

        const index = hiddenColumns.pop();
        $('table.main-table thead th').eq(index).show();
        $('table.main-table tbody tr').each(function () {
            $(this).find('td').eq(index).show();
        });

        if (hiddenColumns.length === 0) $(this).text("");
    });


    // ------------------------------------------------------------
    // 7. Hide show indentation arrows
    // ------------------------------------------------------------

    $(document).on('click', '.main-table th.toggle-indent', function () {
        const $table = $(this).closest('table');
        // toggle both columns together
        $table.find('.cell-no-with-indent, .cell-no-without-indent')
            .toggle();
    });

    // ------------------------------------------------------------
    // 8. Hide/Show List of repeating columns
    // ------------------------------------------------------------
    $("#footer-table").hide();

    // Toggle specific td elements on button click
    $("#repeat-button").click(function () {

        $("#footer-table").toggle(); // Toggles visibility of elements
    });

});