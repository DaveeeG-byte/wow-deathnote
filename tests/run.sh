#!/usr/bin/env bash
# Runs syntax checks and all logic tests with luajit. Exit code != 0 if anything is red.
cd "$(dirname "$0")/.." || exit 2
status=0
for f in DeathNote/*.lua DeathNote/Themes/*.lua tests/mock_wow.lua tests/git_base.lua tests/test_*.lua tests/jk190_*.lua tests/jn190_*.lua tests/ja190_*.lua tests/_jk2x.lua tests/_jn.lua tests/belege/*.lua; do
  [ -f "$f" ] || continue
  if ! luajit -bl "$f" > /dev/null; then echo "SYNTAX RED: $f"; status=1; fi
done
for t in tests/test_*.lua; do
  luajit "$t" || status=1
done
# Logic proofs (name form, snapshot Z, play days, secrets, upgrade) and a short random run
# 1.2.1: bounty, taking back revenge, avenged, instances, identity with a late GUID, upgrade chain (beleg_b0*)
# 1.2.1 after the bug hunt: namesake, identity without loss, routes in dungeons, bounty in the answer, revenge time (beleg_c0*)
# 1.2.1 after the final hunt: long lock, timer, chosen link, revenge time, bounty check (beleg_d0*)
for t in tests/belege/beleg_a0*.lua tests/belege/beleg_b0*.lua tests/belege/beleg_c0*.lua tests/belege/beleg_d0*.lua; do
  luajit "$t" . || status=1
done
luajit tests/belege/fuzz_abschluss.lua . 12 1000 120 || status=1
# 1.9.0 fix round 1: the proofs of the hunt "Kopfgeld" (copied unchanged; jk190_25 and jk190_26 stay out: decided
# otherwise, see dev report fixer-kopfgeld)
for t in tests/jk190_*.lua; do
  case "$t" in *jk190_25_*|*jk190_26_*) luajit -bl "$t" > /dev/null || status=1; continue ;; esac
  luajit "$t" . || status=1
done
# 1.9.0 fixer of the second review: the proofs of the hunt after the merge (copied unchanged)
# (jn190_03 part 2 "one target" stays out, syntax only: decided otherwise in the final fix G1, a message of another book
# never renames an own entry; the new rule is in test_fix190_halbname)
for t in tests/jn190_*.lua; do
  case "$t" in *jn190_03_*) luajit -bl "$t" > /dev/null || status=1; continue ;; esac
  luajit "$t" . || status=1
done
# 1.9.0 final fix: the proofs of the final hunt before installing (copied unchanged)
for t in tests/ja190_*.lua; do
  luajit "$t" . || status=1
done
# 1.10.0 debts: test_de1100_*.lua (debts, receipt P, mail, trade, mixed with v1.9.0, random run) run with the
# tests/test_*.lua above; the proofs of the hunt L (jl1100_*, copied unchanged, the project as argument)
for t in tests/jl1100_*.lua tests/jn1100_0[3]_*.lua; do
  luajit "$t" . || status=1
done
# 2.0.0: the proofs of the hunts "funktion", "feature" and "tempo" for the data modules (tests/jagd200; those that draw run
# in tests/ui/run.sh)
for t in tests/jagd200/funktion_0[1245678]_*.lua tests/jagd200/feature_0[12456]_*.lua tests/jagd200/tempo_0[12567]_*.lua; do
  luajit "$t" || { echo "RED: $t"; status=1; }
done
# 2.0.0 hunts: the proofs without the screen (fixer bedienung)
for t in tests/jagd200/feature_03_*.lua tests/jagd200/feature_08_*.lua tests/jagd200/nach_a_4[23]_*.lua; do   # nach_a: the hunt after the fixes
  luajit "$t" || status=1
done
# 2.0.0: the proofs of the hunt "fehler" (attacks and disputes of the realm part); the edges: tests/test_fixfehler200.lua
# and of the hunt after the fixes (nach_a_01, nach_a_02, nach_b_*, nach_c_01, nach_d_*; their edges: tests/test_fixnachb200.lua)
for t in tests/jagd200/fehler_*.lua tests/jagd200/nach_a_0[12]_*.lua tests/jagd200/nach_b_0[123]_*.lua tests/jagd200/nach_c_01_*.lua tests/jagd200/nach_d_0[12]_*.lua; do
  luajit "$t" || { echo "RED: $t"; status=1; }
done
[ $status -eq 0 ] && echo "ALL GREEN" || echo "SOME TESTS ARE RED"
exit $status
