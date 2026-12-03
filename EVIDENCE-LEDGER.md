# Evidence ledger — public identifiers for the paper's measured claims

Repository version 1.0 (3 December 2026). Companion to the paper, version 1.0 ("paper §N").
Each row maps a measured claim of the paper to the public artefact, file or hash that identifies it, and says how it can
be checked. Hashes are SHA-256. Status column:

- **RC** — the identifier is in this repository (`reproduce.sh` pins it, or it is one of these files);
- **public** — a third-party public source (URL as cited in the paper's bibliography); the paper reports our own
  measurement of it, not the third party's claims;
- **record** — our own run record (logs, reports, hash lists), kept by the author and not in this repository (large, or
  containing host-specific paths); its SHA-256 is given where it identifies the record. A derived public summary of the
  final-step report of our full build is `records/FINAL-STEP-SUMMARY-v7.15.md`.

Third-party claims summarised in paper §2 (others' builds and checks) are attributed there to their sources and are not
our measurements; they are not repeated here.

## A. Inputs and statements

| # | Claim (paper §) | Identifier | How to check | Status |
|---|---|---|---|---|
| A1 | The archive: 14 parts, 13 × 18,000,000 B + 5,275,554 B = 239,275,554 B (§3) | concatenation `9631b4f020199e580ba86178cb56c6e9b09f690c2369a80dc4334aa93f49c7fc`; parts at `https://alpo.ge/lean.tar.gz.part01` … `part14` | `reproduce.sh` step 1 (per-part and concatenation hashes) | public + RC |
| A2 | 175,190 tar entries, all regular files under `lean/`; 175,187 project `.lean` files; per-file manifest (§3, §9) | pinned source manifest `859c80e3fe4912ad9e18ad359edbfdc62fb845ad340add30b5caa0fdc74d2ee1` | `reproduce.sh` step 2 | RC |
| A3 | Key files (§3, Table 1): `src/Main.lean` (433 B), `src/Statements.lean` (783 B), `src/Supplements/Kernels/MainTheorems.lean`, `lakefile.toml`, `lake-manifest.json`, `lean-toolchain` | `017645ca448f2fd1f6fd5c4c2cb2c6e96e472725be13f6e180ca6e1574360939`, `79ef7ca776e42abe1f46caee13ea09bd19f1e2d0b1620d8d5d200258f33b47bf`, `1e734200b9b6a6d2a968743bd0c433d614bd6606cf538ac6d4f0ff70044dde53`, `b831ad8cac0babb7bf713433259bdfe5163e58c90734e86d71536d4e30ddec4c`, `fee57ee9ed399d0a638ca955e5ad40a37a36eeb9b6dfd9f5964114fa7bbe4774`, `3aac669c7a910ec2389f4e4f921b605adf6ebf2d1e0c9b9cd0be4d33f3f5db71` | `sha256sum` on the extracted archive | public |
| A4 | The note `remark.pdf` (§1.1) | `3fc97784b71ddd44ff8aa0a177e99622a1c61b13cfa843a0989ee4a7a0cfeb8d`, `https://alpo.ge/remark.pdf` | `sha256sum` | public |
| A5 | Toolchain Lean v4.33.1 (§5) | commit `819816b2e0a3bf405af45ae5c7af2491d8f5bee6`; release asset `lean-4.33.1-linux.tar.zst` `890afd185370f85666025b883914ab4f4b339136f8c96167b69cfb62aecaf235` | GitHub release digest; `reproduce.sh` step 3 | public + RC |
| A6 | Mathlib pinned revision (§3, §4) | `0df444a360eaa60ab8c11dca51a86af692955474` | `lake-manifest.json` of the archive; `reproduce.sh` step 4 | public + RC |
| A7 | Independent checkers built from pinned sources (§6.4) | nanoda_lib `0da9f98f`, con-ron `de06320f`, lean4export `15f6055e`; con-ron patches `3114e07d64f349b3537e53dcfcc915f611c23dd125d123662eb7f49961051b68` (thread stack), `84810dbe22e0923f6ecdcff87422249e98c1f7d27264d51cce5c3b6a1a99c975` (pipe), resulting `driver.rs` `b1392901056da75351aea56c30b25f5b5f8fc5924f20f4d7180b977398b15ddf` | `reproduce.sh` step 4 (embedded, hash-pinned) | RC |

## B. Statement identity (Mathlib built from source)

| # | Claim (paper §) | Identifier | How to check | Status |
|---|---|---|---|---|
| B1 | Export of the cone of the five statement constants (53,716 declarations), 350,783,695 bytes, byte-identical in the archive build, in a copy of `Statements.lean` over the cached Mathlib and in one over Mathlib built from source (§6.5) | `d40a22478698adfed6d40cde6ea945ff9408e1a0f741fd61b2555ec4acea8bf6` (roots in the order quoted in the paper) | `reproduce.sh` step 7 (small mode requires this file) | RC |
| B2 | Order-independent fingerprint of the statement cone (§6.5, App. C) | `a00508f924e6ee7739228ac18c910f1f0119de45ddf0b22c351dfe0f7f49644c` | `reproduce.sh` step 7 comparison program | RC |
| B3 | Per-constant reference digests of the statement cone | `b5ec920d21e63ae086942a7fb2e82b211a7674aa8122cd0a474b00ecd09aa1b8` | pinned in `reproduce.sh` | RC |
| B4 | Same declarations in the swapped root order (§6.5, App. C) | `d9907824…` (same size; 53,716 / 53,716 declarations identical) | re-export with the swapped order | record |

## C. Our full build (second machine)

| # | Claim (paper §) | Identifier | How to check | Status |
|---|---|---|---|---|
| C1 | `lake build --no-ansi` of all default targets: 15 h 44 min 46 s, `Build completed successfully (183903 jobs).`, exit 0, 0 error lines, 0 `sorry` warnings; 175,187 modules with `.olean` and trace (§5.7) | build log `4d9a85dca699fd209462cee66ea1266f21d4d3cbea760a2f2422ef46cb5ad13d` | log | record |
| C2 | Built-module set equals the source manifest (§5.7) | built-file manifest `ae0f0fa0fcf25176dc255abae17bf02c7a6de0d7dcd2304e3c627e030c103a02` | compare with A2 | record |
| C3 | All 175,187 project `.olean` files identical to the publisher's manifest; 0 different, missing or extra (§6.9) | publisher's manifest `375cbee2fc3fc0f5088ef2e6dc9a5ac5530924310dc62422ec65aac9dc4c1d25` (`https://math.mit.edu/~drew/grh/`); the one non-deterministic module `…/RankPointCounts/LocModel.olean` had pin A `b55278e22939409c55d8085f8b9d26431b3bef5132a5b07166ec8fd4c4092ae4` (pin B `612ca2f7fae47c832214d298427ec1fcdf7f35861402f7b9de200042801afda7`, from the publisher's sandbox manifest `51319e37e06fd80dc16cdbe3380e13967603cc36d529389f835ca48076c24859`) | `reproduce.sh` check 7h | public + RC (+ record) |
| C4 | Final step of `reproduce.sh` 7.15 on the full build: 105 checks passed, 1 failed (7f, out of memory, 0 rejections), exit 1, ended 15:09 UTC on 25 November (§5.7, §9) | `reproduce.sh` v7.15 `1e34803f5c1a10298eca1b79686e1d4755ce561746791839864fa7f4ef6911b2` (413,643 B); verification report `41823a5d44060880dfdb737baddea8e4e1597160c2c44a0be5b69570a11d91b7` | report; summary `records/FINAL-STEP-SUMMARY-v7.15.md` | record (+ summary in repo) |
| C5 | Axiom walk on `Main`: 1,478,243 constants, only the three standard axioms (§5.7, §6.1) | — | `reproduce.sh` step 7 | record |

## D. Main-level kernel checks

| # | Claim (paper §) | Identifier | How to check | Status |
|---|---|---|---|---|
| D1 | The publisher's export of `Main`: compressed 7,699,933,588 B, decompressed 61,570,595,788 B; both hashes equal to the published ones (§6.6) | compressed `61a8938ad5f5e57397c1c0e3b954916af546d9004ade01c3555744a681b05381`, decompressed `5ea74b912147c5c93cc2b6d70cc727cf908df2f62ac6a20480a3fa02f6be244e` (`https://math.mit.edu/~drew/grh/`) | `sha256sum` in a stream | public |
| D2 | On D1: nanoda (strict) `Checked 1484733 declarations with no errors`; con-ron (stack patch) `accepted 1468418 declarations (--verified)`; statement cone identical to B1, fingerprint B2 (§6.6) | D1 + A7 + B1/B2 | re-run the checkers on D1 | public input + record |
| D3 | Our export of the cone of the five Main theorems: 61,571,291,492 B, 1,468,418 declaration records (§6.6, §6.9) | `8d610b3bbc31a5c3798c5fc9539d22976546f1b4a9bd99e8f3d937ed71f9904a` | `reproduce.sh` step 7 export | record |
| D4 | D3 and D1 have the same order-independent fingerprint over all 1,484,733 declarations and 1,080,769,508 lines each (§6.6) | `a914b045fb10488df5263cc8607fbebdbff177557a7afe2df79a472663d08b5d` | comparison program | record |
| D5 | The first 61,571,290,481 bytes of D3 have the hash reported by third parties for the export over the five theorems alone (§6.6) | `4301ce4828d397c728e87f3e6a1251aa42abe5e12809bb9e0b73cc3d33072e7e` | `head -c 61571290481 \| sha256sum` | record + public |
| D6 | Re-export of our build with the published list of 38 target names gives D1 byte for byte (§6.6) | target list `9eeb2e5e55be4a78f6e4983fc950dba915b45ad8aeb7a02a32341927a89e05e8`; output = `5ea74b91…` | re-export | record |
| D7 | nanoda (strict) on D3: `Checked 1484733 declarations with no errors`, exit 0, 72.0 GB resident; comparison program: three standard axioms, statement cone = B1, five theorems typed by the statement constants (§6.9) | D3 | `reproduce.sh` step 7 (7j) | record |
| D8 | con-ron on the second pass of D3 (same bytes): `accepted 1468418 declarations (--verified)`, exit 0, 44.9 GB resident (§6.9) | D3 | `reproduce.sh` step 7 (7k) | record |
| D9 | Whole environment, informational: `con-ron --olean Main` `accepted 2660201 declarations (--verified)` = EnvCount's count (§6.9) | — | `reproduce.sh` step 7 (7k env) | record |
| D10 | Lean v4.35.0 bundled checkers on D3 (pass A), network-off sandbox; each run hashed and counted the stream it read (D3's bytes, lines and hash wherever read in full): nanoda 0.4.19 (strict, three permitted axioms) `Checked 1484733 declarations with no typechecker errors`, exit 0, 1 h 12 min (one pretty-printer error, "Unable to print axioms"); bundled con-ron declined after 8.23 GB of the stream (exit 2, `arena: expr constructor at capacity`; no verdict); con-leche no verdict (exit 3, internal error `fuel exhausted: whnf loop`); both `leanchecker --from-export` and `leanchecker-paranoid` read the whole stream (hash matched); neither finished within its 14 h runtime limit (systemd `Result=timeout`; `leanchecker --from-export` stopped 16:15 UTC, `leanchecker-paranoid` 19:28 UTC on 28 November; empty output; no verdict; for scale, the publisher's page reports 48 h 3 min and 72 h 20 min single-threaded for its v4.36 default and paranoid runs); lean4lean not run (incompatible with v4.33.1 exports) (§6.8, §6.9) | toolchain `lean-4.35.0-linux.tar.zst` `7289597a44543246c9227b8cae501767e095ce17f6d448b95fc4a8dc97268f6d`; input D3 | run logs | public toolchain + record |

## E. Per-module replay (`leanchecker`)

| # | Claim (paper §) | Identifier | How to check | Status |
|---|---|---|---|---|
| E1 | Script run: 175,149 runs exited 0; 38 killed for lack of memory; a serial retry at 200 GiB completed 19; no rejection (§6.9) | retry record `277a1f5a102f45b7cf6d88bd9a4abfbbcf8ba84500d3f020f45b4d6b9da7c71e` (lcr.out) | records | record |
| E2 | Re-runs with `lcm.sh` v2 at 520 GiB: 15 of 19 exit 0, 4 out of memory; the 4 with `LEAN_NUM_THREADS=1` (deviation): all exit 0, 6.3–6.5 GiB; no rejection at any setting (§6.9, §9) | `lcm.sh` v2 `e18878c19f7b79cdef8c50a05b7257c7973443d7f435e6652b57dd9ecaed3fe0` (v1 `7e2149dad79ebe7ccc199b5dfcc406bdf75715700cd3111af0ec2d24a290e7bc`); records SHA256SUMS `de9e8111974b3c6bb636991468087f982a682f85680b3cc38ce055d1d86a8e69` (run #2), `f54d51dc3aa60d4a678f59be33bc4e66472301aad098e35a2492af041fca8ad7` (one-worker run) | records | record |
| E3 | Build tree unchanged across the re-runs (§6.9) | build-directory listing hash `44775365900d1049b6fb15a515461a3fd44e0244531fbab0c6ce202311e634b4` | listing before / after | record |

## F. Negative controls and the release script

| # | Claim (paper §) | Identifier | How to check | Status |
|---|---|---|---|---|
| F1 | First three negative controls, forged axiom name, forged axiom and quotient types, compiler-trust use: refused / declined / flagged as stated (§6.7, App. C) | sources embedded in `reproduce.sh`; forged-name control export 942,990 B `bfbfc18d64681396520cf696413d6c00a8e455dc49d345b881934cdcf7700a66` | `reproduce.sh` step 7 (7g) | RC |
| F2 | Fourth and fifth controls (§6.7, App. C.2): behaviour only; public as Lean issues #16674, #16675 | `https://github.com/leanprover/lean4/issues/16674`, `…/16675` | — (no construction recipe released) | public |
| F3 | Release script (§9) | `reproduce.sh` v7.17 `8f916486c02fe3c3fab4ba584d7f963c5086bd8ba152ff8d2dbf07a151ab815a` (412,451 B; never run; = v7.16 `b420763b…88f1` with comments reworded only, no code change) | `sha256sum reproduce.sh` | RC |
| F4 | Small-mode passes of earlier versions (§9; ARTEFACT-README §1, §3) | version hashes in ARTEFACT-README §1 | verification reports | record |

## G. Map

| # | Claim (paper §) | Identifier | How to check | Status |
|---|---|---|---|---|
| G1 | Ranked reading list of thirty declarations with verbatim statements (§7) | `map/READING-LIST-20261120.md` (working note of 20 Nov 2026, unrevised; known differences from the paper listed at its top) | read against the archive source | RC |
