# Checks the math and the "which is faster" logic.
# Run: powershell -ExecutionPolicy Bypass -File test.ps1
. "$PSScriptRoot\lag-check.ps1"

function Row($region, $ping) { [pscustomobject]@{ Region = $region; Ping = $ping } }
$normal = @((Row 'A' 50), (Row 'B' 50), (Row 'C' 50), (Row 'D' $null), (Row 'E' $null))
$warp   = @((Row 'A' 40), (Row 'B' 60), (Row 'C' 52), (Row 'D' 30),    (Row 'E' $null))
$got  = (Compare-Routes $normal $warp).Faster -join ' | '
$want = 'WARP, 10 ms faster | Normal, 10 ms faster | Same | WARP | -'
if ($got -ne $want) { throw "Compare-Routes: got '$got', want '$want'" }

if ((Get-Median @(5, 1, 3)) -ne 3 -or (Get-Median @(4, 1, 3, 2)) -ne 2.5) { throw 'Get-Median is wrong' }
if ((Get-Jitter @(10, 20, 10)) -ne 10 -or (Get-Jitter @(10)) -ne 0) { throw 'Get-Jitter is wrong' }
'All tests passed'
