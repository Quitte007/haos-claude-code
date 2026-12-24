# Changelog – AirConnect

## 1.0.2

- `boot: auto` aus config.yaml entfernt (ist der Standardwert, Add-on-Linter). Verhalten unverändert.
- Dockerfile: `SHELL` mit `-o pipefail` explizit gesetzt (hadolint DL4006).
  Kein funktionaler Unterschied, das Base-Image nutzt bereits pipefail.

## 1.0.1

- Fix: Option `log_level` kollidierte mit dem Base-Image, umbenannt in `bridge_log_level`.

## 1.0.0

- Erste Version: AirPlay-Bridge (aircast/airupnp).
