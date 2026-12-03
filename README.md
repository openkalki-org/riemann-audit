# Reproduction and soundness audit of a claimed Lean 4 formalization of the Riemann Hypothesis — artefact

Artefact repository for the paper

> Robin Dey, *An independent reproduction and soundness audit of a claimed Lean 4 formalization of the Riemann
> Hypothesis*, version 1.0, 3 December 2026. arXiv identifier to be added after announcement.

Version 1.0 of this tree (released 3 December 2026) accompanies version 1.0 of the paper. Section numbers "paper §N"
refer to that version.

## What this is

On 20 November 2026 a note announced a proof of the Riemann Hypothesis and of the Generalized Riemann Hypothesis for
Dirichlet L-functions, together with a Lean 4 formalization. The claimed proof and its formalization are the work of
L. Alpöge, who reports working with Claude (paper §1). This repository belongs to a **verification and audit report**
on that formalization; it contributes no mathematics. We do not claim to have proved RH. The paper reports which
software accepted what, under which trust assumptions, and what remains for humans (paper §6.10, §8).

The files here let a reader re-run our procedure and check the paper's measured claims against hashes:

| path | what |
|---|---|
| `reproduce.sh` | the release script (paper §9), version 7.17 (412,451 B, SHA-256 `8f916486c02fe3c3fab4ba584d7f963c5086bd8ba152ff8d2dbf07a151ab815a`) = version 7.16 (`b420763b…88f1`) with comments reworded only: no code change, only the printed version label differs |
| `docs/ARTEFACT-README.md` | operational record that does not fit in the paper: script versions and tests, reviews of our wrappers, build internals, records of the replay re-runs |
| `EVIDENCE-LEDGER.md` | the paper's measured claims mapped to public identifiers (hashes, URLs) and to how each can be checked |
| `records/FINAL-STEP-SUMMARY-v7.15.md` | check-by-check summary (105 passed, 1 failed, 8 informational) of the final step of `reproduce.sh` 7.15 on our full build, derived from the full report |
| `map/READING-LIST-20261120.md` | the ranked reading list of thirty declarations with verbatim statements (paper §7); an unrevised working note of 20 November 2026 |
| `CITATION.cff` | citation metadata |
| `LICENSE-CODE`, `LICENSE-DOCS` | licences (see "Licence" below) |
| `SHA256SUMS` | SHA-256 of every other file in this tree |

## What is not included, and where to find it

- **The archive under study** (`lean.tar.gz.part01` … `part14`, 239,275,554 B, concatenation SHA-256
  `9631b4f020199e580ba86178cb56c6e9b09f690c2369a80dc4334aa93f49c7fc`). It carries no licence, so we do not
  redistribute it; `reproduce.sh` fetches it from the publisher's URLs (`https://alpo.ge/lean.tar.gz.part01` …) and
  checks every hash.
- **The Main-cone exports** (about 61.6 GB each, uncompressed). Our export of the cone of the five Main theorems is
  61,571,291,492 B with SHA-256 `8d610b3bbc31a5c3798c5fc9539d22976546f1b4a9bd99e8f3d937ed71f9904a`; the third-party
  export published at `https://math.mit.edu/~drew/grh/` is 61,570,595,788 B with SHA-256
  `5ea74b912147c5c93cc2b6d70cc727cf908df2f62ac6a20480a3fa02f6be244e`, and our re-export over its published target list
  reproduces it byte for byte (paper §6.6). Both can be regenerated with `lean4export` from a build; neither is
  stored here.
- **Our full run records** (build log, verification reports, per-module replay logs). They contain host-specific paths;
  their SHA-256 are listed in `EVIDENCE-LEDGER.md` (status "record") and they are kept by the author.
- **Construction details of the fourth and fifth negative controls** beyond the paper and the public Lean issues
  #16674 and #16675.

## Re-running

Read paper §9 and `docs/ARTEFACT-README.md` §1 first. In short: Ubuntu 22.04 or later with systemd (≥ 249) and
cgroup v2; root access, starting from a clean environment; one run per host at a time; a dedicated build filesystem of
about 200 GB whose path is root-owned at every level; `vm.max_map_count` of at least 262,144 (or the loader shim);
for the full mode, a machine on which a 200 GiB sandbox fits (the export stage alone peaked at 154.0 GiB). The script
builds and checks the archive as an unprivileged build user in a sandbox with the network off; downloads and
dependency fetches run earlier, with the network on and no project code elaborated (paper §9, step 4). Do not run it on a
machine that holds credentials or data you care about. `bash reproduce.sh --help` (as root) lists its options.

Known outcome: **with version 7.15, 7.16 or 7.17, expect `FAIL 7f` (out of memory) on a host like ours** — on our
551 GiB machine, 4 targets of Lean's per-module replay ran out of memory even with a 520 GiB limit at 78 worker
threads, and completed only with one worker thread, outside the script (paper §6.9, §9).
Versions 7.16 and 7.17 have not themselves been run; 7.16 differs from 7.15, which ran on our full build, only in memory
defaults and version labels, and 7.17 differs from 7.16 only in comments and the version label. A pass of the script is not a soundness verdict on `Main` by itself; the paper states what is.

## How to cite

Cite the paper (arXiv identifier above, once assigned) and, for the files, this repository's archived release:
Zenodo DOI [10.5281/zenodo.24792315](https://doi.org/10.5281/zenodo.24792315). Repository: https://github.com/openkalki-org/riemann-audit.
Machine-readable metadata: `CITATION.cff`.

## Licence

- Code (`reproduce.sh`): MIT licence, see `LICENSE-CODE`.
- Documents (the Markdown files): Creative Commons Attribution 4.0 International (CC BY 4.0), see `LICENSE-DOCS`.

Neither licence covers the third-party archive, Mathlib, Lean or the checkers the script fetches; their own licences
apply.

## Contact and disclosure

Robin Dey, OpenKalki — openkalki@proton.me.

The measurements, scripts and documents were produced with the help of AI agents under the author's direction, as
described in the paper's acknowledgements; AI systems are not authors, and the author is responsible for the content.
