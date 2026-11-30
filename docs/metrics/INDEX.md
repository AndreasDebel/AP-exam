# docs/metrics

Load tests and metrics for the exam (issue #30). How to start everything and run a test: `LoadTest-k6/README.md`.

| File / folder         | Contents                                                                                |
|-----------------------|-----------------------------------------------------------------------------------------|
| `test-description.md` | Agreed load-test design: scenarios, limits, load profile, metric source, setup, runs    |
| `test-scenarios.svg`  | The scenario table; blanks are filled in with the limits once the tests have run        |
| `results.md`          | Raw numbers only: one table per run, one row per load step                              |
| `other-results/`      | Same tables for runs outside the scenarios (probes, setup checks); a file per scenario  |
| `error-sources.md`    | Problems met while setting up the tests, and what we do about each                      |
| `other-images/`       | Grafana screenshots for the runs in `other-results/`                                    |
| `images/`             | Grafana screenshots, one subfolder per scenario 1-8 (Prometheus data is lost with it)   |
