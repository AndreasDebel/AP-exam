# Other results: Scenario 10, Realistic mix

Raw numbers only, for runs that are not one of the scenario runs in `../results.md`: probes to find a sensible `START`/`STEP`, checks of the setup, and anything else tried along the way. No interpretation here, and these numbers do not go into `test-scenarios.svg`.

- **Machine:** Intel Core i3-12100F (4 cores, 8 threads), 32 GB RAM, Windows 11. Minikube started with `--cpus=6 --memory=6000`.

Scenario 10 is the whole architecture under a mixed load: 90 % reads (`GET /sections/{id}`) and 10 % buys (`POST /sections/{id}/buy`) in the same step, 40 sections of 1000 places (40,000 in all), 5 of them 3 times as popular. Each step is its own k6 run, and the places are reset before every step (`LoadTest-k6/run-mixed.sh`). Reads and buys are two k6 scenarios per step (`rate_<step>_reads`, `rate_<step>_buys`), each with its own VUs, so each gets its own line in the table below.

## M1. Coarse run (mixed, 1000-8000)

- **Purpose:** find roughly where the read limit and the buy limit are, before any fine run.
- **Date:** 2026-11-30, 13:04:14-13:17:28
- **Setup:** 3 API (`replicas: 3`), 2 Postgres (`b`'s `Host` = `postgres-b-0.postgres-b`), Redis on (`CacheEnabled` = `"true"`, 2 s TTL). Sections 101-140 with `capacity` = 1000, set by `run-mixed.sh` before each step (`schema.yaml` still creates them with 1,000,000).
- **Load:** per step, reads at 90 % of the rate with `preAllocatedVUs: 20`, `maxVUs: 1000`; buys at 10 % with `preAllocatedVUs: 30`, `maxVUs: 30`. Sections picked at random from a list where 101, 102, 103 (database a) and 121, 122 (database b) appear 3 times: those 5 get 30 % of the requests.
- **Command:** `bash LoadTest-k6/run-mixed.sh http://127.0.0.1:52182 <log folder> 1000 2000 3000 4000 5000 6000 7000 8000`. One unmeasured warm-up minute at 1000 first, then before every step: reset both databases (`UPDATE section SET capacity=1000, sold=0 ...`, `VACUUM FULL section`) and a 30 s pause.
- **Step size:** 1000 req/s (total, reads + buys)
- **Grafana time ranges (each step 1 minute from its start):** 1000 13:05:45, 2000 13:07:16, 3000 13:08:47, 4000 13:10:18, 5000 13:11:54, 6000 13:13:25, 7000 13:14:56, 8000 13:16:27.
- **Notes:**
  - Dropped: k6's `dropped_iterations` for the scenario. Got through: answered requests of that type per second (k6's request count / 60), 409 included.
  - Sold out: buys answered 409 (k6's `refusals`), because the section had no places left. 0 up to 2000.
  - k6 warned `Insufficient VUs, reached 30 active VUs` for buys in the warm-up and in every step from 3000.
  - Errors: 0 in every step, except 76 reads at 8000 (0.01 %), all `connection refused` on the tunnel port at 13:16:36.
  - p95 never over 200 ms for reads or buys (highest 65.25 and 87.07 at 8000).
  - Whole step, all requests (k6's `http_reqs`): 998, 1990, 2988, 3974, 4968, 5939, 6859, 7719 req/s.
  - CPU from k6's `CPU per step` lines (busiest of the 3 API pods, busiest of the 2 Postgres pods).

| Step (req/s) | Reads p95 (ms) | Reads dropped | Buys p95 (ms) | Buys dropped | Buys got through (req/s) | Sold out (409) | Error rate (%) | CPU API (cores) | CPU Postgres (cores) |
|--------------|----------------|---------------|---------------|--------------|--------------------------|----------------|----------------|-----------------|----------------------|
| 1000         | 8.88           | 45            | 11.75         | 0            | 100                      | 0              | 0.00           | 0.18            | 0.04                 |
| 2000         | 25.28          | 445           | 49.78         | 0            | 200                      | 0              | 0.00           | 0.25            | 0.09                 |
| 3000         | 31.94          | 321           | 38.51         | 154          | 297                      | 301            | 0.00           | 0.25            | 0.12                 |
| 4000         | 31.08          | 309           | 62.49         | 754          | 387                      | 1,956          | 0.00           | 0.25            | 0.14                 |
| 5000         | 45.20          | 806           | 58.87         | 522          | 491                      | 3,758          | 0.00           | 0.25            | 0.18                 |
| 6000         | 50.72          | 986           | 66.48         | 1,959        | 567                      | 5,292          | 0.00           | 0.25            | 0.20                 |
| 7000         | 58.63          | 2,049         | 78.70         | 5,330        | 611                      | 6,118          | 0.00           | 0.25            | 0.21                 |
| 8000         | 65.25          | 3,326         | 87.07         | 11,735       | 604                      | 5,913          | 0.01           | 0.25            | 0.23                 |

The fine run (6000-8000, step 250) is Scenario 10, run 1 in `../results.md`.
