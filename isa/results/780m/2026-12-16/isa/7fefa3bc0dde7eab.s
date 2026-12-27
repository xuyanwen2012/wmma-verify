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
	s_cbranch_scc0 BB16                                         ; bfa1107e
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
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c2
	v_min_u32_e32 v3, s1, v3                                    ; 26060601
	v_lshlrev_b32_e32 v13, 1, v1                                ; 301a0281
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
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_cndmask_b32_e32 v5, v5, v9, vcc_lo                        ; 020a1305
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870113
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v14, 1, v13 ; ca600f03 030e1a81
	v_add_nc_u32_e32 v10, 1, v5                                 ; 4a140a81
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e32 vcc_lo, s8, v3                             ; 7c980608
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a2
	v_cmp_gt_u32_e64 s15, s9, v5                                ; d44c000f 00020a09
	s_and_b32 s19, s15, vcc_lo                                  ; 8b136a0f
	v_cndmask_b32_e64 v11, 0, v3, s19                           ; d501000b 004e0680
	v_cndmask_b32_e64 v12, 0, v5, s19                           ; d501000c 004e0a80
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
	v_mul_lo_u32 v20, v19, s16                                  ; d72c0014 00002113
	v_add_nc_u32_e32 v23, 1, v19                                ; 4a2e2681
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_sub_nc_u32_e32 v18, v18, v20                              ; 4c242912
	v_cmp_le_u32_e64 s20, s16, v18                              ; d44b0014 00022410
	v_subrev_nc_u32_e32 v21, s16, v18                           ; 4e2a2410
	v_cndmask_b32_e64 v19, v19, v23, s20                        ; d5010013 00522f13
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_cndmask_b32_e64 v18, v18, v21, s20                        ; d5010012 00522b12
	v_add_nc_u32_e32 v24, 1, v19                                ; 4a302681
	v_subrev_nc_u32_e32 v22, s16, v18                           ; 4e2c2410
	v_cmp_le_u32_e64 s21, s16, v18                              ; d44b0015 00022410
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_cndmask_b32_e64 v18, v18, v22, s21                        ; d5010012 00562d12
	v_cndmask_b32_e64 v19, v19, v24, s21                        ; d5010013 00563113
	v_mul_lo_u32 v18, v18, s4                                   ; d72c0012 00000912
	v_mul_lo_u32 v19, v19, s0                                   ; d72c0013 00000113
	v_subrev_nc_u32_e32 v18, s6, v18                            ; 4e242406
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_subrev_nc_u32_e32 v19, s5, v19                            ; 4e262605
	v_cmp_gt_u32_e64 s22, s8, v18                               ; d44c0016 00022408
	v_cmp_gt_u32_e64 s23, s9, v19                               ; d44c0017 00022609
	s_and_b32 s28, s23, s22                                     ; 8b1c1617
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v25, 0, v18, s28                          ; d5010019 00722480
	v_cndmask_b32_e64 v26, 0, v19, s28                          ; d501001a 00722680
	s_clause 0x1                                                ; bf850001
	image_load v[20:21], v[25:27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081419
	image_load v[22:23], [v25, v26, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081619 00001c1a
	s_movk_i32 s29, 0xff                                        ; b01d00ff
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_min_u32_e32 v15, s29, v15                                 ; 261e1e1d
	v_min_u32_e32 v29, s29, v0                                  ; 263a001d
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_and_b32_e32 v38, 3, v15                                   ; 364c1e83
	v_lshrrev_b32_e32 v37, 5, v15                               ; 324a1e85
	v_bfe_u32 v15, v15, 2, 3                                    ; d610000f 020d050f
	v_lshrrev_b32_e32 v30, 5, v29                               ; 323c3a85
	v_and_b32_e32 v31, 3, v29                                   ; 363e3a83
	v_bfe_u32 v29, v29, 2, 3                                    ; d610001d 020d051d
	s_add_u32 s30, s18, -1                                      ; 801ec112
	v_lshl_add_u32 v37, v37, 2, v38                             ; d6460025 04990525
	v_lshl_add_u32 v39, v15, 1, s10                             ; d6460027 0029030f
	v_lshl_add_u32 v30, v30, 2, v31                             ; d646001e 047d051e
	v_lshl_add_u32 v32, v29, 1, s10                             ; d6460020 0029031d
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_and_b32_e32 v42, 3, v37                                   ; 36544a83
	v_lshrrev_b32_e32 v40, 2, v37                               ; 32504a82
	v_min_u32_e32 v41, s30, v39                                 ; 26524e1e
	v_add_nc_u32_e32 v39, 1, v39                                ; 4a4e4e81
	v_and_b32_e32 v35, 3, v30                                   ; 36463c83
	v_lshrrev_b32_e32 v33, 2, v30                               ; 32423c82
	v_min_u32_e32 v34, s30, v32                                 ; 2644401e
	v_add_nc_u32_e32 v32, 1, v32                                ; 4a404081
	v_mul_lo_u32 v40, v40, s18                                  ; d72c0028 00002528
	v_min_u32_e32 v39, s30, v39                                 ; 264e4e1e
	v_mul_lo_u32 v33, v33, s18                                  ; d72c0021 00002521
	v_min_u32_e32 v32, s30, v32                                 ; 2640401e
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
	s_movk_i32 s31, 0x80                                        ; b01f0080
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	v_add_nc_u32_e32 v52, s31, v0                               ; 4a68001f
	v_min_u32_e32 v52, s29, v52                                 ; 2668681d
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_lshrrev_b32_e32 v53, 5, v52                               ; 326a6885
	v_and_b32_e32 v54, 3, v52                                   ; 366c6883
	v_bfe_u32 v52, v52, 2, 3                                    ; d6100034 020d0534
	v_lshl_add_u32 v53, v53, 2, v54                             ; d6460035 04d90535
	v_lshl_add_u32 v55, v52, 1, s10                             ; d6460037 00290334
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870242
	v_lshrrev_b32_e32 v56, 2, v53                               ; 32706a82
	v_and_b32_e32 v58, 3, v53                                   ; 36746a83
	v_min_u32_e32 v57, s30, v55                                 ; 26726e1e
	v_add_nc_u32_e32 v55, 1, v55                                ; 4a6e6e81
	v_mul_lo_u32 v56, v56, s18                                  ; d72c0038 00002538
	v_min_u32_e32 v55, s30, v55                                 ; 266e6e1e
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_add_lshl_u32 v59, v56, v57, 2                             ; d647003b 020a7338
	v_add_lshl_u32 v56, v56, v55, 2                             ; d6470038 020a6f38
	v_add_lshl_u32 v59, v59, v58, 3                             ; d647003b 020e753b
	v_add_lshl_u32 v56, v56, v58, 3                             ; d6470038 020e7538
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[60:61], v59, s[24:27], 0 offen            ; e0540000 80463c3b
	buffer_load_b64 v[62:63], v56, s[24:27], 0 offen            ; e0540000 80463e38
	s_movk_i32 s40, 0xc0                                        ; b02800c0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	v_add_nc_u32_e32 v64, s40, v0                               ; 4a800028
	v_min_u32_e32 v64, s29, v64                                 ; 2680801d
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_lshrrev_b32_e32 v65, 5, v64                               ; 32828085
	v_and_b32_e32 v66, 3, v64                                   ; 36848083
	v_bfe_u32 v64, v64, 2, 3                                    ; d6100040 020d0540
	v_lshl_add_u32 v65, v65, 2, v66                             ; d6460041 05090541
	v_lshl_add_u32 v67, v64, 1, s10                             ; d6460043 00290340
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshrrev_b32_e32 v68, 2, v65                               ; 32888282
	v_and_b32_e32 v70, 3, v65                                   ; 368c8283
	v_min_u32_e32 v69, s30, v67                                 ; 268a861e
	v_mul_lo_u32 v68, v68, s18                                  ; d72c0044 00002544
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_lshl_u32 v71, v68, v69, 2                             ; d6470047 020a8b44
	v_add_lshl_u32 v71, v71, v70, 3                             ; d6470047 020e8d47
	buffer_load_b64 v[72:73], v71, s[24:27], 0 offen            ; e0540000 80464847
	v_add_nc_u32_e32 v74, 8, v13                                ; 4a941a88
	v_add_nc_u32_e32 v75, 9, v13                                ; 4a961a89
	v_add_nc_u32_e32 v76, 8, v27                                ; 4a983688
	v_add_nc_u32_e32 v77, 9, v27                                ; 4a9a3689
	s_clause 0x3                                                ; bf850003
	image_load v[42:43], [v11, v12, v74], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00082a0b 00004a0c
	image_load v[10:11], [v11, v12, v75], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080a0b 00004b0c
	image_load v[58:59], [v25, v26, v76], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00083a19 00004c1a
	image_load v[24:25], [v25, v26, v77], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081819 00004d1a
	v_add_nc_u32_e32 v67, 1, v67                                ; 4a868681
	v_add_nc_u32_e32 v78, 32, v30                               ; 4a9c3ca0
	v_add_nc_u32_e32 v81, 32, v37                               ; 4aa24aa0
	v_add_nc_u32_e32 v84, 32, v53                               ; 4aa86aa0
	v_add_nc_u32_e32 v87, 32, v65                               ; 4aae82a0
	v_add_nc_u32_e32 v90, 1, v3                                 ; 4ab40681
	v_add_nc_u32_e32 v93, 1, v18                                ; 4aba2481
	v_min_u32_e32 v67, s30, v67                                 ; 2686861e
	v_lshrrev_b32_e32 v79, 2, v78                               ; 329e9c82
	v_and_b32_e32 v78, 3, v78                                   ; 369c9c83
	v_lshrrev_b32_e32 v82, 2, v81                               ; 32a4a282
	v_and_b32_e32 v81, 3, v81                                   ; 36a2a283
	v_lshrrev_b32_e32 v85, 2, v84                               ; 32aaa882
	v_and_b32_e32 v84, 3, v84                                   ; 36a8a883
	v_lshrrev_b32_e32 v88, 2, v87                               ; 32b0ae82
	v_and_b32_e32 v87, 3, v87                                   ; 36aeae83
	v_add_lshl_u32 v68, v68, v67, 2                             ; d6470044 020a8744
	v_mul_lo_u32 v79, v79, s18                                  ; d72c004f 0000254f
	v_mul_lo_u32 v82, v82, s18                                  ; d72c0052 00002552
	v_mul_lo_u32 v85, v85, s18                                  ; d72c0055 00002555
	v_mul_lo_u32 v88, v88, s18                                  ; d72c0058 00002558
	v_add_lshl_u32 v68, v68, v70, 3                             ; d6470044 020e8d44
	v_add_lshl_u32 v80, v79, v34, 2                             ; d6470050 020a454f
	v_add_lshl_u32 v79, v79, v32, 2                             ; d647004f 020a414f
	v_add_lshl_u32 v83, v82, v41, 2                             ; d6470053 020a5352
	v_add_lshl_u32 v82, v82, v39, 2                             ; d6470052 020a4f52
	v_cmp_gt_u32_e64 s41, s8, v90                               ; d44c0029 0002b408
	v_add_lshl_u32 v86, v85, v57, 2                             ; d6470056 020a7355
	v_add_lshl_u32 v85, v85, v55, 2                             ; d6470055 020a6f55
	v_cmp_gt_u32_e64 s8, s8, v93                                ; d44c0008 0002ba08
	v_add_lshl_u32 v80, v80, v78, 3                             ; d6470050 020e9d50
	v_add_lshl_u32 v89, v88, v69, 2                             ; d6470059 020a8b58
	v_add_lshl_u32 v88, v88, v67, 2                             ; d6470058 020a8758
	v_add_lshl_u32 v79, v79, v78, 3                             ; d647004f 020e9d4f
	v_add_lshl_u32 v83, v83, v81, 3                             ; d6470053 020ea353
	s_and_b32 s15, s15, s41                                     ; 8b0f290f
	s_and_b32 s23, s23, s8                                      ; 8b170817
	v_cndmask_b32_e64 v91, 0, v90, s15                          ; d501005b 003eb480
	v_cndmask_b32_e64 v92, 0, v5, s15                           ; d501005c 003e0a80
	v_cndmask_b32_e64 v94, 0, v93, s23                          ; d501005e 005eba80
	v_cndmask_b32_e64 v95, 0, v19, s23                          ; d501005f 005e2680
	s_clause 0x3                                                ; bf850003
	image_load v[70:71], [v91, v92, v13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008465b 00000d5c
	image_load v[96:97], [v91, v92, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008605b 00000e5c
	image_load v[98:99], [v94, v95, v27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008625e 00001b5f
	image_load v[100:101], [v94, v95, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008645e 00001c5f
	v_add_lshl_u32 v82, v82, v81, 3                             ; d6470052 020ea352
	v_add_lshl_u32 v86, v86, v84, 3                             ; d6470056 020ea956
	v_add_lshl_u32 v85, v85, v84, 3                             ; d6470055 020ea955
	v_add_nc_u32_e32 v102, 64, v30                              ; 4acc3cc0
	v_add_nc_u32_e32 v105, 64, v37                              ; 4ad24ac0
	v_add_lshl_u32 v89, v89, v87, 3                             ; d6470059 020eaf59
	v_add_lshl_u32 v88, v88, v87, 3                             ; d6470058 020eaf58
	v_add_nc_u32_e32 v108, 64, v53                              ; 4ad86ac0
	v_add_nc_u32_e32 v111, 64, v65                              ; 4ade82c0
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
	v_add_lshl_u32 v110, v109, v57, 2                           ; d647006e 020a736d
	s_clause 0x3                                                ; bf850003
	image_load v[114:115], [v91, v92, v74], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008725b 00004a5c
	image_load v[116:117], [v91, v92, v75], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008745b 00004b5c
	image_load v[118:119], [v94, v95, v76], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008765e 00004c5f
	image_load v[94:95], [v94, v95, v77], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00085e5e 00004d5f
	v_add_lshl_u32 v109, v109, v55, 2                           ; d647006d 020a6f6d
	s_movk_i32 s42, 0x60                                        ; b02a0060
	v_add_lshl_u32 v104, v104, v102, 3                          ; d6470068 020ecd68
	v_add_lshl_u32 v103, v103, v102, 3                          ; d6470067 020ecd67
	v_add_lshl_u32 v107, v107, v105, 3                          ; d647006b 020ed36b
	v_add_lshl_u32 v113, v112, v69, 2                           ; d6470071 020a8b70
	v_add_lshl_u32 v112, v112, v67, 2                           ; d6470070 020a8770
	v_add_lshl_u32 v106, v106, v105, 3                          ; d647006a 020ed36a
	v_add_lshl_u32 v110, v110, v108, 3                          ; d647006e 020ed96e
	v_add_nc_u32_e32 v123, s42, v37                             ; 4af64a2a
	v_add_nc_u32_e32 v120, s42, v30                             ; 4af03c2a
	v_add_nc_u32_e32 v129, s42, v65                             ; 4b02822a
	v_add_nc_u32_e32 v126, s42, v53                             ; 4afc6a2a
	v_add_lshl_u32 v109, v109, v108, 3                          ; d647006d 020ed96d
	v_add_nc_u32_e32 v132, 2, v5                                ; 4b080a82
	v_add_nc_u32_e32 v135, 2, v19                               ; 4b0e2682
	v_add_lshl_u32 v113, v113, v111, 3                          ; d6470071 020edf71
	v_add_lshl_u32 v112, v112, v111, 3                          ; d6470070 020edf70
	v_lshrrev_b32_e32 v124, 2, v123                             ; 32f8f682
	v_and_b32_e32 v123, 3, v123                                 ; 36f6f683
	v_lshrrev_b32_e32 v121, 2, v120                             ; 32f2f082
	v_and_b32_e32 v120, 3, v120                                 ; 36f0f083
	v_lshrrev_b32_e32 v130, 2, v129                             ; 33050282
	v_and_b32_e32 v129, 3, v129                                 ; 37030283
	v_lshrrev_b32_e32 v127, 2, v126                             ; 32fefc82
	v_and_b32_e32 v126, 3, v126                                 ; 36fcfc83
	v_mul_lo_u32 v124, v124, s18                                ; d72c007c 0000257c
	v_mul_lo_u32 v121, v121, s18                                ; d72c0079 00002579
	v_mul_lo_u32 v130, v130, s18                                ; d72c0082 00002582
	v_mul_lo_u32 v127, v127, s18                                ; d72c007f 0000257f
	v_add_lshl_u32 v125, v124, v41, 2                           ; d647007d 020a537c
	v_add_lshl_u32 v124, v124, v39, 2                           ; d647007c 020a4f7c
	v_add_lshl_u32 v122, v121, v34, 2                           ; d647007a 020a4579
	v_add_lshl_u32 v121, v121, v32, 2                           ; d6470079 020a4179
	v_cmp_gt_u32_e64 s43, s9, v132                              ; d44c002b 00030809
	v_add_lshl_u32 v131, v130, v69, 2                           ; d6470083 020a8b82
	v_add_lshl_u32 v130, v130, v67, 2                           ; d6470082 020a8782
	v_cmp_gt_u32_e64 s45, s9, v135                              ; d44c002d 00030e09
	v_add_lshl_u32 v125, v125, v123, 3                          ; d647007d 020ef77d
	v_add_lshl_u32 v124, v124, v123, 3                          ; d647007c 020ef77c
	v_add_lshl_u32 v128, v127, v57, 2                           ; d6470080 020a737f
	v_add_lshl_u32 v122, v122, v120, 3                          ; d647007a 020ef17a
	v_add_lshl_u32 v127, v127, v55, 2                           ; d647007f 020a6f7f
	s_and_b32 s44, s43, vcc_lo                                  ; 8b2c6a2b
	s_and_b32 s46, s45, s22                                     ; 8b2e162d
	v_cndmask_b32_e64 v133, 0, v3, s44                          ; d5010085 00b20680
	v_cndmask_b32_e64 v134, 0, v132, s44                        ; d5010086 00b30880
	v_cndmask_b32_e64 v137, 0, v135, s46                        ; d5010089 00bb0e80
	v_cndmask_b32_e64 v136, 0, v18, s46                         ; d5010088 00ba2480
	s_clause 0x3                                                ; bf850003
	image_load v[138:139], [v133, v134, v13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00088a85 00000d86
	image_load v[140:141], [v133, v134, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00088c85 00000e86
	image_load v[142:143], [v136, v137, v27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00088e88 00001b89
	image_load v[144:145], [v136, v137, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00089088 00001c89
	v_add_lshl_u32 v121, v121, v120, 3                          ; d6470079 020ef179
	v_add_lshl_u32 v131, v131, v129, 3                          ; d6470083 020f0383
	v_add_lshl_u32 v130, v130, v129, 3                          ; d6470082 020f0382
	v_add_nc_u32_e32 v146, s31, v30                             ; 4b243c1f
	v_add_lshl_u32 v128, v128, v126, 3                          ; d6470080 020efd80
	v_add_lshl_u32 v127, v127, v126, 3                          ; d647007f 020efd7f
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870123
	v_lshrrev_b32_e32 v147, 2, v146                             ; 33272482
	v_and_b32_e32 v146, 3, v146                                 ; 37252483
	v_mul_lo_u32 v147, v147, s18                                ; d72c0093 00002593
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v148, v147, v34, 2                           ; d6470094 020a4593
	v_add_lshl_u32 v147, v147, v32, 2                           ; d6470093 020a4193
	v_add_lshl_u32 v148, v148, v146, 3                          ; d6470094 020f2594
	v_add_lshl_u32 v147, v147, v146, 3                          ; d6470093 020f2593
	s_clause 0x1a                                               ; bf85001a
	buffer_load_b64 v[154:155], v68, s[24:27], 0 offen          ; e0540000 80469a44
	buffer_load_b64 v[156:157], v80, s[24:27], 0 offen          ; e0540000 80469c50
	buffer_load_b64 v[158:159], v79, s[24:27], 0 offen          ; e0540000 80469e4f
	buffer_load_b64 v[160:161], v83, s[24:27], 0 offen          ; e0540000 8046a053
	buffer_load_b64 v[162:163], v82, s[24:27], 0 offen          ; e0540000 8046a252
	buffer_load_b64 v[80:81], v86, s[24:27], 0 offen            ; e0540000 80465056
	buffer_load_b64 v[82:83], v85, s[24:27], 0 offen            ; e0540000 80465255
	buffer_load_b64 v[84:85], v89, s[24:27], 0 offen            ; e0540000 80465459
	buffer_load_b64 v[86:87], v88, s[24:27], 0 offen            ; e0540000 80465658
	buffer_load_b64 v[164:165], v104, s[24:27], 0 offen         ; e0540000 8046a468
	buffer_load_b64 v[166:167], v103, s[24:27], 0 offen         ; e0540000 8046a667
	buffer_load_b64 v[168:169], v107, s[24:27], 0 offen         ; e0540000 8046a86b
	buffer_load_b64 v[170:171], v106, s[24:27], 0 offen         ; e0540000 8046aa6a
	buffer_load_b64 v[104:105], v110, s[24:27], 0 offen         ; e0540000 8046686e
	buffer_load_b64 v[106:107], v109, s[24:27], 0 offen         ; e0540000 80466a6d
	buffer_load_b64 v[108:109], v113, s[24:27], 0 offen         ; e0540000 80466c71
	buffer_load_b64 v[110:111], v112, s[24:27], 0 offen         ; e0540000 80466e70
	buffer_load_b64 v[172:173], v122, s[24:27], 0 offen         ; e0540000 8046ac7a
	buffer_load_b64 v[174:175], v121, s[24:27], 0 offen         ; e0540000 8046ae79
	buffer_load_b64 v[120:121], v125, s[24:27], 0 offen         ; e0540000 8046787d
	buffer_load_b64 v[122:123], v124, s[24:27], 0 offen         ; e0540000 80467a7c
	buffer_load_b64 v[176:177], v128, s[24:27], 0 offen         ; e0540000 8046b080
	buffer_load_b64 v[178:179], v127, s[24:27], 0 offen         ; e0540000 8046b27f
	buffer_load_b64 v[124:125], v131, s[24:27], 0 offen         ; e0540000 80467c83
	buffer_load_b64 v[126:127], v130, s[24:27], 0 offen         ; e0540000 80467e82
	buffer_load_b64 v[128:129], v148, s[24:27], 0 offen         ; e0540000 80468094
	buffer_load_b64 v[130:131], v147, s[24:27], 0 offen         ; e0540000 80468293
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v17, 5, v17, v16                              ; d60b0011 04422285
	v_mad_u32_u24 v29, 9, v30, v29                              ; d60b001d 04763c89
	v_mad_u32_u24 v52, 9, v53, v52                              ; d60b0034 04d26a89
	v_mad_u32_u24 v15, 9, v37, v15                              ; d60b000f 043e4a89
	v_mad_u32_u24 v64, 9, v65, v64                              ; d60b0040 05028289
	v_mbcnt_lo_u32_b32 v149, -1, 0                              ; d71f0095 000100c1
	s_bfe_u32 s47, s13, 0x40015                                 ; 932fff0d 00040015
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_lshlrev_b32_e32 v17, 4, v17                               ; 30222284
	v_lshlrev_b32_e32 v29, 4, v29                               ; 303a3a84
	v_lshlrev_b32_e32 v52, 4, v52                               ; 30686884
	v_lshlrev_b32_e32 v15, 4, v15                               ; 301e1e84
	s_mul_i32 s48, s47, 0xa00                                   ; 9630ff2f 00000a00
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_lshlrev_b32_e32 v64, 4, v64                               ; 30808084
	s_waitcnt vmcnt(53)                                         ; bf89d7f7
	v_cndmask_b32_e64 v180, 0, v6, s19                          ; d50100b4 004e0c80
	v_and_b32_e32 v150, 15, v149                                ; 372d2a8f
	v_cndmask_b32_e64 v181, 0, v7, s19                          ; d50100b5 004e0e80
	s_waitcnt vmcnt(52)                                         ; bf89d3f7
	v_cndmask_b32_e64 v182, 0, v8, s19                          ; d50100b6 004e1080
	v_cndmask_b32_e64 v183, 0, v9, s19                          ; d50100b7 004e1280
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	v_lshlrev_b32_e32 v152, 1, v150                             ; 31312c81
	v_mad_u32_u24 v151, 0x50, v150, s48                         ; d60b0097 00c32cff 00000050
	s_lshr_b32 s49, s13, 3                                      ; 8531830d
	s_add_u32 s50, s13, 16                                      ; 8032900d
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a2
	v_lshl_add_u32 v153, s49, 4, v152                           ; d6460099 06610831
	s_lshr_b32 s51, s50, 3                                      ; 85338332
	v_lshl_add_u32 v152, s51, 4, v152                           ; d6460098 06610833
	ds_store_b128 v2, v[180:183]                                ; db7c0000 0000b402
	s_waitcnt vmcnt(51)                                         ; bf89cff7
	v_cndmask_b32_e64 v180, 0, v20, s28                         ; d50100b4 00722880
	v_cndmask_b32_e64 v181, 0, v21, s28                         ; d50100b5 00722a80
	s_waitcnt vmcnt(50)                                         ; bf89cbf7
	v_cndmask_b32_e64 v182, 0, v22, s28                         ; d50100b6 00722c80
	v_cndmask_b32_e64 v183, 0, v23, s28                         ; d50100b7 00722e80
	ds_store_b128 v17, v[180:183]                               ; db7c0000 0000b411
	s_waitcnt vmcnt(48)                                         ; bf89c3f7
	ds_store_b128 v29, v[44:47] offset:5120                     ; db7c1400 00002c1d
	s_waitcnt vmcnt(46)                                         ; bf89bbf7
	ds_store_b128 v15, v[48:51] offset:5120                     ; db7c1400 0000300f
	s_waitcnt vmcnt(44)                                         ; bf89b3f7
	ds_store_b128 v52, v[60:63] offset:5120                     ; db7c1400 00003c34
	v_add_nc_u32_e32 v180, s31, v37                             ; 4b684a1f
	v_dual_mov_b32 v4, v153 :: v_dual_mov_b32 v1, v152          ; ca100199 04000198
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v181, 2, v180                             ; 336b6882
	v_and_b32_e32 v180, 3, v180                                 ; 37696883
	v_mul_lo_u32 v181, v181, s18                                ; d72c00b5 000025b5
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_add_lshl_u32 v182, v181, v41, 2                           ; d64700b6 020a53b5
	s_waitcnt vmcnt(43)                                         ; bf89aff7
	v_dual_mov_b32 v152, v72 :: v_dual_mov_b32 v153, v73        ; ca100148 98980149
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v64, v[152:155] offset:5120                   ; db7c1400 00009840
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[184:185], v151                                ; d9d80000 b8000097
	ds_load_b64 v[186:187], v151 offset:8                       ; d9d80008 ba000097
	ds_load_b64 v[188:189], v151 offset:16                      ; d9d80010 bc000097
	ds_load_b64 v[190:191], v151 offset:24                      ; d9d80018 be000097
	ds_load_b64 v[192:193], v151 offset:1280                    ; d9d80500 c0000097
	ds_load_b64 v[194:195], v151 offset:1288                    ; d9d80508 c2000097
	ds_load_b64 v[196:197], v151 offset:1296                    ; d9d80510 c4000097
	ds_load_b64 v[198:199], v151 offset:1304                    ; d9d80518 c6000097
	ds_load_u16_d16 v200, v4 offset:5120                        ; da981400 c8000004
	ds_load_u16_d16_hi v200, v4 offset:5264                     ; da9c1490 c8000004
	ds_load_u16_d16 v201, v4 offset:5408                        ; da981520 c9000004
	ds_load_u16_d16_hi v201, v4 offset:5552                     ; da9c15b0 c9000004
	ds_load_u16_d16 v202, v4 offset:5696                        ; da981640 ca000004
	ds_load_u16_d16_hi v202, v4 offset:5840                     ; da9c16d0 ca000004
	ds_load_u16_d16 v203, v4 offset:5984                        ; da981760 cb000004
	ds_load_u16_d16_hi v203, v4 offset:6128                     ; da9c17f0 cb000004
	ds_load_u16_d16 v204, v4 offset:6272                        ; da981880 cc000004
	ds_load_u16_d16_hi v204, v4 offset:6416                     ; da9c1910 cc000004
	ds_load_u16_d16 v205, v4 offset:6560                        ; da9819a0 cd000004
	ds_load_u16_d16_hi v205, v4 offset:6704                     ; da9c1a30 cd000004
	ds_load_u16_d16 v206, v4 offset:6848                        ; da981ac0 ce000004
	ds_load_u16_d16_hi v206, v4 offset:6992                     ; da9c1b50 ce000004
	ds_load_u16_d16 v207, v4 offset:7136                        ; da981be0 cf000004
	ds_load_u16_d16_hi v207, v4 offset:7280                     ; da9c1c70 cf000004
	ds_load_u16_d16 v208, v1 offset:5120                        ; da981400 d0000001
	ds_load_u16_d16_hi v208, v1 offset:5264                     ; da9c1490 d0000001
	ds_load_u16_d16 v209, v1 offset:5408                        ; da981520 d1000001
	ds_load_u16_d16_hi v209, v1 offset:5552                     ; da9c15b0 d1000001
	ds_load_u16_d16 v210, v1 offset:5696                        ; da981640 d2000001
	ds_load_u16_d16_hi v210, v1 offset:5840                     ; da9c16d0 d2000001
	ds_load_u16_d16 v211, v1 offset:5984                        ; da981760 d3000001
	ds_load_u16_d16_hi v211, v1 offset:6128                     ; da9c17f0 d3000001
	ds_load_u16_d16 v212, v1 offset:6272                        ; da981880 d4000001
	ds_load_u16_d16_hi v212, v1 offset:6416                     ; da9c1910 d4000001
	ds_load_u16_d16 v213, v1 offset:6560                        ; da9819a0 d5000001
	ds_load_u16_d16_hi v213, v1 offset:6704                     ; da9c1a30 d5000001
	ds_load_u16_d16 v214, v1 offset:6848                        ; da981ac0 d6000001
	ds_load_u16_d16_hi v214, v1 offset:6992                     ; da9c1b50 d6000001
	ds_load_u16_d16 v215, v1 offset:7136                        ; da981be0 d7000001
	ds_load_u16_d16_hi v215, v1 offset:7280                     ; da9c1c70 d7000001
	ds_load_b64 v[216:217], v151 offset:32                      ; d9d80020 d8000097
	ds_load_b64 v[218:219], v151 offset:40                      ; d9d80028 da000097
	ds_load_b64 v[220:221], v151 offset:48                      ; d9d80030 dc000097
	ds_load_b64 v[222:223], v151 offset:56                      ; d9d80038 de000097
	ds_load_b64 v[224:225], v151 offset:1312                    ; d9d80520 e0000097
	ds_load_b64 v[226:227], v151 offset:1320                    ; d9d80528 e2000097
	ds_load_b64 v[228:229], v151 offset:1328                    ; d9d80530 e4000097
	ds_load_b64 v[230:231], v151 offset:1336                    ; d9d80538 e6000097
	ds_load_u16_d16 v232, v4 offset:7424                        ; da981d00 e8000004
	ds_load_u16_d16_hi v232, v4 offset:7568                     ; da9c1d90 e8000004
	ds_load_u16_d16 v233, v4 offset:7712                        ; da981e20 e9000004
	ds_load_u16_d16_hi v233, v4 offset:7856                     ; da9c1eb0 e9000004
	ds_load_u16_d16 v234, v4 offset:8000                        ; da981f40 ea000004
	ds_load_u16_d16_hi v234, v4 offset:8144                     ; da9c1fd0 ea000004
	ds_load_u16_d16 v235, v4 offset:8288                        ; da982060 eb000004
	ds_load_u16_d16_hi v235, v4 offset:8432                     ; da9c20f0 eb000004
	ds_load_u16_d16 v236, v4 offset:8576                        ; da982180 ec000004
	ds_load_u16_d16_hi v236, v4 offset:8720                     ; da9c2210 ec000004
	ds_load_u16_d16 v237, v4 offset:8864                        ; da9822a0 ed000004
	ds_load_u16_d16_hi v237, v4 offset:9008                     ; da9c2330 ed000004
	ds_load_u16_d16 v238, v4 offset:9152                        ; da9823c0 ee000004
	ds_load_u16_d16_hi v238, v4 offset:9296                     ; da9c2450 ee000004
	ds_load_u16_d16 v239, v4 offset:9440                        ; da9824e0 ef000004
	ds_load_u16_d16_hi v239, v4 offset:9584                     ; da9c2570 ef000004
	ds_load_u16_d16 v240, v1 offset:7424                        ; da981d00 f0000001
	ds_load_u16_d16_hi v240, v1 offset:7568                     ; da9c1d90 f0000001
	ds_load_u16_d16 v241, v1 offset:7712                        ; da981e20 f1000001
	ds_load_u16_d16_hi v241, v1 offset:7856                     ; da9c1eb0 f1000001
	ds_load_u16_d16 v242, v1 offset:8000                        ; da981f40 f2000001
	ds_load_u16_d16_hi v242, v1 offset:8144                     ; da9c1fd0 f2000001
	ds_load_u16_d16 v243, v1 offset:8288                        ; da982060 f3000001
	ds_load_u16_d16_hi v243, v1 offset:8432                     ; da9c20f0 f3000001
	ds_load_u16_d16 v244, v1 offset:8576                        ; da982180 f4000001
	ds_load_u16_d16_hi v244, v1 offset:8720                     ; da9c2210 f4000001
	ds_load_u16_d16 v245, v1 offset:8864                        ; da9822a0 f5000001
	ds_load_u16_d16_hi v245, v1 offset:9008                     ; da9c2330 f5000001
	ds_load_u16_d16 v246, v1 offset:9152                        ; da9823c0 f6000001
	ds_load_u16_d16_hi v246, v1 offset:9296                     ; da9c2450 f6000001
	ds_load_u16_d16 v247, v1 offset:9440                        ; da9824e0 f7000001
	ds_load_u16_d16_hi v247, v1 offset:9584                     ; da9c2570 f7000001
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[184:191], v[200:207], 0 ; cc4040f8 1a0391b8
	v_wmma_f32_16x16x16_f16 v[44:51], v[192:199], v[200:207], 0 ; cc40402c 1a0391c0
	v_cndmask_b32_e64 v20, 0, v42, s19                          ; d5010014 004e5480
	v_cndmask_b32_e64 v21, 0, v43, s19                          ; d5010015 004e5680
	v_cndmask_b32_e64 v22, 0, v10, s19                          ; d5010016 004e1480
	v_cndmask_b32_e64 v23, 0, v11, s19                          ; d5010017 004e1680
	v_cndmask_b32_e64 v8, 0, v58, s28                           ; d5010008 00727480
	v_cndmask_b32_e64 v9, 0, v59, s28                           ; d5010009 00727680
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[200:207], v[184:191], v[208:215], 0 ; cc4040c8 1a03a1b8
	v_wmma_f32_16x16x16_f16 v[184:191], v[192:199], v[208:215], 0 ; cc4040b8 1a03a1c0
	v_cndmask_b32_e64 v10, 0, v24, s28                          ; d501000a 00723080
	v_cndmask_b32_e64 v11, 0, v25, s28                          ; d501000b 00723280
	ds_store_b128 v2, v[20:23] offset:2560                      ; db7c0a00 00001402
	ds_store_b128 v17, v[8:11] offset:2560                      ; db7c0a00 00000811
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v29, v[156:159] offset:9728                   ; db7c2600 00009c1d
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	ds_store_b128 v15, v[160:163] offset:9728                   ; db7c2600 0000a00f
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	ds_store_b128 v52, v[80:83] offset:9728                     ; db7c2600 00005034
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v64, v[84:87] offset:9728                     ; db7c2600 00005440
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[80:81], v151 offset:2560                      ; d9d80a00 50000097
	ds_load_b64 v[82:83], v151 offset:2568                      ; d9d80a08 52000097
	ds_load_b64 v[84:85], v151 offset:2576                      ; d9d80a10 54000097
	ds_load_b64 v[86:87], v151 offset:2584                      ; d9d80a18 56000097
	ds_load_b64 v[152:153], v151 offset:3840                    ; d9d80f00 98000097
	ds_load_b64 v[154:155], v151 offset:3848                    ; d9d80f08 9a000097
	ds_load_b64 v[156:157], v151 offset:3856                    ; d9d80f10 9c000097
	ds_load_b64 v[158:159], v151 offset:3864                    ; d9d80f18 9e000097
	ds_load_u16_d16 v192, v4 offset:9728                        ; da982600 c0000004
	ds_load_u16_d16_hi v192, v4 offset:9872                     ; da9c2690 c0000004
	ds_load_u16_d16 v193, v4 offset:10016                       ; da982720 c1000004
	ds_load_u16_d16_hi v193, v4 offset:10160                    ; da9c27b0 c1000004
	ds_load_u16_d16 v194, v4 offset:10304                       ; da982840 c2000004
	ds_load_u16_d16_hi v194, v4 offset:10448                    ; da9c28d0 c2000004
	ds_load_u16_d16 v195, v4 offset:10592                       ; da982960 c3000004
	ds_load_u16_d16_hi v195, v4 offset:10736                    ; da9c29f0 c3000004
	ds_load_u16_d16 v196, v4 offset:10880                       ; da982a80 c4000004
	ds_load_u16_d16_hi v196, v4 offset:11024                    ; da9c2b10 c4000004
	ds_load_u16_d16 v197, v4 offset:11168                       ; da982ba0 c5000004
	ds_load_u16_d16_hi v197, v4 offset:11312                    ; da9c2c30 c5000004
	ds_load_u16_d16 v198, v4 offset:11456                       ; da982cc0 c6000004
	ds_load_u16_d16_hi v198, v4 offset:11600                    ; da9c2d50 c6000004
	ds_load_u16_d16 v199, v4 offset:11744                       ; da982de0 c7000004
	ds_load_u16_d16_hi v199, v4 offset:11888                    ; da9c2e70 c7000004
	ds_load_u16_d16 v208, v1 offset:9728                        ; da982600 d0000001
	ds_load_u16_d16_hi v208, v1 offset:9872                     ; da9c2690 d0000001
	ds_load_u16_d16 v209, v1 offset:10016                       ; da982720 d1000001
	ds_load_u16_d16_hi v209, v1 offset:10160                    ; da9c27b0 d1000001
	ds_load_u16_d16 v210, v1 offset:10304                       ; da982840 d2000001
	ds_load_u16_d16_hi v210, v1 offset:10448                    ; da9c28d0 d2000001
	ds_load_u16_d16 v211, v1 offset:10592                       ; da982960 d3000001
	ds_load_u16_d16_hi v211, v1 offset:10736                    ; da9c29f0 d3000001
	ds_load_u16_d16 v212, v1 offset:10880                       ; da982a80 d4000001
	ds_load_u16_d16_hi v212, v1 offset:11024                    ; da9c2b10 d4000001
	ds_load_u16_d16 v213, v1 offset:11168                       ; da982ba0 d5000001
	ds_load_u16_d16_hi v213, v1 offset:11312                    ; da9c2c30 d5000001
	ds_load_u16_d16 v214, v1 offset:11456                       ; da982cc0 d6000001
	ds_load_u16_d16_hi v214, v1 offset:11600                    ; da9c2d50 d6000001
	ds_load_u16_d16 v215, v1 offset:11744                       ; da982de0 d7000001
	ds_load_u16_d16_hi v215, v1 offset:11888                    ; da9c2e70 d7000001
	ds_load_b64 v[6:7], v151 offset:2592                        ; d9d80a20 06000097
	ds_load_b64 v[8:9], v151 offset:2600                        ; d9d80a28 08000097
	ds_load_b64 v[10:11], v151 offset:2608                      ; d9d80a30 0a000097
	ds_load_b64 v[20:21], v151 offset:2616                      ; d9d80a38 14000097
	ds_load_b64 v[22:23], v151 offset:3872                      ; d9d80f20 16000097
	ds_load_b64 v[24:25], v151 offset:3880                      ; d9d80f28 18000097
	ds_load_b64 v[42:43], v151 offset:3888                      ; d9d80f30 2a000097
	ds_load_b64 v[58:59], v151 offset:3896                      ; d9d80f38 3a000097
	ds_load_u16_d16 v12, v4 offset:12032                        ; da982f00 0c000004
	ds_load_u16_d16_hi v12, v4 offset:12176                     ; da9c2f90 0c000004
	ds_load_u16_d16 v16, v4 offset:12320                        ; da983020 10000004
	ds_load_u16_d16_hi v16, v4 offset:12464                     ; da9c30b0 10000004
	ds_load_u16_d16 v26, v4 offset:12608                        ; da983140 1a000004
	ds_load_u16_d16_hi v26, v4 offset:12752                     ; da9c31d0 1a000004
	ds_load_u16_d16 v31, v4 offset:12896                        ; da983260 1f000004
	ds_load_u16_d16_hi v31, v4 offset:13040                     ; da9c32f0 1f000004
	ds_load_u16_d16 v33, v4 offset:13184                        ; da983380 21000004
	ds_load_u16_d16_hi v33, v4 offset:13328                     ; da9c3410 21000004
	ds_load_u16_d16 v35, v4 offset:13472                        ; da9834a0 23000004
	ds_load_u16_d16_hi v35, v4 offset:13616                     ; da9c3530 23000004
	ds_load_u16_d16 v36, v4 offset:13760                        ; da9835c0 24000004
	ds_load_u16_d16_hi v36, v4 offset:13904                     ; da9c3650 24000004
	v_wmma_f32_16x16x16_f16 v[248:255], v[216:223], v[232:239], v[248:255] ; cc4040f8 1fe3d1d8
	v_wmma_f32_16x16x16_f16 v[44:51], v[224:231], v[232:239], v[44:51] ; cc40402c 1cb3d1e0
	v_wmma_f32_16x16x16_f16 v[200:207], v[216:223], v[240:247], v[200:207] ; cc4040c8 1f23e1d8
	ds_load_u16_d16 v239, v4 offset:14048                       ; da9836e0 ef000004
	ds_load_u16_d16_hi v239, v4 offset:14192                    ; da9c3770 ef000004
	ds_load_u16_d16 v38, v1 offset:12032                        ; da982f00 26000001
	ds_load_u16_d16_hi v38, v1 offset:12176                     ; da9c2f90 26000001
	ds_load_u16_d16 v40, v1 offset:12320                        ; da983020 28000001
	ds_load_u16_d16_hi v40, v1 offset:12464                     ; da9c30b0 28000001
	ds_load_u16_d16 v54, v1 offset:12608                        ; da983140 36000001
	ds_load_u16_d16_hi v54, v1 offset:12752                     ; da9c31d0 36000001
	ds_load_u16_d16 v56, v1 offset:12896                        ; da983260 38000001
	ds_load_u16_d16_hi v56, v1 offset:13040                     ; da9c32f0 38000001
	ds_load_u16_d16 v60, v1 offset:13184                        ; da983380 3c000001
	ds_load_u16_d16_hi v60, v1 offset:13328                     ; da9c3410 3c000001
	ds_load_u16_d16 v61, v1 offset:13472                        ; da9834a0 3d000001
	ds_load_u16_d16_hi v61, v1 offset:13616                     ; da9c3530 3d000001
	ds_load_u16_d16 v62, v1 offset:13760                        ; da9835c0 3e000001
	ds_load_u16_d16_hi v62, v1 offset:13904                     ; da9c3650 3e000001
	ds_load_u16_d16 v63, v1 offset:14048                        ; da9836e0 3f000001
	ds_load_u16_d16_hi v63, v1 offset:14192                     ; da9c3770 3f000001
	v_wmma_f32_16x16x16_f16 v[184:191], v[224:231], v[240:247], v[184:191] ; cc4040b8 1ee3e1e0
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[80:87], v[192:199], v[248:255] ; cc4040f8 1fe38150
	v_wmma_f32_16x16x16_f16 v[44:51], v[152:159], v[192:199], v[44:51] ; cc40402c 1cb38198
	v_cndmask_b32_e64 v160, 0, v70, s15                         ; d50100a0 003e8c80
	v_cndmask_b32_e64 v161, 0, v71, s15                         ; d50100a1 003e8e80
	v_cndmask_b32_e64 v162, 0, v96, s15                         ; d50100a2 003ec080
	v_cndmask_b32_e64 v163, 0, v97, s15                         ; d50100a3 003ec280
	ds_store_b128 v2, v[160:163]                                ; db7c0000 0000a002
	v_cndmask_b32_e64 v160, 0, v98, s23                         ; d50100a0 005ec480
	v_cndmask_b32_e64 v161, 0, v99, s23                         ; d50100a1 005ec680
	v_cndmask_b32_e64 v162, 0, v100, s23                        ; d50100a2 005ec880
	v_cndmask_b32_e64 v163, 0, v101, s23                        ; d50100a3 005eca80
	v_mov_b32_e32 v66, v13                                      ; 7e84030d
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[200:207], v[80:87], v[208:215], v[200:207] ; cc4040c8 1f23a150
	s_waitcnt lgkmcnt(31)                                       ; bf89fdf7
	v_mov_b16_e32 v68.l, v12.l                                  ; 7e88390c
	v_mov_b16_e32 v70.l, v12.h                                  ; 7e8c398c
	v_wmma_f32_16x16x16_f16 v[184:191], v[152:159], v[208:215], v[184:191] ; cc4040b8 1ee3a198
	v_dual_mov_b32 v12, v20 :: v_dual_mov_b32 v13, v21          ; ca100114 0c0c0115
	ds_store_b128 v17, v[160:163]                               ; db7c0000 0000a011
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v29, v[164:167] offset:5120                   ; db7c1400 0000a41d
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v15, v[168:171] offset:5120                   ; db7c1400 0000a80f
	v_mov_b32_e32 v21, v28                                      ; 7e2a031c
	v_dual_mov_b32 v71, v29 :: v_dual_mov_b32 v20, v27          ; ca10011d 4714011b
	s_waitcnt lgkmcnt(30)                                       ; bf89fde7
	v_mov_b16_e32 v72.l, v26.l                                  ; 7e90391a
	v_mov_b16_e32 v73.l, v26.h                                  ; 7e92399a
	v_dual_mov_b32 v27, v43 :: v_dual_mov_b32 v26, v42          ; ca10012b 1b1a012a
	v_dual_mov_b32 v29, v59 :: v_dual_mov_b32 v28, v58          ; ca10013b 1d1c013a
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v52, v[104:107] offset:5120                   ; db7c1400 00006834
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	ds_store_b128 v64, v[108:111] offset:5120                   ; db7c1400 00006c40
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[80:81], v151                                  ; d9d80000 50000097
	ds_load_b64 v[82:83], v151 offset:8                         ; d9d80008 52000097
	ds_load_b64 v[84:85], v151 offset:16                        ; d9d80010 54000097
	ds_load_b64 v[86:87], v151 offset:24                        ; d9d80018 56000097
	ds_load_b64 v[96:97], v151 offset:1280                      ; d9d80500 60000097
	ds_load_b64 v[98:99], v151 offset:1288                      ; d9d80508 62000097
	ds_load_b64 v[100:101], v151 offset:1296                    ; d9d80510 64000097
	ds_load_b64 v[102:103], v151 offset:1304                    ; d9d80518 66000097
	ds_load_u16_d16 v104, v4 offset:5120                        ; da981400 68000004
	ds_load_u16_d16_hi v104, v4 offset:5264                     ; da9c1490 68000004
	ds_load_u16_d16 v105, v4 offset:5408                        ; da981520 69000004
	ds_load_u16_d16_hi v105, v4 offset:5552                     ; da9c15b0 69000004
	ds_load_u16_d16 v106, v4 offset:5696                        ; da981640 6a000004
	ds_load_u16_d16_hi v106, v4 offset:5840                     ; da9c16d0 6a000004
	ds_load_u16_d16 v107, v4 offset:5984                        ; da981760 6b000004
	ds_load_u16_d16_hi v107, v4 offset:6128                     ; da9c17f0 6b000004
	ds_load_u16_d16 v108, v4 offset:6272                        ; da981880 6c000004
	ds_load_u16_d16_hi v108, v4 offset:6416                     ; da9c1910 6c000004
	ds_load_u16_d16 v109, v4 offset:6560                        ; da9819a0 6d000004
	ds_load_u16_d16_hi v109, v4 offset:6704                     ; da9c1a30 6d000004
	ds_load_u16_d16 v110, v4 offset:6848                        ; da981ac0 6e000004
	ds_load_u16_d16_hi v110, v4 offset:6992                     ; da9c1b50 6e000004
	ds_load_u16_d16 v111, v4 offset:7136                        ; da981be0 6f000004
	ds_load_u16_d16_hi v111, v4 offset:7280                     ; da9c1c70 6f000004
	ds_load_u16_d16 v152, v1 offset:5120                        ; da981400 98000001
	ds_load_u16_d16_hi v152, v1 offset:5264                     ; da9c1490 98000001
	ds_load_u16_d16 v153, v1 offset:5408                        ; da981520 99000001
	ds_load_u16_d16_hi v153, v1 offset:5552                     ; da9c15b0 99000001
	ds_load_u16_d16 v154, v1 offset:5696                        ; da981640 9a000001
	ds_load_u16_d16_hi v154, v1 offset:5840                     ; da9c16d0 9a000001
	ds_load_u16_d16 v155, v1 offset:5984                        ; da981760 9b000001
	ds_load_u16_d16_hi v155, v1 offset:6128                     ; da9c17f0 9b000001
	ds_load_u16_d16 v156, v1 offset:6272                        ; da981880 9c000001
	ds_load_u16_d16_hi v156, v1 offset:6416                     ; da9c1910 9c000001
	ds_load_u16_d16 v157, v1 offset:6560                        ; da9819a0 9d000001
	ds_load_u16_d16_hi v157, v1 offset:6704                     ; da9c1a30 9d000001
	ds_load_u16_d16 v158, v1 offset:6848                        ; da981ac0 9e000001
	ds_load_u16_d16_hi v158, v1 offset:6992                     ; da9c1b50 9e000001
	ds_load_u16_d16 v159, v1 offset:7136                        ; da981be0 9f000001
	ds_load_u16_d16_hi v159, v1 offset:7280                     ; da9c1c70 9f000001
	ds_load_b64 v[160:161], v151 offset:32                      ; d9d80020 a0000097
	ds_load_b64 v[162:163], v151 offset:40                      ; d9d80028 a2000097
	ds_load_b64 v[164:165], v151 offset:48                      ; d9d80030 a4000097
	ds_load_b64 v[166:167], v151 offset:56                      ; d9d80038 a6000097
	ds_load_b64 v[192:193], v151 offset:1312                    ; d9d80520 c0000097
	ds_load_b64 v[194:195], v151 offset:1320                    ; d9d80528 c2000097
	ds_load_b64 v[196:197], v151 offset:1328                    ; d9d80530 c4000097
	ds_load_b64 v[198:199], v151 offset:1336                    ; d9d80538 c6000097
	ds_load_u16_d16 v208, v4 offset:7424                        ; da981d00 d0000004
	ds_load_u16_d16_hi v208, v4 offset:7568                     ; da9c1d90 d0000004
	ds_load_u16_d16 v209, v4 offset:7712                        ; da981e20 d1000004
	ds_load_u16_d16_hi v209, v4 offset:7856                     ; da9c1eb0 d1000004
	ds_load_u16_d16 v210, v4 offset:8000                        ; da981f40 d2000004
	ds_load_u16_d16_hi v210, v4 offset:8144                     ; da9c1fd0 d2000004
	ds_load_u16_d16 v211, v4 offset:8288                        ; da982060 d3000004
	ds_load_u16_d16_hi v211, v4 offset:8432                     ; da9c20f0 d3000004
	ds_load_u16_d16 v212, v4 offset:8576                        ; da982180 d4000004
	ds_load_u16_d16_hi v212, v4 offset:8720                     ; da9c2210 d4000004
	ds_load_u16_d16 v213, v4 offset:8864                        ; da9822a0 d5000004
	ds_load_u16_d16_hi v213, v4 offset:9008                     ; da9c2330 d5000004
	ds_load_u16_d16 v214, v4 offset:9152                        ; da9823c0 d6000004
	ds_load_u16_d16_hi v214, v4 offset:9296                     ; da9c2450 d6000004
	ds_load_u16_d16 v215, v4 offset:9440                        ; da9824e0 d7000004
	ds_load_u16_d16_hi v215, v4 offset:9584                     ; da9c2570 d7000004
	ds_load_u16_d16 v216, v1 offset:7424                        ; da981d00 d8000001
	ds_load_u16_d16_hi v216, v1 offset:7568                     ; da9c1d90 d8000001
	ds_load_u16_d16 v217, v1 offset:7712                        ; da981e20 d9000001
	ds_load_u16_d16_hi v217, v1 offset:7856                     ; da9c1eb0 d9000001
	ds_load_u16_d16 v218, v1 offset:8000                        ; da981f40 da000001
	ds_load_u16_d16_hi v218, v1 offset:8144                     ; da9c1fd0 da000001
	ds_load_u16_d16 v219, v1 offset:8288                        ; da982060 db000001
	ds_load_u16_d16_hi v219, v1 offset:8432                     ; da9c20f0 db000001
	ds_load_u16_d16 v220, v1 offset:8576                        ; da982180 dc000001
	ds_load_u16_d16_hi v220, v1 offset:8720                     ; da9c2210 dc000001
	ds_load_u16_d16 v221, v1 offset:8864                        ; da9822a0 dd000001
	ds_load_u16_d16_hi v221, v1 offset:9008                     ; da9c2330 dd000001
	ds_load_u16_d16 v222, v1 offset:9152                        ; da9823c0 de000001
	ds_load_u16_d16_hi v222, v1 offset:9296                     ; da9c2450 de000001
	ds_load_u16_d16 v223, v1 offset:9440                        ; da9824e0 df000001
	ds_load_u16_d16_hi v223, v1 offset:9584                     ; da9c2570 df000001
	v_mov_b32_e32 v233, v16                                     ; 7fd20310
	v_dual_mov_b32 v235, v31 :: v_dual_mov_b32 v236, v33        ; ca10011f ebec0121
	v_dual_mov_b32 v237, v35 :: v_dual_mov_b32 v238, v36        ; ca100123 edee0124
	v_pack_b32_f16 v232, v68.l, v70.l                           ; d71100e8 00028d44
	v_pack_b32_f16 v234, v72.l, v73.l                           ; d71100ea 00029348
	v_add_lshl_u32 v182, v182, v180, 3                          ; d64700b6 020f69b6
	v_add_lshl_u32 v181, v181, v39, 2                           ; d64700b5 020a4fb5
	v_add_nc_u32_e32 v78, s31, v53                              ; 4a9c6a1f
	v_add_nc_u32_e32 v89, s31, v65                              ; 4ab2821f
	v_dual_mov_b32 v56, v38 :: v_dual_mov_b32 v59, v56          ; ca100126 383a0138
	v_wmma_f32_16x16x16_f16 v[248:255], v[6:13], v[232:239], v[248:255] ; cc4040f8 1fe3d106
	v_wmma_f32_16x16x16_f16 v[44:51], v[22:29], v[232:239], v[44:51] ; cc40402c 1cb3d116
	v_add_lshl_u32 v181, v181, v180, 3                          ; d64700b5 020f69b5
	v_lshrrev_b32_e32 v79, 2, v78                               ; 329e9c82
	v_and_b32_e32 v78, 3, v78                                   ; 369c9c83
	v_lshrrev_b32_e32 v91, 2, v89                               ; 32b6b282
	v_dual_mov_b32 v16, v57 :: v_dual_and_b32 v89, 3, v89       ; ca240139 1058b283
	s_clause 0x3                                                ; bf850003
	image_load v[42:43], [v133, v134, v74], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00082a85 00004a86
	image_load v[72:73], [v133, v134, v75], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00084885 00004b86
	image_load v[112:113], [v136, v137, v76], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00087088 00004c89
	image_load v[136:137], [v136, v137, v77], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00088888 00004d89
	s_movk_i32 s52, 0xa0                                        ; b03400a0
	v_mul_lo_u32 v79, v79, s18                                  ; d72c004f 0000254f
	v_mul_lo_u32 v91, v91, s18                                  ; d72c005b 0000255b
	v_add_nc_u32_e32 v31, s52, v30                              ; 4a3e3c34
	v_add_lshl_u32 v88, v79, v57, 2                             ; d6470058 020a734f
	v_dual_mov_b32 v58, v54 :: v_dual_mov_b32 v57, v40          ; ca100136 3a380128
	v_add_lshl_u32 v79, v79, v55, 2                             ; d647004f 020a6f4f
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshrrev_b32_e32 v33, 2, v31                               ; 32423e82
	v_and_b32_e32 v31, 3, v31                                   ; 363e3e83
	v_add_lshl_u32 v92, v91, v69, 2                             ; d647005c 020a8b5b
	v_add_lshl_u32 v91, v91, v67, 2                             ; d647005b 020a875b
	v_add_lshl_u32 v88, v88, v78, 3                             ; d6470058 020e9d58
	v_add_lshl_u32 v79, v79, v78, 3                             ; d647004f 020e9d4f
	v_mul_lo_u32 v33, v33, s18                                  ; d72c0021 00002521
	v_add_lshl_u32 v92, v92, v89, 3                             ; d647005c 020eb35c
	v_add_lshl_u32 v91, v91, v89, 3                             ; d647005b 020eb35b
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870123
	v_add_lshl_u32 v35, v33, v34, 2                             ; d6470023 020a4521
	v_add_lshl_u32 v33, v33, v32, 2                             ; d6470021 020a4121
	v_add_lshl_u32 v35, v35, v31, 3                             ; d6470023 020e3f23
	v_add_lshl_u32 v33, v33, v31, 3                             ; d6470021 020e3f21
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[168:169], v182, s[24:27], 0 offen         ; e0540000 8046a8b6
	buffer_load_b64 v[170:171], v181, s[24:27], 0 offen         ; e0540000 8046aab5
	buffer_load_b64 v[180:181], v88, s[24:27], 0 offen          ; e0540000 8046b458
	buffer_load_b64 v[182:183], v79, s[24:27], 0 offen          ; e0540000 8046b64f
	buffer_load_b64 v[224:225], v92, s[24:27], 0 offen          ; e0540000 8046e05c
	buffer_load_b64 v[226:227], v91, s[24:27], 0 offen          ; e0540000 8046e25b
	buffer_load_b64 v[228:229], v35, s[24:27], 0 offen          ; e0540000 8046e423
	buffer_load_b64 v[230:231], v33, s[24:27], 0 offen          ; e0540000 8046e621
	v_wmma_f32_16x16x16_f16 v[200:207], v[6:13], v[56:63], v[200:207] ; cc4040c8 1f227106
	v_wmma_f32_16x16x16_f16 v[184:191], v[22:29], v[56:63], v[184:191] ; cc4040b8 1ee27116
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[80:87], v[104:111], v[248:255] ; cc4040f8 1fe2d150
	v_wmma_f32_16x16x16_f16 v[44:51], v[96:103], v[104:111], v[44:51] ; cc40402c 1cb2d160
	v_cndmask_b32_e64 v8, 0, v114, s15                          ; d5010008 003ee480
	v_cndmask_b32_e64 v9, 0, v115, s15                          ; d5010009 003ee680
	v_cndmask_b32_e64 v10, 0, v116, s15                         ; d501000a 003ee880
	v_cndmask_b32_e64 v11, 0, v117, s15                         ; d501000b 003eea80
	ds_store_b128 v2, v[8:11] offset:2560                       ; db7c0a00 00000802
	v_cndmask_b32_e64 v8, 0, v118, s23                          ; d5010008 005eec80
	v_cndmask_b32_e64 v9, 0, v119, s23                          ; d5010009 005eee80
	v_cndmask_b32_e64 v10, 0, v94, s23                          ; d501000a 005ebc80
	v_cndmask_b32_e64 v11, 0, v95, s23                          ; d501000b 005ebe80
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[200:207], v[80:87], v[152:159], v[200:207] ; cc4040c8 1f233150
	v_wmma_f32_16x16x16_f16 v[184:191], v[96:103], v[152:159], v[184:191] ; cc4040b8 1ee33160
	ds_store_b128 v17, v[8:11] offset:2560                      ; db7c0a00 00000811
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	ds_store_b128 v71, v[172:175] offset:9728                   ; db7c2600 0000ac47
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v15, v[120:123] offset:9728                   ; db7c2600 0000780f
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v52, v[176:179] offset:9728                   ; db7c2600 0000b034
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v64, v[124:127] offset:9728                   ; db7c2600 00007c40
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[56:57], v151 offset:2560                      ; d9d80a00 38000097
	ds_load_b64 v[58:59], v151 offset:2568                      ; d9d80a08 3a000097
	ds_load_b64 v[60:61], v151 offset:2576                      ; d9d80a10 3c000097
	ds_load_b64 v[62:63], v151 offset:2584                      ; d9d80a18 3e000097
	ds_load_b64 v[80:81], v151 offset:3840                      ; d9d80f00 50000097
	ds_load_b64 v[82:83], v151 offset:3848                      ; d9d80f08 52000097
	ds_load_b64 v[84:85], v151 offset:3856                      ; d9d80f10 54000097
	ds_load_b64 v[86:87], v151 offset:3864                      ; d9d80f18 56000097
	ds_load_u16_d16 v96, v4 offset:9728                         ; da982600 60000004
	ds_load_u16_d16_hi v96, v4 offset:9872                      ; da9c2690 60000004
	ds_load_u16_d16 v97, v4 offset:10016                        ; da982720 61000004
	ds_load_u16_d16_hi v97, v4 offset:10160                     ; da9c27b0 61000004
	ds_load_u16_d16 v98, v4 offset:10304                        ; da982840 62000004
	ds_load_u16_d16_hi v98, v4 offset:10448                     ; da9c28d0 62000004
	ds_load_u16_d16 v99, v4 offset:10592                        ; da982960 63000004
	ds_load_u16_d16_hi v99, v4 offset:10736                     ; da9c29f0 63000004
	ds_load_u16_d16 v100, v4 offset:10880                       ; da982a80 64000004
	ds_load_u16_d16_hi v100, v4 offset:11024                    ; da9c2b10 64000004
	ds_load_u16_d16 v101, v4 offset:11168                       ; da982ba0 65000004
	ds_load_u16_d16_hi v101, v4 offset:11312                    ; da9c2c30 65000004
	ds_load_u16_d16 v102, v4 offset:11456                       ; da982cc0 66000004
	ds_load_u16_d16_hi v102, v4 offset:11600                    ; da9c2d50 66000004
	ds_load_u16_d16 v103, v4 offset:11744                       ; da982de0 67000004
	ds_load_u16_d16_hi v103, v4 offset:11888                    ; da9c2e70 67000004
	ds_load_u16_d16 v104, v1 offset:9728                        ; da982600 68000001
	ds_load_u16_d16_hi v104, v1 offset:9872                     ; da9c2690 68000001
	ds_load_u16_d16 v105, v1 offset:10016                       ; da982720 69000001
	ds_load_u16_d16_hi v105, v1 offset:10160                    ; da9c27b0 69000001
	ds_load_u16_d16 v106, v1 offset:10304                       ; da982840 6a000001
	ds_load_u16_d16_hi v106, v1 offset:10448                    ; da9c28d0 6a000001
	ds_load_u16_d16 v107, v1 offset:10592                       ; da982960 6b000001
	ds_load_u16_d16_hi v107, v1 offset:10736                    ; da9c29f0 6b000001
	ds_load_u16_d16 v108, v1 offset:10880                       ; da982a80 6c000001
	ds_load_u16_d16_hi v108, v1 offset:11024                    ; da9c2b10 6c000001
	ds_load_u16_d16 v109, v1 offset:11168                       ; da982ba0 6d000001
	ds_load_u16_d16_hi v109, v1 offset:11312                    ; da9c2c30 6d000001
	ds_load_u16_d16 v110, v1 offset:11456                       ; da982cc0 6e000001
	ds_load_u16_d16_hi v110, v1 offset:11600                    ; da9c2d50 6e000001
	ds_load_u16_d16 v111, v1 offset:11744                       ; da982de0 6f000001
	ds_load_u16_d16_hi v111, v1 offset:11888                    ; da9c2e70 6f000001
	ds_load_b64 v[120:121], v151 offset:2592                    ; d9d80a20 78000097
	ds_load_b64 v[122:123], v151 offset:2600                    ; d9d80a28 7a000097
	ds_load_b64 v[124:125], v151 offset:2608                    ; d9d80a30 7c000097
	ds_load_b64 v[126:127], v151 offset:2616                    ; d9d80a38 7e000097
	ds_load_b64 v[152:153], v151 offset:3872                    ; d9d80f20 98000097
	ds_load_b64 v[154:155], v151 offset:3880                    ; d9d80f28 9a000097
	ds_load_b64 v[156:157], v151 offset:3888                    ; d9d80f30 9c000097
	ds_load_b64 v[158:159], v151 offset:3896                    ; d9d80f38 9e000097
	ds_load_u16_d16 v232, v4 offset:12032                       ; da982f00 e8000004
	ds_load_u16_d16_hi v232, v4 offset:12176                    ; da9c2f90 e8000004
	ds_load_u16_d16 v233, v4 offset:12320                       ; da983020 e9000004
	ds_load_u16_d16_hi v233, v4 offset:12464                    ; da9c30b0 e9000004
	ds_load_u16_d16 v234, v4 offset:12608                       ; da983140 ea000004
	ds_load_u16_d16_hi v234, v4 offset:12752                    ; da9c31d0 ea000004
	ds_load_u16_d16 v235, v4 offset:12896                       ; da983260 eb000004
	ds_load_u16_d16_hi v235, v4 offset:13040                    ; da9c32f0 eb000004
	ds_load_u16_d16 v236, v4 offset:13184                       ; da983380 ec000004
	ds_load_u16_d16_hi v236, v4 offset:13328                    ; da9c3410 ec000004
	ds_load_u16_d16 v237, v4 offset:13472                       ; da9834a0 ed000004
	ds_load_u16_d16_hi v237, v4 offset:13616                    ; da9c3530 ed000004
	ds_load_u16_d16 v238, v4 offset:13760                       ; da9835c0 ee000004
	ds_load_u16_d16_hi v238, v4 offset:13904                    ; da9c3650 ee000004
	ds_load_u16_d16 v239, v4 offset:14048                       ; da9836e0 ef000004
	ds_load_u16_d16_hi v239, v4 offset:14192                    ; da9c3770 ef000004
	ds_load_u16_d16 v240, v1 offset:12032                       ; da982f00 f0000001
	ds_load_u16_d16_hi v240, v1 offset:12176                    ; da9c2f90 f0000001
	ds_load_u16_d16 v241, v1 offset:12320                       ; da983020 f1000001
	ds_load_u16_d16_hi v241, v1 offset:12464                    ; da9c30b0 f1000001
	ds_load_u16_d16 v242, v1 offset:12608                       ; da983140 f2000001
	ds_load_u16_d16_hi v242, v1 offset:12752                    ; da9c31d0 f2000001
	ds_load_u16_d16 v243, v1 offset:12896                       ; da983260 f3000001
	ds_load_u16_d16_hi v243, v1 offset:13040                    ; da9c32f0 f3000001
	ds_load_u16_d16 v244, v1 offset:13184                       ; da983380 f4000001
	ds_load_u16_d16_hi v244, v1 offset:13328                    ; da9c3410 f4000001
	ds_load_u16_d16 v245, v1 offset:13472                       ; da9834a0 f5000001
	ds_load_u16_d16_hi v245, v1 offset:13616                    ; da9c3530 f5000001
	ds_load_u16_d16 v246, v1 offset:13760                       ; da9835c0 f6000001
	ds_load_u16_d16_hi v246, v1 offset:13904                    ; da9c3650 f6000001
	ds_load_u16_d16 v247, v1 offset:14048                       ; da9836e0 f7000001
	ds_load_u16_d16_hi v247, v1 offset:14192                    ; da9c3770 f7000001
	v_add_nc_u32_e32 v36, s52, v37                              ; 4a484a34
	v_add_nc_u32_e32 v89, s40, v30                              ; 4ab23c28
	v_add_nc_u32_e32 v54, s52, v53                              ; 4a6c6a34
	v_add_nc_u32_e32 v115, s40, v53                             ; 4ae66a28
	v_add_nc_u32_e32 v78, s52, v65                              ; 4a9c8234
	v_add_nc_u32_e32 v94, s40, v37                              ; 4abc4a28
	v_lshrrev_b32_e32 v38, 2, v36                               ; 324c4882
	v_and_b32_e32 v36, 3, v36                                   ; 36484883
	v_lshrrev_b32_e32 v91, 2, v89                               ; 32b6b282
	v_and_b32_e32 v89, 3, v89                                   ; 36b2b283
	v_add_nc_u32_e32 v118, s40, v65                             ; 4aec8228
	v_lshrrev_b32_e32 v68, 2, v54                               ; 32886c82
	v_and_b32_e32 v54, 3, v54                                   ; 366c6c83
	v_lshrrev_b32_e32 v116, 2, v115                             ; 32e8e682
	v_and_b32_e32 v115, 3, v115                                 ; 36e6e683
	v_lshrrev_b32_e32 v79, 2, v78                               ; 329e9c82
	v_and_b32_e32 v78, 3, v78                                   ; 369c9c83
	v_lshrrev_b32_e32 v95, 2, v94                               ; 32bebc82
	v_and_b32_e32 v94, 3, v94                                   ; 36bcbc83
	v_mul_lo_u32 v38, v38, s18                                  ; d72c0026 00002526
	v_wmma_f32_16x16x16_f16 v[248:255], v[160:167], v[208:215], v[248:255] ; cc4040f8 1fe3a1a0
	v_lshrrev_b32_e32 v119, 2, v118                             ; 32eeec82
	v_and_b32_e32 v118, 3, v118                                 ; 36ecec83
	v_mul_lo_u32 v68, v68, s18                                  ; d72c0044 00002544
	v_wmma_f32_16x16x16_f16 v[44:51], v[192:199], v[208:215], v[44:51] ; cc40402c 1cb3a1c0
	v_mul_lo_u32 v79, v79, s18                                  ; d72c004f 0000254f
	v_add_lshl_u32 v40, v38, v41, 2                             ; d6470028 020a5326
	v_add_lshl_u32 v38, v38, v39, 2                             ; d6470026 020a4f26
	s_and_b32 s43, s43, s41                                     ; 8b2b292b
	v_add_lshl_u32 v70, v68, v16, 2                             ; d6470046 020a2144
	v_add_lshl_u32 v68, v68, v55, 2                             ; d6470044 020a6f44
	s_and_b32 s45, s45, s8                                      ; 8b2d082d
	v_mul_lo_u32 v91, v91, s18                                  ; d72c005b 0000255b
	v_cndmask_b32_e64 v11, 0, v90, s43                          ; d501000b 00aeb480
	v_cndmask_b32_e64 v12, 0, v132, s43                         ; d501000c 00af0880
	v_add_lshl_u32 v40, v40, v36, 3                             ; d6470028 020e4928
	v_add_lshl_u32 v38, v38, v36, 3                             ; d6470026 020e4926
	v_add_lshl_u32 v88, v79, v69, 2                             ; d6470058 020a8b4f
	v_add_lshl_u32 v79, v79, v67, 2                             ; d647004f 020a874f
	v_cndmask_b32_e64 v26, 0, v135, s45                         ; d501001a 00b70e80
	v_cndmask_b32_e64 v25, 0, v93, s45                          ; d5010019 00b6ba80
	v_add_lshl_u32 v70, v70, v54, 3                             ; d6470046 020e6d46
	v_add_lshl_u32 v68, v68, v54, 3                             ; d6470044 020e6d44
	v_wmma_f32_16x16x16_f16 v[200:207], v[160:167], v[216:223], v[200:207] ; cc4040c8 1f23b1a0
	v_mul_lo_u32 v95, v95, s18                                  ; d72c005f 0000255f
	v_mul_lo_u32 v116, v116, s18                                ; d72c0074 00002574
	v_add_lshl_u32 v92, v91, v34, 2                             ; d647005c 020a455b
	v_add_lshl_u32 v91, v91, v32, 2                             ; d647005b 020a415b
	v_add_lshl_u32 v88, v88, v78, 3                             ; d6470058 020e9d58
	v_add_lshl_u32 v79, v79, v78, 3                             ; d647004f 020e9d4f
	v_wmma_f32_16x16x16_f16 v[184:191], v[192:199], v[216:223], v[184:191] ; cc4040b8 1ee3b1c0
	v_mul_lo_u32 v119, v119, s18                                ; d72c0077 00002577
	v_add_lshl_u32 v114, v95, v41, 2                            ; d6470072 020a535f
	v_add_lshl_u32 v95, v95, v39, 2                             ; d647005f 020a4f5f
	v_add_lshl_u32 v92, v92, v89, 3                             ; d647005c 020eb35c
	v_add_lshl_u32 v91, v91, v89, 3                             ; d647005b 020eb35b
	v_add_lshl_u32 v117, v116, v16, 2                           ; d6470075 020a2174
	v_add_lshl_u32 v116, v116, v55, 2                           ; d6470074 020a6f74
	v_add_lshl_u32 v114, v114, v94, 3                           ; d6470072 020ebd72
	s_clause 0x7                                                ; bf850007
	image_load v[6:7], [v11, v12, v66], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008060b 0000420c
	image_load v[8:9], [v11, v12, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008080b 00000e0c
	image_load v[22:23], [v25, v26, v20], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081619 0000141a
	image_load v[28:29], [v25, v26, v21], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081c19 0000151a
	image_load v[134:135], [v11, v12, v74], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008860b 00004a0c
	image_load v[10:11], [v11, v12, v75], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080a0b 00004b0c
	image_load v[12:13], [v25, v26, v76], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080c19 00004c1a
	image_load v[24:25], [v25, v26, v77], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081819 00004d1a
	v_add_lshl_u32 v95, v95, v94, 3                             ; d647005f 020ebd5f
	s_movk_i32 s53, 0xe0                                        ; b03500e0
	v_add_lshl_u32 v132, v119, v69, 2                           ; d6470084 020a8b77
	v_add_lshl_u32 v119, v119, v67, 2                           ; d6470077 020a8777
	v_add_lshl_u32 v117, v117, v115, 3                          ; d6470075 020ee775
	v_add_lshl_u32 v116, v116, v115, 3                          ; d6470074 020ee774
	v_add_nc_u32_e32 v133, s53, v30                             ; 4b0a3c35
	v_add_lshl_u32 v132, v132, v118, 3                          ; d6470084 020eed84
	v_add_lshl_u32 v119, v119, v118, 3                          ; d6470077 020eed77
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870123
	v_lshrrev_b32_e32 v146, 2, v133                             ; 33250a82
	v_and_b32_e32 v133, 3, v133                                 ; 370b0a83
	v_mul_lo_u32 v146, v146, s18                                ; d72c0092 00002592
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v147, v146, v34, 2                           ; d6470093 020a4592
	v_add_lshl_u32 v146, v146, v32, 2                           ; d6470092 020a4192
	v_add_lshl_u32 v147, v147, v133, 3                          ; d6470093 020f0b93
	v_add_lshl_u32 v146, v146, v133, 3                          ; d6470092 020f0b92
	s_clause 0xf                                                ; bf85000f
	buffer_load_b64 v[160:161], v40, s[24:27], 0 offen          ; e0540000 8046a028
	buffer_load_b64 v[162:163], v38, s[24:27], 0 offen          ; e0540000 8046a226
	buffer_load_b64 v[164:165], v70, s[24:27], 0 offen          ; e0540000 8046a446
	buffer_load_b64 v[166:167], v68, s[24:27], 0 offen          ; e0540000 8046a644
	buffer_load_b64 v[172:173], v88, s[24:27], 0 offen          ; e0540000 8046ac58
	buffer_load_b64 v[174:175], v79, s[24:27], 0 offen          ; e0540000 8046ae4f
	buffer_load_b64 v[176:177], v92, s[24:27], 0 offen          ; e0540000 8046b05c
	buffer_load_b64 v[178:179], v91, s[24:27], 0 offen          ; e0540000 8046b25b
	buffer_load_b64 v[192:193], v114, s[24:27], 0 offen         ; e0540000 8046c072
	buffer_load_b64 v[194:195], v95, s[24:27], 0 offen          ; e0540000 8046c25f
	buffer_load_b64 v[196:197], v117, s[24:27], 0 offen         ; e0540000 8046c475
	buffer_load_b64 v[198:199], v116, s[24:27], 0 offen         ; e0540000 8046c674
	buffer_load_b64 v[208:209], v132, s[24:27], 0 offen         ; e0540000 8046d084
	buffer_load_b64 v[210:211], v119, s[24:27], 0 offen         ; e0540000 8046d277
	buffer_load_b64 v[116:117], v147, s[24:27], 0 offen         ; e0540000 80467493
	buffer_load_b64 v[118:119], v146, s[24:27], 0 offen         ; e0540000 80467692
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[56:63], v[96:103], v[248:255] ; cc4040f8 1fe2c138
	v_wmma_f32_16x16x16_f16 v[44:51], v[80:87], v[96:103], v[44:51] ; cc40402c 1cb2c150
	v_cndmask_b32_e64 v96, 0, v138, s44                         ; d5010060 00b31480
	v_cndmask_b32_e64 v97, 0, v139, s44                         ; d5010061 00b31680
	v_cndmask_b32_e64 v98, 0, v140, s44                         ; d5010062 00b31880
	v_cndmask_b32_e64 v99, 0, v141, s44                         ; d5010063 00b31a80
	ds_store_b128 v2, v[96:99]                                  ; db7c0000 00006002
	v_cndmask_b32_e64 v96, 0, v142, s46                         ; d5010060 00bb1c80
	v_cndmask_b32_e64 v97, 0, v143, s46                         ; d5010061 00bb1e80
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[200:207], v[56:63], v[104:111], v[200:207] ; cc4040c8 1f22d138
	v_wmma_f32_16x16x16_f16 v[184:191], v[80:87], v[104:111], v[184:191] ; cc4040b8 1ee2d150
	v_cndmask_b32_e64 v98, 0, v144, s46                         ; d5010062 00bb2080
	v_cndmask_b32_e64 v99, 0, v145, s46                         ; d5010063 00bb2280
	s_waitcnt lgkmcnt(17)                                       ; bf89fd17
	v_wmma_f32_16x16x16_f16 v[248:255], v[120:127], v[232:239], v[248:255] ; cc4040f8 1fe3d178
	v_wmma_f32_16x16x16_f16 v[44:51], v[152:159], v[232:239], v[44:51] ; cc40402c 1cb3d198
	s_waitcnt lgkmcnt(1)                                        ; bf89fc17
	v_wmma_f32_16x16x16_f16 v[200:207], v[120:127], v[240:247], v[200:207] ; cc4040c8 1f23e178
	v_wmma_f32_16x16x16_f16 v[184:191], v[152:159], v[240:247], v[184:191] ; cc4040b8 1ee3e198
	ds_store_b128 v17, v[96:99]                                 ; db7c0000 00006011
	s_waitcnt vmcnt(36)                                         ; bf8993f7
	ds_store_b128 v71, v[128:131] offset:5120                   ; db7c1400 00008047
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v15, v[168:171] offset:5120                   ; db7c1400 0000a80f
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v52, v[180:183] offset:5120                   ; db7c1400 0000b434
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v64, v[224:227] offset:5120                   ; db7c1400 0000e040
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[56:57], v151                                  ; d9d80000 38000097
	ds_load_b64 v[58:59], v151 offset:8                         ; d9d80008 3a000097
	ds_load_b64 v[60:61], v151 offset:16                        ; d9d80010 3c000097
	ds_load_b64 v[62:63], v151 offset:24                        ; d9d80018 3e000097
	ds_load_b64 v[80:81], v151 offset:1280                      ; d9d80500 50000097
	ds_load_b64 v[82:83], v151 offset:1288                      ; d9d80508 52000097
	ds_load_b64 v[84:85], v151 offset:1296                      ; d9d80510 54000097
	ds_load_b64 v[86:87], v151 offset:1304                      ; d9d80518 56000097
	ds_load_u16_d16 v96, v4 offset:5120                         ; da981400 60000004
	ds_load_u16_d16_hi v96, v4 offset:5264                      ; da9c1490 60000004
	ds_load_u16_d16 v97, v4 offset:5408                         ; da981520 61000004
	ds_load_u16_d16_hi v97, v4 offset:5552                      ; da9c15b0 61000004
	ds_load_u16_d16 v98, v4 offset:5696                         ; da981640 62000004
	ds_load_u16_d16_hi v98, v4 offset:5840                      ; da9c16d0 62000004
	ds_load_u16_d16 v99, v4 offset:5984                         ; da981760 63000004
	ds_load_u16_d16_hi v99, v4 offset:6128                      ; da9c17f0 63000004
	ds_load_u16_d16 v100, v4 offset:6272                        ; da981880 64000004
	ds_load_u16_d16_hi v100, v4 offset:6416                     ; da9c1910 64000004
	ds_load_u16_d16 v101, v4 offset:6560                        ; da9819a0 65000004
	ds_load_u16_d16_hi v101, v4 offset:6704                     ; da9c1a30 65000004
	ds_load_u16_d16 v102, v4 offset:6848                        ; da981ac0 66000004
	ds_load_u16_d16_hi v102, v4 offset:6992                     ; da9c1b50 66000004
	ds_load_u16_d16 v103, v4 offset:7136                        ; da981be0 67000004
	ds_load_u16_d16_hi v103, v4 offset:7280                     ; da9c1c70 67000004
	v_add_nc_u32_e32 v148, s53, v37                             ; 4b284a35
	v_add_nc_u32_e32 v154, s53, v53                             ; 4b346a35
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870242
	v_lshrrev_b32_e32 v152, 2, v148                             ; 33312882
	v_and_b32_e32 v148, 3, v148                                 ; 37292883
	v_lshrrev_b32_e32 v155, 2, v154                             ; 33373482
	v_and_b32_e32 v154, 3, v154                                 ; 37353483
	v_mul_lo_u32 v152, v152, s18                                ; d72c0098 00002598
	v_mul_lo_u32 v155, v155, s18                                ; d72c009b 0000259b
	v_add_lshl_u32 v153, v152, v41, 2                           ; d6470099 020a5398
	v_add_lshl_u32 v152, v152, v39, 2                           ; d6470098 020a4f98
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_add_lshl_u32 v156, v155, v16, 2                           ; d647009c 020a219b
	v_add_nc_u32_e32 v157, s53, v65                             ; 4b3a8235
	v_add_lshl_u32 v155, v155, v55, 2                           ; d647009b 020a6f9b
	v_add_lshl_u32 v153, v153, v148, 3                          ; d6470099 020f2999
	v_add_lshl_u32 v152, v152, v148, 3                          ; d6470098 020f2998
	v_add_lshl_u32 v156, v156, v154, 3                          ; d647009c 020f359c
	v_lshrrev_b32_e32 v158, 2, v157                             ; 333d3a82
	v_and_b32_e32 v157, 3, v157                                 ; 373b3a83
	v_add_lshl_u32 v155, v155, v154, 3                          ; d647009b 020f359b
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_mul_lo_u32 v158, v158, s18                                ; d72c009e 0000259e
	v_add_lshl_u32 v159, v158, v69, 2                           ; d647009f 020a8b9e
	v_add_lshl_u32 v158, v158, v67, 2                           ; d647009e 020a879e
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v159, v159, v157, 3                          ; d647009f 020f3b9f
	v_add_lshl_u32 v158, v158, v157, 3                          ; d647009e 020f3b9e
	s_clause 0x5                                                ; bf850005
	buffer_load_b64 v[104:105], v153, s[24:27], 0 offen         ; e0540000 80466899
	buffer_load_b64 v[106:107], v152, s[24:27], 0 offen         ; e0540000 80466a98
	buffer_load_b64 v[108:109], v156, s[24:27], 0 offen         ; e0540000 80466c9c
	buffer_load_b64 v[110:111], v155, s[24:27], 0 offen         ; e0540000 80466e9b
	buffer_load_b64 v[120:121], v159, s[24:27], 0 offen         ; e0540000 8046789f
	buffer_load_b64 v[122:123], v158, s[24:27], 0 offen         ; e0540000 80467a9e
	ds_load_u16_d16 v152, v1 offset:5120                        ; da981400 98000001
	ds_load_u16_d16_hi v152, v1 offset:5264                     ; da9c1490 98000001
	ds_load_u16_d16 v153, v1 offset:5408                        ; da981520 99000001
	ds_load_u16_d16_hi v153, v1 offset:5552                     ; da9c15b0 99000001
	ds_load_u16_d16 v154, v1 offset:5696                        ; da981640 9a000001
	ds_load_u16_d16_hi v154, v1 offset:5840                     ; da9c16d0 9a000001
	ds_load_u16_d16 v155, v1 offset:5984                        ; da981760 9b000001
	ds_load_u16_d16_hi v155, v1 offset:6128                     ; da9c17f0 9b000001
	ds_load_u16_d16 v156, v1 offset:6272                        ; da981880 9c000001
	ds_load_u16_d16_hi v156, v1 offset:6416                     ; da9c1910 9c000001
	ds_load_u16_d16 v157, v1 offset:6560                        ; da9819a0 9d000001
	ds_load_u16_d16_hi v157, v1 offset:6704                     ; da9c1a30 9d000001
	ds_load_u16_d16 v158, v1 offset:6848                        ; da981ac0 9e000001
	ds_load_u16_d16_hi v158, v1 offset:6992                     ; da9c1b50 9e000001
	ds_load_u16_d16 v159, v1 offset:7136                        ; da981be0 9f000001
	ds_load_u16_d16_hi v159, v1 offset:7280                     ; da9c1c70 9f000001
	ds_load_b64 v[216:217], v151 offset:32                      ; d9d80020 d8000097
	ds_load_b64 v[218:219], v151 offset:40                      ; d9d80028 da000097
	ds_load_b64 v[220:221], v151 offset:48                      ; d9d80030 dc000097
	ds_load_b64 v[222:223], v151 offset:56                      ; d9d80038 de000097
	ds_load_b64 v[232:233], v151 offset:1312                    ; d9d80520 e8000097
	ds_load_b64 v[234:235], v151 offset:1320                    ; d9d80528 ea000097
	ds_load_b64 v[236:237], v151 offset:1328                    ; d9d80530 ec000097
	ds_load_b64 v[238:239], v151 offset:1336                    ; d9d80538 ee000097
	ds_load_u16_d16 v240, v4 offset:7424                        ; da981d00 f0000004
	ds_load_u16_d16_hi v240, v4 offset:7568                     ; da9c1d90 f0000004
	ds_load_u16_d16 v241, v4 offset:7712                        ; da981e20 f1000004
	ds_load_u16_d16_hi v241, v4 offset:7856                     ; da9c1eb0 f1000004
	ds_load_u16_d16 v242, v4 offset:8000                        ; da981f40 f2000004
	ds_load_u16_d16_hi v242, v4 offset:8144                     ; da9c1fd0 f2000004
	ds_load_u16_d16 v243, v4 offset:8288                        ; da982060 f3000004
	ds_load_u16_d16_hi v243, v4 offset:8432                     ; da9c20f0 f3000004
	ds_load_u16_d16 v244, v4 offset:8576                        ; da982180 f4000004
	ds_load_u16_d16_hi v244, v4 offset:8720                     ; da9c2210 f4000004
	ds_load_u16_d16 v245, v4 offset:8864                        ; da9822a0 f5000004
	ds_load_u16_d16_hi v245, v4 offset:9008                     ; da9c2330 f5000004
	ds_load_u16_d16 v246, v4 offset:9152                        ; da9823c0 f6000004
	ds_load_u16_d16_hi v246, v4 offset:9296                     ; da9c2450 f6000004
	ds_load_u16_d16 v247, v4 offset:9440                        ; da9824e0 f7000004
	ds_load_u16_d16_hi v247, v4 offset:9584                     ; da9c2570 f7000004
	ds_load_u16_d16 v124, v1 offset:7424                        ; da981d00 7c000001
	ds_load_u16_d16_hi v124, v1 offset:7568                     ; da9c1d90 7c000001
	ds_load_u16_d16 v125, v1 offset:7712                        ; da981e20 7d000001
	ds_load_u16_d16_hi v125, v1 offset:7856                     ; da9c1eb0 7d000001
	ds_load_u16_d16 v126, v1 offset:8000                        ; da981f40 7e000001
	ds_load_u16_d16_hi v126, v1 offset:8144                     ; da9c1fd0 7e000001
	ds_load_u16_d16 v127, v1 offset:8288                        ; da982060 7f000001
	ds_load_u16_d16_hi v127, v1 offset:8432                     ; da9c20f0 7f000001
	ds_load_u16_d16 v128, v1 offset:8576                        ; da982180 80000001
	ds_load_u16_d16_hi v128, v1 offset:8720                     ; da9c2210 80000001
	ds_load_u16_d16 v129, v1 offset:8864                        ; da9822a0 81000001
	ds_load_u16_d16_hi v129, v1 offset:9008                     ; da9c2330 81000001
	ds_load_u16_d16 v130, v1 offset:9152                        ; da9823c0 82000001
	ds_load_u16_d16_hi v130, v1 offset:9296                     ; da9c2450 82000001
	ds_load_u16_d16 v131, v1 offset:9440                        ; da9824e0 83000001
	ds_load_u16_d16_hi v131, v1 offset:9584                     ; da9c2570 83000001
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[56:63], v[96:103], v[248:255] ; cc4040f8 1fe2c138
	v_wmma_f32_16x16x16_f16 v[44:51], v[80:87], v[96:103], v[44:51] ; cc40402c 1cb2c150
	v_cndmask_b32_e64 v96, 0, v42, s44                          ; d5010060 00b25480
	v_cndmask_b32_e64 v97, 0, v43, s44                          ; d5010061 00b25680
	v_cndmask_b32_e64 v98, 0, v72, s44                          ; d5010062 00b29080
	v_cndmask_b32_e64 v99, 0, v73, s44                          ; d5010063 00b29280
	ds_store_b128 v2, v[96:99] offset:2560                      ; db7c0a00 00006002
	v_cndmask_b32_e64 v96, 0, v112, s46                         ; d5010060 00bae080
	v_cndmask_b32_e64 v97, 0, v113, s46                         ; d5010061 00bae280
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[200:207], v[56:63], v[152:159], v[200:207] ; cc4040c8 1f233138
	v_wmma_f32_16x16x16_f16 v[184:191], v[80:87], v[152:159], v[184:191] ; cc4040b8 1ee33150
	v_cndmask_b32_e64 v98, 0, v136, s46                         ; d5010062 00bb1080
	v_cndmask_b32_e64 v99, 0, v137, s46                         ; d5010063 00bb1280
	s_waitcnt lgkmcnt(17)                                       ; bf89fd17
	v_wmma_f32_16x16x16_f16 v[248:255], v[216:223], v[240:247], v[248:255] ; cc4040f8 1fe3e1d8
	v_wmma_f32_16x16x16_f16 v[44:51], v[232:239], v[240:247], v[44:51] ; cc40402c 1cb3e1e8
	s_waitcnt lgkmcnt(1)                                        ; bf89fc17
	v_wmma_f32_16x16x16_f16 v[200:207], v[216:223], v[124:131], v[200:207] ; cc4040c8 1f22f9d8
	v_wmma_f32_16x16x16_f16 v[184:191], v[232:239], v[124:131], v[184:191] ; cc4040b8 1ee2f9e8
	ds_store_b128 v17, v[96:99] offset:2560                     ; db7c0a00 00006011
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v71, v[228:231] offset:9728                   ; db7c2600 0000e447
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	ds_store_b128 v15, v[160:163] offset:9728                   ; db7c2600 0000a00f
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v52, v[164:167] offset:9728                   ; db7c2600 0000a434
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v64, v[172:175] offset:9728                   ; db7c2600 0000ac40
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[56:57], v151 offset:2560                      ; d9d80a00 38000097
	ds_load_b64 v[58:59], v151 offset:2568                      ; d9d80a08 3a000097
	ds_load_b64 v[60:61], v151 offset:2576                      ; d9d80a10 3c000097
	ds_load_b64 v[62:63], v151 offset:2584                      ; d9d80a18 3e000097
	ds_load_b64 v[80:81], v151 offset:3840                      ; d9d80f00 50000097
	ds_load_b64 v[82:83], v151 offset:3848                      ; d9d80f08 52000097
	ds_load_b64 v[84:85], v151 offset:3856                      ; d9d80f10 54000097
	ds_load_b64 v[86:87], v151 offset:3864                      ; d9d80f18 56000097
	ds_load_u16_d16 v96, v4 offset:9728                         ; da982600 60000004
	ds_load_u16_d16_hi v96, v4 offset:9872                      ; da9c2690 60000004
	ds_load_u16_d16 v97, v4 offset:10016                        ; da982720 61000004
	ds_load_u16_d16_hi v97, v4 offset:10160                     ; da9c27b0 61000004
	ds_load_u16_d16 v98, v4 offset:10304                        ; da982840 62000004
	ds_load_u16_d16_hi v98, v4 offset:10448                     ; da9c28d0 62000004
	ds_load_u16_d16 v99, v4 offset:10592                        ; da982960 63000004
	ds_load_u16_d16_hi v99, v4 offset:10736                     ; da9c29f0 63000004
	ds_load_u16_d16 v100, v4 offset:10880                       ; da982a80 64000004
	ds_load_u16_d16_hi v100, v4 offset:11024                    ; da9c2b10 64000004
	ds_load_u16_d16 v101, v4 offset:11168                       ; da982ba0 65000004
	ds_load_u16_d16_hi v101, v4 offset:11312                    ; da9c2c30 65000004
	v_add_nc_u32_e32 v5, 4, v5                                  ; 4a0a0a84
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a1
	v_cmp_gt_u32_e64 s54, s9, v5                                ; d44c0036 00020a09
	s_and_b32 vcc_lo, s54, vcc_lo                               ; 8b6a6a36
	v_dual_cndmask_b32 v3, 0, v3 :: v_dual_cndmask_b32 v160, 0, v5 ; ca520680 03a00a80
	image_load v[26:27], [v3, v160, v66], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081a03 000042a0
	ds_load_u16_d16 v102, v4 offset:11456                       ; da982cc0 66000004
	image_load v[42:43], [v3, v160, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00082a03 00000ea0
	ds_load_u16_d16_hi v102, v4 offset:11600                    ; da9c2d50 66000004
	v_add_nc_u32_e32 v19, 4, v19                                ; 4a262684
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a1
	v_cmp_gt_u32_e64 s9, s9, v19                                ; d44c0009 00022609
	s_and_b32 s22, s9, s22                                      ; 8b161609
	v_cndmask_b32_e64 v18, 0, v18, s22                          ; d5010012 005a2480
	v_cndmask_b32_e64 v161, 0, v19, s22                         ; d50100a1 005a2680
	image_load v[72:73], [v18, v161, v20], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00084812 000014a1
	ds_load_u16_d16 v103, v4 offset:11744                       ; da982de0 67000004
	image_load v[78:79], [v18, v161, v21], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00084e12 000015a1
	ds_load_u16_d16_hi v103, v4 offset:11888                    ; da9c2e70 67000004
	s_movk_i32 s55, 0x100                                       ; b0370100
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	v_add_nc_u32_e32 v162, s55, v30                             ; 4b443c37
	v_lshrrev_b32_e32 v163, 2, v162                             ; 33474482
	v_and_b32_e32 v162, 3, v162                                 ; 37454483
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v163, v163, s18                                ; d72c00a3 000025a3
	v_add_lshl_u32 v164, v163, v34, 2                           ; d64700a4 020a45a3
	v_add_lshl_u32 v163, v163, v32, 2                           ; d64700a3 020a41a3
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v164, v164, v162, 3                          ; d64700a4 020f45a4
	v_add_lshl_u32 v163, v163, v162, 3                          ; d64700a3 020f45a3
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[112:113], v164, s[24:27], 0 offen         ; e0540000 804670a4
	buffer_load_b64 v[114:115], v163, s[24:27], 0 offen         ; e0540000 804672a3
	ds_load_u16_d16 v136, v1 offset:9728                        ; da982600 88000001
	ds_load_u16_d16_hi v136, v1 offset:9872                     ; da9c2690 88000001
	ds_load_u16_d16 v137, v1 offset:10016                       ; da982720 89000001
	ds_load_u16_d16_hi v137, v1 offset:10160                    ; da9c27b0 89000001
	ds_load_u16_d16 v138, v1 offset:10304                       ; da982840 8a000001
	ds_load_u16_d16_hi v138, v1 offset:10448                    ; da9c28d0 8a000001
	ds_load_u16_d16 v139, v1 offset:10592                       ; da982960 8b000001
	ds_load_u16_d16_hi v139, v1 offset:10736                    ; da9c29f0 8b000001
	ds_load_u16_d16 v140, v1 offset:10880                       ; da982a80 8c000001
	ds_load_u16_d16_hi v140, v1 offset:11024                    ; da9c2b10 8c000001
	ds_load_u16_d16 v141, v1 offset:11168                       ; da982ba0 8d000001
	ds_load_u16_d16_hi v141, v1 offset:11312                    ; da9c2c30 8d000001
	ds_load_u16_d16 v142, v1 offset:11456                       ; da982cc0 8e000001
	ds_load_u16_d16_hi v142, v1 offset:11600                    ; da9c2d50 8e000001
	ds_load_u16_d16 v143, v1 offset:11744                       ; da982de0 8f000001
	ds_load_u16_d16_hi v143, v1 offset:11888                    ; da9c2e70 8f000001
	ds_load_b64 v[152:153], v151 offset:2592                    ; d9d80a20 98000097
	ds_load_b64 v[154:155], v151 offset:2600                    ; d9d80a28 9a000097
	ds_load_b64 v[156:157], v151 offset:2608                    ; d9d80a30 9c000097
	ds_load_b64 v[158:159], v151 offset:2616                    ; d9d80a38 9e000097
	ds_load_b64 v[168:169], v151 offset:3872                    ; d9d80f20 a8000097
	ds_load_b64 v[170:171], v151 offset:3880                    ; d9d80f28 aa000097
	ds_load_b64 v[172:173], v151 offset:3888                    ; d9d80f30 ac000097
	ds_load_b64 v[174:175], v151 offset:3896                    ; d9d80f38 ae000097
	ds_load_u16_d16 v216, v4 offset:12032                       ; da982f00 d8000004
	ds_load_u16_d16_hi v216, v4 offset:12176                    ; da9c2f90 d8000004
	ds_load_u16_d16 v217, v4 offset:12320                       ; da983020 d9000004
	ds_load_u16_d16_hi v217, v4 offset:12464                    ; da9c30b0 d9000004
	ds_load_u16_d16 v218, v4 offset:12608                       ; da983140 da000004
	ds_load_u16_d16_hi v218, v4 offset:12752                    ; da9c31d0 da000004
	ds_load_u16_d16 v219, v4 offset:12896                       ; da983260 db000004
	ds_load_u16_d16_hi v219, v4 offset:13040                    ; da9c32f0 db000004
	ds_load_u16_d16 v220, v4 offset:13184                       ; da983380 dc000004
	ds_load_u16_d16_hi v220, v4 offset:13328                    ; da9c3410 dc000004
	ds_load_u16_d16 v221, v4 offset:13472                       ; da9834a0 dd000004
	ds_load_u16_d16_hi v221, v4 offset:13616                    ; da9c3530 dd000004
	ds_load_u16_d16 v222, v4 offset:13760                       ; da9835c0 de000004
	ds_load_u16_d16_hi v222, v4 offset:13904                    ; da9c3650 de000004
	ds_load_u16_d16 v223, v4 offset:14048                       ; da9836e0 df000004
	ds_load_u16_d16_hi v223, v4 offset:14192                    ; da9c3770 df000004
	ds_load_u16_d16 v224, v1 offset:12032                       ; da982f00 e0000001
	ds_load_u16_d16_hi v224, v1 offset:12176                    ; da9c2f90 e0000001
	ds_load_u16_d16 v225, v1 offset:12320                       ; da983020 e1000001
	ds_load_u16_d16_hi v225, v1 offset:12464                    ; da9c30b0 e1000001
	ds_load_u16_d16 v226, v1 offset:12608                       ; da983140 e2000001
	ds_load_u16_d16_hi v226, v1 offset:12752                    ; da9c31d0 e2000001
	ds_load_u16_d16 v227, v1 offset:12896                       ; da983260 e3000001
	ds_load_u16_d16_hi v227, v1 offset:13040                    ; da9c32f0 e3000001
	ds_load_u16_d16 v228, v1 offset:13184                       ; da983380 e4000001
	ds_load_u16_d16_hi v228, v1 offset:13328                    ; da9c3410 e4000001
	ds_load_u16_d16 v229, v1 offset:13472                       ; da9834a0 e5000001
	ds_load_u16_d16_hi v229, v1 offset:13616                    ; da9c3530 e5000001
	ds_load_u16_d16 v230, v1 offset:13760                       ; da9835c0 e6000001
	ds_load_u16_d16_hi v230, v1 offset:13904                    ; da9c3650 e6000001
	ds_load_u16_d16 v231, v1 offset:14048                       ; da9836e0 e7000001
	ds_load_u16_d16_hi v231, v1 offset:14192                    ; da9c3770 e7000001
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[56:63], v[96:103], v[248:255] ; cc4040f8 1fe2c138
	v_wmma_f32_16x16x16_f16 v[44:51], v[80:87], v[96:103], v[44:51] ; cc40402c 1cb2c150
	v_cndmask_b32_e64 v96, 0, v6, s43                           ; d5010060 00ae0c80
	v_cndmask_b32_e64 v97, 0, v7, s43                           ; d5010061 00ae0e80
	v_cndmask_b32_e64 v98, 0, v8, s43                           ; d5010062 00ae1080
	v_cndmask_b32_e64 v99, 0, v9, s43                           ; d5010063 00ae1280
	ds_store_b128 v2, v[96:99]                                  ; db7c0000 00006002
	v_cndmask_b32_e64 v96, 0, v22, s45                          ; d5010060 00b62c80
	v_cndmask_b32_e64 v97, 0, v23, s45                          ; d5010061 00b62e80
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[200:207], v[56:63], v[136:143], v[200:207] ; cc4040c8 1f231138
	v_wmma_f32_16x16x16_f16 v[184:191], v[80:87], v[136:143], v[184:191] ; cc4040b8 1ee31150
	v_cndmask_b32_e64 v98, 0, v28, s45                          ; d5010062 00b63880
	v_cndmask_b32_e64 v99, 0, v29, s45                          ; d5010063 00b63a80
	ds_store_b128 v17, v[96:99]                                 ; db7c0000 00006011
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	ds_store_b128 v71, v[176:179] offset:5120                   ; db7c1400 0000b047
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v15, v[192:195] offset:5120                   ; db7c1400 0000c00f
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v52, v[196:199] offset:5120                   ; db7c1400 0000c434
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v64, v[208:211] offset:5120                   ; db7c1400 0000d040
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[56:57], v151                                  ; d9d80000 38000097
	ds_load_b64 v[58:59], v151 offset:8                         ; d9d80008 3a000097
	ds_load_b64 v[60:61], v151 offset:16                        ; d9d80010 3c000097
	ds_load_b64 v[62:63], v151 offset:24                        ; d9d80018 3e000097
	ds_load_b64 v[80:81], v151 offset:1280                      ; d9d80500 50000097
	ds_load_b64 v[82:83], v151 offset:1288                      ; d9d80508 52000097
	ds_load_b64 v[84:85], v151 offset:1296                      ; d9d80510 54000097
	ds_load_b64 v[86:87], v151 offset:1304                      ; d9d80518 56000097
	ds_load_u16_d16 v96, v4 offset:5120                         ; da981400 60000004
	ds_load_u16_d16_hi v96, v4 offset:5264                      ; da9c1490 60000004
	ds_load_u16_d16 v97, v4 offset:5408                         ; da981520 61000004
	ds_load_u16_d16_hi v97, v4 offset:5552                      ; da9c15b0 61000004
	ds_load_u16_d16 v98, v4 offset:5696                         ; da981640 62000004
	ds_load_u16_d16_hi v98, v4 offset:5840                      ; da9c16d0 62000004
	ds_load_u16_d16 v99, v4 offset:5984                         ; da981760 63000004
	ds_load_u16_d16_hi v99, v4 offset:6128                      ; da9c17f0 63000004
	ds_load_u16_d16 v100, v4 offset:6272                        ; da981880 64000004
	ds_load_u16_d16_hi v100, v4 offset:6416                     ; da9c1910 64000004
	ds_load_u16_d16 v101, v4 offset:6560                        ; da9819a0 65000004
	ds_load_u16_d16_hi v101, v4 offset:6704                     ; da9c1a30 65000004
	ds_load_u16_d16 v102, v4 offset:6848                        ; da981ac0 66000004
	ds_load_u16_d16_hi v102, v4 offset:6992                     ; da9c1b50 66000004
	ds_load_u16_d16 v103, v4 offset:7136                        ; da981be0 67000004
	ds_load_u16_d16_hi v103, v4 offset:7280                     ; da9c1c70 67000004
	ds_load_u16_d16 v136, v1 offset:5120                        ; da981400 88000001
	ds_load_u16_d16_hi v136, v1 offset:5264                     ; da9c1490 88000001
	ds_load_u16_d16 v137, v1 offset:5408                        ; da981520 89000001
	ds_load_u16_d16_hi v137, v1 offset:5552                     ; da9c15b0 89000001
	ds_load_u16_d16 v138, v1 offset:5696                        ; da981640 8a000001
	ds_load_u16_d16_hi v138, v1 offset:5840                     ; da9c16d0 8a000001
	ds_load_u16_d16 v139, v1 offset:5984                        ; da981760 8b000001
	ds_load_u16_d16_hi v139, v1 offset:6128                     ; da9c17f0 8b000001
	ds_load_u16_d16 v140, v1 offset:6272                        ; da981880 8c000001
	ds_load_u16_d16_hi v140, v1 offset:6416                     ; da9c1910 8c000001
	ds_load_u16_d16 v141, v1 offset:6560                        ; da9819a0 8d000001
	ds_load_u16_d16_hi v141, v1 offset:6704                     ; da9c1a30 8d000001
	ds_load_u16_d16 v142, v1 offset:6848                        ; da981ac0 8e000001
	ds_load_u16_d16_hi v142, v1 offset:6992                     ; da9c1b50 8e000001
	ds_load_u16_d16 v143, v1 offset:7136                        ; da981be0 8f000001
	ds_load_u16_d16_hi v143, v1 offset:7280                     ; da9c1c70 8f000001
	ds_load_b64 v[176:177], v151 offset:32                      ; d9d80020 b0000097
	ds_load_b64 v[178:179], v151 offset:40                      ; d9d80028 b2000097
	ds_load_b64 v[180:181], v151 offset:48                      ; d9d80030 b4000097
	ds_load_b64 v[182:183], v151 offset:56                      ; d9d80038 b6000097
	ds_load_b64 v[192:193], v151 offset:1312                    ; d9d80520 c0000097
	ds_load_b64 v[194:195], v151 offset:1320                    ; d9d80528 c2000097
	ds_load_b64 v[196:197], v151 offset:1328                    ; d9d80530 c4000097
	ds_load_b64 v[198:199], v151 offset:1336                    ; d9d80538 c6000097
	ds_load_u16_d16 v208, v4 offset:7424                        ; da981d00 d0000004
	ds_load_u16_d16_hi v208, v4 offset:7568                     ; da9c1d90 d0000004
	ds_load_u16_d16 v209, v4 offset:7712                        ; da981e20 d1000004
	ds_load_u16_d16_hi v209, v4 offset:7856                     ; da9c1eb0 d1000004
	ds_load_u16_d16 v210, v4 offset:8000                        ; da981f40 d2000004
	ds_load_u16_d16_hi v210, v4 offset:8144                     ; da9c1fd0 d2000004
	ds_load_u16_d16 v211, v4 offset:8288                        ; da982060 d3000004
	ds_load_u16_d16_hi v211, v4 offset:8432                     ; da9c20f0 d3000004
	ds_load_u16_d16 v212, v4 offset:8576                        ; da982180 d4000004
	ds_load_u16_d16_hi v212, v4 offset:8720                     ; da9c2210 d4000004
	ds_load_u16_d16 v213, v4 offset:8864                        ; da9822a0 d5000004
	ds_load_u16_d16_hi v213, v4 offset:9008                     ; da9c2330 d5000004
	ds_load_u16_d16 v214, v4 offset:9152                        ; da9823c0 d6000004
	ds_load_u16_d16_hi v214, v4 offset:9296                     ; da9c2450 d6000004
	ds_load_u16_d16 v215, v4 offset:9440                        ; da9824e0 d7000004
	ds_load_u16_d16_hi v215, v4 offset:9584                     ; da9c2570 d7000004
	ds_load_u16_d16 v232, v1 offset:7424                        ; da981d00 e8000001
	ds_load_u16_d16_hi v232, v1 offset:7568                     ; da9c1d90 e8000001
	ds_load_u16_d16 v233, v1 offset:7712                        ; da981e20 e9000001
	ds_load_u16_d16_hi v233, v1 offset:7856                     ; da9c1eb0 e9000001
	ds_load_u16_d16 v234, v1 offset:8000                        ; da981f40 ea000001
	ds_load_u16_d16_hi v234, v1 offset:8144                     ; da9c1fd0 ea000001
	ds_load_u16_d16 v235, v1 offset:8288                        ; da982060 eb000001
	ds_load_u16_d16_hi v235, v1 offset:8432                     ; da9c20f0 eb000001
	ds_load_u16_d16 v236, v1 offset:8576                        ; da982180 ec000001
	ds_load_u16_d16_hi v236, v1 offset:8720                     ; da9c2210 ec000001
	ds_load_u16_d16 v237, v1 offset:8864                        ; da9822a0 ed000001
	ds_load_u16_d16_hi v237, v1 offset:9008                     ; da9c2330 ed000001
	ds_load_u16_d16 v238, v1 offset:9152                        ; da9823c0 ee000001
	ds_load_u16_d16_hi v238, v1 offset:9296                     ; da9c2450 ee000001
	ds_load_u16_d16 v239, v1 offset:9440                        ; da9824e0 ef000001
	ds_load_u16_d16_hi v239, v1 offset:9584                     ; da9c2570 ef000001
	v_add_nc_u32_e32 v165, s55, v37                             ; 4b4a4a37
	v_add_nc_u32_e32 v240, s55, v53                             ; 4be06a37
	v_add_nc_u32_e32 v243, s55, v65                             ; 4be68237
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_lshrrev_b32_e32 v166, 2, v165                             ; 334d4a82
	v_and_b32_e32 v165, 3, v165                                 ; 374b4a83
	v_lshrrev_b32_e32 v241, 2, v240                             ; 33e3e082
	v_and_b32_e32 v240, 3, v240                                 ; 37e1e083
	v_wmma_f32_16x16x16_f16 v[248:255], v[152:159], v[216:223], v[248:255] ; cc4040f8 1fe3b198
	v_lshrrev_b32_e32 v244, 2, v243                             ; 33e9e682
	v_and_b32_e32 v243, 3, v243                                 ; 37e7e683
	v_wmma_f32_16x16x16_f16 v[44:51], v[168:175], v[216:223], v[44:51] ; cc40402c 1cb3b1a8
	v_mul_lo_u32 v166, v166, s18                                ; d72c00a6 000025a6
	v_mul_lo_u32 v241, v241, s18                                ; d72c00f1 000025f1
	v_mul_lo_u32 v244, v244, s18                                ; d72c00f4 000025f4
	v_add_lshl_u32 v167, v166, v41, 2                           ; d64700a7 020a53a6
	s_clause 0x3                                                ; bf850003
	image_load v[6:7], [v3, v160, v74], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080603 00004aa0
	image_load v[8:9], [v3, v160, v75], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080803 00004ba0
	image_load v[22:23], [v18, v161, v76], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081612 00004ca1
	image_load v[28:29], [v18, v161, v77], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081c12 00004da1
	v_add_lshl_u32 v166, v166, v39, 2                           ; d64700a6 020a4fa6
	s_movk_i32 s56, 0x120                                       ; b0380120
	v_add_lshl_u32 v242, v241, v16, 2                           ; d64700f2 020a21f1
	v_add_lshl_u32 v241, v241, v55, 2                           ; d64700f1 020a6ff1
	v_add_lshl_u32 v167, v167, v165, 3                          ; d64700a7 020f4ba7
	v_add_lshl_u32 v245, v244, v69, 2                           ; d64700f5 020a8bf4
	v_add_lshl_u32 v244, v244, v67, 2                           ; d64700f4 020a87f4
	v_add_nc_u32_e32 v18, s56, v37                              ; 4a244a38
	v_add_nc_u32_e32 v246, s56, v30                             ; 4bec3c38
	v_add_lshl_u32 v166, v166, v165, 3                          ; d64700a6 020f4ba6
	v_add_lshl_u32 v242, v242, v240, 3                          ; d64700f2 020fe1f2
	v_add_lshl_u32 v241, v241, v240, 3                          ; d64700f1 020fe1f1
	v_add_lshl_u32 v245, v245, v243, 3                          ; d64700f5 020fe7f5
	v_add_lshl_u32 v244, v244, v243, 3                          ; d64700f4 020fe7f4
	v_lshrrev_b32_e32 v31, 2, v18                               ; 323e2482
	v_and_b32_e32 v18, 3, v18                                   ; 36242483
	v_lshrrev_b32_e32 v247, 2, v246                             ; 33efec82
	v_and_b32_e32 v246, 3, v246                                 ; 37edec83
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c4
	v_mul_lo_u32 v31, v31, s18                                  ; d72c001f 0000251f
	v_mul_lo_u32 v247, v247, s18                                ; d72c00f7 000025f7
	v_add_lshl_u32 v33, v31, v41, 2                             ; d6470021 020a531f
	v_add_lshl_u32 v31, v31, v39, 2                             ; d647001f 020a4f1f
	v_add_lshl_u32 v3, v247, v34, 2                             ; d6470003 020a45f7
	v_add_lshl_u32 v247, v247, v32, 2                           ; d64700f7 020a41f7
	v_add_lshl_u32 v33, v33, v18, 3                             ; d6470021 020e2521
	v_add_lshl_u32 v31, v31, v18, 3                             ; d647001f 020e251f
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_add_lshl_u32 v3, v3, v246, 3                              ; d6470003 020fed03
	v_add_lshl_u32 v247, v247, v246, 3                          ; d64700f7 020fedf7
	s_clause 0x9                                                ; bf850009
	buffer_load_b64 v[124:125], v167, s[24:27], 0 offen         ; e0540000 80467ca7
	buffer_load_b64 v[126:127], v166, s[24:27], 0 offen         ; e0540000 80467ea6
	buffer_load_b64 v[128:129], v242, s[24:27], 0 offen         ; e0540000 804680f2
	buffer_load_b64 v[130:131], v241, s[24:27], 0 offen         ; e0540000 804682f1
	buffer_load_b64 v[144:145], v245, s[24:27], 0 offen         ; e0540000 804690f5
	buffer_load_b64 v[146:147], v244, s[24:27], 0 offen         ; e0540000 804692f4
	buffer_load_b64 v[160:161], v3, s[24:27], 0 offen           ; e0540000 8046a003
	buffer_load_b64 v[162:163], v247, s[24:27], 0 offen         ; e0540000 8046a2f7
	buffer_load_b64 v[164:165], v33, s[24:27], 0 offen          ; e0540000 8046a421
	buffer_load_b64 v[166:167], v31, s[24:27], 0 offen          ; e0540000 8046a61f
	v_wmma_f32_16x16x16_f16 v[200:207], v[152:159], v[224:231], v[200:207] ; cc4040c8 1f23c198
	v_wmma_f32_16x16x16_f16 v[184:191], v[168:175], v[224:231], v[184:191] ; cc4040b8 1ee3c1a8
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[56:63], v[96:103], v[248:255] ; cc4040f8 1fe2c138
	v_wmma_f32_16x16x16_f16 v[44:51], v[80:87], v[96:103], v[44:51] ; cc40402c 1cb2c150
	v_cndmask_b32_e64 v96, 0, v134, s43                         ; d5010060 00af0c80
	v_cndmask_b32_e64 v97, 0, v135, s43                         ; d5010061 00af0e80
	v_cndmask_b32_e64 v98, 0, v10, s43                          ; d5010062 00ae1480
	v_cndmask_b32_e64 v99, 0, v11, s43                          ; d5010063 00ae1680
	ds_store_b128 v2, v[96:99] offset:2560                      ; db7c0a00 00006002
	v_cndmask_b32_e64 v96, 0, v12, s45                          ; d5010060 00b61880
	v_cndmask_b32_e64 v97, 0, v13, s45                          ; d5010061 00b61a80
	v_cndmask_b32_e64 v98, 0, v24, s45                          ; d5010062 00b63080
	v_cndmask_b32_e64 v99, 0, v25, s45                          ; d5010063 00b63280
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[200:207], v[56:63], v[136:143], v[200:207] ; cc4040c8 1f231138
	v_wmma_f32_16x16x16_f16 v[184:191], v[80:87], v[136:143], v[184:191] ; cc4040b8 1ee31150
	ds_store_b128 v17, v[96:99] offset:2560                     ; db7c0a00 00006011
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v71, v[116:119] offset:9728                   ; db7c2600 00007447
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v15, v[104:107] offset:9728                   ; db7c2600 0000680f
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	ds_store_b128 v52, v[108:111] offset:9728                   ; db7c2600 00006c34
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	ds_store_b128 v64, v[120:123] offset:9728                   ; db7c2600 00007840
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[56:57], v151 offset:2560                      ; d9d80a00 38000097
	ds_load_b64 v[58:59], v151 offset:2568                      ; d9d80a08 3a000097
	ds_load_b64 v[60:61], v151 offset:2576                      ; d9d80a10 3c000097
	ds_load_b64 v[62:63], v151 offset:2584                      ; d9d80a18 3e000097
	ds_load_b64 v[80:81], v151 offset:3840                      ; d9d80f00 50000097
	ds_load_b64 v[82:83], v151 offset:3848                      ; d9d80f08 52000097
	ds_load_b64 v[84:85], v151 offset:3856                      ; d9d80f10 54000097
	ds_load_b64 v[86:87], v151 offset:3864                      ; d9d80f18 56000097
	ds_load_u16_d16 v96, v4 offset:9728                         ; da982600 60000004
	ds_load_u16_d16_hi v96, v4 offset:9872                      ; da9c2690 60000004
	ds_load_u16_d16 v97, v4 offset:10016                        ; da982720 61000004
	ds_load_u16_d16_hi v97, v4 offset:10160                     ; da9c27b0 61000004
	ds_load_u16_d16 v98, v4 offset:10304                        ; da982840 62000004
	ds_load_u16_d16_hi v98, v4 offset:10448                     ; da9c28d0 62000004
	ds_load_u16_d16 v99, v4 offset:10592                        ; da982960 63000004
	ds_load_u16_d16_hi v99, v4 offset:10736                     ; da9c29f0 63000004
	ds_load_u16_d16 v100, v4 offset:10880                       ; da982a80 64000004
	ds_load_u16_d16_hi v100, v4 offset:11024                    ; da9c2b10 64000004
	ds_load_u16_d16 v101, v4 offset:11168                       ; da982ba0 65000004
	ds_load_u16_d16_hi v101, v4 offset:11312                    ; da9c2c30 65000004
	ds_load_u16_d16 v102, v4 offset:11456                       ; da982cc0 66000004
	ds_load_u16_d16_hi v102, v4 offset:11600                    ; da9c2d50 66000004
	ds_load_u16_d16 v103, v4 offset:11744                       ; da982de0 67000004
	ds_load_u16_d16_hi v103, v4 offset:11888                    ; da9c2e70 67000004
	ds_load_u16_d16 v104, v1 offset:9728                        ; da982600 68000001
	ds_load_u16_d16_hi v104, v1 offset:9872                     ; da9c2690 68000001
	ds_load_u16_d16 v105, v1 offset:10016                       ; da982720 69000001
	ds_load_u16_d16_hi v105, v1 offset:10160                    ; da9c27b0 69000001
	ds_load_u16_d16 v106, v1 offset:10304                       ; da982840 6a000001
	ds_load_u16_d16_hi v106, v1 offset:10448                    ; da9c28d0 6a000001
	ds_load_u16_d16 v107, v1 offset:10592                       ; da982960 6b000001
	ds_load_u16_d16_hi v107, v1 offset:10736                    ; da9c29f0 6b000001
	ds_load_u16_d16 v108, v1 offset:10880                       ; da982a80 6c000001
	ds_load_u16_d16_hi v108, v1 offset:11024                    ; da9c2b10 6c000001
	ds_load_u16_d16 v109, v1 offset:11168                       ; da982ba0 6d000001
	ds_load_u16_d16_hi v109, v1 offset:11312                    ; da9c2c30 6d000001
	ds_load_u16_d16 v110, v1 offset:11456                       ; da982cc0 6e000001
	ds_load_u16_d16_hi v110, v1 offset:11600                    ; da9c2d50 6e000001
	ds_load_u16_d16 v111, v1 offset:11744                       ; da982de0 6f000001
	ds_load_u16_d16_hi v111, v1 offset:11888                    ; da9c2e70 6f000001
	ds_load_b64 v[136:137], v151 offset:2592                    ; d9d80a20 88000097
	ds_load_b64 v[138:139], v151 offset:2600                    ; d9d80a28 8a000097
	ds_load_b64 v[140:141], v151 offset:2608                    ; d9d80a30 8c000097
	ds_load_b64 v[142:143], v151 offset:2616                    ; d9d80a38 8e000097
	ds_load_b64 v[152:153], v151 offset:3872                    ; d9d80f20 98000097
	ds_load_b64 v[154:155], v151 offset:3880                    ; d9d80f28 9a000097
	ds_load_b64 v[156:157], v151 offset:3888                    ; d9d80f30 9c000097
	ds_load_b64 v[158:159], v151 offset:3896                    ; d9d80f38 9e000097
	ds_load_u16_d16 v168, v4 offset:12032                       ; da982f00 a8000004
	ds_load_u16_d16_hi v168, v4 offset:12176                    ; da9c2f90 a8000004
	ds_load_u16_d16 v169, v4 offset:12320                       ; da983020 a9000004
	ds_load_u16_d16_hi v169, v4 offset:12464                    ; da9c30b0 a9000004
	ds_load_u16_d16 v170, v4 offset:12608                       ; da983140 aa000004
	ds_load_u16_d16_hi v170, v4 offset:12752                    ; da9c31d0 aa000004
	ds_load_u16_d16 v171, v4 offset:12896                       ; da983260 ab000004
	ds_load_u16_d16_hi v171, v4 offset:13040                    ; da9c32f0 ab000004
	ds_load_u16_d16 v172, v4 offset:13184                       ; da983380 ac000004
	ds_load_u16_d16_hi v172, v4 offset:13328                    ; da9c3410 ac000004
	ds_load_u16_d16 v173, v4 offset:13472                       ; da9834a0 ad000004
	ds_load_u16_d16_hi v173, v4 offset:13616                    ; da9c3530 ad000004
	ds_load_u16_d16 v174, v4 offset:13760                       ; da9835c0 ae000004
	ds_load_u16_d16_hi v174, v4 offset:13904                    ; da9c3650 ae000004
	ds_load_u16_d16 v175, v4 offset:14048                       ; da9836e0 af000004
	ds_load_u16_d16_hi v175, v4 offset:14192                    ; da9c3770 af000004
	ds_load_u16_d16 v216, v1 offset:12032                       ; da982f00 d8000001
	ds_load_u16_d16_hi v216, v1 offset:12176                    ; da9c2f90 d8000001
	ds_load_u16_d16 v217, v1 offset:12320                       ; da983020 d9000001
	ds_load_u16_d16_hi v217, v1 offset:12464                    ; da9c30b0 d9000001
	ds_load_u16_d16 v218, v1 offset:12608                       ; da983140 da000001
	ds_load_u16_d16_hi v218, v1 offset:12752                    ; da9c31d0 da000001
	ds_load_u16_d16 v219, v1 offset:12896                       ; da983260 db000001
	ds_load_u16_d16_hi v219, v1 offset:13040                    ; da9c32f0 db000001
	ds_load_u16_d16 v220, v1 offset:13184                       ; da983380 dc000001
	ds_load_u16_d16_hi v220, v1 offset:13328                    ; da9c3410 dc000001
	ds_load_u16_d16 v221, v1 offset:13472                       ; da9834a0 dd000001
	ds_load_u16_d16_hi v221, v1 offset:13616                    ; da9c3530 dd000001
	ds_load_u16_d16 v222, v1 offset:13760                       ; da9835c0 de000001
	ds_load_u16_d16_hi v222, v1 offset:13904                    ; da9c3650 de000001
	ds_load_u16_d16 v223, v1 offset:14048                       ; da9836e0 df000001
	ds_load_u16_d16_hi v223, v1 offset:14192                    ; da9c3770 df000001
	v_add_nc_u32_e32 v35, s56, v53                              ; 4a466a38
	v_add_nc_u32_e32 v40, s56, v65                              ; 4a508238
	s_movk_i32 s57, 0x140                                       ; b0390140
	s_and_b32 s54, s54, s41                                     ; 8b362936
	s_and_b32 s9, s9, s8                                        ; 8b090809
	v_add_nc_u32_e32 v70, s57, v30                              ; 4a8c3c39
	v_lshrrev_b32_e32 v36, 2, v35                               ; 32484682
	v_and_b32_e32 v35, 3, v35                                   ; 36464683
	v_cndmask_b32_e64 v11, 0, v90, s54                          ; d501000b 00dab480
	v_add_nc_u32_e32 v90, s57, v37                              ; 4ab44a39
	v_cndmask_b32_e64 v25, 0, v93, s9                           ; d5010019 0026ba80
	v_add_nc_u32_e32 v93, s57, v53                              ; 4aba6a39
	v_lshrrev_b32_e32 v54, 2, v40                               ; 326c5082
	v_and_b32_e32 v40, 3, v40                                   ; 36505083
	v_lshrrev_b32_e32 v88, 2, v70                               ; 32b08c82
	v_and_b32_e32 v70, 3, v70                                   ; 368c8c83
	v_add_nc_u32_e32 v116, s57, v65                             ; 4ae88239
	v_mul_lo_u32 v36, v36, s18                                  ; d72c0024 00002524
	v_lshrrev_b32_e32 v91, 2, v90                               ; 32b6b482
	v_and_b32_e32 v90, 3, v90                                   ; 36b4b483
	v_lshrrev_b32_e32 v94, 2, v93                               ; 32bcba82
	v_and_b32_e32 v93, 3, v93                                   ; 36baba83
	v_mul_lo_u32 v54, v54, s18                                  ; d72c0036 00002536
	v_cndmask_b32_e64 v12, 0, v5, s54                           ; d501000c 00da0a80
	v_lshrrev_b32_e32 v117, 2, v116                             ; 32eae882
	v_wmma_f32_16x16x16_f16 v[248:255], v[176:183], v[208:215], v[248:255] ; cc4040f8 1fe3a1b0
	v_and_b32_e32 v116, 3, v116                                 ; 36e8e883
	v_wmma_f32_16x16x16_f16 v[44:51], v[192:199], v[208:215], v[44:51] ; cc40402c 1cb3a1c0
	v_cndmask_b32_e64 v19, 0, v19, s9                           ; d5010013 00262680
	v_mul_lo_u32 v88, v88, s18                                  ; d72c0058 00002558
	v_add_lshl_u32 v38, v36, v16, 2                             ; d6470026 020a2124
	v_add_lshl_u32 v36, v36, v55, 2                             ; d6470024 020a6f24
	v_add_lshl_u32 v68, v54, v69, 2                             ; d6470044 020a8b36
	v_add_lshl_u32 v54, v54, v67, 2                             ; d6470036 020a8736
	v_mul_lo_u32 v91, v91, s18                                  ; d72c005b 0000255b
	v_mul_lo_u32 v94, v94, s18                                  ; d72c005e 0000255e
	v_add_lshl_u32 v38, v38, v35, 3                             ; d6470026 020e4726
	v_add_lshl_u32 v36, v36, v35, 3                             ; d6470024 020e4724
	v_add_lshl_u32 v68, v68, v40, 3                             ; d6470044 020e5144
	v_add_lshl_u32 v89, v88, v34, 2                             ; d6470059 020a4558
	v_add_lshl_u32 v88, v88, v32, 2                             ; d6470058 020a4158
	v_add_lshl_u32 v54, v54, v40, 3                             ; d6470036 020e5136
	v_wmma_f32_16x16x16_f16 v[200:207], v[176:183], v[232:239], v[200:207] ; cc4040c8 1f23d1b0
	v_mul_lo_u32 v117, v117, s18                                ; d72c0075 00002575
	v_add_lshl_u32 v92, v91, v41, 2                             ; d647005c 020a535b
	v_add_lshl_u32 v91, v91, v39, 2                             ; d647005b 020a4f5b
	v_add_lshl_u32 v95, v94, v16, 2                             ; d647005f 020a215e
	v_add_lshl_u32 v94, v94, v55, 2                             ; d647005e 020a6f5e
	v_add_lshl_u32 v89, v89, v70, 3                             ; d6470059 020e8d59
	v_add_lshl_u32 v88, v88, v70, 3                             ; d6470058 020e8d58
	v_add_lshl_u32 v92, v92, v90, 3                             ; d647005c 020eb55c
	v_add_lshl_u32 v91, v91, v90, 3                             ; d647005b 020eb55b
	v_add_lshl_u32 v118, v117, v69, 2                           ; d6470076 020a8b75
	v_add_lshl_u32 v117, v117, v67, 2                           ; d6470075 020a8775
	v_add_lshl_u32 v95, v95, v93, 3                             ; d647005f 020ebb5f
	v_add_lshl_u32 v94, v94, v93, 3                             ; d647005e 020ebb5e
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_add_lshl_u32 v118, v118, v116, 3                          ; d6470076 020ee976
	v_add_lshl_u32 v117, v117, v116, 3                          ; d6470075 020ee975
	s_clause 0xb                                                ; bf85000b
	buffer_load_b64 v[120:121], v38, s[24:27], 0 offen          ; e0540000 80467826
	buffer_load_b64 v[122:123], v36, s[24:27], 0 offen          ; e0540000 80467a24
	buffer_load_b64 v[132:133], v68, s[24:27], 0 offen          ; e0540000 80468444
	buffer_load_b64 v[134:135], v54, s[24:27], 0 offen          ; e0540000 80468636
	buffer_load_b64 v[176:177], v89, s[24:27], 0 offen          ; e0540000 8046b059
	buffer_load_b64 v[178:179], v88, s[24:27], 0 offen          ; e0540000 8046b258
	buffer_load_b64 v[180:181], v92, s[24:27], 0 offen          ; e0540000 8046b45c
	buffer_load_b64 v[182:183], v91, s[24:27], 0 offen          ; e0540000 8046b65b
	buffer_load_b64 v[88:89], v95, s[24:27], 0 offen            ; e0540000 8046585f
	buffer_load_b64 v[90:91], v94, s[24:27], 0 offen            ; e0540000 80465a5e
	buffer_load_b64 v[92:93], v118, s[24:27], 0 offen           ; e0540000 80465c76
	buffer_load_b64 v[94:95], v117, s[24:27], 0 offen           ; e0540000 80465e75
	s_clause 0x7                                                ; bf850007
	image_load v[116:117], [v11, v12, v66], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008740b 0000420c
	image_load v[118:119], [v11, v12, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008760b 00000e0c
	image_load v[208:209], [v25, v19, v20], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008d019 00001413
	image_load v[20:21], [v25, v19, v21], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081419 00001513
	image_load v[210:211], [v11, v12, v74], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008d20b 00004a0c
	image_load v[10:11], [v11, v12, v75], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080a0b 00004b0c
	image_load v[12:13], [v25, v19, v76], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080c19 00004c13
	image_load v[18:19], [v25, v19, v77], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081219 00004d13
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[56:63], v[96:103], v[248:255] ; cc4040f8 1fe2c138
	v_wmma_f32_16x16x16_f16 v[44:51], v[80:87], v[96:103], v[44:51] ; cc40402c 1cb2c150
	s_waitcnt vmcnt(39)                                         ; bf899ff7
	v_dual_cndmask_b32 v97, 0, v27 :: v_dual_cndmask_b32 v96, 0, v26 ; ca523680 61603480
	s_waitcnt vmcnt(38)                                         ; bf899bf7
	v_dual_cndmask_b32 v99, 0, v43 :: v_dual_cndmask_b32 v98, 0, v42 ; ca525680 63625480
	v_wmma_f32_16x16x16_f16 v[184:191], v[192:199], v[232:239], v[184:191] ; cc4040b8 1ee3d1c0
	s_waitcnt vmcnt(37)                                         ; bf8997f7
	v_cndmask_b32_e64 v24, 0, v72, s22                          ; d5010018 005a9080
	v_cndmask_b32_e64 v25, 0, v73, s22                          ; d5010019 005a9280
	s_waitcnt vmcnt(36)                                         ; bf8993f7
	v_cndmask_b32_e64 v26, 0, v78, s22                          ; d501001a 005a9c80
	v_cndmask_b32_e64 v27, 0, v79, s22                          ; d501001b 005a9e80
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[200:207], v[56:63], v[104:111], v[200:207] ; cc4040c8 1f22d138
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[248:255], v[136:143], v[168:175], v[248:255] ; cc4040f8 1fe35188
	v_wmma_f32_16x16x16_f16 v[44:51], v[152:159], v[168:175], v[44:51] ; cc40402c 1cb35198
	v_wmma_f32_16x16x16_f16 v[184:191], v[80:87], v[104:111], v[184:191] ; cc4040b8 1ee2d150
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[200:207], v[136:143], v[216:223], v[200:207] ; cc4040c8 1f23b188
	v_wmma_f32_16x16x16_f16 v[184:191], v[152:159], v[216:223], v[184:191] ; cc4040b8 1ee3b198
	ds_store_b128 v2, v[96:99]                                  ; db7c0000 00006002
	ds_store_b128 v17, v[24:27]                                 ; db7c0000 00001811
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	ds_store_b128 v71, v[112:115] offset:5120                   ; db7c1400 00007047
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v15, v[124:127] offset:5120                   ; db7c1400 00007c0f
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v52, v[128:131] offset:5120                   ; db7c1400 00008034
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v64, v[144:147] offset:5120                   ; db7c1400 00009040
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[56:57], v151                                  ; d9d80000 38000097
	ds_load_b64 v[58:59], v151 offset:8                         ; d9d80008 3a000097
	ds_load_b64 v[60:61], v151 offset:16                        ; d9d80010 3c000097
	ds_load_b64 v[62:63], v151 offset:24                        ; d9d80018 3e000097
	ds_load_b64 v[72:73], v151 offset:1280                      ; d9d80500 48000097
	ds_load_b64 v[74:75], v151 offset:1288                      ; d9d80508 4a000097
	ds_load_b64 v[76:77], v151 offset:1296                      ; d9d80510 4c000097
	ds_load_b64 v[78:79], v151 offset:1304                      ; d9d80518 4e000097
	ds_load_u16_d16 v80, v4 offset:5120                         ; da981400 50000004
	ds_load_u16_d16_hi v80, v4 offset:5264                      ; da9c1490 50000004
	ds_load_u16_d16 v81, v4 offset:5408                         ; da981520 51000004
	ds_load_u16_d16_hi v81, v4 offset:5552                      ; da9c15b0 51000004
	ds_load_u16_d16 v82, v4 offset:5696                         ; da981640 52000004
	ds_load_u16_d16_hi v82, v4 offset:5840                      ; da9c16d0 52000004
	ds_load_u16_d16 v83, v4 offset:5984                         ; da981760 53000004
	ds_load_u16_d16_hi v83, v4 offset:6128                      ; da9c17f0 53000004
	ds_load_u16_d16 v84, v4 offset:6272                         ; da981880 54000004
	ds_load_u16_d16_hi v84, v4 offset:6416                      ; da9c1910 54000004
	ds_load_u16_d16 v85, v4 offset:6560                         ; da9819a0 55000004
	ds_load_u16_d16_hi v85, v4 offset:6704                      ; da9c1a30 55000004
	ds_load_u16_d16 v86, v4 offset:6848                         ; da981ac0 56000004
	ds_load_u16_d16_hi v86, v4 offset:6992                      ; da9c1b50 56000004
	ds_load_u16_d16 v87, v4 offset:7136                         ; da981be0 57000004
	ds_load_u16_d16_hi v87, v4 offset:7280                      ; da9c1c70 57000004
	s_movk_i32 s58, 0x160                                       ; b03a0160
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870129
	v_add_nc_u32_e32 v30, s58, v30                              ; 4a3c3c3a
	v_add_nc_u32_e32 v37, s58, v37                              ; 4a4a4a3a
	v_lshrrev_b32_e32 v124, 2, v30                              ; 32f83c82
	v_and_b32_e32 v30, 3, v30                                   ; 363c3c83
	v_lshrrev_b32_e32 v125, 2, v37                              ; 32fa4a82
	v_and_b32_e32 v37, 3, v37                                   ; 364a4a83
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c4
	v_mul_lo_u32 v124, v124, s18                                ; d72c007c 0000257c
	v_mul_lo_u32 v125, v125, s18                                ; d72c007d 0000257d
	v_add_lshl_u32 v34, v124, v34, 2                            ; d6470022 020a457c
	v_add_lshl_u32 v124, v124, v32, 2                           ; d647007c 020a417c
	v_add_lshl_u32 v41, v125, v41, 2                            ; d6470029 020a537d
	v_add_nc_u32_e32 v53, s58, v53                              ; 4a6a6a3a
	v_add_lshl_u32 v125, v125, v39, 2                           ; d647007d 020a4f7d
	v_add_lshl_u32 v34, v34, v30, 3                             ; d6470022 020e3d22
	v_add_lshl_u32 v124, v124, v30, 3                           ; d647007c 020e3d7c
	v_add_lshl_u32 v41, v41, v37, 3                             ; d6470029 020e4b29
	v_lshrrev_b32_e32 v126, 2, v53                              ; 32fc6a82
	v_and_b32_e32 v53, 3, v53                                   ; 366a6a83
	v_add_lshl_u32 v125, v125, v37, 3                           ; d647007d 020e4b7d
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_mul_lo_u32 v126, v126, s18                                ; d72c007e 0000257e
	v_add_lshl_u32 v16, v126, v16, 2                            ; d6470010 020a217e
	v_add_nc_u32_e32 v65, s58, v65                              ; 4a82823a
	v_add_lshl_u32 v126, v126, v55, 2                           ; d647007e 020a6f7e
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c3
	v_add_lshl_u32 v16, v16, v53, 3                             ; d6470010 020e6b10
	v_lshrrev_b32_e32 v127, 2, v65                              ; 32fe8282
	v_and_b32_e32 v65, 3, v65                                   ; 36828283
	v_add_lshl_u32 v126, v126, v53, 3                           ; d647007e 020e6b7e
	v_mul_lo_u32 v127, v127, s18                                ; d72c007f 0000257f
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v69, v127, v69, 2                            ; d6470045 020a8b7f
	v_add_lshl_u32 v127, v127, v67, 2                           ; d647007f 020a877f
	v_add_lshl_u32 v69, v69, v65, 3                             ; d6470045 020e8345
	v_add_lshl_u32 v127, v127, v65, 3                           ; d647007f 020e837f
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[24:25], v34, s[24:27], 0 offen            ; e0540000 80461822
	buffer_load_b64 v[26:27], v124, s[24:27], 0 offen           ; e0540000 80461a7c
	buffer_load_b64 v[32:33], v41, s[24:27], 0 offen            ; e0540000 80462029
	buffer_load_b64 v[34:35], v125, s[24:27], 0 offen           ; e0540000 8046227d
	buffer_load_b64 v[36:37], v16, s[24:27], 0 offen            ; e0540000 80462410
	buffer_load_b64 v[38:39], v126, s[24:27], 0 offen           ; e0540000 8046267e
	buffer_load_b64 v[40:41], v69, s[24:27], 0 offen            ; e0540000 80462845
	buffer_load_b64 v[42:43], v127, s[24:27], 0 offen           ; e0540000 80462a7f
	ds_load_u16_d16 v96, v1 offset:5120                         ; da981400 60000001
	ds_load_u16_d16_hi v96, v1 offset:5264                      ; da9c1490 60000001
	ds_load_u16_d16 v97, v1 offset:5408                         ; da981520 61000001
	ds_load_u16_d16_hi v97, v1 offset:5552                      ; da9c15b0 61000001
	ds_load_u16_d16 v98, v1 offset:5696                         ; da981640 62000001
	ds_load_u16_d16_hi v98, v1 offset:5840                      ; da9c16d0 62000001
	ds_load_u16_d16 v99, v1 offset:5984                         ; da981760 63000001
	ds_load_u16_d16_hi v99, v1 offset:6128                      ; da9c17f0 63000001
	ds_load_u16_d16 v100, v1 offset:6272                        ; da981880 64000001
	ds_load_u16_d16_hi v100, v1 offset:6416                     ; da9c1910 64000001
	ds_load_u16_d16 v101, v1 offset:6560                        ; da9819a0 65000001
	ds_load_u16_d16_hi v101, v1 offset:6704                     ; da9c1a30 65000001
	ds_load_u16_d16 v102, v1 offset:6848                        ; da981ac0 66000001
	ds_load_u16_d16_hi v102, v1 offset:6992                     ; da9c1b50 66000001
	ds_load_u16_d16 v103, v1 offset:7136                        ; da981be0 67000001
	ds_load_u16_d16_hi v103, v1 offset:7280                     ; da9c1c70 67000001
	ds_load_b64 v[104:105], v151 offset:32                      ; d9d80020 68000097
	ds_load_b64 v[106:107], v151 offset:40                      ; d9d80028 6a000097
	ds_load_b64 v[108:109], v151 offset:48                      ; d9d80030 6c000097
	ds_load_b64 v[110:111], v151 offset:56                      ; d9d80038 6e000097
	ds_load_b64 v[136:137], v151 offset:1312                    ; d9d80520 88000097
	ds_load_b64 v[138:139], v151 offset:1320                    ; d9d80528 8a000097
	ds_load_b64 v[140:141], v151 offset:1328                    ; d9d80530 8c000097
	ds_load_b64 v[142:143], v151 offset:1336                    ; d9d80538 8e000097
	ds_load_u16_d16 v152, v4 offset:7424                        ; da981d00 98000004
	ds_load_u16_d16_hi v152, v4 offset:7568                     ; da9c1d90 98000004
	ds_load_u16_d16 v153, v4 offset:7712                        ; da981e20 99000004
	ds_load_u16_d16_hi v153, v4 offset:7856                     ; da9c1eb0 99000004
	ds_load_u16_d16 v154, v4 offset:8000                        ; da981f40 9a000004
	ds_load_u16_d16_hi v154, v4 offset:8144                     ; da9c1fd0 9a000004
	ds_load_u16_d16 v155, v4 offset:8288                        ; da982060 9b000004
	ds_load_u16_d16_hi v155, v4 offset:8432                     ; da9c20f0 9b000004
	ds_load_u16_d16 v156, v4 offset:8576                        ; da982180 9c000004
	ds_load_u16_d16_hi v156, v4 offset:8720                     ; da9c2210 9c000004
	ds_load_u16_d16 v157, v4 offset:8864                        ; da9822a0 9d000004
	ds_load_u16_d16_hi v157, v4 offset:9008                     ; da9c2330 9d000004
	ds_load_u16_d16 v158, v4 offset:9152                        ; da9823c0 9e000004
	ds_load_u16_d16_hi v158, v4 offset:9296                     ; da9c2450 9e000004
	ds_load_u16_d16 v159, v4 offset:9440                        ; da9824e0 9f000004
	ds_load_u16_d16_hi v159, v4 offset:9584                     ; da9c2570 9f000004
	ds_load_u16_d16 v168, v1 offset:7424                        ; da981d00 a8000001
	ds_load_u16_d16_hi v168, v1 offset:7568                     ; da9c1d90 a8000001
	ds_load_u16_d16 v169, v1 offset:7712                        ; da981e20 a9000001
	ds_load_u16_d16_hi v169, v1 offset:7856                     ; da9c1eb0 a9000001
	ds_load_u16_d16 v170, v1 offset:8000                        ; da981f40 aa000001
	ds_load_u16_d16_hi v170, v1 offset:8144                     ; da9c1fd0 aa000001
	ds_load_u16_d16 v171, v1 offset:8288                        ; da982060 ab000001
	ds_load_u16_d16_hi v171, v1 offset:8432                     ; da9c20f0 ab000001
	ds_load_u16_d16 v172, v1 offset:8576                        ; da982180 ac000001
	ds_load_u16_d16_hi v172, v1 offset:8720                     ; da9c2210 ac000001
	ds_load_u16_d16 v173, v1 offset:8864                        ; da9822a0 ad000001
	ds_load_u16_d16_hi v173, v1 offset:9008                     ; da9c2330 ad000001
	ds_load_u16_d16 v174, v1 offset:9152                        ; da9823c0 ae000001
	ds_load_u16_d16_hi v174, v1 offset:9296                     ; da9c2450 ae000001
	ds_load_u16_d16 v175, v1 offset:9440                        ; da9824e0 af000001
	ds_load_u16_d16_hi v175, v1 offset:9584                     ; da9c2570 af000001
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[56:63], v[80:87], v[248:255] ; cc4040f8 1fe2a138
	v_wmma_f32_16x16x16_f16 v[44:51], v[72:79], v[80:87], v[44:51] ; cc40402c 1cb2a148
	v_dual_cndmask_b32 v81, 0, v7 :: v_dual_cndmask_b32 v80, 0, v6 ; ca520e80 51500c80
	v_dual_cndmask_b32 v83, 0, v9 :: v_dual_cndmask_b32 v82, 0, v8 ; ca521280 53521080
	ds_store_b128 v2, v[80:83] offset:2560                      ; db7c0a00 00005002
	v_cndmask_b32_e64 v80, 0, v22, s22                          ; d5010050 005a2c80
	v_cndmask_b32_e64 v81, 0, v23, s22                          ; d5010051 005a2e80
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[200:207], v[56:63], v[96:103], v[200:207] ; cc4040c8 1f22c138
	v_wmma_f32_16x16x16_f16 v[184:191], v[72:79], v[96:103], v[184:191] ; cc4040b8 1ee2c148
	v_cndmask_b32_e64 v82, 0, v28, s22                          ; d5010052 005a3880
	v_cndmask_b32_e64 v83, 0, v29, s22                          ; d5010053 005a3a80
	s_waitcnt lgkmcnt(17)                                       ; bf89fd17
	v_wmma_f32_16x16x16_f16 v[248:255], v[104:111], v[152:159], v[248:255] ; cc4040f8 1fe33168
	v_wmma_f32_16x16x16_f16 v[44:51], v[136:143], v[152:159], v[44:51] ; cc40402c 1cb33188
	s_waitcnt lgkmcnt(1)                                        ; bf89fc17
	v_wmma_f32_16x16x16_f16 v[200:207], v[104:111], v[168:175], v[200:207] ; cc4040c8 1f235168
	v_wmma_f32_16x16x16_f16 v[184:191], v[136:143], v[168:175], v[184:191] ; cc4040b8 1ee35188
	ds_store_b128 v17, v[80:83] offset:2560                     ; db7c0a00 00005011
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v71, v[160:163] offset:9728                   ; db7c2600 0000a047
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v15, v[164:167] offset:9728                   ; db7c2600 0000a40f
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v52, v[120:123] offset:9728                   ; db7c2600 00007834
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v64, v[132:135] offset:9728                   ; db7c2600 00008440
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[56:57], v151 offset:2560                      ; d9d80a00 38000097
	ds_load_b64 v[58:59], v151 offset:2568                      ; d9d80a08 3a000097
	ds_load_b64 v[60:61], v151 offset:2576                      ; d9d80a10 3c000097
	ds_load_b64 v[62:63], v151 offset:2584                      ; d9d80a18 3e000097
	ds_load_b64 v[72:73], v151 offset:3840                      ; d9d80f00 48000097
	ds_load_b64 v[74:75], v151 offset:3848                      ; d9d80f08 4a000097
	ds_load_b64 v[76:77], v151 offset:3856                      ; d9d80f10 4c000097
	ds_load_b64 v[78:79], v151 offset:3864                      ; d9d80f18 4e000097
	ds_load_u16_d16 v80, v4 offset:9728                         ; da982600 50000004
	ds_load_u16_d16_hi v80, v4 offset:9872                      ; da9c2690 50000004
	ds_load_u16_d16 v81, v4 offset:10016                        ; da982720 51000004
	ds_load_u16_d16_hi v81, v4 offset:10160                     ; da9c27b0 51000004
	ds_load_u16_d16 v82, v4 offset:10304                        ; da982840 52000004
	ds_load_u16_d16_hi v82, v4 offset:10448                     ; da9c28d0 52000004
	ds_load_u16_d16 v83, v4 offset:10592                        ; da982960 53000004
	ds_load_u16_d16_hi v83, v4 offset:10736                     ; da9c29f0 53000004
	ds_load_u16_d16 v84, v4 offset:10880                        ; da982a80 54000004
	ds_load_u16_d16_hi v84, v4 offset:11024                     ; da9c2b10 54000004
	ds_load_u16_d16 v85, v4 offset:11168                        ; da982ba0 55000004
	ds_load_u16_d16_hi v85, v4 offset:11312                     ; da9c2c30 55000004
	ds_load_u16_d16 v86, v4 offset:11456                        ; da982cc0 56000004
	ds_load_u16_d16_hi v86, v4 offset:11600                     ; da9c2d50 56000004
	ds_load_u16_d16 v87, v4 offset:11744                        ; da982de0 57000004
	ds_load_u16_d16_hi v87, v4 offset:11888                     ; da9c2e70 57000004
	ds_load_u16_d16 v96, v1 offset:9728                         ; da982600 60000001
	ds_load_u16_d16_hi v96, v1 offset:9872                      ; da9c2690 60000001
	ds_load_u16_d16 v97, v1 offset:10016                        ; da982720 61000001
	ds_load_u16_d16_hi v97, v1 offset:10160                     ; da9c27b0 61000001
	ds_load_u16_d16 v98, v1 offset:10304                        ; da982840 62000001
	ds_load_u16_d16_hi v98, v1 offset:10448                     ; da9c28d0 62000001
	ds_load_u16_d16 v99, v1 offset:10592                        ; da982960 63000001
	ds_load_u16_d16_hi v99, v1 offset:10736                     ; da9c29f0 63000001
	ds_load_u16_d16 v100, v1 offset:10880                       ; da982a80 64000001
	ds_load_u16_d16_hi v100, v1 offset:11024                    ; da9c2b10 64000001
	ds_load_u16_d16 v101, v1 offset:11168                       ; da982ba0 65000001
	ds_load_u16_d16_hi v101, v1 offset:11312                    ; da9c2c30 65000001
	ds_load_u16_d16 v102, v1 offset:11456                       ; da982cc0 66000001
	ds_load_u16_d16_hi v102, v1 offset:11600                    ; da9c2d50 66000001
	ds_load_u16_d16 v103, v1 offset:11744                       ; da982de0 67000001
	ds_load_u16_d16_hi v103, v1 offset:11888                    ; da9c2e70 67000001
	ds_load_b64 v[104:105], v151 offset:2592                    ; d9d80a20 68000097
	ds_load_b64 v[106:107], v151 offset:2600                    ; d9d80a28 6a000097
	ds_load_b64 v[108:109], v151 offset:2608                    ; d9d80a30 6c000097
	ds_load_b64 v[110:111], v151 offset:2616                    ; d9d80a38 6e000097
	ds_load_b64 v[120:121], v151 offset:3872                    ; d9d80f20 78000097
	ds_load_b64 v[122:123], v151 offset:3880                    ; d9d80f28 7a000097
	ds_load_b64 v[124:125], v151 offset:3888                    ; d9d80f30 7c000097
	ds_load_b64 v[126:127], v151 offset:3896                    ; d9d80f38 7e000097
	ds_load_u16_d16 v128, v4 offset:12032                       ; da982f00 80000004
	ds_load_u16_d16_hi v128, v4 offset:12176                    ; da9c2f90 80000004
	ds_load_u16_d16 v129, v4 offset:12320                       ; da983020 81000004
	ds_load_u16_d16_hi v129, v4 offset:12464                    ; da9c30b0 81000004
	ds_load_u16_d16 v130, v4 offset:12608                       ; da983140 82000004
	ds_load_u16_d16_hi v130, v4 offset:12752                    ; da9c31d0 82000004
	ds_load_u16_d16 v131, v4 offset:12896                       ; da983260 83000004
	ds_load_u16_d16_hi v131, v4 offset:13040                    ; da9c32f0 83000004
	ds_load_u16_d16 v132, v4 offset:13184                       ; da983380 84000004
	ds_load_u16_d16_hi v132, v4 offset:13328                    ; da9c3410 84000004
	ds_load_u16_d16 v133, v4 offset:13472                       ; da9834a0 85000004
	ds_load_u16_d16_hi v133, v4 offset:13616                    ; da9c3530 85000004
	ds_load_u16_d16 v134, v4 offset:13760                       ; da9835c0 86000004
	ds_load_u16_d16_hi v134, v4 offset:13904                    ; da9c3650 86000004
	ds_load_u16_d16 v135, v4 offset:14048                       ; da9836e0 87000004
	ds_load_u16_d16_hi v135, v4 offset:14192                    ; da9c3770 87000004
	ds_load_u16_d16 v136, v1 offset:12032                       ; da982f00 88000001
	ds_load_u16_d16_hi v136, v1 offset:12176                    ; da9c2f90 88000001
	ds_load_u16_d16 v137, v1 offset:12320                       ; da983020 89000001
	ds_load_u16_d16_hi v137, v1 offset:12464                    ; da9c30b0 89000001
	ds_load_u16_d16 v138, v1 offset:12608                       ; da983140 8a000001
	ds_load_u16_d16_hi v138, v1 offset:12752                    ; da9c31d0 8a000001
	ds_load_u16_d16 v139, v1 offset:12896                       ; da983260 8b000001
	ds_load_u16_d16_hi v139, v1 offset:13040                    ; da9c32f0 8b000001
	ds_load_u16_d16 v140, v1 offset:13184                       ; da983380 8c000001
	ds_load_u16_d16_hi v140, v1 offset:13328                    ; da9c3410 8c000001
	ds_load_u16_d16 v141, v1 offset:13472                       ; da9834a0 8d000001
	ds_load_u16_d16_hi v141, v1 offset:13616                    ; da9c3530 8d000001
	ds_load_u16_d16 v142, v1 offset:13760                       ; da9835c0 8e000001
	ds_load_u16_d16_hi v142, v1 offset:13904                    ; da9c3650 8e000001
	ds_load_u16_d16 v143, v1 offset:14048                       ; da9836e0 8f000001
	ds_load_u16_d16_hi v143, v1 offset:14192                    ; da9c3770 8f000001
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[56:63], v[80:87], v[248:255] ; cc4040f8 1fe2a138
	v_wmma_f32_16x16x16_f16 v[44:51], v[72:79], v[80:87], v[44:51] ; cc40402c 1cb2a148
	s_waitcnt vmcnt(15)                                         ; bf893ff7
	v_cndmask_b32_e64 v28, 0, v116, s54                         ; d501001c 00dae880
	v_cndmask_b32_e64 v29, 0, v117, s54                         ; d501001d 00daea80
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	v_cndmask_b32_e64 v30, 0, v118, s54                         ; d501001e 00daec80
	v_cndmask_b32_e64 v31, 0, v119, s54                         ; d501001f 00daee80
	ds_store_b128 v2, v[28:31]                                  ; db7c0000 00001c02
	s_waitcnt vmcnt(13)                                         ; bf8937f7
	v_cndmask_b32_e64 v28, 0, v208, s9                          ; d501001c 0027a080
	v_cndmask_b32_e64 v29, 0, v209, s9                          ; d501001d 0027a280
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[200:207], v[56:63], v[96:103], v[200:207] ; cc4040c8 1f22c138
	v_wmma_f32_16x16x16_f16 v[184:191], v[72:79], v[96:103], v[184:191] ; cc4040b8 1ee2c148
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	v_cndmask_b32_e64 v30, 0, v20, s9                           ; d501001e 00262880
	v_cndmask_b32_e64 v31, 0, v21, s9                           ; d501001f 00262a80
	ds_store_b128 v17, v[28:31]                                 ; db7c0000 00001c11
	ds_store_b128 v71, v[176:179] offset:5120                   ; db7c1400 0000b047
	ds_store_b128 v15, v[180:183] offset:5120                   ; db7c1400 0000b40f
	ds_store_b128 v52, v[88:91] offset:5120                     ; db7c1400 00005834
	ds_store_b128 v64, v[92:95] offset:5120                     ; db7c1400 00005c40
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[56:57], v151                                  ; d9d80000 38000097
	ds_load_b64 v[58:59], v151 offset:8                         ; d9d80008 3a000097
	ds_load_b64 v[60:61], v151 offset:16                        ; d9d80010 3c000097
	ds_load_b64 v[62:63], v151 offset:24                        ; d9d80018 3e000097
	ds_load_b64 v[72:73], v151 offset:1280                      ; d9d80500 48000097
	ds_load_b64 v[74:75], v151 offset:1288                      ; d9d80508 4a000097
	ds_load_b64 v[76:77], v151 offset:1296                      ; d9d80510 4c000097
	ds_load_b64 v[78:79], v151 offset:1304                      ; d9d80518 4e000097
	ds_load_u16_d16 v80, v4 offset:5120                         ; da981400 50000004
	ds_load_u16_d16_hi v80, v4 offset:5264                      ; da9c1490 50000004
	ds_load_u16_d16 v81, v4 offset:5408                         ; da981520 51000004
	ds_load_u16_d16_hi v81, v4 offset:5552                      ; da9c15b0 51000004
	ds_load_u16_d16 v82, v4 offset:5696                         ; da981640 52000004
	ds_load_u16_d16_hi v82, v4 offset:5840                      ; da9c16d0 52000004
	ds_load_u16_d16 v83, v4 offset:5984                         ; da981760 53000004
	ds_load_u16_d16_hi v83, v4 offset:6128                      ; da9c17f0 53000004
	ds_load_u16_d16 v84, v4 offset:6272                         ; da981880 54000004
	ds_load_u16_d16_hi v84, v4 offset:6416                      ; da9c1910 54000004
	ds_load_u16_d16 v85, v4 offset:6560                         ; da9819a0 55000004
	ds_load_u16_d16_hi v85, v4 offset:6704                      ; da9c1a30 55000004
	ds_load_u16_d16 v86, v4 offset:6848                         ; da981ac0 56000004
	ds_load_u16_d16_hi v86, v4 offset:6992                      ; da9c1b50 56000004
	ds_load_u16_d16 v87, v4 offset:7136                         ; da981be0 57000004
	ds_load_u16_d16_hi v87, v4 offset:7280                      ; da9c1c70 57000004
	ds_load_u16_d16 v88, v1 offset:5120                         ; da981400 58000001
	ds_load_u16_d16_hi v88, v1 offset:5264                      ; da9c1490 58000001
	ds_load_u16_d16 v89, v1 offset:5408                         ; da981520 59000001
	ds_load_u16_d16_hi v89, v1 offset:5552                      ; da9c15b0 59000001
	ds_load_u16_d16 v90, v1 offset:5696                         ; da981640 5a000001
	ds_load_u16_d16_hi v90, v1 offset:5840                      ; da9c16d0 5a000001
	ds_load_u16_d16 v91, v1 offset:5984                         ; da981760 5b000001
	ds_load_u16_d16_hi v91, v1 offset:6128                      ; da9c17f0 5b000001
	ds_load_u16_d16 v92, v1 offset:6272                         ; da981880 5c000001
	ds_load_u16_d16_hi v92, v1 offset:6416                      ; da9c1910 5c000001
	ds_load_u16_d16 v93, v1 offset:6560                         ; da9819a0 5d000001
	ds_load_u16_d16_hi v93, v1 offset:6704                      ; da9c1a30 5d000001
	ds_load_u16_d16 v94, v1 offset:6848                         ; da981ac0 5e000001
	ds_load_u16_d16_hi v94, v1 offset:6992                      ; da9c1b50 5e000001
	ds_load_u16_d16 v95, v1 offset:7136                         ; da981be0 5f000001
	ds_load_u16_d16_hi v95, v1 offset:7280                      ; da9c1c70 5f000001
	ds_load_b64 v[96:97], v151 offset:32                        ; d9d80020 60000097
	ds_load_b64 v[98:99], v151 offset:40                        ; d9d80028 62000097
	ds_load_b64 v[100:101], v151 offset:48                      ; d9d80030 64000097
	ds_load_b64 v[102:103], v151 offset:56                      ; d9d80038 66000097
	ds_load_b64 v[112:113], v151 offset:1312                    ; d9d80520 70000097
	ds_load_b64 v[114:115], v151 offset:1320                    ; d9d80528 72000097
	ds_load_b64 v[116:117], v151 offset:1328                    ; d9d80530 74000097
	ds_load_b64 v[118:119], v151 offset:1336                    ; d9d80538 76000097
	ds_load_u16_d16 v152, v4 offset:7424                        ; da981d00 98000004
	ds_load_u16_d16_hi v152, v4 offset:7568                     ; da9c1d90 98000004
	ds_load_u16_d16 v153, v4 offset:7712                        ; da981e20 99000004
	ds_load_u16_d16_hi v153, v4 offset:7856                     ; da9c1eb0 99000004
	ds_load_u16_d16 v154, v4 offset:8000                        ; da981f40 9a000004
	ds_load_u16_d16_hi v154, v4 offset:8144                     ; da9c1fd0 9a000004
	ds_load_u16_d16 v155, v4 offset:8288                        ; da982060 9b000004
	ds_load_u16_d16_hi v155, v4 offset:8432                     ; da9c20f0 9b000004
	ds_load_u16_d16 v156, v4 offset:8576                        ; da982180 9c000004
	ds_load_u16_d16_hi v156, v4 offset:8720                     ; da9c2210 9c000004
	ds_load_u16_d16 v157, v4 offset:8864                        ; da9822a0 9d000004
	ds_load_u16_d16_hi v157, v4 offset:9008                     ; da9c2330 9d000004
	ds_load_u16_d16 v158, v4 offset:9152                        ; da9823c0 9e000004
	ds_load_u16_d16_hi v158, v4 offset:9296                     ; da9c2450 9e000004
	ds_load_u16_d16 v159, v4 offset:9440                        ; da9824e0 9f000004
	ds_load_u16_d16_hi v159, v4 offset:9584                     ; da9c2570 9f000004
	ds_load_u16_d16 v160, v1 offset:7424                        ; da981d00 a0000001
	ds_load_u16_d16_hi v160, v1 offset:7568                     ; da9c1d90 a0000001
	ds_load_u16_d16 v161, v1 offset:7712                        ; da981e20 a1000001
	ds_load_u16_d16_hi v161, v1 offset:7856                     ; da9c1eb0 a1000001
	ds_load_u16_d16 v162, v1 offset:8000                        ; da981f40 a2000001
	ds_load_u16_d16_hi v162, v1 offset:8144                     ; da9c1fd0 a2000001
	ds_load_u16_d16 v163, v1 offset:8288                        ; da982060 a3000001
	ds_load_u16_d16_hi v163, v1 offset:8432                     ; da9c20f0 a3000001
	ds_load_u16_d16 v164, v1 offset:8576                        ; da982180 a4000001
	ds_load_u16_d16_hi v164, v1 offset:8720                     ; da9c2210 a4000001
	ds_load_u16_d16 v165, v1 offset:8864                        ; da9822a0 a5000001
	ds_load_u16_d16_hi v165, v1 offset:9008                     ; da9c2330 a5000001
	ds_load_u16_d16 v166, v1 offset:9152                        ; da9823c0 a6000001
	ds_load_u16_d16_hi v166, v1 offset:9296                     ; da9c2450 a6000001
	ds_load_u16_d16 v167, v1 offset:9440                        ; da9824e0 a7000001
	ds_load_u16_d16_hi v167, v1 offset:9584                     ; da9c2570 a7000001
	v_wmma_f32_16x16x16_f16 v[248:255], v[104:111], v[128:135], v[248:255] ; cc4040f8 1fe30168
	v_wmma_f32_16x16x16_f16 v[44:51], v[120:127], v[128:135], v[44:51] ; cc40402c 1cb30178
	v_wmma_f32_16x16x16_f16 v[200:207], v[104:111], v[136:143], v[200:207] ; cc4040c8 1f231168
	v_wmma_f32_16x16x16_f16 v[184:191], v[120:127], v[136:143], v[184:191] ; cc4040b8 1ee31178
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_cndmask_b32_e64 v20, 0, v210, s54                         ; d5010014 00dba480
	v_cndmask_b32_e64 v21, 0, v211, s54                         ; d5010015 00dba680
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_cndmask_b32_e64 v22, 0, v10, s54                          ; d5010016 00da1480
	v_cndmask_b32_e64 v23, 0, v11, s54                          ; d5010017 00da1680
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_cndmask_b32_e64 v8, 0, v12, s9                            ; d5010008 00261880
	v_cndmask_b32_e64 v9, 0, v13, s9                            ; d5010009 00261a80
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_cndmask_b32_e64 v10, 0, v18, s9                           ; d501000a 00262480
	v_cndmask_b32_e64 v11, 0, v19, s9                           ; d501000b 00262680
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[56:63], v[80:87], v[248:255] ; cc4040f8 1fe2a138
	v_wmma_f32_16x16x16_f16 v[44:51], v[72:79], v[80:87], v[44:51] ; cc40402c 1cb2a148
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[200:207], v[56:63], v[88:95], v[200:207] ; cc4040c8 1f22b138
	v_wmma_f32_16x16x16_f16 v[184:191], v[72:79], v[88:95], v[184:191] ; cc4040b8 1ee2b148
	ds_store_b128 v2, v[20:23] offset:2560                      ; db7c0a00 00001402
	ds_store_b128 v17, v[8:11] offset:2560                      ; db7c0a00 00000811
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v71, v[24:27] offset:9728                     ; db7c2600 00001847
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v15, v[32:35] offset:9728                     ; db7c2600 0000200f
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v52, v[36:39] offset:9728                     ; db7c2600 00002434
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v64, v[40:43] offset:9728                     ; db7c2600 00002840
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v151 offset:2560                        ; d9d80a00 08000097
	ds_load_b64 v[10:11], v151 offset:2568                      ; d9d80a08 0a000097
	ds_load_b64 v[12:13], v151 offset:2576                      ; d9d80a10 0c000097
	ds_load_b64 v[14:15], v151 offset:2584                      ; d9d80a18 0e000097
	ds_load_b64 v[16:17], v151 offset:3840                      ; d9d80f00 10000097
	ds_load_b64 v[18:19], v151 offset:3848                      ; d9d80f08 12000097
	ds_load_b64 v[20:21], v151 offset:3856                      ; d9d80f10 14000097
	ds_load_b64 v[22:23], v151 offset:3864                      ; d9d80f18 16000097
	ds_load_u16_d16 v24, v4 offset:9728                         ; da982600 18000004
	ds_load_u16_d16_hi v24, v4 offset:9872                      ; da9c2690 18000004
	ds_load_u16_d16 v25, v4 offset:10016                        ; da982720 19000004
	ds_load_u16_d16_hi v25, v4 offset:10160                     ; da9c27b0 19000004
	ds_load_u16_d16 v26, v4 offset:10304                        ; da982840 1a000004
	ds_load_u16_d16_hi v26, v4 offset:10448                     ; da9c28d0 1a000004
	ds_load_u16_d16 v27, v4 offset:10592                        ; da982960 1b000004
	ds_load_u16_d16_hi v27, v4 offset:10736                     ; da9c29f0 1b000004
	ds_load_u16_d16 v28, v4 offset:10880                        ; da982a80 1c000004
	ds_load_u16_d16_hi v28, v4 offset:11024                     ; da9c2b10 1c000004
	ds_load_u16_d16 v29, v4 offset:11168                        ; da982ba0 1d000004
	ds_load_u16_d16_hi v29, v4 offset:11312                     ; da9c2c30 1d000004
	ds_load_u16_d16 v30, v4 offset:11456                        ; da982cc0 1e000004
	ds_load_u16_d16_hi v30, v4 offset:11600                     ; da9c2d50 1e000004
	ds_load_u16_d16 v31, v4 offset:11744                        ; da982de0 1f000004
	ds_load_u16_d16_hi v31, v4 offset:11888                     ; da9c2e70 1f000004
	ds_load_u16_d16 v32, v1 offset:9728                         ; da982600 20000001
	ds_load_u16_d16_hi v32, v1 offset:9872                      ; da9c2690 20000001
	ds_load_u16_d16 v33, v1 offset:10016                        ; da982720 21000001
	ds_load_u16_d16_hi v33, v1 offset:10160                     ; da9c27b0 21000001
	ds_load_u16_d16 v34, v1 offset:10304                        ; da982840 22000001
	ds_load_u16_d16_hi v34, v1 offset:10448                     ; da9c28d0 22000001
	ds_load_u16_d16 v35, v1 offset:10592                        ; da982960 23000001
	ds_load_u16_d16_hi v35, v1 offset:10736                     ; da9c29f0 23000001
	ds_load_u16_d16 v36, v1 offset:10880                        ; da982a80 24000001
	ds_load_u16_d16_hi v36, v1 offset:11024                     ; da9c2b10 24000001
	ds_load_u16_d16 v37, v1 offset:11168                        ; da982ba0 25000001
	ds_load_u16_d16_hi v37, v1 offset:11312                     ; da9c2c30 25000001
	ds_load_u16_d16 v38, v1 offset:11456                        ; da982cc0 26000001
	ds_load_u16_d16_hi v38, v1 offset:11600                     ; da9c2d50 26000001
	ds_load_u16_d16 v39, v1 offset:11744                        ; da982de0 27000001
	ds_load_u16_d16_hi v39, v1 offset:11888                     ; da9c2e70 27000001
	ds_load_b64 v[56:57], v151 offset:2592                      ; d9d80a20 38000097
	ds_load_b64 v[58:59], v151 offset:2600                      ; d9d80a28 3a000097
	ds_load_b64 v[60:61], v151 offset:2608                      ; d9d80a30 3c000097
	ds_load_b64 v[62:63], v151 offset:2616                      ; d9d80a38 3e000097
	ds_load_b64 v[64:65], v151 offset:3872                      ; d9d80f20 40000097
	ds_load_b64 v[66:67], v151 offset:3880                      ; d9d80f28 42000097
	ds_load_b64 v[68:69], v151 offset:3888                      ; d9d80f30 44000097
	ds_load_b64 v[70:71], v151 offset:3896                      ; d9d80f38 46000097
	ds_load_u16_d16 v72, v4 offset:12032                        ; da982f00 48000004
	ds_load_u16_d16_hi v72, v4 offset:12176                     ; da9c2f90 48000004
	ds_load_u16_d16 v73, v4 offset:12320                        ; da983020 49000004
	ds_load_u16_d16_hi v73, v4 offset:12464                     ; da9c30b0 49000004
	ds_load_u16_d16 v74, v4 offset:12608                        ; da983140 4a000004
	ds_load_u16_d16_hi v74, v4 offset:12752                     ; da9c31d0 4a000004
	ds_load_u16_d16 v75, v4 offset:12896                        ; da983260 4b000004
	ds_load_u16_d16_hi v75, v4 offset:13040                     ; da9c32f0 4b000004
	ds_load_u16_d16 v76, v4 offset:13184                        ; da983380 4c000004
	ds_load_u16_d16_hi v76, v4 offset:13328                     ; da9c3410 4c000004
	ds_load_u16_d16 v77, v4 offset:13472                        ; da9834a0 4d000004
	ds_load_u16_d16_hi v77, v4 offset:13616                     ; da9c3530 4d000004
	ds_load_u16_d16 v78, v4 offset:13760                        ; da9835c0 4e000004
	ds_load_u16_d16_hi v78, v4 offset:13904                     ; da9c3650 4e000004
	ds_load_u16_d16 v79, v4 offset:14048                        ; da9836e0 4f000004
	ds_load_u16_d16_hi v79, v4 offset:14192                     ; da9c3770 4f000004
	ds_load_u16_d16 v80, v1 offset:12032                        ; da982f00 50000001
	ds_load_u16_d16_hi v80, v1 offset:12176                     ; da9c2f90 50000001
	ds_load_u16_d16 v81, v1 offset:12320                        ; da983020 51000001
	ds_load_u16_d16_hi v81, v1 offset:12464                     ; da9c30b0 51000001
	ds_load_u16_d16 v82, v1 offset:12608                        ; da983140 52000001
	ds_load_u16_d16_hi v82, v1 offset:12752                     ; da9c31d0 52000001
	ds_load_u16_d16 v83, v1 offset:12896                        ; da983260 53000001
	ds_load_u16_d16_hi v83, v1 offset:13040                     ; da9c32f0 53000001
	ds_load_u16_d16 v84, v1 offset:13184                        ; da983380 54000001
	ds_load_u16_d16_hi v84, v1 offset:13328                     ; da9c3410 54000001
	ds_load_u16_d16 v85, v1 offset:13472                        ; da9834a0 55000001
	ds_load_u16_d16_hi v85, v1 offset:13616                     ; da9c3530 55000001
	ds_load_u16_d16 v86, v1 offset:13760                        ; da9835c0 56000001
	ds_load_u16_d16_hi v86, v1 offset:13904                     ; da9c3650 56000001
	ds_load_u16_d16 v87, v1 offset:14048                        ; da9836e0 57000001
	ds_load_u16_d16_hi v87, v1 offset:14192                     ; da9c3770 57000001
	v_wmma_f32_16x16x16_f16 v[248:255], v[96:103], v[152:159], v[248:255] ; cc4040f8 1fe33160
	v_wmma_f32_16x16x16_f16 v[44:51], v[112:119], v[152:159], v[44:51] ; cc40402c 1cb33170
	v_wmma_f32_16x16x16_f16 v[200:207], v[96:103], v[160:167], v[200:207] ; cc4040c8 1f234160
	v_wmma_f32_16x16x16_f16 v[184:191], v[112:119], v[160:167], v[184:191] ; cc4040b8 1ee34170
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[8:15], v[24:31], v[248:255] ; cc4040f8 1fe23108
	v_wmma_f32_16x16x16_f16 v[44:51], v[16:23], v[24:31], v[44:51] ; cc40402c 1cb23110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_and_b32_e32 v149, -16, v149                               ; 372b2ad0
	v_lshlrev_b32_e32 v150, 2, v150                             ; 312d2c82
	s_lshl_b32 s47, s47, 10                                     ; 842f8a2f
	v_wmma_f32_16x16x16_f16 v[200:207], v[8:15], v[32:39], v[200:207] ; cc4040c8 1f224108
	v_wmma_f32_16x16x16_f16 v[184:191], v[16:23], v[32:39], v[184:191] ; cc4040b8 1ee24110
	s_add_u32 s59, s47, s13                                     ; 803b0d2f
	v_lshlrev_b32_e32 v129, 4, v149                             ; 31032a84
	v_wmma_f32_16x16x16_f16 v[248:255], v[56:63], v[72:79], v[248:255] ; cc4040f8 1fe29138
	s_lshr_b32 s59, s59, 2                                      ; 853b823b
	s_add_u32 s60, s47, s50                                     ; 803c322f
	v_wmma_f32_16x16x16_f16 v[44:51], v[64:71], v[72:79], v[44:51] ; cc40402c 1cb29140
	v_add_lshl_u32 v128, s59, v149, 4                           ; d6470080 02132a3b
	v_lshl_add_u32 v130, s59, 4, v129                           ; d6460082 0605083b
	s_lshr_b32 s60, s60, 2                                      ; 853c823c
	s_addk_i32 s47, 0x400                                       ; b7af0400
	v_lshl_add_u32 v132, s60, 4, v129                           ; d6460084 0605083c
	v_add_lshl_u32 v131, s60, v149, 4                           ; d6470083 02132a3c
	v_add_nc_u32_e32 v128, v128, v150                           ; 4b012d80
	s_add_u32 s13, s47, s13                                     ; 800d0d2f
	v_add_nc_u32_e32 v130, v130, v150                           ; 4b052d82
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	v_add_nc_u32_e32 v132, v132, v150                           ; 4b092d84
	v_add_nc_u32_e32 v131, v131, v150                           ; 4b072d83
	v_add_lshl_u32 v133, s13, v149, 4                           ; d6470085 02132a0d
	s_add_u32 s47, s47, s50                                     ; 802f322f
	v_wmma_f32_16x16x16_f16 v[200:207], v[56:63], v[80:87], v[200:207] ; cc4040c8 1f22a138
	v_wmma_f32_16x16x16_f16 v[184:191], v[64:71], v[80:87], v[184:191] ; cc4040b8 1ee2a140
	v_lshl_add_u32 v134, s13, 4, v129                           ; d6460086 0605080d
	s_lshr_b32 s47, s47, 2                                      ; 852f822f
	v_add_nc_u32_e32 v133, v133, v150                           ; 4b0b2d85
	v_add_lshl_u32 v149, s47, v149, 4                           ; d6470095 02132a2f
	v_lshl_add_u32 v129, s47, 4, v129                           ; d6460081 0605082f
	v_add_nc_u32_e32 v134, v134, v150                           ; 4b0d2d86
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_add_nc_u32_e32 v149, v149, v150                           ; 4b2b2d95
	v_add_nc_u32_e32 v129, v129, v150                           ; 4b032d81
	ds_store_2addr_stride64_b32 v128, v248, v249 offset1:2      ; d83c0200 00f9f880
	ds_store_2addr_stride64_b32 v130, v250, v251 offset0:4 offset1:6 ; d83c0604 00fbfa82
	ds_store_2addr_stride64_b32 v130, v252, v253 offset0:8 offset1:10 ; d83c0a08 00fdfc82
	ds_store_2addr_stride64_b32 v130, v254, v255 offset0:12 offset1:14 ; d83c0e0c 00fffe82
	ds_store_2addr_stride64_b32 v131, v200, v201 offset1:2      ; d83c0200 00c9c883
	ds_store_2addr_stride64_b32 v132, v202, v203 offset0:4 offset1:6 ; d83c0604 00cbca84
	ds_store_2addr_stride64_b32 v132, v204, v205 offset0:8 offset1:10 ; d83c0a08 00cdcc84
	ds_store_2addr_stride64_b32 v132, v206, v207 offset0:12 offset1:14 ; d83c0e0c 00cfce84
	ds_store_2addr_stride64_b32 v133, v44, v45 offset1:2        ; d83c0200 002d2c85
	ds_store_2addr_stride64_b32 v134, v46, v47 offset0:4 offset1:6 ; d83c0604 002f2e86
	ds_store_2addr_stride64_b32 v134, v48, v49 offset0:8 offset1:10 ; d83c0a08 00313086
	ds_store_2addr_stride64_b32 v134, v50, v51 offset0:12 offset1:14 ; d83c0e0c 00333286
	ds_store_2addr_stride64_b32 v149, v184, v185 offset1:2      ; d83c0200 00b9b895
	ds_store_2addr_stride64_b32 v129, v186, v187 offset0:4 offset1:6 ; d83c0604 00bbba81
	ds_store_2addr_stride64_b32 v129, v188, v189 offset0:8 offset1:10 ; d83c0a08 00bdbc81
	ds_store_2addr_stride64_b32 v129, v190, v191 offset0:12 offset1:14 ; d83c0e0c 00bfbe81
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
