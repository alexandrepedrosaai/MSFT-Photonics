param([ValidateRange(1,6000)][int]$Limit=10)
Import-Module (Join-Path (Split-Path $PSScriptRoot -Parent) 'PhotonicTopology.psm1') -Force
Import-Csv (Join-Path $PSScriptRoot 'scenarios.csv') | Select-Object -First $Limit | ForEach-Object {
  $a=[double]::Parse($_.a,[cultureinfo]::InvariantCulture)
  $b=[double]::Parse($_.b,[cultureinfo]::InvariantCulture)
  $c=[double]::Parse($_.c,[cultureinfo]::InvariantCulture)
  $result=Get-HcfDelayReduction (1+$a*0.05) (1.4+$b*0.15)
  [pscustomobject]@{CaseId=$_.case_id; Family='hcf'; Result=$result}
}
