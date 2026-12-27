# Contributing

Issues and pull requests are welcome. Please:

- Keep claims tied to committed evidence: any number added to the README
  must be reproducible from a file in this repository or from
  `scripts/run_amr_pipeline.sh` output.
- Run `python -m pytest tests/ -q` and `bash -n scripts/run_amr_pipeline.sh`
  before opening a pull request (CI runs the same checks).
- Record tool and AMRFinderPlus database versions for any new result table.
