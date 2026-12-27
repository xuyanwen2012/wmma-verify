disasm:
BB0:
	s_mov_b32 s0, s3                                            ; be800003
	s_movk_i32 s3, 0x8000                                       ; b0038000
	s_load_b128 s[16:19], s[2:3], 0x140                         ; f4080401 f8000140
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_buffer_load_b128 s[16:19], s[16:19], null                 ; f4280408 f8000000
	s_mul_i32 s12, s12, s8                                      ; 960c080c
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_add_u32 s11, s11, s12                                     ; 800b0c0b
	s_lshl_b32 s11, s11, 5                                      ; 840b850b
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_mul_i32 s17, s16, s17                                     ; 96111110
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_cmp_lt_u32 s11, s17                                       ; bf0a110b
	s_cbranch_scc0 BB16                                         ; bfa103d6
BB1:
	s_clause 0x1                                                ; bf850001
	s_load_b256 s[24:31], s[2:3], 0x120                         ; f40c0601 f8000120
	s_load_b256 s[32:39], s[2:3], 0x20                          ; f40c0801 f8000020
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_buffer_load_b64 s[8:9], s[28:31], null                    ; f424020e f8000000
	v_min_u32_e32 v1, 0x7f, v0                                  ; 260200ff 0000007f
	s_add_u32 s1, s17, -1                                       ; 8001c111
	v_cvt_f32_u32_e32 v4, s16                                   ; 7e080c10
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870152
	v_and_b32_e32 v2, 31, v1                                    ; 3604029f
	v_lshrrev_b32_e32 v1, 5, v1                                 ; 32020285
	v_rcp_f32_e32 v4, v4                                        ; 7e085504
	v_add_nc_u32_e32 v3, s11, v2                                ; 4a06040b
	v_lshlrev_b32_e32 v11, 1, v1                                ; 30160281
	v_min_u32_e32 v3, s1, v3                                    ; 26060601
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_mul_f32_e32 v4, 0x4f7ffffe, v4                            ; 100808ff 4f7ffffe
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_cvt_u32_f32_e32 v4, v4                                    ; 7e080f04
	v_readfirstlane_b32 s7, v4                                  ; 7e0e0504
	s_mul_i32 s12, s16, s7                                      ; 960c0710
	v_lshrrev_b32_e32 v13, 3, v11                               ; 321a1683
	s_sub_i32 s12, 0, s12                                       ; 818c0c80
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_mul_hi_u32 s12, s7, s12                                   ; 968c0c07
	s_add_u32 s7, s7, s12                                       ; 80070c07
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	v_mul_hi_u32 v5, v3, s7                                     ; d72d0005 00000f03
	v_mul_lo_u32 v6, v5, s16                                    ; d72c0006 00002105
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_sub_nc_u32_e32 v3, v3, v6                                 ; 4c060d03
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_dual_cndmask_b32 v5, v5, v9 :: v_dual_and_b32 v12, -8, v11 ; ca641305 050c16c8
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v10, 1, v5 ; ca600f03 030a0a81
	v_sub_nc_u32_e32 v12, v11, v12                              ; 4c18190b
	v_add_nc_u32_e32 v11, 1, v11                                ; 4a161681
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_lshlrev_b32_e32 v15, 2, v12                               ; 301e1882
	v_and_b32_e32 v21, -8, v11                                  ; 362a16c8
	v_cmp_eq_i32_e32 vcc_lo, 0, v13                             ; 7c841a80
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	v_add_nc_u32_e32 v16, 1, v15                                ; 4a201e81
	v_cmp_gt_u32_e64 s15, 32, v15                               ; d44c000f 00021ea0
	v_add_nc_u32_e32 v17, 2, v15                                ; 4a221e82
	v_add_nc_u32_e32 v15, 3, v15                                ; 4a1e1e83
	v_sub_nc_u32_e32 v21, v11, v21                              ; 4c2a2b0b
	v_lshrrev_b32_e32 v11, 3, v11                               ; 32161683
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_cmp_gt_u32_e64 s19, 32, v16                               ; d44c0013 000220a0
	v_cmp_gt_u32_e64 s20, 32, v17                               ; d44c0014 000222a0
	v_lshlrev_b32_e32 v22, 2, v21                               ; 302c2a82
	v_cmp_gt_u32_e64 s21, 32, v15                               ; d44c0015 00021ea0
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3) ; bf870194
	v_add_nc_u32_e32 v24, 2, v22                                ; 4a302c82
	v_add_nc_u32_e32 v14, v5, v13                               ; 4a1c1b05
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e64 s22, s8, v3                                ; d44c0016 00020608
	v_cmp_gt_u32_e64 s28, 32, v22                               ; d44c001c 00022ca0
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a3
	v_cmp_gt_u32_e64 s23, s9, v14                               ; d44c0017 00021c09
	s_and_b32 s23, s23, s22                                     ; 8b171617
	s_and_b32 vcc_lo, s23, vcc_lo                               ; 8b6a6a17
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e32 v19, 0, v14, vcc_lo                       ; 02261c80
	s_and_b32 s15, vcc_lo, s15                                  ; 8b0f0f6a
	v_dual_cndmask_b32 v20, 0, v12 :: v_dual_add_nc_u32 v23, 1, v22 ; ca601880 14162c81
	v_dual_cndmask_b32 v18, 0, v3 :: v_dual_add_nc_u32 v5, v11, v5 ; ca600680 12040b0b
	s_and_b32 s19, vcc_lo, s19                                  ; 8b13136a
	s_and_b32 s20, vcc_lo, s20                                  ; 8b14146a
	s_and_b32 s21, vcc_lo, s21                                  ; 8b15156a
	v_cmp_gt_u32_e32 vcc_lo, s9, v5                             ; 7c980a09
	s_and_b32 s22, vcc_lo, s22                                  ; 8b16166a
	v_cmp_eq_i32_e32 vcc_lo, 0, v11                             ; 7c841680
	s_and_b32 vcc_lo, s22, vcc_lo                               ; 8b6a6a16
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v27, 0, v21 :: v_dual_add_nc_u32 v22, 3, v22 ; ca602a80 1b162c83
	v_dual_cndmask_b32 v25, 0, v3 :: v_dual_cndmask_b32 v26, 0, v5 ; ca520680 191a0a80
	s_clause 0x1                                                ; bf850001
	image_load v[4:5], v[18:20], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080412
	image_load v[6:7], v[25:27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080619
	v_cmp_gt_u32_e64 s30, 32, v24                               ; d44c001e 000230a0
	v_add_nc_u32_e32 v28, 64, v0                                ; 4a3800c0
	v_cmp_gt_u32_e64 s29, 32, v23                               ; d44c001d 00022ea0
	s_and_b32 s28, vcc_lo, s28                                  ; 8b1c1c6a
	v_cmp_gt_u32_e64 s31, 32, v22                               ; d44c001f 00022ca0
	v_min_u32_e32 v29, 0x7f, v28                                ; 263a38ff 0000007f
	s_and_b32 s29, vcc_lo, s29                                  ; 8b1d1d6a
	s_and_b32 s30, vcc_lo, s30                                  ; 8b1e1e6a
	s_and_b32 s31, vcc_lo, s31                                  ; 8b1f1f6a
	v_and_b32_e32 v30, 31, v29                                  ; 363c3a9f
	v_lshrrev_b32_e32 v29, 5, v29                               ; 323a3a85
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v31, s11, v30                              ; 4a3e3c0b
	v_min_u32_e32 v31, s1, v31                                  ; 263e3e01
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v32, v31, s7                                   ; d72d0020 00000f1f
	v_mul_lo_u32 v33, v32, s16                                  ; d72c0021 00002120
	v_add_nc_u32_e32 v36, 1, v32                                ; 4a484081
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_sub_nc_u32_e32 v31, v31, v33                              ; 4c3e431f
	v_cmp_le_u32_e32 vcc_lo, s16, v31                           ; 7c963e10
	v_subrev_nc_u32_e32 v34, s16, v31                           ; 4e443e10
	v_cndmask_b32_e32 v32, v32, v36, vcc_lo                     ; 02404920
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_dual_cndmask_b32 v31, v31, v34 :: v_dual_lshlrev_b32 v38, 1, v29 ; ca62451f 1f263a81
	v_add_nc_u32_e32 v37, 1, v32                                ; 4a4a4081
	v_subrev_nc_u32_e32 v35, s16, v31                           ; 4e463e10
	v_cmp_le_u32_e64 s40, s16, v31                              ; d44b0028 00023e10
	v_lshrrev_b32_e32 v40, 3, v38                               ; 32504c83
	v_and_b32_e32 v39, -8, v38                                  ; 364e4cc8
	v_cndmask_b32_e64 v32, v32, v37, s40                        ; d5010020 00a24b20
	v_cndmask_b32_e64 v31, v31, v35, s40                        ; d501001f 00a2471f
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_sub_nc_u32_e32 v39, v38, v39                              ; 4c4e4f26
	v_add_nc_u32_e32 v38, 1, v38                                ; 4a4c4c81
	v_mul_lo_u32 v32, v32, s0                                   ; d72c0020 00000120
	v_mul_lo_u32 v31, v31, s4                                   ; d72c001f 0000091f
	v_lshlrev_b32_e32 v42, 2, v39                               ; 30544e82
	v_and_b32_e32 v48, -8, v38                                  ; 36604cc8
	v_subrev_nc_u32_e32 v32, s5, v32                            ; 4e404005
	v_cmp_eq_i32_e64 s42, 0, v40                                ; d442002a 00025080
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_add_nc_u32_e32 v44, 2, v42                                ; 4a585482
	v_cmp_gt_u32_e64 s43, 32, v42                               ; d44c002b 000254a0
	v_add_nc_u32_e32 v43, 1, v42                                ; 4a565481
	v_add_nc_u32_e32 v42, 3, v42                                ; 4a545483
	v_sub_nc_u32_e32 v48, v38, v48                              ; 4c606126
	v_lshrrev_b32_e32 v38, 3, v38                               ; 324c4c83
	v_subrev_nc_u32_e32 v31, s6, v31                            ; 4e3e3e06
	v_add_nc_u32_e32 v41, v32, v40                              ; 4a525120
	v_cmp_gt_u32_e64 s45, 32, v44                               ; d44c002d 000258a0
	v_cmp_gt_u32_e64 s44, 32, v43                               ; d44c002c 000256a0
	v_cmp_gt_u32_e64 s46, 32, v42                               ; d44c002e 000254a0
	v_lshlrev_b32_e32 v49, 2, v48                               ; 30626082
	v_add_nc_u32_e32 v32, v32, v38                              ; 4a404d20
	v_cmp_gt_u32_e32 vcc_lo, s8, v31                            ; 7c983e08
	v_cmp_gt_u32_e64 s41, s9, v41                               ; d44c0029 00025209
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d4
	v_add_nc_u32_e32 v51, 2, v49                                ; 4a666282
	v_add_nc_u32_e32 v50, 1, v49                                ; 4a646281
	v_cmp_gt_u32_e64 s47, 32, v49                               ; d44c002f 000262a0
	v_cmp_gt_u32_e64 s9, s9, v32                                ; d44c0009 00024009
	s_and_b32 s41, s41, vcc_lo                                  ; 8b296a29
	s_and_b32 s41, s41, s42                                     ; 8b292a29
	v_cmp_gt_u32_e64 s48, 32, v50                               ; d44c0030 000264a0
	v_cmp_gt_u32_e64 s49, 32, v51                               ; d44c0031 000266a0
	v_cndmask_b32_e64 v45, 0, v31, s41                          ; d501002d 00a63e80
	s_and_b32 s43, s41, s43                                     ; 8b2b2b29
	v_cndmask_b32_e64 v46, 0, v41, s41                          ; d501002e 00a65280
	v_cndmask_b32_e64 v47, 0, v39, s41                          ; d501002f 00a64e80
	s_and_b32 s44, s41, s44                                     ; 8b2c2c29
	s_and_b32 s45, s41, s45                                     ; 8b2d2d29
	s_and_b32 s46, s41, s46                                     ; 8b2e2e29
	s_and_b32 s9, s9, vcc_lo                                    ; 8b096a09
	v_cmp_eq_i32_e32 vcc_lo, 0, v38                             ; 7c844c80
	s_and_b32 vcc_lo, s9, vcc_lo                                ; 8b6a6a09
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v52, 0, v31 :: v_dual_cndmask_b32 v53, 0, v32 ; ca523e80 34344080
	v_dual_cndmask_b32 v54, 0, v48 :: v_dual_add_nc_u32 v49, 3, v49 ; ca606080 36306283
	s_clause 0x1                                                ; bf850001
	image_load v[8:9], v[45:47], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008082d
	image_load v[10:11], v[52:54], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080a34
	s_movk_i32 s51, 0xff                                        ; b03300ff
	s_and_b32 s47, vcc_lo, s47                                  ; 8b2f2f6a
	s_and_b32 s48, vcc_lo, s48                                  ; 8b30306a
	s_and_b32 s49, vcc_lo, s49                                  ; 8b31316a
	v_cmp_gt_u32_e64 s50, 32, v49                               ; d44c0032 000262a0
	v_min_u32_e32 v55, s51, v0                                  ; 266e0033
	v_min_u32_e32 v28, s51, v28                                 ; 26383833
	s_and_b32 s50, vcc_lo, s50                                  ; 8b32326a
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_lshrrev_b32_e32 v56, 5, v55                               ; 32706e85
	v_and_b32_e32 v57, 3, v55                                   ; 36726e83
	v_bfe_u32 v55, v55, 2, 3                                    ; d6100037 020d0537
	v_lshrrev_b32_e32 v62, 5, v28                               ; 327c3885
	v_and_b32_e32 v63, 3, v28                                   ; 367e3883
	v_bfe_u32 v28, v28, 2, 3                                    ; d610001c 020d051c
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	v_add_nc_u32_e32 v68, 0x80, v0                              ; 4a8800ff 00000080
	v_lshl_add_u32 v56, v56, 2, v57                             ; d6460038 04e50538
	v_lshl_add_u32 v58, v55, 1, s10                             ; d646003a 00290337
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_lshl_add_u32 v62, v62, 2, v63                             ; d646003e 04fd053e
	v_lshl_add_u32 v64, v28, 1, s10                             ; d6460040 0029031c
	s_add_u32 s52, s18, -1                                      ; 8034c112
	v_min_u32_e32 v68, s51, v68                                 ; 26888833
	v_lshrrev_b32_e32 v59, 2, v56                               ; 32767082
	v_and_b32_e32 v61, 3, v56                                   ; 367a7083
	v_min_u32_e32 v60, s52, v58                                 ; 26787434
	v_add_nc_u32_e32 v58, 1, v58                                ; 4a747481
	v_and_b32_e32 v67, 3, v62                                   ; 36867c83
	v_min_u32_e32 v66, s52, v64                                 ; 26848034
	v_add_nc_u32_e32 v64, 1, v64                                ; 4a808081
	v_add_nc_u32_e32 v75, 0xc0, v0                              ; 4a9600ff 000000c0
	v_and_b32_e32 v70, 3, v68                                   ; 368c8883
	v_lshrrev_b32_e32 v69, 5, v68                               ; 328a8885
	v_bfe_u32 v68, v68, 2, 3                                    ; d6100044 020d0544
	v_mul_lo_u32 v59, v59, s18                                  ; d72c003b 0000253b
	v_lshrrev_b32_e32 v65, 2, v62                               ; 32827c82
	v_min_u32_e32 v58, s52, v58                                 ; 26747434
	v_min_u32_e32 v75, s51, v75                                 ; 26969633
	v_lshl_add_u32 v69, v69, 2, v70                             ; d6460045 05190545
	v_min_u32_e32 v64, s52, v64                                 ; 26808034
	v_lshl_add_u32 v71, v68, 1, s10                             ; d6460047 00290344
	v_mul_lo_u32 v65, v65, s18                                  ; d72c0041 00002541
	v_add_lshl_u32 v60, v59, v60, 2                             ; d647003c 020a793b
	v_and_b32_e32 v77, 3, v75                                   ; 369a9683
	v_lshrrev_b32_e32 v76, 5, v75                               ; 32989685
	v_bfe_u32 v75, v75, 2, 3                                    ; d610004b 020d054b
	v_add_lshl_u32 v59, v59, v58, 2                             ; d647003b 020a753b
	v_and_b32_e32 v74, 3, v69                                   ; 36948a83
	v_min_u32_e32 v73, s52, v71                                 ; 26928e34
	v_add_nc_u32_e32 v71, 1, v71                                ; 4a8e8e81
	v_lshrrev_b32_e32 v72, 2, v69                               ; 32908a82
	v_add_lshl_u32 v60, v60, v61, 3                             ; d647003c 020e7b3c
	v_lshl_add_u32 v76, v76, 2, v77                             ; d646004c 0535054c
	v_add_lshl_u32 v66, v65, v66, 2                             ; d6470042 020a8541
	v_add_lshl_u32 v65, v65, v64, 2                             ; d6470041 020a8141
	v_lshl_add_u32 v78, v75, 1, s10                             ; d646004e 0029034b
	v_add_lshl_u32 v59, v59, v61, 3                             ; d647003b 020e7b3b
	v_min_u32_e32 v71, s52, v71                                 ; 268e8e34
	v_mul_lo_u32 v72, v72, s18                                  ; d72c0048 00002548
	v_lshrrev_b32_e32 v79, 2, v76                               ; 329e9882
	v_and_b32_e32 v81, 3, v76                                   ; 36a29883
	v_add_lshl_u32 v66, v66, v67, 3                             ; d6470042 020e8742
	v_add_lshl_u32 v65, v65, v67, 3                             ; d6470041 020e8741
	v_min_u32_e32 v80, s52, v78                                 ; 26a09c34
	v_add_nc_u32_e32 v78, 1, v78                                ; 4a9c9c81
	v_mul_lo_u32 v79, v79, s18                                  ; d72c004f 0000254f
	v_add_lshl_u32 v73, v72, v73, 2                             ; d6470049 020a9348
	v_add_lshl_u32 v72, v72, v71, 2                             ; d6470048 020a8f48
	v_min_u32_e32 v78, s52, v78                                 ; 269c9c34
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_2) ; bf870143
	v_add_lshl_u32 v73, v73, v74, 3                             ; d6470049 020e9549
	v_add_lshl_u32 v72, v72, v74, 3                             ; d6470048 020e9548
	v_add_lshl_u32 v80, v79, v80, 2                             ; d6470050 020aa14f
	v_add_lshl_u32 v79, v79, v78, 2                             ; d647004f 020a9d4f
	v_add_lshl_u32 v80, v80, v81, 3                             ; d6470050 020ea350
	v_add_lshl_u32 v79, v79, v81, 3                             ; d647004f 020ea34f
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[12:13], v60, s[24:27], 0 offen            ; e0540000 80460c3c
	buffer_load_b64 v[14:15], v59, s[24:27], 0 offen            ; e0540000 80460e3b
	buffer_load_b64 v[16:17], v66, s[24:27], 0 offen            ; e0540000 80461042
	buffer_load_b64 v[18:19], v65, s[24:27], 0 offen            ; e0540000 80461241
	buffer_load_b64 v[20:21], v73, s[24:27], 0 offen            ; e0540000 80461449
	buffer_load_b64 v[22:23], v72, s[24:27], 0 offen            ; e0540000 80461648
	buffer_load_b64 v[24:25], v80, s[24:27], 0 offen            ; e0540000 80461850
	buffer_load_b64 v[26:27], v79, s[24:27], 0 offen            ; e0540000 80461a4f
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v69, 9, v69, v68                              ; d60b0045 05128a89
	v_mad_u32_u24 v30, 5, v30, v29                              ; d60b001e 04763c85
	v_mbcnt_lo_u32_b32 v98, -1, 0                               ; d71f0062 000100c1
	v_mad_u32_u24 v56, 9, v56, v55                              ; d60b0038 04de7089
	v_mad_u32_u24 v62, 9, v62, v28                              ; d60b003e 04727c89
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_lshlrev_b32_e32 v69, 4, v69                               ; 308a8a84
	v_lshlrev_b32_e32 v30, 4, v30                               ; 303c3c84
	v_and_b32_e32 v99, 15, v98                                  ; 36c6c48f
	v_lshlrev_b32_e32 v56, 4, v56                               ; 30707084
	v_lshlrev_b32_e32 v62, 4, v62                               ; 307c7c84
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_dual_mov_b32 v82, 0xffff :: v_dual_lshlrev_b32 v101, 1, v99 ; ca2200ff 5264c681 0000ffff
	v_cndmask_b32_e64 v88, 0, v82, s28                          ; d5010058 0072a480
	v_cndmask_b32_e64 v91, 0, v82, s44                          ; d501005b 00b2a480
	v_cndmask_b32_e64 v83, 0, v82, s19                          ; d5010053 004ea480
	v_cndmask_b32_e64 v87, 0, v82, s29                          ; d5010057 0076a480
	v_cndmask_b32_e64 v92, 0, v82, s43                          ; d501005c 00aea480
	v_cndmask_b32_e64 v90, 0, v82, s30                          ; d501005a 007aa480
	v_cndmask_b32_e64 v89, 0, v82, s31                          ; d5010059 007ea480
	v_cndmask_b32_e64 v85, 0, v82, s21                          ; d5010055 0056a480
	v_cndmask_b32_e64 v84, 0, v82, s15                          ; d5010054 003ea480
	v_cndmask_b32_e64 v86, 0, v82, s20                          ; d5010056 0052a480
	v_cndmask_b32_e64 v93, 0, v82, s46                          ; d501005d 00baa480
	v_cndmask_b32_e64 v94, 0, v82, s45                          ; d501005e 00b6a480
	v_cndmask_b32_e64 v95, 0, v82, s48                          ; d501005f 00c2a480
	v_cndmask_b32_e64 v96, 0, v82, s47                          ; d5010060 00bea480
	v_cndmask_b32_e64 v97, 0, v82, s50                          ; d5010061 00caa480
	v_cndmask_b32_e64 v82, 0, v82, s49                          ; d5010052 00c6a480
	v_lshl_or_b32 v87, v87, 16, v88                             ; d6560057 05612157
	v_lshl_or_b32 v91, v91, 16, v92                             ; d656005b 0571215b
	v_mad_u32_u24 v76, 9, v76, v75                              ; d60b004c 052e9889
	v_lshl_or_b32 v89, v89, 16, v90                             ; d6560059 05692159
	v_and_b32_e32 v98, -16, v98                                 ; 36c4c4d0
	s_bfe_u32 s53, s13, 0x40015                                 ; 9335ff0d 00040015
	v_lshl_or_b32 v83, v83, 16, v84                             ; d6560053 05512153
	v_lshl_or_b32 v85, v85, 16, v86                             ; d6560055 05592155
	v_lshl_or_b32 v93, v93, 16, v94                             ; d656005d 0579215d
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	v_lshl_or_b32 v95, v95, 16, v96                             ; d656005f 0581215f
	v_lshl_or_b32 v97, v97, 16, v82                             ; d6560061 05492161
	v_lshlrev_b32_e32 v76, 4, v76                               ; 30989884
	s_mul_i32 s54, s53, 0xa00                                   ; 9636ff35 00000a00
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_lshlrev_b32_e32 v104, 4, v98                              ; 30d0c484
	v_mad_u32_u24 v100, 0x50, v99, s54                          ; d60b0064 00dac6ff 00000050
	v_lshlrev_b32_e32 v99, 2, v99                               ; 30c6c682
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v32, v4, v83                                  ; 3640a704
	v_and_b32_e32 v33, v5, v85                                  ; 3642ab05
	s_lshr_b32 s55, s13, 3                                      ; 8537830d
	s_add_u32 s56, s13, 16                                      ; 8038900d
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v35, v7, v89                                  ; 3646b307
	v_and_b32_e32 v34, v6, v87                                  ; 3644af06
	v_lshl_add_u32 v102, s55, 4, v101                           ; d6460066 05950837
	s_lshr_b32 s57, s56, 3                                      ; 85398338
	s_lshl_b32 s53, s53, 10                                     ; 84358a35
	v_lshl_add_u32 v101, s57, 4, v101                           ; d6460065 05950839
	s_add_u32 s58, s53, s13                                     ; 803a0d35
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d9
	s_lshr_b32 s58, s58, 2                                      ; 853a823a
	s_add_u32 s59, s53, s56                                     ; 803b3835
	v_add_lshl_u32 v103, s58, v98, 4                            ; d6470067 0212c43a
	v_lshl_add_u32 v105, s58, 4, v104                           ; d6460069 05a1083a
	s_lshr_b32 s59, s59, 2                                      ; 853b823b
	v_lshl_add_u32 v107, s59, 4, v104                           ; d646006b 05a1083b
	v_add_lshl_u32 v106, s59, v98, 4                            ; d647006a 0212c43b
	v_add_nc_u32_e32 v103, v103, v99                            ; 4acec767
	v_add_nc_u32_e32 v105, v105, v99                            ; 4ad2c769
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d3
	v_add_nc_u32_e32 v106, v106, v99                            ; 4ad4c76a
	ds_store_b128 v2, v[32:35]                                  ; db7c0000 00002002
	s_addk_i32 s53, 0x400                                       ; b7b50400
	v_add_nc_u32_e32 v107, v107, v99                            ; 4ad6c76b
	s_add_u32 s13, s53, s13                                     ; 800d0d35
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	s_add_u32 s53, s53, s56                                     ; 80353835
	v_add_lshl_u32 v108, s13, v98, 4                            ; d647006c 0212c40d
	v_lshl_add_u32 v109, s13, 4, v104                           ; d646006d 05a1080d
	s_lshr_b32 s53, s53, 2                                      ; 85358235
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870249
	v_add_lshl_u32 v98, s53, v98, 4                             ; d6470062 0212c435
	v_lshl_add_u32 v104, s53, 4, v104                           ; d6460068 05a10835
	v_add_nc_u32_e32 v108, v108, v99                            ; 4ad8c76c
	v_add_nc_u32_e32 v109, v109, v99                            ; 4adac76d
	v_add_nc_u32_e32 v98, v98, v99                              ; 4ac4c762
	v_add_nc_u32_e32 v104, v104, v99                            ; 4ad0c768
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v5, v9, v93                                   ; 360abb09
	v_and_b32_e32 v4, v8, v91                                   ; 3608b708
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v6, v10, v95                                  ; 360cbf0a
	v_and_b32_e32 v7, v11, v97                                  ; 360ec30b
	ds_store_b128 v30, v[4:7]                                   ; db7c0000 0000041e
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v56, v[12:15] offset:5120                     ; db7c1400 00000c38
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v62, v[16:19] offset:5120                     ; db7c1400 0000103e
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v69, v[20:23] offset:5120                     ; db7c1400 00001445
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v76, v[24:27] offset:5120                     ; db7c1400 0000184c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v100                                    ; d9d80000 08000064
	ds_load_b64 v[10:11], v100 offset:8                         ; d9d80008 0a000064
	ds_load_b64 v[12:13], v100 offset:16                        ; d9d80010 0c000064
	ds_load_b64 v[14:15], v100 offset:24                        ; d9d80018 0e000064
	ds_load_b64 v[16:17], v100 offset:1280                      ; d9d80500 10000064
	ds_load_b64 v[18:19], v100 offset:1288                      ; d9d80508 12000064
	ds_load_b64 v[20:21], v100 offset:1296                      ; d9d80510 14000064
	ds_load_b64 v[22:23], v100 offset:1304                      ; d9d80518 16000064
	ds_load_u16_d16 v24, v102 offset:5120                       ; da981400 18000066
	ds_load_u16_d16_hi v24, v102 offset:5264                    ; da9c1490 18000066
	ds_load_u16_d16 v25, v102 offset:5408                       ; da981520 19000066
	ds_load_u16_d16_hi v25, v102 offset:5552                    ; da9c15b0 19000066
	ds_load_u16_d16 v26, v102 offset:5696                       ; da981640 1a000066
	ds_load_u16_d16_hi v26, v102 offset:5840                    ; da9c16d0 1a000066
	ds_load_u16_d16 v27, v102 offset:5984                       ; da981760 1b000066
	ds_load_u16_d16_hi v27, v102 offset:6128                    ; da9c17f0 1b000066
	ds_load_u16_d16 v28, v102 offset:6272                       ; da981880 1c000066
	ds_load_u16_d16_hi v28, v102 offset:6416                    ; da9c1910 1c000066
	ds_load_u16_d16 v29, v102 offset:6560                       ; da9819a0 1d000066
	ds_load_u16_d16_hi v29, v102 offset:6704                    ; da9c1a30 1d000066
	ds_load_u16_d16 v30, v102 offset:6848                       ; da981ac0 1e000066
	ds_load_u16_d16_hi v30, v102 offset:6992                    ; da9c1b50 1e000066
	ds_load_u16_d16 v31, v102 offset:7136                       ; da981be0 1f000066
	ds_load_u16_d16_hi v31, v102 offset:7280                    ; da9c1c70 1f000066
	ds_load_u16_d16 v32, v101 offset:5120                       ; da981400 20000065
	ds_load_u16_d16_hi v32, v101 offset:5264                    ; da9c1490 20000065
	ds_load_u16_d16 v33, v101 offset:5408                       ; da981520 21000065
	ds_load_u16_d16_hi v33, v101 offset:5552                    ; da9c15b0 21000065
	ds_load_u16_d16 v34, v101 offset:5696                       ; da981640 22000065
	ds_load_u16_d16_hi v34, v101 offset:5840                    ; da9c16d0 22000065
	ds_load_u16_d16 v35, v101 offset:5984                       ; da981760 23000065
	ds_load_u16_d16_hi v35, v101 offset:6128                    ; da9c17f0 23000065
	ds_load_u16_d16 v36, v101 offset:6272                       ; da981880 24000065
	ds_load_u16_d16_hi v36, v101 offset:6416                    ; da9c1910 24000065
	ds_load_u16_d16 v37, v101 offset:6560                       ; da9819a0 25000065
	ds_load_u16_d16_hi v37, v101 offset:6704                    ; da9c1a30 25000065
	ds_load_u16_d16 v38, v101 offset:6848                       ; da981ac0 26000065
	ds_load_u16_d16_hi v38, v101 offset:6992                    ; da9c1b50 26000065
	ds_load_u16_d16 v39, v101 offset:7136                       ; da981be0 27000065
	ds_load_u16_d16_hi v39, v101 offset:7280                    ; da9c1c70 27000065
	ds_load_b64 v[40:41], v100 offset:32                        ; d9d80020 28000064
	ds_load_b64 v[42:43], v100 offset:40                        ; d9d80028 2a000064
	ds_load_b64 v[44:45], v100 offset:48                        ; d9d80030 2c000064
	ds_load_b64 v[46:47], v100 offset:56                        ; d9d80038 2e000064
	ds_load_b64 v[48:49], v100 offset:1312                      ; d9d80520 30000064
	ds_load_b64 v[50:51], v100 offset:1320                      ; d9d80528 32000064
	ds_load_b64 v[52:53], v100 offset:1328                      ; d9d80530 34000064
	ds_load_b64 v[54:55], v100 offset:1336                      ; d9d80538 36000064
	ds_load_u16_d16 v56, v102 offset:7424                       ; da981d00 38000066
	ds_load_u16_d16_hi v56, v102 offset:7568                    ; da9c1d90 38000066
	ds_load_u16_d16 v57, v102 offset:7712                       ; da981e20 39000066
	ds_load_u16_d16_hi v57, v102 offset:7856                    ; da9c1eb0 39000066
	ds_load_u16_d16 v58, v102 offset:8000                       ; da981f40 3a000066
	ds_load_u16_d16_hi v58, v102 offset:8144                    ; da9c1fd0 3a000066
	ds_load_u16_d16 v59, v102 offset:8288                       ; da982060 3b000066
	ds_load_u16_d16_hi v59, v102 offset:8432                    ; da9c20f0 3b000066
	ds_load_u16_d16 v60, v102 offset:8576                       ; da982180 3c000066
	ds_load_u16_d16_hi v60, v102 offset:8720                    ; da9c2210 3c000066
	ds_load_u16_d16 v61, v102 offset:8864                       ; da9822a0 3d000066
	ds_load_u16_d16_hi v61, v102 offset:9008                    ; da9c2330 3d000066
	ds_load_u16_d16 v62, v102 offset:9152                       ; da9823c0 3e000066
	ds_load_u16_d16_hi v62, v102 offset:9296                    ; da9c2450 3e000066
	ds_load_u16_d16 v63, v102 offset:9440                       ; da9824e0 3f000066
	ds_load_u16_d16_hi v63, v102 offset:9584                    ; da9c2570 3f000066
	ds_load_u16_d16 v64, v101 offset:7424                       ; da981d00 40000065
	ds_load_u16_d16_hi v64, v101 offset:7568                    ; da9c1d90 40000065
	ds_load_u16_d16 v65, v101 offset:7712                       ; da981e20 41000065
	ds_load_u16_d16_hi v65, v101 offset:7856                    ; da9c1eb0 41000065
	ds_load_u16_d16 v66, v101 offset:8000                       ; da981f40 42000065
	ds_load_u16_d16_hi v66, v101 offset:8144                    ; da9c1fd0 42000065
	ds_load_u16_d16 v67, v101 offset:8288                       ; da982060 43000065
	ds_load_u16_d16_hi v67, v101 offset:8432                    ; da9c20f0 43000065
	ds_load_u16_d16 v68, v101 offset:8576                       ; da982180 44000065
	ds_load_u16_d16_hi v68, v101 offset:8720                    ; da9c2210 44000065
	ds_load_u16_d16 v69, v101 offset:8864                       ; da9822a0 45000065
	ds_load_u16_d16_hi v69, v101 offset:9008                    ; da9c2330 45000065
	ds_load_u16_d16 v70, v101 offset:9152                       ; da9823c0 46000065
	ds_load_u16_d16_hi v70, v101 offset:9296                    ; da9c2450 46000065
	ds_load_u16_d16 v71, v101 offset:9440                       ; da9824e0 47000065
	ds_load_u16_d16_hi v71, v101 offset:9584                    ; da9c2570 47000065
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[72:79], v[8:15], v[24:31], 0      ; cc404048 1a023108
	v_wmma_f32_16x16x16_f16 v[80:87], v[16:23], v[24:31], 0     ; cc404050 1a023110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_wmma_f32_16x16x16_f16 v[24:31], v[8:15], v[32:39], 0      ; cc404018 1a024108
	v_wmma_f32_16x16x16_f16 v[8:15], v[16:23], v[32:39], 0      ; cc404008 1a024110
	v_wmma_f32_16x16x16_f16 v[72:79], v[40:47], v[56:63], v[72:79] ; cc404048 1d227128
	v_wmma_f32_16x16x16_f16 v[80:87], v[48:55], v[56:63], v[80:87] ; cc404050 1d427130
	v_wmma_f32_16x16x16_f16 v[24:31], v[40:47], v[64:71], v[24:31] ; cc404018 1c628128
	v_wmma_f32_16x16x16_f16 v[8:15], v[48:55], v[64:71], v[8:15] ; cc404008 1c228130
	ds_store_2addr_stride64_b32 v103, v72, v73 offset1:2        ; d83c0200 00494867
	ds_store_2addr_stride64_b32 v105, v74, v75 offset0:4 offset1:6 ; d83c0604 004b4a69
	ds_store_2addr_stride64_b32 v105, v76, v77 offset0:8 offset1:10 ; d83c0a08 004d4c69
	ds_store_2addr_stride64_b32 v105, v78, v79 offset0:12 offset1:14 ; d83c0e0c 004f4e69
	ds_store_2addr_stride64_b32 v106, v24, v25 offset1:2        ; d83c0200 0019186a
	ds_store_2addr_stride64_b32 v107, v26, v27 offset0:4 offset1:6 ; d83c0604 001b1a6b
	ds_store_2addr_stride64_b32 v107, v28, v29 offset0:8 offset1:10 ; d83c0a08 001d1c6b
	ds_store_2addr_stride64_b32 v107, v30, v31 offset0:12 offset1:14 ; d83c0e0c 001f1e6b
	ds_store_2addr_stride64_b32 v108, v80, v81 offset1:2        ; d83c0200 0051506c
	ds_store_2addr_stride64_b32 v109, v82, v83 offset0:4 offset1:6 ; d83c0604 0053526d
	ds_store_2addr_stride64_b32 v109, v84, v85 offset0:8 offset1:10 ; d83c0a08 0055546d
	ds_store_2addr_stride64_b32 v109, v86, v87 offset0:12 offset1:14 ; d83c0e0c 0057566d
	ds_store_2addr_stride64_b32 v98, v8, v9 offset1:2           ; d83c0200 00090862
	ds_store_2addr_stride64_b32 v104, v10, v11 offset0:4 offset1:6 ; d83c0604 000b0a68
	ds_store_2addr_stride64_b32 v104, v12, v13 offset0:8 offset1:10 ; d83c0a08 000d0c68
	ds_store_2addr_stride64_b32 v104, v14, v15 offset0:12 offset1:14 ; d83c0e0c 000f0e68
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_mov_b32 s0, exec_lo                                       ; be80007e
	s_nop 0                                                     ; bf800000
	(then repeated 4 times)
BB2:
	v_cmpx_le_u32_e32 0x200, v0                                 ; 7d9600ff 00000200
BB3:
	s_and_not1_b32 s0, s0, exec_lo                              ; 91007e00
	s_cbranch_scc0 BB16                                         ; bfa100f2
BB7:
	s_mov_b32 exec_lo, s0                                       ; befe0000
	v_lshrrev_b32_e32 v1, 4, v0                                 ; 32020084
	v_lshrrev_b32_e32 v3, 8, v0                                 ; 32060088
	v_and_b32_e32 v4, 15, v0                                    ; 3608008f
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870113
	v_and_b32_e32 v2, 15, v1                                    ; 3604028f
	v_add_nc_u32_e32 v6, s10, v4                                ; 4a0c080a
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870112
	v_lshl_add_u32 v3, v3, 4, v2                                ; d6460003 04090903
	v_cmp_gt_u32_e64 s1, s18, v6                                ; d44c0001 00020c12
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v3, s11, v3                                ; 4a06060b
	v_cmp_gt_u32_e32 vcc_lo, s17, v3                            ; 7c980611
	s_and_b32 s1, vcc_lo, s1                                    ; 8b01016a
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_and_b32 exec_lo, s1, exec_lo                              ; 8b7e7e01
	s_cbranch_execz BB13                                        ; bfa500dc
BB8:
	s_load_b256 s[24:31], s[2:3], 0x60                          ; f40c0601 f8000060
	v_lshlrev_b32_e32 v4, 2, v4                                 ; 30080882
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshl_add_u32 v1, v1, 6, v4                                ; d6460001 04110d01
	v_lshrrev_b32_e32 v1, 2, v1                                 ; 32020282
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_lshlrev_b32_e32 v1, 4, v1                                 ; 30020284
	ds_load_b64 v[4:5], v1                                      ; d9d80000 04000001
	ds_load_b64 v[8:9], v1 offset:8                             ; d9d80008 08000001
	s_load_b256 s[32:39], s[2:3], null                          ; f40c0801 f8000000
	v_mov_b32_e32 v7, 0                                         ; 7e0e0280
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	image_load v[12:15], v[6:7], s[24:31] dmask:0xf dim:SQ_RSRC_IMG_2D unorm ; f0000f84 00060c06
	v_mul_hi_u32 v1, v3, s7                                     ; d72d0001 00000f03
	s_movk_i32 s1, 0xfff                                        ; b0010fff
	s_mov_b32 s4, 0x38800000                                    ; be8400ff 38800000
	s_movk_i32 s5, 0xe000                                       ; b005e000
	s_mov_b32 s6, 0x4b800000                                    ; be8600ff 4b800000
	s_mov_b32 s8, 0x33800000                                    ; be8800ff 33800000
	s_mov_b32 s9, 0x477fe000                                    ; be8900ff 477fe000
	s_brev_b32 s12, 1                                           ; be8c0481
	s_bfm_b32 s13, 8, 23                                        ; 950d9788
	v_add_nc_u32_e32 v11, 1, v1                                 ; 4a160281
	v_mul_lo_u32 v2, v1, s16                                    ; d72c0002 00002101
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_sub_nc_u32_e32 v3, v3, v2                                 ; 4c060503
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_cndmask_b32_e32 v1, v1, v11, vcc_lo                       ; 02021701
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v16, 1, v1 ; ca600f03 03100281
	v_subrev_nc_u32_e32 v10, s16, v3                            ; 4e140610
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870152
	v_cndmask_b32_e64 v3, v3, v10, s14                          ; d5010003 003a1503
	v_cndmask_b32_e64 v1, v1, v16, s14                          ; d5010001 003a2101
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	v_add_f32_e32 v5, v5, v13                                   ; 060a1b05
	v_dual_add_f32 v9, v9, v15 :: v_dual_add_f32 v4, v4, v12    ; c9081f09 09041904
	v_bfe_u32 v18, v5, 13, 1                                    ; d6100012 02051b05
	v_bfe_u32 v17, v4, 13, 1                                    ; d6100011 02051b04
	v_dual_mul_f32 v21, s6, v4 :: v_dual_mul_f32 v22, s6, v5    ; c8c60806 15160a06
	v_cmp_gt_f32_e64 vcc_lo, s4, |v4|                           ; d414026a 00020804
	v_bfe_u32 v20, v9, 13, 1                                    ; d6100014 02051b09
	v_add3_u32 v18, v18, s1, v5                                 ; d6550012 04140312
	v_add3_u32 v17, v17, s1, v4                                 ; d6550011 04100311
	v_rndne_f32_e32 v22, v22                                    ; 7e2c4716
	v_rndne_f32_e32 v21, v21                                    ; 7e2a4715
	v_add3_u32 v20, v20, s1, v9                                 ; d6550014 04240314
	v_and_or_b32 v25, s12, v4, s13                              ; d6570019 0036080c
	v_dual_add_f32 v8, v8, v14 :: v_dual_and_b32 v17, s5, v17   ; c9241d08 08102205
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3) ; bf8701a4
	v_dual_mul_f32 v21, s8, v21 :: v_dual_and_b32 v18, s5, v18  ; c8e42a08 15122405
	v_and_or_b32 v26, s12, v5, s13                              ; d657001a 00360a0c
	v_bfe_u32 v19, v8, 13, 1                                    ; d6100013 02051b08
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870153
	v_dual_cndmask_b32 v17, v17, v21 :: v_dual_and_b32 v20, s5, v20 ; ca642b11 11142805
	v_cmp_gt_f32_e64 vcc_lo, s4, |v5|                           ; d414026a 00020a04
	v_and_or_b32 v27, s12, v8, s13                              ; d657001b 0036100c
	v_add3_u32 v19, v19, s1, v8                                 ; d6550013 04200313
	v_and_or_b32 v28, s12, v9, s13                              ; d657001c 0036120c
	v_dual_mul_f32 v22, s8, v22 :: v_dual_and_b32 v19, s5, v19  ; c8e42c08 16122605
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_dual_mul_f32 v23, s6, v8 :: v_dual_cndmask_b32 v18, v18, v22 ; c8d21006 17122d12
	v_cmp_gt_f32_e64 vcc_lo, s4, |v8|                           ; d414026a 00021004
	v_rndne_f32_e32 v23, v23                                    ; 7e2e4717
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_dual_mul_f32 v24, s6, v9 :: v_dual_mul_f32 v23, s8, v23   ; c8c61206 18162e08
	v_rndne_f32_e32 v24, v24                                    ; 7e304718
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_dual_mul_f32 v24, s8, v24 :: v_dual_cndmask_b32 v19, v19, v23 ; c8d23008 18122f13
	v_cmp_gt_f32_e64 vcc_lo, s4, |v9|                           ; d414026a 00021204
	v_cndmask_b32_e32 v20, v20, v24, vcc_lo                     ; 02283114
	v_cmp_lt_f32_e64 vcc_lo, s9, |v17|                          ; d411026a 00022209
	v_cndmask_b32_e32 v17, v17, v25, vcc_lo                     ; 02223311
	v_cmp_lt_f32_e64 vcc_lo, s9, |v18|                          ; d411026a 00022409
	v_cndmask_b32_e32 v18, v18, v26, vcc_lo                     ; 02243512
	v_cmp_lt_f32_e64 vcc_lo, s9, |v19|                          ; d411026a 00022609
	v_cndmask_b32_e32 v19, v19, v27, vcc_lo                     ; 02263713
	v_cmp_lt_f32_e64 vcc_lo, s9, |v20|                          ; d411026a 00022809
	v_cndmask_b32_e32 v20, v20, v28, vcc_lo                     ; 02283914
	v_cmp_neq_f32_e32 vcc_lo, v4, v4                            ; 7c3a0904
	v_cndmask_b32_e32 v17, v17, v4, vcc_lo                      ; 02220911
	v_cmp_neq_f32_e32 vcc_lo, v5, v5                            ; 7c3a0b05
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870242
	v_bfe_u32 v33, v17, 13, 1                                   ; d6100021 02051b11
	v_cvt_f16_f32_e32 v29.l, v17                                ; 7e3a1511
	v_cndmask_b32_e32 v18, v18, v5, vcc_lo                      ; 02240b12
	v_cmp_neq_f32_e32 vcc_lo, v8, v8                            ; 7c3a1108
	v_add3_u32 v33, v33, s1, v17                                ; d6550021 04440321
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_4) ; bf870253
	v_cvt_f16_f32_e32 v30.l, v18                                ; 7e3c1512
	v_bfe_u32 v34, v18, 13, 1                                   ; d6100022 02051b12
	v_cndmask_b32_e32 v19, v19, v8, vcc_lo                      ; 02261113
	v_cmp_neq_f32_e32 vcc_lo, v9, v9                            ; 7c3a1309
	v_and_b32_e32 v33, s5, v33                                  ; 36424205
	v_add3_u32 v34, v34, s1, v18                                ; d6550022 04480322
	v_bfe_u32 v35, v19, 13, 1                                   ; d6100023 02051b13
	v_cvt_f16_f32_e32 v31.l, v19                                ; 7e3e1513
	v_cndmask_b32_e32 v20, v20, v9, vcc_lo                      ; 02281314
	v_cmp_gt_f32_e64 vcc_lo, s4, |v17|                          ; d414026a 00022204
	v_dual_mul_f32 v37, s6, v17 :: v_dual_and_b32 v34, s5, v34  ; c8e42206 25224405
	v_add3_u32 v35, v35, s1, v19                                ; d6550023 044c0323
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870244
	v_bfe_u32 v36, v20, 13, 1                                   ; d6100024 02051b14
	v_cvt_f16_f32_e32 v32.l, v20                                ; 7e401514
	v_and_or_b32 v41, s12, v17, s13                             ; d6570029 0036220c
	v_rndne_f32_e32 v37, v37                                    ; 7e4a4725
	v_add3_u32 v36, v36, s1, v20                                ; d6550024 04500324
	v_and_or_b32 v42, s12, v18, s13                             ; d657002a 0036240c
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3) ; bf870193
	v_dual_mul_f32 v38, s6, v18 :: v_dual_mul_f32 v37, s8, v37  ; c8c62406 26244a08
	v_dual_mul_f32 v39, s6, v19 :: v_dual_and_b32 v36, s5, v36  ; c8e42606 27244805
	v_and_or_b32 v43, s12, v19, s13                             ; d657002b 0036260c
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3) ; bf870193
	v_rndne_f32_e32 v38, v38                                    ; 7e4c4726
	v_rndne_f32_e32 v39, v39                                    ; 7e4e4727
	v_and_or_b32 v44, s12, v20, s13                             ; d657002c 0036280c
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_dual_mul_f32 v38, s8, v38 :: v_dual_cndmask_b32 v33, v33, v37 ; c8d24c08 26204b21
	v_cmp_gt_f32_e64 vcc_lo, s4, |v18|                          ; d414026a 00022404
	v_dual_mul_f32 v40, s6, v20 :: v_dual_mul_f32 v39, s8, v39  ; c8c62806 28264e08
	v_dual_cndmask_b32 v34, v34, v38 :: v_dual_and_b32 v35, s5, v35 ; ca644d22 22224605
	v_cmp_gt_f32_e64 vcc_lo, s4, |v19|                          ; d414026a 00022604
	v_rndne_f32_e32 v40, v40                                    ; 7e504728
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_dual_mul_f32 v40, s8, v40 :: v_dual_cndmask_b32 v35, v35, v39 ; c8d25008 28224f23
	v_cmp_gt_f32_e64 vcc_lo, s4, |v20|                          ; d414026a 00022804
	v_cndmask_b32_e32 v36, v36, v40, vcc_lo                     ; 02485124
	v_cmp_lt_f32_e64 vcc_lo, s9, |v33|                          ; d411026a 00024209
	v_cndmask_b32_e32 v33, v33, v41, vcc_lo                     ; 02425321
	v_cmp_lt_f32_e64 vcc_lo, s9, |v34|                          ; d411026a 00024409
	v_cndmask_b32_e32 v34, v34, v42, vcc_lo                     ; 02445522
	v_cmp_lt_f32_e64 vcc_lo, s9, |v35|                          ; d411026a 00024609
	v_cndmask_b32_e32 v35, v35, v43, vcc_lo                     ; 02465723
	v_cmp_lt_f32_e64 vcc_lo, s9, |v36|                          ; d411026a 00024809
	v_cndmask_b32_e32 v36, v36, v44, vcc_lo                     ; 02485924
	v_cmp_neq_f16_e32 vcc_lo, v29.l, v29.l                      ; 7c1a3b1d
	v_cndmask_b32_e32 v8, v33, v17, vcc_lo                      ; 02102321
	v_cmp_neq_f16_e32 vcc_lo, v30.l, v30.l                      ; 7c1a3d1e
	v_cndmask_b32_e32 v9, v34, v18, vcc_lo                      ; 02122522
	v_cmp_neq_f16_e32 vcc_lo, v31.l, v31.l                      ; 7c1a3f1f
	v_cndmask_b32_e32 v10, v35, v19, vcc_lo                     ; 02142723
	v_cmp_neq_f16_e32 vcc_lo, v32.l, v32.l                      ; 7c1a4120
	v_cndmask_b32_e32 v11, v36, v20, vcc_lo                     ; 02162924
	image_store v[8:11], [v3, v1, v6], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm ; f0180f89 00080803 00000601
BB13:
	s_mov_b32 exec_lo, s0                                       ; befe0000
	v_add_nc_u32_e32 v0, 64, v0                                 ; 4a0000c0
	s_branch BB2                                                ; bfa0ff0a
BB16:
	s_nop 0                                                     ; bf800000
	s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)                        ; bfb60003
	s_endpgm                                                    ; bfb00000
