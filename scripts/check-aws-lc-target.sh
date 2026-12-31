#!/bin/sh
# D-04 pre-build guard: refuse targets without an AWS-LC archive before
# `blood build` links anything. No std.crypto or Unaudited fallback, in any
# profile. The allow-list and error string mirror aws_lc_supported_target /
# aws_lc_target_error in src/templates.blood (GENERATED_SERVER).
set -eu

target=""
while [ $# -gt 0 ]; do
    case "$1" in
        --target)
            target="$2"
            shift 2
            ;;
        *)
            echo "usage: $0 --target <triple>" >&2
            exit 2
            ;;
    esac
done

if [ -z "$target" ]; then
    echo "usage: $0 --target <triple>" >&2
    exit 2
fi

case "$target" in
    x86_64-unknown-linux-gnu | \
    aarch64-unknown-linux-gnu | \
    x86_64-apple-darwin | \
    aarch64-apple-darwin | \
    x86_64-pc-windows-msvc | \
    aarch64-apple-ios | \
    aarch64-apple-ios-sim | \
    aarch64-linux-android)
        exit 0
        ;;
    *)
        echo "kardio: AWS-LC archive unavailable for target ${target}: refusing to build without AWS-LC (no std.crypto or Unaudited fallback)" >&2
        exit 1
        ;;
esac
