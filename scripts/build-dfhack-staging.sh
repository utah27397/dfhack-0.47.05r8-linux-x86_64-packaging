#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

DFHACK_REPO=${DFHACK_REPO:-"$ROOT/upstream/dfhack"}
SCRIPTS_REPO=${SCRIPTS_REPO:-"$ROOT/upstream/dfhack-scripts"}
STONESENSE_REPO=${STONESENSE_REPO:-"$ROOT/upstream/stonesense"}

BUILD_ROOT=${BUILD_ROOT:-"$ROOT/.build/dfhack"}
SOURCE_DIR=${DFHACK_BUILD_SOURCE_DIR:-"$BUILD_ROOT/source"}
BUILD_DIR=${DFHACK_BUILD_DIR:-"$BUILD_ROOT/build"}
INSTALL_ROOT=${DFHACK_INSTALL_ROOT:-"$BUILD_ROOT/install"}
STAGING_DIR=${DFHACK_STAGING_DIR:-"$ROOT/opt/dfhack-0.47.05r8"}

DFHACK_COMMIT=${DFHACK_COMMIT:-c531e4955013b146c121fcb28ee2c3ccb33a719a}
SCRIPTS_COMMIT=${SCRIPTS_COMMIT:-d3cc4b17543d86b2205b3bc675f61e0e4c4387df}
STONESENSE_COMMIT=${STONESENSE_COMMIT:-564651d816cb51d83c7f8e895efc182a8e4102bb}

INTERNAL_SUBMODULES="
depends/clsocket
depends/googletest
depends/jsoncpp-sub
depends/libexpat
depends/libzip
depends/luacov
depends/xlsxio
library/xml
"

require_commit() {
    repo=$1
    expected=$2
    label=$3
    actual=$(git -C "$repo" rev-parse HEAD)
    if [ "$actual" != "$expected" ]; then
        echo "unexpected $label commit: $actual" >&2
        echo "expected $expected" >&2
        exit 2
    fi
}

export_repo() {
    repo=$1
    dest=$2
    mkdir -p "$dest"
    git -C "$repo" archive --format=tar HEAD | tar -C "$dest" -xf -
}

require_commit "$DFHACK_REPO" "$DFHACK_COMMIT" "DFHack"
require_commit "$SCRIPTS_REPO" "$SCRIPTS_COMMIT" "DFHack scripts"
require_commit "$STONESENSE_REPO" "$STONESENSE_COMMIT" "Stonesense"
require_commit "$SCRIPTS_REPO" "$(git -C "$DFHACK_REPO" rev-parse HEAD:scripts)" "DFHack scripts gitlink"
require_commit "$STONESENSE_REPO" "$(git -C "$DFHACK_REPO" rev-parse HEAD:plugins/stonesense)" "Stonesense gitlink"

git -C "$DFHACK_REPO" submodule update --init --recursive -- $INTERNAL_SUBMODULES

rm -rf "$SOURCE_DIR" "$BUILD_DIR" "$INSTALL_ROOT" "$STAGING_DIR"
mkdir -p "$SOURCE_DIR" "$BUILD_DIR" "$INSTALL_ROOT" "$(dirname -- "$STAGING_DIR")"

export_repo "$DFHACK_REPO" "$SOURCE_DIR"

for path in $INTERNAL_SUBMODULES; do
    expected=$(git -C "$DFHACK_REPO" rev-parse "HEAD:$path")
    actual=$(git -C "$DFHACK_REPO/$path" rev-parse HEAD)
    if [ "$actual" != "$expected" ]; then
        echo "unexpected DFHack submodule commit for $path: $actual" >&2
        echo "expected $expected" >&2
        exit 2
    fi
    rm -rf "$SOURCE_DIR/$path"
    export_repo "$DFHACK_REPO/$path" "$SOURCE_DIR/$path"
done

rm -rf "$SOURCE_DIR/scripts" "$SOURCE_DIR/plugins/stonesense"
export_repo "$SCRIPTS_REPO" "$SOURCE_DIR/scripts"
export_repo "$STONESENSE_REPO" "$SOURCE_DIR/plugins/stonesense"

xml_expected=$(git -C "$DFHACK_REPO" rev-parse HEAD:library/xml)
xml_actual=$(git -C "$DFHACK_REPO/library/xml" rev-parse HEAD)
dfhack_abbrev=$(printf '%s' "$DFHACK_COMMIT" | cut -c 1-8)
dfhack_git_description=${DFHACK_GIT_DESCRIPTION:-0.47.05-r8-packaging-4-g$dfhack_abbrev}
{
    printf '#define DFHACK_GIT_DESCRIPTION "%s"\n' "$dfhack_git_description"
    printf '#define DFHACK_GIT_COMMIT "%s"\n' "$DFHACK_COMMIT"
    printf '#define DFHACK_GIT_XML_EXPECTED_COMMIT "%s"\n' "$xml_expected"
    printf '#define DFHACK_GIT_XML_COMMIT "%s"\n' "$xml_actual"
    printf '#define DFHACK_BUILD_ID ""\n'
    if [ "$xml_actual" = "$xml_expected" ]; then
        printf '#define DFHACK_GIT_XML_MATCH\n'
    fi
} > "$SOURCE_DIR/library/include/git-describe.h"

cmake -S "$SOURCE_DIR" -B "$BUILD_DIR" \
    -DCMAKE_BUILD_TYPE="${CMAKE_BUILD_TYPE:-Release}" \
    -DCMAKE_INSTALL_PREFIX=/ \
    -DDFHACK_BUILD_ARCH=64 \
    -DBUILD_DOCS=OFF \
    -DBUILD_ISOWORLD=OFF \
    -DBUILD_STONESENSE=ON \
    -DBUILD_TESTING=OFF \
    -DBUILD_TESTS=OFF

cmake --build "$BUILD_DIR" --parallel "${DFHACK_BUILD_JOBS:-$(nproc)}"
DESTDIR="$INSTALL_ROOT" cmake --install "$BUILD_DIR"

mkdir -p "$STAGING_DIR"
cp -a "$INSTALL_ROOT/." "$STAGING_DIR/"
mkdir -p "$STAGING_DIR/exports"

printf 'Staged DFHack package tree at %s\n' "$STAGING_DIR"
