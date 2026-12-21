# One Million Checkboxes

[Play online](https://checkboxes.hirsel.ai/). Click a box, or move with the
arrow keys and press Space, to toggle it. Open another tab to watch the shared
board change live. Click the overview or enter a number in “Jump to checkbox”
to move anywhere on the board.

## Run locally

Use an installed Hirsel toolchain built from the revision in `HIRSEL-PIN`.
Its archives supply `std@1`, `store@1` and `runner@1`. The workspace includes
the checkbox rules (`rules/`) and decimal parsing (`numbers/`) packages.

```sh
hirsel sdk ts . --locked --output web/sdk/board
hirsel run . --locked -- --origin http://127.0.0.1:7700
```

Open `http://127.0.0.1:7700/`. The single native Hirsel executable serves `web/`
and the generated `/sdk/` modules through the Place's `hirsel.ai/assets@1`
HTTP responder (`ReadOnlyDir("web")`, no Node/npm runtime required) and keeps
its durable Store in `data/`. Regenerate `web/sdk/board` whenever `main.hirsel`
changes its exported surface.

## Check and test

```sh
hirsel check . --frozen --package-store STORE
hirsel test . --all --frozen --package-store STORE \
  --grant Dir --grant Clock --grant Random --grant Telemetry --grant Tasks
```

`STORE` is a package store that holds the locked `hirsel.ai/assets@1` revision; CI builds
one with the shared `hirsel-package-store` action.

The `main.toggle` argument uses the same checked `Bit` type as the local
compute SDK (`hirsel.ai/checkbox_rules@1/rules/Bit`). Its wire value is a `u32`.
`main.parse_decimal` and the local compute SDK share the unsigned decimal parser
(`hirsel.ai/wasm_numbers@1/numbers/parse_decimal`). To generate the local
validator bindings and WebAssembly module:

```sh
hirsel sdk ts rules --locked --target wasm32-unknown-unknown \
  --entry hirsel.ai/checkbox_rules@1/rules/validate_bit --output dist/rules
```

## Deploy on Fly

Build `//:hirsel-toolchain` in a Hirsel checkout at `HIRSEL-PIN`, stamped with
that commit, then pass the resulting toolchain directory to the image build.
`build.sh` refuses a toolchain whose `hirsel-build.json` names another commit.

```sh
python3 tools/buck2/prepare.py
.buck2/bin/buck2 build --show-output -c "hirsel.commit=$(cat /path/to/checkboxes/HIRSEL-PIN)" //:hirsel-toolchain
sh /path/to/checkboxes/build.sh /path/to/hirsel-toolchain hirsel-checkboxes:local [ARTIFACT_DIR]
fly deploy --config fly.toml --image hirsel-checkboxes:local \
  --local-only --ha=false --no-public-ips --yes
```

The image holds the release-optimized executable (`hirsel build --release`)
and the prebuilt `web/` tree with its SDK. Nothing is built when the Machine
starts. With `ARTIFACT_DIR`, `build.sh` also copies the image's `checkbox`
executable and `web/` tree into that new directory, for hosts that run the
executable outside a container.

One Machine in Frankfurt owns the board. Fly terminates TLS and forwards HTTP
and WebSocket connections to the native checkbox executable on port 8080.
Keep one encrypted `checkbox_store` volume attached at `/app/data` across
restarts and releases. The executable reopens the Store for the active release
identity. A release that changes that identity needs a [Runner activation](https://github.com/hirsel-lang/hirsel/blob/1827038d7c83038a4d8fb3879efccf4d62fb4b79/core/programs/runner/RUNNER-SPEC.md).
The first start on an empty `/app/data` creates the Store and must not name an
activation. After that, set `CHECKBOX_ACTIVATION=1` on the Machine
(`fly machine update MACHINE_ID --env CHECKBOX_ACTIVATION=1 --yes`) so every
later start passes `--hirsel-activation=1` and an image for another release is
refused instead of opening the board.

For a new installation, create the app in the personal organization and an
encrypted 1 GB volume named `checkbox_store` in `fra`. Allocate public IPv4
and IPv6, add the Fly certificate for `checkboxes.hirsel.ai`, and point
unproxied Cloudflare A and AAAA records at those addresses.
