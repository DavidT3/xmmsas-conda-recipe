#!/bin/bash
set -e

# ---------------------------------------------------------------------------
# Install XMM SAS (pre-built distribution; no source build).
#
# The HEASARC tarball is an outer .tgz containing nested archives on disk:
#   xmmsas_<release>-common-config.tar.gz  (config/)
#   xmmsas_<release>-common-doc.tar.gz     (doc/)
#   xmmsas_<release>-bin.tar.gz            (bin/, lib/, man/, RELEASE, AKA,
#                                           sas-setup.sh/csh, configure_install,
#                                           README.html)
#   xmmsas_<release>-libextra.tar.gz       (libextra/)
# plus install.sh, the install manifest and sas_python_packages.txt
# (install.sh/installer flow for manual ESA installs — not used here)
#
# We deliberately do NOT run configure_install: it is meant for manual ESA
# installs, requires $SAS_PERL, and rewrites perl shebangs to
# /usr/bin/env perl — which the shipped binaries already use.
# ---------------------------------------------------------------------------

echo ""
echo "================================================================"
echo "STAGE 1: Unpacking the HEASARC distribution"
echo "================================================================"
echo ""

WORK_DIR="$SRC_DIR/_unpack"
rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"

# rattler-build leaves the .tgz source in $SRC_DIR (it does NOT unpack it
# itself). Unpack it into the working directory so the nested archives
# land there.
SOURCE_TGZ="$(find "$SRC_DIR" -maxdepth 1 -name '*.tgz' | head -1)"
if [ -z "$SOURCE_TGZ" ]; then
    echo "Error: no .tgz source found in $SRC_DIR"
    ls -la "$SRC_DIR"
    exit 1
fi
echo "Unpacking source tarball: $SOURCE_TGZ"
tar -xzf "$SOURCE_TGZ" -C "$WORK_DIR"

# rattler-build puts $SRC_DIR on the path; we operate relative to the WORK_DIR
cd "$WORK_DIR"

# The outer tarball contains nested archives (config/doc/bin/libextra).
NESTED=$(find "$WORK_DIR" -type f -name '*.tar.gz')

if [ -z "$NESTED" ]; then
    echo "Error: no nested .tar.gz archives found in $WORK_DIR"
    ls -la "$WORK_DIR"
    exit 1
fi

echo "Nested archives in $WORK_DIR:"
for f in $NESTED; do echo "  $f ($(du -h "$f" | cut -f1))"; done

echo ""
echo "================================================================"
echo "STAGE 2: Extracting nested archives"
echo "================================================================"
echo ""

for f in $NESTED; do
    echo "Extracting $f"
    tar -xzf "$f" -C "$WORK_DIR"
done

# Every nested archive extracts under a single "xmmsas_<release>" root dir.
SAS_PARENT_DIR=$(find "$WORK_DIR" -maxdepth 2 -type d -name 'xmmsas_*' ! -path '*/.*' | head -1)
if [ -z "$SAS_PARENT_DIR" ]; then
    echo "Error: no xmmsas_* directory produced by nested extraction"
    ls -la "$WORK_DIR"
    exit 1
fi

echo "SAS tree location: $SAS_PARENT_DIR"
echo "  ($(du -sh "$SAS_PARENT_DIR" | cut -f1) extracted)"

echo ""
echo "================================================================"
echo "STAGE 3: Installing into \$PREFIX/xmmsas/"
echo "================================================================"
echo ""

mkdir -p "$PREFIX/xmmsas"
cp -R "$SAS_PARENT_DIR/." "$PREFIX/xmmsas/"

echo "Installed SAS tree into $PREFIX/xmmsas:"
ls -la "$PREFIX/xmmsas"

# ---------------------------------------------------------------------------
# STAGE 3.5: Cleanup
#
# Two reasons:
#  1. The bundled lib/python/pysas is stale (v1.4.1 in pysas/version.py,
#     inconsistent with the shipped SAS 22.1.0). We do NOT ship it; use
#     xmmpysas (https://pypi.org/project/xmmpysas/) via pip instead.
#  2. Clean up junk shipped in the tarball (broken .pyc/__pycache__, swap
#     files, .old backups, .bak/.tmp files) — it should not be installed.
# ---------------------------------------------------------------------------

PYTHON_PYSAS_DIR="$PREFIX/xmmsas/lib/python/pysas"
if [ -d "$PYTHON_PYSAS_DIR" ]; then
    echo "Removing bundled lib/python/pysas (use xmmpysas via pip instead): $PYTHON_PYSAS_DIR"
    rm -rf "$PYTHON_PYSAS_DIR"
fi

echo "Removing stale pyc/pycache files:"
find "$PREFIX/xmmsas" -type d -name '__pycache__' -exec rm -rf {} + 2>/dev/null
find "$PREFIX/xmmsas" -type f -name '*.pyc' -delete 2>/dev/null

echo "Removing swap/backup/temp files:"
find "$PREFIX/xmmsas" -type f -name '*.swp' -delete 2>/dev/null
find "$PREFIX/xmmsas" -type f -name '*.old' -delete 2>/dev/null
find "$PREFIX/xmmsas" -type f -name '*.bak' -delete 2>/dev/null
find "$PREFIX/xmmsas" -type f -name '*.tmp' -delete 2>/dev/null

# sas_python_packages.txt is stale (it predates the xmmpysas switch and the
# ESA page lists separate requirements) — remove the bundled copy.
SAS_PY_PKG_TXT="$PREFIX/xmmsas/sas_python_packages.txt"
if [ -f "$SAS_PY_PKG_TXT" ]; then
    echo "Removing stale $SAS_PY_PKG_TXT"
    rm -f "$SAS_PY_PKG_TXT"
fi

echo ""
echo "================================================================"
echo "STAGE 4: Conda activation scripts"
echo "================================================================"
echo ""

mkdir -p "$PREFIX/etc/conda/activate.d"
mkdir -p "$PREFIX/etc/conda/deactivate.d"

# Bash/Zsh: source the SAS init script (SAS_DIR must be set first)
cat << 'EOF' > "$PREFIX/etc/conda/activate.d/post_heasoft_xmmsas_activate.sh"
#!/bin/bash

# Point to the installed SAS tree
export SAS_DIR="$CONDA_PREFIX/xmmsas"

# Ensure SAS_PATH is NOT inherited from a pre-existing SAS installation.
# sas-setup.sh only defaults SAS_PATH to SAS_DIR when unset — but a system
# SAS (e.g. in ~/.zshrc) would leak its paths into our PATH/LIBRARY_PATH.
# We deliberately unset it so the init script sets it to $SAS_DIR instead.
unset SAS_PATH

# Source the SAS init script (handles PATH, LIBRARY_PATH, LD_LIBRARY_PATH /
# DYLD_LIBRARY_PATH, PERL5LIB, PYTHONPATH, PGPLOT_FONT, ...).
# It requires LHEASOFT to be set - provided by the HEASARC heasoft package
# via its own activate.d scripts (this script sorts after theirs).
source "$SAS_DIR/sas-setup.sh"

echo "Activating XMM SAS in $SAS_DIR"
EOF

# Csh: same flow, via sas-setup.csh
cat << 'EOF' > "$PREFIX/etc/conda/activate.d/post_heasoft_xmmsas_activate.csh"
#!/bin/csh

# Point to the installed SAS tree
setenv SAS_DIR $CONDA_PREFIX/xmmsas

# Ensure SAS_PATH is NOT inherited from a pre-existing SAS installation.
unsetenv SAS_PATH

# Source the SAS C-shell init script
source $SAS_DIR/sas-setup.csh

echo "Activating XMM SAS in $SAS_DIR"
EOF

# Deactivation: unset the variables SAS sets that we own
cat << 'EOF' > "$PREFIX/etc/conda/deactivate.d/xmmsas_deactivate.sh"
#!/bin/bash
unset SAS_DIR SAS_PATH SAS_IMAGEVIEWER SAS_BROWSER PGPLOT_FONT SAS_VERBOSITY SAS_SUPPRESS_WARNING
EOF

echo ""
echo "================================================================"
echo "XMM SAS packaging complete"
echo "================================================================"
