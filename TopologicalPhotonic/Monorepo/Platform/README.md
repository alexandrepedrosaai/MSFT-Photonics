# Photonic and Topological Infrastructure: PowerShell Monorepo

Reference: Pedrosa Guimaraes, A. (2026), DOI: https://doi.org/10.5281/zenodo.25640377

## Scope
50 top-level topic directories, an executable PowerShell 7 numerical module, tests, an example runner, and 300,000 synthetic scenario records distributed across 50 domains. This is a reproducible **software modeling scaffold**, not a physical device, hardware demonstration, or proof of a quantum network. The source paper is an architecture-level synthesis; its Equation 14 is explicitly heuristic.

## Quick start
```powershell
pwsh -NoProfile -File ./Test-Platform.ps1
pwsh -NoProfile -File ./Run-Demo.ps1
Import-Module ./PhotonicTopology.psm1
Get-ThermalOccupation -FrequencyHz 5e9 -TemperatureK 0.02
```

## Mathematical coverage
1. Propagation delay: n_g L / c.
2. HCF reduction: 1 - n_HCF/n_SMF.
3. Total latency: component sum, with queue and serialization extensions.
4. Optical attenuation: P_out=P_in*10^(-A/10), plus loss budget.
5. Aggregate bandwidth: N*r, extended by FEC/protocol efficiencies.
6. Thermal occupation: 1/(exp(h f/(k_B T))-1).
7. Transducer output: eta*n_in+n_add,out or eta*(n_in+n_add,in).
8. Dark mode: normalized microwave/optical superposition.
9. Majorana parity: i gamma_1 gamma_2 = 2 n - 1 for c=(gamma_1+i gamma_2)/2.
10. Kitaev-chain phase criterion: |mu|<2t with nonzero pairing.
11. Majorana splitting: E0 exp(-L/xi), optional oscillation.
12. Thermal activation: exp(-E_gap/(k_B T)); operational error rate separately.
13. Amdahl speedup: 1/((1-p)+p/S).
14. Heuristic link metric: eta_T eta_c 10^(-A/10) (1-epsilon_M).

## Cautions
- The parity sign and input/output noise reference follow internally consistent definitions.
- The heuristic link metric is not state fidelity or an experimentally validated probability.
- The independent factors in Get-LinkSuccess are assumed to be appropriately conditional.
- The pure-state fidelity helper is for normalized complex state vectors, not density matrices.
- CSV records are **synthetic parameter studies**; no measured values or citations are implied.
- Some physical regimes require Hamiltonian simulation, open-system dynamics, noise spectra, hardware calibration, and experimental validation not present here.

## Layout
Each numbered directory includes `README.md`, `Invoke-Study.ps1`, and `scenarios.csv`. Each scenario row is a distinct deterministic synthetic parameter set and an equation family identifier. Domain-specific study scripts map these parameters to a relevant physical function. No external PowerShell packages are required.

## Provenance
Based on the user-supplied paper citation and its publicly visible abstract and mathematical summary. This repository is a newly generated reference implementation, not a reproduction of the author's original Windows-AGI-Mesh code.
