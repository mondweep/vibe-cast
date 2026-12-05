import Slean
open Slean
set_option maxRecDepth 100000

theorem mut_eca_2_b00000 : Conserved (eca 2) (tableFn 2 [1, 0, 0, 0, 0, 2, 1, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 2, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1, 1, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]) 3 (by decide +kernel)

theorem mut_eca_3_b00001 : Conserved (eca 3) (tableFn 2 [1, 0, 0, 0, 0, 2, 1, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1]) 3 (by decide +kernel)

theorem mut_eca_4_b00002 : Conserved (eca 4) (tableFn 2 [1, 0, 0, 0, 0, -1, 4, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 0, 0, 2, 1, 1, 1, -1, -1, -1, -1, 1, 1, 1, 1, 2, 2, 1, 1, -2, -2, -2, -2, -2, -2, -2, -2]) 3 (by decide +kernel)

theorem mut_eca_10_b00003 : Conserved (eca 10) (tableFn 2 [1, 0, 0, 0, 0, 2, -2, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 4, 4, 4, 4, 1, 1, 2, 2, 1, 1, 2, 2, 5, 4, 4, 4, 4, 4, 4, 4]) 3 (by decide +kernel)

theorem mut_eca_12_b00004 : Conserved (eca 12) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 0, 1, 1, 1]) 2 (by decide +kernel)

theorem mut_eca_14_b00005 : Conserved (eca 14) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 1]) 2 (by decide +kernel)

theorem mut_eca_15_b00006 : Conserved (eca 15) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0]) 2 (by decide +kernel)

theorem mut_eca_15_b00007 : Conserved (eca 15) (tableFn 2 [1, 0, 0, 0, 0, 0, 0, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0]) 3 (by decide +kernel)

theorem mut_eca_16_b00008 : Conserved (eca 16) (tableFn 2 [1, 0, 0, 0, 0, 2, 1, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, -1, -1, -1, -1, -1, -1, 0, 0, 0, 1, -2, -2, -2, -2, -1, -1, -2, -2, -2, -2, -2, -2]) 3 (by decide +kernel)

theorem mut_eca_17_b00009 : Conserved (eca 17) (tableFn 2 [1, 0, 0, 0, 0, 2, 1, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [1, 0, 0, 0, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, -1, -1, -1, -1, 0, 0, -1, -1, -1, -1, -1, -1]) 3 (by decide +kernel)

theorem mut_eca_34_b00010 : Conserved (eca 34) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 1, 2, 2, 2, 2, 1, 1, 1, 2, 1, 1, 1, 1]) 2 (by decide +kernel)

theorem mut_eca_35_b00011 : Conserved (eca 35) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 1, 1, -1, 0, 0, 0]) 2 (by decide +kernel)

theorem mut_eca_42_b00012 : Conserved (eca 42) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 1, 1, 1, 2, 2, 1, 1, 1, 1, 2, 2, 1, 1, 1, 1]) 2 (by decide +kernel)

theorem mut_eca_42_b00013 : Conserved (eca 42) (tableFn 2 [1, 0, 0, 0, 0, -1, 0, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 1, 2, 2, 2, 2, 2, 2, 3, 3, 2, 2, 2, 2, 1, 1, 2, 2, 3, 3, 3, 3, 2, 2, 3, 3, 2, 3, 2, 2]) 3 (by decide +kernel)

theorem mut_eca_43_b00014 : Conserved (eca 43) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 1, 2, 0, 0, 0, 0]) 2 (by decide +kernel)

theorem mut_eca_48_b00015 : Conserved (eca 48) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, -1, -1, -1, -2]) 2 (by decide +kernel)

theorem mut_eca_49_b00016 : Conserved (eca 49) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, -1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0]) 2 (by decide +kernel)

theorem mut_eca_51_b00017 : Conserved (eca 51) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 2, 0, 0, 0, 0]) 2 (by decide +kernel)

theorem mut_eca_51_b00018 : Conserved (eca 51) (tableFn 2 [1, 0, 0, 0, 0, 0, 0, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 1, 0, 0]) 3 (by decide +kernel)

theorem mut_eca_56_b00019 : Conserved (eca 56) (tableFn 2 [1, 0, 0, 0, 0, -1, -2, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, -1, 0, 0, 0, 2, 2, 2, 2, 1, 1, 1, 1]) 3 (by decide +kernel)

theorem mut_eca_59_b00020 : Conserved (eca 59) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 0, 0, 1, 1, 1, 0, 0, 0, 0, 0]) 2 (by decide +kernel)

theorem mut_eca_63_b00021 : Conserved (eca 63) (tableFn 2 [1, 0, 0, 0, 3, 2, 0, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 0, 0, -1, -1, -1, -1, 0, 0, 0, 0, -2, -2, -2, -2, -1, -2, -2, -2, -2, -2, -2, -2, -3, -3, -3, -3]) 3 (by decide +kernel)

theorem mut_eca_68_b00022 : Conserved (eca 68) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 0, 0, 2, 1, 1, 1, 0, 0, -1, -1]) 2 (by decide +kernel)

theorem mut_eca_76_b00023 : Conserved (eca 76) (tableFn 2 [1, 0, 0, 0, 0, -1, -2, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 3, 3, 3, 2, 2, 1, 1]) 3 (by decide +kernel)

theorem mut_eca_80_b00024 : Conserved (eca 80) (tableFn 2 [1, 0, 0, 0, 0, 2, -2, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, -1, 0, 0, 0, 0, 0, 0, 0, 0, -1, -1, 0, 0, -1, -1, 0, 0, 0, 0, -2, -2, -2, -2, 0, 0, 0, 0, -1, -1, -2, -2]) 3 (by decide +kernel)

theorem mut_eca_84_b00025 : Conserved (eca 84) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 0, 0, 0, -1, 1, 1, 0, 0, -1, -1]) 2 (by decide +kernel)

theorem mut_eca_85_b00026 : Conserved (eca 85) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 1, 2, 2, 1, 1, 0, 1, 2, 2, 1, 1, 0, 0]) 2 (by decide +kernel)

theorem mut_eca_85_b00027 : Conserved (eca 85) (tableFn 2 [1, 0, 0, 0, 0, 0, 0, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1, 1, 1, 1, 2, 2, 1, 2, 2, 2, 2, 2, 2, 2, 1, 1, 0, 0]) 3 (by decide +kernel)

theorem mut_eca_98_b00028 : Conserved (eca 98) (tableFn 2 [1, 0, 0, 0, 0, -1, -2, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 1, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 2, 2, 1, 1, 2, 2, 3, 3, 3, 3, 3, 3, 3, 2, 2, 2, 1, 1]) 3 (by decide +kernel)

theorem mut_eca_112_b00029 : Conserved (eca 112) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, -1, -1]) 2 (by decide +kernel)

theorem mut_eca_112_b00030 : Conserved (eca 112) (tableFn 2 [1, 0, 0, 0, 0, -1, 0, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, -1, -1, 0, 0, 0, 0, 0, -1, 0, 0, 0, 0, 0, 0, -1, -1, -2, -2]) 3 (by decide +kernel)

theorem mut_eca_113_b00031 : Conserved (eca 113) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, -1, 0]) 2 (by decide +kernel)

theorem mut_eca_115_b00032 : Conserved (eca 115) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0]) 2 (by decide +kernel)

theorem mut_eca_119_b00033 : Conserved (eca 119) (tableFn 2 [1, 0, 0, 0, 3, 2, 0, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 1, 1, -1, -1, -1, -1, -1, 0, -2, -2, -2, -2, -2, -2, -2, -2, -1, -1, -1, -1, -1, -1, -2, -2, -3, -3]) 3 (by decide +kernel)

theorem mut_eca_138_b00034 : Conserved (eca 138) (tableFn 2 [1, 0, 0, 0, 0, 2, -2, -2]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 4, 4, 4, 4, 1, 0, 2, 2, 1, 1, 2, 2, 4, 4, 4, 4, 6, 6, 6, 6]) 3 (by decide +kernel)

theorem mut_eca_140_b00035 : Conserved (eca 140) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, -1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0]) 2 (by decide +kernel)

theorem mut_eca_142_b00036 : Conserved (eca 142) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 1, 0, 0]) 2 (by decide +kernel)

theorem mut_eca_143_b00037 : Conserved (eca 143) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, -1, -1]) 2 (by decide +kernel)

theorem mut_eca_170_b00038 : Conserved (eca 170) (tableFn 2 [1, 0]) 1 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 1, 1, 0, 2, 2]) 1 (by decide +kernel)

theorem mut_eca_170_b00039 : Conserved (eca 170) (tableFn 2 [1, 0, 0, 0]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 1, 2, 2, 2, 2, 1, 1, 2, 1, 2, 2, 2, 2]) 2 (by decide +kernel)

theorem mut_eca_170_b00040 : Conserved (eca 170) (tableFn 2 [1, 0, 0, 0, 0, 0, 0, 0]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 3, 2, 2, 2, 2, 2]) 3 (by decide +kernel)

theorem mut_eca_170_b00041 : Conserved (eca 170) (tableFn 2 [0, 0, 1, 0, 0, 0, 0, 0]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, -1, -1, 0, 0, -1, -1, -1, -1, 0, 0, 0, 0, 0, 1, 0, 0, -1, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]) 3 (by decide +kernel)

theorem mut_eca_171_b00042 : Conserved (eca 171) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 1, 2, 0, 0, -1, -1]) 2 (by decide +kernel)

theorem mut_eca_171_b00043 : Conserved (eca 171) (tableFn 2 [1, 0, 0, 0, 0, 0, 1, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, -1, -1, -1, -1, 0, 0, 1, 0, 0, 0, 0, 0, -1, -1, -1, -1, -2, -2, -2, -2]) 3 (by decide +kernel)

theorem mut_eca_172_b00044 : Conserved (eca 172) (tableFn 2 [1, 0, 0, 0, 0, 2, 1, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 1, 1, -2, -1, 0, 0, 0, 0]) 3 (by decide +kernel)

theorem mut_eca_174_b00045 : Conserved (eca 174) (tableFn 2 [2, 0, 0, 0, 0, -2, 2, -1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 2, 2, 4, 4, 4, 4, 2, 2, 5, 5, 2, 2, 5, 5, 2, 2, 4, 4, 6, 6, 6, 6, 2, 2, 3, 4, 3, 3, 6, 6]) 3 (by decide +kernel)

theorem mut_eca_175_b00046 : Conserved (eca 175) (tableFn 2 [1, 0, 0, 0, 0, 2, -2, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 0, 0, 2, 2, -1, -1, 1, 2, -1, -1, 0, 0, 0, 0, -2, -2, -2, -2, 2, 2, 0, 0, 1, 1, -2, -2]) 3 (by decide +kernel)

theorem mut_eca_184_b00047 : Conserved (eca 184) (tableFn 2 [1, 0]) 1 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 1, 2]) 1 (by decide +kernel)

theorem mut_eca_185_b00048 : Conserved (eca 185) (tableFn 2 [2, 0, 0, 0, 0, 1, 2, 2]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 2, 2, 1, 1, 2, 2, 2, 2, 1, 1, 0, 1, 2, 2, 2, 2, 2, 2, 2, 2, 0, 0, 0, 0, -1, -1, -1, -1]) 3 (by decide +kernel)

theorem mut_eca_187_b00049 : Conserved (eca 187) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 0, 0, 1, 1, 1, 1, 0, 0, 0, -1]) 2 (by decide +kernel)

theorem mut_eca_191_b00050 : Conserved (eca 191) (tableFn 2 [1, 0, 0, 0, 3, 2, 0, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 0, 0, -1, -1, -1, -1, 0, 0, -1, -1, -2, -2, -2, -2, -2, -3, -2, -2, -2, -2, -2, -2, -1, -1, -2, -2]) 3 (by decide +kernel)

theorem mut_eca_196_b00051 : Conserved (eca 196) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 0, 1, 1, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0]) 2 (by decide +kernel)

theorem mut_eca_200_b00052 : Conserved (eca 200) (tableFn 2 [1, 0, 2, 0]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, -1, 0, 0, 1, 1, -1, -1, -1, -1, 1, 1, 1, 1]) 2 (by decide +kernel)

theorem mut_eca_200_b00053 : Conserved (eca 200) (tableFn 2 [0, 0, 1, 0, -1, -1, 0, 0]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0]) 3 (by decide +kernel)

theorem mut_eca_202_b00054 : Conserved (eca 202) (tableFn 2 [1, 0, 0, 0, 3, 2, 0, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 1, 2, 2, 2, 2, -1, -1, -1, -1, 2, 1, 1, 1, -2, -2, -1, -1, -2, -2, -1, -1, 1, 1, 1, 1, 0, 0, 0, 0]) 3 (by decide +kernel)

theorem mut_eca_204_b00055 : Conserved (eca 204) (tableFn 2 [1, 0]) 1 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [-1, 0, 0, 0, 1, 1, 1, 1]) 1 (by decide +kernel)

theorem mut_eca_204_b00056 : Conserved (eca 204) (tableFn 2 [1, 0, 0, 0]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0]) 2 (by decide +kernel)

theorem mut_eca_204_b00057 : Conserved (eca 204) (tableFn 2 [1, 0, 0, 0, 0, 0, 0, 0]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]) 3 (by decide +kernel)

theorem mut_eca_204_b00058 : Conserved (eca 204) (tableFn 2 [0, 0, 1, 0, 0, 0, 0, 0]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 0, 0, -1, -1, -1, -1, 0, 0, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]) 3 (by decide +kernel)

theorem mut_eca_205_b00059 : Conserved (eca 205) (tableFn 2 [2, 0, 0, 0, 0, 1, 2, 2]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 1, 1, 0, 0, 0, 0, -1, -1, -2, -1, -1, -1, -1, -1]) 3 (by decide +kernel)

theorem mut_eca_206_b00060 : Conserved (eca 206) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0]) 2 (by decide +kernel)

theorem mut_eca_207_b00061 : Conserved (eca 207) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, -1, -1, -1, -1]) 2 (by decide +kernel)

theorem mut_eca_208_b00062 : Conserved (eca 208) (tableFn 2 [1, 0, 0, 0, 0, 2, -2, -2]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, -1, -1, 0, 0, 0, 0, 0, 0, 0, 0, -2, -2, -2, -2, 0, 0, 0, 0, 0, 0, -1, 0]) 3 (by decide +kernel)

theorem mut_eca_212_b00063 : Conserved (eca 212) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0]) 2 (by decide +kernel)

theorem mut_eca_213_b00064 : Conserved (eca 213) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 1, 2, 2, 0, 1, 1, 1, 2, 2, 1, 1, 1, 1]) 2 (by decide +kernel)

theorem mut_eca_216_b00065 : Conserved (eca 216) (tableFn 2 [1, 0, 0, 0, 3, 2, 0, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 1, 0, 0, 0, -1, -1, 1, 1, 1, 1, 0, 0, 0, 0, -2, -2, -1, -1, 0, 0, 1, 1, 0, 0, 0, 0]) 3 (by decide +kernel)

theorem mut_eca_220_b00066 : Conserved (eca 220) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 1, 2, 0, 0, 1, 1, 0, 0, 0, 0]) 2 (by decide +kernel)

theorem mut_eca_221_b00067 : Conserved (eca 221) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 1, 1, 2, 2, 2, 1, 1, 2, 2, 1, 1, 1, 1]) 2 (by decide +kernel)

theorem mut_eca_223_b00068 : Conserved (eca 223) (tableFn 2 [1, 0, 0, 0, 3, 0, 1, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 0, 0, -1, -1, -1, -1, -1, -1, -1, -1, -2, -2, -2, -2, -1, -1, -1, -1, -2, -2, -2, -2, -2, -2, -2, -1]) 3 (by decide +kernel)

theorem mut_eca_226_b00069 : Conserved (eca 226) (tableFn 2 [1, 0]) 1 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [1, 0, 1, 1, 1, 1, 1, 1]) 1 (by decide +kernel)

theorem mut_eca_227_b00070 : Conserved (eca 227) (tableFn 2 [2, 0, 0, 0, 0, 1, 2, 2]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, -1, -1, -1, -1, -1, 0, 0, 0, 0, 0, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1]) 3 (by decide +kernel)

theorem mut_eca_228_b00071 : Conserved (eca 228) (tableFn 2 [1, 0, 0, 0, 0, 2, 1, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, -1, 0, 0, 0, 0]) 3 (by decide +kernel)

theorem mut_eca_236_b00072 : Conserved (eca 236) (tableFn 2 [1, 0, 0, 0]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2]) 2 (by decide +kernel)

theorem mut_eca_236_b00073 : Conserved (eca 236) (tableFn 2 [1, 0, 0, 0, 0, 0, 0, 0]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [-1, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]) 3 (by decide +kernel)

theorem mut_eca_240_b00074 : Conserved (eca 240) (tableFn 2 [1, 0]) 1 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, -1, 0, 0, 0, 0, 0]) 1 (by decide +kernel)

theorem mut_eca_240_b00075 : Conserved (eca 240) (tableFn 2 [1, 0, 0, 0]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]) 2 (by decide +kernel)

theorem mut_eca_240_b00076 : Conserved (eca 240) (tableFn 2 [1, 0, 0, 0, 0, 0, 0, 0]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]) 3 (by decide +kernel)

theorem mut_eca_240_b00077 : Conserved (eca 240) (tableFn 2 [0, 0, 1, 0, 0, 0, 0, 0]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]) 3 (by decide +kernel)

theorem mut_eca_241_b00078 : Conserved (eca 241) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2]) 2 (by decide +kernel)

theorem mut_eca_241_b00079 : Conserved (eca 241) (tableFn 2 [1, 0, 0, 0, 0, 0, 1, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]) 3 (by decide +kernel)

theorem mut_eca_243_b00080 : Conserved (eca 243) (tableFn 2 [1, 0, 0, 1]) 2 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]) 2 (by decide +kernel)

theorem mut_eca_244_b00081 : Conserved (eca 244) (tableFn 2 [2, 0, 0, 0, 0, -2, 2, -1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 2, 2, 0, 0, 2, 2, 2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 3, 3, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0]) 3 (by decide +kernel)

theorem mut_eca_245_b00082 : Conserved (eca 245) (tableFn 2 [1, 0, 0, 0, 0, 2, -2, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 3, 3, 2, 2, 4, 4, 2, 2, 2, 2, 4, 4, 4, 4, 1, 1, 4, 5, 1, 1, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4]) 3 (by decide +kernel)

theorem mut_eca_247_b00083 : Conserved (eca 247) (tableFn 2 [1, 0, 0, 0, 3, 2, 0, 1]) 3 :=
  conserved_of_fluxCheck _ _ (tableFn 2 [0, 0, 0, 0, 0, 0, 1, 1, -1, -1, -1, -1, -1, -1, -1, -1, -3, -2, -2, -2, -2, -2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1]) 3 (by decide +kernel)

