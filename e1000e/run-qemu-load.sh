#!/bin/sh
set -eu

source_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
repo=$(CDPATH='' cd -- "$source_dir/.." && pwd)
root=${ASTIA_KERNEL_SOURCE_DIR:-$repo/../astiakrn}
build=${E1000E_QEMU_BUILD:-$repo/build-qemu-e1000e}
case "$build" in
    /*) ;;
    *) build=$root/$build ;;
esac
artifact_build=${ASTIA_TEST_BUILD:-$build}
case "$artifact_build" in
    /*) ;;
    *) artifact_build=$root/$artifact_build ;;
esac
artifacts=${ASTIA_TEST_ARTIFACTS:-$build}
case "$artifacts" in
    /*) ;;
    *) artifacts=$root/$artifacts ;;
esac
. "$root/modules/kernel-image.sh"
log=${E1000E_LOG:-${TMPDIR:-/tmp}/astia-e1000e-load.log}
qemu=${QEMU:-qemu-system-x86_64}
timeout_seconds=${E1000E_TIMEOUT:-30}
staging=${artifacts}/e1000e-initrd
initrd=${artifacts}/e1000e-initrd.cpio

if [ -z "${ASTIA_TEST_BUILD:-}" ]; then
    cmake -S "$root" -B "$build" -DARCH=x86_64 -DPLATFORM=virt -DBOOT=virt \
        -DASTIA_EXTERNAL_MODULE_REPOS="$repo" \
        -DASTIA_RUNTIME_SKIP_LIFECYCLE=ON
    cmake --build "$build" --target astiakrn_runtime e1000e_module
    kernel=$(astia_kernel_image "$build" astiakrn_runtime)
else
    cmake --build "$artifact_build" --target astiakrn_module_runtime e1000e_module
    kernel=$(astia_kernel_image "$artifact_build" astiakrn_module_runtime)
fi
rm -rf "$staging"
mkdir -p "$staging"
mkdir -p "$staging/mod" "$staging/tmp" "$staging/dev"
module=$(find "$artifact_build/modules/e1000e" -name "e1000e.km" -print -quit)
test -n "$module"
cp "$module" "$staging/mod/e1000e.km"
(cd "$staging" && find mod tmp dev -print | cpio -o -H newc > "$initrd")

set +e
timeout "$timeout_seconds" "$qemu" \
    -machine q35 -m 128M -kernel "$kernel" \
    -initrd "$initrd" -device e1000e,netdev=ethtest \
    -netdev user,id=ethtest -serial "file:$log" -display none -monitor none \
    -device isa-debug-exit -no-reboot
status=$?
set -e

cat "$log"
test "$status" -eq 1
sh "$root/modules/assert-module-load.sh" "$log" mod/e1000e.km
grep -qF 'e1000e: probe ok' "$log"
grep -qF 'e1000e: selftest ok' "$log"
