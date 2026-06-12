# MikroTik Monitor

A native macOS menu bar app showing live statistics from a MikroTik router
(RouterOS 7.x) via its REST API.

- **Menu bar**: live download/upload throughput of the busiest (or a pinned)
  interface, with a popover showing CPU, memory, temperature, and per-interface
  rates.
- **Dashboard window**: rolling traffic charts (Swift Charts), system health
  cards, and a live table of all interfaces.

Built with SwiftUI. No Xcode required — builds with the Swift toolchain from
the Command Line Tools.

## Requirements

- macOS 14 or later
- A MikroTik router running RouterOS **7.1+** with the REST API enabled:
  in WinBox/WebFig go to **IP → Services** and enable `www-ssl` (or `www`).

## Build & run

```sh
./build.sh
open "build/MikroTik Monitor.app"
```

Then click the menu bar icon → **Settings…**, enter the router address and
login, and you're done. Settings apply when the window closes; use
**Test Connection** to verify credentials.

## How it works

The app polls `GET /rest/interface` every second and derives bit rates from
the `rx-byte`/`tx-byte` counter deltas, plus `GET /rest/system/resource` and
`GET /rest/system/health` every three seconds. HTTP Basic auth; self-signed
HTTPS certificates are accepted only when the corresponding toggle is enabled,
and only for the configured host.

The router password is stored in a user-only-readable file under
`~/Library/Application Support/MikroTik Monitor/` (the Keychain is unusable
here because ad-hoc code signatures change on every rebuild, invalidating the
item ACL).

## License

MIT
