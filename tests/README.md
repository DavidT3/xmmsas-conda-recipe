# Running a test

Post-install smoke tests run in CI (`.github/workflows/build-xmmsas.yml`).
Locally, after installing the package:

```bash
conda activate xmmsas-env
# source the package activation scripts are automatic via conda's activate.d
# run one of the SAS tools, e.g.:
#   xmmsas --version
```

The exact smoke command is pending inspection of the SAS tarball contents
(which binary/init script is exported) — update this file once the recipe
is validated.
