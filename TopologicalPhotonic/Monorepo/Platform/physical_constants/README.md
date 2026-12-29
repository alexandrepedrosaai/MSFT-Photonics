[README.md](https://github.com/user-attachments/files/36978794/README.md)
# 02-physical-constants

Topic-specific synthetic parameter sweep for **hcf**.

The CSV has 6,000 deterministic synthetic cases. Columns a, b, c are dimensionless scenario parameters; the executable study runner maps them to explicitly documented physical units and assumptions. These are test inputs, not measured experimental data.

Run: `pwsh -File ./02-physical-constants/Invoke-Study.ps1 -Limit 10` from repository root.
