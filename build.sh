#!/usr/bin/env bash
# Build GKI 6.6.118 for the selected dew firmware profile.
set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }
need() { command -v "$1" >/dev/null || die "missing command: $1"; }
usage() {
    echo "Usage: PROFILE=hyperos4|hyperos3 [WORKSPACE=path] [OUTPUT=path] $0 {prepare|build|package|all}"
    echo "Omitting PROFILE selects the legacy hyperos3 build."
}

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROFILE="${PROFILE:-hyperos3}"
AK3_REV=020dfeccf9d7e962a48400fc94d3e451df92eead

case "$PROFILE" in
    hyperos4)
        RELEASE_ID=dew-bakasu-hyperos4-20261221
        BUILD_DIR=dew-6.6.118-hyperos4
        AK3_DIR=AnyKernel3
        INSTALLER="$ROOT/packaging/anykernel.sh"
        FRAGMENT=arch/arm64/configs/stock-bakasu.config
        COMMON_REV=c4127a25dcf3c8923daffa62632816f6acf0e135
        KSU_REV=5a0e8dd6cbfe62690d8060a3c3e98d35fe686eac
        EXPECTED_RELEASE=6.6.118-android15-8-gc4127a25dcf3-ab15863337-4k
        ZIP_NAME=BakaSU-dew-GKI6.6.118-HyperOS4-SUSFS2.4.0-AnyKernel3-local.zip
        ;;
    hyperos3)
        RELEASE_ID=dew-bakasu-20261010
        BUILD_DIR=dew-6.6.118
        AK3_DIR=AnyKernel3-dew
        INSTALLER="$ROOT/packaging/anykernel-hyperos3.sh"
        FRAGMENT=arch/arm64/configs/ksu.fragment
        COMMON_REV=3b2ca55a1d9636b971b6110ec760604f12a36af0
        KSU_REV=5b76b884c75f729a220bb317aa4a4fc78f0e0e9c
        EXPECTED_RELEASE=6.6.118-android15-8-ge56cf6b09cca-ab15511674-4k
        ZIP_NAME=BakaSU-dew-GKI6.6.118-SUSFS-AnyKernel3-local.zip
        ;;
    *) die "unknown PROFILE '$PROFILE'; choose hyperos4 or hyperos3" ;;
esac

RELEASE="$ROOT/releases/$RELEASE_ID"
WORKSPACE="${WORKSPACE:-$ROOT/.build/$BUILD_DIR/workspace}"
OUTPUT="${OUTPUT:-$ROOT/.build/$BUILD_DIR/output}"
KSU="$WORKSPACE/KernelSU"
COMMON="$WORKSPACE/common"
AK3="$WORKSPACE/$AK3_DIR"

require_rev() {
    local actual
    actual="$(git -C "$1" rev-parse HEAD 2>/dev/null)" || die "not a Git checkout: $1"
    [[ "$actual" == "$2" ]] || die "$1 is at $actual; expected $2. Use a clean workspace."
}
apply_recorded_patch() {
    local dir="$1" patch="$2"
    if git -C "$dir" apply --reverse --check --whitespace=nowarn "$patch" 2>/dev/null; then
        echo "Already applied: $patch"
    else
        git -C "$dir" apply --check --whitespace=nowarn "$patch" || die "patch does not match pinned source: $patch"
        git -C "$dir" apply --whitespace=nowarn "$patch"
    fi
}

check_image() {
    local img="$1"
    [[ -s "$img" ]] || die "missing Image at $img; build first or set KERNEL_IMAGE for package"
    strings "$img" | grep -F "Linux version $EXPECTED_RELEASE " >/dev/null \
        || die "Image kernel release does not match $PROFILE ($EXPECTED_RELEASE)"
}

prepare() {
    need git; need tar
    [[ -f "$RELEASE/common.patch" ]] || die "release patches missing from $RELEASE"
    mkdir -p "$WORKSPACE" "$OUTPUT"
    if [[ ! -f "$WORKSPACE/.repo/manifest.xml" || ! -e "$COMMON/.git" || ! -x "$WORKSPACE/tools/bazel" ]]; then
        local repo_bin="${REPO_BIN:-$(command -v repo || true)}"
        [[ -n "$repo_bin" ]] || die "install Google's repo tool or set REPO_BIN"
        (
            cd "$WORKSPACE"
            if [[ ! -f .repo/manifest.xml ]]; then
                if [[ "$PROFILE" == hyperos4 ]]; then
                    "$repo_bin" init -u https://github.com/0xra0/Dew_Kernel.git \
                        -b refs/tags/v6.6.118-hyperos4-20261221 \
                        -m "releases/$RELEASE_ID/aosp-manifest.xml" --no-use-superproject
                else
                    "$repo_bin" init -u https://android.googlesource.com/kernel/manifest -b common-android15-6.6-2026-01
                fi
            fi
            "$repo_bin" sync -c -j"${JOBS:-4}" --no-tags --fail-fast
        )
    fi
    [[ -e "$COMMON/.git" ]] || die "common source missing after repo sync"
    if [[ "$(git -C "$COMMON" rev-parse HEAD)" != "$COMMON_REV" ]]; then
        git -C "$COMMON" diff HEAD --quiet || die "common source has local edits; use a clean workspace"
        git -C "$COMMON" checkout --detach "$COMMON_REV" || die "pinned common commit is unavailable; fetch its AOSP branch"
    fi
    require_rev "$COMMON" "$COMMON_REV"
    if [[ ! -d "$KSU/.git" ]]; then
        git clone https://github.com/Baka-SU/BakaSU.git "$KSU"
        git -C "$KSU" checkout --detach "$KSU_REV"
    fi
    require_rev "$KSU" "$KSU_REV"
    if [[ "$PROFILE" == hyperos3 ]]; then
        apply_recorded_patch "$KSU" "$RELEASE/KernelSU.patch"
    fi
    apply_recorded_patch "$COMMON" "$RELEASE/common.patch"
    # Archive contains the fragment, SUSFS/LZ4K source, and drivers/kernelsu symlink.
    tar -xzf "$RELEASE/common-added-files.tar.gz" -C "$COMMON"
    [[ "$(readlink "$COMMON/drivers/kernelsu")" == ../../KernelSU/kernel ]] || die "KernelSU source link is wrong"
    [[ -f "$COMMON/$FRAGMENT" ]] || die "Kleaf fragment $FRAGMENT missing"
    if [[ ! -d "$AK3/.git" ]]; then
        git clone https://github.com/osm0sis/AnyKernel3.git "$AK3"
        git -C "$AK3" checkout --detach "$AK3_REV"
    fi
    require_rev "$AK3" "$AK3_REV"
    echo "Pinned $PROFILE source and release patches are ready at $WORKSPACE"
}

build() {
    need strings; need tee
    prepare
    [[ -x "$WORKSPACE/tools/bazel" ]] || die "Kleaf tools/bazel missing; repo sync may be incomplete"
    (cd "$WORKSPACE" && PATH="$PWD/.repo/repo:$PATH" tools/bazel build \
        --config=fast --config=stamp --lto=thin \
        "--defconfig_fragment=//common:$FRAGMENT" \
        //common:kernel_aarch64_dist) 2>&1 | tee "$OUTPUT/build.log"
    local img="$WORKSPACE/bazel-bin/common/kernel_aarch64/Image"
    check_image "$img"
    echo "Built $img"
}

package() (
    need git; need tar; need strings; need zip; need unzip; need sha256sum
    local img="${KERNEL_IMAGE:-$WORKSPACE/bazel-bin/common/kernel_aarch64/Image}"
    check_image "$img"
    require_rev "$AK3" "$AK3_REV"
    mkdir -p "$OUTPUT"
    local stage
    stage="$(mktemp -d "$(cd "$OUTPUT" && pwd)/.package.XXXXXX")"
    trap 'rm -r -- "$stage"' EXIT
    mkdir "$stage/payload"
    git -C "$AK3" archive "$AK3_REV" | tar -xf - -C "$stage/payload"
    cp "$INSTALLER" "$stage/payload/anykernel.sh"
    cp "$img" "$stage/payload/Image"
    (cd "$stage/payload" && zip -qr9 "$stage/$ZIP_NAME" . -x 'README.md' '.github/*')
    unzip -tq "$stage/$ZIP_NAME" >/dev/null
    local zipfile="$OUTPUT/$ZIP_NAME"
    mv -- "$stage/$ZIP_NAME" "$zipfile"
    sha256sum "$zipfile"
    echo "Built $zipfile; verify on dew before flashing. It is not the tested release binary."
)

case "${1:-}" in
    prepare) prepare ;;
    build) build ;;
    package) package ;;
    all) build; package ;;
    -h|--help) usage ;;
    *) usage >&2; exit 2 ;;
esac
