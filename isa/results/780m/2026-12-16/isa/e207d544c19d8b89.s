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
	s_cbranch_scc0 BB16                                         ; bfa10736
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
	v_lshrrev_b32_e32 v1, 5, v1                                 ; 32020285
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_min_u32_e32 v3, s1, v3                                    ; 26060601
	v_and_b32_e32 v11, 0x7fffffff, v1                           ; 361602ff 7fffffff
	s_mov_b32 s15, 0xaaaaaaab                                   ; be8f00ff aaaaaaab
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_mul_f32_e32 v4, 0x4f7ffffe, v4                            ; 100808ff 4f7ffffe
	v_mul_hi_u32 v12, v11, s15                                  ; d72d000c 00001f0b
	v_cvt_u32_f32_e32 v4, v4                                    ; 7e080f04
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1) ; bf8704b1
	v_readfirstlane_b32 s7, v4                                  ; 7e0e0504
	v_lshrrev_b32_e32 v13, 1, v12                               ; 321a1881
	s_mul_i32 s12, s16, s7                                      ; 960c0710
	s_sub_i32 s12, 0, s12                                       ; 818c0c80
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_mul_hi_u32 s12, s7, s12                                   ; 968c0c07
	s_add_u32 s7, s7, s12                                       ; 80070c07
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870129
	v_mul_hi_u32 v5, v3, s7                                     ; d72d0005 00000f03
	v_dual_mov_b32 v14, 0xffff :: v_dual_lshlrev_b32 v19, 1, v1 ; ca2200ff 0e120281 0000ffff
	v_mul_lo_u32 v6, v5, s16                                    ; d72c0006 00002105
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	v_lshl_add_u32 v13, v13, 1, v13                             ; d646000d 0435030d
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_sub_nc_u32_e32 v13, v11, v13                              ; 4c1a1b0b
	v_sub_nc_u32_e32 v3, v3, v6                                 ; 4c060d03
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_cndmask_b32_e32 v5, v5, v9, vcc_lo                        ; 020a1305
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_and_b32 v12, -2, v12 ; ca640f03 030c18c2
	v_cmp_gt_u32_e32 vcc_lo, 9, v11                             ; 7c981689
	v_add_nc_u32_e32 v10, 1, v5                                 ; 4a140a81
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_2) ; bf870142
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	v_dual_mov_b32 v17, 0 :: v_dual_add_nc_u32 v12, v5, v12     ; ca200080 110c1905
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_lshl_add_u32 v13, v13, 1, v3                              ; d646000d 040d030d
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e64 s20, s9, v12                               ; d44c0014 00021809
	v_cmp_gt_u32_e64 s19, s8, v13                               ; d44c0013 00021a08
	s_and_b32 s20, s20, s19                                     ; 8b141314
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 vcc_lo, s20, vcc_lo                               ; 8b6a6a14
	v_dual_cndmask_b32 v15, 0, v13 :: v_dual_add_nc_u32 v20, 1, v19 ; ca601a80 0f142681
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v20, 1, v20                               ; 32282881
	v_mul_hi_u32 v21, v20, s15                                  ; d72d0015 00001f14
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_lshrrev_b32_e32 v22, 1, v21                               ; 322c2a81
	v_dual_cndmask_b32 v18, 0, v14 :: v_dual_and_b32 v21, -2, v21 ; ca641c80 12142ac2
	v_lshl_add_u32 v22, v22, 1, v22                             ; d6460016 04590316
	v_dual_cndmask_b32 v16, 0, v12 :: v_dual_add_nc_u32 v21, v5, v21 ; ca601880 10142b05
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v22, v20, v22                              ; 4c2c2d14
	v_cmp_gt_u32_e64 s21, s9, v21                               ; d44c0015 00022a09
	v_lshl_add_u32 v22, v22, 1, v3                              ; d6460016 040d0316
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v22                            ; 7c982c08
	s_and_b32 s21, s21, vcc_lo                                  ; 8b156a15
	v_cmp_gt_u32_e32 vcc_lo, 9, v20                             ; 7c982889
	s_and_b32 vcc_lo, s21, vcc_lo                               ; 8b6a6a15
	v_dual_cndmask_b32 v23, 0, v22 :: v_dual_cndmask_b32 v24, 0, v21 ; ca522c80 17182a80
	v_cndmask_b32_e64 v25, 0, 1, vcc_lo                         ; d5010019 01a90280
	s_clause 0x1                                                ; bf850001
	image_load v[6:7], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008060f
	image_load v23, v[23:25], s[32:39] dmask:0x3 dim:SQ_RSRC_IMG_3D unorm d16 ; f0020388 00081717
	v_add_nc_u32_e32 v26, 64, v0                                ; 4a3400c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v27, 0x7f, v26                                ; 263634ff 0000007f
	v_and_b32_e32 v28, 31, v27                                  ; 3638369f
	v_lshrrev_b32_e32 v27, 5, v27                               ; 32363685
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_add_nc_u32_e32 v29, s11, v28                              ; 4a3a380b
	v_and_b32_e32 v36, 0x7fffffff, v27                          ; 364836ff 7fffffff
	v_lshlrev_b32_e32 v40, 1, v27                               ; 30503681
	v_min_u32_e32 v29, s1, v29                                  ; 263a3a01
	v_mul_hi_u32 v37, v36, s15                                  ; d72d0025 00001f24
	v_add_nc_u32_e32 v41, 1, v40                                ; 4a525081
	v_mul_hi_u32 v30, v29, s7                                   ; d72d001e 00000f1d
	v_lshrrev_b32_e32 v41, 1, v41                               ; 32525281
	v_lshrrev_b32_e32 v38, 1, v37                               ; 324c4a81
	v_and_b32_e32 v37, -2, v37                                  ; 364a4ac2
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_4) ; bf870253
	v_mul_hi_u32 v42, v41, s15                                  ; d72d002a 00001f29
	v_mul_lo_u32 v31, v30, s16                                  ; d72c001f 0000211e
	v_add_nc_u32_e32 v34, 1, v30                                ; 4a443c81
	v_lshrrev_b32_e32 v43, 1, v42                               ; 32565481
	v_and_b32_e32 v42, -2, v42                                  ; 365454c2
	v_sub_nc_u32_e32 v29, v29, v31                              ; 4c3a3f1d
	v_lshl_add_u32 v38, v38, 1, v38                             ; d6460026 04990326
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_subrev_nc_u32_e32 v32, s16, v29                           ; 4e403a10
	v_cmp_le_u32_e64 s22, s16, v29                              ; d44b0016 00023a10
	v_sub_nc_u32_e32 v38, v36, v38                              ; 4c4c4d24
	v_cndmask_b32_e64 v29, v29, v32, s22                        ; d501001d 005a411d
	v_cndmask_b32_e64 v30, v30, v34, s22                        ; d501001e 005a451e
	v_cmp_gt_u32_e64 s30, 9, v36                                ; d44c001e 00024889
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870133
	v_cmp_le_u32_e64 s23, s16, v29                              ; d44b0017 00023a10
	v_subrev_nc_u32_e32 v33, s16, v29                           ; 4e423a10
	v_add_nc_u32_e32 v35, 1, v30                                ; 4a463c81
	v_cndmask_b32_e64 v29, v29, v33, s23                        ; d501001d 005e431d
	v_lshl_add_u32 v43, v43, 1, v43                             ; d646002b 04ad032b
	v_cndmask_b32_e64 v30, v30, v35, s23                        ; d501001e 005e471e
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_3) ; bf8701d3
	v_mul_lo_u32 v29, v29, s4                                   ; d72c001d 0000091d
	v_sub_nc_u32_e32 v43, v41, v43                              ; 4c565729
	v_mul_lo_u32 v30, v30, s0                                   ; d72c001e 0000011e
	v_subrev_nc_u32_e32 v29, s6, v29                            ; 4e3a3a06
	v_cmp_gt_u32_e64 s41, 9, v41                                ; d44c0029 00025289
	v_subrev_nc_u32_e32 v30, s5, v30                            ; 4e3c3c05
	v_lshl_add_u32 v38, v38, 1, v29                             ; d6460026 04750326
	v_lshl_add_u32 v43, v43, 1, v29                             ; d646002b 0475032b
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870243
	v_add_nc_u32_e32 v37, v30, v37                              ; 4a4a4b1e
	v_add_nc_u32_e32 v42, v30, v42                              ; 4a54551e
	v_cmp_gt_u32_e64 s28, s8, v38                               ; d44c001c 00024c08
	v_cmp_gt_u32_e64 s31, s8, v43                               ; d44c001f 00025608
	v_cmp_gt_u32_e64 s29, s9, v37                               ; d44c001d 00024a09
	v_cmp_gt_u32_e64 s40, s9, v42                               ; d44c0028 00025409
	s_and_b32 s29, s29, s28                                     ; 8b1d1c1d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d9
	s_and_b32 s29, s29, s30                                     ; 8b1d1e1d
	s_and_b32 s40, s40, s31                                     ; 8b281f28
	v_cndmask_b32_e64 v16, 0, v37, s29                          ; d5010010 00764a80
	v_cndmask_b32_e64 v15, 0, v38, s29                          ; d501000f 00764c80
	s_and_b32 s40, s40, s41                                     ; 8b282928
	v_cndmask_b32_e64 v45, 0, v42, s40                          ; d501002d 00a25480
	v_cndmask_b32_e64 v46, 0, 1, s40                            ; d501002e 00a10280
	v_cndmask_b32_e64 v44, 0, v43, s40                          ; d501002c 00a25680
	s_clause 0x1                                                ; bf850001
	image_load v[8:9], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008080f
	image_load v44, v[44:46], s[32:39] dmask:0x3 dim:SQ_RSRC_IMG_3D unorm d16 ; f0020388 00082c2c
	s_movk_i32 s42, 0xff                                        ; b02a00ff
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_cndmask_b32_e64 v39, 0, v14, s29                          ; d5010027 00761c80
	v_min_u32_e32 v47, s42, v0                                  ; 265e002a
	v_min_u32_e32 v26, s42, v26                                 ; 2634342a
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_and_b32_e32 v49, 3, v47                                   ; 36625e83
	v_lshrrev_b32_e32 v48, 5, v47                               ; 32605e85
	v_bfe_u32 v47, v47, 2, 3                                    ; d610002f 020d052f
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_and_b32_e32 v56, 3, v26                                   ; 36703483
	v_lshrrev_b32_e32 v55, 5, v26                               ; 326e3485
	v_bfe_u32 v26, v26, 2, 3                                    ; d610001a 020d051a
	s_add_u32 s43, s18, -1                                      ; 802bc112
	v_lshl_add_u32 v48, v48, 2, v49                             ; d6460030 04c50530
	v_lshl_add_u32 v50, v47, 1, s10                             ; d6460032 0029032f
	v_lshl_add_u32 v55, v55, 2, v56                             ; d6460037 04e10537
	v_lshl_add_u32 v57, v26, 1, s10                             ; d6460039 0029031a
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshrrev_b32_e32 v51, 2, v48                               ; 32666082
	v_and_b32_e32 v53, 3, v48                                   ; 366a6083
	v_min_u32_e32 v52, s43, v50                                 ; 2668642b
	v_add_nc_u32_e32 v50, 1, v50                                ; 4a646481
	v_and_b32_e32 v60, 3, v55                                   ; 36786e83
	v_lshrrev_b32_e32 v58, 2, v55                               ; 32746e82
	v_min_u32_e32 v59, s43, v57                                 ; 2676722b
	v_add_nc_u32_e32 v57, 1, v57                                ; 4a727281
	v_mul_lo_u32 v51, v51, s18                                  ; d72c0033 00002533
	v_min_u32_e32 v50, s43, v50                                 ; 2664642b
	v_mul_lo_u32 v58, v58, s18                                  ; d72c003a 0000253a
	v_min_u32_e32 v57, s43, v57                                 ; 2672722b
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
	v_min_u32_e32 v64, s42, v64                                 ; 2680802a
	v_and_b32_e32 v66, 3, v64                                   ; 36848083
	v_lshrrev_b32_e32 v65, 5, v64                               ; 32828085
	v_bfe_u32 v64, v64, 2, 3                                    ; d6100040 020d0540
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v65, v65, 2, v66                             ; d6460041 05090541
	v_lshl_add_u32 v67, v64, 1, s10                             ; d6460043 00290340
	v_lshrrev_b32_e32 v68, 2, v65                               ; 32888282
	v_and_b32_e32 v70, 3, v65                                   ; 368c8283
	v_min_u32_e32 v69, s43, v67                                 ; 268a862b
	v_add_nc_u32_e32 v67, 1, v67                                ; 4a868681
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870124
	v_mul_lo_u32 v68, v68, s18                                  ; d72c0044 00002544
	v_min_u32_e32 v67, s43, v67                                 ; 2686862b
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
	v_min_u32_e32 v76, s42, v76                                 ; 2698982a
	v_lshrrev_b32_e32 v77, 5, v76                               ; 329a9885
	v_and_b32_e32 v78, 3, v76                                   ; 369c9883
	v_bfe_u32 v76, v76, 2, 3                                    ; d610004c 020d054c
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v77, v77, 2, v78                             ; d646004d 0539054d
	v_lshl_add_u32 v79, v76, 1, s10                             ; d646004f 0029034c
	v_lshrrev_b32_e32 v80, 2, v77                               ; 32a09a82
	v_and_b32_e32 v82, 3, v77                                   ; 36a49a83
	v_min_u32_e32 v81, s43, v79                                 ; 26a29e2b
	v_add_nc_u32_e32 v79, 1, v79                                ; 4a9e9e81
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870124
	v_mul_lo_u32 v80, v80, s18                                  ; d72c0050 00002550
	v_min_u32_e32 v79, s43, v79                                 ; 269e9e2b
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
	v_cmp_gt_u32_e64 s46, 9, v89                                ; d44c002e 0002b289
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v91, 1, v90                               ; 32b6b481
	v_and_b32_e32 v90, -2, v90                                  ; 36b4b4c2
	v_lshl_add_u32 v91, v91, 1, v91                             ; d646005b 056d035b
	v_add_nc_u32_e32 v90, v5, v90                               ; 4ab4b505
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v91, v89, v91                              ; 4cb6b759
	v_cmp_gt_u32_e64 s45, s9, v90                               ; d44c002d 0002b409
	v_lshl_add_u32 v91, v91, 1, v3                              ; d646005b 040d035b
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a1
	v_cmp_gt_u32_e64 s44, s8, v91                               ; d44c002c 0002b608
	s_and_b32 s45, s45, s44                                     ; 8b2d2c2d
	s_and_b32 s45, s45, s46                                     ; 8b2d2e2d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v15, 0, v91, s45                          ; d501000f 00b6b680
	v_cndmask_b32_e64 v16, 0, v90, s45                          ; d5010010 00b6b480
	image_load v[10:11], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080a0f
	v_add_nc_u32_e32 v93, 9, v19                                ; 4aba2689
	v_add_nc_u32_e32 v102, 8, v40                               ; 4acc5088
	v_add_nc_u32_e32 v107, 9, v40                               ; 4ad65089
	v_cndmask_b32_e64 v92, 0, v14, s45                          ; d501005c 00b61c80
	v_add_nc_u32_e32 v119, 32, v55                              ; 4aee6ea0
	v_sub_nc_u32_e32 v88, v93, v88                              ; 4cb0b15d
	v_lshrrev_b32_e32 v93, 1, v93                               ; 32baba81
	v_lshrrev_b32_e32 v103, 1, v102                             ; 32cecc81
	v_sub_nc_u32_e32 v102, v107, v102                           ; 4ccccd6b
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshlrev_b32_e32 v96, 2, v88                               ; 30c0b082
	v_mul_hi_u32 v94, v93, s15                                  ; d72d005e 00001f5d
	v_mul_hi_u32 v104, v103, s15                                ; d72d0068 00001f67
	v_lshlrev_b32_e32 v110, 2, v102                             ; 30dccc82
	v_cmp_gt_u32_e64 s50, 5, v96                                ; d44c0032 0002c085
	v_add_nc_u32_e32 v97, 1, v96                                ; 4ac2c081
	v_add_nc_u32_e32 v98, 2, v96                                ; 4ac4c082
	v_add_nc_u32_e32 v96, 3, v96                                ; 4ac0c083
	v_cmp_gt_u32_e64 s49, 9, v93                                ; d44c0031 0002ba89
	v_lshrrev_b32_e32 v95, 1, v94                               ; 32bebc81
	v_and_b32_e32 v94, -2, v94                                  ; 36bcbcc2
	v_add_nc_u32_e32 v111, 1, v110                              ; 4adedc81
	v_cmp_gt_u32_e64 s51, 5, v97                                ; d44c0033 0002c285
	v_lshrrev_b32_e32 v105, 1, v104                             ; 32d2d081
	v_and_b32_e32 v104, -2, v104                                ; 36d0d0c2
	v_cmp_gt_u32_e64 s52, 5, v98                                ; d44c0034 0002c485
	v_lshrrev_b32_e32 v107, 1, v107                             ; 32d6d681
	v_lshl_add_u32 v95, v95, 1, v95                             ; d646005f 057d035f
	v_add_nc_u32_e32 v94, v5, v94                               ; 4abcbd05
	v_cmp_gt_u32_e64 s53, 5, v96                                ; d44c0035 0002c085
	v_add_nc_u32_e32 v104, v30, v104                            ; 4ad0d11e
	v_mul_hi_u32 v108, v107, s15                                ; d72d006c 00001f6b
	v_sub_nc_u32_e32 v95, v93, v95                              ; 4cbebf5d
	v_cmp_gt_u32_e64 s48, s9, v94                               ; d44c0030 0002bc09
	v_lshrrev_b32_e32 v120, 2, v119                             ; 32f0ee82
	v_and_b32_e32 v119, 3, v119                                 ; 36eeee83
	v_add_nc_u32_e32 v112, 2, v110                              ; 4ae0dc82
	v_lshl_add_u32 v105, v105, 1, v105                          ; d6460069 05a50369
	v_lshl_add_u32 v95, v95, 1, v3                              ; d646005f 040d035f
	v_cmp_gt_u32_e64 s60, 5, v110                               ; d44c003c 0002dc85
	v_lshrrev_b32_e32 v109, 1, v108                             ; 32dad881
	v_and_b32_e32 v108, -2, v108                                ; 36d8d8c2
	v_add_nc_u32_e32 v110, 3, v110                              ; 4adcdc83
	v_cmp_gt_u32_e64 s55, s9, v104                              ; d44c0037 0002d009
	v_sub_nc_u32_e32 v105, v103, v105                           ; 4cd2d367
	v_cmp_gt_u32_e64 s47, s8, v95                               ; d44c002f 0002be08
	v_cmp_gt_u32_e64 s56, 9, v103                               ; d44c0038 0002ce89
	v_add_nc_u32_e32 v108, v30, v108                            ; 4ad8d91e
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshl_add_u32 v105, v105, 1, v29                           ; d6460069 04750369
	s_and_b32 s48, s48, s47                                     ; 8b302f30
	v_add_nc_u32_e32 v125, 32, v77                              ; 4afa9aa0
	s_and_b32 s48, s48, s49                                     ; 8b303130
	v_add_nc_u32_e32 v116, 32, v48                              ; 4ae860a0
	v_lshl_add_u32 v109, v109, 1, v109                          ; d646006d 05b5036d
	v_cmp_gt_u32_e64 s54, s8, v105                              ; d44c0036 0002d208
	v_cndmask_b32_e64 v100, 0, v94, s48                         ; d5010064 00c2bc80
	v_cndmask_b32_e64 v99, 0, v95, s48                          ; d5010063 00c2be80
	s_and_b32 s50, s48, s50                                     ; 8b323230
	s_and_b32 s51, s48, s51                                     ; 8b333330
	s_and_b32 s52, s48, s52                                     ; 8b343430
	s_and_b32 s53, s48, s53                                     ; 8b353530
	v_cndmask_b32_e64 v101, 0, v88, s48                         ; d5010065 00c2b080
	v_lshrrev_b32_e32 v126, 2, v125                             ; 32fcfa82
	v_and_b32_e32 v125, 3, v125                                 ; 36fafa83
	v_lshrrev_b32_e32 v117, 2, v116                             ; 32eae882
	v_and_b32_e32 v116, 3, v116                                 ; 36e8e883
	v_add_nc_u32_e32 v122, 32, v65                              ; 4af482a0
	v_sub_nc_u32_e32 v109, v107, v109                           ; 4cdadb6b
	v_cmp_gt_u32_e64 s58, s9, v108                              ; d44c003a 0002d809
	s_and_b32 s55, s55, s54                                     ; 8b373637
	v_cmp_gt_u32_e64 s59, 9, v107                               ; d44c003b 0002d689
	v_add_nc_u32_e32 v128, 16, v19                              ; 4b002690
	v_cmp_gt_u32_e64 s61, 5, v111                               ; d44c003d 0002de85
	v_cmp_gt_u32_e64 s62, 5, v112                               ; d44c003e 0002e085
	v_cmp_gt_u32_e64 s63, 5, v110                               ; d44c003f 0002dc85
	s_and_b32 s55, s55, s56                                     ; 8b373837
	v_lshrrev_b32_e32 v123, 2, v122                             ; 32f6f482
	v_and_b32_e32 v122, 3, v122                                 ; 36f4f483
	v_lshl_add_u32 v109, v109, 1, v29                           ; d646006d 0475036d
	v_lshrrev_b32_e32 v129, 1, v128                             ; 33030081
	v_cndmask_b32_e64 v16, 0, v104, s55                         ; d5010010 00ded080
	v_cndmask_b32_e64 v106, 0, v14, s55                         ; d501006a 00de1c80
	v_cndmask_b32_e64 v15, 0, v105, s55                         ; d501000f 00ded280
	v_mul_lo_u32 v117, v117, s18                                ; d72c0075 00002575
	v_cmp_gt_u32_e64 s57, s8, v109                              ; d44c0039 0002da08
	v_mul_hi_u32 v130, v129, s15                                ; d72d0082 00001f81
	s_and_b32 s58, s58, s57                                     ; 8b3a393a
	v_add_nc_u32_e32 v19, 17, v19                               ; 4a262691
	v_mul_lo_u32 v120, v120, s18                                ; d72c0078 00002578
	v_add_lshl_u32 v118, v117, v52, 2                           ; d6470076 020a6975
	v_add_lshl_u32 v117, v117, v50, 2                           ; d6470075 020a6575
	s_and_b32 s58, s58, s59                                     ; 8b3a3b3a
	v_lshrrev_b32_e32 v131, 1, v130                             ; 33070481
	v_sub_nc_u32_e32 v128, v19, v128                            ; 4d010113
	v_and_b32_e32 v130, -2, v130                                ; 370504c2
	s_and_b32 s60, s58, s60                                     ; 8b3c3c3a
	v_cndmask_b32_e64 v114, 0, v108, s58                        ; d5010072 00ead880
	s_and_b32 s61, s58, s61                                     ; 8b3d3d3a
	s_and_b32 s62, s58, s62                                     ; 8b3e3e3a
	s_and_b32 s63, s58, s63                                     ; 8b3f3f3a
	v_cndmask_b32_e64 v113, 0, v109, s58                        ; d5010071 00eada80
	v_cndmask_b32_e64 v115, 0, v102, s58                        ; d5010073 00eacc80
	v_add_lshl_u32 v118, v118, v116, 3                          ; d6470076 020ee976
	v_add_lshl_u32 v117, v117, v116, 3                          ; d6470075 020ee975
	v_add_nc_u32_e32 v141, 16, v40                              ; 4b1a5090
	v_mul_lo_u32 v123, v123, s18                                ; d72c007b 0000257b
	v_add_lshl_u32 v121, v120, v59, 2                           ; d6470079 020a7778
	v_add_lshl_u32 v120, v120, v57, 2                           ; d6470078 020a7378
	v_lshlrev_b32_e32 v135, 2, v128                             ; 310f0082
	v_add_nc_u32_e32 v130, v5, v130                             ; 4b050505
	v_mul_lo_u32 v126, v126, s18                                ; d72c007e 0000257e
	v_lshrrev_b32_e32 v142, 1, v141                             ; 331d1a81
	v_add_lshl_u32 v121, v121, v119, 3                          ; d6470079 020eef79
	v_add_lshl_u32 v120, v120, v119, 3                          ; d6470078 020eef78
	v_add_lshl_u32 v124, v123, v69, 2                           ; d647007c 020a8b7b
	v_add_lshl_u32 v123, v123, v67, 2                           ; d647007b 020a877b
	v_add_nc_u32_e32 v40, 17, v40                               ; 4a505091
	v_add_nc_u32_e32 v136, 1, v135                              ; 4b110e81
	v_lshl_add_u32 v131, v131, 1, v131                          ; d6460083 060d0383
	v_mul_hi_u32 v143, v142, s15                                ; d72d008f 00001f8e
	v_add_lshl_u32 v127, v126, v81, 2                           ; d647007f 020aa37e
	v_add_lshl_u32 v126, v126, v79, 2                           ; d647007e 020a9f7e
	v_add_lshl_u32 v124, v124, v122, 3                          ; d647007c 020ef57c
	v_add_lshl_u32 v123, v123, v122, 3                          ; d647007b 020ef57b
	v_sub_nc_u32_e32 v141, v40, v141                            ; 4d1b1b28
	v_lshrrev_b32_e32 v40, 1, v40                               ; 32505081
	v_sub_nc_u32_e32 v131, v129, v131                           ; 4d070781
	v_cmp_gt_u32_e64 s65, s9, v130                              ; d44c0041 00030409
	v_cmp_gt_u32_e64 s66, 9, v129                               ; d44c0042 00030289
	v_add_lshl_u32 v127, v127, v125, 3                          ; d647007f 020efb7f
	v_add_lshl_u32 v126, v126, v125, 3                          ; d647007e 020efb7e
	v_lshrrev_b32_e32 v144, 1, v143                             ; 33211e81
	v_and_b32_e32 v143, -2, v143                                ; 371f1ec2
	v_lshrrev_b32_e32 v19, 1, v19                               ; 32262681
	v_mul_hi_u32 v146, v40, s15                                 ; d72d0092 00001f28
	v_lshl_add_u32 v131, v131, 1, v3                            ; d6460083 040d0383
	v_add_nc_u32_e32 v143, v30, v143                            ; 4b1f1f1e
	v_mul_hi_u32 v133, v19, s15                                 ; d72d0085 00001f13
	v_cmp_gt_u32_e64 s64, s8, v131                              ; d44c0040 00030608
	v_lshrrev_b32_e32 v147, 1, v146                             ; 33272481
	v_and_b32_e32 v146, -2, v146                                ; 372524c2
	v_cmp_gt_u32_e64 s69, 9, v19                                ; d44c0045 00022689
	s_and_b32 s65, s65, s64                                     ; 8b414041
	v_add_nc_u32_e32 v137, 2, v135                              ; 4b130e82
	v_lshrrev_b32_e32 v134, 1, v133                             ; 330d0a81
	v_and_b32_e32 v133, -2, v133                                ; 370b0ac2
	v_cmp_gt_u32_e64 s70, 5, v135                               ; d44c0046 00030e85
	v_add_nc_u32_e32 v30, v30, v146                             ; 4a3d251e
	s_and_b32 s65, s65, s66                                     ; 8b414241
	v_lshlrev_b32_e32 v148, 2, v141                             ; 31291a82
	v_cmp_gt_u32_e64 s71, 5, v136                               ; d44c0047 00031085
	v_add_nc_u32_e32 v135, 3, v135                              ; 4b0f0e83
	v_lshl_add_u32 v134, v134, 1, v134                          ; d6460086 06190386
	v_cmp_gt_u32_e64 s72, 5, v137                               ; d44c0048 00031285
	v_cndmask_b32_e64 v130, 0, v130, s65                        ; d5010082 01070480
	v_cndmask_b32_e64 v131, 0, v131, s65                        ; d5010083 01070680
	v_cndmask_b32_e64 v132, 0, v14, s65                         ; d5010084 01061c80
	v_add_nc_u32_e32 v5, v5, v133                               ; 4a0b0b05
	v_add_nc_u32_e32 v149, 1, v148                              ; 4b2b2881
	v_cmp_gt_u32_e64 s73, 5, v135                               ; d44c0049 00030e85
	v_sub_nc_u32_e32 v134, v19, v134                            ; 4d0d0d13
	v_add_nc_u32_e32 v150, 2, v148                              ; 4b2d2882
	v_cmp_gt_u32_e64 s78, 5, v148                               ; d44c004e 00032885
	v_add_nc_u32_e32 v148, 3, v148                              ; 4b292883
	v_lshl_add_u32 v144, v144, 1, v144                          ; d6460090 06410390
	v_cmp_gt_u32_e64 s68, s9, v5                                ; d44c0044 00020a09
	v_cmp_gt_u32_e64 s75, s9, v143                              ; d44c004b 00031e09
	v_lshl_add_u32 v134, v134, 1, v3                            ; d6460086 040d0386
	v_cmp_gt_u32_e64 s76, 9, v142                               ; d44c004c 00031c89
	v_sub_nc_u32_e32 v144, v142, v144                           ; 4d21218e
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870113
	v_cmp_gt_u32_e64 s67, s8, v134                              ; d44c0043 00030c08
	v_lshl_add_u32 v144, v144, 1, v29                           ; d6460090 04750390
	v_lshl_add_u32 v147, v147, 1, v147                          ; d6460093 064d0393
	s_and_b32 s68, s68, s67                                     ; 8b444344
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_and_b32 s68, s68, s69                                     ; 8b444544
	v_cmp_gt_u32_e64 s74, s8, v144                              ; d44c004a 00032008
	v_sub_nc_u32_e32 v147, v40, v147                            ; 4d272728
	v_cmp_gt_u32_e64 s9, s9, v30                                ; d44c0009 00023c09
	v_cndmask_b32_e64 v138, 0, v134, s68                        ; d501008a 01130c80
	s_and_b32 s70, s68, s70                                     ; 8b464644
	v_cndmask_b32_e64 v139, 0, v5, s68                          ; d501008b 01120a80
	v_cndmask_b32_e64 v140, 0, v128, s68                        ; d501008c 01130080
	s_and_b32 s71, s68, s71                                     ; 8b474744
	s_and_b32 s72, s68, s72                                     ; 8b484844
	s_and_b32 s73, s68, s73                                     ; 8b494944
	v_cmp_gt_u32_e64 s77, 9, v40                                ; d44c004d 00025089
	s_and_b32 s75, s75, s74                                     ; 8b4b4a4b
	v_cmp_gt_u32_e64 s79, 5, v149                               ; d44c004f 00032a85
	v_lshl_add_u32 v147, v147, 1, v29                           ; d6460093 04750393
	v_cmp_gt_u32_e64 s80, 5, v150                               ; d44c0050 00032c85
	v_cmp_gt_u32_e64 s81, 5, v148                               ; d44c0051 00032885
	s_and_b32 s75, s75, s76                                     ; 8b4b4c4b
	v_cmp_gt_u32_e64 s8, s8, v147                               ; d44c0008 00032608
	v_cndmask_b32_e64 v143, 0, v143, s75                        ; d501008f 012f1e80
	v_cndmask_b32_e64 v145, 0, v14, s75                         ; d5010091 012e1c80
	v_cndmask_b32_e64 v144, 0, v144, s75                        ; d5010090 012f2080
	s_and_b32 s9, s9, s8                                        ; 8b090809
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s9, s9, s77                                       ; 8b094d09
	v_cndmask_b32_e64 v151, 0, v147, s9                         ; d5010097 00272680
	v_cndmask_b32_e64 v152, 0, v30, s9                          ; d5010098 00263c80
	v_cndmask_b32_e64 v153, 0, v141, s9                         ; d5010099 00271a80
	s_clause 0x6                                                ; bf850006
	image_load v[4:5], v[99:101], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080463
	image_load v[12:13], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080c0f
	image_load v[20:21], v[113:115], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081471
	image_load v[24:25], [v131, v130, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081883 00001182
	image_load v[30:31], v[138:140], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081e8a
	image_load v[16:17], [v144, v143, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081090 0000118f
	image_load v[36:37], v[151:153], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082497
	v_mad_u32_u24 v47, 9, v48, v47                              ; d60b002f 04be6089
	v_add_nc_u32_e32 v48, 64, v48                               ; 4a6060c0
	s_and_b32 s78, s9, s78                                      ; 8b4e4e09
	s_and_b32 s79, s9, s79                                      ; 8b4f4f09
	s_and_b32 s80, s9, s80                                      ; 8b505009
	s_and_b32 s81, s9, s81                                      ; 8b515109
	v_mad_u32_u24 v26, 9, v55, v26                              ; d60b001a 046a6e89
	v_add_nc_u32_e32 v55, 64, v55                               ; 4a6e6ec0
	v_mad_u32_u24 v64, 9, v65, v64                              ; d60b0040 05028289
	v_add_nc_u32_e32 v65, 64, v65                               ; 4a8282c0
	v_mad_u32_u24 v76, 9, v77, v76                              ; d60b004c 05329a89
	v_add_nc_u32_e32 v77, 64, v77                               ; 4a9a9ac0
	v_lshrrev_b32_e32 v154, 2, v48                              ; 33346082
	v_and_b32_e32 v48, 3, v48                                   ; 36606083
	v_lshrrev_b32_e32 v155, 2, v55                              ; 33366e82
	v_and_b32_e32 v55, 3, v55                                   ; 366e6e83
	v_lshrrev_b32_e32 v156, 2, v65                              ; 33388282
	v_and_b32_e32 v65, 3, v65                                   ; 36828283
	v_lshrrev_b32_e32 v157, 2, v77                              ; 333a9a82
	v_and_b32_e32 v77, 3, v77                                   ; 369a9a83
	v_mul_lo_u32 v154, v154, s18                                ; d72c009a 0000259a
	v_mul_lo_u32 v155, v155, s18                                ; d72c009b 0000259b
	v_mul_lo_u32 v156, v156, s18                                ; d72c009c 0000259c
	v_mul_lo_u32 v157, v157, s18                                ; d72c009d 0000259d
	v_add_lshl_u32 v52, v154, v52, 2                            ; d6470034 020a699a
	v_add_lshl_u32 v154, v154, v50, 2                           ; d647009a 020a659a
	v_add_lshl_u32 v59, v155, v59, 2                            ; d647003b 020a779b
	v_add_lshl_u32 v155, v155, v57, 2                           ; d647009b 020a739b
	v_add_lshl_u32 v69, v156, v69, 2                            ; d6470045 020a8b9c
	v_add_lshl_u32 v156, v156, v67, 2                           ; d647009c 020a879c
	v_add_lshl_u32 v52, v52, v48, 3                             ; d6470034 020e6134
	v_add_lshl_u32 v154, v154, v48, 3                           ; d647009a 020e619a
	v_add_lshl_u32 v59, v59, v55, 3                             ; d647003b 020e6f3b
	v_add_lshl_u32 v81, v157, v81, 2                            ; d6470051 020aa39d
	v_add_lshl_u32 v157, v157, v79, 2                           ; d647009d 020a9f9d
	v_add_lshl_u32 v155, v155, v55, 3                           ; d647009b 020e6f9b
	v_add_lshl_u32 v69, v69, v65, 3                             ; d6470045 020e8345
	v_add_lshl_u32 v156, v156, v65, 3                           ; d647009c 020e839c
	v_add_lshl_u32 v81, v81, v77, 3                             ; d6470051 020e9b51
	v_add_lshl_u32 v157, v157, v77, 3                           ; d647009d 020e9b9d
	s_clause 0xf                                                ; bf85000f
	buffer_load_b64 v[40:41], v118, s[24:27], 0 offen           ; e0540000 80462876
	buffer_load_b64 v[42:43], v117, s[24:27], 0 offen           ; e0540000 80462a75
	buffer_load_b64 v[48:49], v121, s[24:27], 0 offen           ; e0540000 80463079
	buffer_load_b64 v[50:51], v120, s[24:27], 0 offen           ; e0540000 80463278
	buffer_load_b64 v[88:89], v124, s[24:27], 0 offen           ; e0540000 8046587c
	buffer_load_b64 v[90:91], v123, s[24:27], 0 offen           ; e0540000 80465a7b
	buffer_load_b64 v[96:97], v127, s[24:27], 0 offen           ; e0540000 8046607f
	buffer_load_b64 v[98:99], v126, s[24:27], 0 offen           ; e0540000 8046627e
	buffer_load_b64 v[52:53], v52, s[24:27], 0 offen            ; e0540000 80463434
	buffer_load_b64 v[54:55], v154, s[24:27], 0 offen           ; e0540000 8046369a
	buffer_load_b64 v[56:57], v59, s[24:27], 0 offen            ; e0540000 8046383b
	buffer_load_b64 v[58:59], v155, s[24:27], 0 offen           ; e0540000 80463a9b
	buffer_load_b64 v[68:69], v69, s[24:27], 0 offen            ; e0540000 80464445
	buffer_load_b64 v[70:71], v156, s[24:27], 0 offen           ; e0540000 8046469c
	buffer_load_b64 v[80:81], v81, s[24:27], 0 offen            ; e0540000 80465051
	buffer_load_b64 v[82:83], v157, s[24:27], 0 offen           ; e0540000 8046529d
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_lshlrev_b32_e32 v47, 4, v47                               ; 305e5e84
	v_lshl_or_b32 v18, v18, 16, v18                             ; d6560012 04492112
	v_mad_u32_u24 v28, 5, v28, v27                              ; d60b001c 046e3885
	v_lshlrev_b32_e32 v26, 4, v26                               ; 30343484
	v_lshlrev_b32_e32 v64, 4, v64                               ; 30808084
	v_lshlrev_b32_e32 v76, 4, v76                               ; 30989884
	v_lshl_or_b32 v39, v39, 16, v39                             ; d6560027 049d2127
	v_cndmask_b32_e64 v159, 0, v14, s40                         ; d501009f 00a21c80
	v_lshl_or_b32 v92, v92, 16, v92                             ; d656005c 0571215c
	v_cndmask_b32_e64 v160, 0, v14, s51                         ; d50100a0 00ce1c80
	v_cndmask_b32_e64 v161, 0, v14, s50                         ; d50100a1 00ca1c80
	v_cndmask_b32_e64 v162, 0, v14, s53                         ; d50100a2 00d61c80
	v_cndmask_b32_e64 v163, 0, v14, s52                         ; d50100a3 00d21c80
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v100, v6, v18                                 ; 36c82506
	v_dual_cndmask_b32 v158, 0, v14 :: v_dual_and_b32 v101, v18, v7 ; ca641c80 9e640f12
	v_lshlrev_b32_e32 v28, 4, v28                               ; 30383884
	v_lshl_or_b32 v160, v160, 16, v161                          ; d65600a0 068521a0
	v_lshl_or_b32 v162, v162, 16, v163                          ; d65600a2 068d21a2
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_dual_mov_b32 v103, 0 :: v_dual_and_b32 v102, v23, v158    ; ca240080 67673d17
	ds_store_b128 v2, v[100:103]                                ; db7c0000 00006402
	v_lshl_or_b32 v106, v106, 16, v106                          ; d656006a 05a9216a
	v_cndmask_b32_e64 v164, 0, v14, s61                         ; d50100a4 00f61c80
	v_cndmask_b32_e64 v165, 0, v14, s60                         ; d50100a5 00f21c80
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v101, v9, v39                                 ; 36ca4f09
	v_and_b32_e32 v100, v8, v39                                 ; 36c84f08
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_dual_mov_b32 v103, 0 :: v_dual_and_b32 v102, v44, v159    ; ca240080 67673f2c
	v_cndmask_b32_e64 v166, 0, v14, s63                         ; d50100a6 00fe1c80
	v_cndmask_b32_e64 v167, 0, v14, s62                         ; d50100a7 00fa1c80
	v_mbcnt_lo_u32_b32 v168, -1, 0                              ; d71f00a8 000100c1
	s_bfe_u32 s82, s13, 0x40015                                 ; 9352ff0d 00040015
	v_lshl_or_b32 v164, v164, 16, v165                          ; d65600a4 069521a4
	s_mul_i32 s83, s82, 0xa00                                   ; 9653ff52 00000a00
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	v_lshl_or_b32 v166, v166, 16, v167                          ; d65600a6 069d21a6
	v_and_b32_e32 v169, 15, v168                                ; 3753508f
	v_lshl_or_b32 v132, v132, 16, v132                          ; d6560084 06112184
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d9
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	v_mad_u32_u24 v170, 0x50, v169, s83                         ; d60b00aa 014f52ff 00000050
	v_lshlrev_b32_e32 v171, 1, v169                             ; 31575281
	s_lshr_b32 s84, s13, 3                                      ; 8554830d
	s_add_u32 s85, s13, 16                                      ; 8055900d
	s_lshr_b32 s86, s85, 3                                      ; 85568355
	v_lshl_add_u32 v172, s84, 4, v171                           ; d64600ac 06ad0854
	v_lshl_add_u32 v171, s86, 4, v171                           ; d64600ab 06ad0856
	ds_store_b128 v28, v[100:103]                               ; db7c0000 0000641c
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v47, v[32:35] offset:5120                     ; db7c1400 0000202f
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v26, v[60:63] offset:5120                     ; db7c1400 00003c1a
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v64, v[72:75] offset:5120                     ; db7c1400 00004840
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v76, v[84:87] offset:5120                     ; db7c1400 0000544c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[112:113], v170                                ; d9d80000 700000aa
	ds_load_b64 v[114:115], v170 offset:8                       ; d9d80008 720000aa
	ds_load_b64 v[116:117], v170 offset:16                      ; d9d80010 740000aa
	ds_load_b64 v[118:119], v170 offset:24                      ; d9d80018 760000aa
	ds_load_b64 v[120:121], v170 offset:1280                    ; d9d80500 780000aa
	ds_load_b64 v[122:123], v170 offset:1288                    ; d9d80508 7a0000aa
	ds_load_b64 v[124:125], v170 offset:1296                    ; d9d80510 7c0000aa
	ds_load_b64 v[126:127], v170 offset:1304                    ; d9d80518 7e0000aa
	ds_load_u16_d16 v136, v172 offset:5120                      ; da981400 880000ac
	ds_load_u16_d16_hi v136, v172 offset:5264                   ; da9c1490 880000ac
	ds_load_u16_d16 v137, v172 offset:5408                      ; da981520 890000ac
	ds_load_u16_d16_hi v137, v172 offset:5552                   ; da9c15b0 890000ac
	ds_load_u16_d16 v138, v172 offset:5696                      ; da981640 8a0000ac
	ds_load_u16_d16_hi v138, v172 offset:5840                   ; da9c16d0 8a0000ac
	ds_load_u16_d16 v139, v172 offset:5984                      ; da981760 8b0000ac
	ds_load_u16_d16_hi v139, v172 offset:6128                   ; da9c17f0 8b0000ac
	ds_load_u16_d16 v140, v172 offset:6272                      ; da981880 8c0000ac
	ds_load_u16_d16_hi v140, v172 offset:6416                   ; da9c1910 8c0000ac
	ds_load_u16_d16 v141, v172 offset:6560                      ; da9819a0 8d0000ac
	ds_load_u16_d16_hi v141, v172 offset:6704                   ; da9c1a30 8d0000ac
	ds_load_u16_d16 v142, v172 offset:6848                      ; da981ac0 8e0000ac
	ds_load_u16_d16_hi v142, v172 offset:6992                   ; da9c1b50 8e0000ac
	ds_load_u16_d16 v143, v172 offset:7136                      ; da981be0 8f0000ac
	ds_load_u16_d16_hi v143, v172 offset:7280                   ; da9c1c70 8f0000ac
	ds_load_u16_d16 v152, v171 offset:5120                      ; da981400 980000ab
	ds_load_u16_d16_hi v152, v171 offset:5264                   ; da9c1490 980000ab
	ds_load_u16_d16 v153, v171 offset:5408                      ; da981520 990000ab
	ds_load_u16_d16_hi v153, v171 offset:5552                   ; da9c15b0 990000ab
	ds_load_u16_d16 v154, v171 offset:5696                      ; da981640 9a0000ab
	ds_load_u16_d16_hi v154, v171 offset:5840                   ; da9c16d0 9a0000ab
	ds_load_u16_d16 v155, v171 offset:5984                      ; da981760 9b0000ab
	ds_load_u16_d16_hi v155, v171 offset:6128                   ; da9c17f0 9b0000ab
	ds_load_u16_d16 v156, v171 offset:6272                      ; da981880 9c0000ab
	ds_load_u16_d16_hi v156, v171 offset:6416                   ; da9c1910 9c0000ab
	ds_load_u16_d16 v157, v171 offset:6560                      ; da9819a0 9d0000ab
	ds_load_u16_d16_hi v157, v171 offset:6704                   ; da9c1a30 9d0000ab
	ds_load_u16_d16 v158, v171 offset:6848                      ; da981ac0 9e0000ab
	ds_load_u16_d16_hi v158, v171 offset:6992                   ; da9c1b50 9e0000ab
	ds_load_u16_d16 v159, v171 offset:7136                      ; da981be0 9f0000ab
	ds_load_u16_d16_hi v159, v171 offset:7280                   ; da9c1c70 9f0000ab
	ds_load_b64 v[176:177], v170 offset:32                      ; d9d80020 b00000aa
	ds_load_b64 v[178:179], v170 offset:40                      ; d9d80028 b20000aa
	ds_load_b64 v[180:181], v170 offset:48                      ; d9d80030 b40000aa
	ds_load_b64 v[182:183], v170 offset:56                      ; d9d80038 b60000aa
	ds_load_b64 v[184:185], v170 offset:1312                    ; d9d80520 b80000aa
	ds_load_b64 v[186:187], v170 offset:1320                    ; d9d80528 ba0000aa
	ds_load_b64 v[188:189], v170 offset:1328                    ; d9d80530 bc0000aa
	ds_load_b64 v[190:191], v170 offset:1336                    ; d9d80538 be0000aa
	ds_load_u16_d16 v192, v172 offset:7424                      ; da981d00 c00000ac
	ds_load_u16_d16_hi v192, v172 offset:7568                   ; da9c1d90 c00000ac
	ds_load_u16_d16 v193, v172 offset:7712                      ; da981e20 c10000ac
	ds_load_u16_d16_hi v193, v172 offset:7856                   ; da9c1eb0 c10000ac
	ds_load_u16_d16 v194, v172 offset:8000                      ; da981f40 c20000ac
	ds_load_u16_d16_hi v194, v172 offset:8144                   ; da9c1fd0 c20000ac
	ds_load_u16_d16 v195, v172 offset:8288                      ; da982060 c30000ac
	ds_load_u16_d16_hi v195, v172 offset:8432                   ; da9c20f0 c30000ac
	ds_load_u16_d16 v196, v172 offset:8576                      ; da982180 c40000ac
	ds_load_u16_d16_hi v196, v172 offset:8720                   ; da9c2210 c40000ac
	ds_load_u16_d16 v197, v172 offset:8864                      ; da9822a0 c50000ac
	ds_load_u16_d16_hi v197, v172 offset:9008                   ; da9c2330 c50000ac
	ds_load_u16_d16 v198, v172 offset:9152                      ; da9823c0 c60000ac
	ds_load_u16_d16_hi v198, v172 offset:9296                   ; da9c2450 c60000ac
	ds_load_u16_d16 v199, v172 offset:9440                      ; da9824e0 c70000ac
	ds_load_u16_d16_hi v199, v172 offset:9584                   ; da9c2570 c70000ac
	ds_load_u16_d16 v200, v171 offset:7424                      ; da981d00 c80000ab
	ds_load_u16_d16_hi v200, v171 offset:7568                   ; da9c1d90 c80000ab
	ds_load_u16_d16 v201, v171 offset:7712                      ; da981e20 c90000ab
	ds_load_u16_d16_hi v201, v171 offset:7856                   ; da9c1eb0 c90000ab
	ds_load_u16_d16 v202, v171 offset:8000                      ; da981f40 ca0000ab
	ds_load_u16_d16_hi v202, v171 offset:8144                   ; da9c1fd0 ca0000ab
	ds_load_u16_d16 v203, v171 offset:8288                      ; da982060 cb0000ab
	ds_load_u16_d16_hi v203, v171 offset:8432                   ; da9c20f0 cb0000ab
	ds_load_u16_d16 v204, v171 offset:8576                      ; da982180 cc0000ab
	ds_load_u16_d16_hi v204, v171 offset:8720                   ; da9c2210 cc0000ab
	ds_load_u16_d16 v205, v171 offset:8864                      ; da9822a0 cd0000ab
	ds_load_u16_d16_hi v205, v171 offset:9008                   ; da9c2330 cd0000ab
	ds_load_u16_d16 v206, v171 offset:9152                      ; da9823c0 ce0000ab
	ds_load_u16_d16_hi v206, v171 offset:9296                   ; da9c2450 ce0000ab
	ds_load_u16_d16 v207, v171 offset:9440                      ; da9824e0 cf0000ab
	ds_load_u16_d16_hi v207, v171 offset:9584                   ; da9c2570 cf0000ab
	s_waitcnt vmcnt(23)                                         ; bf895ff7
	v_and_b32_e32 v32, v10, v92                                 ; 3640b90a
	v_and_b32_e32 v33, v11, v92                                 ; 3642b90b
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[208:215], v[112:119], v[136:143], 0 ; cc4040d0 1a031170
	v_wmma_f32_16x16x16_f16 v[216:223], v[120:127], v[136:143], 0 ; cc4040d8 1a031178
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[136:143], v[112:119], v[152:159], 0 ; cc404088 1a033170
	v_wmma_f32_16x16x16_f16 v[112:119], v[120:127], v[152:159], 0 ; cc404070 1a033178
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[208:215], v[176:183], v[192:199], v[208:215] ; cc4040d0 1f4381b0
	v_wmma_f32_16x16x16_f16 v[216:223], v[184:191], v[192:199], v[216:223] ; cc4040d8 1f6381b8
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	v_and_b32_e32 v34, v4, v160                                 ; 36454104
	v_and_b32_e32 v35, v5, v162                                 ; 36474505
	s_waitcnt vmcnt(21)                                         ; bf8957f7
	v_and_b32_e32 v5, v13, v106                                 ; 360ad50d
	v_and_b32_e32 v4, v12, v106                                 ; 3608d50c
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	v_and_b32_e32 v7, v21, v166                                 ; 360f4d15
	v_and_b32_e32 v6, v20, v164                                 ; 360d4914
	ds_store_b128 v2, v[32:35] offset:2560                      ; db7c0a00 00002002
	ds_store_b128 v28, v[4:7] offset:2560                       ; db7c0a00 0000041c
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v47, v[40:43] offset:9728                     ; db7c2600 0000282f
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v26, v[48:51] offset:9728                     ; db7c2600 0000301a
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	ds_store_b128 v64, v[88:91] offset:9728                     ; db7c2600 00005840
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	ds_store_b128 v76, v[96:99] offset:9728                     ; db7c2600 0000604c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[88:89], v170 offset:2560                      ; d9d80a00 580000aa
	ds_load_b64 v[90:91], v170 offset:2568                      ; d9d80a08 5a0000aa
	ds_load_b64 v[92:93], v170 offset:2576                      ; d9d80a10 5c0000aa
	ds_load_b64 v[94:95], v170 offset:2584                      ; d9d80a18 5e0000aa
	ds_load_b64 v[96:97], v170 offset:3840                      ; d9d80f00 600000aa
	ds_load_b64 v[98:99], v170 offset:3848                      ; d9d80f08 620000aa
	ds_load_b64 v[100:101], v170 offset:3856                    ; d9d80f10 640000aa
	ds_load_b64 v[102:103], v170 offset:3864                    ; d9d80f18 660000aa
	ds_load_u16_d16 v104, v172 offset:9728                      ; da982600 680000ac
	ds_load_u16_d16_hi v104, v172 offset:9872                   ; da9c2690 680000ac
	ds_load_u16_d16 v105, v172 offset:10016                     ; da982720 690000ac
	ds_load_u16_d16_hi v105, v172 offset:10160                  ; da9c27b0 690000ac
	ds_load_u16_d16 v106, v172 offset:10304                     ; da982840 6a0000ac
	ds_load_u16_d16_hi v106, v172 offset:10448                  ; da9c28d0 6a0000ac
	ds_load_u16_d16 v107, v172 offset:10592                     ; da982960 6b0000ac
	ds_load_u16_d16_hi v107, v172 offset:10736                  ; da9c29f0 6b0000ac
	ds_load_u16_d16 v108, v172 offset:10880                     ; da982a80 6c0000ac
	ds_load_u16_d16_hi v108, v172 offset:11024                  ; da9c2b10 6c0000ac
	ds_load_u16_d16 v109, v172 offset:11168                     ; da982ba0 6d0000ac
	ds_load_u16_d16_hi v109, v172 offset:11312                  ; da9c2c30 6d0000ac
	ds_load_u16_d16 v110, v172 offset:11456                     ; da982cc0 6e0000ac
	ds_load_u16_d16_hi v110, v172 offset:11600                  ; da9c2d50 6e0000ac
	ds_load_u16_d16 v111, v172 offset:11744                     ; da982de0 6f0000ac
	ds_load_u16_d16_hi v111, v172 offset:11888                  ; da9c2e70 6f0000ac
	ds_load_u16_d16 v120, v171 offset:9728                      ; da982600 780000ab
	ds_load_u16_d16_hi v120, v171 offset:9872                   ; da9c2690 780000ab
	ds_load_u16_d16 v121, v171 offset:10016                     ; da982720 790000ab
	ds_load_u16_d16_hi v121, v171 offset:10160                  ; da9c27b0 790000ab
	ds_load_u16_d16 v122, v171 offset:10304                     ; da982840 7a0000ab
	ds_load_u16_d16_hi v122, v171 offset:10448                  ; da9c28d0 7a0000ab
	ds_load_u16_d16 v123, v171 offset:10592                     ; da982960 7b0000ab
	ds_load_u16_d16_hi v123, v171 offset:10736                  ; da9c29f0 7b0000ab
	ds_load_u16_d16 v124, v171 offset:10880                     ; da982a80 7c0000ab
	ds_load_u16_d16_hi v124, v171 offset:11024                  ; da9c2b10 7c0000ab
	ds_load_u16_d16 v125, v171 offset:11168                     ; da982ba0 7d0000ab
	ds_load_u16_d16_hi v125, v171 offset:11312                  ; da9c2c30 7d0000ab
	ds_load_u16_d16 v126, v171 offset:11456                     ; da982cc0 7e0000ab
	ds_load_u16_d16_hi v126, v171 offset:11600                  ; da9c2d50 7e0000ab
	ds_load_u16_d16 v127, v171 offset:11744                     ; da982de0 7f0000ab
	ds_load_u16_d16_hi v127, v171 offset:11888                  ; da9c2e70 7f0000ab
	ds_load_b64 v[152:153], v170 offset:2592                    ; d9d80a20 980000aa
	ds_load_b64 v[154:155], v170 offset:2600                    ; d9d80a28 9a0000aa
	ds_load_b64 v[156:157], v170 offset:2608                    ; d9d80a30 9c0000aa
	ds_load_b64 v[158:159], v170 offset:2616                    ; d9d80a38 9e0000aa
	ds_load_b64 v[160:161], v170 offset:3872                    ; d9d80f20 a00000aa
	ds_load_b64 v[162:163], v170 offset:3880                    ; d9d80f28 a20000aa
	ds_load_b64 v[164:165], v170 offset:3888                    ; d9d80f30 a40000aa
	ds_load_b64 v[166:167], v170 offset:3896                    ; d9d80f38 a60000aa
	ds_load_u16_d16 v192, v172 offset:12032                     ; da982f00 c00000ac
	ds_load_u16_d16_hi v192, v172 offset:12176                  ; da9c2f90 c00000ac
	ds_load_u16_d16 v193, v172 offset:12320                     ; da983020 c10000ac
	ds_load_u16_d16_hi v193, v172 offset:12464                  ; da9c30b0 c10000ac
	ds_load_u16_d16 v194, v172 offset:12608                     ; da983140 c20000ac
	ds_load_u16_d16_hi v194, v172 offset:12752                  ; da9c31d0 c20000ac
	ds_load_u16_d16 v195, v172 offset:12896                     ; da983260 c30000ac
	ds_load_u16_d16_hi v195, v172 offset:13040                  ; da9c32f0 c30000ac
	ds_load_u16_d16 v196, v172 offset:13184                     ; da983380 c40000ac
	ds_load_u16_d16_hi v196, v172 offset:13328                  ; da9c3410 c40000ac
	ds_load_u16_d16 v197, v172 offset:13472                     ; da9834a0 c50000ac
	ds_load_u16_d16_hi v197, v172 offset:13616                  ; da9c3530 c50000ac
	ds_load_u16_d16 v198, v172 offset:13760                     ; da9835c0 c60000ac
	ds_load_u16_d16_hi v198, v172 offset:13904                  ; da9c3650 c60000ac
	ds_load_u16_d16 v199, v172 offset:14048                     ; da9836e0 c70000ac
	ds_load_u16_d16_hi v199, v172 offset:14192                  ; da9c3770 c70000ac
	ds_load_u16_d16 v224, v171 offset:12032                     ; da982f00 e00000ab
	ds_load_u16_d16_hi v224, v171 offset:12176                  ; da9c2f90 e00000ab
	ds_load_u16_d16 v225, v171 offset:12320                     ; da983020 e10000ab
	ds_load_u16_d16_hi v225, v171 offset:12464                  ; da9c30b0 e10000ab
	ds_load_u16_d16 v226, v171 offset:12608                     ; da983140 e20000ab
	ds_load_u16_d16_hi v226, v171 offset:12752                  ; da9c31d0 e20000ab
	ds_load_u16_d16 v227, v171 offset:12896                     ; da983260 e30000ab
	ds_load_u16_d16_hi v227, v171 offset:13040                  ; da9c32f0 e30000ab
	ds_load_u16_d16 v228, v171 offset:13184                     ; da983380 e40000ab
	ds_load_u16_d16_hi v228, v171 offset:13328                  ; da9c3410 e40000ab
	ds_load_u16_d16 v229, v171 offset:13472                     ; da9834a0 e50000ab
	ds_load_u16_d16_hi v229, v171 offset:13616                  ; da9c3530 e50000ab
	ds_load_u16_d16 v230, v171 offset:13760                     ; da9835c0 e60000ab
	ds_load_u16_d16_hi v230, v171 offset:13904                  ; da9c3650 e60000ab
	ds_load_u16_d16 v231, v171 offset:14048                     ; da9836e0 e70000ab
	ds_load_u16_d16_hi v231, v171 offset:14192                  ; da9c3770 e70000ab
	v_and_b32_e32 v4, v24, v132                                 ; 36090918
	v_and_b32_e32 v5, v25, v132                                 ; 360b0919
	v_cndmask_b32_e64 v173, 0, v14, s71                         ; d50100ad 011e1c80
	v_cndmask_b32_e64 v174, 0, v14, s70                         ; d50100ae 011a1c80
	v_cndmask_b32_e64 v175, 0, v14, s73                         ; d50100af 01261c80
	v_cndmask_b32_e64 v232, 0, v14, s72                         ; d50100e8 01221c80
	v_wmma_f32_16x16x16_f16 v[136:143], v[176:183], v[200:207], v[136:143] ; cc404088 1e2391b0
	v_wmma_f32_16x16x16_f16 v[112:119], v[184:191], v[200:207], v[112:119] ; cc404070 1dc391b8
	v_lshl_or_b32 v145, v145, 16, v145                          ; d6560091 06452191
	v_cndmask_b32_e64 v233, 0, v14, s79                         ; d50100e9 013e1c80
	v_cndmask_b32_e64 v234, 0, v14, s78                         ; d50100ea 013a1c80
	v_cndmask_b32_e64 v235, 0, v14, s81                         ; d50100eb 01461c80
	v_cndmask_b32_e64 v14, 0, v14, s80                          ; d501000e 01421c80
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[208:215], v[88:95], v[104:111], v[208:215] ; cc4040d0 1f42d158
	v_wmma_f32_16x16x16_f16 v[216:223], v[96:103], v[104:111], v[216:223] ; cc4040d8 1f62d160
	v_lshl_or_b32 v173, v173, 16, v174                          ; d65600ad 06b921ad
	v_lshl_or_b32 v175, v175, 16, v232                          ; d65600af 07a121af
	v_lshl_or_b32 v233, v233, 16, v234                          ; d65600e9 07a921e9
	v_lshl_or_b32 v235, v235, 16, v14                           ; d65600eb 043921eb
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_and_b32_e32 v6, v30, v173                                 ; 360d5b1e
	v_and_b32_e32 v7, v31, v175                                 ; 360f5f1f
	ds_store_b128 v2, v[4:7]                                    ; db7c0000 00000402
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[136:143], v[88:95], v[120:127], v[136:143] ; cc404088 1e22f158
	v_and_b32_e32 v5, v17, v145                                 ; 360b2311
	v_and_b32_e32 v4, v16, v145                                 ; 36092310
	v_wmma_f32_16x16x16_f16 v[112:119], v[96:103], v[120:127], v[112:119] ; cc404070 1dc2f160
	v_and_b32_e32 v6, v36, v233                                 ; 360dd324
	v_and_b32_e32 v7, v37, v235                                 ; 360fd725
	ds_store_b128 v28, v[4:7]                                   ; db7c0000 0000041c
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v47, v[52:55] offset:5120                     ; db7c1400 0000342f
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v26, v[56:59] offset:5120                     ; db7c1400 0000381a
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v64, v[68:71] offset:5120                     ; db7c1400 00004440
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v76, v[80:83] offset:5120                     ; db7c1400 0000504c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v170                                    ; d9d80000 080000aa
	ds_load_b64 v[10:11], v170 offset:8                         ; d9d80008 0a0000aa
	ds_load_b64 v[12:13], v170 offset:16                        ; d9d80010 0c0000aa
	ds_load_b64 v[14:15], v170 offset:24                        ; d9d80018 0e0000aa
	ds_load_b64 v[16:17], v170 offset:1280                      ; d9d80500 100000aa
	ds_load_b64 v[18:19], v170 offset:1288                      ; d9d80508 120000aa
	ds_load_b64 v[20:21], v170 offset:1296                      ; d9d80510 140000aa
	ds_load_b64 v[22:23], v170 offset:1304                      ; d9d80518 160000aa
	ds_load_u16_d16 v24, v172 offset:5120                       ; da981400 180000ac
	ds_load_u16_d16_hi v24, v172 offset:5264                    ; da9c1490 180000ac
	ds_load_u16_d16 v25, v172 offset:5408                       ; da981520 190000ac
	ds_load_u16_d16_hi v25, v172 offset:5552                    ; da9c15b0 190000ac
	ds_load_u16_d16 v26, v172 offset:5696                       ; da981640 1a0000ac
	ds_load_u16_d16_hi v26, v172 offset:5840                    ; da9c16d0 1a0000ac
	ds_load_u16_d16 v27, v172 offset:5984                       ; da981760 1b0000ac
	ds_load_u16_d16_hi v27, v172 offset:6128                    ; da9c17f0 1b0000ac
	ds_load_u16_d16 v28, v172 offset:6272                       ; da981880 1c0000ac
	ds_load_u16_d16_hi v28, v172 offset:6416                    ; da9c1910 1c0000ac
	ds_load_u16_d16 v29, v172 offset:6560                       ; da9819a0 1d0000ac
	ds_load_u16_d16_hi v29, v172 offset:6704                    ; da9c1a30 1d0000ac
	ds_load_u16_d16 v30, v172 offset:6848                       ; da981ac0 1e0000ac
	ds_load_u16_d16_hi v30, v172 offset:6992                    ; da9c1b50 1e0000ac
	ds_load_u16_d16 v31, v172 offset:7136                       ; da981be0 1f0000ac
	ds_load_u16_d16_hi v31, v172 offset:7280                    ; da9c1c70 1f0000ac
	ds_load_u16_d16 v32, v171 offset:5120                       ; da981400 200000ab
	ds_load_u16_d16_hi v32, v171 offset:5264                    ; da9c1490 200000ab
	ds_load_u16_d16 v33, v171 offset:5408                       ; da981520 210000ab
	ds_load_u16_d16_hi v33, v171 offset:5552                    ; da9c15b0 210000ab
	ds_load_u16_d16 v34, v171 offset:5696                       ; da981640 220000ab
	ds_load_u16_d16_hi v34, v171 offset:5840                    ; da9c16d0 220000ab
	ds_load_u16_d16 v35, v171 offset:5984                       ; da981760 230000ab
	ds_load_u16_d16_hi v35, v171 offset:6128                    ; da9c17f0 230000ab
	ds_load_u16_d16 v36, v171 offset:6272                       ; da981880 240000ab
	ds_load_u16_d16_hi v36, v171 offset:6416                    ; da9c1910 240000ab
	ds_load_u16_d16 v37, v171 offset:6560                       ; da9819a0 250000ab
	ds_load_u16_d16_hi v37, v171 offset:6704                    ; da9c1a30 250000ab
	ds_load_u16_d16 v38, v171 offset:6848                       ; da981ac0 260000ab
	ds_load_u16_d16_hi v38, v171 offset:6992                    ; da9c1b50 260000ab
	ds_load_u16_d16 v39, v171 offset:7136                       ; da981be0 270000ab
	ds_load_u16_d16_hi v39, v171 offset:7280                    ; da9c1c70 270000ab
	ds_load_b64 v[40:41], v170 offset:32                        ; d9d80020 280000aa
	ds_load_b64 v[42:43], v170 offset:40                        ; d9d80028 2a0000aa
	ds_load_b64 v[44:45], v170 offset:48                        ; d9d80030 2c0000aa
	ds_load_b64 v[46:47], v170 offset:56                        ; d9d80038 2e0000aa
	ds_load_b64 v[48:49], v170 offset:1312                      ; d9d80520 300000aa
	ds_load_b64 v[50:51], v170 offset:1320                      ; d9d80528 320000aa
	ds_load_b64 v[52:53], v170 offset:1328                      ; d9d80530 340000aa
	ds_load_b64 v[54:55], v170 offset:1336                      ; d9d80538 360000aa
	ds_load_u16_d16 v56, v172 offset:7424                       ; da981d00 380000ac
	ds_load_u16_d16_hi v56, v172 offset:7568                    ; da9c1d90 380000ac
	ds_load_u16_d16 v57, v172 offset:7712                       ; da981e20 390000ac
	ds_load_u16_d16_hi v57, v172 offset:7856                    ; da9c1eb0 390000ac
	ds_load_u16_d16 v58, v172 offset:8000                       ; da981f40 3a0000ac
	ds_load_u16_d16_hi v58, v172 offset:8144                    ; da9c1fd0 3a0000ac
	ds_load_u16_d16 v59, v172 offset:8288                       ; da982060 3b0000ac
	ds_load_u16_d16_hi v59, v172 offset:8432                    ; da9c20f0 3b0000ac
	ds_load_u16_d16 v60, v172 offset:8576                       ; da982180 3c0000ac
	ds_load_u16_d16_hi v60, v172 offset:8720                    ; da9c2210 3c0000ac
	ds_load_u16_d16 v61, v172 offset:8864                       ; da9822a0 3d0000ac
	ds_load_u16_d16_hi v61, v172 offset:9008                    ; da9c2330 3d0000ac
	ds_load_u16_d16 v62, v172 offset:9152                       ; da9823c0 3e0000ac
	ds_load_u16_d16_hi v62, v172 offset:9296                    ; da9c2450 3e0000ac
	ds_load_u16_d16 v63, v172 offset:9440                       ; da9824e0 3f0000ac
	ds_load_u16_d16_hi v63, v172 offset:9584                    ; da9c2570 3f0000ac
	ds_load_u16_d16 v64, v171 offset:7424                       ; da981d00 400000ab
	ds_load_u16_d16_hi v64, v171 offset:7568                    ; da9c1d90 400000ab
	ds_load_u16_d16 v65, v171 offset:7712                       ; da981e20 410000ab
	ds_load_u16_d16_hi v65, v171 offset:7856                    ; da9c1eb0 410000ab
	ds_load_u16_d16 v66, v171 offset:8000                       ; da981f40 420000ab
	ds_load_u16_d16_hi v66, v171 offset:8144                    ; da9c1fd0 420000ab
	ds_load_u16_d16 v67, v171 offset:8288                       ; da982060 430000ab
	ds_load_u16_d16_hi v67, v171 offset:8432                    ; da9c20f0 430000ab
	ds_load_u16_d16 v68, v171 offset:8576                       ; da982180 440000ab
	ds_load_u16_d16_hi v68, v171 offset:8720                    ; da9c2210 440000ab
	ds_load_u16_d16 v69, v171 offset:8864                       ; da9822a0 450000ab
	ds_load_u16_d16_hi v69, v171 offset:9008                    ; da9c2330 450000ab
	ds_load_u16_d16 v70, v171 offset:9152                       ; da9823c0 460000ab
	ds_load_u16_d16_hi v70, v171 offset:9296                    ; da9c2450 460000ab
	ds_load_u16_d16 v71, v171 offset:9440                       ; da9824e0 470000ab
	ds_load_u16_d16_hi v71, v171 offset:9584                    ; da9c2570 470000ab
	v_wmma_f32_16x16x16_f16 v[208:215], v[152:159], v[192:199], v[208:215] ; cc4040d0 1f438198
	v_wmma_f32_16x16x16_f16 v[216:223], v[160:167], v[192:199], v[216:223] ; cc4040d8 1f6381a0
	v_wmma_f32_16x16x16_f16 v[136:143], v[152:159], v[224:231], v[136:143] ; cc404088 1e23c198
	v_wmma_f32_16x16x16_f16 v[112:119], v[160:167], v[224:231], v[112:119] ; cc404070 1dc3c1a0
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[208:215], v[8:15], v[24:31], v[208:215] ; cc4040d0 1f423108
	v_wmma_f32_16x16x16_f16 v[216:223], v[16:23], v[24:31], v[216:223] ; cc4040d8 1f623110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_and_b32_e32 v168, -16, v168                               ; 375150d0
	v_lshlrev_b32_e32 v169, 2, v169                             ; 31535282
	s_lshl_b32 s82, s82, 10                                     ; 84528a52
	v_wmma_f32_16x16x16_f16 v[136:143], v[8:15], v[32:39], v[136:143] ; cc404088 1e224108
	v_wmma_f32_16x16x16_f16 v[112:119], v[16:23], v[32:39], v[112:119] ; cc404070 1dc24110
	s_add_u32 s87, s82, s13                                     ; 80570d52
	v_lshlrev_b32_e32 v237, 4, v168                             ; 31db5084
	v_wmma_f32_16x16x16_f16 v[208:215], v[40:47], v[56:63], v[208:215] ; cc4040d0 1f427128
	s_lshr_b32 s87, s87, 2                                      ; 85578257
	s_add_u32 s88, s82, s85                                     ; 80585552
	v_wmma_f32_16x16x16_f16 v[216:223], v[48:55], v[56:63], v[216:223] ; cc4040d8 1f627130
	v_lshl_add_u32 v238, s87, 4, v237                           ; d64600ee 07b50857
	v_add_lshl_u32 v236, s87, v168, 4                           ; d64700ec 02135057
	s_lshr_b32 s88, s88, 2                                      ; 85588258
	s_addk_i32 s82, 0x400                                       ; b7d20400
	v_lshl_add_u32 v240, s88, 4, v237                           ; d64600f0 07b50858
	v_add_lshl_u32 v239, s88, v168, 4                           ; d64700ef 02135058
	v_add_nc_u32_e32 v238, v238, v169                           ; 4bdd53ee
	s_add_u32 s13, s82, s13                                     ; 800d0d52
	v_add_nc_u32_e32 v236, v236, v169                           ; 4bd953ec
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	v_add_nc_u32_e32 v240, v240, v169                           ; 4be153f0
	v_add_nc_u32_e32 v239, v239, v169                           ; 4bdf53ef
	v_add_lshl_u32 v241, s13, v168, 4                           ; d64700f1 0213500d
	s_add_u32 s82, s82, s85                                     ; 80525552
	v_wmma_f32_16x16x16_f16 v[136:143], v[40:47], v[64:71], v[136:143] ; cc404088 1e228128
	v_lshl_add_u32 v242, s13, 4, v237                           ; d64600f2 07b5080d
	v_wmma_f32_16x16x16_f16 v[112:119], v[48:55], v[64:71], v[112:119] ; cc404070 1dc28130
	s_lshr_b32 s82, s82, 2                                      ; 85528252
	v_add_nc_u32_e32 v241, v241, v169                           ; 4be353f1
	v_add_nc_u32_e32 v242, v242, v169                           ; 4be553f2
	v_lshl_add_u32 v237, s82, 4, v237                           ; d64600ed 07b50852
	v_add_lshl_u32 v168, s82, v168, 4                           ; d64700a8 02135052
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_nc_u32_e32 v237, v237, v169                           ; 4bdb53ed
	v_add_nc_u32_e32 v168, v168, v169                           ; 4b5153a8
	ds_store_2addr_stride64_b32 v236, v208, v209 offset1:2      ; d83c0200 00d1d0ec
	ds_store_2addr_stride64_b32 v238, v210, v211 offset0:4 offset1:6 ; d83c0604 00d3d2ee
	ds_store_2addr_stride64_b32 v238, v212, v213 offset0:8 offset1:10 ; d83c0a08 00d5d4ee
	ds_store_2addr_stride64_b32 v238, v214, v215 offset0:12 offset1:14 ; d83c0e0c 00d7d6ee
	ds_store_2addr_stride64_b32 v239, v136, v137 offset1:2      ; d83c0200 008988ef
	ds_store_2addr_stride64_b32 v240, v138, v139 offset0:4 offset1:6 ; d83c0604 008b8af0
	ds_store_2addr_stride64_b32 v240, v140, v141 offset0:8 offset1:10 ; d83c0a08 008d8cf0
	ds_store_2addr_stride64_b32 v240, v142, v143 offset0:12 offset1:14 ; d83c0e0c 008f8ef0
	ds_store_2addr_stride64_b32 v241, v216, v217 offset1:2      ; d83c0200 00d9d8f1
	ds_store_2addr_stride64_b32 v242, v218, v219 offset0:4 offset1:6 ; d83c0604 00dbdaf2
	ds_store_2addr_stride64_b32 v242, v220, v221 offset0:8 offset1:10 ; d83c0a08 00dddcf2
	ds_store_2addr_stride64_b32 v242, v222, v223 offset0:12 offset1:14 ; d83c0e0c 00dfdef2
	ds_store_2addr_stride64_b32 v168, v112, v113 offset1:2      ; d83c0200 007170a8
	ds_store_2addr_stride64_b32 v237, v114, v115 offset0:4 offset1:6 ; d83c0604 007372ed
	ds_store_2addr_stride64_b32 v237, v116, v117 offset0:8 offset1:10 ; d83c0a08 007574ed
	ds_store_2addr_stride64_b32 v237, v118, v119 offset0:12 offset1:14 ; d83c0e0c 007776ed
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_mov_b32 s0, exec_lo                                       ; be80007e
	s_nop 0                                                     ; bf800000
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
