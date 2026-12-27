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
	s_cbranch_scc0 BB16                                         ; bfa105c9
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
	v_add_nc_u32_e32 v76, 1, v5                                 ; 4a980a81
	v_add_nc_u32_e32 v77, 1, v3                                 ; 4a9a0681
	v_add_nc_u32_e32 v78, 1, v19                                ; 4a9c2681
	v_add_nc_u32_e32 v79, 1, v18                                ; 4a9e2481
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_cmp_gt_u32_e64 s30, s9, v76                               ; d44c001e 00029809
	v_cmp_gt_u32_e64 s29, s8, v77                               ; d44c001d 00029a08
	v_cmp_gt_u32_e64 s40, s9, v78                               ; d44c0028 00029c09
	v_cmp_gt_u32_e64 s31, s8, v79                               ; d44c001f 00029e08
	s_and_b32 s30, s30, s29                                     ; 8b1e1d1e
	s_and_b32 s40, s40, s31                                     ; 8b281f28
	v_cndmask_b32_e64 v77, 0, v77, s30                          ; d501004d 007a9a80
	v_cndmask_b32_e64 v76, 0, v76, s30                          ; d501004c 007a9880
	v_cndmask_b32_e64 v25, 0, v79, s40                          ; d5010019 00a29e80
	v_cndmask_b32_e64 v26, 0, v78, s40                          ; d501001a 00a29c80
	s_clause 0x3                                                ; bf850003
	image_load v[22:23], [v77, v76, v13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008164d 00000d4c
	image_load v[42:43], [v77, v76, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00082a4d 00000e4c
	image_load v[58:59], v[25:27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00083a19
	image_load v[24:25], [v25, v26, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081819 00001c1a
	v_add_nc_u32_e32 v80, 32, v30                               ; 4aa03ca0
	v_add_nc_u32_e32 v83, 32, v37                               ; 4aa64aa0
	v_add_nc_u32_e32 v86, 32, v53                               ; 4aac6aa0
	v_add_nc_u32_e32 v89, 32, v65                               ; 4ab282a0
	v_add_nc_u32_e32 v5, 2, v5                                  ; 4a0a0a82
	v_add_nc_u32_e32 v18, 2, v18                                ; 4a242482
	v_add_nc_u32_e32 v3, 2, v3                                  ; 4a060682
	v_add_nc_u32_e32 v19, 2, v19                                ; 4a262682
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
	v_cmp_gt_u32_e64 s41, s8, v3                                ; d44c0029 00020608
	v_cmp_gt_u32_e64 s42, s9, v5                                ; d44c002a 00020a09
	v_add_lshl_u32 v88, v87, v57, 2                             ; d6470058 020a7357
	v_add_lshl_u32 v87, v87, v55, 2                             ; d6470057 020a6f57
	v_add_lshl_u32 v82, v82, v80, 3                             ; d6470052 020ea152
	v_cmp_gt_u32_e64 s8, s8, v18                                ; d44c0008 00022408
	v_cmp_gt_u32_e64 s9, s9, v19                                ; d44c0009 00022609
	v_add_lshl_u32 v81, v81, v80, 3                             ; d6470051 020ea151
	v_add_lshl_u32 v91, v90, v69, 2                             ; d647005b 020a8b5a
	v_add_lshl_u32 v90, v90, v67, 2                             ; d647005a 020a875a
	v_add_lshl_u32 v85, v85, v83, 3                             ; d6470055 020ea755
	s_and_b32 s42, s42, s41                                     ; 8b2a292a
	s_and_b32 s9, s9, s8                                        ; 8b090809
	v_cndmask_b32_e64 v5, 0, v5, s42                            ; d5010005 00aa0a80
	v_cndmask_b32_e64 v3, 0, v3, s42                            ; d5010003 00aa0680
	v_cndmask_b32_e64 v18, 0, v18, s9                           ; d5010012 00262480
	v_cndmask_b32_e64 v19, 0, v19, s9                           ; d5010013 00262680
	s_clause 0x3                                                ; bf850003
	image_load v[12:13], [v3, v5, v13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080c03 00000d05
	image_load v[4:5], [v3, v5, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080403 00000e05
	image_load v[26:27], [v18, v19, v27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081a12 00001b13
	image_load v[18:19], [v18, v19, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081212 00001c13
	v_add_lshl_u32 v84, v84, v83, 3                             ; d6470054 020ea754
	v_add_lshl_u32 v88, v88, v86, 3                             ; d6470058 020ead58
	v_add_lshl_u32 v87, v87, v86, 3                             ; d6470057 020ead57
	v_mad_u32_u24 v29, 9, v30, v29                              ; d60b001d 04763c89
	v_add_nc_u32_e32 v30, 64, v30                               ; 4a3c3cc0
	v_mad_u32_u24 v15, 9, v37, v15                              ; d60b000f 043e4a89
	v_add_lshl_u32 v91, v91, v89, 3                             ; d647005b 020eb35b
	v_add_lshl_u32 v90, v90, v89, 3                             ; d647005a 020eb35a
	v_add_nc_u32_e32 v37, 64, v37                               ; 4a4a4ac0
	v_mad_u32_u24 v52, 9, v53, v52                              ; d60b0034 04d26a89
	v_add_nc_u32_e32 v53, 64, v53                               ; 4a6a6ac0
	v_mad_u32_u24 v64, 9, v65, v64                              ; d60b0040 05028289
	v_add_nc_u32_e32 v65, 64, v65                               ; 4a8282c0
	v_lshrrev_b32_e32 v92, 2, v30                               ; 32b83c82
	v_and_b32_e32 v30, 3, v30                                   ; 363c3c83
	v_lshrrev_b32_e32 v93, 2, v37                               ; 32ba4a82
	v_and_b32_e32 v37, 3, v37                                   ; 364a4a83
	v_lshrrev_b32_e32 v94, 2, v53                               ; 32bc6a82
	v_and_b32_e32 v53, 3, v53                                   ; 366a6a83
	v_lshrrev_b32_e32 v95, 2, v65                               ; 32be8282
	v_and_b32_e32 v65, 3, v65                                   ; 36828283
	v_mul_lo_u32 v92, v92, s18                                  ; d72c005c 0000255c
	v_mul_lo_u32 v93, v93, s18                                  ; d72c005d 0000255d
	v_mul_lo_u32 v94, v94, s18                                  ; d72c005e 0000255e
	v_mul_lo_u32 v95, v95, s18                                  ; d72c005f 0000255f
	v_add_lshl_u32 v34, v92, v34, 2                             ; d6470022 020a455c
	v_add_lshl_u32 v92, v92, v32, 2                             ; d647005c 020a415c
	v_add_lshl_u32 v41, v93, v41, 2                             ; d6470029 020a535d
	v_add_lshl_u32 v93, v93, v39, 2                             ; d647005d 020a4f5d
	v_add_lshl_u32 v57, v94, v57, 2                             ; d6470039 020a735e
	v_add_lshl_u32 v94, v94, v55, 2                             ; d647005e 020a6f5e
	v_add_lshl_u32 v34, v34, v30, 3                             ; d6470022 020e3d22
	v_add_lshl_u32 v92, v92, v30, 3                             ; d647005c 020e3d5c
	v_add_lshl_u32 v69, v95, v69, 2                             ; d6470045 020a8b5f
	v_add_lshl_u32 v41, v41, v37, 3                             ; d6470029 020e4b29
	v_add_lshl_u32 v95, v95, v67, 2                             ; d647005f 020a875f
	v_add_lshl_u32 v93, v93, v37, 3                             ; d647005d 020e4b5d
	v_add_lshl_u32 v57, v57, v53, 3                             ; d6470039 020e6b39
	v_add_lshl_u32 v94, v94, v53, 3                             ; d647005e 020e6b5e
	v_add_lshl_u32 v69, v69, v65, 3                             ; d6470045 020e8345
	v_add_lshl_u32 v95, v95, v65, 3                             ; d647005f 020e835f
	s_clause 0xf                                                ; bf85000f
	buffer_load_b64 v[36:37], v82, s[24:27], 0 offen            ; e0540000 80462452
	buffer_load_b64 v[38:39], v81, s[24:27], 0 offen            ; e0540000 80462651
	buffer_load_b64 v[76:77], v85, s[24:27], 0 offen            ; e0540000 80464c55
	buffer_load_b64 v[78:79], v84, s[24:27], 0 offen            ; e0540000 80464e54
	buffer_load_b64 v[80:81], v88, s[24:27], 0 offen            ; e0540000 80465058
	buffer_load_b64 v[82:83], v87, s[24:27], 0 offen            ; e0540000 80465257
	buffer_load_b64 v[84:85], v91, s[24:27], 0 offen            ; e0540000 8046545b
	buffer_load_b64 v[86:87], v90, s[24:27], 0 offen            ; e0540000 8046565a
	buffer_load_b64 v[32:33], v34, s[24:27], 0 offen            ; e0540000 80462022
	buffer_load_b64 v[34:35], v92, s[24:27], 0 offen            ; e0540000 8046225c
	buffer_load_b64 v[88:89], v41, s[24:27], 0 offen            ; e0540000 80465829
	buffer_load_b64 v[90:91], v93, s[24:27], 0 offen            ; e0540000 80465a5d
	buffer_load_b64 v[96:97], v57, s[24:27], 0 offen            ; e0540000 80466039
	buffer_load_b64 v[98:99], v94, s[24:27], 0 offen            ; e0540000 8046625e
	buffer_load_b64 v[68:69], v69, s[24:27], 0 offen            ; e0540000 80464445
	buffer_load_b64 v[70:71], v95, s[24:27], 0 offen            ; e0540000 8046465f
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v17, 5, v17, v16                              ; d60b0011 04422285
	v_lshlrev_b32_e32 v29, 4, v29                               ; 303a3a84
	v_lshlrev_b32_e32 v52, 4, v52                               ; 30686884
	v_lshlrev_b32_e32 v15, 4, v15                               ; 301e1e84
	v_lshlrev_b32_e32 v64, 4, v64                               ; 30808084
	v_mbcnt_lo_u32_b32 v100, -1, 0                              ; d71f0064 000100c1
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_dual_cndmask_b32 v93, 0, v7 :: v_dual_cndmask_b32 v92, 0, v6 ; ca520e80 5d5c0c80
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_dual_cndmask_b32 v95, 0, v9 :: v_dual_cndmask_b32 v94, 0, v8 ; ca521280 5f5e1080
	s_bfe_u32 s43, s13, 0x40015                                 ; 932bff0d 00040015
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_lshlrev_b32_e32 v17, 4, v17                               ; 30222284
	s_mul_i32 s44, s43, 0xa00                                   ; 962cff2b 00000a00
	v_and_b32_e32 v101, 15, v100                                ; 36cac88f
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	v_mad_u32_u24 v102, 0x50, v101, s44                         ; d60b0066 00b2caff 00000050
	v_lshlrev_b32_e32 v103, 1, v101                             ; 30ceca81
	s_lshr_b32 s45, s13, 3                                      ; 852d830d
	s_add_u32 s46, s13, 16                                      ; 802e900d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s47, s46, 3                                      ; 852f832e
	v_lshl_add_u32 v104, s45, 4, v103                           ; d6460068 059d082d
	v_lshl_add_u32 v103, s47, 4, v103                           ; d6460067 059d082f
	ds_store_b128 v2, v[92:95]                                  ; db7c0000 00005c02
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_cndmask_b32_e64 v92, 0, v10, s22                          ; d501005c 005a1480
	v_cndmask_b32_e64 v93, 0, v11, s22                          ; d501005d 005a1680
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_cndmask_b32_e64 v94, 0, v20, s22                          ; d501005e 005a2880
	v_cndmask_b32_e64 v95, 0, v21, s22                          ; d501005f 005a2a80
	v_and_b32_e32 v100, -16, v100                               ; 36c8c8d0
	s_lshl_b32 s43, s43, 10                                     ; 842b8a2b
	v_lshlrev_b32_e32 v101, 2, v101                             ; 30caca82
	s_add_u32 s48, s43, s13                                     ; 80300d2b
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a2
	v_lshlrev_b32_e32 v106, 4, v100                             ; 30d4c884
	s_lshr_b32 s48, s48, 2                                      ; 85308230
	v_add_lshl_u32 v105, s48, v100, 4                           ; d6470069 0212c830
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870112
	v_lshl_add_u32 v107, s48, 4, v106                           ; d646006b 05a90830
	v_add_nc_u32_e32 v105, v105, v101                           ; 4ad2cb69
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d2
	v_add_nc_u32_e32 v107, v107, v101                           ; 4ad6cb6b
	ds_store_b128 v17, v[92:95]                                 ; db7c0000 00005c11
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v29, v[44:47] offset:5120                     ; db7c1400 00002c1d
	s_add_u32 s49, s43, s46                                     ; 80312e2b
	s_lshr_b32 s49, s49, 2                                      ; 85318231
	s_addk_i32 s43, 0x400                                       ; b7ab0400
	v_lshl_add_u32 v109, s49, 4, v106                           ; d646006d 05a90831
	v_add_lshl_u32 v108, s49, v100, 4                           ; d647006c 0212c831
	s_add_u32 s13, s43, s13                                     ; 800d0d2b
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	s_add_u32 s43, s43, s46                                     ; 802b2e2b
	v_add_nc_u32_e32 v109, v109, v101                           ; 4adacb6d
	v_add_nc_u32_e32 v108, v108, v101                           ; 4ad8cb6c
	v_lshl_add_u32 v111, s13, 4, v106                           ; d646006f 05a9080d
	v_add_lshl_u32 v110, s13, v100, 4                           ; d647006e 0212c80d
	s_lshr_b32 s43, s43, 2                                      ; 852b822b
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870249
	v_lshl_add_u32 v106, s43, 4, v106                           ; d646006a 05a9082b
	v_add_lshl_u32 v100, s43, v100, 4                           ; d6470064 0212c82b
	v_add_nc_u32_e32 v111, v111, v101                           ; 4adecb6f
	v_add_nc_u32_e32 v110, v110, v101                           ; 4adccb6e
	v_add_nc_u32_e32 v106, v106, v101                           ; 4ad4cb6a
	v_add_nc_u32_e32 v100, v100, v101                           ; 4ac8cb64
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v15, v[48:51] offset:5120                     ; db7c1400 0000300f
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v52, v[60:63] offset:5120                     ; db7c1400 00003c34
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v64, v[72:75] offset:5120                     ; db7c1400 00004840
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[112:113], v102                                ; d9d80000 70000066
	ds_load_b64 v[114:115], v102 offset:8                       ; d9d80008 72000066
	ds_load_b64 v[116:117], v102 offset:16                      ; d9d80010 74000066
	ds_load_b64 v[118:119], v102 offset:24                      ; d9d80018 76000066
	ds_load_b64 v[120:121], v102 offset:1280                    ; d9d80500 78000066
	ds_load_b64 v[122:123], v102 offset:1288                    ; d9d80508 7a000066
	ds_load_b64 v[124:125], v102 offset:1296                    ; d9d80510 7c000066
	ds_load_b64 v[126:127], v102 offset:1304                    ; d9d80518 7e000066
	ds_load_u16_d16 v128, v104 offset:5120                      ; da981400 80000068
	ds_load_u16_d16_hi v128, v104 offset:5264                   ; da9c1490 80000068
	ds_load_u16_d16 v129, v104 offset:5408                      ; da981520 81000068
	ds_load_u16_d16_hi v129, v104 offset:5552                   ; da9c15b0 81000068
	ds_load_u16_d16 v130, v104 offset:5696                      ; da981640 82000068
	ds_load_u16_d16_hi v130, v104 offset:5840                   ; da9c16d0 82000068
	ds_load_u16_d16 v131, v104 offset:5984                      ; da981760 83000068
	ds_load_u16_d16_hi v131, v104 offset:6128                   ; da9c17f0 83000068
	ds_load_u16_d16 v132, v104 offset:6272                      ; da981880 84000068
	ds_load_u16_d16_hi v132, v104 offset:6416                   ; da9c1910 84000068
	ds_load_u16_d16 v133, v104 offset:6560                      ; da9819a0 85000068
	ds_load_u16_d16_hi v133, v104 offset:6704                   ; da9c1a30 85000068
	ds_load_u16_d16 v134, v104 offset:6848                      ; da981ac0 86000068
	ds_load_u16_d16_hi v134, v104 offset:6992                   ; da9c1b50 86000068
	ds_load_u16_d16 v135, v104 offset:7136                      ; da981be0 87000068
	ds_load_u16_d16_hi v135, v104 offset:7280                   ; da9c1c70 87000068
	ds_load_u16_d16 v136, v103 offset:5120                      ; da981400 88000067
	ds_load_u16_d16_hi v136, v103 offset:5264                   ; da9c1490 88000067
	ds_load_u16_d16 v137, v103 offset:5408                      ; da981520 89000067
	ds_load_u16_d16_hi v137, v103 offset:5552                   ; da9c15b0 89000067
	ds_load_u16_d16 v138, v103 offset:5696                      ; da981640 8a000067
	ds_load_u16_d16_hi v138, v103 offset:5840                   ; da9c16d0 8a000067
	ds_load_u16_d16 v139, v103 offset:5984                      ; da981760 8b000067
	ds_load_u16_d16_hi v139, v103 offset:6128                   ; da9c17f0 8b000067
	ds_load_u16_d16 v140, v103 offset:6272                      ; da981880 8c000067
	ds_load_u16_d16_hi v140, v103 offset:6416                   ; da9c1910 8c000067
	ds_load_u16_d16 v141, v103 offset:6560                      ; da9819a0 8d000067
	ds_load_u16_d16_hi v141, v103 offset:6704                   ; da9c1a30 8d000067
	ds_load_u16_d16 v142, v103 offset:6848                      ; da981ac0 8e000067
	ds_load_u16_d16_hi v142, v103 offset:6992                   ; da9c1b50 8e000067
	ds_load_u16_d16 v143, v103 offset:7136                      ; da981be0 8f000067
	ds_load_u16_d16_hi v143, v103 offset:7280                   ; da9c1c70 8f000067
	ds_load_b64 v[144:145], v102 offset:32                      ; d9d80020 90000066
	ds_load_b64 v[146:147], v102 offset:40                      ; d9d80028 92000066
	ds_load_b64 v[148:149], v102 offset:48                      ; d9d80030 94000066
	ds_load_b64 v[150:151], v102 offset:56                      ; d9d80038 96000066
	ds_load_b64 v[152:153], v102 offset:1312                    ; d9d80520 98000066
	ds_load_b64 v[154:155], v102 offset:1320                    ; d9d80528 9a000066
	ds_load_b64 v[156:157], v102 offset:1328                    ; d9d80530 9c000066
	ds_load_b64 v[158:159], v102 offset:1336                    ; d9d80538 9e000066
	ds_load_u16_d16 v160, v104 offset:7424                      ; da981d00 a0000068
	ds_load_u16_d16_hi v160, v104 offset:7568                   ; da9c1d90 a0000068
	ds_load_u16_d16 v161, v104 offset:7712                      ; da981e20 a1000068
	ds_load_u16_d16_hi v161, v104 offset:7856                   ; da9c1eb0 a1000068
	ds_load_u16_d16 v162, v104 offset:8000                      ; da981f40 a2000068
	ds_load_u16_d16_hi v162, v104 offset:8144                   ; da9c1fd0 a2000068
	ds_load_u16_d16 v163, v104 offset:8288                      ; da982060 a3000068
	ds_load_u16_d16_hi v163, v104 offset:8432                   ; da9c20f0 a3000068
	ds_load_u16_d16 v164, v104 offset:8576                      ; da982180 a4000068
	ds_load_u16_d16_hi v164, v104 offset:8720                   ; da9c2210 a4000068
	ds_load_u16_d16 v165, v104 offset:8864                      ; da9822a0 a5000068
	ds_load_u16_d16_hi v165, v104 offset:9008                   ; da9c2330 a5000068
	ds_load_u16_d16 v166, v104 offset:9152                      ; da9823c0 a6000068
	ds_load_u16_d16_hi v166, v104 offset:9296                   ; da9c2450 a6000068
	ds_load_u16_d16 v167, v104 offset:9440                      ; da9824e0 a7000068
	ds_load_u16_d16_hi v167, v104 offset:9584                   ; da9c2570 a7000068
	ds_load_u16_d16 v168, v103 offset:7424                      ; da981d00 a8000067
	ds_load_u16_d16_hi v168, v103 offset:7568                   ; da9c1d90 a8000067
	ds_load_u16_d16 v169, v103 offset:7712                      ; da981e20 a9000067
	ds_load_u16_d16_hi v169, v103 offset:7856                   ; da9c1eb0 a9000067
	ds_load_u16_d16 v170, v103 offset:8000                      ; da981f40 aa000067
	ds_load_u16_d16_hi v170, v103 offset:8144                   ; da9c1fd0 aa000067
	ds_load_u16_d16 v171, v103 offset:8288                      ; da982060 ab000067
	ds_load_u16_d16_hi v171, v103 offset:8432                   ; da9c20f0 ab000067
	ds_load_u16_d16 v172, v103 offset:8576                      ; da982180 ac000067
	ds_load_u16_d16_hi v172, v103 offset:8720                   ; da9c2210 ac000067
	ds_load_u16_d16 v173, v103 offset:8864                      ; da9822a0 ad000067
	ds_load_u16_d16_hi v173, v103 offset:9008                   ; da9c2330 ad000067
	ds_load_u16_d16 v174, v103 offset:9152                      ; da9823c0 ae000067
	ds_load_u16_d16_hi v174, v103 offset:9296                   ; da9c2450 ae000067
	ds_load_u16_d16 v175, v103 offset:9440                      ; da9824e0 af000067
	ds_load_u16_d16_hi v175, v103 offset:9584                   ; da9c2570 af000067
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[176:183], v[112:119], v[128:135], 0 ; cc4040b0 1a030170
	v_wmma_f32_16x16x16_f16 v[184:191], v[120:127], v[128:135], 0 ; cc4040b8 1a030178
	s_waitcnt vmcnt(23)                                         ; bf895ff7
	v_cndmask_b32_e64 v8, 0, v22, s30                           ; d5010008 007a2c80
	v_cndmask_b32_e64 v9, 0, v23, s30                           ; d5010009 007a2e80
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	v_cndmask_b32_e64 v10, 0, v42, s30                          ; d501000a 007a5480
	v_cndmask_b32_e64 v11, 0, v43, s30                          ; d501000b 007a5680
	ds_store_b128 v2, v[8:11] offset:2560                       ; db7c0a00 00000802
	s_waitcnt vmcnt(21)                                         ; bf8957f7
	v_cndmask_b32_e64 v8, 0, v58, s40                           ; d5010008 00a27480
	v_cndmask_b32_e64 v9, 0, v59, s40                           ; d5010009 00a27680
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[40:47], v[112:119], v[136:143], 0 ; cc404028 1a031170
	v_wmma_f32_16x16x16_f16 v[56:63], v[120:127], v[136:143], 0 ; cc404038 1a031178
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	v_cndmask_b32_e64 v10, 0, v24, s40                          ; d501000a 00a23080
	v_cndmask_b32_e64 v11, 0, v25, s40                          ; d501000b 00a23280
	ds_store_b128 v17, v[8:11] offset:2560                      ; db7c0a00 00000811
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v29, v[36:39] offset:9728                     ; db7c2600 0000241d
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v15, v[76:79] offset:9728                     ; db7c2600 00004c0f
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	ds_store_b128 v52, v[80:83] offset:9728                     ; db7c2600 00005034
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	ds_store_b128 v64, v[84:87] offset:9728                     ; db7c2600 00005440
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[72:73], v102 offset:2560                      ; d9d80a00 48000066
	ds_load_b64 v[74:75], v102 offset:2568                      ; d9d80a08 4a000066
	ds_load_b64 v[76:77], v102 offset:2576                      ; d9d80a10 4c000066
	ds_load_b64 v[78:79], v102 offset:2584                      ; d9d80a18 4e000066
	ds_load_b64 v[80:81], v102 offset:3840                      ; d9d80f00 50000066
	ds_load_b64 v[82:83], v102 offset:3848                      ; d9d80f08 52000066
	ds_load_b64 v[84:85], v102 offset:3856                      ; d9d80f10 54000066
	ds_load_b64 v[86:87], v102 offset:3864                      ; d9d80f18 56000066
	ds_load_u16_d16 v112, v104 offset:9728                      ; da982600 70000068
	ds_load_u16_d16_hi v112, v104 offset:9872                   ; da9c2690 70000068
	ds_load_u16_d16 v113, v104 offset:10016                     ; da982720 71000068
	ds_load_u16_d16_hi v113, v104 offset:10160                  ; da9c27b0 71000068
	ds_load_u16_d16 v114, v104 offset:10304                     ; da982840 72000068
	ds_load_u16_d16_hi v114, v104 offset:10448                  ; da9c28d0 72000068
	ds_load_u16_d16 v115, v104 offset:10592                     ; da982960 73000068
	ds_load_u16_d16_hi v115, v104 offset:10736                  ; da9c29f0 73000068
	ds_load_u16_d16 v116, v104 offset:10880                     ; da982a80 74000068
	ds_load_u16_d16_hi v116, v104 offset:11024                  ; da9c2b10 74000068
	ds_load_u16_d16 v117, v104 offset:11168                     ; da982ba0 75000068
	ds_load_u16_d16_hi v117, v104 offset:11312                  ; da9c2c30 75000068
	ds_load_u16_d16 v118, v104 offset:11456                     ; da982cc0 76000068
	ds_load_u16_d16_hi v118, v104 offset:11600                  ; da9c2d50 76000068
	ds_load_u16_d16 v119, v104 offset:11744                     ; da982de0 77000068
	ds_load_u16_d16_hi v119, v104 offset:11888                  ; da9c2e70 77000068
	ds_load_u16_d16 v120, v103 offset:9728                      ; da982600 78000067
	ds_load_u16_d16_hi v120, v103 offset:9872                   ; da9c2690 78000067
	ds_load_u16_d16 v121, v103 offset:10016                     ; da982720 79000067
	ds_load_u16_d16_hi v121, v103 offset:10160                  ; da9c27b0 79000067
	ds_load_u16_d16 v122, v103 offset:10304                     ; da982840 7a000067
	ds_load_u16_d16_hi v122, v103 offset:10448                  ; da9c28d0 7a000067
	ds_load_u16_d16 v123, v103 offset:10592                     ; da982960 7b000067
	ds_load_u16_d16_hi v123, v103 offset:10736                  ; da9c29f0 7b000067
	ds_load_u16_d16 v124, v103 offset:10880                     ; da982a80 7c000067
	ds_load_u16_d16_hi v124, v103 offset:11024                  ; da9c2b10 7c000067
	ds_load_u16_d16 v125, v103 offset:11168                     ; da982ba0 7d000067
	ds_load_u16_d16_hi v125, v103 offset:11312                  ; da9c2c30 7d000067
	ds_load_u16_d16 v126, v103 offset:11456                     ; da982cc0 7e000067
	ds_load_u16_d16_hi v126, v103 offset:11600                  ; da9c2d50 7e000067
	ds_load_u16_d16 v127, v103 offset:11744                     ; da982de0 7f000067
	ds_load_u16_d16_hi v127, v103 offset:11888                  ; da9c2e70 7f000067
	ds_load_b64 v[128:129], v102 offset:2592                    ; d9d80a20 80000066
	ds_load_b64 v[130:131], v102 offset:2600                    ; d9d80a28 82000066
	ds_load_b64 v[132:133], v102 offset:2608                    ; d9d80a30 84000066
	ds_load_b64 v[134:135], v102 offset:2616                    ; d9d80a38 86000066
	ds_load_b64 v[136:137], v102 offset:3872                    ; d9d80f20 88000066
	ds_load_b64 v[138:139], v102 offset:3880                    ; d9d80f28 8a000066
	ds_load_b64 v[140:141], v102 offset:3888                    ; d9d80f30 8c000066
	ds_load_b64 v[142:143], v102 offset:3896                    ; d9d80f38 8e000066
	ds_load_u16_d16 v192, v104 offset:12032                     ; da982f00 c0000068
	ds_load_u16_d16_hi v192, v104 offset:12176                  ; da9c2f90 c0000068
	ds_load_u16_d16 v193, v104 offset:12320                     ; da983020 c1000068
	ds_load_u16_d16_hi v193, v104 offset:12464                  ; da9c30b0 c1000068
	ds_load_u16_d16 v194, v104 offset:12608                     ; da983140 c2000068
	ds_load_u16_d16_hi v194, v104 offset:12752                  ; da9c31d0 c2000068
	ds_load_u16_d16 v195, v104 offset:12896                     ; da983260 c3000068
	ds_load_u16_d16_hi v195, v104 offset:13040                  ; da9c32f0 c3000068
	ds_load_u16_d16 v196, v104 offset:13184                     ; da983380 c4000068
	ds_load_u16_d16_hi v196, v104 offset:13328                  ; da9c3410 c4000068
	ds_load_u16_d16 v197, v104 offset:13472                     ; da9834a0 c5000068
	ds_load_u16_d16_hi v197, v104 offset:13616                  ; da9c3530 c5000068
	ds_load_u16_d16 v198, v104 offset:13760                     ; da9835c0 c6000068
	ds_load_u16_d16_hi v198, v104 offset:13904                  ; da9c3650 c6000068
	ds_load_u16_d16 v199, v104 offset:14048                     ; da9836e0 c7000068
	ds_load_u16_d16_hi v199, v104 offset:14192                  ; da9c3770 c7000068
	ds_load_u16_d16 v200, v103 offset:12032                     ; da982f00 c8000067
	ds_load_u16_d16_hi v200, v103 offset:12176                  ; da9c2f90 c8000067
	ds_load_u16_d16 v201, v103 offset:12320                     ; da983020 c9000067
	ds_load_u16_d16_hi v201, v103 offset:12464                  ; da9c30b0 c9000067
	ds_load_u16_d16 v202, v103 offset:12608                     ; da983140 ca000067
	ds_load_u16_d16_hi v202, v103 offset:12752                  ; da9c31d0 ca000067
	ds_load_u16_d16 v203, v103 offset:12896                     ; da983260 cb000067
	ds_load_u16_d16_hi v203, v103 offset:13040                  ; da9c32f0 cb000067
	ds_load_u16_d16 v204, v103 offset:13184                     ; da983380 cc000067
	ds_load_u16_d16_hi v204, v103 offset:13328                  ; da9c3410 cc000067
	ds_load_u16_d16 v205, v103 offset:13472                     ; da9834a0 cd000067
	ds_load_u16_d16_hi v205, v103 offset:13616                  ; da9c3530 cd000067
	ds_load_u16_d16 v206, v103 offset:13760                     ; da9835c0 ce000067
	ds_load_u16_d16_hi v206, v103 offset:13904                  ; da9c3650 ce000067
	ds_load_u16_d16 v207, v103 offset:14048                     ; da9836e0 cf000067
	ds_load_u16_d16_hi v207, v103 offset:14192                  ; da9c3770 cf000067
	v_wmma_f32_16x16x16_f16 v[176:183], v[144:151], v[160:167], v[176:183] ; cc4040b0 1ec34190
	v_wmma_f32_16x16x16_f16 v[184:191], v[152:159], v[160:167], v[184:191] ; cc4040b8 1ee34198
	v_wmma_f32_16x16x16_f16 v[40:47], v[144:151], v[168:175], v[40:47] ; cc404028 1ca35190
	v_wmma_f32_16x16x16_f16 v[56:63], v[152:159], v[168:175], v[56:63] ; cc404038 1ce35198
	v_cndmask_b32_e64 v8, 0, v12, s42                           ; d5010008 00aa1880
	v_cndmask_b32_e64 v9, 0, v13, s42                           ; d5010009 00aa1a80
	v_cndmask_b32_e64 v10, 0, v4, s42                           ; d501000a 00aa0880
	v_cndmask_b32_e64 v11, 0, v5, s42                           ; d501000b 00aa0a80
	v_cndmask_b32_e64 v4, 0, v26, s9                            ; d5010004 00263480
	v_cndmask_b32_e64 v5, 0, v27, s9                            ; d5010005 00263680
	v_cndmask_b32_e64 v6, 0, v18, s9                            ; d5010006 00262480
	v_cndmask_b32_e64 v7, 0, v19, s9                            ; d5010007 00262680
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[176:183], v[72:79], v[112:119], v[176:183] ; cc4040b0 1ec2e148
	v_wmma_f32_16x16x16_f16 v[184:191], v[80:87], v[112:119], v[184:191] ; cc4040b8 1ee2e150
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[40:47], v[72:79], v[120:127], v[40:47] ; cc404028 1ca2f148
	v_wmma_f32_16x16x16_f16 v[56:63], v[80:87], v[120:127], v[56:63] ; cc404038 1ce2f150
	ds_store_b128 v2, v[8:11]                                   ; db7c0000 00000802
	ds_store_b128 v17, v[4:7]                                   ; db7c0000 00000411
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v29, v[32:35] offset:5120                     ; db7c1400 0000201d
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v15, v[88:91] offset:5120                     ; db7c1400 0000580f
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v52, v[96:99] offset:5120                     ; db7c1400 00006034
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v64, v[68:71] offset:5120                     ; db7c1400 00004440
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v102                                    ; d9d80000 08000066
	ds_load_b64 v[10:11], v102 offset:8                         ; d9d80008 0a000066
	ds_load_b64 v[12:13], v102 offset:16                        ; d9d80010 0c000066
	ds_load_b64 v[14:15], v102 offset:24                        ; d9d80018 0e000066
	ds_load_b64 v[16:17], v102 offset:1280                      ; d9d80500 10000066
	ds_load_b64 v[18:19], v102 offset:1288                      ; d9d80508 12000066
	ds_load_b64 v[20:21], v102 offset:1296                      ; d9d80510 14000066
	ds_load_b64 v[22:23], v102 offset:1304                      ; d9d80518 16000066
	ds_load_u16_d16 v24, v104 offset:5120                       ; da981400 18000068
	ds_load_u16_d16_hi v24, v104 offset:5264                    ; da9c1490 18000068
	ds_load_u16_d16 v25, v104 offset:5408                       ; da981520 19000068
	ds_load_u16_d16_hi v25, v104 offset:5552                    ; da9c15b0 19000068
	ds_load_u16_d16 v26, v104 offset:5696                       ; da981640 1a000068
	ds_load_u16_d16_hi v26, v104 offset:5840                    ; da9c16d0 1a000068
	ds_load_u16_d16 v27, v104 offset:5984                       ; da981760 1b000068
	ds_load_u16_d16_hi v27, v104 offset:6128                    ; da9c17f0 1b000068
	ds_load_u16_d16 v28, v104 offset:6272                       ; da981880 1c000068
	ds_load_u16_d16_hi v28, v104 offset:6416                    ; da9c1910 1c000068
	ds_load_u16_d16 v29, v104 offset:6560                       ; da9819a0 1d000068
	ds_load_u16_d16_hi v29, v104 offset:6704                    ; da9c1a30 1d000068
	ds_load_u16_d16 v30, v104 offset:6848                       ; da981ac0 1e000068
	ds_load_u16_d16_hi v30, v104 offset:6992                    ; da9c1b50 1e000068
	ds_load_u16_d16 v31, v104 offset:7136                       ; da981be0 1f000068
	ds_load_u16_d16_hi v31, v104 offset:7280                    ; da9c1c70 1f000068
	ds_load_u16_d16 v32, v103 offset:5120                       ; da981400 20000067
	ds_load_u16_d16_hi v32, v103 offset:5264                    ; da9c1490 20000067
	ds_load_u16_d16 v33, v103 offset:5408                       ; da981520 21000067
	ds_load_u16_d16_hi v33, v103 offset:5552                    ; da9c15b0 21000067
	ds_load_u16_d16 v34, v103 offset:5696                       ; da981640 22000067
	ds_load_u16_d16_hi v34, v103 offset:5840                    ; da9c16d0 22000067
	ds_load_u16_d16 v35, v103 offset:5984                       ; da981760 23000067
	ds_load_u16_d16_hi v35, v103 offset:6128                    ; da9c17f0 23000067
	ds_load_u16_d16 v36, v103 offset:6272                       ; da981880 24000067
	ds_load_u16_d16_hi v36, v103 offset:6416                    ; da9c1910 24000067
	ds_load_u16_d16 v37, v103 offset:6560                       ; da9819a0 25000067
	ds_load_u16_d16_hi v37, v103 offset:6704                    ; da9c1a30 25000067
	ds_load_u16_d16 v38, v103 offset:6848                       ; da981ac0 26000067
	ds_load_u16_d16_hi v38, v103 offset:6992                    ; da9c1b50 26000067
	ds_load_u16_d16 v39, v103 offset:7136                       ; da981be0 27000067
	ds_load_u16_d16_hi v39, v103 offset:7280                    ; da9c1c70 27000067
	ds_load_b64 v[48:49], v102 offset:32                        ; d9d80020 30000066
	ds_load_b64 v[50:51], v102 offset:40                        ; d9d80028 32000066
	ds_load_b64 v[52:53], v102 offset:48                        ; d9d80030 34000066
	ds_load_b64 v[54:55], v102 offset:56                        ; d9d80038 36000066
	ds_load_b64 v[64:65], v102 offset:1312                      ; d9d80520 40000066
	ds_load_b64 v[66:67], v102 offset:1320                      ; d9d80528 42000066
	ds_load_b64 v[68:69], v102 offset:1328                      ; d9d80530 44000066
	ds_load_b64 v[70:71], v102 offset:1336                      ; d9d80538 46000066
	ds_load_u16_d16 v72, v104 offset:7424                       ; da981d00 48000068
	ds_load_u16_d16_hi v72, v104 offset:7568                    ; da9c1d90 48000068
	ds_load_u16_d16 v73, v104 offset:7712                       ; da981e20 49000068
	ds_load_u16_d16_hi v73, v104 offset:7856                    ; da9c1eb0 49000068
	ds_load_u16_d16 v74, v104 offset:8000                       ; da981f40 4a000068
	ds_load_u16_d16_hi v74, v104 offset:8144                    ; da9c1fd0 4a000068
	ds_load_u16_d16 v75, v104 offset:8288                       ; da982060 4b000068
	ds_load_u16_d16_hi v75, v104 offset:8432                    ; da9c20f0 4b000068
	ds_load_u16_d16 v76, v104 offset:8576                       ; da982180 4c000068
	ds_load_u16_d16_hi v76, v104 offset:8720                    ; da9c2210 4c000068
	ds_load_u16_d16 v77, v104 offset:8864                       ; da9822a0 4d000068
	ds_load_u16_d16_hi v77, v104 offset:9008                    ; da9c2330 4d000068
	ds_load_u16_d16 v78, v104 offset:9152                       ; da9823c0 4e000068
	ds_load_u16_d16_hi v78, v104 offset:9296                    ; da9c2450 4e000068
	ds_load_u16_d16 v79, v104 offset:9440                       ; da9824e0 4f000068
	ds_load_u16_d16_hi v79, v104 offset:9584                    ; da9c2570 4f000068
	ds_load_u16_d16 v80, v103 offset:7424                       ; da981d00 50000067
	ds_load_u16_d16_hi v80, v103 offset:7568                    ; da9c1d90 50000067
	ds_load_u16_d16 v81, v103 offset:7712                       ; da981e20 51000067
	ds_load_u16_d16_hi v81, v103 offset:7856                    ; da9c1eb0 51000067
	ds_load_u16_d16 v82, v103 offset:8000                       ; da981f40 52000067
	ds_load_u16_d16_hi v82, v103 offset:8144                    ; da9c1fd0 52000067
	ds_load_u16_d16 v83, v103 offset:8288                       ; da982060 53000067
	ds_load_u16_d16_hi v83, v103 offset:8432                    ; da9c20f0 53000067
	ds_load_u16_d16 v84, v103 offset:8576                       ; da982180 54000067
	ds_load_u16_d16_hi v84, v103 offset:8720                    ; da9c2210 54000067
	ds_load_u16_d16 v85, v103 offset:8864                       ; da9822a0 55000067
	ds_load_u16_d16_hi v85, v103 offset:9008                    ; da9c2330 55000067
	ds_load_u16_d16 v86, v103 offset:9152                       ; da9823c0 56000067
	ds_load_u16_d16_hi v86, v103 offset:9296                    ; da9c2450 56000067
	ds_load_u16_d16 v87, v103 offset:9440                       ; da9824e0 57000067
	ds_load_u16_d16_hi v87, v103 offset:9584                    ; da9c2570 57000067
	v_wmma_f32_16x16x16_f16 v[176:183], v[128:135], v[192:199], v[176:183] ; cc4040b0 1ec38180
	v_wmma_f32_16x16x16_f16 v[184:191], v[136:143], v[192:199], v[184:191] ; cc4040b8 1ee38188
	v_wmma_f32_16x16x16_f16 v[40:47], v[128:135], v[200:207], v[40:47] ; cc404028 1ca39180
	v_wmma_f32_16x16x16_f16 v[56:63], v[136:143], v[200:207], v[56:63] ; cc404038 1ce39188
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[176:183], v[8:15], v[24:31], v[176:183] ; cc4040b0 1ec23108
	v_wmma_f32_16x16x16_f16 v[184:191], v[16:23], v[24:31], v[184:191] ; cc4040b8 1ee23110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_wmma_f32_16x16x16_f16 v[40:47], v[8:15], v[32:39], v[40:47] ; cc404028 1ca24108
	v_wmma_f32_16x16x16_f16 v[56:63], v[16:23], v[32:39], v[56:63] ; cc404038 1ce24110
	v_wmma_f32_16x16x16_f16 v[176:183], v[48:55], v[72:79], v[176:183] ; cc4040b0 1ec29130
	v_wmma_f32_16x16x16_f16 v[184:191], v[64:71], v[72:79], v[184:191] ; cc4040b8 1ee29140
	v_wmma_f32_16x16x16_f16 v[40:47], v[48:55], v[80:87], v[40:47] ; cc404028 1ca2a130
	v_wmma_f32_16x16x16_f16 v[56:63], v[64:71], v[80:87], v[56:63] ; cc404038 1ce2a140
	ds_store_2addr_stride64_b32 v105, v176, v177 offset1:2      ; d83c0200 00b1b069
	ds_store_2addr_stride64_b32 v107, v178, v179 offset0:4 offset1:6 ; d83c0604 00b3b26b
	ds_store_2addr_stride64_b32 v107, v180, v181 offset0:8 offset1:10 ; d83c0a08 00b5b46b
	ds_store_2addr_stride64_b32 v107, v182, v183 offset0:12 offset1:14 ; d83c0e0c 00b7b66b
	ds_store_2addr_stride64_b32 v108, v40, v41 offset1:2        ; d83c0200 0029286c
	ds_store_2addr_stride64_b32 v109, v42, v43 offset0:4 offset1:6 ; d83c0604 002b2a6d
	ds_store_2addr_stride64_b32 v109, v44, v45 offset0:8 offset1:10 ; d83c0a08 002d2c6d
	ds_store_2addr_stride64_b32 v109, v46, v47 offset0:12 offset1:14 ; d83c0e0c 002f2e6d
	ds_store_2addr_stride64_b32 v110, v184, v185 offset1:2      ; d83c0200 00b9b86e
	ds_store_2addr_stride64_b32 v111, v186, v187 offset0:4 offset1:6 ; d83c0604 00bbba6f
	ds_store_2addr_stride64_b32 v111, v188, v189 offset0:8 offset1:10 ; d83c0a08 00bdbc6f
	ds_store_2addr_stride64_b32 v111, v190, v191 offset0:12 offset1:14 ; d83c0e0c 00bfbe6f
	ds_store_2addr_stride64_b32 v100, v56, v57 offset1:2        ; d83c0200 00393864
	ds_store_2addr_stride64_b32 v106, v58, v59 offset0:4 offset1:6 ; d83c0604 003b3a6a
	ds_store_2addr_stride64_b32 v106, v60, v61 offset0:8 offset1:10 ; d83c0a08 003d3c6a
	ds_store_2addr_stride64_b32 v106, v62, v63 offset0:12 offset1:14 ; d83c0e0c 003f3e6a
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
