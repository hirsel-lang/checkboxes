# One Million Checkboxes

[Play online](https://checkboxes.hirsel.ai/). Click a box, or move with the
arrow keys and press Space, to toggle it. Open another tab to watch the shared
board change live. Click the overview or enter a number in “Jump to checkbox”
to move anywhere on the board.

## Run locally

Use an installed Hirsel toolchain built from the revision in `HIRSEL-PIN`.
Its archives supply `std@1`, `store@1` and `runner@1`. The workspace includes
the checkbox rules and decimal parsing packages.

```sh
hirsel sdk ts . --locked --output web/sdk
hirsel run . --locked
```

Open `http://127.0.0.1:7700/`. The program serves `web/` through its directory
grant and keeps its Store in `data/`. Regenerate `web/sdk` when the program's
exported types or entries change.

The `main.toggle` argument uses the same checked `Bit` type as the local
compute SDK. Its wire value is a u32. `main.parse_decimal` and the local
compute SDK share the unsigned decimal parser. To generate the local
validator bindings and WebAssembly module:

```sh
hirsel sdk ts rules --locked --target wasm32-unknown-unknown \
  --entry hirsel.ai/checkbox_rules@1/rules/validate_bit --output dist/rules
```

## Deploy on Fly

Build `//:hirsel-toolchain-host` in a Hirsel checkout at `HIRSEL-PIN` using
`python3 tools/buck2/prepare.py` and
`.buck2/bin/buck2 build --show-output //:hirsel-toolchain-host`. Pass the
checkout and the resulting toolchain directory to the image build:

```sh
sh build.sh /path/to/hirsel /path/to/hirsel-toolchain-host hirsel-checkboxes:local
fly deploy --config fly.toml --image hirsel-checkboxes:local \
  --local-only --ha=false --no-public-ips --yes
```

One Machine in Frankfurt owns the board. Fly terminates TLS and forwards HTTP
and WebSocket connections to the native checkbox executable on port 8080.
Keep one encrypted `checkbox_store` volume attached at `/app/data` across
restarts and releases. The executable reopens the Store for the active release
identity. A release that changes that identity needs a [Runner activation](https://github.com/hirsel-lang/hirsel/blob/d20d0821ddd3c749361a747cdae24ce33b983ef3/core/programs/runner/RUNNER-SPEC.md).

For a new installation, create the app in the personal organization and an
encrypted 1 GB volume named `checkbox_store` in `fra`. Allocate public IPv4
and IPv6, add the Fly certificate for `checkboxes.hirsel.ai`, and point
unproxied Cloudflare A and AAAA records at those addresses.
