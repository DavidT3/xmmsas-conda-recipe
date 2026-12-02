#!/bin/bash
set -e

# ---------------------------------------------------------------------------
# Install XMM SAS (pre-built distribution; no source build).
#
# The HEASARC tarball is an outer .tgz containing nested archives (common
# config/docs, plus platform payloads). This script unpacks them so the
# layout can be inspected, then stops -- the exact STAGE 3 install step is
# pending inspection of the nested layout.
#
# TODO(pending inspect): STAGE 3/4 are intentionally not implemented yet.
# ---------------------------------------------------------------------------

echo ""
echo "================================================================"
echo "STAGE 1: Unpacking the HEASARC distribution"
echo "================================================================"
echo ""

# Find the source tarball anywhere in $SRC_DIR
SOURCE_TGZ="$(find "$SRC_DIR" -maxdepth 3 -name '*.tgz' | head -1)"
if [ -z "$SOURCE_TGZ" ]; then
    echo "Error: no .tgz source found in $SRC_DIR"
    exit 1
fi
echo "Using source tarball: $SOURCE_TGZ"

# Create a working extraction directory
WORK_DIR="$SRC_DIR/_unpack"
rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"

cd "$WORK_DIR"
tar -xzf "$SOURCE_TGZ"
echo "Outer tarball contents:"
find . | head -50

# ---------------------------------------------------------------------------
# STAGE 2: Extract nested archives
# ---------------------------------------------------------------------------

echo ""
echo "================================================================"
echo "STAGE 2: Extracting the nested payload archives"
echo "================================================================"
echo ""

# Extract each nested .tar.gz in place; report what we found
find . -name '*.tar.gz' ! -path './_unpack/*' | while read -r f; do
    echo "Extracting nested archive: $f ($(du -h "$f" | cut -f1))"
    tar -xzf "$f" -C "$(dirname "$f")" || echo "  WARNING: failed to extract $f"
done

echo ""
echo "Extracted tree (top 100 entries):"
find . | head -100

# ---------------------------------------------------------------------------
# STAGE 3: Install into the conda prefix -- NOT YET IMPLEMENTED
# ---------------------------------------------------------------------------

echo ""
echo "================================================================"
echo "STAGE 3: Installing into \$PREFIX/xmmsas/ -- NOT YET IMPLEMENTED"
echo "================================================================"
echo ""
echo "Refusing to install: the exact nested-archive layout (which archive"
echo "carries the platform binaries, where the SAS root lands inside the"
echo "extracted tree) has not been inspected yet."
echo ""
echo "Inspect the printed tree above, then implement STAGE 3 to copy ONLY"
echo "the SAS root into \$PREFIX/xmmsas/ and create the activate.d scripts."
echo ""

exit 1
