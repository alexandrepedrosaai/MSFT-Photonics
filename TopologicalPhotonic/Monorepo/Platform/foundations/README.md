# 01-foundations

Topic-specific synthetic parameter sweep for **propagation**.

The CSV has 6,000 deterministic synthetic cases. Columns a, b, c are dimensionless scenario parameters; the executable study runner maps them to explicitly documented physical units and assumptions. These are test inputs, not measured experimental data.

Run: `pwsh -File ./01-foundations/Invoke-Study.ps1 -Limit 10` from repository root.
