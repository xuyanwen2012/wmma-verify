Selection rule of 75ad216ef7: the 4w texture3d kernels with a 128-row tile take M from 20 on (before: from 128). Shaders unchanged.
partial_m.txt   tv linear --shapes $PWD/tv/linear/shapes_partial_m.txt --threads 8 --out OUT
260 layers, every M from 20 to 127, t128x128k32g24 and t128x256k32g42 forced: 260 ACCEPT (value, ownership, bounds, races).
