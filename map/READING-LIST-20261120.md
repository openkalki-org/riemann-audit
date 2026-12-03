# Ranked reading list for human referees (source level, provisional) — working note of 20 November 2026

This is the "ranked list of thirty declarations with verbatim statements" referred to in the paper's map section (§7). It is an
**unrevised working note**, written on 20 November 2026 before our full build, by hand-reading the pristine archive
source (read-only; no archive code executed). Lean text is quoted verbatim from the source (comment-stripped; long
bodies elided with `…`). File paths are relative to `src/`; `D.AA` = `Development/AutomorphicArithmetic`,
`CB` = `D.AA/CharacterBoxes`, `TPS` = `D.AA/ThetaCorrespondence/ThetaPairLifts/ThirdPlaceSeries`.

**Nothing here is kernel evidence**, and where this note differs from the paper, the paper prevails. Known differences:
- "P2" below means the constant-closure measurement on the built environment, which was made later: see paper §7.1
  and §7.4 (closure of the five Main theorems: 1,478,243 constants; 215 of the 218 source-proved `Published`
  propositions lie in it).
- Warning 1: "1,511 of them are reached by the name crawl" is superseded: 1,575 of the 1,864 named `UnusedSlotNN`
  declarations lie in the closure of the Main theorems (paper §7.3).
- Warning 3 and item F: "only hypotheses (never proved)" is a source-level heuristic meaning that no closed theorem
  states exactly that proposition; most such propositions also occur in other roles (paper §7.4). "Claimed proved"
  means that a closed source-level proof exists; whether it is correct is the kernels' job (paper §6).
- `PUBLISHED.md`, `decls.tsv` and the `show.py` / `litbodies.py` helpers named below are internal working files of
  our team and are not part of this repository.

Verdict vocabulary (vs. the classical theorem that the *name* or remark.pdf suggests):
**matches** · **weaker** · **stronger** · **different** (no direct classical counterpart / a reformulation) · **unclear** (not enough read).
A verdict is about the *statement*; whether the archive's *proof* of it is correct is the kernel's job.

### Three general warnings for readers
1. **Names are not reliable.** Identifiers look systematically placeholder-like/reused: e.g. `Formalism.HC.An.abelian₂` is
   `ArithmeticFunction.vonMangoldt` (TotientGaloisClasses/Analytic.lean:9) while ≥ 20 other unrelated `…abelian₂` exist;
   1,874 declarations live in namespaces called `UnusedSlotNN` and 1,511 of them are reached by the name crawl;
   `GlobalTheory.Published.UnusedSlot72 : Prop := True` (see #30). Read definitions, never names.
2. **Definitions are duplicated** across namespaces (e.g. `CuspSub` is defined 3× with identical fields:
   `GlobalTheory.CuspRep`, `GlobalTheory.CuspNF`, `UpperTheory.V.TR`; `IsRegAlg` ≥ 4× with *different* bodies). A referee
   must resolve which one a statement uses (P2 `#print` will settle).
3. **The chain uses archive-specific variants of the big Langlands-programme inputs, not the literature statements.**
   The full literature versions exist as Props but are *only hypotheses* (never proved, see PUBLISHED.md):
   `GlobalTheory.Published.LocalLanglandsGL` (∃! rc, `IsRec`), `GaloisRepOfPolarizedPair`/`GaloisRepOfPolarizedCuspidal`
   (`IsGalRepOf`). What is proved and used is `RecTExists` (#22–23) and `Row0b` (#19), which are **weaker/different** (depth-zero/tame
   cases; junk values elsewhere). This is legitimate in Lean (soundness is unaffected) but it is where the mathematics lives.

---

## A. Top of the chain (last mile; short, Mathlib-level)

**1. `Main.lean` + `Statements.lean`** — *matches.* `theorem riemannHypothesis : RiemannHypothesis := rhOfAll` (Mathlib's
`RiemannHypothesis`); the 4 other theorems use Props from `Statements.lean:2–13` (zeta zeros on the line, $L(\chi,s)\ne0$ for
Re s>1/2, zeros of $L(\chi,\cdot)$ in the strip on the line, primitive version). Fidelity of these Props vs Mathlib: paper §4.3.

**2. `Supplements/Kernels/MainTheorems.lean:6–14`** — wiring, *n/a.*
```
theorem allChi : UpperTheory.EveryCharacter := UpperTheory.FinalTheorems.everyCharacter
theorem rhOfAll : RiemannHypothesis := Formalism.VW.rh_of_every allChi
theorem claimAll : Claim.HalfPlane ∧ Claim.Strip ∧ Claim.Zeta := ⟨allChi, Claim.strip allChi, Claim.zeta allChi⟩
```

**3. `UpperTheory.EveryCharacter`** (CB/EveryCharacter.lean:12) — *matches* GRH for Dirichlet L-functions in the form
"no zeros in Re s > 1/2" (equivalent to GRH via the functional equation, which is how #4 uses it).
```
def UpperTheory.EveryCharacter : Prop :=
  ∀ (N : ℕ) [NeZero N] (χ : DirichletCharacter ℂ N) (s : ℂ), 1 / 2 < s.re → (χ ≠ 1 ∨ s ≠ 1) → DirichletCharacter.LFunction χ s ≠ 0
```
(Mathlib's `LFunction` for χ = 1 is ζ; s = 1 is excluded for it — correct, since Mathlib assigns a junk value at the pole.)

**4. `Formalism.VW.rh_of_every`, `critLine` (Formalism/GammaFactorNonvanishing/CritLine.lean, 32 lines), `rh_of_right`
(RhOfRight.lean), `Claim.*` (CB/ClaimStrip.lean, 104 lines)** — *matches* (standard deduction by the functional equation +
Γ-factor nonvanishing, all Mathlib lemmas). Alternative copy: `UpperTheory.riemannHypothesis_of_everyCharacter`
(CB/RiemannHypothesisOfEveryCharacter.lean:214, uses `completedRiemannZeta_one_sub`, `Complex.Gammaℝ_eq_zero_iff`) — see MAP.md §"Alternative RH path".

**5. `UpperTheory.FinalTheorems.everyCharacter` / `everyCharacter_of_row`** (CB/MainConclusion.lean:6–9) — wiring.
```
theorem UpperTheory.FinalTheorems.everyCharacter_of_row
    (h : UpperTheory.GalStar.Row0b fun h rc => UpperTheory.Zero.LLC.IsRecT h rc) : UpperTheory.EveryCharacter :=
  UpperTheory.LiteratureTheorems.every_character_of_literature_of_vWin
    ⟨h, UpperTheory.Zero.LLC.recTExists, h⟩ (UpperTheory.One.vwin_of_row h)
theorem UpperTheory.FinalTheorems.everyCharacter : UpperTheory.EveryCharacter :=
  UpperTheory.FinalTheorems.everyCharacter_of_row UpperTheory.Gal.Int.galoisLocalGlobalStrong_recParameter
```
So GRH is derived from **three proved archive theorems**: `Row0b` (#19), `RecTExists` (#22), and `VWin` (#16, itself from `Row0b`).

## B. The analytic core: from a bound on a weighted prime sum to zero-freeness

**6. `Formalism.HC.ZeroFreeAll`, `ZeroFreeOn`, `PChar`, `PChar.ZeroFreeAbove`** (Formalism/SharpRestriction/RamificationFrobenius/
TotientGaloisClasses/{ExplicitFormulaErrorOfHostConditions.lean:10–17, PrimePairSizeCondition.lean:6–31}) — *matches* GRH for primitive χ.
```
structure PChar where  N : ℕ  [ne : NeZero N]  χ : DirichletCharacter ℂ N  prim : χ.IsPrimitive
def PChar.ZeroFreeAbove (ψ : PChar) (θ : ℝ) : Prop := ∀ s : ℂ, θ < s.re → DirichletCharacter.LFunction ψ.χ s ≠ 0
def ZeroFreeOn (Q : PChar → Prop) : Prop := ∀ ψ : PChar, Q ψ → ψ.ZeroFreeAbove (1 / 2)
def ZeroFreeAll : Prop := ZeroFreeOn fun _ => True
```

**7. `UpperTheory.Top.imprimitive`** (CB/Imprimitive.lean:4) — *matches* (primitive ⇒ all χ via `LFunction_changeLevel` and
$|\chi(p)p^{-s}|<1$ for the finitely many Euler factors; fully written out, ~30 lines). Good short read.

**8. `UpperTheory.Top.every_character_of_green_v_win` / `zero_free_all_of_green_v_win`** (TPS/TopPlug.lean:12–16) — wiring; the three
hypotheses carried here are `GlobalTheory.GLq.Green` (#24), `UpperTheory.Top.VWin` (#16) and
`Nonempty (GlobalTheory.Fc.HypsAlt (fun 𝒞 => Closed 𝒞 fun Fm _ => LinkN Fm) GlobalTheory.Fc.DefiniteSideCondition)` (#25).
```
:= h.elim fun h => UpperTheory.Top.zeroFreeAll_of_topG (la := 3 / 2) (by norm_num)
    (GlobalTheory.Fc.forall_goal_of_shape_of_hyps _ _ _ _ (UpperTheory.Top.shape_closed_link_n_of_green hG) trivial trivial h)
    fun ψ => UpperTheory.Top.supplyChi ψ (hV ψ)
```

**9. `UpperTheory.Top.zeroFreeAll_of_topG` + `TopG` + `FamilyClassConnected`** (CB/ZeroFreeAllOfTopG.lean:11–26, CB/DivinNOfHypV.lean:12) — *different*
(archive-specific). `TopG`: for every `la>1` and requirement `G` with a host supply `HostExW la G.req`, if every family in
`G.cls la` satisfies `HypV`, then the family class is "connected", i.e. for all small ε there is a family `Fm` and $x_0$ with
`ChainTied Fm eD eL K cHH eK CL x` for all window points $x\ge x_0$. `ChainTied` (Formalism/SharpRestriction/GlobalSchurBounds/TieGlobal.lean:96)
is a ~20-component existential data package (`TiePts ∧ TieGlobal ∧ TieLocal ∧ TieArith ∧ Ident ∧ SizeData₂ ∧ ErrWindows ∧ BNBounds ∧
GrowthInequalityRemainingHyps ∧ CostWindows ∧ RestSize`). **This is where most of the novel mathematics is packed; high priority, unread.**

**10. The functional: `Formalism.HC.Level.Gm`, `An.G`, `An.gChi`, `An.sumLamChi`, `Formalism.Gz`, `Formalism.Gchi`**
(TotientGaloisClasses/{ExplicitFormulaErrorOfHostConditions.lean:31–37, Analytic.lean:11–19}; Formalism/StatementOC.lean:10–20) — *matches*
remark.pdf item 5 ($\sum_{n\le X}\Lambda(n)(X/n-1)-X\log X+(1+\gamma)X$) and its χ-twist:
```
def G (y : ℝ) : ℝ := (∑ n ∈ Finset.Icc 1 ⌊y⌋₊, abelian₂ n * max (y / n - 1) 0) - y * (Real.log y - 1 - Real.eulerMascheroniConstant)
def gChi … (y : ℝ) : ℂ := if χ = 1 then ((G y : ℝ) : ℂ) else sumLamChi χ y + (y : ℂ) * logDerivativeAtOne χ
def Gm (y : ℝ) : ℝ := Formalism.Gz y + ∑ ψ ∈ Λ.Nt, Λ.wt ψ * (An.gChi ψ.χ y).re          -- Nt = KEPT \ {1}
def wt (ψ : PChar) : ℝ := if Λ.psK = some ψ then 1 else (3 * (Λ.o : ℝ) + 1)⁻¹
```
with `abelian₂ n = vonMangoldt n` and `logDerivativeAtOne χ = L'(χ,1)/L(χ,1)`. `Level.cyc ψ = Level.ofSub (Subgroup.zpowers ψ.χ)`
(the cyclic group generated by χ). Note $X(\log X-1-\gamma)$ vs. the note's $X\log X-(1+\gamma)X$: same.

**11. `zeroFreeOn_of_tiedWin_cyc`, `zeroFreeOn_of_tiedWin`, `level_of_tiedWin`** (TotientGaloisClasses/TopWin.lean:57–140) — *matches*
the standard Landau-type logic: if `Λ.Gm x ≤ x^{1/2+(eD+eL+7)ε}` on windows $[Y,Y^{la}]$ for arbitrarily large $Y$ and all small ε, then no
zeros with Re s > 1/2 (written out, ~25 lines; good read). Inputs: `ChebyshevInequalityOnWindows` (#13), `Level.FormB` (#12),
`ChebyshevInequalityAtWindowScale`.

**12. `Level.FormB` / `UpperTheory.Comparison₂.formB` / `Deduction.zeroFree_of_rpow_window` / `Deduction.lemmaL`**
(TotientGaloisClasses/Window.lean:29–32; D.AA/PrimitiveCosets/Imports.lean:7; D.AA/DedekindLFunctions/LandauTheorems/{ZeroFreeOfRpowWindow:10, lemmaL:12}) —
*matches* (Landau's theorem: a Dirichlet series with non-negative coefficients — here $\sum_\psi a_\psi\cdot(\text{Riesz-weighted }\Lambda\chi)$ —
whose partial-sum functional is $O(y^\theta)$ on windows has no zeros right of θ). `FormBAt la : ∀ θ ∈ (0,1), HasWindows {x | Λ.Gm x ≤ x^θ} la → Λ.ZeroFreeAbove θ`.
`lemmaL` uses `poleData`, `landau_window`; positivity of the weights is `CharFamily.a_pos`. Medium priority (classical, but check the weights make the coefficients ≥ 0).

**13. `ChebyshevInequalityOnWindows` ← `UpperTheory.Comparison₂.level_gm_le_on_family_scales` ← `windowInequality_of_artinInputs`
(+ `tiedCore_of_chainTied`, `core_gm`)** (TopWin.lean:27; D.AA/PrimitiveCosets/{LevelGmLeOnFamilyScales:27, WindowInequalityOfArtinInputs:16}) —
*different/novel; this is the GRH-strength inequality.*
```
def ChebyshevInequalityOnWindows (Λ : Level) : Prop :=
  ∀ (eD eL eps : ℝ), 0 < eps → ∀ Fm : Fam eps, EFamC Λ (core Fm) → ChebyshevInequalityOnFamilyWindows @core @Tied Fm eD eL →
    ∃ x1 : ℝ, ∀ x ≥ x1, x ∈ (core Fm).Win → Λ.Gm x ≤ x ^ ((1 : ℝ) / 2 + (eD + eL + 7) * eps)
```
i.e. *given* a family tied at $x$ (#9), $G_m(x)\le x^{1/2+O(\varepsilon)}$. **Top priority for referees** together with #9, #14, #25.

**13a–13c (added run 10, 21 Nov 2026 ~11:00Z). The analytic core proper: `core_gm`, `ch_top`, `ch_balance`.**
*Pointer credit:* these three names were singled out in a public comment by M. Jaswal on T. Tao's blog post of 20 Nov 2026,
https://terrytao.wordpress.com/2026/11/20/unforced-euler-singularity-unforced-navier-stokes-singularity-and-the-generalized-riemann-hypothesis/#comment-699587
(10:46 am blog time; correction at #comment-699606, 11:55 am), fetched 21 Nov ~10:50Z via r.jina.ai. Everything below was re-read by us from the
pristine source (read-only, no code run); sha256 of the three files: CoreGm.lean `73abeaad…58bc8`, ChTop.lean `9be04f73…6af954f`, ChBalance.lean `502b43ca…159911`.
Paths: `PC` = `D.AA/PrimitiveCosets`, `LT` = `D.AA/DedekindLFunctions/LandauTheorems`.

*Position on Main's chain (by-name, source level; all names below are reached by crawl v4; P2 cone must confirm):*
`EveryCharacter` ⇐ #5 `everyCharacter_of_row` ⇐ #26 `every_character_of_literature_of_vWin` ⇐ #27 ⇐ #8 `every_character_of_green_v_win`
⇐ `imprimitive` ∘ `zero_free_all_of_green_v_win` ⇐ #9 `zeroFreeAll_of_topG` (CB/ZeroFreeAllOfTopG.lean:26) ⇐ #13 `level_gm_le_on_family_scales`
(PC/LevelGmLeOnFamilyScales.lean:28) ⇐ `windowInequality_of_artinInputs` (PC/WindowInequalityOfArtinInputs.lean:17) ⇐ **`core_gm`** (PC/CoreGm.lean:12)
⇐ { `Deduction.ch_core` (LT/ChCore.lean:343) ⇐ **`ch_balance`** (LT/ChBalance.lean:200) ; **`ch_top`** (LT/ChTop.lean:37) }.
The hypothesis `CoreAtH` that `core_gm` consumes is produced by `tiedCore_of_chainTied` (PC/LevelGmLeOnFamilyScales.lean:13) from `ChainTied`
(Formalism/SharpRestriction/GlobalSchurBounds/TieGlobal.lean:97), whose existence on windows is `TopG` (#9), obtained from `Green` (#24) +
`Nonempty HypsAlt` (#25) via `UpperTheory.Top.shape_closed_link_n_of_green` (TPS/TopShape.lean:33), which calls `UpperTheory.Top.topDesWin … 2 3 2 0`
(TopShape.lean:54), i.e. **eD = 2, eL = 0**, so the exponent in `core_gm` is $\tfrac12+9\varepsilon$ on the chain (matches the blog comment's $x^{1/2+9\varepsilon}$).

**13a. `UpperTheory.Comparison₂.core_gm`** (PC/CoreGm.lean:12–74) — *different/novel (conditional bound).*
```
theorem UpperTheory.Comparison₂.core_gm :
    ∀ (Λ : Level) (eD eL K cHH eK C eps : ℝ), 0 < eps → ∃ x1 : ℝ, ∀ x ≥ x1, ∀ (φ : Frame) (H : HostAx φ) (TT : Finset φ.A),
      EAtH Λ H.toHostRaw TT x eps C → CoreAtH H.toHostRaw TT eD eL K cHH eK eps x →
        Λ.Gm x ≤ x ^ ((1 : ℝ) / 2 + (eD + eL + 7) * eps)
```
Reading: for the weighted family functional $G_\Lambda(x)=G(x)+\sum_{\psi\in\text{KEPT}\setminus1}\mathrm{wt}(\psi)\,\mathrm{Re}\,g_\psi(x)$ of #10
(weights 1 and $(3\,\mathrm{ord}+1)^{-1}$), **if** at scale $x$ there is a host with the explicit-formula error condition `EAtH` and the existential
data package `CoreAtH` (PC/CoreAtH.lean:28: slope data `Dd`, constants, `ell` with `HostAddCharCompatible` = "ell ψ = L'/L(1,χ) for the primitive χ
matching ψ", `IdentU`, `SizeData₂`, `ErrWindows`, `BNBoundsU`, `SizesA`, `ThinScales`, `CostWindows`, `RestSize`), then $G_\Lambda(x)\le x^{1/2+(e_D+e_L+7)\varepsilon}$.
Proof (~60 lines): `ch_core` (average over the kept characters ψ of the finite group: $G_A\le x^{1/2+(C+3)\varepsilon}+\Sigma_A$) with `ch_top` as the per-unit
gap bound, `gmA_eq` (GmA = Λ.Gm), `sigA_le` (discarded characters). **All arithmetic content is in the hypotheses**; the theorem is a deduction.

**13b. `Deduction.ch_top`** (LT/ChTop.lean:37–72) — *different (an abstract transfer lemma; the blog comment calls it "the central inequality").*
```
theorem ch_top … (Dd : Data U0 W Top m f) (tr : U0 → H) (C : Consts) (Xpp eK K : ℝ) (D : ArithData H) (ell : AddChar (E0 × H) ℂ → ℂ) (N : ℕ)
    (TT T2 : Finset H) (a : H → ℝ) (w : H → Fin m → E0 × H → ℝ) (eT : Top ≃ TT) (eP : Fin f ≃ PhiSet (H := H))
    (h1 : IdentU Dd tr D N ell TT a w eT eP) (h2 : SizeData₂ Dd C Xpp) (h3 : ErrWindows Dd C Xpp eK K) (h4 : BNBoundsU Dd T2)
    (h5 : LargeX Dd.x Dd.ε K C.cHH eK) (u : U0) :
    gapA D N ell TT a w (tr u) ≤ Dd.x ^ (CErr C * Dd.ε) * errorBracketSizeWindows Dd.x Dd.ε (Fintype.card H) TT.card T2.card m Dd.b Dd.k Dd.a
```
Reading: `gapA` = $\sum_{t\in TT}\sum_{j<m}\big(\mathrm{ASK}(a_t,t,w_{u,j})-\mathrm{Re\,MAIN}(a_t,w_{u,j})\big)$ ("divisibility count minus main term", see 13c);
`Dd` is a record of 40 real numbers/functions (`Formalism.RankGapBounds.WeightedMeanData.Data`, Formalism/RankGapBounds/MeanBoundSecondForm.lean:36:
x, ε, a, b, k, heights `h`, slopes `muN/muM`, degrees `d`, `T`, …) and `SizeData₂` (Formalism/SizeWindowBrackets/SChain.lean:16) is 11 numeric conditions
(`HidaSetting ∧ DIV ∧ EComp5 ∧ HComp ∧ Count5 ∧ Slopes ∧ QuotientSlopeBoundsWith ∧ LossBounds ∧ SlopeIneq ∧ HHBound ∧ FParams`; `DIV` bounds
$\mu_{CC}+h-F_o\le\sum_t\big(m(a_t\log a_t-a_t-a_t\log\Omega)-a_t\log T\big)+\text{error}$ with $\log\Omega=\gamma+\log(\pi/v)-\mathrm{LpL}$ (MeanBoundSecondForm.lean:88, 118), `SlopeIneq` a slope-inequality-shaped bound). Conclusion:
$\text{gap}\le x^{(e_{\rm Div}+e_{\rm Loss}+3)\varepsilon}\,[\,n_T a(1+m^2/k)+m(2|H|mbx^\varepsilon+|T_2|kbx^{\varepsilon}/(|H|^2x^{-\varepsilon}))\,]$.
Proof (36 lines): `ch_top_main_eq` (identify `Dd.Main` with the arithmetic MAIN), then `each_unit_bound_statement`
(Formalism/SizeWindowBrackets/ChainSlopeWindows/LevelOfCongruence.lean:175, "divisibility ≤ size" as a real-variable inequality from the 11 conditions)
and `errX5at_le` (…/ChainSlopeWindows/PChain.lean:612). So in Lean the *inequality engine* is `each_unit_bound_statement`, and the *mathematics* is
the existence (inside `ChainTied`) of arithmetic data satisfying h1–h5 — which `ch_top` assumes. **Referee focus: `each_unit_bound_statement` and the
construction of `Dd` in the `ChainTied` witnesses, not `ch_top` itself.**

**13c. `Deduction.ch_balance`** (LT/ChBalance.lean:200–260) — *matches* a finite-group orthogonality identity (exact, no estimate).
```
theorem ch_balance … (D : ArithData H) (S : Finset ℕ) (hD : HostFactsS D S) (ell : AddChar (E0 × H) ℂ → ℂ) (a : ℝ) (t : H) (w : E0 × H → ℝ)
    (ha : 0 < a) (hw : ∀ ρ, InPhi ρ → 0 < w ρ) (N : ℕ) (hN : ∀ ρ, InPhi ρ → a / w ρ ≤ N) :
    (ASK D N a t w : ℂ) - MAIN ell a w = De D ell a t w
```
Definitions (Formalism/SizeWindowBrackets/FirstPrimeNeSecondPrime.lean:37–96; `E0 = ZMod 2 × ZMod 2`, `InPhi g ↔ g.1.1 = 0`, Formalism/ThickAverageLoss/PartnersToFactorsAt.lean:12–28):
`ArithData H` = (q1, d, inertia subgroups $I_p\subset E_0\times H$, Frobenius elements) — an abstract model of $\mathrm{Gal}(E/\mathbb Q)$ for an abelian $E$;
`HostFactsS` = unramified outside $S\cup\{d\}$, $S$ split in the index-2 subgroup Φ (↔ $K$), inertia at $d$ = $\{0,\text{sgc0}\}$ of order 2.
$\mathrm{ASK}=\sum_{p\le N\ \text{inert}}2\log p\sum_{i\le N,\ i\cdot\mathrm{Frob}_p\notin\Phi}\max(a/p^i-w(\cdot),0)+\log d\cdot(\text{ramified term})$ (the divisibility count at
inert primes, odd powers); $\mathrm{MAIN}=a\big(\log a-1-\gamma+\ell(\chi_C)-\tfrac1{|\Phi|}\sum_{\rho\in\Phi}\log w(\rho)\big)$;
$\mathrm{De}=\tfrac1{|\Phi|}\sum_{g\notin\Phi}\sum_{\psi}\overline{\psi(g)}\,w(\text{partner}_t g)\,G_\psi(a/w(\text{partner}_t g))$ with
$G_\psi(y)=\sum_{n\le y}\Lambda(n)\,\mathrm{primVal}(\psi,n)(y/n-1)+y\,\ell(\psi)$ ($=G_z(y)$ for ψ=0). I.e. *divisibility count − main term = an exact
combination of the twisted ramp sums $G_\psi$* — agreeing with the blog comment as corrected at #comment-699606 (centering by $a(\log a-1-\gamma+L'/L(1,\chi_K))$
minus $a$·mean of $\log w$). Holds for any `ell`; the identification $\ell(\psi)=L'/L(1,\chi)$ is imposed only later (`HostAddCharCompatible` in `CoreAtH`).
Low risk; a good first read for the "explicit-formula side". **Duplicate:** the same identity is the Prop `AskMainBalance` (FirstPrimeNeSecondPrime.lean)
proved again as `colour_balance` (Formalism/SizeWindowBrackets/ChainSlopeWindows/StronglyIrreducible.lean:695, with `HostFacts`); `ch_balance` is also used in
ConductorsKronecker/CostPropositionBasicBound.lean:36 and Formalism/SharpRestriction/GlobalSchurBounds/RamificationTwoAndConjugationAtQAndD.lean:567.

*Consequence for our depth-zero/tame LLC finding (#22–23): **confirmed and localized.*** None of 13a–13c mentions local-Langlands objects (only finite abelian groups,
Dirichlet characters, Λ, $L'/L(1,\chi)$). `RecTExists` enters strictly upstream: through `HypsAlt` (#25, `nonempty_hyps_definite_side_of_closed_bound … hL`)
into `TopG`, i.e. into the *existence* of the `ChainTied` data that `core_gm` consumes; `VWin` comes from `Row0b`. The blog comment's independent reading
("existence of a map with a short list of properties (class field theory on characters, Zelevinsky's segments, depth zero over $\mathbb Q_p$); not asked to preserve
epsilon factors of pairs") agrees with our #22 reading (no uniqueness, no L/ε-factors of pairs, depth-zero `Good` over fields ≅ $\mathbb Q_g$). Refinement: the weakened
LLC can only matter through the family construction (#25 → `TopG`), so that is where a referee must check that the weak `IsRecT` suffices; it does not touch
the analytic core. (The comment also notes a local converse theorem for GL_n among the Galois-side inputs, use unchecked — cf. our #29 `LocalConverseGL`; not
checked by us either.)

**14. `UpperTheory.Top.supplyChi`, `GlobalTheory.EX.HostExW`, `UpperTheory.Top.GChi`, `Formalism.HC.EAtH`** (CB/SupplyChi.lean:7; …GlobalTwisting/ThinScalesIffHostBound.lean:119;
CB/Supply.lean:41; ExplicitFormulaErrorOfHostConditions.lean:143) — *different*. `GChi ψ` requires, at each scale, an explicit-formula error
condition `EAtH (Level.cyc ψ) … 4` (incl. $|L'/L(1,\chi)|\le C\log x$, `bdL`) **and** `VVle H.E t (√s.b)` — the Ш-bound of #16. So
the Galois-cohomological bound VWin feeds the analytic argument here. `supplyChi : VWinAt ψ 401 → HostExW (3/2) (GChi ψ).req`.

## C. The Galois-cohomological input (timeline item 17)

**15. `Formalism.GaloisCohomology.{LData, qzTw, Sha, shaLen}`** (Formalism/GaloisCohomology/Statement.lean:53–77) — *matches* in shape the
note's $H^1(\mathcal O_E[1/\ell],\mathbb Q_\ell/\mathbb Z_\ell(-e))$ (as Ш¹ = locally trivial classes) — `LData`: $S$ = places above ℓ,
a chosen place of Ω over each, and a character `chi : G_S →* ℤ_ℓˣ` agreeing with the cyclotomic character; `qzTw D e` = $\mathbb Q_\ell/\mathbb Z_\ell$
(discrete topology) twisted by `chi^(-e)`; `Sha D e := Sha1 (qzTw D e) (locFam D.S D.A) …`; `shaLen = Module.length ℤ_ℓ (Sha D e)`.
`H1`/`Sha1` come from `ReciprocityTheory.Hypotheses.GalCoh(Defs)` — **check H¹ is continuous cohomology** (unread). Medium-high priority.

**16. `UpperTheory.Top.VWin` → `VWinAt` → `VAt` → `VVle`, `IsChiField`, `WinPair`, `PageN`** (CB/ExistsPageN.lean:11–52) — *different*
(a quantitative "significant weakening of Vandiver", remark item 17; no classical theorem of this form known to us).
```
def VVle (E) … (t : ℕ) (B : ℝ) : Prop := ∀ Ω … (ld : ∀ p [Fact p.Prime], LData E Ω p),
    (∀ p e, 0 < e → e < t → shaLen (ld p) e ≠ ⊤) ∧
    ∀ S : Finset Nat.Primes, ∑ l ∈ S, Real.log l * ∑ e ∈ Finset.Ico 1 t, (shaLen (ld l) e).toNat ≤ B
def VAt ψ eps Ct q d e x : Prop := ∀ E [NumberField E], IsChiField ψ e q d E → VVle E ⌊x ^ Ct⌋₊ (Real.sqrt (Real.exp (x ^ eps)))
def VWinAt (ψ : PChar) (Ct : ℝ) : Prop := ∀ eps, 0 < eps → eps < 1/52 → ∀ e : ℝ → ℕ, (∀ x ≥ 1, PageN eps x (e x)) →
    ∃ J ≥ 1, ∃ X0, ∀ X ≥ X0, ∀ q d, WinPair eps (X ^ (1/J)) q d → ∃ Y, X^(1/J) ≤ Y ∧ Y^2 ≤ X ∧ ∀ x, Y ≤ x → x ≤ Y^2 → VAt ψ eps Ct q d (e x) x
def VWin : Prop := ∀ ψ : PChar, VWinAt ψ 401
```
`IsChiField ψ e q d E`: $E\subset\mathbb Q(\zeta_N)$ is the fixed field of $\{a: a\equiv\pm1 \bmod 2^{e+2},\ \psi(a)=1,\ (a|q)=(a|d)=1\}$ (a 2-power
cyclotomic "tower" layer, cf. items 11/19); `WinPair`: primes $q\equiv3\ (8)$, $d\equiv7\ (16)$ of sizes $\log q\approx Y^{\varepsilon/5}$, $\log d\approx Y^{\varepsilon/5}\log^2Y$,
$q\mid d+1$ and every odd prime $p\le Y^{\varepsilon/5}$ divides $d+1$; `PageN`: $x^{2+8\varepsilon}\le2^e\le2x^{2+8\varepsilon}$. Note the bound is
over **all** `LData` choices (harmless: `chi` is pinned by `hchi`). **High priority.**

**17. `UpperTheory.One.vwin_of_row` → `UpperTheory.One.Join.automorphic_window_of_inputs` → `v_window_of_depth_zero_residual_bc_cm`**
(D.AA/AutomorphicVarieties/ModularityArgument/ThresholdArguments/DenseThresholdCases/{VwinOfRow:3, TopMainZj:71}) — proof route for VWin from
`Row0b` + `PositivityTheory.Rg.BcN.BaseChangeIsobaricN` (`UpperTheory.BaseChangeIdentities.baseChangeN`) + "CM abelian inputs". Unread below this level; *unclear*.

## D. Galois representations and local Langlands (the automorphic inputs)

**18. `UpperTheory.Gal.Int.galoisLocalGlobalStrong_recParameter` → `galoisRepresentations_of_thetaLift` → `galoisLocalGlobalStrong_of_geometry_lift`**
(D.AA/Foundations/GaloisRepresentations/IntegralStructures/{RowSrc:5, GaloisRepresentationsOfThetaLift:5, Development:19–29})
```
theorem galoisLocalGlobalStrong_recParameter : UpperTheory.GalStar.Row0b recT := galoisRepresentations_of_thetaLift UpperTheory.TP.K.tLiftK
theorem galoisRepresentations_of_thetaLift (up : UpperTheory.TP.TLiftK) : UpperTheory.GalStar.Row0b recT :=
  galoisLocalGlobalStrong_of_geometry_lift UpperTheory.Gal.Int.Geo.geoOne_holds up
```
The literature constructs these Galois representations from the cohomology of Shimura varieties (Harris–Taylor, Shin, Chenevier–Harris,
BLGGT); here they come from **theta lifts + a "geometry" input `geoOne_holds`** — a non-standard route. *Proof route: different; top priority.*

**19. `UpperTheory.GalStar.Row0b`, `PropsB`, `AwayB`, `AboveB`** (D.AA/Foundations/GaloisRepresentations/TypeConditions/WeightsConjBis.lean:25–73) — *different
(weaker in the local–global part, stronger in quantifying over all `Rc`-maps)* vs. "Galois representations attached to regular algebraic
polarized cuspidal π with local–global compatibility" (`GlobalTheory.Published.GaloisRepOfPolarizedPair`, which is **only a hypothesis** in the archive).
```
def Row0b : Prop := ∀ (E Ω) [NumberField E] [IsCMField E] … (l) [Fact l.Prime] (ι : Qbar l ≃+* ℂ) (a : ℕ), 1 ≤ a →
    ∀ (π : CuspSub E a) (χ : HChar (maximalRealSubfield E)), (CG.mk π).IsRegAlg → GlobalTheory.ContraPair.PolarizedPair π χ →
      ∃ (r : G E Ω →* GL (Fin a) (Qbar l)) (wt : ℤ) (HT : (E →+* Qbar l) → Multiset ℤ), PropsB Rc π ι r wt HT
structure PropsB … : Prop where
  cont : Continuous r      ss : IsSSRep r
  away : ∀ w (hl : ℓ ∉ w) A h (rc : IrrGL (w.adicCompletion E) → WD h), Rc h rc → ∀ σ, π.IsLocComp w σ → AwayB (wdOf h hl ι r) (rc (algNorm σ))
  weights : ∀ τ, (HT τ).map (↑) = ((CG.mk π).infChar (ι.toRingHom.comp τ)).map fun z => ((a : ℂ) - 1) / 2 - z
  weights_conj : ∀ τ, HT (τ.comp (complexConj E)) = (HT τ).map (wt - ·)
  above : ∀ P AI, Nonempty (LocTied l P AI) → ∀ w A h O … Bw hj, AboveB Rc π ι r HT P h Bw hj
structure AwayB (x y : WD h) : Prop where
  dim : x.lpDim = y.lpDim
  tor : Tor y → y.mono0 → x = y
  tame0 : IsQpBig w y.lpDim → TmW y → Sqf y → y.mono0 → x.mono0 ∧ ∀ g : Weil h, deg g = 0 → x.charPol g = y.charPol g
```
So away from ℓ, compatibility is only required (i) as equality of dimensions, (ii) fully when `Tor y ∧ mono0`, (iii) on inertia char-polys when
$E_w\cong\mathbb Q_g$ with $g>16n^2$ and `y` tame/square-free (`IsQpBig`). Full LGC (Frobenius-semisimple WD equality at every $w\nmid\ell$) is *not* asserted.
`AboveB`: crystalline/de Rham/HT-weights at spherical places above ℓ, and pst + WD comparison in tame cases. `Rc` = `IsRecT` (#22).

**20. `GlobalTheory.CuspRep.CuspSub`, `CG.IsRegAlg`, `GlobalTheory.ContraPair.PolarizedPair`** (…Definitions/AutomorphicMembership/ExpoConjOfIsCsd.lean:208, 590;
…GaloisGeometry/DualIsConjByOne.lean:52) — *matches in outline, details unclear*: `CuspSub` = a nonzero irreducible stable ℂ-submodule of cusp forms
(`V : Submodule ℂ (Sm E a)`, `cusp`, `stable`, `ne_bot`, `irred`); `IsRegAlg` = ∃ regular algebraic infinity type matching `infChar`;
`PolarizedPair π χ` = sign condition $\chi_v(-1)=(-1)^a$ at real places + `DualIsConjBy π (χ∘N)`. Check `Sm`, `IsCuspForm`, `IsStable` (unread).

**21. `UpperTheory.TP.TLiftK`** (D.AA/Foundations/GaloisRepresentations/ThetaParseval/HalfIndexLattices/TLiftK.lean:11), proved as `UpperTheory.TP.tLift_holds_k` —
*matches in spirit* existence of theta lifts in a stable range (Rallis/Kudla; remark item 8 "iterated theta lifts"): for CM $E$, hermitian $X$ of
dim n, every automorphic `U` of $U(X)$ with weights `lam`, and all $d\ge d_0$, skew-hermitian $W$ of dim d, Hecke characters χX, χW with
conditions, if $d+m_W(w)\le 2\lambda_w(k)$ then `∃ U', IsLift B χX χW mX mW lam U U'`. *Unclear* until `IsLift` is read (does it include nonvanishing + local
theta correspondence?). High priority.

**22. `UpperTheory.Zero.LLC.RecTExists`, `IsRecT`, `LawsT`, `TypeLaw`, `Good`, `GoodCusp`** (D.AA/Foundations/LocalLanglands/IsRecTOfIsRec.lean:19–77) — *weaker*
than the local Langlands correspondence for GL_n (Harris–Taylor, Henniart, Scholze), whose literature form `GlobalTheory.Published.LocalLanglandsGL`
(`∃! rc, IsRec h rc` + base-change compatibility) is **only a hypothesis** in the archive.
```
def RecTExists : Prop := ∀ (E Ω) [NumberField E] … (A : ValuationSubring Ω) (w : HeightOneSpectrum (𝓞 E)) (h : IsPlaceOver A w), ∃ rc, IsRecT h rc
def IsRecT (rc : IrrGL (w.adicCompletion E) → WD h) : Prop := ∃ a ha, LawsT (h := h) a ha rc
structure LawsT (a : Weil h →* (w.adicCompletion E)ˣ) (ha : IsLocalArtin h a) (rc …) : Prop where
  dim  one  langlands (Zelevinsky/segment compatibility)  cusp (cuspidal ↦ irreducible)  nu (twist by |·|^s)  absCentral
  twist (Good x)  central (Good x)  dual (Good)  inj : ∀ x y, Good y → rc x = rc y → x = y  depth (Good, K₁-fixed ⇒ tame)  type : TypeLaw h rc
def GoodCusp (y : IrrGL k) : Prop := y.1 = 1 ∨ ((∃ g, k ≅ ℚ_g continuously) ∧ ∃ y₀ χ hχ, (y₀ has a K₁-fixed vector) ∧ y = y₀.tw χ hχ)
```
No uniqueness, no L/ε-factors of pairs; injectivity/central-character/duality only on `Good` (built from depth-zero-up-to-twist cuspidals over
fields ≅ ℚ_g); `TypeLaw` encodes Green's character formula for depth-zero types. I.e. essentially a **depth-zero (tame) LLC** plus
arbitrary extension. **High priority** because `Row0b` quantifies over all such `rc`.

**23. `UpperTheory.Zero.LLC.recTExists`, `cuspEx`, `goodMap`, `junkEx`, `artEx`** (…/LocalLanglands/LocalCentralUnits/{RecTExists:19, CuspEx:167, GoodMap:143, JunkEx:256, ArtEx:6}) —
the proof confirms #22's reading: `cuspEx` defines the map on cuspidals as `if GoodCusp x then r₀ x else (J x.1).lpTw (e x)` with `J` from
`junkEx` (a tame-inertia character construction), `r₀ := Classical.epsilon (Rel a ha x)` (`goodMap`); then extended to all irreducibles by
`GlobalTheory.LocLanglands.exists_isLExt` (Langlands/Zelevinsky classification). `artEx` uses **`GlobalTheory.localArtinExists_holds` and
`GlobalTheory.globalArtinReciprocity_holds`** (local and global class field theory, proved in the archive; see #28).

## E. Remaining inputs on the chain

**24. `GlobalTheory.GLq.Green` ⇐ `GlobalTheory.GreenBridge.green_of_regular` ⇐ `GlobalTheory.Published.GreenRegularCharacters`**
(…NonGaloisDescent/LabelDatum.lean:107; …Proofs/InertiaEigenvalues/SumRangeEqRoots.lean:224; PublishedTheorems/GaloisCohomology₂/GreenRegularCharacters.lean:12;
proved by `GlobalTheory.greenRegularCharacters_holds`, …GreenCuspidalCharsByRegularCharsProof:136) — *matches* J. A. Green (1955): cuspidal characters
of $\mathrm{GL}_d(\mathbb F_g)$ ↔ Frobenius orbits of regular characters θ of $\mathbb F_{g^d}^\times$, degree $\prod_{i=1}^{d-1}(g^i-1)$, value
$(-1)^{d-1}\sum_{i<d}\theta(z^{g^i})$ on elements with irreducible char-poly. (`Green` restates it with labels = irreducible polynomials.) Check `IsCusp`, `Gn`.

**25. `GlobalTheory.Fc.HypsAlt` and `UpperTheory.Lit.nonempty_hyps_definite_side_of_closed_bound`** (TPS/Hyps.lean:22; TPS/SiegelEisensteinSecondTermHypotheses.lean:44) —
*different*. `HypsAlt N DR : Type 1` is a 30-field structure (a family class 𝒜, a selection σ, constant function cT, and fields `hEx, hduty, hRB, hTw, hPA,
hLamP, hDivG, hDcPtG, hTu, hn4 (ClassNumberFormula₂), hLit, hWu, hRF, hTF, c30, hc30, sTy, sNG, sM, sLp, sO, h30, hInstR (VolSigIndep ∧ ClassItemsAt), selJ, jOn`).
It is **built** (not assumed) by `nonempty_hyps_definite_side_of_closed_bound` from the literature bundles (#26), `ThetaIntegralsAgree`, `LocalMatching`,
`CovolumeBoundOfX`, `RecTExists` and `boundAtTwoThree_linked_of_recT` (remark item 14 "stop at 2/3"). Long proof; **high priority** (this is where the
theta-lift/period machinery of items 7–15 enters).

**26. `UpperTheory.LiteratureTheorems.OpenLiteratureStatements`, `published_results_eigen`, `published_results_first`** (TPS/EveryCharacterOfLiteratureOfVWin.lean:215, 666, 727) —
the "literature" layer. `OpenLiteratureStatements` has 3 fields (`Row` ×2, `RecTExists`), filled at #5 by proved theorems. `published_results_eigen O :
GlobalTheory.Fc.S0.UnitaryGroupThirdPlaceHypotheses` (60 fields of the form `f := (…_of_literature O)` counted) and `published_results_first O : GlobalTheory.FunPr.ThetaLocalInputs` (53 counted) are
filled field-by-field by lemmas of that file (195 theorems, mostly `…_of_literature O`); `O.` occurs on **only 4 lines** of the file (direct projections of `O`); the rest cite archive proofs (`…_holds`). So no literature
statement on this chain is assumed (source-level; P2 confirms). Details: PUBLISHED.md §3.

**27. `UpperTheory.Lit.every_character_of_theta_integrals_local_matching`** (TPS/SiegelEisensteinSecondTermHypotheses.lean:69) — wiring for #8/#25:
```
theorem every_character_of_theta_integrals_local_matching (P : UnitaryGroupThirdPlaceHypotheses) (F : FunPr.ThetaLocalInputs)
    (hA : …WeilTensorModels.ThetaIntegralsAgree) (hM : …WeilTensorModels.LocalMatching) (hX : CovTop.CovolumeBoundOfX)
    (hL : UpperTheory.Zero.LLC.RecTExists) (hV : VWin) : UpperTheory.EveryCharacter :=
  UpperTheory.Top.every_character_of_green_v_win (GlobalTheory.GreenBridge.green_of_regular P.greenRegularCharacters) hV
    (UpperTheory.Lit.nonempty_hyps_definite_side_of_closed_bound P F hA hM hX hL fun cDep => UpperTheory.N.boundAtTwoThree_linked_of_recT P.nLink …)
```
`ThetaIntegralsAgree`/`LocalMatching` come from `PositivityTheory.ThKR.theoremK_head2 eisBL siegelWeilStd` (EveryCharacterOfLiteratureOfVWin.lean:565).

## F. Implausibly strong classical results claimed proved — for human attention

**28. `GlobalTheory.Published.GlobalArtinReciprocity`** (PublishedTheorems/AutomorphicForms₂/ExistsUniqueHcharOfFiniteOrder.lean:24, 69) — *matches* global class field theory
(Artin map from ideles onto $G_E^{ab}$, open quotient, kernel = closure of $E^\times\cdot(\text{conn. comp. at }\infty)$, local inertia/Frobenius compatibility):
```
def GlobalArtinReciprocity : Prop := ∀ (E Ω) [NumberField E] … [IsAlgClosure E Ω], ∃ art : Ideles E →* Gab E Ω, IsGlobalArtin art
```
**claimed proved** (`GlobalTheory.CompanionTheory.Hypotheses₂.globalArtinReciprocity := CompanionTheory.FamInh.globalArtin`, Development/AutomorphicSpectrum/Proofs/GlobalProofs/Imports.lean:6)
and used on the chain (#23). A complete Lean proof of global CFT would by itself be a major formalization; P2 should measure its closure size, and a human should check `Ideles` (units of Mathlib's `AdeleRing`), `Gab` (`TopologicalAbelianization (G E Ω)`), `IsFrob`, `Ine`.

**29. `GlobalTheory.Published.Linnik`** (PublishedTheorems/PublishedFoundations/PrimesInProgressionNonempty.lean:8) — *matches* Linnik's theorem
`∃ C L > 0, ∀ a q ≥ 1, a.Coprime q → leastPrimeMod a q ≤ C * q ^ L`; **claimed proved** by `UpperTheory.Lit.linnik` (D.AA/ThetaCorrespondence/Linnik.lean:141) from
`GlobalTheory.T.primesInProgressions_relativeError`. Others in the same class (statements read, all *match* at first sight, all claimed proved):
`ChebotarevDegreeOne`, `HeckeLEntireAndNonzeroAtOne`, `JacquetShalika` (= Rigidity ∧ Bound), `LocalConverseGL` (Henniart's local converse theorem),
`CasselmanWallach`, `StoneVonNeumann`, `ToroidalCompactification`, `DeligneRibet`, `GreenRegularCharacters`; full list in PUBLISHED.md §4.

**30. `GlobalTheory.Published.UnusedSlot72 : Prop := True`** (D.AA/ThetaCorrespondence/ThetaPairLifts/LocalTypeDictionary/DiscreteSpectrumResidualClassification.lean:7) — a "published
statement" slot that is literally `True`, referenced from 10 files incl. the literature bundles of #26 (e.g. `doubling_method … := ResidueKilled.dm_of_two … trivial`).
Harmless for soundness; it means a named literature input is vacuous, so the corresponding step must be carried elsewhere. Flag.

---
Suggested reading order (≈ 2 days for an expert): 1→7 (≈300 lines, Mathlib-level), 10–12 (classical analytic reduction), then the **four novel
pillars**: 13+13c+13a+13b+9 (the window inequality: identity, averaging, transfer, then `ChainTied`), 16+15 (Ш-bound), 25 (`HypsAlt` construction), 18+21 (Galois reps via theta lifts), with
22/19 to understand how weak the automorphic inputs actually are.

Method: declarations were located in a source-level declaration table and their source blocks printed; the files
named above were read with plain text tools, on a read-only copy of the source, without running any archive code.
