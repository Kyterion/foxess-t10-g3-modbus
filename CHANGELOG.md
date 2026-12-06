# Changelog

All notable changes to this project are documented here.
Versions follow [Semantic Versioning](https://semver.org/).

## [1.1.0] – 2026-12-06

### Added
- `tools/t10scan_wide.ps1`: scans the whole register range 30000–49999 (function 03 and 04),
  with up to 3 retries per block, CRC check of every answer and a second pass for blocks without answer.
- Register map: second valid area **49000–49179** – inverter clock (49000–49001, local time as Unix seconds)
  and a few not yet identified setting values.

### Changed
- Register map: documented that a full scan of 30000–49999 finds only 39000–39169 and 49000–49179.

## [1.0.0] – 2026-12-05

### Added
- First release: register map for the FoxESS T10-G3 (firmware Master 1.58 / Slave 1.03 / ARM 1.27),
  Home Assistant `modbus` config with 18 sensors, dashboard fallback template, PowerShell probe and scan scripts.
