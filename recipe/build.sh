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

cd "$SRC_DIR"

# rattler-build extracts the outer tarball into $SRC_DIR, leaving the nested
# archives under $SRC_DIR (alongside install.sh, the install manifest and
# sas_python_packages.txt). Find any nested .tar.gz regardless of where it lands.
NESTED=$(find "$SRC_DIR" -type f -name '*.tar.gz')

if [ -z "$NESTED" ]; then
    echo "Error: no nested .tar.gz archives found in $SRC_DIR"
    echo "Dumping $SRC_DIR contents for inspection:"
    ls -la "$SRC_DIR"
    exit 1
fi

echo "Nested archives in $SRC_DIR:"
for f in $NESTED; do echo "  $f ($(du -h "$f" | cut -f1))"; done

echo ""
echo "================================================================"
echo "STAGE 2: Extracting nested archives"
echo "================================================================"
echo ""

for f in $NESTED; do
    echo "Extracting $f"
    tar -xzf "$f" -C "$SRC_DIR"
done

# Every nested archive extracts under a single "xmmsas_<release>" root dir.
SAS_PARENT_DIR=$(find "$SRC_DIR" -maxdepth 2 -type d -name 'xmmsas_*' ! -path '*/\.*' | head -1)
if [ -z "$SAS_PARENT_DIR" ]; then
    echo "Error: no xmmsas_* directory produced by nested extraction"
    ls -la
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
