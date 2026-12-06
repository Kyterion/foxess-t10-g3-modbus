# FoxESS T-Series G3 (T10-G3) – local Modbus for Home Assistant

Read a **FoxESS T10-G3** grid-tied inverter **locally** in Home Assistant via **Modbus RTU over RS485** –
no FoxESS Cloud needed, updates every 30 s instead of every 5 min.

> 🇩🇪 Deutsche Kurzfassung weiter unten.

## Why this exists

The well-known ESPHome projects for the FoxESS T-series only **listen** on RS485, because older firmware
broadcast its data every ~2 minutes. With current firmware (tested: **Master 1.58 / Slave 1.03 / ARM 1.27**)
the inverter sends **nothing on its own** – but it **answers normal Modbus RTU requests** (slave 1,
registers from 39000). This repository contains the register map and a ready-to-use Home Assistant config.

## Tested with

| | |
|---|---|
| Inverter | FoxESS **T10-G3** |
| Firmware | Master 1.58, Slave 1.03, ARM 1.27 |
| Gateway | Waveshare **2-CH RS485 TO ETH (B)** (any RS485-to-Ethernet gateway with a transparent TCP mode should work) |
| Home Assistant | 2026.11, built-in `modbus` integration |

Other T-series G3 models (T3–T25) probably use the same map, but are **not tested**. Please open an issue with your results!

## Hardware

1. Connect **RS485 A/B** of the inverter's **COM** connector to the gateway's RS485 terminals.
   The FoxESS data logger (WiFi/LAN stick) can stay plugged in.
2. If you get no answer at all, **swap A and B** – the labelling is not always consistent.

## Gateway settings (Waveshare RS485 TO ETH (B))

| Setting | Value |
|---|---|
| Work Mode | TCP Server |
| Device Port | e.g. 4196 |
| Baudrate / Data / Parity / Stop | 9600 / 8 / None / 1 |
| Protocol | **None** (transparent) – *not* "Modbus TCP to RTU" |

The 2-channel Waveshare has **one IP address per RS485 channel**. Its two Ethernet ports are a built-in
switch – connect only **one** of them to your network, otherwise you create a network loop.

## Home Assistant

1. Copy [`homeassistant/modbus_t10_g3.yaml`](homeassistant/modbus_t10_g3.yaml) into your `configuration.yaml`
   (top level) and set `host` / `port` to your gateway.
2. Check the configuration and restart Home Assistant once.
3. You get 18 sensors: PV1/PV2 voltage & current, PV power, grid voltage & current per phase,
   active/reactive power, power factor, frequency, temperature, energy today and lifetime energy.

At night the inverter switches off completely, so the sensors become `unavailable`.
See [`docs/dashboard-fallback.md`](docs/dashboard-fallback.md) for a template sensor that shows 0 at night
and can fall back to the cloud integration.

## Register map

See [`docs/register-map.md`](docs/register-map.md). A full scan of 30000–49999 found live data in 39000–39169
and clock/settings in 49000–49179.

## Changelog

See [CHANGELOG.md](CHANGELOG.md).

## Test tools (Windows)

No Home Assistant needed – just PowerShell, to check your own inverter first:

- [`tools/t10probe.ps1`](tools/t10probe.ps1) – sends a few read requests (slave 1 and 247) and then listens for 3 minutes
- [`tools/t10scan.ps1`](tools/t10scan.ps1) – reads 39000–39399 and some other ranges and writes a table to your desktop
- [`tools/t10scan_wide.ps1`](tools/t10scan_wide.ps1) – probes the whole range 30000–49999 (function 03 and 04) with retries,
  CRC check and a second pass for blocks without answer; lists every block that answers (~10 min)

Set `$HostIP` / `$Port` at the top of each script, then run:

```powershell
powershell -ExecutionPolicy Bypass -File .\t10scan.ps1
```

Both scripts **only read** – they never write to the inverter.

## Disclaimer

Not affiliated with FoxESS. Use at your own risk. This project only reads values; it does not change any
inverter settings.

---

## 🇩🇪 Kurzfassung

Lokale Anbindung eines **FoxESS T10-G3** an Home Assistant über **Modbus RTU** (RS485, 9600 8N1, Slave 1,
Register ab 39000). Mit aktueller Firmware sendet der T10 nicht mehr von selbst – die alten ESPHome-„Mitlese“-Projekte
funktionieren deshalb nicht. Er beantwortet aber ganz normale Modbus-Abfragen.

- Hardware: RS485 A/B vom COM-Stecker an ein RS485-zu-Ethernet-Gateway (getestet: Waveshare 2-CH RS485 TO ETH (B), Transparent-Modus)
- Home Assistant: Block aus `homeassistant/modbus_t10_g3.yaml` in die `configuration.yaml`, Host/Port anpassen, neu starten
- Registerliste: `docs/register-map.md`
- Test ohne Home Assistant: PowerShell-Skripte im Ordner `tools`

## License

MIT – see [LICENSE](LICENSE).
