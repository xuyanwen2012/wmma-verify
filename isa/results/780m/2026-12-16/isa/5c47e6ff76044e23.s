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
	s_cbranch_scc0 BB16                                         ; bfa1054c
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
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_min_u32_e32 v3, s1, v3                                    ; 26060601
	v_lshrrev_b32_e32 v1, 5, v1                                 ; 32020285
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_mul_f32_e32 v4, 0x4f7ffffe, v4                            ; 100808ff 4f7ffffe
	v_lshlrev_b32_e32 v11, 1, v1                                ; 30160281
	v_and_b32_e32 v13, 0x7fffffff, v1                           ; 361a02ff 7fffffff
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_cvt_u32_f32_e32 v4, v4                                    ; 7e080f04
	v_readfirstlane_b32 s7, v4                                  ; 7e0e0504
	s_mul_i32 s12, s16, s7                                      ; 960c0710
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1) ; bf8704b9
	s_sub_i32 s12, 0, s12                                       ; 818c0c80
	v_lshrrev_b32_e32 v12, 2, v11                               ; 32181682
	s_mul_hi_u32 s12, s7, s12                                   ; 968c0c07
	s_add_u32 s7, s7, s12                                       ; 80070c07
	v_dual_mov_b32 v15, 0xffff :: v_dual_mov_b32 v18, 0         ; ca1000ff 0f120080 0000ffff
	v_mad_i32_i24 v14, v12, -2, v13                             ; d60a000e 0435850c
	v_mul_hi_u32 v5, v3, s7                                     ; d72d0005 00000f03
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_mul_lo_u32 v6, v5, s16                                    ; d72c0006 00002105
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	v_sub_nc_u32_e32 v3, v3, v6                                 ; 4c060d03
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b1
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_cndmask_b32_e32 v5, v5, v9, vcc_lo                        ; 020a1305
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v10, 1, v5 ; ca600f03 030a0a81
	v_cmp_gt_u32_e32 vcc_lo, 6, v13                             ; 7c981a86
	v_add_nc_u32_e32 v20, 1, v11                                ; 4a281681
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_lshrrev_b32_e32 v21, 2, v20                               ; 322a2882
	v_lshrrev_b32_e32 v20, 1, v20                               ; 32282881
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_2) ; bf870143
	v_mad_i32_i24 v22, v21, -2, v20                             ; d60a0016 04518515
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	v_lshl_add_u32 v12, v12, 1, v5                              ; d646000c 0415030c
	v_lshl_add_u32 v21, v21, 1, v5                              ; d6460015 04150315
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c3
	v_add_nc_u32_e32 v14, v3, v14                               ; 4a1c1d03
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e64 s19, s9, v12                               ; d44c0013 00021809
	v_cmp_gt_u32_e64 s20, s9, v21                               ; d44c0014 00022a09
	v_cmp_gt_u32_e64 s15, s8, v14                               ; d44c000f 00021c08
	s_and_b32 s19, s19, s15                                     ; 8b130f13
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 vcc_lo, s19, vcc_lo                               ; 8b6a6a13
	v_dual_cndmask_b32 v19, 0, v15 :: v_dual_cndmask_b32 v16, 0, v14 ; ca521e80 13101c80
	v_dual_cndmask_b32 v17, 0, v12 :: v_dual_add_nc_u32 v22, v3, v22 ; ca601880 11162d03
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v22                            ; 7c982c08
	s_and_b32 s20, s20, vcc_lo                                  ; 8b146a14
	v_cmp_gt_u32_e32 vcc_lo, 6, v20                             ; 7c982886
	s_and_b32 vcc_lo, s20, vcc_lo                               ; 8b6a6a14
	v_dual_cndmask_b32 v24, 0, v21 :: v_dual_cndmask_b32 v23, 0, v22 ; ca522a80 18162c80
	v_cndmask_b32_e64 v25, 0, 1, vcc_lo                         ; d5010019 01a90280
	s_clause 0x1                                                ; bf850001
	image_load v[6:7], v[16:18], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080610
	image_load v23, v[23:25], s[32:39] dmask:0x3 dim:SQ_RSRC_IMG_3D unorm d16 ; f0020388 00081717
	v_add_nc_u32_e32 v26, 64, v0                                ; 4a3400c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v27, 0x7f, v26                                ; 263634ff 0000007f
	v_and_b32_e32 v28, 31, v27                                  ; 3638369f
	v_lshrrev_b32_e32 v27, 5, v27                               ; 32363685
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_add_nc_u32_e32 v29, s11, v28                              ; 4a3a380b
	v_and_b32_e32 v38, 0x7fffffff, v27                          ; 364c36ff 7fffffff
	v_lshlrev_b32_e32 v36, 1, v27                               ; 30483681
	v_min_u32_e32 v29, s1, v29                                  ; 263a3a01
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870112
	v_lshrrev_b32_e32 v37, 2, v36                               ; 324a4882
	v_mul_hi_u32 v30, v29, s7                                   ; d72d001e 00000f1d
	v_mad_i32_i24 v39, v37, -2, v38                             ; d60a0027 04998525
	v_add_nc_u32_e32 v41, 1, v36                                ; 4a524881
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870151
	v_lshrrev_b32_e32 v42, 2, v41                               ; 32545282
	v_lshrrev_b32_e32 v41, 1, v41                               ; 32525281
	v_add_nc_u32_e32 v34, 1, v30                                ; 4a443c81
	v_mul_lo_u32 v31, v30, s16                                  ; d72c001f 0000211e
	v_mad_i32_i24 v43, v42, -2, v41                             ; d60a002b 04a5852a
	v_sub_nc_u32_e32 v29, v29, v31                              ; 4c3a3f1d
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_subrev_nc_u32_e32 v32, s16, v29                           ; 4e403a10
	v_cmp_le_u32_e64 s21, s16, v29                              ; d44b0015 00023a10
	v_cndmask_b32_e64 v30, v30, v34, s21                        ; d501001e 0056451e
	v_cndmask_b32_e64 v29, v29, v32, s21                        ; d501001d 0056411d
	v_cmp_gt_u32_e64 s29, 6, v38                                ; d44c001d 00024c86
	v_add_nc_u32_e32 v35, 1, v30                                ; 4a463c81
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_subrev_nc_u32_e32 v33, s16, v29                           ; 4e423a10
	v_cmp_le_u32_e64 s22, s16, v29                              ; d44b0016 00023a10
	v_cndmask_b32_e64 v30, v30, v35, s22                        ; d501001e 005a471e
	v_cndmask_b32_e64 v29, v29, v33, s22                        ; d501001d 005a431d
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c2
	v_mul_lo_u32 v30, v30, s0                                   ; d72c001e 0000011e
	v_mul_lo_u32 v29, v29, s4                                   ; d72c001d 0000091d
	v_subrev_nc_u32_e32 v30, s5, v30                            ; 4e3c3c05
	v_cmp_gt_u32_e64 s40, 6, v41                                ; d44c0028 00025286
	v_subrev_nc_u32_e32 v29, s6, v29                            ; 4e3a3a06
	v_lshl_add_u32 v37, v37, 1, v30                             ; d6460025 04790325
	v_lshl_add_u32 v42, v42, 1, v30                             ; d646002a 0479032a
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870243
	v_add_nc_u32_e32 v43, v29, v43                              ; 4a56571d
	v_add_nc_u32_e32 v39, v29, v39                              ; 4a4e4f1d
	v_cmp_gt_u32_e64 s28, s9, v37                               ; d44c001c 00024a09
	v_cmp_gt_u32_e64 s31, s9, v42                               ; d44c001f 00025409
	v_cmp_gt_u32_e64 s30, s8, v43                               ; d44c001e 00025608
	v_cmp_gt_u32_e64 s23, s8, v39                               ; d44c0017 00024e08
	s_and_b32 s28, s28, s23                                     ; 8b1c171c
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d9
	s_and_b32 s28, s28, s29                                     ; 8b1c1d1c
	s_and_b32 s31, s31, s30                                     ; 8b1f1e1f
	v_cndmask_b32_e64 v16, 0, v39, s28                          ; d5010010 00724e80
	v_cndmask_b32_e64 v17, 0, v37, s28                          ; d5010011 00724a80
	s_and_b32 s31, s31, s40                                     ; 8b1f281f
	v_cndmask_b32_e64 v45, 0, v42, s31                          ; d501002d 007e5480
	v_cndmask_b32_e64 v44, 0, v43, s31                          ; d501002c 007e5680
	v_cndmask_b32_e64 v46, 0, 1, s31                            ; d501002e 007d0280
	s_clause 0x1                                                ; bf850001
	image_load v[8:9], v[16:18], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080810
	image_load v44, v[44:46], s[32:39] dmask:0x3 dim:SQ_RSRC_IMG_3D unorm d16 ; f0020388 00082c2c
	s_movk_i32 s41, 0xff                                        ; b02900ff
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_cndmask_b32_e64 v40, 0, v15, s28                          ; d5010028 00721e80
	v_min_u32_e32 v47, s41, v0                                  ; 265e0029
	v_min_u32_e32 v26, s41, v26                                 ; 26343429
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_lshrrev_b32_e32 v48, 5, v47                               ; 32605e85
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_and_b32_e32 v49, 3, v47                                   ; 36625e83
	v_bfe_u32 v47, v47, 2, 3                                    ; d610002f 020d052f
	v_lshrrev_b32_e32 v55, 5, v26                               ; 326e3485
	v_and_b32_e32 v56, 3, v26                                   ; 36703483
	v_bfe_u32 v26, v26, 2, 3                                    ; d610001a 020d051a
	s_add_u32 s42, s18, -1                                      ; 802ac112
	v_lshl_add_u32 v48, v48, 2, v49                             ; d6460030 04c50530
	v_lshl_add_u32 v50, v47, 1, s10                             ; d6460032 0029032f
	v_lshl_add_u32 v55, v55, 2, v56                             ; d6460037 04e10537
	v_lshl_add_u32 v57, v26, 1, s10                             ; d6460039 0029031a
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshrrev_b32_e32 v51, 2, v48                               ; 32666082
	v_and_b32_e32 v53, 3, v48                                   ; 366a6083
	v_min_u32_e32 v52, s42, v50                                 ; 2668642a
	v_add_nc_u32_e32 v50, 1, v50                                ; 4a646481
	v_lshrrev_b32_e32 v58, 2, v55                               ; 32746e82
	v_and_b32_e32 v60, 3, v55                                   ; 36786e83
	v_min_u32_e32 v59, s42, v57                                 ; 2676722a
	v_add_nc_u32_e32 v57, 1, v57                                ; 4a727281
	v_mul_lo_u32 v51, v51, s18                                  ; d72c0033 00002533
	v_min_u32_e32 v50, s42, v50                                 ; 2664642a
	v_mul_lo_u32 v58, v58, s18                                  ; d72c003a 0000253a
	v_min_u32_e32 v57, s42, v57                                 ; 2672722a
	v_add_lshl_u32 v54, v51, v52, 2                             ; d6470036 020a6933
	v_add_lshl_u32 v51, v51, v50, 2                             ; d6470033 020a6533
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870244
	v_add_lshl_u32 v61, v58, v59, 2                             ; d647003d 020a773a
	v_add_lshl_u32 v58, v58, v57, 2                             ; d647003a 020a733a
	v_add_lshl_u32 v54, v54, v53, 3                             ; d6470036 020e6b36
	v_add_lshl_u32 v51, v51, v53, 3                             ; d6470033 020e6b33
	v_add_lshl_u32 v61, v61, v60, 3                             ; d647003d 020e793d
	v_add_lshl_u32 v58, v58, v60, 3                             ; d647003a 020e793a
	s_clause 0x3                                                ; bf850003
	buffer_load_b64 v[32:33], v54, s[24:27], 0 offen            ; e0540000 80462036
	buffer_load_b64 v[34:35], v51, s[24:27], 0 offen            ; e0540000 80462233
	buffer_load_b64 v[60:61], v61, s[24:27], 0 offen            ; e0540000 80463c3d
	buffer_load_b64 v[62:63], v58, s[24:27], 0 offen            ; e0540000 80463e3a
	v_add_nc_u32_e32 v64, 0x80, v0                              ; 4a8000ff 00000080
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v64, s41, v64                                 ; 26808029
	v_and_b32_e32 v66, 3, v64                                   ; 36848083
	v_lshrrev_b32_e32 v65, 5, v64                               ; 32828085
	v_bfe_u32 v64, v64, 2, 3                                    ; d6100040 020d0540
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v65, v65, 2, v66                             ; d6460041 05090541
	v_lshl_add_u32 v67, v64, 1, s10                             ; d6460043 00290340
	v_and_b32_e32 v70, 3, v65                                   ; 368c8283
	v_lshrrev_b32_e32 v68, 2, v65                               ; 32888282
	v_min_u32_e32 v69, s42, v67                                 ; 268a862a
	v_add_nc_u32_e32 v67, 1, v67                                ; 4a868681
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870123
	v_mul_lo_u32 v68, v68, s18                                  ; d72c0044 00002544
	v_min_u32_e32 v67, s42, v67                                 ; 2686862a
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
	v_min_u32_e32 v76, s41, v76                                 ; 26989829
	v_lshrrev_b32_e32 v77, 5, v76                               ; 329a9885
	v_and_b32_e32 v78, 3, v76                                   ; 369c9883
	v_bfe_u32 v76, v76, 2, 3                                    ; d610004c 020d054c
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v77, v77, 2, v78                             ; d646004d 0539054d
	v_lshl_add_u32 v79, v76, 1, s10                             ; d646004f 0029034c
	v_and_b32_e32 v82, 3, v77                                   ; 36a49a83
	v_lshrrev_b32_e32 v80, 2, v77                               ; 32a09a82
	v_min_u32_e32 v81, s42, v79                                 ; 26a29e2a
	v_add_nc_u32_e32 v79, 1, v79                                ; 4a9e9e81
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870123
	v_mul_lo_u32 v80, v80, s18                                  ; d72c0050 00002550
	v_min_u32_e32 v79, s42, v79                                 ; 269e9e2a
	v_add_lshl_u32 v83, v80, v81, 2                             ; d6470053 020aa350
	v_add_lshl_u32 v80, v80, v79, 2                             ; d6470050 020a9f50
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v83, v83, v82, 3                             ; d6470053 020ea553
	v_add_lshl_u32 v80, v80, v82, 3                             ; d6470050 020ea550
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[84:85], v83, s[24:27], 0 offen            ; e0540000 80465453
	buffer_load_b64 v[86:87], v80, s[24:27], 0 offen            ; e0540000 80465650
	v_add_nc_u32_e32 v88, 8, v11                                ; 4ab01688
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_lshrrev_b32_e32 v89, 2, v88                               ; 32b2b082
	v_lshrrev_b32_e32 v90, 1, v88                               ; 32b4b081
	v_mad_i32_i24 v91, v89, -2, v90                             ; d60a005b 05698559
	v_lshl_add_u32 v89, v89, 1, v5                              ; d6460059 04150359
	v_cmp_gt_u32_e64 s45, 6, v90                                ; d44c002d 0002b486
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870123
	v_add_nc_u32_e32 v91, v3, v91                               ; 4ab6b703
	v_cmp_gt_u32_e64 s44, s9, v89                               ; d44c002c 0002b209
	v_cmp_gt_u32_e64 s43, s8, v91                               ; d44c002b 0002b608
	s_and_b32 s44, s44, s43                                     ; 8b2c2b2c
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s44, s44, s45                                     ; 8b2c2d2c
	v_cndmask_b32_e64 v17, 0, v89, s44                          ; d5010011 00b2b280
	v_cndmask_b32_e64 v16, 0, v91, s44                          ; d5010010 00b2b680
	image_load v[12:13], v[16:18], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080c10
	v_add_nc_u32_e32 v11, 9, v11                                ; 4a161689
	v_add_nc_u32_e32 v101, 8, v36                               ; 4aca4888
	v_add_nc_u32_e32 v36, 9, v36                                ; 4a484889
	v_cndmask_b32_e64 v92, 0, v15, s44                          ; d501005c 00b21e80
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshrrev_b32_e32 v93, 2, v11                               ; 32ba1682
	v_sub_nc_u32_e32 v88, v11, v88                              ; 4cb0b10b
	v_lshrrev_b32_e32 v11, 1, v11                               ; 32161681
	v_lshrrev_b32_e32 v102, 2, v101                             ; 32ccca82
	v_lshrrev_b32_e32 v103, 1, v101                             ; 32ceca81
	v_sub_nc_u32_e32 v101, v36, v101                            ; 4ccacb24
	v_lshrrev_b32_e32 v106, 2, v36                              ; 32d44882
	v_lshlrev_b32_e32 v95, 2, v88                               ; 30beb082
	v_lshrrev_b32_e32 v36, 1, v36                               ; 32484881
	v_cmp_gt_u32_e64 s48, 6, v11                                ; d44c0030 00021686
	v_mad_i32_i24 v94, v93, -2, v11                             ; d60a005e 042d855d
	v_lshl_add_u32 v93, v93, 1, v5                              ; d646005d 0415035d
	v_mad_i32_i24 v104, v102, -2, v103                          ; d60a0068 059d8566
	v_lshlrev_b32_e32 v108, 2, v101                             ; 30d8ca82
	v_cmp_gt_u32_e64 s49, 5, v95                                ; d44c0031 0002be85
	v_add_nc_u32_e32 v96, 1, v95                                ; 4ac0be81
	v_add_nc_u32_e32 v97, 2, v95                                ; 4ac2be82
	v_add_nc_u32_e32 v95, 3, v95                                ; 4abebe83
	v_mad_i32_i24 v107, v106, -2, v36                           ; d60a006b 0491856a
	v_add_nc_u32_e32 v3, v3, v94                                ; 4a06bd03
	v_cmp_gt_u32_e64 s47, s9, v93                               ; d44c002f 0002ba09
	v_add_nc_u32_e32 v104, v29, v104                            ; 4ad0d11d
	v_add_nc_u32_e32 v109, 1, v108                              ; 4adad881
	v_add_nc_u32_e32 v110, 2, v108                              ; 4adcd882
	v_cmp_gt_u32_e64 s50, 5, v96                                ; d44c0032 0002c085
	v_cmp_gt_u32_e64 s51, 5, v97                                ; d44c0033 0002c285
	v_cmp_gt_u32_e64 s57, 5, v108                               ; d44c0039 0002d885
	v_cmp_gt_u32_e64 s52, 5, v95                                ; d44c0034 0002be85
	v_add_nc_u32_e32 v29, v29, v107                             ; 4a3ad71d
	v_add_nc_u32_e32 v108, 3, v108                              ; 4ad8d883
	v_lshl_add_u32 v102, v102, 1, v30                           ; d6460066 04790366
	v_cmp_gt_u32_e64 s46, s8, v3                                ; d44c002e 00020608
	v_cmp_gt_u32_e64 s53, s8, v104                              ; d44c0035 0002d008
	v_cmp_gt_u32_e64 s55, 6, v103                               ; d44c0037 0002ce86
	v_lshl_add_u32 v106, v106, 1, v30                           ; d646006a 0479036a
	v_cmp_gt_u32_e64 s8, s8, v29                                ; d44c0008 00023a08
	v_cmp_gt_u32_e64 s54, s9, v102                              ; d44c0036 0002cc09
	s_and_b32 s47, s47, s46                                     ; 8b2f2e2f
	v_cmp_gt_u32_e64 s56, 6, v36                                ; d44c0038 00024886
	s_and_b32 s47, s47, s48                                     ; 8b2f302f
	v_cmp_gt_u32_e64 s9, s9, v106                               ; d44c0009 0002d409
	v_cmp_gt_u32_e64 s58, 5, v109                               ; d44c003a 0002da85
	v_cndmask_b32_e64 v100, 0, v88, s47                         ; d5010064 00beb080
	v_cndmask_b32_e64 v99, 0, v93, s47                          ; d5010063 00beba80
	s_and_b32 s49, s47, s49                                     ; 8b31312f
	s_and_b32 s50, s47, s50                                     ; 8b32322f
	s_and_b32 s51, s47, s51                                     ; 8b33332f
	s_and_b32 s52, s47, s52                                     ; 8b34342f
	s_and_b32 s54, s54, s53                                     ; 8b363536
	v_cndmask_b32_e64 v98, 0, v3, s47                           ; d5010062 00be0680
	v_cmp_gt_u32_e64 s59, 5, v110                               ; d44c003b 0002dc85
	v_cmp_gt_u32_e64 s60, 5, v108                               ; d44c003c 0002d885
	s_and_b32 s54, s54, s55                                     ; 8b363736
	s_and_b32 s9, s9, s8                                        ; 8b090809
	v_cndmask_b32_e64 v17, 0, v102, s54                         ; d5010011 00dacc80
	v_cndmask_b32_e64 v16, 0, v104, s54                         ; d5010010 00dad080
	s_and_b32 s9, s9, s56                                       ; 8b093809
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v112, 0, v106, s9                         ; d5010070 0026d480
	v_cndmask_b32_e64 v113, 0, v101, s9                         ; d5010071 0026ca80
	v_cndmask_b32_e64 v111, 0, v29, s9                          ; d501006f 00263a80
	s_clause 0x2                                                ; bf850002
	image_load v[4:5], v[98:100], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080462
	image_load v[10:11], v[16:18], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080a10
	image_load v[16:17], v[111:113], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008106f
	v_mad_u32_u24 v47, 9, v48, v47                              ; d60b002f 04be6089
	v_add_nc_u32_e32 v48, 32, v48                               ; 4a6060a0
	v_cndmask_b32_e64 v105, 0, v15, s54                         ; d5010069 00da1e80
	v_mad_u32_u24 v26, 9, v55, v26                              ; d60b001a 046a6e89
	v_add_nc_u32_e32 v55, 32, v55                               ; 4a6e6ea0
	s_and_b32 s57, s9, s57                                      ; 8b393909
	s_and_b32 s58, s9, s58                                      ; 8b3a3a09
	s_and_b32 s59, s9, s59                                      ; 8b3b3b09
	s_and_b32 s60, s9, s60                                      ; 8b3c3c09
	v_mad_u32_u24 v64, 9, v65, v64                              ; d60b0040 05028289
	v_add_nc_u32_e32 v65, 32, v65                               ; 4a8282a0
	v_mad_u32_u24 v76, 9, v77, v76                              ; d60b004c 05329a89
	v_add_nc_u32_e32 v77, 32, v77                               ; 4a9a9aa0
	v_lshrrev_b32_e32 v114, 2, v48                              ; 32e46082
	v_and_b32_e32 v48, 3, v48                                   ; 36606083
	v_lshrrev_b32_e32 v115, 2, v55                              ; 32e66e82
	v_and_b32_e32 v55, 3, v55                                   ; 366e6e83
	v_lshrrev_b32_e32 v116, 2, v65                              ; 32e88282
	v_and_b32_e32 v65, 3, v65                                   ; 36828283
	v_lshrrev_b32_e32 v117, 2, v77                              ; 32ea9a82
	v_and_b32_e32 v77, 3, v77                                   ; 369a9a83
	v_mul_lo_u32 v114, v114, s18                                ; d72c0072 00002572
	v_mul_lo_u32 v115, v115, s18                                ; d72c0073 00002573
	v_mul_lo_u32 v116, v116, s18                                ; d72c0074 00002574
	v_mul_lo_u32 v117, v117, s18                                ; d72c0075 00002575
	v_add_lshl_u32 v52, v114, v52, 2                            ; d6470034 020a6972
	v_add_lshl_u32 v114, v114, v50, 2                           ; d6470072 020a6572
	v_add_lshl_u32 v59, v115, v59, 2                            ; d647003b 020a7773
	v_add_lshl_u32 v115, v115, v57, 2                           ; d6470073 020a7373
	v_add_lshl_u32 v69, v116, v69, 2                            ; d6470045 020a8b74
	v_add_lshl_u32 v116, v116, v67, 2                           ; d6470074 020a8774
	v_add_lshl_u32 v52, v52, v48, 3                             ; d6470034 020e6134
	v_add_lshl_u32 v114, v114, v48, 3                           ; d6470072 020e6172
	v_add_lshl_u32 v59, v59, v55, 3                             ; d647003b 020e6f3b
	v_add_lshl_u32 v81, v117, v81, 2                            ; d6470051 020aa375
	v_add_lshl_u32 v117, v117, v79, 2                           ; d6470075 020a9f75
	v_add_lshl_u32 v115, v115, v55, 3                           ; d6470073 020e6f73
	v_add_lshl_u32 v69, v69, v65, 3                             ; d6470045 020e8345
	v_add_lshl_u32 v116, v116, v65, 3                           ; d6470074 020e8374
	v_add_lshl_u32 v81, v81, v77, 3                             ; d6470051 020e9b51
	v_add_lshl_u32 v117, v117, v77, 3                           ; d6470075 020e9b75
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[36:37], v52, s[24:27], 0 offen            ; e0540000 80462434
	buffer_load_b64 v[38:39], v114, s[24:27], 0 offen           ; e0540000 80462672
	buffer_load_b64 v[48:49], v59, s[24:27], 0 offen            ; e0540000 8046303b
	buffer_load_b64 v[50:51], v115, s[24:27], 0 offen           ; e0540000 80463273
	buffer_load_b64 v[52:53], v69, s[24:27], 0 offen            ; e0540000 80463445
	buffer_load_b64 v[54:55], v116, s[24:27], 0 offen           ; e0540000 80463674
	buffer_load_b64 v[56:57], v81, s[24:27], 0 offen            ; e0540000 80463851
	buffer_load_b64 v[58:59], v117, s[24:27], 0 offen           ; e0540000 80463a75
	v_cndmask_b32_e32 v118, 0, v15, vcc_lo                      ; 02ec1e80
	v_lshlrev_b32_e32 v47, 4, v47                               ; 305e5e84
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_lshl_or_b32 v19, v19, 16, v19                             ; d6560013 044d2113
	v_mad_u32_u24 v28, 5, v28, v27                              ; d60b001c 046e3885
	v_lshlrev_b32_e32 v26, 4, v26                               ; 30343484
	v_lshlrev_b32_e32 v64, 4, v64                               ; 30808084
	v_lshlrev_b32_e32 v76, 4, v76                               ; 30989884
	v_lshl_or_b32 v40, v40, 16, v40                             ; d6560028 04a12128
	v_cndmask_b32_e64 v119, 0, v15, s31                         ; d5010077 007e1e80
	v_lshl_or_b32 v92, v92, 16, v92                             ; d656005c 0571215c
	v_cndmask_b32_e64 v120, 0, v15, s50                         ; d5010078 00ca1e80
	v_cndmask_b32_e64 v121, 0, v15, s49                         ; d5010079 00c61e80
	v_cndmask_b32_e64 v122, 0, v15, s52                         ; d501007a 00d21e80
	v_cndmask_b32_e64 v123, 0, v15, s51                         ; d501007b 00ce1e80
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	v_dual_mov_b32 v71, 0 :: v_dual_and_b32 v70, v23, v118      ; ca240080 4746ed17
	v_lshl_or_b32 v105, v105, 16, v105                          ; d6560069 05a52169
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_and_b32_e32 v69, v7, v19                                  ; 368a2707
	v_and_b32_e32 v68, v6, v19                                  ; 36882706
	v_lshlrev_b32_e32 v28, 4, v28                               ; 30383884
	v_cndmask_b32_e64 v124, 0, v15, s58                         ; d501007c 00ea1e80
	v_cndmask_b32_e64 v125, 0, v15, s57                         ; d501007d 00e61e80
	s_waitcnt vmcnt(21)                                         ; bf8957f7
	v_and_b32_e32 v20, v8, v40                                  ; 36285108
	v_and_b32_e32 v21, v9, v40                                  ; 362a5109
	v_cndmask_b32_e64 v126, 0, v15, s60                         ; d501007e 00f21e80
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	v_dual_mov_b32 v23, 0 :: v_dual_and_b32 v22, v44, v119      ; ca240080 1716ef2c
	v_cndmask_b32_e64 v15, 0, v15, s59                          ; d501000f 00ee1e80
	v_lshl_or_b32 v120, v120, 16, v121                          ; d6560078 05e52178
	v_lshl_or_b32 v122, v122, 16, v123                          ; d656007a 05ed217a
	v_lshl_or_b32 v124, v124, 16, v125                          ; d656007c 05f5217c
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshl_or_b32 v126, v126, 16, v15                           ; d656007e 043d217e
	ds_store_b128 v2, v[68:71]                                  ; db7c0000 00004402
	ds_store_b128 v28, v[20:23]                                 ; db7c0000 0000141c
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v47, v[32:35] offset:5120                     ; db7c1400 0000202f
	v_mbcnt_lo_u32_b32 v127, -1, 0                              ; d71f007f 000100c1
	s_bfe_u32 s61, s13, 0x40015                                 ; 933dff0d 00040015
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	s_mul_i32 s62, s61, 0xa00                                   ; 963eff3d 00000a00
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_and_b32_e32 v128, 15, v127                                ; 3700fe8f
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s63, s13, 3                                      ; 853f830d
	s_add_u32 s64, s13, 16                                      ; 8040900d
	v_lshlrev_b32_e32 v130, 1, v128                             ; 31050081
	v_mad_u32_u24 v129, 0x50, v128, s62                         ; d60b0081 00fb00ff 00000050
	s_lshr_b32 s65, s64, 3                                      ; 85418340
	s_lshl_b32 s61, s61, 10                                     ; 843d8a3d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_add_u32 s66, s61, s13                                     ; 80420d3d
	v_lshl_add_u32 v131, s63, 4, v130                           ; d6460083 0609083f
	v_lshl_add_u32 v130, s65, 4, v130                           ; d6460082 06090841
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v26, v[60:63] offset:5120                     ; db7c1400 00003c1a
	v_and_b32_e32 v127, -16, v127                               ; 36fefed0
	v_lshlrev_b32_e32 v128, 2, v128                             ; 31010082
	s_lshr_b32 s66, s66, 2                                      ; 85428242
	s_add_u32 s67, s61, s64                                     ; 8043403d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s67, s67, 2                                      ; 85438243
	s_addk_i32 s61, 0x400                                       ; b7bd0400
	v_lshlrev_b32_e32 v133, 4, v127                             ; 310afe84
	v_add_lshl_u32 v132, s66, v127, 4                           ; d6470084 0212fe42
	v_add_lshl_u32 v135, s67, v127, 4                           ; d6470087 0212fe43
	s_add_u32 s13, s61, s13                                     ; 800d0d3d
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_lshl_add_u32 v136, s67, 4, v133                           ; d6460088 06150843
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	v_lshl_add_u32 v134, s66, 4, v133                           ; d6460086 06150842
	s_add_u32 s61, s61, s64                                     ; 803d403d
	v_add_nc_u32_e32 v132, v132, v128                           ; 4b090184
	v_add_nc_u32_e32 v135, v135, v128                           ; 4b0f0187
	v_add_lshl_u32 v137, s13, v127, 4                           ; d6470089 0212fe0d
	v_lshl_add_u32 v138, s13, 4, v133                           ; d646008a 0615080d
	v_add_nc_u32_e32 v136, v136, v128                           ; 4b110188
	s_lshr_b32 s61, s61, 2                                      ; 853d823d
	v_add_nc_u32_e32 v134, v134, v128                           ; 4b0d0186
	v_lshl_add_u32 v133, s61, 4, v133                           ; d6460085 0615083d
	v_add_nc_u32_e32 v137, v137, v128                           ; 4b130189
	v_add_lshl_u32 v127, s61, v127, 4                           ; d647007f 0212fe3d
	v_add_nc_u32_e32 v138, v138, v128                           ; 4b15018a
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3) ; bf870194
	v_add_nc_u32_e32 v133, v133, v128                           ; 4b0b0185
	v_add_nc_u32_e32 v127, v127, v128                           ; 4aff017f
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v64, v[72:75] offset:5120                     ; db7c1400 00004840
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v76, v[84:87] offset:5120                     ; db7c1400 0000544c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[80:81], v129                                  ; d9d80000 50000081
	ds_load_b64 v[82:83], v129 offset:8                         ; d9d80008 52000081
	ds_load_b64 v[84:85], v129 offset:16                        ; d9d80010 54000081
	ds_load_b64 v[86:87], v129 offset:24                        ; d9d80018 56000081
	ds_load_b64 v[96:97], v129 offset:1280                      ; d9d80500 60000081
	ds_load_b64 v[98:99], v129 offset:1288                      ; d9d80508 62000081
	ds_load_b64 v[100:101], v129 offset:1296                    ; d9d80510 64000081
	ds_load_b64 v[102:103], v129 offset:1304                    ; d9d80518 66000081
	ds_load_u16_d16 v112, v131 offset:5120                      ; da981400 70000083
	ds_load_u16_d16_hi v112, v131 offset:5264                   ; da9c1490 70000083
	ds_load_u16_d16 v113, v131 offset:5408                      ; da981520 71000083
	ds_load_u16_d16_hi v113, v131 offset:5552                   ; da9c15b0 71000083
	ds_load_u16_d16 v114, v131 offset:5696                      ; da981640 72000083
	ds_load_u16_d16_hi v114, v131 offset:5840                   ; da9c16d0 72000083
	ds_load_u16_d16 v115, v131 offset:5984                      ; da981760 73000083
	ds_load_u16_d16_hi v115, v131 offset:6128                   ; da9c17f0 73000083
	ds_load_u16_d16 v116, v131 offset:6272                      ; da981880 74000083
	ds_load_u16_d16_hi v116, v131 offset:6416                   ; da9c1910 74000083
	ds_load_u16_d16 v117, v131 offset:6560                      ; da9819a0 75000083
	ds_load_u16_d16_hi v117, v131 offset:6704                   ; da9c1a30 75000083
	ds_load_u16_d16 v118, v131 offset:6848                      ; da981ac0 76000083
	ds_load_u16_d16_hi v118, v131 offset:6992                   ; da9c1b50 76000083
	ds_load_u16_d16 v119, v131 offset:7136                      ; da981be0 77000083
	ds_load_u16_d16_hi v119, v131 offset:7280                   ; da9c1c70 77000083
	ds_load_u16_d16 v144, v130 offset:5120                      ; da981400 90000082
	ds_load_u16_d16_hi v144, v130 offset:5264                   ; da9c1490 90000082
	ds_load_u16_d16 v145, v130 offset:5408                      ; da981520 91000082
	ds_load_u16_d16_hi v145, v130 offset:5552                   ; da9c15b0 91000082
	ds_load_u16_d16 v146, v130 offset:5696                      ; da981640 92000082
	ds_load_u16_d16_hi v146, v130 offset:5840                   ; da9c16d0 92000082
	ds_load_u16_d16 v147, v130 offset:5984                      ; da981760 93000082
	ds_load_u16_d16_hi v147, v130 offset:6128                   ; da9c17f0 93000082
	ds_load_u16_d16 v148, v130 offset:6272                      ; da981880 94000082
	ds_load_u16_d16_hi v148, v130 offset:6416                   ; da9c1910 94000082
	ds_load_u16_d16 v149, v130 offset:6560                      ; da9819a0 95000082
	ds_load_u16_d16_hi v149, v130 offset:6704                   ; da9c1a30 95000082
	ds_load_u16_d16 v150, v130 offset:6848                      ; da981ac0 96000082
	ds_load_u16_d16_hi v150, v130 offset:6992                   ; da9c1b50 96000082
	ds_load_u16_d16 v151, v130 offset:7136                      ; da981be0 97000082
	ds_load_u16_d16_hi v151, v130 offset:7280                   ; da9c1c70 97000082
	ds_load_b64 v[152:153], v129 offset:32                      ; d9d80020 98000081
	ds_load_b64 v[154:155], v129 offset:40                      ; d9d80028 9a000081
	ds_load_b64 v[156:157], v129 offset:48                      ; d9d80030 9c000081
	ds_load_b64 v[158:159], v129 offset:56                      ; d9d80038 9e000081
	ds_load_b64 v[160:161], v129 offset:1312                    ; d9d80520 a0000081
	ds_load_b64 v[162:163], v129 offset:1320                    ; d9d80528 a2000081
	ds_load_b64 v[164:165], v129 offset:1328                    ; d9d80530 a4000081
	ds_load_b64 v[166:167], v129 offset:1336                    ; d9d80538 a6000081
	ds_load_u16_d16 v168, v131 offset:7424                      ; da981d00 a8000083
	ds_load_u16_d16_hi v168, v131 offset:7568                   ; da9c1d90 a8000083
	ds_load_u16_d16 v169, v131 offset:7712                      ; da981e20 a9000083
	ds_load_u16_d16_hi v169, v131 offset:7856                   ; da9c1eb0 a9000083
	ds_load_u16_d16 v170, v131 offset:8000                      ; da981f40 aa000083
	ds_load_u16_d16_hi v170, v131 offset:8144                   ; da9c1fd0 aa000083
	ds_load_u16_d16 v171, v131 offset:8288                      ; da982060 ab000083
	ds_load_u16_d16_hi v171, v131 offset:8432                   ; da9c20f0 ab000083
	ds_load_u16_d16 v172, v131 offset:8576                      ; da982180 ac000083
	ds_load_u16_d16_hi v172, v131 offset:8720                   ; da9c2210 ac000083
	ds_load_u16_d16 v173, v131 offset:8864                      ; da9822a0 ad000083
	ds_load_u16_d16_hi v173, v131 offset:9008                   ; da9c2330 ad000083
	ds_load_u16_d16 v174, v131 offset:9152                      ; da9823c0 ae000083
	ds_load_u16_d16_hi v174, v131 offset:9296                   ; da9c2450 ae000083
	ds_load_u16_d16 v175, v131 offset:9440                      ; da9824e0 af000083
	ds_load_u16_d16_hi v175, v131 offset:9584                   ; da9c2570 af000083
	ds_load_u16_d16 v176, v130 offset:7424                      ; da981d00 b0000082
	ds_load_u16_d16_hi v176, v130 offset:7568                   ; da9c1d90 b0000082
	ds_load_u16_d16 v177, v130 offset:7712                      ; da981e20 b1000082
	ds_load_u16_d16_hi v177, v130 offset:7856                   ; da9c1eb0 b1000082
	ds_load_u16_d16 v178, v130 offset:8000                      ; da981f40 b2000082
	ds_load_u16_d16_hi v178, v130 offset:8144                   ; da9c1fd0 b2000082
	ds_load_u16_d16 v179, v130 offset:8288                      ; da982060 b3000082
	ds_load_u16_d16_hi v179, v130 offset:8432                   ; da9c20f0 b3000082
	ds_load_u16_d16 v180, v130 offset:8576                      ; da982180 b4000082
	ds_load_u16_d16_hi v180, v130 offset:8720                   ; da9c2210 b4000082
	ds_load_u16_d16 v181, v130 offset:8864                      ; da9822a0 b5000082
	ds_load_u16_d16_hi v181, v130 offset:9008                   ; da9c2330 b5000082
	ds_load_u16_d16 v182, v130 offset:9152                      ; da9823c0 b6000082
	ds_load_u16_d16_hi v182, v130 offset:9296                   ; da9c2450 b6000082
	ds_load_u16_d16 v183, v130 offset:9440                      ; da9824e0 b7000082
	ds_load_u16_d16_hi v183, v130 offset:9584                   ; da9c2570 b7000082
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v20, v12, v92                                 ; 3628b90c
	v_and_b32_e32 v21, v13, v92                                 ; 362ab90d
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[184:191], v[80:87], v[112:119], 0 ; cc4040b8 1a02e150
	v_wmma_f32_16x16x16_f16 v[192:199], v[96:103], v[112:119], 0 ; cc4040c0 1a02e160
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[88:95], v[80:87], v[144:151], 0   ; cc404058 1a032150
	v_wmma_f32_16x16x16_f16 v[80:87], v[96:103], v[144:151], 0  ; cc404050 1a032160
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v22, v4, v120                                 ; 362cf104
	v_and_b32_e32 v23, v5, v122                                 ; 362ef505
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v4, v10, v105                                 ; 3608d30a
	v_and_b32_e32 v5, v11, v105                                 ; 360ad30b
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v6, v16, v124                                 ; 360cf910
	v_and_b32_e32 v7, v17, v126                                 ; 360efd11
	ds_store_b128 v2, v[20:23] offset:2560                      ; db7c0a00 00001402
	ds_store_b128 v28, v[4:7] offset:2560                       ; db7c0a00 0000041c
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v47, v[36:39] offset:9728                     ; db7c2600 0000242f
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v26, v[48:51] offset:9728                     ; db7c2600 0000301a
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v64, v[52:55] offset:9728                     ; db7c2600 00003440
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v76, v[56:59] offset:9728                     ; db7c2600 0000384c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v129 offset:2560                        ; d9d80a00 08000081
	ds_load_b64 v[10:11], v129 offset:2568                      ; d9d80a08 0a000081
	ds_load_b64 v[12:13], v129 offset:2576                      ; d9d80a10 0c000081
	ds_load_b64 v[14:15], v129 offset:2584                      ; d9d80a18 0e000081
	ds_load_b64 v[16:17], v129 offset:3840                      ; d9d80f00 10000081
	ds_load_b64 v[18:19], v129 offset:3848                      ; d9d80f08 12000081
	ds_load_b64 v[20:21], v129 offset:3856                      ; d9d80f10 14000081
	ds_load_b64 v[22:23], v129 offset:3864                      ; d9d80f18 16000081
	ds_load_u16_d16 v24, v131 offset:9728                       ; da982600 18000083
	ds_load_u16_d16_hi v24, v131 offset:9872                    ; da9c2690 18000083
	ds_load_u16_d16 v25, v131 offset:10016                      ; da982720 19000083
	ds_load_u16_d16_hi v25, v131 offset:10160                   ; da9c27b0 19000083
	ds_load_u16_d16 v26, v131 offset:10304                      ; da982840 1a000083
	ds_load_u16_d16_hi v26, v131 offset:10448                   ; da9c28d0 1a000083
	ds_load_u16_d16 v27, v131 offset:10592                      ; da982960 1b000083
	ds_load_u16_d16_hi v27, v131 offset:10736                   ; da9c29f0 1b000083
	ds_load_u16_d16 v28, v131 offset:10880                      ; da982a80 1c000083
	ds_load_u16_d16_hi v28, v131 offset:11024                   ; da9c2b10 1c000083
	ds_load_u16_d16 v29, v131 offset:11168                      ; da982ba0 1d000083
	ds_load_u16_d16_hi v29, v131 offset:11312                   ; da9c2c30 1d000083
	ds_load_u16_d16 v30, v131 offset:11456                      ; da982cc0 1e000083
	ds_load_u16_d16_hi v30, v131 offset:11600                   ; da9c2d50 1e000083
	ds_load_u16_d16 v31, v131 offset:11744                      ; da982de0 1f000083
	ds_load_u16_d16_hi v31, v131 offset:11888                   ; da9c2e70 1f000083
	ds_load_u16_d16 v32, v130 offset:9728                       ; da982600 20000082
	ds_load_u16_d16_hi v32, v130 offset:9872                    ; da9c2690 20000082
	ds_load_u16_d16 v33, v130 offset:10016                      ; da982720 21000082
	ds_load_u16_d16_hi v33, v130 offset:10160                   ; da9c27b0 21000082
	ds_load_u16_d16 v34, v130 offset:10304                      ; da982840 22000082
	ds_load_u16_d16_hi v34, v130 offset:10448                   ; da9c28d0 22000082
	ds_load_u16_d16 v35, v130 offset:10592                      ; da982960 23000082
	ds_load_u16_d16_hi v35, v130 offset:10736                   ; da9c29f0 23000082
	ds_load_u16_d16 v36, v130 offset:10880                      ; da982a80 24000082
	ds_load_u16_d16_hi v36, v130 offset:11024                   ; da9c2b10 24000082
	ds_load_u16_d16 v37, v130 offset:11168                      ; da982ba0 25000082
	ds_load_u16_d16_hi v37, v130 offset:11312                   ; da9c2c30 25000082
	ds_load_u16_d16 v38, v130 offset:11456                      ; da982cc0 26000082
	ds_load_u16_d16_hi v38, v130 offset:11600                   ; da9c2d50 26000082
	ds_load_u16_d16 v39, v130 offset:11744                      ; da982de0 27000082
	ds_load_u16_d16_hi v39, v130 offset:11888                   ; da9c2e70 27000082
	ds_load_b64 v[40:41], v129 offset:2592                      ; d9d80a20 28000081
	ds_load_b64 v[42:43], v129 offset:2600                      ; d9d80a28 2a000081
	ds_load_b64 v[44:45], v129 offset:2608                      ; d9d80a30 2c000081
	ds_load_b64 v[46:47], v129 offset:2616                      ; d9d80a38 2e000081
	ds_load_b64 v[48:49], v129 offset:3872                      ; d9d80f20 30000081
	ds_load_b64 v[50:51], v129 offset:3880                      ; d9d80f28 32000081
	ds_load_b64 v[52:53], v129 offset:3888                      ; d9d80f30 34000081
	ds_load_b64 v[54:55], v129 offset:3896                      ; d9d80f38 36000081
	ds_load_u16_d16 v56, v131 offset:12032                      ; da982f00 38000083
	ds_load_u16_d16_hi v56, v131 offset:12176                   ; da9c2f90 38000083
	ds_load_u16_d16 v57, v131 offset:12320                      ; da983020 39000083
	ds_load_u16_d16_hi v57, v131 offset:12464                   ; da9c30b0 39000083
	ds_load_u16_d16 v58, v131 offset:12608                      ; da983140 3a000083
	ds_load_u16_d16_hi v58, v131 offset:12752                   ; da9c31d0 3a000083
	ds_load_u16_d16 v59, v131 offset:12896                      ; da983260 3b000083
	ds_load_u16_d16_hi v59, v131 offset:13040                   ; da9c32f0 3b000083
	ds_load_u16_d16 v60, v131 offset:13184                      ; da983380 3c000083
	ds_load_u16_d16_hi v60, v131 offset:13328                   ; da9c3410 3c000083
	ds_load_u16_d16 v61, v131 offset:13472                      ; da9834a0 3d000083
	ds_load_u16_d16_hi v61, v131 offset:13616                   ; da9c3530 3d000083
	ds_load_u16_d16 v62, v131 offset:13760                      ; da9835c0 3e000083
	ds_load_u16_d16_hi v62, v131 offset:13904                   ; da9c3650 3e000083
	ds_load_u16_d16 v63, v131 offset:14048                      ; da9836e0 3f000083
	ds_load_u16_d16_hi v63, v131 offset:14192                   ; da9c3770 3f000083
	ds_load_u16_d16 v64, v130 offset:12032                      ; da982f00 40000082
	ds_load_u16_d16_hi v64, v130 offset:12176                   ; da9c2f90 40000082
	ds_load_u16_d16 v65, v130 offset:12320                      ; da983020 41000082
	ds_load_u16_d16_hi v65, v130 offset:12464                   ; da9c30b0 41000082
	ds_load_u16_d16 v66, v130 offset:12608                      ; da983140 42000082
	ds_load_u16_d16_hi v66, v130 offset:12752                   ; da9c31d0 42000082
	ds_load_u16_d16 v67, v130 offset:12896                      ; da983260 43000082
	ds_load_u16_d16_hi v67, v130 offset:13040                   ; da9c32f0 43000082
	ds_load_u16_d16 v68, v130 offset:13184                      ; da983380 44000082
	ds_load_u16_d16_hi v68, v130 offset:13328                   ; da9c3410 44000082
	ds_load_u16_d16 v69, v130 offset:13472                      ; da9834a0 45000082
	ds_load_u16_d16_hi v69, v130 offset:13616                   ; da9c3530 45000082
	ds_load_u16_d16 v70, v130 offset:13760                      ; da9835c0 46000082
	ds_load_u16_d16_hi v70, v130 offset:13904                   ; da9c3650 46000082
	ds_load_u16_d16 v71, v130 offset:14048                      ; da9836e0 47000082
	ds_load_u16_d16_hi v71, v130 offset:14192                   ; da9c3770 47000082
	v_wmma_f32_16x16x16_f16 v[184:191], v[152:159], v[168:175], v[184:191] ; cc4040b8 1ee35198
	v_wmma_f32_16x16x16_f16 v[192:199], v[160:167], v[168:175], v[192:199] ; cc4040c0 1f0351a0
	v_wmma_f32_16x16x16_f16 v[88:95], v[152:159], v[176:183], v[88:95] ; cc404058 1d636198
	v_wmma_f32_16x16x16_f16 v[80:87], v[160:167], v[176:183], v[80:87] ; cc404050 1d4361a0
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[184:191], v[8:15], v[24:31], v[184:191] ; cc4040b8 1ee23108
	v_wmma_f32_16x16x16_f16 v[192:199], v[16:23], v[24:31], v[192:199] ; cc4040c0 1f023110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_wmma_f32_16x16x16_f16 v[88:95], v[8:15], v[32:39], v[88:95] ; cc404058 1d624108
	v_wmma_f32_16x16x16_f16 v[80:87], v[16:23], v[32:39], v[80:87] ; cc404050 1d424110
	v_wmma_f32_16x16x16_f16 v[184:191], v[40:47], v[56:63], v[184:191] ; cc4040b8 1ee27128
	v_wmma_f32_16x16x16_f16 v[192:199], v[48:55], v[56:63], v[192:199] ; cc4040c0 1f027130
	v_wmma_f32_16x16x16_f16 v[88:95], v[40:47], v[64:71], v[88:95] ; cc404058 1d628128
	v_wmma_f32_16x16x16_f16 v[80:87], v[48:55], v[64:71], v[80:87] ; cc404050 1d428130
	ds_store_2addr_stride64_b32 v132, v184, v185 offset1:2      ; d83c0200 00b9b884
	ds_store_2addr_stride64_b32 v134, v186, v187 offset0:4 offset1:6 ; d83c0604 00bbba86
	ds_store_2addr_stride64_b32 v134, v188, v189 offset0:8 offset1:10 ; d83c0a08 00bdbc86
	ds_store_2addr_stride64_b32 v134, v190, v191 offset0:12 offset1:14 ; d83c0e0c 00bfbe86
	ds_store_2addr_stride64_b32 v135, v88, v89 offset1:2        ; d83c0200 00595887
	ds_store_2addr_stride64_b32 v136, v90, v91 offset0:4 offset1:6 ; d83c0604 005b5a88
	ds_store_2addr_stride64_b32 v136, v92, v93 offset0:8 offset1:10 ; d83c0a08 005d5c88
	ds_store_2addr_stride64_b32 v136, v94, v95 offset0:12 offset1:14 ; d83c0e0c 005f5e88
	ds_store_2addr_stride64_b32 v137, v192, v193 offset1:2      ; d83c0200 00c1c089
	ds_store_2addr_stride64_b32 v138, v194, v195 offset0:4 offset1:6 ; d83c0604 00c3c28a
	ds_store_2addr_stride64_b32 v138, v196, v197 offset0:8 offset1:10 ; d83c0a08 00c5c48a
	ds_store_2addr_stride64_b32 v138, v198, v199 offset0:12 offset1:14 ; d83c0e0c 00c7c68a
	ds_store_2addr_stride64_b32 v127, v80, v81 offset1:2        ; d83c0200 0051507f
	ds_store_2addr_stride64_b32 v133, v82, v83 offset0:4 offset1:6 ; d83c0604 00535285
	ds_store_2addr_stride64_b32 v133, v84, v85 offset0:8 offset1:10 ; d83c0a08 00555485
	ds_store_2addr_stride64_b32 v133, v86, v87 offset0:12 offset1:14 ; d83c0e0c 00575685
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
