# Free Lag Check
# Measures your ping to the cloud regions most online games host their servers in,
# once on your normal internet and once through free Cloudflare WARP,
# then tells you which way is faster.

# Amazon (AWS) regions. Many big online games run their servers in these.
$Regions = [ordered]@{
    'US East (Virginia)'   = 'us-east-1'
    'US East (Ohio)'       = 'us-east-2'
    'US West (California)' = 'us-west-1'
    'US West (Oregon)'     = 'us-west-2'
    'Canada (Montreal)'    = 'ca-central-1'
    'Brazil (Sao Paulo)'   = 'sa-east-1'
    'UK (London)'          = 'eu-west-2'
    'Ireland'              = 'eu-west-1'
    'France (Paris)'       = 'eu-west-3'
    'Germany (Frankfurt)'  = 'eu-central-1'
    'Sweden (Stockholm)'   = 'eu-north-1'
    'India (Mumbai)'       = 'ap-south-1'
    'Singapore'            = 'ap-southeast-1'
    'Japan (Tokyo)'        = 'ap-northeast-1'
    'Korea (Seoul)'        = 'ap-northeast-2'
    'Australia (Sydney)'   = 'ap-southeast-2'
}
$Tries = 6
$SameWithin = 3   # ms; smaller differences are just normal wobble

# 'WARP' if this PC's traffic currently goes through Cloudflare WARP, else 'Normal'.
function Get-Route {
    try { $trace = (Invoke-WebRequest 'https://www.cloudflare.com/cdn-cgi/trace' -UseBasicParsing -TimeoutSec 5).Content } catch { $trace = '' }
    if ($trace -match 'warp=(on|plus)') { 'WARP' } else { 'Normal' }
}

# One round trip in ms, or nothing if no answer came back (a lost packet).
# Timed from sending a request to the first byte of the server's answer,
# so it covers the whole path even if a VPN answers the connection itself.
function Get-RoundTrip($ip, $hostName) {
    $tcp = [Net.Sockets.TcpClient]::new()
    try {
        if (-not $tcp.ConnectAsync($ip, 80).Wait(2000)) { return }
        $stream = $tcp.GetStream()
        $stream.ReadTimeout = 2000
        $request = [Text.Encoding]::ASCII.GetBytes("GET /ping HTTP/1.1`r`nHost: $hostName`r`nConnection: close`r`n`r`n")
        $timer = [Diagnostics.Stopwatch]::StartNew()
        $stream.Write($request, 0, $request.Length)
        if ($stream.Read([byte[]]::new(1), 0, 1) -eq 1) { $timer.Elapsed.TotalMilliseconds }
    } catch {
    } finally {
        $tcp.Dispose()
    }
}

function Get-Median($numbers) {
    $sorted = @($numbers | Sort-Object)
    $mid = [math]::Floor($sorted.Count / 2)
    if ($sorted.Count % 2) { $sorted[$mid] } else { ($sorted[$mid - 1] + $sorted[$mid]) / 2 }
}

# Average change from one ping to the next. High jitter = stuttery even if ping is low.
function Get-Jitter($numbers) {
    if ($numbers.Count -lt 2) { return 0 }
    $total = 0
    for ($k = 1; $k -lt $numbers.Count; $k++) { $total += [math]::Abs($numbers[$k] - $numbers[$k - 1]) }
    $total / ($numbers.Count - 1)
}

function Measure-Route {
    $done = 0
    foreach ($name in $Regions.Keys) {
        Write-Progress -Activity 'Checking your ping' -Status $name -PercentComplete (100 * $done++ / $Regions.Count)
        $hostName = "dynamodb.$($Regions[$name]).amazonaws.com"
        $ip = $null
        try { $ip = [Net.Dns]::GetHostAddresses($hostName) | Where-Object AddressFamily -eq 'InterNetwork' | Select-Object -First 1 } catch {}
        $times = @(foreach ($t in 1..$Tries) { Get-RoundTrip $ip $hostName })
        [pscustomobject]@{
            Region = $name
            Ping   = if ($times.Count) { [math]::Round((Get-Median $times)) } else { $null }
            Jitter = if ($times.Count) { [math]::Round((Get-Jitter $times)) } else { $null }
            Loss   = '{0}%' -f [math]::Round(100 * ($Tries - $times.Count) / $Tries)
        }
    }
    Write-Progress -Activity 'Checking your ping' -Completed
}

# Pairs up the two runs (same region order) and says which route is faster in each region.
# shortcut: compares ping only, not jitter or loss; add those if WARP ever wins on ping but stutters.
function Compare-Routes($normal, $warp) {
    for ($i = 0; $i -lt $normal.Count; $i++) {
        $n = $normal[$i].Ping
        $w = $warp[$i].Ping
        if ($null -eq $n -and $null -eq $w) { $faster = '-' }
        elseif ($null -eq $w) { $faster = 'Normal' }
        elseif ($null -eq $n) { $faster = 'WARP' }
        elseif ([math]::Abs($n - $w) -lt $SameWithin) { $faster = 'Same' }
        elseif ($w -lt $n) { $faster = "WARP, $($n - $w) ms faster" }
        else { $faster = "Normal, $($w - $n) ms faster" }
        [pscustomobject]@{ Region = $normal[$i].Region; Normal = $n; WARP = $w; Faster = $faster }
    }
}

function Show-Table($rows, $sortBy) {
    $rows | Sort-Object { if ($null -eq $_.$sortBy) { [double]::MaxValue } else { $_.$sortBy } } |
        Format-Table -AutoSize | Out-Host
}

# Says whether to play with WARP on or off, and if WARP is in the wrong state right now
# ($current is 'WARP' or 'Normal'), reminds the player to switch it.
function Show-Advice($table, $current) {
    $closest = $table | Where-Object Normal -ne $null | Sort-Object Normal | Select-Object -First 1
    $best = if ($closest.Faster -like 'WARP*') { 'WARP' } else { 'Normal' }
    Write-Host "Your closest game-server region is $($closest.Region)."
    if ($best -eq 'WARP') {
        Write-Host "=> Turn WARP ON when you play. ($($closest.Faster) there.)" -ForegroundColor Green
    } elseif ($closest.Faster -like 'Normal*') {
        Write-Host "=> Leave WARP OFF when you play. Your normal internet is faster there." -ForegroundColor Green
    } else {
        Write-Host "=> WARP makes no real difference there, so leave it OFF." -ForegroundColor Green
    }
    Write-Host "If your game puts you in a different region, check that region's row in the table."
    if ($current -ne $best) {
        $now = if ($current -eq 'WARP') { 'ON' } else { 'OFF' }
        $needed = if ($best -eq 'WARP') { 'ON' } else { 'OFF' }
        Write-Host "`nWARP is $now right now. Turn it $needed in the WARP app before you play." -ForegroundColor Yellow
        if ($needed -eq 'OFF') { Write-Host 'WARP is a VPN, so leaving it on can also put you on far-away game servers.' -ForegroundColor Yellow }
    }
}

if ($MyInvocation.InvocationName -eq '.') { return }   # loaded by test.ps1: functions only

$first = Get-Route
Write-Host "Checking your ping on your $first connection. This takes about 30 seconds..."
$firstRun = @(Measure-Route)
if (-not ($firstRun | Where-Object Ping -ne $null)) {
    Write-Host "Couldn't reach any game servers. Check that you're connected to the internet." -ForegroundColor Red
    return
}
Write-Host "`nYour ping on your $first connection (ms, lower is better):"
Show-Table $firstRun 'Ping'

$want = if ($first -eq 'WARP') { 'OFF' } else { 'ON' }
Write-Host "Next: open the Cloudflare WARP app (free from https://one.one.one.one) and turn it $want." -ForegroundColor Yellow
Write-Host "Then come back here and press Enter. (Don't have WARP? Just close this window.)" -ForegroundColor Yellow
do {
    [void](Read-Host)
    $second = Get-Route
    if ($second -eq $first) { Write-Host "WARP doesn't look $want yet. Turn it $want, wait a few seconds, then press Enter." }
} while ($second -eq $first)

Write-Host "Checking your ping on your $second connection..."
$secondRun = @(Measure-Route)
if ($first -eq 'Normal') { $normal = $firstRun; $warp = $secondRun } else { $normal = $secondRun; $warp = $firstRun }

$table = @(Compare-Routes $normal $warp)
Write-Host "`nNormal internet vs WARP (ping in ms, lower is better):"
Show-Table $table 'Normal'
Show-Advice $table $second
