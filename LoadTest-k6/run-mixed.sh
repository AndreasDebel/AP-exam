#!/bin/bash
# Realistic mixed test: 90 % reads, 10 % buys, 40 sections of 1000 places (5 of them 3× as popular).
# Each step is its own k6 run, because the places are reset before every step: a step can sell out
# popular sections, and the next step must start with all 40,000 places free again.
#
# Usage (Git Bash, from the repo root):
#   bash LoadTest-k6/run-mixed.sh <BASE_URL> <log folder> <rate> <rate> ...
#   e.g. bash LoadTest-k6/run-mixed.sh http://127.0.0.1:52182 logs 1000 2000 3000
#
# Needs the Prometheus port-forward on localhost:9090 (README step 4): script.js asks it for CPU per step.
# Dropped on purpose: any check that the cluster, the tunnel or Prometheus is up. A missing one crashes a step.

base_url=$1
log_folder=$2
shift 2   # the rest of the arguments are the rates
mkdir -p "$log_folder"

# Warm-up: one unmeasured minute at the first step's rate, as in every earlier scenario.
# Its output is kept, but it is not a result. The reset before the first step undoes its buys.
echo "warm-up at $1 req/s"
k6 run -e MODE=mixed -e WARMUP=no -e START=$1 -e STEP=0 -e STEPS=1 -e BASE_URL=$base_url \
    LoadTest-k6/script.js > "$log_folder/warmup.txt" 2>&1

for rate in "$@"; do
    # Reset: 1000 places and none sold in every load-test section, in both databases.
    # VACUUM FULL removes the old row versions every buy leaves behind (README step 7).
    for db in a b; do
        # LOOK HERE! Runs psql inside the Postgres pod (k8s/postgres-a.yaml / postgres-b.yaml).
        kubectl exec -n booking postgres-$db-0 -- psql -U postgres -d booking \
            -c "UPDATE section SET capacity=1000, sold=0 WHERE id BETWEEN 101 AND 140;" \
            -c "VACUUM FULL section;"
    done
    sleep 30   # the same 30 s pause between steps as in the other scenarios

    echo "step $rate req/s, started $(date +%H:%M:%S)"
    # LOOK HERE! k6 runs script.js, which sends the requests to the API through the tunnel.
    k6 run -e MODE=mixed -e WARMUP=no -e START=$rate -e STEP=0 -e STEPS=1 -e BASE_URL=$base_url \
        LoadTest-k6/script.js > "$log_folder/rate_$rate.txt" 2>&1
done
echo "done $(date +%H:%M:%S)"
