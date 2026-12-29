param([ValidateRange(1,6000)][int]$Limit=10)
Import-Module (Join-Path (Split-Path $PSScriptRoot -Parent) 'PhotonicTopology.psm1') -Force
Import-Csv (Join-Path $PSScriptRoot 'scenarios.csv') | Select-Object -First $Limit | ForEach-Object {
  $a=[double]::Parse($_.a,[cultureinfo]::InvariantCulture)
  $b=[double]::Parse($_.b,[cultureinfo]::InvariantCulture)
  $c=[double]::Parse($_.c,[cultureinfo]::InvariantCulture)
  $result=Get-PropagationDelay (1+$a*0.5) (100+$b*100000)
  [pscustomobject]@{CaseId=$_.case_id; Family='propagation'; Result=$result}
}
