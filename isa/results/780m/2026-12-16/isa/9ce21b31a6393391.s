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
	s_cbranch_scc0 BB16                                         ; bfa10396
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
	v_lshlrev_b32_e32 v11, 1, v1                                ; 30160281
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
	v_cmp_gt_u32_e32 vcc_lo, 6, v11                             ; 7c981686
	v_add_nc_u32_e32 v11, 1, v11                                ; 4a161681
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870153
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_mul_hi_u32 v17, v11, s15                                  ; d72d0011 00001f0b
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_lshrrev_b32_e32 v17, 1, v17                               ; 32222281
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_lshl_add_u32 v18, v17, 1, v17                             ; d6460012 04450311
	v_cmp_gt_u32_e64 s23, 6, v11                                ; d44c0017 00021686
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c3
	v_sub_nc_u32_e32 v18, v11, v18                              ; 4c24250b
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	v_add_nc_u32_e32 v12, v5, v12                               ; 4a181905
	v_dual_mov_b32 v16, 0 :: v_dual_add_nc_u32 v5, v5, v17      ; ca200080 10042305
	v_add_nc_u32_e32 v13, v3, v13                               ; 4a1a1b03
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e64 s20, s9, v12                               ; d44c0014 00021809
	v_cmp_gt_u32_e64 s22, s9, v5                                ; d44c0016 00020a09
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a3
	v_cmp_gt_u32_e64 s19, s8, v13                               ; d44c0013 00021a08
	s_and_b32 s20, s20, s19                                     ; 8b141314
	s_and_b32 vcc_lo, s20, vcc_lo                               ; 8b6a6a14
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a9
	v_cndmask_b32_e32 v15, 0, v12, vcc_lo                       ; 021e1880
	v_dual_cndmask_b32 v14, 0, v13 :: v_dual_add_nc_u32 v3, v3, v18 ; ca601a80 0e022503
	v_cmp_gt_u32_e64 s21, s8, v3                                ; d44c0015 00020608
	s_and_b32 s22, s22, s21                                     ; 8b161516
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s22, s22, s23                                     ; 8b161716
	v_cndmask_b32_e64 v5, 0, v5, s22                            ; d5010005 005a0a80
	v_cndmask_b32_e64 v3, 0, v3, s22                            ; d5010003 005a0680
	s_clause 0x1                                                ; bf850001
	image_load v14, v[14:16], s[32:39] dmask:0x3 dim:SQ_RSRC_IMG_3D unorm d16 ; f0020388 00080e0e
	image_load v3, [v3, v5, v16], s[32:39] dmask:0x3 dim:SQ_RSRC_IMG_3D unorm d16 ; f0020389 00080303 00001005
	v_add_nc_u32_e32 v19, 64, v0                                ; 4a2600c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v20, 0x7f, v19                                ; 262826ff 0000007f
	v_and_b32_e32 v21, 31, v20                                  ; 362a289f
	v_lshrrev_b32_e32 v20, 5, v20                               ; 32282885
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_add_nc_u32_e32 v22, s11, v21                              ; 4a2c2a0b
	v_lshlrev_b32_e32 v29, 1, v20                               ; 303a2881
	v_min_u32_e32 v22, s1, v22                                  ; 262c2c01
	v_mul_hi_u32 v30, v29, s15                                  ; d72d001e 00001f1d
	v_mul_hi_u32 v23, v22, s7                                   ; d72d0017 00000f16
	v_lshrrev_b32_e32 v30, 1, v30                               ; 323c3c81
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b2
	v_add_nc_u32_e32 v27, 1, v23                                ; 4a362e81
	v_mul_lo_u32 v24, v23, s16                                  ; d72c0018 00002117
	v_lshl_add_u32 v31, v30, 1, v30                             ; d646001f 0479031e
	v_sub_nc_u32_e32 v31, v29, v31                              ; 4c3e3f1d
	v_sub_nc_u32_e32 v22, v22, v24                              ; 4c2c3116
	v_cmp_gt_u32_e64 s40, 6, v29                                ; d44c0028 00023a86
	v_add_nc_u32_e32 v29, 1, v29                                ; 4a3a3a81
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870153
	v_cmp_le_u32_e64 s28, s16, v22                              ; d44b001c 00022c10
	v_subrev_nc_u32_e32 v25, s16, v22                           ; 4e322c10
	v_mul_hi_u32 v32, v29, s15                                  ; d72d0020 00001f1d
	v_cndmask_b32_e64 v23, v23, v27, s28                        ; d5010017 00723717
	v_cndmask_b32_e64 v22, v22, v25, s28                        ; d5010016 00723316
	v_add_nc_u32_e32 v28, 1, v23                                ; 4a382e81
	v_subrev_nc_u32_e32 v26, s16, v22                           ; 4e342c10
	v_cmp_le_u32_e64 s29, s16, v22                              ; d44b001d 00022c10
	v_lshrrev_b32_e32 v32, 1, v32                               ; 32404081
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3) ; bf8701a4
	v_cndmask_b32_e64 v23, v23, v28, s29                        ; d5010017 00763917
	v_cndmask_b32_e64 v22, v22, v26, s29                        ; d5010016 00763516
	v_lshl_add_u32 v33, v32, 1, v32                             ; d6460021 04810320
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_4) ; bf870253
	v_mul_lo_u32 v23, v23, s0                                   ; d72c0017 00000117
	v_mul_lo_u32 v22, v22, s4                                   ; d72c0016 00000916
	v_sub_nc_u32_e32 v33, v29, v33                              ; 4c42431d
	v_cmp_gt_u32_e64 s41, 6, v29                                ; d44c0029 00023a86
	v_subrev_nc_u32_e32 v23, s5, v23                            ; 4e2e2e05
	v_subrev_nc_u32_e32 v22, s6, v22                            ; 4e2c2c06
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870242
	v_add_nc_u32_e32 v30, v23, v30                              ; 4a3c3d17
	v_add_nc_u32_e32 v23, v23, v32                              ; 4a2e4117
	v_add_nc_u32_e32 v31, v22, v31                              ; 4a3e3f16
	v_add_nc_u32_e32 v22, v22, v33                              ; 4a2c4316
	v_cmp_gt_u32_e64 s31, s9, v30                               ; d44c001f 00023c09
	v_cmp_gt_u32_e64 s9, s9, v23                                ; d44c0009 00022e09
	v_cmp_gt_u32_e64 s30, s8, v31                               ; d44c001e 00023e08
	v_cmp_gt_u32_e64 s8, s8, v22                                ; d44c0008 00022c08
	s_and_b32 s31, s31, s30                                     ; 8b1f1e1f
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d9
	s_and_b32 s31, s31, s40                                     ; 8b1f281f
	s_and_b32 s9, s9, s8                                        ; 8b090809
	v_cndmask_b32_e64 v31, 0, v31, s31                          ; d501001f 007e3e80
	v_cndmask_b32_e64 v30, 0, v30, s31                          ; d501001e 007e3c80
	s_and_b32 s9, s9, s41                                       ; 8b092909
	v_cndmask_b32_e64 v22, 0, v22, s9                           ; d5010016 00262c80
	v_cndmask_b32_e64 v23, 0, v23, s9                           ; d5010017 00262e80
	s_clause 0x1                                                ; bf850001
	image_load v31, [v31, v30, v16], s[32:39] dmask:0x3 dim:SQ_RSRC_IMG_3D unorm d16 ; f0020389 00081f1f 0000101e
	image_load v22, [v22, v23, v16], s[32:39] dmask:0x3 dim:SQ_RSRC_IMG_3D unorm d16 ; f0020389 00081616 00001017
	s_movk_i32 s42, 0xff                                        ; b02a00ff
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_min_u32_e32 v34, s42, v0                                  ; 2644002a
	v_min_u32_e32 v19, s42, v19                                 ; 2626262a
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_lshrrev_b32_e32 v35, 5, v34                               ; 32464485
	v_and_b32_e32 v36, 3, v34                                   ; 36484483
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_bfe_u32 v34, v34, 2, 3                                    ; d6100022 020d0522
	v_and_b32_e32 v42, 3, v19                                   ; 36542683
	v_lshrrev_b32_e32 v41, 5, v19                               ; 32522685
	v_bfe_u32 v19, v19, 2, 3                                    ; d6100013 020d0513
	s_add_u32 s43, s18, -1                                      ; 802bc112
	v_lshl_add_u32 v35, v35, 2, v36                             ; d6460023 04910523
	v_lshl_add_u32 v37, v34, 1, s10                             ; d6460025 00290322
	v_lshl_add_u32 v41, v41, 2, v42                             ; d6460029 04a90529
	v_lshl_add_u32 v43, v19, 1, s10                             ; d646002b 00290313
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_and_b32_e32 v40, 3, v35                                   ; 36504683
	v_lshrrev_b32_e32 v38, 2, v35                               ; 324c4682
	v_min_u32_e32 v39, s43, v37                                 ; 264e4a2b
	v_add_nc_u32_e32 v37, 1, v37                                ; 4a4a4a81
	v_and_b32_e32 v46, 3, v41                                   ; 365c5283
	v_lshrrev_b32_e32 v44, 2, v41                               ; 32585282
	v_min_u32_e32 v45, s43, v43                                 ; 265a562b
	v_add_nc_u32_e32 v43, 1, v43                                ; 4a565681
	v_mul_lo_u32 v38, v38, s18                                  ; d72c0026 00002526
	v_min_u32_e32 v37, s43, v37                                 ; 264a4a2b
	v_mul_lo_u32 v44, v44, s18                                  ; d72c002c 0000252c
	v_min_u32_e32 v43, s43, v43                                 ; 2656562b
	v_add_lshl_u32 v39, v38, v39, 2                             ; d6470027 020a4f26
	v_add_lshl_u32 v38, v38, v37, 2                             ; d6470026 020a4b26
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870244
	v_add_lshl_u32 v45, v44, v45, 2                             ; d647002d 020a5b2c
	v_add_lshl_u32 v44, v44, v43, 2                             ; d647002c 020a572c
	v_add_lshl_u32 v39, v39, v40, 3                             ; d6470027 020e5127
	v_add_lshl_u32 v38, v38, v40, 3                             ; d6470026 020e5126
	v_add_lshl_u32 v45, v45, v46, 3                             ; d647002d 020e5d2d
	v_add_lshl_u32 v44, v44, v46, 3                             ; d647002c 020e5d2c
	s_clause 0x3                                                ; bf850003
	buffer_load_b64 v[4:5], v39, s[24:27], 0 offen              ; e0540000 80460427
	buffer_load_b64 v[6:7], v38, s[24:27], 0 offen              ; e0540000 80460626
	buffer_load_b64 v[8:9], v45, s[24:27], 0 offen              ; e0540000 8046082d
	buffer_load_b64 v[10:11], v44, s[24:27], 0 offen            ; e0540000 80460a2c
	v_add_nc_u32_e32 v47, 0x80, v0                              ; 4a5e00ff 00000080
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v47, s42, v47                                 ; 265e5e2a
	v_and_b32_e32 v49, 3, v47                                   ; 36625e83
	v_lshrrev_b32_e32 v48, 5, v47                               ; 32605e85
	v_bfe_u32 v47, v47, 2, 3                                    ; d610002f 020d052f
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v48, v48, 2, v49                             ; d6460030 04c50530
	v_lshl_add_u32 v50, v47, 1, s10                             ; d6460032 0029032f
	v_lshrrev_b32_e32 v51, 2, v48                               ; 32666082
	v_and_b32_e32 v53, 3, v48                                   ; 366a6083
	v_min_u32_e32 v52, s43, v50                                 ; 2668642b
	v_add_nc_u32_e32 v50, 1, v50                                ; 4a646481
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870124
	v_mul_lo_u32 v51, v51, s18                                  ; d72c0033 00002533
	v_min_u32_e32 v50, s43, v50                                 ; 2664642b
	v_add_lshl_u32 v52, v51, v52, 2                             ; d6470034 020a6933
	v_add_lshl_u32 v51, v51, v50, 2                             ; d6470033 020a6533
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b2
	v_add_lshl_u32 v52, v52, v53, 3                             ; d6470034 020e6b34
	v_add_lshl_u32 v51, v51, v53, 3                             ; d6470033 020e6b33
	v_add_nc_u32_e32 v54, 0xc0, v0                              ; 4a6c00ff 000000c0
	v_min_u32_e32 v54, s42, v54                                 ; 266c6c2a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_lshrrev_b32_e32 v55, 5, v54                               ; 326e6c85
	v_and_b32_e32 v56, 3, v54                                   ; 36706c83
	v_bfe_u32 v54, v54, 2, 3                                    ; d6100036 020d0536
	v_lshl_add_u32 v55, v55, 2, v56                             ; d6460037 04e10537
	v_lshl_add_u32 v57, v54, 1, s10                             ; d6460039 00290336
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870242
	v_lshrrev_b32_e32 v58, 2, v55                               ; 32746e82
	v_and_b32_e32 v60, 3, v55                                   ; 36786e83
	v_min_u32_e32 v59, s43, v57                                 ; 2676722b
	v_add_nc_u32_e32 v57, 1, v57                                ; 4a727281
	v_mul_lo_u32 v58, v58, s18                                  ; d72c003a 0000253a
	v_min_u32_e32 v57, s43, v57                                 ; 2672722b
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_add_lshl_u32 v59, v58, v59, 2                             ; d647003b 020a773a
	v_add_lshl_u32 v58, v58, v57, 2                             ; d647003a 020a733a
	v_add_lshl_u32 v59, v59, v60, 3                             ; d647003b 020e793b
	v_add_lshl_u32 v58, v58, v60, 3                             ; d647003a 020e793a
	s_clause 0x3                                                ; bf850003
	buffer_load_b64 v[24:25], v52, s[24:27], 0 offen            ; e0540000 80461834
	buffer_load_b64 v[26:27], v51, s[24:27], 0 offen            ; e0540000 80461a33
	buffer_load_b64 v[36:37], v59, s[24:27], 0 offen            ; e0540000 8046243b
	buffer_load_b64 v[38:39], v58, s[24:27], 0 offen            ; e0540000 8046263a
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v21, 5, v21, v20                              ; d60b0015 04522a85
	v_mad_u32_u24 v35, 9, v35, v34                              ; d60b0023 048a4689
	v_mad_u32_u24 v48, 9, v48, v47                              ; d60b0030 04be6089
	v_mbcnt_lo_u32_b32 v65, -1, 0                               ; d71f0041 000100c1
	v_mad_u32_u24 v41, 9, v41, v19                              ; d60b0029 044e5289
	v_mad_u32_u24 v55, 9, v55, v54                              ; d60b0037 04da6e89
	s_bfe_u32 s44, s13, 0x40015                                 ; 932cff0d 00040015
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_lshlrev_b32_e32 v21, 4, v21                               ; 302a2a84
	v_lshlrev_b32_e32 v35, 4, v35                               ; 30464684
	v_lshlrev_b32_e32 v48, 4, v48                               ; 30606084
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	s_mul_i32 s45, s44, 0xa00                                   ; 962dff2c 00000a00
	v_dual_mov_b32 v61, 0xffff :: v_dual_and_b32 v66, 15, v65   ; ca2400ff 3d42828f 0000ffff
	v_and_b32_e32 v65, -16, v65                                 ; 368282d0
	v_lshlrev_b32_e32 v41, 4, v41                               ; 30525284
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_cndmask_b32_e64 v63, 0, v61, s22                          ; d501003f 005a7a80
	v_cndmask_b32_e64 v64, 0, v61, s31                          ; d5010040 007e7a80
	v_dual_cndmask_b32 v62, 0, v61 :: v_dual_lshlrev_b32 v55, 4, v55 ; ca627a80 3e366e84
	v_cndmask_b32_e64 v61, 0, v61, s9                           ; d501003d 00267a80
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	v_lshlrev_b32_e32 v68, 1, v66                               ; 30888481
	v_mad_u32_u24 v67, 0x50, v66, s45                           ; d60b0043 00b684ff 00000050
	v_lshlrev_b32_e32 v66, 2, v66                               ; 30848482
	v_lshlrev_b32_e32 v71, 4, v65                               ; 308e8284
	s_lshr_b32 s46, s13, 3                                      ; 852e830d
	s_add_u32 s47, s13, 16                                      ; 802f900d
	v_lshl_add_u32 v69, s46, 4, v68                             ; d6460045 0511082e
	s_lshr_b32 s48, s47, 3                                      ; 8530832f
	s_lshl_b32 s44, s44, 10                                     ; 842c8a2c
	v_lshl_add_u32 v68, s48, 4, v68                             ; d6460044 05110830
	s_add_u32 s49, s44, s13                                     ; 80310d2c
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s49, s49, 2                                      ; 85318231
	s_add_u32 s50, s44, s47                                     ; 80322f2c
	v_lshl_add_u32 v72, s49, 4, v71                             ; d6460048 051d0831
	v_add_lshl_u32 v70, s49, v65, 4                             ; d6470046 02128231
	s_lshr_b32 s50, s50, 2                                      ; 85328232
	s_addk_i32 s44, 0x400                                       ; b7ac0400
	v_lshl_add_u32 v74, s50, 4, v71                             ; d646004a 051d0832
	v_add_lshl_u32 v73, s50, v65, 4                             ; d6470049 02128232
	s_add_u32 s13, s44, s13                                     ; 800d0d2c
	v_add_nc_u32_e32 v72, v72, v66                              ; 4a908548
	v_add_nc_u32_e32 v70, v70, v66                              ; 4a8c8546
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_dual_mov_b32 v13, 0 :: v_dual_and_b32 v12, v14, v62       ; ca240080 0d0c7d0e
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_dual_mov_b32 v15, 0 :: v_dual_and_b32 v14, v3, v63        ; ca240080 0f0e7f03
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	s_add_u32 s44, s44, s47                                     ; 802c2f2c
	v_add_nc_u32_e32 v74, v74, v66                              ; 4a94854a
	v_add_nc_u32_e32 v73, v73, v66                              ; 4a928549
	v_add_lshl_u32 v75, s13, v65, 4                             ; d647004b 0212820d
	v_lshl_add_u32 v76, s13, 4, v71                             ; d646004c 051d080d
	s_lshr_b32 s44, s44, 2                                      ; 852c822c
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870249
	v_lshl_add_u32 v71, s44, 4, v71                             ; d6460047 051d082c
	v_add_lshl_u32 v65, s44, v65, 4                             ; d6470041 0212822c
	v_add_nc_u32_e32 v75, v75, v66                              ; 4a96854b
	v_add_nc_u32_e32 v76, v76, v66                              ; 4a98854c
	v_add_nc_u32_e32 v71, v71, v66                              ; 4a8e8547
	v_add_nc_u32_e32 v65, v65, v66                              ; 4a828541
	ds_store_b128 v2, v[12:15]                                  ; db7c0000 00000c02
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_dual_mov_b32 v13, 0 :: v_dual_and_b32 v12, v31, v64       ; ca240080 0d0c811f
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_dual_mov_b32 v15, 0 :: v_dual_and_b32 v14, v22, v61       ; ca240080 0f0e7b16
	ds_store_b128 v21, v[12:15]                                 ; db7c0000 00000c15
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v35, v[4:7] offset:5120                       ; db7c1400 00000423
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v41, v[8:11] offset:5120                      ; db7c1400 00000829
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v48, v[24:27] offset:5120                     ; db7c1400 00001830
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v55, v[36:39] offset:5120                     ; db7c1400 00002437
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v67                                     ; d9d80000 08000043
	ds_load_b64 v[10:11], v67 offset:8                          ; d9d80008 0a000043
	ds_load_b64 v[12:13], v67 offset:16                         ; d9d80010 0c000043
	ds_load_b64 v[14:15], v67 offset:24                         ; d9d80018 0e000043
	ds_load_b64 v[16:17], v67 offset:1280                       ; d9d80500 10000043
	ds_load_b64 v[18:19], v67 offset:1288                       ; d9d80508 12000043
	ds_load_b64 v[20:21], v67 offset:1296                       ; d9d80510 14000043
	ds_load_b64 v[22:23], v67 offset:1304                       ; d9d80518 16000043
	ds_load_u16_d16 v24, v69 offset:5120                        ; da981400 18000045
	ds_load_u16_d16_hi v24, v69 offset:5264                     ; da9c1490 18000045
	ds_load_u16_d16 v25, v69 offset:5408                        ; da981520 19000045
	ds_load_u16_d16_hi v25, v69 offset:5552                     ; da9c15b0 19000045
	ds_load_u16_d16 v26, v69 offset:5696                        ; da981640 1a000045
	ds_load_u16_d16_hi v26, v69 offset:5840                     ; da9c16d0 1a000045
	ds_load_u16_d16 v27, v69 offset:5984                        ; da981760 1b000045
	ds_load_u16_d16_hi v27, v69 offset:6128                     ; da9c17f0 1b000045
	ds_load_u16_d16 v28, v69 offset:6272                        ; da981880 1c000045
	ds_load_u16_d16_hi v28, v69 offset:6416                     ; da9c1910 1c000045
	ds_load_u16_d16 v29, v69 offset:6560                        ; da9819a0 1d000045
	ds_load_u16_d16_hi v29, v69 offset:6704                     ; da9c1a30 1d000045
	ds_load_u16_d16 v30, v69 offset:6848                        ; da981ac0 1e000045
	ds_load_u16_d16_hi v30, v69 offset:6992                     ; da9c1b50 1e000045
	ds_load_u16_d16 v31, v69 offset:7136                        ; da981be0 1f000045
	ds_load_u16_d16_hi v31, v69 offset:7280                     ; da9c1c70 1f000045
	ds_load_u16_d16 v32, v68 offset:5120                        ; da981400 20000044
	ds_load_u16_d16_hi v32, v68 offset:5264                     ; da9c1490 20000044
	ds_load_u16_d16 v33, v68 offset:5408                        ; da981520 21000044
	ds_load_u16_d16_hi v33, v68 offset:5552                     ; da9c15b0 21000044
	ds_load_u16_d16 v34, v68 offset:5696                        ; da981640 22000044
	ds_load_u16_d16_hi v34, v68 offset:5840                     ; da9c16d0 22000044
	ds_load_u16_d16 v35, v68 offset:5984                        ; da981760 23000044
	ds_load_u16_d16_hi v35, v68 offset:6128                     ; da9c17f0 23000044
	ds_load_u16_d16 v36, v68 offset:6272                        ; da981880 24000044
	ds_load_u16_d16_hi v36, v68 offset:6416                     ; da9c1910 24000044
	ds_load_u16_d16 v37, v68 offset:6560                        ; da9819a0 25000044
	ds_load_u16_d16_hi v37, v68 offset:6704                     ; da9c1a30 25000044
	ds_load_u16_d16 v38, v68 offset:6848                        ; da981ac0 26000044
	ds_load_u16_d16_hi v38, v68 offset:6992                     ; da9c1b50 26000044
	ds_load_u16_d16 v39, v68 offset:7136                        ; da981be0 27000044
	ds_load_u16_d16_hi v39, v68 offset:7280                     ; da9c1c70 27000044
	ds_load_b64 v[40:41], v67 offset:32                         ; d9d80020 28000043
	ds_load_b64 v[42:43], v67 offset:40                         ; d9d80028 2a000043
	ds_load_b64 v[44:45], v67 offset:48                         ; d9d80030 2c000043
	ds_load_b64 v[46:47], v67 offset:56                         ; d9d80038 2e000043
	ds_load_b64 v[48:49], v67 offset:1312                       ; d9d80520 30000043
	ds_load_b64 v[50:51], v67 offset:1320                       ; d9d80528 32000043
	ds_load_b64 v[52:53], v67 offset:1328                       ; d9d80530 34000043
	ds_load_b64 v[54:55], v67 offset:1336                       ; d9d80538 36000043
	ds_load_u16_d16 v56, v69 offset:7424                        ; da981d00 38000045
	ds_load_u16_d16_hi v56, v69 offset:7568                     ; da9c1d90 38000045
	ds_load_u16_d16 v57, v69 offset:7712                        ; da981e20 39000045
	ds_load_u16_d16_hi v57, v69 offset:7856                     ; da9c1eb0 39000045
	ds_load_u16_d16 v58, v69 offset:8000                        ; da981f40 3a000045
	ds_load_u16_d16_hi v58, v69 offset:8144                     ; da9c1fd0 3a000045
	ds_load_u16_d16 v59, v69 offset:8288                        ; da982060 3b000045
	ds_load_u16_d16_hi v59, v69 offset:8432                     ; da9c20f0 3b000045
	ds_load_u16_d16 v60, v69 offset:8576                        ; da982180 3c000045
	ds_load_u16_d16_hi v60, v69 offset:8720                     ; da9c2210 3c000045
	ds_load_u16_d16 v61, v69 offset:8864                        ; da9822a0 3d000045
	ds_load_u16_d16_hi v61, v69 offset:9008                     ; da9c2330 3d000045
	ds_load_u16_d16 v62, v69 offset:9152                        ; da9823c0 3e000045
	ds_load_u16_d16_hi v62, v69 offset:9296                     ; da9c2450 3e000045
	ds_load_u16_d16 v63, v69 offset:9440                        ; da9824e0 3f000045
	ds_load_u16_d16_hi v63, v69 offset:9584                     ; da9c2570 3f000045
	ds_load_u16_d16 v80, v68 offset:7424                        ; da981d00 50000044
	ds_load_u16_d16_hi v80, v68 offset:7568                     ; da9c1d90 50000044
	ds_load_u16_d16 v81, v68 offset:7712                        ; da981e20 51000044
	ds_load_u16_d16_hi v81, v68 offset:7856                     ; da9c1eb0 51000044
	ds_load_u16_d16 v82, v68 offset:8000                        ; da981f40 52000044
	ds_load_u16_d16_hi v82, v68 offset:8144                     ; da9c1fd0 52000044
	ds_load_u16_d16 v83, v68 offset:8288                        ; da982060 53000044
	ds_load_u16_d16_hi v83, v68 offset:8432                     ; da9c20f0 53000044
	ds_load_u16_d16 v84, v68 offset:8576                        ; da982180 54000044
	ds_load_u16_d16_hi v84, v68 offset:8720                     ; da9c2210 54000044
	ds_load_u16_d16 v85, v68 offset:8864                        ; da9822a0 55000044
	ds_load_u16_d16_hi v85, v68 offset:9008                     ; da9c2330 55000044
	ds_load_u16_d16 v86, v68 offset:9152                        ; da9823c0 56000044
	ds_load_u16_d16_hi v86, v68 offset:9296                     ; da9c2450 56000044
	ds_load_u16_d16 v87, v68 offset:9440                        ; da9824e0 57000044
	ds_load_u16_d16_hi v87, v68 offset:9584                     ; da9c2570 57000044
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[88:95], v[8:15], v[24:31], 0      ; cc404058 1a023108
	v_wmma_f32_16x16x16_f16 v[96:103], v[16:23], v[24:31], 0    ; cc404060 1a023110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_wmma_f32_16x16x16_f16 v[24:31], v[8:15], v[32:39], 0      ; cc404018 1a024108
	v_wmma_f32_16x16x16_f16 v[8:15], v[16:23], v[32:39], 0      ; cc404008 1a024110
	v_wmma_f32_16x16x16_f16 v[88:95], v[40:47], v[56:63], v[88:95] ; cc404058 1d627128
	v_wmma_f32_16x16x16_f16 v[96:103], v[48:55], v[56:63], v[96:103] ; cc404060 1d827130
	v_wmma_f32_16x16x16_f16 v[24:31], v[40:47], v[80:87], v[24:31] ; cc404018 1c62a128
	v_wmma_f32_16x16x16_f16 v[8:15], v[48:55], v[80:87], v[8:15] ; cc404008 1c22a130
	ds_store_2addr_stride64_b32 v70, v88, v89 offset1:2         ; d83c0200 00595846
	ds_store_2addr_stride64_b32 v72, v90, v91 offset0:4 offset1:6 ; d83c0604 005b5a48
	ds_store_2addr_stride64_b32 v72, v92, v93 offset0:8 offset1:10 ; d83c0a08 005d5c48
	ds_store_2addr_stride64_b32 v72, v94, v95 offset0:12 offset1:14 ; d83c0e0c 005f5e48
	ds_store_2addr_stride64_b32 v73, v24, v25 offset1:2         ; d83c0200 00191849
	ds_store_2addr_stride64_b32 v74, v26, v27 offset0:4 offset1:6 ; d83c0604 001b1a4a
	ds_store_2addr_stride64_b32 v74, v28, v29 offset0:8 offset1:10 ; d83c0a08 001d1c4a
	ds_store_2addr_stride64_b32 v74, v30, v31 offset0:12 offset1:14 ; d83c0e0c 001f1e4a
	ds_store_2addr_stride64_b32 v75, v96, v97 offset1:2         ; d83c0200 0061604b
	ds_store_2addr_stride64_b32 v76, v98, v99 offset0:4 offset1:6 ; d83c0604 0063624c
	ds_store_2addr_stride64_b32 v76, v100, v101 offset0:8 offset1:10 ; d83c0a08 0065644c
	ds_store_2addr_stride64_b32 v76, v102, v103 offset0:12 offset1:14 ; d83c0e0c 0067664c
	ds_store_2addr_stride64_b32 v65, v8, v9 offset1:2           ; d83c0200 00090841
	ds_store_2addr_stride64_b32 v71, v10, v11 offset0:4 offset1:6 ; d83c0604 000b0a47
	ds_store_2addr_stride64_b32 v71, v12, v13 offset0:8 offset1:10 ; d83c0a08 000d0c47
	ds_store_2addr_stride64_b32 v71, v14, v15 offset0:12 offset1:14 ; d83c0e0c 000f0e47
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_mov_b32 s0, exec_lo                                       ; be80007e
	s_nop 0                                                     ; bf800000
	(then repeated 3 times)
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
