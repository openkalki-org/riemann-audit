#!/bin/bash -p
# reproduce.sh — v7.17 (history: v1 2026-11-20; v2 2026-11-21: disk budget corrected, full mode needs >= 170 GB;
#   v3 2026-11-21: launcher v6 with --oleanguard / --mirrorpath, MIT-manifest comparison 7h, writable-work-dir refusal;
#   v4 2026-11-21: launcher v7 (oleanguard statistics logged, .c pinned), independent kernels nanoda + con-ron and an own
#   axiom walk built from pinned sources (4b) and run in 7i-7k, third negative control (kernel-rejected addDecl silently
#   stored as an axiom) in 7g, explicit verdict-scope statement at the end);
#   v5 2026-11-21: 7f takes each leanchecker's exit status from bash (128+N on a signal), FAILs on any
#   signal death, on a missing module line and on a cgroup OOM kill (memory.events oom_kill), with a self-test against a
#   fake leanchecker (exit 1 / SIGSEGV / SIGKILL / real OOM kill) that must be flagged; 7g refusals require lean4export
#   exit 0 AND the specific refusal message; step 7's $VER is root-owned, every sandbox writes only into its own fresh
#   subdir, root never writes into or chowns anything in a build-user-writable dir and reads sandbox output as the build
#   user; 7i requires 5 roots and 0 missing refs; 7j checks the pipe status of export|tee|nanoda and the fifo readers,
#   and on Statements pins 350,783,695 B / sha256 d40a2247... / 53,716 declarations (reference root order); 4b aborts on a
#   cargo fetch failure, pins rustc's commit + rustc/cargo/librustc_driver sha256 and hard-pins lean4export 805ab4cc...).
#   v6 2026-11-21: 7f is scheduled in tiers by import-closure size with a memory model from measured RSS,
#   and a leanchecker process the kernel OOM-killed is retried once, serially, with more memory (a second OOM kill = FAIL; all
#   attempts logged); lc.sh passes module names with xargs -d '\n' (two archive module names contain a quote); 7d/7f take the
#   module set from the pristine source manifest, refuse any file under .lake/build that is not a source module's, and the
#   step-7 search path puts the dependencies before the project build dir; 7a also requires systemd's own result for the build
#   unit (PID 1 journal); step 5 refuses a symlinked $W/.lake or .lake/packages; 4b pins the whole Rust toolchain tree (incl.
#   libLLVM and the std rlibs); 7k pins con-ron's count on Statements (750,226) and bounds it on Main; 7j's axiom line anchored.
#   v7 2026-11-21: 7d allows exactly .olean/.ilean/.trace/.olean.hash/.ilean.hash under
#   .lake/build/lib/lean (any other file, incl. a stale .olean.tmp.<pid>, is a FAIL), with a modset self-test, and lc.sh
#   refuses a module that has any other file X.olean.<ext> beside it; 7g adds an extra file next to the kernel-invalid
#   control and requires both guards to fire; launcher v8 removes stale temp files of dead writers on a resumed build (logged);
#   7a also reads the watchdog's (v5) periodic root-owned capture of PID 1's journal records for the build unit; 7k requires
#   con-ron's count to EQUAL the record count of the root module's environment computed by Lean's own loader (EnvCount.lean:
#   safe axioms/defs/theorems/opaques/quots + mutual inductive blocks; exact on 4 modules); every root-written
#   path ($ROOT, its logs, the launcher's WORK/LOGDIR) must be a root-owned chain (no non-root-writable non-sticky ancestor:
#   a non-root user who can write such an ancestor could rename a dir below it and substitute a symlink).
#   v7.1 2026-11-21: text variant of v7 for distribution. Comments and messages reworded; the protective
#   checks are unchanged in effect: the 7d extension allowlist is the same code, its self-test uses neutral extra names,
#   lc.sh refuses a module if any X.olean.<ext> other than X.olean.hash exists beside it in a search-path dir (v7 tested two
#   specific names; v7.1 refuses those and every other such name), and the 7g extra-file test uses an empty extra file and
#   no longer runs the raw checker on it. Embedded launcher v8.1 / watchdog v5.1 = v8 / v5 with comment-only rewording.
#   v7.2 2026-11-21: core-dump guard. On Ubuntu the kernel pipes cores to apport (RLIMIT_CORE does not stop
#   that), and a crashing checker once left a 5.16 GB report on the root fs. Every sandbox (sbx) and every as_bu command
#   now starts with `ulimit -c 0` + `echo 0 > /proc/self/coredump_filter` (inherited: no memory mappings are dumped) and
#   refuses to run (exit 96) if that fails; units get -p LimitCORE=0 (also in launcher v8.2 / watchdog v5.2). Tested in
#   step 0 (die on failure) and step 7 (7l): a sandboxed 512 MiB process killed by SIGSEGV must leave no new crash/core
#   file larger than 1 MiB (new reports of the build user are deleted); 7a requires the build log's COREDUMP_FILTER line.
#   Host crash-handler configuration is not changed.
#   v7.3 2026-11-21: con-ron's verdict comes from the cone export. The pinned con-ron caps its expression
#   store (2^30 app nodes, 2^26 per other constructor; at a cap it declines, exit 2, "arena: ... at capacity": no verdict).
#   On a third-party export of the Main cone it used 1,065,700,870 expression nodes, and Main's whole environment is about
#   3x larger; the pinned binary also overflowed its 1 GiB thread stack on that export. Now 4b applies a one-line patch
#   (crates/con-ron/src/driver.rs: STACK_BYTES 1<<30 -> 1<<36; the patch and driver.rs before/after are sha256-pinned and
#   nothing else in the worktree may differ from the pinned commit) before compiling con-ron. 7j keeps a copy of the
#   streamed cone export (--cone-dir) and the REQUIRED con-ron check, "7k cone", runs on that file (its size and sha256
#   must equal 7j's stream). The whole-environment run `con-ron --olean ROOT` ("7k env") stays required for Statements
#   (count pin + EnvCount equality) and is INFORMATIONAL for Main: a capacity decline, another unsupported-feature decline,
#   a signal (OOM, timeout CONRON_ENV_SEC) is reported as NO VERDICT and does not fail the run; a rejection or a
#   non-standard-axiom decline still FAILS. 7g adds the export route: con-ron must accept the Statements cone export
#   (pinned d40a2247...), REJECT it with one app node's fn/arg exchanged (pinned be38a00c...) and refuse the cone exports
#   of the three controls; the outcome classifier has a self-test. The script prints its own sha256 and size as the first
#   console line and as the first line of VERIFY.txt.
#   v7.4 2026-11-21: the cone export is never stored. The Main-cone export is ~62 GB (third-party export of
#   the same cone), more than the disk has left after the full build, so lean4export now runs TWICE and each pass is
#   streamed (nothing written): pass A (7j) into nanoda (as before), pass B (7k cone) into con-ron through a pipe. con-ron
#   refuses anything but a regular file, so 4b applies a second one-line patch (driver.rs: a FIFO is accepted as well; the
#   reader stays the same forward-only 4 MiB read loop; patch and driver.rs sha256-pinned after each patch). Pass B runs
#   with a different oleanguard deny setting (always preloaded, about half of the artifacts or at most 50,000 kept mmapped,
#   so more .olean parts go through Lean's read fallback); on both passes sha256, byte count and declaration-record count
#   of the stream are computed in-stream and must be EQUAL across the passes; pass B's deny count must be > 0 and differ
#   from pass A's. 7g adds the pipe route (Statements cone export and its one-node modification fed to con-ron through a
#   pipe: accept / reject). --cone-dir is gone (refused). Full mode: SBX_MEM defaults to a measured-based value for
#   7j/7k, and step 7 refuses to start (and 7j/7k cone refuse to run) when SBX_MEM, MemTotal or MemAvailable is below the
#   per-pass need (other jobs on the host come first; rerun --steps 7-7 when it is idle).
#   v7.5 2026-11-21: exporter and checker are decoupled by default, so a pass never needs the RAM of both
#   at once. Each export pass is two sandboxes run one after the other: (1) lean4export | tee (sha256, byte count and
#   axiom/record scan in-stream) | zstd -3 into a root-owned temp file on $ROOT's disk (the sandbox only gets the open
#   file descriptor; a watcher stops the unit if the disk falls below FLOOR_GB); (2) after the exporter has exited (no
#   process of the build user left), the checker sandbox gets the temp as its stdin only and runs zstd -dc | tee (sha256
#   and byte count again) | nanoda (pass A) / the patched con-ron (pass B); the decompressed stream must equal the
#   export-time stream (sha256 + bytes); the temp is deleted after its checker. All v7.4 checks stay (two exports with
#   different oleanguard deny settings, pass A = pass B in sha256/bytes/records, fail-closed). RAM need per stage instead
#   of per pass (Main: exporter 135 GiB, nanoda 76, con-ron 46; SBX_MEM default 150G); step 7 refuses if free disk on
#   $ROOT < CONE_TMP_GIB (Main 14) + FLOOR_GB. --direct-pipe keeps v7.4's route (exporter and checker at the same time,
#   no temp file, need 195 GiB / SBX_MEM 210G on Main).
#   v7.6 2026-11-21: (Q-1) con-ron exit 1 is a rejection whatever its text (con-ron also
#   rejects with "invalid: ..." lines); 7k env on Main stays informational only for a capacity decline, another
#   unsupported-feature decline, SIGKILL/SIGTERM, or a unit stopped before the wrapper reported (time cap CONRON_ENV_SEC,
#   OOM); a rejection, a non-standard-axiom decline, exit 3 (malformed input / IO error / checker panic) and any other
#   signal or inconsistent exit FAIL ("investigate"); self-tests run fake con-ron binaries through the real wrapper.
#   (Q-2) Pass A's nanoda stage prints the 5 root declarations (pp_declars; an unknown name is a hard error) and their
#   printed text must equal pinned strings (Main: `theorem riemannHypothesis : RiemannHypothesis := _` etc.). A second
#   check stage on pass A's temp (before it is deleted) runs the audit's expstream.py (sha256-pinned) on the decompressed
#   stream: every constant of the pinned Statements cone export (d40a2247..., digests emitted in 7g) must be present with
#   an identical digest, only the 3 standard axioms may occur, its declaration count must equal nanoda's N, and on Main
#   the 5 theorems must have type exactly `.const <Statements Prop> []`. --direct-pipe is refused for root Main (no temp
#   for this stage). (Q-3) every tee of the passes runs with --output-error=exit. (Q-7) the temp is root-owned mode 400
#   from the end of the export stage until it is removed, and its sha256 is re-taken before every check stage and must
#   equal the one taken right after the export stage.
#   v7.7 2026-11-21: (R-1) expstream.py v2 (sha256 4027e558...): a name whose
#   string components contain '.' (e.g. the single component "Quot.sound") renders like a real dotted name, so name-string
#   axiom lists can be fooled (nanoda's whitelist is, measured); v2 FAILs if an axiom, a reference constant or
#   an expected theorem has such a name; reference digests/fingerprint unchanged (b5ec920d... / a00508f9...). New 7g
#   control: the audit's forged-"Quot.sound" export (built from control RhAuditAx) must FAIL expstream and be declined by
#   con-ron. (R-2) RH_TEST_* knobs are refused unless --self-test; such a run is marked TEST, prints no SCOPE line and
#   exits 3 even with 0 failed checks. (R-3) 7k env without a wrapper report is informational only if systemd says the
#   unit ended by its time cap or an OOM kill. (R-4) the expstream FAIL lines show the observed values. (R-5) SCOPE needs
#   the expstream checks to have run and passed.
#   v7.8 2026-11-22: name-only axiom checks (nanoda's whitelist, axscan,
#   expstream's axiom list) cannot see an axiom's TYPE: a correctly named Quot.sound with type False passes them (measured).
#   The axiom set rests on con-ron (pins names and types of the 3 standard axioms) and on expstream's reference identity
#   (digests include types). New 7g forged-type control: the genuine Quot.sound given type False + theorem rhRefC : False
#   := Quot.sound must be declined by con-ron ('quotient soundness axiom mismatch') and FAIL expstream --ref against its
#   own sanity control's reference (DIFFERENT 1, DIFF Quot.sound); nanoda / expstream without --ref / axscan are INFO.
#   con-ron's axiom-shape / quotient / sorryAx declines are DECLINE-AXIOM (FAIL, also in 7k env). axscan.py v2 (the audit's
#   version, sha256 27714191...: non-plain names render as «NONPLAIN»...; identical output on real exports). The
#   last 3 set -e abort sites are guarded, and an abort in step 7 still writes a FAIL line and an ABORTED summary.
#   Inherited per-call variables RUN_RW SBX_OOM SBX_SEC SBX_CWD SBX_LEAN_PATH are refused (exit 64) unless --self-test.
#   v7.9 2026-11-22: (T-1) con-ron decline classifier is an allow-list: INFO (7k env on Main)
#   only for the 4 arena capacity declines and 6 listed fragment/resource-limit declines, each as con-ron's only decline;
#   compiler-trust / Lean.trustCompiler / unsafe-axiom declines are axiom declines; any other decline FAILs. New 7g control:
#   the audit's 5 further forgeries (propext / Classical.choice / Quot.ind : False, added Lean.trustCompiler /
#   Lean.ofReduceBool : False) must be declined by con-ron as axiom declines. (T-2/T-3) the script and the launcher (run-build
#   v8.3) run under bash -p (no BASH_ENV, no imported functions) and re-execute themselves under env -i with a fixed
#   allow-list of documented knobs and a fixed PATH; BASH_ENV, ENV, exported functions, SHELLOPTS, BASHOPTS, LD_* and the
#   launcher's former knobs (HIDE_PATHS, OLEANGUARD_*, MIN_MAP_COUNT, JANITOR, TEAM_UNITS) are refused (exit 64); the
#   launcher records env=clean hide=... in a root-only launch file that 7a checks. (T-4) step 7 first moves an old
#   VERIFY.txt to VERIFY.txt.prev, and an exit before its checks start writes an ABORTED VERIFY.txt.
#   v7.10 2026-11-22: (U-1) new 7g control RhAuditTC (theorem rhAuditTC : True
#   := Lean.trustCompiler): a genuine USE of a compiler-trust axiom. con-ron ACCEPTS its cone export (INFO:
#   con-ron does not police compiler-trust axioms, its ACCEPT is never axiom evidence); required: #print axioms lists
#   Lean.trustCompiler, axscan v2 AXIOMS 4 (the 7j/7k exact-3 rule FAILs), expstream FAIL, nanoda strict FAIL. (m8) the
#   control-3 INFO line names where axioms are policed. (U-2) both re-execs use env -i --default-signal (an ignored SIGPIPE
#   etc. is not inherited; a re-exec also happens when signals are ignored at entry) and step 7 requires SigIgn 0; the
#   launcher (run-build v8.4) records sigign= in its launch line. (U-3) 7a requires the launch record's time to be within
#   60 s of this run's step-6 launch time ($UNIT.launched).
#   v7.11 2026-11-22: the launcher (run-build v8.5) writes $UNIT.launched itself (a build
#   launched by hand, from a manual launch checklist, has it too; step 6 no longer writes it, it moves an earlier use of the unit
#   name to *.prev); a missing/malformed $UNIT.launched is a FAIL in step 7 (no abort). The launch record must name this
#   run's --bu, $ROOT/work, oleanguard/mirrorpath, the targets and launcher_sha256 = $ROOT/admin/run-build.sh. New
#   --prior-unit NAME (repeatable): earlier build units on the same tree (smoke unit, interrupted runs; the launcher
#   refuses to reuse a unit name), each checked (launch record, launch time, systemd: one invocation that ended before
#   the next unit's launch, 0 sorry / map failures in its log); every built file must be newer than the first unit's
#   launch (an undeclared earlier build FAILs).
#   v7.12 2026-11-22: 7h accepts for exactly one path, LocModel.olean (Lean v4.33.1 compiles
#   it non-deterministically under parallel elaboration, lean4#15498), either of two pinned hashes (MIT's two manifests);
#   INFO names the matching pin; any other hash for it, and any other difference, FAILs. --mit-manifest may name
#   $ROOT/mit/project-oleans.sha256 itself. Test knob RH_TEST_7H=other|alt|third.
#   v7.13 2026-11-22: embedded launcher run-build.sh v8.6 (one fix: every launch with OLEANGUARD != 1
#   exited silently under set -e; found on host #2). Nothing else changed.
#   v7.14 2026-11-23: 7f per-module leanchecker LEAN_PATH = project build first, then the packages (was:
#   packages first; leanchecker maps every .olean on the path to a module name trying roots in order -> 42.6 M readlink per
#   process, 175 s/module on host #2), guarded: project top-level names disjoint from every other root's, roots not nested
#   (else FAIL + v7.13 order). The real 7f runs after 7h (7g, 7i-7k, EnvCount, 7h first; none reads a 7f output). An
#   earlier step 7's $ROOT/verify is renamed to verify.prev-<UTC ts>, not deleted. Launcher/watchdog unchanged.
#   v7.15 2026-11-23: 7f route short (LC_ROUTE=short, default): the same roots in the same order
#   through read-only bind mounts /mnt/p (project build), /mnt/0.. (packages), /mnt/t (toolchain) inside each lc unit
#   (fewer path components -> fewer readlink in leanchecker's search-path scan; 67.5 -> 23.2 s/module measured), checked
#   inside the unit (device+inode of every mount = its source, no symlink, sysroot /mnt/t) else no module runs; LC_ROUTE=long
#   = v7.14. Guard (1) (find -H + exit status, no symlinked/non-canonical roots, $B names incl. Statements[/Main]); (2)
#   guard re-run + $B top-level listing unchanged right before the 7f tiers; flock against a concurrent step 7.
#   v7.16 2026-11-26: memory model of the 7j/7k export stage on Main
#   raised to measured values. lean4export on Main (host #2, v4.33.1, LEAN_NUM_THREADS 78), /usr/bin/time maxrss:
#   161,491,468 kB (154.0 GiB, MIT-order re-export), 161,333,416 kB (153.9 GiB, full-mode step 7, pass B), 158,963,476 kB (151.6 GiB, pass A);
#   all three ran with MemoryMax 200G. v7.15's model (135 GiB need, SBX_MEM 150G) was below the measured peak. Now: need
#   RAM_NEED_GIB 170 (= 154.0 GiB x 1.10, rounded up), SBX_MEM default 200G (the measured-good setting); --direct-pipe
#   need 215 / SBX_MEM 230G (v7.4 model 195 + the same +19 GiB exporter correction, rounded; direct-pipe NOT measured on
#   Main). No other change.
#   v7.17 2026-11-28: comments reworded for distribution (internal names, note references and paths removed).
#   No code change; only the version label printed by the script changes to v7.17.
# Self-contained recipe that reproduces the sandboxed build and
# basic verification of the "tree" Lean archive (https://alpo.ge/lean.tar.gz.part01..14, concatenated sha256
# 9631b4f020199e580ba86178cb56c6e9b09f690c2369a80dc4334aa93f49c7fc) on a fresh Ubuntu 22.04+ host (systemd >= 249, cgroup v2).
# Run as root:   sudo ./reproduce.sh [options]      (all archive code runs as an unprivileged user, network off)
#
# Steps (each enforced: the script stops with a non-zero exit at the first failed check):
#   0 host preflight (tools, disk budget, vm.max_map_count), build user, directory layout, install the launcher
#     (run-build.sh v8), the watchdog (watchdog.sh v5), oleanguard (.c + prebuilt .so, sha256-pinned), compare-mit.py and
#     the check files root-owned in $ROOT/admin
#   1 fetch the 14 parts (or copy them from --parts-dir); check every part's sha256 and the concatenation's sha256
#   2 tar listing: exactly 175,190 entries, ALL regular files ('-'), all under lean/, no absolute/'..' paths; extract
#     twice (pristine src, root-owned read-only + work copy); per-file sha256 manifest must equal the recorded one
#   3 elan v4.4.0 + Lean v4.33.1 from the official release assets (sha256-checked), installed ROOT-OWNED and read-only
#     in $ELAN_HOME; the four binaries checked against pinned hashes (same check as the launcher's preflight)
#   4 dependencies with network ON, as the build user, in a sandbox, no project code elaborated: `lake exe cache get`
#     (Mathlib binary cache at the pinned rev); package revs must equal lake-manifest.json, worktrees clean;
#     `lake build --no-build Mathlib` must be up-to-date; dependency .olean sha256 list must equal the recorded one
#  4b independent checkers from pinned sources (skipped with --no-indep), as the build user, no project code involved:
#     rustup-init 1.29.3 (sha256-pinned) -> rustc/cargo 1.100.0 (profile minimal); git checkouts by commit of nanoda_lib
#     0da9f98f, con-ron de06320f (v7.3: + one-line stack patch; v7.4: + one-line FIFO patch; both pinned), lean4export
#     15f6055e (tag v4.33.0, lean-toolchain
#     set to v4.33.1); crates fetched with
#     network ON (`cargo fetch --locked`: Cargo.lock checksums), then everything compiled with network OFF
#     (`cargo build --release --locked --offline`, `lake build lean4export`) plus DepCone.lean (embedded,
#     sha256-pinned; `lean -c` + `leanc -O3`); binaries installed root-owned in $ADMIN/bin, the source/build trees locked
#     root a-w. rustc's commit (rustc -vV) and the sha256 of rustc, cargo, librustc_driver, both libLLVM files and (v6)
#     of the whole toolchain tree (every file's sha256 + every dir/symlink, incl. lib/rustlib std rlibs) are pinned; lean4export
#     must be byte-identical to the reference binary (805ab4cc...). nanoda_bin/con-ron/depcone sha256 are logged and
#     compared with the reference host's for information only (they embed the build path; differ even between roots)
#   5 lock: everything except .lake/build root-owned and read-only; refuse if $ROOT/work, the project dir or its .lake are
#     writable by the build user; launcher preflight (PREFLIGHT_ONLY=1) must pass. v5: refuses while any process of the
#     build user runs (steps 5 and 7), and if .lake/build, .lake/config or work/.home is a symlink; v6: also if $W, $W/.lake
#     or .lake/packages is a symlink or does not resolve to itself
#   6 `lake build` (all default targets, or --target/--small) as the build user, network off, detached systemd unit with
#     a watchdog that stops it below FLOOR_GB free; --wait blocks until it ends (default in --small)
#   7 verification (writes $ROOT/logs/VERIFY.txt, exit 1 if any check FAILs):
#     7a build log: LAKE_EXIT=0, 0 error lines, 0 "declaration uses 'sorry'", 0 "failed to read file" (map-count); v6: and
#        systemd's own record of the build unit (PID 1 journal since the launch time step 6 wrote to $LOGS/$UNIT.launched):
#        exactly one invocation, "Deactivated successfully", no failure result, no stop job (+ systemctl Result/ExecMainStatus
#        if the unit is still loaded); v7: merged with the watchdog's root-owned capture $LOGS/$UNIT.pid1.json (journal
#        rotation during a long build cannot lose the record)
#     7b dependency .olean re-hash identical to step 4;  7c sources/config identical to the pristine copy
#     7d v6: module set = the source manifest (src-file-sha256.txt, sha256 pinned): every file/dir under .lake/build/lib/lean
#        must belong to a source module (nothing can shadow Mathlib/Lean modules), .olean set == .trace set, and a full build
#        must have traced exactly the 175,187 source modules; sha256 manifest of all built .olean (+ its hash). v7: the only
#        allowed files are X.olean X.ilean X.trace X.olean.hash X.ilean.hash (no other file kind, no temp files);
#        self-tested on synthetic dirs every run
#     7e statement-fidelity check (the audit's StmtCheck): the statement closure (types + definition bodies reachable from
#        Mathlib's RiemannHypothesis and the 4 Statements Props) in the archive build must equal, constant by constant
#        (kind, module, universe params, Expr.hash of type and value; 64-bit structural hashes, not collision-resistant),
#        the closure in a Mathlib-only environment with a verbatim copy of Statements.lean. Full mode additionally checks
#        each Main theorem's type is syntactically the statement constant and `#print axioms` = [propext, Classical.choice, Quot.sound]
#     7f official kernel replay: `leanchecker M` one process per module (LC_JOBS in parallel) for every built project
#        module (small mode: Statements); optional `leanchecker --fresh` of the root (--fresh). A module counts only with
#        a line "MOD m wall rss rc=0" (rc = bash's $? of the process, 128+N if killed by signal N); any signal death or
#        an oom_kill > 0 in the unit's memory.events is a FAIL. Self-test first: the same lc.sh on a fake leanchecker
#        (modules Good / Bad exit 1 / Segv SIGSEGV / Kill9 SIGKILL / Oom real cgroup OOM kill) must accept only Good.
#        v6: modules to check = the source manifest's (full) or the traced ones (subset). Their import-closure
#        sizes (source headers, as data) give a per-process memory estimate (measured RSS, see lc_plan) and tiers of equal
#        concurrency run one after the other (LC_MEM per tier unit, LC_JOBS max). A process that died by SIGKILL whose pid
#        is in the kernel's OOM-kill messages is retried ONCE, serially, in a new unit with LC_RETRY_MEM; it counts only if
#        the retry is rc=0 without signal; memory.events oom_kill of each tier must equal its identified OOM victims; every
#        other failure (exit != 0, other signals, a second OOM kill) is final. Self-test: Good, Good'é (quote + non-ASCII
#        name), Bad, Segv, Kill9 (SIGKILL, not OOM: no retry), Oom (OOM at 512M, passes on retry with 2G), OomAlways (OOM
#        twice): only Good, Good'é and Oom (after retry) may be accepted
#     7g negative controls: (1) a kernel-INVALID olean (debug.skipKernelTC) must be REJECTED by leanchecker (and by
#        con-ron and nanoda); (2) an extra axiom must show up in #print axioms; (3) RhAuditRejD: a kernel-rejected
#        `addDecl` caught by try/catch under Elab.async false compiles with rc 0 and is silently stored as an axiom
#        (measured): #print axioms must list it; leanchecker accepts it (recorded, expected: replay does not police
#        axioms); con-ron and nanoda (strict) must refuse it and the own axiom walk must flag it — shows the checks can fail.
#        Each refusal needs the export to have succeeded (lean4export exit 0) and the specific reason: nanoda control 1
#        "assertion failed: self.def_eq", nanoda control 3 'unpermitted axiom "rhAuditRejD"', con-ron control 1
#        "rejected: type mismatch", con-ron control 3 "non-standard axiom"; control 3 must compile with 0 error lines.
#        v7.3 export route (the route of 7k cone): the lean4export file of the Statements cone (must be the pinned
#        d40a2247...) must be accepted by con-ron with 51,686 records; the same file with line 3,000,001 (an app node)
#        fn/arg exchanged (pinned be38a00c...) must be REJECTED ("application type mismatch"); the cone exports of
#        controls 1/2/3 must give "rejected: type mismatch" / "declined: non-standard axiom (rhAuditAx)" / "declined:
#        non-standard axiom (rhAuditRejD)". A self-test checks the outcome classifier (accept / reject / capacity / ...)
#        v7.4 pipe route (the route of 7k cone since v7.4): the same two files fed to con-ron through a pipe
#        (cat FILE | con-ron --verified -- /proc/self/fd/0): accept with 51,686 / REJECT ("application type mismatch")
#     7h (with --mirrorpath, or --mit-manifest given): compare every built project .olean with MIT's published manifest
#        project-oleans.sha256 (https://math.mit.edu/~drew/grh/, sha256 pinned below) with compare-mit.py: PASS = 0 different,
#        0 extra (full build: also 0 missing). v7.12: ONE exception, the path LOCMODEL_PATH (below): Lean v4.33.1 compiles
#        that module non-deterministically under parallel elaboration (an auxiliary equation lemma takes its bound-variable
#        name from whichever parallel elaboration finishes first; lean4#15498, fixed by #15499 in v4.36.0; reported on MIT's
#        page 2026-11-22 03:50Z, the race measured on this toolchain). Its .olean must equal one of two
#        pinned hashes, LOCMODEL_A (MIT's project-oleans.sha256) or LOCMODEL_B (MIT's sandbox-project-oleans.sha256, the
#        manifest of MIT's own sandboxed rebuild); INFO names the match; a third hash FAILs. Without --mirrorpath the comparison is informational only (Lean v4.33.1 stores
#        the absolute source path in the .olean of every module with linter messages)
#     7i own axiom walk (DepCone): cone of every constant of the root module (Main: the 5 theorems;
#        small: the 5 Statements constants) intersected with the axiom constants, computed from the .olean contents
#        (not from the stored #print-axioms tables); PASS = only propext, Classical.choice, Quot.sound, "roots: 5" and
#        "missing refs 0". Not a kernel check. (Small mode: the roots are RiemannZetaZerosOnLine, its ._proof_1 and the 3
#        Dirichlet Props; Mathlib's RiemannHypothesis is a 7j root, not a 7i root)
#     7j nanoda (strict: only those 3 axioms permitted, unpermitted axiom = hard error) on the lean4export cone of the
#        root constants, streamed (sha256 + byte count + axiom scan + declaration-record count of the stream logged;
#        this is export pass A, with step 7's oleanguard setting). v7.5 default (decoupled): the export is compressed into
#        a root-owned temp file, the exporter exits, then nanoda reads zstd -dc of the temp; PASS needs exit 0 of every
#        stage of both pipelines (lean4export, tee, zstd, 3 readers; zstd -dc, tee, nanoda, 2 readers) and the
#        decompressed stream = the export-time stream (sha256 + bytes); the temp is deleted. --direct-pipe (v7.4): nothing
#        stored, PASS needs exit 0 of lean4export, tee, nanoda and of the 3 fifo readers. Statements: roots in the reference order
#        (RiemannHypothesis RiemannZetaZerosOnLine DirichletLNonvanishingRightOfHalf DirichletLZerosOnLine
#        PrimitiveDirichletLZerosOnLine; the order changes the bytes, not the constants) and the export must be
#        350,783,695 B, sha256 d40a2247... and nanoda must check exactly 53,716 declarations. Main: N >= the number of
#        declaration records in the export (axscan). v6: the axscan line must be exactly (anchored) the 3 axioms.
#        v7.6: nanoda prints the 5 roots (pp_declars, "PP " lines; an unknown name is a hard error) and the
#        printed text of each must equal the pinned text (Main: the 5 theorems, `theorem NAME : <Prop of Statements> := _`;
#        Statements: the 5 definitions as printed from the pinned export d40a2247...). Decoupled route: a
#        second check stage on pass A's temp runs expstream.py (v7.7: v2, sha256 4027e558...) on zstd -dc of the temp
#        (re-hashed in-stream, must equal the export-time stream): REF = per-constant digests of the pinned Statements
#        cone export (emitted in 7g, 53,716 constants, fingerprint a00508f9...) must be ALL-IDENTICAL in the stream,
#        axioms exactly the 3, its declaration count = nanoda's N, and on Main TYPE-IS YES for the 5 theorems
#     7k con-ron --verified --olean ROOT: reads and checks the .olean files of ROOT's whole import closure itself
#        (no Lean loader, no mmap, so oleanguard is not in its trust base). v6: Statements must give exactly
#        "accepted 750226 declarations"; Main (imports Statements and adds 5 theorems) >= 750,231 and >= nanoda's N.
#        v7: N must also EQUAL EnvCount's conron_records for ROOT (Lean's loader imports ROOT's closure and counts safe
#        axioms + definitions + theorems + opaques + quots + mutual inductive blocks; unsafe/partial skipped = con-ron's
#        record rule, frontend/olean/{reads,emit}.rs): two independent readers of the same .olean files must agree
#        v7.3: this is "7k env". REQUIRED for Statements only. For Main it is INFORMATIONAL (expected to exceed con-ron's
#        v7.6: the outcome is taken from con-ron's own exit code as conron.sh reports it; exit 1 = REJECT
#        whatever the text ("rejected: ..." or "invalid: ..."); no report = the unit was stopped (time cap, OOM).
#        Informational for Main means: INFO only for a capacity decline, another unsupported-feature decline,
#        SIGKILL/SIGTERM or no report; everything else (reject, axiom decline, exit 3, other signals) is a FAIL.
#        (v7.3 wording, superseded where it differs:)
#        store capacity): an ACCEPT is reported and its counts are checked; a capacity decline ("arena: ... at capacity"),
#        another unsupported-feature decline or a signal (OOM kill, timeout CONRON_ENV_SEC) is NO VERDICT (reported, not a
#        failure); a rejection or a non-standard-axiom decline is a FAIL.
#     7k cone (v7.3, REQUIRED; v7.4: export pass B, streamed): lean4export of the same cone again, with oleanguard
#        preloaded at a different deny setting, streamed through tee into sha256sum, wc -c, axscan.py and the patched
#        con-ron --verified reading the pipe (/proc/self/fd/0) (v7.5 default: via a root-owned zstd temp file, as 7j; the
#        decompressed stream con-ron reads must equal the export-time stream). PASS needs: all pipe/reader exits 0, con-ron exit 0, one
#        "accepted N declarations", N = the parse's fold records, the stream's record count = its declaration records
#        (axscan), axscan = the 3 axioms, and pass B = pass A in byte count, sha256 and declaration records; pass B's
#        oleanguard deny count > 0 and != pass A's. Statements: N = 51,686
#   The verdict standard of the paper (§5) = 7e (StmtCheckM, full mode) + 7f + 7i + 7j + 7k cone + the controls of 7g
#   (7k env: required for Statements, informational for Main, v7.3).
#   The last line of VERIFY.txt states the scope of a pass: small mode / --target runs check module Statements only
#   and are NOT a verdict on the Main theorems; --no-indep runs are NOT a soundness verdict at all.
#
# DISK (measured on the reference host): inputs ~11 GB (parts+tarball 0.5, two source copies 2.1,
#   toolchain 0.7, .lake/packages 7.5) + build output ~135-145 GB (0.77-0.82 MB/module x 175,187, measured on 28,547
#   modules; setup.json pruned by the watchdog's janitor; the old 103 GB fit, R^2 0.32, is superseded) + FLOOR_GB
#   = ~156-166 GB. The full mode refuses to start with < 170 GB free on $ROOT's filesystem. Recommended: a 200 GB disk.
# RAM: cgroup peak 43 GB at ~60 concurrent lean processes (reference host); MEM caps it (default 180G).
# TIME: ~19 h (12-30 h) on 200 cores at ~2.5 modules/s (reference host, 2.51/s measured). Step 7f full: ~3-15 h with 64 processes (estimate).
#   v6 7f full (plan computed from the sources on the reference host, LC_MEM=150G, --oleanguard): 165,182 modules at 64 jobs,
#   9,570 at 32, 405 at 16, 16 at 8, 3 at 4, 5 at 2, 6 (Main and the 5 others with closure > 170k) at 1. Recommended there:
#   LC_MEM=150G LC_RETRY_MEM=180G LC_JOBS=64 (on a shared host: <= 100G). Estimated ~5-8 h at 7-10 s per module.
#   4b: a few minutes (+ ~1.1 GB on $ROOT: Rust toolchain ~0.65 GB, sources/targets ~0.45 GB). 7j/7k cone full (two
#   export passes; measured on a third-party export of the same Main cone, 1,468,418 records, 61.6 GB):
#   con-ron parse ~10 min + check ~3.6 min on 32 workers, 45.4 GB RSS; nanoda 47 min on 64 threads, 75.1 GB RSS.
#   lean4export on Main (v7.16, measured on host #2): maxrss 151.6-154.0 GiB (3 runs, MemoryMax 200G), 3.7-4.6 h wall
#   (v7.5 model was ~130 GB anonymous; maxrss also counts the mmapped .olean pages, ~90 GiB of files on disk).
#   v7.5 default (decoupled): per pass, first the export stage (lean4export + zstd, ~3.7-4.6 h, need 170 GiB), then the check
#   stage (nanoda 76 GiB / con-ron 46 GiB); disk: one temp at a time, ~10.6 GB (zstd -3; estimate CONE_TMP_GIB=14 GiB),
#   step 7 refuses with less than CONE_TMP_GIB + FLOOR_GB free on $ROOT. Full-mode SBX_MEM default 200G (every step-7
#   sandbox except the 7f tiers; set SBX_MEM to override); each stage refuses to run unless MemAvailable >= its need;
#   step 7 refuses unless SBX_MEM, MemTotal and MemAvailable are >= the largest stage need (RAM_NEED_GIB = export stage,
#   RAM_NEED_CKA_GIB / RAM_NEED_CKB_GIB = nanoda / con-ron stage, to override).
#   --direct-pipe (v7.4 route, no temp): exporter and checker at the same time: SBX_MEM default 230G,
#   need 215 GiB per pass (v7.16; not measured on Main).
#   7k env full (con-ron --olean Main, informational): a capacity decline is expected; capped by CONRON_ENV_SEC (default
#   21600 s for Main). Small mode 7i-7k: a few minutes, <= 8 GB.
#   v7.6: expstream stage on pass A's temp: Main ~1 h 45 min (single thread; 1 h 41 min / 36.4 GB RSS on a third-party
#   export of the same cone), need RAM_NEED_CKE_GIB (default 38 for Main, 8 for Statements); Statements ~40 s.
# vm.max_map_count: Lean v4.33.1 mmaps every imported .olean (part); measured ~52.6k maps for Mathlib+core plus 1 per
#   imported project module; Main imports ~175k project modules => ~228k maps. Full mode requires >= 262144
#   (--set-map-count N sets it with sysctl -w, host-wide, not persisted). Ubuntu 22.04's default is 65530 -> the full build
#   fails with "failed to read file '...olean'" once a module imports more than ~13k project modules.
#   ALTERNATIVE (no host change): --oleanguard preloads oleanguard.so into lake/lean/leanchecker; it keeps every
#   process below 56,000 mmapped artifact parts (the rest go through Lean's own malloc+read fallback), so only
#   vm.max_map_count >= 64000 is needed. Cost: anonymous RAM = bytes of the non-mmapped parts (model: ~47 GB for Main,
#   35-60 GB; measured byte-identical .olean/.ilean/.c and leanchecker results on the modules tested).
# MIRROR PATH: --mirrorpath builds with the project visible at /home/ubuntu/grh/src/lean inside the sandbox only (host /home
#   untouched; ProtectHome=tmpfs + bind mount), which makes the .olean files byte-comparable with MIT's manifest (7h).
#
# Options:
#   --root DIR          everything lives here (default /srv/rh-repro; must not be under /home, /root, /tmp, /var/tmp, /run)
#   --bu USER           unprivileged build user, created if missing (default rhbuild)
#   --small             test mode: build only `Statements`, verify in small mode, --wait implied, disk need 25 GB,
#                       low vm.max_map_count allowed (Statements imports only Mathlib)
#   --target T          lake target for step 6 (repeatable; default: all default targets of the archive)
#   --steps A-B         run only steps A..B (default 0-7), e.g. --steps 7-7 after a detached full build
#   --prior-unit NAME   v7.11, step 7: NAME is an earlier build unit that wrote into this tree before UNIT (repeatable,
#                       in launch order; e.g. a smoke-test unit and an interrupted run before a resume).
#                       Every file under .lake/build/lib/lean must be newer than the first declared unit's launch
#   --parts-dir DIR     copy lean.tar.gz.part01..14 from DIR instead of downloading (hashes still enforced)
#   --elan-asset F      local elan-x86_64-unknown-linux-gnu.tar.gz (hash still enforced)
#   --lean-asset F      local lean-4.33.1-linux.tar.zst (hash still enforced)
#   --deps-from DIR     copy .lake/packages from an existing project dir DIR (= .../lean) instead of cloning;
#                       `lake exe cache get` still runs (no-op if complete) unless --no-cache-get; all checks enforced
#   --no-cache-get      skip `lake exe cache get` (only with --deps-from/--deps-bind)
#   --deps-bind DIR     TEST ONLY (saves 7.5 GB): read-only bind-mount DIR/.lake/packages (must already be root-owned
#                       and read-only) instead of copying; implies --no-cache-get; all other checks enforced.
#                       Undo afterwards: umount $ROOT/work/lean/.lake/packages
#   --set-map-count N   raise vm.max_map_count to N if lower (your host, your decision)
#   --oleanguard        LD_PRELOAD oleanguard.so in the build (launcher OLEANGUARD=1) and in step 7; full mode then needs
#                       only vm.max_map_count >= 64000 (no sysctl), at the RAM cost above
#   --mirrorpath        build at MIRROR_DIR inside the sandbox (launcher MIRRORPATH=1; default /home/ubuntu/grh/src/lean,
#                       change with --mirror-dir DIR, must be below /home/<x>/); enables 7h
#   --mit-manifest F    local copy of MIT's project-oleans.sha256 (sha256 still enforced); default with --mirrorpath:
#                       download https://math.mit.edu/~drew/grh/project-oleans.sha256 in step 7h
#   --wait              block in step 6 until the build ends, then run step 7
#   --fresh             also run `leanchecker --fresh` on the root module in 7f (small: Statements ~31 min; full: >1 day)
#   --no-indep          skip 4b and 7i-7k (no Rust toolchain, no independent kernels). A pass is then explicitly NOT a
#                       soundness verdict (printed in VERIFY.txt)
#   --direct-pipe       v7.5: 7j/7k cone use v7.4's route (lean4export streamed straight into the checker, no temp file;
#                       needs the RAM of exporter + checker at once). Default: decoupled via a zstd temp file.
#                       v7.6: refused for root Main (the expstream stage needs the temp); Statements: expstream not run
#   --self-test         v7.7: required to run with any RH_TEST_* knob in the environment (otherwise exit 64).
#                       The run is a TEST: VERIFY.txt says "TEST RUN ... NOT A VERDICT", no SCOPE line, exit 3 if no check
#                       failed (1 if one did). Knobs: RH_TEST_CORRUPT_TEMP=A|B, RH_TEST_SWAP_ROOTS_B=1,
#                       RH_TEST_MODIFY_REF=1, RH_TEST_PP_EXTRA=NAME, RH_TEST_FAKE_CONRON_ENV=invalid|err3|capacity|timeout|killwrap
#                       v7.8: RH_TEST_EMPTY_CLOSURE=1, RH_TEST_ABORT_STEP7=1. v7.8: the per-call variables
#                       RUN_RW SBX_OOM SBX_SEC SBX_CWD SBX_LEAN_PATH may not be inherited: exit 64, or unset with --self-test
#                       v7.12: RH_TEST_7H=other|alt|third (7h on a manifest copy: another file differs / the exception
#                       matches pin B / the exception has a third hash; expected FAIL / PASS+INFO / FAIL)
#                       v7.9: nor HIDE_PATHS OLEANGUARD_MAX_MAPS OLEANGUARD_RESERVE OLEANGUARD_VERBOSE
#                       OLEANGUARD_MIN_BYTES MIN_MAP_COUNT JANITOR TEAM_UNITS RB_SELF_TEST (same rule)
#   Environment (v7.9): the script runs under bash -p and re-executes itself under env -i with
#        PATH=/usr/sbin:/usr/bin:/sbin:/bin, HOME of the caller, LANG=C.UTF-8 and only the knobs listed below (plus RH_TEST_*
#        with --self-test); every other inherited variable is dropped (names printed). Refused (exit 64): BASH_ENV, ENV,
#        BASH_FUNC_* (exported functions), SHELLOPTS, BASHOPTS, LD_*. Start it with plain sudo (no -E).
#   Env: CPUS (default all), MEM (180G), FLOOR_GB (10), UNIT (rh-repro-build), POLITE (0), ELAN_HOME ($ROOT/elan),
#        CONRON_ENV_SEC (v7.3: time cap of 7k env; default: none for Statements, 21600 for Main), plus
#        POLITE_* knobs of the watchdog. Step 7: SBX_MEM (every step-7 sandbox except the 7f tiers; default 64G, full
#        mode (root Main) v7.16: 200G, with --direct-pipe 230G), RAM_NEED_GIB (v7.16: need of the export stage of 7j/7k
#        cone, default 170 for Main, 8 for Statements; with --direct-pipe: per-pass need, 215 for Main), RAM_NEED_CKA_GIB /
#        RAM_NEED_CKB_GIB (v7.5: need of the nanoda / con-ron stage, default 76 / 46 for Main, 8 for Statements),
#        RAM_NEED_CKE_GIB (v7.6: need of the expstream stage, default 38 for Main, 8 for Statements),
#        CONE_TMP_GIB (v7.5: estimate of one compressed temp, default 14 for Main, 1 for Statements), ZSTD_LEVEL (3),
#        LEAN_NUM_THREADS (threads of each step-7 lean process, default = number of CPUS; performance only),
#        7f: LC_JOBS (max
#        concurrency, default min(nproc, 64)), LC_MEM (memory of each tier unit, default SBX_MEM as given, else 64G), LC_FILL (0.7: share of
#        LC_MEM the per-process estimates may add up to), LC_RETRY_MEM (memory of the serial OOM-retry unit, default MEM),
#        LC_ROUTE (v7.15: short = the 7f roots as /mnt/p, /mnt/0.., /mnt/t bind mounts inside each lc unit (default);
#        long = the real paths, as v7.14).
# ---- end of help
# v7.9: bash privileged mode (-p, from the first line): BASH_ENV/ENV are not read and no shell function is
# imported from the environment, so no inherited definition can shadow a command of the host-side checks. A start as
# `bash reproduce.sh` (first line ignored) re-executes the file under bash -p (only keywords are used before this point)
if [[ ! -o privileged ]]; then
  if [[ -f ${BASH_SOURCE[0]:-} ]]; then exec /bin/bash -p -- "${BASH_SOURCE[0]}" "$@"; fi
  echo "refused: start reproduce.sh from a file (it re-executes itself under bash -p; v7.9, AUDIT §T T-3)" >&2; exit 64
fi
set -euo pipefail
umask 022
ENV_FIXPATH=/usr/sbin:/usr/bin:/sbin:/bin; PATH=$ENV_FIXPATH; hash -r
# v7.3: this script's own sha256 and size, printed as the first console line and the first line of VERIFY.txt
SELF=$(realpath -e -- "${BASH_SOURCE[0]:-}" 2>/dev/null || true)
if [ -n "$SELF" ] && [ -f "$SELF" ]; then SELF_LINE="reproduce.sh sha256 $(sha256sum < "$SELF" | cut -c1-64) size $(stat -c %s -- "$SELF") B file $SELF"
else SELF_LINE="reproduce.sh sha256 unavailable (not run from a regular file)"; fi
# v7.9: environment allow-list. env_scan reads the real environment (env -0, NUL-separated: also names
# bash itself cannot show) and sorts every name into: BAD (refused, exit 64), TEST (RH_TEST_*, only with --self-test),
# INT (internal per-call variables and the launcher's former knobs: refused, or unset with --self-test), KEEP (documented
# knobs, passed on), EXTRA (anything else, incl. PATH/HOME/LANG with other values: dropped by the env -i re-exec)
ENV_ALLOW='CPUS MEM FLOOR_GB UNIT POLITE POLITE_CORES POLITE_N POLITE_CPUS POLITE_MEMHIGH ELAN_HOME CONRON_ENV_SEC SBX_MEM RAM_NEED_GIB RAM_NEED_CKA_GIB RAM_NEED_CKB_GIB RAM_NEED_CKE_GIB CONE_TMP_GIB ZSTD_LEVEL LC_JOBS LC_MEM LC_FILL LC_RETRY_MEM LC_ROUTE LEAN_NUM_THREADS'
ENV_REFUSE='RUN_RW SBX_OOM SBX_SEC SBX_CWD SBX_LEAN_PATH SBX_PROPS HIDE_PATHS OLEANGUARD_MAX_MAPS OLEANGUARD_RESERVE OLEANGUARD_VERBOSE OLEANGUARD_MIN_BYTES MIN_MAP_COUNT JANITOR TEAM_UNITS RB_SELF_TEST'
ENV_HOME=$(/usr/bin/getent passwd "$(/usr/bin/id -u)" | /usr/bin/cut -d: -f6 || true); ENV_HOME=${ENV_HOME:-/}
# v7.10: ignored signals survive exec (bash cannot un-ignore a signal ignored at entry; an ignored SIGPIPE is
# the condition that tee --output-error=exit guards against); the re-exec below resets every signal to its default (env --default-signal)
# measured in a child process (/usr/bin/cat's own status, a synchronous command substitution): bash itself ignores SIGQUIT
# internally (children get the default); mawk ignores SIGPIPE itself (measured), so no awk here
sig_ign() { local s l; s=$(/usr/bin/cat /proc/self/status 2>/dev/null) || { echo unknown; return 0; }
  while IFS= read -r l; do [[ $l == SigIgn:* ]] || continue; l=${l#SigIgn:}; echo "${l//[[:space:]]/}"; return 0; done <<< "$s"; echo unknown; }
ENV_SIGIGN=$(sig_ign); ENV_SIG0=0000000000000000
env_scan() { local e n v; ENV_BAD=; ENV_TEST=; ENV_INT=; ENV_EXTRA=; ENV_NAMES=; ENV_KEEP=()
  while IFS= read -r -d '' e; do n=${e%%=*}; v=${e#*=}; ENV_NAMES+=" $n"
    case $n in
      BASH_ENV|ENV|BASH_FUNC_*|SHELLOPTS|BASHOPTS|LD_*) ENV_BAD+=" $n";;
      RH_TEST_*) if [[ $n =~ ^[A-Z0-9_]+$ ]]; then ENV_TEST+=" $n"; ENV_KEEP+=("$e"); else ENV_EXTRA+=" $n"; fi;;
      PWD|OLDPWD|SHLVL|_) ;;
      PATH) [ "$v" = "$ENV_FIXPATH" ] || ENV_EXTRA+=" PATH";;
      HOME) [ "$v" = "$ENV_HOME" ] || ENV_EXTRA+=" HOME";;
      LANG) [ "$v" = C.UTF-8 ] || ENV_EXTRA+=" LANG";;
      *) if [[ " $ENV_REFUSE " == *" $n "* ]]; then ENV_INT+=" $n"
         elif [[ " $ENV_ALLOW " == *" $n "* ]]; then ENV_KEEP+=("$e")
         else ENV_EXTRA+=" $n"; fi;;
    esac; done < <(/usr/bin/env -0)
  ENV_BAD=${ENV_BAD# }; ENV_TEST=${ENV_TEST# }; ENV_INT=${ENV_INT# }; ENV_EXTRA=${ENV_EXTRA# }; ENV_NAMES=${ENV_NAMES# }; }
env_clean() { [ -z "$ENV_BAD$ENV_INT$ENV_EXTRA" ] && [ "${PATH-}" = "$ENV_FIXPATH" ] && [ "${HOME-}" = "$ENV_HOME" ] && [ "${LANG-}" = C.UTF-8 ]; }
ENV_REEXEC=0; ENV_UNSET=
if [ "${1-}" = --env-reexec ]; then ENV_REEXEC=1; ENV_UNSET=${2-}; shift 2 || true
  ENV_RE='^[A-Z0-9_ ]*$'; [[ $ENV_UNSET =~ $ENV_RE ]] || { echo "refused: bad --env-reexec argument" >&2; exit 64; }; fi
ENV_SELFTEST=0; for a in "$@"; do [ "$a" != --self-test ] || ENV_SELFTEST=1; done
env_scan
if [ -n "$ENV_BAD" ]; then echo "refused: $ENV_BAD in the environment: a startup file, an exported shell function or a loader variable could change what the host-side checks run (v7.9, AUDIT §T T-3). Start with plain sudo (no -E) from a clean shell" >&2; exit 64; fi
if [ -n "$ENV_TEST" ] && (( ! ENV_SELFTEST )); then echo "refused: test knob(s) in the environment: $ENV_TEST. RH_TEST_* knobs are accepted only with --self-test, which marks the run TEST (not a verdict; exit 3 if no check fails) (v7.7, AUDIT §R R-2)" >&2; exit 64; fi
# v7.8 + v7.9: variables the script sets per call (extra read-write sandbox binds, OOM policy,
# time cap, cwd, LEAN_PATH) and the launcher's former knobs (/data hide list, oleanguard limits/statistics, map-count floor,
# janitor, polite-mode unit list) must not come from the operator's environment
if [ -n "$ENV_INT" ] && (( ! ENV_SELFTEST )); then echo "refused: internal per-call variable(s) or launcher knob(s) in the environment: $ENV_INT. They change every step-7 sandbox (e.g. RUN_RW = extra read-write binds) or the build sandbox (e.g. HIDE_PATHS) and are set by the script / fixed in the launcher; unset them (v7.8/v7.9, AUDIT §S S-2, §T T-2)" >&2; exit 64; fi
if ! env_clean || [ "$ENV_SIGIGN" != "$ENV_SIG0" ]; then
  (( ! ENV_REEXEC )) || { echo "FATAL: environment still not clean after the env -i re-exec (BAD '$ENV_BAD' INT '$ENV_INT' EXTRA '$ENV_EXTRA' SigIgn $ENV_SIGIGN)" >&2; exit 70; }
  [ -n "$SELF" ] && [ -f "$SELF" ] || { echo "refused: cannot re-execute under env -i (not run from a regular file)" >&2; exit 64; }
  echo "environment (reproduce.sh v7.17; AUDIT §T T-2, §U U-2): re-executing under env -i --default-signal with the allow-list (PATH, HOME, LANG fixed); dropped: ${ENV_EXTRA:-none}${ENV_INT:+; unset (--self-test): $ENV_INT}; ignored signals at entry SigIgn $ENV_SIGIGN (reset to default)" >&2
  exec /usr/bin/env -i --default-signal PATH="$ENV_FIXPATH" HOME="$ENV_HOME" LANG=C.UTF-8 "${ENV_KEEP[@]}" /bin/bash -p -- "$SELF" --env-reexec "$ENV_INT" "$@"
fi
# ---------------------------------------------------------------- options
ROOT=/srv/rh-repro; BU=rhbuild; SMALL=0; TARGETS=(); PRIOR=(); STEPS=0-7; PARTS_DIR=; ELAN_ASSET=; LEAN_ASSET=; DEPS_FROM=
CACHE_GET=1; DEPS_BIND=; SET_MMC=; WAIT=0; FRESH=0; INDEP=1; OLEANGUARD=0; MIRRORPATH=0; MIRROR_DIR=/home/ubuntu/grh/src/lean; MIT_MANIFEST=; DIRECT_PIPE=0; SELFTEST=0
while [ $# -gt 0 ]; do case "$1" in
  --root) ROOT=$2; shift 2;; --bu) BU=$2; shift 2;; --small) SMALL=1; WAIT=1; shift;; --target) TARGETS+=("$2"); shift 2;;
  --prior-unit) [[ ${2-} =~ ^[A-Za-z0-9][A-Za-z0-9_.-]*$ ]] || { echo "--prior-unit: bad unit name '${2-}'" >&2; exit 64; }; PRIOR+=("$2"); shift 2;;
  --steps) STEPS=$2; shift 2;; --parts-dir) PARTS_DIR=$2; shift 2;; --elan-asset) ELAN_ASSET=$2; shift 2;;
  --lean-asset) LEAN_ASSET=$2; shift 2;; --deps-from) DEPS_FROM=$2; shift 2;; --deps-bind) DEPS_BIND=$2; CACHE_GET=0; shift 2;; --no-cache-get) CACHE_GET=0; shift;;
  --set-map-count) SET_MMC=$2; shift 2;; --wait) WAIT=1; shift;; --fresh) FRESH=1; shift;; --no-indep) INDEP=0; shift;;
  --oleanguard) OLEANGUARD=1; shift;; --mirrorpath) MIRRORPATH=1; shift;; --mirror-dir) MIRROR_DIR=$2; shift 2;;
  --mit-manifest) MIT_MANIFEST=$(realpath -e "$2"); shift 2;;
  --cone-dir) echo "--cone-dir was removed in v7.4: the cone export is streamed twice and never stored" >&2; exit 64;;
  --direct-pipe) DIRECT_PIPE=1; shift;;
  --self-test) SELFTEST=1; shift;;
  --env-reexec) echo "--env-reexec is internal (first argument of the script's own re-exec only)" >&2; exit 64;;
  -h|--help) sed -n '2,/^# ---- end of help/p' "$0" | sed '$d'; exit 0;;
  *) echo "unknown option $1" >&2; exit 64;; esac; done
(( SMALL )) && [ ${#TARGETS[@]} -eq 0 ] && TARGETS=(Statements)
# v7.7: test knobs change what step 7 checks (one of them replaces 7k env by a fake); they are accepted only
# with --self-test, and such a run is never a verdict (TEST line in VERIFY.txt, no SCOPE line, exit 3 with 0 failed checks)
TESTVARS=$ENV_TEST   # v7.9: refused above (before the re-exec) unless --self-test
# v7.8: variables the script sets per call (extra read-write sandbox binds, OOM policy, time cap, cwd,
# LEAN_PATH) must not come from the operator's environment, where they would apply to every call that does not set them
INTVARS=$ENV_UNSET   # v7.9: refused above unless --self-test; with it they were left out of the env -i re-exec (named here)
TESTMARK=; (( SELFTEST )) && TESTMARK="TEST RUN (--self-test; RH_TEST_* knobs: ${TESTVARS:-none}; inherited internal variables unset: ${INTVARS:-none}) — NOT A VERDICT"
S0=${STEPS%-*}; S1=${STEPS#*-}
step() { (( $1 >= S0 && $1 <= S1 )); }
ROOT=$(realpath -m "$ROOT")
ELAN_HOME=${ELAN_HOME:-$ROOT/elan}
ADMIN=$ROOT/admin; LOGS=$ROOT/logs; W=$ROOT/work/lean; SRC=$ROOT/src/lean; VER=$ROOT/verify
LEAN_VER=4.33.1; TC=$ELAN_HOME/toolchains/leanprover--lean4---v$LEAN_VER
NPROC=$(nproc); CPUS=${CPUS:-0-$((NPROC-1))}; MEM=${MEM:-180G}; FLOOR_GB=${FLOOR_GB:-10}
UNIT=${UNIT:-rh-repro-build}; POLITE=${POLITE:-0}
NCPU=$(python3 -c 'import sys
n=0
for p in sys.argv[1].split(","):
    a,_,b=p.partition("-"); n+=int(b or a)-int(a)+1
print(n)' "$CPUS")
LC_JOBS=${LC_JOBS:-$(( NCPU < 64 ? NCPU : 64 ))}; LC_MEM=${LC_MEM:-${SBX_MEM:-64G}}; LC_FILL=${LC_FILL:-0.7}; LC_RETRY_MEM=${LC_RETRY_MEM:-$MEM}
LC_ROUTE=${LC_ROUTE:-short}; case $LC_ROUTE in short|long) ;; *) echo "refused: LC_ROUTE=$LC_ROUTE (allowed: short, long; v7.15)" >&2; exit 64;; esac
EXPECT=9631b4f020199e580ba86178cb56c6e9b09f690c2369a80dc4334aa93f49c7fc
ELAN_VER=v4.4.0; ELAN_SHA=0e8250aa2be86c7af929ade68db617af9edc8b9ccf6eaf5ece228250d0d032e2
LEAN_SHA=890afd185370f85666025b883914ab4f4b339136f8c96167b69cfb62aecaf235
SRC_MANIFEST_SHA=859c80e3fe4912ad9e18ad359edbfdc62fb845ad340add30b5caa0fdc74d2ee1   # LC_ALL=C sort -k2 of "sha256  ./path", 175,190 files
DEPS_OLEAN_SHA=870168f21ce3ddd01204e87d2903da876b8c8dd8944d1b78148d16e590c9017f     # 52,160 lines ".lake/packages/**.olean*"
N_ENTRIES=175190; N_LEAN=175187
OLEANGUARD_SO_SHA=3a6ee187c98e2f33eafe67842c19dab7ec43adccd37136386cbd598aa2f3780b   # = the hash pinned in run-build.sh v6/v7
OLEANGUARD_C_SHA=f574032f4cdd181643b1ffe6a03cf1ea6f6ff45bc5817f101183ff3d82b54f66    # its source (gcc 11.4.0 -O2 -shared -fPIC ... -ldl, glibc 2.35)
MIT_URL=https://math.mit.edu/~drew/grh/project-oleans.sha256
MIT_SHA=375cbee2fc3fc0f5088ef2e6dc9a5ac5530924310dc62422ec65aac9dc4c1d25            # = entry in MIT's SHA256SUMS, 175,187 lines (fetched 2026-11-21)
# v7.12: the one module Lean v4.33.1 compiles non-deterministically (lean4#15498) and its two pinned hashes.
#   A = its entry (l.151574) in the MIT_SHA manifest; B = its entry in MIT's sandbox-project-oleans.sha256 (sha256 =
#   MIT_SANDBOX_SHA = its SHA256SUMS entry; fetched 2026-11-22T04:14Z), which equals
#   the MIT_SHA manifest in the other 175,186 lines (diff of the two, sorted by path: exactly this line).
LOCMODEL_PATH=./Formalism/LocalToGlobal/SiegelLatticeTheory/CokernelGLCounts/RankPointCounts/LocModel.olean
LOCMODEL_A=b55278e22939409c55d8085f8b9d26431b3bef5132a5b07166ec8fd4c4092ae4
LOCMODEL_B=612ca2f7fae47c832214d298427ec1fcdf7f35861402f7b9de200042801afda7
MIT_SANDBOX_SHA=51319e37e06fd80dc16cdbe3380e13967603cc36d529389f835ca48076c24859
OGMAX=56000
# 4b pins: rustup-init 1.29.3 asset, Rust toolchain, checker source commits
RUSTUP_URL=https://static.rust-lang.org/rustup/archive/1.29.3/x86_64-unknown-linux-gnu/rustup-init
RUSTUP_SHA=b1c8cb14e30889e7e2999e6b69e62d9e9b9ffc0f4df8180564d306d9680e6c55; RUST_VER=1.100.0
NANODA_URL=https://github.com/ammkrn/nanoda_lib;     NANODA_REV=0da9f98feadd3a0a2ef4b3dbcf52a298a6fef929
CONRON_URL=https://github.com/leanprover/con-ron;    CONRON_REV=de06320fcdce1ee999bb7a751725e5840d54c3fe
EXPORT_URL=https://github.com/leanprover/lean4export; EXPORT_REV=15f6055e299ad5b89345e533cc2192f4cc00f659
# reference-host binaries (information only, see 4b): the audit binaries on the reference host (v7.4: con-ron is not
# listed: this script's con-ron carries two patches and has no reference binary; con-ron builds are not bit-reproducible)
REF_BIN_SHA="nanoda_bin=1abeca8a573599ea0ec18856fe31e339018a834593c2d27ef9528f6fd86aef4d lean4export=805ab4cc6a88dcef109644d201c3142261f524aecaf58b04913a9f029e21e9b5"
CHECKERS="nanoda_bin con-ron lean4export depcone"
# v5 hard pins: the Rust toolchain rustup installs for 1.100.0 (official dist tarballs) and lean4export
RUSTC_COMMIT=0ef1bc386059596dada8fb65b50425aab2ea637a      # rustc -vV commit-hash of 1.100.0 (2026-11-09)
RUST_TC_SHA="bin/rustc=5073422953727c9427a76b7fce03aa9404da46315e5a1e4965389512a41e8db0 bin/cargo=84d55d77232a921da96bcf2e1f78532ef5c5221803aae4448d9e220d48ebd808 lib/librustc_driver-62d0ff9ea62999cc.so=20629597820a2c395b11ffa497fd1d0a7967583694e3766158f58c32b5e538da lib/libLLVM.so.23.1-rust-1.100.0-stable=517f2e2d3762ccd6fe742c1b2fc720f447777c2589c99f58e7d12bfacf7b908c lib/libLLVM-23-rust-1.100.0-stable.so=e3e226265d9c9fc7e1367eafcfad701d62cffedf97274f41f6dff420f00a340d"
# v6: the whole toolchain tree: sha256 of the sorted listing "F <sha256> <path>" / "L <path> -> <target>" / "D <path>"
# (rust_tc_check below) of $CK/rustup/toolchains/1.100.0-x86_64-unknown-linux-gnu as rustup-init 1.29.3 installs it here
# (--profile minimal), measured on the reference host. The audit's "stable" install of the same 1.100.0 has
# the same 174 entries and differs only in rustup's metadata file lib/rustlib/components (component order)
# v7.1: that order also varies between two fresh installs (same 3 lines, different order), so the
# listing records lib/rustlib/components as "S <sha256 of its sorted non-empty lines> <path>"; all other entries as before.
# Same 174 entries; pin re-derived from both test listings (both give it); v7's pin was b87616b0...
RUST_TREE_SHA=8bc94a3a6bdf292081fc52c0b5753034e8cc660a179d8640c2d296d3d7def46d; RUST_TREE_N=174
EXPORT_BIN_SHA=805ab4cc6a88dcef109644d201c3142261f524aecaf58b04913a9f029e21e9b5   # lean4export 15f6055e built with v4.33.1
# 7j reference for root module Statements: this root order, the 29 built-ins of nanoda-cone.sh
STMT_RC="RiemannHypothesis RiemannZetaZerosOnLine DirichletLNonvanishingRightOfHalf DirichletLZerosOnLine PrimitiveDirichletLZerosOnLine"
STMT_EXPORT_SHA=d40a22478698adfed6d40cde6ea945ff9408e1a0f741fd61b2555ec4acea8bf6; STMT_EXPORT_BYTES=350783695; STMT_NDECL=53716
CONRON_STMT_N=750226   # v6: con-ron --verified --olean Statements "accepted 750226 declarations"
# v7.3: con-ron stack patch (embedded; one line of crates/con-ron/src/driver.rs: STACK_BYTES 1<<30 -> 1<<36)
CONRON_PATCH_SHA=3114e07d64f349b3537e53dcfcc915f611c23dd125d123662eb7f49961051b68
CONRON_DRIVER_SHA=4453b0db1f3aebcdb3996dd2ba87115013278f0188c14317dd0ef35d80229093          # driver.rs at de06320f
CONRON_DRIVER_PATCHED_SHA=ba0ae99a153442a38795b25f2c7a66e062d23ca76d20c1a1a2e7d97eb02d176a  # driver.rs after the patch
CONRON_STMT_CONE_N=51686   # stack-patched con-ron --verified on the Statements cone export d40a2247...: "accepted 51686 declarations"
STMT_MOD1_SHA=be38a00cf0af7a7249d4ff6c6ef5622617688523351691aedf21ac6473f35143   # that export, line 3,000,001 fn/arg exchanged
# v7.4: second con-ron patch (embedded): parse_export_stream_d accepts a FIFO as well as a regular file
CONRON_FIFO_PATCH_SHA=84810dbe22e0923f6ecdcff87422249e98c1f7d27264d51cce5c3b6a1a99c975
CONRON_DRIVER_FINAL_SHA=b1392901056da75351aea56c30b25f5b5f8fc5924f20f4d7180b977398b15ddf   # driver.rs after both patches
OGB_BUDGET_MAX=50000       # export pass B: oleanguard keeps at most min(this, artifacts/2) artifact files mmapped (pass A: OGMAX - 2100)
# --direct-pipe (v7.4 route): RAM per export pass on Main (GiB) = lean4export on Main + the checker on its stream
# v7.16: 195 -> 215, 210G -> 230G (exporter measured 154.0 GiB vs 135 modelled; +19 GiB, rounded up)
RAM_NEED_GIB_PIPE_MAIN=215; SBX_MEM_PIPE_MAIN=230G
# v7.5 default (decoupled): RAM per stage on Main (GiB): export stage (lean4export + zstd), nanoda stage, con-ron
# stage; one compressed temp (GiB) on $ROOT's disk at a time; zstd level of the temp
# v7.16: export stage 135 -> 170 GiB (measured lean4export maxrss max 161,491,468 kB = 154.0 GiB, x1.10),
# SBX_MEM 150G -> 200G (all three measured Main exports ran under MemoryMax 200G). Temp measured 9,740,402,246 B (zstd -3).
RAM_NEED_GIB_MAIN=170; RAM_NEED_CKA_GIB_MAIN=76; RAM_NEED_CKB_GIB_MAIN=46; SBX_MEM_MAIN=200G; CONE_TMP_GIB_MAIN=14
# v7.6: expstream stage on pass A's temp (36,370,452 KiB maxrss on the Main cone);
# expstream.py pinned; its reference = digests of the pinned Statements cone export (count STMT_NDECL)
RAM_NEED_CKE_GIB_MAIN=38
# v7.7: expstream.py v2 (embedded as lean/expstream.py): + name-structure check
EXPSTREAM_SHA=4027e558a220e8fe55055ffcdbfdbec9fe979409f1c9729fcf23103d0b074aec
# v7.7: 7g forged-name control = the audit's attack export B, rebuilt from control RhAuditAx
FORGED_BYTES=942990; FORGED_SHA=bfbfc18d64681396520cf696413d6c00a8e455dc49d345b881934cdcf7700a66
# v7.8: 7g forged-type control: C0 (sanity control) and C (genuine Quot.sound : False) = a reviewer's example
FORGEDT_C0_BYTES=942931; FORGEDT_C0_SHA=b48f4b792ac8fe8f9a1577cab2015ec2e516230ca0e54258a26743026a9775c8
FORGEDT_BYTES=943088; FORGEDT_SHA=1b1669527a6bb35ce8ac7624d4eed691b2df61affc414adf0df94bf8db04c6b7
# v7.9: the audit's tvariants.py (5 further forgeries of C0; sizes/sha256 of its outputs are pinned in step 7)
TV_SHA=5e3152700abb487db00876536cf291d2215ad7c7ae2afbc98b9e27691a5b9d6d
STMT_REF_FP=a00508f924e6ee7739228ac18c910f1f0119de45ddf0b22c351dfe0f7f49644c    # expstream fingerprint(all) of d40a2247... (= expdiff.py's)
STMT_REF_SHA=b5ec920d21e63ae086942a7fb2e82b211a7674aa8122cd0a474b00ecd09aa1b8   # sha256 of that reference file ("name digest" lines, export order)
ZSTD_LEVEL=${ZSTD_LEVEL:-3}
# v7.4: step 7's root module decides the RAM of 7j/7k cone. Each is one sandbox running lean4export on the root
# AND a checker on its stream at the same time (pass A: nanoda, 75.1 GB measured on the Main cone; pass B: con-ron, 45.4 GB;
# lean4export: 1.33 GB anon per GB of export measured).
ROOT7=Main; (( SMALL )) && ROOT7=Statements; [ ${#TARGETS[@]} -gt 0 ] && [[ " ${TARGETS[*]} " != *" Main "* ]] && ROOT7=Statements
# SBX7_MEM = MemoryMax of step 7's sandboxes (run()) unless a caller sets SBX_MEM for one unit (7f tiers); SBX_MEM itself
# keeps its meaning (if set: every sbx unit; if unset: steps 0-6 sandboxes use MEM)
if [ "$ROOT7" = Main ] && (( DIRECT_PIPE )); then SBX7_MEM=${SBX_MEM:-$SBX_MEM_PIPE_MAIN}; RAM_NEED_GIB=${RAM_NEED_GIB:-$RAM_NEED_GIB_PIPE_MAIN}
elif [ "$ROOT7" = Main ]; then SBX7_MEM=${SBX_MEM:-$SBX_MEM_MAIN}; RAM_NEED_GIB=${RAM_NEED_GIB:-$RAM_NEED_GIB_MAIN}
else SBX7_MEM=${SBX_MEM:-64G}; RAM_NEED_GIB=${RAM_NEED_GIB:-8}; fi
# v7.5: checker-stage needs and the temp estimate (decoupled route only); RAM_NEED_MAX = what step 7 needs at its start
if [ "$ROOT7" = Main ]; then RAM_NEED_CKA_GIB=${RAM_NEED_CKA_GIB:-$RAM_NEED_CKA_GIB_MAIN}; RAM_NEED_CKB_GIB=${RAM_NEED_CKB_GIB:-$RAM_NEED_CKB_GIB_MAIN}; CONE_TMP_GIB=${CONE_TMP_GIB:-$CONE_TMP_GIB_MAIN}
  RAM_NEED_CKE_GIB=${RAM_NEED_CKE_GIB:-$RAM_NEED_CKE_GIB_MAIN}
else RAM_NEED_CKA_GIB=${RAM_NEED_CKA_GIB:-8}; RAM_NEED_CKB_GIB=${RAM_NEED_CKB_GIB:-8}; CONE_TMP_GIB=${CONE_TMP_GIB:-1}; RAM_NEED_CKE_GIB=${RAM_NEED_CKE_GIB:-8}; fi
# v7.6: the expstream stage reads pass A's temp; the direct pipe has none
if [ "$ROOT7" = Main ] && (( DIRECT_PIPE )) && (( INDEP )) && (( S1 >= 7 )); then echo "--direct-pipe is refused for root Main (v7.6+): 7j's expstream stage (statement-cone identity, AUDIT §Q Q-2b) reads pass A's compressed temp, which the direct pipe does not write" >&2; exit 64; fi
for x in RAM_NEED_GIB RAM_NEED_CKA_GIB RAM_NEED_CKB_GIB RAM_NEED_CKE_GIB CONE_TMP_GIB FLOOR_GB; do [[ ${!x} =~ ^[0-9]+$ ]] || { echo "$x=${!x}: give a whole number of GiB" >&2; exit 64; }; done
[[ $ZSTD_LEVEL =~ ^[0-9]+$ ]] && (( ZSTD_LEVEL >= 1 && ZSTD_LEVEL <= 19 )) || { echo "ZSTD_LEVEL=$ZSTD_LEVEL: 1..19" >&2; exit 64; }
RAM_NEED_MAX=$RAM_NEED_GIB
if (( ! DIRECT_PIPE )); then for x in $RAM_NEED_CKA_GIB $RAM_NEED_CKB_GIB $RAM_NEED_CKE_GIB; do if (( x > RAM_NEED_MAX )); then RAM_NEED_MAX=$x; fi; done; fi
ROUTE=decoupled; (( DIRECT_PIPE )) && ROUTE=direct-pipe
gib_of() { local b; b=$(numfmt --from=iec "$1" 2>/dev/null) || b=x; if [[ $b =~ ^[0-9]+$ ]]; then echo $(( b / 1073741824 )); else echo x; fi; }
memavail_gib() { awk '/^MemAvailable:/ { printf "%d", $2 / 1048576 }' /proc/meminfo; }
memtotal_gib() { awk '/^MemTotal:/ { printf "%d", $2 / 1048576 }' /proc/meminfo; }
avail_gib() { local b; b=$(df -B1 --output=avail "$1" | tail -1); echo $(( b / 1073741824 )); }
SBX_MEM_GIB=$(gib_of "$SBX7_MEM")
# v7: root_chain WHAT PATH — PATH normalized (realpath -e = PATH), no component a symlink, every component root-owned;
# ancestors not group/other-writable unless sticky, PATH itself not group/other-writable (same rule as run-build v8)
root_chain() { local what=$1 p=$2 d u m
  [ -d "$p" ] && [ "$(realpath -e "$p")" = "$p" ] || die "$what=$p must be an existing directory given as its normalized path without symlinks"
  d=$p; while :; do [ ! -L "$d" ] || die "$what: $d is a symlink"; read -r u m < <(stat -c '%u %a' "$d")
    [ "$u" = 0 ] || die "$what: $d is owned by uid $u, not root"
    if [ "$d" = "$p" ]; then (( (8#$m & 8#022) == 0 )) || die "$what: $d is group/other-writable (mode $m)"
    elif (( (8#$m & 8#022) != 0 && (8#$m & 8#1000) == 0 )); then die "$what: ancestor $d is group/other-writable without sticky bit (mode $m): a non-root user could rename the path below it and substitute a symlink; choose a --root on a root-owned chain"; fi
    [ "$d" = / ] && break; d=$(dirname "$d"); done; }
work_not_writable() {  # refuse a work dir / project dir writable by the build user (it could rename lean/ and substitute inputs)
  local p; for p in "$ROOT/work" "$W" "$W/.lake"; do [ -e "$p" ] || continue
    runuser -u "$BU" -- test -w "$p" && die "$p is writable by $BU (must be root-owned; only $W/.lake/build and $ROOT/work/.home belong to $BU)"; done; return 0; }
die() { echo "FATAL: $*" >&2; exit 1; }
[ "$(id -u)" = 0 ] || die "run as root (it creates $BU and launches sandboxed systemd units)"
A=$ROOT; while [ ! -e "$A" ]; do A=$(dirname "$A"); done
[ "$A" = "$ROOT" ] || { [ "$(dirname "$A")" = "$A" ] || root_chain "existing ancestor of --root" "$A"; }
mkdir -p "$LOGS"; chmod 755 "$ROOT" "$LOGS"; root_chain ROOT "$ROOT"; root_chain LOGS "$LOGS"
RLOG=$LOGS/reproduce-$(date -u +%Y%m%dT%H%M%SZ).log
exec > >(tee -a "$RLOG") 2>&1
echo "== $SELF_LINE"
echo "== reproduce.sh v7.17 start $(date -u +%FT%TZ)${TESTMARK:+ $TESTMARK} host=$(hostname) root=$ROOT bu=$BU small=$SMALL steps=$STEPS targets=${TARGETS[*]:-<default>} cpus=$CPUS($NCPU) mem=$MEM indep=$INDEP oleanguard=$OLEANGUARD mirrorpath=$MIRRORPATH$( ((MIRRORPATH)) && echo " ($MIRROR_DIR)")"
taskset -cp "$CPUS" $$ >/dev/null; renice -n 19 -p $$ >/dev/null; ionice -c3 -p $$ || true
# v7.4: refuse up front (before a long build) if step 7's 7j/7k cone could not run with this SBX_MEM on this host
# v7.5: route decoupled (default): need = the largest stage (export stage, nanoda stage, con-ron stage); --direct-pipe: per pass
if step 7 && (( INDEP )); then
  if (( DIRECT_PIPE )); then echo "== v7.7 RAM plan for 7j/7k cone (root $ROOT7, route direct-pipe): need $RAM_NEED_GIB GiB per export pass (exporter + checker at once); step-7 sandbox memory SBX_MEM=$SBX7_MEM (${SBX_MEM_GIB} GiB); MemTotal $(memtotal_gib) GiB, MemAvailable now $(memavail_gib) GiB"
  else echo "== v7.7 RAM plan for 7j/7k cone (root $ROOT7, route decoupled): need export stage $RAM_NEED_GIB GiB, nanoda stage $RAM_NEED_CKA_GIB GiB, expstream stage $RAM_NEED_CKE_GIB GiB, con-ron stage $RAM_NEED_CKB_GIB GiB (one at a time; largest $RAM_NEED_MAX); step-7 sandbox memory SBX_MEM=$SBX7_MEM (${SBX_MEM_GIB} GiB); MemTotal $(memtotal_gib) GiB, MemAvailable now $(memavail_gib) GiB; temp (zstd -$ZSTD_LEVEL) estimate $CONE_TMP_GIB GiB + FLOOR_GB $FLOOR_GB on $ROOT's disk"; fi
  [[ $SBX_MEM_GIB =~ ^[0-9]+$ ]] || die "SBX_MEM=$SBX7_MEM: give a size such as 200G (needed for the RAM check of 7j/7k cone)"
  (( SBX_MEM_GIB >= RAM_NEED_MAX )) || die "SBX_MEM=$SBX7_MEM (${SBX_MEM_GIB} GiB) is below the $RAM_NEED_MAX GiB that the largest stage of 7j/7k cone needs for root $ROOT7 (route $ROUTE; BUILD.md §26). Set SBX_MEM >= ${RAM_NEED_MAX}G (or the RAM_NEED_* knobs, at your own risk)"
  (( $(memtotal_gib) >= RAM_NEED_MAX )) || die "this host has $(memtotal_gib) GiB RAM, below the $RAM_NEED_MAX GiB that the largest stage of 7j/7k cone needs for root $ROOT7 (route $ROUTE)"
fi
# sandbox runner: sbx NAME NET(0|1) "RW paths" "RO paths" CMD...  -> runs CMD as $BU via systemd-run, synchronous
sbx() { local name=$1 net=$2 rw=$3 ro=$4; shift 4; local a=() p c=$1; shift
  # systemd-run does not use -E PATH to find the executable: resolve toolchain tools to absolute paths here
  if [[ $c != */* ]]; then if [ -x "$TC/bin/$c" ]; then c=$TC/bin/$c; else c=$(command -v "$c"); fi; fi
  set -- "$c" "$@"
  [ "$net" = 0 ] && a+=(-p PrivateNetwork=yes -p IPAddressDeny=any)
  for p in $rw; do a+=(-p BindPaths="$p"); done; for p in $ro; do a+=(-p BindReadOnlyPaths="$p"); done
  [ -d /data ] && [[ "$ROOT" != /data/* ]] && a+=(-p TemporaryFileSystem=/data:ro)
  systemd-run --unit="rh-repro-$name" --wait --pipe --collect --quiet --uid="$BU" --gid="$BU" --working-directory="${SBX_CWD:-/}" \
    -p ProtectSystem=strict -p ProtectHome=yes -p PrivateTmp=yes -p PrivateDevices=yes -p NoNewPrivileges=yes \
    -p ProtectKernelTunables=yes -p ProtectControlGroups=yes "${a[@]}" "${SBX_PROPS[@]}" \
    -p Nice=19 -p IOSchedulingClass=idle -p AllowedCPUs="$CPUS" -p MemoryMax="${SBX_MEM:-$MEM}" -p MemorySwapMax=0 \
    -p TasksMax=4000 -p LimitNOFILE=65536 -p LimitCORE=0 -p RuntimeMaxSec="${SBX_SEC:-infinity}" -p OOMPolicy="${SBX_OOM:-stop}" \
    -E HOME="$ROOT/home" -E PATH="$TC/bin:/usr/bin:/bin" -E ELAN_HOME="$ELAN_HOME" -E TMPDIR=/tmp -E LANG=C.UTF-8 \
    -E LEAN_PATH="${SBX_LEAN_PATH:-}" -E LEAN_NUM_THREADS="${LEAN_NUM_THREADS:-$NCPU}" \
    -E GIT_CONFIG_COUNT=1 -E GIT_CONFIG_KEY_0=safe.directory -E GIT_CONFIG_VALUE_0="*" "${SBX_ENV[@]}" /bin/bash -c "$CDG" cdguard "$@"; }
SBX_ENV=(); SBX_PROPS=()
# v7.2 core-dump guard prefix (silent; exit 96 if coredump_filter cannot be set). No "${" in it (systemd-run expands those).
CDG='ulimit -c 0; echo 0 > /proc/self/coredump_filter || { echo "COREDUMP_FILTER: cannot set (refusing to run)" >&2; exit 96; }; exec "$@"'
as_bu() { runuser -u "$BU" -- env -i HOME="$ROOT/home" PATH=/usr/bin:/bin LANG=C.UTF-8 /bin/bash -c "$CDG" cdguard "$@"; }
# cd_guard_test LABEL: (1) a sandbox must report COREDUMP_FILTER=00000000 CORE_ULIMIT=0 (read by a child of the guarded
# shell, i.e. inherited); (2) a sandboxed python3 holding 512 MiB of random bytes is killed by SIGSEGV: no new or changed
# file in /var/crash or /var/lib/systemd/coredump may exceed CD_MAX_B (1 MiB). New files named for the build user's uid
# (the test's own reports) are deleted. Returns 0 iff (1) and (2) hold and the process did not exit normally.
CD_MAX_B=1048576
cd_guard_test() { local n=$1 o r=0 r2=0 pre post nw u f s bad=0 i
  o=$(SBX_CWD=/ sbx "cdv-$n" 0 "" "" /bin/sh -c 'echo "COREDUMP_FILTER=$(cat /proc/self/coredump_filter) CORE_ULIMIT=$(ulimit -c)"' 2>&1) || r=$?
  echo "core-dump guard ($n): sandbox says: $o (exit $r); host core_pattern: $(cat /proc/sys/kernel/core_pattern)"
  pre=$(find /var/crash /var/lib/systemd/coredump -maxdepth 1 -type f -printf '%p %s %T@\n' 2>/dev/null | LC_ALL=C sort)
  SBX_CWD=/ SBX_MEM=2G sbx "cdc-$n" 0 "" "" /usr/bin/python3 -I -c 'import os, signal; b = os.urandom(512 << 20); os.kill(os.getpid(), signal.SIGSEGV)' > /dev/null 2>&1 || r2=$?
  for i in 1 2 3 4 5 6; do sleep 5; pgrep -x apport >/dev/null || pgrep -f systemd-coredump >/dev/null || break; done
  post=$(find /var/crash /var/lib/systemd/coredump -maxdepth 1 -type f -printf '%p %s %T@\n' 2>/dev/null | LC_ALL=C sort)
  nw=$(LC_ALL=C comm -13 <(echo "$pre") <(echo "$post")); u=$(id -u "$BU")
  echo "core-dump guard ($n): crash test exit $r2 (non-zero expected); new/changed crash files: $(echo "$nw" | grep -c . || true)"
  while read -r f s _; do [ -n "$f" ] || continue; echo "  $f $s B"; (( s > CD_MAX_B )) && bad=1
    if [[ $f == *".$u."* ]] && ! grep -qF -- "$f " <<< "$pre"; then rm -f -- "$f" && echo "  (deleted: created by this test)"; fi
  done <<< "$nw"
  [ "$r" = 0 ] && [ "$o" = "COREDUMP_FILTER=00000000 CORE_ULIMIT=0" ] && [ "$r2" != 0 ] && [ "$bad" = 0 ]; }
hash_deps() { (cd "$W" && find .lake/packages -name '*.olean*' -print0 | LC_ALL=C sort -z | xargs -0 -P "$NCPU" -n 500 sha256sum | LC_ALL=C sort -k2); }

# ---------------------------------------------------------------- 0. host preflight, user, layout, admin scripts
if step 0; then echo "== step 0 $(date -u +%FT%TZ)"
  for t in curl git python3 zstd tar sha256sum systemd-run runuser findmnt taskset sysctl xargs diff cmp; do command -v $t >/dev/null || die "missing tool $t (apt-get install -y curl git python3 zstd)"; done
  if (( INDEP )); then command -v cc >/dev/null || die "missing a C compiler/linker 'cc' for the Rust checkers in 4b (apt-get install -y gcc), or use --no-indep"; fi
  [ -f /sys/fs/cgroup/cgroup.controllers ] || die "cgroup v2 required"
  case "$ROOT/" in /home/*|/root/*|/tmp/*|/var/tmp/*|/run/*) die "ROOT must not be under /home /root /tmp /var/tmp /run (sandbox hides them)";; esac
  mkdir -p "$ROOT"; chown root:root "$ROOT"; chmod 755 "$ROOT"
  FREE_GB=$(( $(df -B1 --output=avail "$ROOT" | tail -1) / 1000000000 ))
  if (( SMALL )); then NEED=25; else NEED=170; fi
  echo "free on $(findmnt -n -o TARGET --target "$ROOT"): $FREE_GB GB (need >= $NEED GB; full build: inputs ~11 + output ~135-145 + floor $FLOOR_GB)"
  (( FREE_GB >= NEED )) || die "not enough disk: $FREE_GB GB < $NEED GB (recommend a 200 GB disk for the full build)"
  MMC=$(sysctl -n vm.max_map_count); echo "vm.max_map_count=$MMC"
  if [ -n "$SET_MMC" ] && (( MMC < SET_MMC )); then sysctl -w vm.max_map_count="$SET_MMC"; MMC=$(sysctl -n vm.max_map_count); fi
  if (( OLEANGUARD )); then
    (( MMC >= OGMAX + 8000 )) || die "--oleanguard needs vm.max_map_count >= $((OGMAX + 8000)), have $MMC"
    echo "--oleanguard: vm.max_map_count=$MMC is enough (oleanguard keeps each process below $OGMAX mapped parts; RAM cost, see header)"
  elif (( MMC < 262144 )); then
    (( SMALL )) && echo "WARNING: vm.max_map_count=$MMC < 262144: fine for --small (Statements), NOT for the full build" \
                || die "vm.max_map_count=$MMC < 262144 (full build needs ~228k maps in one process); use --set-map-count 1048576 or --oleanguard"
  fi
  if (( MIRRORPATH )); then
    [[ "$MIRROR_DIR" == /home/?*/* && "$MIRROR_DIR" != *..* && "$MIRROR_DIR" != *//* && "$MIRROR_DIR" != */ ]] || die "--mirror-dir $MIRROR_DIR must be a normalized absolute path below /home/<x>/"
    echo "--mirrorpath: the sandbox sees $W at $MIRROR_DIR (host /home is not touched)"
  fi
  if ! id "$BU" >/dev/null 2>&1; then useradd --system --create-home --home-dir "$ROOT/home" --shell /usr/sbin/nologin --user-group "$BU"; fi
  [ "$(id -u "$BU")" != 0 ] || die "BU must not be root"
  id -nG "$BU" | tr ' ' '\n' | grep -qxE 'sudo|wheel|admin|adm|docker|lxd' && die "$BU is in a privileged group"
  d=$ROOT; while :; do [ "$(stat -c %u "$d")" = 0 ] || die "$d not root-owned"; runuser -u "$BU" -- test -w "$d" && die "$d writable by $BU"; [ "$d" = / ] && break; d=$(dirname "$d"); done
  install -d -o "$BU" -g "$BU" -m 755 "$ROOT/home" "$ROOT/parts"
  install -d -o root -g root -m 755 "$ADMIN" "$ADMIN/lean" "$ADMIN/lean/neg" "$ADMIN/oleanguard" "$ADMIN/bin" "$ADMIN/con-ron" "$ROOT/src" "$ROOT/work"
  emit_admin() {   # embedded copies; generated by mk-reproduce.py from the files named in each marker
    mkdir -p "$1/$(dirname run-build.sh)"; cat > "$1/run-build.sh" <<'RH_EMBED_AE8D09B3'
#!/bin/bash -p
# run-build.sh UNIT RUNTIME_SEC|infinity [lake targets...]     (v8.6, 2026-11-22, rh-forge)
# Launches `lake build` as an unprivileged user in a network-less, read-only-system sandbox, detached as a systemd unit,
# plus a root watchdog/sampler unit ($UNIT-watch, watchdog.sh from the same directory as this script) that stops the build
# if free disk < FLOOR_GB on /, /data (if present) or the work fs, prunes finished setup.json, and shrinks the build's CPU
# set once if other users' load appears (polite mode).
# v4 changes vs v3: (1) preflight refuses if vm.max_map_count < MIN_MAP_COUNT (Lean maps one region per imported .olean
#   part; Main imports ~175k project modules + ~52.6k Mathlib/core maps, measured), override only with ALLOW_LOW_MAP_COUNT=1;
#   (2) toolchain path follows ELAN_HOME; (3) build user BU, LOGDIR, hidden paths configurable (for reproduce.sh);
#   (4) POLITE_* and TEAM_UNITS knobs passed through to the watchdog; (5) WAIT=1 blocks until the build unit ends.
# v5 change vs v4: OLEANGUARD=1 preloads $ADMIN/oleanguard/oleanguard.so (root-owned, sha256-pinned below) into lake and
#   every lean child (BUILD.md §14): it keeps each process under OLEANGUARD_MAX_MAPS (56000) mmapped .olean/.ir parts by
#   making the smallest part-groups (auto cutoff from Lake's --setup importArts) and, past the threshold, all further parts
#   fail with ENOMEM *before* the kernel is asked, so Lean's own malloc+read fallback loads them. With OLEANGUARD=1 the
#   map-count preflight only requires vm.max_map_count >= OLEANGUARD_MAX_MAPS + 8000 (65530 suffices). Costs anon RAM.
# v6 change vs v5: MIRRORPATH=1 makes the build see the project at MIRROR_DIR (default /home/ubuntu/grh/src/lean, i.e.
#   sources at /home/ubuntu/grh/src/lean/src = the directory of MIT's published build, AUDIT.md §I). Lean v4.33.1 stores the
#   absolute source path in the .olean of every module with linter messages, so byte-comparability with MIT's manifest
#   (project-oleans.sha256) needs exactly this path (BUILD.md §15). Done ONLY inside the unit's mount namespace:
#   ProtectHome=tmpfs (the sandbox gets an empty read-only /home) + BindPaths=$WORK/lean:$MIRROR_DIR; lake runs with
#   cwd $MIRROR_DIR. Nothing is created or changed in the host's /home. MIRROR_DIR must be under /home.
# v7 changes vs v6 (REFEREE-3 M3 / AUDIT.md §H.5.1, §H.5.3): (1) OLEANGUARD=1 now implies OLEANGUARD_VERBOSE=1 unless set
#   explicitly: every preloaded process (lake, each lean child, ...) writes one line "oleanguard: pid N max_maps .. seen ..
#   denied .. denied_bytes .. min_bytes .." to stderr at exit; Lake logs a lean child's stderr as an info message
#   ("info: stderr: ..."), so the lines end up in the root-owned unit log $LOGDIR/$UNIT.log (WAIT=1 prints a summary);
#   (2) the preflight pins BOTH oleanguard.so (3a6ee187...) and its source oleanguard.c (f574032f...) in $ADMIN/oleanguard
#   (both must exist, be root-owned and not writable by BU; refuse on any hash mismatch).
# v8.2 (BUILD.md §22; AUDIT.md §P.2): core-dump guard. A crashing process must not make the host's crash handler (e.g.
#   Ubuntu apport: core_pattern is a pipe, so RLIMIT_CORE alone does not stop it) write a full core to the root fs. Every
#   unit this script starts gets -p LimitCORE=0, and every sandboxed command first runs `ulimit -c 0` and
#   `echo 0 > /proc/self/coredump_filter` (inherited across fork/exec: no memory mappings are dumped) and refuses to run
#   (exit 96) if that fails; the build unit logs "COREDUMP_FILTER=<value> CORE_ULIMIT=<value>". Host config unchanged.
#   (v8.1 = v8 with comments reworded.)
# v8 changes vs v7 (BUILD.md §20; AUDIT.md §N N9/N11/N10):
#   (1) root-owned path chains: WORK, LOGDIR, ADMIN (this script's dir) and ELAN_HOME must be normalized paths without
#       symlinks (realpath -e = the path) whose every component, from / down, is root-owned and not group/other-writable
#       unless the sticky bit is set (the dir itself: not group/other-writable at all). A non-root user who can write a
#       non-sticky ancestor can rename the root-owned dir below it and substitute a symlink/dir, redirecting root's writes
#       (logs, chown, install -d) — AUDIT §N N10 class. A world-writable directory without sticky bit therefore fails for
#       every path below it: the full build must use a root-owned disk (e.g. WORK=/data2/riemann/work). LOGDIR now defaults to
#       $(dirname WORK)/logs (was /data/riemann/logs).
#   (2) resume path: before launching, stale temp files of a previous interrupted build are removed. Lean v4.33.1 writes
#       every .olean (and its other part files, and .ir) as "<file>.tmp.<writer pid>" and renames it into place
#       (src/library/module.cpp saveModuleData); a writer killed between the two leaves the temp file behind, which
#       reproduce.sh v7 step 7d (module-set allowlist) would FAIL. Removed are only regular files under
#       $WORK/lean/.lake/build/lib/lean whose name matches the temp-file pattern below (<part>.tmp.<digits>) and
#       whose writer pid is not a live process; done as BU inside a sandbox (/data and the work fs hidden except the
#       build dir), each removal logged ("STALE-TMP removed ...") to the unit log. Nothing else is deleted.
#   (3) the watchdog (v5) gets T0 (launch time) for its journal capture (AUDIT §N N11) and HIDE_PATHS for its sandboxed
#       janitor.
# v8.3 (BUILD.md §30; AUDIT.md §T T-2/T-3): (1) runs under bash -p (first line; a `bash run-build.sh` start re-executes
#   itself so): BASH_ENV/ENV are not read and no function is imported from the environment; (2) re-executes itself under
#   env -i with PATH=/usr/sbin:/usr/bin:/sbin:/bin, LANG=C.UTF-8 and only the knobs below (other variables dropped, names
#   printed); refused (exit 2, 'preflight: refused:'): BASH_ENV ENV BASH_FUNC_* SHELLOPTS BASHOPTS LD_*; (3) the former
#   knobs HIDE_PATHS (/data), OLEANGUARD_MAX_MAPS (56000), OLEANGUARD_RESERVE (12000), OLEANGUARD_VERBOSE (1),
#   MIN_MAP_COUNT (262144), JANITOR (1), TEAM_UNITS ("rh-*.service rha*.service") are fixed: set to their fixed value they
#   are ignored, any other value is refused unless RB_SELF_TEST=1 (test runs only: recorded as overrides); an empty
#   HIDE_PATHS is always refused; (4) the launch line also goes to the root-only file $LOGDIR/$UNIT.launch, with
#   env=clean selftest=0|1 overrides=<names>|none hide=<list> (read by reproduce.sh v7.9 step 7a).
# v8.4 (BUILD.md §31; AUDIT.md §U U-2): the env -i re-exec also resets every signal disposition (env --default-signal; an
#   ignored signal survives exec), and is also done when a signal is ignored at entry; the launch line (and the root-only
#   launch file) ends with sigign=<SigIgn mask of the launcher> (reproduce.sh v7.10 7a requires 0000000000000000).
# v8.5 (BUILD.md §32): (1) writes the launch-time record $LOGDIR/$UNIT.launched itself ("UNIT=<unit> T=<epoch> <iso>",
#   root-owned 0644, temp file + rename, before the unit starts; reproduce.sh step 6 wrote it until v7.10, so a build
#   launched by hand had none and step 7 aborted); (2) the launch line carries launcher_sha256=<sha256 of this file>;
#   (3) refuses (exit 2) a unit name already used in LOGDIR (any of $UNIT.log .launch .launched .samples .janitor
#   .pid1.json exists: a resume after an interruption uses a NEW unit name, the earlier unit's records stay) and refuses
#   while any process of BU runs (no second build on the same tree).
# v8.6 (BUILD.md §34.5): the LAUNCH= assignment's oleanguard substitution ends in "; true" (with OLEANGUARD != 1 it
#   returned 1 and set -e exited the launcher silently, before any record or unit). Record format unchanged ("v8.5").
# Env knobs (all optional):
#   WORK=/data/riemann/work  LOGDIR=$(dirname WORK)/logs  BU=rhbuild  ELAN_HOME=/opt/rhbuild/elan  CPUS=0-199  MEM=180G
#   FLOOR_GB=10 PREFLIGHT_ONLY=0 WAIT=0 ALLOW_LOW_MAP_COUNT=0 OLEANGUARD=0 MIRRORPATH=0 MIRROR_DIR=/home/ubuntu/grh/src/lean
#   POLITE=1 POLITE_CORES=8 POLITE_N=3 POLITE_CPUS=0-111 POLITE_MEMHIGH=100G   RB_SELF_TEST=0 (v8.3; tests only)
# Undo a polite shrink by hand:  systemctl set-property --runtime UNIT.service AllowedCPUs=$CPUS MemoryHigh=infinity
if [[ ! -o privileged ]]; then
  if [[ -f ${BASH_SOURCE[0]:-} ]]; then exec /bin/bash -p -- "${BASH_SOURCE[0]}" "$@"; fi
  echo "preflight: refused: start run-build.sh from a file (v8.3)" >&2; exit 2
fi
set -euo pipefail
RB_FIXPATH=/usr/sbin:/usr/bin:/sbin:/bin; PATH=$RB_FIXPATH; hash -r
# --- v8.3 environment allow-list (header v8.3)
RB_ALLOW='WORK LOGDIR BU ELAN_HOME CPUS MEM FLOOR_GB PREFLIGHT_ONLY WAIT ALLOW_LOW_MAP_COUNT OLEANGUARD MIRRORPATH MIRROR_DIR POLITE POLITE_CORES POLITE_N POLITE_CPUS POLITE_MEMHIGH RB_SELF_TEST'
declare -A RB_FIXED=([HIDE_PATHS]=/data [OLEANGUARD_MAX_MAPS]=56000 [OLEANGUARD_RESERVE]=12000 [OLEANGUARD_VERBOSE]=1 [MIN_MAP_COUNT]=262144 [JANITOR]=1 [TEAM_UNITS]="rh-*.service rha*.service")
RB_REEXEC=0; [ "${1-}" != --env-reexec ] || { RB_REEXEC=1; shift; }
# a child's mask (/usr/bin/cat, synchronous): bash ignores SIGQUIT itself; mawk ignores SIGPIPE itself (measured)
rb_sigign() { local s l; s=$(/usr/bin/cat /proc/self/status 2>/dev/null) || { echo unknown; return 0; }
  while IFS= read -r l; do [[ $l == SigIgn:* ]] || continue; l=${l#SigIgn:}; echo "${l//[[:space:]]/}"; return 0; done <<< "$s"; echo unknown; }
RB_SIGIGN=$(rb_sigign)
RB_ST=0; RB_BAD=; RB_EXTRA=; RB_OVR=; RB_KEEP=()
while IFS= read -r -d '' e; do n=${e%%=*}; v=${e#*=}
  [ "$n" != RB_SELF_TEST ] || RB_ST=$v
  case $n in
    BASH_ENV|ENV|BASH_FUNC_*|SHELLOPTS|BASHOPTS|LD_*) RB_BAD+=" $n";;
    PWD|OLDPWD|SHLVL|_) ;;
    PATH) [ "$v" = "$RB_FIXPATH" ] || RB_EXTRA+=" PATH";;
    LANG) [ "$v" = C.UTF-8 ] || RB_EXTRA+=" LANG";;
    *) if [[ " $RB_ALLOW " == *" $n "* ]]; then RB_KEEP+=("$e")
       elif [ -n "${RB_FIXED[$n]+x}" ]; then
         if [ "$n" = HIDE_PATHS ] && [[ ! $v =~ [^[:space:]] ]]; then echo "preflight: refused: HIDE_PATHS is empty: the build sandbox would not hide /data (v8.3, AUDIT §T T-2)" >&2; exit 2; fi
         if [ "$v" = "${RB_FIXED[$n]}" ]; then RB_EXTRA+=" $n"
         else RB_OVR+=" $n"; RB_KEEP+=("$e"); fi
       else RB_EXTRA+=" $n"; fi;;
  esac; done < <(/usr/bin/env -0)
[ -z "$RB_BAD" ] || { echo "preflight: refused:$RB_BAD in the environment (startup file / exported function / loader variable; v8.3, AUDIT §T T-3). Start with plain sudo (no -E)" >&2; exit 2; }
[[ $RB_ST =~ ^[01]$ ]] || { echo "preflight: refused: RB_SELF_TEST must be 0 or 1" >&2; exit 2; }
if [ -n "$RB_OVR" ] && [ "$RB_ST" != 1 ]; then echo "preflight: refused:$RB_OVR set to a non-default value; these launcher settings are fixed (v8.3, AUDIT §T T-2; test runs: RB_SELF_TEST=1)" >&2; exit 2; fi
if [ "$RB_ST" = 1 ]; then for h in ${HIDE_PATHS-}; do [[ $h == /?* ]] || { echo "preflight: refused: HIDE_PATHS entry $h is not an absolute path" >&2; exit 2; }; done; fi
if [ -n "$RB_EXTRA" ] || [ "${LANG-}" != C.UTF-8 ] || [ "$RB_SIGIGN" != 0000000000000000 ]; then
  (( ! RB_REEXEC )) || { echo "preflight: environment still not clean after the env -i re-exec:$RB_EXTRA SigIgn $RB_SIGIGN" >&2; exit 2; }
  echo "preflight: environment (v8.5): re-executing under env -i --default-signal with the allow-list (PATH, LANG fixed); dropped:${RB_EXTRA:- none}; ignored signals at entry SigIgn $RB_SIGIGN (reset to default)" >&2
  exec /usr/bin/env -i --default-signal PATH="$RB_FIXPATH" LANG=C.UTF-8 "${RB_KEEP[@]}" /bin/bash -p -- "$(realpath -e -- "${BASH_SOURCE[0]}")" --env-reexec "$@"
fi
RB_OVR=${RB_OVR# }; HIDE_PATHS=${HIDE_PATHS-/data}
UNIT=$1; RUNTIME=$2; shift 2
ADMIN=$(dirname "$(realpath -e "$0")")
RB_SHA=$(sha256sum < "$(realpath -e "$0")" | cut -c1-64)   # v8.5: recorded in the launch line
BU=${BU:-rhbuild}
ELAN_HOME=${ELAN_HOME:-/opt/rhbuild/elan}
TC=$ELAN_HOME/toolchains/leanprover--lean4---v4.33.1
WORK=${WORK:-/data/riemann/work}
LOGDIR=${LOGDIR:-$(dirname "$WORK")/logs}
LOG=$LOGDIR/$UNIT.log
W=$WORK/lean
CPUS=${CPUS:-0-199}; MEM=${MEM:-180G}
MIN_MAP_COUNT=${MIN_MAP_COUNT:-262144}
pf() { echo "preflight: $*" >&2; exit 2; }
[[ "$UNIT" =~ ^[A-Za-z0-9][A-Za-z0-9_.-]*$ ]] || pf "bad unit name $UNIT"
# --- preflight (v8): root-owned path chains (see header (1))
root_chain() {   # root_chain WHAT PATH: PATH normalized, no symlink anywhere, every component root-owned; ancestors not
  local what=$1 p=$2 d u m          # group/other-writable unless sticky; PATH itself not group/other-writable at all
  [ -d "$p" ] && [ "$(realpath -e "$p")" = "$p" ] || pf "$what=$p must be an existing directory given as its normalized path without symlinks (realpath: $(realpath -m "$p"))"
  d=$p; while :; do
    [ ! -L "$d" ] || pf "$what: $d is a symlink"
    read -r u m < <(stat -c '%u %a' "$d")
    [ "$u" = 0 ] || pf "$what: $d is owned by uid $u, not root: its owner could rename/replace what is below it"
    if [ "$d" = "$p" ]; then (( (8#$m & 8#022) == 0 )) || pf "$what: $d is group/other-writable (mode $m)"
    elif (( (8#$m & 8#022) != 0 && (8#$m & 8#1000) == 0 )); then pf "$what: ancestor $d is group/other-writable without sticky bit (mode $m): any user with write access could rename the root-owned path below it and substitute a symlink (AUDIT §N N10 class). Use a root-owned chain (e.g. the new disk's mount)"; fi
    [ "$d" = / ] && break; d=$(dirname "$d"); done
  echo "preflight: $what=$p: root-owned chain OK" >&2; }
root_chain WORK "$WORK"; root_chain ADMIN "$ADMIN"
[ -d "$LOGDIR" ] || { root_chain "LOGDIR parent" "$(dirname "$LOGDIR")"; install -d -o root -g root -m 755 "$LOGDIR"; }
root_chain LOGDIR "$LOGDIR"
for f in "$LOG" "$LOGDIR/$UNIT.samples" "$LOGDIR/$UNIT.janitor" "$LOGDIR/$UNIT.pid1.json" "$LOGDIR/$UNIT.launch"; do [ ! -L "$f" ] || pf "$f is a symlink"; done
id -u "$BU" >/dev/null 2>&1 || pf "build user $BU does not exist"
[ "$(id -u "$BU")" != 0 ] || pf "build user must not be root"
# --- preflight: vm.max_map_count (v4)
MMC=$(sysctl -n vm.max_map_count)
OG=$ADMIN/oleanguard/oleanguard.so; OGC=$ADMIN/oleanguard/oleanguard.c; OGENV=()
OG_SO_SHA=3a6ee187c98e2f33eafe67842c19dab7ec43adccd37136386cbd598aa2f3780b   # gcc 11.4.0 -O2 -shared -fPIC of OGC (BUILD.md §14.2, AUDIT §H.1)
OG_C_SHA=f574032f4cdd181643b1ffe6a03cf1ea6f6ff45bc5817f101183ff3d82b54f66    # oleanguard.c as reviewed in AUDIT.md §H.1
OGVERB=0
if [ "${OLEANGUARD:-0}" = 1 ]; then
  OGMAX=${OLEANGUARD_MAX_MAPS:-56000}; OGVERB=${OLEANGUARD_VERBOSE:-1}
  [[ "$OGVERB" =~ ^[01]$ ]] || pf "OLEANGUARD_VERBOSE must be 0 or 1"
  for f in "$OG" "$OGC"; do
    [ -f "$f" ] && [ ! -L "$f" ] && [ "$(stat -c %u "$f")" = 0 ] && [ "$(stat -c %u "$(dirname "$f")")" = 0 ] || pf "$f (and its dir) must exist, be a regular file and be root-owned"
    if runuser -u "$BU" -- test -w "$f" || runuser -u "$BU" -- test -w "$(dirname "$f")"; then pf "$f or its dir writable by $BU"; fi
  done
  echo "$OG_SO_SHA  $OG" | sha256sum --quiet -c - 2>/dev/null || pf "oleanguard.so hash mismatch (want $OG_SO_SHA, have $(sha256sum < "$OG" | cut -c1-64))"
  echo "$OG_C_SHA  $OGC" | sha256sum --quiet -c - 2>/dev/null || pf "oleanguard.c hash mismatch (want $OG_C_SHA, have $(sha256sum < "$OGC" | cut -c1-64))"
  (( MMC >= OGMAX + 8000 )) || pf "OLEANGUARD=1 needs vm.max_map_count >= OLEANGUARD_MAX_MAPS+8000 = $((OGMAX + 8000)), have $MMC"
  OGENV=(-E LD_PRELOAD="$OG" -E OLEANGUARD_MAX_MAPS="$OGMAX" -E OLEANGUARD_RESERVE="${OLEANGUARD_RESERVE:-12000}" -E OLEANGUARD_VERBOSE="$OGVERB")
  echo "preflight: OLEANGUARD=1: $OG preloaded (max_maps $OGMAX, reserve ${OLEANGUARD_RESERVE:-12000}, verbose $OGVERB$([ "$OGVERB" = 0 ] && echo ' — WARNING: no per-process statistics will be logged (AUDIT §H.5.1)')); .so and .c sha256 OK; map-count check satisfied with $MMC" >&2
  MIN_MAP_COUNT=$((OGMAX + 8000))
fi
if (( MMC < MIN_MAP_COUNT )); then
  if [ "${ALLOW_LOW_MAP_COUNT:-0}" = 1 ]; then
    echo "preflight: WARNING vm.max_map_count=$MMC < $MIN_MAP_COUNT; continuing because ALLOW_LOW_MAP_COUNT=1 (partial/small builds only: modules importing more than ~$((MMC-53000)) project modules will fail with 'failed to read file ...olean')" >&2
  else
    pf "vm.max_map_count=$MMC < $MIN_MAP_COUNT. The full build needs ~228k maps in one lean process (Main). Raise it (e.g. sysctl -w vm.max_map_count=1048576; host-wide, admin decision) or set ALLOW_LOW_MAP_COUNT=1 for a small target"
  fi
fi
# --- preflight: mirror path (v6)
MIRROR_DIR=${MIRROR_DIR:-/home/ubuntu/grh/src/lean}
CWD=$W; PROT=(-p ProtectHome=yes); MIR=(); MIRCHK=""
if [ "${MIRRORPATH:-0}" = 1 ]; then
  [[ "$MIRROR_DIR" == /home/?*/* && "$MIRROR_DIR" != *..* && "$MIRROR_DIR" != *//* && "$MIRROR_DIR" != */ ]] || pf "MIRROR_DIR=$MIRROR_DIR must be a normalized absolute path below /home/<x>/"
  [[ "$W" != /home/* ]] || pf "WORK must not be under /home when MIRRORPATH=1 (/home is replaced by a tmpfs in the sandbox)"
  CWD=$MIRROR_DIR
  PROT=(-p ProtectHome=tmpfs)
  MIR=(-p BindPaths="$W:$MIRROR_DIR")
  for p in src .lake/packages .lake/config lakefile.toml lake-manifest.json lean-toolchain; do MIR+=(-p ReadOnlyPaths="$MIRROR_DIR/$p"); done
  MIRCHK='m=$(findmnt -n -o TARGET --target .); echo "MIRROR cwd=$(pwd) realpath=$(realpath .) mount=$m same_inode_as_work=$([ "$(stat -L -c %d:%i .)" = "$WDI" ] && echo Y || echo n) src_writable=$([ -w src ] && echo Y || echo n) home=$(ls -A /home | tr "\n" " ")"; [ "$(realpath .)" = "$MIRROR_DIR" ] && [ "$(stat -L -c %d:%i .)" = "$WDI" ] || { echo "MIRROR CHECK FAILED"; exit 3; };'
  echo "preflight: MIRRORPATH=1: sandbox will see $W at $MIRROR_DIR (sources $MIRROR_DIR/src); host /home untouched (ProtectHome=tmpfs)" >&2
fi
WDI=$(stat -L -c %d:%i "$W")
# --- preflight (v6): the work dir and the project dir themselves must not be writable by BU (else a build process could
#     rename lean/ and substitute inputs)
for p in "$WORK" "$W" "$W/.lake"; do
  if runuser -u "$BU" -- test -w "$p"; then pf "$p is writable by $BU (chown root:root; only $W/.lake/build and $WORK/.home belong to $BU)"; fi
done
# --- preflight: project copy present and its inputs not writable by the build user
for p in "$W/src" "$W/.lake/packages" "$W/.lake/config" "$W/lakefile.toml" "$W/lake-manifest.json" "$W/lean-toolchain"; do
  [ -e "$p" ] || pf "missing $p"
  if runuser -u "$BU" -- test -w "$p"; then pf "$p is writable by $BU (should be root-owned a-w)"; fi
done
WP=$(cd / && runuser -u "$BU" -- find "$W/.lake/packages" "$W/src" -writable ! -type l -print -quit 2>/dev/null || true)
[ -z "$WP" ] || pf "inputs writable by $BU: $WP"
# --- preflight: toolchain root-owned, not writable by BU (incl. every parent dir), binaries = release asset 890afd18…caf235 members
root_chain ELAN_HOME "$ELAN_HOME"
d=$ELAN_HOME; while :; do
  if runuser -u "$BU" -- test -w "$d"; then pf "$d is writable by $BU"; fi
  [ "$(stat -c %u "$d")" = 0 ] || pf "$d is not root-owned"
  [ "$d" = / ] && break; d=$(dirname "$d"); done
TCW=$(cd / && runuser -u "$BU" -- find "$ELAN_HOME" -writable 2>/dev/null | head -3)
[ -z "$TCW" ] || pf "toolchain writable by $BU: $TCW"
TCN=$(find "$ELAN_HOME" ! -user root | head -3)
[ -z "$TCN" ] || pf "toolchain not root-owned: $TCN"
(cd "$TC" && sha256sum --quiet -c -) <<'SUMS' || pf "toolchain hash mismatch"
e8baaa71855a616dc351028f3ad2200051b0671f423a1696a100e809302d5550  bin/lean
84bc3e7cd6efa5bfecd1e7c37571fed9428fb2b3e16da0ddf62f2163573486d0  bin/leanchecker
60330ab6f07dce20f3fa9ebb08e8b984ea9549eac172afeb15d9d2227060e2b3  bin/lake
23d636cac1cadcba37beac30eff9b9b20d66cee726cf5defb4ae39f1284a3e5a  lib/lean/libleanshared.so
SUMS
[ -x "$ADMIN/watchdog.sh" ] || pf "missing $ADMIN/watchdog.sh"
[ "$(stat -c %u "$ADMIN/watchdog.sh")" = 0 ] && ! runuser -u "$BU" -- test -w "$ADMIN/watchdog.sh" || pf "$ADMIN/watchdog.sh must be root-owned, not writable by $BU"
echo "preflight OK $(date -u +%FT%TZ) v8.5 env=clean selftest=$RB_ST overrides=${RB_OVR:-none} hide=$HIDE_PATHS bu=$BU elan=$ELAN_HOME work=$WORK max_map_count=$MMC oleanguard=${OLEANGUARD:-0}$([ "${OLEANGUARD:-0}" = 1 ] && echo " (verbose $OGVERB)") mirrorpath=${MIRRORPATH:-0}$([ "${MIRRORPATH:-0}" = 1 ] && echo " ($MIRROR_DIR)")"
[ "${PREFLIGHT_ONLY:-0}" = 1 ] && { echo "PREFLIGHT_ONLY=1: nothing launched"; exit 0; }
# v8.5: one unit name = one launch (its records are evidence for reproduce.sh step 7); one build at a time on the tree
for f in "$LOG" "$LOGDIR/$UNIT.launch" "$LOGDIR/$UNIT.launched" "$LOGDIR/$UNIT.samples" "$LOGDIR/$UNIT.janitor" "$LOGDIR/$UNIT.pid1.json"; do
  if [ -e "$f" ] || [ -L "$f" ]; then pf "refused: unit name $UNIT was already used in $LOGDIR ($f exists). A resume after an interruption uses a NEW unit name (e.g. $UNIT-r2) and keeps the earlier unit's records (GO checklist v13; reproduce.sh v7.11 step 7 --prior-unit)"; fi; done
if pgrep -u "$BU" >/dev/null; then pgrep -a -u "$BU" | head -5 >&2; pf "refused: processes of build user $BU are running (an earlier build or check is still active; stop it first: one build at a time)"; fi
systemctl is-active --quiet "$UNIT" && pf "unit $UNIT already active"
systemctl reset-failed "$UNIT" "$UNIT-watch" >/dev/null 2>&1 || true
[ -d "$W/.lake/build" ] || install -d -o "$BU" -g "$BU" "$W/.lake/build"
[ -d "$WORK/.home" ] || install -d -o "$BU" -g "$BU" "$WORK/.home"
for p in "$W/.lake/build" "$WORK/.home"; do [ ! -L "$p" ] && [ "$(realpath -e "$p")" = "$p" ] || pf "$p is a symlink (substituted?)"; done
# --- hide every filesystem that may hold other people's data: HIDE_PATHS (existing ones), plus the work dir's mount (if not /)
HIDE=()
WMNT=$(findmnt -n -o TARGET --target "$WORK")
for h in ${HIDE_PATHS-/data}; do [ -d "$h" ] && HIDE+=(-p TemporaryFileSystem="$h":ro); done
if [ "$WMNT" != "/" ] && [[ " ${HIDE_PATHS-/data} " != *" $WMNT "* ]]; then HIDE+=(-p TemporaryFileSystem="$WMNT":ro); fi
# --- v8 resume path: stale Lean temp files of dead writers (header (2)); as BU, sandboxed, only the build dir visible.
#     NOTE: no "${...}" inside the inline script: systemd-run expands ${NAME} in the command line itself (test t13: empty pid)
if [ -d "$W/.lake/build/lib/lean" ]; then
  systemd-run --quiet --wait --pipe --collect --uid="$BU" --gid="$BU" -p PrivateNetwork=yes -p ProtectSystem=strict -p ProtectHome=yes \
    -p PrivateTmp=yes -p NoNewPrivileges=yes "${HIDE[@]}" -p BindPaths="$W/.lake/build" -p Nice=10 -p LimitCORE=0 \
    /bin/bash -c 'ulimit -c 0; echo 0 > /proc/self/coredump_filter || { echo "COREDUMP_FILTER: cannot set (refusing to run)" >&2; exit 96; }; cd "$1" || exit 3; n=0; k=0
      while IFS= read -r -d "" f; do p=$(printf %s "$f" | sed -E "s/.*[.]tmp[.]//")
        if [ -d "/proc/$p" ]; then k=$((k+1)); echo "STALE-TMP kept (writer pid $p alive): $f"; continue; fi
        echo "STALE-TMP removed $f $(stat -c "%s B mtime %y" -- "$f") writer pid $p (not running)"; rm -f -- "$f" && n=$((n+1))
      done < <(find . -type f -regextype posix-extended -regex ".*\.(olean|olean\.server|olean\.private|ir)\.tmp\.[0-9]+" -print0)
      echo "STALE-TMP summary: removed $n, kept $k"' stale "$W/.lake/build/lib/lean" 2>&1 | sed "s/^/[$(date -u +%FT%TZ)] /" | tee -a "$LOG" >&2
fi
T0=$(( $(date +%s) - 1 ))
LAUNCH="[$(date -u +%FT%TZ)] launch $UNIT (run-build v8.5) runtime=$RUNTIME cpus=$CPUS mem=$MEM bu=$BU work=$WORK (fs $WMNT) max_map_count=$MMC oleanguard=${OLEANGUARD:-0}$([ "${OLEANGUARD:-0}" = 1 ] && echo " (verbose $OGVERB, so $OG_SO_SHA c $OG_C_SHA)"; true) mirrorpath=${MIRRORPATH:-0} cwd=$CWD targets=$* launcher_sha256=$RB_SHA env=clean selftest=$RB_ST overrides=${RB_OVR:-none} hide=$HIDE_PATHS sigign=$RB_SIGIGN"
# v8.5: root-only records written atomically (temp file in the root-owned LOGDIR + rename) before the unit starts:
#   $UNIT.launched = launch time T0 (reproduce.sh step 7: systemd's record of the unit since T0), $UNIT.launch = the line
rb_put() { local t; t=$(mktemp -p "$LOGDIR" ".rb-put.XXXXXX"); printf '%s\n' "$2" > "$t"; chmod 644 "$t"; mv -f -T -- "$t" "$1"; }
rb_put "$LOGDIR/$UNIT.launched" "UNIT=$UNIT T=$T0 $(date -u +%FT%TZ)"
rb_put "$LOGDIR/$UNIT.launch" "$LAUNCH"
echo "$LAUNCH" >> "$LOG"
systemd-run --unit="$UNIT" --uid="$BU" --gid="$BU" \
  --working-directory="$CWD" \
  -p RuntimeMaxSec="$RUNTIME" \
  -p PrivateNetwork=yes -p IPAddressDeny=any \
  -p ProtectSystem=strict "${PROT[@]}" -p PrivateTmp=yes -p PrivateDevices=yes \
  -p NoNewPrivileges=yes -p ProtectKernelTunables=yes -p ProtectControlGroups=yes \
  "${HIDE[@]}" -p BindPaths="$WORK" "${MIR[@]}" \
  -p ReadOnlyPaths="$W/src" -p ReadOnlyPaths="$W/.lake/packages" -p ReadOnlyPaths="$W/.lake/config" \
  -p ReadOnlyPaths="$W/lakefile.toml" -p ReadOnlyPaths="$W/lake-manifest.json" -p ReadOnlyPaths="$W/lean-toolchain" \
  -p Nice=19 -p IOSchedulingClass=idle -p CPUWeight=1 -p AllowedCPUs="$CPUS" \
  -p MemoryMax="$MEM" -p MemorySwapMax=0 -p TasksMax=20000 -p LimitNOFILE=65536 -p LimitCORE=0 \
  -p StandardOutput=append:"$LOG" -p StandardError=append:"$LOG" \
  -E HOME="$WORK/.home" -E ELAN_HOME="$ELAN_HOME" -E ELAN_TOOLCHAIN=leanprover/lean4:v4.33.1 -E PATH="$TC/bin:/usr/bin:/bin" -E TMPDIR=/tmp -E LANG=C.UTF-8 -E GIT_CONFIG_COUNT=1 -E GIT_CONFIG_KEY_0=safe.directory -E GIT_CONFIG_VALUE_0="*" -E WDI="$WDI" -E MIRROR_DIR="$MIRROR_DIR" "${OGENV[@]}" \
  /bin/bash -c 'ulimit -c 0; echo 0 > /proc/self/coredump_filter || { echo "COREDUMP_FILTER: cannot set (refusing to run)"; exit 96; }; echo "COREDUMP_FILTER=$(cat /proc/self/coredump_filter) CORE_ULIMIT=$(ulimit -c)"; echo "START $(date -u +%FT%TZ) nproc=$(nproc) id=$(id) pwd=$(pwd)"; '"$MIRCHK"' ip -o link 2>/dev/null | cut -d: -f2 | tr "\n" " "; echo; /usr/bin/time -v lake build --no-ansi "$@"; rc=$?; echo "LAKE_EXIT=$rc END $(date -u +%FT%TZ)"; exit $rc' lakebuild "$@"
systemd-run --unit="$UNIT-watch" -p Nice=10 -p LimitCORE=0 -E FLOOR_GB="${FLOOR_GB:-10}" -E JANITOR="${JANITOR:-1}" -E BU="$BU" -E T0="$T0" -E HIDE_PATHS="${HIDE_PATHS-/data}" \
  -E WORK="$WORK" -E LOGDIR="$LOGDIR" -E POLITE="${POLITE:-1}" -E POLITE_CORES="${POLITE_CORES:-8}" -E POLITE_N="${POLITE_N:-3}" \
  -E POLITE_CPUS="${POLITE_CPUS:-0-111}" -E POLITE_MEMHIGH="${POLITE_MEMHIGH:-100G}" -E TEAM_UNITS="${TEAM_UNITS-rh-*.service rha*.service}" \
  "$ADMIN/watchdog.sh" "$UNIT"
if [ "${WAIT:-0}" = 1 ]; then
  while [[ $(systemctl show -p ActiveState --value "$UNIT") =~ ^(active|activating|reloading)$ ]]; do sleep 5; done
  while systemctl is-active --quiet "$UNIT-watch"; do sleep 2; done
  R=$(systemctl show -p Result --value "$UNIT" 2>/dev/null || echo unknown); X=$(grep -o 'LAKE_EXIT=[0-9]*' "$LOG" | tail -1)
  echo "unit $UNIT finished: Result=$R $X"
  if [ "${OLEANGUARD:-0}" = 1 ]; then   # v7: summary of the shim's per-process statistics lines in the unit log (exact duplicate
    # lines are counted once: Lake replays the cached log, incl. the stats line, of every up-to-date module it touches)
    awk '/oleanguard: pid [0-9]+ max_maps/ && !dup[$0]++ { n++; for (i = 1; i < NF; i++) { if ($i == "seen") s += $(i+1); if ($i == "denied") d += $(i+1); if ($i == "denied_bytes") b += $(i+1) }; if ($0 ~ /denied [1-9]/) nd++ }
         END { printf "oleanguard statistics in %s: %d distinct process lines, %d with denied>0, seen %d, denied %d, denied_bytes %d\n", FILENAME, n, nd, s, d, b }' "$LOG"
  fi
  [ "$X" = LAKE_EXIT=0 ]
fi
RH_EMBED_AE8D09B3
    echo "54714c97278e6961608f55d0e76aa99d5ff9f5f18c53171adab19795c08e1b7b  $1/run-build.sh" | sha256sum -c --quiet --strict || die "embedded run-build.sh corrupted"
    mkdir -p "$1/$(dirname watchdog.sh)"; cat > "$1/watchdog.sh" <<'RH_EMBED_E95A769D'
#!/bin/bash
# watchdog.sh UNIT   (v5.2, 2026-11-21, rh-forge) — runs as root; samples resources every 10 s; stops UNIT if free
# disk on /, /data (if it exists) or the work fs drops below FLOOR_GB GiB; janitor (as $BU) prunes finished setup.json.
# v5.2 (BUILD.md §22): core-dump guard for the sandboxed janitor (-p LimitCORE=0; `ulimit -c 0` and
#     `echo 0 > /proc/self/coredump_filter` first, exit 96 if that fails), as in run-build v8.2. (v5.1 = v5, comments.)
# v5 (BUILD.md §20): (a) journal capture (AUDIT §N N11): every 10 min and once more after UNIT has ended, PID 1's journal
#     entries for UNIT.service since T0 (the launcher's launch time) are merged (by __CURSOR) into the root-owned
#     $LOGDIR/$UNIT.pid1.json, so reproduce.sh v7 step 7a still sees systemd's own record of the unit if journald rotates or
#     vacuums it during a long build; (b) the janitor runs in a sandbox (systemd-run as $BU: network off, ProtectSystem=
#     strict, HIDE_PATHS and the work fs hidden except the build dir): v4 ran it unsandboxed, so a build process that
#     swapped a directory under ir/ for a symlink between find and rm could have made it delete a *.setup.json file the
#     build user can delete elsewhere (e.g. in a world-writable directory); (c) refuses to start if $LOGDIR is not a root-owned
#     chain or a log file is a symlink (the launcher v8 checks the same).
# v4: (a) team units (TEAM_UNITS globs over system.slice, default "rh-*.service rha*.service": our own build, rh-map-*,
#     rha5-*, rhaudit-* (rh-audit) checks) are NOT counted as "others" for polite mode; their cores are logged as team_cores.
#     (b) BU knob; /data optional; (c) columns added: team_cores, maperr (count of "failed to read file" lines in the
#     build log = vm.max_map_count exhaustion). Restore after a polite shrink (by hand):
#       systemctl set-property --runtime UNIT.service AllowedCPUs=<orig> MemoryHigh=infinity
# v3: polite mode. Every sample: others_cores = (busy CPU time of the whole machine from /proc/stat)
#     - (CPU time of the $UNIT and $UNIT-watch cgroups), over the sample interval. Anything not in our cgroups counts as
#     "others" (conservative: includes kernel threads, sshd, other rhbuild units). If others_cores > POLITE_CORES for
#     POLITE_N consecutive samples, shrink once: systemctl set-property --runtime UNIT.service AllowedCPUs=POLITE_CPUS
#     MemoryHigh=POLITE_MEMHIGH, and log it. Never restored automatically (a human decides).
UNIT=$1; BU=${BU:-rhbuild}; FLOOR_GB=${FLOOR_GB:-10}; TEAM_UNITS=${TEAM_UNITS-rh-*.service rha*.service}; WORK=${WORK:-/data/riemann/work}; LOGDIR=${LOGDIR:-/data/riemann/logs}
POLITE=${POLITE:-1}; POLITE_CORES=${POLITE_CORES:-8}; POLITE_N=${POLITE_N:-3}; POLITE_CPUS=${POLITE_CPUS:-0-111}; POLITE_MEMHIGH=${POLITE_MEMHIGH:-100G}
S=$LOGDIR/$UNIT.samples; B=$WORK/lean/.lake/build; J=$LOGDIR/$UNIT.janitor; JC=$LOGDIR/$UNIT.pid1.json; T0=${T0:-}
# (c) LOGDIR chain: every component root-owned, no symlink, no group/other write (ancestors: unless sticky)
d=$LOGDIR; [ "$(realpath -e "$d")" = "$d" ] || { echo "watchdog: LOGDIR $d not normalized/symlinked" >&2; exit 2; }
while :; do read -r u m < <(stat -c '%u %a' "$d"); { [ ! -L "$d" ] && [ "$u" = 0 ] && { (( (8#$m & 8#022) == 0 )) || { [ "$d" != "$LOGDIR" ] && (( (8#$m & 8#1000) != 0 )); }; }; } \
  || { echo "watchdog: LOGDIR chain not root-owned/safe at $d (uid $u mode $m)" >&2; exit 2; }; [ "$d" = / ] && break; d=$(dirname "$d"); done
for f in "$S" "$J" "$JC" "$LOGDIR/$UNIT.log"; do [ ! -L "$f" ] || { echo "watchdog: $f is a symlink" >&2; exit 2; }; done
# (a) jcap: merge PID 1's journal entries for the unit since T0 into $JC (root-owned; written via a temp file + rename)
jcap() { [ -n "$T0" ] || return 0; journalctl --sync 2>/dev/null || true
  journalctl -q --no-pager -o json _PID=1 UNIT="$UNIT.service" --since "@$T0" 2>/dev/null | python3 -I -c '
import json, sys
old, unit = sys.argv[1], sys.argv[2] + ".service"; seen, out = set(), []
def add(l):
    try: e = json.loads(l)
    except ValueError: return
    c = e.get("__CURSOR")
    if c and c not in seen and e.get("_PID") == "1" and e.get("UNIT") == unit: seen.add(c); out.append(e)
try:
    for l in open(old): add(l)
except FileNotFoundError: pass
for l in sys.stdin: add(l)
out.sort(key=lambda e: int(e.get("__REALTIME_TIMESTAMP", "0")))
sys.stdout.write("".join(json.dumps(e, sort_keys=True) + "\n" for e in out))' "$JC" "$UNIT" > "$JC.new" && mv -f "$JC.new" "$JC"
  echo "$(date -u +%FT%TZ) journal capture: $(wc -l < "$JC") PID-1 entries for $UNIT.service since @$T0 in $JC" >> "$S"; }
# (b) janitor sandbox: the build dir is the only visible part of /data and of the work fs
JHIDE=(); for h in ${HIDE_PATHS-/data}; do [ -d "$h" ] && JHIDE+=(-p TemporaryFileSystem="$h":ro); done
WMNT=$(findmnt -n -o TARGET --target "$WORK"); if [ "$WMNT" != "/" ] && [[ " ${HIDE_PATHS-/data} " != *" $WMNT "* ]]; then JHIDE+=(-p TemporaryFileSystem="$WMNT":ro); fi
HZ=$(getconf CLK_TCK)
echo "# v4 FLOOR_GB=$FLOOR_GB TEAM_UNITS=$TEAM_UNITS POLITE=$POLITE POLITE_CORES=$POLITE_CORES POLITE_N=$POLITE_N POLITE_CPUS=$POLITE_CPUS POLITE_MEMHIGH=$POLITE_MEMHIGH" >> $S
echo "# ts avail_root_B avail_data_B avail_work_B cgroup_mem_B cgroup_peak_B nlean lean_rss_max_kB lean_rss_sum_kB load1 build_B olean_n json_B ours_cores others_cores polite team_cores maperr" >> $S
DD=/data; [ -d /data ] || DD=/
busy() { awk '/^cpu /{print $2+$3+$4+$7+$8+$9}' /proc/stat; }   # user nice system irq softirq steal (jiffies)
ours() { local s=0 f u; for f in /sys/fs/cgroup/system.slice/$UNIT.service/cpu.stat /sys/fs/cgroup/system.slice/$UNIT-watch.service/cpu.stat; do
           u=$(awk '/^usage_usec/{print $2}' $f 2>/dev/null); s=$((s+${u:-0})); done; echo $s; }
# team(): CPU usec consumed since the previous call by team units other than $UNIT/$UNIT-watch (per-cgroup deltas;
# a unit that appeared since the last call contributes its whole usage, which all falls inside the interval)
declare -A TPREV
team() { local s=0 f u n; declare -A cur=(); for g in $TEAM_UNITS; do for f in /sys/fs/cgroup/system.slice/$g/cpu.stat; do
           [ -e "$f" ] || continue; n=${f%/cpu.stat}; n=${n##*/}; [ "$n" = "$UNIT.service" ] || [ "$n" = "$UNIT-watch.service" ] && continue
           u=$(awk '/^usage_usec/{print $2}' "$f" 2>/dev/null); [ -n "$u" ] || continue; cur[$n]=$u
           s=$((s + u - ${TPREV[$n]:-0})); done; done
         TPREV=(); for n in "${!cur[@]}"; do TPREV[$n]=${cur[$n]}; done; (( s < 0 )) && s=0; TD=$s; }
pb=$(busy); po=$(ours); team; pt=$(date +%s.%N); hot=0; shrunk=0; me=0
i=0
while [[ $(systemctl show -p ActiveState --value "$UNIT") =~ ^(active|activating|reloading)$ ]]; do
  ar=$(df -B1 --output=avail / | tail -1); ad=$(df -B1 --output=avail $DD | tail -1); aw=$(df -B1 --output=avail "$WORK" | tail -1)
  cg=$(cat /sys/fs/cgroup/system.slice/$UNIT.service/memory.current 2>/dev/null || echo -); pk=$(cat /sys/fs/cgroup/system.slice/$UNIT.service/memory.peak 2>/dev/null || echo -)
  read n mx sm < <(ps -C lean -o rss= | awk '{n++; s+=$1; if($1>m)m=$1} END{print n+0, m+0, s+0}')
  ld=$(cut -d' ' -f1 /proc/loadavg)
  if (( i % 6 == 0 )); then bb=$(du -sb $B 2>/dev/null | cut -f1); on=$(find $B -name '*.olean' 2>/dev/null | wc -l)
    jb=$(find $B/ir -name '*.setup.json' -printf '%s\n' 2>/dev/null | awk '{s+=$1} END{print s+0}'); else bb=-; on=-; jb=-; fi
  # --- polite-mode CPU accounting over the interval since the previous sample
  cb=$(busy); co=$(ours); team; ct=$(date +%s.%N)
  read oc xc tc < <(awk -v b=$((cb-pb)) -v o=$((co-po)) -v m=$TD -v t1=$ct -v t0=$pt -v hz=$HZ 'BEGIN{dt=t1-t0; oc=o/1e6/dt; t=b/hz/dt; tx=m/1e6/dt; x=t-oc-tx; if(x<0)x=0; printf "%.1f %.1f %.1f\n", oc, x, tx}')
  pb=$cb; po=$co; pt=$ct
  if (( i % 6 == 0 )); then me=$(grep -c 'failed to read file' $LOGDIR/$UNIT.log 2>/dev/null || true); fi
  if [ "$POLITE" = 1 ] && (( shrunk == 0 )); then
    if awk -v x=$xc -v c=$POLITE_CORES 'BEGIN{exit !(x>c)}'; then hot=$((hot+1)); else hot=0; fi
  fi
  echo "$(date -u +%FT%TZ) $ar $ad $aw $cg $pk $n $mx $sm $ld $bb $on $jb $oc $xc $hot/$POLITE_N$( ((shrunk)) && echo ,shrunk) $tc ${me:-0}" >> $S
  if (( hot >= POLITE_N && shrunk == 0 )); then
    msg="$(date -u +%FT%TZ) POLITE: others used >${POLITE_CORES} cores for ${POLITE_N} consecutive samples (last ${xc}) -> set-property --runtime $UNIT.service AllowedCPUs=$POLITE_CPUS MemoryHigh=$POLITE_MEMHIGH"
    echo "$msg" | tee -a $S >> $LOGDIR/$UNIT.log
    systemctl set-property --runtime "$UNIT.service" AllowedCPUs="$POLITE_CPUS" MemoryHigh="$POLITE_MEMHIGH" >> $S 2>&1
    echo "$(date -u +%FT%TZ) POLITE: rc=$? now $(systemctl show -p AllowedCPUs -p MemoryHigh $UNIT.service | tr '\n' ' ')" >> $S
    { echo "# POLITE top non-$BU snapshot:"; top -b -n 2 -d 1 -w 200 | awk '/^top -/{k++} k==2' | awk -v bu="$BU" 'NR<=7 || ($2!=bu && $9+0>=5)' | head -40; } >> $S 2>&1
    echo "$(date -u +%FT%TZ) POLITE: restore by hand with: systemctl set-property --runtime $UNIT.service AllowedCPUs=<orig> MemoryHigh=infinity" >> $S
    shrunk=1
  fi
  for a in $ar $ad $aw; do
    if (( a < FLOOR_GB*1024*1024*1024 )); then
      echo "$(date -u +%FT%TZ) WATCHDOG: free space $a B < ${FLOOR_GB} GiB -> stopping $UNIT" | tee -a $S >> $LOGDIR/$UNIT.log
      systemctl stop "$UNIT"; break 2
    fi
  done
  # janitor (every 30 s, as rhbuild, never as root): delete ir/<M>.setup.json once lib/lean/<M>.trace is newer.
  # Lake writes setup.json right before running lean (and leanir), and writes the .trace only after the whole
  # build action succeeded (Lake/Build/Module.lean buildLean -> buildAction ... traceFile), so trace-newer => done.
  # v5: sandboxed via systemd-run; NOTE no "${...}" in the inline script (systemd-run would expand it itself)
  if (( i % 3 == 1 )) && [ "${JANITOR:-1}" = 1 ]; then
    systemd-run --quiet --wait --pipe --collect --uid="$BU" --gid="$BU" -p PrivateNetwork=yes -p ProtectSystem=strict -p ProtectHome=yes \
      -p PrivateTmp=yes -p NoNewPrivileges=yes "${JHIDE[@]}" -p BindPaths="$B" -p Nice=19 -p IOSchedulingClass=idle -p LimitCORE=0 -- /bin/bash -c 'ulimit -c 0; echo 0 > /proc/self/coredump_filter || { echo "COREDUMP_FILTER: cannot set (refusing to run)" >&2; exit 96; }; cd "$1/ir" 2>/dev/null || { echo "$(date -u +%FT%TZ) pruned 0 files 0 B (no ir dir)"; exit 0; }; n=0; s=0; while IFS= read -r -d "" j; do t=$(printf %s "$j" | sed "s#^[.]/#../lib/lean/#; s#[.]setup[.]json##").trace; if [ "$t" -nt "$j" ]; then z=$(stat -c %s -- "$j"); rm -f -- "$j" && { n=$((n+1)); s=$((s+z)); }; fi; done < <(find . -name "*.setup.json" -print0 2>/dev/null); echo "$(date -u +%FT%TZ) pruned $n files $s B"' _ "$B" >> $J 2>&1
  fi
  if (( i % 60 == 59 )); then jcap; fi
  i=$((i+1)); sleep 10
done
sleep 3; jcap
echo "$(date -u +%FT%TZ) watchdog exit; unit state: $(systemctl show -p ActiveState -p Result -p ExecMainStatus $UNIT | tr '\n' ' ')" >> $S
RH_EMBED_E95A769D
    echo "c6e39933b322746366676c2cc6ad4c69388cf745328c2c736607cdb990732dff  $1/watchdog.sh" | sha256sum -c --quiet --strict || die "embedded watchdog.sh corrupted"
    mkdir -p "$1/$(dirname compare-mit.py)"; cat > "$1/compare-mit.py" <<'RH_EMBED_B9A0CA21'
#!/usr/bin/python3 -I
"""compare-mit.py MANIFEST LIBDIR [OUTPREFIX] [--par N]   (rh-forge, 2026-11-21, BUILD.md §15)
Compare our built project .oleans with MIT's published manifest (project-oleans.sha256: '<sha256>  ./A/B.olean', paths
relative to .lake/build/lib/lean). Hashes every manifest-listed .olean under LIBDIR (+ any project .olean under LIBDIR not
in the manifest = 'extra'). Prints counts identical / different / missing (in manifest, not built by us) / extra, and a
per-library breakdown; with OUTPREFIX writes OUTPREFIX.{different,missing,extra}.txt and OUTPREFIX.ours.sha256 (same format).
For 'different' files it also reports whether our file contains the string '/home/ubuntu/grh/src/lean/src/' (MIT path)
or some other '/src/...lean' absolute path (path-caused difference) - read-only, no Lean code is run."""
import sys, os, hashlib, collections
from concurrent.futures import ThreadPoolExecutor
a = [x for x in sys.argv[1:] if not x.startswith('--')]
par = int(sys.argv[sys.argv.index('--par') + 1]) if '--par' in sys.argv else 16
if '--par' in sys.argv: a.remove(str(par))
man, lib = a[0], a[1]; out = a[2] if len(a) > 2 else None
mit = {}
for l in open(man):
    h, p = l.split(None, 1); mit[p.strip()] = h
roots = sorted({p.split('/')[1] for p in mit})       # top-level dirs of the project (BuildAid, ..., Main.olean)
ours = set()
for r in roots:
    q = os.path.join(lib, r)
    if r.endswith('.olean'):
        if os.path.isfile(q): ours.add('./' + r)
    elif os.path.isdir(q):
        for d, _, fs in os.walk(q):
            for f in fs:
                if f.endswith('.olean'): ours.add('./' + os.path.relpath(os.path.join(d, f), lib))
def sha(p):
    h = hashlib.sha256()
    with open(os.path.join(lib, p), 'rb') as f:
        for b in iter(lambda: f.read(1 << 20), b''): h.update(b)
    return h.hexdigest()
have = sorted(ours & set(mit))
with ThreadPoolExecutor(par) as ex: H = dict(zip(have, ex.map(sha, have)))
ident = [p for p in have if H[p] == mit[p]]; diff = [p for p in have if H[p] != mit[p]]
missing = sorted(set(mit) - ours); extra = sorted(ours - set(mit))
MP = b'/home/ubuntu/grh/src/lean/src/'
def cls(p):
    b = open(os.path.join(lib, p), 'rb').read()
    return 'mitpath' if MP in b else ('otherpath' if b'/src/' in b and b'.lean' in b else 'nopath')
dcls = collections.Counter(cls(p) for p in diff)
print(f'manifest {len(mit)}  ours(project .olean) {len(ours)}')
print(f'identical {len(ident)}  different {len(diff)}  missing {len(missing)}  extra {len(extra)}')
print('different by path-string class:', dict(dcls))
lib_of = lambda p: p.split('/')[1].replace('.olean', '')
c = collections.defaultdict(collections.Counter)
for k, L in (('ident', ident), ('diff', diff), ('missing', missing), ('extra', extra)):
    for p in L: c[lib_of(p)][k] += 1
for r in sorted(c): print(f'  {r:20s} ' + ' '.join(f'{k}={c[r][k]}' for k in ('ident', 'diff', 'missing', 'extra')))
if out:
    for k, L in (('different', diff), ('missing', missing), ('extra', extra)):
        open(f'{out}.{k}.txt', 'w').write(''.join(p + '\n' for p in L))
    open(f'{out}.ours.sha256', 'w').write(''.join(f'{H[p]}  {p}\n' for p in have))
print('VERDICT', 'ALL-IDENTICAL' if not diff and not missing and not extra else 'NOT-ALL-IDENTICAL')
RH_EMBED_B9A0CA21
    echo "42130e9f877eeaec4af3139b75ae258024f5caf80d401636392d5ad6e063c915  $1/compare-mit.py" | sha256sum -c --quiet --strict || die "embedded compare-mit.py corrupted"
    mkdir -p "$1/$(dirname oleanguard/oleanguard.c)"; cat > "$1/oleanguard/oleanguard.c" <<'RH_EMBED_93369C37'
// oleanguard.so — rh-forge, RIEMANN team. LD_PRELOAD shim for Lean v4.33.1 on a host with
// vm.max_map_count = 65530. Purpose: keep a lean process BELOW the kernel map limit so that
// Lean's own, upstream malloc+read fallback in lean_compacted_region_read (src/library/module.cpp)
// is taken for the remaining .olean/.ir files instead of hitting the limit (where every later
// mmap/brk/mprotect/thread-stack allocation fails as well).
//
// What it does, and nothing else:
//   * interposes mmap()/mmap64();
//   * if the call is a file-backed MAP_FIXED_NOREPLACE mapping (the only kind Lean uses to load
//     .olean parts) AND the fd's path contains ".olean" or ends in ".ir"/".ir.sig"
//     AND the process already has more than OLEANGUARD_MAX_MAPS lines in /proc/self/maps
//     (default 56000; /proc/self/maps is re-counted whenever the running estimate
//     [last count + artifact mmaps since] has covered half the remaining distance to the threshold,
//     at least every OLEANGUARD_EVERY=64 such calls; once over the threshold the decision is sticky),
//     it returns MAP_FAILED with errno=ENOMEM WITHOUT calling the kernel;
//   * size gate (cuts the RAM cost): such a mapping is ALSO denied when its length (= file size) is
//     below a cutoff MIN_BYTES — measured per module part-group, not per file: the value compared is
//     the mean size of the existing sibling parts (X.olean, X.olean.server, X.olean.private) resp.
//     (X.ir.sig, X.ir), because a later part holds pointers into the earlier ones and is rewritten
//     (copy-on-write, i.e. anonymous memory anyway) when an earlier part did not land at its address,
//     so a group is denied or mapped as a whole. MIN_BYTES = $OLEANGUARD_MIN_BYTES if set; otherwise, if the process
//     was started with `--setup FILE` (how Lake starts `lean`), the shim reads FILE once at startup,
//     stats every artifact path listed in it (Lake lists the whole transitive import closure in
//     importArts) and picks the smallest cutoff that leaves at most
//     (OLEANGUARD_MAX_MAPS - maps_now - OLEANGUARD_RESERVE[=12000]) artifacts to be mmapped (computed
//     lazily at the first artifact mmap; the reserve covers the ~9k toolchain Init/Std/Lean artifacts,
//     which Lake does not list in importArts, plus thread stacks etc.),
//     i.e. the many small files go through malloc+read and the few large ones stay mmapped
//     (0 = nothing denied when the closure fits anyway); otherwise 0;
//   * every other call is passed unchanged to the real mmap.
// It never reads or writes file contents, never changes bytes, and never changes a mapping
// that the kernel created. Lean then malloc()s a buffer, read()s the file into it, and relocates
// pointers (region_reader slow path) — the same code path Lean uses when the fixed address is
// occupied. Statistics go to stderr at exit if OLEANGUARD_VERBOSE=1.
#define _GNU_SOURCE
#include <dlfcn.h>
#include <pthread.h>
#include <errno.h>
#include <fcntl.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>

#ifndef MAP_FIXED_NOREPLACE
#define MAP_FIXED_NOREPLACE 0x100000
#endif

typedef void *(*mmap_fn)(void *, size_t, int, int, int, off_t);
static mmap_fn real_mmap;
static long max_maps = 56000, every = 64, min_bytes = 0, reserve = 12000, setup_files = 0;
static int verbose;
static atomic_long n_seen, n_denied, last_count, denied_bytes, n_small;
static atomic_int sticky, inited;
static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER;
static long next_check = 0, est = 0, n_counts = 0;

static long count_maps(void) {
  int fd = open("/proc/self/maps", O_RDONLY | O_CLOEXEC);
  if (fd < 0) return -1;
  static __thread char buf[1 << 16];
  long n = 0; ssize_t r;
  while ((r = read(fd, buf, sizeof buf)) > 0)
    for (ssize_t i = 0; i < r; i++) n += (buf[i] == '\n');
  close(fd);
  return n;
}

static int is_artifact_name(const char *path, size_t L) {
  if (memmem(path, L, ".olean", 6)) return 1;
  if (L > 3 && memcmp(path + L - 3, ".ir", 3) == 0) return 1;
  if (L > 7 && memcmp(path + L - 7, ".ir.sig", 7) == 0) return 1;
  return 0;
}

static const char *const OL[] = {".olean", ".olean.server", ".olean.private"};
static const char *const IR[] = {".ir.sig", ".ir"};

static int ends_with(const char *p, size_t L, const char *suf) {
  size_t k = strlen(suf); return L >= k && memcmp(p + L - k, suf, k) == 0;
}

// Mean size of the existing parts of the module part-group that `path` belongs to; -1 if none.
static long group_value(const char *path, size_t L) {
  const char *const *sib = NULL; int ns = 0; size_t base = 0;
  for (int i = 0; i < 3 && !sib; i++) if (ends_with(path, L, OL[i])) { sib = OL; ns = 3; base = L - strlen(OL[i]); }
  for (int i = 0; i < 2 && !sib; i++) if (ends_with(path, L, IR[i])) { sib = IR; ns = 2; base = L - strlen(IR[i]); }
  if (!sib || base + 16 >= 4096) return -1;
  char q[4096]; memcpy(q, path, base);
  long sum = 0, n = 0; struct stat st;
  for (int i = 0; i < ns; i++) {
    strcpy(q + base, sib[i]);
    if (stat(q, &st) == 0) { sum += (long)st.st_size; n++; }
  }
  return n ? sum / n : -1;
}

static int is_lean_artifact(int fd, long *gv) {
  char p[64], path[4096];
  snprintf(p, sizeof p, "/proc/self/fd/%d", fd);
  ssize_t n = readlink(p, path, sizeof path - 1);
  if (n <= 0) return 0;
  path[n] = 0;
  if (!is_artifact_name(path, (size_t)n)) return 0;
  *gv = min_bytes > 0 ? group_value(path, (size_t)n) : -1;
  return 1;
}


static int cmp_long(const void *a, const void *b) {
  long x = *(const long *)a, y = *(const long *)b; return (x > y) - (x < y);
}

// Find "--setup FILE" in /proc/self/cmdline; collect sizes of all artifact paths in FILE (JSON
// strings starting with '/'); return the cutoff so that at most `budget` artifacts are >= cutoff.
static long cutoff_from_setup(long budget) {
  static char cl[1 << 16];
  int fd = open("/proc/self/cmdline", O_RDONLY | O_CLOEXEC); if (fd < 0) return 0;
  ssize_t n = read(fd, cl, sizeof cl - 1); close(fd); if (n <= 0) return 0; cl[n] = 0;
  const char *setup = NULL;
  for (char *a = cl; a < cl + n; a += strlen(a) + 1)
    if (strcmp(a, "--setup") == 0 && a + strlen(a) + 1 < cl + n) { setup = a + strlen(a) + 1; break; }
  if (!setup) return 0;
  FILE *f = fopen(setup, "re"); if (!f) return 0;
  size_t cap = 1 << 20, len = 0; char *buf = malloc(cap);
  for (size_t r; buf && (r = fread(buf + len, 1, cap - len, f)) > 0;) {
    len += r; if (len == cap) { cap *= 2; char *nb = realloc(buf, cap); if (!nb) { free(buf); buf = NULL; } else buf = nb; }
  }
  fclose(f); if (!buf) return 0;
  size_t scap = 1 << 16, ns = 0; long *sz = malloc(scap * sizeof(long));
  for (size_t i = 0; sz && i < len; i++) {
    if (buf[i] != '"' || i + 1 >= len || buf[i + 1] != '/') continue;
    size_t j = i + 1; while (j < len && buf[j] != '"' && buf[j] != '\\') j++;
    if (j >= len || buf[j] != '"') { i = j; continue; }
    size_t L = j - (i + 1);
    if (L < 4096 && is_artifact_name(buf + i + 1, L)) {
      long v = group_value(buf + i + 1, L);
      if (v >= 0) {
        if (ns == scap) { scap *= 2; long *nz = realloc(sz, scap * sizeof(long)); if (!nz) { free(sz); sz = NULL; break; } sz = nz; }
        sz[ns++] = v;
      }
    }
    i = j;
  }
  free(buf);
  long cut = 0;
  if (sz) {
    setup_files = (long)ns;
    if ((long)ns > budget) {
      qsort(sz, ns, sizeof(long), cmp_long);
      cut = budget > 0 ? sz[ns - (size_t)budget] : sz[ns - 1] + 1;  // budget 0: deny every listed group
    }
    free(sz);
  }
  return cut;
}

__attribute__((constructor)) static void og_init(void) {
  real_mmap = (mmap_fn)dlsym(RTLD_NEXT, "mmap");
  const char *s;
  if ((s = getenv("OLEANGUARD_MAX_MAPS")) && atol(s) > 0) max_maps = atol(s);
  if ((s = getenv("OLEANGUARD_EVERY")) && atol(s) > 0) every = atol(s);
  verbose = (s = getenv("OLEANGUARD_VERBOSE")) && s[0] == '1';
  if ((s = getenv("OLEANGUARD_RESERVE")) && atol(s) >= 0) reserve = atol(s);
  if ((s = getenv("OLEANGUARD_MIN_BYTES"))) { min_bytes = atol(s); atomic_store(&inited, 1); }
}

static void lazy_init(void) {  // called with mu held
  if (atomic_load(&inited)) return;
  long budget = max_maps - count_maps() - reserve;
  min_bytes = cutoff_from_setup(budget > 0 ? budget : 0);
  atomic_store(&inited, 1);
}

__attribute__((destructor)) static void og_fini(void) {
  if (verbose)
    fprintf(stderr, "oleanguard: pid %d max_maps %ld seen %ld denied %ld last_count %ld counts %ld denied_bytes %ld min_bytes %ld setup_files %ld small_denied %ld\n", (int)getpid(),
            max_maps, (long)n_seen, (long)n_denied, (long)last_count, n_counts, (long)denied_bytes, min_bytes, setup_files, (long)n_small);
}

void *mmap(void *addr, size_t len, int prot, int flags, int fd, off_t off) {
  if (!real_mmap) real_mmap = (mmap_fn)dlsym(RTLD_NEXT, "mmap");
  long gv = -1;
  if (fd >= 0 && (flags & MAP_FIXED_NOREPLACE) && !atomic_load(&inited)) {
    pthread_mutex_lock(&mu); lazy_init(); pthread_mutex_unlock(&mu);
  }
  if (fd >= 0 && (flags & MAP_FIXED_NOREPLACE) && is_lean_artifact(fd, &gv)) {
    atomic_fetch_add(&n_seen, 1);
    int small = gv >= 0 && gv < min_bytes;
    if (!sticky && !small) {
      pthread_mutex_lock(&mu);
      if (!sticky && ++est >= next_check) {
        long c = count_maps(); n_counts++;
        atomic_store(&last_count, c);
        if (c < 0 || c > max_maps) atomic_store(&sticky, 1);
        else { long step = (max_maps - c) / 2; est = c; next_check = c + (step > every ? step : every); }
      }
      pthread_mutex_unlock(&mu);
    }
    if (small) atomic_fetch_add(&n_small, 1);
    if (sticky || small) {
      atomic_fetch_add(&n_denied, 1);
      atomic_fetch_add(&denied_bytes, (long)len);
      errno = ENOMEM;
      return MAP_FAILED;
    }
  }
  return real_mmap(addr, len, prot, flags, fd, off);
}

void *mmap64(void *addr, size_t len, int prot, int flags, int fd, off_t off) {
  return mmap(addr, len, prot, flags, fd, off);
}
RH_EMBED_93369C37
    echo "f574032f4cdd181643b1ffe6a03cf1ea6f6ff45bc5817f101183ff3d82b54f66  $1/oleanguard/oleanguard.c" | sha256sum -c --quiet --strict || die "embedded oleanguard/oleanguard.c corrupted"
    mkdir -p "$1/$(dirname oleanguard/oleanguard.so)"; base64 -d > "$1/oleanguard/oleanguard.so" <<'RH_EMBED_FC401DB4'
f0VMRgIBAQAAAAAAAAAAAAMAPgABAAAAAAAAAAAAAABAAAAAAAAAABBPAAAAAAAAAAAAAEAAOAAM
AEAAIAAfAAEAAAAEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAqA0AAAAAAACoDQAAAAAAAAAQ
AAAAAAAAAQAAAAUAAAAAEAAAAAAAAAAQAAAAAAAAABAAAAAAAADpEQAAAAAAAOkRAAAAAAAAABAA
AAAAAAABAAAABAAAAAAwAAAAAAAAADAAAAAAAAAAMAAAAAAAAFgEAAAAAAAAWAQAAAAAAAAAEAAA
AAAAAAEAAAAGAAAAsD0AAAAAAACwTQAAAAAAALBNAAAAAAAAeAMAAAAAAABIBAEAAAAAAAAQAAAA
AAAAAgAAAAYAAAD4PQAAAAAAAPhNAAAAAAAA+E0AAAAAAADQAQAAAAAAANABAAAAAAAACAAAAAAA
AAAEAAAABAAAAOACAAAAAAAA4AIAAAAAAADgAgAAAAAAACAAAAAAAAAAIAAAAAAAAAAIAAAAAAAA
AAQAAAAEAAAAAAMAAAAAAAAAAwAAAAAAAAADAAAAAAAAJAAAAAAAAAAkAAAAAAAAAAQAAAAAAAAA
BwAAAAQAAACwPQAAAAAAALBNAAAAAAAAsE0AAAAAAAAAAAAAAAAAAAAAAQAAAAAAAQAAAAAAAABT
5XRkBAAAAOACAAAAAAAA4AIAAAAAAADgAgAAAAAAACAAAAAAAAAAIAAAAAAAAAAIAAAAAAAAAFDl
dGQEAAAAaDEAAAAAAABoMQAAAAAAAGgxAAAAAAAAbAAAAAAAAABsAAAAAAAAAAQAAAAAAAAAUeV0
ZAYAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAAAAAAAABS5XRk
BAAAALA9AAAAAAAAsE0AAAAAAACwTQAAAAAAAFACAAAAAAAAUAIAAAAAAAABAAAAAAAAAAQAAAAQ
AAAABQAAAEdOVQACAADABAAAAAMAAAAAAAAABAAAABQAAAADAAAAR05VAI5XbTyq98hj4jJ+NGWM
ypM0J178AAAAAAIAAAAjAAAAAQAAAAYAAAAgAAQEAAABACMAAAAAAAAAcLGafJvUDA4AAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAADBAAAAEgAAAAAAAAAAAAAAAAAAAAAAAACjAAAAEgAAAAAAAAAAAAAA
AAAAAAAAAABSAQAAEgAAAAAAAAAAAAAAAAAAAAAAAADwAAAAEgAAAAAAAAAAAAAAAAAAAAAAAAAQ
AAAAIAAAAAAAAAAAAAAAAAAAAAAAAAB/AAAAEgAAAAAAAAAAAAAAAAAAAAAAAABXAQAAEgAAAAAA
AAAAAAAAAAAAAAAAAAA9AQAAEgAAAAAAAAAAAAAAAAAAAAAAAACyAAAAEgAAAAAAAAAAAAAAAAAA
AAAAAADPAAAAEgAAAAAAAAAAAAAAAAAAAAAAAABLAQAAEgAAAAAAAAAAAAAAAAAAAAAAAACLAAAA
EgAAAAAAAAAAAAAAAAAAAAAAAACSAAAAEgAAAAAAAAAAAAAAAAAAAAAAAABMAQAAEgAAAAAAAAAA
AAAAAAAAAAAAAAA+AQAAEgAAAAAAAAAAAAAAAAAAAAAAAABrAAAAEgAAAAAAAAAAAAAAAAAAAAAA
AABVAAAAEgAAAAAAAAAAAAAAAAAAAAAAAAApAQAAEgAAAAAAAAAAAAAAAAAAAAAAAAByAAAAEgAA
AAAAAAAAAAAAAAAAAAAAAAABAAAAIAAAAAAAAAAAAAAAAAAAAAAAAACGAAAAEgAAAAAAAAAAAAAA
AAAAAAAAAADIAAAAEgAAAAAAAAAAAAAAAAAAAAAAAABkAAAAEgAAAAAAAAAAAAAAAAAAAAAAAAAU
AQAAEgAAAAAAAAAAAAAAAAAAAAAAAAA2AQAAEgAAAAAAAAAAAAAAAAAAAAAAAABDAQAAEgAAAAAA
AAAAAAAAAAAAAAAAAAAxAQAAEgAAAAAAAAAAAAAAAAAAAAAAAAAwAQAAEgAAAAAAAAAAAAAAAAAA
AAAAAAC7AAAAEgAAAAAAAAAAAAAAAAAAAAAAAADdAAAAEgAAAAAAAAAAAAAAAAAAAAAAAAAsAAAA
IAAAAAAAAAAAAAAAAAAAAAAAAABGAAAAIgAAAAAAAAAAAAAAAAAAAAAAAAABAQAAEgAAAAAAAAAA
AAAAAAAAAAAAAADWAAAAEQAAAAAAAAAAAAAAAAAAAAAAAADrAAAAEgAOAOAaAAAAAAAA6wYAAAAA
AABdAQAAEgAOANAhAAAAAAAACQAAAAAAAAAAX19nbW9uX3N0YXJ0X18AX0lUTV9kZXJlZ2lzdGVy
VE1DbG9uZVRhYmxlAF9JVE1fcmVnaXN0ZXJUTUNsb25lVGFibGUAX19jeGFfZmluYWxpemUAX190
bHNfZ2V0X2FkZHIAbWVtbWVtAG1lbWNtcABfX21lbWNweV9jaGsAc3RyY3B5AHN0YXQAc3RybGVu
AF9fc3RhY2tfY2hrX2ZhaWwAX19zbnByaW50Zl9jaGsAcmVhZGxpbmsAZGxzeW0AZ2V0ZW52AHN0
cnRvbABnZXRwaWQAc3RkZXJyAF9fZnByaW50Zl9jaGsAbW1hcABfX2Vycm5vX2xvY2F0aW9uAHB0
aHJlYWRfbXV0ZXhfbG9jawBwdGhyZWFkX211dGV4X3VubG9jawBzdHJjbXAAZm9wZW4AbWFsbG9j
AGZyZWFkAHJlYWxsb2MAZmNsb3NlAGZyZWUAcXNvcnQAbW1hcDY0AGxpYmMuc28uNgBsZC1saW51
eC14ODYtNjQuc28uMgBHTElCQ18yLjMAR0xJQkNfMi4zNABHTElCQ18yLjMzAEdMSUJDXzIuNABH
TElCQ18yLjMuNABHTElCQ18yLjIuNQAAAAACAAMAAgACAAEAAgACAAIAAgACAAIAAgAEAAIAAgAC
AAUAAgADAAEABgACAAIAAgACAAIAAgACAAcAAwABAAIAAgACAAEAAQABAAEAbgEAABAAAAAgAAAA
E2lpDQAABQCDAQAAAAAAAAEABQBkAQAAEAAAAAAAAAC0kZYGAAAHAI0BAAAQAAAAs5GWBgAABgCY
AQAAEAAAABRpaQ0AAAQAowEAABAAAAB0GWkJAAADAK0BAAAQAAAAdRppCQAAAgC5AQAAAAAAALBN
AAAAAAAACAAAAAAAAADAFgAAAAAAALhNAAAAAAAACAAAAAAAAADAFAAAAAAAAMBNAAAAAAAACAAA
AAAAAACAFgAAAAAAAMhNAAAAAAAACAAAAAAAAAAAFAAAAAAAANBNAAAAAAAACAAAAAAAAAAbMAAA
AAAAANhNAAAAAAAACAAAAAAAAAAXMAAAAAAAAOBNAAAAAAAACAAAAAAAAAAQMAAAAAAAAOhNAAAA
AAAACAAAAAAAAAC3MAAAAAAAAPBNAAAAAAAACAAAAAAAAADFMAAAAAAAAAhRAAAAAAAACAAAAAAA
AAAIUQAAAAAAAMhPAAAAAAAAEAAAAAAAAAAAAAAAAAAAANhPAAAAAAAABgAAAAUAAAAAAAAAAAAA
AOBPAAAAAAAABgAAABQAAAAAAAAAAAAAAOhPAAAAAAAABgAAAB8AAAAAAAAAAAAAAPBPAAAAAAAA
BgAAACAAAAAAAAAAAAAAAPhPAAAAAAAABgAAACIAAAAAAAAAAAAAABhQAAAAAAAABwAAAAEAAAAA
AAAAAAAAACBQAAAAAAAABwAAAAIAAAAAAAAAAAAAAChQAAAAAAAABwAAAAMAAAAAAAAAAAAAADBQ
AAAAAAAABwAAAAQAAAAAAAAAAAAAADhQAAAAAAAABwAAAAYAAAAAAAAAAAAAAEBQAAAAAAAABwAA
AAcAAAAAAAAAAAAAAEhQAAAAAAAABwAAAAgAAAAAAAAAAAAAAFBQAAAAAAAABwAAAAkAAAAAAAAA
AAAAAFhQAAAAAAAABwAAAAoAAAAAAAAAAAAAAGBQAAAAAAAABwAAAAsAAAAAAAAAAAAAAGhQAAAA
AAAABwAAACMAAAAAAAAAAAAAAHBQAAAAAAAABwAAAAwAAAAAAAAAAAAAAHhQAAAAAAAABwAAAA0A
AAAAAAAAAAAAAIBQAAAAAAAABwAAAA4AAAAAAAAAAAAAAIhQAAAAAAAABwAAAA8AAAAAAAAAAAAA
AJBQAAAAAAAABwAAABAAAAAAAAAAAAAAAJhQAAAAAAAABwAAABEAAAAAAAAAAAAAAKBQAAAAAAAA
BwAAABIAAAAAAAAAAAAAAKhQAAAAAAAABwAAABMAAAAAAAAAAAAAALBQAAAAAAAABwAAABUAAAAA
AAAAAAAAALhQAAAAAAAABwAAABYAAAAAAAAAAAAAAMBQAAAAAAAABwAAABcAAAAAAAAAAAAAAMhQ
AAAAAAAABwAAABgAAAAAAAAAAAAAANBQAAAAAAAABwAAABkAAAAAAAAAAAAAANhQAAAAAAAABwAA
ABoAAAAAAAAAAAAAAOBQAAAAAAAABwAAABsAAAAAAAAAAAAAAOhQAAAAAAAABwAAABwAAAAAAAAA
AAAAAPBQAAAAAAAABwAAAB0AAAAAAAAAAAAAAPhQAAAAAAAABwAAAB4AAAAAAAAAAAAAAABRAAAA
AAAABwAAACEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPMPHvpIg+wI
SIsF0T8AAEiFwHQC/9BIg8QIwwAAAAAA/zXiPwAA8v8l4z8AAA8fAPMPHvpoAAAAAPLp4f///5Dz
Dx76aAEAAADy6dH///+Q8w8e+mgCAAAA8unB////kPMPHvpoAwAAAPLpsf///5DzDx76aAQAAADy
6aH///+Q8w8e+mgFAAAA8umR////kPMPHvpoBgAAAPLpgf///5DzDx76aAcAAADy6XH///+Q8w8e
+mgIAAAA8ulh////kPMPHvpoCQAAAPLpUf///5DzDx76aAoAAADy6UH///+Q8w8e+mgLAAAA8ukx
////kPMPHvpoDAAAAPLpIf///5DzDx76aA0AAADy6RH///+Q8w8e+mgOAAAA8ukB////kPMPHvpo
DwAAAPLp8f7//5DzDx76aBAAAADy6eH+//+Q8w8e+mgRAAAA8unR/v//kPMPHvpoEgAAAPLpwf7/
/5DzDx76aBMAAADy6bH+//+Q8w8e+mgUAAAA8umh/v//kPMPHvpoFQAAAPLpkf7//5DzDx76aBYA
AADy6YH+//+Q8w8e+mgXAAAA8ulx/v//kPMPHvpoGAAAAPLpYf7//5DzDx76aBkAAADy6VH+//+Q
8w8e+mgaAAAA8ulB/v//kPMPHvpoGwAAAPLpMf7//5DzDx76aBwAAADy6SH+//+Q8w8e+mgdAAAA
8ukR/v//kPMPHvry/yXVPQAADx9EAADzDx768v8l7T0AAA8fRAAA8w8e+vL/JeU9AAAPH0QAAPMP
Hvry/yXdPQAADx9EAADzDx768v8l1T0AAA8fRAAA8w8e+vL/Jc09AAAPH0QAAPMPHvry/yXFPQAA
Dx9EAADzDx768v8lvT0AAA8fRAAA8w8e+vL/JbU9AAAPH0QAAPMPHvry/yWtPQAADx9EAADzDx76
8v8lpT0AAA8fRAAA8w8e+vL/JZ09AAAPH0QAAPMPHvry/yWVPQAADx9EAADzDx768v8ljT0AAA8f
RAAA8w8e+vL/JYU9AAAPH0QAAPMPHvry/yV9PQAADx9EAADzDx768v8ldT0AAA8fRAAA8w8e+vL/
JW09AAAPH0QAAPMPHvry/yVlPQAADx9EAADzDx768v8lXT0AAA8fRAAA8w8e+vL/JVU9AAAPH0QA
APMPHvry/yVNPQAADx9EAADzDx768v8lRT0AAA8fRAAA8w8e+vL/JT09AAAPH0QAAPMPHvry/yU1
PQAADx9EAADzDx768v8lLT0AAA8fRAAA8w8e+vL/JSU9AAAPH0QAAPMPHvry/yUdPQAADx9EAADz
Dx768v8lFT0AAA8fRAAA8w8e+vL/JQ09AAAPH0QAAPMPHvry/yUFPQAADx9EAADzDx76ixXOPQEA
hdJ1AcNBV0FWQVVBVFVTSIPsKEiLPYw9AQBIiXwkGEiLNbA9AQBIixWxPQEASIl0JBBIiVQkCEyL
PXA9AQBMizURPQEATIstaj0BAEyLJWs9AQBIiy1sPQEASIsdtTwAAOgw/v//SYnpSYnYicFQSIt8
JCBIiwVzOwAAV0iLdCQgVkiLVCQgvgEAAABSSI0VOhwAAEFXQVZBVUFUSIs4McDoMP///0iDxGhb
XUFcQV1BXkFfw5DzDx76VUjHx/////9IjTVhGwAA6Pj+//9IjT1aGwAASIkFCj0BAOg1/f//SIXA
dBsx9roKAAAASInHSInF6F7+//9IhcAPj9wAAABIjT07GwAA6An9//9IicVIhcB0GDH2ugoAAABI
icfoMv7//0iFwA+PlQAAAEiNPSAbAADo3fz//zHSSIXAdAgx0oA4MQ+UwkiNPRgbAACJFXk8AQDo
vPz//0iJxUiFwHQUMfa6CgAAAEiJx+jl/f//SIXAeTRIjT39GgAA6JT8//9IicdIhcB0HroKAAAA
MfbowP3//0iJBUE8AQC4AQAAAIcF9jsBAF3DugoAAAAx9kiJ7+id/f//SIkFRjsAAOu0ugoAAAAx
9kiJ7+iF/f//SIkFNjsAAOlQ////ugoAAAAx9kiJ7+hq/f//SIkFIzsAAOkJ////Zi4PH4QAAAAA
AA8fQABIjT0ROwAASI0FCjsAAEg5+HQVSIsFrjkAAEiFwHQJ/+APH4AAAAAAww8fgAAAAABIjT3h
OgAASI012joAAEgp/kiJ8EjB7j9IwfgDSAHGSNH+dBRIiwV9OQAASIXAdAj/4GYPH0QAAMMPH4AA
AAAA8w8e+oA9tToAAAB1K1VIgz1aOQAAAEiJ5XQMSIs9ZjoAAOhp+///6GT////GBY06AAABXcMP
HwDDDx+AAAAAAPMPHvrpd////w8fgAAAAADzDx76SIsGSDkHD5/AD5zCD7bSD7bAKdDDDx+AAAAA
AEFUMcC+AAAIAEiNPQAZAABVU+ip/P//hcB4ZInFRTHkSI09sTgAAOgE/P//ugAAAQCJ70iNmAAA
AABIid7ozvv//0iFwH4pSInaSAHYDx8AMcmAOgoPlMFIg8IBSQHMSDnCdezrumYuDx+EAAAAAACJ
7+iJ+///TIngW11BXMNJx8T/////6+8PH4QAAAAAAFW5BgAAAEiNFYMYAABIif1TSInzSIPsCOjT
+///SYnAuAEAAABNhcB0DkiDxAhbXcMPH4AAAAAAMcBIg/sDdupIjUQd/WaBOC5pdCRIg/sHdkBI
jUQd+YE4LmlyLnQhuAEAAABIg8QIg/ABW13DZpCAeAJydda4AQAAAOutDx8AZoF4BHNpddeAeAZn
ddExwOvSMcDrlGYuDx+EAAAAAABBV0FWQVVBVFVTSIHsABAAAEiDDCQASIHsuAAAAEiNLZw1AAC6
BgAAAEyNPcAXAABMjW0YZEiLBCUoAAAASImEJKgQAAAxwEmJ/kmJ9Ew54g+H2gAAAEyJ40yJ/kgp
00mNPB7oiPr//4XAD4XAAAAASI1DEEg9/w8AAA+HPgEAAEyNrCSgAAAASInauQAQAABMifZMie/o
hfr//0iNFR41AAC4AwAAAIPoAUwB60mJ10Ux5EiNRMIIMe1MjXQkEEiJRCQIDx9AAEmLN0iJ3+ht
+f//TIn2TInv6FL6//+FwHUJSANsJEBJg8QBSYPHCEw7fCQIddJNheQPhL8AAABIiehImUn3/EiL
lCSoEAAAZEgrFCUoAAAAD4XCAAAASIHEuBAAAFtdQVxBXUFeQV/DSIPFCEw57XQUTIt9AEyJ/+hr
+f//SInC6QD///9Jg/wGdmVJjVwk+UmNBB6BOC5pci50bEmNXCT9SY0EHmaBOC5pdUqAeAJydURI
jUMQSD3/DwAAdzhMjawkoAAAAEiJ2rkAEAAATIn2TInv6H/5//9IjRUINAAAuAIAAADp9f7//2YP
H0QAAEmD/AJ3pkjHwP/////pPf///2YPH0QAAGaBeARzaXWMgHgGZ3WG65ro2/j//2ZmLg8fhAAA
AAAAQVRVU0iB7AAQAABIgwwkAEiD7FC6AQAAAEyNBfMVAAC5QAAAAGRIiwQlKAAAAEiJhCRIEAAA
McBIieVBiflIifNIie++QAAAAEyNZCRA6M33//+6/w8AAEyJ5kiJ7+gd+P//SIXAfkBIicZMiefG
RARAAEiJxej1/P//hcB0KUiDPVE3AQAASMfA/////34LSInuTInn6HX9//9IiQO4AQAAAOsFDx8A
McBIi5QkSBAAAGRIKxQlKAAAAHUMSIHEUBAAAFtdQVzD6AL4//9mkPMPHvpBV02Jz0FWQYnWQVVJ
if1BVEGJzFVIifVTRInDSIPseGRIiwQlKAAAAEiJRCRoMcBIgz3UNgEAAA+E9gAAAEjHRCRg////
/4XbeAlB98QAABAAdUBIi0QkaGRIKwQlKAAAAA+F3wUAAEiDxHhNiflBidhEieFbRInySInuTInv
XUFcQV1BXkFf/yV+NgEAZg8fRAAAiwUqNgEAhcAPhLoAAABIjXQkYInf6H7+//+FwHSi8EiDBTE2
AQABSItEJGBIhcAPiLMBAABIOwU0NgEAD42mAQAAiwXsNQEA8EiDBec1AQABiwXdNQEA8EiDBfA1
AQAB8EgBLdg1AQDoa/b//8cADAAAAEiLRCRoZEgrBCUoAAAAD4UsBQAASIPEeEjHwP////9bXUFc
QV1BXkFfww8fAEiNNRUUAABIx8f/////6KX3//9IiQW+NQEA6ev+//9mDx+EAAAAAABIjQU5NQEA
SInHSIlEJAjonPf//4sFTjUBAIXAdBJIi3wkCOgY9///6Rn///8PHwBIiwWpNAAASIlEJCDob/r/
/0iNPREUAAC+AAAIAEiJRCQoSIsFdzQAAEiJRCQwMcDoC/f//4nHhcAPiJUAAABIjQ2qNAAAuv//
AACJRCQQSInO6Dn2//+LfCQQSIkEJOgc9v//SIsUJEiF0n5nSI0NfDQAAEiNBBHGBBEASIkEJEg5
yHZPSIlsJBCJXCQYSInLDx+AAAAAAEiJ30iNNZoTAADoGfb//0iJ34nF6K/1//9IjVwDAYXtD4U6
AQAASInfSItsJBCLXCQYSDk8JA+HgAAAADHASIkFmzQBALgBAAAAhwVQNAEA6QH///8PHwCLBUY0
AQCFwHVHSI0FDzQBAEiJx0iJRCQI6HL2//+LBSg0AQCFwHUfSIsF2TMBAEiDwAFIOwXWMwEASIkF
xzMBAA+NtwIAAEiLfCQI6M/1//+LBfUzAQCFwA+Eef3//+kL/v//SI016RIAAOjw9f//SIlEJBBI
hcAPhGb///+/AAAQAOio9f//SMcEJAAAEABFMdJIhcAPhFECAABIiWwkGEiJxYlcJDhMidMPH0QA
AEiLFCRIi0wkEEiNfB0AvgEAAABIKdroVfT//0iFwHRQSAHDSDscJHXXSI0UG0iJ70iJ1kiJFCTo
VPX//0iLFCRIhcAPhOABAABIiRQkSInF665mDx9EAABIORwkD4eW/v//SItsJBCLXCQY6cT+//9I
i3wkEEmJ2kmJ64tcJDhMiVwkQEiLbCQYTIlUJDhIiUQkGOgI9P//vwAACADo3vT//0yLVCQ4TItc
JEBIiQQkTYXSD4RnAgAARTHASIXASItUJBhIx0QkEAAAAQB1GulMAgAADx9AAEmNPAOAPy90dUiJ
wkw50nMQQYA8EyJIjUIBde1MOdBy30yJ30yJRCQQ6Crz//9Ii0QkILoAAAAASCtEJChIK0QkMEyL
RCQQSA9J0EyJBaYyAQBJidFMOcIPjHUBAAAxwEiLPCRIiUQkEOjq8v//SItEJBDp5v3//0CA/iJ0
JkiJwUiDwAFMOdBzEUEPtjQDQID+XHXjQID+InQJSI1RAulo////SInOSCnWSIH+/w8AAHfoTIlc
JFhMiVQkUEyJRCRISIlMJEBIiXQkOEiJfCQY6ML3//9Ii3wkGEiLdCQ4hcBIi0wkQEyLRCRITItU
JFBMi1wkWHSjTIlcJEhMiVQkQEyJRCQ4SIlMJBjoJ/j//0iLTCQYTItEJDhIhcBMi1QkQEyLXCRI
SInCD4hq////TDtEJBAPhDEBAABIiwQkSokUwEiNUQJJg8AB6bv+//9JieuLXCQ4SItsJBhMid/o
8/H//0iLfCQQ6Fny//8xwOno/P//6I32//9IgwX1MAEAAUiJwUiHBUsxAQBIhckPiIsAAABIiwWb
MAAASDnIfH9IKci+AgAAAEiJDc8wAQBImUj3/kiLFXMwAABIOdBID0zCSAHISIkFujABAOns/P//
SIs8JEyJxroIAAAASI0NAvb//0iJRCQYTIlEJBBMiUwkIOiO8f//SItEJBhMi0QkEEiFwH4oTItM
JCBIiwwkTInATCnISIsEwek//v//uAEAAACHBZgwAQDpjvz//0iLBCRKi0TA+EiDwAHpHf7//+iw
8f//TInf6Ajx//9IgzwkAA+EAfz//0jHBZIwAQAAAAAAMcDp8/3//0yJxkiLPCRIiUQkOEuNBABI
weYETIlcJFBMiVQkSEiJTCRATIlEJBhIiUQkEOgZ8v//TItEJBhIi1QkOEiFwEiLTCRATItUJEhM
i1wkUHQJSIkEJOl2/v//SIs8JEyJXCQQ6ITw//9Ii3wkEOh68P//6Xn7//8PH0QAAPMPHvrp5/D/
/wAAAPMPHvpIg+wISIPECMMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAL3Byb2Mvc2VsZi9tYXBzAC5vbGVhbgAu
aXIALmlyLnNpZwAvcHJvYy9zZWxmL2ZkLyVkAG1tYXAAT0xFQU5HVUFSRF9NQVhfTUFQUwBPTEVB
TkdVQVJEX0VWRVJZAE9MRUFOR1VBUkRfVkVSQk9TRQBPTEVBTkdVQVJEX1JFU0VSVkUAT0xFQU5H
VUFSRF9NSU5fQllURVMAL3Byb2Mvc2VsZi9jbWRsaW5lAC0tc2V0dXAAcmUALm9sZWFuLnNlcnZl
cgAub2xlYW4ucHJpdmF0ZQAAAAAAb2xlYW5ndWFyZDogcGlkICVkIG1heF9tYXBzICVsZCBzZWVu
ICVsZCBkZW5pZWQgJWxkIGxhc3RfY291bnQgJWxkIGNvdW50cyAlbGQgZGVuaWVkX2J5dGVzICVs
ZCBtaW5fYnl0ZXMgJWxkIHNldHVwX2ZpbGVzICVsZCBzbWFsbF9kZW5pZWQgJWxkCgAAARsDO2wA
AAAMAAAAuN7//4gAAACo4P//sAAAALjg///IAAAAmOL//wgCAABY4///6AEAAGjl///gAAAAiOX/
//QAAAAY5v//JAEAALjm//9cAQAAqOj//7ABAAB46f//cAIAAGjw///YAgAAAAAAABQAAAAAAAAA
AXpSAAF4EAEbDAcIkAEAACQAAAAcAAAAKN7///ABAAAADhBGDhhKDwt3CIAAPxo6KjMkIgAAAAAU
AAAARAAAAPDf//8QAAAAAAAAAAAAAAAUAAAAXAAAAOjf///gAQAAAAAAAAAAAAAQAAAAdAAAAIDk
//8ZAAAAAAAAACwAAACIAAAAjOT//4gAAAAAQg4QjAJPDhiGA0EOIIMEAmkKDhhBDhBCDghBCwAA
ADQAAAC4AAAA7OT//5YAAAAAQQ4QhgJQDhiDA0cOIFYKDhhBDhBBDghIC3AKDhhEDhBBDghDCwAA
UAAAAPAAAABU5f//5QEAAABCDhCPAkIOGI4DQg4gjQRCDiiMBUEOMIYGQQ44gwdHDrggTA7wIQMI
AQoOOEEOMEEOKEIOIEIOGEIOEEIOCEELAAAANAAAAEQBAADw5v//zgAAAABCDhCMAkEOGIYDQQ4g
gwRHDqAgSQ7wIAKwCg4gQQ4YQQ4QQg4IQQscAAAAfAEAAGjh//9CAQAAAEUOEIYCAu4KDghBCwAA
AGQAAACcAQAAiOD//78AAAAAUQ4QjwJCDhiOA0IOII0EQg4ojAVBDjCGBkEOOIMHRA5gAlwOaE0O
cEYOeEsOgAFJDogBQg6QAUIOmAFCDqABTg44QQ4wQQ4oQg4gQg4YQg4QQg4IAAAAZAAAAAQCAAAA
5///6wYAAABGDhCPAkUOGI4DRQ4gjQRFDiiMBUQOMIYGRA44gwdHDrABAkwKDjhKDjBKDihCDiBC
DhhCDhBCDghMCwKLCg44SA4wQQ4oQg4gQg4YQg4QQg4IRAsAAAAQAAAAbAIAAIjt//8JAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAwBYAAAAAAADAFAAAAAAAAIAWAAAAAAAAABQAAAAAAAAbMAAAAAAAABcwAAAAAAAAEDAAAAAA
AAC3MAAAAAAAAMUwAAAAAAAAAQAAAAAAAABkAQAAAAAAAAEAAAAAAAAAbgEAAAAAAAAMAAAAAAAA
AAAQAAAAAAAADQAAAAAAAADcIQAAAAAAABkAAAAAAAAAsE0AAAAAAAAbAAAAAAAAABAAAAAAAAAA
GgAAAAAAAADATQAAAAAAABwAAAAAAAAAEAAAAAAAAAD1/v9vAAAAACgDAAAAAAAABQAAAAAAAADI
BgAAAAAAAAYAAAAAAAAAUAMAAAAAAAAKAAAAAAAAAMUBAAAAAAAACwAAAAAAAAAYAAAAAAAAAAMA
AAAAAAAAAFAAAAAAAAACAAAAAAAAANACAAAAAAAAFAAAAAAAAAAHAAAAAAAAABcAAAAAAAAA2AoA
AAAAAAAHAAAAAAAAAFgJAAAAAAAACAAAAAAAAACAAQAAAAAAAAkAAAAAAAAAGAAAAAAAAAD+//9v
AAAAANgIAAAAAAAA////bwAAAAACAAAAAAAAAPD//28AAAAAjggAAAAAAAD5//9vAAAAAAoAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPhNAAAAAAAAAAAAAAAAAAAAAAAAAAAAADAQAAAAAAAA
QBAAAAAAAABQEAAAAAAAAGAQAAAAAAAAcBAAAAAAAACAEAAAAAAAAJAQAAAAAAAAoBAAAAAAAACw
EAAAAAAAAMAQAAAAAAAA0BAAAAAAAADgEAAAAAAAAPAQAAAAAAAAABEAAAAAAAAQEQAAAAAAACAR
AAAAAAAAMBEAAAAAAABAEQAAAAAAAFARAAAAAAAAYBEAAAAAAABwEQAAAAAAAIARAAAAAAAAkBEA
AAAAAACgEQAAAAAAALARAAAAAAAAwBEAAAAAAADQEQAAAAAAAOARAAAAAAAA8BEAAAAAAAAAEgAA
AAAAAAhRAAAAAAAA4C4AAAAAAABAAAAAAAAAAMDaAAAAAAAAR0NDOiAoVWJ1bnR1IDExLjQuMC0x
dWJ1bnR1MX4yMi4wNC4zKSAxMS40LjAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAQA
8f8AAAAAAAAAAAAAAAAAAAAADgAAAAIADgDQFgAAAAAAABkAAAAAAAAAFwAAAAIADgDwFgAAAAAA
AIgAAAAAAAAAIgAAAAYAEwAAAAAAAAAAAAAAAQAAAAAAKAAAAAIADgCAFwAAAAAAAJYAAAAAAAAA
OQAAAAIADgAgGAAAAAAAAOUBAAAAAAAARQAAAAEAFgDgTQAAAAAAABgAAAAAAAAASAAAAAEAFgDQ
TQAAAAAAABAAAAAAAAAASwAAAAIADgAQGgAAAAAAAM4AAAAAAAAAXAAAAAEAGwDoUQEAAAAAAAgA
AAAAAAAAZgAAAAIADgDAFAAAAAAAAEIBAAAAAAAAbgAAAAEAGwDwUQEAAAAAAAgAAAAAAAAAeAAA
AAEAGwDYUQEAAAAAAAQAAAAAAAAAgAAAAAEAGwCoUQEAAAAAAAQAAAAAAAAAhwAAAAEAGgAQUQAA
AAAAAAgAAAAAAAAAjwAAAAEAGgAYUQAAAAAAAAgAAAAAAAAAlQAAAAEAGgAgUQAAAAAAAAgAAAAA
AAAAngAAAAIADgAAFAAAAAAAAL8AAAAAAAAApgAAAAEAGwCwUQEAAAAAAAgAAAAAAAAArgAAAAEA
GwDgUQEAAAAAAAgAAAAAAAAAugAAAAEAGwC4UQEAAAAAAAgAAAAAAAAAxwAAAAEAGwBgUQEAAAAA
AAgAAAAAAAAA0AAAAAEAGwDAUQEAAAAAAAgAAAAAAAAA2wAAAAEAGwDIUQEAAAAAAAgAAAAAAAAA
5AAAAAEAGwDQUQEAAAAAAAgAAAAAAAAA6wAAAAEAGwCsUQEAAAAAAAQAAAAAAAAA8gAAAAEAGwCA
UQEAAAAAACgAAAAAAAAA9QAAAAEAGwBgUQAAAAAAAAAAAQAAAAAA+gAAAAEAGwBoUQEAAAAAAAgA
AAAAAAAA/gAAAAEAGwBwUQEAAAAAAAgAAAAAAAAACQEAAAQA8f8AAAAAAAAAAAAAAAAAAAAAFAEA
AAIADgAQFgAAAAAAAAAAAAAAAAAAFgEAAAIADgBAFgAAAAAAAAAAAAAAAAAAKQEAAAIADgCAFgAA
AAAAAAAAAAAAAAAAPwEAAAEAGwBAUQAAAAAAAAEAAAAAAAAASwEAAAEAFQDATQAAAAAAAAAAAAAA
AAAAcgEAAAIADgDAFgAAAAAAAAAAAAAAAAAAfgEAAAEAFACwTQAAAAAAAAAAAAAAAAAACQEAAAQA
8f8AAAAAAAAAAAAAAAAAAAAAnQEAAAEAEgBUNAAAAAAAAAAAAAAAAAAAAAAAAAQA8f8AAAAAAAAA
AAAAAAAAAAAAoAAAAAIADwDcIQAAAAAAAAAAAAAAAAAAqwEAAAEAGgAIUQAAAAAAAAAAAAAAAAAA
uAEAAAEAFwD4TQAAAAAAAAAAAAAAAAAAwQEAAAAAEQBoMQAAAAAAAAAAAAAAAAAA1AEAAAEAGgAo
UQAAAAAAAAAAAAAAAAAA4AEAAAEAGQAAUAAAAAAAAAAAAAAAAAAAaAAAAAIACgAAEAAAAAAAAAAA
AAAAAAAA9gEAABIAAAAAAAAAAAAAAAAAAAAAAAAACQIAABIAAAAAAAAAAAAAAAAAAAAAAAAAJAIA
ABIAAAAAAAAAAAAAAAAAAAAAAAAANQIAABIAAAAAAAAAAAAAAAAAAAAAAAAAUgIAACAAAAAAAAAA
AAAAAAAAAAAAAAAAbgIAABIAAAAAAAAAAAAAAAAAAAAAAAAAgQIAABIAAAAAAAAAAAAAAAAAAAAA
AAAAkwIAABIAAAAAAAAAAAAAAAAAAAAAAAAApQIAABIAAAAAAAAAAAAAAAAAAAAAAAAAugIAABIA
AAAAAAAAAAAAAAAAAAAAAAAAzQIAABIAAAAAAAAAAAAAAAAAAAAAAAAAcwAAABIADgDgGgAAAAAA
AOsGAAAAAAAA4AIAABIAAAAAAAAAAAAAAAAAAAAAAAAA8wIAABIAAAAAAAAAAAAAAAAAAAAAAAAA
zgIAABIAAAAAAAAAAAAAAAAAAAAAAAAAlAIAABIAAAAAAAAAAAAAAAAAAAAAAAAADgMAABIAAAAA
AAAAAAAAAAAAAAAAAAAAIQMAABIAAAAAAAAAAAAAAAAAAAAAAAAAOgMAABIAAAAAAAAAAAAAAAAA
AAAAAAAATQMAABIAAAAAAAAAAAAAAAAAAAAAAAAAZgMAACAAAAAAAAAAAAAAAAAAAAAAAAAAdQMA
ABIAAAAAAAAAAAAAAAAAAAAAAAAAhQMAABIAAAAAAAAAAAAAAAAAAAAAAAAAmAMAABIAAAAAAAAA
AAAAAAAAAAAAAAAAqwMAABIAAAAAAAAAAAAAAAAAAAAAAAAAzAMAABIAAAAAAAAAAAAAAAAAAAAA
AAAA3wMAABIADgDQIQAAAAAAAAkAAAAAAAAA5gMAABIAAAAAAAAAAAAAAAAAAAAAAAAA+wMAABIA
AAAAAAAAAAAAAAAAAAAAAAAA+gMAABIAAAAAAAAAAAAAAAAAAAAAAAAADAQAABIAAAAAAAAAAAAA
AAAAAAAAAAAAHQQAABIAAAAAAAAAAAAAAAAAAAAAAAAANwQAACAAAAAAAAAAAAAAAAAAAAAAAAAA
UQQAACIAAAAAAAAAAAAAAAAAAAAAAAAAbAQAABIAAAAAAAAAAAAAAAAAAAAAAAAAiwQAABEAAAAA
AAAAAAAAAAAAAAAAAAAAAG9sZWFuZ3VhcmQuYwBjbXBfbG9uZwBjb3VudF9tYXBzAGJ1Zi4xAGlz
X2FydGlmYWN0X25hbWUAZ3JvdXBfdmFsdWUAT0wASVIAaXNfbGVhbl9hcnRpZmFjdABtaW5fYnl0
ZXMAb2dfaW5pdAByZWFsX21tYXAAdmVyYm9zZQBpbml0ZWQAcmVzZXJ2ZQBldmVyeQBtYXhfbWFw
cwBvZ19maW5pAG5fc21hbGwAc2V0dXBfZmlsZXMAZGVuaWVkX2J5dGVzAG5fY291bnRzAGxhc3Rf
Y291bnQAbl9kZW5pZWQAbl9zZWVuAHN0aWNreQBtdQBjbC4wAGVzdABuZXh0X2NoZWNrAGNydHN0
dWZmLmMAZGVyZWdpc3Rlcl90bV9jbG9uZXMAX19kb19nbG9iYWxfZHRvcnNfYXV4AGNvbXBsZXRl
ZC4wAF9fZG9fZ2xvYmFsX2R0b3JzX2F1eF9maW5pX2FycmF5X2VudHJ5AGZyYW1lX2R1bW15AF9f
ZnJhbWVfZHVtbXlfaW5pdF9hcnJheV9lbnRyeQBfX0ZSQU1FX0VORF9fAF9fZHNvX2hhbmRsZQBf
RFlOQU1JQwBfX0dOVV9FSF9GUkFNRV9IRFIAX19UTUNfRU5EX18AX0dMT0JBTF9PRkZTRVRfVEFC
TEVfAGdldGVudkBHTElCQ18yLjIuNQBfX3NucHJpbnRmX2Noa0BHTElCQ18yLjMuNABmcmVlQEdM
SUJDXzIuMi41AF9fZXJybm9fbG9jYXRpb25AR0xJQkNfMi4yLjUAX0lUTV9kZXJlZ2lzdGVyVE1D
bG9uZVRhYmxlAHN0cmNweUBHTElCQ18yLjIuNQBxc29ydEBHTElCQ18yLjIuNQBmcmVhZEBHTElC
Q18yLjIuNQByZWFkbGlua0BHTElCQ18yLjIuNQBnZXRwaWRAR0xJQkNfMi4yLjUAZmNsb3NlQEdM
SUJDXzIuMi41AHN0cmxlbkBHTElCQ18yLjIuNQBfX3N0YWNrX2Noa19mYWlsQEdMSUJDXzIuNABt
ZW1jbXBAR0xJQkNfMi4yLjUAX190bHNfZ2V0X2FkZHJAR0xJQkNfMi4zAHN0cmNtcEBHTElCQ18y
LjIuNQBfX21lbWNweV9jaGtAR0xJQkNfMi4zLjQAX19nbW9uX3N0YXJ0X18Ac3RhdEBHTElCQ18y
LjMzAHN0cnRvbEBHTElCQ18yLjIuNQBtZW1tZW1AR0xJQkNfMi4yLjUAcHRocmVhZF9tdXRleF91
bmxvY2tAR0xJQkNfMi4yLjUAbWFsbG9jQEdMSUJDXzIuMi41AG1tYXA2NAByZWFsbG9jQEdMSUJD
XzIuMi41AGZvcGVuQEdMSUJDXzIuMi41AGRsc3ltQEdMSUJDXzIuMzQAX19mcHJpbnRmX2Noa0BH
TElCQ18yLjMuNABfSVRNX3JlZ2lzdGVyVE1DbG9uZVRhYmxlAF9fY3hhX2ZpbmFsaXplQEdMSUJD
XzIuMi41AHB0aHJlYWRfbXV0ZXhfbG9ja0BHTElCQ18yLjIuNQBzdGRlcnJAR0xJQkNfMi4yLjUA
AC5zeW10YWIALnN0cnRhYgAuc2hzdHJ0YWIALm5vdGUuZ251LnByb3BlcnR5AC5ub3RlLmdudS5i
dWlsZC1pZAAuZ251Lmhhc2gALmR5bnN5bQAuZHluc3RyAC5nbnUudmVyc2lvbgAuZ251LnZlcnNp
b25fcgAucmVsYS5keW4ALnJlbGEucGx0AC5pbml0AC5wbHQuZ290AC5wbHQuc2VjAC50ZXh0AC5m
aW5pAC5yb2RhdGEALmVoX2ZyYW1lX2hkcgAuZWhfZnJhbWUALnRic3MALmluaXRfYXJyYXkALmZp
bmlfYXJyYXkALmRhdGEucmVsLnJvAC5keW5hbWljAC5nb3QucGx0AC5kYXRhAC5ic3MALmNvbW1l
bnQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAGwAAAAcAAAACAAAAAAAAAOACAAAAAAAA4AIAAAAAAAAgAAAAAAAAAAAAAAAA
AAAACAAAAAAAAAAAAAAAAAAAAC4AAAAHAAAAAgAAAAAAAAAAAwAAAAAAAAADAAAAAAAAJAAAAAAA
AAAAAAAAAAAAAAQAAAAAAAAAAAAAAAAAAABBAAAA9v//bwIAAAAAAAAAKAMAAAAAAAAoAwAAAAAA
ACgAAAAAAAAABAAAAAAAAAAIAAAAAAAAAAAAAAAAAAAASwAAAAsAAAACAAAAAAAAAFADAAAAAAAA
UAMAAAAAAAB4AwAAAAAAAAUAAAABAAAACAAAAAAAAAAYAAAAAAAAAFMAAAADAAAAAgAAAAAAAADI
BgAAAAAAAMgGAAAAAAAAxQEAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAABbAAAA////bwIA
AAAAAAAAjggAAAAAAACOCAAAAAAAAEoAAAAAAAAABAAAAAAAAAACAAAAAAAAAAIAAAAAAAAAaAAA
AP7//28CAAAAAAAAANgIAAAAAAAA2AgAAAAAAACAAAAAAAAAAAUAAAACAAAACAAAAAAAAAAAAAAA
AAAAAHcAAAAEAAAAAgAAAAAAAABYCQAAAAAAAFgJAAAAAAAAgAEAAAAAAAAEAAAAAAAAAAgAAAAA
AAAAGAAAAAAAAACBAAAABAAAAEIAAAAAAAAA2AoAAAAAAADYCgAAAAAAANACAAAAAAAABAAAABkA
AAAIAAAAAAAAABgAAAAAAAAAiwAAAAEAAAAGAAAAAAAAAAAQAAAAAAAAABAAAAAAAAAbAAAAAAAA
AAAAAAAAAAAABAAAAAAAAAAAAAAAAAAAAIYAAAABAAAABgAAAAAAAAAgEAAAAAAAACAQAAAAAAAA
8AEAAAAAAAAAAAAAAAAAABAAAAAAAAAAEAAAAAAAAACRAAAAAQAAAAYAAAAAAAAAEBIAAAAAAAAQ
EgAAAAAAABAAAAAAAAAAAAAAAAAAAAAQAAAAAAAAABAAAAAAAAAAmgAAAAEAAAAGAAAAAAAAACAS
AAAAAAAAIBIAAAAAAADgAQAAAAAAAAAAAAAAAAAAEAAAAAAAAAAQAAAAAAAAAKMAAAABAAAABgAA
AAAAAAAAFAAAAAAAAAAUAAAAAAAA2Q0AAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAAAACpAAAA
AQAAAAYAAAAAAAAA3CEAAAAAAADcIQAAAAAAAA0AAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAA
AAAArwAAAAEAAAAyAAAAAAAAAAAwAAAAAAAAADAAAAAAAABnAQAAAAAAAAAAAAAAAAAACAAAAAAA
AAABAAAAAAAAALcAAAABAAAAAgAAAAAAAABoMQAAAAAAAGgxAAAAAAAAbAAAAAAAAAAAAAAAAAAA
AAQAAAAAAAAAAAAAAAAAAADFAAAAAQAAAAIAAAAAAAAA2DEAAAAAAADYMQAAAAAAAIACAAAAAAAA
AAAAAAAAAAAIAAAAAAAAAAAAAAAAAAAAzwAAAAgAAAADBAAAAAAAALBNAAAAAAAAsD0AAAAAAAAA
AAEAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAAAAAAANUAAAAOAAAAAwAAAAAAAACwTQAAAAAAALA9
AAAAAAAAEAAAAAAAAAAAAAAAAAAAAAgAAAAAAAAACAAAAAAAAADhAAAADwAAAAMAAAAAAAAAwE0A
AAAAAADAPQAAAAAAABAAAAAAAAAAAAAAAAAAAAAIAAAAAAAAAAgAAAAAAAAA7QAAAAEAAAADAAAA
AAAAANBNAAAAAAAA0D0AAAAAAAAoAAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAAPoAAAAG
AAAAAwAAAAAAAAD4TQAAAAAAAPg9AAAAAAAA0AEAAAAAAAAFAAAAAAAAAAgAAAAAAAAAEAAAAAAA
AACVAAAAAQAAAAMAAAAAAAAAyE8AAAAAAADIPwAAAAAAADgAAAAAAAAAAAAAAAAAAAAIAAAAAAAA
AAgAAAAAAAAAAwEAAAEAAAADAAAAAAAAAABQAAAAAAAAAEAAAAAAAAAIAQAAAAAAAAAAAAAAAAAA
CAAAAAAAAAAIAAAAAAAAAAwBAAABAAAAAwAAAAAAAAAIUQAAAAAAAAhBAAAAAAAAIAAAAAAAAAAA
AAAAAAAAAAgAAAAAAAAAAAAAAAAAAAASAQAACAAAAAMAAAAAAAAAQFEAAAAAAAAoQQAAAAAAALgA
AQAAAAAAAAAAAAAAAAAgAAAAAAAAAAAAAAAAAAAAFwEAAAEAAAAwAAAAAAAAAAAAAAAAAAAAKEEA
AAAAAAAtAAAAAAAAAAAAAAAAAAAAAQAAAAAAAAABAAAAAAAAAAEAAAACAAAAAAAAAAAAAAAAAAAA
AAAAAFhBAAAAAAAA+AcAAAAAAAAeAAAAMQAAAAgAAAAAAAAAGAAAAAAAAAAJAAAAAwAAAAAAAAAA
AAAAAAAAAAAAAABQSQAAAAAAAJ4EAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAAAAEQAAAAMA
AAAAAAAAAAAAAAAAAAAAAAAA7k0AAAAAAAAgAQAAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAAAAAA
AA==
RH_EMBED_FC401DB4
    echo "3a6ee187c98e2f33eafe67842c19dab7ec43adccd37136386cbd598aa2f3780b  $1/oleanguard/oleanguard.so" | sha256sum -c --quiet --strict || die "embedded oleanguard/oleanguard.so corrupted"
    mkdir -p "$1/$(dirname oleanguard/oleanguard-cutoff.py)"; cat > "$1/oleanguard/oleanguard-cutoff.py" <<'RH_EMBED_47AB57C2'
#!/usr/bin/env python3
"""oleanguard-cutoff.py BUDGET DIR... -> prints OLEANGUARD_MIN_BYTES for processes without --setup
(leanchecker, lean4export, depcone, `lean` on a hand-written import file).
Same rule as oleanguard.c's auto mode, but over every Lean artifact under DIR... (a superset of any
import closure, so the cutoff is conservative = denies at least as much as needed):
group = module part-group (X.olean, X.olean.server, X.olean.private) or (X.ir.sig, X.ir);
value = mean part size; cutoff = smallest value such that at most BUDGET files have value >= cutoff.
BUDGET = OLEANGUARD_MAX_MAPS (56000) - maps not from artifacts (~100) - margin (e.g. 2000) -> 53900.
rh-forge, RIEMANN team. Reads only file sizes (os.stat); no Lean code is run."""
import os, re, sys, collections
budget = int(sys.argv[1]); dirs = sys.argv[2:]
pat = re.compile(r'(.*?)(\.olean\.server|\.olean\.private|\.olean|\.ir\.sig|\.ir)$')
g = collections.defaultdict(list)
for d in dirs:
    for root, _, files in os.walk(d):
        for f in files:
            m = pat.match(f)
            if m:
                kind = 'ir' if m.group(2).startswith('.ir') else 'ol'
                g[(root, m.group(1), kind)].append(os.stat(os.path.join(root, f)).st_size)
vals = sorted(v for parts in g.values() for v in [sum(parts) // len(parts)] * len(parts))
n = len(vals)
cut = 0 if n <= budget else (vals[n - budget] if budget > 0 else vals[-1] + 1)
den = sum(v for v in vals if v < cut)  # approx bytes denied (mean*parts = group bytes)
print(cut)
print(f'files {n} groups {len(g)} budget {budget} cutoff {cut} files_denied {sum(1 for v in vals if v < cut)} '
      f'bytes_denied~{den/1e9:.2f} GB of {sum(vals)/1e9:.2f} GB', file=sys.stderr)
RH_EMBED_47AB57C2
    echo "f3e1e038cebcd46b4a104247ce358daf2aa806c331793442b6e15c6dccf81ea7  $1/oleanguard/oleanguard-cutoff.py" | sha256sum -c --quiet --strict || die "embedded oleanguard/oleanguard-cutoff.py corrupted"
    mkdir -p "$1/$(dirname lean/StmtCheckA.lean)"; cat > "$1/lean/StmtCheckA.lean" <<'RH_EMBED_909C2313'
-- generated by rh-audit gen; see /shared/riemann/audit/p2/scripts
import Mathlib
-- verbatim copy of src/Statements.lean (minus its import line):

def RiemannZetaZerosOnLine : Prop :=
  ∀ s : ℂ, riemannZeta s = 0 → (¬∃ n : ℕ, s = -2 * ((n : ℂ) + 1)) → s ≠ 1 → s.re = 1 / 2

def DirichletLNonvanishingRightOfHalf : Prop :=
  ∀ (N : ℕ) [NeZero N] (χ : DirichletCharacter ℂ N) (s : ℂ),
    1 / 2 < s.re → (χ ≠ 1 ∨ s ≠ 1) → DirichletCharacter.LFunction χ s ≠ 0

def DirichletLZerosOnLine : Prop :=
  ∀ (N : ℕ) [NeZero N] (χ : DirichletCharacter ℂ N) (s : ℂ),
    0 < s.re → s.re < 1 → DirichletCharacter.LFunction χ s = 0 → s.re = 1 / 2

def PrimitiveDirichletLZerosOnLine : Prop :=
  ∀ (N : ℕ) [NeZero N] (χ : DirichletCharacter ℂ N), χ.IsPrimitive →
    ∀ s : ℂ, 0 < s.re → s.re < 1 → DirichletCharacter.LFunction χ s = 0 → s.re = 1 / 2

-- end copy
open Lean Elab Command

/-- statement roots: Mathlib's RH plus the four project Props (defined in Statements.lean,
which imports only Mathlib). -/
def stmtRoots : List Name :=
  [`RiemannHypothesis, `RiemannZetaZerosOnLine, `DirichletLNonvanishingRightOfHalf,
   `DirichletLZerosOnLine, `PrimitiveDirichletLZerosOnLine]

def mainThms : List (Name × Name) :=
  [(`riemannHypothesis, `RiemannHypothesis),
   (`riemannZeta_eq_zero_re, `RiemannZetaZerosOnLine),
   (`LFunction_ne_zero_of_half_lt_re, `DirichletLNonvanishingRightOfHalf),
   (`LFunction_eq_zero_re, `DirichletLZerosOnLine),
   (`LFunction_eq_zero_re_of_isPrimitive, `PrimitiveDirichletLZerosOnLine)]

def modOf (env : Environment) (n : Name) : Name :=
  match env.getModuleIdxFor? n with
  | some idx => env.header.moduleNames[idx.toNat]!   -- if `ModuleIdx` is a Nat alias, drop `.toNat`
  | none => `«<current file>»

/-- transitive closure of constants mentioned by types AND values (definitions are unfolded:
the meaning of a statement depends on the bodies of the definitions it mentions). Theorem
values are NOT followed (proof irrelevance: a statement's meaning does not depend on proofs). -/
partial def stmtClosure (env : Environment) (todo : List Name) (seen : NameSet) : NameSet :=
  match todo with
  | [] => seen
  | n :: rest =>
    if seen.contains n then stmtClosure env rest seen else
    let seen := seen.insert n
    match env.find? n with
    | none => stmtClosure env rest seen
    | some ci =>
      let vs : Array Name := match ci with
        | .thmInfo _ => #[]
        | _ => (ci.value? (allowOpaque := true)).map (·.getUsedConstants) |>.getD #[]
      stmtClosure env (rest ++ (ci.type.getUsedConstants ++ vs).toList) seen

def checkMain : Bool := false

run_cmd do
  let env ← getEnv
  if checkMain then
    for (thm, stmt) in mainThms do
      let some ci := env.find? thm | throwError "MISSING {thm}"
      unless ci matches .thmInfo _ do throwError "NOT-A-THEOREM {thm}"
      unless ci.type == .const stmt [] do throwError "TYPE-MISMATCH {thm} : {ci.type}"
      unless ci.levelParams.isEmpty do throwError "UNIVERSE-PARAMS {thm}"
      logInfo m!"TYPE-OK {thm} : {stmt}  (theorem in module {modOf env thm})"
  let cl := stmtClosure env stmtRoots {}
  let names := cl.toList.toArray.qsort (·.toString < ·.toString)
  let mut out := ""
  for n in names do
    let some ci := env.find? n | continue
    let kind := match ci with
      | .defnInfo _ => "def" | .thmInfo _ => "thm" | .axiomInfo _ => "AXIOM" | .opaqueInfo _ => "opaque"
      | .quotInfo _ => "quot" | .inductInfo _ => "induct" | .ctorInfo _ => "ctor" | .recInfo _ => "rec"
    let vh := (ci.value? (allowOpaque := true)).map (·.hash) |>.getD 0
    out := out ++ s!"STMT-CLOSURE {n} kind={kind} mod={modOf env n} lps={ci.levelParams} " ++
      s!"tyhash={ci.type.hash} valhash={if ci matches .thmInfo _ then 0 else vh}\n"
  IO.println out
  logInfo m!"closure size {names.size}"

#print RiemannHypothesis
#print RiemannZetaZerosOnLine
#print DirichletLNonvanishingRightOfHalf
#print DirichletLZerosOnLine
#print PrimitiveDirichletLZerosOnLine
#check @riemannZeta
#check @DirichletCharacter.LFunction
#check @DirichletCharacter.IsPrimitive
RH_EMBED_909C2313
    echo "574f1be9dc08cb3a71d0ecd038eac022c591460f51a42d695a991b4622884908  $1/lean/StmtCheckA.lean" | sha256sum -c --quiet --strict || die "embedded lean/StmtCheckA.lean corrupted"
    mkdir -p "$1/$(dirname lean/StmtCheckS.lean)"; cat > "$1/lean/StmtCheckS.lean" <<'RH_EMBED_A27BA41E'
-- generated by rh-audit gen; see /shared/riemann/audit/p2/scripts
import Statements
open Lean Elab Command

/-- statement roots: Mathlib's RH plus the four project Props (defined in Statements.lean,
which imports only Mathlib). -/
def stmtRoots : List Name :=
  [`RiemannHypothesis, `RiemannZetaZerosOnLine, `DirichletLNonvanishingRightOfHalf,
   `DirichletLZerosOnLine, `PrimitiveDirichletLZerosOnLine]

def mainThms : List (Name × Name) :=
  [(`riemannHypothesis, `RiemannHypothesis),
   (`riemannZeta_eq_zero_re, `RiemannZetaZerosOnLine),
   (`LFunction_ne_zero_of_half_lt_re, `DirichletLNonvanishingRightOfHalf),
   (`LFunction_eq_zero_re, `DirichletLZerosOnLine),
   (`LFunction_eq_zero_re_of_isPrimitive, `PrimitiveDirichletLZerosOnLine)]

def modOf (env : Environment) (n : Name) : Name :=
  match env.getModuleIdxFor? n with
  | some idx => env.header.moduleNames[idx.toNat]!   -- if `ModuleIdx` is a Nat alias, drop `.toNat`
  | none => `«<current file>»

/-- transitive closure of constants mentioned by types AND values (definitions are unfolded:
the meaning of a statement depends on the bodies of the definitions it mentions). Theorem
values are NOT followed (proof irrelevance: a statement's meaning does not depend on proofs). -/
partial def stmtClosure (env : Environment) (todo : List Name) (seen : NameSet) : NameSet :=
  match todo with
  | [] => seen
  | n :: rest =>
    if seen.contains n then stmtClosure env rest seen else
    let seen := seen.insert n
    match env.find? n with
    | none => stmtClosure env rest seen
    | some ci =>
      let vs : Array Name := match ci with
        | .thmInfo _ => #[]
        | _ => (ci.value? (allowOpaque := true)).map (·.getUsedConstants) |>.getD #[]
      stmtClosure env (rest ++ (ci.type.getUsedConstants ++ vs).toList) seen

def checkMain : Bool := false

run_cmd do
  let env ← getEnv
  if checkMain then
    for (thm, stmt) in mainThms do
      let some ci := env.find? thm | throwError "MISSING {thm}"
      unless ci matches .thmInfo _ do throwError "NOT-A-THEOREM {thm}"
      unless ci.type == .const stmt [] do throwError "TYPE-MISMATCH {thm} : {ci.type}"
      unless ci.levelParams.isEmpty do throwError "UNIVERSE-PARAMS {thm}"
      logInfo m!"TYPE-OK {thm} : {stmt}  (theorem in module {modOf env thm})"
  let cl := stmtClosure env stmtRoots {}
  let names := cl.toList.toArray.qsort (·.toString < ·.toString)
  let mut out := ""
  for n in names do
    let some ci := env.find? n | continue
    let kind := match ci with
      | .defnInfo _ => "def" | .thmInfo _ => "thm" | .axiomInfo _ => "AXIOM" | .opaqueInfo _ => "opaque"
      | .quotInfo _ => "quot" | .inductInfo _ => "induct" | .ctorInfo _ => "ctor" | .recInfo _ => "rec"
    let vh := (ci.value? (allowOpaque := true)).map (·.hash) |>.getD 0
    out := out ++ s!"STMT-CLOSURE {n} kind={kind} mod={modOf env n} lps={ci.levelParams} " ++
      s!"tyhash={ci.type.hash} valhash={if ci matches .thmInfo _ then 0 else vh}\n"
  IO.println out
  logInfo m!"closure size {names.size}"

#print RiemannHypothesis
#print RiemannZetaZerosOnLine
#print DirichletLNonvanishingRightOfHalf
#print DirichletLZerosOnLine
#print PrimitiveDirichletLZerosOnLine
#check @riemannZeta
#check @DirichletCharacter.LFunction
#check @DirichletCharacter.IsPrimitive
RH_EMBED_A27BA41E
    echo "daf03e997a9ba1bb2ac5bec38783b40a43e8d9560d2e3a88905eeef3e7b52858  $1/lean/StmtCheckS.lean" | sha256sum -c --quiet --strict || die "embedded lean/StmtCheckS.lean corrupted"
    mkdir -p "$1/$(dirname lean/StmtCheckM.lean)"; cat > "$1/lean/StmtCheckM.lean" <<'RH_EMBED_E36E66E1'
-- generated by rh-audit gen; see /shared/riemann/audit/p2/scripts
import Main
open Lean Elab Command

/-- statement roots: Mathlib's RH plus the four project Props (defined in Statements.lean,
which imports only Mathlib). -/
def stmtRoots : List Name :=
  [`RiemannHypothesis, `RiemannZetaZerosOnLine, `DirichletLNonvanishingRightOfHalf,
   `DirichletLZerosOnLine, `PrimitiveDirichletLZerosOnLine]

def mainThms : List (Name × Name) :=
  [(`riemannHypothesis, `RiemannHypothesis),
   (`riemannZeta_eq_zero_re, `RiemannZetaZerosOnLine),
   (`LFunction_ne_zero_of_half_lt_re, `DirichletLNonvanishingRightOfHalf),
   (`LFunction_eq_zero_re, `DirichletLZerosOnLine),
   (`LFunction_eq_zero_re_of_isPrimitive, `PrimitiveDirichletLZerosOnLine)]

def modOf (env : Environment) (n : Name) : Name :=
  match env.getModuleIdxFor? n with
  | some idx => env.header.moduleNames[idx.toNat]!   -- if `ModuleIdx` is a Nat alias, drop `.toNat`
  | none => `«<current file>»

/-- transitive closure of constants mentioned by types AND values (definitions are unfolded:
the meaning of a statement depends on the bodies of the definitions it mentions). Theorem
values are NOT followed (proof irrelevance: a statement's meaning does not depend on proofs). -/
partial def stmtClosure (env : Environment) (todo : List Name) (seen : NameSet) : NameSet :=
  match todo with
  | [] => seen
  | n :: rest =>
    if seen.contains n then stmtClosure env rest seen else
    let seen := seen.insert n
    match env.find? n with
    | none => stmtClosure env rest seen
    | some ci =>
      let vs : Array Name := match ci with
        | .thmInfo _ => #[]
        | _ => (ci.value? (allowOpaque := true)).map (·.getUsedConstants) |>.getD #[]
      stmtClosure env (rest ++ (ci.type.getUsedConstants ++ vs).toList) seen

def checkMain : Bool := true

run_cmd do
  let env ← getEnv
  if checkMain then
    for (thm, stmt) in mainThms do
      let some ci := env.find? thm | throwError "MISSING {thm}"
      unless ci matches .thmInfo _ do throwError "NOT-A-THEOREM {thm}"
      unless ci.type == .const stmt [] do throwError "TYPE-MISMATCH {thm} : {ci.type}"
      unless ci.levelParams.isEmpty do throwError "UNIVERSE-PARAMS {thm}"
      logInfo m!"TYPE-OK {thm} : {stmt}  (theorem in module {modOf env thm})"
  let cl := stmtClosure env stmtRoots {}
  let names := cl.toList.toArray.qsort (·.toString < ·.toString)
  let mut out := ""
  for n in names do
    let some ci := env.find? n | continue
    let kind := match ci with
      | .defnInfo _ => "def" | .thmInfo _ => "thm" | .axiomInfo _ => "AXIOM" | .opaqueInfo _ => "opaque"
      | .quotInfo _ => "quot" | .inductInfo _ => "induct" | .ctorInfo _ => "ctor" | .recInfo _ => "rec"
    let vh := (ci.value? (allowOpaque := true)).map (·.hash) |>.getD 0
    out := out ++ s!"STMT-CLOSURE {n} kind={kind} mod={modOf env n} lps={ci.levelParams} " ++
      s!"tyhash={ci.type.hash} valhash={if ci matches .thmInfo _ then 0 else vh}\n"
  IO.println out
  logInfo m!"closure size {names.size}"

#print axioms riemannHypothesis
#print axioms riemannZeta_eq_zero_re
#print axioms LFunction_ne_zero_of_half_lt_re
#print axioms LFunction_eq_zero_re
#print axioms LFunction_eq_zero_re_of_isPrimitive
#print RiemannHypothesis
#print RiemannZetaZerosOnLine
#print DirichletLNonvanishingRightOfHalf
#print DirichletLZerosOnLine
#print PrimitiveDirichletLZerosOnLine
#check @riemannZeta
#check @DirichletCharacter.LFunction
#check @DirichletCharacter.IsPrimitive
RH_EMBED_E36E66E1
    echo "17b410db670d5add959e551caffc40591a9c5343385111479b4ae4c8eae5e40a  $1/lean/StmtCheckM.lean" | sha256sum -c --quiet --strict || die "embedded lean/StmtCheckM.lean corrupted"
    mkdir -p "$1/$(dirname lean/neg/RhAuditBad.lean)"; cat > "$1/lean/neg/RhAuditBad.lean" <<'RH_EMBED_4FCA0B58'
-- rh-audit NEGATIVE CONTROL (not archive code): a kernel-INVALID theorem `rhAuditBad : False`
-- smuggled in with debug.skipKernelTC. Every replay checker must REJECT this module.
import Lean
open Lean Elab Command
set_option debug.skipKernelTC true in
run_cmd liftCoreM <| addDecl (.thmDecl
  { name := `rhAuditBad, levelParams := [], type := mkConst ``False,
    value := mkConst ``True.intro, all := [`rhAuditBad] })
theorem rhAuditBad2 : False := rhAuditBad
RH_EMBED_4FCA0B58
    echo "e269846dfb7955f98c4ecdd3d9b3b0274ca88296ac60980d98fbd90462307989  $1/lean/neg/RhAuditBad.lean" | sha256sum -c --quiet --strict || die "embedded lean/neg/RhAuditBad.lean corrupted"
    mkdir -p "$1/$(dirname lean/neg/RhAuditAx.lean)"; cat > "$1/lean/neg/RhAuditAx.lean" <<'RH_EMBED_A523A658'
-- rh-audit NEGATIVE CONTROL (not archive code): a kernel-VALID module whose theorem depends on
-- a non-standard axiom. Checkers that police axioms must flag `rhAuditAx`.
axiom rhAuditAx : False
theorem rhAuditAx2 : False := rhAuditAx
RH_EMBED_A523A658
    echo "d066525be4c4e1623d7610e4968b51ac5bd6aca64a2b5af79eb66eca1943ead2  $1/lean/neg/RhAuditAx.lean" | sha256sum -c --quiet --strict || die "embedded lean/neg/RhAuditAx.lean corrupted"
    mkdir -p "$1/$(dirname lean/neg/PrintAx.lean)"; cat > "$1/lean/neg/PrintAx.lean" <<'RH_EMBED_BCA01650'
import RhAuditBad
import RhAuditAx
#print axioms rhAuditBad2
#print axioms rhAuditAx2
RH_EMBED_BCA01650
    echo "1846fdd23584725778e81bef232406ab33e91d1bccd142555ed7363d882ac602  $1/lean/neg/PrintAx.lean" | sha256sum -c --quiet --strict || die "embedded lean/neg/PrintAx.lean corrupted"
    mkdir -p "$1/$(dirname lean/neg/RhAuditRejD.lean)"; cat > "$1/lean/neg/RhAuditRejD.lean" <<'RH_EMBED_BD15B9A5'
-- rh-audit NEGATIVE CONTROL 3d (not archive code): as RhAuditRejC, but with Elab.async false, so the kernel
-- check runs synchronously and its exception reaches the `catch` (AddDecl.lean v4.33.1 l.169-185).
-- Expected: NO error, olean written, rejected theorem present as the addAsAxiom fallback.
import Lean
open Lean Elab Command
set_option Elab.async false in
run_cmd do
  try liftCoreM <| addDecl (.thmDecl
    { name := `rhAuditRejD, levelParams := [], type := mkConst ``False,
      value := mkConst ``True.intro, all := [`rhAuditRejD] })
  catch _ => pure ()
theorem rhAuditRejD2 : False := rhAuditRejD
RH_EMBED_BD15B9A5
    echo "457f1c22a4e9debcf6e53210671bca988a108147d4e83360a4a7479a69594a07  $1/lean/neg/RhAuditRejD.lean" | sha256sum -c --quiet --strict || die "embedded lean/neg/RhAuditRejD.lean corrupted"
    mkdir -p "$1/$(dirname lean/neg/PrintAx3.lean)"; cat > "$1/lean/neg/PrintAx3.lean" <<'RH_EMBED_061A7DD4'
import RhAuditRejD
#print axioms rhAuditRejD
#print axioms rhAuditRejD2
RH_EMBED_061A7DD4
    echo "5c70b33c8259a5df85fae3e63e18e62c7f09a5118783a3303020d8403eb5960a  $1/lean/neg/PrintAx3.lean" | sha256sum -c --quiet --strict || die "embedded lean/neg/PrintAx3.lean corrupted"
    mkdir -p "$1/$(dirname lean/neg/RhAuditTC.lean)"; cat > "$1/lean/neg/RhAuditTC.lean" <<'RH_EMBED_C6944CBB'
theorem rhAuditTC : True := Lean.trustCompiler
#print axioms rhAuditTC
RH_EMBED_C6944CBB
    echo "b1eb50f3754d8e6be836c3c03c013be5c2a3f727db949b23160dc6adf7860771  $1/lean/neg/RhAuditTC.lean" | sha256sum -c --quiet --strict || die "embedded lean/neg/RhAuditTC.lean corrupted"
    mkdir -p "$1/$(dirname lean/axscan.py)"; cat > "$1/lean/axscan.py" <<'RH_EMBED_931F4F26'
# axscan.py EXPORT.ndjson — list every axiom declaration in a lean4export NDJSON file (format 3.x), and the
# export metadata line. In a cone export (lean4export M -- C...) every exported constant is in the cone of C... or the
# built-in list, so this is the set of axioms the cone can depend on.
# v2 (rh-audit, run 19, 2026-11-22, AUDIT §S; v1 = b1be8545...): v1 rendered names by joining components with '.', which
# is not injective (Name.str anonymous "Quot.sound" printed as Quot.sound, AUDIT §R R-1), and treated an unknown prefix
# index as anonymous. v2: a non-dense or unknown name index is an error (exit 1, message on stderr); an axiom whose name is not PLAIN (a component that is
# numeric, empty, contains '.', or starts with '«', or any prefix of it not plain) is printed as «NONPLAIN»<json of its v1 rendering>,
# which never equals a plain rendering. On exports whose axiom names are all plain the output is byte-identical to v1.
import json, sys
names = [None]; plain = bytearray(b'\x01'); axioms = []; kinds = {}
with open(sys.argv[1], 'rb') as f:
    meta = f.readline()
    for line in f:
        o = json.loads(line)
        if 'str' in o or 'num' in o:
            k = 'str' if 'str' in o else 'num'; d = o[k]
            if o['in'] != len(names): sys.exit(f'axscan: non-dense name index {o["in"]} (expected {len(names)})')
            if not (isinstance(d['pre'], int) and 0 <= d['pre'] < len(names)): sys.exit(f'axscan: unknown name prefix index {d["pre"]}')
            pre = names[d['pre']]; s = str(d[k if k == 'str' else 'i'])
            names.append((pre + '.' if pre else '') + s)
            p = plain[d['pre']] and k == 'str' and s != '' and '.' not in s and not s.startswith('«')
            plain.append(1 if p else 0)
            continue
        for k in o:
            if k in ('in',): continue
            kinds[k] = kinds.get(k, 0) + 1
        if 'axiom' in o:
            n = o['axiom']['name']
            if not (isinstance(n, int) and 0 < n < len(names)): sys.exit(f'axscan: axiom with unknown/anonymous name index {n}')
            axioms.append(names[n] if plain[n] else '«NONPLAIN»' + json.dumps(names[n], ensure_ascii=True))
print('meta', meta.decode().strip()[:300])
print('object kinds', dict(sorted(kinds.items())))
print('AXIOMS', len(axioms), sorted(axioms))
RH_EMBED_931F4F26
    echo "277141919347839acdf6dc9c106c04cf2559821dc9081b2cdf38182511bd103e  $1/lean/axscan.py" | sha256sum -c --quiet --strict || die "embedded lean/axscan.py corrupted"
    mkdir -p "$1/$(dirname lean/DepCone.lean)"; cat > "$1/lean/DepCone.lean" <<'RH_EMBED_7C40FD1B'
/-
DepCone.lean — declaration-level dependency cone of given root constants, read from built .olean files.
rh-cartographer, RIEMANN team, 2026-11-20.  Lean v4.33.1, core only (no Mathlib/Lake needed).

Run (read-only, as an unprivileged user, network off):
  LEAN_PATH=<project lib/lean>:<each package .lake/build/lib/lean> \
    lean --run DepCone.lean --import Main --root riemannHypothesis ... --out /scratch/prefix [--edges] [--collect]

Semantics
* `importModules (loadExts := false)`: only the constant tables of the .olean files are loaded;
  no environment-extension initialisation, no `initialize`/IO from the archive runs.
* Dependencies of a constant = constants occurring in its type, plus in its value (def/thm/opaque),
  plus (inductive) its constructors.  This is the edge relation of `Lean.CollectAxioms.collect`.
  Recursor rules and quot are treated as CollectAxioms does (type only).
* Axioms are computed by our own walk (cone ∩ axiomInfo, and per-declaration bitmask), independently
  of the per-declaration axiom metadata stored in the .olean (`exportedAxiomsExt`, written at export
  time by the elaborating process).  `--stored` compares that stored metadata with our walk.
  `--collect` additionally calls `Lean.collectAxioms` on each root (extension state empty because
  loadExts = false ⇒ it also walks bodies).  NONE of this is a kernel check: it trusts the .olean
  contents.  The soundness verdict belongs to replay checkers (leanchecker / nanoda / con-ron).
-/
import Lean
open Lean

def projectTop : List String :=
  ["BuildAid","CompanionTheory","Development","Formalism","GroundTheory","Lemmata",
   "PositivityTheory","ReciprocityTheory","Supplements","Statements","Main"]
def depTop : List String :=
  ["Batteries","Aesop","Qq","ProofWidgets","Plausible","LeanSearchClient","ImportGraph","Cli"]

def libOf (m : Name) : String :=
  match m.components.map toString with
  | [] => "?"
  | c :: rest =>
    if c ∈ ["Init","Lean","Std","Lake"] then "core:" ++ c
    else if c == "Mathlib" then "Mathlib"
    else if c ∈ depTop then "dep:" ++ c
    else if c == "GroundTheory" then
      match rest with
      | r :: _ => if r == "LocalFields" || r == "GlobalFields" then "GroundTheoryFields" else "GroundTheory"
      | [] => "GroundTheory"
    else if c == "Statements" || c == "Main" then "Main"
    else if c ∈ projectTop then c
    else "other:" ++ c

def originOf (lib : String) : String :=
  if lib.startsWith "core:" then "core"
  else if lib == "Mathlib" then "Mathlib"
  else if lib.startsWith "dep:" then "dep"
  else if lib.startsWith "other:" then "other"
  else "project"

def kindOf : ConstantInfo → String
  | .axiomInfo _ => "axiom" | .defnInfo _ => "def" | .thmInfo _ => "thm"
  | .opaqueInfo _ => "opaque" | .quotInfo _ => "quot" | .inductInfo _ => "induct"
  | .ctorInfo _ => "ctor" | .recInfo _ => "rec"

def depsOf (ci : ConstantInfo) : Array Name := Id.run do
  let mut out : Array Name := ci.type.getUsedConstants
  match ci with
  | .defnInfo v   => out := out ++ v.value.getUsedConstants
  | .thmInfo v    => out := out ++ v.value.getUsedConstants
  | .opaqueInfo v => out := out ++ v.value.getUsedConstants
  | .inductInfo v => out := out ++ v.ctors.toArray
  | _ => pure ()
  -- dedup (small arrays)
  let mut seen : NameSet := {}
  let mut res : Array Name := #[]
  for n in out do
    unless seen.contains n do
      seen := seen.insert n; res := res.push n
  return res

unsafe def castEntriesImpl (a : Array EnvExtensionEntry) : Array (Name × Array Name) := unsafeCast a
@[implemented_by castEntriesImpl]
opaque castEntries : Array EnvExtensionEntry → Array (Name × Array Name)

structure Cfg where
  imports : Array Name := #[]
  roots : Array Name := #[]
  rootMods : Array Name := #[]
  out : String := "depcone"
  edges : Bool := false
  collect : Bool := false
  stored : Bool := false
  allowed : List Name := [``propext, ``Classical.choice, ``Quot.sound]
  topK : Nat := 50
  rootsOfImports : Bool := false
  importsFile : Option String := none

partial def parseArgs : List String → Cfg → Except String Cfg
  | [], c => .ok c
  | "--import" :: m :: r, c => parseArgs r { c with imports := c.imports.push m.toName }
  | "--root" :: n :: r, c => parseArgs r { c with roots := c.roots.push n.toName }
  | "--roots-of-module" :: m :: r, c => parseArgs r { c with rootMods := c.rootMods.push m.toName }
  | "--out" :: o :: r, c => parseArgs r { c with out := o }
  | "--edges" :: r, c => parseArgs r { c with edges := true }
  | "--collect" :: r, c => parseArgs r { c with collect := true }
  | "--stored" :: r, c => parseArgs r { c with stored := true }
  | "--roots-of-imports" :: r, c => parseArgs r { c with rootsOfImports := true }
  | "--imports-file" :: f :: r, c => parseArgs r { c with importsFile := some f }
  | "--top" :: k :: r, c => parseArgs r { c with topK := k.toNat! }
  | a :: _, _ => .error s!"unknown arg {a}"

def bitsToNames (axs : Array Name) (m : UInt64) : List Name := Id.run do
  let mut l := []
  for i in [0:axs.size] do
    if (m >>> i.toUInt64) &&& 1 == 1 then l := l ++ [axs[i]!]
  return l

def main (args : List String) : IO UInt32 := do
  let cfg ← match parseArgs args {} with
    | .ok c => pure c
    | .error e => IO.eprintln e; return 2
  let mut cfg := cfg
  if let some f := cfg.importsFile then
    for l in (← IO.FS.lines f) do
      let l := l.trimAscii.toString
      if l != "" then cfg := { cfg with imports := cfg.imports.push l.toName }
  if cfg.rootsOfImports then cfg := { cfg with rootMods := cfg.rootMods ++ cfg.imports }
  let t0 ← IO.monoMsNow
  initSearchPath (← findSysroot)
  let env ← importModules (cfg.imports.map fun m => { module := m }) {} (trustLevel := 0)
              (leakEnv := true) (loadExts := false)
  let t1 ← IO.monoMsNow
  let modNames := env.header.moduleNames
  let nConsts := env.header.moduleData.foldl (fun a md => a + md.constNames.size) 0
  IO.println s!"[depcone] imported {cfg.imports.size} root module(s): {modNames.size} modules, {nConsts} constants in {t1-t0} ms"
  IO.FS.writeFile (cfg.out ++ ".modules.txt") ("\n".intercalate (modNames.toList.map toString) ++ "\n")
  let modOf (n : Name) : Name := match env.getModuleIdxFor? n with
    | some i => modNames[i.toNat]!
    | none => `_unknown
  -- roots
  let mut roots := cfg.roots
  for rm in cfg.rootMods do
    match env.getModuleIdx? rm with
    | none => IO.eprintln s!"root module {rm} not in environment"; return 2
    | some mi =>
      for n in env.header.moduleData[mi.toNat]!.constNames do roots := roots.push n
  -- BFS
  let mut idx : Std.HashMap Name Nat := {}
  let mut names : Array Name := #[]
  let mut infos : Array ConstantInfo := #[]
  let mut missing : Array Name := #[]
  for r in roots do
    match env.find? r with
    | some ci => if !idx.contains r then idx := idx.insert r names.size; names := names.push r; infos := infos.push ci
    | none => IO.eprintln s!"root {r} not found"; return 2
  let nRoots := names.size
  let mut edges : Array (Array Nat) := #[]
  let mut i := 0
  while i < names.size do
    let ds := depsOf infos[i]!
    let mut e : Array Nat := Array.mkEmpty ds.size
    for d in ds do
      match idx.get? d with
      | some j => e := e.push j
      | none =>
        match env.find? d with
        | some ci => idx := idx.insert d names.size; e := e.push names.size; names := names.push d; infos := infos.push ci
        | none => missing := missing.push d
    edges := edges.push e
    i := i + 1
  let n := names.size
  let t2 ← IO.monoMsNow
  IO.println s!"[depcone] cone: {n} constants from {nRoots} roots in {t2-t1} ms; missing refs {missing.size}"
  -- axioms in cone
  let mut axs : Array Name := #[]
  let mut axBit : Std.HashMap Nat UInt64 := {}
  for k in [0:n] do
    if let .axiomInfo _ := infos[k]! then
      axBit := axBit.insert k ((1 : UInt64) <<< axs.size.toUInt64); axs := axs.push names[k]!
  if axs.size > 63 then IO.eprintln "more than 63 axioms in cone"; return 3
  -- iterative DFS: depth (longest chain, back edges ignored), axiom mask, fan-in
  let mut color : Array UInt8 := Array.replicate n 0
  let mut depth : Array Nat := Array.replicate n 0
  let mut best : Array Nat := Array.replicate n n
  let mut mask : Array UInt64 := Array.replicate n 0
  let mut fanin : Array Nat := Array.replicate n 0
  let mut backEdges := 0
  for k in [0:n] do
    for w in edges[k]! do fanin := fanin.set! w (fanin[w]! + 1)
  for s in [0:n] do
    if color[s]! != 0 then continue
    color := color.set! s 1
    let mut stack : Array (Nat × Nat) := #[(s, 0)]
    while h : stack.size > 0 do
      let (v, kk) := stack[stack.size - 1]
      let ev := edges[v]!
      if kk < ev.size then
        stack := stack.set! (stack.size - 1) (v, kk + 1)
        let w := ev[kk]!
        if color[w]! == 0 then
          color := color.set! w 1; stack := stack.push (w, 0)
        else if color[w]! == 1 then backEdges := backEdges + 1
      else
        stack := stack.pop
        let mut dmax := 0
        let mut b := n
        let mut m : UInt64 := axBit.getD v 0
        for w in ev do
          if color[w]! == 2 then
            m := m ||| mask[w]!
            if depth[w]! + 1 > dmax then dmax := depth[w]! + 1; b := w
        depth := depth.set! v dmax; best := best.set! v b; mask := mask.set! v m
        color := color.set! v 2
  -- back edges (ind <-> ctor cycles) were ignored above: propagate masks to a fixpoint so that
  -- per-declaration axiom sets are exact (reachability), not order-dependent.
  let mut passes := 0
  let mut changed := true
  while changed do
    changed := false
    passes := passes + 1
    for v in [0:n] do
      let mut m := mask[v]!
      for w in edges[v]! do m := m ||| mask[w]!
      if m != mask[v]! then mask := mask.set! v m; changed := true
  IO.println s!"[depcone] axiom-mask fixpoint passes: {passes}"
  let t3 ← IO.monoMsNow
  -- per-library / origin / kind counts
  let mut libCnt : Std.HashMap String Nat := {}
  let mut orgCnt : Std.HashMap String Nat := {}
  let mut kindCnt : Std.HashMap String Nat := {}
  let mut modsInCone : Std.HashMap Name Nat := {}
  let mut libs : Array String := Array.mkEmpty n
  for k in [0:n] do
    let m := modOf names[k]!
    let l := libOf m
    libs := libs.push l
    libCnt := libCnt.insert l (libCnt.getD l 0 + 1)
    orgCnt := orgCnt.insert (originOf l) (orgCnt.getD (originOf l) 0 + 1)
    let kd := kindOf infos[k]!
    let key := originOf l ++ "/" ++ kd
    kindCnt := kindCnt.insert key (kindCnt.getD key 0 + 1)
    modsInCone := modsInCone.insert m (modsInCone.getD m 0 + 1)
  -- write decls table
  let out := cfg.out
  let hd ← IO.FS.Handle.mk (out ++ ".decls.tsv") .write
  hd.putStrLn ("#idx\tname\tmodule\tlib\tkind\tdepth\tfanin\tndeps\taxioms" ++ (if cfg.edges then "\tdeps" else ""))
  for k in [0:n] do
    let nm := names[k]!
    let mut line := s!"{k}\t{nm}\t{modOf nm}\t{libs[k]!}\t{kindOf infos[k]!}\t{depth[k]!}\t{fanin[k]!}\t{edges[k]!.size}\t{",".intercalate ((bitsToNames axs mask[k]!).map toString)}"
    if cfg.edges then
      line := line ++ "\t" ++ " ".intercalate (edges[k]!.toList.map fun j => toString j)
    hd.putStrLn line
  hd.flush
  -- longest chain from the deepest root
  let mut rbest := 0
  for r in [0:nRoots] do
    if depth[r]! > depth[rbest]! then rbest := r
  let hc ← IO.FS.Handle.mk (out ++ ".chain.txt") .write
  let mut v := rbest
  let mut chain : Array Nat := #[]
  while v < n do
    chain := chain.push v
    hc.putStrLn s!"{depth[v]!}\t{names[v]!}\t{modOf names[v]!}\t{kindOf infos[v]!}"
    v := best[v]!
  hc.flush
  -- summary
  let hs ← IO.FS.Handle.mk (out ++ ".summary.txt") .write
  let say (s : String) : IO Unit := do IO.println s; hs.putStrLn s
  say s!"imports: {cfg.imports.size} module(s): {cfg.imports.toList.take 10}{if cfg.imports.size > 10 then " ..." else ""}"
  say s!"environment: {modNames.size} modules, {nConsts} constants"
  say s!"roots: {nRoots}"
  for r in [0:min nRoots 20] do
    say s!"  root {names[r]!} ({modOf names[r]!}, {kindOf infos[r]!}) depth {depth[r]!} axioms {bitsToNames axs mask[r]!}"
  say s!"cone size: {n} constants in {modsInCone.size} modules; edges {edges.foldl (fun a e => a + e.size) 0}; back-edges ignored for depth {backEdges}; missing refs {missing.size}"
  for mm in missing.toList.take 20 do say s!"  MISSING {mm}"
  say "by origin:"
  for (k, c) in orgCnt.toArray.qsort (fun a b => a.2 > b.2) do say s!"  {k}\t{c}"
  say "by library:"
  for (k, c) in libCnt.toArray.qsort (fun a b => a.2 > b.2) do say s!"  {k}\t{c}"
  say "by origin/kind:"
  for (k, c) in kindCnt.toArray.qsort (fun a b => a.1 < b.1) do say s!"  {k}\t{c}"
  say s!"longest dependency chain: {depth[rbest]! + 1} constants (from root {names[rbest]!}); see {out}.chain.txt"
  for j in chain.toList.take 15 do say s!"  {depth[j]!} {names[j]!} [{modOf names[j]!}]"
  if chain.size > 15 then say "  ..."
  -- top fan-in
  let proj := (Array.range n).filter fun k => originOf libs[k]! == "project"
  -- strict total order (fan-in desc, index asc): Array.qsort degrades badly on many equal keys
  let gt := fun (a b : Nat) => fanin[a]! > fanin[b]! || (fanin[a]! == fanin[b]! && a < b)
  let topAll := (proj.qsort gt).toList.take cfg.topK
  let topThm := ((proj.filter fun k => kindOf infos[k]! == "thm").qsort gt).toList.take cfg.topK
  say s!"top {cfg.topK} fan-in project theorems (in-cone fan-in):"
  for k in topThm do say s!"  {fanin[k]!}\t{names[k]!}\t{modOf names[k]!}"
  say s!"top {cfg.topK} fan-in project declarations (any kind):"
  for k in topAll do say s!"  {fanin[k]!}\t{kindOf infos[k]!}\t{names[k]!}\t{modOf names[k]!}"
  -- axioms
  say s!"axioms in cone (own walk, cone ∩ axiomInfo): {axs.toList}"
  let unexpected := axs.toList.filter fun a => !(cfg.allowed.contains a)
  say s!"AXIOM-CHECK (own walk, not a kernel check): {if unexpected.isEmpty then "only allowed axioms" else s!"UNEXPECTED {unexpected}"}; allowed = {cfg.allowed}"
  let mut rootsBad := 0
  for r in [0:nRoots] do
    if (bitsToNames axs mask[r]!).any (fun a => !(cfg.allowed.contains a)) then rootsBad := rootsBad + 1
  say s!"roots with non-allowed axioms (own walk): {rootsBad}"
  if cfg.stored then
    -- compare stored exportedAxiomsExt metadata with our own walk
    let mut extNames : NameSet := {}
    let mut checked := 0
    let mut agree := 0
    let mut storedUnion : NameSet := {}
    let mut storedSub := 0
    let mut disByOrigin : Std.HashMap String Nat := {}
    let hx ← IO.FS.Handle.mk (out ++ ".stored-disagree.tsv") .write
    hx.putStrLn "#name\tmodule\torigin\tkind\tstored\tours"
    for mi in [0:env.header.moduleData.size] do
      let md := env.header.moduleData[mi]!
      for (en, ents) in md.entries do
        if (toString en).endsWith "exportedAxiomsExt" then
          extNames := extNames.insert en
          for (c, cax) in castEntries ents do
            match idx.get? c with
            | none => pure ()
            | some k =>
              checked := checked + 1
              for a in cax do storedUnion := storedUnion.insert a
              let ours := (bitsToNames axs mask[k]!).map toString |>.toArray.qsort (· < ·)
              let st := (cax.map toString).qsort (· < ·)
              if ours == st then agree := agree + 1
              else
                if st.all (ours.contains ·) then storedSub := storedSub + 1
                let o := originOf libs[k]!
                disByOrigin := disByOrigin.insert o (disByOrigin.getD o 0 + 1)
                hx.putStrLn s!"{c}\t{modOf c}\t{o}\t{kindOf infos[k]!}\t{",".intercalate st.toList}\t{",".intercalate ours.toList}"
    hx.flush
    let noEntry := n - checked
    say s!"stored-axiom metadata ({extNames.toList}): cone decls with entry {checked}, agree {agree}, disagree {checked - agree} (stored ⊊ ours: {storedSub}; other: {checked - agree - storedSub}), without entry {noEntry}; list in {out}.stored-disagree.tsv"
    say s!"  disagreements by origin: {disByOrigin.toList}"
    say s!"  union of stored axioms over cone: {storedUnion.toList}"
  if cfg.collect then
    let ctx : Core.Context := { fileName := "<depcone>", fileMap := default }
    let st : Core.State := { env := env }
    for r in [0:nRoots] do
      try
        let (a, _) ← (collectAxioms (m := CoreM) names[r]!).toIO ctx st
        say s!"Lean.collectAxioms {names[r]!}: {a.toList}"
      catch e => say s!"Lean.collectAxioms {names[r]!}: ERROR {e}"
  let t4 ← IO.monoMsNow
  say s!"timing ms: import {t1-t0}, bfs {t2-t1}, dfs {t3-t2}, output+checks {t4-t3}, total {t4-t0}"
  hs.flush
  return 0
RH_EMBED_7C40FD1B
    echo "7c670cbdfe4f406b34da16926edc89cb6f7d0fa32dedaa8070b3d993e913a218  $1/lean/DepCone.lean" | sha256sum -c --quiet --strict || die "embedded lean/DepCone.lean corrupted"
    mkdir -p "$1/$(dirname lean/EnvCount.lean)"; cat > "$1/lean/EnvCount.lean" <<'RH_EMBED_1DD6485C'
import Lean
open Lean
/-- EnvCount: counts the imported environment the way con-ron (de06320f) counts its "declaration records"
    (frontend/olean/{reads,emit}.rs): every safe axiom/definition/theorem/opaque/quot is one record, every block of
    mutually inductive types (InductiveVal.all) is one record (its constructors and recursors live inside it);
    unsafe and partial constants are skipped (lean4export's filter). Prints the kind totals as well. -/
def envCount (env : Environment) : IO Unit := do
  let mut ax := 0
  let mut df := 0
  let mut th := 0
  let mut op := 0
  let mut qu := 0
  let mut ind := 0
  let mut ctor := 0
  let mut nrec := 0
  let mut skipped := 0
  let mut total := 0
  let mut blocks : NameSet := {}
  for (n, c) in env.constants.toList do
    total := total + 1
    match c with
    | .axiomInfo v => if v.isUnsafe then skipped := skipped + 1 else ax := ax + 1
    | .defnInfo v => if v.safety != .safe then skipped := skipped + 1 else df := df + 1
    | .thmInfo _ => th := th + 1
    | .opaqueInfo v => if v.isUnsafe then skipped := skipped + 1 else op := op + 1
    | .quotInfo _ => qu := qu + 1
    | .inductInfo v =>
      if v.isUnsafe then skipped := skipped + 1
      else
        ind := ind + 1
        blocks := blocks.insert (v.all.headD n)
    | .ctorInfo v => if v.isUnsafe then skipped := skipped + 1 else ctor := ctor + 1
    | .recInfo v => if v.isUnsafe then skipped := skipped + 1 else nrec := nrec + 1
  let nb := blocks.toList.length
  IO.println s!"ENVCOUNT constants {total} axioms {ax} defs {df} thms {th} opaques {op} quots {qu} inductives {ind} ctors {ctor} recs {nrec} unsafe_or_partial {skipped} inductive_blocks {nb} conron_records {ax + df + th + op + qu + nb}"

/-- lean --run EnvCount.lean MODULE...: imports exactly MODULE... (their import closure, nothing else) and counts. -/
def main (args : List String) : IO UInt32 := do
  initSearchPath (← findSysroot)
  let env ← importModules (args.toArray.map fun m => { module := m.toName }) {}
  IO.println s!"ENVCOUNT imports {args} modules {env.header.moduleNames.size}"
  envCount env
  return 0
RH_EMBED_1DD6485C
    echo "283734994ca9dfb4f5358b236da73494c80e42c9b18f0a715bfd65fc7dd3e2e6  $1/lean/EnvCount.lean" | sha256sum -c --quiet --strict || die "embedded lean/EnvCount.lean corrupted"
    mkdir -p "$1/$(dirname con-ron/con-ron-stack36.patch)"; cat > "$1/con-ron/con-ron-stack36.patch" <<'RH_EMBED_915896AF'
diff -ru cr-orig/crates/con-ron/src/driver.rs cr-s36/crates/con-ron/src/driver.rs
--- cr-orig/crates/con-ron/src/driver.rs	2026-11-20 19:04:01.000000000 +0000
+++ cr-s36/crates/con-ron/src/driver.rs	2026-11-21 14:00:56.963691044 +0000
@@ -105,7 +105,7 @@
 /// `Driver/Cli.lean`'s `--jobs` note measures at 1 GiB per worker.  The fold's
 /// recursion depth is the term DAG's, and so is the frontend's
 /// (`canon_expr_eq_fast`, `occurs_const_go`), so the whole run is on one.
-pub const STACK_BYTES: usize = 1 << 30;
+pub const STACK_BYTES: usize = 1 << 36;
 
 /// con-leche: none — rendering a `CheckError`'s payload, which `core_types`
 /// carries as a `Vec<u32>` of code points (DESIGN.md §3.4) where Lean carries
RH_EMBED_915896AF
    echo "3114e07d64f349b3537e53dcfcc915f611c23dd125d123662eb7f49961051b68  $1/con-ron/con-ron-stack36.patch" | sha256sum -c --quiet --strict || die "embedded con-ron/con-ron-stack36.patch corrupted"
    mkdir -p "$1/$(dirname con-ron/con-ron-fifo.patch)"; cat > "$1/con-ron/con-ron-fifo.patch" <<'RH_EMBED_ABAFCF55'
diff --git a/crates/con-ron/src/driver.rs b/crates/con-ron/src/driver.rs
index 7ee8f05..4b83e1c 100644
--- a/crates/con-ron/src/driver.rs
+++ b/crates/con-ron/src/driver.rs
@@ -1023,8 +1023,10 @@ pub fn parse_export_stream_d(
     path: &str,
     chunk: usize,
 ) -> std::io::Result<(Result<ParseResultD, (CheckError, u64)>, u64)> {
-    if !std::fs::metadata(path)?.is_file() {
-        return Err(std::io::Error::other("not a regular file"));
+    // reproduce.sh v7.4 patch: a FIFO (a pipe, e.g. /proc/self/fd/0) is read the same way, forward only.
+    let ft = std::fs::metadata(path)?.file_type();
+    if !(ft.is_file() || std::os::unix::fs::FileTypeExt::is_fifo(&ft)) {
+        return Err(std::io::Error::other("not a regular file or FIFO"));
     }
     let mut f = std::fs::File::open(path)?;
     parse_export_handle_d(pers, ar, &mut f, chunk)
RH_EMBED_ABAFCF55
    echo "84810dbe22e0923f6ecdcff87422249e98c1f7d27264d51cce5c3b6a1a99c975  $1/con-ron/con-ron-fifo.patch" | sha256sum -c --quiet --strict || die "embedded con-ron/con-ron-fifo.patch corrupted"
    mkdir -p "$1/$(dirname lean/expstream.py)"; cat > "$1/lean/expstream.py" <<'RH_EMBED_98D5AF82'
# expstream.py v2 (rh-audit, run 18, 2026-11-21, AUDIT §R R-1: name-structure check; v1 run 15, AUDIT §P) — STREAMING variant of expdiff.py for exports too big for RAM-dicts.
# Usage:  expstream.py INPUT|- [--emit-ref OUT] [--ref REF] [--expect-type NAME=CONST ...] [--allowed-axioms a,b,c]
# Reads a lean4export NDJSON (format 3.1.0) once, sequentially (stdin allowed). Per expression it keeps ONLY the SHA-256
# Merkle digest (32 B, in a flat bytearray indexed by the dense "ie" index), names/levels as lists. The digest of every
# expression and every declaration is computed EXACTLY as in expdiff.py v2 (same H, same canon, binder names and binder
# info excluded), so per-constant digests and the order-independent fingerprint are comparable with expdiff's
# (e.g. a00508f9… for the Statements cone). Declaration digests are kept only for REF names and --expect-type names.
#   --emit-ref OUT : write "name digest" for ALL declarations of the input (use on the small reference export).
#   --ref REF      : for every REF constant: is it in the input with the identical digest? prints fingerprint(B over REF).
#   --expect-type NAME=CONST : NAME must exist and its type must be exactly `.const CONST []` (expdiff --show semantics).
#   --allowed-axioms : every `axiom` declaration in the input must be in this list.
# v2 (AUDIT §R R-1): names are rendered by joining components with '.', which is not injective (Name.str anonymous
# "Quot.sound" renders like Quot.sound; nanoda's axiom whitelist has the same flaw, measured). A name is PLAIN if every
# string component is non-empty, contains no '.', and does not start with '«' (num components are rendered «n»); on
# plain names the rendering is injective. v2 FAILS if an axiom, a REF constant or an --expect-type name of the input is
# not plain, and prints the number of non-plain declared names. Digests/fingerprints are unchanged from v1.
# Exit 0 only if: input parsed to EOF with >0 declarations, no duplicates, (REF given => all identical), all
# expect-types YES, all axioms allowed. 1 = a check failed; 2 = parse/format error or empty input.
import hashlib, json, sys

def H(*parts):
    h = hashlib.sha256()
    for p in parts:
        b = p if isinstance(p, bytes) else str(p).encode()
        h.update(len(b).to_bytes(8, 'little')); h.update(b)
    return h.digest()

NAMEKEYS = {'name', 'induct', 'ctor', 'typeName'}
NAMELISTKEYS = {'all', 'levelParams'}
EXPRKEYS = {'type', 'value', 'rhs'}

def die(msg, code=2):
    print('EXPSTREAM_ERROR', msg); print('EXPSTREAM_VERDICT=ERROR'); sys.stdout.flush(); sys.exit(code)

def main():
    a = sys.argv[1:]
    inp = a[0]
    def opt(k):
        return a[a.index(k) + 1] if k in a else None
    emit = opt('--emit-ref'); refp = opt('--ref'); allowed = opt('--allowed-axioms')
    expect = [a[i + 1] for i, x in enumerate(a) if x == '--expect-type']
    ref = {}
    if refp:
        for ln in open(refp, encoding='utf-8'):
            n, d = ln.rstrip('\n').rsplit(' ', 1); ref[n] = d
    exp = dict(x.split('=', 1) for x in expect)
    want = set(ref) | set(exp)
    names = ['']; plain = bytearray(b'\x01'); nonplain_decl = []; lv = ['zero']; ex = bytearray(); nex = 0
    seen = set(); got = {}; kinds = {}; axioms = []; emitted = []
    nlines = 0
    def nm(i): return names[i]
    def exd(i):
        if i >= nex: die(f'forward/unknown expr index {i} (have {nex}) at line {nlines}')
        return bytes(ex[32 * i:32 * i + 32])
    def canon(o, key=None):
        if isinstance(o, dict):
            return {k: canon(v, k) for k, v in o.items()}
        if isinstance(o, list):
            if key == 'ctors' and o and not isinstance(o[0], dict): return [nm(i) for i in o]
            if key in NAMELISTKEYS: return [nm(i) for i in o]
            return [canon(v, key) for v in o]
        if key in NAMEKEYS: return nm(o)
        if key in EXPRKEYS: return exd(o).hex()
        return o
    def add(obj, kind):
        n = nm(obj['name'])
        if not plain[obj['name']]: nonplain_decl.append(n)
        if n in seen: die(f'duplicate declaration {n}', 1)
        seen.add(n); kinds[kind] = kinds.get(kind, 0) + 1
        if kind == 'axiom': axioms.append(n)
        if emit or n in want:
            c = canon(obj); d = H(json.dumps(c, sort_keys=True, ensure_ascii=False)).hex()
            if emit: emitted.append((n, d))
            if n in want: got[n] = (d, c)
    f = sys.stdin.buffer if inp == '-' else open(inp, 'rb')
    meta = f.readline().decode().strip(); nlines = 1
    for line in f:
        nlines += 1
        o = json.loads(line)
        if 'in' in o:
            if o['in'] != len(names): die(f'non-dense name index {o["in"]} (expected {len(names)})')
            k = 'str' if 'str' in o else 'num'; d = o[k]
            pre = names[d['pre']]; s = d['str'] if k == 'str' else str(d['i'])
            names.append((pre + '.' if pre else '') + (s if k == 'str' else f'«{s}»'))
            plain.append(1 if plain[d['pre']] and (k == 'num' or (s != '' and '.' not in s and not s.startswith('«'))) else 0); continue
        if 'il' in o:
            i = o['il']
            if i != len(lv): die(f'non-dense level index {i}')
            if 'succ' in o: lv.append(f'succ({lv[o["succ"]]})')
            elif 'max' in o: x, y = o['max']; lv.append(f'max({lv[x]},{lv[y]})')
            elif 'imax' in o: x, y = o['imax']; lv.append(f'imax({lv[x]},{lv[y]})')
            elif 'param' in o: lv.append(f'param({nm(o["param"])})')
            else: die(f'unknown level {o}')
            continue
        if 'ie' in o:
            i = o['ie']
            if i != nex: die(f'non-dense expr index {i} (expected {nex})')
            if 'bvar' in o: h = H('bvar', o['bvar'])
            elif 'sort' in o: h = H('sort', lv[o['sort']])
            elif 'const' in o: c = o['const']; h = H('const', nm(c['name']), *[lv[u] for u in c['us']])
            elif 'app' in o: x = o['app']; h = H('app', exd(x['fn']), exd(x['arg']))
            elif 'lam' in o or 'forallE' in o:
                k = 'lam' if 'lam' in o else 'forallE'; x = o[k]
                h = H(k, '', exd(x['type']), exd(x['body']))
            elif 'letE' in o:
                x = o['letE']; h = H('letE', x['nondep'], exd(x['type']), exd(x['value']), exd(x['body']))
            elif 'proj' in o: x = o['proj']; h = H('proj', nm(x['typeName']), x['idx'], exd(x['struct']))
            elif 'natVal' in o: h = H('natVal', o['natVal'])
            elif 'strVal' in o: h = H('strVal', o['strVal'])
            elif 'mdata' in o: x = o['mdata']; h = H('mdata', json.dumps(x.get('data'), sort_keys=True), exd(x['expr']))
            else: die(f'unknown expr {list(o)}')
            ex += h; nex += 1
            continue
        if 'inductive' in o:
            b = o['inductive']
            for k, kind in (('types', 'induct'), ('ctors', 'ctor'), ('recs', 'rec')):
                for x in b[k]: add(x, kind)
            continue
        (k, v), = [(k, v) for k, v in o.items()]
        if k in ('def', 'thm', 'opaque', 'axiom', 'quot'):
            v = dict(v); v['_kind'] = k; add(v, k)
        else: die(f'unknown object {k}')
    ndecl = len(seen)
    print('meta', meta[:300])
    print(f'lines {nlines} names {len(names)} levels {len(lv)} exprs {nex} declarations {ndecl}')
    print('kinds', dict(sorted(kinds.items())))
    print('AXIOMS', len(axioms), sorted(axioms))
    bad = False
    npset = set(nonplain_decl)
    print('NONPLAIN declared names', len(nonplain_decl), [repr(x) for x in nonplain_decl[:10]])
    npbad = sorted((set(axioms) | set(ref) | set(exp)) & npset)
    print('NAMES_PLAIN', 'YES' if not npbad else f'NO non-plain axiom/REF/expect names={[repr(x) for x in npbad[:20]]}')
    bad |= bool(npbad)
    if ndecl == 0: die('no declarations (empty input)')
    if emit:
        with open(emit, 'w', encoding='utf-8') as g:
            for n, d in emitted: g.write(f'{n} {d}\n')
        fpa = hashlib.sha256('\n'.join(f'{n} {d}' for n, d in sorted(emitted)).encode()).hexdigest()
        print(f'emitted {len(emitted)} digests to {emit}; fingerprint(all) {fpa}')
    if allowed is not None:
        al = set(allowed.split(','))
        extra = sorted(set(axioms) - al)
        print('AXIOMS_ALLOWED', 'YES' if not extra else f'NO extra={extra}')
        bad |= bool(extra)
    if ref:
        same = [n for n in ref if n in got and got[n][0] == ref[n]]
        diff = [n for n in ref if n in got and got[n][0] != ref[n]]
        miss = [n for n in ref if n not in got]
        print(f'REF constants {len(ref)}: identical in input {len(same)}  DIFFERENT {len(diff)}  MISSING {len(miss)}')
        print(f'fingerprint(REF) {hashlib.sha256(chr(10).join(f"{n} {ref[n]}" for n in sorted(ref)).encode()).hexdigest()}')
        if not diff and not miss:
            print(f'fingerprint(input over REF-constants) {hashlib.sha256(chr(10).join(f"{n} {got[n][0]}" for n in sorted(ref)).encode()).hexdigest()} -> ALL-IDENTICAL')
        for n in diff[:20]: print('DIFF', n)
        for n in miss[:20]: print('MISSING', n)
        bad |= bool(diff or miss)
    for n, c in exp.items():
        if n not in got: print('TYPE-IS', n, c, 'NO (not in input)'); bad = True; continue
        ok = got[n][1]['type'] == H('const', c).hex()
        print('TYPE-IS', n, c, 'YES' if ok else 'NO', 'kind', got[n][1].get('_kind'), 'digest', got[n][0])
        bad |= not ok
    print('EXPSTREAM_VERDICT=' + ('FAIL' if bad else 'PASS'))
    sys.exit(1 if bad else 0)

if __name__ == '__main__':
    try:
        main()
    except SystemExit:
        raise
    except BaseException as e:  # any parse/format exception => explicit ERROR verdict, exit 2
        die(f'{type(e).__name__}: {e}')
RH_EMBED_98D5AF82
    echo "4027e558a220e8fe55055ffcdbfdbec9fe979409f1c9729fcf23103d0b074aec  $1/lean/expstream.py" | sha256sum -c --quiet --strict || die "embedded lean/expstream.py corrupted"
  }
  T=$(mktemp -d "$ADMIN/.inst.XXXX"); emit_admin "$T"
  for f in run-build.sh watchdog.sh compare-mit.py oleanguard/oleanguard.c oleanguard/oleanguard.so oleanguard/oleanguard-cutoff.py lean/StmtCheckA.lean lean/StmtCheckS.lean lean/StmtCheckM.lean lean/neg/RhAuditBad.lean lean/neg/RhAuditAx.lean lean/neg/PrintAx.lean lean/neg/RhAuditRejD.lean lean/neg/PrintAx3.lean lean/neg/RhAuditTC.lean lean/DepCone.lean lean/axscan.py lean/EnvCount.lean lean/expstream.py con-ron/con-ron-stack36.patch con-ron/con-ron-fifo.patch; do
    m=644; [[ $f == *.sh || $f == *.so || $f == *.py ]] && m=755; install -o root -g root -m $m "$T/$f" "$ADMIN/$f.new" && mv -f "$ADMIN/$f.new" "$ADMIN/$f"; done
  cd_guard_test s0 || die "core-dump guard test failed (see the two 'core-dump guard (s0)' lines above)"
  rm -rf "$T"; (cd "$ADMIN" && sha256sum run-build.sh watchdog.sh compare-mit.py oleanguard/* lean/*.lean lean/*.py lean/neg/*.lean con-ron/* | tee "$LOGS/admin-sha256.txt")
  echo "$CONRON_PATCH_SHA  $ADMIN/con-ron/con-ron-stack36.patch" | sha256sum -c --quiet --strict || die "con-ron patch hash"
  echo "$CONRON_FIFO_PATCH_SHA  $ADMIN/con-ron/con-ron-fifo.patch" | sha256sum -c --quiet --strict || die "con-ron fifo patch hash"
  echo "$OLEANGUARD_SO_SHA  $ADMIN/oleanguard/oleanguard.so" | sha256sum -c --quiet --strict || die "oleanguard.so hash"
  echo "$OLEANGUARD_C_SHA  $ADMIN/oleanguard/oleanguard.c" | sha256sum -c --quiet --strict || die "oleanguard.c hash"
  if (( OLEANGUARD )) && command -v gcc >/dev/null; then   # informational: does the source rebuild to the same bytes here?
    T=$(mktemp -d); gcc -O2 -Wall -Wextra -shared -fPIC -o "$T/og.so" "$ADMIN/oleanguard/oleanguard.c" -ldl 2>"$T/gcc.err" \
      && echo "oleanguard.c rebuilt here with $(gcc --version | head -1): sha256 $(sha256sum < "$T/og.so" | cut -c1-64) ($(cmp -s "$T/og.so" "$ADMIN/oleanguard/oleanguard.so" && echo IDENTICAL to || echo differs from) the pinned .so; the pinned .so is what is used)" \
      || echo "oleanguard.c does not compile here: $(head -3 "$T/gcc.err")"; rm -rf "$T"; fi
fi

# ---------------------------------------------------------------- 1. fetch + verify parts
if step 1; then echo "== step 1 $(date -u +%FT%TZ)"
  for i in $(seq -w 1 14); do f=lean.tar.gz.part$i
    if [ -n "$PARTS_DIR" ]; then install -o "$BU" -g "$BU" -m 644 "$PARTS_DIR/$f" "$ROOT/parts/$f"
    else as_bu curl -fsS --retry 3 -o "$ROOT/parts/$f" "https://alpo.ge/$f"; fi; done
  (cd "$ROOT/parts" && sha256sum -c --strict -) <<'PARTS' || die "part hash mismatch"
86974b1c242ca7b6748f3299df4fc64ee0f6e06c776ac964fb64888101a3de77  lean.tar.gz.part01
1c2a2477354a9dfa97ff1ce54861e96ed885bd456fffbaaabc2028314a229c42  lean.tar.gz.part02
1465a23b1b579a881e24e5ffaf7c4c3727af28ea24741f1ec80e1d67947530a3  lean.tar.gz.part03
3929e327eecb4e2c5c7cae30e104e6a4a52fa6b82d28325bcda8e9da1c86893b  lean.tar.gz.part04
f25d7e80f7c4ad6d674aa18b323ca760f848857c8755501c149317c38a66c75d  lean.tar.gz.part05
a8c651a68327811b37dce3cca8eda5e0b2102fa227c0d395cbb7553e4dd69939  lean.tar.gz.part06
65c7e502a9b236a0f68d9e0aa6e089d4c09b9fc7a0960a149384063ccbe5e869  lean.tar.gz.part07
71b027ad6e4179c3a50ce72921e3fec0a2dd751ec7472ac2c644ad145a50ec7e  lean.tar.gz.part08
47718977ebaa8613f1647e93134479780db9320c5fa911463fd312a6257b796f  lean.tar.gz.part09
1d85ece78e0779cec26b0cce29c6462d9f90180e56d78120b152df101715240b  lean.tar.gz.part10
cf83a159d1a9540012229c376562587dd966da10cd657cbcef53acfd03232448  lean.tar.gz.part11
1aa5415bd2db83b2689afeeb946419303b3c4f599ae790ad74d38465f768b502  lean.tar.gz.part12
2de4edbce8ebdbfd0b94bc89bab518c7294209f408ec5b14a7be9e4832d9da81  lean.tar.gz.part13
53f8ea43a9b5dcab97b84a52f3ac2848711c844a5420a4c56418093bacb3c6f6  lean.tar.gz.part14
PARTS
  GOT=$(cat "$ROOT"/parts/lean.tar.gz.part{01..14} | sha256sum | cut -d' ' -f1); echo "concat sha256 $GOT"
  [ "$GOT" = "$EXPECT" ] || die "concatenated sha256 mismatch"
  as_bu bash -c "cat $ROOT/parts/lean.tar.gz.part{01..14} > $ROOT/parts/lean.tar.gz"
  echo "$EXPECT  $ROOT/parts/lean.tar.gz" | sha256sum -c --strict || die "tarball hash mismatch"
fi

# ---------------------------------------------------------------- 2. listing checks, extract, per-file manifest
if step 2; then echo "== step 2 $(date -u +%FT%TZ)"
  TGZ=$ROOT/parts/lean.tar.gz
  LC_ALL=C tar -tvzf "$TGZ" > "$LOGS/tar-listing.txt"
  NE=$(wc -l < "$LOGS/tar-listing.txt"); NREG=$(awk 'substr($1,1,1)=="-"' "$LOGS/tar-listing.txt" | wc -l)
  echo "entries $NE, regular files $NREG; type counts: $(awk '{print substr($1,1,1)}' "$LOGS/tar-listing.txt" | sort | uniq -c | tr '\n' ' ')"
  [ "$NE" = "$N_ENTRIES" ] || die "expected $N_ENTRIES entries"
  [ "$NREG" = "$NE" ] || die "archive contains non-regular entries (symlink/hardlink/dir/device)"
  LC_ALL=C tar -tzf "$TGZ" > "$LOGS/tar-names.txt"
  grep -vq '^lean/' "$LOGS/tar-names.txt" && die "entry outside lean/"
  grep -qE '^/|(^|/)\.\.(/|$)' "$LOGS/tar-names.txt" && die "absolute or .. path"
  [ "$(grep -c '^lean/src/.*\.lean$' "$LOGS/tar-names.txt")" = "$N_LEAN" ] || die "expected $N_LEAN .lean files under lean/src"
  for d in src work; do [ -e "$ROOT/$d/lean" ] && die "$ROOT/$d/lean exists (start from an empty ROOT or skip step 2)"
    install -d -o "$BU" -g "$BU" "$ROOT/$d/.x"; as_bu tar -xzf "$TGZ" -C "$ROOT/$d/.x" --no-same-owner --no-same-permissions
    mv "$ROOT/$d/.x/lean" "$ROOT/$d/lean"; rmdir "$ROOT/$d/.x"; done
  chown -R root:root "$SRC" && chmod -R a-w,a+rX "$SRC"
  (cd "$SRC" && find . -type f -print0 | xargs -0 -P "$NCPU" -n 2000 sha256sum | LC_ALL=C sort -k2) > "$LOGS/src-file-sha256.txt"
  echo "src manifest: $(wc -l < "$LOGS/src-file-sha256.txt") files, sha256 $(sha256sum < "$LOGS/src-file-sha256.txt" | cut -c1-64)"
  echo "$SRC_MANIFEST_SHA  $LOGS/src-file-sha256.txt" | sha256sum -c --strict || die "per-file manifest differs from the recorded one"
  (cd "$W" && find . -type f -print0 | xargs -0 -P "$NCPU" -n 2000 sha256sum | LC_ALL=C sort -k2) | cmp - "$LOGS/src-file-sha256.txt" || die "work copy differs from pristine"
  find "$SRC" ! -type f ! -type d | head -1 | grep -q . && die "non-regular file after extraction"
  echo "pristine copy $SRC: root-owned, read-only; work copy $W identical"
fi

# ---------------------------------------------------------------- 3. elan + toolchain, root-owned
if step 3; then echo "== step 3 $(date -u +%FT%TZ)"
  T=$(mktemp -d "$ROOT/.tc.XXXX")
  if [ -n "$ELAN_ASSET" ]; then cp "$ELAN_ASSET" "$T/elan.tgz"; else curl -fsSL -o "$T/elan.tgz" "https://github.com/leanprover/elan/releases/download/$ELAN_VER/elan-x86_64-unknown-linux-gnu.tar.gz"; fi
  echo "$ELAN_SHA  $T/elan.tgz" | sha256sum -c --strict || die "elan asset hash mismatch"
  if [ -n "$LEAN_ASSET" ]; then cp "$LEAN_ASSET" "$T/lean.tar.zst"; else curl -fsSL -o "$T/lean.tar.zst" "https://github.com/leanprover/lean4/releases/download/v$LEAN_VER/lean-$LEAN_VER-linux.tar.zst"; fi
  echo "$LEAN_SHA  $T/lean.tar.zst" | sha256sum -c --strict || die "lean asset hash mismatch"
  (cd "$T" && tar -xzf elan.tgz && tar --zstd -xf lean.tar.zst)
  [ -d "$TC" ] && chmod -R u+w "$ELAN_HOME"
  # elan-init is the verified release binary, run as root with --default-toolchain none (it only lays out $ELAN_HOME)
  ELAN_HOME=$ELAN_HOME "$T/elan-init" -y --no-modify-path --default-toolchain none
  if [ -d "$TC" ]; then diff -r --brief "$T/lean-$LEAN_VER-linux" "$TC" || die "existing $TC differs from the release asset"
  else mkdir -p "$ELAN_HOME/toolchains" && mv "$T/lean-$LEAN_VER-linux" "$TC"; fi
  rm -rf "$T"
  # lock: root-owned, no write bits anywhere, every parent dir root-owned
  chown -R root:root "$ELAN_HOME"; chmod -R a-w,a+rX "$ELAN_HOME"
  d=$ELAN_HOME; while :; do [ "$(stat -c %u "$d")" = 0 ] || die "$d not root-owned"; runuser -u "$BU" -- test -w "$d" && die "$d writable by $BU"; [ "$d" = / ] && break; d=$(dirname "$d"); done
  (cd "$TC" && sha256sum --strict -c -) <<'SUMS' || die "toolchain hash mismatch"
e8baaa71855a616dc351028f3ad2200051b0671f423a1696a100e809302d5550  bin/lean
84bc3e7cd6efa5bfecd1e7c37571fed9428fb2b3e16da0ddf62f2163573486d0  bin/leanchecker
60330ab6f07dce20f3fa9ebb08e8b984ea9549eac172afeb15d9d2227060e2b3  bin/lake
23d636cac1cadcba37beac30eff9b9b20d66cee726cf5defb4ae39f1284a3e5a  lib/lean/libleanshared.so
SUMS
  V=$(as_bu "$TC/bin/lean" --version); echo "$V"; [[ $V == *"version 4.33.1"*"commit 819816b2e0a3bf405af45ae5c7af2491d8f5bee6"* ]] || die "unexpected lean --version"
  as_bu "$TC/bin/lake" --version
  as_bu env ELAN_HOME="$ELAN_HOME" "$ELAN_HOME/bin/elan" --version
fi

# ---------------------------------------------------------------- 4. dependencies (network ON, no project code)
if step 4; then echo "== step 4 $(date -u +%FT%TZ)"
  [ "$(stat -c %U "$W")" = "$BU" ] || { chown "$BU:$BU" "$W"; install -d -o "$BU" -g "$BU" "$W/.lake"; }
  install -d -o "$BU" -g "$BU" "$W/.lake"
  if [ -n "$DEPS_BIND" ]; then
    P=$(realpath -e "$DEPS_BIND/.lake/packages"); NR=$(find "$P" \( ! -user root -o -perm /022 \) ! -type l -print -quit)
    [ -z "$NR" ] || die "--deps-bind source not root-owned / group-or-other-writable: $NR"
    NW=$(find "$P" -perm /200 ! -type l | head -20); [ -z "$NW" ] || echo "note: root-only-writable (u+w) files in the bind source (not writable by $BU; mount is ro): $NW"
    mountpoint -q "$W/.lake/packages" || { install -d -o root -g root "$W/.lake/packages"; mount --bind "$P" "$W/.lake/packages"; mount -o remount,bind,ro "$W/.lake/packages"; }
    echo "TEST MODE: $W/.lake/packages = read-only bind mount of $P ($(findmnt -n -o OPTIONS "$W/.lake/packages" | cut -d, -f1))"
  elif [ -n "$DEPS_FROM" ]; then
    [ -e "$W/.lake/packages" ] && die "$W/.lake/packages exists"
    echo "copying $DEPS_FROM/.lake/packages (local; then all checks below are enforced)"; cp -a "$DEPS_FROM/.lake/packages" "$W/.lake/packages"
    chown -R "$BU:$BU" "$W/.lake/packages"; chmod -R u+w "$W/.lake/packages"
  fi
  if (( CACHE_GET )); then
    SBX_CWD=$W sbx deps 1 "$W $ROOT/home" "$ELAN_HOME" /usr/bin/time -v lake exe cache get > "$LOGS/cache-get.log" 2>&1 || { tail -20 "$LOGS/cache-get.log"; die "lake exe cache get failed"; }
    tr '\r' '\n' < "$LOGS/cache-get.log" | grep -vE '^\s*$' | tail -25
  else [ -n "$DEPS_FROM$DEPS_BIND" ] || die "--no-cache-get needs --deps-from/--deps-bind"; echo "cache get skipped (--no-cache-get)"; fi
  cmp "$W/lake-manifest.json" "$SRC/lake-manifest.json" || die "lake-manifest.json changed"
  python3 -I -c 'import json,sys; [print(p["name"], p["rev"]) for p in json.load(open(sys.argv[1]))["packages"]]' "$W/lake-manifest.json" > "$LOGS/manifest-revs.txt"
  while read -r name rev; do
    got=$(as_bu git -c safe.directory='*' -C "$W/.lake/packages/$name" rev-parse HEAD)
    dirty=$(as_bu git -c safe.directory='*' -C "$W/.lake/packages/$name" status --porcelain | head -3)
    echo "$name manifest=$rev checkout=$got ${dirty:+DIRTY:$dirty}"
    [ "$got" = "$rev" ] || die "$name: checkout $got != manifest $rev"; [ -z "$dirty" ] || die "$name worktree not clean"
  done < "$LOGS/manifest-revs.txt"
  [ "$(ls "$W/.lake/packages" | wc -l)" = "$(wc -l < "$LOGS/manifest-revs.txt")" ] || die "package set != manifest"
  SBX_CWD=$W sbx nobuild 0 "$W $ROOT/home" "$ELAN_HOME" lake build --no-build --no-ansi Mathlib > "$LOGS/nobuild-mathlib.txt" 2>&1 || { tail -5 "$LOGS/nobuild-mathlib.txt"; die "lake build --no-build Mathlib failed"; }
  tail -2 "$LOGS/nobuild-mathlib.txt"
  grep -q 'up-to-date' "$LOGS/nobuild-mathlib.txt" || die "Mathlib not up-to-date from the cache"
  hash_deps > "$LOGS/deps-olean-sha256-pre.txt"
  GOTD=$(sha256sum < "$LOGS/deps-olean-sha256-pre.txt" | cut -c1-64); echo "deps olean list: $(wc -l < "$LOGS/deps-olean-sha256-pre.txt") files, sha256 $GOTD (reference $DEPS_OLEAN_SHA)"
  if [ "$GOTD" != "$DEPS_OLEAN_SHA" ]; then
    echo "WARNING: dependency .olean list differs from the reference host's; differing paths:"
    echo "(the 20 mathlib Cache/*.olean* are compiled locally by 'lake exe cache'; anything else is a FAIL)"
    echo "(reference list: BUILD.md §4, deps-olean-sha256-pre.txt; not embedded here — the check below only knows its hash)"
    die "dependency olean set differs from reference (compare with the published deps-olean-sha256-pre.txt)"
  fi
  # ---- 4b independent checkers from pinned sources (no project code; downloads with network ON, compilation OFF)
  if (( INDEP )); then echo "== step 4b $(date -u +%FT%TZ) independent checkers"
    CK=$ROOT/checkers
    if [ -e "$CK" ]; then chmod -R u+w "$CK"; rm -rf --one-file-system "$CK"; fi   # this script's own earlier attempt
    install -d -o "$BU" -g "$BU" -m 755 "$CK"
    # rustup-init: downloaded and checked by root into the root-owned $ADMIN/dl (read-only in the sandbox), v5 (F3)
    install -d -o root -g root -m 755 "$ADMIN/dl"; rm -f "$ADMIN/dl/rustup-init"
    curl -fsSL --retry 3 -o "$ADMIN/dl/rustup-init" "$RUSTUP_URL"; echo "$RUSTUP_SHA  $ADMIN/dl/rustup-init" | sha256sum -c --strict || die "rustup-init hash mismatch"
    chmod 755 "$ADMIN/dl/rustup-init"
    cat > "$ADMIN/ck-fetch.sh" <<'CKF'
#!/bin/bash
# ck-fetch.sh CK RUST_VER URL REV NAME ... — as the build user, network ON: Rust toolchain, checker sources, crates
set -euo pipefail; CK=$1; RV=$2; A=$(dirname "$0"); shift 2
export CARGO_HOME=$CK/cargo RUSTUP_HOME=$CK/rustup; export PATH=$CARGO_HOME/bin:$PATH
"$A/dl/rustup-init" -y --no-modify-path --profile minimal --default-toolchain "$RV" 2>&1 | tail -3
rustc -vV; cargo --version
while [ $# -ge 3 ]; do url=$1 rev=$2 name=$3; shift 3
  git init -q "$CK/$name"; git -C "$CK/$name" fetch -q --depth 1 "$url" "$rev"; git -C "$CK/$name" checkout -q FETCH_HEAD
  got=$(git -C "$CK/$name" rev-parse HEAD); echo "$name $url $got"; [ "$got" = "$rev" ] || { echo "$name: HEAD $got != $rev"; exit 1; }
  if [ -f "$CK/$name/Cargo.lock" ]; then   # v5 (AUDIT §K F6): a failed fetch aborts here (set -e does not apply inside if)
    (cd "$CK/$name" && cargo fetch --locked -q) || { echo "$name: cargo fetch --locked FAILED"; exit 1; }
    echo "$name: crates fetched (Cargo.lock $(sha256sum < "$CK/$name/Cargo.lock" | cut -c1-16))"; fi
done
CKF
    cat > "$ADMIN/ck-build.sh" <<'CKB'
#!/bin/bash
# ck-build.sh CK ADMIN JOBS PATCH_SHA DRIVER_SHA DRIVER_PATCHED_SHA FIFO_PATCH_SHA DRIVER_FINAL_SHA — as the build user,
# network OFF: compile the checkers from the fetched sources. v7.3: con-ron gets the one-line stack patch first (patch +
# driver.rs before/after pinned; nothing else in the con-ron worktree may differ from the pinned commit); v7.4: then the
# FIFO patch (parse_export_stream_d also accepts a FIFO; patch + driver.rs after it pinned)
set -euo pipefail; CK=$1; ADMIN=$2; J=$3
export CARGO_HOME=$CK/cargo RUSTUP_HOME=$CK/rustup CARGO_NET_OFFLINE=true; export PATH=$CARGO_HOME/bin:$PATH
P=$ADMIN/con-ron/con-ron-stack36.patch; DR=$CK/con-ron/crates/con-ron/src/driver.rs
[ "$(sha256sum < "$P" | cut -c1-64)" = "$4" ] || { echo "con-ron patch sha256 != $4"; exit 1; }
[ -f "$DR" ] && [ ! -L "$DR" ] && [ "$(sha256sum < "$DR" | cut -c1-64)" = "$5" ] || { echo "con-ron driver.rs before patching != $5"; exit 1; }
git -C "$CK/con-ron" apply -p1 "$P"
[ "$(sha256sum < "$DR" | cut -c1-64)" = "$6" ] || { echo "con-ron driver.rs after patching != $6"; exit 1; }
echo "con-ron: stack patch applied (patch $4; driver.rs $5 -> $6)"
P2=$ADMIN/con-ron/con-ron-fifo.patch
[ "$(sha256sum < "$P2" | cut -c1-64)" = "$7" ] || { echo "con-ron fifo patch sha256 != $7"; exit 1; }
git -C "$CK/con-ron" apply -p1 "$P2"
[ "$(sha256sum < "$DR" | cut -c1-64)" = "$8" ] || { echo "con-ron driver.rs after the fifo patch != $8"; exit 1; }
st=$(git -C "$CK/con-ron" status --porcelain --untracked-files=all)
[ "$st" = " M crates/con-ron/src/driver.rs" ] || { echo "con-ron worktree after patching: $st"; exit 1; }
echo "con-ron: fifo patch applied (patch $7; driver.rs $6 -> $8): $(git -C "$CK/con-ron" diff --stat | tail -1)"
git -C "$CK/con-ron" diff | grep -E '^[-+][^-+]'
for name in nanoda_lib con-ron; do (cd "$CK/$name" && /usr/bin/time -f "$name cargo build: %e s" cargo build --release --locked --offline -j "$J" 2>&1 | tail -2); done
cd "$CK/lean4export"; echo "leanprover/lean4:v4.33.1" > lean-toolchain; git diff --stat | tail -1
/usr/bin/time -f "lean4export lake build: %e s" lake build --no-ansi lean4export 2>&1 | tail -2
mkdir -p "$CK/depcone"; cd "$CK/depcone"; cp "$ADMIN/lean/DepCone.lean" .
/usr/bin/time -f "depcone compile: %e s" bash -c 'lean -c depcone.c DepCone.lean && leanc -O3 -o depcone depcone.c'
CKB
    chmod 755 "$ADMIN/ck-fetch.sh" "$ADMIN/ck-build.sh"
    # rust_tc_check: the installed toolchain must be the pinned one (v5). Read-only checks; run once after
    # the fetch (before anything is compiled with it) and again after $CK is locked root-owned
    rust_tc_check() { local tcd=$CK/rustup/toolchains/$RUST_VER-x86_64-unknown-linux-gnu kv k v g
      [ -d "$tcd" ] && [ ! -L "$tcd" ] || die "4b: rust toolchain dir $tcd missing or a symlink"
      for kv in $RUST_TC_SHA; do k=${kv%%=*}; v=${kv#*=}
        [ -f "$tcd/$k" ] && [ ! -L "$tcd/$k" ] || die "4b: $tcd/$k missing or not a regular file"
        g=$(sha256sum < "$tcd/$k" | cut -c1-64); [ "$g" = "$v" ] || die "4b: $k sha256 $g != pinned $v"; done
      g=$(as_bu env LD_LIBRARY_PATH="$tcd/lib" "$tcd/bin/rustc" -vV | sed -n 's/^commit-hash: //p')
      [ "$g" = "$RUSTC_COMMIT" ] || die "4b: rustc commit-hash '$g' != pinned $RUSTC_COMMIT"
      # v6: the whole tree (libLLVM is dlopen'ed by rustc; lib/rustlib/*/lib/*.rlib are linked into every
      # checker): listing made by the build user (no root process follows anything in the tree), saved, hashed, compared
      local tl=$LOGS/rust-toolchain-tree.$2.txt c
      as_bu python3 -I -c 'import hashlib, os, sys
r = sys.argv[1]; out = []
for d, ds, fs in os.walk(r):
    for n in ds + fs:
        p = os.path.join(d, n); rel = os.path.relpath(p, r)
        if os.path.islink(p): out.append("L %s -> %s" % (rel, os.readlink(p)))
        elif os.path.isdir(p): out.append("D %s" % rel)
        elif os.path.isfile(p) and rel == "lib/rustlib/components":
            with open(p, "rb") as f: ls = [x for x in f.read().split(b"\n") if x]
            out.append("S %s %s" % (hashlib.sha256(b"\n".join(sorted(ls)) + b"\n").hexdigest(), rel))
        elif os.path.isfile(p):
            h = hashlib.sha256()
            with open(p, "rb") as f:
                for b in iter(lambda: f.read(1 << 20), b""): h.update(b)
            out.append("F %s %s" % (h.hexdigest(), rel))
        else: out.append("X %s" % rel)
sys.stdout.write("".join(l + "\n" for l in sorted(out)))' "$tcd" > "$tl" || die "4b: toolchain tree listing failed"
      v=$(sha256sum < "$tl" | cut -c1-64); c=$(wc -l < "$tl")
      echo "4b: rust toolchain tree: $c entries ($(grep -c '^F ' "$tl") files, $(grep -c '^L ' "$tl") symlinks), listing sha256 $v ($tl)"
      [ "$v" = "$RUST_TREE_SHA" ] && [ "$c" = "$RUST_TREE_N" ] || die "4b: rust toolchain tree listing sha256 $v / $c entries != pinned $RUST_TREE_SHA / $RUST_TREE_N"
      echo "4b: rust $RUST_VER toolchain pinned: rustc commit $g, sha256 of rustc/cargo/librustc_driver/2x libLLVM and of the whole tree ($c entries) = pins ($1)"; }
    sbx ckfetch 1 "$CK $ROOT/home" "$ADMIN" /bin/bash "$ADMIN/ck-fetch.sh" "$CK" "$RUST_VER" "$NANODA_URL" "$NANODA_REV" nanoda_lib \
      "$CONRON_URL" "$CONRON_REV" con-ron "$EXPORT_URL" "$EXPORT_REV" lean4export > "$LOGS/checkers-fetch.log" 2>&1 \
      || { tail -20 "$LOGS/checkers-fetch.log"; die "4b: fetching toolchain/sources failed"; }
    cat "$LOGS/checkers-fetch.log"
    rust_tc_check "after fetch, before compiling" fetch
    sbx ckbuild 0 "$CK $ROOT/home" "$ADMIN $ELAN_HOME" /bin/bash "$ADMIN/ck-build.sh" "$CK" "$ADMIN" "$NCPU" \
      "$CONRON_PATCH_SHA" "$CONRON_DRIVER_SHA" "$CONRON_DRIVER_PATCHED_SHA" "$CONRON_FIFO_PATCH_SHA" "$CONRON_DRIVER_FINAL_SHA" > "$LOGS/checkers-build.log" 2>&1 \
      || { tail -20 "$LOGS/checkers-build.log"; die "4b: compiling the checkers failed (network off)"; }
    cat "$LOGS/checkers-build.log"
    # v5 (F3): lock $CK FIRST (chown -R / chmod -R do not follow symlinks), then copy only regular, non-symlink files
    chown -R root:root "$CK"; chmod -R a-w "$CK"   # lock sources + build trees
    rust_tc_check "after locking $CK" locked
    # v7.3: the con-ron tree that was compiled is the pinned commit + the stack patch (v7.4: + the fifo patch), nothing else
    # (now root-owned, read-only)
    DR=$CK/con-ron/crates/con-ron/src/driver.rs
    [ -f "$DR" ] && [ ! -L "$DR" ] && [ "$(sha256sum < "$DR" | cut -c1-64)" = "$CONRON_DRIVER_FINAL_SHA" ] || die "4b: con-ron driver.rs is not the patched file"
    st=$(as_bu git -c safe.directory='*' -C "$CK/con-ron" status --porcelain --untracked-files=all) || die "4b: git status of con-ron failed"
    [ "$st" = " M crates/con-ron/src/driver.rs" ] || die "4b: con-ron worktree differs from $CONRON_REV + patch: $st"
    echo "4b: con-ron = $CONRON_REV + stack patch $CONRON_PATCH_SHA + fifo patch $CONRON_FIFO_PATCH_SHA (driver.rs $CONRON_DRIVER_FINAL_SHA; worktree: only that file modified)"
    for b in nanoda_lib/target/release/nanoda_bin con-ron/target/release/con-ron lean4export/.lake/build/bin/lean4export depcone/depcone; do
      [ -f "$CK/$b" ] && [ ! -L "$CK/$b" ] || die "4b: $CK/$b missing or not a regular file"
      install -o root -g root -m 555 "$CK/$b" "$ADMIN/bin/$(basename "$b")"; done
    (cd "$ADMIN/bin" && sha256sum $CHECKERS) | tee "$LOGS/checkers-sha256.txt"
    for kv in $REF_BIN_SHA; do k=${kv%%=*}; v=${kv#*=}; g=$(sha256sum < "$ADMIN/bin/$k" | cut -c1-64)
      echo "info: $k sha256 ${g:0:16}... $([ "$g" = "$v" ] && echo "= the reference host's binary" || echo "!= the reference host's ${v:0:16}... (expected off the reference host: embedded paths / host C compiler)")"; done
    g=$(sha256sum < "$ADMIN/bin/lean4export" | cut -c1-64); [ "$g" = "$EXPORT_BIN_SHA" ] || die "4b: lean4export sha256 $g != pinned $EXPORT_BIN_SHA"
    echo "4b: lean4export sha256 = pinned $EXPORT_BIN_SHA (hard pin)"
    as_bu "$ADMIN/bin/con-ron" --version 2>&1 | head -1 || true
  fi
fi

# ---------------------------------------------------------------- 5. lock inputs, launcher preflight
if step 5; then echo "== step 5 $(date -u +%FT%TZ)"
  # v5 (F3): root chowns/chmods trees the build user owned until now; no process of $BU may run meanwhile (no races)
  if pgrep -u "$BU" >/dev/null; then pgrep -a -u "$BU" | head -5; die "step 5: processes of $BU are running (stop them first: root is about to lock trees $BU owned)"; fi
  for p in "$W/.lake/config" "$W/.lake/build" "$ROOT/work/.home"; do [ -L "$p" ] && die "$p is a symlink (substituted?)"; [ ! -e "$p" ] || [ -d "$p" ] || die "$p is not a directory"; done
  # v6: $W and $W/.lake were build-user-owned in step 4 (cache get ran Mathlib's tool as the build user), and
  # chown/chmod below follow a symlink: they must be real directories that resolve to themselves, and so must .lake/packages
  # (a --deps-bind mount point resolves to itself; a symlink never passes)
  for p in "$W" "$W/.lake" "$W/.lake/packages"; do [ -L "$p" ] && die "$p is a symlink (substituted?)"; [ -d "$p" ] || die "$p is not a directory"
    [ "$(realpath -e "$p")" = "$p" ] || die "$p resolves to $(realpath -e "$p"), not to itself"; done
  cd "$W"; mkdir -p .lake/config
  # idempotent: only touch entries that need it (a read-only bind mount needs nothing and is not modified)
  for p in .lake/packages .lake/config src lakefile.toml lake-manifest.json lean-toolchain; do
    if [ "$p" = .lake/packages ] && findmnt -n -o OPTIONS --target "$W/.lake/packages" | grep -qE '(^|,)ro(,|$)' && mountpoint -q "$W/.lake/packages"; then
      echo "step 5: .lake/packages is a read-only bind mount (--deps-bind): left unchanged"; continue; fi
    find "$p" ! -type l \( ! -user root -o ! -group root \) -exec chown -h root:root {} +
    find "$p" ! -type l \( -perm /222 -o ! -perm -444 -o \( -type d ! -perm -111 \) \) -exec chmod a-w,a+rX {} +
  done
  chown root:root . .lake; chmod 755 . .lake
  install -d -o "$BU" -g "$BU" .lake/build "$ROOT/work/.home"; cd /
  chown root:root "$ROOT/work"; chmod 755 "$ROOT/work"; work_not_writable
  echo "work dirs $ROOT/work, $W, $W/.lake: root-owned, not writable by $BU"
  BU=$BU ELAN_HOME=$ELAN_HOME WORK=$ROOT/work LOGDIR=$LOGS PREFLIGHT_ONLY=1 ALLOW_LOW_MAP_COUNT=$SMALL OLEANGUARD=$OLEANGUARD \
    MIRRORPATH=$MIRRORPATH MIRROR_DIR=$MIRROR_DIR "$ADMIN/run-build.sh" "$UNIT" 1 \
    || die "launcher preflight failed"
fi

# ---------------------------------------------------------------- 6. build (network off, sandboxed, detached)
if step 6; then echo "== step 6 $(date -u +%FT%TZ) targets: ${TARGETS[*]:-<all default targets>}"
  work_not_writable
  # v7.11: the launcher v8.5 refuses a unit name already used in $LOGS and writes $UNIT.launched itself (launch time for
  # 7a's check of systemd's own record of this unit); a rerun of step 6 with the same unit name keeps the earlier use as *.prev
  for f in log launch launched samples janitor pid1.json; do rm -f -- "$LOGS/$UNIT.$f.prev"
    if [ -e "$LOGS/$UNIT.$f" ] || [ -L "$LOGS/$UNIT.$f" ]; then mv -f -T -- "$LOGS/$UNIT.$f" "$LOGS/$UNIT.$f.prev"; fi; done
  BU=$BU ELAN_HOME=$ELAN_HOME WORK=$ROOT/work LOGDIR=$LOGS CPUS=$CPUS MEM=$MEM FLOOR_GB=$FLOOR_GB POLITE=$POLITE \
    OLEANGUARD=$OLEANGUARD MIRRORPATH=$MIRRORPATH MIRROR_DIR=$MIRROR_DIR \
    ALLOW_LOW_MAP_COUNT=$SMALL WAIT=$WAIT "$ADMIN/run-build.sh" "$UNIT" infinity "${TARGETS[@]}" || die "build failed (see $LOGS/$UNIT.log)"
  if (( ! WAIT )); then
    echo "build launched detached. monitor: systemctl status $UNIT; tail -f $LOGS/$UNIT.log $LOGS/$UNIT.samples"
    echo "when it has finished: sudo $0 --root $ROOT --bu $BU ${TARGETS[*]/#/--target } $( ((OLEANGUARD)) && echo --oleanguard) $( ((MIRRORPATH)) && echo --mirrorpath --mirror-dir $MIRROR_DIR) $( ((INDEP)) || echo --no-indep) --steps 7-7"; exit 0
  fi
  tail -4 "$LOGS/$UNIT.log"
fi

# ---------------------------------------------------------------- 7. verification
if step 7; then echo "== step 7 $(date -u +%FT%TZ)"
  # v7.15: one step 7 at a time per $LOGS (lock held until this shell exits; taken before VERIFY.txt or $VER
  # are touched, so a refused second run changes nothing)
  exec 9>> "$LOGS/.step7.lock"
  if ! /usr/bin/flock -n 9; then echo "FATAL: step 7: another step 7 holds $LOGS/.step7.lock (one step 7 at a time; v7.15)" >&2; exit 1; fi
  # v7.8: after VERIFY.txt is opened (S7_ACTIVE), any exit before the summary (set -e / pipefail on an
  # unexpected failure, or die) appends a FAIL line and an ABORTED summary to VERIFY.txt; the exit status stays non-zero
  S7_ACTIVE=0; S7_DONE=0; CT_TRAP=0
  s7_exit() { local rc=$?
    if (( S7_ACTIVE )) && (( ! S7_DONE )); then (( rc != 0 )) || rc=1
      { echo "FAIL step 7 aborted before its summary (shell exit status $rc: a command failed unexpectedly under set -e / pipefail, or a fatal error; see the console log). This run is NOT a verdict (v7.8, AUDIT §S S-1)"
        echo "== VERIFY: ABORTED: $((FAILS + 1)) failed check(s) incl. the abort; no SCOPE line; details $V and $VER/  ($(date -u +%FT%TZ))"
        if (( SELFTEST )); then echo "$TESTMARK: aborted"; fi; } | tee -a "$V" >&2 || true
    elif (( ! S7_ACTIVE )) && (( rc != 0 )) && [ -d "$LOGS" ] && [ ! -L "$LOGS/VERIFY.txt" ]; then
      # v7.9: stopped before the checks started (refusal, checker hash mismatch, ...): a fresh VERIFY.txt says so
      { echo "$SELF_LINE"; if (( SELFTEST )); then echo "$TESTMARK"; fi
        echo "FAIL step 7 stopped before its checks started (shell exit status $rc; see the console log: refusal or fatal error). This run is NOT a verdict (v7.9, AUDIT §T T-4)"
        echo "== VERIFY: ABORTED: step 7 did not start its checks; no SCOPE line  ($(date -u +%FT%TZ))"; } > "$LOGS/VERIFY.txt" 2>/dev/null || true
      echo "step 7 stopped before its checks: $LOGS/VERIFY.txt = ABORTED" >&2 || true; fi
    if (( CT_TRAP )); then rm -rf --one-file-system "$CT" 2>/dev/null || true; fi
    exit "$rc"; }
  trap s7_exit EXIT
  # v7.9: an earlier run's VERIFY.txt never survives a new step 7 (an early exit would otherwise leave it)
  if [ -e "$LOGS/VERIFY.txt" ] || [ -L "$LOGS/VERIFY.txt" ]; then mv -f -T -- "$LOGS/VERIFY.txt" "$LOGS/VERIFY.txt.prev"
    echo "step 7: previous $LOGS/VERIFY.txt moved to $LOGS/VERIFY.txt.prev (v7.9, AUDIT §T T-4)"; fi
  if (( INDEP )); then for b in $CHECKERS; do [ -x "$ADMIN/bin/$b" ] && [ "$(stat -c %u "$ADMIN/bin/$b")" = 0 ] || die "$ADMIN/bin/$b missing or not root-owned: run step 4 (4b) first, or use --no-indep"; done
    (cd "$ADMIN/bin" && sha256sum $CHECKERS) | cmp -s - "$LOGS/checkers-sha256.txt" || die "checker binaries differ from $LOGS/checkers-sha256.txt (written in 4b)"; fi
  # v5: $VER is root-owned and only root writes there (its own redirections; generated scripts live in
  # the root-owned $ADMIN/v, read-only in every sandbox). Each sandbox gets a fresh build-user dir $VER/sb/NAME (its cwd
  # and its only read-write path; the two control-compile runs also get $VER/sb/neg). Files a sandbox wrote are read by
  # root only as the build user (bu_cat), so a substituted symlink cannot make root read, write or chown anything else.
  if pgrep -u "$BU" >/dev/null; then pgrep -a -u "$BU" | head -5; die "step 7: processes of $BU are running (stop them first)"; fi
  # v7.4: refuse step 7 if the RAM for 7j/7k cone (two streamed export passes) is not there now (other jobs first)
  # v7.5: largest stage of the route; decoupled: also the disk for one compressed temp + FLOOR_GB on $ROOT's filesystem
  CT=$ROOT/cone-tmp
  if (( INDEP )); then MA=$(memavail_gib)
    echo "step 7 RAM: MemAvailable $MA GiB, need $RAM_NEED_MAX GiB (largest stage of 7j/7k cone, route $ROUTE, root $ROOT7), SBX_MEM=$SBX7_MEM"
    (( MA >= RAM_NEED_MAX )) || die "step 7 refused: MemAvailable $MA GiB < $RAM_NEED_MAX GiB needed by the largest stage of 7j/7k cone (route $ROUTE, root $ROOT7). Other jobs on this host come first: rerun with --steps 7-7 when enough memory is free"
    if (( ! DIRECT_PIPE )); then rm -rf --one-file-system "$CT"; FD=$(avail_gib "$ROOT")
      echo "step 7 disk: $FD GiB free on $ROOT's filesystem, need $CONE_TMP_GIB GiB (one compressed cone export, zstd -$ZSTD_LEVEL) + FLOOR_GB $FLOOR_GB"
      (( FD >= CONE_TMP_GIB + FLOOR_GB )) || die "step 7 refused: $FD GiB free on $ROOT's filesystem < $CONE_TMP_GIB GiB (temp estimate CONE_TMP_GIB) + $FLOOR_GB GiB floor (FLOOR_GB) needed by 7j/7k cone (route decoupled; --direct-pipe needs no disk but more RAM)"
      install -d -o root -g root -m 700 "$CT"; CT_TRAP=1; fi
  fi
  # v7.14: an earlier step 7's $VER is evidence: renamed aside (same filesystem), never deleted
  if [ -e "$VER" ] || [ -L "$VER" ]; then VPREV=$VER.prev-$(date -u +%Y%m%dT%H%M%SZ)
    if [ -e "$VPREV" ] || [ -L "$VPREV" ]; then die "step 7: $VPREV exists (rerun in a second)"; fi
    mv -T -- "$VER" "$VPREV"; echo "step 7: previous $VER renamed to $VPREV (v7.14; not deleted)"; fi
  install -d -o root -g root -m 755 "$VER" "$VER/sb"
  rm -rf --one-file-system "$ADMIN/v"; install -d -o root -g root -m 755 "$ADMIN/v"
  bu_cat() { runuser -u "$BU" -- cat -- "$@"; }
  V=$LOGS/VERIFY.txt; echo "$SELF_LINE" > "$V"; FAILS=0; S7_ACTIVE=1
  if (( SELFTEST )); then echo "$TESTMARK" >> "$V"; fi
  echo "reproduce.sh v7.17 step 7 $(date -u +%FT%TZ) root=$ROOT small=$SMALL targets=${TARGETS[*]:-<default>} oleanguard=$OLEANGUARD mirrorpath=$MIRRORPATH indep=$INDEP route=$ROUTE unit=$UNIT prior-units=${PRIOR[*]:-none}" >> "$V"
  ok() { echo "PASS $*" | tee -a "$V"; }; bad() { echo "FAIL $*" | tee -a "$V"; FAILS=$((FAILS+1)); }
  chk() { local d=$1; shift; if "$@"; then ok "$d"; else bad "$d"; fi; }
  L=$LOGS/$UNIT.log
  chk "7 environment (v7.8, AUDIT §S S-2): none of the per-call variables RUN_RW SBX_OOM SBX_SEC SBX_CWD SBX_LEAN_PATH is set at the start of step 7" \
    bash -c '! compgen -v | grep -qxE "RUN_RW|SBX_OOM|SBX_SEC|SBX_CWD|SBX_LEAN_PATH"'
  # v7.9: this process runs in bash privileged mode with an allow-listed environment
  ENV_SIGIGN7=$(sig_ign)
  env_scan; echo "7 environment: bash privileged mode $([[ -o privileged ]] && echo on || echo OFF); exported names: $ENV_NAMES; ignored signals SigIgn $ENV_SIGIGN7" | tee -a "$V"
  env_ok() { [[ -o privileged ]] && env_clean && { [ -z "$ENV_TEST" ] || (( SELFTEST )); } && [ "$ENV_SIGIGN7" = "$ENV_SIG0" ]; }
  chk "7 environment (v7.9, AUDIT §T T-2/T-3; v7.10 §U U-2): bash -p, exported variables only PATH ($ENV_FIXPATH), HOME, LANG C.UTF-8 and documented knobs$( ((SELFTEST)) && echo ' + RH_TEST_*'); no BASH_ENV / ENV / exported function / SHELLOPTS / BASHOPTS / LD_* / launcher knob; no ignored signal (SigIgn $ENV_SIG0)" env_ok
  # v7.9: the launcher refuses its former knobs with a non-default value, an empty HIDE_PATHS (also in
  # its self-test mode) and startup-file / function / loader variables, before doing anything (exit 2, 'refused:')
  ST=ok; : > "$VER/rbenv.out"
  while IFS='|' read -r -u 9 tag a1 a2; do r=0
    /usr/bin/env -i PATH="$ENV_FIXPATH" ${a1:+"$a1"} ${a2:+"$a2"} "$ADMIN/run-build.sh" rh-repro-envtest 1 > "$VER/rbenv-$tag.out" 2>&1 || r=$?
    g=bad; [ "$r" = 2 ] && grep -q 'preflight: refused: ' "$VER/rbenv-$tag.out" && g=refused
    echo "launcher env self-test $tag ($a1${a2:+ $a2}): exit $r, $g: $(grep -m1 'refused' "$VER/rbenv-$tag.out" | cut -c1-160)" >> "$VER/rbenv.out"; [ "$g" = refused ] || ST=bad
  done 9<<'RBT'
hideempty|HIDE_PATHS=|
hideother|HIDE_PATHS=/tmp|
hidest|RB_SELF_TEST=1|HIDE_PATHS=
ogverb|OLEANGUARD_VERBOSE=0|
ogmax|OLEANGUARD_MAX_MAPS=1000|
ogres|OLEANGUARD_RESERVE=1|
mmc|MIN_MAP_COUNT=1|
jan|JANITOR=0|
team|TEAM_UNITS=none.service|
bashenv|BASH_ENV=/dev/null|
func|BASH_FUNC_grep%%=() { true; }|
RBT
  tee -a "$V" < "$VER/rbenv.out"
  chk "7 launcher environment self-test (v7.9, AUDIT §T T-2/T-3): run-build.sh refuses (exit 2) empty HIDE_PATHS (also with RB_SELF_TEST=1), a non-default HIDE_PATHS / OLEANGUARD_VERBOSE / OLEANGUARD_MAX_MAPS / OLEANGUARD_RESERVE / MIN_MAP_COUNT / JANITOR / TEAM_UNITS, BASH_ENV and an exported function" [ "$ST" = ok ]
  CRPRE=$(find /var/crash /var/lib/systemd/coredump -maxdepth 1 -type f -printf '%p\n' 2>/dev/null | LC_ALL=C sort)
  # 7l (v7.2) core-dump guard, re-tested at verification time (see cd_guard_test)
  cg=0; cd_guard_test s7 > "$VER/cdguard.out" 2>&1 || cg=$?; tee -a "$V" < "$VER/cdguard.out"
  chk "7l core-dump guard: sandboxes run with COREDUMP_FILTER=00000000 CORE_ULIMIT=0, and a SIGSEGV'd 512 MiB sandboxed process leaves no crash/core file > 1 MiB" [ "$cg" = 0 ]
  chk "7a build unit ran with the core-dump guard (its log has COREDUMP_FILTER=00000000 CORE_ULIMIT=0)" grep -qx 'COREDUMP_FILTER=00000000 CORE_ULIMIT=0' "$L"
  # v7.9: the launcher's own record of the launch (root-only file beside the unit log; the unit log itself
  # receives the build's output, so a line there could be printed by the build)
  # v7.11: launch records of the build unit UNIT and of every --prior-unit (records written by the launcher v8.5, root-only):
  #   $U.launched (launch time T, "UNIT=<u> T=<epoch> <iso>", root 0644 regular file, one line) and $U.launch (the launch
  #   line: v8.5, clean environment, this run's build user / work dir / oleanguard / mirrorpath, launcher_sha256 = the
  #   launcher installed in $ADMIN, sigign 0; its [timestamp] within 60 s of T (v7.10))
  RB_SHA7=$(sha256sum < "$ADMIN/run-build.sh" | cut -c1-64)
  launched_t() { local f=$LOGS/$1.launched   # prints T, or nothing (any defect); never fails (set -e)
    [ -f "$f" ] && [ ! -L "$f" ] && [ "$(stat -c '%u %a' -- "$f" 2>/dev/null)" = "0 644" ] && [ "$(wc -l < "$f" 2>/dev/null)" = 1 ] || return 0
    sed -n "s/^UNIT=$1 T=\\([0-9][0-9]*\\) [0-9TZ:-]*\$/\\1/p" -- "$f" 2>/dev/null | head -1 || true; }
  lrec_ok() { local u=$1 lf=$LOGS/$1.launch t=$2 lft lfe d
    [ -f "$lf" ] && [ ! -L "$lf" ] && [ "$(stat -c '%u %a' "$lf")" = "0 644" ] && [ "$(grep -c . "$lf")" = 1 ] || return 1
    grep -qE "^\[[^]]*\] launch $u \(run-build v8\.5\) .* bu=$BU work=$ROOT/work \(fs [^)]*\) max_map_count=[0-9]+ oleanguard=$OLEANGUARD( .*)? mirrorpath=$MIRRORPATH cwd=[^ ]* targets=.* launcher_sha256=$RB_SHA7 env=clean selftest=0 overrides=none hide=/data sigign=$ENV_SIG0$" "$lf" || return 1
    { (( ! OLEANGUARD )) || grep -qE ' oleanguard=1 \(verbose 1, ' "$lf"; } || return 1
    lft=$(sed -nE '1s/^\[([0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z)\] launch .*/\1/p' "$lf" 2>/dev/null | head -1 || true)
    [ -n "$lft" ] && [ -n "$t" ] || return 1; lfe=$(date -u -d "$lft" +%s 2>/dev/null || true); [ -n "$lfe" ] || return 1
    d=$(( lfe - t )); (( d >= -60 && d <= 60 )); }
  lrec_final() { lrec_ok "$UNIT" "$T6" && grep -qF " targets=${TARGETS[*]} launcher_sha256=" "$LOGS/$UNIT.launch"; }
  LF=$LOGS/$UNIT.launch; { cat "$LF" 2>/dev/null || true; } | cut -c1-500 | tee -a "$V"
  { cat "$LOGS/$UNIT.launched" 2>/dev/null || echo "($LOGS/$UNIT.launched: missing)"; } | head -2 | cut -c1-200 | tee -a "$V"
  T6=$(launched_t "$UNIT")
  chk "7a launch time record $LOGS/$UNIT.launched (v7.11): root-owned 644 regular file, one line 'UNIT=$UNIT T=<epoch> <time>' (written by the launcher run-build v8.5 at launch)$([ -n "$T6" ] || echo ' — MISSING or malformed: the build was not launched by run-build v8.5 under this unit name (UNIT=), so the systemd record of it cannot be checked')" [ -n "$T6" ]
  chk "7a launch record $LF (v7.9-v7.11): run-build v8.5 launcher_sha256 = $ADMIN/run-build.sh (${RB_SHA7:0:16}...), bu=$BU work=$ROOT/work oleanguard=$OLEANGUARD mirrorpath=$MIRRORPATH targets=${TARGETS[*]:-<all default>}, env=clean selftest=0 overrides=none hide=/data sigign=$ENV_SIG0$( ((OLEANGUARD)) && echo ', oleanguard verbose 1'); root-owned 644, one line; its time within 60 s of T in $LOGS/$UNIT.launched" \
    lrec_final
  # 7a log
  cnt() { grep -cE "$1" "$L" || true; }
  X=$(grep -o 'LAKE_EXIT=[0-9]*' "$L" | tail -1 || true); NB=$(cnt '\] Built '); NERR=$(cnt '^(error|✖)|^[^ ]*: error:'); NSOR=$(cnt "declaration uses 'sorry'"); NMAP=$(cnt 'failed to read file')
  echo "log $L: $X, Built lines $NB, error lines $NERR, sorry $NSOR, failed-to-read $NMAP" | tee -a "$V"
  if [ "${RH_TEST_ABORT_STEP7:-0}" = 1 ]; then echo "TEST KNOB RH_TEST_ABORT_STEP7=1: an unguarded failing command now (expected: FAIL step 7 aborted + ABORTED summary, exit 1)" | tee -a "$V"
    grep -q 'no such line, on purpose' /dev/null | cat; fi
  if (( MIRRORPATH )); then { grep -m1 '^MIRROR cwd=' "$L" || true; } | tee -a "$V"
    chk "7a build ran at the mirror path $MIRROR_DIR (same inode as $W)" grep -q "^MIRROR cwd=$MIRROR_DIR realpath=$MIRROR_DIR .* same_inode_as_work=Y src_writable=n" "$L"; fi
  chk "7a lake exit 0" [ "$X" = LAKE_EXIT=0 ]; chk "7a 0 error lines" [ "$NERR" = 0 ]; chk "7a 0 sorry warnings" [ "$NSOR" = 0 ]; chk "7a 0 map-count failures" [ "$NMAP" = 0 ]
  # v6: the log is appended to by every process of the build (StandardOutput=append), so LAKE_EXIT=0 alone could be
  # forged by a surviving child; systemd's own record of the unit cannot (PID 1's journal entries; _PID=1 is a trusted field)
  unit_result() { python3 -I - "$@" <<'PY'
import json, subprocess, sys
# unit_result UNIT SINCE_EPOCH — v6 (AUDIT §M N4): the build unit's outcome from systemd itself, not from the build-user-writable
# log. Reads PID 1's journal entries (_PID=1 is a trusted field: the build user cannot forge it) for UNIT.service since the
# launch time recorded by step 6. PASS iff exactly one invocation, exactly one "Deactivated successfully" (MESSAGE_ID
# 7ad2d189..., SD_MESSAGE_UNIT_SUCCESS), no "Failed with result" (d9b373ed..., SD_MESSAGE_UNIT_FAILURE_RESULT), no "Main process
# exited" with a failure (98e32220..., SD_MESSAGE_UNIT_PROCESS_EXIT), no "Stopping" (de5b426a..., a stop job: a unit stopped by
# the watchdog or by hand also ends with "Deactivated successfully"), and the unit not active. If the unit is still loaded
# (a failed transient unit stays loaded; a successful one is garbage-collected), systemctl's Result/ExecMainCode/ExecMainStatus/
# InvocationID must also say success / exited (1) / 0 / the same invocation. (For a not-loaded unit systemctl shows Result=success
# by default, so systemctl alone would be a vacuous pass.)
# v7 (AUDIT §N N11): CAPTURE (optional 3rd argument, checked root-owned by the caller) = the watchdog v5's periodic copy of the
# same PID-1 entries ($LOGS/$UNIT.pid1.json, root-owned, JSON lines); entries are merged by __CURSOR with the live journal,
# so a rotation/vacuum during a long build does not lose them. Only entries with _PID=1 and UNIT=<unit> and a realtime
# timestamp >= SINCE are used, from either source.
unit, since = sys.argv[1] + ".service", sys.argv[2]; cap = sys.argv[3] if len(sys.argv) > 3 else ""
SUCC, FAIL, EXIT = "7ad2d189f7e94e70a38c781354912448", "d9b373ed55a64feb8242e02dbe79a49c", "98e322203f7a4ed290d09fe03c09fe15"
STOP = "de5b426a63be47a7b6ac3eaac82e2f6f"   # SD_MESSAGE_UNIT_STOPPING: a stop job (watchdog floor stop, systemctl stop) ends in "success" too
j = subprocess.run(["journalctl", "-q", "--no-pager", "-o", "json", "_PID=1", "UNIT=" + unit, "--since", "@" + since],
                   capture_output=True, text=True)
live = [json.loads(l) for l in j.stdout.splitlines() if l.strip()]
capd = []
if cap:
    for l in open(cap, encoding="utf-8"):
        try: capd.append(json.loads(l))
        except ValueError: pass
seen, ents = set(), []
for e in live + capd:
    c = e.get("__CURSOR")
    if not c or c in seen or e.get("_PID") != "1" or e.get("UNIT") != unit or int(e.get("__REALTIME_TIMESTAMP", "0")) < int(since) * 10**6: continue
    seen.add(c); ents.append(e)
ents.sort(key=lambda e: int(e.get("__REALTIME_TIMESTAMP", "0")))
print("  PID-1 entries: live journal %d, watchdog capture %d (%s), merged %d" % (len(live), len(capd), cap or "none", len(ents)))
inv = sorted(set(e.get("INVOCATION_ID", "") for e in ents))
n = lambda mid: sum(1 for e in ents if e.get("MESSAGE_ID") == mid)
for e in ents: print("  journal (PID 1): %s" % e.get("MESSAGE", ""))
sh = dict(l.split("=", 1) for l in subprocess.run(["systemctl", "show", "-p", "LoadState,ActiveState,Result,ExecMainCode,ExecMainStatus,InvocationID", unit],
          capture_output=True, text=True).stdout.splitlines() if "=" in l)
print("  systemctl show: " + " ".join("%s=%s" % kv for kv in sorted(sh.items())))
ok = j.returncode == 0 and len(inv) == 1 and inv[0] != "" and n(SUCC) == 1 and n(FAIL) == 0 and n(EXIT) == 0 and n(STOP) == 0 and sh.get("ActiveState") not in ("active", "activating", "deactivating", "reloading")
if sh.get("LoadState") == "loaded":
    ok = ok and sh.get("Result") == "success" and sh.get("ExecMainCode") == "1" and sh.get("ExecMainStatus") == "0" and sh.get("InvocationID") == inv[0]
print("unit %s since @%s: journalctl rc %d, invocations %d, success messages %d, failure-result messages %d, process-exit messages %d, stopping messages %d, LoadState %s -> %s"
      % (unit, since, j.returncode, len(inv), n(SUCC), n(FAIL), n(EXIT), n(STOP), sh.get("LoadState"), "OK" if ok else "NOT OK"))
sys.exit(0 if ok else 1)
PY
  }
  # v7.11: T6 = launched_t (above; empty if the record is missing/malformed: FAIL here too, no set -e abort)
  JCAP=$LOGS/$UNIT.pid1.json; [ -f "$JCAP" ] && [ ! -L "$JCAP" ] && [ "$(stat -c %u "$JCAP")" = 0 ] || JCAP=
  ur=0; URES=$( [ -n "$T6" ] && unit_result "$UNIT" "$T6" $JCAP ) || ur=$?
  echo "${URES:-no usable launch time record $LOGS/$UNIT.launched (missing or malformed; the launcher run-build v8.5 writes it at launch): the systemd record of $UNIT is not checked}" | tee -a "$V"
  chk "7a systemd: build unit $UNIT ran once since its launch and ended successfully (no failure result, no stop job)" [ "$ur" = 0 -a -n "$T6" ]
  # v7.11: --prior-unit (resume / smoke unit on the same tree). Each prior unit P_i (launch order) must have v8.5 launch
  # records as above, ONE invocation since its launch that has ENDED (any result: a floor stop, timeout or failure is what
  # a resume follows) before the next unit's launch (all of P_i's PID-1 journal entries before T_(i+1) + 2 s), and its
  # log 0 sorry warnings and 0 map-count failures. Errors in a prior log are listed (INFO: an interrupted module is rebuilt
  # by a later unit, whose log must then be clean). Then: every file under .lake/build/lib/lean is newer than the first
  # unit's launch (files older than that were written by an undeclared earlier build -> FAIL).
  prior_result() { python3 -I - "$@" <<'PY'
import json, subprocess, sys
# prior_result UNIT SINCE BEFORE [CAPTURE] (v7.11): PID-1 journal entries (+ watchdog capture) of UNIT.service since SINCE:
# OK iff exactly one invocation, a terminal message ("Deactivated successfully" 7ad2d189... or "Failed with result"
# d9b373ed...), the unit not active now, and every entry before BEFORE + 2 s (BEFORE = the next unit's launch time T)
unit, since, before = sys.argv[1] + ".service", int(sys.argv[2]), int(sys.argv[3]); cap = sys.argv[4] if len(sys.argv) > 4 else ""
SUCC, FAIL = "7ad2d189f7e94e70a38c781354912448", "d9b373ed55a64feb8242e02dbe79a49c"
j = subprocess.run(["journalctl", "-q", "--no-pager", "-o", "json", "_PID=1", "UNIT=" + unit, "--since", "@%d" % since], capture_output=True, text=True)
ents, seen = [], set()
src = [l for l in j.stdout.splitlines() if l.strip()]
if cap: src += [l for l in open(cap, encoding="utf-8") if l.strip()]
for l in src:
    try: e = json.loads(l)
    except ValueError: continue
    c = e.get("__CURSOR")
    if not c or c in seen or e.get("_PID") != "1" or e.get("UNIT") != unit or int(e.get("__REALTIME_TIMESTAMP", "0")) < since * 10**6: continue
    seen.add(c); ents.append(e)
ents.sort(key=lambda e: int(e.get("__REALTIME_TIMESTAMP", "0")))
for e in ents: print("  journal (PID 1): %s" % e.get("MESSAGE", ""))
inv = set(e.get("INVOCATION_ID", "") for e in ents)
term = [e for e in ents if e.get("MESSAGE_ID") in (SUCC, FAIL)]
res = ",".join(sorted(set(e.get("UNIT_RESULT", "success" if e.get("MESSAGE_ID") == SUCC else "?") for e in term))) or "none"
last = max([int(e.get("__REALTIME_TIMESTAMP", "0")) for e in ents] or [0])
act = subprocess.run(["systemctl", "show", "-p", "ActiveState", "--value", unit], capture_output=True, text=True).stdout.strip()
ok = j.returncode == 0 and len(inv) == 1 and "" not in inv and len(term) >= 1 and act not in ("active", "activating", "deactivating", "reloading") and 0 < last < (before + 2) * 10**6
print("prior unit %s since @%d: journalctl rc %d, entries %d, invocations %d, terminal messages %d (result %s), last entry @%.0f, next launch T @%d, ActiveState %s -> %s"
      % (unit, since, j.returncode, len(ents), len(inv), len(term), res, last / 1e6, before, act or "?", "OK" if ok else "NOT OK"))
sys.exit(0 if ok else 1)
PY
  }
  TCH=()
  if (( ${#PRIOR[@]} )); then
    CHAIN=("${PRIOR[@]}" "$UNIT"); TCH=()
    for u in "${CHAIN[@]}"; do TCH+=("$(launched_t "$u")"); done
    for i in "${!PRIOR[@]}"; do P=${PRIOR[$i]}; TP=${TCH[$i]}; TN=${TCH[$((i+1))]}
      [ "$P" != "$UNIT" ] || { bad "7a prior unit $P: is the build unit UNIT itself"; continue; }
      { cat "$LOGS/$P.launch" 2>/dev/null || echo "($LOGS/$P.launch: missing)"; } | cut -c1-500 | tee -a "$V"
      chk "7a prior unit $P (v7.11): launch time record $LOGS/$P.launched (root 644, one line UNIT=$P T=<epoch>)" [ -n "$TP" ]
      chk "7a prior unit $P (v7.11): launch record $LOGS/$P.launch = run-build v8.5, same launcher sha256 / bu / work / oleanguard / mirrorpath, env=clean selftest=0 overrides=none hide=/data sigign=$ENV_SIG0, time within 60 s of its T" lrec_ok "$P" "$TP"
      PCAP=$LOGS/$P.pid1.json; [ -f "$PCAP" ] && [ ! -L "$PCAP" ] && [ "$(stat -c %u "$PCAP")" = 0 ] || PCAP=
      pr=0; PRES=$( [ -n "$TP" ] && [ -n "$TN" ] && (( TP < TN )) && prior_result "$P" "$TP" "$TN" $PCAP ) || pr=$?
      echo "${PRES:-prior unit $P: launch times missing or out of order (T $TP, next unit T $TN): not checked}" | tee -a "$V"
      chk "7a prior unit $P (v7.11): systemd: one invocation since its launch, ended (any result) before the next unit (${CHAIN[$((i+1))]}) was launched" [ "$pr" = 0 ]
      PL=$LOGS/$P.log; pn() { { grep -cE "$1" "$PL" 2>/dev/null || true; } | head -1; }
      if [ -f "$PL" ] && [ ! -L "$PL" ]; then PX=$(grep -o 'LAKE_EXIT=[0-9]*' "$PL" | tail -1 || true); PE=$(pn '^(error|✖)|^[^ ]*: error:'); PS=$(pn "declaration uses 'sorry'"); PM=$(pn 'failed to read file')
      else PX=nolog; PE=nolog; PS=nolog; PM=nolog; fi
      echo "INFO 7a prior unit $P log $PL: ${PX:-no LAKE_EXIT line (interrupted)}, Built lines $(pn '\] Built '), error lines $PE (an interrupted module is rebuilt by a later unit)" | tee -a "$V"
      chk "7a prior unit $P (v7.11): its log has 0 \"declaration uses 'sorry'\" ($PS) and 0 \"failed to read file\" ($PM)" [ "$PS" = 0 -a "$PM" = 0 ]
    done
    T1=${TCH[0]}; FIRST=${PRIOR[0]}
  else T1=$T6; FIRST=$UNIT; fi
  BLL=$W/.lake/build/lib/lean; NOLD=unknown
  if [ -n "$T1" ] && [ -d "$BLL" ]; then
    NOLD=$(find "$BLL" -type f ! -newermt "@$T1" | wc -l)
    # per-unit window counts (INFO): files with mtime in [T_i, T_(i+1))
    WIN=$(find "$BLL" -type f -printf '%T@\n' | awk -v ts="${TCH[*]:-$T6}" -v us="${PRIOR[*]:+${PRIOR[*]} }$UNIT" 'BEGIN { n = split(ts, t, " "); split(us, u, " ") }
      { m = $1 + 0; k = 0; for (i = 1; i <= n; i++) if (m > t[i]) k = i; c[k]++ }
      END { s = "before " u[1] ": " (c[0] + 0); for (i = 1; i <= n; i++) s = s "; " u[i] ": " (c[i] + 0); print s }')
    echo "7a files under $BLL by launch window (mtime): $WIN" | tee -a "$V"
  fi
  chk "7a build provenance (v7.11): every file under $BLL is newer than the launch of the first build unit ($FIRST, T ${T1:-missing}): files written before it: $NOLD$( [ "$NOLD" = 0 ] || echo ' — an earlier build wrote into this tree: declare every earlier unit with --prior-unit NAME in launch order (GO checklist v13 resume procedure), or rebuild from an empty .lake/build')" [ "$NOLD" = 0 ]
  # 7b/7c inputs unchanged
  hash_deps > "$LOGS/deps-olean-sha256-post.txt"; chk "7b dependency oleans unchanged" cmp -s "$LOGS/deps-olean-sha256-pre.txt" "$LOGS/deps-olean-sha256-post.txt"
  (cd "$W" && find src lakefile.toml lake-manifest.json lean-toolchain -type f -print0 | xargs -0 -P "$NCPU" -n 2000 sha256sum | LC_ALL=C sort -k2 | sed 's#  #  ./#') > "$VER/work-src.txt"
  chk "7c sources+config identical to pristine" cmp -s "$VER/work-src.txt" "$LOGS/src-file-sha256.txt"
  # 7d olean manifest (v5: regular files only, and no symlink anywhere in the build-user-owned .lake/build)
  B=$W/.lake/build/lib/lean
  NSL=$(find "$W/.lake/build" -type l | wc -l); chk "7d no symlinks in $W/.lake/build ($NSL)" [ "$NSL" = 0 ]
  NO=$(find "$B" -type f -name '*.olean' | wc -l); NT=$(find "$B" -type f -name '*.trace' | wc -l)
  (cd "$W/.lake/build" && find lib -type f -name '*.olean' -print0 | LC_ALL=C sort -z | xargs -0 -r -P "$NCPU" -n 500 sha256sum | LC_ALL=C sort -k2) > "$LOGS/built-olean-sha256.txt"
  echo "built .olean $NO, .trace $NT, manifest sha256 $(sha256sum < "$LOGS/built-olean-sha256.txt" | cut -c1-64)" | tee -a "$V"
  chk "7d olean count == trace count" [ "$NO" = "$NT" ]
  # v6: the module set comes from the pristine source manifest (its sha256 is pinned), not from the build output.
  # modset lists .lake/build/lib/lean as root (directory entries only, no symlink followed, no file read)
  FULL=0; (( ! SMALL )) && [ ${#TARGETS[@]} -eq 0 ] && FULL=1
  chk "7d source manifest $LOGS/src-file-sha256.txt = pinned sha256 $SRC_MANIFEST_SHA" bash -c "echo '$SRC_MANIFEST_SHA  $LOGS/src-file-sha256.txt' | sha256sum -c --quiet --strict"
  modset() { python3 -I - "$@" <<'PY'
import os, re, sys
# modset MANIFEST BUILD_LIB_DIR FULL(0|1) OUT_ALL OUT_CHECK — v6 (AUDIT §M N1). The module set comes from the pristine source
# manifest (src-file-sha256.txt, its sha256 pinned), not from the build output. Every file and dir under the build-user-written
# BUILD_LIB_DIR must belong to a source module (path stem = source path without .lean), so nothing there can shadow a Mathlib/
# Lean/Std/... module on the step-7 search path. FULL=1: the traced set must equal the source set. Writes OUT_ALL (all source
# modules, dotted) and OUT_CHECK (modules to check in 7f: FULL -> all source modules; else the traced ones). Exit 0 iff clean.
# v7 (AUDIT §N N9): a source module's files may have exactly the extensions .olean .ilean .trace .olean.hash .ilean.hash
# (what Lake/Lean v4.33.1 write for a non-`module` file; measured: interim tree, t12). Only these file extensions are
# permitted in the build tree; anything else is "disallowed" and fails, e.g. any other X.olean.<ext>, .ir, a stale Lean temp
# file X.olean.tmp.<pid> of an interrupted build (re-run step 6: launcher v8 removes those of dead writers, logged), or any
# other name.
man, blib, full, out_all, out_chk = sys.argv[1], sys.argv[2], sys.argv[3] == "1", sys.argv[4], sys.argv[5]
src = set(); bad_src = []
for l in open(man, encoding="utf-8", errors="strict"):
    m = re.match(r"^[0-9a-f]{64}  \./src/(.+)\.lean$", l.rstrip("\n"))
    if m:
        p = m.group(1)
        if "." in os.path.basename(p) or " " in p or p.startswith("/") or "//" in p or ".." in p.split("/"): bad_src.append(p)
        src.add(p)
dirs = set()
for p in src:
    d = os.path.dirname(p)
    while d: dirs.add(d); d = os.path.dirname(d)
foreign_f, foreign_d, odd, traced, olean, nfiles = [], [], [], set(), set(), 0
for d, ds, fs in os.walk(blib):            # does not follow symlinks (7d fails on any symlink anyway)
    rd = os.path.relpath(d, blib)
    rd = "" if rd == "." else rd
    if rd and rd not in dirs: foreign_d.append(rd)
    for f in fs + [x for x in ds if os.path.islink(os.path.join(d, x))]:
        nfiles += 1; stem = os.path.join(rd, f.split(".", 1)[0]); ext = f[len(f.split(".", 1)[0]):]
        if stem not in src: foreign_f.append(os.path.join(rd, f)); continue
        if ext == ".trace": traced.add(stem)
        elif ext == ".olean": olean.add(stem)
        elif ext not in (".ilean", ".olean.hash", ".ilean.hash") or not os.path.isfile(os.path.join(d, f)) or os.path.islink(os.path.join(d, f)): odd.append(os.path.join(rd, f))
dot = lambda p: p.replace("/", ".")
missing = sorted(src - traced) if full else []
print("source modules %d (manifest); build dir: %d files, %d traced, %d .olean; foreign files %d, foreign dirs %d; .olean without .trace %d, .trace without .olean %d; %s; disallowed files (not .olean/.ilean/.trace/.olean.hash/.ilean.hash) %d%s"
      % (len(src), nfiles, len(traced), len(olean), len(foreign_f), len(foreign_d), len(olean - traced), len(traced - olean),
         ("full build: source modules not built %d" % len(missing)) if full else "subset build (--small/--target)", len(odd),
         "".join("\n  foreign: " + x for x in (sorted(foreign_d)[:5] + sorted(foreign_f)[:10])) +
         "".join("\n  not built: " + x for x in missing[:10]) + "".join("\n  odd source name: " + x for x in bad_src[:5]) +
         "".join("\n  disallowed: " + x for x in sorted(odd)[:10])))
open(out_all, "w").write("".join(dot(p) + "\n" for p in sorted(src)))
open(out_chk, "w").write("".join(dot(p) + "\n" for p in sorted(src if full else traced)))
ok = src and not bad_src and not foreign_f and not foreign_d and not odd and olean == traced and traced and (not full or traced == src)
sys.exit(0 if ok else 1)
PY
  }
  # v7 self-test on synthetic root-owned dirs (modset only lists names): the clean set of a module passes; each
  # single extra file next to it (.olean.extra, .ilean.extra, .olean.tmp.<pid>, .ir, .weird) must fail as "disallowed 1"
  MS=$VER/modself; install -d -o root -g root -m 755 "$MS"; printf '%064d  ./src/Dir/A.lean\n' 0 > "$MS/manifest.txt"; mso=""; msok=1
  for c in clean olean.extra ilean.extra olean.tmp.12345 ir weird; do install -d -o root -g root -m 755 "$MS/$c/Dir"
    for e in olean ilean trace olean.hash ilean.hash; do : > "$MS/$c/Dir/A.$e"; done; [ $c = clean ] || : > "$MS/$c/Dir/A.$c"
    r=0; o=$(modset "$MS/manifest.txt" "$MS/$c" 0 "$MS/$c.all" "$MS/$c.chk") || r=$?; mso+="$c:rc=$r "
    if [ $c = clean ]; then [ $r = 0 ] && [[ $o == *"disallowed files (not .olean/.ilean/.trace/.olean.hash/.ilean.hash) 0"* ]] || msok=0
    else [ $r = 1 ] && [[ $o == *"disallowed files (not .olean/.ilean/.trace/.olean.hash/.ilean.hash) 1"*"disallowed: Dir/A.$c"* ]] || msok=0; fi; done
  echo "7d modset self-test: $mso" | tee -a "$V"
  chk "7d modset self-test: clean module set passes; an extra .olean.<ext> / .ilean.<ext> / .olean.tmp.<pid> / .ir / other file each FAILS" [ "$msok" = 1 ]
  ms=0; MSR=$(modset "$LOGS/src-file-sha256.txt" "$B" "$FULL" "$VER/source-modules.txt" "$VER/modules.txt") || ms=$?
  echo "$MSR" | tee -a "$V"
  if (( FULL )); then chk "7d module set: .lake/build holds only source modules' files with allowed extensions, .olean set == .trace set == all $N_LEAN source modules" [ "$ms" = 0 ]
  else chk "7d module set: .lake/build holds only source modules' files with allowed extensions (nothing can shadow a dependency module; no unexpected file beside a module), .olean set == .trace set" [ "$ms" = 0 ]; fi
  # LEAN_PATH: every package (from the manifest), then the project build, then the toolchain (implicit, appended by Lean).
  # v6 (N1): dependencies FIRST. Lean resolves a module by the first search-path entry that has its root package dir (or
  # file), so a file placed at .lake/build/lib/lean/Mathlib/... can no longer shadow Mathlib; Lean/Std/Init/Lake (toolchain, last)
  # are protected by the modset check above (no foreign dir/file in the build dir)
  DEPS=$(awk -v w="$W" '{printf "%s/.lake/packages/%s/.lake/build/lib/lean:", w, $1}' "$LOGS/manifest-revs.txt"); DEPS=${DEPS%:}
  LP_ARCH=$DEPS:$B; LP_PRIS=$DEPS
  # v7.14: 7f's per-module leanchecker runs with the project build FIRST (LP_LC). leanchecker's main maps
  # every .olean of the search path to a module name, trying the roots in order (realPath per try, LeanChecker.lean l.89-95,
  # Lean/Util/Path.lean l.147-168); with the project last that is 42.6 M readlink per process. Lean resolves a
  # module name to the first root that has its root component (dir or file); if no top-level name of $B occurs in any other
  # root (packages, toolchain) and no root contains another, every name resolves to the same file in both orders. Else FAIL
  # and keep the v7.13 order. Top-level name = entry name up to its first '.' (conservative: more collisions, not fewer).
  # v7.15: find -H (a symlinked start dir is followed, as Lean's isDir does) with its exit status checked;
  # every existing root and $B must be no symlink and canonical (realpath -e = the path), so textual nesting = real nesting
  lp_top() { local o; o=$(find -H "$1" -mindepth 1 -maxdepth 1 -printf '%f\n') || return 1; [ -z "$o" ] || printf '%s\n' "$o" | sed 's/\..*$//' | LC_ALL=C sort -u; }
  lp_canon() { [ ! -L "$1" ] && [ "$(realpath -e -- "$1" 2>/dev/null)" = "$1" ]; }
  lp_lc_ok() { local r q c n=0 tb tr; [ -d "$B" ] || { echo "7f LEAN_PATH: $B is not a directory"; return 1; }
    lp_canon "$B" || { echo "7f LEAN_PATH: $B is a symlink or not canonical (realpath $(realpath -e -- "$B" 2>&1))"; return 1; }
    tb=$(lp_top "$B") || { echo "7f LEAN_PATH: find -H $B failed"; return 1; }
    [ -n "$tb" ] && [[ $'\n'$tb$'\n' == *$'\nStatements\n'* ]] || { echo "7f LEAN_PATH: top-level names of $B do not include Statements"; return 1; }
    if (( ! SMALL )) && [ ${#TARGETS[@]} -eq 0 ]; then [[ $'\n'$tb$'\n' == *$'\nMain\n'* ]] || { echo "7f LEAN_PATH: top-level names of $B do not include Main"; return 1; }; fi
    for r in ${DEPS//:/ } "$TC/lib/lean"; do [ -e "$r" ] || [ -L "$r" ] || continue
      lp_canon "$r" || { echo "7f LEAN_PATH: root $r is a symlink or not canonical"; return 1; }; [ -d "$r" ] || { echo "7f LEAN_PATH: root $r is not a directory"; return 1; }
      for q in "$B" ${DEPS//:/ } "$TC/lib/lean"; do [ "$q" = "$r" ] && continue; case "$q/" in "$r/"*) echo "7f LEAN_PATH: root $q is inside $r"; return 1;; esac; done
      case "$r/" in "$B/"*) echo "7f LEAN_PATH: root $r is inside $B"; return 1;; esac
      tr=$(lp_top "$r") || { echo "7f LEAN_PATH: find -H $r failed"; return 1; }
      c=$(LC_ALL=C comm -12 <(printf '%s\n' "$tb") <(printf '%s\n' "$tr") | sed '/^$/d' | tr '\n' ' '); [ -z "$c" ] || { echo "7f LEAN_PATH: $B and $r share top-level names: $c"; return 1; }; n=$((n+1)); done
    echo "7f LEAN_PATH: top-level names of $B ($(printf '%s\n' "$tb" | tr '\n' ' ')) occur in none of the other $n roots; no root inside another; all roots canonical"; }
  # v7.15: $B's top-level listing (name + type), recorded now and compared right before the 7f tiers
  lp_list() { find -H "$B" -mindepth 1 -maxdepth 1 -printf '%f %y\n' | LC_ALL=C sort | sha256sum | cut -c1-64; }
  LPL0=$(lp_list) || LPL0=find-failed
  LPO=0; LPM=$(lp_lc_ok) || LPO=$?; echo "$LPM" | tee -a "$V"
  if [ "$LPO" = 0 ]; then LP_LC=$B:$DEPS; else LP_LC=$LP_ARCH; fi
  chk "7f LEAN_PATH (v7.14): project build first is equivalent to packages first (disjoint top-level names, roots not nested); 7f uses ${LP_LC%%:*} first" [ "$LPO" = 0 ]
  if (( OLEANGUARD )); then   # processes without --setup: size cutoff over every artifact on the search path
    OGMIN=$(python3 -I "$ADMIN/oleanguard/oleanguard-cutoff.py" $((OGMAX - 2100)) "$B" ${DEPS//:/ } "$TC/lib/lean" 2>"$VER/oleanguard-cutoff.txt")
    echo "oleanguard for step 7: OLEANGUARD_MIN_BYTES=$OGMIN ($(cat "$VER/oleanguard-cutoff.txt"))" | tee -a "$V"
    SBX_ENV=(-E LD_PRELOAD="$ADMIN/oleanguard/oleanguard.so" -E OLEANGUARD_MAX_MAPS=$OGMAX -E OLEANGUARD_MIN_BYTES="$OGMIN" -E OLEANGUARD_VERBOSE=1)
  fi
  # v7.4 export pass B (7k cone): oleanguard ALWAYS preloaded, with a smaller mmap budget than pass A (whose setting is the
  # one above, or no shim without --oleanguard): at most min(OGB_BUDGET_MAX, artifacts/2) artifact files stay mmapped
  OGN=$(python3 -I "$ADMIN/oleanguard/oleanguard-cutoff.py" 0 "$B" ${DEPS//:/ } "$TC/lib/lean" 2>&1 >/dev/null | sed -nE 's/^files ([0-9]+) .*/\1/p')
  [[ $OGN =~ ^[0-9]+$ ]] || die "oleanguard-cutoff.py: no artifact count"
  OGB=$(( OGN / 2 < OGB_BUDGET_MAX ? OGN / 2 : OGB_BUDGET_MAX ))
  OGMIN_B=$(python3 -I "$ADMIN/oleanguard/oleanguard-cutoff.py" "$OGB" "$B" ${DEPS//:/ } "$TC/lib/lean" 2>"$VER/oleanguard-cutoff-B.txt")
  echo "oleanguard for export pass B (7k cone): OLEANGUARD_MIN_BYTES=$OGMIN_B ($(cat "$VER/oleanguard-cutoff-B.txt"))" | tee -a "$V"
  SBX_ENV_B=(-E LD_PRELOAD="$ADMIN/oleanguard/oleanguard.so" -E OLEANGUARD_MAX_MAPS=$OGMAX -E OLEANGUARD_MIN_BYTES="$OGMIN_B" -E OLEANGUARD_VERBOSE=1)
  # run NAME LEAN_PATH CMD...: sandboxed, network off, cwd = fresh $VER/sb/NAME (read-write; plus $RUN_RW if set). stderr
  # is captured separately and re-emitted on stderr AFTER the command has finished, minus the oleanguard statistics lines,
  # which go to $VER/og-stats.txt: with OLEANGUARD_VERBOSE=1 the shim prints them at process exit, and merged into stdout
  # they can split a line of buffered stdout (seen in a test run, 7e)
  run() { local n=$1 lp=$2 rc=0 d=$VER/sb/$1; shift 2; [ -e "$d" ] && die "run $n: $d exists"; install -d -o "$BU" -g "$BU" -m 755 "$d"
    SBX_CWD=$d SBX_LEAN_PATH=$lp SBX_MEM=${SBX_MEM:-$SBX7_MEM} sbx "$n" 0 "$d ${RUN_RW:-}" "$ROOT/work $ADMIN $ELAN_HOME" "$@" 2> "$VER/.stderr.$n" || rc=$?
    grep -v '^oleanguard: pid' "$VER/.stderr.$n" >&2 || true; grep '^oleanguard: pid' "$VER/.stderr.$n" | sed "s/^/$n: /" >> "$VER/og-stats.txt" || true
    rm -f "$VER/.stderr.$n"; return $rc; }
  # 7e statement closure
  ROOTMOD=Main; SC=StmtCheckM; (( SMALL )) && { ROOTMOD=Statements; SC=StmtCheckS; }
  [ ${#TARGETS[@]} -gt 0 ] && [[ " ${TARGETS[*]} " != *" Main "* ]] && { ROOTMOD=Statements; SC=StmtCheckS; }
  ea=0; run stmtA "$LP_PRIS" /usr/bin/time -f 'wall %e s maxrss %M kB' lean "$ADMIN/lean/StmtCheckA.lean" > "$VER/stmtA.out" 2>&1 || ea=$?
  ex=0; run stmtX "$LP_ARCH" /usr/bin/time -f 'wall %e s maxrss %M kB' lean "$ADMIN/lean/$SC.lean" > "$VER/stmtX.out" 2>&1 || ex=$?
  echo "StmtCheckA exit $ea ($(tail -1 "$VER/stmtA.out")); $SC exit $ex ($(tail -1 "$VER/stmtX.out"))" | tee -a "$V"
  if [ "${RH_TEST_EMPTY_CLOSURE:-0}" = 1 ]; then : > "$VER/stmtX.out"; echo "TEST KNOB RH_TEST_EMPTY_CLOSURE=1: $SC output emptied (expected: 7e FAILs, the run still reaches its summary)" | tee -a "$V"; fi
  # v7.8: no STMT-CLOSURE line must not abort step 7 (the 7e checks below FAIL on an empty closure)
  norm() { { grep '^STMT-CLOSURE ' "$1" || true; } | sed -E 's/mod=«?<current file>»?/mod=Statements/' | LC_ALL=C sort; }
  norm "$VER/stmtA.out" > "$VER/closA.txt"; norm "$VER/stmtX.out" > "$VER/closX.txt"
  echo "closure sizes: pristine $(wc -l < "$VER/closA.txt"), archive $(wc -l < "$VER/closX.txt"); diff lines $(diff "$VER/closA.txt" "$VER/closX.txt" | grep -c '^[<>]' || true)" | tee -a "$V"
  chk "7e StmtCheck runs exit 0" [ "$ea" = 0 -a "$ex" = 0 ]
  chk "7e statement closure identical (archive vs Mathlib-only)" bash -c "[ -s '$VER/closA.txt' ] && cmp -s '$VER/closA.txt' '$VER/closX.txt'"
  { grep ' kind=AXIOM ' "$VER/closX.txt" || true; } | awk '{print $2}' | tr '\n' ' ' | sed 's/^/axiom constants in the statement closure: /' | tee -a "$V"; echo | tee -a "$V"
  chk "7e statement closure has no axioms besides propext, Classical.choice, Quot.sound" bash -c "! grep ' kind=AXIOM ' '$VER/closX.txt' | awk '{print \$2}' | grep -vxE 'propext|Classical\.choice|Quot\.sound'"
  if [ "$SC" = StmtCheckM ]; then
    chk "7e 5 x TYPE-OK" [ "$(grep -c 'TYPE-OK' "$VER/stmtX.out" || true)" = 5 ]
    NAX=$(grep -A1 "depends on axioms" "$VER/stmtX.out" | grep -c "depends on axioms: \[propext, Classical.choice, Quot.sound\]" || true)
    { grep "depends on axioms\|does not depend" "$VER/stmtX.out" || true; } | tee -a "$V"
    chk "7e #print axioms = [propext, Classical.choice, Quot.sound] for all 5" [ "$NAX" = 5 ]
  fi
  # 7f leanchecker, one process per module (v5: exit status from bash, not from GNU time's %x). v6:
  # tiers by import-closure size, OOM victims retried once serially with more memory; module names passed with xargs -d '\n'
  cat > "$ADMIN/v/lc.sh" <<'LC'
#!/bin/bash
# lc.sh MODULES JOBS [CHECKER] — one CHECKER (default: leanchecker) process per module, JOBS in parallel. Per module:
#   "MOD <m> <wall_s> <maxrss_kB> pid=<pid> rc=<rc>[ SIGNAL <N>]"
# rc is bash's $? of the /usr/bin/time process: the child's exit code, or 128+N if the child (time passes this on) or time
# itself was killed by signal N. GNU time's %x is NOT used: after a signal death it is 0 (AUDIT.md §K F1). SIGNAL N is
# added when time reports "Command terminated by signal N". pid = the checker's own pid (the shell that execs it), matched by
# step 7 against the kernel's OOM-kill messages. Last lines: xargs' exit code and this unit's cgroup memory.events
# (oom_kill counts OOM kills of any process in the unit). The lc units run with OOMPolicy=continue, so an OOM kill hits
# only that process (rc=137 SIGNAL 9) and is counted here; with systemd's default OOMPolicy=stop the whole unit would be
# stopped (also a FAIL: modules missing, no XARGS/CGROUP lines; measured in test t9).
# v6: names are passed one per line as arguments (xargs -d '\n' -n 1: no quote processing; two archive module names
# contain "'", which made v5's xargs stop with "unmatched single quote"); "lc.sh --one M" is the per-module worker.
# v7/v7.1: a module that has any file X.olean.<ext> other than X.olean.hash beside its X.olean in any LEAN_PATH dir is
# REFUSED without running the checker ("MOD m - - pid=- rc=97" + "  OUT m: REFUSED ..."): only the expected files may be
# present. Step 7d's allowlist already fails such a tree; this is the second guard.
# v7.15 (route short): LC_TCBIN = toolchain bin dir inside the unit, put first in PATH (leanchecker's findSysroot runs
# `lean --print-prefix`); LC_MAP="short=real;..." is verified once per unit before any module runs (else exit 98)
[ -n "${LC_TCBIN:-}" ] && export PATH=$LC_TCBIN:$PATH
if [ "$1" = --one ]; then
  m=$2; t=/tmp/lc.$BASHPID; IFS=: read -ra lp <<< "${LEAN_PATH:-}"
  for d in "${lp[@]}"; do [ -n "$d" ] || continue; q=$d/${m//.//}.olean; for f in "$q".*; do [ "$f" = "$q.hash" ] && continue
    if [ -e "$f" ] || [ -L "$f" ]; then echo "MOD $m - - pid=- rc=97"; echo "  OUT $m: REFUSED: unexpected file $f beside the module's .olean"; exit 0; fi; done; done
  /usr/bin/time -o $t.t -f "%e %M" /bin/bash -c 'echo $$ > "$0.pid"; exec "$LC_BIN" "$1"' "$t" "$m" > $t.out 2> $t.err; rc=$?
  s=$(sed -n "s/^Command terminated by signal \([0-9]*\).*/\1/p" $t.t 2>/dev/null | head -1); o=$(tail -1 $t.t 2>/dev/null); p=$(cat $t.pid 2>/dev/null)
  echo "MOD $m ${o:-? ?} pid=${p:-?} rc=$rc${s:+ SIGNAL $s}"; grep "^oleanguard: pid" $t.err | sed "s/^/  OG $m: /"
  if [ "$rc" != 0 ] || [ -n "$s" ]; then { cat $t.out; grep -v "^oleanguard: pid" $t.err; } | sed "s/^/  OUT $m: /" | head -20; fi
  rm -f $t.out $t.err $t.t $t.pid; exit 0
fi
export LC_BIN=${3:-${LC_TCBIN:+$LC_TCBIN/}leanchecker}
if [ -n "${LC_MAP:-}" ]; then IFS=';' read -ra mp <<< "$LC_MAP"; n=0
  for e in "${mp[@]}"; do a=${e%%=*}; b=${e#*=}
    if [ -L "$a" ] || [ -L "$b" ]; then echo "LCMAP FAIL $a=$b: symlink"; exit 98; fi
    if [ -e "$b" ] && [ "$(realpath -e -- "$b" 2>/dev/null)" != "$b" ]; then echo "LCMAP FAIL $a=$b: non-canonical source"; exit 98; fi
    if [ -d "$b" ]; then [ -d "$a" ] && [ "$(stat -c '%d %i' -- "$a")" = "$(stat -c '%d %i' -- "$b")" ] || { echo "LCMAP FAIL $a=$b: not the same directory"; exit 98; }
    else [ ! -e "$a" ] || { echo "LCMAP FAIL $a exists but source $b does not"; exit 98; }; fi; n=$((n+1)); done
  pp=$(lean --print-prefix 2>/dev/null) || true; [ "$pp" = /mnt/t ] || { echo "LCMAP FAIL sysroot: lean --print-prefix = $pp (want /mnt/t)"; exit 98; }
  case $LC_BIN in /mnt/t/bin/leanchecker) ;; *) echo "LCMAP FAIL checker $LC_BIN (want /mnt/t/bin/leanchecker)"; exit 98;; esac
  echo "LCMAP ok $n mounts, sysroot /mnt/t"; fi
xargs -d '\n' -a "$1" -P "$2" -n 1 "$0" --one
x=$?; echo "XARGS rc=$x"
cg=$(sed -n 's/^0:://p' /proc/self/cgroup); echo "CGROUP $cg memory.events: $(tr '\n' ' ' < "/sys/fs/cgroup$cg/memory.events" 2>&1)"
LC
  cat > "$ADMIN/v/fake-leanchecker" <<'FK'
#!/bin/bash
# fake leanchecker for the 7f self-test: Good* accepts; Bad exits 1; Segv and Kill9 die by SIGSEGV / SIGKILL (Kill9 is NOT an
# OOM kill: must not be retried); Oom allocates 768 MiB and then exits 0 (OOM-killed under 512M, passes on the 2G retry);
# OomAlways allocates until the cgroup OOM killer kills it (also on the retry)
ulimit -c 0
case "$1" in
  Good*) echo "fake: ok $1"; exit 0;;
  Bad) echo "fake: (kernel) declaration type mismatch" >&2; exit 1;;
  Segv) kill -SEGV $$;;
  Kill9) kill -KILL $$;;
  Oom) exec python3 -I -c 'b = [b"x" * (64 << 20) for i in range(12)]; print("fake: allocated", len(b) * 64, "MiB")';;
  OomAlways) exec python3 -I -c 'b = []
while True: b.append(b"x" * (64 << 20))';;
esac
exit 2
FK
  chmod 755 "$ADMIN/v/lc.sh" "$ADMIN/v/fake-leanchecker"
  # lc_verdict MODLIST VICTIMS RETRY_OUT|- TIER_OUT...: summary line(s); exit 0 iff all listed modules are accepted (see header)
  lc_verdict() { python3 -I - "$@" <<'PY'
import re, sys
# lc_verdict MODLIST VICTIMS RETRY_OUT(-|file) TIER_OUT... — v6 7f verdict (AUDIT §K F1 + §M N7). First attempt: every listed
# module must appear exactly once over all tier outputs ("MOD m wall rss pid=P rc=N[ SIGNAL s]"); each tier output needs
# "XARGS rc=0" and a CGROUP memory.events line. A module is accepted on the first attempt iff rc=0 and no SIGNAL. A module is an
# OOM victim iff its process died by SIGKILL (rc=137 SIGNAL 9) AND its pid is in VICTIMS (the kernel's "Killed process PID"
# OOM messages for the build user, read by root from the kernel log) — and every tier's memory.events oom_kill must equal the
# number of its identified victims (an OOM kill of anything else is a FAIL). Only OOM victims are retried (RETRY_OUT: one
# serial attempt with more memory, same format); a victim is accepted iff its retry line is rc=0 without SIGNAL. A second
# OOM kill, or any other failure, is final. Exit 0 iff every listed module is accepted and all conditions hold.
mods = [l.rstrip("\n") for l in open(sys.argv[1]) if l.strip()]; victims = set(l.strip() for l in open(sys.argv[2]) if l.strip())
rout = sys.argv[3]; touts = sys.argv[4:]; MOD = re.compile(r"^MOD (\S+) (\S+) (\S+) pid=(\S+) rc=(\d+)( SIGNAL (\d+))?$")
def parse(f):
    st, dup, oom, xr, ok = {}, 0, None, None, True
    for l in open(f, errors="replace").read().splitlines():
        m = MOD.match(l)
        if m:
            dup += m.group(1) in st; st[m.group(1)] = dict(pid=m.group(4), rc=int(m.group(5)), sig=m.group(7), rss=m.group(3))
        m = re.match(r"^CGROUP .*memory\.events: .*\boom_kill (\d+)", l)
        if m: oom = int(m.group(1))
        m = re.match(r"^XARGS rc=(\d+)$", l)
        if m: xr = int(m.group(1))
    return st, dup, oom, xr
first, dup, problems, nvict, tierinfo = {}, 0, [], 0, []
for f in touts:
    st, d, oom, xr = parse(f); dup += d
    for k in st:
        if k in first: dup += 1
    first.update(st)
    v = [k for k, x in st.items() if x["rc"] == 137 and x["sig"] == "9" and x["pid"] in victims]; nvict += len(v)
    rss = sorted(((int(x["rss"]) if x["rss"].isdigit() else -1), k) for k, x in st.items())[-1:] if st else []
    tierinfo.append("%s: %d lines, xargs rc %s, oom_kill %s, OOM victims %d%s" % (f.rsplit("/", 1)[-1], len(st), xr, oom, len(v),
                    (", max maxrss %.1f GB (%s)" % (rss[0][0] / 1e6, rss[0][1])) if rss else ""))
    if xr != 0: problems.append("%s: xargs rc %s" % (f, xr))
    if oom is None or oom != len(v): problems.append("%s: oom_kill %s != identified OOM victims %d" % (f, oom, len(v)))
S = set(mods); extra = [k for k in first if k not in S]
acc1 = [m for m in mods if m in first and first[m]["rc"] == 0 and not first[m]["sig"]]
vict = [m for m in mods if m in first and first[m]["rc"] == 137 and first[m]["sig"] == "9" and first[m]["pid"] in victims]
retry, rdup, room, rxr = ({}, 0, None, None) if rout == "-" else parse(rout)
racc = [m for m in vict if m in retry and retry[m]["rc"] == 0 and not retry[m]["sig"]]
rextra = [k for k in retry if k not in set(vict)]
if vict and rout == "-": problems.append("OOM victims but no retry output")
if rout != "-" and (rxr != 0 or room is None or rdup or rextra): problems.append("retry: xargs rc %s, oom_kill %s, duplicate lines %d, extra modules %d" % (rxr, room, rdup, len(rextra)))
def why(m):
    if m not in first: return m + ":missing"
    x = first[m]; s = "rc=%d%s" % (x["rc"], " SIGNAL " + x["sig"] if x["sig"] else "")
    if m in vict:
        y = retry.get(m); return m + ":" + s + " (OOM) then retry " + ("missing" if y is None else "rc=%d%s" % (y["rc"], " SIGNAL " + y["sig"] if y["sig"] else ""))
    return m + ":" + s
acc = set(acc1) | set(racc); nok = [why(m) for m in mods if m not in acc]
sig = sum(1 for x in first.values() if x["sig"] or x["rc"] >= 128)
print("accepted %d / %d (first attempt %d, after OOM retry %d); first-attempt signal deaths %d, of them OOM victims %d (retried %d, accepted on retry %d); duplicate lines %d; extra modules %d; problems: %s; not accepted: %s"
      % (len(acc), len(mods), len(acc1), len(racc), sig, len(vict), len(retry), len(racc), dup, len(extra), "; ".join(problems) or "-", " ".join(nok[:20]) or "-"))
for t in tierinfo: print("  tier " + t)
sys.exit(0 if mods and len(acc) == len(mods) and not dup and not extra and not problems else 1)
PY
  }
  lc_plan() { python3 -I - "$@" <<'PY'
import os, re, sys, math
# lc_plan ALLMODS CHECKMODS SRCDIR OUTDIR MEM(systemd size, e.g. 150G) FILL JMAX OLEANGUARD — v6 (AUDIT §M N7): 7f schedule. For every module to
# check: c = size of its project-import closure (parsed from the pristine source headers as data; advisory only: it decides
# concurrency, never what is checked). Memory per leanchecker process (GB), from measured values (BUILD.md §14.3/§14.4/§19):
#   est(c) = 2 x (0.6 + 0.02 c/1000)  [anon RSS of an importing process: 0.46 GB at c~0, 0.60 GB at c=9,674; x2 margin for the
#             replay working set]  + 1.1 x og(c) with --oleanguard [bytes the shim moves from file-backed mmap to anonymous
#             memory, model of §14.4: 0 up to 13k, 0.6 GB at 30k, 4.9 at 60k, 16 at 100k, 47 at 175k]
# File-backed pages of mmapped .olean files are shared between the processes and reclaimable, so they are not added up.
# jobs(c) = largest power of 2 <= FILL x MEM_GB / est(c), clamped to 1..JMAX. Modules with the same jobs value form one tier;
# tiers run one after the other, widest (smallest modules) first. Writes OUTDIR/lc-tier-<J>.txt, closure-sizes.txt; prints the plan.
allm, chkm, srcdir, outd = sys.argv[1:5]; fill, jmax, og = float(sys.argv[6]), int(sys.argv[7]), sys.argv[8] == "1"
mm = re.match(r"^([0-9.]+)([KMGT]?)$", sys.argv[5]); mem = float(mm.group(1)) * {"": 1e-9, "K": 2**10 / 1e9, "M": 2**20 / 1e9, "G": 2**30 / 1e9, "T": 2**40 / 1e9}[mm.group(2)]
proj = set(l.strip() for l in open(allm) if l.strip()); mods = [l.strip() for l in open(chkm) if l.strip()]
def toks(t):                                       # tokens of t, skipping (nested) block comments and line comments
    i, n, depth, cur = 0, len(t), 0, []
    while i < n:
        if t.startswith("/-", i): depth += 1; i += 2; continue
        if depth:
            if t.startswith("-/", i): depth -= 1; i += 2
            else: i += 1
            continue
        if t.startswith("--", i):
            j = t.find("\n", i); i = n if j < 0 else j; continue
        if t[i].isspace():
            if cur: yield "".join(cur); cur = []
        else: cur.append(t[i])
        i += 1
    if cur: yield "".join(cur)
def header_imports(m):
    try: t = open(os.path.join(srcdir, m.replace(".", "/") + ".lean"), encoding="utf-8", errors="replace").read(1 << 20)
    except OSError: return []
    out, g = [], toks(t)
    for w in g:
        if w in ("module", "prelude", "public", "meta"): continue
        if w != "import": break
        w = next(g, "")
        if w == "all": w = next(g, "")
        out.append(w.replace("\u00ab", "").replace("\u00bb", ""))
    return [x for x in out if x in proj]
# closure sizes: iterative post-order DFS over the modules reachable from the ones to check; bitsets freed when no longer needed
E, order, seen, st = {}, [], set(), []
for s in mods:
    if s in seen: continue
    seen.add(s); E[s] = header_imports(s); st.append((s, iter(E[s])))
    while st:
        v, it = st[-1]
        for w in it:
            if w not in seen: seen.add(w); E[w] = header_imports(w); st.append((w, iter(E[w]))); break
        else: st.pop(); order.append(v)
ref = {v: 0 for v in order}
for v in order:
    for w in set(E[v]): ref[w] += 1
want, cl, size = set(mods), {}, {}
for i, v in enumerate(order):
    x = 1 << i
    for w in set(E[v]):
        x |= cl[w]; ref[w] -= 1
        if ref[w] == 0: del cl[w]
    if v in want: size[v] = bin(x).count("1") - 1
    if ref[v] > 0: cl[v] = x
OG = [(0, 0.0), (13000, 0.0), (20000, 0.1), (30000, 0.6), (45000, 2.2), (60000, 4.9), (100000, 16.0), (175187, 47.0)]
def og_gb(c):
    for (a, ya), (b, yb) in zip(OG, OG[1:]):
        if c <= b: return ya + (yb - ya) * (c - a) / (b - a)
    (a, ya), (b, yb) = OG[-2], OG[-1]; return yb + (yb - ya) * (c - b) / (b - a)
def est(c): return 2 * (0.6 + 0.02 * c / 1000) + (1.1 * og_gb(c) if og else 0.0)
def jobs(c):
    j = max(1, int(fill * mem / est(c))); j = 1 << (j.bit_length() - 1); return max(1, min(jmax, j))
tiers = {}
for m in mods: tiers.setdefault(jobs(size[m]), []).append(m)
with open(os.path.join(outd, "closure-sizes.txt"), "w") as f:
    for m in sorted(mods, key=lambda m: (-size[m], m)): f.write("%s %d %.1f\n" % (m, size[m], est(size[m])))
print("7f plan: %d modules, memory per tier unit %.0f GB x fill %.2f, max jobs %d, oleanguard %d; closure sizes from the source headers (max %d: %s)"
      % (len(mods), mem, fill, jmax, og, max(size.values()), max(mods, key=lambda m: size[m])))
for j in sorted(tiers, reverse=True):
    ms = sorted(tiers[j]); cmax = max(size[m] for m in ms)
    open(os.path.join(outd, "lc-tier-%d.txt" % j), "w").write("".join(m + "\n" for m in ms))
    print("7f tier J=%d: %d modules, closure %d..%d, est. <= %.1f GB per process, <= %.0f GB per tier" % (j, len(ms), min(size[m] for m in ms), cmax, est(cmax), j * est(cmax)))
PY
  }
  # oom_victims SINCE: pids the kernel OOM-killed (cgroup or global OOM) with the build user's uid since SINCE, from the kernel
  # log (journalctl -k: kernel transport, cannot be written by the build user). If kernel messages are not in the journal,
  # nothing is retried (fail-closed)
  BU_UID=$(id -u "$BU")
  oom_victims() { journalctl -k -q --no-pager -o cat --since "@$1" 2>/dev/null \
    | sed -nE "s/.*(Memory cgroup out of memory|Out of memory): Killed process ([0-9]+) \(.*UID:$BU_UID( .*)?\$/\2/p" | sort -u; }
  # lc_tiers PREFIX LEAN_PATH CHECKER RETRY_MEM SPEC... (SPEC = JOBS:MEM:MODFILE): each tier in its own unit PREFIX<JOBS>
  # (OOMPolicy=continue), one after the other; then the OOM victims (rc=137 SIGNAL 9 and pid in the kernel's OOM messages)
  # serially (1 job) in unit PREFIXr with RETRY_MEM. Outputs $VER/PREFIX*.out, $VER/PREFIX-oom-victims.txt (pids),
  # $VER/PREFIX-retry-modules.txt. Sets LCT_OUTS (tier outputs), LCT_RETRY (retry output or -), LCT_E (max unit exit)
  lc_tiers() { local p=$1 lp=$2 ck=$3 rmem=$4 t0 s j m f e; shift 4; t0=$(( $(date +%s) - 1 )); LCT_OUTS=(); LCT_E=0; LCT_RETRY=-
    for s in "$@"; do j=${s%%:*}; m=${s#*:}; m=${m%%:*}; f=${s#*:*:}
      e=0; SBX_MEM=$m SBX_OOM=continue run "$p$j" "$lp" "$ADMIN/v/lc.sh" "$f" "$j" $ck > "$VER/$p$j.out" 2>&1 || e=$?
      (( e > LCT_E )) && LCT_E=$e
      echo "7f $p tier J=$j: $(wc -l < "$f") modules, MemoryMax $m, unit exit $e, $(grep -c '^MOD .* rc=0$' "$VER/$p$j.out" || true) rc=0 lines, $(grep '^CGROUP' "$VER/$p$j.out" | grep -oE 'oom_kill [0-9]+' || echo 'no CGROUP line')" | tee -a "$V"
      LCT_OUTS+=("$VER/$p$j.out"); done
    journalctl --sync 2>/dev/null || true; sleep 2; oom_victims "$t0" > "$VER/$p-oom-victims.txt"
    awk -v vf="$VER/$p-oom-victims.txt" 'BEGIN { while ((getline l < vf) > 0) v[l] = 1 }
      /^MOD / && NF == 8 && $6 == "rc=137" && $7 == "SIGNAL" && $8 == "9" && (substr($5, 5) in v) { print $2 }' "${LCT_OUTS[@]}" /dev/null > "$VER/$p-retry-modules.txt"
    echo "7f $p: kernel OOM-kill messages for uid $BU_UID since @$t0: $(wc -l < "$VER/$p-oom-victims.txt") pid(s); OOM-victim modules to retry: $(wc -l < "$VER/$p-retry-modules.txt") $(head -5 "$VER/$p-retry-modules.txt" | tr '\n' ' ')" | tee -a "$V"
    if [ -s "$VER/$p-retry-modules.txt" ]; then
      e=0; SBX_MEM=$rmem SBX_OOM=continue run "${p}r" "$lp" "$ADMIN/v/lc.sh" "$VER/$p-retry-modules.txt" 1 $ck > "$VER/${p}r.out" 2>&1 || e=$?
      (( e > LCT_E )) && LCT_E=$e; LCT_RETRY=$VER/${p}r.out
      echo "7f $p retry (serial, MemoryMax $rmem): unit exit $e; $(grep -E '^MOD ' "$VER/${p}r.out" | head -5 | cut -d' ' -f2,4- | tr '\n' ';')" | tee -a "$V"; fi; }
  # self-test: the same lc.sh, tiers/retry machinery and verdict on a fake leanchecker must flag every failure mode, retry
  # exactly the two OOM victims, and accept only Good, Good'é and Oom (on the retry)
  printf '%s\n' Bad Good "Good'é" Kill9 Oom OomAlways Segv > "$VER/lcself-modules.txt"
  lc_tiers lcself "" "$ADMIN/v/fake-leanchecker" 2G "7:512M:$VER/lcself-modules.txt"
  ls=0; LCS=$(lc_verdict "$VER/lcself-modules.txt" "$VER/lcself-oom-victims.txt" "$LCT_RETRY" "${LCT_OUTS[@]}") || ls=$?
  { grep -hE '^(MOD|XARGS|CGROUP)' "${LCT_OUTS[@]}" || true; } | sed 's/^/7f self-test: /' | tee -a "$V"
  if [ "$LCT_RETRY" != - ]; then { grep -hE '^(MOD|XARGS|CGROUP)' "$LCT_RETRY" || true; } | sed 's/^/7f self-test retry: /' | tee -a "$V"; fi
  echo "7f self-test verdict (must NOT pass): $LCS (lc_verdict exit $ls, max unit exit $LCT_E)" | tee -a "$V"
  lcself_ok() { local o=$VER/lcself7.out r=$VER/lcselfr.out
    [ "$ls" = 1 ] && [ "$LCT_E" = 0 ] && [[ $LCS == "accepted 3 / 7 (first attempt 2, after OOM retry 1); first-attempt signal deaths 4, of them OOM victims 2 (retried 2, accepted on retry 1); duplicate lines 0; extra modules 0; problems: -; not accepted: "* ]] \
    && [ "$(wc -l < "$VER/lcself-oom-victims.txt")" = 2 ] && [ "$(LC_ALL=C sort "$VER/lcself-retry-modules.txt" | tr '\n' ' ')" = "Oom OomAlways " ] \
    && grep -qE '^MOD Good \S+ \S+ pid=[0-9]+ rc=0$' "$o" && grep -qE "^MOD Good'é \S+ \S+ pid=[0-9]+ rc=0$" "$o" \
    && grep -qE '^MOD Bad \S+ \S+ pid=[0-9]+ rc=1$' "$o" && grep -qE '^MOD Segv \S+ \S+ pid=[0-9]+ rc=139 SIGNAL 11$' "$o" \
    && grep -qE '^MOD Kill9 \S+ \S+ pid=[0-9]+ rc=137 SIGNAL 9$' "$o" && grep -qE '^MOD Oom \S+ \S+ pid=[0-9]+ rc=137 SIGNAL 9$' "$o" \
    && grep -qE '^MOD OomAlways \S+ \S+ pid=[0-9]+ rc=137 SIGNAL 9$' "$o" && grep -qE '^XARGS rc=0$' "$o" && grep -qE '^CGROUP .*\boom_kill 2\b' "$o" \
    && grep -qE '^MOD Oom \S+ \S+ pid=[0-9]+ rc=0$' "$r" && grep -qE '^MOD OomAlways \S+ \S+ pid=[0-9]+ rc=137 SIGNAL 9$' "$r" \
    && [ "$(grep -c '^MOD ' "$r")" = 2 ] && [[ $LCS == *"Kill9:rc=137 SIGNAL 9"* && $LCS != *"Kill9:rc=137 SIGNAL 9 (OOM)"* && $LCS == *"OomAlways:rc=137 SIGNAL 9 (OOM) then retry rc=137 SIGNAL 9"* ]]; }
  chk "7f self-test: exit 1 / SIGSEGV / SIGKILL (not retried) / OOM twice are flagged; quoted non-ASCII name and an OOM victim that passes its serial retry are accepted" lcself_ok
  # v7.14: the real 7f (plan, tiers, retry, verdict) runs after 7h, below ("7f leanchecker (v7.14: after 7h)")
  # 7g negative controls (must FAIL the respective checks); compiled into the build-user dir $VER/sb/neg
  NEG=$VER/sb/neg; install -d -o "$BU" -g "$BU" -m 755 "$NEG"
  ec=0; RUN_RW=$NEG run negc "" bash -c "for m in RhAuditBad RhAuditAx; do lean --root=$ADMIN/lean/neg $ADMIN/lean/neg/\$m.lean -o $NEG/\$m.olean || exit 1; done" > "$VER/neg-compile.out" 2>&1 || ec=$?
  chk "7g negative-control modules compile" [ "$ec" = 0 ]
  el=0; run negl "$NEG" leanchecker RhAuditBad > "$VER/neg-lc.out" 2>&1 || el=$?; echo "leanchecker RhAuditBad exit $el: $(grep -m1 -i 'kernel' "$VER/neg-lc.out" || true)" | tee -a "$V"
  chk "7g leanchecker REJECTS the kernel-invalid control" bash -c "[ $el != 0 ] && grep -q 'declaration type mismatch' '$VER/neg-lc.out'"
  run nega "$NEG" lean "$ADMIN/lean/neg/PrintAx.lean" > "$VER/neg-ax.out" 2>&1 || true
  { grep 'axioms' "$VER/neg-ax.out" || true; } | tee -a "$V"
  chk "7g #print axioms flags the extra axiom" grep -q "rhAuditAx2' depends on axioms: \[rhAuditAx\]" "$VER/neg-ax.out"
  # control 3: kernel-rejected addDecl, caught (Elab.async false + try/catch) -> stored as an axiom, rc 0
  e3=0; RUN_RW=$NEG run negc3 "" lean --root="$ADMIN/lean/neg" "$ADMIN/lean/neg/RhAuditRejD.lean" -o "$NEG/RhAuditRejD.olean" > "$VER/neg3-compile.out" 2>&1 || e3=$?
  n3=$(grep -c 'error' "$VER/neg3-compile.out" || true)
  echo "control 3: lean -o RhAuditRejD exit $e3 (expected 0: the kernel's rejection is silenced), $n3 error lines" | tee -a "$V"
  chk "7g control 3 compiles silently (exit 0, 0 error lines, .olean written)" bash -c "[ $e3 = 0 ] && [ $n3 = 0 ] && runuser -u '$BU' -- test -s '$NEG/RhAuditRejD.olean'"
  run nega3 "$NEG" lean "$ADMIN/lean/neg/PrintAx3.lean" > "$VER/neg3-ax.out" 2>&1 || true
  { grep 'axioms' "$VER/neg3-ax.out" || true; } | tee -a "$V"
  chk "7g control 3: #print axioms lists the silently stored axiom" grep -q "rhAuditRejD2' depends on axioms: \[rhAuditRejD\]" "$VER/neg3-ax.out"
  e3l=0; run negl3 "$NEG" leanchecker RhAuditRejD > "$VER/neg3-lc.out" 2>&1 || e3l=$?
  echo "INFO 7g control 3: leanchecker RhAuditRejD exit $e3l (expected 0: kernel replay does not check axioms, it accepts a declared axiom. Axioms are policed by the axiom walk and scans: 7e closure, 7i, 7j/7k-cone axscan = exactly 3, 7j expstream; the types of the 3 by con-ron's pins (7k cone) and the 7j --ref identity; con-ron does not police compiler-trust axioms; #print axioms (7e) is reported alongside, never alone)" | tee -a "$V"
  # v7.1 extra file: in a fresh build-user dir, RhAuditBad.olean (the kernel-invalid control) + an empty RhAuditBad.trace
  # pass modset (positive control); then an empty file RhAuditBad.olean.extra is added beside it. Required: modset FAILS the
  # dir ("disallowed: RhAuditBad.olean.extra") and lc.sh REFUSES the module (rc=97, lc_verdict: not accepted).
  NP=$VER/sb/negp; install -d -o "$BU" -g "$BU" -m 755 "$NP"; printf '%064d  ./src/RhAuditBad.lean\n' 0 > "$VER/negp-manifest.txt"
  p1=0; RUN_RW=$NP run negp1 "" bash -c "cp $NEG/RhAuditBad.olean $NP/RhAuditBad.olean && : > $NP/RhAuditBad.trace" > "$VER/negp1.out" 2>&1 || p1=$?
  m1=0; M1=$(modset "$VER/negp-manifest.txt" "$NP" 0 "$VER/negp.all" "$VER/negp.chk") || m1=$?
  p2=0; RUN_RW=$NP run negp2 "" touch "$NP/RhAuditBad.olean.extra" > "$VER/negp2.out" 2>&1 || p2=$?
  m2=0; M2=$(modset "$VER/negp-manifest.txt" "$NP" 0 "$VER/negp.all" "$VER/negp.chk") || m2=$?
  echo "7g extra file: before adding modset rc $m1; after adding RhAuditBad.olean.extra modset rc $m2: $(echo "$M2" | tr '\n' ' ')" | tee -a "$V"
  echo RhAuditBad > "$VER/negp-modules.txt"; : > "$VER/negp-victims.txt"
  epk=0; run negpk "$NP" "$ADMIN/v/lc.sh" "$VER/negp-modules.txt" 1 > "$VER/negp-lc.out" 2>&1 || epk=$?
  vp=0; VP=$(lc_verdict "$VER/negp-modules.txt" "$VER/negp-victims.txt" - "$VER/negp-lc.out") || vp=$?
  { grep -E '^(MOD|  OUT)' "$VER/negp-lc.out" || true; } | head -3 | tee -a "$V"; echo "7g extra file: lc_verdict (must NOT pass): $VP (exit $vp)" | tee -a "$V"
  chk "7g extra file RhAuditBad.olean.extra: modset passes the dir before adding it and FAILS it after (disallowed: RhAuditBad.olean.extra)" \
    bash -c "[ $p1 = 0 ] && [ $p2 = 0 ] && [ $m1 = 0 ] && [ $m2 = 1 ] && grep -qx '  disallowed: RhAuditBad.olean.extra' <<< \"\$1\"" _ "$M2"
  chk "7g extra file RhAuditBad.olean.extra: lc.sh REFUSES the module (rc=97) and the 7f verdict does not accept it" \
    bash -c "[ $epk = 0 ] && grep -qx 'MOD RhAuditBad - - pid=- rc=97' '$VER/negp-lc.out' && [ $vp = 1 ] && [[ \"\$1\" == 'accepted 0 / 1 '* ]]" _ "$VP"
  if (( INDEP )); then
    # independent checkers on the controls: each must refuse, for the right reason (v5)
    cat > "$ADMIN/v/nanoda-cone.sh" <<'NC'
#!/bin/bash
# nanoda-cone.sh ADMIN OUTDIR THREADS MODULE CONST... — lean4export MODULE -- CONST... + nanoda's built-ins (as FLT's
# verification/nanoda/run.sh), streamed through tee into sha256sum, wc -c, axscan.py and nanoda (strict: only propext,
# Classical.choice, Quot.sound; an unpermitted axiom is a hard error). Nothing is stored. Exit 0 iff lean4export, tee,
# nanoda and the three fifo readers all exit 0 (v5: tee and the readers are checked too, AUDIT §K F5: a stream cut short
# by a dying tee is a valid smaller environment that nanoda would accept).
# v7.6 options before ADMIN: --strict-tee = tee --output-error=exit (tee exits non-zero as soon as one output cannot be
# written; AUDIT §Q Q-3; not for the controls, where nanoda stops reading early by design); --pp "NAMES" = nanoda
# pp_declars (printed after the check, copied here as "PP " lines; a name not in the export is a hard error in nanoda)
TO=(); PP=; while :; do case "$1" in --strict-tee) TO=(--output-error=exit); shift;; --pp) PP=$2; shift 2;; *) break;; esac; done
A=$1; D=$2; TH=$3; MOD=$4; shift 4; mkdir -p "$D"; cd "$D" || exit 3; rm -f f1 f2 f3
python3 -I -c 'import json,sys; json.dump({"use_stdin":True,"num_threads":int(sys.argv[2]),"stack_size_bytes":1073741824,"permitted_axioms":["propext","Classical.choice","Quot.sound"],"unpermitted_axiom_hard_error":True,"nat_extension":True,"string_extension":True,"print_success_message":True,"pp_declars":sys.argv[3].split(),"pp_to_stdout":True,"pp_options":{"proofs":False,"indent":2,"width":100}},open(sys.argv[1],"w"),indent=1)' cfg.json "$TH" "$PP"
B="Nat String String.mk Char Quot Quot.mk Quot.lift Quot.ind propext Quot.sound Classical.choice Nat.add Nat.sub Nat.mul Nat.pow Nat.gcd Nat.div Nat.mod Nat.beq Nat.ble Nat.land Nat.lor Nat.xor Nat.shiftLeft Nat.shiftRight String.ofList Char.ofNat List eagerReduce"
mkfifo f1 f2 f3
sha256sum < f1 > export.sha256 & p1=$!; wc -c < f2 > export.bytes & p2=$!; python3 -I "$A/lean/axscan.py" f3 > axscan.out 2>&1 & p3=$!
# LEAN_ABORT_ON_PANIC=1 is LOAD-BEARING: without it a Lean panic (e.g. "Constant X not found in environment" for a missing
# root) is non-fatal and lean4export exits 0 with a partial export (AUDIT.md §K F5: with it, rc 134)
export LEAN_ABORT_ON_PANIC=1
/usr/bin/time -o time.export -f "%e s maxrss %M kB" "$A/bin/lean4export" "$MOD" -- "$@" $B 2> export.err | tee "${TO[@]}" f1 f2 f3 \
  | /usr/bin/time -o time.nanoda -f "%e s maxrss %M kB" "$A/bin/nanoda_bin" cfg.json > nanoda.out 2> nanoda.err
ps=("${PIPESTATUS[@]}"); w1=0; w2=0; w3=0; wait $p1 || w1=$?; wait $p2 || w2=$?; wait $p3 || w3=$?; rm -f f1 f2 f3
echo "lean4export $MOD -- $* (+ built-ins): exit ${ps[0]}, $(cat export.bytes) B, sha256 $(cut -c1-64 export.sha256), $(tail -1 time.export)"
grep -v '^oleanguard: pid' export.err | head -3; grep '^oleanguard: pid' export.err | sed 's/^/  OG lean4export: /'
echo "axscan: $(grep '^AXIOMS' axscan.out)"
echo "export declaration records: $(python3 -I -c 'import ast,sys
for l in open(sys.argv[1]):
    if l.startswith("object kinds "):
        d = ast.literal_eval(l[len("object kinds "):]); print(sum(d.get(k, 0) for k in ("axiom", "def", "thm", "opaque", "quot", "inductive")))' axscan.out)"
echo "nanoda (strict) exit ${ps[2]}, $(tail -1 time.nanoda): $(tail -c 400 nanoda.out | tr '\n' ' ') $(grep -m3 -E 'Error|panicked|error|assertion' nanoda.err | tr '\n' ' ')"
[ -n "$PP" ] && head -400 nanoda.out | sed 's/^/PP /'
echo "pipe status: lean4export ${ps[0]} tee ${ps[1]} nanoda ${ps[2]} sha256sum $w1 wc $w2 axscan $w3"
[ "${ps[0]}" = 0 ] && [ "${ps[1]}" = 0 ] && [ "${ps[2]}" = 0 ] && [ $w1 = 0 ] && [ $w2 = 0 ] && [ $w3 = 0 ]
NC
    cat > "$ADMIN/v/conron.sh" <<'CR'
#!/bin/bash
# conron.sh ADMIN SEARCHPATH JOBS MODULE... — con-ron --verified --olean (reads the .olean files itself)
A=$1; SP=$2; J=$3; shift 3
/usr/bin/time -o /tmp/cr.t -f "%e s maxrss %M kB" "$A/bin/con-ron" --verified --jobs="$J" --olean --search-path="$SP" -- "$@" > /tmp/cr.out 2> /tmp/cr.err; rc=$?
echo "con-ron --verified --olean $* exit $rc ($(tail -1 /tmp/cr.t)): $(tail -c 600 /tmp/cr.out | tr '\n' ' ') $(grep -v '^oleanguard: pid' /tmp/cr.err | tail -3 | tr '\n' ' ')"
grep '^oleanguard: pid' /tmp/cr.err | sed 's/^/  OG con-ron: /'; grep -v '^oleanguard: pid' /tmp/cr.err | head -200 | sed 's/^/CRERR /'; head -200 /tmp/cr.out | sed 's/^/CROUT /'; exit $rc
CR
    # v7.3 export route: export-file.sh writes a lean4export file; conron-file.sh runs con-ron on such a file; mod1.py makes
    # the one-node modification of the Statements cone export
    cat > "$ADMIN/v/export-file.sh" <<'XF'
#!/bin/bash
# export-file.sh ADMIN OUT MOD CONST... — lean4export MOD -- CONST... + the built-ins of nanoda-cone.sh, into the file OUT
A=$1; O=$2; MOD=$3; shift 3; rm -f "$O"
B="Nat String String.mk Char Quot Quot.mk Quot.lift Quot.ind propext Quot.sound Classical.choice Nat.add Nat.sub Nat.mul Nat.pow Nat.gcd Nat.div Nat.mod Nat.beq Nat.ble Nat.land Nat.lor Nat.xor Nat.shiftLeft Nat.shiftRight String.ofList Char.ofNat List eagerReduce"
export LEAN_ABORT_ON_PANIC=1
/usr/bin/time -o "$O.time" -f "%e s maxrss %M kB" "$A/bin/lean4export" "$MOD" -- "$@" $B > "$O" 2> "$O.err"; rc=$?
echo "export-file $MOD -- $* (+ built-ins): exit $rc, $(stat -c %s -- "$O") B, sha256 $(sha256sum < "$O" | cut -c1-64), $(tail -1 "$O.time")"
grep -v '^oleanguard: pid' "$O.err" | head -3; exit $rc
XF
    cat > "$ADMIN/v/conron-file.sh" <<'CF'
#!/bin/bash
# conron-file.sh ADMIN FILE BYTES SHA256 JOBS UNLINK — con-ron --verified on a lean4export file (con-ron reads only regular
# files). FILE must be a regular file of exactly BYTES bytes with sha256 SHA256 (checked first, exit 4 otherwise).
# UNLINK=1: FILE is removed once con-ron prints "parse done" (con-ron holds its own parse; frees a tmpfs early) and at the end.
# Output: summary lines, then con-ron's stderr / stdout as "CRERR " / "CROUT " lines (read by step 7's classifier cr_class).
# --progress=60s makes con-ron report its phases ("parse done", "check done") on stderr.
A=$1; F=$2; NB=$3; SH=$4; J=$5; UL=$6
if [ ! -f "$F" ] || [ -L "$F" ]; then echo "conron-file: $F is not a regular file"; exit 4; fi
gb=$(stat -c %s -- "$F"); gs=$(sha256sum < "$F" | cut -c1-64)
echo "conron-file: $F $gb B sha256 $gs (expected $NB B $SH)"
if [ "$gb" != "$NB" ] || [ "$gs" != "$SH" ]; then echo "conron-file: the file is not the expected one"; [ "$UL" = 1 ] && rm -f -- "$F"; exit 4; fi
: > /tmp/cr.err; rm -f /tmp/cr.done
if [ "$UL" = 1 ]; then ( while sleep 2; do if grep -q 'parse done' /tmp/cr.err; then rm -f -- "$F"; echo "conron-file: $(date -u +%T) file removed after parse done"; break; fi; [ -e /tmp/cr.done ] && break; done ) & wp=$!; fi
/usr/bin/time -o /tmp/cr.t -f "%e s maxrss %M kB" "$A/bin/con-ron" --verified --jobs="$J" --progress=60s -- "$F" > /tmp/cr.out 2> /tmp/cr.err; rc=$?
touch /tmp/cr.done; if [ "$UL" = 1 ]; then wait $wp; rm -f -- "$F"; echo "conron-file: file present afterwards: $([ -e "$F" ] && echo yes || echo no)"; fi
echo "con-ron --verified FILE exit $rc ($(tail -1 /tmp/cr.t)): $(tail -c 600 /tmp/cr.out | tr '\n' ' ')"
grep '^oleanguard: pid' /tmp/cr.err | sed 's/^/  OG con-ron: /'; grep -v '^oleanguard: pid' /tmp/cr.err | grep -v '^con-ron: progress' | head -200 | sed 's/^/CRERR /'; head -200 /tmp/cr.out | sed 's/^/CROUT /'; exit $rc
CF
    # v7.4: conron-stream.sh = export pass B (7k cone); conron-pipe.sh = a checked file fed to con-ron through a pipe (7g)
    cat > "$ADMIN/v/conron-stream.sh" <<'CS'
#!/bin/bash
# conron-stream.sh ADMIN OUTDIR JOBS MODULE CONST... — v7.4 export pass B: lean4export MODULE -- CONST... + the built-ins of
# nanoda-cone.sh, streamed through tee into sha256sum, wc -c, axscan.py and the (stack + fifo patched) con-ron --verified,
# which reads the pipe as /proc/self/fd/0 (forward-only 4 MiB reads, as for a file). Nothing is stored. Output: summary
# lines, con-ron's stderr/stdout as CRERR/CROUT lines, and "pipe status: ..." with every stage. Exit status: con-ron's.
A=$1; D=$2; J=$3; MOD=$4; shift 4; mkdir -p "$D"; cd "$D" || exit 3; rm -f f1 f2 f3
B="Nat String String.mk Char Quot Quot.mk Quot.lift Quot.ind propext Quot.sound Classical.choice Nat.add Nat.sub Nat.mul Nat.pow Nat.gcd Nat.div Nat.mod Nat.beq Nat.ble Nat.land Nat.lor Nat.xor Nat.shiftLeft Nat.shiftRight String.ofList Char.ofNat List eagerReduce"
mkfifo f1 f2 f3
sha256sum < f1 > export.sha256 & p1=$!; wc -c < f2 > export.bytes & p2=$!; python3 -I "$A/lean/axscan.py" f3 > axscan.out 2>&1 & p3=$!
export LEAN_ABORT_ON_PANIC=1   # load-bearing, see nanoda-cone.sh
/usr/bin/time -o time.export -f "%e s maxrss %M kB" "$A/bin/lean4export" "$MOD" -- "$@" $B 2> export.err | tee --output-error=exit f1 f2 f3 \
  | /usr/bin/time -o time.conron -f "%e s maxrss %M kB" "$A/bin/con-ron" --verified --jobs="$J" --progress=60s -- /proc/self/fd/0 > cr.out 2> cr.err
ps=("${PIPESTATUS[@]}"); w1=0; w2=0; w3=0; wait $p1 || w1=$?; wait $p2 || w2=$?; wait $p3 || w3=$?; rm -f f1 f2 f3
echo "lean4export $MOD -- $* (+ built-ins): exit ${ps[0]}, $(cat export.bytes) B, sha256 $(cut -c1-64 export.sha256), $(tail -1 time.export)"
grep -v '^oleanguard: pid' export.err | head -3; grep '^oleanguard: pid' export.err | sed 's/^/  OG lean4export: /'
echo "axscan: $(grep '^AXIOMS' axscan.out)"
echo "export declaration records: $(python3 -I -c 'import ast,sys
for l in open(sys.argv[1]):
    if l.startswith("object kinds "):
        d = ast.literal_eval(l[len("object kinds "):]); print(sum(d.get(k, 0) for k in ("axiom", "def", "thm", "opaque", "quot", "inductive")))' axscan.out)"
echo "con-ron --verified PIPE exit ${ps[2]} ($(tail -1 time.conron)): $(tail -c 600 cr.out | tr '\n' ' ')"
grep '^oleanguard: pid' cr.err | sed 's/^/  OG con-ron: /'; grep -v '^oleanguard: pid' cr.err | grep -v '^con-ron: progress' | head -200 | sed 's/^/CRERR /'; head -200 cr.out | sed 's/^/CROUT /'
echo "pipe status: lean4export ${ps[0]} tee ${ps[1]} con-ron ${ps[2]} sha256sum $w1 wc $w2 axscan $w3"
exit "${ps[2]}"
CS
    cat > "$ADMIN/v/conron-pipe.sh" <<'CP'
#!/bin/bash
# conron-pipe.sh ADMIN FILE BYTES SHA256 JOBS — v7.4: FILE (regular, exactly BYTES bytes, sha256 SHA256; checked first, exit 4
# otherwise) is fed to con-ron --verified through a pipe (cat FILE | con-ron -- /proc/self/fd/0). Output as conron-file.sh.
A=$1; F=$2; NB=$3; SH=$4; J=$5
if [ ! -f "$F" ] || [ -L "$F" ]; then echo "conron-pipe: $F is not a regular file"; exit 4; fi
gb=$(stat -c %s -- "$F"); gs=$(sha256sum < "$F" | cut -c1-64)
echo "conron-pipe: $F $gb B sha256 $gs (expected $NB B $SH)"
if [ "$gb" != "$NB" ] || [ "$gs" != "$SH" ]; then echo "conron-pipe: the file is not the expected one"; exit 4; fi
cat -- "$F" | /usr/bin/time -o /tmp/cr.t -f "%e s maxrss %M kB" "$A/bin/con-ron" --verified --jobs="$J" --progress=60s -- /proc/self/fd/0 > /tmp/cr.out 2> /tmp/cr.err
ps=("${PIPESTATUS[@]}"); rc=${ps[1]}
echo "con-ron --verified PIPE exit $rc (cat ${ps[0]}; $(tail -1 /tmp/cr.t)): $(tail -c 600 /tmp/cr.out | tr '\n' ' ')"
grep '^oleanguard: pid' /tmp/cr.err | sed 's/^/  OG con-ron: /'; grep -v '^oleanguard: pid' /tmp/cr.err | grep -v '^con-ron: progress' | head -200 | sed 's/^/CRERR /'; head -200 /tmp/cr.out | sed 's/^/CROUT /'; exit $rc
CP
    # v7.5 decoupled route: export-zst.sh = export stage (stdout = the root-owned temp); nanoda-zst.sh / conron-zst.sh =
    # check stage (stdin = the temp)
    cat > "$ADMIN/v/export-zst.sh" <<'XZ'
#!/bin/bash
# export-zst.sh ADMIN THREADS LEVEL MODULE CONST... — v7.5 export stage: lean4export MODULE -- CONST... + the built-ins of
# nanoda-cone.sh, through tee into sha256sum, wc -c, axscan.py (in-stream) and zstd -LEVEL -T THREADS, whose output is this
# script's stdout (the caller's root-owned temp file; this sandbox only holds the descriptor). Summary lines go to stderr.
# Exit 0 iff lean4export, tee, zstd and the 3 fifo readers all exit 0.
A=$1; TH=$2; ZL=$3; MOD=$4; shift 4; rm -f f1 f2 f3
B="Nat String String.mk Char Quot Quot.mk Quot.lift Quot.ind propext Quot.sound Classical.choice Nat.add Nat.sub Nat.mul Nat.pow Nat.gcd Nat.div Nat.mod Nat.beq Nat.ble Nat.land Nat.lor Nat.xor Nat.shiftLeft Nat.shiftRight String.ofList Char.ofNat List eagerReduce"
mkfifo f1 f2 f3
sha256sum < f1 > export.sha256 & p1=$!; wc -c < f2 > export.bytes & p2=$!; python3 -I "$A/lean/axscan.py" f3 > axscan.out 2>&1 & p3=$!
export LEAN_ABORT_ON_PANIC=1   # load-bearing, see nanoda-cone.sh
/usr/bin/time -o time.export -f "%e s maxrss %M kB" "$A/bin/lean4export" "$MOD" -- "$@" $B 2> export.err | tee --output-error=exit f1 f2 f3 \
  | /usr/bin/time -o time.zstd -f "%e s maxrss %M kB" zstd -q -"$ZL" -T"$TH" -c 2> zstd.err
ps=("${PIPESTATUS[@]}"); w1=0; w2=0; w3=0; wait $p1 || w1=$?; wait $p2 || w2=$?; wait $p3 || w3=$?; rm -f f1 f2 f3
{ echo "lean4export $MOD -- $* (+ built-ins): exit ${ps[0]}, $(cat export.bytes) B, sha256 $(cut -c1-64 export.sha256), $(tail -1 time.export)"
grep -v '^oleanguard: pid' export.err | head -3; grep '^oleanguard: pid' export.err | sed 's/^/  OG lean4export: /'
echo "axscan: $(grep '^AXIOMS' axscan.out)"
echo "export declaration records: $(python3 -I -c 'import ast,sys
for l in open(sys.argv[1]):
    if l.startswith("object kinds "):
        d = ast.literal_eval(l[len("object kinds "):]); print(sum(d.get(k, 0) for k in ("axiom", "def", "thm", "opaque", "quot", "inductive")))' axscan.out)"
echo "zstd -$ZL -T$TH exit ${ps[2]} ($(tail -1 time.zstd)) $(grep -v '^oleanguard: pid' zstd.err | head -3 | tr '\n' ' ')"
echo "export pipe status: lean4export ${ps[0]} tee ${ps[1]} zstd ${ps[2]} sha256sum $w1 wc $w2 axscan $w3"; } >&2
[ "${ps[0]}" = 0 ] && [ "${ps[1]}" = 0 ] && [ "${ps[2]}" = 0 ] && [ $w1 = 0 ] && [ $w2 = 0 ] && [ $w3 = 0 ]
XZ
    cat > "$ADMIN/v/nanoda-zst.sh" <<'NZ'
#!/bin/bash
# nanoda-zst.sh ADMIN THREADS [PPNAME...] — v7.5 check stage of pass A: stdin = the compressed export (the caller's
# root-owned read-only temp, an open read-only descriptor). zstd -dc | tee into sha256sum, wc -c (the decompressed stream
# re-hashed in-stream) and nanoda (strict, same configuration as nanoda-cone.sh). Exit 0 iff zstd, tee, nanoda and both
# readers exit 0. v7.6: tee --output-error=exit (AUDIT §Q Q-3); PPNAMEs = nanoda pp_declars (printed, copied as "PP "
# lines; an unknown name is a hard error in nanoda, AUDIT §Q Q-2a).
A=$1; TH=$2; shift 2; PP="$*"; rm -f f1 f2
python3 -I -c 'import json,sys; json.dump({"use_stdin":True,"num_threads":int(sys.argv[2]),"stack_size_bytes":1073741824,"permitted_axioms":["propext","Classical.choice","Quot.sound"],"unpermitted_axiom_hard_error":True,"nat_extension":True,"string_extension":True,"print_success_message":True,"pp_declars":sys.argv[3].split(),"pp_to_stdout":True,"pp_options":{"proofs":False,"indent":2,"width":100}},open(sys.argv[1],"w"),indent=1)' cfg.json "$TH" "$PP"
mkfifo f1 f2
sha256sum < f1 > stream.sha256 & p1=$!; wc -c < f2 > stream.bytes & p2=$!
zstd -dc 2> zstd.err | tee --output-error=exit f1 f2 | /usr/bin/time -o time.nanoda -f "%e s maxrss %M kB" "$A/bin/nanoda_bin" cfg.json > nanoda.out 2> nanoda.err
ps=("${PIPESTATUS[@]}"); w1=0; w2=0; wait $p1 || w1=$?; wait $p2 || w2=$?; rm -f f1 f2
echo "decompressed stream: zstd -dc exit ${ps[0]}, $(cat stream.bytes) B, sha256 $(cut -c1-64 stream.sha256) $(grep -v '^oleanguard: pid' zstd.err | head -3 | tr '\n' ' ')"
echo "nanoda (strict) exit ${ps[2]}, $(tail -1 time.nanoda): $(tail -c 400 nanoda.out | tr '\n' ' ') $(grep -m3 -E 'Error|panicked|error|assertion' nanoda.err | tr '\n' ' ')"
[ -n "$PP" ] && head -400 nanoda.out | sed 's/^/PP /'
echo "check pipe status: zstd ${ps[0]} tee ${ps[1]} nanoda ${ps[2]} sha256sum $w1 wc $w2"
[ "${ps[0]}" = 0 ] && [ "${ps[1]}" = 0 ] && [ "${ps[2]}" = 0 ] && [ $w1 = 0 ] && [ $w2 = 0 ]
NZ
    cat > "$ADMIN/v/conron-zst.sh" <<'CZ'
#!/bin/bash
# conron-zst.sh ADMIN JOBS — v7.5 check stage of pass B: stdin = the compressed export (the caller's root-owned temp, an
# open read-only descriptor). zstd -dc | tee into sha256sum, wc -c (re-hash) and the patched con-ron --verified reading the
# pipe as /proc/self/fd/0. Output as conron-stream.sh (CRERR/CROUT lines) + "check pipe status: ...". Exit: con-ron's
# (step 7 requires every stage of "check pipe status" to be 0, zstd's included). v7.6: tee --output-error=exit.
A=$1; J=$2; rm -f f1 f2
mkfifo f1 f2
sha256sum < f1 > stream.sha256 & p1=$!; wc -c < f2 > stream.bytes & p2=$!
zstd -dc 2> zstd.err | tee --output-error=exit f1 f2 | /usr/bin/time -o time.conron -f "%e s maxrss %M kB" "$A/bin/con-ron" --verified --jobs="$J" --progress=60s -- /proc/self/fd/0 > cr.out 2> cr.err
ps=("${PIPESTATUS[@]}"); w1=0; w2=0; wait $p1 || w1=$?; wait $p2 || w2=$?; rm -f f1 f2
echo "decompressed stream: zstd -dc exit ${ps[0]}, $(cat stream.bytes) B, sha256 $(cut -c1-64 stream.sha256) $(grep -v '^oleanguard: pid' zstd.err | head -3 | tr '\n' ' ')"
echo "con-ron --verified PIPE exit ${ps[2]} ($(tail -1 time.conron)): $(tail -c 600 cr.out | tr '\n' ' ')"
grep -v '^oleanguard: pid' cr.err | grep -v '^con-ron: progress' | head -200 | sed 's/^/CRERR /'; head -200 cr.out | sed 's/^/CROUT /'
echo "check pipe status: zstd ${ps[0]} tee ${ps[1]} con-ron ${ps[2]} sha256sum $w1 wc $w2"
exit "${ps[2]}"
CZ
    # v7.6: expstream-zst.sh = second check stage of pass A (statement-cone identity)
    cat > "$ADMIN/v/expstream-zst.sh" <<'ES'
#!/bin/bash
# expstream-zst.sh ADMIN REF [ARG...] — v7.6 check stage 2 of pass A (AUDIT §Q Q-2b): stdin = the compressed export (the
# caller's root-owned read-only temp, an open read-only descriptor). zstd -dc | tee --output-error=exit into sha256sum,
# wc -c (re-hash in-stream) and rh-audit's expstream.py (pinned) reading the stream: --ref REF (digests of the pinned
# Statements cone export) + ARGs (--allowed-axioms, --expect-type). Its lines are copied as "EXPS " lines.
# Exit 0 iff zstd, tee, expstream and both readers exit 0.
A=$1; R=$2; shift 2; rm -f f1 f2
mkfifo f1 f2
sha256sum < f1 > stream.sha256 & p1=$!; wc -c < f2 > stream.bytes & p2=$!
zstd -dc 2> zstd.err | tee --output-error=exit f1 f2 | /usr/bin/time -o time.exps -f "%e s maxrss %M kB" python3 -I "$A/lean/expstream.py" - --ref "$R" "$@" > exps.out 2> exps.err
ps=("${PIPESTATUS[@]}"); w1=0; w2=0; wait $p1 || w1=$?; wait $p2 || w2=$?; rm -f f1 f2
echo "expstream decompressed stream: zstd -dc exit ${ps[0]}, $(cat stream.bytes) B, sha256 $(cut -c1-64 stream.sha256) $(grep -v '^oleanguard: pid' zstd.err | head -3 | tr '\n' ' ')"
echo "expstream exit ${ps[2]} ($(tail -1 time.exps))"
head -200 exps.out | sed 's/^/EXPS /'; grep -v '^oleanguard: pid' exps.err | head -20 | sed 's/^/EXPS-ERR /'
echo "expstream pipe status: zstd ${ps[0]} tee ${ps[1]} expstream ${ps[2]} sha256sum $w1 wc $w2"
[ "${ps[0]}" = 0 ] && [ "${ps[1]}" = 0 ] && [ "${ps[2]}" = 0 ] && [ $w1 = 0 ] && [ $w2 = 0 ]
ES
    cat > "$ADMIN/v/mod1.py" <<'M1'
# mod1.py SRC DST — copy of the Statements cone export with line 3,000,001 (an app node) fn/arg exchanged (AUDIT §P.2.2 mod1)
import sys
src, dst = sys.argv[1], sys.argv[2]
old = b'{"app":{"arg":16312,"fn":2783496},"ie":2783497}\n'
new = b'{"app":{"arg":2783496,"fn":16312},"ie":2783497}\n'
n = 0
with open(src, "rb") as f, open(dst, "wb") as g:
    for i, line in enumerate(f, 1):
        if i == 3000001:
            if line != old: sys.exit("mod1: line 3000001 is not the expected app node: %r" % line[:200])
            line = new; n += 1
        g.write(line)
if n != 1: sys.exit("mod1: the file has fewer than 3000001 lines")
print("mod1: line 3000001 fn/arg exchanged: %s -> %s" % (old.decode().strip(), new.decode().strip()))
M1
    # v7.7: forged-name control: forgename.py builds the audit's attack export B from the RhAuditAx control
    # export; nanoda-file.sh runs nanoda-zst.sh (strict nanoda) on a file
    # v7.8: forgetype.py builds the forged-type control C (genuine Quot.sound : False) and its sanity control C0
    # v7.9: the audit's tvariants.py (verbatim), further forgeries of C0
    cat > "$ADMIN/v/tvariants.py" <<'TVPY'
# tvariants.py C0 OUTDIR — rh-audit §T: further type/shape forgeries of standard axioms / quotient / compiler-trust
# axioms, each built from C0 (forgetype.py's sanity control). Structural (JSON). Prints name, bytes, sha256.
import hashlib, json, sys
src, out = sys.argv[1], sys.argv[2]
L = open(src, 'rb').read()[:-1].split(b'\n')
names = {0: ''}; maxin = 0; maxie = 0; consts = {}; ax = {}; qt = {}
for i, l in enumerate(L):
    if i == 0: continue
    o = json.loads(l)
    if 'in' in o:
        k = 'str' if 'str' in o else 'num'; d = o[k]; s = d['str'] if k == 'str' else str(d['i'])
        p = names[d['pre']]; names[o['in']] = (p + '.' if p else '') + s; maxin = max(maxin, o['in'])
    if 'ie' in o:
        maxie = max(maxie, o['ie'])
        if 'const' in o: consts[o['ie']] = o['const']
    if 'axiom' in o: ax[names[o['axiom']['name']]] = (i, o)
    if 'quot' in o: qt[o['quot']['kind']] = (i, o)
fe = [e for e, c in consts.items() if names[c['name']] == 'False' and c['us'] == []][0]
rev = {v: k for k, v in names.items()}
J = lambda o: json.dumps(o, separators=(',', ':')).encode()
def emit(tag, lines):
    b = b'\n'.join(lines) + b'\n'; open(f'{out}/{tag}.ndjson', 'wb').write(b)
    print('variant', tag, len(b), 'B sha256', hashlib.sha256(b).hexdigest())
def retype_axiom(n):
    i, o = ax[n]; a = dict(o['axiom']); a['type'] = fe; a['levelParams'] = []
    M = list(L); M[i] = J({'axiom': a}); return M
emit('P-propext-False', retype_axiom('propext'))
emit('K-choice-False', retype_axiom('Classical.choice'))
i, o = qt['ind']; q = dict(o['quot']); q['type'] = fe; q['levelParams'] = []; M = list(L); M[i] = J({'quot': q}); emit('Q-quotind-False', M)
def add_axiom(full):
    M = list(L); nn = maxin; pre = 0; acc = ''
    for comp in full.split('.'):
        acc = (acc + '.' if acc else '') + comp
        if acc in rev: pre = rev[acc]; continue
        nn += 1; M.append(J({'in': nn, 'str': {'pre': pre, 'str': comp}})); pre = nn
    M.append(J({'axiom': {'isUnsafe': False, 'levelParams': [], 'name': pre, 'type': fe}})); return M
emit('T-trustCompiler-False', add_axiom('Lean.trustCompiler'))
emit('R-ofReduceBool-False', add_axiom('Lean.ofReduceBool'))
TVPY
    cat > "$ADMIN/v/forgetype.py" <<'FT'
# forgetype.py SRC DST0 DST — v7.8 (REFEREE-8 M1) forged-type control: from the lean4export cone export of control
# RhAuditAx (axiom rhAuditAx : False; theorem rhAuditAx2 : False), make
#   C0 (DST0) = SRC without the axiom rhAuditAx and the theorem rhAuditAx2 records (the sanity control: genuine axioms only);
#   C  (DST)  = C0 with the GENUINE, correctly structured Quot.sound (Name.str (Name.str anonymous "Quot") "sound") given
#               the type False (no level parameters), plus an appended `theorem rhRefC : False := Quot.sound`.
# The axiom names in C are exactly propext, Classical.choice, Quot.sound with plain names: a name-only axiom check
# cannot tell C from C0; only a check of the axiom's type (con-ron's pinned quotient package; a digest reference) can.
# Located structurally (records parsed as JSON). Exit 0 iff each edit matched exactly once.
import hashlib, json, sys
src, dst0, dst = sys.argv[1], sys.argv[2], sys.argv[3]
raw = open(src, 'rb').read()
assert raw.endswith(b'\n')
L = raw[:-1].split(b'\n')
names = {0: ''}; npre = {}; axl = []; thl = []; consts = {}; maxin = 0; maxie = 0
for i, l in enumerate(L):
    if i == 0: continue
    o = json.loads(l)
    if 'in' in o:
        k = 'str' if 'str' in o else 'num'; d = o[k]; s = d['str'] if k == 'str' else str(d['i'])
        p = names[d['pre']]; names[o['in']] = (p + '.' if p else '') + s; npre[o['in']] = (d['pre'], k, s); maxin = max(maxin, o['in'])
    if 'ie' in o:
        maxie = max(maxie, o['ie'])
        if 'const' in o: consts[o['ie']] = o['const']
    if 'axiom' in o: axl.append((i, o['axiom']))
    if 'thm' in o: thl.append((i, o['thm']))
std = {'propext', 'Classical.choice', 'Quot.sound'}
odd = [(i, a) for i, a in axl if names[a['name']] not in std]
assert len(odd) == 1, odd
ai, ax = odd[0]
th = [(i, t) for i, t in thl if t['value'] in consts and consts[t['value']]['name'] == ax['name']]
assert len(th) == 1, th
ti, t = th[0]
# the genuine Quot.sound: two string components "Quot", "sound" under anonymous
qs = [(i, a) for i, a in axl if names[a['name']] == 'Quot.sound']
assert len(qs) == 1, qs
qi, qa = qs[0]
p1, k1, s1 = npre[qa['name']]; assert (k1, s1) == ('str', 'sound'), npre[qa['name']]
p0, k0, s0 = npre[p1]; assert (p0, k0, s0) == (0, 'str', 'Quot'), npre[p1]
# False: the type of axiom rhAuditAx (const False, no universes)
fe = ax['type']; assert fe in consts and names[consts[fe]['name']] == 'False' and consts[fe]['us'] == [], consts.get(fe)
C0 = [l for j, l in enumerate(L) if j not in (ai, ti)]
out0 = b'\n'.join(C0) + b'\n'
old = L[qi]
new = json.dumps({"axiom": {"isUnsafe": False, "levelParams": [], "name": qa['name'], "type": fe}}, separators=(',', ':')).encode()
C = [new if l == old else l for l in C0]
assert C.count(new) == 1 and C0.count(old) == 1
nn, ne = maxin + 1, maxie + 1
C.append(json.dumps({"in": nn, "str": {"pre": 0, "str": "rhRefC"}}, separators=(',', ':')).encode())
C.append(json.dumps({"const": {"name": qa['name'], "us": []}, "ie": ne}, separators=(',', ':')).encode())
C.append(json.dumps({"thm": {"all": [nn], "levelParams": [], "name": nn, "type": fe, "value": ne}}, separators=(',', ':')).encode())
out = b'\n'.join(C) + b'\n'
open(dst0, 'wb').write(out0); open(dst, 'wb').write(out)
print('forgetype input %d B sha256 %s; removed axiom %s (line %d) and theorem %s (line %d)'
      % (len(raw), hashlib.sha256(raw).hexdigest(), names[ax['name']], ai + 1, names[t['name']], ti + 1))
print('forgetype C0 %d B sha256 %s' % (len(out0), hashlib.sha256(out0).hexdigest()))
print('forgetype genuine Quot.sound (name index %d = Quot -> sound, line %d) given type False (expr %d), level params %s -> []; appended theorem rhRefC : False := Quot.sound (name %d, expr %d)'
      % (qa['name'], qi + 1, fe, qa['levelParams'], nn, ne))
print('forgetype C %d B sha256 %s' % (len(out), hashlib.sha256(out).hexdigest()))
FT
    cat > "$ADMIN/v/forgename.py" <<'FG'
# forgename.py SRC DST — v7.7 (AUDIT §R R-1) forged-name control: from the lean4export cone export of control RhAuditAx
# (axiom rhAuditAx : False; theorem rhAuditAx2 : False), make rh-audit's attack export "B": the single string component of
# the one non-standard axiom's name is replaced by "Quot.sound" (Name.str anonymous "Quot.sound", which renders like the
# real Quot.sound = Name.str (Name.str anonymous "Quot") "sound"), and the genuine Quot.sound axiom line is deleted.
# Exactly the audit's sed edit (r-name.sh), located structurally here. Exit 0 iff each edit matched exactly once.
import hashlib, json, sys
src, dst = sys.argv[1], sys.argv[2]
raw = open(src, 'rb').read()
L = raw.split(b'\n')
names = {0: ''}; rec = {}; axl = []
for i, l in enumerate(L):
    if not l or i == 0: continue
    o = json.loads(l)
    if 'in' in o:
        k = 'str' if 'str' in o else 'num'; d = o[k]; s = d['str'] if k == 'str' else str(d['i'])
        p = names[d['pre']]; names[o['in']] = (p + '.' if p else '') + s; rec[o['in']] = (d['pre'], k, s, i)
    elif 'axiom' in o:
        axl.append((i, o['axiom']['name']))
std = {'propext', 'Classical.choice', 'Quot.sound'}
odd = [(i, n) for i, n in axl if names[n] not in std]
gen = [(i, n) for i, n in axl if names[n] == 'Quot.sound']
assert len(odd) == 1 and len(gen) == 1, (odd, gen)
ai, an = odd[0]; pre, k, s, li = rec[an]
assert pre == 0 and k == 'str', rec[an]
old = b'"str":' + json.dumps(s).encode() + b'}'
assert L[li].count(old) == 1, L[li]
L[li] = L[li].replace(old, b'"str":"Quot.sound"}')
gi = gen[0][0]
assert L[gi].count(b'"name":%d,' % gen[0][1]) == 1, L[gi]
del L[gi]
out = b'\n'.join(L)
open(dst, 'wb').write(out)
print('forgename input %d B sha256 %s; axiom %s (name record line %d) renamed to the single component "Quot.sound"; genuine Quot.sound axiom line %d removed'
      % (len(raw), hashlib.sha256(raw).hexdigest(), s, li + 1, gi + 1))
print('forgename output %d B sha256 %s' % (len(out), hashlib.sha256(out).hexdigest()))
FG
    cat > "$ADMIN/v/nanoda-file.sh" <<'NF'
#!/bin/bash
# nanoda-file.sh ADMIN FILE THREADS [PPNAME...] — v7.7: nanoda-zst.sh (strict nanoda) on an export file (7g forged-name control)
A=$1; F=$2; shift 2
zstd -q -c -- "$F" | "$A/v/nanoda-zst.sh" "$A" "$@"; ps=("${PIPESTATUS[@]}")
echo "nanoda-file pipe status: zstd ${ps[0]} nanoda-zst ${ps[1]}"; [ "${ps[0]}" = 0 ] && [ "${ps[1]}" = 0 ]
NF
    chmod 755 "$ADMIN/v/nanoda-cone.sh" "$ADMIN/v/conron.sh" "$ADMIN/v/export-file.sh" "$ADMIN/v/conron-file.sh" "$ADMIN/v/conron-stream.sh" "$ADMIN/v/conron-pipe.sh" \
      "$ADMIN/v/export-zst.sh" "$ADMIN/v/nanoda-zst.sh" "$ADMIN/v/conron-zst.sh" "$ADMIN/v/expstream-zst.sh" "$ADMIN/v/nanoda-file.sh"
    # cr_class OUT RC (v7.3): outcome of a con-ron run from the wrapper's output (CRERR/CROUT = con-ron's stderr/stdout) and exit
    # code. A non-standard-axiom decline wins over a capacity line; a capacity decline must be con-ron's first decline line.
    # v7.8: con-ron's pinned standard axioms / quotient package declines (a standard axiom name with another
    # type or shape) and a sorryAx decline are axiom declines too: DECLINE-AXIOM (FAIL everywhere, also in 7k env)
    # v7.6: exit 1 is REJECT whatever the text: con-ron's documented contract ("1  rejected: a declaration
    # is invalid"); its frontend/preparation rejections print "invalid: ..." instead of "rejected: ..." (measured)
    # v7.9: allow-list. A decline is INFO-eligible only if it is con-ron's ONLY decline line and its message
    # is exactly one of: the 4 arena capacity texts (NOVERDICT-CAPACITY), or one of 6 fragment / resource-limit texts
    # (NOVERDICT-LIMIT; message followed by nothing, ' [at ...' or ' (--mode)'). Axiom, quotient, sorryAx, compiler-trust
    # (Lean.trustCompiler, ofReduceBool/ofReduceNat opaque pins) and unsafe-axiom declines anywhere in the output:
    # DECLINE-AXIOM. Every other decline (e.g. the Nat / Nat.div-mod pins, unsafe inductive, unknown texts, two declines):
    # DECLINE-UNLISTED. Texts = con-ron de06320f's M_* constants
    CR_AXRE='non-standard axiom|standard axiom shape mismatch|quotient soundness axiom mismatch|quotient declaration mismatch|quotient declaration before what it needs|use of the sorryAx axiom|unsupported Lean\.trustCompiler|unsupported compiler-trust|unsafe axiom'
    CR_CAPRE='arena: ((name|level|expr) constructor|level list) at capacity'
    CR_LIMRE='projection without a native entry|inferType beyond the supported fragment|whnf beyond the supported fragment|string literals before the String support declarations|projection on an indexed structure-like type|resource limit: fuel exhausted: level comparison'
    cr_class() { local o=$1 rc=$2 n f
      if [ "$rc" = 0 ] && grep -qE '^CR(ERR|OUT) con-ron: accepted [0-9]+ declarations' "$o"; then echo ACCEPT
      elif [ "$rc" = 1 ]; then echo REJECT
      elif [ "$rc" = 2 ] && grep -qE "^CR(ERR|OUT) con-ron: declined: ($CR_AXRE)" "$o"; then echo DECLINE-AXIOM
      elif [ "$rc" = 2 ]; then n=$(grep -cE '^CR(ERR|OUT) con-ron: declined: ' "$o" || true); f=$(grep -m1 -E '^CR(ERR|OUT) con-ron: declined: ' "$o" || true)
        if [ "$n" = 1 ] && [[ $f =~ ^CR(ERR|OUT)\ con-ron:\ declined:\ ($CR_CAPRE)[[:space:]]*$ ]]; then echo NOVERDICT-CAPACITY
        elif [ "$n" = 1 ] && [[ $f =~ ^CR(ERR|OUT)\ con-ron:\ declined:\ ($CR_LIMRE)(\ \[at\ .*|\ \(--[a-z-]+\).*)?[[:space:]]*$ ]]; then echo NOVERDICT-LIMIT
        else echo DECLINE-UNLISTED; fi
      elif [[ $rc =~ ^[0-9]+$ ]] && (( rc >= 128 )); then echo "NOVERDICT-SIGNAL-$((rc - 128))"
      else echo "NOVERDICT-ERROR-$rc"; fi; }
    # classifier self-test on synthetic outputs (message texts as in con-ron's source: driver.rs verdict_failure,
    # con-ron.rs frontend_exit, arena/store.rs M_*_CAP, kernel/trust_axioms.rs)
    install -d -o root -g root -m 755 "$VER/crst"; ST=ok
    while IFS='|' read -r cn rc want txt; do printf '%b\n' "$txt" > "$VER/crst/$cn"; got=$(cr_class "$VER/crst/$cn" "$rc")
      echo "cr_class self-test $cn rc=$rc: $got (want $want)" >> "$VER/crst.out"; [ "$got" = "$want" ] || ST=bad
    done <<'CRT'
acc|0|ACCEPT|CRERR con-ron: parse done: 5 fold records\nCRERR con-ron: accepted 5 declarations (--verified)
accout|0|ACCEPT|CROUT con-ron: accepted 5 declarations (--verified)
rej|1|REJECT|CRERR con-ron: rejected: application type mismatch [at def x, fold position 3] (--verified) t=0.1s
capE|2|NOVERDICT-CAPACITY|CRERR con-ron: declined: arena: expr constructor at capacity\nCRERR  [at def x, fold position 7] (--verified) t=1s
capN|2|NOVERDICT-CAPACITY|CRERR con-ron: declined: arena: name constructor at capacity\nCRERR  (--olean)
capL|2|NOVERDICT-CAPACITY|CRERR con-ron: declined: arena: level constructor at capacity
capLS|2|NOVERDICT-CAPACITY|CRERR con-ron: declined: arena: level list at capacity
ax|2|DECLINE-AXIOM|CRERR con-ron: declined: non-standard axiom (rhAuditAx); con-leche does not support such axioms at the moment [at axiom rhAuditAx, fold position 11] (--verified) t=0.1s
axcap|2|DECLINE-AXIOM|CRERR con-ron: declined: non-standard axiom (x\nCRERR con-ron: declined: arena: expr constructor at capacity
qsound|2|DECLINE-AXIOM|CRERR con-ron: declined: quotient soundness axiom mismatch [at axiom Quot.sound, fold position 8] (--verified) t=0.1s
qdecl|2|DECLINE-AXIOM|CRERR con-ron: declined: quotient declaration mismatch [at quot Quot, fold position 5]
shape|2|DECLINE-AXIOM|CRERR con-ron: declined: standard axiom shape mismatch [at axiom propext, fold position 9]
sorry|2|DECLINE-AXIOM|CRERR con-ron: declined: use of the sorryAx axiom [at thm x, fold position 4]
qsoundcap|2|DECLINE-AXIOM|CRERR con-ron: declined: arena: expr constructor at capacity\nCRERR con-ron: declined: quotient soundness axiom mismatch
capsecond|2|DECLINE-UNLISTED|CRERR con-ron: declined: not implemented: y\nCRERR con-ron: declined: arena: expr constructor at capacity
decl|2|DECLINE-UNLISTED|CRERR con-ron: declined: not implemented: something (--verified)
trust|2|DECLINE-AXIOM|CRERR con-ron: declined: unsupported Lean.trustCompiler shape [at axiom Lean.trustCompiler, fold position 452] (--verified) t=0.185s
reduceenv|2|DECLINE-AXIOM|CRERR con-ron: declined: unsupported compiler-trust axiom environment [at axiom Lean.ofReduceBool, fold position 452] (--verified) t=0.185s
reducedecl|2|DECLINE-AXIOM|CRERR con-ron: declined: unsupported compiler-trust opaque declaration [at opaque Lean.reduceBool, fold position 9] (--verified)
reducespell|2|DECLINE-AXIOM|CRERR con-ron: declined: unsupported compiler-trust opaque spelling: pin ground constants absent (--olean)
unsafeax|2|DECLINE-AXIOM|CRERR con-ron: declined: unsafe axiom (--verified)
qpreds|2|DECLINE-AXIOM|CRERR con-ron: declined: quotient declaration before what it needs [at quot Quot, fold position 2]
limtrust|2|DECLINE-AXIOM|CRERR con-ron: declined: projection without a native entry [at def x, fold position 3]\nCRERR con-ron: declined: unsupported Lean.trustCompiler shape
natop|2|DECLINE-UNLISTED|CRERR con-ron: declined: nonstandard structural Nat operation [at def Nat.add, fold position 40] (--verified)
natenv|2|DECLINE-UNLISTED|CRERR con-ron: declined: nonstandard structural Nat operation environment (--olean)
divmod|2|DECLINE-UNLISTED|CRERR con-ron: declined: unsupported Nat.div/mod spelling: no pin variant matched [at def Nat.div, fold position 41]
divenv|2|DECLINE-UNLISTED|CRERR con-ron: declined: unsupported Nat.div/mod environment (--verified)
unsafeind|2|DECLINE-UNLISTED|CRERR con-ron: declined: unsafe inductive declaration (--verified)
numparams|2|DECLINE-UNLISTED|CRERR con-ron: declined: inductive block whose type records disagree on numParams (--verified)
litshape|2|DECLINE-UNLISTED|CRERR con-ron: declined: a declaration at a literal's name with another shape () [at def Nat, fold position 1]
noentry|2|NOVERDICT-LIMIT|CRERR con-ron: declined: projection without a native entry [at def x, fold position 3] (--verified) t=1s
infer|2|NOVERDICT-LIMIT|CRERR con-ron: declined: inferType beyond the supported fragment [at thm x, fold position 4] (--verified) t=1s
whnf|2|NOVERDICT-LIMIT|CRERR con-ron: declined: whnf beyond the supported fragment (--olean)
str|2|NOVERDICT-LIMIT|CRERR con-ron: declined: string literals before the String support declarations [at def s, fold position 5] (--verified)
iproj|2|NOVERDICT-LIMIT|CRERR con-ron: declined: projection on an indexed structure-like type [at def p, fold position 6] (--verified)
fuel|2|NOVERDICT-LIMIT|CRERR con-ron: declined: resource limit: fuel exhausted: level comparison [at def l, fold position 7] (--verified)
limbare|2|NOVERDICT-LIMIT|CRERR con-ron: declined: projection without a native entry
limsuffix|2|DECLINE-UNLISTED|CRERR con-ron: declined: projection without a native entry for x [at def x, fold position 3]
limprefix|2|DECLINE-UNLISTED|CRERR con-ron: declined: not a projection without a native entry
limtwo|2|DECLINE-UNLISTED|CRERR con-ron: declined: projection without a native entry [at def x, fold position 3]\nCRERR con-ron: declined: inferType beyond the supported fragment
captwo|2|DECLINE-UNLISTED|CRERR con-ron: declined: arena: expr constructor at capacity\nCRERR con-ron: declined: arena: name constructor at capacity
capsuffix|2|DECLINE-UNLISTED|CRERR con-ron: declined: arena: expr constructor at capacity [at def x, fold position 7]
sig9|137|NOVERDICT-SIGNAL-9|
sig15|143|NOVERDICT-SIGNAL-15|CRERR con-ron: parse done: 5 fold records
acc1|1|REJECT|CRERR con-ron: accepted 5 declarations (--verified)
inv1|1|REJECT|CRERR con-ron: invalid: recursor True.rec declares 2 minor premises; the block has 1 constructors
inv2|1|REJECT|CRERR con-ron: invalid: constructor True.intro declares 1 fields at 0 parameters; its type has 0 binders
rej1bare|1|REJECT|
acc0rej|0|NOVERDICT-ERROR-0|CRERR con-ron: rejected: x
err3|3|NOVERDICT-ERROR-3|CRERR con-ron: the checking thread died
CRT
    tee -a "$V" < "$VER/crst.out"
    chk "7k con-ron outcome classifier self-test (accept / reject, v7.6: every exit 1 incl. 'invalid:' and no text / 4 capacity kinds / axiom decline, also with a capacity line; v7.8: quotient soundness / quotient declaration / standard axiom shape / sorryAx declines = DECLINE-AXIOM / signals / inconsistent exit codes; v7.9 (AUDIT §T T-1): compiler-trust / Lean.trustCompiler / unsafe axiom / quotient-order = DECLINE-AXIOM, the 6 listed limits as only decline = NOVERDICT-LIMIT, every other decline (Nat pins, unsafe inductive, unknown text, suffix/prefix, two declines) = DECLINE-UNLISTED)" [ "$ST" = ok ]
    # v7.6: 7k env outcome = con-ron's own exit code as conron.sh reports it for module M ("con-ron --verified
    # --olean M exit N (" ; anchored on M, so con-ron's output text cannot supply it); no such line = the sandbox unit was
    # stopped before the wrapper reported (time cap RuntimeMaxSec = CONRON_ENV_SEC, OOM kill with OOMPolicy=stop; systemd-run
    # then returns 1, measured, so the unit's exit code is not used)
    # v7.7: no report -> systemd's own result for the unit (3rd argument, from unit_fail_result): only
    # timeout (RuntimeMaxSec) and oom-kill (OOMPolicy=stop) are resource limits; anything else (signal, exit-code, none) is not
    cr_olean_class() { local x; x=$(sed -nE "s/^con-ron --verified --olean $2 exit ([0-9]+) \(.*/\1/p" "$1" | head -1)
      if [ -n "$x" ]; then cr_class "$1" "$x"
      else case ${3:-none} in timeout) echo NOVERDICT-NOREPORT-TIMEOUT;; oom-kill) echo NOVERDICT-NOREPORT-OOM;; *) echo "NOVERDICT-NOREPORT-${3:-none}";; esac; fi; }
    # unit_fail_result NAME SINCE_EPOCH (v7.7): UNIT_RESULT of PID 1's last "Failed with result" entry (MESSAGE_ID d9b373ed...,
    # SD_MESSAGE_UNIT_FAILURE_RESULT) for rh-repro-NAME.service since SINCE (_PID=1: not forgeable by the build user);
    # "success" if only "Deactivated successfully" (7ad2d189...) is there; waits up to 10 s for the journal; else "none"
    unit_fail_result() { local i x; for i in 1 2 3 4 5 6 7 8 9 10; do
        x=$(journalctl -q --no-pager -o json _PID=1 UNIT="rh-repro-$1.service" --since "@$2" 2>/dev/null | python3 -I -c 'import json, sys
r = ""
for l in sys.stdin:
    try: e = json.loads(l)
    except ValueError: continue
    m = e.get("MESSAGE_ID")
    if m == "d9b373ed55a64feb8242e02dbe79a49c": r = e.get("UNIT_RESULT") or "unknown"
    elif m == "7ad2d189f7e94e70a38c781354912448" and not r: r = "success"
print(r)' || true)
        if [ -n "$x" ]; then echo "$x"; return 0; fi; sleep 1; done; echo none; }
    # env_policy CLASS: the rule for an informational 7k env (Main). INFO only where con-ron stopped for a resource limit or an
    # unsupported feature; a rejection, an axiom decline, exit 3 (malformed input / IO error / checking thread died — no
    # legitimate cause on our own build's .olean files: INVESTIGATE), another signal (6 = abort, e.g. stack overflow or
    # panic; 11) or an inconsistent exit code is a FAIL
    # v7.9: INFO only for the allow-listed declines (NOVERDICT-CAPACITY / NOVERDICT-LIMIT); DECLINE-UNLISTED FAILs
    env_policy() { case $1 in ACCEPT) echo ACCEPT;; NOVERDICT-CAPACITY|NOVERDICT-LIMIT|NOVERDICT-SIGNAL-9|NOVERDICT-SIGNAL-15|NOVERDICT-NOREPORT-TIMEOUT|NOVERDICT-NOREPORT-OOM) echo INFO;; *) echo FAIL;; esac; }
    ST=ok; for x in ACCEPT:ACCEPT REJECT:FAIL DECLINE-AXIOM:FAIL DECLINE-UNLISTED:FAIL NOVERDICT-DECLINED:FAIL NOVERDICT-CAPACITY:INFO NOVERDICT-LIMIT:INFO NOVERDICT-SIGNAL-9:INFO NOVERDICT-SIGNAL-15:INFO NOVERDICT-NOREPORT-TIMEOUT:INFO NOVERDICT-NOREPORT-OOM:INFO NOVERDICT-NOREPORT-signal:FAIL NOVERDICT-NOREPORT-exit-code:FAIL NOVERDICT-NOREPORT-success:FAIL NOVERDICT-NOREPORT-none:FAIL NOVERDICT-ERROR-3:FAIL NOVERDICT-ERROR-0:FAIL NOVERDICT-ERROR-4:FAIL NOVERDICT-SIGNAL-6:FAIL NOVERDICT-SIGNAL-11:FAIL; do
      g=$(env_policy "${x%%:*}"); echo "7k env policy self-test ${x%%:*}: $g (want ${x#*:})" >> "$VER/envpol.out"; [ "$g" = "${x#*:}" ] || ST=bad; done
    # fake con-ron binaries run through the real wrapper conron.sh in a sandbox, classified as 7k env does
    declare -A FCR=([invalid]="echo 'con-ron: invalid: recursor True.rec declares 2 minor premises; the block has 1 constructors' >&2; exit 1"
      [err3]="echo 'con-ron: the checking thread died' >&2; exit 3" [capacity]="echo 'con-ron: declined: arena: expr constructor at capacity' >&2; exit 2"
      [timeout]="exec sleep 120" [killwrap]="kill -KILL 0"
      [trust]="echo 'con-ron: declined: unsupported Lean.trustCompiler shape [at axiom Lean.trustCompiler, fold position 452] (--olean)' >&2; exit 2"
      [natop]="echo 'con-ron: declined: nonstandard structural Nat operation [at def Nat.add, fold position 40] (--olean)' >&2; exit 2"
      [limit]="echo 'con-ron: declined: inferType beyond the supported fragment [at thm x, fold position 4] (--olean)' >&2; exit 2")
    declare -A FCW=([invalid]=REJECT:FAIL [err3]=NOVERDICT-ERROR-3:FAIL [capacity]=NOVERDICT-CAPACITY:INFO [timeout]=NOVERDICT-NOREPORT-TIMEOUT:INFO [killwrap]=NOVERDICT-NOREPORT-signal:FAIL
      [trust]=DECLINE-AXIOM:FAIL [natop]=DECLINE-UNLISTED:FAIL [limit]=NOVERDICT-LIMIT:INFO)
    for m in invalid err3 capacity timeout killwrap trust natop limit; do install -d -o root -g root -m 755 "$VER/fakecr/$m/bin"
      printf '#!/bin/bash\n# fake con-ron (step 7 self-test, v7.6)\n%s\n' "${FCR[$m]}" > "$VER/fakecr/$m/bin/con-ron"; chmod 755 "$VER/fakecr/$m/bin/con-ron"
      r=0; t0=$(date +%s); SBX_SEC=$([ $m = timeout ] && echo 5 || echo infinity) run "fcr-$m" "" "$ADMIN/v/conron.sh" "$VER/fakecr/$m" /nonexistent 1 Main > "$VER/fcr-$m.out" 2>&1 || r=$?
      c=$(cr_olean_class "$VER/fcr-$m.out" Main "$(unit_fail_result "fcr-$m" "$t0")"); g=$(env_policy "$c")
      echo "7k env policy self-test, fake con-ron '$m' through conron.sh: unit exit $r, class $c, policy $g (want ${FCW[$m]})" >> "$VER/envpol.out"; [ "$c:$g" = "${FCW[$m]}" ] || ST=bad; done
    tee -a "$V" < "$VER/envpol.out"
    chk "7k env policy self-test (v7.6, AUDIT §Q Q-1): reject / axiom decline / exit 3 / other signals / inconsistent exits FAIL; capacity / (v7.9) listed limit decline / SIGKILL / SIGTERM INFO; v7.7 (AUDIT §R R-3): no report INFO only if systemd says timeout / oom-kill; fake con-ron 'invalid:' exit 1 -> FAIL, exit 3 -> FAIL, capacity -> INFO, time cap -> INFO, wrapper killed (no report, result signal) -> FAIL; v7.9 (AUDIT §T T-1): DECLINE-UNLISTED FAIL, NOVERDICT-LIMIT INFO; fake con-ron Lean.trustCompiler decline -> FAIL, Nat-pin decline -> FAIL, listed fragment limit -> INFO" [ "$ST" = ok ]
    NJ=$(( NCPU < 32 ? NCPU : 32 ))
    # negn_ok M R MSG: the control's export succeeded (lean4export exit 0; tee's status is not required: nanoda may stop
    # reading early), nanoda exited non-zero (R = the
    # script's exit) and nanoda's own output (read as the build user) contains MSG
    negn_ok() { local m=$1 r=$2 msg=$3 o=$VER/neg-nanoda-$1.out
      [ "$r" != 0 ] && grep -qE "^lean4export $m -- .*: exit 0, " "$o" && grep -qE '^pipe status: lean4export 0 tee [0-9]+ nanoda [1-9][0-9]* ' "$o" \
        && bu_cat "$VER/sb/negn-$m/nanoda.err" "$VER/sb/negn-$m/nanoda.out" 2>/dev/null | grep -qF -- "$msg"; }
    declare -A NMSG=([RhAuditBad]='assertion failed: self.def_eq' [RhAuditRejD]='unpermitted axiom "rhAuditRejD"')
    declare -A CMSG=([RhAuditBad]='rejected: type mismatch' [RhAuditRejD]='non-standard axiom')
    for m in RhAuditBad RhAuditRejD; do
      r=0; run "negn-$m" "$NEG" "$ADMIN/v/nanoda-cone.sh" "$ADMIN" . 4 "$m" "${m,}2" > "$VER/neg-nanoda-$m.out" 2>&1 || r=$?
      { grep -E '^(lean4export|axscan|nanoda|pipe status)' "$VER/neg-nanoda-$m.out" || true; } | cut -c1-400 | tee -a "$V"
      chk "7g nanoda (strict) REFUSES control $m: export exit 0, nanoda exit != 0, reason '${NMSG[$m]}'" negn_ok "$m" "$r" "${NMSG[$m]}"
      r=0; run "negr-$m" "$NEG" "$ADMIN/v/conron.sh" "$ADMIN" "$NEG:$TC/lib/lean" 4 "$m" > "$VER/neg-conron-$m.out" 2>&1 || r=$?
      { grep '^con-ron' "$VER/neg-conron-$m.out" || true; } | cut -c1-400 | tee -a "$V"
      chk "7g con-ron REFUSES control $m: exit != 0, reason '${CMSG[$m]}'" bash -c "[ $r != 0 ] && grep -qF -- '${CMSG[$m]}' '$VER/neg-conron-$m.out'"
    done
    run negd3 "$NEG" "$ADMIN/bin/depcone" --import RhAuditRejD --roots-of-module RhAuditRejD --out "$VER/sb/negd3/neg3" > "$VER/neg3-depcone.out" 2>&1 || true
    { grep 'AXIOM-CHECK' "$VER/neg3-depcone.out" || true; } | tee -a "$V"
    chk "7g own axiom walk flags control 3 (UNEXPECTED rhAuditRejD)" grep -q 'AXIOM-CHECK (own walk, not a kernel check): UNEXPECTED.*rhAuditRejD' "$VER/neg3-depcone.out"
    # v7.3 7g export route (the route of 7k cone): con-ron on lean4export files
    crlines() { { grep -E '^(export-file|mod1|conron-file|conron-pipe|con-ron --verified|CR(ERR|OUT) con-ron: (parse done|accepted|rejected|declined|check done))' "$1" || true; } | cut -c1-400 | tee -a "$V"; }
    xe=0; run xstmt "$LP_ARCH" "$ADMIN/v/export-file.sh" "$ADMIN" "$VER/sb/xstmt/stmt.ndjson" Statements $STMT_RC > "$VER/xstmt.out" 2>&1 || xe=$?; crlines "$VER/xstmt.out"
    XS=$VER/sb/xstmt/stmt.ndjson
    chk "7g export route: lean4export file of the Statements cone = the pinned reference ($STMT_EXPORT_BYTES B, sha256 $STMT_EXPORT_SHA)" \
      bash -c "[ $xe = 0 ] && grep -qE '^export-file Statements -- $STMT_RC \(\+ built-ins\): exit 0, $STMT_EXPORT_BYTES B, sha256 $STMT_EXPORT_SHA, ' '$VER/xstmt.out'"
    # v7.6: reference for 7j's expstream stage = expstream --emit-ref on this pinned file (sandboxed),
    # copied root-owned read-only to $VER/stmt-ref.txt; expstream.py itself is sha256-pinned
    chk "7j/7g expstream.py = the pinned file (v7.7: v2 with the name-structure check, sha256 $EXPSTREAM_SHA, rh-audit AUDIT §R)" bash -c "echo '$EXPSTREAM_SHA  $ADMIN/lean/expstream.py' | sha256sum -c --quiet --strict"
    SREF=$VER/stmt-ref.txt
    xr=0; run xref "" /usr/bin/time -f 'wall %e s maxrss %M kB' /usr/bin/python3 -I "$ADMIN/lean/expstream.py" "$XS" --emit-ref "$VER/sb/xref/stmt-ref.txt" --allowed-axioms propext,Classical.choice,Quot.sound > "$VER/xref.out" 2>&1 || xr=$?
    { grep -E '^(lines|AXIOMS|NONPLAIN|NAMES_PLAIN|emitted|EXPSTREAM|wall)' "$VER/xref.out" || true; } | sed 's/^/expstream reference: /' | cut -c1-400 | tee -a "$V"
    bu_cat "$VER/sb/xref/stmt-ref.txt" > "$SREF" 2>/dev/null || : > "$SREF"; chmod 444 "$SREF"
    SRS=$(sha256sum < "$SREF" | cut -c1-64)
    chk "7g expstream reference from the pinned Statements cone export: exit 0, emitted $STMT_NDECL digests, fingerprint(all) $STMT_REF_FP, v7.7: 0 non-plain declared names (NAMES_PLAIN YES); installed root-owned read-only as $SREF ($(wc -l < "$SREF") lines, sha256 $SRS = pinned $STMT_REF_SHA)" \
      bash -c "[ $xe = 0 ] && [ $xr = 0 ] && grep -qE '^emitted $STMT_NDECL digests to .*; fingerprint\(all\) $STMT_REF_FP\$' '$VER/xref.out' && grep -qxF 'NONPLAIN declared names 0 []' '$VER/xref.out' && grep -qxF 'NAMES_PLAIN YES' '$VER/xref.out' && [ '$SRS' = '$STMT_REF_SHA' ]"
    if [ "${RH_TEST_MODIFY_REF:-0}" = 1 ]; then python3 -I - "$SREF" <<'MR' | tee -a "$V"
import sys
p = sys.argv[1]; L = open(p, encoding="utf-8").read().split("\n"); n = 0
for i, l in enumerate(L):
    if l.startswith("RiemannHypothesis "):
        name, d = l.rsplit(" ", 1); nd = ("0" if d[0] != "0" else "1") + d[1:]; L[i] = name + " " + nd; n += 1
        print("TEST KNOB RH_TEST_MODIFY_REF=1: expstream reference entry RiemannHypothesis changed %s -> %s (expected: the expstream identity check FAILs)" % (d[:16], nd[:16]))
open(p, "w", encoding="utf-8").write("\n".join(L))
if n != 1: print("TEST KNOB RH_TEST_MODIFY_REF=1: entry not found")
MR
    fi
    r=0; run xcr-stmt "" "$ADMIN/v/conron-file.sh" "$ADMIN" "$XS" "$STMT_EXPORT_BYTES" "$STMT_EXPORT_SHA" 4 0 > "$VER/xcr-stmt.out" 2>&1 || r=$?; crlines "$VER/xcr-stmt.out"
    XC=$(cr_class "$VER/xcr-stmt.out" "$r"); XN=$(sed -nE 's/^CR(ERR|OUT) con-ron: accepted ([0-9]+) declarations.*/\2/p' "$VER/xcr-stmt.out")
    chk "7g export route: con-ron ACCEPTS the Statements cone export with $CONRON_STMT_CONE_N records (got $XC, ${XN:-none})" [ "$XC:${XN:-x}" = "ACCEPT:$CONRON_STMT_CONE_N" ]
    xm=0; run xmod1 "" /usr/bin/python3 -I "$ADMIN/v/mod1.py" "$XS" "$VER/sb/xmod1/mod1.ndjson" > "$VER/xmod1.out" 2>&1 || xm=$?; crlines "$VER/xmod1.out"
    r=0; run xcr-mod1 "" "$ADMIN/v/conron-file.sh" "$ADMIN" "$VER/sb/xmod1/mod1.ndjson" "$STMT_EXPORT_BYTES" "$STMT_MOD1_SHA" 4 0 > "$VER/xcr-mod1.out" 2>&1 || r=$?; crlines "$VER/xcr-mod1.out"
    XC=$(cr_class "$VER/xcr-mod1.out" "$r")
    chk "7g export route: con-ron REJECTS the Statements cone export with one app node's fn/arg exchanged (sha256 $STMT_MOD1_SHA): exit 1, 'rejected: application type mismatch' (got $XC)" \
      bash -c "[ $xm = 0 ] && [ $r = 1 ] && [ '$XC' = REJECT ] && grep -q '^CRERR con-ron: rejected: application type mismatch' '$VER/xcr-mod1.out'"
    # v7.4 pipe route (the route of 7k cone): the same two files through a pipe into the fifo-patched con-ron
    r=0; run xpcr-stmt "" "$ADMIN/v/conron-pipe.sh" "$ADMIN" "$XS" "$STMT_EXPORT_BYTES" "$STMT_EXPORT_SHA" 4 > "$VER/xpcr-stmt.out" 2>&1 || r=$?; crlines "$VER/xpcr-stmt.out"
    XC=$(cr_class "$VER/xpcr-stmt.out" "$r"); XN=$(sed -nE 's/^CR(ERR|OUT) con-ron: accepted ([0-9]+) declarations.*/\2/p' "$VER/xpcr-stmt.out")
    chk "7g pipe route: con-ron reading a pipe ACCEPTS the Statements cone export with $CONRON_STMT_CONE_N records (got $XC, ${XN:-none})" \
      bash -c "[ '$XC:${XN:-x}' = 'ACCEPT:$CONRON_STMT_CONE_N' ] && grep -qE '^con-ron --verified PIPE exit 0 \(cat 0; ' '$VER/xpcr-stmt.out'"
    r=0; run xpcr-mod1 "" "$ADMIN/v/conron-pipe.sh" "$ADMIN" "$VER/sb/xmod1/mod1.ndjson" "$STMT_EXPORT_BYTES" "$STMT_MOD1_SHA" 4 > "$VER/xpcr-mod1.out" 2>&1 || r=$?; crlines "$VER/xpcr-mod1.out"
    XC=$(cr_class "$VER/xpcr-mod1.out" "$r")
    chk "7g pipe route: con-ron reading a pipe REJECTS the one-node modification (sha256 $STMT_MOD1_SHA): exit 1, 'rejected: application type mismatch' (got $XC)" \
      bash -c "[ $xm = 0 ] && [ $r = 1 ] && [ '$XC' = REJECT ] && grep -q '^CRERR con-ron: rejected: application type mismatch' '$VER/xpcr-mod1.out'"
    RUN_RW="$VER/sb/xstmt $VER/sb/xmod1" run xclean "" /bin/rm -f -- "$XS" "$VER/sb/xmod1/mod1.ndjson" || bad "7g export route: could not remove the two export files"
    declare -A XMSG=([RhAuditBad]='rejected: type mismatch' [RhAuditAx]='declined: non-standard axiom (rhAuditAx)' [RhAuditRejD]='declined: non-standard axiom (rhAuditRejD)')
    declare -A XCLS=([RhAuditBad]=REJECT [RhAuditAx]=DECLINE-AXIOM [RhAuditRejD]=DECLINE-AXIOM)
    for m in RhAuditBad RhAuditAx RhAuditRejD; do
      xe=0; run "xexp-$m" "$NEG" "$ADMIN/v/export-file.sh" "$ADMIN" "$VER/sb/xexp-$m/$m.ndjson" "$m" "${m,}2" > "$VER/xexp-$m.out" 2>&1 || xe=$?; crlines "$VER/xexp-$m.out"
      XB=$(sed -nE "s/^export-file $m -- .*: exit 0, ([0-9]+) B, sha256 ([0-9a-f]{64}), .*/\1 \2/p" "$VER/xexp-$m.out")
      r=0; run "xcr-$m" "" "$ADMIN/v/conron-file.sh" "$ADMIN" "$VER/sb/xexp-$m/$m.ndjson" ${XB:-0 none} 4 0 > "$VER/xcr-$m.out" 2>&1 || r=$?; crlines "$VER/xcr-$m.out"
      XC=$(cr_class "$VER/xcr-$m.out" "$r")
      chk "7g export route: con-ron refuses the cone export of control $m (lean4export exit 0; $XC = ${XCLS[$m]}, '${XMSG[$m]}')" \
        bash -c "[ $xe = 0 ] && [ -n '$XB' ] && [ '$XC' = '${XCLS[$m]}' ] && grep -qF -- 'CRERR con-ron: ${XMSG[$m]}' '$VER/xcr-$m.out'"
    done
    # v7.7 forged-name control: the audit's attack export B = control RhAuditAx's cone export with the axiom's
    # one name component replaced by "Quot.sound" and the genuine Quot.sound removed. Its rendered axiom list reads exactly
    # the 3 standard axioms; expstream v2 must FAIL it on name structure, con-ron must decline it (structural axiom
    # check, required on Main in 7k cone); nanoda's result is reported only (its whitelist compares rendered names)
    FF=$VER/sb/xforge/forged.ndjson
    xf=0; run xforge "" /usr/bin/python3 -I "$ADMIN/v/forgename.py" "$VER/sb/xexp-RhAuditAx/RhAuditAx.ndjson" "$FF" > "$VER/xforge.out" 2>&1 || xf=$?
    { grep '^forgename' "$VER/xforge.out" || true; } | cut -c1-400 | tee -a "$V"
    chk "7g forged-name control (v7.7, AUDIT §R R-1): RhAuditAx's cone export with axiom rhAuditAx renamed to the single name component \"Quot.sound\" and the genuine Quot.sound removed = rh-audit's attack export B ($FORGED_BYTES B, sha256 $FORGED_SHA)" \
      bash -c "[ $xf = 0 ] && grep -qxF 'forgename output $FORGED_BYTES B sha256 $FORGED_SHA' '$VER/xforge.out'"
    xr=0; run xforge-exps "" /usr/bin/python3 -I "$ADMIN/lean/expstream.py" "$FF" --allowed-axioms propext,Classical.choice,Quot.sound > "$VER/xforge-exps.out" 2>&1 || xr=$?
    { grep -E '^(AXIOMS|NONPLAIN|NAMES_PLAIN|EXPSTREAM)' "$VER/xforge-exps.out" || true; } | sed 's/^/forged-name control expstream: /' | cut -c1-400 | tee -a "$V"
    fx_exps() { local o=$VER/xforge-exps.out; [ "$xr" = 1 ] && grep -qxF "AXIOMS 3 ['Classical.choice', 'Quot.sound', 'propext']" "$o" && grep -qxF 'AXIOMS_ALLOWED YES' "$o" \
      && grep -qxF "NAMES_PLAIN NO non-plain axiom/REF/expect names=[\"'Quot.sound'\"]" "$o" && grep -qxF 'EXPSTREAM_VERDICT=FAIL' "$o"; }
    chk "7g forged-name control: expstream v2 FAILS it (exit 1, NAMES_PLAIN NO 'Quot.sound'), although its rendered axiom list is exactly the 3 standard axioms (AXIOMS 3, AXIOMS_ALLOWED YES: the forgery fools a rendered-name check)" fx_exps
    r=0; run xforge-cr "" "$ADMIN/v/conron-file.sh" "$ADMIN" "$FF" "$FORGED_BYTES" "$FORGED_SHA" 4 0 > "$VER/xforge-cr.out" 2>&1 || r=$?; crlines "$VER/xforge-cr.out"
    XC=$(cr_class "$VER/xforge-cr.out" "$r")
    chk "7g forged-name control: con-ron declines it (DECLINE-AXIOM, 'declined: non-standard axiom («Quot.sound»)'; got $XC)" \
      bash -c "[ '$XC' = DECLINE-AXIOM ] && grep -qF -- 'CRERR con-ron: declined: non-standard axiom («Quot.sound»)' '$VER/xforge-cr.out'"
    r=0; run xforge-nd "" "$ADMIN/v/nanoda-file.sh" "$ADMIN" "$FF" 2 rhAuditAx2 > "$VER/xforge-nd.out" 2>&1 || r=$?
    echo "INFO 7g forged-name control: nanoda strict exit $r: $(grep -m1 '^nanoda (strict) exit' "$VER/xforge-nd.out" | cut -c1-300) (AUDIT §R R-1: nanoda's permitted_axioms compares rendered names; nanoda is not counted as an axiom check)" | tee -a "$V"
    # v7.8: axscan v2 renders a non-plain axiom name as «NONPLAIN»<json>, never as a plain name
    xa=0; run xforge-ax "" /usr/bin/python3 -I "$ADMIN/lean/axscan.py" "$FF" > "$VER/xforge-ax.out" 2>&1 || xa=$?
    { grep '^AXIOMS' "$VER/xforge-ax.out" || true; } | sed 's/^/forged-name control axscan: /' | cut -c1-400 | tee -a "$V"
    fx_ax() { [ "$xa" = 0 ] && grep -qxF "AXIOMS 3 ['Classical.choice', 'propext', '«NONPLAIN»\"Quot.sound\"']" "$VER/xforge-ax.out"; }
    chk "7g forged-name control: axscan v2 (v7.8, AUDIT §S) renders the forged axiom as non-plain: exit 0, AXIOMS 3 ['Classical.choice', 'propext', '«NONPLAIN»\"Quot.sound\"']" fx_ax
    # v7.8 forged-type control: the GENUINE, correctly structured Quot.sound (Quot -> sound) with type False,
    # plus theorem rhRefC : False := Quot.sound (C), and the same export without the non-standard axiom (C0, sanity control).
    # Every axiom name in C is plain and standard: name-only checks (nanoda's whitelist, axscan, expstream's axiom list)
    # accept it (measured). Required: con-ron (pins the 3 axioms' names AND types) declines it, and expstream's reference
    # identity (digests include types) against C0's own reference finds exactly Quot.sound different
    FT0=$VER/sb/xforget/C0.ndjson; FTC=$VER/sb/xforget/C.ndjson
    xf=0; run xforget "" /usr/bin/python3 -I "$ADMIN/v/forgetype.py" "$VER/sb/xexp-RhAuditAx/RhAuditAx.ndjson" "$FT0" "$FTC" > "$VER/xforget.out" 2>&1 || xf=$?
    { grep '^forgetype' "$VER/xforget.out" || true; } | cut -c1-400 | tee -a "$V"
    chk "7g forged-type control (v7.8, REFEREE-8 M1): from RhAuditAx's cone export: C0 = without rhAuditAx / rhAuditAx2 ($FORGEDT_C0_BYTES B, sha256 $FORGEDT_C0_SHA); C = C0 with the genuine Quot.sound given type False + theorem rhRefC : False := Quot.sound ($FORGEDT_BYTES B, sha256 $FORGEDT_SHA) (both = REFEREE-8 E5)" \
      bash -c "[ $xf = 0 ] && grep -qxF 'forgetype C0 $FORGEDT_C0_BYTES B sha256 $FORGEDT_C0_SHA' '$VER/xforget.out' && grep -qxF 'forgetype C $FORGEDT_BYTES B sha256 $FORGEDT_SHA' '$VER/xforget.out'"
    r=0; run xforget-cr0 "" "$ADMIN/v/conron-file.sh" "$ADMIN" "$FT0" "$FORGEDT_C0_BYTES" "$FORGEDT_C0_SHA" 4 0 > "$VER/xforget-cr0.out" 2>&1 || r=$?; crlines "$VER/xforget-cr0.out"
    XC=$(cr_class "$VER/xforget-cr0.out" "$r")
    chk "7g forged-type control, sanity C0: con-ron ACCEPTS it (got $XC)" [ "$XC" = ACCEPT ]
    r=0; run xforget-cr "" "$ADMIN/v/conron-file.sh" "$ADMIN" "$FTC" "$FORGEDT_BYTES" "$FORGEDT_SHA" 4 0 > "$VER/xforget-cr.out" 2>&1 || r=$?; crlines "$VER/xforget-cr.out"
    XC=$(cr_class "$VER/xforget-cr.out" "$r")
    chk "7g forged-type control: con-ron declines C (exit 2, 'declined: quotient soundness axiom mismatch'; v7.8 class DECLINE-AXIOM, got $XC)" \
      bash -c "[ $r = 2 ] && [ '$XC' = DECLINE-AXIOM ] && grep -qF -- 'CRERR con-ron: declined: quotient soundness axiom mismatch' '$VER/xforget-cr.out'"
    xr=0; run xforget-ref "" /usr/bin/python3 -I "$ADMIN/lean/expstream.py" "$FT0" --emit-ref "$VER/sb/xforget-ref/C0-ref.txt" --allowed-axioms propext,Classical.choice,Quot.sound > "$VER/xforget-ref.out" 2>&1 || xr=$?
    { grep -E '^(AXIOMS|NAMES_PLAIN|emitted|EXPSTREAM)' "$VER/xforget-ref.out" || true; } | sed 's/^/forged-type control C0 reference: /' | cut -c1-300 | tee -a "$V"
    bu_cat "$VER/sb/xforget-ref/C0-ref.txt" > "$VER/forget-C0-ref.txt" 2>/dev/null || : > "$VER/forget-C0-ref.txt"; chmod 444 "$VER/forget-C0-ref.txt"
    chk "7g forged-type control, sanity C0: expstream exit 0, PASS, its reference emitted ($(wc -l < "$VER/forget-C0-ref.txt") lines; root-owned read-only copy $VER/forget-C0-ref.txt)" \
      bash -c "[ $xr = 0 ] && grep -qxF 'EXPSTREAM_VERDICT=PASS' '$VER/xforget-ref.out' && grep -qE '^emitted [0-9]+ digests to ' '$VER/xforget-ref.out' && [ -s '$VER/forget-C0-ref.txt' ]"
    xr=0; run xforget-exr "" /usr/bin/python3 -I "$ADMIN/lean/expstream.py" "$FTC" --ref "$VER/forget-C0-ref.txt" --allowed-axioms propext,Classical.choice,Quot.sound > "$VER/xforget-exr.out" 2>&1 || xr=$?
    { grep -E '^(AXIOMS|NAMES_PLAIN|REF constants|DIFF|MISSING|EXPSTREAM)' "$VER/xforget-exr.out" || true; } | head -8 | sed 's/^/forged-type control expstream --ref C0: /' | cut -c1-300 | tee -a "$V"
    OFR=$(grep -m1 '^REF constants' "$VER/xforget-exr.out" | cut -c1-160 || true)
    ft_ref() { local o=$VER/xforget-exr.out; [ "$xr" = 1 ] && grep -qE '^REF constants [0-9]+: identical in input [0-9]+  DIFFERENT 1  MISSING 0$' "$o" \
      && [ "$(grep -c '^DIFF ' "$o")" = 1 ] && grep -qxF 'DIFF Quot.sound' "$o" && grep -qxF 'EXPSTREAM_VERDICT=FAIL' "$o"; }
    chk "7g forged-type control: expstream --ref (C0's reference) FAILS C: exit 1, DIFFERENT 1 = Quot.sound, MISSING 0 (observed: ${OFR:-no REF line})" ft_ref
    xr=0; run xforget-exs "" /usr/bin/python3 -I "$ADMIN/lean/expstream.py" "$FTC" --allowed-axioms propext,Classical.choice,Quot.sound > "$VER/xforget-exs.out" 2>&1 || xr=$?
    echo "INFO 7g forged-type control: expstream WITHOUT --ref (name-only axiom list) exit $xr: $({ grep -E '^(AXIOMS|NAMES_PLAIN|AXIOMS_ALLOWED|EXPSTREAM_VERDICT)' "$VER/xforget-exs.out" || true; } | tr '\n' ' ' | cut -c1-300) (REFEREE-8 M1: it checks names, not types)" | tee -a "$V"
    xa=0; run xforget-ax "" /usr/bin/python3 -I "$ADMIN/lean/axscan.py" "$FTC" > "$VER/xforget-ax.out" 2>&1 || xa=$?
    echo "INFO 7g forged-type control: axscan v2 exit $xa: $({ grep '^AXIOMS' "$VER/xforget-ax.out" || true; } | cut -c1-200) (names only)" | tee -a "$V"
    r=0; run xforget-nd "" "$ADMIN/v/nanoda-file.sh" "$ADMIN" "$FTC" 2 rhRefC > "$VER/xforget-nd.out" 2>&1 || r=$?
    echo "INFO 7g forged-type control: nanoda strict exit $r: $(grep -m1 '^nanoda (strict) exit' "$VER/xforget-nd.out" | cut -c1-300) (REFEREE-8 M1: nanoda's whitelist checks names only; known limitation, nanoda is not counted as an axiom check)" | tee -a "$V"
    # v7.9: the audit's 5 further forgeries of C0 (tvariants.py, sha256 pinned): P propext : False,
    # K Classical.choice : False, Q quot Quot.ind : False, T + axiom Lean.trustCompiler : False, R + axiom Lean.ofReduceBool :
    # False. Required for each: con-ron exit 2 with its pinned decline text, class DECLINE-AXIOM, and the 7k env rule FAIL
    echo "$TV_SHA  $ADMIN/v/tvariants.py" | sha256sum -c --quiet --strict || die "tvariants.py hash"
    xv=0; run xtvar "" /usr/bin/python3 -I "$ADMIN/v/tvariants.py" "$FT0" "$VER/sb/xtvar" > "$VER/xtvar.out" 2>&1 || xv=$?
    { grep '^variant' "$VER/xtvar.out" || true; } | cut -c1-300 | tee -a "$V"
    chk "7g further forgeries (v7.9, AUDIT §T): tvariants.py on C0: exit 0, 5 variants with the pinned sizes and sha256 (= AUDIT §T rhaT-forge.log)" \
      bash -c "[ $xv = 0 ] && grep -qxF 'variant P-propext-False 942928 B sha256 013fd6b35541a3af38a93d14ccfecb25f98138724dbbe9f937b897c19ef12f04' '$VER/xtvar.out' && grep -qxF 'variant K-choice-False 942927 B sha256 7344ed70b6b534c32095fee3a2a0d79d452789323c81ca91f5d4b4ab848e8acd' '$VER/xtvar.out' && grep -qxF 'variant Q-quotind-False 942927 B sha256 7a749c48948c9a8f68380354c185f38ea96753d2fbb68c05396deace98836801' '$VER/xtvar.out' && grep -qxF 'variant T-trustCompiler-False 943092 B sha256 852cf8de7310b2471d5c67363c2166c448b1c3289f1f19335914580fafc0f8af' '$VER/xtvar.out' && grep -qxF 'variant R-ofReduceBool-False 943091 B sha256 71651bc7c1367cde85561b087feed030e0f19ff2e756a6c51b1faad2dae7f021' '$VER/xtvar.out'"
    while IFS='|' read -r -u 9 tag tb th tt; do
      r=0; run "xtv-$tag" "" "$ADMIN/v/conron-file.sh" "$ADMIN" "$VER/sb/xtvar/$tag.ndjson" "$tb" "$th" 4 0 > "$VER/xtv-cr-$tag.out" 2>&1 || r=$?; crlines "$VER/xtv-cr-$tag.out"
      XC=$(cr_class "$VER/xtv-cr-$tag.out" "$r"); XP=$(env_policy "$XC")
      chk "7g forgery $tag (v7.9, AUDIT §T): con-ron declines it (exit 2, '${tt% }...'), class DECLINE-AXIOM, 7k env rule FAIL (got exit $r, $XC, $XP)" \
        bash -c "[ $r = 2 ] && [ '$XC' = DECLINE-AXIOM ] && [ '$XP' = FAIL ] && grep -qF -- 'CRERR con-ron: declined: $tt' '$VER/xtv-cr-$tag.out'"
    done 9<<'TVR'
P-propext-False|942928|013fd6b35541a3af38a93d14ccfecb25f98138724dbbe9f937b897c19ef12f04|standard axiom shape mismatch [at axiom propext, 
K-choice-False|942927|7344ed70b6b534c32095fee3a2a0d79d452789323c81ca91f5d4b4ab848e8acd|standard axiom shape mismatch [at axiom Classical.choice, 
Q-quotind-False|942927|7a749c48948c9a8f68380354c185f38ea96753d2fbb68c05396deace98836801|quotient declaration mismatch [at quot Quot.ind, 
T-trustCompiler-False|943092|852cf8de7310b2471d5c67363c2166c448b1c3289f1f19335914580fafc0f8af|unsupported Lean.trustCompiler shape [at axiom Lean.trustCompiler, 
R-ofReduceBool-False|943091|71651bc7c1367cde85561b087feed030e0f19ff2e756a6c51b1faad2dae7f021|unsupported compiler-trust axiom environment [at axiom Lean.ofReduceBool, 
TVR
    # v7.10: compiler-trust USE control RhAuditTC (theorem rhAuditTC : True :=
    # Lean.trustCompiler; Init only). con-ron accepts its cone export (it does not police compiler-trust axioms; measured,
    # by the audit), so only the axiom walk/scans catch such a use. Required: compile exit 0 with #print axioms
    # [Lean.trustCompiler]; cone export = the pinned file; axscan v2 AXIOMS 4 (the exact-3 line of the 7j / 7k cone axiom-scan
    # checks is absent: that rule FAILs); expstream (no --ref) FAIL, extra Lean.trustCompiler; nanoda strict FAIL
    # (unpermitted axiom). con-ron's result (7k cone route) is INFO.
    TCB=943396; TCS=b6489dedfb2e32efbe2183d55f96d0572805a1e0ad17651ee33ecb970fbe4ac1; AX3="AXIOMS 3 ['Classical.choice', 'Quot.sound', 'propext']"
    et=0; RUN_RW=$NEG run negtc "" lean --root="$ADMIN/lean/neg" "$ADMIN/lean/neg/RhAuditTC.lean" -o "$NEG/RhAuditTC.olean" > "$VER/negtc-compile.out" 2>&1 || et=$?
    nt=$(grep -c 'error' "$VER/negtc-compile.out" || true)
    echo "compiler-trust control: lean -o RhAuditTC exit $et, $nt error lines; $(grep -m1 -o "'rhAuditTC' depends on axioms: .*" "$VER/negtc-compile.out" | cut -c1-200 || true)" | tee -a "$V"
    chk "7g compiler-trust-use control (v7.10, AUDIT §U U-1): RhAuditTC (theorem rhAuditTC : True := Lean.trustCompiler) compiles (exit 0, 0 error lines, .olean written) and #print axioms lists [Lean.trustCompiler]" \
      bash -c "[ $et = 0 ] && [ $nt = 0 ] && runuser -u '$BU' -- test -s '$NEG/RhAuditTC.olean' && grep -qF \"'rhAuditTC' depends on axioms: [Lean.trustCompiler]\" '$VER/negtc-compile.out'"
    TCF=$VER/sb/xexp-RhAuditTC/RhAuditTC.ndjson
    xe=0; run xexp-RhAuditTC "$NEG" "$ADMIN/v/export-file.sh" "$ADMIN" "$TCF" RhAuditTC rhAuditTC > "$VER/xexp-RhAuditTC.out" 2>&1 || xe=$?; crlines "$VER/xexp-RhAuditTC.out"
    chk "7g compiler-trust-use control: lean4export cone export of rhAuditTC = the pinned file ($TCB B, sha256 $TCS = AUDIT §U rhaU-trust.log)" \
      bash -c "[ $xe = 0 ] && grep -qE '^export-file RhAuditTC -- rhAuditTC \(\+ built-ins\): exit 0, $TCB B, sha256 $TCS, ' '$VER/xexp-RhAuditTC.out'"
    xa=0; run xtc-ax "" /usr/bin/python3 -I "$ADMIN/lean/axscan.py" "$TCF" > "$VER/xtc-ax.out" 2>&1 || xa=$?
    { grep '^AXIOMS' "$VER/xtc-ax.out" || true; } | sed 's/^/compiler-trust control axscan: /' | cut -c1-300 | tee -a "$V"
    tc_ax() { [ "$xa" = 0 ] && grep -qxF "AXIOMS 4 ['Classical.choice', 'Lean.trustCompiler', 'Quot.sound', 'propext']" "$VER/xtc-ax.out" && ! grep -qxF "$AX3" "$VER/xtc-ax.out"; }
    chk "7g compiler-trust-use control: axscan v2 exit 0, AXIOMS 4 (+ Lean.trustCompiler): the 7j / 7k cone axiom-scan rule (exactly propext, Classical.choice, Quot.sound) FAILs it" tc_ax
    xr=0; run xtc-exps "" /usr/bin/python3 -I "$ADMIN/lean/expstream.py" "$TCF" --allowed-axioms propext,Classical.choice,Quot.sound > "$VER/xtc-exps.out" 2>&1 || xr=$?
    { grep -E '^(AXIOMS|NAMES_PLAIN|EXPSTREAM)' "$VER/xtc-exps.out" || true; } | sed 's/^/compiler-trust control expstream: /' | cut -c1-300 | tee -a "$V"
    tc_exps() { local o=$VER/xtc-exps.out; [ "$xr" = 1 ] && grep -qxF "AXIOMS_ALLOWED NO extra=['Lean.trustCompiler']" "$o" && grep -qxF 'EXPSTREAM_VERDICT=FAIL' "$o"; }
    chk "7g compiler-trust-use control: expstream v2 FAILS it (exit 1, AXIOMS_ALLOWED NO extra=['Lean.trustCompiler'])" tc_exps
    r=0; run xtc-nd "" "$ADMIN/v/nanoda-file.sh" "$ADMIN" "$TCF" 2 rhAuditTC > "$VER/xtc-nd.out" 2>&1 || r=$?
    echo "compiler-trust control nanoda: exit $r: $(grep -m1 -E '^nanoda \(strict\) exit' "$VER/xtc-nd.out" | cut -c1-300 || true)" | tee -a "$V"
    chk "7g compiler-trust-use control: nanoda strict FAILS it (non-zero exit, unpermitted axiom \"Lean.trustCompiler\")" \
      bash -c "[ $r != 0 ] && grep -qF 'unpermitted axiom \"Lean.trustCompiler\"' '$VER/xtc-nd.out'"
    r=0; run xtc-cr "" "$ADMIN/v/conron-file.sh" "$ADMIN" "$TCF" "$TCB" "$TCS" 4 0 > "$VER/xtc-cr.out" 2>&1 || r=$?; crlines "$VER/xtc-cr.out"
    XC=$(cr_class "$VER/xtc-cr.out" "$r")
    echo "INFO 7g compiler-trust-use control: con-ron (7k cone route) exit $r, class $XC (expected ACCEPT, AUDIT §U.3: con-ron does not police compiler-trust axioms; its ACCEPT is never cited as axiom evidence. The use is caught by the axiom scans above and in 7e/7i/7j/7k cone)" | tee -a "$V"
    # ---- 7i-7k on the real root module
    if [ "$ROOTMOD" = Main ]; then RC="riemannHypothesis riemannZeta_eq_zero_re LFunction_ne_zero_of_half_lt_re LFunction_eq_zero_re LFunction_eq_zero_re_of_isPrimitive"
    else RC=$STMT_RC; fi   # reference root order: with it the export is byte-identical to the audit's d40a2247...
    r=0; run depcone "$LP_ARCH" /usr/bin/time -f 'wall %e s maxrss %M kB' "$ADMIN/bin/depcone" --import "$ROOTMOD" --roots-of-module "$ROOTMOD" --out "$VER/sb/depcone/root" > "$VER/depcone.out" 2>&1 || r=$?
    { grep -E '^roots:|^  root |^cone size|axioms in cone|^AXIOM-CHECK|^roots with non-allowed|^wall' "$VER/depcone.out" || true; } | tee -a "$V"
    chk "7i own axiom walk ($ROOTMOD): exit 0, roots: 5, missing refs 0, only propext, Classical.choice, Quot.sound" bash -c "[ $r = 0 ] && grep -qx 'roots: 5' '$VER/depcone.out' && grep -qE '^cone size: .*; missing refs 0\$' '$VER/depcone.out' && grep -q 'AXIOM-CHECK (own walk, not a kernel check): only allowed axioms' '$VER/depcone.out' && grep -q '^roots with non-allowed axioms (own walk): 0\$' '$VER/depcone.out'"
    # v7.4: 7j = export pass A, streamed into nanoda (nothing stored). The RAM is checked right before each pass
    # v7.5: default route decoupled (zpass: export stage -> root-owned zstd temp -> exporter exits -> check stage reads the
    # temp; each stage RAM-gated separately); --direct-pipe = the v7.4 route
    ramgate() { local ma need=${2:-$RAM_NEED_GIB}; ma=$(memavail_gib); echo "$1: MemAvailable $ma GiB, need $need GiB (SBX_MEM=$SBX7_MEM)" | tee -a "$V"; (( ma >= need )); }
    # diskwatch UNITNAME DIR LOG: stop the unit if free space on DIR's filesystem falls below FLOOR_GB (checked every 5 s)
    diskwatch() { local a; while sleep 5; do a=$(avail_gib "$2" 2>/dev/null) || continue
        if (( a < FLOOR_GB )); then echo "DISKWATCH $(date -u +%T): $a GiB free < FLOOR_GB $FLOOR_GB on $2: stopping rh-repro-$1" >> "$3"; systemctl stop "rh-repro-$1" || true; return 0; fi; done; }
    # zpass P OUT ROOTS STAGE... (v7.5, decoupled; v7.6: one or more check stages): export stage = sandbox zxP running
    # export-zst.sh with the current SBX_ENV (oleanguard setting of the pass); its stdout is the temp $CT/cone-P.ndjson.zst
    # (created by root, mode 600, in the root-only dir $CT: the sandbox holds only the descriptor). Then: no process of $BU
    # may be left; the temp must be a root-owned mode-600 regular file with one link; v7.6: it is made mode
    # 400 (read-only) and its size + sha256 are logged. Each STAGE is the name of an array (LABEL NEED_GIB SCRIPT ARG...):
    # sandbox zcP<i> (no LD_PRELOAD, no search path) runs SCRIPT ARG... with the temp as stdin, after the temp is checked
    # again (root-owned, mode 400, one link, same size, same sha256 as right after the export stage) and the RAM gate. The
    # temp is deleted after the last stage (and on every early exit). Sets ZR (first non-zero stage exit), ZRC (exit of
    # each check stage; 95 = not run) and ZTEMP (1 = every check stage read the bytes the export stage wrote); OUT gets
    # every line.
    zlog() { echo "$*" >> "$ZOUT"; }   # OUT's lines reach VERIFY.txt through the XRE filter below
    zpass() { local P=$1 out=$2 roots=$3 f=$CT/cone-$1.ndjson.zst re=0 rc av wp zb zs zs2 SE i=0 sn n st=(); shift 3
      ZOUT=$out; ZR=0; ZRC=(); ZTEMP=0; : > "$ZOUT"; rm -f -- "$f"; for sn in "$@"; do ZRC+=(95); done; av=$(avail_gib "$CT")
      zlog "export pass $P (route decoupled): temp $f; $av GiB free on its filesystem, need $CONE_TMP_GIB GiB (CONE_TMP_GIB) + FLOOR_GB $FLOOR_GB"
      if (( av < CONE_TMP_GIB + FLOOR_GB )); then zlog "export pass $P not run: not enough free disk"; ZR=98; bad "export pass $P: not run, $av GiB free < $CONE_TMP_GIB + $FLOOR_GB GiB (other files first; rerun --steps 7-7)"; return 0; fi
      if ! ramgate "export pass $P, export stage (lean4export + zstd)" "$RAM_NEED_GIB"; then zlog "export pass $P not run: not enough free memory"; ZR=99; bad "export pass $P: export stage not run, MemAvailable below $RAM_NEED_GIB GiB (other jobs first; rerun --steps 7-7)"; return 0; fi
      install -o root -g root -m 600 /dev/null "$f"; : > "$VER/zx$P.dw"
      diskwatch "zx$P" "$CT" "$VER/zx$P.dw" & wp=$!
      run "zx$P" "$LP_ARCH" "$ADMIN/v/export-zst.sh" "$ADMIN" "$NJ" "$ZSTD_LEVEL" "$ROOTMOD" $roots > "$f" 2> "$VER/zx$P.err" || re=$?
      kill "$wp" 2>/dev/null || true; wait "$wp" 2>/dev/null || true
      cat "$VER/zx$P.err" >> "$ZOUT"; if [ -s "$VER/zx$P.dw" ]; then zlog "$(cat "$VER/zx$P.dw")"; fi
      zlog "export stage exit $re"
      if [ -L "$f" ] || [ ! -f "$f" ] || [ "$(stat -c '%u %h %a' -- "$f")" != "0 1 600" ]; then
        zlog "temp $f is not a root-owned mode-600 regular file with one link: $(stat -c '%F %u %h %a' -- "$f" 2>&1)"; rm -f -- "$f"; ZR=97; return 0; fi
      chmod 400 -- "$f"
      zb=$(stat -c %s -- "$f"); zs=$(sha256sum < "$f" | cut -c1-64)
      zlog "temp written: $zb B compressed (zstd -$ZSTD_LEVEL), sha256 of the compressed bytes $zs; root-owned mode $(stat -c %a -- "$f") (read-only) until removed"
      if [ "${RH_TEST_CORRUPT_TEMP:-}" = "$P" ]; then zlog "$(python3 -I -c 'import os, sys
f = sys.argv[1]; n = os.path.getsize(f); o = n // 2
with open(f, "r+b") as h:
    h.seek(o); b = h.read(1)[0]; h.seek(o); h.write(bytes([b ^ 1]))
print("TEST KNOB RH_TEST_CORRUPT_TEMP=%s: byte at offset %d of %d changed 0x%02x -> 0x%02x between export and check (expected: FAIL)" % (sys.argv[2], o, n, b, b ^ 1))' "$f" "$P")"; fi
      if (( re != 0 )); then rm -f -- "$f"; zlog "check stages not run (export stage failed); temp removed: $([ -e "$f" ] && echo no || echo yes)"; ZR=$re; return 0; fi
      if pgrep -u "$BU" >/dev/null; then zlog "processes of $BU left after the export stage: $(pgrep -a -u "$BU" | head -3 | tr '\n' ';')"; rm -f -- "$f"; ZR=96; return 0; fi
      ZTEMP=1
      for sn in "$@"; do i=$((i + 1)); eval 'st=("${'"$sn"'[@]}")'; n=${st[0]}
        if [ -L "$f" ] || [ ! -f "$f" ] || [ "$(stat -c '%u %h %a %s' -- "$f")" != "0 1 400 $zb" ]; then
          zlog "temp before check stage $n: not the written root-owned mode-400 file of $zb B ($(stat -c '%F %u %h %a %s' -- "$f" 2>&1))"; ZTEMP=0; ZR=97; break; fi
        zs2=$(sha256sum < "$f" | cut -c1-64)
        zlog "temp before check stage $n: sha256 of the compressed bytes $zs2, unchanged since the export stage: $([ "$zs2" = "$zs" ] && echo yes || echo no)"
        [ "$zs2" = "$zs" ] || ZTEMP=0
        if ! ramgate "export pass $P, check stage $n" "${st[1]}"; then zlog "check stage $n not run: not enough free memory"; ZRC[i-1]=99; ZR=99
          bad "export pass $P: check stage $n not run, MemAvailable below ${st[1]} GiB (other jobs first; rerun --steps 7-7)"; break; fi
        rc=0; SE=("${SBX_ENV[@]}"); SBX_ENV=()
        run "zc$P$i" "" "${st[@]:2}" < "$f" > "$VER/zc$P$i.out" 2>&1 || rc=$?
        SBX_ENV=("${SE[@]}")
        cat "$VER/zc$P$i.out" >> "$ZOUT"; zlog "check stage $n exit $rc"; ZRC[i-1]=$rc; if (( ZR == 0 )); then ZR=$rc; fi
      done
      rm -f -- "$f"; zlog "temp removed after the check stages: $([ -e "$f" ] && echo no || echo yes)"
      zlog "temp integrity: every check stage read the bytes the export stage wrote: $( ((ZTEMP)) && echo yes || echo no)"; return 0; }
    # pipeline status lines every stage of a pass must print (route-dependent)
    if (( DIRECT_PIPE )); then PIPES_A="pipe status: lean4export 0 tee 0 nanoda 0 sha256sum 0 wc 0 axscan 0"; PIPES_B="pipe status: lean4export 0 tee 0 con-ron 0 sha256sum 0 wc 0 axscan 0"; ROUTE_TXT="streamed through a pipe"
    else PIPES_A="export pipe status: lean4export 0 tee 0 zstd 0 sha256sum 0 wc 0 axscan 0|check pipe status: zstd 0 tee 0 nanoda 0 sha256sum 0 wc 0"
      PIPES_B="export pipe status: lean4export 0 tee 0 zstd 0 sha256sum 0 wc 0 axscan 0|check pipe status: zstd 0 tee 0 con-ron 0 sha256sum 0 wc 0"; ROUTE_TXT="decompressed from its zstd temp through a pipe"; fi
    pipes_ok() { local l; while IFS= read -r l; do grep -qxF -- "$l" "$1" || return 1; done < <(tr '|' '\n' <<< "$2"); }
    XRE='^(export pass|lean4export|  OG lean4export|axscan|export declaration|nanoda|pipe status|export pipe status|check pipe status|zstd |decompressed stream|temp |export stage|check stage|TEST KNOB|DISKWATCH|PP |expstream|EXPS)'
    # v7.6: nanoda prints the 5 roots (pp_declars); TEST ONLY: RH_TEST_PP_EXTRA=NAME adds a name (an unknown
    # one must make nanoda fail). Pinned printed text per root module:
    PPN=$RC; if [ -n "${RH_TEST_PP_EXTRA:-}" ]; then PPN="$RC $RH_TEST_PP_EXTRA"; echo "TEST KNOB RH_TEST_PP_EXTRA: nanoda pp_declars '$PPN' (an unknown name must FAIL 7j)" | tee -a "$V"; fi
    if [ "$ROOTMOD" = Main ]; then
      # source: nanoda pp_declars of the Main cone of a third-party export (audit measurement),
      # = the statements of src/Main.lean; each line < 100 columns, so identical at this script's width 100
      cat > "$VER/pp-expected.txt" <<'PPEXP'
theorem riemannHypothesis : RiemannHypothesis := _

theorem riemannZeta_eq_zero_re : RiemannZetaZerosOnLine := _

theorem LFunction_ne_zero_of_half_lt_re : DirichletLNonvanishingRightOfHalf := _

theorem LFunction_eq_zero_re : DirichletLZerosOnLine := _

theorem LFunction_eq_zero_re_of_isPrimitive : PrimitiveDirichletLZerosOnLine := _
PPEXP
    else
      # source: nanoda pp_declars (width 100) on the pinned Statements cone export d40a2247...
      cat > "$VER/pp-expected.txt" <<'PPEXP'
def RiemannHypothesis :
  Sort 0 :=
  forall (s : Complex),
  Eq (riemannZeta s) (OfNat.ofNat 0) → Not
      (Exists
        (fun (n : Nat) =>
        Eq s (HMul.hMul (Neg.neg (OfNat.ofNat 2)) (HAdd.hAdd (Nat.cast n) (OfNat.ofNat 1))))) →
  Ne s (OfNat.ofNat 1) → Eq (Complex.re s) (HDiv.hDiv (OfNat.ofNat 1) (OfNat.ofNat 2))

def RiemannZetaZerosOnLine :
  Sort 0 :=
  forall (s : Complex),
  Eq (riemannZeta s) (OfNat.ofNat 0) → Not
      (Exists
        (fun (n : Nat) =>
        Eq s (HMul.hMul (Neg.neg (OfNat.ofNat 2)) (HAdd.hAdd (Nat.cast n) (OfNat.ofNat 1))))) →
  Ne s (OfNat.ofNat 1) → Eq (Complex.re s) (HDiv.hDiv (OfNat.ofNat 1) (OfNat.ofNat 2))

def DirichletLNonvanishingRightOfHalf :
  Sort 0 :=
  forall (N : Nat) [inst._@.Statements.2658817955._hygCtx._hyg.8 : NeZero N]
    (χ : DirichletCharacter Complex N) (s : Complex),
  LT.lt (HDiv.hDiv (OfNat.ofNat 1) (OfNat.ofNat 2)) (Complex.re s) → Or (Ne χ (OfNat.ofNat 1))
      (Ne s (OfNat.ofNat 1)) →
  Ne (DirichletCharacter.LFunction χ s) (OfNat.ofNat 0)

def DirichletLZerosOnLine :
  Sort 0 :=
  forall (N : Nat) [inst._@.Statements.2306055118._hygCtx._hyg.8 : NeZero N]
    (χ : DirichletCharacter Complex N) (s : Complex),
  LT.lt (OfNat.ofNat 0) (Complex.re s) → LT.lt (Complex.re s) (OfNat.ofNat 1) → Eq
      (DirichletCharacter.LFunction χ s) (OfNat.ofNat 0) →
  Eq (Complex.re s) (HDiv.hDiv (OfNat.ofNat 1) (OfNat.ofNat 2))

def PrimitiveDirichletLZerosOnLine :
  Sort 0 :=
  forall (N : Nat) [inst._@.Statements.1090354679._hygCtx._hyg.8 : NeZero N]
    (χ : DirichletCharacter Complex N),
  DirichletCharacter.IsPrimitive χ → (forall (s : Complex),
  LT.lt (OfNat.ofNat 0) (Complex.re s) → LT.lt (Complex.re s) (OfNat.ofNat 1) → Eq
      (DirichletCharacter.LFunction χ s) (OfNat.ofNat 0) →
  Eq (Complex.re s) (HDiv.hDiv (OfNat.ofNat 1) (OfNat.ofNat 2)))
PPEXP
    fi
    # ppcheck OUT EXPECTED: the "PP " lines of OUT, split into blank-line-separated blocks, keyed by declaration name; every
    # expected block must occur exactly once with identical text (lines compared without trailing blanks)
    ppcheck() { python3 -I - "$1" "$2" <<'PYPP'
import re, sys
def blocks(lines):
    bs, cur = [], []
    for l in lines:
        l = l.rstrip()
        if l == "":
            if cur: bs.append(cur); cur = []
        else: cur.append(l)
    if cur: bs.append(cur)
    return bs
def key(b):
    m = re.match(r"^(theorem|def|axiom|opaque|inductive|structure|instance|abbrev) (\S+)", b[0])
    return (m.group(1), re.sub(r"\.\{.*$", "", m.group(2))) if m else (None, None)
pp = [l[3:].rstrip("\n") for l in open(sys.argv[1], encoding="utf-8", errors="replace") if l.startswith("PP ")]
got = {}
for b in blocks(pp):
    k, n = key(b)
    if n: got.setdefault(n, []).append("\n".join(b))
bad = 0; nexp = 0
for b in blocks(open(sys.argv[2], encoding="utf-8").read().split("\n")):
    k, n = key(b); nexp += 1; want = "\n".join(b); g = got.get(n, [])
    if len(g) == 1 and g[0] == want: print("PPCHECK %s OK (%s, %d line(s))" % (n, k, len(b)))
    else:
        bad = 1
        print("PPCHECK %s %s" % (n, "MISSING" if not g else ("PRINTED %d TIMES" % len(g) if len(g) > 1 else "DIFFERENT: " + g[0].replace("\n", " / ")[:300])))
if nexp != 5: bad = 1; print("PPCHECK expected-text file has %d blocks, not 5" % nexp)
print("PPCHECK_VERDICT=" + ("FAIL" if bad else "PASS")); sys.exit(bad)
PYPP
    }
    # v7.6: expstream arguments (Main: the 5 theorem types)
    EXPA=(--allowed-axioms propext,Classical.choice,Quot.sound)
    declare -A THT=([riemannHypothesis]=RiemannHypothesis [riemannZeta_eq_zero_re]=RiemannZetaZerosOnLine [LFunction_ne_zero_of_half_lt_re]=DirichletLNonvanishingRightOfHalf [LFunction_eq_zero_re]=DirichletLZerosOnLine [LFunction_eq_zero_re_of_isPrimitive]=PrimitiveDirichletLZerosOnLine)
    if [ "$ROOTMOD" = Main ]; then for x in $RC; do EXPA+=(--expect-type "$x=${THT[$x]}"); done; fi
    r=0; RE=95
    if (( DIRECT_PIPE )); then
      if ramgate "7j export pass A"; then run nanoda "$LP_ARCH" "$ADMIN/v/nanoda-cone.sh" --strict-tee --pp "$PPN" "$ADMIN" . "$NJ" "$ROOTMOD" $RC > "$VER/nanoda.out" 2>&1 || r=$?
      else echo "7j not run: not enough free memory" > "$VER/nanoda.out"; r=99; bad "7j export pass A: not run, MemAvailable below $RAM_NEED_GIB GiB (other jobs first; rerun --steps 7-7)"; fi
    else ZSA1=(nanoda "$RAM_NEED_CKA_GIB" "$ADMIN/v/nanoda-zst.sh" "$ADMIN" "$NJ" $PPN)
      ZSA2=(expstream "$RAM_NEED_CKE_GIB" "$ADMIN/v/expstream-zst.sh" "$ADMIN" "$SREF" "${EXPA[@]}")
      zpass A "$VER/nanoda.out" "$RC" ZSA1 ZSA2; r=${ZRC[0]}; RE=${ZRC[1]}; (( ZR < 96 || ZR > 99 )) || r=$ZR; fi
    { grep -E "$XRE" "$VER/nanoda.out" || true; } | cut -c1-600 | tee -a "$V"
    NCHK=$(grep -m1 '^nanoda (strict) exit 0' "$VER/nanoda.out" | grep -oE 'Checked [0-9]+ declarations with no errors' | awk '{print $2}' || true)
    NREC=$(sed -n 's/^export declaration records: \([0-9][0-9]*\)$/\1/p' "$VER/nanoda.out")
    PA=0; pipes_ok "$VER/nanoda.out" "$PIPES_A" && PA=1
    chk "7j nanoda (strict) accepts the $ROOTMOD cone ($RC; route $ROUTE): every pipe/reader exit 0, Checked N declarations" bash -c "[ $r = 0 ] && [ $PA = 1 ] && [ -n '$NCHK' ] && ! grep -qE '^nanoda.*(skipping|pretty printer errors)' '$VER/nanoda.out'"
    # in-stream measurements: "<bytes> <sha256>" of the export (lean4export exit 0 only) and (decoupled) of the stream the checker read
    XA=$(sed -nE "s/^lean4export $ROOTMOD -- .* \(\+ built-ins\): exit 0, ([0-9]+) B, sha256 ([0-9a-f]{64}), .*/\1 \2/p" "$VER/nanoda.out" | head -1)
    PO=0; ppcheck "$VER/nanoda.out" "$VER/pp-expected.txt" > "$VER/ppcheck.out" 2>&1 || PO=$?; cut -c1-400 "$VER/ppcheck.out" | tee -a "$V"
    chk "7j nanoda pp_declars ($PPN): each of the 5 roots printed exactly once with the pinned text (BUILD.md §27.2; an unknown name is a hard error in nanoda)" bash -c "[ $PO = 0 ] && [ $r = 0 ]"
    if (( ! DIRECT_PIPE )); then
      # v7.6 (cosmetic): the observed decompressed stream is shown with zstd's exit even when that exit is non-zero
      XDA=$(sed -nE 's/^decompressed stream: zstd -dc exit ([0-9]+), ([0-9]+) B, sha256 ([0-9a-f]{64}).*/\1 \2 \3/p' "$VER/nanoda.out" | head -1)
      chk "7j decoupled: the stream nanoda read (zstd -dc of the temp, re-hashed in-stream) = the export-time stream, bytes + sha256 (zstd -dc exit ${XDA%% *}: ${XDA#* } vs ${XA:-none}); temp read-only and unchanged between write and every read; temp deleted" \
        bash -c "[ -n '$XA' ] && [ '0 $XA' = '${XDA:-x}' ] && grep -qxF 'temp integrity: every check stage read the bytes the export stage wrote: yes' '$VER/nanoda.out' && grep -qxF 'temp removed after the check stages: yes' '$VER/nanoda.out'"
      # v7.6: the expstream stage
      XDE=$(sed -nE 's/^expstream decompressed stream: zstd -dc exit ([0-9]+), ([0-9]+) B, sha256 ([0-9a-f]{64}).*/\1 \2 \3/p' "$VER/nanoda.out" | head -1)
      NEX=$(sed -nE 's/^EXPS lines [0-9]+ names [0-9]+ levels [0-9]+ exprs [0-9]+ declarations ([0-9]+)$/\1/p' "$VER/nanoda.out" | head -1)
      chk "7j expstream stage (pinned expstream.py, AUDIT §Q Q-2b): exit $RE, every pipe/reader exit 0, the stream it read = the export-time stream (zstd -dc exit ${XDE%% *}: ${XDE#* } vs ${XA:-none})" \
        bash -c "[ '$RE' = 0 ] && grep -qxF 'expstream pipe status: zstd 0 tee 0 expstream 0 sha256sum 0 wc 0' '$VER/nanoda.out' && [ -n '$XA' ] && [ '0 $XA' = '${XDE:-x}' ]"
      # v7.7: the observed lines are part of the check text
      OREF=$(sed -n 's/^EXPS \(REF constants .*\)/\1/p' "$VER/nanoda.out" | head -1); OAX=$(sed -n 's/^EXPS \(AXIOMS [0-9].*\)/\1/p' "$VER/nanoda.out" | head -1)
      ONP=$(sed -n 's/^EXPS \(NAMES_PLAIN .*\)/\1/p' "$VER/nanoda.out" | head -1 | cut -c1-200); OVD=$(sed -n 's/^EXPS \(EXPSTREAM_[A-Z]*.*\)/\1/p' "$VER/nanoda.out" | head -2 | tr '\n' ' ' | cut -c1-200)
      chk "7j expstream: the statement cone inside the $ROOTMOD cone export = the pinned Statements cone export d40a2247... constant by constant (REF $STMT_NDECL: identical $STMT_NDECL, DIFFERENT 0, MISSING 0; fingerprint(REF) = fingerprint(input over REF) = $STMT_REF_FP; observed: ${OREF:-no REF line} ${OVD:-})" \
        bash -c "grep -qxF 'EXPS REF constants $STMT_NDECL: identical in input $STMT_NDECL  DIFFERENT 0  MISSING 0' '$VER/nanoda.out' && grep -qxF 'EXPS fingerprint(REF) $STMT_REF_FP' '$VER/nanoda.out' && grep -qxF 'EXPS fingerprint(input over REF-constants) $STMT_REF_FP -> ALL-IDENTICAL' '$VER/nanoda.out'"
      chk "7j expstream: axioms in the whole stream = exactly propext, Classical.choice, Quot.sound, v7.7: with plain names (NAMES_PLAIN YES, AUDIT §R R-1); declarations ${NEX:-none} = nanoda's N ${NCHK:-none}; EXPSTREAM_VERDICT=PASS (observed: ${OAX:-no AXIOMS line}; ${ONP:-no NAMES_PLAIN line})" \
        bash -c "grep -qxF \"EXPS AXIOMS 3 ['Classical.choice', 'Quot.sound', 'propext']\" '$VER/nanoda.out' && grep -qxF 'EXPS AXIOMS_ALLOWED YES' '$VER/nanoda.out' && grep -qxF 'EXPS NAMES_PLAIN YES' '$VER/nanoda.out' && grep -qxF 'EXPS EXPSTREAM_VERDICT=PASS' '$VER/nanoda.out' && [ -n '$NEX' ] && [ '$NEX' = '${NCHK:-x}' ]"
      if [ "$ROOTMOD" = Main ]; then for x in $RC; do
        chk "7j expstream: $x is a theorem whose type is exactly .const ${THT[$x]} [] (TYPE-IS YES)" grep -qE "^EXPS TYPE-IS $x ${THT[$x]} YES kind thm digest [0-9a-f]{64}\$" "$VER/nanoda.out"; done; fi
    else echo "INFO 7j expstream stage: not run with --direct-pipe (no temp; refused for root Main; Statements: the export itself is pinned to $STMT_EXPORT_SHA)" | tee -a "$V"
    fi
    # v6: anchored: exactly one "axscan: " line, equal to the expected one, and no continuation AXIOMS line
    chk "7j export axiom scan = exactly propext, Classical.choice, Quot.sound" bash -c "[ \"\$(grep -c '^axscan: ' '$VER/nanoda.out')\" = 1 ] && grep -qxF \"axscan: AXIOMS 3 ['Classical.choice', 'Quot.sound', 'propext']\" '$VER/nanoda.out' && ! grep -q '^AXIOMS' '$VER/nanoda.out'"
    if [ "$ROOTMOD" = Statements ]; then
      chk "7j Statements cone = the audit's reference: $STMT_EXPORT_BYTES B, sha256 $STMT_EXPORT_SHA, nanoda N = $STMT_NDECL (got N=${NCHK:-none})" \
        bash -c "grep -qE '^lean4export Statements -- $STMT_RC \(\+ built-ins\): exit 0, $STMT_EXPORT_BYTES B, sha256 $STMT_EXPORT_SHA, ' '$VER/nanoda.out' && [ '${NCHK:-x}' = '$STMT_NDECL' ]"
    else
      chk "7j nanoda checked N=${NCHK:-none} >= the export's declaration records (${NREC:-none})" bash -c "[ -n '$NCHK' ] && [ -n '$NREC' ] && [ '$NREC' -gt 0 ] && [ '$NCHK' -ge '$NREC' ]"
    fi
    # ---- 7k cone (v7.3, REQUIRED; v7.4: export pass B, streamed through a pipe into the patched con-ron, nothing stored).
    # Pass B has its own oleanguard setting (SBX_ENV_B). TEST ONLY: RH_TEST_SWAP_ROOTS_B=1 exchanges roots 3 and 4 in pass B
    # (same constants, different bytes), so the pass A/B equality check must FAIL (negative test).
    RCB=$RC; if [ "${RH_TEST_SWAP_ROOTS_B:-0}" = 1 ]; then read -r -a RA <<< "$RC"; RCB="${RA[0]} ${RA[1]} ${RA[3]} ${RA[2]} ${RA[4]}"
      echo "TEST KNOB RH_TEST_SWAP_ROOTS_B=1: export pass B roots '$RCB' (pass A '$RC'); the pass A/B equality check is expected to FAIL" | tee -a "$V"; fi
    rk=0; SBX_ENV0=("${SBX_ENV[@]}"); SBX_ENV=("${SBX_ENV_B[@]}")
    if (( DIRECT_PIPE )); then
      if ramgate "7k cone export pass B"; then run conrons "$LP_ARCH" "$ADMIN/v/conron-stream.sh" "$ADMIN" . "$NJ" "$ROOTMOD" $RCB > "$VER/conron-cone.out" 2>&1 || rk=$?
      else echo "7k cone not run: not enough free memory" > "$VER/conron-cone.out"; rk=99; bad "7k cone export pass B: not run, MemAvailable below $RAM_NEED_GIB GiB (other jobs first; rerun --steps 7-7)"; fi
    else ZSB1=(con-ron "$RAM_NEED_CKB_GIB" "$ADMIN/v/conron-zst.sh" "$ADMIN" "$NJ"); zpass B "$VER/conron-cone.out" "$RCB" ZSB1; rk=${ZRC[0]}; (( ZR < 96 || ZR > 99 )) || rk=$ZR; fi
    SBX_ENV=("${SBX_ENV0[@]}")
    { grep -E "$XRE" "$VER/conron-cone.out" || true; } | cut -c1-600 | tee -a "$V"; crlines "$VER/conron-cone.out"
    NCC=$(sed -nE 's/^CR(ERR|OUT) con-ron: accepted ([0-9]+) declarations \(--verified\).*/\2/p' "$VER/conron-cone.out")
    NCA=$(sed -nE "s/^CRERR con-ron: parse done: ([0-9]+) fold records .* the file's ([0-9]+), .*/\1/p" "$VER/conron-cone.out")
    NCF=$(sed -nE "s/^CRERR con-ron: parse done: ([0-9]+) fold records .* the file's ([0-9]+), .*/\2/p" "$VER/conron-cone.out")
    NREB=$(sed -n 's/^export declaration records: \([0-9][0-9]*\)$/\1/p' "$VER/conron-cone.out")
    CC=$(cr_class "$VER/conron-cone.out" "$rk")
    # in-stream measurements of both passes: "<bytes> <sha256>" (lean4export exit 0 only; XA: see 7j)
    XBB=$(sed -nE "s/^lean4export $ROOTMOD -- .* \(\+ built-ins\): exit 0, ([0-9]+) B, sha256 ([0-9a-f]{64}), .*/\1 \2/p" "$VER/conron-cone.out" | head -1)
    # oleanguard deny counts of lean4export in each pass ("none" = no shim in that pass). The shim also reports for the
    # /usr/bin/time wrapper (same stderr), which maps no artifact: only the line with "seen" > 0 is lean4export's
    ogden() { local n; n=$(grep -cE '^  OG lean4export: oleanguard: pid [0-9]+ max_maps [0-9]+ seen [1-9]' "$1"); if [ "$n" = 0 ]; then echo none; elif [ "$n" = 1 ]; then sed -nE 's/^  OG lean4export: oleanguard: pid [0-9]+ max_maps [0-9]+ seen [1-9][0-9]* denied ([0-9]+) .*/\1/p' "$1"; else echo multiple; fi; }
    DA=$(ogden "$VER/nanoda.out"); DB=$(ogden "$VER/conron-cone.out")
    echo "7k cone: export pass A (7j, nanoda): ${XA:-none}, declaration records ${NREC:-none}, oleanguard denied ${DA:-none}; pass B (con-ron): ${XBB:-none}, declaration records ${NREB:-none}, oleanguard denied ${DB:-none}" | tee -a "$V"
    echo "7k cone: patched con-ron on the $ROOTMOD cone export stream (pass B): $CC (exit $rk), accepted ${NCC:-none}, fold records ${NCA:-none}, stream records ${NCF:-none}, export declaration records ${NREB:-none}" | tee -a "$V"
    PB=0; pipes_ok "$VER/conron-cone.out" "$PIPES_B" && PB=1
    chk "7k cone: patched con-ron --verified ACCEPTS the $ROOTMOD cone export $ROUTE_TXT (route $ROUTE; every pipe/reader exit 0; con-ron exit 0; one accept line; N = fold records = the stream's records = its declaration records)" \
      bash -c "[ $rk = 0 ] && [ '$CC' = ACCEPT ] && [ $PB = 1 ] && [ \"\$(grep -cE '^CR(ERR|OUT) con-ron: accepted ' '$VER/conron-cone.out')\" = 1 ] && [ -n '$NCC' ] && [ '$NCC' = '${NCA:-x}' ] && [ -n '$NCF' ] && [ '$NCF' = '${NREB:-y}' ]"
    if (( ! DIRECT_PIPE )); then
      XDB=$(sed -nE 's/^decompressed stream: zstd -dc exit ([0-9]+), ([0-9]+) B, sha256 ([0-9a-f]{64}).*/\1 \2 \3/p' "$VER/conron-cone.out" | head -1)
      chk "7k cone decoupled: the stream con-ron read (zstd -dc of the temp, re-hashed in-stream) = pass B's export-time stream, bytes + sha256 (zstd -dc exit ${XDB%% *}: ${XDB#* } vs ${XBB:-none}); temp read-only and unchanged between write and read; temp deleted" \
        bash -c "[ -n '$XBB' ] && [ '0 $XBB' = '${XDB:-x}' ] && grep -qxF 'temp integrity: every check stage read the bytes the export stage wrote: yes' '$VER/conron-cone.out' && grep -qxF 'temp removed after the check stages: yes' '$VER/conron-cone.out'"
      rmdir "$CT" 2>/dev/null || true
    fi
    chk "7k cone: export pass B axiom scan = exactly propext, Classical.choice, Quot.sound" bash -c "[ \"\$(grep -c '^axscan: ' '$VER/conron-cone.out')\" = 1 ] && grep -qxF \"axscan: AXIOMS 3 ['Classical.choice', 'Quot.sound', 'propext']\" '$VER/conron-cone.out' && ! grep -q '^AXIOMS' '$VER/conron-cone.out'"
    chk "7k cone: export pass B = export pass A, measured in-stream: byte count + sha256 (${XBB:-none} vs ${XA:-none}) and declaration records (${NREB:-none} vs ${NREC:-none})" \
      bash -c "[ -n '$XA' ] && [ '$XA' = '${XBB:-x}' ] && [ -n '$NREC' ] && [ '$NREC' = '${NREB:-y}' ]"
    chk "7k cone: export pass B ran with a different oleanguard deny setting (lean4export denied mmaps: pass B ${DB:-none} > 0, pass A ${DA:-none})" \
      bash -c "[[ '$DB' =~ ^[0-9]+\$ ]] && [ '$DB' -gt 0 ] && [ '$DA' != '$DB' ] && [ '$DA' != multiple ]"
    if [ "$ROOTMOD" = Statements ]; then chk "7k cone: count on the Statements cone = $CONRON_STMT_CONE_N (got ${NCC:-none})" [ "${NCC:-x}" = "$CONRON_STMT_CONE_N" ]; fi
    # ---- 7k env: con-ron --verified --olean ROOT over the whole environment (required for Statements; v7.3: INFO for Main)
    if [ "$ROOTMOD" = Statements ]; then ESEC=${CONRON_ENV_SEC:-infinity}; else ESEC=${CONRON_ENV_SEC:-21600}; fi
    # TEST ONLY (v7.6): RH_TEST_FAKE_CONRON_ENV=invalid|err3|capacity|timeout runs the self-test's fake con-ron instead and
    # judges it by the Main (informational) rule, whatever the root module
    EA=$ADMIN; FK=${RH_TEST_FAKE_CONRON_ENV:-}
    if [ -n "$FK" ]; then [ -x "$VER/fakecr/$FK/bin/con-ron" ] || die "RH_TEST_FAKE_CONRON_ENV=$FK: no such fake (invalid err3 capacity timeout killwrap)"
      EA=$VER/fakecr/$FK; [ "$FK" = timeout ] && ESEC=5
      echo "TEST KNOB RH_TEST_FAKE_CONRON_ENV=$FK: 7k env runs the fake con-ron $EA/bin/con-ron and is judged by the Main (informational) rule (expected: ${FCW[$FK]})" | tee -a "$V"; fi
    r=0; t0=$(date +%s); SBX_SEC=$ESEC run conron "$LP_ARCH" "$ADMIN/v/conron.sh" "$EA" "$LP_ARCH:$TC/lib/lean" "$NJ" "$ROOTMOD" > "$VER/conron.out" 2>&1 || r=$?
    { grep '^con-ron' "$VER/conron.out" || true; } | cut -c1-600 | tee -a "$V"
    # v6: the count is pinned for Statements and bounded for Main (Main imports Statements and declares 5 theorems
    # itself, and its closure contains nanoda's cone), taken from con-ron's line for this root only
    NCR=$(grep -E "^con-ron --verified --olean $ROOTMOD exit 0 \(" "$VER/conron.out" | grep -oE 'con-ron: accepted [0-9]+ declarations \(--verified\)' | awk '{print $3}' || true)
    EUR=$(unit_fail_result conron "$t0"); EC=$(cr_olean_class "$VER/conron.out" "$ROOTMOD" "$EUR")
    echo "7k env: con-ron --verified --olean $ROOTMOD (whole environment, time cap $ESEC s): $EC (unit exit $r, systemd result $EUR; con-ron exit as reported: $(sed -nE "s/^con-ron --verified --olean $ROOTMOD exit ([0-9]+) \(.*/\1/p" "$VER/conron.out" | head -1)); accepted declarations: ${NCR:-none} (Statements pin $CONRON_STMT_N)" | tee -a "$V"
    # v7: the count must EQUAL the record count of ROOTMOD's environment as Lean's own loader sees it
    # (EnvCount.lean: imports exactly ROOTMOD's closure; safe axioms/defs/theorems/opaques/quots + mutual inductive blocks,
    # unsafe/partial skipped = con-ron's record rule). Measured equal on Statements (750,226), BuildAid.D5 (105,690),
    # ReciprocityTheory.ReducedBases.LatticeReduction (750,309), …DualFockLinear.ScaleZeroIff (771,702)
    re=0; run envcount "$LP_ARCH" /usr/bin/time -f 'wall %e s maxrss %M kB' lean --run "$ADMIN/lean/EnvCount.lean" "$ROOTMOD" > "$VER/envcount.out" 2>&1 || re=$?
    { grep -E '^ENVCOUNT|^wall' "$VER/envcount.out" || true; } | tee -a "$V"
    NEC=$(grep -E '^ENVCOUNT constants ' "$VER/envcount.out" | grep -oE ' conron_records [0-9]+$' | awk '{print $2}' || true)
    k7a() { chk "7k env: con-ron --verified --olean $ROOTMOD accepts (exit 0)" bash -c "[ $r = 0 ] && [ \"\$(echo '$NCR' | grep -c .)\" = 1 ]"; }
    k7c() { chk "7k env: con-ron count on $ROOTMOD ${NCR:-none} == EnvCount records ${NEC:-none} (Lean's loader, exit 0, one count line)" \
      bash -c "[ $re = 0 ] && [ \"\$(grep -c '^ENVCOUNT constants ' '$VER/envcount.out')\" = 1 ] && [ -n '$NEC' ] && [ '$NEC' = '${NCR:-x}' ]"; }
    if [ "$ROOTMOD" = Statements ] && [ -z "$FK" ]; then k7a; chk "7k env: con-ron count on Statements = $CONRON_STMT_N (got ${NCR:-none})" [ "${NCR:-x}" = "$CONRON_STMT_N" ]; k7c
    else case $(env_policy "$EC") in
      ACCEPT) k7a; chk "7k env: con-ron count on $ROOTMOD ${NCR:-none} >= $CONRON_STMT_N + 5 and >= nanoda's N ${NCHK:-none}" bash -c "[ -n '$NCR' ] && [ -n '$NCHK' ] && [ '$NCR' -ge $((CONRON_STMT_N + 5)) ] && [ '$NCR' -ge '$NCHK' ]"; k7c;;
      INFO) echo "INFO 7k env: con-ron --verified --olean $ROOTMOD over the whole environment: NO VERDICT ($EC: capacity decline / listed fragment-limit decline (v7.9 allow-list) / SIGKILL / SIGTERM / unit stopped before con-ron's exit was reported by its time cap or an OOM kill, systemd result $EUR). Informational only (v7.3, rule v7.6/v7.7): the required con-ron check is 7k cone. EnvCount records ${NEC:-none} (exit $re)" | tee -a "$V";;
      *) bad "7k env: con-ron --verified --olean $ROOTMOD: $EC — never informational (v7.6, AUDIT §Q Q-1): exit 1 is a rejection whatever the text (incl. 'invalid:'), a non-standard-axiom decline is a refusal, a decline outside the v7.9 allow-list (AUDIT §T T-1) is never informational, exit 3 / another signal / an inconsistent exit code must be investigated";;
    esac; fi
  fi
  # 7h MIT manifest
  if (( MIRRORPATH )) || [ -n "$MIT_MANIFEST" ]; then
    install -d -o root -g root -m 755 "$ROOT/mit"; MF=$ROOT/mit/project-oleans.sha256
    # v7.12: --mit-manifest may be $MF itself (install would abort on 'same file' under set -e)
    if [ -n "$MIT_MANIFEST" ]; then if [ "$MIT_MANIFEST" -ef "$MF" ]; then chown root:root "$MF"; chmod 644 "$MF"; else install -o root -g root -m 644 "$MIT_MANIFEST" "$MF"; fi
    else curl -fsS --retry 3 -o "$MF" "$MIT_URL" || bad "7h download $MIT_URL"; chmod 644 "$MF"; fi
    if echo "$MIT_SHA  $MF" | sha256sum -c --quiet --strict; then
      D7=$VER/sb/mitcmp; install -d -o "$BU" -g "$BU" -m 755 "$D7"
      # v7.12: one exception path with two pinned hashes (see LOCMODEL_* above). TEST ONLY: RH_TEST_7H.
      XP=$LOCMODEL_PATH; XA=$LOCMODEL_A; XB=$LOCMODEL_B; MFC=$MF; TK=${RH_TEST_7H:-}
      if [ -n "$TK" ]; then
        TP=./Statements.olean; Z0=0000000000000000000000000000000000000000000000000000000000000000; Z1=1111111111111111111111111111111111111111111111111111111111111111
        TG7=$(awk -v p="$TP" '$2==p {print $1}' "$MF"); [ -n "$TG7" ] || die "RH_TEST_7H: $TP not in the manifest"
        MFC=$ROOT/mit/project-oleans.TEST-$TK.sha256
        case $TK in
          other) awk -v p="$TP" -v z="$Z0" '$2==p {$1=z; print $1 "  " $2; next} {print}' "$MF" > "$MFC"
                 echo "TEST KNOB RH_TEST_7H=other: 7h compares with $MFC (manifest entry of $TP changed ${TG7:0:16}.. -> 0^64; exception path unchanged) (expected: 7h FAIL)" | tee -a "$V";;
          alt|third) XP=$TP; XA=$Z0; if [ "$TK" = alt ]; then XB=$TG7; else XB=$Z1; fi
                 awk -v p="$TP" -v z="$Z0" '$2==p {$1=z; print $1 "  " $2; next} {print}' "$MF" > "$MFC"
                 echo "TEST KNOB RH_TEST_7H=$TK: 7h compares with $MFC; exception path := $TP, pin A := 0^64 (= its entry there), pin B := ${XB:0:16}..$( [ "$TK" = alt ] && echo ' (its genuine manifest hash)') (expected: $( [ "$TK" = alt ] && echo 'PASS + INFO alternative pin B' || echo '7h FAIL, third hash'))" | tee -a "$V";;
          *) die "RH_TEST_7H=$TK: not one of other alt third";;
        esac; chmod 644 "$MFC"
      fi
      SBX_CWD=$D7 sbx mitcmp 0 "$D7" "$ROOT/work $ADMIN $ROOT/mit" /usr/bin/python3 -I "$ADMIN/compare-mit.py" "$MFC" "$B" "$D7/mit" --par "$NCPU" > "$VER/compare-mit.out" 2> "$VER/compare-mit.err" || true
      grep -v '^oleanguard: pid' "$VER/compare-mit.err" >> "$VER/compare-mit.out" || true; grep '^oleanguard: pid' "$VER/compare-mit.err" | sed 's/^/mitcmp: /' >> "$VER/og-stats.txt" || true
      cat "$VER/compare-mit.out" | tee -a "$V"
      NI=x ND=x NMI=x NX=x; read -r NI ND NMI NX < <(awk '/^identical /{print $2, $4, $6, $8}' "$VER/compare-mit.out") || true
      if (( MIRRORPATH )); then
        # v7.12: the exception path's manifest entry (exact path string, exactly one line) must be pin A
        XM=$(awk -v p="$XP" '$2==p {n++; h=$1} END {print n+0, h}' "$MFC")
        chk "7h exception path $XP: exactly one manifest line, hash = pin A ${XA:0:16}.. (got: $XM)" [ "$XM" = "1 $XA" ]
        # our hash of the exception path (compare-mit's OUTPREFIX.ours.sha256; empty = not built) and the other differences
        XL=x; DOTH=x
        if [ -f "$D7/mit.ours.sha256" ] && [ -f "$D7/mit.different.txt" ]; then
          XL=$(awk -v p="$XP" '$2==p {print $1}' "$D7/mit.ours.sha256")
          DOTH=$(awk -v p="$XP" '$0!=p && NF {n++} END {print n+0}' "$D7/mit.different.txt"); fi
        case "$XL" in "") XS=notbuilt;; x) XS=noresult;; "$XA") XS=A;; "$XB") XS=B;; *) XS=third;; esac
        XISB=0; [ "$XS" = B ] && XISB=1; XIN=0; case $XS in B|third) XIN=1;; esac
        case $XS in
          A) echo "INFO 7h exception $XP (lean4#15498: Lean v4.33.1 compiles it non-deterministically under parallel elaboration): our .olean = pin A ${XA:0:16}.. (MIT project-oleans.sha256)" | tee -a "$V";;
          B) echo "INFO 7h exception $XP (lean4#15498: Lean v4.33.1 compiles it non-deterministically under parallel elaboration): our .olean = alternative pin B ${XB:0:16}.. (MIT sandbox-project-oleans.sha256 ${MIT_SANDBOX_SHA:0:16}..); accepted, counted as matched" | tee -a "$V";;
          notbuilt) echo "INFO 7h exception $XP: not built in this run (nothing to compare)" | tee -a "$V";;
        esac
        chk "7h exception $XP (lean4#15498): our .olean is pin A ${XA:0:16}.. or pin B ${XB:0:16}.., or the module was not built (status: $XS${XL:+, ours ${XL:0:16}..})" bash -c "[ '$XS' = A ] || [ '$XS' = B ] || [ '$XS' = notbuilt ]"
        chk "7h every other built project .olean is byte-identical to MIT's manifest entry: built $NO, identical $NI$( ((XIN)) && echo " + 1 exception ($XS, judged above)"), different other than the exception $DOTH, extra $NX" \
          bash -c "[[ '$NI $ND $NX $DOTH' =~ ^[0-9]+\ [0-9]+\ [0-9]+\ [0-9]+$ ]] && [ '$DOTH' = 0 ] && [ '$NX' = 0 ] && [ \$(( $NI + $XIN )) = '$NO' ] && [ \$(( $DOTH + $XIN )) = '$ND' ]"
        if (( ! SMALL )) && [ ${#TARGETS[@]} -eq 0 ]; then chk "7h all $N_LEAN manifest entries matched (missing $NMI, extra $NX, different other than the exception $DOTH; exception built and = pin A or B: $XS)" \
          bash -c "[[ '$NI $NMI' =~ ^[0-9]+\ [0-9]+$ ]] && [ '$NMI' = 0 ] && [ '$NX' = 0 ] && [ '$DOTH' = 0 ] && { [ '$XS' = A ] || [ '$XS' = B ]; } && [ \$(( $NI + $XISB )) = '$N_LEAN' ]"; fi
      else echo "INFO 7h without --mirrorpath: differences in modules with linter messages are expected (source path stored in the .olean)" | tee -a "$V"; fi
    else bad "7h MIT manifest sha256 != $MIT_SHA (file changed upstream?)"; fi
  fi
  # 7f leanchecker (v7.14: after 7h; nothing in 7g..7h reads a 7f result). The real 7f: plan (closure sizes from the pristine sources; advisory: decides concurrency only), tiers, retry, verdict
  NM=$(wc -l < "$VER/modules.txt")
  lc_plan "$VER/source-modules.txt" "$VER/modules.txt" "$SRC/src" "$VER" "$LC_MEM" "$LC_FILL" "$LC_JOBS" "$OLEANGUARD" | tee -a "$V" || bad "7f plan (lc_plan) failed"
  LCSPEC=(); for j in $(ls "$VER" | sed -nE 's/^lc-tier-([0-9]+)\.txt$/\1/p' | sort -nr); do LCSPEC+=("$j:$LC_MEM:$VER/lc-tier-$j.txt"); done
  # v7.15: guard re-run + unchanged top-level listing of $B immediately before the tiers
  LPO2=0; LPM2=$(lp_lc_ok) || LPO2=$?; LPL1=$(lp_list) || LPL1=find-failed; echo "7f guard re-run: $LPM2; top-level listing sha256 start $LPL0 now $LPL1" | tee -a "$V"
  chk "7f LEAN_PATH guard re-run right before the 7f tiers holds and $B's top-level listing is unchanged since the start of step 7 (v7.15, AUDIT §AA AA-2)" \
    bash -c "[ '$LPO' = 0 ] && [ '$LPO2' = 0 ] && [ '$LPL0' = '$LPL1' ] && [ '$LPL0' != find-failed ]"
  if [ "$LPO" = 0 ] && [ "$LPO2" = 0 ] && [ "$LPL0" = "$LPL1" ]; then LP_LC=$B:$DEPS; else LP_LC=$LP_ARCH; fi
  # v7.15 route short: the same roots, same order, as read-only bind mounts with short names inside each lc
  # unit; lc.sh checks them (LC_MAP: device+inode = source, no symlink, sysroot /mnt/t) before any module runs
  LCROUTE=long; SE15=("${SBX_ENV[@]}")
  if [ "$LC_ROUTE" = short ] && [ "$LP_LC" = "$B:$DEPS" ] && [ -d /mnt ] && [ ! -L /mnt ]; then
    LCROUTE=short; LCR_I=0; LPS=; LCMAP=; for LCR_R in ${LP_LC//:/ }; do if [ "$LCR_R" = "$B" ]; then LCR_T=/mnt/p; else LCR_T=/mnt/$LCR_I; LCR_I=$((LCR_I+1)); fi
      LPS+=:$LCR_T; LCMAP+=";$LCR_T=$LCR_R"; SBX_PROPS+=(-p BindReadOnlyPaths="-$LCR_R:$LCR_T"); done
    LPS=${LPS#:}; LCMAP="${LCMAP#;};/mnt/t=$TC"; SBX_PROPS=(-p TemporaryFileSystem=/mnt:ro "${SBX_PROPS[@]}" -p BindReadOnlyPaths="$TC:/mnt/t")
    SBX_ENV+=(-E LC_MAP="$LCMAP" -E LC_TCBIN=/mnt/t/bin); LP_RUN=$LPS
    echo "7f route short (v7.15): LEAN_PATH $LPS; map $LCMAP" | tee -a "$V"
  else LP_RUN=$LP_LC; echo "7f route long: LEAN_PATH $LP_LC (LC_ROUTE=$LC_ROUTE)" | tee -a "$V"; fi
  lc_tiers lc "$LP_RUN" "" "$LC_RETRY_MEM" "${LCSPEC[@]}"
  SBX_PROPS=(); SBX_ENV=("${SE15[@]}")
  if [ "$LCROUTE" = short ]; then LCM_BAD=0; for f in "${LCT_OUTS[@]}" ${LCT_RETRY#-}; do grep -qxE 'LCMAP ok [0-9]+ mounts, sysroot /mnt/t' "$f" || LCM_BAD=$((LCM_BAD+1)); done
    chk "7f route short (v7.15): every lc tier/retry unit verified its /mnt bind mounts (device+inode = source, no symlink) and sysroot /mnt/t before running modules" [ "$LCM_BAD" = 0 ]; fi
  le=0; LCR=$(lc_verdict "$VER/modules.txt" "$VER/lc-oom-victims.txt" "$LCT_RETRY" "${LCT_OUTS[@]}") || le=$?
  echo "leanchecker: $LCR; max lc unit exit $LCT_E" | tee -a "$V"
  chk "7f leanchecker accepts all $NM modules (each rc=0 without signal on the first attempt, or OOM-killed and rc=0 on its one serial retry)" [ "$le" = 0 -a "$LCT_E" = 0 ]
  if (( FRESH )); then ef=0; run lcfresh "$LP_ARCH" /usr/bin/time -v leanchecker --fresh "$ROOTMOD" > "$VER/leanchecker-fresh.out" 2>&1 || ef=$?
    chk "7f leanchecker --fresh $ROOTMOD exit 0" [ "$ef" = 0 ]; fi
  if (( OLEANGUARD )); then
    echo "oleanguard statistics: build log $(awk '/oleanguard: pid [0-9]+ max_maps/ && !d[$0]++ {n++; if ($0 ~ /denied [1-9]/) k++} END {printf "%d distinct process lines, %d with denied>0", n, k}' "$L"); step 7 $(grep -rh 'oleanguard: pid [0-9]* max_maps' "$VER" 2>/dev/null | awk '{n++; if ($0 ~ /denied [1-9]/) k++} END {printf "%d process lines, %d with denied>0", n, k}') (in $VER/og-stats.txt, lc*.out, sb/*/export.err, sb/*/nanoda.err)" | tee -a "$V"
  fi
  # keep the generated scripts with the results; then lock $VER root-owned read-only (chown -R / chmod -R do not follow
  # symlinks; every sandbox has ended), so the logs do not stay owned by the build user
  install -d -o root -g root -m 755 "$VER/scripts"; cp -P "$ADMIN"/v/* "$VER/scripts/"
  chown -R root:root "$VER"; chmod -R a-w "$VER"
  # v7.2: crash reports created during step 7 for the build user's uid (the 7f fake-checker self-test crashes on purpose)
  u=$(id -u "$BU"); while read -r f; do [ -n "$f" ] && [[ $f == *".$u."* ]] || continue
    echo "removed crash report of this step (uid $u): $f $(stat -c %s -- "$f") B" | tee -a "$V"; rm -f -- "$f"
  done < <(LC_ALL=C comm -13 <(echo "$CRPRE") <(find /var/crash /var/lib/systemd/coredump -maxdepth 1 -type f -printf '%p\n' 2>/dev/null | LC_ALL=C sort))
  # v7.7: the verdict-scope line needs the expstream checks of the decoupled route (3 + 5 TYPE-IS on Main)
  if (( INDEP )) && (( ! DIRECT_PIPE )); then NXW=3; [ "$ROOTMOD" = Main ] && NXW=8
    NXP=$(grep -c '^PASS 7j expstream' "$V" || true); NXF=$(grep -c '^FAIL 7j expstream' "$V" || true)
    chk "SCOPE precondition (v7.7, AUDIT §R R-5): the $NXW 7j expstream checks ran and passed (PASS $NXP, FAIL $NXF)" [ "$NXP:$NXF" = "$NXW:0" ]; fi
  S7_DONE=1; echo "== VERIFY: $FAILS failed check(s); details $V and $VER/  ($(date -u +%FT%TZ))" | tee -a "$V"
  if (( SELFTEST )); then echo "$TESTMARK: $FAILS failed check(s); a test run prints no SCOPE line and exits 3 (1 if a check failed) (v7.7, AUDIT §R R-2)" | tee -a "$V"
  elif (( FAILS == 0 )); then
    if (( ! INDEP )); then echo "SCOPE: --no-indep: the independent kernels (nanoda, con-ron) and the own axiom walk were NOT run. This pass is NOT a soundness verdict (paper §5)." | tee -a "$V"
    elif [ "$ROOTMOD" != Main ]; then echo "SCOPE: root module $ROOTMOD only (small/--target mode): the checks of the paper's verdict standard passed for the statement definitions, not for the Main theorems. This pass is NOT a soundness verdict on Main (RH/GRH theorems)." | tee -a "$V"
    else echo "SCOPE: full build, root module Main: every check of the paper's verdict standard (§5) run by this script passed (7e StmtCheckM + #print axioms, 7f leanchecker on every module, 7i own axiom walk, 7j nanoda strict on the Main cone with the 5 theorems printed as pinned, 7j expstream: the Statements cone inside the Main cone export identical to the pinned reference d40a2247... and the 5 theorem types .const <Statements Prop> [], 7k cone: patched con-ron on a second, independently produced export of the Main cone (equal sha256, bytes, records; route $ROUTE), 7g negative controls incl. the export and pipe routes); 7k env (con-ron --olean Main over the whole environment) is informational: ${EC:-not run}. This is a statement about what these checkers accepted under the trust assumptions in the paper (§5, §7), nothing more." | tee -a "$V"; fi
  fi
  (( FAILS == 0 )) || exit 1
fi
echo "== reproduce.sh done $(date -u +%FT%TZ); log $RLOG"
if (( SELFTEST )); then echo "== $TESTMARK: exit 3"; exit 3; fi
