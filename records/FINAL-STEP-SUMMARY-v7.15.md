# Final-step check summary — our full build (reproduce.sh 7.15, step 7)

Derived summary, not the report itself. Our full build of the archive (exit 0, 15 h 44 min 46 s; paper §5.7) was
verified by the final step of `reproduce.sh` version 7.15 (SHA-256 `1e34803f5c1a10298eca1b79686e1d4755ce561746791839864fa7f4ef6911b2`).
That step started at 11:19:10 UTC on 23 November 2026 and ended at 15:09:50 UTC on 25 November 2026 with exit status 1:
**105 checks passed, 1 failed (7f, Lean's per-module replay, for lack of memory; no rejection), 8 informational lines.**
The script therefore printed no full scope line, and this run is not a pass of the complete verdict standard (paper §5.7, §6.9).

This table lists every PASS/FAIL/INFO line of the report in order, with each line's text shortened to its first clause.
Host paths, the build user's name, the host name, user ids and internal review references were replaced or removed;
nothing else was changed. The full report (SHA-256 `41823a5d44060880dfdb737baddea8e4e1597160c2c44a0be5b69570a11d91b7`, 71,967 bytes) contains host-specific paths and is kept by the author.

| # | verdict | check | first clause (shortened) |
|---|---|---|---|
| 1 | PASS | 7 | environment |
| 2 | PASS | 7 | environment |
| 3 | PASS | 7 | launcher environment self-test |
| 4 | PASS | 7l | core-dump guard |
| 5 | PASS | 7a | build unit ran with the core-dump guard (its log has COREDUMP_FILTER=00000000 CORE_ULIMIT=0) |
| 6 | PASS | 7a | launch time record <path> |
| 7 | PASS | 7a | launch record <path> |
| 8 | PASS | 7a | build ran at the mirror path /home/ubuntu/grh/src/lean (same inode as <path>) |
| 9 | PASS | 7a | lake exit 0 |
| 10 | PASS | 7a | 0 error lines |
| 11 | PASS | 7a | 0 sorry warnings |
| 12 | PASS | 7a | 0 map-count failures |
| 13 | PASS | 7a | systemd |
| 14 | PASS | 7a | prior unit mirror-smoke |
| 15 | PASS | 7a | prior unit mirror-smoke |
| 16 | PASS | 7a | prior unit mirror-smoke |
| 17 | INFO | 7a | prior unit mirror-smoke log <path> |
| 18 | PASS | 7a | prior unit mirror-smoke |
| 19 | PASS | 7a | build provenance |
| 20 | PASS | 7b | dependency oleans unchanged |
| 21 | PASS | 7c | sources+config identical to pristine |
| 22 | PASS | 7d | no symlinks in <path> (0) |
| 23 | PASS | 7d | olean count == trace count |
| 24 | PASS | 7d | source manifest <path> = pinned sha256 859c80e3fe4912ad9e18ad359edbfdc62fb845ad340add30b5caa0fdc74d2ee1 |
| 25 | PASS | 7d | modset self-test |
| 26 | PASS | 7d | module set |
| 27 | PASS | 7f | LEAN_PATH |
| 28 | PASS | 7e | StmtCheck runs exit 0 |
| 29 | PASS | 7e | statement closure identical (archive vs Mathlib-only) |
| 30 | PASS | 7e | statement closure has no axioms besides propext, Classical.choice, Quot.sound |
| 31 | PASS | 7e | 5 x TYPE-OK |
| 32 | PASS | 7e | #print axioms = [propext, Classical.choice, Quot.sound] for all 5 |
| 33 | PASS | 7f | self-test |
| 34 | PASS | 7g | negative-control modules compile |
| 35 | PASS | 7g | leanchecker REJECTS the kernel-invalid control |
| 36 | PASS | 7g | #print axioms flags the extra axiom |
| 37 | PASS | 7g | control 3 compiles silently (exit 0, 0 error lines, .olean written) |
| 38 | PASS | 7g | control 3 |
| 39 | INFO | 7g | control 3 |
| 40 | PASS | 7g | extra file RhAuditBad.olean.extra |
| 41 | PASS | 7g | extra file RhAuditBad.olean.extra |
| 42 | PASS | 7k | con-ron outcome classifier self-test (accept / reject) |
| 43 | PASS | 7k | env policy self-test |
| 44 | PASS | 7g | nanoda (strict) REFUSES control RhAuditBad |
| 45 | PASS | 7g | con-ron REFUSES control RhAuditBad |
| 46 | PASS | 7g | nanoda (strict) REFUSES control RhAuditRejD |
| 47 | PASS | 7g | con-ron REFUSES control RhAuditRejD |
| 48 | PASS | 7g | own axiom walk flags control 3 (UNEXPECTED rhAuditRejD) |
| 49 | PASS | 7g | export route |
| 50 | PASS | 7j/7g | expstream.py = the pinned file |
| 51 | PASS | 7g | expstream reference from the pinned Statements cone export |
| 52 | PASS | 7g | export route |
| 53 | PASS | 7g | export route |
| 54 | PASS | 7g | pipe route |
| 55 | PASS | 7g | pipe route |
| 56 | PASS | 7g | export route |
| 57 | PASS | 7g | export route |
| 58 | PASS | 7g | export route |
| 59 | PASS | 7g | forged-name control |
| 60 | PASS | 7g | forged-name control |
| 61 | PASS | 7g | forged-name control |
| 62 | INFO | 7g | forged-name control |
| 63 | PASS | 7g | forged-name control |
| 64 | PASS | 7g | forged-type control |
| 65 | PASS | 7g | forged-type control, sanity C0 |
| 66 | PASS | 7g | forged-type control |
| 67 | PASS | 7g | forged-type control, sanity C0 |
| 68 | PASS | 7g | forged-type control |
| 69 | INFO | 7g | forged-type control |
| 70 | INFO | 7g | forged-type control |
| 71 | INFO | 7g | forged-type control |
| 72 | PASS | 7g | further forgeries |
| 73 | PASS | 7g | forgery P-propext-False |
| 74 | PASS | 7g | forgery K-choice-False |
| 75 | PASS | 7g | forgery Q-quotind-False |
| 76 | PASS | 7g | forgery T-trustCompiler-False |
| 77 | PASS | 7g | forgery R-ofReduceBool-False |
| 78 | PASS | 7g | compiler-trust-use control |
| 79 | PASS | 7g | compiler-trust-use control |
| 80 | PASS | 7g | compiler-trust-use control |
| 81 | PASS | 7g | compiler-trust-use control |
| 82 | PASS | 7g | compiler-trust-use control |
| 83 | INFO | 7g | compiler-trust-use control |
| 84 | PASS | 7i | own axiom walk (Main) |
| 85 | PASS | 7j | nanoda (strict) accepts the Main cone (riemannHypothesis riemannZeta_eq_zero_re LFunction_ne_zero_of_half_l... |
| 86 | PASS | 7j | nanoda pp_declars (riemannHypothesis riemannZeta_eq_zero_re LFunction_ne_zero_of_half_lt_re LFunction_eq_ze... |
| 87 | PASS | 7j | decoupled |
| 88 | PASS | 7j | expstream stage (pinned expstream.py) |
| 89 | PASS | 7j | expstream |
| 90 | PASS | 7j | expstream |
| 91 | PASS | 7j | expstream |
| 92 | PASS | 7j | expstream |
| 93 | PASS | 7j | expstream |
| 94 | PASS | 7j | expstream |
| 95 | PASS | 7j | expstream |
| 96 | PASS | 7j | export axiom scan = exactly propext, Classical.choice, Quot.sound |
| 97 | PASS | 7j | nanoda checked N=1484733 >= the export's declaration records (1468418) |
| 98 | PASS | 7k | cone |
| 99 | PASS | 7k | cone decoupled |
| 100 | PASS | 7k | cone |
| 101 | PASS | 7k | cone |
| 102 | PASS | 7k | cone |
| 103 | PASS | 7k | env |
| 104 | PASS | 7k | env |
| 105 | PASS | 7k | env |
| 106 | PASS | 7h | exception path ./Formalism/LocalToGlobal/SiegelLatticeTheory/CokernelGLCounts/RankPointCounts/LocModel.olean |
| 107 | INFO | 7h | exception ./Formalism/LocalToGlobal/SiegelLatticeTheory/CokernelGLCounts/RankPointCounts/LocModel.olean (le... |
| 108 | PASS | 7h | exception ./Formalism/LocalToGlobal/SiegelLatticeTheory/CokernelGLCounts/RankPointCounts/LocModel.olean (le... |
| 109 | PASS | 7h | every other built project .olean is byte-identical to MIT's manifest entry |
| 110 | PASS | 7h | all 175187 manifest entries matched (missing 0, extra 0, different other than the exception 0; exception bu... |
| 111 | PASS | 7f | LEAN_PATH guard re-run right before the 7f tiers holds and <path> top-level listing is unchanged since the... |
| 112 | PASS | 7f | route short |
| 113 | FAIL | 7f | leanchecker accepts all 175187 modules (each rc=0 without signal on the first attempt, or OOM-killed and rc... |
| 114 | PASS | SCOPE | precondition |
