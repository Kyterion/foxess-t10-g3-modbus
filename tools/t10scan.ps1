# T10-Scan: liest per Modbus RTU (Slave 1) die Registerbereiche ab 39000 und ab 30000 aus.
# Nur lesen. Ausgabe als Tabelle (Adresse, Hex, Dezimal, mit Vorzeichen) + Datei t10_scan.txt auf dem Desktop.

$HostIP = "192.168.1.100"
$Port   = 4196
$Slave  = 1
$Ranges = @( @(39000, 400), @(30000, 100), @(31000, 100), @(37600, 100), @(41000, 100) )
$Chunk  = 20

$desk = [Environment]::GetFolderPath("Desktop")
$out  = Join-Path $desk "t10_scan.txt"
"T10-Scan $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" | Set-Content $out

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
    while ($client.Available -gt 0) { $null = $stream.ReadByte() }   # Puffer leeren
    $stream.Write($req, 0, $req.Length)
    $need = 5 + 2 * $count
    $got = New-Object System.Collections.Generic.List[byte]
    $t = (Get-Date).AddMilliseconds(1500)
    while ((Get-Date) -lt $t) {
        if ($client.Available -gt 0) {
            $got.Add([byte]$stream.ReadByte())
            if ($got.Count -ge 3 -and ($got[1] -band 0x80)) { if ($got.Count -ge 5) { break } }
            elseif ($got.Count -ge $need) { break }
        } else { Start-Sleep -Milliseconds 20 }
    }
    return ,$got.ToArray()
}

foreach ($r in $Ranges) {
    $start = $r[0]; $len = $r[1]
    "`n=== Bereich $start - $($start + $len - 1) ===" | Tee-Object -FilePath $out -Append
    for ($a = $start; $a -lt $start + $len; $a += $Chunk) {
        $resp = ReadRegs 4 $a $Chunk
        if ($resp.Length -ge 3 -and ($resp[1] -band 0x80)) { $resp = ReadRegs 3 $a $Chunk }
        if ($resp.Length -lt 5) { "{0}-{1}: keine Antwort" -f $a, ($a + $Chunk - 1) | Tee-Object -FilePath $out -Append; continue }
        if ($resp[1] -band 0x80) { "{0}-{1}: Fehlercode {2}" -f $a, ($a + $Chunk - 1), $resp[2] | Tee-Object -FilePath $out -Append; continue }
        $n = $resp[2] / 2
        for ($i = 0; $i -lt $n; $i++) {
            $v = $resp[3 + 2*$i] * 256 + $resp[4 + 2*$i]
            $s = if ($v -ge 32768) { $v - 65536 } else { $v }
            if ($v -ne 0) {
                "{0}  0x{1:X4}  {2,6}  {3,6}" -f ($a + $i), $v, $v, $s | Tee-Object -FilePath $out -Append
            }
        }
    }
}
$client.Close()
"`nfertig - Datei: $out (Register mit Wert 0 sind ausgeblendet)" | Tee-Object -FilePath $out -Append
