# Conda package for XMM SAS

This repository contains a Conda recipe for XMM-Newton's SAS (Science Analysis System) software.

The recipe packages SAS pre-built binaries (no source build) from the HEASARC distribution:

- **Linux-64**: Ubuntu 24.04 pre-built tarball (glibc 2.39)
- **macOS-64 / macOS-arm64**: macOS 14.6.1 (Sonoma) x86_64 tarball. There is no Apple Silicon build published by the ESA/XMM-Newton team; the same x86_64 binaries ship in both `osx-64` and `osx-arm64` packages. On Apple Silicon Macs, these run via Rosetta 2 (macOS 14.6.1 notes list this as supported via Rosetta). No ARM64-native build exists.

SAS is distributed alongside HEASoft through the HEASARC channel; the package depends on the `heasoft` package from that channel (no explicit version pin — rattler-build solves it).

## Layout inside the conda prefix

The package installs SAS into `$PREFIX/xmmsas/`:

| Path | Contents |
| ---- | -------- |
| `bin/` | SAS executables (plus `sasversion`) |
| `lib/` | Shared libraries used by the SAS binaries |
| `config/` | Task parameter/info files |
| `doc/` | Task documentation |
| `man/` | SAS man pages |
| `libextra/` | Bundled libraries (gfortran, cfitsio, pgplot, ...) |
| `sas-setup.sh` / `sas-setup.csh` | SAS init scripts (sourced by conda's `activate.d`) |

Conda's `activate.d`/`deactivate.d` scripts point `SAS_DIR` at the installed tree
and source `sas-setup.sh`/`sas-setup.csh`, so `sasversion` and the SAS tasks resolve
after activation. HEASoft must be active first — `sas-setup.sh` requires `$LHEASOFT`,
which the HEASARC `heasoft` package sets via its own activation scripts (the same
convention eSASS uses).

## The bundled `pysas` is removed

The HEASARC tarball ships a stale `lib/python/pysas/` (v1.4.1 in `pysas/version.py`,
inconsistent with the shipped SAS 22.1.0). For this reason the recipe **does not
install it**: `build.sh` removes `$PREFIX/xmmsas/lib/python/pysas` (and stale
`__pycache__`/`.pyc` files) at build time. Instead, install the independent
fork `xmmpysas` (PyPI, `import pysas`), which is backwards compatible and adds
capabilities — the same approach the Fornax image recipe uses. Install it into
your environment alongside the package:

```bash
pip install xmmpysas
```

`sas-setup.sh` still sets `PYTHONPATH` to `$PREFIX/xmmsas/lib/python`; the empty
directory is harmless, and `import pysas` resolves via the Python interpreter's
`site-packages`, where `xmmpysas` lands. The `sasversion` smoke test is not
affected — it is a compiled binary, not the Python stack.

## How to install XMM SAS through Conda

The Conda-packaged version of XMM SAS is hosted on a Conda community channel (https://anaconda.org/channels/davidt3).

To create a minimal new Conda environment (`xmmsas-env`) with XMM SAS installed, you could use the following command:

```bash
conda create -c https://heasarc.gsfc.nasa.gov/FTP/software/conda -c conda-forge -n xmmsas-env davidt3::xmmsas python=3.12
pip install xmmpysas
```

The HEASARC channel is specified as an allowed source of packages (`-c https://heasarc.gsfc.nasa.gov/FTP/software/conda`) because the XMM SAS package will install HEASoft as a dependency. `python=3.12` is only needed for `xmmpysas` and the Python-based SAS tasks.

## Build

We use rattler-build to create this conda package — the build environment can be created by:

```bash
conda create -n rattler-conda-build rattler-build rattler-index
```

A local build is triggered from the `recipe/` directory:

```bash
cd recipe
rattler-build build \
  --recipe recipe.yaml \
  -c https://heasarc.gsfc.nasa.gov/FTP/software/conda/ \
  -c conda-forge \
  --keep-build
```

## Tests

See [tests/README.md](tests/README.md) for how to run a post-install smoke test locally. CI runs the same smoke test (`build-xmmsas.yml`).

## Website monitor

`.github/workflows/webchanges-monitor.yml` watches the ESA SAS download page (`https://www.cosmos.esa.int/web/xmm-newton/sas-download`) weekly and opens an issue on change, mirroring the eSASS4DR1 monitor.
