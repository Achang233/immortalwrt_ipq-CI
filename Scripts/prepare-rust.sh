#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY

set -euo pipefail

report="$GITHUB_WORKSPACE/build-reports/rust-toolchain.txt"
mkdir -p "$(dirname "$report")"

# owrt provides a native, hash-checked prebuilt mode with its own cross libstd.
if [[ -f tools/rust/Makefile ]]; then
    grep -Fxq 'CONFIG_USE_RUST_PREBUILT=y' .config
    echo 'Rust: native OpenWrt prebuilt toolchain' | tee "$report"
    exit 0
fi

recipe=feeds/packages/lang/rust/Makefile
version=$(sed -nE 's/^PKG_VERSION:=[[:blank:]]*([0-9]+\.[0-9]+\.[0-9]+)$/\1/p' "$recipe")
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
target=$(make --no-print-directory -s -f - TOPDIR="$PWD" ci-rust-target <<'MAKE'
include $(TOPDIR)/rules.mk
include $(TOPDIR)/feeds/packages/lang/rust/rust-values.mk
.PHONY: ci-rust-target
ci-rust-target:
	@printf '%s\n' '$(RUSTC_TARGET_ARCH)'
MAKE
)
[[ "$target" == aarch64-unknown-linux-musl ]]
printf 'Rust: feed %s, target %s\n' "$version" "$target" | tee "$report"

rustup toolchain install "$version" --profile minimal --target "$target" --component rust-src --component llvm-tools
sysroot=$(rustup run "$version" rustc --print sysroot)
test -d "$sysroot/lib/rustlib/$target/lib"
for tool in cargo rustc rustdoc; do
    test -x "$sysroot/bin/$tool"
done

# Adapt only the host build. The feed still supplies the package definition,
# target/linker flags, and dependency detection.
host_build='$(eval $(call HostBuild))'
test "$(grep -Fxc "$host_build" "$recipe")" -eq 1
printf 'CI_RUST_ROOT:=%s\n' "$sysroot" > "${recipe%/*}/ci-prebuilt.mk"
cat "$(dirname "$0")/rust-prebuilt.mk" >> "${recipe%/*}/ci-prebuilt.mk"
sed -i '/^$(eval $(call HostBuild))$/i include ./ci-prebuilt.mk' "$recipe"
"$sysroot/bin/rustc" --version --verbose | tee -a "$report"
