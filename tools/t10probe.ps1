# T10-Probe für Windows PowerShell
# 1) fragt den T10 über Waveshare Kanal 2 (Transparent-Modus) per Modbus RTU ab (nur lesen)
# 2) lauscht danach auf spontan gesendete Daten und zeigt sie live als Hex an
# Alles wird zusätzlich auf dem Desktop in t10_log.txt und t10_raw.bin gespeichert.

$HostIP     = "192.168.1.100"
$Port       = 4196
$ListenSec  = 180

$desk   = [Environment]::GetFolderPath("Desktop")
$logTxt = Join-Path $desk "t10_log.txt"
$rawBin = Join-Path $desk "t10_raw.bin"
"" | Set-Content $logTxt
$raw = New-Object System.Collections.Generic.List[byte]

function Log($t) { Write-Host $t; Add-Content $logTxt $t }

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

function Hex([byte[]]$d) { ($d | ForEach-Object { $_.ToString("x2") }) -join " " }

$client = New-Object System.Net.Sockets.TcpClient
$client.Connect($HostIP, $Port)
$stream = $client.GetStream()
$stream.ReadTimeout = 1000
Log ("verbunden mit {0}:{1}  ({2})" -f $HostIP, $Port, (Get-Date))

# --- 1) Modbus-Abfragen ---
$hits = 0; $n = 0
foreach ($slave in 1, 247) {
  foreach ($func in 3, 4) {
    foreach ($addr in 10800, 11000, 31000, 30000, 39000, 0, 1) {
      $pdu = [byte[]]@($slave, $func, ($addr -shr 8), ($addr -band 0xFF), 0, 4)
      [byte[]]$req = @($pdu) + @(Crc16 $pdu)
      $stream.Write($req, 0, $req.Length); $n++
      Start-Sleep -Milliseconds 800
      $buf = New-Object byte[] 512; $got = @()
      while ($client.Available -gt 0) {
        $c = $stream.Read($buf, 0, $buf.Length)
        $got += $buf[0..($c-1)]
      }
      if ($got.Count -gt 0) {
        $hits++
        $raw.AddRange([byte[]]$got)
        Log ("ANTWORT slave={0} func={1} addr={2}: {3}" -f $slave, $func, $addr, (Hex $got))
      }
    }
  }
}
Log ("Modbus-Test fertig: {0} Antworten von {1} Anfragen" -f $hits, $n)

# --- 2) Lauschen ---
Log ("lausche {0} s auf spontane Daten ... (Abbruch mit Strg+C)" -f $ListenSec)
$end = (Get-Date).AddSeconds($ListenSec)
$total = 0
while ((Get-Date) -lt $end) {
  if ($client.Available -gt 0) {
    $buf = New-Object byte[] 1024
    $c = $stream.Read($buf, 0, $buf.Length)
    $chunk = $buf[0..($c-1)]
    $raw.AddRange([byte[]]$chunk); $total += $c
    Log ("{0}  {1}" -f (Get-Date -Format "HH:mm:ss"), (Hex $chunk))
  } else { Start-Sleep -Milliseconds 200 }
}
Log ("spontan empfangen: {0} Bytes" -f $total)
[IO.File]::WriteAllBytes($rawBin, $raw.ToArray())
$client.Close()
Log "fertig - Dateien: $logTxt  und  $rawBin"
