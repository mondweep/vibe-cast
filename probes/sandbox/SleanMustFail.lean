import Slean
open Slean
-- A false conservation claim with a bogus zero flux: the kernel must reject this.
theorem bad : Conserved (eca 30) (tableFn 2 [0, 1]) 1 :=
  conserved_of_fluxCheck _ _ (fun _ => 0) 1 (by decide +kernel)
