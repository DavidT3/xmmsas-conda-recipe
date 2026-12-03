# Running a test

Post-install smoke tests run in CI (`.github/workflows/build-xmmsas.yml`).
Locally, after installing the package:

```bash
conda activate xmmsas-env
# the conda activate.d scripts set SAS_DIR and source sas-setup.sh,
# putting the SAS environment on PATH
sasversion
```

The smoke command (`sasversion`) exercises the full conda activate.d →
sas-setup.sh → SAS binary path; it should print the SAS version and
exit 0.
