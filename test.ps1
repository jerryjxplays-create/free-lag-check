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
# Show-Advice reminds the player to switch WARP only when it's in the wrong state
function Get-AdviceText($faster, $current) {
    $table = @([pscustomobject]@{ Region = 'Near'; Normal = 20; WARP = 30; Faster = $faster })
    (Show-Advice $table $current 6>&1) -join "`n"
}
if ((Get-AdviceText 'Normal, 10 ms faster' 'WARP') -notmatch 'WARP is ON right now\. Turn it OFF') { throw 'Show-Advice should say to turn WARP off' }
if ((Get-AdviceText 'Same' 'WARP') -notmatch 'Turn it OFF') { throw 'Show-Advice should say to turn WARP off when it makes no difference' }
if ((Get-AdviceText 'WARP, 10 ms faster' 'Normal') -notmatch 'WARP is OFF right now\. Turn it ON') { throw 'Show-Advice should say to turn WARP on' }
if ((Get-AdviceText 'Normal, 10 ms faster' 'Normal') -match 'right now') { throw 'Show-Advice should not remind when WARP is already right' }

'All tests passed'
