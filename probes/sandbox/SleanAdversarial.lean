import Slean
open Slean

-- 1. Trusted base: which axioms do the bridge theorems and a library theorem use?
#print axioms conserved_of_fluxCheck
#print axioms not_conserved_of_witness
#print axioms step_eq_law
#print axioms Slean.Library.ElementaryConservation.eca_2_b00000

-- 2. Known truth (independent of the library): rule 184 (traffic) conserves the number of 1s.
--    Flux found by independent search (slean_crosscheck.py).
theorem r184_density : Conserved (eca 184) (tableFn 2 [0, 1]) 1 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, -1, -1]) 1 (by decide +kernel)

-- 3. Known falsehood must be refutable: rule 30 does NOT conserve the number of 1s.
theorem r30_not_density : ¬ Conserved (eca 30) (tableFn 2 [0, 1]) 1 :=
  not_conserved_of_witness (eca 30) (tableFn 2 [0, 1]) 1 [0, 0, 0, 1] (by decide) (by decide) (by decide)
