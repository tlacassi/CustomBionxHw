# Custom BionX hardware

The original battery of my BionX e-bike is worn out. The new pack gets a DALY BMS with
balancing, and these boards replace what the original electronics did besides battery management.
Firmware: [BIONX_console_ESP32](https://github.com/tlacassi/BIONX_console_ESP32).

## How it works

Two ESP32-S3 boards linked by the bike's CAN bus.

- **Power Control** (near the battery): drives the motor, handles precharge, switching,
  sleep, current/voltage measurement and the link to the BMS.
- **Display** (handlebar): round screen, rotary encoder, brake and throttle inputs.

## Status

In progress.

- Power Control: routed (100 × 88.5 mm, 4 layers), **not manufactured yet**.
  Design review done; a few physical checks remain before ordering. See the
  [audit log](docs/AUDIT_PCB_POWER_CONTROL.md) (in French).
- Display: schematic and PCB designed (round, 42 mm), not manufactured yet.

Designed in KiCad 10. Design choices and BOM in [`docs/`](docs/).

Current state, pinouts and next steps: [HANDOFF.md](HANDOFF.md). Rules for AI agents:
[AGENTS.md](AGENTS.md). Run all checks with `tools/check_power_control.sh`.

> Unvalidated prototype: do not manufacture or connect to a battery as is.
