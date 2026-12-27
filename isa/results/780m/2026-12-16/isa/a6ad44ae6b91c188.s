disasm:
BB0:
	s_mov_b32 s0, s3                                            ; be800003
	s_movk_i32 s3, 0x8000                                       ; b0038000
	s_load_b128 s[16:19], s[2:3], 0x140                         ; f4080401 f8000140
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_buffer_load_b128 s[16:19], s[16:19], null                 ; f4280408 f8000000
	s_mul_i32 s13, s13, s9                                      ; 960d090d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_add_u32 s12, s12, s13                                     ; 800c0d0c
	s_lshl_b32 s12, s12, 5                                      ; 840c850c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_mul_i32 s17, s16, s17                                     ; 96111110
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_cmp_lt_u32 s12, s17                                       ; bf0a110c
	s_cbranch_scc0 BB16                                         ; bfa10d28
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
	v_add_nc_u32_e32 v3, s12, v2                                ; 4a06040c
	v_lshrrev_b32_e32 v1, 5, v1                                 ; 32020285
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c2
	v_min_u32_e32 v3, s1, v3                                    ; 26060601
	v_lshlrev_b32_e32 v13, 1, v1                                ; 301a0281
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_mul_f32_e32 v4, 0x4f7ffffe, v4                            ; 100808ff 4f7ffffe
	v_cvt_u32_f32_e32 v4, v4                                    ; 7e080f04
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a1
	v_readfirstlane_b32 s10, v4                                 ; 7e140504
	s_mul_i32 s13, s16, s10                                     ; 960d0a10
	s_sub_i32 s13, 0, s13                                       ; 818d0d80
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_mul_hi_u32 s13, s10, s13                                  ; 968d0d0a
	s_add_u32 s10, s10, s13                                     ; 800a0d0a
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	v_mul_hi_u32 v5, v3, s10                                    ; d72d0005 00001503
	v_mul_lo_u32 v6, v5, s16                                    ; d72c0006 00002105
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_sub_nc_u32_e32 v3, v3, v6                                 ; 4c060d03
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_cndmask_b32_e32 v5, v5, v9, vcc_lo                        ; 020a1305
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870113
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v14, 1, v13 ; ca600f03 030e1a81
	v_add_nc_u32_e32 v10, 1, v5                                 ; 4a140a81
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_cmp_le_u32_e64 s15, s16, v3                               ; d44b000f 00020610
	v_cndmask_b32_e64 v3, v3, v8, s15                           ; d5010003 003e1103
	v_cndmask_b32_e64 v5, v5, v10, s15                          ; d5010005 003e1505
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e32 vcc_lo, s8, v3                             ; 7c980608
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a2
	v_cmp_gt_u32_e64 s19, s9, v5                                ; d44c0013 00020a09
	s_and_b32 s20, s19, vcc_lo                                  ; 8b146a13
	v_cndmask_b32_e64 v11, 0, v3, s20                           ; d501000b 00520680
	v_cndmask_b32_e64 v12, 0, v5, s20                           ; d501000c 00520a80
	s_clause 0x1                                                ; bf850001
	image_load v[6:7], v[11:13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008060b
	image_load v[8:9], [v11, v12, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008080b 00000e0c
	v_add_nc_u32_e32 v15, 64, v0                                ; 4a1e00c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v16, 0x7f, v15                                ; 26201eff 0000007f
	v_and_b32_e32 v17, 31, v16                                  ; 3622209f
	v_lshrrev_b32_e32 v16, 5, v16                               ; 32202085
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_add_nc_u32_e32 v18, s12, v17                              ; 4a24220c
	v_lshlrev_b32_e32 v27, 1, v16                               ; 30362081
	v_min_u32_e32 v18, s1, v18                                  ; 26242401
	v_add_nc_u32_e32 v28, 1, v27                                ; 4a383681
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_hi_u32 v19, v18, s10                                  ; d72d0013 00001512
	v_mul_lo_u32 v20, v19, s16                                  ; d72c0014 00002113
	v_add_nc_u32_e32 v23, 1, v19                                ; 4a2e2681
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_sub_nc_u32_e32 v18, v18, v20                              ; 4c242912
	v_cmp_le_u32_e64 s21, s16, v18                              ; d44b0015 00022410
	v_subrev_nc_u32_e32 v21, s16, v18                           ; 4e2a2410
	v_cndmask_b32_e64 v19, v19, v23, s21                        ; d5010013 00562f13
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_cndmask_b32_e64 v18, v18, v21, s21                        ; d5010012 00562b12
	v_add_nc_u32_e32 v24, 1, v19                                ; 4a302681
	v_subrev_nc_u32_e32 v22, s16, v18                           ; 4e2c2410
	v_cmp_le_u32_e64 s22, s16, v18                              ; d44b0016 00022410
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_cndmask_b32_e64 v18, v18, v22, s22                        ; d5010012 005a2d12
	v_cndmask_b32_e64 v19, v19, v24, s22                        ; d5010013 005a3113
	v_mul_lo_u32 v18, v18, s4                                   ; d72c0012 00000912
	v_mul_lo_u32 v19, v19, s0                                   ; d72c0013 00000113
	v_subrev_nc_u32_e32 v18, s6, v18                            ; 4e242406
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_subrev_nc_u32_e32 v19, s5, v19                            ; 4e262605
	v_cmp_gt_u32_e64 s23, s8, v18                               ; d44c0017 00022408
	v_cmp_gt_u32_e64 s28, s9, v19                               ; d44c001c 00022609
	s_and_b32 s29, s28, s23                                     ; 8b1d171c
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v25, 0, v18, s29                          ; d5010019 00762480
	v_cndmask_b32_e64 v26, 0, v19, s29                          ; d501001a 00762680
	s_clause 0x1                                                ; bf850001
	image_load v[10:11], v[25:27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080a19
	image_load v[20:21], [v25, v26, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081419 00001c1a
	s_movk_i32 s30, 0xff                                        ; b01e00ff
	s_lshl_b32 s11, s11, 6                                      ; 840b860b
	v_min_u32_e32 v15, s30, v15                                 ; 261e1e1e
	v_min_u32_e32 v29, s30, v0                                  ; 263a001e
	s_lshr_b32 s11, s11, 2                                      ; 850b820b
	s_add_u32 s18, s18, 3                                       ; 80128312
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_and_b32_e32 v38, 3, v15                                   ; 364c1e83
	v_lshrrev_b32_e32 v37, 5, v15                               ; 324a1e85
	v_bfe_u32 v15, v15, 2, 3                                    ; d610000f 020d050f
	v_lshrrev_b32_e32 v30, 5, v29                               ; 323c3a85
	v_and_b32_e32 v31, 3, v29                                   ; 363e3a83
	v_bfe_u32 v29, v29, 2, 3                                    ; d610001d 020d051d
	s_add_u32 s31, s18, -1                                      ; 801fc112
	v_lshl_add_u32 v37, v37, 2, v38                             ; d6460025 04990525
	v_lshl_add_u32 v39, v15, 1, s11                             ; d6460027 002d030f
	v_lshl_add_u32 v30, v30, 2, v31                             ; d646001e 047d051e
	v_lshl_add_u32 v32, v29, 1, s11                             ; d6460020 002d031d
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_and_b32_e32 v42, 3, v37                                   ; 36544a83
	v_lshrrev_b32_e32 v40, 2, v37                               ; 32504a82
	v_min_u32_e32 v41, s31, v39                                 ; 26524e1f
	v_add_nc_u32_e32 v39, 1, v39                                ; 4a4e4e81
	v_and_b32_e32 v35, 3, v30                                   ; 36463c83
	v_lshrrev_b32_e32 v33, 2, v30                               ; 32423c82
	v_min_u32_e32 v34, s31, v32                                 ; 2644401f
	v_add_nc_u32_e32 v32, 1, v32                                ; 4a404081
	v_mul_lo_u32 v40, v40, s18                                  ; d72c0028 00002528
	v_min_u32_e32 v39, s31, v39                                 ; 264e4e1f
	v_mul_lo_u32 v33, v33, s18                                  ; d72c0021 00002521
	v_min_u32_e32 v32, s31, v32                                 ; 2640401f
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
	s_movk_i32 s40, 0x80                                        ; b0280080
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	v_add_nc_u32_e32 v52, s40, v0                               ; 4a680028
	v_min_u32_e32 v52, s30, v52                                 ; 2668681e
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_lshrrev_b32_e32 v53, 5, v52                               ; 326a6885
	v_and_b32_e32 v54, 3, v52                                   ; 366c6883
	v_bfe_u32 v52, v52, 2, 3                                    ; d6100034 020d0534
	v_lshl_add_u32 v53, v53, 2, v54                             ; d6460035 04d90535
	v_lshl_add_u32 v55, v52, 1, s11                             ; d6460037 002d0334
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870242
	v_lshrrev_b32_e32 v56, 2, v53                               ; 32706a82
	v_and_b32_e32 v58, 3, v53                                   ; 36746a83
	v_min_u32_e32 v57, s31, v55                                 ; 26726e1f
	v_add_nc_u32_e32 v55, 1, v55                                ; 4a6e6e81
	v_mul_lo_u32 v56, v56, s18                                  ; d72c0038 00002538
	v_min_u32_e32 v55, s31, v55                                 ; 266e6e1f
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_add_lshl_u32 v59, v56, v57, 2                             ; d647003b 020a7338
	v_add_lshl_u32 v56, v56, v55, 2                             ; d6470038 020a6f38
	v_add_lshl_u32 v59, v59, v58, 3                             ; d647003b 020e753b
	v_add_lshl_u32 v56, v56, v58, 3                             ; d6470038 020e7538
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[60:61], v59, s[24:27], 0 offen            ; e0540000 80463c3b
	buffer_load_b64 v[62:63], v56, s[24:27], 0 offen            ; e0540000 80463e38
	s_movk_i32 s41, 0xc0                                        ; b02900c0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	v_add_nc_u32_e32 v64, s41, v0                               ; 4a800029
	v_min_u32_e32 v64, s30, v64                                 ; 2680801e
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_lshrrev_b32_e32 v65, 5, v64                               ; 32828085
	v_and_b32_e32 v66, 3, v64                                   ; 36848083
	v_bfe_u32 v64, v64, 2, 3                                    ; d6100040 020d0540
	v_lshl_add_u32 v65, v65, 2, v66                             ; d6460041 05090541
	v_lshl_add_u32 v67, v64, 1, s11                             ; d6460043 002d0340
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870242
	v_lshrrev_b32_e32 v68, 2, v65                               ; 32888282
	v_and_b32_e32 v70, 3, v65                                   ; 368c8283
	v_min_u32_e32 v69, s31, v67                                 ; 268a861f
	v_add_nc_u32_e32 v67, 1, v67                                ; 4a868681
	v_mul_lo_u32 v68, v68, s18                                  ; d72c0044 00002544
	v_min_u32_e32 v67, s31, v67                                 ; 2686861f
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_add_lshl_u32 v71, v68, v69, 2                             ; d6470047 020a8b44
	v_add_lshl_u32 v68, v68, v67, 2                             ; d6470044 020a8744
	v_add_lshl_u32 v71, v71, v70, 3                             ; d6470047 020e8d47
	v_add_lshl_u32 v68, v68, v70, 3                             ; d6470044 020e8d44
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[72:73], v71, s[24:27], 0 offen            ; e0540000 80464847
	buffer_load_b64 v[74:75], v68, s[24:27], 0 offen            ; e0540000 80464a44
	v_add_nc_u32_e32 v76, 1, v3                                 ; 4a980681
	v_add_nc_u32_e32 v79, 1, v18                                ; 4a9e2481
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_cmp_gt_u32_e64 s42, s8, v76                               ; d44c002a 00029808
	v_cmp_gt_u32_e64 s44, s8, v79                               ; d44c002c 00029e08
	s_and_b32 s43, s19, s42                                     ; 8b2b2a13
	s_and_b32 s45, s28, s44                                     ; 8b2d2c1c
	v_cndmask_b32_e64 v77, 0, v76, s43                          ; d501004d 00ae9880
	v_cndmask_b32_e64 v78, 0, v5, s43                           ; d501004e 00ae0a80
	v_cndmask_b32_e64 v25, 0, v79, s45                          ; d5010019 00b69e80
	v_cndmask_b32_e64 v26, 0, v19, s45                          ; d501001a 00b62680
	s_clause 0x3                                                ; bf850003
	image_load v[22:23], [v77, v78, v13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008164d 00000d4e
	image_load v[42:43], [v77, v78, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00082a4d 00000e4e
	image_load v[58:59], v[25:27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00083a19
	image_load v[24:25], [v25, v26, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081819 00001c1a
	v_add_nc_u32_e32 v80, 32, v30                               ; 4aa03ca0
	v_add_nc_u32_e32 v83, 32, v37                               ; 4aa64aa0
	v_add_nc_u32_e32 v86, 32, v53                               ; 4aac6aa0
	v_add_nc_u32_e32 v89, 32, v65                               ; 4ab282a0
	v_add_nc_u32_e32 v92, 2, v3                                 ; 4ab80682
	v_add_nc_u32_e32 v95, 2, v18                                ; 4abe2482
	v_lshrrev_b32_e32 v81, 2, v80                               ; 32a2a082
	v_and_b32_e32 v80, 3, v80                                   ; 36a0a083
	v_lshrrev_b32_e32 v84, 2, v83                               ; 32a8a682
	v_and_b32_e32 v83, 3, v83                                   ; 36a6a683
	v_lshrrev_b32_e32 v87, 2, v86                               ; 32aeac82
	v_and_b32_e32 v86, 3, v86                                   ; 36acac83
	v_lshrrev_b32_e32 v90, 2, v89                               ; 32b4b282
	v_and_b32_e32 v89, 3, v89                                   ; 36b2b283
	v_mul_lo_u32 v81, v81, s18                                  ; d72c0051 00002551
	v_mul_lo_u32 v84, v84, s18                                  ; d72c0054 00002554
	v_mul_lo_u32 v87, v87, s18                                  ; d72c0057 00002557
	v_mul_lo_u32 v90, v90, s18                                  ; d72c005a 0000255a
	v_add_lshl_u32 v82, v81, v34, 2                             ; d6470052 020a4551
	v_add_lshl_u32 v81, v81, v32, 2                             ; d6470051 020a4151
	v_add_lshl_u32 v85, v84, v41, 2                             ; d6470055 020a5354
	v_add_lshl_u32 v84, v84, v39, 2                             ; d6470054 020a4f54
	v_cmp_gt_u32_e64 s46, s8, v92                               ; d44c002e 0002b808
	v_add_lshl_u32 v88, v87, v57, 2                             ; d6470058 020a7357
	v_add_lshl_u32 v87, v87, v55, 2                             ; d6470057 020a6f57
	v_cmp_gt_u32_e64 s8, s8, v95                                ; d44c0008 0002be08
	v_add_lshl_u32 v82, v82, v80, 3                             ; d6470052 020ea152
	v_add_lshl_u32 v81, v81, v80, 3                             ; d6470051 020ea151
	v_add_lshl_u32 v91, v90, v69, 2                             ; d647005b 020a8b5a
	v_add_lshl_u32 v90, v90, v67, 2                             ; d647005a 020a875a
	v_add_lshl_u32 v85, v85, v83, 3                             ; d6470055 020ea755
	s_and_b32 s19, s19, s46                                     ; 8b132e13
	s_and_b32 s28, s28, s8                                      ; 8b1c081c
	v_cndmask_b32_e64 v94, 0, v5, s19                           ; d501005e 004e0a80
	v_cndmask_b32_e64 v93, 0, v92, s19                          ; d501005d 004eb880
	v_cndmask_b32_e64 v97, 0, v19, s28                          ; d5010061 00722680
	v_cndmask_b32_e64 v96, 0, v95, s28                          ; d5010060 0072be80
	s_clause 0x3                                                ; bf850003
	image_load v[70:71], [v93, v94, v13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008465d 00000d5e
	image_load v[98:99], [v93, v94, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008625d 00000e5e
	image_load v[100:101], [v96, v97, v27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00086460 00001b61
	image_load v[96:97], [v96, v97, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00086060 00001c61
	v_add_lshl_u32 v84, v84, v83, 3                             ; d6470054 020ea754
	v_add_lshl_u32 v88, v88, v86, 3                             ; d6470058 020ead58
	v_add_lshl_u32 v87, v87, v86, 3                             ; d6470057 020ead57
	v_add_nc_u32_e32 v102, 64, v30                              ; 4acc3cc0
	v_add_nc_u32_e32 v105, 64, v37                              ; 4ad24ac0
	v_add_lshl_u32 v91, v91, v89, 3                             ; d647005b 020eb35b
	v_add_lshl_u32 v90, v90, v89, 3                             ; d647005a 020eb35a
	v_add_nc_u32_e32 v108, 64, v53                              ; 4ad86ac0
	v_add_nc_u32_e32 v111, 64, v65                              ; 4ade82c0
	v_add_nc_u32_e32 v114, 1, v5                                ; 4ae40a81
	v_add_nc_u32_e32 v117, 1, v19                               ; 4aea2681
	v_lshrrev_b32_e32 v103, 2, v102                             ; 32cecc82
	v_and_b32_e32 v102, 3, v102                                 ; 36cccc83
	v_lshrrev_b32_e32 v106, 2, v105                             ; 32d4d282
	v_and_b32_e32 v105, 3, v105                                 ; 36d2d283
	v_lshrrev_b32_e32 v109, 2, v108                             ; 32dad882
	v_and_b32_e32 v108, 3, v108                                 ; 36d8d883
	v_lshrrev_b32_e32 v112, 2, v111                             ; 32e0de82
	v_and_b32_e32 v111, 3, v111                                 ; 36dede83
	v_mul_lo_u32 v103, v103, s18                                ; d72c0067 00002567
	v_mul_lo_u32 v106, v106, s18                                ; d72c006a 0000256a
	v_mul_lo_u32 v109, v109, s18                                ; d72c006d 0000256d
	v_mul_lo_u32 v112, v112, s18                                ; d72c0070 00002570
	v_add_lshl_u32 v104, v103, v34, 2                           ; d6470068 020a4567
	v_add_lshl_u32 v103, v103, v32, 2                           ; d6470067 020a4167
	v_add_lshl_u32 v107, v106, v41, 2                           ; d647006b 020a536a
	v_add_lshl_u32 v106, v106, v39, 2                           ; d647006a 020a4f6a
	v_cmp_gt_u32_e64 s47, s9, v114                              ; d44c002f 0002e409
	v_add_lshl_u32 v110, v109, v57, 2                           ; d647006e 020a736d
	v_add_lshl_u32 v109, v109, v55, 2                           ; d647006d 020a6f6d
	v_cmp_gt_u32_e64 s49, s9, v117                              ; d44c0031 0002ea09
	v_add_lshl_u32 v104, v104, v102, 3                          ; d6470068 020ecd68
	v_add_lshl_u32 v103, v103, v102, 3                          ; d6470067 020ecd67
	v_add_lshl_u32 v107, v107, v105, 3                          ; d647006b 020ed36b
	v_add_lshl_u32 v113, v112, v69, 2                           ; d6470071 020a8b70
	v_add_lshl_u32 v112, v112, v67, 2                           ; d6470070 020a8770
	s_and_b32 s48, s47, vcc_lo                                  ; 8b306a2f
	s_and_b32 s50, s49, s23                                     ; 8b321731
	v_cndmask_b32_e64 v115, 0, v3, s48                          ; d5010073 00c20680
	v_cndmask_b32_e64 v116, 0, v114, s48                        ; d5010074 00c2e480
	v_cndmask_b32_e64 v119, 0, v117, s50                        ; d5010077 00caea80
	v_cndmask_b32_e64 v118, 0, v18, s50                         ; d5010076 00ca2480
	s_clause 0x3                                                ; bf850003
	image_load v[120:121], [v115, v116, v13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00087873 00000d74
	image_load v[122:123], [v115, v116, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00087a73 00000e74
	image_load v[124:125], [v118, v119, v27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00087c76 00001b77
	image_load v[118:119], [v118, v119, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00087676 00001c77
	v_add_lshl_u32 v106, v106, v105, 3                          ; d647006a 020ed36a
	v_add_lshl_u32 v110, v110, v108, 3                          ; d647006e 020ed96e
	v_add_lshl_u32 v109, v109, v108, 3                          ; d647006d 020ed96d
	s_movk_i32 s51, 0x60                                        ; b0330060
	v_add_lshl_u32 v113, v113, v111, 3                          ; d6470071 020edf71
	v_add_lshl_u32 v112, v112, v111, 3                          ; d6470070 020edf70
	v_add_nc_u32_e32 v132, s51, v53                             ; 4b086a33
	v_add_nc_u32_e32 v126, s51, v30                             ; 4afc3c33
	v_add_nc_u32_e32 v129, s51, v37                             ; 4b024a33
	v_add_nc_u32_e32 v135, s51, v65                             ; 4b0e8233
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshrrev_b32_e32 v133, 2, v132                             ; 330b0882
	v_and_b32_e32 v132, 3, v132                                 ; 37090883
	v_lshrrev_b32_e32 v127, 2, v126                             ; 32fefc82
	v_and_b32_e32 v126, 3, v126                                 ; 36fcfc83
	v_lshrrev_b32_e32 v130, 2, v129                             ; 33050282
	v_and_b32_e32 v129, 3, v129                                 ; 37030283
	v_lshrrev_b32_e32 v136, 2, v135                             ; 33110e82
	v_and_b32_e32 v135, 3, v135                                 ; 370f0e83
	v_mul_lo_u32 v133, v133, s18                                ; d72c0085 00002585
	v_mul_lo_u32 v127, v127, s18                                ; d72c007f 0000257f
	v_mul_lo_u32 v130, v130, s18                                ; d72c0082 00002582
	v_mul_lo_u32 v136, v136, s18                                ; d72c0088 00002588
	v_add_lshl_u32 v134, v133, v57, 2                           ; d6470086 020a7385
	v_add_lshl_u32 v133, v133, v55, 2                           ; d6470085 020a6f85
	v_add_lshl_u32 v128, v127, v34, 2                           ; d6470080 020a457f
	v_add_lshl_u32 v127, v127, v32, 2                           ; d647007f 020a417f
	v_add_lshl_u32 v131, v130, v41, 2                           ; d6470083 020a5382
	v_add_lshl_u32 v130, v130, v39, 2                           ; d6470082 020a4f82
	v_add_lshl_u32 v134, v134, v132, 3                          ; d6470086 020f0986
	v_add_lshl_u32 v133, v133, v132, 3                          ; d6470085 020f0985
	v_add_lshl_u32 v137, v136, v69, 2                           ; d6470089 020a8b88
	v_add_lshl_u32 v128, v128, v126, 3                          ; d6470080 020efd80
	v_add_lshl_u32 v136, v136, v67, 2                           ; d6470088 020a8788
	v_add_lshl_u32 v127, v127, v126, 3                          ; d647007f 020efd7f
	v_add_lshl_u32 v131, v131, v129, 3                          ; d6470083 020f0383
	v_add_lshl_u32 v130, v130, v129, 3                          ; d6470082 020f0382
	v_add_lshl_u32 v137, v137, v135, 3                          ; d6470089 020f0f89
	v_add_lshl_u32 v136, v136, v135, 3                          ; d6470088 020f0f88
	s_clause 0x17                                               ; bf850017
	buffer_load_b64 v[140:141], v82, s[24:27], 0 offen          ; e0540000 80468c52
	buffer_load_b64 v[142:143], v81, s[24:27], 0 offen          ; e0540000 80468e51
	buffer_load_b64 v[80:81], v85, s[24:27], 0 offen            ; e0540000 80465055
	buffer_load_b64 v[82:83], v84, s[24:27], 0 offen            ; e0540000 80465254
	buffer_load_b64 v[144:145], v88, s[24:27], 0 offen          ; e0540000 80469058
	buffer_load_b64 v[146:147], v87, s[24:27], 0 offen          ; e0540000 80469257
	buffer_load_b64 v[84:85], v91, s[24:27], 0 offen            ; e0540000 8046545b
	buffer_load_b64 v[86:87], v90, s[24:27], 0 offen            ; e0540000 8046565a
	buffer_load_b64 v[88:89], v104, s[24:27], 0 offen           ; e0540000 80465868
	buffer_load_b64 v[90:91], v103, s[24:27], 0 offen           ; e0540000 80465a67
	buffer_load_b64 v[148:149], v107, s[24:27], 0 offen         ; e0540000 8046946b
	buffer_load_b64 v[150:151], v106, s[24:27], 0 offen         ; e0540000 8046966a
	buffer_load_b64 v[104:105], v110, s[24:27], 0 offen         ; e0540000 8046686e
	buffer_load_b64 v[106:107], v109, s[24:27], 0 offen         ; e0540000 80466a6d
	buffer_load_b64 v[108:109], v113, s[24:27], 0 offen         ; e0540000 80466c71
	buffer_load_b64 v[110:111], v112, s[24:27], 0 offen         ; e0540000 80466e70
	buffer_load_b64 v[152:153], v128, s[24:27], 0 offen         ; e0540000 80469880
	buffer_load_b64 v[154:155], v127, s[24:27], 0 offen         ; e0540000 80469a7f
	buffer_load_b64 v[156:157], v131, s[24:27], 0 offen         ; e0540000 80469c83
	buffer_load_b64 v[158:159], v130, s[24:27], 0 offen         ; e0540000 80469e82
	buffer_load_b64 v[128:129], v134, s[24:27], 0 offen         ; e0540000 80468086
	buffer_load_b64 v[130:131], v133, s[24:27], 0 offen         ; e0540000 80468285
	buffer_load_b64 v[132:133], v137, s[24:27], 0 offen         ; e0540000 80468489
	buffer_load_b64 v[134:135], v136, s[24:27], 0 offen         ; e0540000 80468688
	s_and_b32 s52, s47, s42                                     ; 8b342a2f
	s_and_b32 s53, s49, s44                                     ; 8b352c31
	v_cndmask_b32_e64 v138, 0, v76, s52                         ; d501008a 00d29880
	v_cndmask_b32_e64 v139, 0, v114, s52                        ; d501008b 00d2e480
	v_cndmask_b32_e64 v161, 0, v117, s53                        ; d50100a1 00d6ea80
	v_cndmask_b32_e64 v160, 0, v79, s53                         ; d50100a0 00d69e80
	s_clause 0x3                                                ; bf850003
	image_load v[102:103], [v138, v139, v13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008668a 00000d8b
	image_load v[112:113], [v138, v139, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008708a 00000e8b
	image_load v[126:127], [v160, v161, v27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00087ea0 00001ba1
	image_load v[136:137], [v160, v161, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 000888a0 00001ca1
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v17, 5, v17, v16                              ; d60b0011 04422285
	v_mad_u32_u24 v29, 9, v30, v29                              ; d60b001d 04763c89
	v_mad_u32_u24 v52, 9, v53, v52                              ; d60b0034 04d26a89
	v_mad_u32_u24 v15, 9, v37, v15                              ; d60b000f 043e4a89
	v_mad_u32_u24 v64, 9, v65, v64                              ; d60b0040 05028289
	v_mbcnt_lo_u32_b32 v162, -1, 0                              ; d71f00a2 000100c1
	s_bfe_u32 s54, s14, 0x40015                                 ; 9336ff0e 00040015
	s_bfe_u32 s14, s14, 0x50014                                 ; 930eff0e 00050014
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_lshlrev_b32_e32 v17, 4, v17                               ; 30222284
	v_lshlrev_b32_e32 v29, 4, v29                               ; 303a3a84
	v_lshlrev_b32_e32 v52, 4, v52                               ; 30686884
	s_mul_i32 s55, s54, 0xa00                                   ; 9637ff36 00000a00
	v_lshlrev_b32_e32 v15, 4, v15                               ; 301e1e84
	s_and_b32 s14, s14, 1                                       ; 8b0e810e
	s_waitcnt vmcnt(51)                                         ; bf89cff7
	v_cndmask_b32_e64 v168, 0, v6, s20                          ; d50100a8 00520c80
	v_lshlrev_b32_e32 v64, 4, v64                               ; 30808084
	v_cndmask_b32_e64 v169, 0, v7, s20                          ; d50100a9 00520e80
	v_and_b32_e32 v163, 15, v162                                ; 3747448f
	s_waitcnt vmcnt(50)                                         ; bf89cbf7
	v_cndmask_b32_e64 v170, 0, v8, s20                          ; d50100aa 00521080
	v_cndmask_b32_e64 v171, 0, v9, s20                          ; d50100ab 00521280
	s_lshl_b32 s14, s14, 5                                      ; 840e850e
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_lshlrev_b32_e32 v165, 1, v163                             ; 314b4681
	s_lshr_b32 s56, s14, 3                                      ; 8538830e
	s_add_u32 s57, s14, 16                                      ; 8039900e
	v_mad_u32_u24 v164, 0x50, v163, s55                         ; d60b00a4 00df46ff 00000050
	s_lshr_b32 s58, s57, 3                                      ; 853a8339
	v_lshl_add_u32 v166, s56, 4, v165                           ; d64600a6 06950838
	v_lshl_add_u32 v165, s58, 4, v165                           ; d64600a5 0695083a
	ds_store_b128 v2, v[168:171]                                ; db7c0000 0000a802
	s_waitcnt vmcnt(49)                                         ; bf89c7f7
	v_cndmask_b32_e64 v168, 0, v10, s29                         ; d50100a8 00761480
	v_cndmask_b32_e64 v169, 0, v11, s29                         ; d50100a9 00761680
	s_waitcnt vmcnt(48)                                         ; bf89c3f7
	v_cndmask_b32_e64 v170, 0, v20, s29                         ; d50100aa 00762880
	v_cndmask_b32_e64 v171, 0, v21, s29                         ; d50100ab 00762a80
	ds_store_b128 v17, v[168:171]                               ; db7c0000 0000a811
	s_waitcnt vmcnt(46)                                         ; bf89bbf7
	ds_store_b128 v29, v[44:47] offset:5120                     ; db7c1400 00002c1d
	s_waitcnt vmcnt(44)                                         ; bf89b3f7
	ds_store_b128 v15, v[48:51] offset:5120                     ; db7c1400 0000300f
	s_waitcnt vmcnt(42)                                         ; bf89abf7
	ds_store_b128 v52, v[60:63] offset:5120                     ; db7c1400 00003c34
	v_add_nc_u32_e32 v167, s40, v30                             ; 4b4e3c28
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v168, 2, v167                             ; 33514e82
	v_mul_lo_u32 v168, v168, s18                                ; d72c00a8 000025a8
	s_waitcnt vmcnt(40)                                         ; bf89a3f7
	ds_store_b128 v64, v[72:75] offset:5120                     ; db7c1400 00004840
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[176:177], v164                                ; d9d80000 b00000a4
	ds_load_b64 v[178:179], v164 offset:8                       ; d9d80008 b20000a4
	ds_load_b64 v[180:181], v164 offset:16                      ; d9d80010 b40000a4
	ds_load_b64 v[182:183], v164 offset:24                      ; d9d80018 b60000a4
	ds_load_b64 v[184:185], v164 offset:1280                    ; d9d80500 b80000a4
	ds_load_b64 v[186:187], v164 offset:1288                    ; d9d80508 ba0000a4
	ds_load_b64 v[188:189], v164 offset:1296                    ; d9d80510 bc0000a4
	ds_load_b64 v[190:191], v164 offset:1304                    ; d9d80518 be0000a4
	ds_load_u16_d16 v192, v166 offset:5120                      ; da981400 c00000a6
	ds_load_u16_d16_hi v192, v166 offset:5264                   ; da9c1490 c00000a6
	ds_load_u16_d16 v193, v166 offset:5408                      ; da981520 c10000a6
	ds_load_u16_d16_hi v193, v166 offset:5552                   ; da9c15b0 c10000a6
	ds_load_u16_d16 v194, v166 offset:5696                      ; da981640 c20000a6
	ds_load_u16_d16_hi v194, v166 offset:5840                   ; da9c16d0 c20000a6
	ds_load_u16_d16 v195, v166 offset:5984                      ; da981760 c30000a6
	ds_load_u16_d16_hi v195, v166 offset:6128                   ; da9c17f0 c30000a6
	ds_load_u16_d16 v196, v166 offset:6272                      ; da981880 c40000a6
	ds_load_u16_d16_hi v196, v166 offset:6416                   ; da9c1910 c40000a6
	ds_load_u16_d16 v197, v166 offset:6560                      ; da9819a0 c50000a6
	ds_load_u16_d16_hi v197, v166 offset:6704                   ; da9c1a30 c50000a6
	ds_load_u16_d16 v198, v166 offset:6848                      ; da981ac0 c60000a6
	ds_load_u16_d16_hi v198, v166 offset:6992                   ; da9c1b50 c60000a6
	ds_load_u16_d16 v199, v166 offset:7136                      ; da981be0 c70000a6
	ds_load_u16_d16_hi v199, v166 offset:7280                   ; da9c1c70 c70000a6
	ds_load_u16_d16 v200, v165 offset:5120                      ; da981400 c80000a5
	ds_load_u16_d16_hi v200, v165 offset:5264                   ; da9c1490 c80000a5
	ds_load_u16_d16 v201, v165 offset:5408                      ; da981520 c90000a5
	ds_load_u16_d16_hi v201, v165 offset:5552                   ; da9c15b0 c90000a5
	ds_load_u16_d16 v202, v165 offset:5696                      ; da981640 ca0000a5
	ds_load_u16_d16_hi v202, v165 offset:5840                   ; da9c16d0 ca0000a5
	ds_load_u16_d16 v203, v165 offset:5984                      ; da981760 cb0000a5
	ds_load_u16_d16_hi v203, v165 offset:6128                   ; da9c17f0 cb0000a5
	ds_load_u16_d16 v204, v165 offset:6272                      ; da981880 cc0000a5
	ds_load_u16_d16_hi v204, v165 offset:6416                   ; da9c1910 cc0000a5
	ds_load_u16_d16 v205, v165 offset:6560                      ; da9819a0 cd0000a5
	ds_load_u16_d16_hi v205, v165 offset:6704                   ; da9c1a30 cd0000a5
	ds_load_u16_d16 v206, v165 offset:6848                      ; da981ac0 ce0000a5
	ds_load_u16_d16_hi v206, v165 offset:6992                   ; da9c1b50 ce0000a5
	ds_load_u16_d16 v207, v165 offset:7136                      ; da981be0 cf0000a5
	ds_load_u16_d16_hi v207, v165 offset:7280                   ; da9c1c70 cf0000a5
	ds_load_b64 v[208:209], v164 offset:32                      ; d9d80020 d00000a4
	ds_load_b64 v[210:211], v164 offset:40                      ; d9d80028 d20000a4
	ds_load_b64 v[212:213], v164 offset:48                      ; d9d80030 d40000a4
	ds_load_b64 v[214:215], v164 offset:56                      ; d9d80038 d60000a4
	ds_load_b64 v[216:217], v164 offset:1312                    ; d9d80520 d80000a4
	ds_load_b64 v[218:219], v164 offset:1320                    ; d9d80528 da0000a4
	ds_load_b64 v[220:221], v164 offset:1328                    ; d9d80530 dc0000a4
	ds_load_b64 v[222:223], v164 offset:1336                    ; d9d80538 de0000a4
	ds_load_u16_d16 v224, v166 offset:7424                      ; da981d00 e00000a6
	ds_load_u16_d16_hi v224, v166 offset:7568                   ; da9c1d90 e00000a6
	ds_load_u16_d16 v225, v166 offset:7712                      ; da981e20 e10000a6
	ds_load_u16_d16_hi v225, v166 offset:7856                   ; da9c1eb0 e10000a6
	ds_load_u16_d16 v226, v166 offset:8000                      ; da981f40 e20000a6
	ds_load_u16_d16_hi v226, v166 offset:8144                   ; da9c1fd0 e20000a6
	ds_load_u16_d16 v227, v166 offset:8288                      ; da982060 e30000a6
	ds_load_u16_d16_hi v227, v166 offset:8432                   ; da9c20f0 e30000a6
	ds_load_u16_d16 v228, v166 offset:8576                      ; da982180 e40000a6
	ds_load_u16_d16_hi v228, v166 offset:8720                   ; da9c2210 e40000a6
	ds_load_u16_d16 v229, v166 offset:8864                      ; da9822a0 e50000a6
	ds_load_u16_d16_hi v229, v166 offset:9008                   ; da9c2330 e50000a6
	ds_load_u16_d16 v230, v166 offset:9152                      ; da9823c0 e60000a6
	ds_load_u16_d16_hi v230, v166 offset:9296                   ; da9c2450 e60000a6
	ds_load_u16_d16 v231, v166 offset:9440                      ; da9824e0 e70000a6
	ds_load_u16_d16_hi v231, v166 offset:9584                   ; da9c2570 e70000a6
	ds_load_u16_d16 v232, v165 offset:7424                      ; da981d00 e80000a5
	ds_load_u16_d16_hi v232, v165 offset:7568                   ; da9c1d90 e80000a5
	ds_load_u16_d16 v233, v165 offset:7712                      ; da981e20 e90000a5
	ds_load_u16_d16_hi v233, v165 offset:7856                   ; da9c1eb0 e90000a5
	ds_load_u16_d16 v234, v165 offset:8000                      ; da981f40 ea0000a5
	ds_load_u16_d16_hi v234, v165 offset:8144                   ; da9c1fd0 ea0000a5
	ds_load_u16_d16 v235, v165 offset:8288                      ; da982060 eb0000a5
	ds_load_u16_d16_hi v235, v165 offset:8432                   ; da9c20f0 eb0000a5
	ds_load_u16_d16 v236, v165 offset:8576                      ; da982180 ec0000a5
	ds_load_u16_d16_hi v236, v165 offset:8720                   ; da9c2210 ec0000a5
	ds_load_u16_d16 v237, v165 offset:8864                      ; da9822a0 ed0000a5
	ds_load_u16_d16_hi v237, v165 offset:9008                   ; da9c2330 ed0000a5
	ds_load_u16_d16 v238, v165 offset:9152                      ; da9823c0 ee0000a5
	ds_load_u16_d16_hi v238, v165 offset:9296                   ; da9c2450 ee0000a5
	ds_load_u16_d16 v239, v165 offset:9440                      ; da9824e0 ef0000a5
	ds_load_u16_d16_hi v239, v165 offset:9584                   ; da9c2570 ef0000a5
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[240:247], v[176:183], v[192:199], 0 ; cc4040f0 1a0381b0
	v_wmma_f32_16x16x16_f16 v[248:255], v[184:191], v[192:199], 0 ; cc4040f8 1a0381b8
	s_waitcnt vmcnt(39)                                         ; bf899ff7
	v_cndmask_b32_e64 v8, 0, v22, s43                           ; d5010008 00ae2c80
	v_cndmask_b32_e64 v9, 0, v23, s43                           ; d5010009 00ae2e80
	s_waitcnt vmcnt(38)                                         ; bf899bf7
	v_cndmask_b32_e64 v10, 0, v42, s43                          ; d501000a 00ae5480
	v_cndmask_b32_e64 v11, 0, v43, s43                          ; d501000b 00ae5680
	ds_store_b128 v2, v[8:11] offset:2560                       ; db7c0a00 00000802
	s_waitcnt vmcnt(37)                                         ; bf8997f7
	v_cndmask_b32_e64 v8, 0, v58, s45                           ; d5010008 00b67480
	v_cndmask_b32_e64 v9, 0, v59, s45                           ; d5010009 00b67680
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[192:199], v[176:183], v[200:207], 0 ; cc4040c0 1a0391b0
	v_wmma_f32_16x16x16_f16 v[176:183], v[184:191], v[200:207], 0 ; cc4040b0 1a0391b8
	s_waitcnt vmcnt(36)                                         ; bf8993f7
	v_cndmask_b32_e64 v10, 0, v24, s45                          ; d501000a 00b63080
	v_cndmask_b32_e64 v11, 0, v25, s45                          ; d501000b 00b63280
	ds_store_b128 v17, v[8:11] offset:2560                      ; db7c0a00 00000811
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v29, v[140:143] offset:9728                   ; db7c2600 00008c1d
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v15, v[80:83] offset:9728                     ; db7c2600 0000500f
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	ds_store_b128 v52, v[144:147] offset:9728                   ; db7c2600 00009034
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	ds_store_b128 v64, v[84:87] offset:9728                     ; db7c2600 00005440
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[80:81], v164 offset:2560                      ; d9d80a00 500000a4
	ds_load_b64 v[82:83], v164 offset:2568                      ; d9d80a08 520000a4
	ds_load_b64 v[84:85], v164 offset:2576                      ; d9d80a10 540000a4
	ds_load_b64 v[86:87], v164 offset:2584                      ; d9d80a18 560000a4
	ds_load_b64 v[184:185], v164 offset:3840                    ; d9d80f00 b80000a4
	ds_load_b64 v[186:187], v164 offset:3848                    ; d9d80f08 ba0000a4
	ds_load_b64 v[188:189], v164 offset:3856                    ; d9d80f10 bc0000a4
	ds_load_b64 v[190:191], v164 offset:3864                    ; d9d80f18 be0000a4
	ds_load_u16_d16 v200, v166 offset:9728                      ; da982600 c80000a6
	ds_load_u16_d16_hi v200, v166 offset:9872                   ; da9c2690 c80000a6
	ds_load_u16_d16 v201, v166 offset:10016                     ; da982720 c90000a6
	ds_load_u16_d16_hi v201, v166 offset:10160                  ; da9c27b0 c90000a6
	ds_load_u16_d16 v202, v166 offset:10304                     ; da982840 ca0000a6
	ds_load_u16_d16_hi v202, v166 offset:10448                  ; da9c28d0 ca0000a6
	ds_load_u16_d16 v203, v166 offset:10592                     ; da982960 cb0000a6
	ds_load_u16_d16_hi v203, v166 offset:10736                  ; da9c29f0 cb0000a6
	ds_load_u16_d16 v204, v166 offset:10880                     ; da982a80 cc0000a6
	ds_load_u16_d16_hi v204, v166 offset:11024                  ; da9c2b10 cc0000a6
	ds_load_u16_d16 v205, v166 offset:11168                     ; da982ba0 cd0000a6
	ds_load_u16_d16_hi v205, v166 offset:11312                  ; da9c2c30 cd0000a6
	ds_load_u16_d16 v206, v166 offset:11456                     ; da982cc0 ce0000a6
	ds_load_u16_d16_hi v206, v166 offset:11600                  ; da9c2d50 ce0000a6
	ds_load_u16_d16 v207, v166 offset:11744                     ; da982de0 cf0000a6
	ds_load_u16_d16_hi v207, v166 offset:11888                  ; da9c2e70 cf0000a6
	ds_load_u16_d16 v44, v165 offset:9728                       ; da982600 2c0000a5
	ds_load_u16_d16_hi v44, v165 offset:9872                    ; da9c2690 2c0000a5
	ds_load_u16_d16 v45, v165 offset:10016                      ; da982720 2d0000a5
	ds_load_u16_d16_hi v45, v165 offset:10160                   ; da9c27b0 2d0000a5
	ds_load_u16_d16 v46, v165 offset:10304                      ; da982840 2e0000a5
	ds_load_u16_d16_hi v46, v165 offset:10448                   ; da9c28d0 2e0000a5
	ds_load_u16_d16 v47, v165 offset:10592                      ; da982960 2f0000a5
	ds_load_u16_d16_hi v47, v165 offset:10736                   ; da9c29f0 2f0000a5
	ds_load_u16_d16 v48, v165 offset:10880                      ; da982a80 300000a5
	ds_load_u16_d16_hi v48, v165 offset:11024                   ; da9c2b10 300000a5
	ds_load_u16_d16 v49, v165 offset:11168                      ; da982ba0 310000a5
	ds_load_u16_d16_hi v49, v165 offset:11312                   ; da9c2c30 310000a5
	ds_load_u16_d16 v50, v165 offset:11456                      ; da982cc0 320000a5
	ds_load_u16_d16_hi v50, v165 offset:11600                   ; da9c2d50 320000a5
	ds_load_u16_d16 v51, v165 offset:11744                      ; da982de0 330000a5
	ds_load_u16_d16_hi v51, v165 offset:11888                   ; da9c2e70 330000a5
	ds_load_b64 v[140:141], v164 offset:2592                    ; d9d80a20 8c0000a4
	ds_load_b64 v[142:143], v164 offset:2600                    ; d9d80a28 8e0000a4
	ds_load_b64 v[144:145], v164 offset:2608                    ; d9d80a30 900000a4
	ds_load_b64 v[146:147], v164 offset:2616                    ; d9d80a38 920000a4
	ds_load_b64 v[6:7], v164 offset:3872                        ; d9d80f20 060000a4
	ds_load_b64 v[8:9], v164 offset:3880                        ; d9d80f28 080000a4
	ds_load_b64 v[10:11], v164 offset:3888                      ; d9d80f30 0a0000a4
	ds_load_b64 v[20:21], v164 offset:3896                      ; d9d80f38 140000a4
	ds_load_u16_d16 v169, v166 offset:12032                     ; da982f00 a90000a6
	ds_load_u16_d16_hi v169, v166 offset:12176                  ; da9c2f90 a90000a6
	ds_load_u16_d16 v170, v166 offset:12320                     ; da983020 aa0000a6
	ds_load_u16_d16_hi v170, v166 offset:12464                  ; da9c30b0 aa0000a6
	ds_load_u16_d16 v171, v166 offset:12608                     ; da983140 ab0000a6
	ds_load_u16_d16_hi v171, v166 offset:12752                  ; da9c31d0 ab0000a6
	ds_load_u16_d16 v172, v166 offset:12896                     ; da983260 ac0000a6
	ds_load_u16_d16_hi v172, v166 offset:13040                  ; da9c32f0 ac0000a6
	ds_load_u16_d16 v173, v166 offset:13184                     ; da983380 ad0000a6
	ds_load_u16_d16_hi v173, v166 offset:13328                  ; da9c3410 ad0000a6
	ds_load_u16_d16 v174, v166 offset:13472                     ; da9834a0 ae0000a6
	ds_load_u16_d16_hi v174, v166 offset:13616                  ; da9c3530 ae0000a6
	ds_load_u16_d16 v175, v166 offset:13760                     ; da9835c0 af0000a6
	ds_load_u16_d16_hi v175, v166 offset:13904                  ; da9c3650 af0000a6
	ds_load_u16_d16 v1, v166 offset:14048                       ; da9836e0 010000a6
	ds_load_u16_d16_hi v1, v166 offset:14192                    ; da9c3770 010000a6
	ds_load_u16_d16 v4, v165 offset:12032                       ; da982f00 040000a5
	ds_load_u16_d16_hi v4, v165 offset:12176                    ; da9c2f90 040000a5
	ds_load_u16_d16 v12, v165 offset:12320                      ; da983020 0c0000a5
	ds_load_u16_d16_hi v12, v165 offset:12464                   ; da9c30b0 0c0000a5
	ds_load_u16_d16 v16, v165 offset:12608                      ; da983140 100000a5
	ds_load_u16_d16_hi v16, v165 offset:12752                   ; da9c31d0 100000a5
	v_wmma_f32_16x16x16_f16 v[240:247], v[208:215], v[224:231], v[240:247] ; cc4040f0 1fc3c1d0
	v_wmma_f32_16x16x16_f16 v[248:255], v[216:223], v[224:231], v[248:255] ; cc4040f8 1fe3c1d8
	ds_load_u16_d16 v227, v165 offset:12896                     ; da983260 e30000a5
	ds_load_u16_d16_hi v227, v165 offset:13040                  ; da9c32f0 e30000a5
	ds_load_u16_d16 v228, v165 offset:13184                     ; da983380 e40000a5
	ds_load_u16_d16_hi v228, v165 offset:13328                  ; da9c3410 e40000a5
	ds_load_u16_d16 v229, v165 offset:13472                     ; da9834a0 e50000a5
	ds_load_u16_d16_hi v229, v165 offset:13616                  ; da9c3530 e50000a5
	ds_load_u16_d16 v230, v165 offset:13760                     ; da9835c0 e60000a5
	ds_load_u16_d16_hi v230, v165 offset:13904                  ; da9c3650 e60000a5
	v_and_b32_e32 v167, 3, v167                                 ; 374f4e83
	v_add_nc_u32_e32 v23, s40, v37                              ; 4a2e4a28
	v_add_lshl_u32 v22, v168, v34, 2                            ; d6470016 020a45a8
	v_add_lshl_u32 v168, v168, v32, 2                           ; d64700a8 020a41a8
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870243
	v_lshrrev_b32_e32 v24, 2, v23                               ; 32302e82
	v_and_b32_e32 v23, 3, v23                                   ; 362e2e83
	v_add_lshl_u32 v22, v22, v167, 3                            ; d6470016 020f4f16
	v_add_lshl_u32 v168, v168, v167, 3                          ; d64700a8 020f4fa8
	v_mul_lo_u32 v24, v24, s18                                  ; d72c0018 00002518
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v25, v24, v41, 2                             ; d6470019 020a5318
	v_add_lshl_u32 v24, v24, v39, 2                             ; d6470018 020a4f18
	v_add_lshl_u32 v25, v25, v23, 3                             ; d6470019 020e2f19
	v_add_lshl_u32 v24, v24, v23, 3                             ; d6470018 020e2f18
	s_clause 0x3                                                ; bf850003
	buffer_load_b64 v[60:61], v22, s[24:27], 0 offen            ; e0540000 80463c16
	buffer_load_b64 v[62:63], v168, s[24:27], 0 offen           ; e0540000 80463ea8
	buffer_load_b64 v[72:73], v25, s[24:27], 0 offen            ; e0540000 80464819
	buffer_load_b64 v[74:75], v24, s[24:27], 0 offen            ; e0540000 80464a18
	ds_load_u16_d16 v231, v165 offset:14048                     ; da9836e0 e70000a5
	ds_load_u16_d16_hi v231, v165 offset:14192                  ; da9c3770 e70000a5
	v_wmma_f32_16x16x16_f16 v[192:199], v[208:215], v[232:239], v[192:199] ; cc4040c0 1f03d1d0
	v_wmma_f32_16x16x16_f16 v[176:183], v[216:223], v[232:239], v[176:183] ; cc4040b0 1ec3d1d8
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[240:247], v[80:87], v[200:207], v[240:247] ; cc4040f0 1fc39150
	v_wmma_f32_16x16x16_f16 v[248:255], v[184:191], v[200:207], v[248:255] ; cc4040f8 1fe391b8
	v_cndmask_b32_e64 v200, 0, v70, s19                         ; d50100c8 004e8c80
	v_cndmask_b32_e64 v201, 0, v71, s19                         ; d50100c9 004e8e80
	v_cndmask_b32_e64 v202, 0, v98, s19                         ; d50100ca 004ec480
	v_cndmask_b32_e64 v203, 0, v99, s19                         ; d50100cb 004ec680
	ds_store_b128 v2, v[200:203]                                ; db7c0000 0000c802
	v_cndmask_b32_e64 v200, 0, v100, s28                        ; d50100c8 0072c880
	v_cndmask_b32_e64 v201, 0, v101, s28                        ; d50100c9 0072ca80
	v_cndmask_b32_e64 v202, 0, v96, s28                         ; d50100ca 0072c080
	v_cndmask_b32_e64 v203, 0, v97, s28                         ; d50100cb 0072c280
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[192:199], v[80:87], v[44:51], v[192:199] ; cc4040c0 1f025950
	v_mov_b32_e32 v26, v13                                      ; 7e34030d
	v_wmma_f32_16x16x16_f16 v[176:183], v[184:191], v[44:51], v[176:183] ; cc4040b0 1ec259b8
	s_waitcnt lgkmcnt(13)                                       ; bf89fcd7
	v_mov_b16_e32 v31.l, v12.l                                  ; 7e3e390c
	v_mov_b16_e32 v33.l, v12.h                                  ; 7e42398c
	v_dual_mov_b32 v12, v20 :: v_dual_mov_b32 v13, v21          ; ca100114 0c0c0115
	ds_store_b128 v17, v[200:203]                               ; db7c0000 0000c811
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	ds_store_b128 v29, v[88:91] offset:5120                     ; db7c1400 0000581d
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	ds_store_b128 v15, v[148:151] offset:5120                   ; db7c1400 0000940f
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v52, v[104:107] offset:5120                   ; db7c1400 00006834
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v64, v[108:111] offset:5120                   ; db7c1400 00006c40
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[80:81], v164                                  ; d9d80000 500000a4
	ds_load_b64 v[82:83], v164 offset:8                         ; d9d80008 520000a4
	ds_load_b64 v[84:85], v164 offset:16                        ; d9d80010 540000a4
	ds_load_b64 v[86:87], v164 offset:24                        ; d9d80018 560000a4
	ds_load_b64 v[104:105], v164 offset:1280                    ; d9d80500 680000a4
	ds_load_b64 v[106:107], v164 offset:1288                    ; d9d80508 6a0000a4
	ds_load_b64 v[108:109], v164 offset:1296                    ; d9d80510 6c0000a4
	ds_load_b64 v[110:111], v164 offset:1304                    ; d9d80518 6e0000a4
	ds_load_u16_d16 v184, v166 offset:5120                      ; da981400 b80000a6
	ds_load_u16_d16_hi v184, v166 offset:5264                   ; da9c1490 b80000a6
	ds_load_u16_d16 v185, v166 offset:5408                      ; da981520 b90000a6
	ds_load_u16_d16_hi v185, v166 offset:5552                   ; da9c15b0 b90000a6
	ds_load_u16_d16 v186, v166 offset:5696                      ; da981640 ba0000a6
	ds_load_u16_d16_hi v186, v166 offset:5840                   ; da9c16d0 ba0000a6
	ds_load_u16_d16 v187, v166 offset:5984                      ; da981760 bb0000a6
	ds_load_u16_d16_hi v187, v166 offset:6128                   ; da9c17f0 bb0000a6
	ds_load_u16_d16 v188, v166 offset:6272                      ; da981880 bc0000a6
	ds_load_u16_d16_hi v188, v166 offset:6416                   ; da9c1910 bc0000a6
	ds_load_u16_d16 v189, v166 offset:6560                      ; da9819a0 bd0000a6
	ds_load_u16_d16_hi v189, v166 offset:6704                   ; da9c1a30 bd0000a6
	ds_load_u16_d16 v190, v166 offset:6848                      ; da981ac0 be0000a6
	ds_load_u16_d16_hi v190, v166 offset:6992                   ; da9c1b50 be0000a6
	ds_load_u16_d16 v191, v166 offset:7136                      ; da981be0 bf0000a6
	ds_load_u16_d16_hi v191, v166 offset:7280                   ; da9c1c70 bf0000a6
	ds_load_u16_d16 v200, v165 offset:5120                      ; da981400 c80000a5
	ds_load_u16_d16_hi v200, v165 offset:5264                   ; da9c1490 c80000a5
	ds_load_u16_d16 v201, v165 offset:5408                      ; da981520 c90000a5
	ds_load_u16_d16_hi v201, v165 offset:5552                   ; da9c15b0 c90000a5
	ds_load_u16_d16 v202, v165 offset:5696                      ; da981640 ca0000a5
	ds_load_u16_d16_hi v202, v165 offset:5840                   ; da9c16d0 ca0000a5
	ds_load_u16_d16 v203, v165 offset:5984                      ; da981760 cb0000a5
	ds_load_u16_d16_hi v203, v165 offset:6128                   ; da9c17f0 cb0000a5
	ds_load_u16_d16 v204, v165 offset:6272                      ; da981880 cc0000a5
	ds_load_u16_d16_hi v204, v165 offset:6416                   ; da9c1910 cc0000a5
	ds_load_u16_d16 v205, v165 offset:6560                      ; da9819a0 cd0000a5
	ds_load_u16_d16_hi v205, v165 offset:6704                   ; da9c1a30 cd0000a5
	ds_load_u16_d16 v206, v165 offset:6848                      ; da981ac0 ce0000a5
	ds_load_u16_d16_hi v206, v165 offset:6992                   ; da9c1b50 ce0000a5
	ds_load_u16_d16 v207, v165 offset:7136                      ; da981be0 cf0000a5
	ds_load_u16_d16_hi v207, v165 offset:7280                   ; da9c1c70 cf0000a5
	ds_load_b64 v[208:209], v164 offset:32                      ; d9d80020 d00000a4
	ds_load_b64 v[210:211], v164 offset:40                      ; d9d80028 d20000a4
	ds_load_b64 v[212:213], v164 offset:48                      ; d9d80030 d40000a4
	ds_load_b64 v[214:215], v164 offset:56                      ; d9d80038 d60000a4
	ds_load_b64 v[216:217], v164 offset:1312                    ; d9d80520 d80000a4
	ds_load_b64 v[218:219], v164 offset:1320                    ; d9d80528 da0000a4
	ds_load_b64 v[220:221], v164 offset:1328                    ; d9d80530 dc0000a4
	ds_load_b64 v[222:223], v164 offset:1336                    ; d9d80538 de0000a4
	ds_load_u16_d16 v232, v166 offset:7424                      ; da981d00 e80000a6
	ds_load_u16_d16_hi v232, v166 offset:7568                   ; da9c1d90 e80000a6
	ds_load_u16_d16 v233, v166 offset:7712                      ; da981e20 e90000a6
	ds_load_u16_d16_hi v233, v166 offset:7856                   ; da9c1eb0 e90000a6
	ds_load_u16_d16 v234, v166 offset:8000                      ; da981f40 ea0000a6
	ds_load_u16_d16_hi v234, v166 offset:8144                   ; da9c1fd0 ea0000a6
	ds_load_u16_d16 v235, v166 offset:8288                      ; da982060 eb0000a6
	ds_load_u16_d16_hi v235, v166 offset:8432                   ; da9c20f0 eb0000a6
	ds_load_u16_d16 v236, v166 offset:8576                      ; da982180 ec0000a6
	ds_load_u16_d16_hi v236, v166 offset:8720                   ; da9c2210 ec0000a6
	ds_load_u16_d16 v237, v166 offset:8864                      ; da9822a0 ed0000a6
	ds_load_u16_d16_hi v237, v166 offset:9008                   ; da9c2330 ed0000a6
	ds_load_u16_d16 v238, v166 offset:9152                      ; da9823c0 ee0000a6
	ds_load_u16_d16_hi v238, v166 offset:9296                   ; da9c2450 ee0000a6
	ds_load_u16_d16 v239, v166 offset:9440                      ; da9824e0 ef0000a6
	ds_load_u16_d16_hi v239, v166 offset:9584                   ; da9c2570 ef0000a6
	ds_load_u16_d16 v44, v165 offset:7424                       ; da981d00 2c0000a5
	ds_load_u16_d16_hi v44, v165 offset:7568                    ; da9c1d90 2c0000a5
	ds_load_u16_d16 v45, v165 offset:7712                       ; da981e20 2d0000a5
	ds_load_u16_d16_hi v45, v165 offset:7856                    ; da9c1eb0 2d0000a5
	ds_load_u16_d16 v46, v165 offset:8000                       ; da981f40 2e0000a5
	ds_load_u16_d16_hi v46, v165 offset:8144                    ; da9c1fd0 2e0000a5
	ds_load_u16_d16 v47, v165 offset:8288                       ; da982060 2f0000a5
	ds_load_u16_d16_hi v47, v165 offset:8432                    ; da9c20f0 2f0000a5
	ds_load_u16_d16 v48, v165 offset:8576                       ; da982180 300000a5
	ds_load_u16_d16_hi v48, v165 offset:8720                    ; da9c2210 300000a5
	ds_load_u16_d16 v49, v165 offset:8864                       ; da9822a0 310000a5
	ds_load_u16_d16_hi v49, v165 offset:9008                    ; da9c2330 310000a5
	ds_load_u16_d16 v50, v165 offset:9152                       ; da9823c0 320000a5
	ds_load_u16_d16_hi v50, v165 offset:9296                    ; da9c2450 320000a5
	ds_load_u16_d16 v51, v165 offset:9440                       ; da9824e0 330000a5
	ds_load_u16_d16_hi v51, v165 offset:9584                    ; da9c2570 330000a5
	v_dual_mov_b32 v169, v170 :: v_dual_mov_b32 v168, v169      ; ca1001aa a9a801a9
	v_dual_mov_b32 v171, v172 :: v_dual_mov_b32 v170, v171      ; ca1001ac abaa01ab
	v_dual_mov_b32 v173, v174 :: v_dual_mov_b32 v172, v173      ; ca1001ae adac01ad
	v_add_nc_u32_e32 v35, s40, v53                              ; 4a466a28
	v_add_nc_u32_e32 v40, s40, v65                              ; 4a508228
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c2
	v_lshrrev_b32_e32 v36, 2, v35                               ; 32484682
	v_dual_mov_b32 v174, v175 :: v_dual_and_b32 v35, 3, v35     ; ca2401af ae224683
	v_lshrrev_b32_e32 v42, 2, v40                               ; 32545082
	v_dual_mov_b32 v175, v1 :: v_dual_and_b32 v40, 3, v40       ; ca240101 af285083
	v_wmma_f32_16x16x16_f16 v[240:247], v[140:147], v[168:175], v[240:247] ; cc4040f0 1fc3518c
	v_wmma_f32_16x16x16_f16 v[248:255], v[6:13], v[168:175], v[248:255] ; cc4040f8 1fe35106
	s_and_b32 s47, s47, s46                                     ; 8b2f2e2f
	s_and_b32 s49, s49, s8                                      ; 8b310831
	v_mul_lo_u32 v36, v36, s18                                  ; d72c0024 00002524
	v_mul_lo_u32 v42, v42, s18                                  ; d72c002a 0000252a
	v_cndmask_b32_e64 v114, 0, v114, s47                        ; d5010072 00bee480
	v_cndmask_b32_e64 v54, 0, v92, s47                          ; d5010036 00beb880
	v_cndmask_b32_e64 v25, 0, v95, s49                          ; d5010019 00c6be80
	v_cndmask_b32_e64 v117, 0, v117, s49                        ; d5010075 00c6ea80
	s_clause 0x3                                                ; bf850003
	image_load v[20:21], [v54, v114, v26], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081436 00001a72
	image_load v[22:23], [v54, v114, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081636 00000e72
	image_load v[58:59], [v25, v117, v27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00083a19 00001b75
	image_load v[24:25], [v25, v117, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081819 00001c75
	v_mov_b32_e32 v224, v4                                      ; 7fc00304
	v_mov_b32_e32 v226, v16                                     ; 7fc40310
	s_movk_i32 s59, 0xa0                                        ; b03b00a0
	v_add_lshl_u32 v38, v36, v57, 2                             ; d6470026 020a7324
	v_add_lshl_u32 v36, v36, v55, 2                             ; d6470024 020a6f24
	v_add_lshl_u32 v43, v42, v69, 2                             ; d647002b 020a8b2a
	v_add_lshl_u32 v42, v42, v67, 2                             ; d647002a 020a872a
	v_pack_b32_f16 v225, v31.l, v33.l                           ; d71100e1 0002431f
	v_add_nc_u32_e32 v70, s59, v37                              ; 4a8c4a3b
	v_add_nc_u32_e32 v56, s59, v30                              ; 4a703c3b
	v_add_lshl_u32 v38, v38, v35, 3                             ; d6470026 020e4726
	v_add_lshl_u32 v36, v36, v35, 3                             ; d6470024 020e4724
	v_add_lshl_u32 v43, v43, v40, 3                             ; d647002b 020e512b
	v_add_lshl_u32 v42, v42, v40, 3                             ; d647002a 020e512a
	v_lshrrev_b32_e32 v71, 2, v70                               ; 328e8c82
	v_and_b32_e32 v70, 3, v70                                   ; 368c8c83
	v_lshrrev_b32_e32 v66, 2, v56                               ; 32847082
	v_and_b32_e32 v56, 3, v56                                   ; 36707083
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c4
	v_mul_lo_u32 v71, v71, s18                                  ; d72c0047 00002547
	v_mul_lo_u32 v66, v66, s18                                  ; d72c0042 00002542
	v_add_lshl_u32 v77, v71, v41, 2                             ; d647004d 020a5347
	v_add_lshl_u32 v71, v71, v39, 2                             ; d6470047 020a4f47
	v_add_lshl_u32 v68, v66, v34, 2                             ; d6470044 020a4542
	v_add_lshl_u32 v66, v66, v32, 2                             ; d6470042 020a4142
	v_add_lshl_u32 v77, v77, v70, 3                             ; d647004d 020e8d4d
	v_add_lshl_u32 v71, v71, v70, 3                             ; d6470047 020e8d47
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_add_lshl_u32 v68, v68, v56, 3                             ; d6470044 020e7144
	v_add_lshl_u32 v66, v66, v56, 3                             ; d6470042 020e7142
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[88:89], v38, s[24:27], 0 offen            ; e0540000 80465826
	buffer_load_b64 v[90:91], v36, s[24:27], 0 offen            ; e0540000 80465a24
	buffer_load_b64 v[96:97], v43, s[24:27], 0 offen            ; e0540000 8046602b
	buffer_load_b64 v[98:99], v42, s[24:27], 0 offen            ; e0540000 8046622a
	buffer_load_b64 v[148:149], v68, s[24:27], 0 offen          ; e0540000 80469444
	buffer_load_b64 v[150:151], v66, s[24:27], 0 offen          ; e0540000 80469642
	buffer_load_b64 v[168:169], v77, s[24:27], 0 offen          ; e0540000 8046a84d
	buffer_load_b64 v[170:171], v71, s[24:27], 0 offen          ; e0540000 8046aa47
	v_wmma_f32_16x16x16_f16 v[192:199], v[140:147], v[224:231], v[192:199] ; cc4040c0 1f03c18c
	v_wmma_f32_16x16x16_f16 v[176:183], v[6:13], v[224:231], v[176:183] ; cc4040b0 1ec3c106
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[240:247], v[80:87], v[184:191], v[240:247] ; cc4040f0 1fc37150
	v_wmma_f32_16x16x16_f16 v[248:255], v[104:111], v[184:191], v[248:255] ; cc4040f8 1fe37168
	v_cndmask_b32_e64 v8, 0, v120, s48                          ; d5010008 00c2f080
	v_cndmask_b32_e64 v9, 0, v121, s48                          ; d5010009 00c2f280
	v_cndmask_b32_e64 v10, 0, v122, s48                         ; d501000a 00c2f480
	v_cndmask_b32_e64 v11, 0, v123, s48                         ; d501000b 00c2f680
	ds_store_b128 v2, v[8:11] offset:2560                       ; db7c0a00 00000802
	v_cndmask_b32_e64 v8, 0, v124, s50                          ; d5010008 00caf880
	v_cndmask_b32_e64 v9, 0, v125, s50                          ; d5010009 00cafa80
	v_cndmask_b32_e64 v10, 0, v118, s50                         ; d501000a 00caec80
	v_cndmask_b32_e64 v11, 0, v119, s50                         ; d501000b 00caee80
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[192:199], v[80:87], v[200:207], v[192:199] ; cc4040c0 1f039150
	v_wmma_f32_16x16x16_f16 v[176:183], v[104:111], v[200:207], v[176:183] ; cc4040b0 1ec39168
	ds_store_b128 v17, v[8:11] offset:2560                      ; db7c0a00 00000811
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v29, v[152:155] offset:9728                   ; db7c2600 0000981d
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v15, v[156:159] offset:9728                   ; db7c2600 00009c0f
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	ds_store_b128 v52, v[128:131] offset:9728                   ; db7c2600 00008034
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	ds_store_b128 v64, v[132:135] offset:9728                   ; db7c2600 00008440
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[80:81], v164 offset:2560                      ; d9d80a00 500000a4
	ds_load_b64 v[82:83], v164 offset:2568                      ; d9d80a08 520000a4
	ds_load_b64 v[84:85], v164 offset:2576                      ; d9d80a10 540000a4
	ds_load_b64 v[86:87], v164 offset:2584                      ; d9d80a18 560000a4
	ds_load_b64 v[104:105], v164 offset:3840                    ; d9d80f00 680000a4
	ds_load_b64 v[106:107], v164 offset:3848                    ; d9d80f08 6a0000a4
	ds_load_b64 v[108:109], v164 offset:3856                    ; d9d80f10 6c0000a4
	ds_load_b64 v[110:111], v164 offset:3864                    ; d9d80f18 6e0000a4
	ds_load_u16_d16 v128, v166 offset:9728                      ; da982600 800000a6
	ds_load_u16_d16_hi v128, v166 offset:9872                   ; da9c2690 800000a6
	ds_load_u16_d16 v129, v166 offset:10016                     ; da982720 810000a6
	ds_load_u16_d16_hi v129, v166 offset:10160                  ; da9c27b0 810000a6
	ds_load_u16_d16 v130, v166 offset:10304                     ; da982840 820000a6
	ds_load_u16_d16_hi v130, v166 offset:10448                  ; da9c28d0 820000a6
	ds_load_u16_d16 v131, v166 offset:10592                     ; da982960 830000a6
	ds_load_u16_d16_hi v131, v166 offset:10736                  ; da9c29f0 830000a6
	ds_load_u16_d16 v132, v166 offset:10880                     ; da982a80 840000a6
	ds_load_u16_d16_hi v132, v166 offset:11024                  ; da9c2b10 840000a6
	ds_load_u16_d16 v133, v166 offset:11168                     ; da982ba0 850000a6
	ds_load_u16_d16_hi v133, v166 offset:11312                  ; da9c2c30 850000a6
	ds_load_u16_d16 v134, v166 offset:11456                     ; da982cc0 860000a6
	ds_load_u16_d16_hi v134, v166 offset:11600                  ; da9c2d50 860000a6
	ds_load_u16_d16 v135, v166 offset:11744                     ; da982de0 870000a6
	ds_load_u16_d16_hi v135, v166 offset:11888                  ; da9c2e70 870000a6
	ds_load_u16_d16 v152, v165 offset:9728                      ; da982600 980000a5
	ds_load_u16_d16_hi v152, v165 offset:9872                   ; da9c2690 980000a5
	ds_load_u16_d16 v153, v165 offset:10016                     ; da982720 990000a5
	ds_load_u16_d16_hi v153, v165 offset:10160                  ; da9c27b0 990000a5
	ds_load_u16_d16 v154, v165 offset:10304                     ; da982840 9a0000a5
	ds_load_u16_d16_hi v154, v165 offset:10448                  ; da9c28d0 9a0000a5
	ds_load_u16_d16 v155, v165 offset:10592                     ; da982960 9b0000a5
	ds_load_u16_d16_hi v155, v165 offset:10736                  ; da9c29f0 9b0000a5
	ds_load_u16_d16 v156, v165 offset:10880                     ; da982a80 9c0000a5
	ds_load_u16_d16_hi v156, v165 offset:11024                  ; da9c2b10 9c0000a5
	ds_load_u16_d16 v157, v165 offset:11168                     ; da982ba0 9d0000a5
	ds_load_u16_d16_hi v157, v165 offset:11312                  ; da9c2c30 9d0000a5
	ds_load_u16_d16 v158, v165 offset:11456                     ; da982cc0 9e0000a5
	ds_load_u16_d16_hi v158, v165 offset:11600                  ; da9c2d50 9e0000a5
	ds_load_u16_d16 v159, v165 offset:11744                     ; da982de0 9f0000a5
	ds_load_u16_d16_hi v159, v165 offset:11888                  ; da9c2e70 9f0000a5
	ds_load_b64 v[184:185], v164 offset:2592                    ; d9d80a20 b80000a4
	ds_load_b64 v[186:187], v164 offset:2600                    ; d9d80a28 ba0000a4
	ds_load_b64 v[188:189], v164 offset:2608                    ; d9d80a30 bc0000a4
	ds_load_b64 v[190:191], v164 offset:2616                    ; d9d80a38 be0000a4
	ds_load_b64 v[200:201], v164 offset:3872                    ; d9d80f20 c80000a4
	ds_load_b64 v[202:203], v164 offset:3880                    ; d9d80f28 ca0000a4
	ds_load_b64 v[204:205], v164 offset:3888                    ; d9d80f30 cc0000a4
	ds_load_b64 v[206:207], v164 offset:3896                    ; d9d80f38 ce0000a4
	ds_load_u16_d16 v224, v166 offset:12032                     ; da982f00 e00000a6
	ds_load_u16_d16_hi v224, v166 offset:12176                  ; da9c2f90 e00000a6
	ds_load_u16_d16 v225, v166 offset:12320                     ; da983020 e10000a6
	ds_load_u16_d16_hi v225, v166 offset:12464                  ; da9c30b0 e10000a6
	ds_load_u16_d16 v226, v166 offset:12608                     ; da983140 e20000a6
	ds_load_u16_d16_hi v226, v166 offset:12752                  ; da9c31d0 e20000a6
	ds_load_u16_d16 v227, v166 offset:12896                     ; da983260 e30000a6
	ds_load_u16_d16_hi v227, v166 offset:13040                  ; da9c32f0 e30000a6
	ds_load_u16_d16 v228, v166 offset:13184                     ; da983380 e40000a6
	ds_load_u16_d16_hi v228, v166 offset:13328                  ; da9c3410 e40000a6
	ds_load_u16_d16 v229, v166 offset:13472                     ; da9834a0 e50000a6
	ds_load_u16_d16_hi v229, v166 offset:13616                  ; da9c3530 e50000a6
	ds_load_u16_d16 v230, v166 offset:13760                     ; da9835c0 e60000a6
	ds_load_u16_d16_hi v230, v166 offset:13904                  ; da9c3650 e60000a6
	ds_load_u16_d16 v231, v166 offset:14048                     ; da9836e0 e70000a6
	ds_load_u16_d16_hi v231, v166 offset:14192                  ; da9c3770 e70000a6
	ds_load_u16_d16 v116, v165 offset:12032                     ; da982f00 740000a5
	ds_load_u16_d16_hi v116, v165 offset:12176                  ; da9c2f90 740000a5
	ds_load_u16_d16 v117, v165 offset:12320                     ; da983020 750000a5
	ds_load_u16_d16_hi v117, v165 offset:12464                  ; da9c30b0 750000a5
	ds_load_u16_d16 v118, v165 offset:12608                     ; da983140 760000a5
	ds_load_u16_d16_hi v118, v165 offset:12752                  ; da9c31d0 760000a5
	ds_load_u16_d16 v119, v165 offset:12896                     ; da983260 770000a5
	ds_load_u16_d16_hi v119, v165 offset:13040                  ; da9c32f0 770000a5
	ds_load_u16_d16 v120, v165 offset:13184                     ; da983380 780000a5
	ds_load_u16_d16_hi v120, v165 offset:13328                  ; da9c3410 780000a5
	ds_load_u16_d16 v121, v165 offset:13472                     ; da9834a0 790000a5
	ds_load_u16_d16_hi v121, v165 offset:13616                  ; da9c3530 790000a5
	ds_load_u16_d16 v122, v165 offset:13760                     ; da9835c0 7a0000a5
	ds_load_u16_d16_hi v122, v165 offset:13904                  ; da9c3650 7a0000a5
	ds_load_u16_d16 v123, v165 offset:14048                     ; da9836e0 7b0000a5
	ds_load_u16_d16_hi v123, v165 offset:14192                  ; da9c3770 7b0000a5
	v_add_nc_u32_e32 v78, s59, v53                              ; 4a9c6a3b
	v_add_nc_u32_e32 v5, 2, v5                                  ; 4a0a0a82
	v_add_nc_u32_e32 v19, 2, v19                                ; 4a262682
	v_add_nc_u32_e32 v100, s59, v65                             ; 4ac8823b
	v_add_nc_u32_e32 v139, s41, v37                             ; 4b164a29
	v_add_nc_u32_e32 v124, s41, v30                             ; 4af83c29
	v_add_nc_u32_e32 v142, s41, v53                             ; 4b1c6a29
	v_lshrrev_b32_e32 v93, 2, v78                               ; 32ba9c82
	v_and_b32_e32 v78, 3, v78                                   ; 369c9c83
	v_cmp_gt_u32_e64 s60, s9, v5                                ; d44c003c 00020a09
	v_lshrrev_b32_e32 v101, 2, v100                             ; 32cac882
	v_and_b32_e32 v100, 3, v100                                 ; 36c8c883
	v_lshrrev_b32_e32 v140, 2, v139                             ; 33191682
	v_lshrrev_b32_e32 v125, 2, v124                             ; 32faf882
	v_and_b32_e32 v124, 3, v124                                 ; 36f8f883
	v_lshrrev_b32_e32 v143, 2, v142                             ; 331f1c82
	v_mul_lo_u32 v93, v93, s18                                  ; d72c005d 0000255d
	v_wmma_f32_16x16x16_f16 v[240:247], v[208:215], v[232:239], v[240:247] ; cc4040f0 1fc3d1d0
	s_and_b32 vcc_lo, s60, vcc_lo                               ; 8b6a6a3c
	v_wmma_f32_16x16x16_f16 v[248:255], v[216:223], v[232:239], v[248:255] ; cc4040f8 1fe3d1d8
	v_mul_lo_u32 v101, v101, s18                                ; d72c0065 00002565
	v_add_nc_u32_e32 v145, s41, v65                             ; 4b228229
	v_add_lshl_u32 v94, v93, v57, 2                             ; d647005e 020a735d
	v_add_lshl_u32 v93, v93, v55, 2                             ; d647005d 020a6f5d
	v_cmp_gt_u32_e64 s9, s9, v19                                ; d44c0009 00022609
	v_dual_cndmask_b32 v11, 0, v3 :: v_dual_and_b32 v142, 3, v142 ; ca640680 0b8f1c83
	v_dual_cndmask_b32 v12, 0, v5 :: v_dual_and_b32 v139, 3, v139 ; ca640a80 0c8b1683
	v_mul_lo_u32 v125, v125, s18                                ; d72c007d 0000257d
	v_lshrrev_b32_e32 v146, 2, v145                             ; 33252282
	v_and_b32_e32 v145, 3, v145                                 ; 37232283
	v_add_lshl_u32 v94, v94, v78, 3                             ; d647005e 020e9d5e
	v_add_lshl_u32 v114, v101, v69, 2                           ; d6470072 020a8b65
	v_add_lshl_u32 v101, v101, v67, 2                           ; d6470065 020a8765
	v_add_lshl_u32 v93, v93, v78, 3                             ; d647005d 020e9d5d
	s_and_b32 s23, s9, s23                                      ; 8b171709
	v_mul_lo_u32 v140, v140, s18                                ; d72c008c 0000258c
	v_mul_lo_u32 v143, v143, s18                                ; d72c008f 0000258f
	v_add_lshl_u32 v138, v125, v34, 2                           ; d647008a 020a457d
	v_add_lshl_u32 v125, v125, v32, 2                           ; d647007d 020a417d
	v_add_lshl_u32 v114, v114, v100, 3                          ; d6470072 020ec972
	v_cndmask_b32_e64 v18, 0, v18, s23                          ; d5010012 005e2480
	v_cndmask_b32_e64 v115, 0, v19, s23                         ; d5010073 005e2680
	v_add_lshl_u32 v101, v101, v100, 3                          ; d6470065 020ec965
	v_wmma_f32_16x16x16_f16 v[192:199], v[208:215], v[44:51], v[192:199] ; cc4040c0 1f0259d0
	v_mul_lo_u32 v146, v146, s18                                ; d72c0092 00002592
	v_add_lshl_u32 v141, v140, v41, 2                           ; d647008d 020a538c
	v_add_lshl_u32 v140, v140, v39, 2                           ; d647008c 020a4f8c
	v_add_lshl_u32 v138, v138, v124, 3                          ; d647008a 020ef98a
	v_add_lshl_u32 v125, v125, v124, 3                          ; d647007d 020ef97d
	v_add_lshl_u32 v144, v143, v57, 2                           ; d6470090 020a738f
	v_add_lshl_u32 v143, v143, v55, 2                           ; d647008f 020a6f8f
	v_add_lshl_u32 v141, v141, v139, 3                          ; d647008d 020f178d
	v_add_lshl_u32 v140, v140, v139, 3                          ; d647008c 020f178c
	v_add_lshl_u32 v147, v146, v69, 2                           ; d6470093 020a8b92
	v_add_lshl_u32 v146, v146, v67, 2                           ; d6470092 020a8792
	v_add_lshl_u32 v144, v144, v142, 3                          ; d6470090 020f1d90
	v_add_lshl_u32 v143, v143, v142, 3                          ; d647008f 020f1d8f
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_add_lshl_u32 v147, v147, v145, 3                          ; d6470093 020f2393
	v_add_lshl_u32 v146, v146, v145, 3                          ; d6470092 020f2392
	s_clause 0xb                                                ; bf85000b
	buffer_load_b64 v[172:173], v94, s[24:27], 0 offen          ; e0540000 8046ac5e
	buffer_load_b64 v[174:175], v93, s[24:27], 0 offen          ; e0540000 8046ae5d
	buffer_load_b64 v[208:209], v114, s[24:27], 0 offen         ; e0540000 8046d072
	buffer_load_b64 v[210:211], v101, s[24:27], 0 offen         ; e0540000 8046d265
	buffer_load_b64 v[212:213], v138, s[24:27], 0 offen         ; e0540000 8046d48a
	buffer_load_b64 v[214:215], v125, s[24:27], 0 offen         ; e0540000 8046d67d
	buffer_load_b64 v[232:233], v141, s[24:27], 0 offen         ; e0540000 8046e88d
	buffer_load_b64 v[234:235], v140, s[24:27], 0 offen         ; e0540000 8046ea8c
	buffer_load_b64 v[236:237], v144, s[24:27], 0 offen         ; e0540000 8046ec90
	buffer_load_b64 v[238:239], v143, s[24:27], 0 offen         ; e0540000 8046ee8f
	buffer_load_b64 v[140:141], v147, s[24:27], 0 offen         ; e0540000 80468c93
	buffer_load_b64 v[142:143], v146, s[24:27], 0 offen         ; e0540000 80468e92
	s_and_b32 s42, s60, s42                                     ; 8b2a2a3c
	v_wmma_f32_16x16x16_f16 v[176:183], v[216:223], v[44:51], v[176:183] ; cc4040b0 1ec259d8
	s_and_b32 s44, s9, s44                                      ; 8b2c2c09
	v_cndmask_b32_e64 v160, 0, v5, s42                          ; d50100a0 00aa0a80
	v_cndmask_b32_e64 v76, 0, v76, s42                          ; d501004c 00aa9880
	v_cndmask_b32_e64 v79, 0, v79, s44                          ; d501004f 00b29e80
	v_cndmask_b32_e64 v161, 0, v19, s44                         ; d50100a1 00b22680
	s_clause 0x6                                                ; bf850006
	image_load v[6:7], [v11, v12, v26], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008060b 00001a0c
	image_load v[8:9], [v11, v12, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008080b 00000e0c
	image_load v[10:11], [v18, v115, v27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080a12 00001b73
	image_load v[12:13], [v18, v115, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080c12 00001c73
	image_load v[42:43], [v76, v160, v26], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00082a4c 00001aa0
	image_load v[44:45], [v76, v160, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00082c4c 00000ea0
	image_load v[46:47], [v79, v161, v27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00082e4f 00001ba1
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[240:247], v[80:87], v[128:135], v[240:247] ; cc4040f0 1fc30150
	v_wmma_f32_16x16x16_f16 v[248:255], v[104:111], v[128:135], v[248:255] ; cc4040f8 1fe30168
	s_waitcnt vmcnt(38)                                         ; bf899bf7
	v_cndmask_b32_e64 v48, 0, v102, s52                         ; d5010030 00d2cc80
	v_cndmask_b32_e64 v49, 0, v103, s52                         ; d5010031 00d2ce80
	s_waitcnt vmcnt(37)                                         ; bf8997f7
	v_cndmask_b32_e64 v50, 0, v112, s52                         ; d5010032 00d2e080
	v_cndmask_b32_e64 v51, 0, v113, s52                         ; d5010033 00d2e280
	ds_store_b128 v2, v[48:51]                                  ; db7c0000 00003002
	s_waitcnt vmcnt(36)                                         ; bf8993f7
	v_cndmask_b32_e64 v48, 0, v126, s53                         ; d5010030 00d6fc80
	v_cndmask_b32_e64 v49, 0, v127, s53                         ; d5010031 00d6fe80
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[192:199], v[80:87], v[152:159], v[192:199] ; cc4040c0 1f033150
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_cndmask_b32_e64 v50, 0, v136, s53                         ; d5010032 00d71080
	v_cndmask_b32_e64 v51, 0, v137, s53                         ; d5010033 00d71280
	v_wmma_f32_16x16x16_f16 v[176:183], v[104:111], v[152:159], v[176:183] ; cc4040b0 1ec33168
	s_waitcnt lgkmcnt(17)                                       ; bf89fd17
	v_wmma_f32_16x16x16_f16 v[240:247], v[184:191], v[224:231], v[240:247] ; cc4040f0 1fc3c1b8
	v_wmma_f32_16x16x16_f16 v[248:255], v[200:207], v[224:231], v[248:255] ; cc4040f8 1fe3c1c8
	s_waitcnt lgkmcnt(1)                                        ; bf89fc17
	v_wmma_f32_16x16x16_f16 v[192:199], v[184:191], v[116:123], v[192:199] ; cc4040c0 1f02e9b8
	v_wmma_f32_16x16x16_f16 v[176:183], v[200:207], v[116:123], v[176:183] ; cc4040b0 1ec2e9c8
	ds_store_b128 v17, v[48:51]                                 ; db7c0000 00003011
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	ds_store_b128 v29, v[60:63] offset:5120                     ; db7c1400 00003c1d
	s_waitcnt vmcnt(31)                                         ; bf897ff7
	ds_store_b128 v15, v[72:75] offset:5120                     ; db7c1400 0000480f
	s_waitcnt vmcnt(25)                                         ; bf8967f7
	ds_store_b128 v52, v[88:91] offset:5120                     ; db7c1400 00005834
	s_waitcnt vmcnt(23)                                         ; bf895ff7
	ds_store_b128 v64, v[96:99] offset:5120                     ; db7c1400 00006040
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[80:81], v164                                  ; d9d80000 500000a4
	ds_load_b64 v[82:83], v164 offset:8                         ; d9d80008 520000a4
	ds_load_b64 v[84:85], v164 offset:16                        ; d9d80010 540000a4
	ds_load_b64 v[86:87], v164 offset:24                        ; d9d80018 560000a4
	ds_load_b64 v[96:97], v164 offset:1280                      ; d9d80500 600000a4
	ds_load_b64 v[98:99], v164 offset:1288                      ; d9d80508 620000a4
	ds_load_b64 v[100:101], v164 offset:1296                    ; d9d80510 640000a4
	ds_load_b64 v[102:103], v164 offset:1304                    ; d9d80518 660000a4
	ds_load_u16_d16 v104, v166 offset:5120                      ; da981400 680000a6
	ds_load_u16_d16_hi v104, v166 offset:5264                   ; da9c1490 680000a6
	ds_load_u16_d16 v105, v166 offset:5408                      ; da981520 690000a6
	ds_load_u16_d16_hi v105, v166 offset:5552                   ; da9c15b0 690000a6
	ds_load_u16_d16 v106, v166 offset:5696                      ; da981640 6a0000a6
	ds_load_u16_d16_hi v106, v166 offset:5840                   ; da9c16d0 6a0000a6
	ds_load_u16_d16 v107, v166 offset:5984                      ; da981760 6b0000a6
	ds_load_u16_d16_hi v107, v166 offset:6128                   ; da9c17f0 6b0000a6
	ds_load_u16_d16 v108, v166 offset:6272                      ; da981880 6c0000a6
	ds_load_u16_d16_hi v108, v166 offset:6416                   ; da9c1910 6c0000a6
	ds_load_u16_d16 v109, v166 offset:6560                      ; da9819a0 6d0000a6
	ds_load_u16_d16_hi v109, v166 offset:6704                   ; da9c1a30 6d0000a6
	ds_load_u16_d16 v110, v166 offset:6848                      ; da981ac0 6e0000a6
	ds_load_u16_d16_hi v110, v166 offset:6992                   ; da9c1b50 6e0000a6
	ds_load_u16_d16 v111, v166 offset:7136                      ; da981be0 6f0000a6
	image_load v[48:49], [v79, v161, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008304f 00001ca1
	ds_load_u16_d16_hi v111, v166 offset:7280                   ; da9c1c70 6f0000a6
	s_movk_i32 s61, 0xe0                                        ; b03d00e0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870129
	v_add_nc_u32_e32 v167, s61, v30                             ; 4b4e3c3d
	v_add_nc_u32_e32 v186, s61, v37                             ; 4b744a3d
	v_lshrrev_b32_e32 v184, 2, v167                             ; 33714e82
	v_and_b32_e32 v167, 3, v167                                 ; 374f4e83
	v_lshrrev_b32_e32 v187, 2, v186                             ; 33777482
	v_and_b32_e32 v186, 3, v186                                 ; 37757483
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c4
	v_mul_lo_u32 v184, v184, s18                                ; d72c00b8 000025b8
	v_mul_lo_u32 v187, v187, s18                                ; d72c00bb 000025bb
	v_add_lshl_u32 v185, v184, v34, 2                           ; d64700b9 020a45b8
	v_add_lshl_u32 v184, v184, v32, 2                           ; d64700b8 020a41b8
	v_add_lshl_u32 v188, v187, v41, 2                           ; d64700bc 020a53bb
	v_add_nc_u32_e32 v189, s61, v53                             ; 4b7a6a3d
	v_add_lshl_u32 v187, v187, v39, 2                           ; d64700bb 020a4fbb
	v_add_lshl_u32 v185, v185, v167, 3                          ; d64700b9 020f4fb9
	v_add_lshl_u32 v184, v184, v167, 3                          ; d64700b8 020f4fb8
	v_add_lshl_u32 v188, v188, v186, 3                          ; d64700bc 020f75bc
	v_lshrrev_b32_e32 v190, 2, v189                             ; 337d7a82
	v_and_b32_e32 v189, 3, v189                                 ; 377b7a83
	v_add_lshl_u32 v187, v187, v186, 3                          ; d64700bb 020f75bb
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_mul_lo_u32 v190, v190, s18                                ; d72c00be 000025be
	v_add_lshl_u32 v191, v190, v57, 2                           ; d64700bf 020a73be
	v_add_nc_u32_e32 v200, s61, v65                             ; 4b90823d
	v_add_lshl_u32 v190, v190, v55, 2                           ; d64700be 020a6fbe
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c3
	v_add_lshl_u32 v191, v191, v189, 3                          ; d64700bf 020f7bbf
	v_lshrrev_b32_e32 v201, 2, v200                             ; 33939082
	v_and_b32_e32 v200, 3, v200                                 ; 37919083
	v_add_lshl_u32 v190, v190, v189, 3                          ; d64700be 020f7bbe
	v_mul_lo_u32 v201, v201, s18                                ; d72c00c9 000025c9
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v202, v201, v69, 2                           ; d64700ca 020a8bc9
	v_add_lshl_u32 v201, v201, v67, 2                           ; d64700c9 020a87c9
	v_add_lshl_u32 v202, v202, v200, 3                          ; d64700ca 020f91ca
	v_add_lshl_u32 v201, v201, v200, 3                          ; d64700c9 020f91c9
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[60:61], v185, s[24:27], 0 offen           ; e0540000 80463cb9
	buffer_load_b64 v[62:63], v184, s[24:27], 0 offen           ; e0540000 80463eb8
	buffer_load_b64 v[72:73], v188, s[24:27], 0 offen           ; e0540000 804648bc
	buffer_load_b64 v[74:75], v187, s[24:27], 0 offen           ; e0540000 80464abb
	buffer_load_b64 v[76:77], v191, s[24:27], 0 offen           ; e0540000 80464cbf
	buffer_load_b64 v[78:79], v190, s[24:27], 0 offen           ; e0540000 80464ebe
	buffer_load_b64 v[88:89], v202, s[24:27], 0 offen           ; e0540000 804658ca
	buffer_load_b64 v[90:91], v201, s[24:27], 0 offen           ; e0540000 80465ac9
	ds_load_u16_d16 v112, v165 offset:5120                      ; da981400 700000a5
	ds_load_u16_d16_hi v112, v165 offset:5264                   ; da9c1490 700000a5
	ds_load_u16_d16 v113, v165 offset:5408                      ; da981520 710000a5
	ds_load_u16_d16_hi v113, v165 offset:5552                   ; da9c15b0 710000a5
	ds_load_u16_d16 v114, v165 offset:5696                      ; da981640 720000a5
	ds_load_u16_d16_hi v114, v165 offset:5840                   ; da9c16d0 720000a5
	ds_load_u16_d16 v115, v165 offset:5984                      ; da981760 730000a5
	ds_load_u16_d16_hi v115, v165 offset:6128                   ; da9c17f0 730000a5
	ds_load_u16_d16 v116, v165 offset:6272                      ; da981880 740000a5
	ds_load_u16_d16_hi v116, v165 offset:6416                   ; da9c1910 740000a5
	ds_load_u16_d16 v117, v165 offset:6560                      ; da9819a0 750000a5
	ds_load_u16_d16_hi v117, v165 offset:6704                   ; da9c1a30 750000a5
	ds_load_u16_d16 v118, v165 offset:6848                      ; da981ac0 760000a5
	ds_load_u16_d16_hi v118, v165 offset:6992                   ; da9c1b50 760000a5
	ds_load_u16_d16 v119, v165 offset:7136                      ; da981be0 770000a5
	ds_load_u16_d16_hi v119, v165 offset:7280                   ; da9c1c70 770000a5
	ds_load_b64 v[120:121], v164 offset:32                      ; d9d80020 780000a4
	ds_load_b64 v[122:123], v164 offset:40                      ; d9d80028 7a0000a4
	ds_load_b64 v[124:125], v164 offset:48                      ; d9d80030 7c0000a4
	ds_load_b64 v[126:127], v164 offset:56                      ; d9d80038 7e0000a4
	ds_load_b64 v[128:129], v164 offset:1312                    ; d9d80520 800000a4
	ds_load_b64 v[130:131], v164 offset:1320                    ; d9d80528 820000a4
	ds_load_b64 v[132:133], v164 offset:1328                    ; d9d80530 840000a4
	ds_load_b64 v[134:135], v164 offset:1336                    ; d9d80538 860000a4
	ds_load_u16_d16 v152, v166 offset:7424                      ; da981d00 980000a6
	ds_load_u16_d16_hi v152, v166 offset:7568                   ; da9c1d90 980000a6
	ds_load_u16_d16 v153, v166 offset:7712                      ; da981e20 990000a6
	ds_load_u16_d16_hi v153, v166 offset:7856                   ; da9c1eb0 990000a6
	ds_load_u16_d16 v154, v166 offset:8000                      ; da981f40 9a0000a6
	ds_load_u16_d16_hi v154, v166 offset:8144                   ; da9c1fd0 9a0000a6
	ds_load_u16_d16 v155, v166 offset:8288                      ; da982060 9b0000a6
	ds_load_u16_d16_hi v155, v166 offset:8432                   ; da9c20f0 9b0000a6
	ds_load_u16_d16 v156, v166 offset:8576                      ; da982180 9c0000a6
	ds_load_u16_d16_hi v156, v166 offset:8720                   ; da9c2210 9c0000a6
	ds_load_u16_d16 v157, v166 offset:8864                      ; da9822a0 9d0000a6
	ds_load_u16_d16_hi v157, v166 offset:9008                   ; da9c2330 9d0000a6
	ds_load_u16_d16 v158, v166 offset:9152                      ; da9823c0 9e0000a6
	ds_load_u16_d16_hi v158, v166 offset:9296                   ; da9c2450 9e0000a6
	ds_load_u16_d16 v159, v166 offset:9440                      ; da9824e0 9f0000a6
	ds_load_u16_d16_hi v159, v166 offset:9584                   ; da9c2570 9f0000a6
	ds_load_u16_d16 v184, v165 offset:7424                      ; da981d00 b80000a5
	ds_load_u16_d16_hi v184, v165 offset:7568                   ; da9c1d90 b80000a5
	ds_load_u16_d16 v185, v165 offset:7712                      ; da981e20 b90000a5
	ds_load_u16_d16_hi v185, v165 offset:7856                   ; da9c1eb0 b90000a5
	ds_load_u16_d16 v186, v165 offset:8000                      ; da981f40 ba0000a5
	ds_load_u16_d16_hi v186, v165 offset:8144                   ; da9c1fd0 ba0000a5
	ds_load_u16_d16 v187, v165 offset:8288                      ; da982060 bb0000a5
	ds_load_u16_d16_hi v187, v165 offset:8432                   ; da9c20f0 bb0000a5
	ds_load_u16_d16 v188, v165 offset:8576                      ; da982180 bc0000a5
	ds_load_u16_d16_hi v188, v165 offset:8720                   ; da9c2210 bc0000a5
	ds_load_u16_d16 v189, v165 offset:8864                      ; da9822a0 bd0000a5
	ds_load_u16_d16_hi v189, v165 offset:9008                   ; da9c2330 bd0000a5
	ds_load_u16_d16 v190, v165 offset:9152                      ; da9823c0 be0000a5
	ds_load_u16_d16_hi v190, v165 offset:9296                   ; da9c2450 be0000a5
	ds_load_u16_d16 v191, v165 offset:9440                      ; da9824e0 bf0000a5
	ds_load_u16_d16_hi v191, v165 offset:9584                   ; da9c2570 bf0000a5
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[240:247], v[80:87], v[104:111], v[240:247] ; cc4040f0 1fc2d150
	v_wmma_f32_16x16x16_f16 v[248:255], v[96:103], v[104:111], v[248:255] ; cc4040f8 1fe2d160
	v_cndmask_b32_e64 v104, 0, v20, s47                         ; d5010068 00be2880
	v_cndmask_b32_e64 v105, 0, v21, s47                         ; d5010069 00be2a80
	v_cndmask_b32_e64 v106, 0, v22, s47                         ; d501006a 00be2c80
	v_cndmask_b32_e64 v107, 0, v23, s47                         ; d501006b 00be2e80
	v_cndmask_b32_e64 v20, 0, v58, s49                          ; d5010014 00c67480
	v_cndmask_b32_e64 v21, 0, v59, s49                          ; d5010015 00c67680
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[192:199], v[80:87], v[112:119], v[192:199] ; cc4040c0 1f02e150
	v_wmma_f32_16x16x16_f16 v[176:183], v[96:103], v[112:119], v[176:183] ; cc4040b0 1ec2e160
	v_cndmask_b32_e64 v22, 0, v24, s49                          ; d5010016 00c63080
	v_cndmask_b32_e64 v23, 0, v25, s49                          ; d5010017 00c63280
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[240:247], v[120:127], v[152:159], v[240:247] ; cc4040f0 1fc33178
	v_wmma_f32_16x16x16_f16 v[248:255], v[128:135], v[152:159], v[248:255] ; cc4040f8 1fe33180
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[192:199], v[120:127], v[184:191], v[192:199] ; cc4040c0 1f037178
	v_wmma_f32_16x16x16_f16 v[176:183], v[128:135], v[184:191], v[176:183] ; cc4040b0 1ec37180
	ds_store_b128 v2, v[104:107] offset:2560                    ; db7c0a00 00006802
	ds_store_b128 v17, v[20:23] offset:2560                     ; db7c0a00 00001411
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v29, v[148:151] offset:9728                   ; db7c2600 0000941d
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v15, v[168:171] offset:9728                   ; db7c2600 0000a80f
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v52, v[172:175] offset:9728                   ; db7c2600 0000ac34
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v64, v[208:211] offset:9728                   ; db7c2600 0000d040
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[80:81], v164 offset:2560                      ; d9d80a00 500000a4
	ds_load_b64 v[82:83], v164 offset:2568                      ; d9d80a08 520000a4
	ds_load_b64 v[84:85], v164 offset:2576                      ; d9d80a10 540000a4
	ds_load_b64 v[86:87], v164 offset:2584                      ; d9d80a18 560000a4
	ds_load_b64 v[96:97], v164 offset:3840                      ; d9d80f00 600000a4
	ds_load_b64 v[98:99], v164 offset:3848                      ; d9d80f08 620000a4
	ds_load_b64 v[100:101], v164 offset:3856                    ; d9d80f10 640000a4
	ds_load_b64 v[102:103], v164 offset:3864                    ; d9d80f18 660000a4
	ds_load_u16_d16 v104, v166 offset:9728                      ; da982600 680000a6
	ds_load_u16_d16_hi v104, v166 offset:9872                   ; da9c2690 680000a6
	ds_load_u16_d16 v105, v166 offset:10016                     ; da982720 690000a6
	ds_load_u16_d16_hi v105, v166 offset:10160                  ; da9c27b0 690000a6
	ds_load_u16_d16 v106, v166 offset:10304                     ; da982840 6a0000a6
	ds_load_u16_d16_hi v106, v166 offset:10448                  ; da9c28d0 6a0000a6
	ds_load_u16_d16 v107, v166 offset:10592                     ; da982960 6b0000a6
	ds_load_u16_d16_hi v107, v166 offset:10736                  ; da9c29f0 6b0000a6
	ds_load_u16_d16 v108, v166 offset:10880                     ; da982a80 6c0000a6
	ds_load_u16_d16_hi v108, v166 offset:11024                  ; da9c2b10 6c0000a6
	ds_load_u16_d16 v109, v166 offset:11168                     ; da982ba0 6d0000a6
	ds_load_u16_d16_hi v109, v166 offset:11312                  ; da9c2c30 6d0000a6
	s_and_b32 s60, s60, s46                                     ; 8b3c2e3c
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v5, 0, v5, s60                            ; d5010005 00f20a80
	v_cndmask_b32_e64 v92, 0, v92, s60                          ; d501005c 00f2b880
	image_load v[20:21], [v92, v5, v26], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008145c 00001a05
	ds_load_u16_d16 v110, v166 offset:11456                     ; da982cc0 6e0000a6
	image_load v[4:5], [v92, v5, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008045c 00000e05
	ds_load_u16_d16_hi v110, v166 offset:11600                  ; da9c2d50 6e0000a6
	s_and_b32 s9, s9, s8                                        ; 8b090809
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v25, 0, v95, s9                           ; d5010019 0026be80
	v_cndmask_b32_e64 v26, 0, v19, s9                           ; d501001a 00262680
	image_load v[18:19], v[25:27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081219
	ds_load_u16_d16 v111, v166 offset:11744                     ; da982de0 6f0000a6
	image_load v[22:23], [v25, v26, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081619 00001c1a
	ds_load_u16_d16_hi v111, v166 offset:11888                  ; da9c2e70 6f0000a6
	s_movk_i32 s62, 0x100                                       ; b03e0100
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870129
	v_add_nc_u32_e32 v30, s62, v30                              ; 4a3c3c3e
	v_add_nc_u32_e32 v37, s62, v37                              ; 4a4a4a3e
	v_lshrrev_b32_e32 v203, 2, v30                              ; 33963c82
	v_and_b32_e32 v30, 3, v30                                   ; 363c3c83
	v_lshrrev_b32_e32 v204, 2, v37                              ; 33984a82
	v_and_b32_e32 v37, 3, v37                                   ; 364a4a83
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c4
	v_mul_lo_u32 v203, v203, s18                                ; d72c00cb 000025cb
	v_mul_lo_u32 v204, v204, s18                                ; d72c00cc 000025cc
	v_add_lshl_u32 v34, v203, v34, 2                            ; d6470022 020a45cb
	v_add_lshl_u32 v203, v203, v32, 2                           ; d64700cb 020a41cb
	v_add_lshl_u32 v41, v204, v41, 2                            ; d6470029 020a53cc
	v_add_nc_u32_e32 v53, s62, v53                              ; 4a6a6a3e
	v_add_lshl_u32 v204, v204, v39, 2                           ; d64700cc 020a4fcc
	v_add_lshl_u32 v34, v34, v30, 3                             ; d6470022 020e3d22
	v_add_lshl_u32 v203, v203, v30, 3                           ; d64700cb 020e3dcb
	v_add_lshl_u32 v41, v41, v37, 3                             ; d6470029 020e4b29
	v_lshrrev_b32_e32 v205, 2, v53                              ; 339a6a82
	v_and_b32_e32 v53, 3, v53                                   ; 366a6a83
	v_add_lshl_u32 v204, v204, v37, 3                           ; d64700cc 020e4bcc
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_mul_lo_u32 v205, v205, s18                                ; d72c00cd 000025cd
	v_add_lshl_u32 v57, v205, v57, 2                            ; d6470039 020a73cd
	v_add_nc_u32_e32 v65, s62, v65                              ; 4a82823e
	v_add_lshl_u32 v205, v205, v55, 2                           ; d64700cd 020a6fcd
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c3
	v_add_lshl_u32 v57, v57, v53, 3                             ; d6470039 020e6b39
	v_lshrrev_b32_e32 v206, 2, v65                              ; 339c8282
	v_and_b32_e32 v65, 3, v65                                   ; 36828283
	v_add_lshl_u32 v205, v205, v53, 3                           ; d64700cd 020e6bcd
	v_mul_lo_u32 v206, v206, s18                                ; d72c00ce 000025ce
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v69, v206, v69, 2                            ; d6470045 020a8bce
	v_add_lshl_u32 v206, v206, v67, 2                           ; d64700ce 020a87ce
	v_add_lshl_u32 v69, v69, v65, 3                             ; d6470045 020e8345
	v_add_lshl_u32 v206, v206, v65, 3                           ; d64700ce 020e83ce
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[24:25], v34, s[24:27], 0 offen            ; e0540000 80461822
	buffer_load_b64 v[26:27], v203, s[24:27], 0 offen           ; e0540000 80461acb
	buffer_load_b64 v[32:33], v41, s[24:27], 0 offen            ; e0540000 80462029
	buffer_load_b64 v[34:35], v204, s[24:27], 0 offen           ; e0540000 804622cc
	buffer_load_b64 v[36:37], v57, s[24:27], 0 offen            ; e0540000 80462439
	buffer_load_b64 v[38:39], v205, s[24:27], 0 offen           ; e0540000 804626cd
	buffer_load_b64 v[56:57], v69, s[24:27], 0 offen            ; e0540000 80463845
	buffer_load_b64 v[58:59], v206, s[24:27], 0 offen           ; e0540000 80463ace
	ds_load_u16_d16 v112, v165 offset:9728                      ; da982600 700000a5
	ds_load_u16_d16_hi v112, v165 offset:9872                   ; da9c2690 700000a5
	ds_load_u16_d16 v113, v165 offset:10016                     ; da982720 710000a5
	ds_load_u16_d16_hi v113, v165 offset:10160                  ; da9c27b0 710000a5
	ds_load_u16_d16 v114, v165 offset:10304                     ; da982840 720000a5
	ds_load_u16_d16_hi v114, v165 offset:10448                  ; da9c28d0 720000a5
	ds_load_u16_d16 v115, v165 offset:10592                     ; da982960 730000a5
	ds_load_u16_d16_hi v115, v165 offset:10736                  ; da9c29f0 730000a5
	ds_load_u16_d16 v116, v165 offset:10880                     ; da982a80 740000a5
	ds_load_u16_d16_hi v116, v165 offset:11024                  ; da9c2b10 740000a5
	ds_load_u16_d16 v117, v165 offset:11168                     ; da982ba0 750000a5
	ds_load_u16_d16_hi v117, v165 offset:11312                  ; da9c2c30 750000a5
	ds_load_u16_d16 v118, v165 offset:11456                     ; da982cc0 760000a5
	ds_load_u16_d16_hi v118, v165 offset:11600                  ; da9c2d50 760000a5
	ds_load_u16_d16 v119, v165 offset:11744                     ; da982de0 770000a5
	ds_load_u16_d16_hi v119, v165 offset:11888                  ; da9c2e70 770000a5
	ds_load_b64 v[120:121], v164 offset:2592                    ; d9d80a20 780000a4
	ds_load_b64 v[122:123], v164 offset:2600                    ; d9d80a28 7a0000a4
	ds_load_b64 v[124:125], v164 offset:2608                    ; d9d80a30 7c0000a4
	ds_load_b64 v[126:127], v164 offset:2616                    ; d9d80a38 7e0000a4
	ds_load_b64 v[128:129], v164 offset:3872                    ; d9d80f20 800000a4
	ds_load_b64 v[130:131], v164 offset:3880                    ; d9d80f28 820000a4
	ds_load_b64 v[132:133], v164 offset:3888                    ; d9d80f30 840000a4
	ds_load_b64 v[134:135], v164 offset:3896                    ; d9d80f38 860000a4
	ds_load_u16_d16 v144, v166 offset:12032                     ; da982f00 900000a6
	ds_load_u16_d16_hi v144, v166 offset:12176                  ; da9c2f90 900000a6
	ds_load_u16_d16 v145, v166 offset:12320                     ; da983020 910000a6
	ds_load_u16_d16_hi v145, v166 offset:12464                  ; da9c30b0 910000a6
	ds_load_u16_d16 v146, v166 offset:12608                     ; da983140 920000a6
	ds_load_u16_d16_hi v146, v166 offset:12752                  ; da9c31d0 920000a6
	ds_load_u16_d16 v147, v166 offset:12896                     ; da983260 930000a6
	ds_load_u16_d16_hi v147, v166 offset:13040                  ; da9c32f0 930000a6
	ds_load_u16_d16 v148, v166 offset:13184                     ; da983380 940000a6
	ds_load_u16_d16_hi v148, v166 offset:13328                  ; da9c3410 940000a6
	ds_load_u16_d16 v149, v166 offset:13472                     ; da9834a0 950000a6
	ds_load_u16_d16_hi v149, v166 offset:13616                  ; da9c3530 950000a6
	ds_load_u16_d16 v150, v166 offset:13760                     ; da9835c0 960000a6
	ds_load_u16_d16_hi v150, v166 offset:13904                  ; da9c3650 960000a6
	ds_load_u16_d16 v151, v166 offset:14048                     ; da9836e0 970000a6
	ds_load_u16_d16_hi v151, v166 offset:14192                  ; da9c3770 970000a6
	ds_load_u16_d16 v152, v165 offset:12032                     ; da982f00 980000a5
	ds_load_u16_d16_hi v152, v165 offset:12176                  ; da9c2f90 980000a5
	ds_load_u16_d16 v153, v165 offset:12320                     ; da983020 990000a5
	ds_load_u16_d16_hi v153, v165 offset:12464                  ; da9c30b0 990000a5
	ds_load_u16_d16 v154, v165 offset:12608                     ; da983140 9a0000a5
	ds_load_u16_d16_hi v154, v165 offset:12752                  ; da9c31d0 9a0000a5
	ds_load_u16_d16 v155, v165 offset:12896                     ; da983260 9b0000a5
	ds_load_u16_d16_hi v155, v165 offset:13040                  ; da9c32f0 9b0000a5
	ds_load_u16_d16 v156, v165 offset:13184                     ; da983380 9c0000a5
	ds_load_u16_d16_hi v156, v165 offset:13328                  ; da9c3410 9c0000a5
	ds_load_u16_d16 v157, v165 offset:13472                     ; da9834a0 9d0000a5
	ds_load_u16_d16_hi v157, v165 offset:13616                  ; da9c3530 9d0000a5
	ds_load_u16_d16 v158, v165 offset:13760                     ; da9835c0 9e0000a5
	ds_load_u16_d16_hi v158, v165 offset:13904                  ; da9c3650 9e0000a5
	ds_load_u16_d16 v159, v165 offset:14048                     ; da9836e0 9f0000a5
	ds_load_u16_d16_hi v159, v165 offset:14192                  ; da9c3770 9f0000a5
	s_waitcnt vmcnt(27)                                         ; bf896ff7
	v_dual_cndmask_b32 v69, 0, v7 :: v_dual_cndmask_b32 v68, 0, v6 ; ca520e80 45440c80
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	v_dual_cndmask_b32 v71, 0, v9 :: v_dual_cndmask_b32 v70, 0, v8 ; ca521280 47461080
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[240:247], v[80:87], v[104:111], v[240:247] ; cc4040f0 1fc2d150
	v_wmma_f32_16x16x16_f16 v[248:255], v[96:103], v[104:111], v[248:255] ; cc4040f8 1fe2d160
	ds_store_b128 v2, v[68:71]                                  ; db7c0000 00004402
	s_waitcnt vmcnt(25)                                         ; bf8967f7
	v_cndmask_b32_e64 v68, 0, v10, s23                          ; d5010044 005e1480
	v_cndmask_b32_e64 v69, 0, v11, s23                          ; d5010045 005e1680
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[192:199], v[80:87], v[112:119], v[192:199] ; cc4040c0 1f02e150
	v_wmma_f32_16x16x16_f16 v[176:183], v[96:103], v[112:119], v[176:183] ; cc4040b0 1ec2e160
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	v_cndmask_b32_e64 v70, 0, v12, s23                          ; d5010046 005e1880
	v_cndmask_b32_e64 v71, 0, v13, s23                          ; d5010047 005e1a80
	ds_store_b128 v17, v[68:71]                                 ; db7c0000 00004411
	ds_store_b128 v29, v[212:215] offset:5120                   ; db7c1400 0000d41d
	ds_store_b128 v15, v[232:235] offset:5120                   ; db7c1400 0000e80f
	ds_store_b128 v52, v[236:239] offset:5120                   ; db7c1400 0000ec34
	ds_store_b128 v64, v[140:143] offset:5120                   ; db7c1400 00008c40
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[80:81], v164                                  ; d9d80000 500000a4
	ds_load_b64 v[82:83], v164 offset:8                         ; d9d80008 520000a4
	ds_load_b64 v[84:85], v164 offset:16                        ; d9d80010 540000a4
	ds_load_b64 v[86:87], v164 offset:24                        ; d9d80018 560000a4
	ds_load_b64 v[96:97], v164 offset:1280                      ; d9d80500 600000a4
	ds_load_b64 v[98:99], v164 offset:1288                      ; d9d80508 620000a4
	ds_load_b64 v[100:101], v164 offset:1296                    ; d9d80510 640000a4
	ds_load_b64 v[102:103], v164 offset:1304                    ; d9d80518 660000a4
	ds_load_u16_d16 v104, v166 offset:5120                      ; da981400 680000a6
	ds_load_u16_d16_hi v104, v166 offset:5264                   ; da9c1490 680000a6
	ds_load_u16_d16 v105, v166 offset:5408                      ; da981520 690000a6
	ds_load_u16_d16_hi v105, v166 offset:5552                   ; da9c15b0 690000a6
	ds_load_u16_d16 v106, v166 offset:5696                      ; da981640 6a0000a6
	ds_load_u16_d16_hi v106, v166 offset:5840                   ; da9c16d0 6a0000a6
	ds_load_u16_d16 v107, v166 offset:5984                      ; da981760 6b0000a6
	ds_load_u16_d16_hi v107, v166 offset:6128                   ; da9c17f0 6b0000a6
	ds_load_u16_d16 v108, v166 offset:6272                      ; da981880 6c0000a6
	ds_load_u16_d16_hi v108, v166 offset:6416                   ; da9c1910 6c0000a6
	ds_load_u16_d16 v109, v166 offset:6560                      ; da9819a0 6d0000a6
	ds_load_u16_d16_hi v109, v166 offset:6704                   ; da9c1a30 6d0000a6
	ds_load_u16_d16 v110, v166 offset:6848                      ; da981ac0 6e0000a6
	ds_load_u16_d16_hi v110, v166 offset:6992                   ; da9c1b50 6e0000a6
	ds_load_u16_d16 v111, v166 offset:7136                      ; da981be0 6f0000a6
	ds_load_u16_d16_hi v111, v166 offset:7280                   ; da9c1c70 6f0000a6
	ds_load_u16_d16 v112, v165 offset:5120                      ; da981400 700000a5
	ds_load_u16_d16_hi v112, v165 offset:5264                   ; da9c1490 700000a5
	ds_load_u16_d16 v113, v165 offset:5408                      ; da981520 710000a5
	ds_load_u16_d16_hi v113, v165 offset:5552                   ; da9c15b0 710000a5
	ds_load_u16_d16 v114, v165 offset:5696                      ; da981640 720000a5
	ds_load_u16_d16_hi v114, v165 offset:5840                   ; da9c16d0 720000a5
	ds_load_u16_d16 v115, v165 offset:5984                      ; da981760 730000a5
	ds_load_u16_d16_hi v115, v165 offset:6128                   ; da9c17f0 730000a5
	ds_load_u16_d16 v116, v165 offset:6272                      ; da981880 740000a5
	ds_load_u16_d16_hi v116, v165 offset:6416                   ; da9c1910 740000a5
	ds_load_u16_d16 v117, v165 offset:6560                      ; da9819a0 750000a5
	ds_load_u16_d16_hi v117, v165 offset:6704                   ; da9c1a30 750000a5
	ds_load_u16_d16 v118, v165 offset:6848                      ; da981ac0 760000a5
	ds_load_u16_d16_hi v118, v165 offset:6992                   ; da9c1b50 760000a5
	ds_load_u16_d16 v119, v165 offset:7136                      ; da981be0 770000a5
	ds_load_u16_d16_hi v119, v165 offset:7280                   ; da9c1c70 770000a5
	ds_load_b64 v[136:137], v164 offset:32                      ; d9d80020 880000a4
	ds_load_b64 v[138:139], v164 offset:40                      ; d9d80028 8a0000a4
	ds_load_b64 v[140:141], v164 offset:48                      ; d9d80030 8c0000a4
	ds_load_b64 v[142:143], v164 offset:56                      ; d9d80038 8e0000a4
	ds_load_b64 v[168:169], v164 offset:1312                    ; d9d80520 a80000a4
	ds_load_b64 v[170:171], v164 offset:1320                    ; d9d80528 aa0000a4
	ds_load_b64 v[172:173], v164 offset:1328                    ; d9d80530 ac0000a4
	ds_load_b64 v[174:175], v164 offset:1336                    ; d9d80538 ae0000a4
	ds_load_u16_d16 v184, v166 offset:7424                      ; da981d00 b80000a6
	ds_load_u16_d16_hi v184, v166 offset:7568                   ; da9c1d90 b80000a6
	ds_load_u16_d16 v185, v166 offset:7712                      ; da981e20 b90000a6
	ds_load_u16_d16_hi v185, v166 offset:7856                   ; da9c1eb0 b90000a6
	ds_load_u16_d16 v186, v166 offset:8000                      ; da981f40 ba0000a6
	ds_load_u16_d16_hi v186, v166 offset:8144                   ; da9c1fd0 ba0000a6
	ds_load_u16_d16 v187, v166 offset:8288                      ; da982060 bb0000a6
	ds_load_u16_d16_hi v187, v166 offset:8432                   ; da9c20f0 bb0000a6
	ds_load_u16_d16 v188, v166 offset:8576                      ; da982180 bc0000a6
	ds_load_u16_d16_hi v188, v166 offset:8720                   ; da9c2210 bc0000a6
	ds_load_u16_d16 v189, v166 offset:8864                      ; da9822a0 bd0000a6
	ds_load_u16_d16_hi v189, v166 offset:9008                   ; da9c2330 bd0000a6
	ds_load_u16_d16 v190, v166 offset:9152                      ; da9823c0 be0000a6
	ds_load_u16_d16_hi v190, v166 offset:9296                   ; da9c2450 be0000a6
	ds_load_u16_d16 v191, v166 offset:9440                      ; da9824e0 bf0000a6
	ds_load_u16_d16_hi v191, v166 offset:9584                   ; da9c2570 bf0000a6
	ds_load_u16_d16 v200, v165 offset:7424                      ; da981d00 c80000a5
	ds_load_u16_d16_hi v200, v165 offset:7568                   ; da9c1d90 c80000a5
	ds_load_u16_d16 v201, v165 offset:7712                      ; da981e20 c90000a5
	ds_load_u16_d16_hi v201, v165 offset:7856                   ; da9c1eb0 c90000a5
	ds_load_u16_d16 v202, v165 offset:8000                      ; da981f40 ca0000a5
	ds_load_u16_d16_hi v202, v165 offset:8144                   ; da9c1fd0 ca0000a5
	ds_load_u16_d16 v203, v165 offset:8288                      ; da982060 cb0000a5
	ds_load_u16_d16_hi v203, v165 offset:8432                   ; da9c20f0 cb0000a5
	ds_load_u16_d16 v204, v165 offset:8576                      ; da982180 cc0000a5
	ds_load_u16_d16_hi v204, v165 offset:8720                   ; da9c2210 cc0000a5
	ds_load_u16_d16 v205, v165 offset:8864                      ; da9822a0 cd0000a5
	ds_load_u16_d16_hi v205, v165 offset:9008                   ; da9c2330 cd0000a5
	ds_load_u16_d16 v206, v165 offset:9152                      ; da9823c0 ce0000a5
	ds_load_u16_d16_hi v206, v165 offset:9296                   ; da9c2450 ce0000a5
	ds_load_u16_d16 v207, v165 offset:9440                      ; da9824e0 cf0000a5
	ds_load_u16_d16_hi v207, v165 offset:9584                   ; da9c2570 cf0000a5
	v_wmma_f32_16x16x16_f16 v[240:247], v[120:127], v[144:151], v[240:247] ; cc4040f0 1fc32178
	v_wmma_f32_16x16x16_f16 v[248:255], v[128:135], v[144:151], v[248:255] ; cc4040f8 1fe32180
	v_wmma_f32_16x16x16_f16 v[192:199], v[120:127], v[152:159], v[192:199] ; cc4040c0 1f033178
	v_wmma_f32_16x16x16_f16 v[176:183], v[128:135], v[152:159], v[176:183] ; cc4040b0 1ec33180
	s_waitcnt vmcnt(23)                                         ; bf895ff7
	v_cndmask_b32_e64 v8, 0, v42, s42                           ; d5010008 00aa5480
	v_cndmask_b32_e64 v9, 0, v43, s42                           ; d5010009 00aa5680
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	v_cndmask_b32_e64 v10, 0, v44, s42                          ; d501000a 00aa5880
	v_cndmask_b32_e64 v11, 0, v45, s42                          ; d501000b 00aa5a80
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[240:247], v[80:87], v[104:111], v[240:247] ; cc4040f0 1fc2d150
	v_wmma_f32_16x16x16_f16 v[248:255], v[96:103], v[104:111], v[248:255] ; cc4040f8 1fe2d160
	ds_store_b128 v2, v[8:11] offset:2560                       ; db7c0a00 00000802
	s_waitcnt vmcnt(21)                                         ; bf8957f7
	v_cndmask_b32_e64 v8, 0, v46, s44                           ; d5010008 00b25c80
	v_cndmask_b32_e64 v9, 0, v47, s44                           ; d5010009 00b25e80
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	v_cndmask_b32_e64 v10, 0, v48, s44                          ; d501000a 00b26080
	v_cndmask_b32_e64 v11, 0, v49, s44                          ; d501000b 00b26280
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[192:199], v[80:87], v[112:119], v[192:199] ; cc4040c0 1f02e150
	v_wmma_f32_16x16x16_f16 v[176:183], v[96:103], v[112:119], v[176:183] ; cc4040b0 1ec2e160
	ds_store_b128 v17, v[8:11] offset:2560                      ; db7c0a00 00000811
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v29, v[60:63] offset:9728                     ; db7c2600 00003c1d
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v15, v[72:75] offset:9728                     ; db7c2600 0000480f
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v52, v[76:79] offset:9728                     ; db7c2600 00004c34
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v64, v[88:91] offset:9728                     ; db7c2600 00005840
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[40:41], v164 offset:2560                      ; d9d80a00 280000a4
	ds_load_b64 v[42:43], v164 offset:2568                      ; d9d80a08 2a0000a4
	ds_load_b64 v[44:45], v164 offset:2576                      ; d9d80a10 2c0000a4
	ds_load_b64 v[46:47], v164 offset:2584                      ; d9d80a18 2e0000a4
	ds_load_b64 v[72:73], v164 offset:3840                      ; d9d80f00 480000a4
	ds_load_b64 v[74:75], v164 offset:3848                      ; d9d80f08 4a0000a4
	ds_load_b64 v[76:77], v164 offset:3856                      ; d9d80f10 4c0000a4
	ds_load_b64 v[78:79], v164 offset:3864                      ; d9d80f18 4e0000a4
	ds_load_u16_d16 v80, v166 offset:9728                       ; da982600 500000a6
	ds_load_u16_d16_hi v80, v166 offset:9872                    ; da9c2690 500000a6
	ds_load_u16_d16 v81, v166 offset:10016                      ; da982720 510000a6
	ds_load_u16_d16_hi v81, v166 offset:10160                   ; da9c27b0 510000a6
	ds_load_u16_d16 v82, v166 offset:10304                      ; da982840 520000a6
	ds_load_u16_d16_hi v82, v166 offset:10448                   ; da9c28d0 520000a6
	ds_load_u16_d16 v83, v166 offset:10592                      ; da982960 530000a6
	ds_load_u16_d16_hi v83, v166 offset:10736                   ; da9c29f0 530000a6
	ds_load_u16_d16 v84, v166 offset:10880                      ; da982a80 540000a6
	ds_load_u16_d16_hi v84, v166 offset:11024                   ; da9c2b10 540000a6
	ds_load_u16_d16 v85, v166 offset:11168                      ; da982ba0 550000a6
	ds_load_u16_d16_hi v85, v166 offset:11312                   ; da9c2c30 550000a6
	ds_load_u16_d16 v86, v166 offset:11456                      ; da982cc0 560000a6
	ds_load_u16_d16_hi v86, v166 offset:11600                   ; da9c2d50 560000a6
	ds_load_u16_d16 v87, v166 offset:11744                      ; da982de0 570000a6
	ds_load_u16_d16_hi v87, v166 offset:11888                   ; da9c2e70 570000a6
	ds_load_u16_d16 v88, v165 offset:9728                       ; da982600 580000a5
	ds_load_u16_d16_hi v88, v165 offset:9872                    ; da9c2690 580000a5
	ds_load_u16_d16 v89, v165 offset:10016                      ; da982720 590000a5
	ds_load_u16_d16_hi v89, v165 offset:10160                   ; da9c27b0 590000a5
	ds_load_u16_d16 v90, v165 offset:10304                      ; da982840 5a0000a5
	ds_load_u16_d16_hi v90, v165 offset:10448                   ; da9c28d0 5a0000a5
	ds_load_u16_d16 v91, v165 offset:10592                      ; da982960 5b0000a5
	ds_load_u16_d16_hi v91, v165 offset:10736                   ; da9c29f0 5b0000a5
	ds_load_u16_d16 v92, v165 offset:10880                      ; da982a80 5c0000a5
	ds_load_u16_d16_hi v92, v165 offset:11024                   ; da9c2b10 5c0000a5
	ds_load_u16_d16 v93, v165 offset:11168                      ; da982ba0 5d0000a5
	ds_load_u16_d16_hi v93, v165 offset:11312                   ; da9c2c30 5d0000a5
	ds_load_u16_d16 v94, v165 offset:11456                      ; da982cc0 5e0000a5
	ds_load_u16_d16_hi v94, v165 offset:11600                   ; da9c2d50 5e0000a5
	ds_load_u16_d16 v95, v165 offset:11744                      ; da982de0 5f0000a5
	ds_load_u16_d16_hi v95, v165 offset:11888                   ; da9c2e70 5f0000a5
	ds_load_b64 v[96:97], v164 offset:2592                      ; d9d80a20 600000a4
	ds_load_b64 v[98:99], v164 offset:2600                      ; d9d80a28 620000a4
	ds_load_b64 v[100:101], v164 offset:2608                    ; d9d80a30 640000a4
	ds_load_b64 v[102:103], v164 offset:2616                    ; d9d80a38 660000a4
	ds_load_b64 v[104:105], v164 offset:3872                    ; d9d80f20 680000a4
	ds_load_b64 v[106:107], v164 offset:3880                    ; d9d80f28 6a0000a4
	ds_load_b64 v[108:109], v164 offset:3888                    ; d9d80f30 6c0000a4
	ds_load_b64 v[110:111], v164 offset:3896                    ; d9d80f38 6e0000a4
	ds_load_u16_d16 v112, v166 offset:12032                     ; da982f00 700000a6
	ds_load_u16_d16_hi v112, v166 offset:12176                  ; da9c2f90 700000a6
	ds_load_u16_d16 v113, v166 offset:12320                     ; da983020 710000a6
	ds_load_u16_d16_hi v113, v166 offset:12464                  ; da9c30b0 710000a6
	ds_load_u16_d16 v114, v166 offset:12608                     ; da983140 720000a6
	ds_load_u16_d16_hi v114, v166 offset:12752                  ; da9c31d0 720000a6
	ds_load_u16_d16 v115, v166 offset:12896                     ; da983260 730000a6
	ds_load_u16_d16_hi v115, v166 offset:13040                  ; da9c32f0 730000a6
	ds_load_u16_d16 v116, v166 offset:13184                     ; da983380 740000a6
	ds_load_u16_d16_hi v116, v166 offset:13328                  ; da9c3410 740000a6
	ds_load_u16_d16 v117, v166 offset:13472                     ; da9834a0 750000a6
	ds_load_u16_d16_hi v117, v166 offset:13616                  ; da9c3530 750000a6
	ds_load_u16_d16 v118, v166 offset:13760                     ; da9835c0 760000a6
	ds_load_u16_d16_hi v118, v166 offset:13904                  ; da9c3650 760000a6
	ds_load_u16_d16 v119, v166 offset:14048                     ; da9836e0 770000a6
	ds_load_u16_d16_hi v119, v166 offset:14192                  ; da9c3770 770000a6
	ds_load_u16_d16 v120, v165 offset:12032                     ; da982f00 780000a5
	ds_load_u16_d16_hi v120, v165 offset:12176                  ; da9c2f90 780000a5
	ds_load_u16_d16 v121, v165 offset:12320                     ; da983020 790000a5
	ds_load_u16_d16_hi v121, v165 offset:12464                  ; da9c30b0 790000a5
	ds_load_u16_d16 v122, v165 offset:12608                     ; da983140 7a0000a5
	ds_load_u16_d16_hi v122, v165 offset:12752                  ; da9c31d0 7a0000a5
	ds_load_u16_d16 v123, v165 offset:12896                     ; da983260 7b0000a5
	ds_load_u16_d16_hi v123, v165 offset:13040                  ; da9c32f0 7b0000a5
	ds_load_u16_d16 v124, v165 offset:13184                     ; da983380 7c0000a5
	ds_load_u16_d16_hi v124, v165 offset:13328                  ; da9c3410 7c0000a5
	ds_load_u16_d16 v125, v165 offset:13472                     ; da9834a0 7d0000a5
	ds_load_u16_d16_hi v125, v165 offset:13616                  ; da9c3530 7d0000a5
	ds_load_u16_d16 v126, v165 offset:13760                     ; da9835c0 7e0000a5
	ds_load_u16_d16_hi v126, v165 offset:13904                  ; da9c3650 7e0000a5
	ds_load_u16_d16 v127, v165 offset:14048                     ; da9836e0 7f0000a5
	ds_load_u16_d16_hi v127, v165 offset:14192                  ; da9c3770 7f0000a5
	v_wmma_f32_16x16x16_f16 v[240:247], v[136:143], v[184:191], v[240:247] ; cc4040f0 1fc37188
	v_wmma_f32_16x16x16_f16 v[248:255], v[168:175], v[184:191], v[248:255] ; cc4040f8 1fe371a8
	v_wmma_f32_16x16x16_f16 v[192:199], v[136:143], v[200:207], v[192:199] ; cc4040c0 1f039188
	v_wmma_f32_16x16x16_f16 v[176:183], v[168:175], v[200:207], v[176:183] ; cc4040b0 1ec391a8
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_cndmask_b32_e64 v8, 0, v20, s60                           ; d5010008 00f22880
	v_cndmask_b32_e64 v9, 0, v21, s60                           ; d5010009 00f22a80
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_cndmask_b32_e64 v10, 0, v4, s60                           ; d501000a 00f20880
	v_cndmask_b32_e64 v11, 0, v5, s60                           ; d501000b 00f20a80
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_cndmask_b32_e64 v4, 0, v18, s9                            ; d5010004 00262480
	v_cndmask_b32_e64 v5, 0, v19, s9                            ; d5010005 00262680
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_cndmask_b32_e64 v6, 0, v22, s9                            ; d5010006 00262c80
	v_cndmask_b32_e64 v7, 0, v23, s9                            ; d5010007 00262e80
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[240:247], v[40:47], v[80:87], v[240:247] ; cc4040f0 1fc2a128
	v_wmma_f32_16x16x16_f16 v[248:255], v[72:79], v[80:87], v[248:255] ; cc4040f8 1fe2a148
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[192:199], v[40:47], v[88:95], v[192:199] ; cc4040c0 1f02b128
	v_wmma_f32_16x16x16_f16 v[176:183], v[72:79], v[88:95], v[176:183] ; cc4040b0 1ec2b148
	ds_store_b128 v2, v[8:11]                                   ; db7c0000 00000802
	ds_store_b128 v17, v[4:7]                                   ; db7c0000 00000411
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v29, v[24:27] offset:5120                     ; db7c1400 0000181d
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v15, v[32:35] offset:5120                     ; db7c1400 0000200f
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v52, v[36:39] offset:5120                     ; db7c1400 00002434
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v64, v[56:59] offset:5120                     ; db7c1400 00003840
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v164                                    ; d9d80000 080000a4
	ds_load_b64 v[10:11], v164 offset:8                         ; d9d80008 0a0000a4
	ds_load_b64 v[12:13], v164 offset:16                        ; d9d80010 0c0000a4
	ds_load_b64 v[14:15], v164 offset:24                        ; d9d80018 0e0000a4
	ds_load_b64 v[16:17], v164 offset:1280                      ; d9d80500 100000a4
	ds_load_b64 v[18:19], v164 offset:1288                      ; d9d80508 120000a4
	ds_load_b64 v[20:21], v164 offset:1296                      ; d9d80510 140000a4
	ds_load_b64 v[22:23], v164 offset:1304                      ; d9d80518 160000a4
	ds_load_u16_d16 v24, v166 offset:5120                       ; da981400 180000a6
	ds_load_u16_d16_hi v24, v166 offset:5264                    ; da9c1490 180000a6
	ds_load_u16_d16 v25, v166 offset:5408                       ; da981520 190000a6
	ds_load_u16_d16_hi v25, v166 offset:5552                    ; da9c15b0 190000a6
	ds_load_u16_d16 v26, v166 offset:5696                       ; da981640 1a0000a6
	ds_load_u16_d16_hi v26, v166 offset:5840                    ; da9c16d0 1a0000a6
	ds_load_u16_d16 v27, v166 offset:5984                       ; da981760 1b0000a6
	ds_load_u16_d16_hi v27, v166 offset:6128                    ; da9c17f0 1b0000a6
	ds_load_u16_d16 v28, v166 offset:6272                       ; da981880 1c0000a6
	ds_load_u16_d16_hi v28, v166 offset:6416                    ; da9c1910 1c0000a6
	ds_load_u16_d16 v29, v166 offset:6560                       ; da9819a0 1d0000a6
	ds_load_u16_d16_hi v29, v166 offset:6704                    ; da9c1a30 1d0000a6
	ds_load_u16_d16 v30, v166 offset:6848                       ; da981ac0 1e0000a6
	ds_load_u16_d16_hi v30, v166 offset:6992                    ; da9c1b50 1e0000a6
	ds_load_u16_d16 v31, v166 offset:7136                       ; da981be0 1f0000a6
	ds_load_u16_d16_hi v31, v166 offset:7280                    ; da9c1c70 1f0000a6
	ds_load_u16_d16 v32, v165 offset:5120                       ; da981400 200000a5
	ds_load_u16_d16_hi v32, v165 offset:5264                    ; da9c1490 200000a5
	ds_load_u16_d16 v33, v165 offset:5408                       ; da981520 210000a5
	ds_load_u16_d16_hi v33, v165 offset:5552                    ; da9c15b0 210000a5
	ds_load_u16_d16 v34, v165 offset:5696                       ; da981640 220000a5
	ds_load_u16_d16_hi v34, v165 offset:5840                    ; da9c16d0 220000a5
	ds_load_u16_d16 v35, v165 offset:5984                       ; da981760 230000a5
	ds_load_u16_d16_hi v35, v165 offset:6128                    ; da9c17f0 230000a5
	ds_load_u16_d16 v36, v165 offset:6272                       ; da981880 240000a5
	ds_load_u16_d16_hi v36, v165 offset:6416                    ; da9c1910 240000a5
	ds_load_u16_d16 v37, v165 offset:6560                       ; da9819a0 250000a5
	ds_load_u16_d16_hi v37, v165 offset:6704                    ; da9c1a30 250000a5
	ds_load_u16_d16 v38, v165 offset:6848                       ; da981ac0 260000a5
	ds_load_u16_d16_hi v38, v165 offset:6992                    ; da9c1b50 260000a5
	ds_load_u16_d16 v39, v165 offset:7136                       ; da981be0 270000a5
	ds_load_u16_d16_hi v39, v165 offset:7280                    ; da9c1c70 270000a5
	ds_load_b64 v[40:41], v164 offset:32                        ; d9d80020 280000a4
	ds_load_b64 v[42:43], v164 offset:40                        ; d9d80028 2a0000a4
	ds_load_b64 v[44:45], v164 offset:48                        ; d9d80030 2c0000a4
	ds_load_b64 v[46:47], v164 offset:56                        ; d9d80038 2e0000a4
	ds_load_b64 v[48:49], v164 offset:1312                      ; d9d80520 300000a4
	ds_load_b64 v[50:51], v164 offset:1320                      ; d9d80528 320000a4
	ds_load_b64 v[52:53], v164 offset:1328                      ; d9d80530 340000a4
	ds_load_b64 v[54:55], v164 offset:1336                      ; d9d80538 360000a4
	ds_load_u16_d16 v56, v166 offset:7424                       ; da981d00 380000a6
	ds_load_u16_d16_hi v56, v166 offset:7568                    ; da9c1d90 380000a6
	ds_load_u16_d16 v57, v166 offset:7712                       ; da981e20 390000a6
	ds_load_u16_d16_hi v57, v166 offset:7856                    ; da9c1eb0 390000a6
	ds_load_u16_d16 v58, v166 offset:8000                       ; da981f40 3a0000a6
	ds_load_u16_d16_hi v58, v166 offset:8144                    ; da9c1fd0 3a0000a6
	ds_load_u16_d16 v59, v166 offset:8288                       ; da982060 3b0000a6
	ds_load_u16_d16_hi v59, v166 offset:8432                    ; da9c20f0 3b0000a6
	ds_load_u16_d16 v60, v166 offset:8576                       ; da982180 3c0000a6
	ds_load_u16_d16_hi v60, v166 offset:8720                    ; da9c2210 3c0000a6
	ds_load_u16_d16 v61, v166 offset:8864                       ; da9822a0 3d0000a6
	ds_load_u16_d16_hi v61, v166 offset:9008                    ; da9c2330 3d0000a6
	ds_load_u16_d16 v62, v166 offset:9152                       ; da9823c0 3e0000a6
	ds_load_u16_d16_hi v62, v166 offset:9296                    ; da9c2450 3e0000a6
	ds_load_u16_d16 v63, v166 offset:9440                       ; da9824e0 3f0000a6
	ds_load_u16_d16_hi v63, v166 offset:9584                    ; da9c2570 3f0000a6
	ds_load_u16_d16 v64, v165 offset:7424                       ; da981d00 400000a5
	ds_load_u16_d16_hi v64, v165 offset:7568                    ; da9c1d90 400000a5
	ds_load_u16_d16 v65, v165 offset:7712                       ; da981e20 410000a5
	ds_load_u16_d16_hi v65, v165 offset:7856                    ; da9c1eb0 410000a5
	ds_load_u16_d16 v66, v165 offset:8000                       ; da981f40 420000a5
	ds_load_u16_d16_hi v66, v165 offset:8144                    ; da9c1fd0 420000a5
	ds_load_u16_d16 v67, v165 offset:8288                       ; da982060 430000a5
	ds_load_u16_d16_hi v67, v165 offset:8432                    ; da9c20f0 430000a5
	ds_load_u16_d16 v68, v165 offset:8576                       ; da982180 440000a5
	ds_load_u16_d16_hi v68, v165 offset:8720                    ; da9c2210 440000a5
	ds_load_u16_d16 v69, v165 offset:8864                       ; da9822a0 450000a5
	ds_load_u16_d16_hi v69, v165 offset:9008                    ; da9c2330 450000a5
	ds_load_u16_d16 v70, v165 offset:9152                       ; da9823c0 460000a5
	ds_load_u16_d16_hi v70, v165 offset:9296                    ; da9c2450 460000a5
	ds_load_u16_d16 v71, v165 offset:9440                       ; da9824e0 470000a5
	ds_load_u16_d16_hi v71, v165 offset:9584                    ; da9c2570 470000a5
	v_wmma_f32_16x16x16_f16 v[240:247], v[96:103], v[112:119], v[240:247] ; cc4040f0 1fc2e160
	v_wmma_f32_16x16x16_f16 v[248:255], v[104:111], v[112:119], v[248:255] ; cc4040f8 1fe2e168
	v_wmma_f32_16x16x16_f16 v[192:199], v[96:103], v[120:127], v[192:199] ; cc4040c0 1f02f160
	v_wmma_f32_16x16x16_f16 v[176:183], v[104:111], v[120:127], v[176:183] ; cc4040b0 1ec2f168
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[240:247], v[8:15], v[24:31], v[240:247] ; cc4040f0 1fc23108
	v_wmma_f32_16x16x16_f16 v[248:255], v[16:23], v[24:31], v[248:255] ; cc4040f8 1fe23110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_and_b32_e32 v162, -16, v162                               ; 374544d0
	v_lshlrev_b32_e32 v163, 2, v163                             ; 31474682
	s_lshl_b32 s54, s54, 10                                     ; 84368a36
	v_wmma_f32_16x16x16_f16 v[192:199], v[8:15], v[32:39], v[192:199] ; cc4040c0 1f024108
	v_wmma_f32_16x16x16_f16 v[176:183], v[16:23], v[32:39], v[176:183] ; cc4040b0 1ec24110
	s_add_u32 s63, s54, s14                                     ; 803f0e36
	v_lshlrev_b32_e32 v208, 4, v162                             ; 31a14484
	v_wmma_f32_16x16x16_f16 v[240:247], v[40:47], v[56:63], v[240:247] ; cc4040f0 1fc27128
	s_lshr_b32 s63, s63, 2                                      ; 853f823f
	s_add_u32 s64, s54, s57                                     ; 80403936
	v_wmma_f32_16x16x16_f16 v[248:255], v[48:55], v[56:63], v[248:255] ; cc4040f8 1fe27130
	v_add_lshl_u32 v207, s63, v162, 4                           ; d64700cf 0213443f
	v_lshl_add_u32 v209, s63, 4, v208                           ; d64600d1 0741083f
	s_lshr_b32 s64, s64, 2                                      ; 85408240
	s_addk_i32 s54, 0x400                                       ; b7b60400
	v_lshl_add_u32 v211, s64, 4, v208                           ; d64600d3 07410840
	v_add_lshl_u32 v210, s64, v162, 4                           ; d64700d2 02134440
	s_add_u32 s14, s54, s14                                     ; 800e0e36
	v_add_nc_u32_e32 v207, v207, v163                           ; 4b9f47cf
	v_add_nc_u32_e32 v209, v209, v163                           ; 4ba347d1
	s_lshr_b32 s14, s14, 2                                      ; 850e820e
	v_add_nc_u32_e32 v211, v211, v163                           ; 4ba747d3
	v_add_nc_u32_e32 v210, v210, v163                           ; 4ba547d2
	v_add_lshl_u32 v212, s14, v162, 4                           ; d64700d4 0213440e
	s_add_u32 s54, s54, s57                                     ; 80363936
	v_wmma_f32_16x16x16_f16 v[192:199], v[40:47], v[64:71], v[192:199] ; cc4040c0 1f028128
	v_lshl_add_u32 v213, s14, 4, v208                           ; d64600d5 0741080e
	v_wmma_f32_16x16x16_f16 v[176:183], v[48:55], v[64:71], v[176:183] ; cc4040b0 1ec28130
	s_lshr_b32 s54, s54, 2                                      ; 85368236
	v_add_nc_u32_e32 v212, v212, v163                           ; 4ba947d4
	v_add_nc_u32_e32 v213, v213, v163                           ; 4bab47d5
	v_lshl_add_u32 v208, s54, 4, v208                           ; d64600d0 07410836
	v_add_lshl_u32 v162, s54, v162, 4                           ; d64700a2 02134436
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_nc_u32_e32 v208, v208, v163                           ; 4ba147d0
	v_add_nc_u32_e32 v162, v162, v163                           ; 4b4547a2
	ds_store_2addr_stride64_b32 v207, v240, v241 offset1:2      ; d83c0200 00f1f0cf
	ds_store_2addr_stride64_b32 v209, v242, v243 offset0:4 offset1:6 ; d83c0604 00f3f2d1
	ds_store_2addr_stride64_b32 v209, v244, v245 offset0:8 offset1:10 ; d83c0a08 00f5f4d1
	ds_store_2addr_stride64_b32 v209, v246, v247 offset0:12 offset1:14 ; d83c0e0c 00f7f6d1
	ds_store_2addr_stride64_b32 v210, v192, v193 offset1:2      ; d83c0200 00c1c0d2
	ds_store_2addr_stride64_b32 v211, v194, v195 offset0:4 offset1:6 ; d83c0604 00c3c2d3
	ds_store_2addr_stride64_b32 v211, v196, v197 offset0:8 offset1:10 ; d83c0a08 00c5c4d3
	ds_store_2addr_stride64_b32 v211, v198, v199 offset0:12 offset1:14 ; d83c0e0c 00c7c6d3
	ds_store_2addr_stride64_b32 v212, v248, v249 offset1:2      ; d83c0200 00f9f8d4
	ds_store_2addr_stride64_b32 v213, v250, v251 offset0:4 offset1:6 ; d83c0604 00fbfad5
	ds_store_2addr_stride64_b32 v213, v252, v253 offset0:8 offset1:10 ; d83c0a08 00fdfcd5
	ds_store_2addr_stride64_b32 v213, v254, v255 offset0:12 offset1:14 ; d83c0e0c 00fffed5
	ds_store_2addr_stride64_b32 v162, v176, v177 offset1:2      ; d83c0200 00b1b0a2
	ds_store_2addr_stride64_b32 v208, v178, v179 offset0:4 offset1:6 ; d83c0604 00b3b2d0
	ds_store_2addr_stride64_b32 v208, v180, v181 offset0:8 offset1:10 ; d83c0a08 00b5b4d0
	ds_store_2addr_stride64_b32 v208, v182, v183 offset0:12 offset1:14 ; d83c0e0c 00b7b6d0
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_mov_b32 s0, exec_lo                                       ; be80007e
BB2:
	v_cmpx_le_u32_e32 0x200, v0                                 ; 7d9600ff 00000200
BB3:
	s_and_not1_b32 s0, s0, exec_lo                              ; 91007e00
	s_cbranch_scc0 BB16                                         ; bfa100fe
BB7:
	s_mov_b32 exec_lo, s0                                       ; befe0000
	v_lshrrev_b32_e32 v1, 4, v0                                 ; 32020084
	v_lshrrev_b32_e32 v3, 8, v0                                 ; 32060088
	v_and_b32_e32 v4, 15, v0                                    ; 3608008f
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870113
	v_and_b32_e32 v2, 15, v1                                    ; 3604028f
	v_add_nc_u32_e32 v6, s11, v4                                ; 4a0c080b
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870112
	v_lshl_add_u32 v3, v3, 4, v2                                ; d6460003 04090903
	v_cmp_gt_u32_e64 s1, s18, v6                                ; d44c0001 00020c12
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v3, s12, v3                                ; 4a06060c
	v_cmp_gt_u32_e32 vcc_lo, s17, v3                            ; 7c980611
	s_and_b32 s1, vcc_lo, s1                                    ; 8b01016a
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_and_b32 exec_lo, s1, exec_lo                              ; 8b7e7e01
	s_cbranch_execz BB13                                        ; bfa500e8
BB8:
	s_clause 0x1                                                ; bf850001
	s_load_b256 s[24:31], s[2:3], 0x60                          ; f40c0601 f8000060
	s_load_b256 s[32:39], s[2:3], 0xa0                          ; f40c0801 f80000a0
	v_lshlrev_b32_e32 v4, 2, v4                                 ; 30080882
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshl_add_u32 v1, v1, 6, v4                                ; d6460001 04110d01
	v_lshrrev_b32_e32 v1, 2, v1                                 ; 32020282
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_lshlrev_b32_e32 v1, 4, v1                                 ; 30020284
	ds_load_b64 v[4:5], v1                                      ; d9d80000 04000001
	ds_load_b64 v[8:9], v1 offset:8                             ; d9d80008 08000001
	s_load_b256 s[40:47], s[2:3], null                          ; f40c0a01 f8000000
	v_mov_b32_e32 v7, 0                                         ; 7e0e0280
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	image_load v[12:15], v[6:7], s[24:31] dmask:0xf dim:SQ_RSRC_IMG_2D unorm ; f0000f84 00060c06
	v_mul_hi_u32 v1, v3, s10                                    ; d72d0001 00001503
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_add_nc_u32_e32 v11, 1, v1                                 ; 4a160281
	v_mul_lo_u32 v2, v1, s16                                    ; d72c0002 00002101
	v_sub_nc_u32_e32 v3, v3, v2                                 ; 4c060503
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b1
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_cndmask_b32_e32 v1, v1, v11, vcc_lo                       ; 02021701
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v16, 1, v1 ; ca600f03 03100281
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_subrev_nc_u32_e32 v10, s16, v3                            ; 4e140610
	v_cmp_le_u32_e64 s1, s16, v3                                ; d44b0001 00020610
	v_cndmask_b32_e64 v3, v3, v10, s1                           ; d5010003 00061503
	v_cndmask_b32_e64 v1, v1, v16, s1                           ; d5010001 00062101
	image_load v[10:11], [v3, v1, v6], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080a03 00000601
	s_movk_i32 s4, 0xfff                                        ; b0040fff
	s_movk_i32 s6, 0xe000                                       ; b006e000
	s_mov_b32 s8, 0x4b800000                                    ; be8800ff 4b800000
	s_mov_b32 s5, 0x38800000                                    ; be8500ff 38800000
	s_mov_b32 s9, 0x33800000                                    ; be8900ff 33800000
	s_mov_b32 s13, 0x477fe000                                   ; be8d00ff 477fe000
	s_brev_b32 s14, 1                                           ; be8e0481
	s_bfm_b32 s15, 8, 23                                        ; 950f9788
	v_cvt_f16_f32_e32 v17.l, s7                                 ; 7e221407
	s_waitcnt vmcnt(1)                                          ; bf8907f7
	v_add_f32_e32 v4, v4, v12                                   ; 06081904
	v_dual_add_f32 v8, v8, v14 :: v_dual_add_f32 v5, v5, v13    ; c9081d08 08041b05
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c2
	v_cmp_gt_f32_e64 vcc_lo, s5, |v4|                           ; d414026a 00020805
	v_bfe_u32 v18, v4, 13, 1                                    ; d6100012 02051b04
	v_bfe_u32 v20, v8, 13, 1                                    ; d6100014 02051b08
	v_bfe_u32 v19, v5, 13, 1                                    ; d6100013 02051b05
	v_add3_u32 v18, v18, s4, v4                                 ; d6550012 04100912
	v_add3_u32 v20, v20, s4, v8                                 ; d6550014 04200914
	v_add3_u32 v19, v19, s4, v5                                 ; d6550013 04140913
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870113
	v_dual_add_f32 v9, v9, v15 :: v_dual_and_b32 v18, s6, v18   ; c9241f09 09122406
	v_dual_mul_f32 v22, s8, v4 :: v_dual_and_b32 v19, s6, v19   ; c8e40808 16122606
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_bfe_u32 v21, v9, 13, 1                                    ; d6100015 02051b09
	v_and_or_b32 v26, s14, v4, s15                              ; d657001a 003e080e
	v_rndne_f32_e32 v22, v22                                    ; 7e2c4716
	v_add3_u32 v21, v21, s4, v9                                 ; d6550015 04240915
	v_and_or_b32 v27, s14, v5, s15                              ; d657001b 003e0a0e
	v_dual_mul_f32 v22, s9, v22 :: v_dual_mul_f32 v23, s8, v5   ; c8c62c09 16160a08
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_dual_mul_f32 v24, s8, v8 :: v_dual_and_b32 v21, s6, v21   ; c8e41008 18142a06
	v_and_or_b32 v28, s14, v8, s15                              ; d657001c 003e100e
	v_rndne_f32_e32 v23, v23                                    ; 7e2e4717
	v_rndne_f32_e32 v24, v24                                    ; 7e304718
	v_and_or_b32 v29, s14, v9, s15                              ; d657001d 003e120e
	v_dual_cndmask_b32 v18, v18, v22 :: v_dual_mul_f32 v23, s9, v23 ; ca462d12 12162e09
	v_cmp_gt_f32_e64 vcc_lo, s5, |v5|                           ; d414026a 00020a05
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3) ; bf870194
	v_dual_mul_f32 v25, s8, v9 :: v_dual_mul_f32 v24, s9, v24   ; c8c61208 19183009
	v_dual_cndmask_b32 v19, v19, v23 :: v_dual_and_b32 v20, s6, v20 ; ca642f13 13142806
	v_cmp_gt_f32_e64 vcc_lo, s5, |v8|                           ; d414026a 00021005
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_rndne_f32_e32 v25, v25                                    ; 7e324719
	v_dual_mul_f32 v25, s9, v25 :: v_dual_cndmask_b32 v20, v20, v24 ; c8d23209 19143114
	v_cmp_gt_f32_e64 vcc_lo, s5, |v9|                           ; d414026a 00021205
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_cndmask_b32_e32 v21, v21, v25, vcc_lo                     ; 022a3315
	v_cmp_lt_f32_e64 vcc_lo, s13, |v18|                         ; d411026a 0002240d
	v_cndmask_b32_e32 v18, v18, v26, vcc_lo                     ; 02243512
	v_cmp_lt_f32_e64 vcc_lo, s13, |v19|                         ; d411026a 0002260d
	v_cndmask_b32_e32 v19, v19, v27, vcc_lo                     ; 02263713
	v_cmp_lt_f32_e64 vcc_lo, s13, |v20|                         ; d411026a 0002280d
	v_cndmask_b32_e32 v20, v20, v28, vcc_lo                     ; 02283914
	v_cmp_lt_f32_e64 vcc_lo, s13, |v21|                         ; d411026a 00022a0d
	v_cndmask_b32_e32 v21, v21, v29, vcc_lo                     ; 022a3b15
	v_cmp_neq_f32_e32 vcc_lo, v4, v4                            ; 7c3a0904
	v_cndmask_b32_e32 v18, v18, v4, vcc_lo                      ; 02240912
	v_cmp_neq_f32_e32 vcc_lo, v5, v5                            ; 7c3a0b05
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_cvt_f16_f32_e32 v30.l, v18                                ; 7e3c1512
	v_cndmask_b32_e32 v19, v19, v5, vcc_lo                      ; 02260b13
	v_cmp_neq_f32_e32 vcc_lo, v8, v8                            ; 7c3a1108
	v_cvt_f16_f32_e32 v30.h, v19                                ; 7f3c1513
	v_cndmask_b32_e32 v20, v20, v8, vcc_lo                      ; 02281114
	v_cmp_neq_f32_e32 vcc_lo, v9, v9                            ; 7c3a1309
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_pk_fma_f16 v10, v17, v10, v30 op_sel_hi:[0,1,1] neg_lo:[1,0,0] neg_hi:[1,0,0] ; cc0e410a 347a1511
	v_cvt_f16_f32_e32 v31.l, v20                                ; 7e3e1514
	v_cndmask_b32_e32 v21, v21, v9, vcc_lo                      ; 022a1315
	v_pk_max_f16 v10, v10, 0 op_sel_hi:[1,0]                    ; cc12000a 0801010a
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870112
	v_cvt_f16_f32_e32 v31.h, v21                                ; 7f3e1515
	v_cvt_f32_f16_e32 v34, v10.h                                ; 7e44178a
	v_fma_mix_f32 v40, s8, v10, neg(0) op_sel_hi:[0,1,0]        ; cc200028 92021408
	v_cvt_f32_f16_e32 v32, v10.l                                ; 7e40170a
	v_fma_mix_f32 v10, s8, v10, neg(0) op_sel:[0,1,0] op_sel_hi:[0,1,0] ; cc20100a 92021408
	v_pk_fma_f16 v11, v17, v11, v31 op_sel_hi:[0,1,1] neg_lo:[1,0,0] neg_hi:[1,0,0] ; cc0e410b 347e1711
	v_bfe_u32 v35, v34, 13, 1                                   ; d6100023 02051b22
	v_rndne_f32_e32 v40, v40                                    ; 7e504728
	v_bfe_u32 v33, v32, 13, 1                                   ; d6100021 02051b20
	v_cmp_gt_f32_e32 vcc_lo, s5, v32                            ; 7c284005
	v_rndne_f32_e32 v10, v10                                    ; 7e14470a
	v_pk_max_f16 v11, v11, 0 op_sel_hi:[1,0]                    ; cc12000b 0801010b
	v_add3_u32 v35, v35, s4, v34                                ; d6550023 04880923
	v_add3_u32 v33, v33, s4, v32                                ; d6550021 04800921
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_cvt_f32_f16_e32 v38, v11.h                                ; 7e4c178b
	v_fma_mix_f32 v41, s8, v11, neg(0) op_sel_hi:[0,1,0]        ; cc200029 92021608
	v_cvt_f32_f16_e32 v36, v11.l                                ; 7e48170b
	v_dual_mul_f32 v10, s9, v10 :: v_dual_and_b32 v35, s6, v35  ; c8e41409 0a224606
	v_fma_mix_f32 v11, s8, v11, neg(0) op_sel:[0,1,0] op_sel_hi:[0,1,0] ; cc20100b 92021608
	v_dual_mul_f32 v40, s9, v40 :: v_dual_and_b32 v33, s6, v33  ; c8e45009 28204206
	v_bfe_u32 v39, v38, 13, 1                                   ; d6100027 02051b26
	v_rndne_f32_e32 v41, v41                                    ; 7e524729
	v_and_or_b32 v32, s14, v32, s15                             ; d6570020 003e400e
	v_bfe_u32 v37, v36, 13, 1                                   ; d6100025 02051b24
	v_rndne_f32_e32 v11, v11                                    ; 7e16470b
	v_cndmask_b32_e32 v33, v33, v40, vcc_lo                     ; 02425121
	v_cmp_gt_f32_e32 vcc_lo, s5, v34                            ; 7c284405
	v_and_or_b32 v34, s14, v34, s15                             ; d6570022 003e440e
	v_add3_u32 v39, v39, s4, v38                                ; d6550027 04980927
	v_mul_f32_e32 v41, s9, v41                                  ; 10525209
	v_add3_u32 v37, v37, s4, v36                                ; d6550025 04900925
	v_mul_f32_e32 v11, s9, v11                                  ; 10161609
	v_cndmask_b32_e32 v35, v35, v10, vcc_lo                     ; 02461523
	v_cmp_gt_f32_e32 vcc_lo, s5, v36                            ; 7c284805
	v_and_or_b32 v36, s14, v36, s15                             ; d6570024 003e480e
	v_and_b32_e32 v39, s6, v39                                  ; 364e4e06
	v_and_b32_e32 v37, s6, v37                                  ; 364a4a06
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_cndmask_b32_e32 v37, v37, v41, vcc_lo                     ; 024a5325
	v_cmp_gt_f32_e32 vcc_lo, s5, v38                            ; 7c284c05
	v_and_or_b32 v38, s14, v38, s15                             ; d6570026 003e4c0e
	v_cndmask_b32_e32 v39, v39, v11, vcc_lo                     ; 024e1727
	v_cmp_lt_f32_e64 vcc_lo, s13, |v33|                         ; d411026a 0002420d
	v_cndmask_b32_e32 v8, v33, v32, vcc_lo                      ; 02104121
	v_cmp_lt_f32_e64 vcc_lo, s13, |v35|                         ; d411026a 0002460d
	v_cndmask_b32_e32 v9, v35, v34, vcc_lo                      ; 02124523
	v_cmp_lt_f32_e64 vcc_lo, s13, |v37|                         ; d411026a 00024a0d
	v_cndmask_b32_e32 v10, v37, v36, vcc_lo                     ; 02144925
	v_cmp_lt_f32_e64 vcc_lo, s13, |v39|                         ; d411026a 00024e0d
	v_cndmask_b32_e32 v11, v39, v38, vcc_lo                     ; 02164d27
	image_store v[8:11], [v3, v1, v6], s[40:47] dmask:0xf dim:SQ_RSRC_IMG_3D unorm ; f0180f89 000a0803 00000601
BB13:
	s_mov_b32 exec_lo, s0                                       ; befe0000
	v_add_nc_u32_e32 v0, 64, v0                                 ; 4a0000c0
	s_branch BB2                                                ; bfa0fefe
BB16:
	s_nop 0                                                     ; bf800000
	s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)                        ; bfb60003
	s_endpgm                                                    ; bfb00000
