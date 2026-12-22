#!/bin/bash
# Build the T1Bridge programs from vendor/t1bridge, offline, with the Rust
# libraries in sources/cargo. Run as your normal user.
set -euo pipefail
HERE=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
cd "$HERE/vendor/t1bridge"
export CARGO_BUILD_JOBS=${CARGO_BUILD_JOBS:-4}
c() {
	cargo --offline --config 'source.crates-io.replace-with="bundled"' \
		--config "source.bundled.directory=\"$HERE/sources/cargo\"" build --locked --release "$@"
}
c -p t1-touchbar-hw --bin t1-touchbar-hw --features service
c -p t1-touchbar --bin t1-touchbar
c -p t1-daemons --bin t1-xart-storage
c -p t1-daemons --bin t1-ncm-ready
c -p t1-daemons --bin t1-touchid
c -p t1-daemons --bin t1-keybag-relay --features keybag-relay-service
c -p t1-daemons --bin t1-touchid-auth --features auth-broker-service
c -p t1-import --bin t1bridge
