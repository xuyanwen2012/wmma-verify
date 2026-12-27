# extracted by isa/tools/extract.py from the run below
# $ MESA_SHADER_CACHE_DISABLE=true RADV_DEBUG=shaders TMPDIR=~/wmma-verify-probes/item9/tmp flock ~/.cache/gpu-lab/lock-00000000-c400-0000-0000-000000000000 timeout 3000 ./target/release/probes --dev 780m --out ~/wmma-verify-probes/item9/results/isadump --shapes ../tv/shapes.txt isadump > /dev/null 2> ~/wmma-verify-probes/item9/results/isadump/isadump.stderr
# raw dump (stderr): 319684 lines, 22198987 bytes, sha256 2d0bc0ebb54dcd4a3da46933366afbc87e2a2cf5b8548f1cb2c0501637baefb4
# isadump: device 'AMD Radeon 780M Graphics (RADV PHOENIX)', driver 'radv' 'Mesa 26.1.1', seed 20261215
# cases: 85; distinct ISAs: 71
b3db34b6e2124cf4 (456 lines): pack-8x8
f0278b313369084f (445 lines): pack-8x4
d0ff06fc123d3106 (859 lines): abasic aepi4
5c47e6ff76044e23 (887 lines): astrided
db26e0f64dea1536 (859 lines): aearly
5031837e0d300750 (606 lines): aearly32
70389404cfc7afd5 (1078 lines): adeepk
62b72dcb7ace4ec0 (671 lines): aonestep
e021c177448ffdc1 (891 lines): aepi1
1cdc23cbb0a0c837 (869 lines): aepi2
5e8dc8ec70fe8189 (884 lines): aepi3
6587c799e302c4f0 (629 lines): alim1 alim2
b56a4a0b49ebe143 (606 lines): alim3
25c86de5ebd3303e (1941 lines): ubasic uearly uepi4 k31
7fefa3bc0dde7eab (2402 lines): ustrided
1cfd5c4b8414abf5 (575 lines): uearly32 uonestep ulim3 k02 k48
3c2396c415165a5a (824 lines): udeepk k36 k46
dd80bd31caf45d6c (1973 lines): uepi1
a6ad44ae6b91c188 (1951 lines): uepi2
c61fb1b89a13b581 (1966 lines): uepi3
28b77b73543359aa (1075 lines): ulim1 ulim2
230b69163fece4be (923 lines): unoh3
e259b08428b0704d (611 lines): k00
07a1ba698586a1fe (671 lines): k01 k47
46cd101f4429528f (1966 lines): k03
0433aedd3479637d (1078 lines): k04
e207d544c19d8b89 (1179 lines): k05
6cb28af74fc77df3 (1073 lines): k06
da56ae92c006c2c4 (2048 lines): k07
0d65224ea28433af (1073 lines): k08
7e9769b200eb7637 (825 lines): k09
5fedba65716f4f88 (1077 lines): k10
0f932029e8b34d1b (826 lines): k11
9ce21b31a6393391 (622 lines): k12
c788bed4d2f6c86c (601 lines): k13
a84562800cc24eb6 (1250 lines): k14
85e3dc2af07d3fa7 (1556 lines): k15
938055ea8f8c6f4c (1054 lines): k16
450f37f5b2c98727 (1073 lines): k17
be3533f767ebc035 (1067 lines): k18
e43554ea1c42a7f6 (824 lines): k19
97037a3db6a6f013 (1067 lines): k20
d8811cce8bde366b (824 lines): k21
21521617547e1d2f (1091 lines): k22
1613a3a09e065152 (1048 lines): k23
b2359b8d43334983 (1078 lines): k24
2c5b963a5eacdd44 (2835 lines): k25
4da12c10ed227200 (1734 lines): k26
86638a4bd8476213 (1085 lines): k27
d26f5b6ecd38d6fc (826 lines): k28
5aaa61411cb8df8d (1160 lines): k29
df307dfdfbe65cf1 (3257 lines): k30
6447e4d6d56a4ff2 (1023 lines): k32
aa8f87746ddb2516 (820 lines): k33
fa3e9bd28ee8fb02 (681 lines): k34
bd080a085a9fbb20 (1063 lines): k35 k45
8706c437bf6aac93 (1076 lines): k37
b816bbd0765af224 (2766 lines): k38
b1e280aa64fcd9fe (1699 lines): k39
4280f4e87b889c17 (1074 lines): k40
8a4b65213b469aad (1067 lines): k41
44008692ca02d894 (824 lines): k42
1992766d01657b71 (1067 lines): k43
408203c0e8a50ffb (825 lines): k44
15c21ef8c99af51f (1082 lines): k49
3e0e362e572c646a (1067 lines): k50
e02a43fcd04afd7c (824 lines): k51
4b37470f08c036b3 (969 lines): k52
cc5b18758bc0ac26 (1574 lines): k53
ecb0323d33728118 (2646 lines): k54
9b3c9f2ea7681f1d (1083 lines): k55
