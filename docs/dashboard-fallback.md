# Dashboard sensor with night / cloud fallback

The Modbus sensors become `unavailable` when the inverter switches off at night.
Gauge cards then show "Entity is non-numeric". A template helper fixes that.

Create it in the UI: **Settings → Devices & services → Helpers → Create helper → Template → Sensor**,
unit `kW`, device class `Power`, state class `Measurement`, and use this state template:

```jinja
{% set p = states('sensor.t10_pv_power') %}
{% if is_number(p) %}
  {{ (p | float / 1000) | round(3) }}
{% elif this is defined and is_number(this.state) and (now() - this.last_updated).total_seconds() < 120 %}
  {{ this.state | float }}
{% else %}
  0
{% endif %}
```

- Local value available → use it (W converted to kW)
- Short Modbus hiccup (< 2 min) → keep the last value
- Inverter off (night) → 0

## Optional: FoxESS Cloud as backup

If you also run a FoxESS Cloud integration, you can use its value when the local reading fails,
e.g. (adapt the entity IDs to your cloud integration):

```jinja
{% set p = states('sensor.t10_pv_power') %}
{% set c = states('sensor.foxt10_pv_power') %}
{% if is_number(p) %}{{ (p | float / 1000) | round(3) }}
{% elif is_number(c) %}{{ c | float }}
{% else %}0{% endif %}
```

PV1/PV2 power per string is not a register of its own – calculate it from voltage × current:

```jinja
{% set u = states('sensor.t10_pv1_voltage') %}
{% set i = states('sensor.t10_pv1_current') %}
{{ (u | float(0) * i | float(0) / 1000) | round(3) }}
```
