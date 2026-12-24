# Claude Code for Home Assistant

## Security — read this first

This add-on gives Claude Code a **root shell with very broad rights** on your Home Assistant
host. Claude runs with `--dangerously-skip-permissions`, so it executes commands without asking.
The add-on can read and write your HA configuration, backups and other add-ons' configs,
control add-ons and Core through the Supervisor API, and access disks and hardware
(`full_access`, `docker_api`, privileged capabilities; see `RECHTE-1.11.0.md` in the repository).

- **Version 1.10.0 and older are unsafe:** they exposed this root terminal on port 7681 to your
  whole LAN **without any login**. Do not start them. Update to 1.11.0.
- **From 1.11.0 there is no LAN port.** The terminal is reachable only through Home Assistant
  Ingress ("Open Web UI" / sidebar). The panel is admin-only (`panel_admin` default; according to
  the Supervisor source code this is also enforced server-side, not yet verified on HAOS).
  Inside the add-on, nginx accepts connections only from the Supervisor's ingress proxy
  (172.30.32.2).
- **Set `terminal_password`** (at least 8 characters, ASCII recommended) before the first start.
  Without it the terminal does not start and the add-on stops with an error in the log.
  User name: `claude`. Use a password you use **nowhere else**: it is visible to processes inside
  the add-on (including Claude itself) and to privileged add-ons that can read add-on options.
- **Never expose port 7681** (no port forwarding, no `ports:` entry, no `host_network`, no
  reverse proxy to it). Anyone reaching it gets root on your HA host.
- Start on boot is disabled and cannot be enabled (`boot: manual_only`). Start the add-on when
  you need it, stop it afterwards.
- Your Claude login is stored in `/data/.claude` inside the add-on. Treat backups that include
  this add-on as sensitive.

## Setup

1. Add this repository to your HA add-on store
2. Install the add-on
3. In the **Configuration** tab set `terminal_password`
4. Start the add-on
5. Open the Web UI via "Open Web UI" or the sidebar panel and log in with user `claude`
   and your terminal password
6. On first run, type `/login` and sign in with your Claude Pro/Max account

Your Claude login is stored in `/data` (the add-on's persistent volume) and survives
restarts, updates, and reboots — you only log in once.

## Configuration

| Option | Description | Default |
|--------|-------------|---------|
| `terminal_password` | **Required.** Password for the web terminal (user `claude`, min. 8 characters). | _(empty → terminal does not start)_ |
| `allow_ingress_only_without_password` | **Temporary emergency fallback only.** Starts without a terminal password if the password prompt does not work in your browser behind Ingress. Then *anyone with an HA admin login* — and anything that can open an Ingress session (HA Core, add-ons with the `admin` role) — gets this root terminal. Switch back to a password as soon as possible. | `false` |
| `claude_model` | Optional model. Empty = Claude Code's default for your account. Examples: `claude-opus-5-6`, `claude-sonnet-5-6`, `claude-haiku-5-5`, or the aliases `opus`, `sonnet`, `haiku`. | _(empty)_ |
| `ha_url` | Home Assistant URL for API calls | `http://homeassistant:8123` |
| `anthropic_api_key` | **Optional.** Set this only if you want to bill an API key instead of your Pro/Max subscription. Leave empty to use subscription login. | _(empty)_ |

Model IDs from Anthropic's official model overview
(https://platform.claude.com/docs/en/about-claude/models/overview, December 2026).
`claude-opus-5-6` and `claude-sonnet-5-6` need Claude Code 2.1.354 or newer; this add-on version
pins 2.1.352 (npm `stable` channel), so with 1.11.0 leave `claude_model` empty or use an alias.
If you upgraded from ≤ 1.10.0 and the field still says `claude-sonnet-4-6`, clear it:
that model is no longer offered in the Pro/Max plans.

## Login (subscription)

The add-on defaults to your **Claude Pro/Max subscription** — no API costs.
On first start the terminal tells you to run `/login`; pick the
"Claude account" option and open the printed link in your browser.

## What Claude can access

- **`/config`** — your full HA config directory (automations, scripts, integrations, etc.) — read/write
- **`/share`**, **`/media`**, **`/backup`** — read/write
- **`/addon_configs`** — configs of all add-ons — read/write; **`/addons`** — local add-ons — read only
- **`/ssl`** — SSL certificates — read only
- **Supervisor API** — manage add-ons, restart HA, check logs — via `http://supervisor/` (role `manager`)
- **HA REST API** — query states, call services — via the injected `SUPERVISOR_TOKEN`
- **Host logs** (journald), **disks** (`smartctl`, `lsblk`, `fdisk`, mounting)

Since 1.11.0 the add-on no longer uses the host network: `ip addr` shows the container
network only, not the host's interfaces.

## Example prompts

- "Show me all automations that trigger at sunrise"
- "Create an automation that turns off all lights at midnight"
- "Why is my Zigbee integration showing unavailable?"
- "Add a new input_boolean helper called 'guest_mode'"
- "Restart the Mosquitto add-on"
