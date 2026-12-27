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
	s_cbranch_scc0 BB16                                         ; bfa106fd
BB1:
	s_clause 0x1                                                ; bf850001
	s_load_b256 s[24:31], s[2:3], 0x120                         ; f40c0601 f8000120
	s_load_b256 s[32:39], s[2:3], 0x20                          ; f40c0801 f8000020
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_buffer_load_b64 s[8:9], s[28:31], null                    ; f424020e f8000000
	v_min_u32_e32 v1, 0x7f, v0                                  ; 260200ff 0000007f
	s_add_u32 s1, s17, -1                                       ; 8001c111
	v_cvt_f32_u32_e32 v4, s16                                   ; 7e080c10
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870112
	v_and_b32_e32 v2, 31, v1                                    ; 3604029f
	v_rcp_f32_e32 v4, v4                                        ; 7e085504
	v_add_nc_u32_e32 v3, s11, v2                                ; 4a06040b
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870151
	v_min_u32_e32 v3, s1, v3                                    ; 26060601
	v_lshrrev_b32_e32 v1, 5, v1                                 ; 32020285
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_mul_f32_e32 v4, 0x4f7ffffe, v4                            ; 100808ff 4f7ffffe
	v_and_b32_e32 v11, 0x7fffffff, v1                           ; 361602ff 7fffffff
	v_cvt_u32_f32_e32 v4, v4                                    ; 7e080f04
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_readfirstlane_b32 s7, v4                                  ; 7e0e0504
	s_mul_i32 s12, s16, s7                                      ; 960c0710
	s_mov_b32 s15, 0xaaaaaaab                                   ; be8f00ff aaaaaaab
	s_sub_i32 s12, 0, s12                                       ; 818c0c80
	v_mul_hi_u32 v12, v11, s15                                  ; d72d000c 00001f0b
	s_mul_hi_u32 s12, s7, s12                                   ; 968c0c07
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_add_u32 s7, s7, s12                                       ; 80070c07
	v_mul_hi_u32 v5, v3, s7                                     ; d72d0005 00000f03
	v_lshrrev_b32_e32 v12, 1, v12                               ; 32181881
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c1
	v_lshl_add_u32 v13, v12, 1, v12                             ; d646000d 0431030c
	v_mul_lo_u32 v6, v5, s16                                    ; d72c0006 00002105
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	v_sub_nc_u32_e32 v13, v11, v13                              ; 4c1a1b0b
	v_sub_nc_u32_e32 v3, v3, v6                                 ; 4c060d03
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b1
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_cndmask_b32_e32 v5, v5, v9, vcc_lo                        ; 020a1305
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v10, 1, v5 ; ca600f03 030a0a81
	v_cmp_gt_u32_e32 vcc_lo, 9, v11                             ; 7c981689
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	v_add_nc_u32_e32 v12, v5, v12                               ; 4a181905
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_dual_mov_b32 v14, 0xffff :: v_dual_add_nc_u32 v13, v3, v13 ; ca2000ff 0e0c1b03 0000ffff
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e64 s20, s9, v12                               ; d44c0014 00021809
	v_cmp_gt_u32_e64 s19, s8, v13                               ; d44c0013 00021a08
	s_and_b32 s20, s20, s19                                     ; 8b141314
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 vcc_lo, s20, vcc_lo                               ; 8b6a6a14
	v_dual_cndmask_b32 v18, 0, v14 :: v_dual_lshlrev_b32 v19, 1, v1 ; ca621c80 12120281
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_dual_mov_b32 v17, 0 :: v_dual_add_nc_u32 v20, 1, v19      ; ca200080 11142681
	v_lshrrev_b32_e32 v20, 1, v20                               ; 32282881
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v21, v20, s15                                  ; d72d0015 00001f14
	v_lshrrev_b32_e32 v21, 1, v21                               ; 322a2a81
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_lshl_add_u32 v22, v21, 1, v21                             ; d6460016 04550315
	v_dual_cndmask_b32 v16, 0, v12 :: v_dual_add_nc_u32 v21, v5, v21 ; ca601880 10142b05
	v_sub_nc_u32_e32 v22, v20, v22                              ; 4c2c2d14
	v_cmp_gt_u32_e64 s21, s9, v21                               ; d44c0015 00022a09
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_dual_cndmask_b32 v15, 0, v13 :: v_dual_add_nc_u32 v22, v3, v22 ; ca601a80 0f162d03
	v_cmp_gt_u32_e32 vcc_lo, s8, v22                            ; 7c982c08
	s_and_b32 s21, s21, vcc_lo                                  ; 8b156a15
	v_cmp_gt_u32_e32 vcc_lo, 9, v20                             ; 7c982889
	s_and_b32 vcc_lo, s21, vcc_lo                               ; 8b6a6a15
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v25, 0, v21 :: v_dual_cndmask_b32 v24, 0, v22 ; ca522a80 19182c80
	v_cndmask_b32_e64 v26, 0, 1, vcc_lo                         ; d501001a 01a90280
	s_clause 0x1                                                ; bf850001
	image_load v[6:7], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008060f
	image_load v24, v[24:26], s[32:39] dmask:0x3 dim:SQ_RSRC_IMG_3D unorm d16 ; f0020388 00081818
	v_add_nc_u32_e32 v27, 64, v0                                ; 4a3600c0
	v_cndmask_b32_e32 v23, 0, v14, vcc_lo                       ; 022e1c80
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_min_u32_e32 v28, 0x7f, v27                                ; 263836ff 0000007f
	v_and_b32_e32 v29, 31, v28                                  ; 363a389f
	v_lshrrev_b32_e32 v28, 5, v28                               ; 32383885
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v30, s11, v29                              ; 4a3c3a0b
	v_min_u32_e32 v30, s1, v30                                  ; 263c3c01
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v31, v30, s7                                   ; d72d001f 00000f1e
	v_add_nc_u32_e32 v35, 1, v31                                ; 4a463e81
	v_mul_lo_u32 v32, v31, s16                                  ; d72c0020 0000211f
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_sub_nc_u32_e32 v30, v30, v32                              ; 4c3c411e
	v_subrev_nc_u32_e32 v33, s16, v30                           ; 4e423c10
	v_cmp_le_u32_e32 vcc_lo, s16, v30                           ; 7c963c10
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_dual_cndmask_b32 v30, v30, v33 :: v_dual_and_b32 v37, 0x7fffffff, v28 ; ca64431e 1e2438ff 7fffffff
	v_cndmask_b32_e32 v31, v31, v35, vcc_lo                     ; 023e471f
	v_mul_hi_u32 v38, v37, s15                                  ; d72d0026 00001f25
	v_cmp_le_u32_e64 s22, s16, v30                              ; d44b0016 00023c10
	v_subrev_nc_u32_e32 v34, s16, v30                           ; 4e443c10
	v_add_nc_u32_e32 v36, 1, v31                                ; 4a483e81
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_cndmask_b32_e64 v30, v30, v34, s22                        ; d501001e 005a451e
	v_cndmask_b32_e64 v31, v31, v36, s22                        ; d501001f 005a491f
	v_lshrrev_b32_e32 v38, 1, v38                               ; 324c4c81
	v_mul_lo_u32 v30, v30, s4                                   ; d72c001e 0000091e
	v_mul_lo_u32 v31, v31, s0                                   ; d72c001f 0000011f
	v_lshl_add_u32 v39, v38, 1, v38                             ; d6460027 04990326
	v_subrev_nc_u32_e32 v30, s6, v30                            ; 4e3c3c06
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v39, v37, v39                              ; 4c4e4f25
	v_subrev_nc_u32_e32 v31, s5, v31                            ; 4e3e3e05
	v_add_nc_u32_e32 v39, v30, v39                              ; 4a4e4f1e
	v_add_nc_u32_e32 v38, v31, v38                              ; 4a4c4d1f
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d2
	v_cmp_gt_u32_e32 vcc_lo, s8, v39                            ; 7c984e08
	v_cmp_gt_u32_e64 s23, s9, v38                               ; d44c0017 00024c09
	s_and_b32 s23, s23, vcc_lo                                  ; 8b176a17
	v_cmp_gt_u32_e32 vcc_lo, 9, v37                             ; 7c984a89
	s_and_b32 vcc_lo, s23, vcc_lo                               ; 8b6a6a17
	v_dual_cndmask_b32 v40, 0, v14 :: v_dual_lshlrev_b32 v41, 1, v28 ; ca621c80 28283881
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e32 v42, 1, v41                                ; 4a545281
	v_lshrrev_b32_e32 v42, 1, v42                               ; 32545481
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v43, v42, s15                                  ; d72d002b 00001f2a
	v_lshrrev_b32_e32 v43, 1, v43                               ; 32565681
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_lshl_add_u32 v44, v43, 1, v43                             ; d646002c 04ad032b
	v_dual_cndmask_b32 v16, 0, v38 :: v_dual_add_nc_u32 v43, v31, v43 ; ca604c80 102a571f
	v_sub_nc_u32_e32 v44, v42, v44                              ; 4c58592a
	v_cmp_gt_u32_e64 s28, s9, v43                               ; d44c001c 00025609
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_dual_cndmask_b32 v15, 0, v39 :: v_dual_add_nc_u32 v44, v30, v44 ; ca604e80 0f2c591e
	v_cmp_gt_u32_e32 vcc_lo, s8, v44                            ; 7c985808
	s_and_b32 s28, s28, vcc_lo                                  ; 8b1c6a1c
	v_cmp_gt_u32_e32 vcc_lo, 9, v42                             ; 7c985489
	s_and_b32 vcc_lo, s28, vcc_lo                               ; 8b6a6a1c
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v47, 0, v43 :: v_dual_cndmask_b32 v46, 0, v44 ; ca525680 2f2e5880
	v_cndmask_b32_e64 v48, 0, 1, vcc_lo                         ; d5010030 01a90280
	s_clause 0x1                                                ; bf850001
	image_load v[8:9], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008080f
	image_load v46, v[46:48], s[32:39] dmask:0x3 dim:SQ_RSRC_IMG_3D unorm d16 ; f0020388 00082e2e
	s_movk_i32 s29, 0xff                                        ; b01d00ff
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_cndmask_b32_e32 v45, 0, v14, vcc_lo                       ; 025a1c80
	v_min_u32_e32 v49, s29, v0                                  ; 2662001d
	v_min_u32_e32 v27, s29, v27                                 ; 2636361d
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_lshrrev_b32_e32 v50, 5, v49                               ; 32646285
	v_and_b32_e32 v51, 3, v49                                   ; 36666283
	v_bfe_u32 v49, v49, 2, 3                                    ; d6100031 020d0531
	v_lshrrev_b32_e32 v57, 5, v27                               ; 32723685
	v_and_b32_e32 v58, 3, v27                                   ; 36743683
	v_bfe_u32 v27, v27, 2, 3                                    ; d610001b 020d051b
	s_add_u32 s30, s18, -1                                      ; 801ec112
	v_lshl_add_u32 v50, v50, 2, v51                             ; d6460032 04cd0532
	v_lshl_add_u32 v52, v49, 1, s10                             ; d6460034 00290331
	v_lshl_add_u32 v57, v57, 2, v58                             ; d6460039 04e90539
	v_lshl_add_u32 v59, v27, 1, s10                             ; d646003b 0029031b
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_and_b32_e32 v55, 3, v50                                   ; 366e6483
	v_lshrrev_b32_e32 v53, 2, v50                               ; 326a6482
	v_min_u32_e32 v54, s30, v52                                 ; 266c681e
	v_add_nc_u32_e32 v52, 1, v52                                ; 4a686881
	v_lshrrev_b32_e32 v60, 2, v57                               ; 32787282
	v_and_b32_e32 v62, 3, v57                                   ; 367c7283
	v_min_u32_e32 v61, s30, v59                                 ; 267a761e
	v_add_nc_u32_e32 v59, 1, v59                                ; 4a767681
	v_mul_lo_u32 v53, v53, s18                                  ; d72c0035 00002535
	v_min_u32_e32 v52, s30, v52                                 ; 2668681e
	v_mul_lo_u32 v60, v60, s18                                  ; d72c003c 0000253c
	v_min_u32_e32 v59, s30, v59                                 ; 2676761e
	v_add_lshl_u32 v56, v53, v54, 2                             ; d6470038 020a6d35
	v_add_lshl_u32 v53, v53, v52, 2                             ; d6470035 020a6935
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870244
	v_add_lshl_u32 v63, v60, v61, 2                             ; d647003f 020a7b3c
	v_add_lshl_u32 v60, v60, v59, 2                             ; d647003c 020a773c
	v_add_lshl_u32 v56, v56, v55, 3                             ; d6470038 020e6f38
	v_add_lshl_u32 v53, v53, v55, 3                             ; d6470035 020e6f35
	v_add_lshl_u32 v63, v63, v62, 3                             ; d647003f 020e7d3f
	v_add_lshl_u32 v60, v60, v62, 3                             ; d647003c 020e7d3c
	s_clause 0x3                                                ; bf850003
	buffer_load_b64 v[32:33], v56, s[24:27], 0 offen            ; e0540000 80462038
	buffer_load_b64 v[34:35], v53, s[24:27], 0 offen            ; e0540000 80462235
	buffer_load_b64 v[36:37], v63, s[24:27], 0 offen            ; e0540000 8046243f
	buffer_load_b64 v[38:39], v60, s[24:27], 0 offen            ; e0540000 8046263c
	v_add_nc_u32_e32 v64, 0x80, v0                              ; 4a8000ff 00000080
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v64, s29, v64                                 ; 2680801d
	v_and_b32_e32 v66, 3, v64                                   ; 36848083
	v_lshrrev_b32_e32 v65, 5, v64                               ; 32828085
	v_bfe_u32 v64, v64, 2, 3                                    ; d6100040 020d0540
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v65, v65, 2, v66                             ; d6460041 05090541
	v_lshl_add_u32 v67, v64, 1, s10                             ; d6460043 00290340
	v_and_b32_e32 v70, 3, v65                                   ; 368c8283
	v_lshrrev_b32_e32 v68, 2, v65                               ; 32888282
	v_min_u32_e32 v69, s30, v67                                 ; 268a861e
	v_add_nc_u32_e32 v67, 1, v67                                ; 4a868681
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870123
	v_mul_lo_u32 v68, v68, s18                                  ; d72c0044 00002544
	v_min_u32_e32 v67, s30, v67                                 ; 2686861e
	v_add_lshl_u32 v71, v68, v69, 2                             ; d6470047 020a8b44
	v_add_lshl_u32 v68, v68, v67, 2                             ; d6470044 020a8744
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v71, v71, v70, 3                             ; d6470047 020e8d47
	v_add_lshl_u32 v68, v68, v70, 3                             ; d6470044 020e8d44
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[72:73], v71, s[24:27], 0 offen            ; e0540000 80464847
	buffer_load_b64 v[74:75], v68, s[24:27], 0 offen            ; e0540000 80464a44
	v_add_nc_u32_e32 v76, 0xc0, v0                              ; 4a9800ff 000000c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v76, s29, v76                                 ; 2698981d
	v_lshrrev_b32_e32 v77, 5, v76                               ; 329a9885
	v_and_b32_e32 v78, 3, v76                                   ; 369c9883
	v_bfe_u32 v76, v76, 2, 3                                    ; d610004c 020d054c
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v77, v77, 2, v78                             ; d646004d 0539054d
	v_lshl_add_u32 v79, v76, 1, s10                             ; d646004f 0029034c
	v_lshrrev_b32_e32 v80, 2, v77                               ; 32a09a82
	v_and_b32_e32 v82, 3, v77                                   ; 36a49a83
	v_min_u32_e32 v81, s30, v79                                 ; 26a29e1e
	v_add_nc_u32_e32 v79, 1, v79                                ; 4a9e9e81
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870124
	v_mul_lo_u32 v80, v80, s18                                  ; d72c0050 00002550
	v_min_u32_e32 v79, s30, v79                                 ; 269e9e1e
	v_add_lshl_u32 v83, v80, v81, 2                             ; d6470053 020aa350
	v_add_lshl_u32 v80, v80, v79, 2                             ; d6470050 020a9f50
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v83, v83, v82, 3                             ; d6470053 020ea553
	v_add_lshl_u32 v80, v80, v82, 3                             ; d6470050 020ea550
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[84:85], v83, s[24:27], 0 offen            ; e0540000 80465453
	buffer_load_b64 v[86:87], v80, s[24:27], 0 offen            ; e0540000 80465650
	v_add_nc_u32_e32 v88, 8, v19                                ; 4ab02688
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v89, 1, v88                               ; 32b2b081
	v_mul_hi_u32 v90, v89, s15                                  ; d72d005a 00001f59
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v90, 1, v90                               ; 32b4b481
	v_lshl_add_u32 v91, v90, 1, v90                             ; d646005b 0569035a
	v_add_nc_u32_e32 v90, v5, v90                               ; 4ab4b505
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v91, v89, v91                              ; 4cb6b759
	v_cmp_gt_u32_e64 s31, s9, v90                               ; d44c001f 0002b409
	v_add_nc_u32_e32 v91, v3, v91                               ; 4ab6b703
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v91                            ; 7c98b608
	s_and_b32 s31, s31, vcc_lo                                  ; 8b1f6a1f
	v_cmp_gt_u32_e32 vcc_lo, 9, v89                             ; 7c98b289
	s_and_b32 vcc_lo, s31, vcc_lo                               ; 8b6a6a1f
	v_dual_cndmask_b32 v16, 0, v90 :: v_dual_cndmask_b32 v15, 0, v91 ; ca52b480 100eb680
	image_load v[10:11], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080a0f
	v_add_nc_u32_e32 v93, 9, v19                                ; 4aba2689
	v_add_nc_u32_e32 v102, 8, v41                               ; 4acc5288
	v_cndmask_b32_e32 v92, 0, v14, vcc_lo                       ; 02b81c80
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_sub_nc_u32_e32 v88, v93, v88                              ; 4cb0b15d
	v_lshrrev_b32_e32 v93, 1, v93                               ; 32baba81
	v_lshrrev_b32_e32 v103, 1, v102                             ; 32cecc81
	v_lshlrev_b32_e32 v96, 2, v88                               ; 30c0b082
	v_mul_hi_u32 v94, v93, s15                                  ; d72d005e 00001f5d
	v_mul_hi_u32 v104, v103, s15                                ; d72d0068 00001f67
	v_add_nc_u32_e32 v97, 1, v96                                ; 4ac2c081
	v_add_nc_u32_e32 v98, 2, v96                                ; 4ac4c082
	v_cmp_gt_u32_e64 s41, 6, v96                                ; d44c0029 0002c086
	v_lshrrev_b32_e32 v94, 1, v94                               ; 32bcbc81
	v_lshrrev_b32_e32 v104, 1, v104                             ; 32d0d081
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_lshl_add_u32 v95, v94, 1, v94                             ; d646005f 0579035e
	v_add_nc_u32_e32 v94, v5, v94                               ; 4abcbd05
	v_cmp_gt_u32_e64 s42, 6, v97                                ; d44c002a 0002c286
	v_cmp_gt_u32_e64 s43, 6, v98                                ; d44c002b 0002c486
	v_lshl_add_u32 v105, v104, 1, v104                          ; d6460069 05a10368
	v_sub_nc_u32_e32 v95, v93, v95                              ; 4cbebf5d
	v_cmp_gt_u32_e64 s40, s9, v94                               ; d44c0028 0002bc09
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870123
	v_sub_nc_u32_e32 v105, v103, v105                           ; 4cd2d367
	v_add_nc_u32_e32 v95, v3, v95                               ; 4abebf03
	v_add_nc_u32_e32 v105, v30, v105                            ; 4ad2d31e
	v_cmp_gt_u32_e32 vcc_lo, s8, v95                            ; 7c98be08
	s_and_b32 s40, s40, vcc_lo                                  ; 8b286a28
	v_cmp_gt_u32_e32 vcc_lo, 9, v93                             ; 7c98ba89
	s_and_b32 vcc_lo, s40, vcc_lo                               ; 8b6a6a28
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v100, 0, v94 :: v_dual_add_nc_u32 v107, 9, v41 ; ca60bc80 646a5289
	v_dual_cndmask_b32 v101, 0, v88 :: v_dual_add_nc_u32 v104, v104, v31 ; ca60b080 65683f68
	v_dual_cndmask_b32 v99, 0, v95 :: v_dual_add_nc_u32 v96, 3, v96 ; ca60be80 6360c083
	s_and_b32 s41, vcc_lo, s41                                  ; 8b29296a
	s_and_b32 s42, vcc_lo, s42                                  ; 8b2a2a6a
	s_and_b32 s43, vcc_lo, s43                                  ; 8b2b2b6a
	v_sub_nc_u32_e32 v102, v107, v102                           ; 4ccccd6b
	v_lshrrev_b32_e32 v107, 1, v107                             ; 32d6d681
	v_cmp_gt_u32_e64 s45, s9, v104                              ; d44c002d 0002d009
	v_cmp_gt_u32_e64 s44, 6, v96                                ; d44c002c 0002c086
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshlrev_b32_e32 v110, 2, v102                             ; 30dccc82
	v_mul_hi_u32 v108, v107, s15                                ; d72d006c 00001f6b
	s_and_b32 s44, vcc_lo, s44                                  ; 8b2c2c6a
	v_cmp_gt_u32_e32 vcc_lo, s8, v105                           ; 7c98d208
	v_add_nc_u32_e32 v112, 2, v110                              ; 4ae0dc82
	v_add_nc_u32_e32 v111, 1, v110                              ; 4adedc81
	v_cmp_gt_u32_e64 s47, 6, v110                               ; d44c002f 0002dc86
	v_add_nc_u32_e32 v116, 32, v50                              ; 4ae864a0
	v_add_nc_u32_e32 v125, 32, v77                              ; 4afa9aa0
	s_and_b32 s45, s45, vcc_lo                                  ; 8b2d6a2d
	v_cmp_gt_u32_e32 vcc_lo, 9, v103                            ; 7c98ce89
	v_lshrrev_b32_e32 v108, 1, v108                             ; 32d8d881
	v_lshrrev_b32_e32 v126, 2, v125                             ; 32fcfa82
	v_lshrrev_b32_e32 v117, 2, v116                             ; 32eae882
	s_and_b32 vcc_lo, s45, vcc_lo                               ; 8b6a6a2d
	v_and_b32_e32 v116, 3, v116                                 ; 36e8e883
	v_lshl_add_u32 v109, v108, 1, v108                          ; d646006d 05b1036c
	v_add_nc_u32_e32 v108, v31, v108                            ; 4ad8d91f
	v_add_nc_u32_e32 v122, 32, v65                              ; 4af482a0
	v_dual_cndmask_b32 v15, 0, v105 :: v_dual_add_nc_u32 v110, 3, v110 ; ca60d280 0f6edc83
	v_cmp_gt_u32_e64 s48, 6, v111                               ; d44c0030 0002de86
	v_dual_cndmask_b32 v16, 0, v104 :: v_dual_add_nc_u32 v119, 32, v57 ; ca60d080 107672a0
	v_cmp_gt_u32_e64 s49, 6, v112                               ; d44c0031 0002e086
	v_sub_nc_u32_e32 v109, v107, v109                           ; 4cdadb6b
	v_cmp_gt_u32_e64 s46, s9, v108                              ; d44c002e 0002d809
	v_lshrrev_b32_e32 v123, 2, v122                             ; 32f6f482
	v_cmp_gt_u32_e64 s50, 6, v110                               ; d44c0032 0002dc86
	v_mul_lo_u32 v117, v117, s18                                ; d72c0075 00002575
	v_lshrrev_b32_e32 v120, 2, v119                             ; 32f0ee82
	v_and_b32_e32 v119, 3, v119                                 ; 36eeee83
	v_dual_cndmask_b32 v106, 0, v14 :: v_dual_add_nc_u32 v109, v30, v109 ; ca601c80 6a6cdb1e
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870114
	v_add_lshl_u32 v118, v117, v54, 2                           ; d6470076 020a6d75
	v_cmp_gt_u32_e32 vcc_lo, s8, v109                           ; 7c98da08
	v_add_lshl_u32 v117, v117, v52, 2                           ; d6470075 020a6975
	v_add_lshl_u32 v118, v118, v116, 3                          ; d6470076 020ee976
	s_and_b32 s46, s46, vcc_lo                                  ; 8b2e6a2e
	v_cmp_gt_u32_e32 vcc_lo, 9, v107                            ; 7c98d689
	v_add_lshl_u32 v117, v117, v116, 3                          ; d6470075 020ee975
	v_mul_lo_u32 v120, v120, s18                                ; d72c0078 00002578
	s_and_b32 vcc_lo, s46, vcc_lo                               ; 8b6a6a2e
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v114, 0, v108 :: v_dual_and_b32 v125, 3, v125 ; ca64d880 727cfa83
	v_dual_cndmask_b32 v113, 0, v109 :: v_dual_and_b32 v122, 3, v122 ; ca64da80 717af483
	s_and_b32 s47, vcc_lo, s47                                  ; 8b2f2f6a
	s_and_b32 s48, vcc_lo, s48                                  ; 8b30306a
	s_and_b32 s49, vcc_lo, s49                                  ; 8b31316a
	s_and_b32 s50, vcc_lo, s50                                  ; 8b32326a
	v_dual_cndmask_b32 v115, 0, v102 :: v_dual_add_nc_u32 v128, 16, v19 ; ca60cc80 73802690
	v_add_nc_u32_e32 v19, 17, v19                               ; 4a262691
	v_mul_lo_u32 v123, v123, s18                                ; d72c007b 0000257b
	v_add_lshl_u32 v121, v120, v61, 2                           ; d6470079 020a7b78
	v_add_lshl_u32 v120, v120, v59, 2                           ; d6470078 020a7778
	v_mul_lo_u32 v126, v126, s18                                ; d72c007e 0000257e
	v_lshrrev_b32_e32 v129, 1, v128                             ; 33030081
	v_add_lshl_u32 v121, v121, v119, 3                          ; d6470079 020eef79
	v_add_lshl_u32 v120, v120, v119, 3                          ; d6470078 020eef78
	v_add_lshl_u32 v124, v123, v69, 2                           ; d647007c 020a8b7b
	v_add_lshl_u32 v123, v123, v67, 2                           ; d647007b 020a877b
	v_mul_hi_u32 v130, v129, s15                                ; d72d0082 00001f81
	v_add_lshl_u32 v127, v126, v81, 2                           ; d647007f 020aa37e
	v_add_lshl_u32 v126, v126, v79, 2                           ; d647007e 020a9f7e
	v_add_lshl_u32 v124, v124, v122, 3                          ; d647007c 020ef57c
	v_add_lshl_u32 v123, v123, v122, 3                          ; d647007b 020ef57b
	v_sub_nc_u32_e32 v128, v19, v128                            ; 4d010113
	v_add_lshl_u32 v127, v127, v125, 3                          ; d647007f 020efb7f
	v_add_lshl_u32 v126, v126, v125, 3                          ; d647007e 020efb7e
	v_lshrrev_b32_e32 v130, 1, v130                             ; 33050481
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_lshl_add_u32 v131, v130, 1, v130                          ; d6460083 06090382
	v_add_nc_u32_e32 v130, v5, v130                             ; 4b050505
	v_sub_nc_u32_e32 v131, v129, v131                           ; 4d070781
	v_lshrrev_b32_e32 v19, 1, v19                               ; 32262681
	v_cmp_gt_u32_e64 s51, s9, v130                              ; d44c0033 00030409
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_add_nc_u32_e32 v131, v3, v131                             ; 4b070703
	v_mul_hi_u32 v133, v19, s15                                 ; d72d0085 00001f13
	v_cmp_gt_u32_e32 vcc_lo, s8, v131                           ; 7c990608
	s_and_b32 s51, s51, vcc_lo                                  ; 8b336a33
	v_cmp_gt_u32_e32 vcc_lo, 9, v129                            ; 7c990289
	v_lshrrev_b32_e32 v133, 1, v133                             ; 330b0a81
	s_and_b32 vcc_lo, s51, vcc_lo                               ; 8b6a6a33
	v_lshl_add_u32 v134, v133, 1, v133                          ; d6460086 06150385
	v_add_nc_u32_e32 v5, v5, v133                               ; 4a0b0b05
	v_dual_cndmask_b32 v130, 0, v130 :: v_dual_add_nc_u32 v141, 16, v41 ; ca610480 828c5290
	v_dual_cndmask_b32 v132, 0, v14 :: v_dual_lshlrev_b32 v135, 2, v128 ; ca621c80 84870082
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_sub_nc_u32_e32 v134, v19, v134                            ; 4d0d0d13
	v_cmp_gt_u32_e64 s52, s9, v5                                ; d44c0034 00020a09
	v_lshrrev_b32_e32 v142, 1, v141                             ; 331d1a81
	v_add_nc_u32_e32 v136, 1, v135                              ; 4b110e81
	v_cmp_gt_u32_e64 s53, 6, v135                               ; d44c0035 00030e86
	v_add_nc_u32_e32 v137, 2, v135                              ; 4b130e82
	v_add_nc_u32_e32 v135, 3, v135                              ; 4b0f0e83
	v_add_nc_u32_e32 v3, v3, v134                               ; 4a070d03
	v_mul_hi_u32 v143, v142, s15                                ; d72d008f 00001f8e
	v_cmp_gt_u32_e64 s54, 6, v136                               ; d44c0036 00031086
	v_cmp_gt_u32_e64 s55, 6, v137                               ; d44c0037 00031286
	v_cmp_gt_u32_e64 s56, 6, v135                               ; d44c0038 00030e86
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870094
	v_lshrrev_b32_e32 v143, 1, v143                             ; 331f1e81
	v_lshl_add_u32 v144, v143, 1, v143                          ; d6460090 063d038f
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_sub_nc_u32_e32 v144, v142, v144                           ; 4d21218e
	v_dual_cndmask_b32 v131, 0, v131 :: v_dual_add_nc_u32 v144, v30, v144 ; ca610680 8391211e
	v_cmp_gt_u32_e32 vcc_lo, s8, v3                             ; 7c980608
	s_and_b32 s52, s52, vcc_lo                                  ; 8b346a34
	v_cmp_gt_u32_e32 vcc_lo, 9, v19                             ; 7c982689
	s_and_b32 vcc_lo, s52, vcc_lo                               ; 8b6a6a34
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v140, 0, v128 :: v_dual_add_nc_u32 v143, v31, v143 ; ca610080 8c8f1f1f
	s_and_b32 s53, vcc_lo, s53                                  ; 8b35356a
	v_dual_cndmask_b32 v138, 0, v3 :: v_dual_add_nc_u32 v41, 17, v41 ; ca600680 8a285291
	s_and_b32 s54, vcc_lo, s54                                  ; 8b36366a
	s_and_b32 s55, vcc_lo, s55                                  ; 8b37376a
	s_and_b32 s56, vcc_lo, s56                                  ; 8b38386a
	v_cmp_gt_u32_e64 s57, s9, v143                              ; d44c0039 00031e09
	v_sub_nc_u32_e32 v141, v41, v141                            ; 4d1b1b29
	v_lshrrev_b32_e32 v41, 1, v41                               ; 32525281
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v146, v41, s15                                 ; d72d0092 00001f29
	v_lshrrev_b32_e32 v146, 1, v146                             ; 33252481
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshl_add_u32 v147, v146, 1, v146                          ; d6460093 06490392
	v_sub_nc_u32_e32 v147, v41, v147                            ; 4d272729
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d1
	v_dual_cndmask_b32 v139, 0, v5 :: v_dual_add_nc_u32 v30, v30, v147 ; ca600a80 8b1f271e
	v_cmp_gt_u32_e32 vcc_lo, s8, v144                           ; 7c992008
	s_and_b32 s57, s57, vcc_lo                                  ; 8b396a39
	v_cmp_gt_u32_e32 vcc_lo, 9, v142                            ; 7c991c89
	s_and_b32 vcc_lo, s57, vcc_lo                               ; 8b6a6a39
	v_dual_cndmask_b32 v144, 0, v144 :: v_dual_add_nc_u32 v31, v31, v146 ; ca612080 901f251f
	v_dual_cndmask_b32 v145, 0, v14 :: v_dual_lshlrev_b32 v148, 2, v141 ; ca621c80 91951a82
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_4) ; bf870252
	v_cmp_gt_u32_e64 s9, s9, v31                                ; d44c0009 00023e09
	v_add_nc_u32_e32 v149, 1, v148                              ; 4b2b2881
	v_dual_cndmask_b32 v143, 0, v143 :: v_dual_add_nc_u32 v150, 2, v148 ; ca611e80 8f972882
	v_cmp_gt_u32_e32 vcc_lo, s8, v30                            ; 7c983c08
	v_cmp_gt_u32_e64 s58, 6, v148                               ; d44c003a 00032886
	v_cmp_gt_u32_e64 s59, 6, v149                               ; d44c003b 00032a86
	v_cmp_gt_u32_e64 s60, 6, v150                               ; d44c003c 00032c86
	s_and_b32 s9, s9, vcc_lo                                    ; 8b096a09
	v_cmp_gt_u32_e32 vcc_lo, 9, v41                             ; 7c985289
	s_and_b32 vcc_lo, s9, vcc_lo                                ; 8b6a6a09
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v152, 0, v31 :: v_dual_cndmask_b32 v153, 0, v141 ; ca523e80 98991a80
	v_dual_cndmask_b32 v151, 0, v30 :: v_dual_add_nc_u32 v148, 3, v148 ; ca603c80 97952883
	s_clause 0x6                                                ; bf850006
	image_load v[4:5], v[99:101], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080463
	image_load v[12:13], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080c0f
	image_load v[20:21], v[113:115], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081471
	image_load v[30:31], [v131, v130, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081e83 00001182
	image_load v[42:43], v[138:140], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082a8a
	image_load v[16:17], [v144, v143, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081090 0000118f
	image_load v[62:63], v[151:153], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00083e97
	v_mad_u32_u24 v49, 9, v50, v49                              ; d60b0031 04c66489
	v_add_nc_u32_e32 v50, 64, v50                               ; 4a6464c0
	s_and_b32 s58, vcc_lo, s58                                  ; 8b3a3a6a
	s_and_b32 s59, vcc_lo, s59                                  ; 8b3b3b6a
	s_and_b32 s60, vcc_lo, s60                                  ; 8b3c3c6a
	v_mad_u32_u24 v27, 9, v57, v27                              ; d60b001b 046e7289
	v_add_nc_u32_e32 v57, 64, v57                               ; 4a7272c0
	v_mad_u32_u24 v64, 9, v65, v64                              ; d60b0040 05028289
	v_cmp_gt_u32_e64 s61, 6, v148                               ; d44c003d 00032886
	v_add_nc_u32_e32 v65, 64, v65                               ; 4a8282c0
	v_mad_u32_u24 v76, 9, v77, v76                              ; d60b004c 05329a89
	v_add_nc_u32_e32 v77, 64, v77                               ; 4a9a9ac0
	v_lshrrev_b32_e32 v154, 2, v50                              ; 33346482
	v_and_b32_e32 v50, 3, v50                                   ; 36646483
	v_lshrrev_b32_e32 v155, 2, v57                              ; 33367282
	v_and_b32_e32 v57, 3, v57                                   ; 36727283
	s_and_b32 s61, vcc_lo, s61                                  ; 8b3d3d6a
	v_lshrrev_b32_e32 v156, 2, v65                              ; 33388282
	v_and_b32_e32 v65, 3, v65                                   ; 36828283
	v_lshrrev_b32_e32 v157, 2, v77                              ; 333a9a82
	v_and_b32_e32 v77, 3, v77                                   ; 369a9a83
	v_mul_lo_u32 v154, v154, s18                                ; d72c009a 0000259a
	v_mul_lo_u32 v155, v155, s18                                ; d72c009b 0000259b
	v_mul_lo_u32 v156, v156, s18                                ; d72c009c 0000259c
	v_mul_lo_u32 v157, v157, s18                                ; d72c009d 0000259d
	v_add_lshl_u32 v54, v154, v54, 2                            ; d6470036 020a6d9a
	v_add_lshl_u32 v154, v154, v52, 2                           ; d647009a 020a699a
	v_add_lshl_u32 v61, v155, v61, 2                            ; d647003d 020a7b9b
	v_add_lshl_u32 v155, v155, v59, 2                           ; d647009b 020a779b
	v_add_lshl_u32 v69, v156, v69, 2                            ; d6470045 020a8b9c
	v_add_lshl_u32 v156, v156, v67, 2                           ; d647009c 020a879c
	v_add_lshl_u32 v54, v54, v50, 3                             ; d6470036 020e6536
	v_add_lshl_u32 v154, v154, v50, 3                           ; d647009a 020e659a
	v_add_lshl_u32 v81, v157, v81, 2                            ; d6470051 020aa39d
	v_add_lshl_u32 v61, v61, v57, 3                             ; d647003d 020e733d
	v_add_lshl_u32 v157, v157, v79, 2                           ; d647009d 020a9f9d
	v_add_lshl_u32 v155, v155, v57, 3                           ; d647009b 020e739b
	v_add_lshl_u32 v69, v69, v65, 3                             ; d6470045 020e8345
	v_add_lshl_u32 v156, v156, v65, 3                           ; d647009c 020e839c
	v_add_lshl_u32 v81, v81, v77, 3                             ; d6470051 020e9b51
	v_add_lshl_u32 v157, v157, v77, 3                           ; d647009d 020e9b9d
	s_clause 0xf                                                ; bf85000f
	buffer_load_b64 v[56:57], v118, s[24:27], 0 offen           ; e0540000 80463876
	buffer_load_b64 v[58:59], v117, s[24:27], 0 offen           ; e0540000 80463a75
	buffer_load_b64 v[88:89], v121, s[24:27], 0 offen           ; e0540000 80465879
	buffer_load_b64 v[90:91], v120, s[24:27], 0 offen           ; e0540000 80465a78
	buffer_load_b64 v[96:97], v124, s[24:27], 0 offen           ; e0540000 8046607c
	buffer_load_b64 v[98:99], v123, s[24:27], 0 offen           ; e0540000 8046627b
	buffer_load_b64 v[100:101], v127, s[24:27], 0 offen         ; e0540000 8046647f
	buffer_load_b64 v[102:103], v126, s[24:27], 0 offen         ; e0540000 8046667e
	buffer_load_b64 v[52:53], v54, s[24:27], 0 offen            ; e0540000 80463436
	buffer_load_b64 v[54:55], v154, s[24:27], 0 offen           ; e0540000 8046369a
	buffer_load_b64 v[108:109], v61, s[24:27], 0 offen          ; e0540000 80466c3d
	buffer_load_b64 v[110:111], v155, s[24:27], 0 offen         ; e0540000 80466e9b
	buffer_load_b64 v[68:69], v69, s[24:27], 0 offen            ; e0540000 80464445
	buffer_load_b64 v[70:71], v156, s[24:27], 0 offen           ; e0540000 8046469c
	buffer_load_b64 v[80:81], v81, s[24:27], 0 offen            ; e0540000 80465051
	buffer_load_b64 v[82:83], v157, s[24:27], 0 offen           ; e0540000 8046529d
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v29, 5, v29, v28                              ; d60b001d 04723a85
	v_lshlrev_b32_e32 v49, 4, v49                               ; 30626284
	v_lshlrev_b32_e32 v64, 4, v64                               ; 30808084
	v_lshlrev_b32_e32 v27, 4, v27                               ; 30363684
	v_lshlrev_b32_e32 v76, 4, v76                               ; 30989884
	v_lshl_or_b32 v18, v18, 16, v18                             ; d6560012 04492112
	v_lshl_or_b32 v23, v23, 16, v23                             ; d6560017 045d2117
	v_lshl_or_b32 v40, v40, 16, v40                             ; d6560028 04a12128
	v_lshl_or_b32 v45, v45, 16, v45                             ; d656002d 04b5212d
	v_lshl_or_b32 v92, v92, 16, v92                             ; d656005c 0571215c
	v_cndmask_b32_e64 v158, 0, v14, s42                         ; d501009e 00aa1c80
	v_cndmask_b32_e64 v159, 0, v14, s41                         ; d501009f 00a61c80
	v_cndmask_b32_e64 v160, 0, v14, s44                         ; d50100a0 00b21c80
	v_cndmask_b32_e64 v161, 0, v14, s43                         ; d50100a1 00ae1c80
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_lshlrev_b32_e32 v29, 4, v29                               ; 303a3a84
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v112, v6, v18                                 ; 36e02506
	v_and_b32_e32 v113, v7, v18                                 ; 36e22507
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_dual_mov_b32 v115, 0 :: v_dual_and_b32 v114, v24, v23     ; ca240080 73722f18
	v_lshl_or_b32 v158, v158, 16, v159                          ; d656009e 067d219e
	v_lshl_or_b32 v160, v160, 16, v161                          ; d65600a0 068521a0
	ds_store_b128 v2, v[112:115]                                ; db7c0000 00007002
	v_lshl_or_b32 v106, v106, 16, v106                          ; d656006a 05a9216a
	v_cndmask_b32_e64 v162, 0, v14, s48                         ; d50100a2 00c21c80
	v_cndmask_b32_e64 v163, 0, v14, s47                         ; d50100a3 00be1c80
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v113, v9, v40                                 ; 36e25109
	v_and_b32_e32 v112, v8, v40                                 ; 36e05108
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_dual_mov_b32 v115, 0 :: v_dual_and_b32 v114, v46, v45     ; ca240080 73725b2e
	v_cndmask_b32_e64 v164, 0, v14, s50                         ; d50100a4 00ca1c80
	v_cndmask_b32_e64 v165, 0, v14, s49                         ; d50100a5 00c61c80
	v_mbcnt_lo_u32_b32 v166, -1, 0                              ; d71f00a6 000100c1
	s_bfe_u32 s62, s13, 0x40015                                 ; 933eff0d 00040015
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	v_lshl_or_b32 v162, v162, 16, v163                          ; d65600a2 068d21a2
	s_mul_i32 s63, s62, 0xa00                                   ; 963fff3e 00000a00
	v_lshl_or_b32 v164, v164, 16, v165                          ; d65600a4 069521a4
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_lshl_or_b32 v132, v132, 16, v132                          ; d6560084 06112184
	v_and_b32_e32 v167, 15, v166                                ; 374f4c8f
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870159
	s_lshr_b32 s64, s13, 3                                      ; 8540830d
	s_add_u32 s65, s13, 16                                      ; 8041900d
	v_lshlrev_b32_e32 v169, 1, v167                             ; 31534e81
	v_mad_u32_u24 v168, 0x50, v167, s63                         ; d60b00a8 00ff4eff 00000050
	s_lshr_b32 s66, s65, 3                                      ; 85428341
	v_lshl_add_u32 v170, s64, 4, v169                           ; d64600aa 06a50840
	v_lshl_add_u32 v169, s66, 4, v169                           ; d64600a9 06a50842
	ds_store_b128 v29, v[112:115]                               ; db7c0000 0000701d
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v49, v[32:35] offset:5120                     ; db7c1400 00002031
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v27, v[36:39] offset:5120                     ; db7c1400 0000241b
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v64, v[72:75] offset:5120                     ; db7c1400 00004840
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v76, v[84:87] offset:5120                     ; db7c1400 0000544c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[32:33], v168                                  ; d9d80000 200000a8
	ds_load_b64 v[34:35], v168 offset:8                         ; d9d80008 220000a8
	ds_load_b64 v[36:37], v168 offset:16                        ; d9d80010 240000a8
	ds_load_b64 v[38:39], v168 offset:24                        ; d9d80018 260000a8
	ds_load_b64 v[112:113], v168 offset:1280                    ; d9d80500 700000a8
	ds_load_b64 v[114:115], v168 offset:1288                    ; d9d80508 720000a8
	ds_load_b64 v[116:117], v168 offset:1296                    ; d9d80510 740000a8
	ds_load_b64 v[118:119], v168 offset:1304                    ; d9d80518 760000a8
	ds_load_u16_d16 v120, v170 offset:5120                      ; da981400 780000aa
	ds_load_u16_d16_hi v120, v170 offset:5264                   ; da9c1490 780000aa
	ds_load_u16_d16 v121, v170 offset:5408                      ; da981520 790000aa
	ds_load_u16_d16_hi v121, v170 offset:5552                   ; da9c15b0 790000aa
	ds_load_u16_d16 v122, v170 offset:5696                      ; da981640 7a0000aa
	ds_load_u16_d16_hi v122, v170 offset:5840                   ; da9c16d0 7a0000aa
	ds_load_u16_d16 v123, v170 offset:5984                      ; da981760 7b0000aa
	ds_load_u16_d16_hi v123, v170 offset:6128                   ; da9c17f0 7b0000aa
	ds_load_u16_d16 v124, v170 offset:6272                      ; da981880 7c0000aa
	ds_load_u16_d16_hi v124, v170 offset:6416                   ; da9c1910 7c0000aa
	ds_load_u16_d16 v125, v170 offset:6560                      ; da9819a0 7d0000aa
	ds_load_u16_d16_hi v125, v170 offset:6704                   ; da9c1a30 7d0000aa
	ds_load_u16_d16 v126, v170 offset:6848                      ; da981ac0 7e0000aa
	ds_load_u16_d16_hi v126, v170 offset:6992                   ; da9c1b50 7e0000aa
	ds_load_u16_d16 v127, v170 offset:7136                      ; da981be0 7f0000aa
	ds_load_u16_d16_hi v127, v170 offset:7280                   ; da9c1c70 7f0000aa
	ds_load_u16_d16 v136, v169 offset:5120                      ; da981400 880000a9
	ds_load_u16_d16_hi v136, v169 offset:5264                   ; da9c1490 880000a9
	ds_load_u16_d16 v137, v169 offset:5408                      ; da981520 890000a9
	ds_load_u16_d16_hi v137, v169 offset:5552                   ; da9c15b0 890000a9
	ds_load_u16_d16 v138, v169 offset:5696                      ; da981640 8a0000a9
	ds_load_u16_d16_hi v138, v169 offset:5840                   ; da9c16d0 8a0000a9
	ds_load_u16_d16 v139, v169 offset:5984                      ; da981760 8b0000a9
	ds_load_u16_d16_hi v139, v169 offset:6128                   ; da9c17f0 8b0000a9
	ds_load_u16_d16 v140, v169 offset:6272                      ; da981880 8c0000a9
	ds_load_u16_d16_hi v140, v169 offset:6416                   ; da9c1910 8c0000a9
	ds_load_u16_d16 v141, v169 offset:6560                      ; da9819a0 8d0000a9
	ds_load_u16_d16_hi v141, v169 offset:6704                   ; da9c1a30 8d0000a9
	ds_load_u16_d16 v142, v169 offset:6848                      ; da981ac0 8e0000a9
	ds_load_u16_d16_hi v142, v169 offset:6992                   ; da9c1b50 8e0000a9
	ds_load_u16_d16 v143, v169 offset:7136                      ; da981be0 8f0000a9
	ds_load_u16_d16_hi v143, v169 offset:7280                   ; da9c1c70 8f0000a9
	ds_load_b64 v[176:177], v168 offset:32                      ; d9d80020 b00000a8
	ds_load_b64 v[178:179], v168 offset:40                      ; d9d80028 b20000a8
	ds_load_b64 v[180:181], v168 offset:48                      ; d9d80030 b40000a8
	ds_load_b64 v[182:183], v168 offset:56                      ; d9d80038 b60000a8
	ds_load_b64 v[184:185], v168 offset:1312                    ; d9d80520 b80000a8
	ds_load_b64 v[186:187], v168 offset:1320                    ; d9d80528 ba0000a8
	ds_load_b64 v[188:189], v168 offset:1328                    ; d9d80530 bc0000a8
	ds_load_b64 v[190:191], v168 offset:1336                    ; d9d80538 be0000a8
	ds_load_u16_d16 v192, v170 offset:7424                      ; da981d00 c00000aa
	ds_load_u16_d16_hi v192, v170 offset:7568                   ; da9c1d90 c00000aa
	ds_load_u16_d16 v193, v170 offset:7712                      ; da981e20 c10000aa
	ds_load_u16_d16_hi v193, v170 offset:7856                   ; da9c1eb0 c10000aa
	ds_load_u16_d16 v194, v170 offset:8000                      ; da981f40 c20000aa
	ds_load_u16_d16_hi v194, v170 offset:8144                   ; da9c1fd0 c20000aa
	ds_load_u16_d16 v195, v170 offset:8288                      ; da982060 c30000aa
	ds_load_u16_d16_hi v195, v170 offset:8432                   ; da9c20f0 c30000aa
	ds_load_u16_d16 v196, v170 offset:8576                      ; da982180 c40000aa
	ds_load_u16_d16_hi v196, v170 offset:8720                   ; da9c2210 c40000aa
	ds_load_u16_d16 v197, v170 offset:8864                      ; da9822a0 c50000aa
	ds_load_u16_d16_hi v197, v170 offset:9008                   ; da9c2330 c50000aa
	ds_load_u16_d16 v198, v170 offset:9152                      ; da9823c0 c60000aa
	ds_load_u16_d16_hi v198, v170 offset:9296                   ; da9c2450 c60000aa
	ds_load_u16_d16 v199, v170 offset:9440                      ; da9824e0 c70000aa
	ds_load_u16_d16_hi v199, v170 offset:9584                   ; da9c2570 c70000aa
	ds_load_u16_d16 v200, v169 offset:7424                      ; da981d00 c80000a9
	ds_load_u16_d16_hi v200, v169 offset:7568                   ; da9c1d90 c80000a9
	ds_load_u16_d16 v201, v169 offset:7712                      ; da981e20 c90000a9
	ds_load_u16_d16_hi v201, v169 offset:7856                   ; da9c1eb0 c90000a9
	ds_load_u16_d16 v202, v169 offset:8000                      ; da981f40 ca0000a9
	ds_load_u16_d16_hi v202, v169 offset:8144                   ; da9c1fd0 ca0000a9
	ds_load_u16_d16 v203, v169 offset:8288                      ; da982060 cb0000a9
	ds_load_u16_d16_hi v203, v169 offset:8432                   ; da9c20f0 cb0000a9
	ds_load_u16_d16 v204, v169 offset:8576                      ; da982180 cc0000a9
	ds_load_u16_d16_hi v204, v169 offset:8720                   ; da9c2210 cc0000a9
	ds_load_u16_d16 v205, v169 offset:8864                      ; da9822a0 cd0000a9
	ds_load_u16_d16_hi v205, v169 offset:9008                   ; da9c2330 cd0000a9
	ds_load_u16_d16 v206, v169 offset:9152                      ; da9823c0 ce0000a9
	ds_load_u16_d16_hi v206, v169 offset:9296                   ; da9c2450 ce0000a9
	ds_load_u16_d16 v207, v169 offset:9440                      ; da9824e0 cf0000a9
	ds_load_u16_d16_hi v207, v169 offset:9584                   ; da9c2570 cf0000a9
	s_waitcnt vmcnt(23)                                         ; bf895ff7
	v_and_b32_e32 v44, v10, v92                                 ; 3658b90a
	v_and_b32_e32 v45, v11, v92                                 ; 365ab90b
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[208:215], v[32:39], v[120:127], 0 ; cc4040d0 1a02f120
	v_wmma_f32_16x16x16_f16 v[216:223], v[112:119], v[120:127], 0 ; cc4040d8 1a02f170
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[120:127], v[32:39], v[136:143], 0 ; cc404078 1a031120
	v_wmma_f32_16x16x16_f16 v[32:39], v[112:119], v[136:143], 0 ; cc404020 1a031170
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	v_and_b32_e32 v47, v5, v160                                 ; 365f4105
	v_and_b32_e32 v46, v4, v158                                 ; 365d3d04
	s_waitcnt vmcnt(21)                                         ; bf8957f7
	v_and_b32_e32 v5, v13, v106                                 ; 360ad50d
	v_and_b32_e32 v4, v12, v106                                 ; 3608d50c
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	v_and_b32_e32 v6, v20, v162                                 ; 360d4514
	v_and_b32_e32 v7, v21, v164                                 ; 360f4915
	ds_store_b128 v2, v[44:47] offset:2560                      ; db7c0a00 00002c02
	ds_store_b128 v29, v[4:7] offset:2560                       ; db7c0a00 0000041d
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v49, v[56:59] offset:9728                     ; db7c2600 00003831
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v27, v[88:91] offset:9728                     ; db7c2600 0000581b
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	ds_store_b128 v64, v[96:99] offset:9728                     ; db7c2600 00006040
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	ds_store_b128 v76, v[100:103] offset:9728                   ; db7c2600 0000644c
	s_waitcnt lgkmcnt(22)                                       ; bf89fd67
	v_wmma_f32_16x16x16_f16 v[208:215], v[176:183], v[192:199], v[208:215] ; cc4040d0 1f4381b0
	v_wmma_f32_16x16x16_f16 v[216:223], v[184:191], v[192:199], v[216:223] ; cc4040d8 1f6381b8
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[88:89], v168 offset:2560                      ; d9d80a00 580000a8
	ds_load_b64 v[90:91], v168 offset:2568                      ; d9d80a08 5a0000a8
	ds_load_b64 v[92:93], v168 offset:2576                      ; d9d80a10 5c0000a8
	ds_load_b64 v[94:95], v168 offset:2584                      ; d9d80a18 5e0000a8
	ds_load_b64 v[96:97], v168 offset:3840                      ; d9d80f00 600000a8
	ds_load_b64 v[98:99], v168 offset:3848                      ; d9d80f08 620000a8
	ds_load_b64 v[100:101], v168 offset:3856                    ; d9d80f10 640000a8
	ds_load_b64 v[102:103], v168 offset:3864                    ; d9d80f18 660000a8
	ds_load_u16_d16 v112, v170 offset:9728                      ; da982600 700000aa
	ds_load_u16_d16_hi v112, v170 offset:9872                   ; da9c2690 700000aa
	ds_load_u16_d16 v113, v170 offset:10016                     ; da982720 710000aa
	ds_load_u16_d16_hi v113, v170 offset:10160                  ; da9c27b0 710000aa
	ds_load_u16_d16 v114, v170 offset:10304                     ; da982840 720000aa
	ds_load_u16_d16_hi v114, v170 offset:10448                  ; da9c28d0 720000aa
	ds_load_u16_d16 v115, v170 offset:10592                     ; da982960 730000aa
	ds_load_u16_d16_hi v115, v170 offset:10736                  ; da9c29f0 730000aa
	ds_load_u16_d16 v116, v170 offset:10880                     ; da982a80 740000aa
	ds_load_u16_d16_hi v116, v170 offset:11024                  ; da9c2b10 740000aa
	ds_load_u16_d16 v117, v170 offset:11168                     ; da982ba0 750000aa
	ds_load_u16_d16_hi v117, v170 offset:11312                  ; da9c2c30 750000aa
	ds_load_u16_d16 v118, v170 offset:11456                     ; da982cc0 760000aa
	ds_load_u16_d16_hi v118, v170 offset:11600                  ; da9c2d50 760000aa
	ds_load_u16_d16 v119, v170 offset:11744                     ; da982de0 770000aa
	ds_load_u16_d16_hi v119, v170 offset:11888                  ; da9c2e70 770000aa
	ds_load_u16_d16 v136, v169 offset:9728                      ; da982600 880000a9
	ds_load_u16_d16_hi v136, v169 offset:9872                   ; da9c2690 880000a9
	ds_load_u16_d16 v137, v169 offset:10016                     ; da982720 890000a9
	ds_load_u16_d16_hi v137, v169 offset:10160                  ; da9c27b0 890000a9
	ds_load_u16_d16 v138, v169 offset:10304                     ; da982840 8a0000a9
	ds_load_u16_d16_hi v138, v169 offset:10448                  ; da9c28d0 8a0000a9
	ds_load_u16_d16 v139, v169 offset:10592                     ; da982960 8b0000a9
	ds_load_u16_d16_hi v139, v169 offset:10736                  ; da9c29f0 8b0000a9
	ds_load_u16_d16 v140, v169 offset:10880                     ; da982a80 8c0000a9
	ds_load_u16_d16_hi v140, v169 offset:11024                  ; da9c2b10 8c0000a9
	ds_load_u16_d16 v141, v169 offset:11168                     ; da982ba0 8d0000a9
	ds_load_u16_d16_hi v141, v169 offset:11312                  ; da9c2c30 8d0000a9
	ds_load_u16_d16 v142, v169 offset:11456                     ; da982cc0 8e0000a9
	ds_load_u16_d16_hi v142, v169 offset:11600                  ; da9c2d50 8e0000a9
	ds_load_u16_d16 v143, v169 offset:11744                     ; da982de0 8f0000a9
	ds_load_u16_d16_hi v143, v169 offset:11888                  ; da9c2e70 8f0000a9
	ds_load_b64 v[152:153], v168 offset:2592                    ; d9d80a20 980000a8
	ds_load_b64 v[154:155], v168 offset:2600                    ; d9d80a28 9a0000a8
	ds_load_b64 v[156:157], v168 offset:2608                    ; d9d80a30 9c0000a8
	ds_load_b64 v[158:159], v168 offset:2616                    ; d9d80a38 9e0000a8
	ds_load_b64 v[192:193], v168 offset:3872                    ; d9d80f20 c00000a8
	ds_load_b64 v[194:195], v168 offset:3880                    ; d9d80f28 c20000a8
	ds_load_b64 v[196:197], v168 offset:3888                    ; d9d80f30 c40000a8
	ds_load_b64 v[198:199], v168 offset:3896                    ; d9d80f38 c60000a8
	ds_load_u16_d16 v224, v170 offset:12032                     ; da982f00 e00000aa
	ds_load_u16_d16_hi v224, v170 offset:12176                  ; da9c2f90 e00000aa
	ds_load_u16_d16 v225, v170 offset:12320                     ; da983020 e10000aa
	ds_load_u16_d16_hi v225, v170 offset:12464                  ; da9c30b0 e10000aa
	ds_load_u16_d16 v226, v170 offset:12608                     ; da983140 e20000aa
	ds_load_u16_d16_hi v226, v170 offset:12752                  ; da9c31d0 e20000aa
	ds_load_u16_d16 v227, v170 offset:12896                     ; da983260 e30000aa
	ds_load_u16_d16_hi v227, v170 offset:13040                  ; da9c32f0 e30000aa
	ds_load_u16_d16 v228, v170 offset:13184                     ; da983380 e40000aa
	ds_load_u16_d16_hi v228, v170 offset:13328                  ; da9c3410 e40000aa
	ds_load_u16_d16 v229, v170 offset:13472                     ; da9834a0 e50000aa
	ds_load_u16_d16_hi v229, v170 offset:13616                  ; da9c3530 e50000aa
	ds_load_u16_d16 v230, v170 offset:13760                     ; da9835c0 e60000aa
	ds_load_u16_d16_hi v230, v170 offset:13904                  ; da9c3650 e60000aa
	ds_load_u16_d16 v231, v170 offset:14048                     ; da9836e0 e70000aa
	ds_load_u16_d16_hi v231, v170 offset:14192                  ; da9c3770 e70000aa
	ds_load_u16_d16 v232, v169 offset:12032                     ; da982f00 e80000a9
	ds_load_u16_d16_hi v232, v169 offset:12176                  ; da9c2f90 e80000a9
	ds_load_u16_d16 v233, v169 offset:12320                     ; da983020 e90000a9
	ds_load_u16_d16_hi v233, v169 offset:12464                  ; da9c30b0 e90000a9
	ds_load_u16_d16 v234, v169 offset:12608                     ; da983140 ea0000a9
	ds_load_u16_d16_hi v234, v169 offset:12752                  ; da9c31d0 ea0000a9
	ds_load_u16_d16 v235, v169 offset:12896                     ; da983260 eb0000a9
	ds_load_u16_d16_hi v235, v169 offset:13040                  ; da9c32f0 eb0000a9
	ds_load_u16_d16 v236, v169 offset:13184                     ; da983380 ec0000a9
	ds_load_u16_d16_hi v236, v169 offset:13328                  ; da9c3410 ec0000a9
	ds_load_u16_d16 v237, v169 offset:13472                     ; da9834a0 ed0000a9
	ds_load_u16_d16_hi v237, v169 offset:13616                  ; da9c3530 ed0000a9
	ds_load_u16_d16 v238, v169 offset:13760                     ; da9835c0 ee0000a9
	ds_load_u16_d16_hi v238, v169 offset:13904                  ; da9c3650 ee0000a9
	ds_load_u16_d16 v239, v169 offset:14048                     ; da9836e0 ef0000a9
	ds_load_u16_d16_hi v239, v169 offset:14192                  ; da9c3770 ef0000a9
	v_and_b32_e32 v4, v30, v132                                 ; 3609091e
	v_and_b32_e32 v5, v31, v132                                 ; 360b091f
	v_cndmask_b32_e64 v171, 0, v14, s54                         ; d50100ab 00da1c80
	v_cndmask_b32_e64 v172, 0, v14, s53                         ; d50100ac 00d61c80
	v_cndmask_b32_e64 v173, 0, v14, s56                         ; d50100ad 00e21c80
	v_cndmask_b32_e64 v174, 0, v14, s55                         ; d50100ae 00de1c80
	v_wmma_f32_16x16x16_f16 v[120:127], v[176:183], v[200:207], v[120:127] ; cc404078 1de391b0
	v_wmma_f32_16x16x16_f16 v[32:39], v[184:191], v[200:207], v[32:39] ; cc404020 1c8391b8
	v_lshl_or_b32 v145, v145, 16, v145                          ; d6560091 06452191
	v_cndmask_b32_e64 v175, 0, v14, s59                         ; d50100af 00ee1c80
	v_cndmask_b32_e64 v176, 0, v14, s58                         ; d50100b0 00ea1c80
	v_cndmask_b32_e64 v177, 0, v14, s61                         ; d50100b1 00f61c80
	v_cndmask_b32_e64 v14, 0, v14, s60                          ; d501000e 00f21c80
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[208:215], v[88:95], v[112:119], v[208:215] ; cc4040d0 1f42e158
	v_wmma_f32_16x16x16_f16 v[216:223], v[96:103], v[112:119], v[216:223] ; cc4040d8 1f62e160
	v_lshl_or_b32 v171, v171, 16, v172                          ; d65600ab 06b121ab
	v_lshl_or_b32 v173, v173, 16, v174                          ; d65600ad 06b921ad
	v_lshl_or_b32 v175, v175, 16, v176                          ; d65600af 06c121af
	v_lshl_or_b32 v177, v177, 16, v14                           ; d65600b1 043921b1
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_and_b32_e32 v6, v42, v171                                 ; 360d572a
	v_and_b32_e32 v7, v43, v173                                 ; 360f5b2b
	ds_store_b128 v2, v[4:7]                                    ; db7c0000 00000402
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[120:127], v[88:95], v[136:143], v[120:127] ; cc404078 1de31158
	v_and_b32_e32 v5, v17, v145                                 ; 360b2311
	v_and_b32_e32 v4, v16, v145                                 ; 36092310
	v_wmma_f32_16x16x16_f16 v[32:39], v[96:103], v[136:143], v[32:39] ; cc404020 1c831160
	v_and_b32_e32 v6, v62, v175                                 ; 360d5f3e
	v_and_b32_e32 v7, v63, v177                                 ; 360f633f
	ds_store_b128 v29, v[4:7]                                   ; db7c0000 0000041d
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v49, v[52:55] offset:5120                     ; db7c1400 00003431
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v27, v[108:111] offset:5120                   ; db7c1400 00006c1b
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v64, v[68:71] offset:5120                     ; db7c1400 00004440
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v76, v[80:83] offset:5120                     ; db7c1400 0000504c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v168                                    ; d9d80000 080000a8
	ds_load_b64 v[10:11], v168 offset:8                         ; d9d80008 0a0000a8
	ds_load_b64 v[12:13], v168 offset:16                        ; d9d80010 0c0000a8
	ds_load_b64 v[14:15], v168 offset:24                        ; d9d80018 0e0000a8
	ds_load_b64 v[16:17], v168 offset:1280                      ; d9d80500 100000a8
	ds_load_b64 v[18:19], v168 offset:1288                      ; d9d80508 120000a8
	ds_load_b64 v[20:21], v168 offset:1296                      ; d9d80510 140000a8
	ds_load_b64 v[22:23], v168 offset:1304                      ; d9d80518 160000a8
	ds_load_u16_d16 v24, v170 offset:5120                       ; da981400 180000aa
	ds_load_u16_d16_hi v24, v170 offset:5264                    ; da9c1490 180000aa
	ds_load_u16_d16 v25, v170 offset:5408                       ; da981520 190000aa
	ds_load_u16_d16_hi v25, v170 offset:5552                    ; da9c15b0 190000aa
	ds_load_u16_d16 v26, v170 offset:5696                       ; da981640 1a0000aa
	ds_load_u16_d16_hi v26, v170 offset:5840                    ; da9c16d0 1a0000aa
	ds_load_u16_d16 v27, v170 offset:5984                       ; da981760 1b0000aa
	ds_load_u16_d16_hi v27, v170 offset:6128                    ; da9c17f0 1b0000aa
	ds_load_u16_d16 v28, v170 offset:6272                       ; da981880 1c0000aa
	ds_load_u16_d16_hi v28, v170 offset:6416                    ; da9c1910 1c0000aa
	ds_load_u16_d16 v29, v170 offset:6560                       ; da9819a0 1d0000aa
	ds_load_u16_d16_hi v29, v170 offset:6704                    ; da9c1a30 1d0000aa
	ds_load_u16_d16 v30, v170 offset:6848                       ; da981ac0 1e0000aa
	ds_load_u16_d16_hi v30, v170 offset:6992                    ; da9c1b50 1e0000aa
	ds_load_u16_d16 v31, v170 offset:7136                       ; da981be0 1f0000aa
	ds_load_u16_d16_hi v31, v170 offset:7280                    ; da9c1c70 1f0000aa
	ds_load_u16_d16 v40, v169 offset:5120                       ; da981400 280000a9
	ds_load_u16_d16_hi v40, v169 offset:5264                    ; da9c1490 280000a9
	ds_load_u16_d16 v41, v169 offset:5408                       ; da981520 290000a9
	ds_load_u16_d16_hi v41, v169 offset:5552                    ; da9c15b0 290000a9
	ds_load_u16_d16 v42, v169 offset:5696                       ; da981640 2a0000a9
	ds_load_u16_d16_hi v42, v169 offset:5840                    ; da9c16d0 2a0000a9
	ds_load_u16_d16 v43, v169 offset:5984                       ; da981760 2b0000a9
	ds_load_u16_d16_hi v43, v169 offset:6128                    ; da9c17f0 2b0000a9
	ds_load_u16_d16 v44, v169 offset:6272                       ; da981880 2c0000a9
	ds_load_u16_d16_hi v44, v169 offset:6416                    ; da9c1910 2c0000a9
	ds_load_u16_d16 v45, v169 offset:6560                       ; da9819a0 2d0000a9
	ds_load_u16_d16_hi v45, v169 offset:6704                    ; da9c1a30 2d0000a9
	ds_load_u16_d16 v46, v169 offset:6848                       ; da981ac0 2e0000a9
	ds_load_u16_d16_hi v46, v169 offset:6992                    ; da9c1b50 2e0000a9
	ds_load_u16_d16 v47, v169 offset:7136                       ; da981be0 2f0000a9
	ds_load_u16_d16_hi v47, v169 offset:7280                    ; da9c1c70 2f0000a9
	ds_load_b64 v[48:49], v168 offset:32                        ; d9d80020 300000a8
	ds_load_b64 v[50:51], v168 offset:40                        ; d9d80028 320000a8
	ds_load_b64 v[52:53], v168 offset:48                        ; d9d80030 340000a8
	ds_load_b64 v[54:55], v168 offset:56                        ; d9d80038 360000a8
	ds_load_b64 v[56:57], v168 offset:1312                      ; d9d80520 380000a8
	ds_load_b64 v[58:59], v168 offset:1320                      ; d9d80528 3a0000a8
	ds_load_b64 v[60:61], v168 offset:1328                      ; d9d80530 3c0000a8
	ds_load_b64 v[62:63], v168 offset:1336                      ; d9d80538 3e0000a8
	ds_load_u16_d16 v64, v170 offset:7424                       ; da981d00 400000aa
	ds_load_u16_d16_hi v64, v170 offset:7568                    ; da9c1d90 400000aa
	ds_load_u16_d16 v65, v170 offset:7712                       ; da981e20 410000aa
	ds_load_u16_d16_hi v65, v170 offset:7856                    ; da9c1eb0 410000aa
	ds_load_u16_d16 v66, v170 offset:8000                       ; da981f40 420000aa
	ds_load_u16_d16_hi v66, v170 offset:8144                    ; da9c1fd0 420000aa
	ds_load_u16_d16 v67, v170 offset:8288                       ; da982060 430000aa
	ds_load_u16_d16_hi v67, v170 offset:8432                    ; da9c20f0 430000aa
	ds_load_u16_d16 v68, v170 offset:8576                       ; da982180 440000aa
	ds_load_u16_d16_hi v68, v170 offset:8720                    ; da9c2210 440000aa
	ds_load_u16_d16 v69, v170 offset:8864                       ; da9822a0 450000aa
	ds_load_u16_d16_hi v69, v170 offset:9008                    ; da9c2330 450000aa
	ds_load_u16_d16 v70, v170 offset:9152                       ; da9823c0 460000aa
	ds_load_u16_d16_hi v70, v170 offset:9296                    ; da9c2450 460000aa
	ds_load_u16_d16 v71, v170 offset:9440                       ; da9824e0 470000aa
	ds_load_u16_d16_hi v71, v170 offset:9584                    ; da9c2570 470000aa
	ds_load_u16_d16 v72, v169 offset:7424                       ; da981d00 480000a9
	ds_load_u16_d16_hi v72, v169 offset:7568                    ; da9c1d90 480000a9
	ds_load_u16_d16 v73, v169 offset:7712                       ; da981e20 490000a9
	ds_load_u16_d16_hi v73, v169 offset:7856                    ; da9c1eb0 490000a9
	ds_load_u16_d16 v74, v169 offset:8000                       ; da981f40 4a0000a9
	ds_load_u16_d16_hi v74, v169 offset:8144                    ; da9c1fd0 4a0000a9
	ds_load_u16_d16 v75, v169 offset:8288                       ; da982060 4b0000a9
	ds_load_u16_d16_hi v75, v169 offset:8432                    ; da9c20f0 4b0000a9
	ds_load_u16_d16 v76, v169 offset:8576                       ; da982180 4c0000a9
	ds_load_u16_d16_hi v76, v169 offset:8720                    ; da9c2210 4c0000a9
	ds_load_u16_d16 v77, v169 offset:8864                       ; da9822a0 4d0000a9
	ds_load_u16_d16_hi v77, v169 offset:9008                    ; da9c2330 4d0000a9
	ds_load_u16_d16 v78, v169 offset:9152                       ; da9823c0 4e0000a9
	ds_load_u16_d16_hi v78, v169 offset:9296                    ; da9c2450 4e0000a9
	ds_load_u16_d16 v79, v169 offset:9440                       ; da9824e0 4f0000a9
	ds_load_u16_d16_hi v79, v169 offset:9584                    ; da9c2570 4f0000a9
	v_wmma_f32_16x16x16_f16 v[208:215], v[152:159], v[224:231], v[208:215] ; cc4040d0 1f43c198
	v_wmma_f32_16x16x16_f16 v[216:223], v[192:199], v[224:231], v[216:223] ; cc4040d8 1f63c1c0
	v_wmma_f32_16x16x16_f16 v[120:127], v[152:159], v[232:239], v[120:127] ; cc404078 1de3d198
	v_wmma_f32_16x16x16_f16 v[32:39], v[192:199], v[232:239], v[32:39] ; cc404020 1c83d1c0
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[208:215], v[8:15], v[24:31], v[208:215] ; cc4040d0 1f423108
	v_wmma_f32_16x16x16_f16 v[216:223], v[16:23], v[24:31], v[216:223] ; cc4040d8 1f623110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_and_b32_e32 v166, -16, v166                               ; 374d4cd0
	v_lshlrev_b32_e32 v167, 2, v167                             ; 314f4e82
	s_lshl_b32 s62, s62, 10                                     ; 843e8a3e
	v_wmma_f32_16x16x16_f16 v[120:127], v[8:15], v[40:47], v[120:127] ; cc404078 1de25108
	v_wmma_f32_16x16x16_f16 v[32:39], v[16:23], v[40:47], v[32:39] ; cc404020 1c825110
	s_add_u32 s67, s62, s13                                     ; 80430d3e
	v_lshlrev_b32_e32 v179, 4, v166                             ; 31674c84
	v_wmma_f32_16x16x16_f16 v[208:215], v[48:55], v[64:71], v[208:215] ; cc4040d0 1f428130
	s_lshr_b32 s67, s67, 2                                      ; 85438243
	s_add_u32 s68, s62, s65                                     ; 8044413e
	v_wmma_f32_16x16x16_f16 v[216:223], v[56:63], v[64:71], v[216:223] ; cc4040d8 1f628138
	v_add_lshl_u32 v178, s67, v166, 4                           ; d64700b2 02134c43
	v_lshl_add_u32 v180, s67, 4, v179                           ; d64600b4 06cd0843
	s_lshr_b32 s68, s68, 2                                      ; 85448244
	s_addk_i32 s62, 0x400                                       ; b7be0400
	v_lshl_add_u32 v182, s68, 4, v179                           ; d64600b6 06cd0844
	v_add_lshl_u32 v181, s68, v166, 4                           ; d64700b5 02134c44
	s_add_u32 s13, s62, s13                                     ; 800d0d3e
	v_add_nc_u32_e32 v178, v178, v167                           ; 4b654fb2
	v_add_nc_u32_e32 v180, v180, v167                           ; 4b694fb4
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	v_add_nc_u32_e32 v182, v182, v167                           ; 4b6d4fb6
	v_add_nc_u32_e32 v181, v181, v167                           ; 4b6b4fb5
	v_add_lshl_u32 v183, s13, v166, 4                           ; d64700b7 02134c0d
	s_add_u32 s62, s62, s65                                     ; 803e413e
	v_wmma_f32_16x16x16_f16 v[120:127], v[48:55], v[72:79], v[120:127] ; cc404078 1de29130
	v_wmma_f32_16x16x16_f16 v[32:39], v[56:63], v[72:79], v[32:39] ; cc404020 1c829138
	v_lshl_add_u32 v184, s13, 4, v179                           ; d64600b8 06cd080d
	s_lshr_b32 s62, s62, 2                                      ; 853e823e
	v_add_nc_u32_e32 v183, v183, v167                           ; 4b6f4fb7
	v_lshl_add_u32 v179, s62, 4, v179                           ; d64600b3 06cd083e
	v_add_lshl_u32 v166, s62, v166, 4                           ; d64700a6 02134c3e
	v_add_nc_u32_e32 v184, v184, v167                           ; 4b714fb8
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_add_nc_u32_e32 v179, v179, v167                           ; 4b674fb3
	v_add_nc_u32_e32 v166, v166, v167                           ; 4b4d4fa6
	ds_store_2addr_stride64_b32 v178, v208, v209 offset1:2      ; d83c0200 00d1d0b2
	ds_store_2addr_stride64_b32 v180, v210, v211 offset0:4 offset1:6 ; d83c0604 00d3d2b4
	ds_store_2addr_stride64_b32 v180, v212, v213 offset0:8 offset1:10 ; d83c0a08 00d5d4b4
	ds_store_2addr_stride64_b32 v180, v214, v215 offset0:12 offset1:14 ; d83c0e0c 00d7d6b4
	ds_store_2addr_stride64_b32 v181, v120, v121 offset1:2      ; d83c0200 007978b5
	ds_store_2addr_stride64_b32 v182, v122, v123 offset0:4 offset1:6 ; d83c0604 007b7ab6
	ds_store_2addr_stride64_b32 v182, v124, v125 offset0:8 offset1:10 ; d83c0a08 007d7cb6
	ds_store_2addr_stride64_b32 v182, v126, v127 offset0:12 offset1:14 ; d83c0e0c 007f7eb6
	ds_store_2addr_stride64_b32 v183, v216, v217 offset1:2      ; d83c0200 00d9d8b7
	ds_store_2addr_stride64_b32 v184, v218, v219 offset0:4 offset1:6 ; d83c0604 00dbdab8
	ds_store_2addr_stride64_b32 v184, v220, v221 offset0:8 offset1:10 ; d83c0a08 00dddcb8
	ds_store_2addr_stride64_b32 v184, v222, v223 offset0:12 offset1:14 ; d83c0e0c 00dfdeb8
	ds_store_2addr_stride64_b32 v166, v32, v33 offset1:2        ; d83c0200 002120a6
	ds_store_2addr_stride64_b32 v179, v34, v35 offset0:4 offset1:6 ; d83c0604 002322b3
	ds_store_2addr_stride64_b32 v179, v36, v37 offset0:8 offset1:10 ; d83c0a08 002524b3
	ds_store_2addr_stride64_b32 v179, v38, v39 offset0:12 offset1:14 ; d83c0e0c 002726b3
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_mov_b32 s0, exec_lo                                       ; be80007e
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
