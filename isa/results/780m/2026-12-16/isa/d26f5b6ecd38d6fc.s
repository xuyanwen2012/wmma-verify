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
	s_cbranch_scc0 BB20                                         ; bfa104ef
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
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b1
	v_min_u32_e32 v3, s1, v3                                    ; 26060601
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_mul_f32_e32 v4, 0x4f7ffffe, v4                            ; 100808ff 4f7ffffe
	v_cvt_u32_f32_e32 v4, v4                                    ; 7e080f04
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a1
	v_readfirstlane_b32 s7, v4                                  ; 7e0e0504
	s_mul_i32 s12, s16, s7                                      ; 960c0710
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
	v_lshrrev_b32_e32 v1, 5, v1                                 ; 32020285
	v_cndmask_b32_e32 v5, v5, v9, vcc_lo                        ; 020a1305
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a2
	v_lshlrev_b32_e32 v13, 1, v1                                ; 301a0281
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v10, 1, v5 ; ca600f03 030a0a81
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e32 vcc_lo, s8, v3                             ; 7c980608
	v_cmp_gt_u32_e64 s15, s9, v5                                ; d44c000f 00020a09
	s_and_b32 vcc_lo, s15, vcc_lo                               ; 8b6a6a0f
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e32 v12, 0, v5, vcc_lo                        ; 02180a80
	v_dual_cndmask_b32 v11, 0, v3 :: v_dual_add_nc_u32 v14, 1, v13 ; ca600680 0b0e1a81
	s_clause 0x1                                                ; bf850001
	image_load v[6:7], v[11:13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008060b
	image_load v[8:9], [v11, v12, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008080b 00000e0c
	v_add_nc_u32_e32 v15, 64, v0                                ; 4a1e00c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v16, 0x7f, v15                                ; 26201eff 0000007f
	v_and_b32_e32 v17, 31, v16                                  ; 3622209f
	v_lshrrev_b32_e32 v16, 5, v16                               ; 32202085
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_add_nc_u32_e32 v18, s11, v17                              ; 4a24220b
	v_lshlrev_b32_e32 v27, 1, v16                               ; 30362081
	v_min_u32_e32 v18, s1, v18                                  ; 26242401
	v_add_nc_u32_e32 v28, 1, v27                                ; 4a383681
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_hi_u32 v19, v18, s7                                   ; d72d0013 00000f12
	v_add_nc_u32_e32 v23, 1, v19                                ; 4a2e2681
	v_mul_lo_u32 v20, v19, s16                                  ; d72c0014 00002113
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_sub_nc_u32_e32 v18, v18, v20                              ; 4c242912
	v_cmp_le_u32_e64 s19, s16, v18                              ; d44b0013 00022410
	v_subrev_nc_u32_e32 v21, s16, v18                           ; 4e2a2410
	v_cndmask_b32_e64 v19, v19, v23, s19                        ; d5010013 004e2f13
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_cndmask_b32_e64 v18, v18, v21, s19                        ; d5010012 004e2b12
	v_add_nc_u32_e32 v24, 1, v19                                ; 4a302681
	v_subrev_nc_u32_e32 v22, s16, v18                           ; 4e2c2410
	v_cmp_le_u32_e64 s20, s16, v18                              ; d44b0014 00022410
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_cndmask_b32_e64 v18, v18, v22, s20                        ; d5010012 00522d12
	v_cndmask_b32_e64 v19, v19, v24, s20                        ; d5010013 00523113
	v_mul_lo_u32 v18, v18, s4                                   ; d72c0012 00000912
	v_mul_lo_u32 v19, v19, s0                                   ; d72c0013 00000113
	v_subrev_nc_u32_e32 v18, s6, v18                            ; 4e242406
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_subrev_nc_u32_e32 v19, s5, v19                            ; 4e262605
	v_cmp_gt_u32_e64 s21, s8, v18                               ; d44c0015 00022408
	v_cmp_gt_u32_e64 s22, s9, v19                               ; d44c0016 00022609
	s_and_b32 s22, s22, s21                                     ; 8b161516
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v25, 0, v18, s22                          ; d5010019 005a2480
	v_cndmask_b32_e64 v26, 0, v19, s22                          ; d501001a 005a2680
	s_clause 0x1                                                ; bf850001
	image_load v[10:11], v[25:27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080a19
	image_load v[20:21], [v25, v26, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081419 00001c1a
	s_movk_i32 s23, 0xff                                        ; b01700ff
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_min_u32_e32 v15, s23, v15                                 ; 261e1e17
	v_min_u32_e32 v29, s23, v0                                  ; 263a0017
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_and_b32_e32 v38, 3, v15                                   ; 364c1e83
	v_lshrrev_b32_e32 v37, 5, v15                               ; 324a1e85
	v_bfe_u32 v15, v15, 2, 3                                    ; d610000f 020d050f
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_lshrrev_b32_e32 v30, 5, v29                               ; 323c3a85
	v_and_b32_e32 v31, 3, v29                                   ; 363e3a83
	v_bfe_u32 v29, v29, 2, 3                                    ; d610001d 020d051d
	s_add_u32 s28, s18, -1                                      ; 801cc112
	v_lshl_add_u32 v37, v37, 2, v38                             ; d6460025 04990525
	v_lshl_add_u32 v39, v15, 1, s10                             ; d6460027 0029030f
	v_lshl_add_u32 v30, v30, 2, v31                             ; d646001e 047d051e
	v_lshl_add_u32 v32, v29, 1, s10                             ; d6460020 0029031d
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshrrev_b32_e32 v40, 2, v37                               ; 32504a82
	v_and_b32_e32 v42, 3, v37                                   ; 36544a83
	v_min_u32_e32 v41, s28, v39                                 ; 26524e1c
	v_add_nc_u32_e32 v39, 1, v39                                ; 4a4e4e81
	v_and_b32_e32 v35, 3, v30                                   ; 36463c83
	v_lshrrev_b32_e32 v33, 2, v30                               ; 32423c82
	v_min_u32_e32 v34, s28, v32                                 ; 2644401c
	v_add_nc_u32_e32 v32, 1, v32                                ; 4a404081
	v_mul_lo_u32 v40, v40, s18                                  ; d72c0028 00002528
	v_min_u32_e32 v39, s28, v39                                 ; 264e4e1c
	v_mul_lo_u32 v33, v33, s18                                  ; d72c0021 00002521
	v_min_u32_e32 v32, s28, v32                                 ; 2640401c
	v_add_lshl_u32 v43, v40, v41, 2                             ; d647002b 020a5328
	v_add_lshl_u32 v40, v40, v39, 2                             ; d6470028 020a4f28
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870244
	v_add_lshl_u32 v36, v33, v34, 2                             ; d6470024 020a4521
	v_add_lshl_u32 v33, v33, v32, 2                             ; d6470021 020a4121
	v_add_lshl_u32 v43, v43, v42, 3                             ; d647002b 020e552b
	v_add_lshl_u32 v40, v40, v42, 3                             ; d6470028 020e5528
	v_add_lshl_u32 v36, v36, v35, 3                             ; d6470024 020e4724
	v_add_lshl_u32 v33, v33, v35, 3                             ; d6470021 020e4721
	s_clause 0x3                                                ; bf850003
	buffer_load_b64 v[44:45], v36, s[24:27], 0 offen            ; e0540000 80462c24
	buffer_load_b64 v[46:47], v33, s[24:27], 0 offen            ; e0540000 80462e21
	buffer_load_b64 v[48:49], v43, s[24:27], 0 offen            ; e0540000 8046302b
	buffer_load_b64 v[50:51], v40, s[24:27], 0 offen            ; e0540000 80463228
	v_add_nc_u32_e32 v52, 0x80, v0                              ; 4a6800ff 00000080
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v52, s23, v52                                 ; 26686817
	v_lshrrev_b32_e32 v53, 5, v52                               ; 326a6885
	v_and_b32_e32 v54, 3, v52                                   ; 366c6883
	v_bfe_u32 v52, v52, 2, 3                                    ; d6100034 020d0534
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v53, v53, 2, v54                             ; d6460035 04d90535
	v_lshl_add_u32 v55, v52, 1, s10                             ; d6460037 00290334
	v_lshrrev_b32_e32 v56, 2, v53                               ; 32706a82
	v_and_b32_e32 v58, 3, v53                                   ; 36746a83
	v_min_u32_e32 v57, s28, v55                                 ; 26726e1c
	v_add_nc_u32_e32 v55, 1, v55                                ; 4a6e6e81
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870124
	v_mul_lo_u32 v56, v56, s18                                  ; d72c0038 00002538
	v_min_u32_e32 v55, s28, v55                                 ; 266e6e1c
	v_add_lshl_u32 v59, v56, v57, 2                             ; d647003b 020a7338
	v_add_lshl_u32 v56, v56, v55, 2                             ; d6470038 020a6f38
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b2
	v_add_lshl_u32 v59, v59, v58, 3                             ; d647003b 020e753b
	v_add_lshl_u32 v56, v56, v58, 3                             ; d6470038 020e7538
	v_add_nc_u32_e32 v64, 0xc0, v0                              ; 4a8000ff 000000c0
	v_min_u32_e32 v64, s23, v64                                 ; 26808017
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_and_b32_e32 v66, 3, v64                                   ; 36848083
	v_lshrrev_b32_e32 v65, 5, v64                               ; 32828085
	v_bfe_u32 v64, v64, 2, 3                                    ; d6100040 020d0540
	v_lshl_add_u32 v65, v65, 2, v66                             ; d6460041 05090541
	v_lshl_add_u32 v67, v64, 1, s10                             ; d6460043 00290340
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870242
	v_lshrrev_b32_e32 v68, 2, v65                               ; 32888282
	v_and_b32_e32 v70, 3, v65                                   ; 368c8283
	v_min_u32_e32 v69, s28, v67                                 ; 268a861c
	v_add_nc_u32_e32 v67, 1, v67                                ; 4a868681
	v_mul_lo_u32 v68, v68, s18                                  ; d72c0044 00002544
	v_min_u32_e32 v67, s28, v67                                 ; 2686861c
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_add_lshl_u32 v71, v68, v69, 2                             ; d6470047 020a8b44
	v_add_lshl_u32 v68, v68, v67, 2                             ; d6470044 020a8744
	v_add_lshl_u32 v71, v71, v70, 3                             ; d6470047 020e8d47
	v_add_lshl_u32 v68, v68, v70, 3                             ; d6470044 020e8d44
	s_clause 0x3                                                ; bf850003
	buffer_load_b64 v[60:61], v59, s[24:27], 0 offen            ; e0540000 80463c3b
	buffer_load_b64 v[62:63], v56, s[24:27], 0 offen            ; e0540000 80463e38
	buffer_load_b64 v[72:73], v71, s[24:27], 0 offen            ; e0540000 80464847
	buffer_load_b64 v[74:75], v68, s[24:27], 0 offen            ; e0540000 80464a44
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v17, 5, v17, v16                              ; d60b0011 04422285
	v_mad_u32_u24 v29, 9, v30, v29                              ; d60b001d 04763c89
	v_mad_u32_u24 v15, 9, v37, v15                              ; d60b000f 043e4a89
	v_mad_u32_u24 v52, 9, v53, v52                              ; d60b0034 04d26a89
	v_mad_u32_u24 v64, 9, v65, v64                              ; d60b0040 05028289
	v_mbcnt_lo_u32_b32 v82, -1, 0                               ; d71f0052 000100c1
	s_bfe_u32 s29, s13, 0x50014                                 ; 931dff0d 00050014
	v_lshlrev_b32_e32 v76, 4, v2                                ; 30980484
	v_lshlrev_b32_e32 v77, 4, v17                               ; 309a2284
	v_lshlrev_b32_e32 v78, 4, v29                               ; 309c3a84
	v_lshlrev_b32_e32 v79, 4, v15                               ; 309e1e84
	s_and_b32 s29, s29, 1                                       ; 8b1d811d
	s_bfe_u32 s13, s13, 0x40015                                 ; 930dff0d 00040015
	v_lshlrev_b32_e32 v80, 4, v52                               ; 30a06884
	v_lshlrev_b32_e32 v81, 4, v64                               ; 30a28084
	v_and_b32_e32 v83, 15, v82                                  ; 36a6a48f
	s_lshl_b32 s29, s29, 5                                      ; 841d851d
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_dual_cndmask_b32 v89, 0, v7 :: v_dual_cndmask_b32 v88, 0, v6 ; ca520e80 59580c80
	s_lshr_b32 s30, s29, 3                                      ; 851e831d
	s_add_u32 s31, s29, 16                                      ; 801f901d
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_dual_cndmask_b32 v91, 0, v9 :: v_dual_cndmask_b32 v90, 0, v8 ; ca521280 5b5a1080
	v_mul_u32_u24_e32 v84, 0x50, v83                            ; 16a8a6ff 00000050
	v_lshlrev_b32_e32 v85, 1, v83                               ; 30aaa681
	s_lshr_b32 s40, s31, 3                                      ; 8528831f
	ds_store_b128 v76, v[88:91]                                 ; db7c0000 0000584c
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_cndmask_b32_e64 v89, 0, v11, s22                          ; d5010059 005a1680
	v_cndmask_b32_e64 v88, 0, v10, s22                          ; d5010058 005a1480
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_cndmask_b32_e64 v91, 0, v21, s22                          ; d501005b 005a2a80
	v_cndmask_b32_e64 v90, 0, v20, s22                          ; d501005a 005a2880
	ds_store_b128 v77, v[88:91]                                 ; db7c0000 0000584d
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v78, v[44:47] offset:5120                     ; db7c1400 00002c4e
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v79, v[48:51] offset:5120                     ; db7c1400 0000304f
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v80, v[60:63] offset:5120                     ; db7c1400 00003c50
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v81, v[72:75] offset:5120                     ; db7c1400 00004851
	v_dual_mov_b32 v73, 0 :: v_dual_mov_b32 v72, 0              ; ca100080 49480080
	v_dual_mov_b32 v75, 0 :: v_dual_mov_b32 v74, 0              ; ca100080 4b4a0080
	v_dual_mov_b32 v77, 0 :: v_dual_mov_b32 v76, 0              ; ca100080 4d4c0080
	v_dual_mov_b32 v79, 0 :: v_dual_mov_b32 v78, 0              ; ca100080 4f4e0080
	v_dual_mov_b32 v89, 0 :: v_dual_mov_b32 v88, 0              ; ca100080 59580080
	v_dual_mov_b32 v91, 0 :: v_dual_mov_b32 v90, 0              ; ca100080 5b5a0080
	v_dual_mov_b32 v93, 0 :: v_dual_mov_b32 v92, 0              ; ca100080 5d5c0080
	s_mov_b64 s[0:1], 1                                         ; be800181
	v_dual_mov_b32 v95, 0 :: v_dual_mov_b32 v94, 0              ; ca100080 5f5e0080
	v_dual_mov_b32 v97, 0 :: v_dual_mov_b32 v96, 0              ; ca100080 61600080
	v_dual_mov_b32 v99, 0 :: v_dual_mov_b32 v98, 0              ; ca100080 63620080
	v_dual_mov_b32 v101, 0 :: v_dual_mov_b32 v100, 0            ; ca100080 65640080
	v_dual_mov_b32 v103, 0 :: v_dual_mov_b32 v102, 0            ; ca100080 67660080
	v_dual_mov_b32 v105, 0 :: v_dual_mov_b32 v104, 0            ; ca100080 69680080
	v_dual_mov_b32 v107, 0 :: v_dual_mov_b32 v106, 0            ; ca100080 6b6a0080
	v_dual_mov_b32 v109, 0 :: v_dual_mov_b32 v108, 0            ; ca100080 6d6c0080
	v_dual_mov_b32 v111, 0 :: v_dual_mov_b32 v110, 0            ; ca100080 6f6e0080
	s_branch BB2                                                ; bfa00002
BB4:
	s_mov_b32 s1, s0                                            ; be810000
	s_mov_b32 s0, s44                                           ; be80002c
BB2:
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_lshl_b32 s4, s0, 5                                        ; 84048500
	s_lshr_b32 s5, s4, 2                                        ; 85058204
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_mul_hi_u32 s6, s5, 0xcccccccd                             ; 9686ff05 cccccccd
	s_lshr_b32 s6, s6, 5                                        ; 85068506
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_mul_i32 s12, s6, 40                                       ; 960ca806
	s_mul_hi_u32 s14, s6, 0xaaaaaaab                            ; 968eff06 aaaaaaab
	s_sub_i32 s5, s5, s12                                       ; 81850c05
	s_lshr_b32 s15, s14, 1                                      ; 850f810e
	s_bitset0_b32 s14, 0                                        ; be8e1080
	s_mul_i32 s15, s15, 3                                       ; 960f830f
	v_add_nc_u32_e32 v4, s14, v5                                ; 4a080a0e
	s_sub_i32 s15, s6, s15                                      ; 818f0f06
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870119
	v_lshl_add_u32 v1, s15, 1, v3                               ; d6460001 040d020f
	v_cmp_gt_u32_e64 s19, s9, v4                                ; d44c0013 00020809
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1) ; bf8704b2
	v_cmp_gt_u32_e32 vcc_lo, s8, v1                             ; 7c980208
	s_and_b32 s19, s19, vcc_lo                                  ; 8b136a13
	s_cmp_lt_u32 s6, 9                                          ; bf0a8906
	s_cselect_b32 s20, -1, 0                                    ; 981480c1
	v_add_nc_u32_e32 v22, s5, v27                               ; 4a2c3605
	v_add_nc_u32_e32 v14, s14, v19                              ; 4a1c260e
	v_lshl_add_u32 v12, s15, 1, v18                             ; d646000c 0449020f
	s_and_b32 vcc_lo, s20, s19                                  ; 8b6a1314
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870249
	v_dual_cndmask_b32 v7, 0, v4 :: v_dual_add_nc_u32 v8, s5, v13 ; ca600880 07081a05
	v_add_nc_u32_e32 v23, 1, v22                                ; 4a2e2c81
	v_cmp_gt_u32_e64 s22, s9, v14                               ; d44c0016 00021c09
	v_cmp_gt_u32_e64 s21, s8, v12                               ; d44c0015 00021808
	v_dual_cndmask_b32 v6, 0, v1 :: v_dual_add_nc_u32 v9, 1, v8 ; ca600280 06081081
	s_and_b32 s22, s22, s21                                     ; 8b161516
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s20, s20, s22                                     ; 8b141614
	v_cndmask_b32_e64 v21, 0, v14, s20                          ; d5010015 00521c80
	v_cndmask_b32_e64 v20, 0, v12, s20                          ; d5010014 00521880
	s_clause 0x3                                                ; bf850003
	image_load v[10:11], v[6:8], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080a06
	image_load v[6:7], [v6, v7, v9], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080606 00000907
	image_load v[8:9], v[20:22], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080814
	image_load v[20:21], [v20, v21, v23], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081414 00001715
	v_add_nc_u32_e32 v24, s4, v30                               ; 4a303c04
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v25, 2, v24                               ; 32323082
	v_and_b32_e32 v24, 3, v24                                   ; 36303083
	v_add_nc_u32_e32 v28, s4, v37                               ; 4a384a04
	v_mul_lo_u32 v25, v25, s18                                  ; d72c0019 00002519
	v_lshrrev_b32_e32 v31, 2, v28                               ; 323e3882
	v_and_b32_e32 v28, 3, v28                                   ; 36383883
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_mul_lo_u32 v31, v31, s18                                  ; d72c001f 0000251f
	v_add_lshl_u32 v26, v25, v34, 2                             ; d647001a 020a4519
	v_add_lshl_u32 v25, v25, v32, 2                             ; d6470019 020a4119
	v_add_lshl_u32 v26, v26, v24, 3                             ; d647001a 020e311a
	v_add_lshl_u32 v25, v25, v24, 3                             ; d6470019 020e3119
	v_add_lshl_u32 v33, v31, v41, 2                             ; d6470021 020a531f
	v_add_nc_u32_e32 v35, s4, v53                               ; 4a466a04
	v_add_lshl_u32 v31, v31, v39, 2                             ; d647001f 020a4f1f
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c3
	v_add_lshl_u32 v33, v33, v28, 3                             ; d6470021 020e3921
	v_lshrrev_b32_e32 v36, 2, v35                               ; 32484682
	v_and_b32_e32 v35, 3, v35                                   ; 36464683
	v_add_lshl_u32 v31, v31, v28, 3                             ; d647001f 020e391f
	v_mul_lo_u32 v36, v36, s18                                  ; d72c0024 00002524
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v38, v36, v57, 2                             ; d6470026 020a7324
	v_add_lshl_u32 v36, v36, v55, 2                             ; d6470024 020a6f24
	v_add_lshl_u32 v38, v38, v35, 3                             ; d6470026 020e4726
	v_add_nc_u32_e32 v40, s4, v65                               ; 4a508204
	v_add_lshl_u32 v36, v36, v35, 3                             ; d6470024 020e4724
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v42, 2, v40                               ; 32545082
	v_and_b32_e32 v40, 3, v40                                   ; 36505083
	v_mul_lo_u32 v42, v42, s18                                  ; d72c002a 0000252a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v43, v42, v69, 2                             ; d647002b 020a8b2a
	v_add_lshl_u32 v42, v42, v67, 2                             ; d647002a 020a872a
	v_add_lshl_u32 v43, v43, v40, 3                             ; d647002b 020e512b
	v_add_lshl_u32 v42, v42, v40, 3                             ; d647002a 020e512a
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[44:45], v26, s[24:27], 0 offen            ; e0540000 80462c1a
	buffer_load_b64 v[46:47], v25, s[24:27], 0 offen            ; e0540000 80462e19
	buffer_load_b64 v[48:49], v33, s[24:27], 0 offen            ; e0540000 80463021
	buffer_load_b64 v[50:51], v31, s[24:27], 0 offen            ; e0540000 8046321f
	buffer_load_b64 v[60:61], v38, s[24:27], 0 offen            ; e0540000 80463c26
	buffer_load_b64 v[62:63], v36, s[24:27], 0 offen            ; e0540000 80463e24
	buffer_load_b64 v[112:113], v43, s[24:27], 0 offen          ; e0540000 8046702b
	buffer_load_b64 v[114:115], v42, s[24:27], 0 offen          ; e0540000 8046722a
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_and_b32 s1, s1, 1                                         ; 8b018101
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c9
	s_add_u32 s23, s1, s13                                      ; 80170d01
	s_mulk_i32 s1, 0x120                                        ; b8010120
	v_mad_u32_u24 v54, s23, 0xa00, v84                          ; d60b0036 0551fe17 00000a00
	s_add_u32 s28, s1, s30                                      ; 801c1e01
	v_lshl_add_u32 v56, s28, 4, v85                             ; d6460038 0555081c
	ds_load_b64 v[120:121], v54                                 ; d9d80000 78000036
	ds_load_b64 v[122:123], v54 offset:8                        ; d9d80008 7a000036
	ds_load_b64 v[124:125], v54 offset:16                       ; d9d80010 7c000036
	ds_load_b64 v[126:127], v54 offset:24                       ; d9d80018 7e000036
	ds_load_b64 v[128:129], v54 offset:1280                     ; d9d80500 80000036
	ds_load_b64 v[130:131], v54 offset:1288                     ; d9d80508 82000036
	ds_load_b64 v[132:133], v54 offset:1296                     ; d9d80510 84000036
	ds_load_b64 v[134:135], v54 offset:1304                     ; d9d80518 86000036
	ds_load_u16_d16 v136, v56 offset:5120                       ; da981400 88000038
	ds_load_u16_d16_hi v136, v56 offset:5264                    ; da9c1490 88000038
	ds_load_u16_d16 v137, v56 offset:5408                       ; da981520 89000038
	ds_load_u16_d16_hi v137, v56 offset:5552                    ; da9c15b0 89000038
	ds_load_u16_d16 v138, v56 offset:5696                       ; da981640 8a000038
	ds_load_u16_d16_hi v138, v56 offset:5840                    ; da9c16d0 8a000038
	ds_load_u16_d16 v139, v56 offset:5984                       ; da981760 8b000038
	ds_load_u16_d16_hi v139, v56 offset:6128                    ; da9c17f0 8b000038
	ds_load_u16_d16 v140, v56 offset:6272                       ; da981880 8c000038
	ds_load_u16_d16_hi v140, v56 offset:6416                    ; da9c1910 8c000038
	ds_load_u16_d16 v141, v56 offset:6560                       ; da9819a0 8d000038
	ds_load_u16_d16_hi v141, v56 offset:6704                    ; da9c1a30 8d000038
	ds_load_u16_d16 v142, v56 offset:6848                       ; da981ac0 8e000038
	ds_load_u16_d16_hi v142, v56 offset:6992                    ; da9c1b50 8e000038
	ds_load_u16_d16 v143, v56 offset:7136                       ; da981be0 8f000038
	ds_load_u16_d16_hi v143, v56 offset:7280                    ; da9c1c70 8f000038
	s_add_u32 s1, s1, s40                                       ; 80012801
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_lshl_add_u32 v58, s1, 4, v85                              ; d646003a 05550801
	ds_load_u16_d16 v144, v58 offset:5120                       ; da981400 9000003a
	ds_load_u16_d16_hi v144, v58 offset:5264                    ; da9c1490 9000003a
	ds_load_u16_d16 v145, v58 offset:5408                       ; da981520 9100003a
	ds_load_u16_d16_hi v145, v58 offset:5552                    ; da9c15b0 9100003a
	ds_load_u16_d16 v146, v58 offset:5696                       ; da981640 9200003a
	ds_load_u16_d16_hi v146, v58 offset:5840                    ; da9c16d0 9200003a
	ds_load_u16_d16 v147, v58 offset:5984                       ; da981760 9300003a
	ds_load_u16_d16_hi v147, v58 offset:6128                    ; da9c17f0 9300003a
	ds_load_u16_d16 v148, v58 offset:6272                       ; da981880 9400003a
	ds_load_u16_d16_hi v148, v58 offset:6416                    ; da9c1910 9400003a
	ds_load_u16_d16 v149, v58 offset:6560                       ; da9819a0 9500003a
	ds_load_u16_d16_hi v149, v58 offset:6704                    ; da9c1a30 9500003a
	ds_load_u16_d16 v150, v58 offset:6848                       ; da981ac0 9600003a
	ds_load_u16_d16_hi v150, v58 offset:6992                    ; da9c1b50 9600003a
	ds_load_u16_d16 v151, v58 offset:7136                       ; da981be0 9700003a
	ds_load_u16_d16_hi v151, v58 offset:7280                    ; da9c1c70 9700003a
	ds_load_b64 v[152:153], v54 offset:32                       ; d9d80020 98000036
	ds_load_b64 v[154:155], v54 offset:40                       ; d9d80028 9a000036
	ds_load_b64 v[156:157], v54 offset:48                       ; d9d80030 9c000036
	ds_load_b64 v[158:159], v54 offset:56                       ; d9d80038 9e000036
	ds_load_b64 v[160:161], v54 offset:1312                     ; d9d80520 a0000036
	ds_load_b64 v[162:163], v54 offset:1320                     ; d9d80528 a2000036
	ds_load_b64 v[164:165], v54 offset:1328                     ; d9d80530 a4000036
	ds_load_b64 v[166:167], v54 offset:1336                     ; d9d80538 a6000036
	ds_load_u16_d16 v168, v56 offset:7424                       ; da981d00 a8000038
	ds_load_u16_d16_hi v168, v56 offset:7568                    ; da9c1d90 a8000038
	ds_load_u16_d16 v169, v56 offset:7712                       ; da981e20 a9000038
	ds_load_u16_d16_hi v169, v56 offset:7856                    ; da9c1eb0 a9000038
	ds_load_u16_d16 v170, v56 offset:8000                       ; da981f40 aa000038
	ds_load_u16_d16_hi v170, v56 offset:8144                    ; da9c1fd0 aa000038
	ds_load_u16_d16 v171, v56 offset:8288                       ; da982060 ab000038
	ds_load_u16_d16_hi v171, v56 offset:8432                    ; da9c20f0 ab000038
	ds_load_u16_d16 v172, v56 offset:8576                       ; da982180 ac000038
	ds_load_u16_d16_hi v172, v56 offset:8720                    ; da9c2210 ac000038
	ds_load_u16_d16 v173, v56 offset:8864                       ; da9822a0 ad000038
	ds_load_u16_d16_hi v173, v56 offset:9008                    ; da9c2330 ad000038
	ds_load_u16_d16 v174, v56 offset:9152                       ; da9823c0 ae000038
	ds_load_u16_d16_hi v174, v56 offset:9296                    ; da9c2450 ae000038
	ds_load_u16_d16 v175, v56 offset:9440                       ; da9824e0 af000038
	ds_load_u16_d16_hi v175, v56 offset:9584                    ; da9c2570 af000038
	ds_load_u16_d16 v176, v58 offset:7424                       ; da981d00 b000003a
	ds_load_u16_d16_hi v176, v58 offset:7568                    ; da9c1d90 b000003a
	ds_load_u16_d16 v177, v58 offset:7712                       ; da981e20 b100003a
	ds_load_u16_d16_hi v177, v58 offset:7856                    ; da9c1eb0 b100003a
	ds_load_u16_d16 v178, v58 offset:8000                       ; da981f40 b200003a
	ds_load_u16_d16_hi v178, v58 offset:8144                    ; da9c1fd0 b200003a
	ds_load_u16_d16 v179, v58 offset:8288                       ; da982060 b300003a
	ds_load_u16_d16_hi v179, v58 offset:8432                    ; da9c20f0 b300003a
	ds_load_u16_d16 v180, v58 offset:8576                       ; da982180 b400003a
	ds_load_u16_d16_hi v180, v58 offset:8720                    ; da9c2210 b400003a
	ds_load_u16_d16 v181, v58 offset:8864                       ; da9822a0 b500003a
	ds_load_u16_d16_hi v181, v58 offset:9008                    ; da9c2330 b500003a
	ds_load_u16_d16 v182, v58 offset:9152                       ; da9823c0 b600003a
	ds_load_u16_d16_hi v182, v58 offset:9296                    ; da9c2450 b600003a
	ds_load_u16_d16 v183, v58 offset:9440                       ; da9824e0 b700003a
	ds_load_u16_d16_hi v183, v58 offset:9584                    ; da9c2570 b700003a
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[72:79], v[120:127], v[136:143], v[72:79] ; cc404048 1d231178
	v_wmma_f32_16x16x16_f16 v[88:95], v[128:135], v[136:143], v[88:95] ; cc404058 1d631180
	s_and_b32 s41, s0, 1                                        ; 8b298100
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[96:103], v[120:127], v[144:151], v[96:103] ; cc404060 1d832178
	v_wmma_f32_16x16x16_f16 v[104:111], v[128:135], v[144:151], v[104:111] ; cc404068 1da32180
	s_add_u32 s44, s0, 1                                        ; 802c8100
	s_mul_i32 s42, s41, 0xa0                                    ; 962aff29 000000a0
	s_mul_i32 s43, s41, 0x120                                   ; 962bff29 00000120
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_dual_cndmask_b32 v117, 0, v11 :: v_dual_cndmask_b32 v116, 0, v10 ; ca521680 75741480
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_dual_cndmask_b32 v119, 0, v7 :: v_dual_cndmask_b32 v118, 0, v6 ; ca520e80 77760c80
	s_cmp_ge_u32 s44, 45                                        ; bf09ad2c
	v_add_lshl_u32 v59, s42, v2, 4                              ; d647003b 0212042a
	v_add_lshl_u32 v66, s42, v17, 4                             ; d6470042 0212222a
	v_add_lshl_u32 v71, s43, v52, 4                             ; d6470047 0212682b
	v_add_lshl_u32 v80, s43, v64, 4                             ; d6470050 0212802b
	v_add_lshl_u32 v68, s43, v29, 4                             ; d6470044 02123a2b
	v_add_lshl_u32 v70, s43, v15, 4                             ; d6470046 02121e2b
	ds_store_b128 v59, v[116:119]                               ; db7c0000 0000743b
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_cndmask_b32_e64 v116, 0, v8, s20                          ; d5010074 00521080
	v_cndmask_b32_e64 v117, 0, v9, s20                          ; d5010075 00521280
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_cndmask_b32_e64 v118, 0, v20, s20                         ; d5010076 00522880
	v_cndmask_b32_e64 v119, 0, v21, s20                         ; d5010077 00522a80
	s_waitcnt lgkmcnt(17)                                       ; bf89fd17
	v_wmma_f32_16x16x16_f16 v[72:79], v[152:159], v[168:175], v[72:79] ; cc404048 1d235198
	v_wmma_f32_16x16x16_f16 v[88:95], v[160:167], v[168:175], v[88:95] ; cc404058 1d6351a0
	ds_store_b128 v66, v[116:119]                               ; db7c0000 00007442
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v68, v[44:47] offset:5120                     ; db7c1400 00002c44
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v70, v[48:51] offset:5120                     ; db7c1400 00003046
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v71, v[60:63] offset:5120                     ; db7c1400 00003c47
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v80, v[112:115] offset:5120                   ; db7c1400 00007050
	s_waitcnt lgkmcnt(6)                                        ; bf89fc67
	v_wmma_f32_16x16x16_f16 v[96:103], v[152:159], v[176:183], v[96:103] ; cc404060 1d836198
	v_wmma_f32_16x16x16_f16 v[104:111], v[160:167], v[176:183], v[104:111] ; cc404068 1da361a0
	s_cbranch_scc0 BB4                                          ; bfa1fe7f
BB5:
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_add_u32 s41, s41, s13                                     ; 80290d29
	s_add_u32 s30, s43, s30                                     ; 801e1e2b
	v_mad_u32_u24 v84, s41, 0xa00, v84                          ; d60b0054 0551fe29 00000a00
	v_lshl_add_u32 v1, s30, 4, v85                              ; d6460001 0555081e
	ds_load_b64 v[8:9], v84                                     ; d9d80000 08000054
	ds_load_b64 v[10:11], v84 offset:8                          ; d9d80008 0a000054
	ds_load_b64 v[12:13], v84 offset:16                         ; d9d80010 0c000054
	ds_load_b64 v[14:15], v84 offset:24                         ; d9d80018 0e000054
	ds_load_b64 v[16:17], v84 offset:1280                       ; d9d80500 10000054
	ds_load_b64 v[18:19], v84 offset:1288                       ; d9d80508 12000054
	ds_load_b64 v[20:21], v84 offset:1296                       ; d9d80510 14000054
	ds_load_b64 v[22:23], v84 offset:1304                       ; d9d80518 16000054
	ds_load_u16_d16 v24, v1 offset:5120                         ; da981400 18000001
	ds_load_u16_d16_hi v24, v1 offset:5264                      ; da9c1490 18000001
	ds_load_u16_d16 v25, v1 offset:5408                         ; da981520 19000001
	ds_load_u16_d16_hi v25, v1 offset:5552                      ; da9c15b0 19000001
	ds_load_u16_d16 v26, v1 offset:5696                         ; da981640 1a000001
	ds_load_u16_d16_hi v26, v1 offset:5840                      ; da9c16d0 1a000001
	ds_load_u16_d16 v27, v1 offset:5984                         ; da981760 1b000001
	ds_load_u16_d16_hi v27, v1 offset:6128                      ; da9c17f0 1b000001
	ds_load_u16_d16 v28, v1 offset:6272                         ; da981880 1c000001
	ds_load_u16_d16_hi v28, v1 offset:6416                      ; da9c1910 1c000001
	ds_load_u16_d16 v29, v1 offset:6560                         ; da9819a0 1d000001
	ds_load_u16_d16_hi v29, v1 offset:6704                      ; da9c1a30 1d000001
	ds_load_u16_d16 v30, v1 offset:6848                         ; da981ac0 1e000001
	ds_load_u16_d16_hi v30, v1 offset:6992                      ; da9c1b50 1e000001
	ds_load_u16_d16 v31, v1 offset:7136                         ; da981be0 1f000001
	ds_load_u16_d16_hi v31, v1 offset:7280                      ; da9c1c70 1f000001
	s_add_u32 s43, s43, s40                                     ; 802b282b
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_lshl_add_u32 v85, s43, 4, v85                             ; d6460055 0555082b
	ds_load_u16_d16 v32, v85 offset:5120                        ; da981400 20000055
	ds_load_u16_d16_hi v32, v85 offset:5264                     ; da9c1490 20000055
	ds_load_u16_d16 v33, v85 offset:5408                        ; da981520 21000055
	ds_load_u16_d16_hi v33, v85 offset:5552                     ; da9c15b0 21000055
	ds_load_u16_d16 v34, v85 offset:5696                        ; da981640 22000055
	ds_load_u16_d16_hi v34, v85 offset:5840                     ; da9c16d0 22000055
	ds_load_u16_d16 v35, v85 offset:5984                        ; da981760 23000055
	ds_load_u16_d16_hi v35, v85 offset:6128                     ; da9c17f0 23000055
	ds_load_u16_d16 v36, v85 offset:6272                        ; da981880 24000055
	ds_load_u16_d16_hi v36, v85 offset:6416                     ; da9c1910 24000055
	ds_load_u16_d16 v37, v85 offset:6560                        ; da9819a0 25000055
	ds_load_u16_d16_hi v37, v85 offset:6704                     ; da9c1a30 25000055
	ds_load_u16_d16 v38, v85 offset:6848                        ; da981ac0 26000055
	ds_load_u16_d16_hi v38, v85 offset:6992                     ; da9c1b50 26000055
	ds_load_u16_d16 v39, v85 offset:7136                        ; da981be0 27000055
	ds_load_u16_d16_hi v39, v85 offset:7280                     ; da9c1c70 27000055
	ds_load_b64 v[40:41], v84 offset:32                         ; d9d80020 28000054
	ds_load_b64 v[42:43], v84 offset:40                         ; d9d80028 2a000054
	ds_load_b64 v[44:45], v84 offset:48                         ; d9d80030 2c000054
	ds_load_b64 v[46:47], v84 offset:56                         ; d9d80038 2e000054
	ds_load_b64 v[48:49], v84 offset:1312                       ; d9d80520 30000054
	ds_load_b64 v[50:51], v84 offset:1320                       ; d9d80528 32000054
	ds_load_b64 v[52:53], v84 offset:1328                       ; d9d80530 34000054
	ds_load_b64 v[54:55], v84 offset:1336                       ; d9d80538 36000054
	ds_load_u16_d16 v56, v1 offset:7424                         ; da981d00 38000001
	ds_load_u16_d16_hi v56, v1 offset:7568                      ; da9c1d90 38000001
	ds_load_u16_d16 v57, v1 offset:7712                         ; da981e20 39000001
	ds_load_u16_d16_hi v57, v1 offset:7856                      ; da9c1eb0 39000001
	ds_load_u16_d16 v58, v1 offset:8000                         ; da981f40 3a000001
	ds_load_u16_d16_hi v58, v1 offset:8144                      ; da9c1fd0 3a000001
	ds_load_u16_d16 v59, v1 offset:8288                         ; da982060 3b000001
	ds_load_u16_d16_hi v59, v1 offset:8432                      ; da9c20f0 3b000001
	ds_load_u16_d16 v60, v1 offset:8576                         ; da982180 3c000001
	ds_load_u16_d16_hi v60, v1 offset:8720                      ; da9c2210 3c000001
	ds_load_u16_d16 v61, v1 offset:8864                         ; da9822a0 3d000001
	ds_load_u16_d16_hi v61, v1 offset:9008                      ; da9c2330 3d000001
	ds_load_u16_d16 v62, v1 offset:9152                         ; da9823c0 3e000001
	ds_load_u16_d16_hi v62, v1 offset:9296                      ; da9c2450 3e000001
	ds_load_u16_d16 v63, v1 offset:9440                         ; da9824e0 3f000001
	ds_load_u16_d16_hi v63, v1 offset:9584                      ; da9c2570 3f000001
	ds_load_u16_d16 v64, v85 offset:7424                        ; da981d00 40000055
	ds_load_u16_d16_hi v64, v85 offset:7568                     ; da9c1d90 40000055
	ds_load_u16_d16 v65, v85 offset:7712                        ; da981e20 41000055
	ds_load_u16_d16_hi v65, v85 offset:7856                     ; da9c1eb0 41000055
	ds_load_u16_d16 v66, v85 offset:8000                        ; da981f40 42000055
	ds_load_u16_d16_hi v66, v85 offset:8144                     ; da9c1fd0 42000055
	ds_load_u16_d16 v67, v85 offset:8288                        ; da982060 43000055
	ds_load_u16_d16_hi v67, v85 offset:8432                     ; da9c20f0 43000055
	ds_load_u16_d16 v68, v85 offset:8576                        ; da982180 44000055
	ds_load_u16_d16_hi v68, v85 offset:8720                     ; da9c2210 44000055
	ds_load_u16_d16 v69, v85 offset:8864                        ; da9822a0 45000055
	ds_load_u16_d16_hi v69, v85 offset:9008                     ; da9c2330 45000055
	ds_load_u16_d16 v70, v85 offset:9152                        ; da9823c0 46000055
	ds_load_u16_d16_hi v70, v85 offset:9296                     ; da9c2450 46000055
	ds_load_u16_d16 v71, v85 offset:9440                        ; da9824e0 47000055
	ds_load_u16_d16_hi v71, v85 offset:9584                     ; da9c2570 47000055
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[72:79], v[8:15], v[24:31], v[72:79] ; cc404048 1d223108
	v_wmma_f32_16x16x16_f16 v[88:95], v[16:23], v[24:31], v[88:95] ; cc404058 1d623110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_and_b32_e32 v82, -16, v82                                 ; 36a4a4d0
	v_lshlrev_b32_e32 v83, 2, v83                               ; 30a6a682
	s_lshl_b32 s13, s13, 10                                     ; 840d8a0d
	v_wmma_f32_16x16x16_f16 v[96:103], v[8:15], v[32:39], v[96:103] ; cc404060 1d824108
	v_wmma_f32_16x16x16_f16 v[104:111], v[16:23], v[32:39], v[104:111] ; cc404068 1da24110
	s_add_u32 s0, s13, s29                                      ; 80001d0d
	v_lshlrev_b32_e32 v3, 4, v82                                ; 3006a484
	v_wmma_f32_16x16x16_f16 v[72:79], v[40:47], v[56:63], v[72:79] ; cc404048 1d227128
	s_lshr_b32 s0, s0, 2                                        ; 85008200
	s_add_u32 s1, s13, s31                                      ; 80011f0d
	v_wmma_f32_16x16x16_f16 v[88:95], v[48:55], v[56:63], v[88:95] ; cc404058 1d627130
	v_add_lshl_u32 v2, s0, v82, 4                               ; d6470002 0212a400
	v_lshl_add_u32 v4, s0, 4, v3                                ; d6460004 040d0800
	s_lshr_b32 s1, s1, 2                                        ; 85018201
	s_addk_i32 s13, 0x400                                       ; b78d0400
	v_add_lshl_u32 v5, s1, v82, 4                               ; d6470005 0212a401
	v_lshl_add_u32 v6, s1, 4, v3                                ; d6460006 040d0801
	s_add_u32 s29, s13, s29                                     ; 801d1d0d
	v_add_nc_u32_e32 v2, v2, v83                                ; 4a04a702
	v_add_nc_u32_e32 v4, v4, v83                                ; 4a08a704
	s_lshr_b32 s29, s29, 2                                      ; 851d821d
	v_add_nc_u32_e32 v5, v5, v83                                ; 4a0aa705
	v_add_nc_u32_e32 v6, v6, v83                                ; 4a0ca706
	v_add_lshl_u32 v7, s29, v82, 4                              ; d6470007 0212a41d
	s_add_u32 s13, s13, s31                                     ; 800d1f0d
	v_wmma_f32_16x16x16_f16 v[96:103], v[40:47], v[64:71], v[96:103] ; cc404060 1d828128
	v_lshl_add_u32 v8, s29, 4, v3                               ; d6460008 040d081d
	v_wmma_f32_16x16x16_f16 v[104:111], v[48:55], v[64:71], v[104:111] ; cc404068 1da28130
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	v_add_nc_u32_e32 v7, v7, v83                                ; 4a0ea707
	v_add_nc_u32_e32 v8, v8, v83                                ; 4a10a708
	v_lshl_add_u32 v3, s13, 4, v3                               ; d6460003 040d080d
	v_add_lshl_u32 v82, s13, v82, 4                             ; d6470052 0212a40d
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_nc_u32_e32 v3, v3, v83                                ; 4a06a703
	v_add_nc_u32_e32 v82, v82, v83                              ; 4aa4a752
	ds_store_2addr_stride64_b32 v2, v72, v73 offset1:2          ; d83c0200 00494802
	ds_store_2addr_stride64_b32 v4, v74, v75 offset0:4 offset1:6 ; d83c0604 004b4a04
	ds_store_2addr_stride64_b32 v4, v76, v77 offset0:8 offset1:10 ; d83c0a08 004d4c04
	ds_store_2addr_stride64_b32 v4, v78, v79 offset0:12 offset1:14 ; d83c0e0c 004f4e04
	ds_store_2addr_stride64_b32 v5, v96, v97 offset1:2          ; d83c0200 00616005
	ds_store_2addr_stride64_b32 v6, v98, v99 offset0:4 offset1:6 ; d83c0604 00636206
	ds_store_2addr_stride64_b32 v6, v100, v101 offset0:8 offset1:10 ; d83c0a08 00656406
	ds_store_2addr_stride64_b32 v6, v102, v103 offset0:12 offset1:14 ; d83c0e0c 00676606
	ds_store_2addr_stride64_b32 v7, v88, v89 offset1:2          ; d83c0200 00595807
	ds_store_2addr_stride64_b32 v8, v90, v91 offset0:4 offset1:6 ; d83c0604 005b5a08
	ds_store_2addr_stride64_b32 v8, v92, v93 offset0:8 offset1:10 ; d83c0a08 005d5c08
	ds_store_2addr_stride64_b32 v8, v94, v95 offset0:12 offset1:14 ; d83c0e0c 005f5e08
	ds_store_2addr_stride64_b32 v82, v104, v105 offset1:2       ; d83c0200 00696852
	ds_store_2addr_stride64_b32 v3, v106, v107 offset0:4 offset1:6 ; d83c0604 006b6a03
	ds_store_2addr_stride64_b32 v3, v108, v109 offset0:8 offset1:10 ; d83c0a08 006d6c03
	ds_store_2addr_stride64_b32 v3, v110, v111 offset0:12 offset1:14 ; d83c0e0c 006f6e03
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_mov_b32 s0, exec_lo                                       ; be80007e
BB6:
	v_cmpx_le_u32_e32 0x200, v0                                 ; 7d9600ff 00000200
BB7:
	s_and_not1_b32 s0, s0, exec_lo                              ; 91007e00
	s_cbranch_scc0 BB20                                         ; bfa100f2
BB11:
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
	s_cbranch_execz BB17                                        ; bfa500dc
BB12:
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
BB17:
	s_mov_b32 exec_lo, s0                                       ; befe0000
	v_add_nc_u32_e32 v0, 64, v0                                 ; 4a0000c0
	s_branch BB6                                                ; bfa0ff0a
BB20:
	s_nop 0                                                     ; bf800000
	s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)                        ; bfb60003
	s_endpgm                                                    ; bfb00000
