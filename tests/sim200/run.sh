#!/usr/bin/env bash
# Simulation of the Most Wanted core (long, about 2 GB at most; not in tests/run.sh). One process per run: memory goes back.
cd "$(dirname "$0")/../.." || exit 2
for n in ${SENDERS:-100 1000 10000}; do
  for share in ${SHARES:-0.01 0.05}; do luajit tests/sim200/main.lua "$n" "$share" || exit 1; done
done
luajit tests/sim200/main.lua worst
