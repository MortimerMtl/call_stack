# IBM i Program Hierarchy Analysis

**Document your IBM i (AS/400) applications in minutes.**

An open-source PowerShell utility that analyzes IBM i application programs and automatically generates hierarchical documentation of program calls and file dependencies.

Uses standard IBM i commands `DSPOBJD` and `DSPPGMREF` to extract application information, which is then processed in Powershell.

## Features

- Generate program call hierarchies.
- Identify program-to-program dependencies.
- Analyze file usage across application programs.
- Generate interactive flowcharts using [Mermaid.js](https://mermaid.js.org/) or Graphviz library (https://graphviz.org/)
- Create linked HTML documentation for browser navigation.
- Export or copy documentation to PDF, Word and Excel.

## Use Cases

- Application impact analysis
- Understanding legacy applications
- Troubleshooting and maintenance
- Modernization and refactoring
- Technical documentation and knowledge transfer

## Requirements

- IBM i access with authority to run `DSPOBJD` and `DSPPGMREF`.
- IBM i Access Client Solutions (or equivalent) to export data.
- Windows workstation with PowerShell.
- Modern web browser.

No additional software is required on the IBM i system.  

## Getting Started

1. Run `DSPOBJD` to extract IBM i object information.
2. Run `DSPPGMREF` to extract program and file references.
3. Export the resulting IBM i tables to CSV.
4. Prepare the list of programs to analyze.
5. Run the PowerShell script:
6. Open the generated html in your browser.

## Technologies

- IBM i / AS400
- PowerShell
- JavaScript
- HTML / CSS
- Mermaid.js/graphviz

## License

MIT License

Copyright (c) 2026 ITP Systems

---

**ITP Systems**  
https://itpscan.ca/blog/call_stack/