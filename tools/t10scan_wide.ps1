# T10 wide scan: probes 30000-49999 in blocks of 10 registers with function 03 and 04 (READ ONLY).
# Lists every block that answers, with all values (also zeros), into t10_scan_wide.txt on the desktop.
# Run in daylight while the inverter is on. Takes about 10-15 minutes.
# Robust: every block that gets no answer is retried up to 3 times, and at the end all still
# missing blocks get a second pass. Blocks that never answered are listed separately.

$HostIP = "192.168.1.100"
$Port   = 4196
$Slave  = 1
$Start  = 30000
$End    = 49999
$Block  = 10

$desk = [Environment]::GetFolderPath("Desktop")
$out  = Join-Path $desk "t10_scan_wide.txt"
"T10 wide scan $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  ($Start-$End, block $Block)" | Set-Content $out

function Crc16([byte[]]$d) {
    $crc = 0xFFFF
    foreach ($b in $d) {
        $crc = $crc -bxor $b
        for ($i = 0; $i -lt 8; $i++) {
            if ($crc -band 1) { $crc = ($crc -shr 1) -bxor 0xA001 } else { $crc = $crc -shr 1 }
        }
    }
    return [byte[]]@(($crc -band 0xFF), ($crc -shr 8))
}

$client = New-Object System.Net.Sockets.TcpClient
$client.Connect($HostIP, $Port)
$stream = $client.GetStream()

function ReadRegs($func, $addr, $count) {
    $pdu = [byte[]]@($Slave, $func, ($addr -shr 8), ($addr -band 0xFF), 0, $count)
    [byte[]]$req = @($pdu) + @(Crc16 $pdu)
    while ($client.Available -gt 0) { $null = $stream.ReadByte() }
    $stream.Write($req, 0, $req.Length)
    $need = 5 + 2 * $count
    $got = New-Object System.Collections.Generic.List[byte]
    $t = (Get-Date).AddMilliseconds(600)
    while ((Get-Date) -lt $t) {
        if ($client.Available -gt 0) {
            $got.Add([byte]$stream.ReadByte())
            if ($got.Count -ge 3 -and ($got[1] -band 0x80)) { if ($got.Count -ge 5) { break } }
            elseif ($got.Count -ge $need) { break }
        } else { Start-Sleep -Milliseconds 5 }
    }
    return ,$got.ToArray()
}

# valid CRC check of a normal response
function CrcOk([byte[]]$r) {
    if ($r.Length -lt 5) { return $false }
    $body = $r[0..($r.Length - 3)]
    $c = Crc16 $body
    return ($c[0] -eq $r[$r.Length - 2] -and $c[1] -eq $r[$r.Length - 1])
}

# one block with up to 3 tries; returns "ok", "exception" or "noanswer"
function ProbeBlock($func, $a) {
    for ($try = 1; $try -le 3; $try++) {
        $resp = ReadRegs $func $a $Block
        if ($resp.Length -ge 5 -and ($resp[1] -band 0x80)) { return ,@("exception", $null) }
        if ($resp.Length -eq (5 + 2 * $Block) -and (CrcOk $resp)) { return ,@("ok", $resp) }
        Start-Sleep -Milliseconds (150 * $try)
    }
    return ,@("noanswer", $null)
}

function WriteBlock($func, $a, $resp) {
    $vals = @()
    for ($i = 0; $i -lt $Block; $i++) { $vals += ($resp[3 + 2*$i] * 256 + $resp[4 + 2*$i]) }
    ("F{0} {1}-{2}: {3}" -f $func, $a, ($a + $Block - 1), ($vals -join " ")) | Tee-Object -FilePath $out -Append
}

$found = 0
$missing = New-Object System.Collections.Generic.List[object]
foreach ($func in 3, 4) {
    "`n===== Function $func =====" | Tee-Object -FilePath $out -Append
    for ($a = $Start; $a -le $End; $a += $Block) {
        if (($a % 1000) -eq 0) { Write-Host ("F{0}  {1} ... (found {2}, missing {3})" -f $func, $a, $found, $missing.Count) }
        $r = ProbeBlock $func $a
        if ($r[0] -eq "ok") { $found++; WriteBlock $func $a $r[1] }
        elseif ($r[0] -eq "noanswer") { $missing.Add(@($func, $a)) }
    }
}

# second pass for blocks without answer
if ($missing.Count -gt 0) {
    "`n===== Second pass: $($missing.Count) blocks without answer =====" | Tee-Object -FilePath $out -Append
    Start-Sleep -Seconds 5
    $still = New-Object System.Collections.Generic.List[object]
    foreach ($m in $missing) {
        $r = ProbeBlock $m[0] $m[1]
        if ($r[0] -eq "ok") { $found++; WriteBlock $m[0] $m[1] $r[1] }
        elseif ($r[0] -eq "noanswer") { $still.Add($m) }
    }
    if ($still.Count -gt 0) {
        "`nNEVER answered (check again):" | Tee-Object -FilePath $out -Append
        foreach ($m in $still) { ("  F{0} {1}-{2}" -f $m[0], $m[1], ($m[1] + $Block - 1)) | Tee-Object -FilePath $out -Append }
    }
}
$client.Close()
"`nfertig: $found Bloecke mit Antwort. Datei: $out" | Tee-Object -FilePath $out -Append
