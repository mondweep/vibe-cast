import Slean
import Lean
open Lean Elab Command
/-- SL-02: collect the axioms of every declaration under `Slean`. Only propext, Classical.choice, Quot.sound allowed. -/
elab "#audit_slean" : command => do
  let env ← getEnv
  let mut count : Nat := 0
  let mut allAx : NameSet := {}
  let mut bad : Array Name := #[]
  for (n, _) in env.constants.toList do
    if (`Slean).isPrefixOf n && !n.isInternal then
      count := count + 1
      let axs ← liftCoreM <| Lean.collectAxioms n
      for a in axs do allAx := allAx.insert a
      if axs.any (fun a => a != ``propext && a != ``Classical.choice && a != ``Quot.sound) then
        bad := bad.push n
  logInfo m!"declarations audited: {count}; axioms used anywhere: {allAx.toList}; declarations using other axioms: {bad.size} {bad.toList.take 20}"
#audit_slean
