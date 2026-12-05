# FoxESS T10-G3 – Modbus register map (as found)

Found by scanning a **FoxESS T10-G3** with firmware **Master 1.58 / Slave 1.03 / ARM 1.27**
and comparing every value with the FoxESS Cloud at the same time.

- Interface: RS485 on the COM connector, **Modbus RTU**, **9600 8N1**, slave address **1**
- Function codes **03** and **04** both return the same values
- The inverter does **not** send anything on its own – it only answers requests
  (this is why the older "sniffing" ESPHome projects for the T-series do not work with this firmware)
- The ranges 30000–30099, 31000–31099, 37600–37699 and 41000–41099 answer with exception 02 (illegal address)
- 39160–39399 answer with exception 02 as well

| Register | Type | Scale | Unit | Meaning | Example |
|---|---|---|---|---|---|
| 39000 | uint16 | – | – | Protocol version (0x0101 = 1.01) | 257 |
| 39018–39025 | ASCII (16 chars) | – | – | Serial number | (16 ASCII chars) |
| 39051 | uint16 | – | – | unknown (status?) | 2 |
| 39052 | uint16 | – | – | unknown (status?) | 2 |
| 39054 | uint16 | 1 | W | Rated power | 10000 |
| 39056 | uint16 | 1 | W / VA | Max. active power | 11000 |
| 39058 | uint16 | 1 | VA | Max. apparent power | 11000 |
| 39060 | uint16 | – | – | unknown | 7500 |
| 39062 | uint16 | – | – | unknown | 7500 |
| 39063 | uint16 | – | – | unknown (number of MPPT/strings?) | 4 |
| 39070 | int16 | 0.1 | V | PV1 voltage | 5498 → 549.8 V |
| 39071 | int16 | 0.01 | A | PV1 current | 70 → 0.70 A |
| 39072 | int16 | 0.1 | V | PV2 voltage | 5799 → 579.9 V |
| 39073 | int16 | 0.01 | A | PV2 current | 100 → 1.00 A |
| 39118–39119 | int32 | 1 | W | PV power (total DC) | 964 W |
| 39123 | int16 | 0.1 | V | Grid voltage L1 | 2273 → 227.3 V |
| 39124 | int16 | 0.1 | V | Grid voltage L2 | 2278 → 227.8 V |
| 39125 | int16 | 0.1 | V | Grid voltage L3 | 2269 → 226.9 V |
| 39126–39127 | int32 | 0.001 | A | Grid current L1 | 1570 → 1.57 A |
| 39128–39129 | int32 | 0.001 | A | Grid current L2 | 1580 → 1.58 A |
| 39130–39131 | int32 | 0.001 | A | Grid current L3 | 1550 → 1.55 A |
| 39134–39135 | int32 | 1 | W | Active power (AC output) | 918 W |
| 39136–39137 | int32 | 1 | var | Reactive power | −446 var |
| 39138 | int16 | 0.001 | – | Power factor | 899 → 0.899 |
| 39139 | int16 | 0.01 | Hz | Grid frequency | 5000 → 50.00 Hz |
| 39141 | int16 | 0.1 | °C | Inverter temperature | 260 → 26.0 °C |
| 39149–39150 | uint32 | 0.01 | kWh | Total energy (lifetime) | 3218890 → 32188.9 kWh |
| 39152 | uint16 | 0.01 | kWh | Energy today | 190 → 1.90 kWh |

All registers not listed in 39000–39159 returned 0 during the scan (daytime, ~1 kW).
They may hold values in other operating states (e.g. PV3/PV4 on larger models, alarms).
Contributions welcome!
