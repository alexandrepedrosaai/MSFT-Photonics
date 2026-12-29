Import-Module (Join-Path $PSScriptRoot 'PhotonicTopology.psm1') -Force
function Check($condition,$message){if(-not $condition){throw $message}}
Check ([math]::Abs((Get-HcfDelayReduction 1 1.47)-0.319727891)<1e-6) 'HCF delay'
Check ([math]::Abs((Get-AmdahlSpeedup 0.5 10)-1.818181818)<1e-6) 'Amdahl'
Check ((Get-MajoranaParity 0) -eq -1) 'Majorana parity sign'
Check ((Get-MajoranaParity 1) -eq 1) 'Majorana parity occupation'
Check ((Get-TransducerOutput 10 0.3 2 Input) -eq 3.6) 'Input noise'
Check ((Get-TransducerOutput 10 0.3 2 Output) -eq 5) 'Output noise'
Check ((Get-KitaevTopologicalRegime 0 1 0.2) -eq $true) 'Kitaev regime'
Check ([math]::Abs((Get-PureStateFidelity @(1,0) @(0,0) @(1,0) @(0,0))-1)<1e-12) 'Fidelity'
Write-Output 'Core mathematical checks passed.'
