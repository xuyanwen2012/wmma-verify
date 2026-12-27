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
	s_cbranch_scc0 BB16                                         ; bfa10bae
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
	v_add_nc_u32_e32 v5, 1, v5                                  ; 4a0a0a81
	v_add_lshl_u32 v113, v113, v111, 3                          ; d6470071 020edf71
	v_add_lshl_u32 v112, v112, v111, 3                          ; d6470070 020edf70
	v_lshrrev_b32_e32 v124, 2, v123                             ; 32f8f682
	v_and_b32_e32 v123, 3, v123                                 ; 36f6f683
	v_lshrrev_b32_e32 v121, 2, v120                             ; 32f2f082
	v_and_b32_e32 v120, 3, v120                                 ; 36f0f083
	v_lshrrev_b32_e32 v130, 2, v129                             ; 33050282
	v_and_b32_e32 v129, 3, v129                                 ; 37030283
	v_lshrrev_b32_e32 v127, 2, v126                             ; 32fefc82
	v_cmp_gt_u32_e64 s43, s9, v5                                ; d44c002b 00020a09
	v_mul_lo_u32 v124, v124, s18                                ; d72c007c 0000257c
	v_mul_lo_u32 v121, v121, s18                                ; d72c0079 00002579
	v_mul_lo_u32 v127, v127, s18                                ; d72c007f 0000257f
	s_and_b32 vcc_lo, s43, vcc_lo                               ; 8b6a6a2b
	v_add_lshl_u32 v125, v124, v41, 2                           ; d647007d 020a537c
	v_add_lshl_u32 v124, v124, v39, 2                           ; d647007c 020a4f7c
	v_mul_lo_u32 v130, v130, s18                                ; d72c0082 00002582
	v_dual_cndmask_b32 v3, 0, v3 :: v_dual_and_b32 v126, 3, v126 ; ca640680 037efc83
	v_dual_cndmask_b32 v132, 0, v5 :: v_dual_add_nc_u32 v19, 1, v19 ; ca600a80 84122681
	v_add_lshl_u32 v122, v121, v34, 2                           ; d647007a 020a4579
	v_add_lshl_u32 v121, v121, v32, 2                           ; d6470079 020a4179
	v_add_lshl_u32 v125, v125, v123, 3                          ; d647007d 020ef77d
	v_add_lshl_u32 v124, v124, v123, 3                          ; d647007c 020ef77c
	v_add_lshl_u32 v128, v127, v57, 2                           ; d6470080 020a737f
	v_add_lshl_u32 v127, v127, v55, 2                           ; d647007f 020a6f7f
	v_cmp_gt_u32_e64 s9, s9, v19                                ; d44c0009 00022609
	s_and_b32 s22, s9, s22                                      ; 8b161609
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v18, 0, v18, s22                          ; d5010012 005a2480
	v_cndmask_b32_e64 v133, 0, v19, s22                         ; d5010085 005a2680
	s_clause 0x3                                                ; bf850003
	image_load v[134:135], [v3, v132, v13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00088603 00000d84
	image_load v[136:137], [v3, v132, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00088803 00000e84
	image_load v[138:139], [v18, v133, v27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00088a12 00001b85
	image_load v[140:141], [v18, v133, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00088c12 00001c85
	v_add_lshl_u32 v131, v130, v69, 2                           ; d6470083 020a8b82
	v_add_lshl_u32 v130, v130, v67, 2                           ; d6470082 020a8782
	v_add_lshl_u32 v122, v122, v120, 3                          ; d647007a 020ef17a
	v_add_nc_u32_e32 v142, s31, v30                             ; 4b1c3c1f
	v_add_lshl_u32 v121, v121, v120, 3                          ; d6470079 020ef179
	v_add_lshl_u32 v128, v128, v126, 3                          ; d6470080 020efd80
	v_add_lshl_u32 v127, v127, v126, 3                          ; d647007f 020efd7f
	v_add_lshl_u32 v131, v131, v129, 3                          ; d6470083 020f0383
	v_add_lshl_u32 v130, v130, v129, 3                          ; d6470082 020f0382
	v_lshrrev_b32_e32 v143, 2, v142                             ; 331f1c82
	v_and_b32_e32 v142, 3, v142                                 ; 371d1c83
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v143, v143, s18                                ; d72c008f 0000258f
	v_add_lshl_u32 v144, v143, v34, 2                           ; d6470090 020a458f
	v_add_lshl_u32 v143, v143, v32, 2                           ; d647008f 020a418f
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v144, v144, v142, 3                          ; d6470090 020f1d90
	v_add_lshl_u32 v143, v143, v142, 3                          ; d647008f 020f1d8f
	s_clause 0x1a                                               ; bf85001a
	buffer_load_b64 v[150:151], v68, s[24:27], 0 offen          ; e0540000 80469644
	buffer_load_b64 v[152:153], v80, s[24:27], 0 offen          ; e0540000 80469850
	buffer_load_b64 v[154:155], v79, s[24:27], 0 offen          ; e0540000 80469a4f
	buffer_load_b64 v[156:157], v83, s[24:27], 0 offen          ; e0540000 80469c53
	buffer_load_b64 v[158:159], v82, s[24:27], 0 offen          ; e0540000 80469e52
	buffer_load_b64 v[80:81], v86, s[24:27], 0 offen            ; e0540000 80465056
	buffer_load_b64 v[82:83], v85, s[24:27], 0 offen            ; e0540000 80465255
	buffer_load_b64 v[84:85], v89, s[24:27], 0 offen            ; e0540000 80465459
	buffer_load_b64 v[86:87], v88, s[24:27], 0 offen            ; e0540000 80465658
	buffer_load_b64 v[160:161], v104, s[24:27], 0 offen         ; e0540000 8046a068
	buffer_load_b64 v[162:163], v103, s[24:27], 0 offen         ; e0540000 8046a267
	buffer_load_b64 v[164:165], v107, s[24:27], 0 offen         ; e0540000 8046a46b
	buffer_load_b64 v[166:167], v106, s[24:27], 0 offen         ; e0540000 8046a66a
	buffer_load_b64 v[104:105], v110, s[24:27], 0 offen         ; e0540000 8046686e
	buffer_load_b64 v[106:107], v109, s[24:27], 0 offen         ; e0540000 80466a6d
	buffer_load_b64 v[108:109], v113, s[24:27], 0 offen         ; e0540000 80466c71
	buffer_load_b64 v[110:111], v112, s[24:27], 0 offen         ; e0540000 80466e70
	buffer_load_b64 v[168:169], v122, s[24:27], 0 offen         ; e0540000 8046a87a
	buffer_load_b64 v[170:171], v121, s[24:27], 0 offen         ; e0540000 8046aa79
	buffer_load_b64 v[120:121], v125, s[24:27], 0 offen         ; e0540000 8046787d
	buffer_load_b64 v[122:123], v124, s[24:27], 0 offen         ; e0540000 80467a7c
	buffer_load_b64 v[172:173], v128, s[24:27], 0 offen         ; e0540000 8046ac80
	buffer_load_b64 v[174:175], v127, s[24:27], 0 offen         ; e0540000 8046ae7f
	buffer_load_b64 v[124:125], v131, s[24:27], 0 offen         ; e0540000 80467c83
	buffer_load_b64 v[126:127], v130, s[24:27], 0 offen         ; e0540000 80467e82
	buffer_load_b64 v[128:129], v144, s[24:27], 0 offen         ; e0540000 80468090
	buffer_load_b64 v[130:131], v143, s[24:27], 0 offen         ; e0540000 8046828f
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v17, 5, v17, v16                              ; d60b0011 04422285
	v_mad_u32_u24 v29, 9, v30, v29                              ; d60b001d 04763c89
	v_mad_u32_u24 v52, 9, v53, v52                              ; d60b0034 04d26a89
	v_mad_u32_u24 v15, 9, v37, v15                              ; d60b000f 043e4a89
	v_mad_u32_u24 v64, 9, v65, v64                              ; d60b0040 05028289
	v_mbcnt_lo_u32_b32 v145, -1, 0                              ; d71f0091 000100c1
	s_bfe_u32 s44, s13, 0x40015                                 ; 932cff0d 00040015
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_lshlrev_b32_e32 v17, 4, v17                               ; 30222284
	v_lshlrev_b32_e32 v29, 4, v29                               ; 303a3a84
	v_lshlrev_b32_e32 v52, 4, v52                               ; 30686884
	s_mul_i32 s45, s44, 0xa00                                   ; 962dff2c 00000a00
	v_lshlrev_b32_e32 v15, 4, v15                               ; 301e1e84
	s_waitcnt vmcnt(53)                                         ; bf89d7f7
	v_cndmask_b32_e64 v176, 0, v6, s19                          ; d50100b0 004e0c80
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_lshlrev_b32_e32 v64, 4, v64                               ; 30808084
	v_cndmask_b32_e64 v177, 0, v7, s19                          ; d50100b1 004e0e80
	v_and_b32_e32 v146, 15, v145                                ; 3725228f
	s_waitcnt vmcnt(52)                                         ; bf89d3f7
	v_cndmask_b32_e64 v178, 0, v8, s19                          ; d50100b2 004e1080
	v_cndmask_b32_e64 v179, 0, v9, s19                          ; d50100b3 004e1280
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870159
	s_lshr_b32 s46, s13, 3                                      ; 852e830d
	s_add_u32 s47, s13, 16                                      ; 802f900d
	v_lshlrev_b32_e32 v148, 1, v146                             ; 31292481
	v_mad_u32_u24 v147, 0x50, v146, s45                         ; d60b0093 00b724ff 00000050
	s_lshr_b32 s48, s47, 3                                      ; 8530832f
	v_lshl_add_u32 v149, s46, 4, v148                           ; d6460095 0651082e
	v_lshl_add_u32 v148, s48, 4, v148                           ; d6460094 06510830
	ds_store_b128 v2, v[176:179]                                ; db7c0000 0000b002
	s_waitcnt vmcnt(51)                                         ; bf89cff7
	v_cndmask_b32_e64 v176, 0, v20, s28                         ; d50100b0 00722880
	v_cndmask_b32_e64 v177, 0, v21, s28                         ; d50100b1 00722a80
	s_waitcnt vmcnt(50)                                         ; bf89cbf7
	v_cndmask_b32_e64 v178, 0, v22, s28                         ; d50100b2 00722c80
	v_cndmask_b32_e64 v179, 0, v23, s28                         ; d50100b3 00722e80
	ds_store_b128 v17, v[176:179]                               ; db7c0000 0000b011
	s_waitcnt vmcnt(48)                                         ; bf89c3f7
	ds_store_b128 v29, v[44:47] offset:5120                     ; db7c1400 00002c1d
	s_waitcnt vmcnt(46)                                         ; bf89bbf7
	ds_store_b128 v15, v[48:51] offset:5120                     ; db7c1400 0000300f
	s_waitcnt vmcnt(44)                                         ; bf89b3f7
	ds_store_b128 v52, v[60:63] offset:5120                     ; db7c1400 00003c34
	v_add_nc_u32_e32 v176, s31, v37                             ; 4b604a1f
	v_dual_mov_b32 v4, v149 :: v_dual_mov_b32 v1, v148          ; ca100195 04000194
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v177, 2, v176                             ; 33636082
	v_and_b32_e32 v176, 3, v176                                 ; 37616083
	v_mul_lo_u32 v177, v177, s18                                ; d72c00b1 000025b1
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_add_lshl_u32 v178, v177, v41, 2                           ; d64700b2 020a53b1
	s_waitcnt vmcnt(43)                                         ; bf89aff7
	v_dual_mov_b32 v148, v72 :: v_dual_mov_b32 v149, v73        ; ca100148 94940149
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v64, v[148:151] offset:5120                   ; db7c1400 00009440
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[184:185], v147                                ; d9d80000 b8000093
	ds_load_b64 v[186:187], v147 offset:8                       ; d9d80008 ba000093
	ds_load_b64 v[188:189], v147 offset:16                      ; d9d80010 bc000093
	ds_load_b64 v[190:191], v147 offset:24                      ; d9d80018 be000093
	ds_load_b64 v[192:193], v147 offset:1280                    ; d9d80500 c0000093
	ds_load_b64 v[194:195], v147 offset:1288                    ; d9d80508 c2000093
	ds_load_b64 v[196:197], v147 offset:1296                    ; d9d80510 c4000093
	ds_load_b64 v[198:199], v147 offset:1304                    ; d9d80518 c6000093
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
	ds_load_b64 v[216:217], v147 offset:32                      ; d9d80020 d8000093
	ds_load_b64 v[218:219], v147 offset:40                      ; d9d80028 da000093
	ds_load_b64 v[220:221], v147 offset:48                      ; d9d80030 dc000093
	ds_load_b64 v[222:223], v147 offset:56                      ; d9d80038 de000093
	ds_load_b64 v[224:225], v147 offset:1312                    ; d9d80520 e0000093
	ds_load_b64 v[226:227], v147 offset:1320                    ; d9d80528 e2000093
	ds_load_b64 v[228:229], v147 offset:1328                    ; d9d80530 e4000093
	ds_load_b64 v[230:231], v147 offset:1336                    ; d9d80538 e6000093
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
	ds_store_b128 v29, v[152:155] offset:9728                   ; db7c2600 0000981d
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	ds_store_b128 v15, v[156:159] offset:9728                   ; db7c2600 00009c0f
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	ds_store_b128 v52, v[80:83] offset:9728                     ; db7c2600 00005034
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v64, v[84:87] offset:9728                     ; db7c2600 00005440
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[80:81], v147 offset:2560                      ; d9d80a00 50000093
	ds_load_b64 v[82:83], v147 offset:2568                      ; d9d80a08 52000093
	ds_load_b64 v[84:85], v147 offset:2576                      ; d9d80a10 54000093
	ds_load_b64 v[86:87], v147 offset:2584                      ; d9d80a18 56000093
	ds_load_b64 v[152:153], v147 offset:3840                    ; d9d80f00 98000093
	ds_load_b64 v[154:155], v147 offset:3848                    ; d9d80f08 9a000093
	ds_load_b64 v[156:157], v147 offset:3856                    ; d9d80f10 9c000093
	ds_load_b64 v[158:159], v147 offset:3864                    ; d9d80f18 9e000093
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
	ds_load_b64 v[6:7], v147 offset:2592                        ; d9d80a20 06000093
	ds_load_b64 v[8:9], v147 offset:2600                        ; d9d80a28 08000093
	ds_load_b64 v[10:11], v147 offset:2608                      ; d9d80a30 0a000093
	ds_load_b64 v[20:21], v147 offset:2616                      ; d9d80a38 14000093
	ds_load_b64 v[22:23], v147 offset:3872                      ; d9d80f20 16000093
	ds_load_b64 v[24:25], v147 offset:3880                      ; d9d80f28 18000093
	ds_load_b64 v[42:43], v147 offset:3888                      ; d9d80f30 2a000093
	ds_load_b64 v[58:59], v147 offset:3896                      ; d9d80f38 3a000093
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
	ds_load_u16_d16 v38, v4 offset:14048                        ; da9836e0 26000004
	ds_load_u16_d16_hi v38, v4 offset:14192                     ; da9c3770 26000004
	v_wmma_f32_16x16x16_f16 v[248:255], v[216:223], v[232:239], v[248:255] ; cc4040f8 1fe3d1d8
	v_wmma_f32_16x16x16_f16 v[44:51], v[224:231], v[232:239], v[44:51] ; cc40402c 1cb3d1e0
	ds_load_u16_d16 v232, v1 offset:12032                       ; da982f00 e8000001
	ds_load_u16_d16_hi v232, v1 offset:12176                    ; da9c2f90 e8000001
	ds_load_u16_d16 v233, v1 offset:12320                       ; da983020 e9000001
	ds_load_u16_d16_hi v233, v1 offset:12464                    ; da9c30b0 e9000001
	ds_load_u16_d16 v234, v1 offset:12608                       ; da983140 ea000001
	ds_load_u16_d16_hi v234, v1 offset:12752                    ; da9c31d0 ea000001
	ds_load_u16_d16 v235, v1 offset:12896                       ; da983260 eb000001
	ds_load_u16_d16_hi v235, v1 offset:13040                    ; da9c32f0 eb000001
	ds_load_u16_d16 v236, v1 offset:13184                       ; da983380 ec000001
	ds_load_u16_d16_hi v236, v1 offset:13328                    ; da9c3410 ec000001
	ds_load_u16_d16 v237, v1 offset:13472                       ; da9834a0 ed000001
	ds_load_u16_d16_hi v237, v1 offset:13616                    ; da9c3530 ed000001
	ds_load_u16_d16 v238, v1 offset:13760                       ; da9835c0 ee000001
	ds_load_u16_d16_hi v238, v1 offset:13904                    ; da9c3650 ee000001
	ds_load_u16_d16 v239, v1 offset:14048                       ; da9836e0 ef000001
	ds_load_u16_d16_hi v239, v1 offset:14192                    ; da9c3770 ef000001
	v_wmma_f32_16x16x16_f16 v[200:207], v[216:223], v[240:247], v[200:207] ; cc4040c8 1f23e1d8
	v_wmma_f32_16x16x16_f16 v[184:191], v[224:231], v[240:247], v[184:191] ; cc4040b8 1ee3e1e0
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[80:87], v[192:199], v[248:255] ; cc4040f8 1fe38150
	v_cndmask_b32_e64 v60, 0, v70, s15                          ; d501003c 003e8c80
	v_cndmask_b32_e64 v61, 0, v71, s15                          ; d501003d 003e8e80
	v_cndmask_b32_e64 v62, 0, v96, s15                          ; d501003e 003ec080
	v_cndmask_b32_e64 v63, 0, v97, s15                          ; d501003f 003ec280
	v_wmma_f32_16x16x16_f16 v[44:51], v[152:159], v[192:199], v[44:51] ; cc40402c 1cb38198
	ds_store_b128 v2, v[60:63]                                  ; db7c0000 00003c02
	v_cndmask_b32_e64 v60, 0, v98, s23                          ; d501003c 005ec480
	v_cndmask_b32_e64 v61, 0, v99, s23                          ; d501003d 005ec680
	v_cndmask_b32_e64 v62, 0, v100, s23                         ; d501003e 005ec880
	v_cndmask_b32_e64 v63, 0, v101, s23                         ; d501003f 005eca80
	v_mov_b32_e32 v40, v13                                      ; 7e50030d
	s_waitcnt lgkmcnt(31)                                       ; bf89fdf7
	v_mov_b16_e32 v54.l, v12.l                                  ; 7e6c390c
	v_wmma_f32_16x16x16_f16 v[200:207], v[80:87], v[208:215], v[200:207] ; cc4040c8 1f23a150
	v_mov_b16_e32 v56.l, v12.h                                  ; 7e70398c
	v_dual_mov_b32 v12, v20 :: v_dual_mov_b32 v13, v21          ; ca100114 0c0c0115
	v_wmma_f32_16x16x16_f16 v[184:191], v[152:159], v[208:215], v[184:191] ; cc4040b8 1ee3a198
	ds_store_b128 v17, v[60:63]                                 ; db7c0000 00003c11
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v29, v[160:163] offset:5120                   ; db7c1400 0000a01d
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v15, v[164:167] offset:5120                   ; db7c1400 0000a40f
	v_mov_b32_e32 v20, v27                                      ; 7e28031b
	v_dual_mov_b32 v60, v29 :: v_dual_mov_b32 v21, v28          ; ca10011d 3c14011c
	s_waitcnt lgkmcnt(30)                                       ; bf89fde7
	v_mov_b16_e32 v61.l, v26.l                                  ; 7e7a391a
	v_mov_b16_e32 v62.l, v26.h                                  ; 7e7c399a
	v_dual_mov_b32 v26, v42 :: v_dual_mov_b32 v27, v43          ; ca10012a 1a1a012b
	v_dual_mov_b32 v28, v58 :: v_dual_mov_b32 v29, v59          ; ca10013a 1c1c013b
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v52, v[104:107] offset:5120                   ; db7c1400 00006834
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	ds_store_b128 v64, v[108:111] offset:5120                   ; db7c1400 00006c40
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[80:81], v147                                  ; d9d80000 50000093
	ds_load_b64 v[82:83], v147 offset:8                         ; d9d80008 52000093
	ds_load_b64 v[84:85], v147 offset:16                        ; d9d80010 54000093
	ds_load_b64 v[86:87], v147 offset:24                        ; d9d80018 56000093
	ds_load_b64 v[96:97], v147 offset:1280                      ; d9d80500 60000093
	ds_load_b64 v[98:99], v147 offset:1288                      ; d9d80508 62000093
	ds_load_b64 v[100:101], v147 offset:1296                    ; d9d80510 64000093
	ds_load_b64 v[102:103], v147 offset:1304                    ; d9d80518 66000093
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
	ds_load_b64 v[160:161], v147 offset:32                      ; d9d80020 a0000093
	ds_load_b64 v[162:163], v147 offset:40                      ; d9d80028 a2000093
	ds_load_b64 v[164:165], v147 offset:48                      ; d9d80030 a4000093
	ds_load_b64 v[166:167], v147 offset:56                      ; d9d80038 a6000093
	ds_load_b64 v[192:193], v147 offset:1312                    ; d9d80520 c0000093
	ds_load_b64 v[194:195], v147 offset:1320                    ; d9d80528 c2000093
	ds_load_b64 v[196:197], v147 offset:1328                    ; d9d80530 c4000093
	ds_load_b64 v[198:199], v147 offset:1336                    ; d9d80538 c6000093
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
	v_mov_b32_e32 v225, v16                                     ; 7fc20310
	v_mov_b32_e32 v227, v31                                     ; 7fc6031f
	v_mov_b32_e32 v229, v35                                     ; 7fca0323
	ds_load_u16_d16_hi v223, v1 offset:9584                     ; da9c2570 df000001
	v_mov_b32_e32 v231, v38                                     ; 7fce0326
	v_dual_mov_b32 v228, v33 :: v_dual_add_nc_u32 v63, s31, v53 ; ca200121 e43e6a1f
	v_pack_b32_f16 v224, v54.l, v56.l                           ; d71100e0 00027136
	v_pack_b32_f16 v226, v61.l, v62.l                           ; d71100e2 00027d3d
	v_add_lshl_u32 v178, v178, v176, 3                          ; d64700b2 020f61b2
	v_add_lshl_u32 v177, v177, v39, 2                           ; d64700b1 020a4fb1
	v_add_nc_u32_e32 v70, s31, v65                              ; 4a8c821f
	v_lshrrev_b32_e32 v66, 2, v63                               ; 32847e82
	v_dual_mov_b32 v230, v36 :: v_dual_and_b32 v63, 3, v63      ; ca240124 e63e7e83
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1) ; bf8700d1
	v_wmma_f32_16x16x16_f16 v[44:51], v[22:29], v[224:231], v[44:51] ; cc40402c 1cb3c116
	v_wmma_f32_16x16x16_f16 v[248:255], v[6:13], v[224:231], v[248:255] ; cc4040f8 1fe3c106
	v_add_lshl_u32 v177, v177, v176, 3                          ; d64700b1 020f61b1
	v_lshrrev_b32_e32 v71, 2, v70                               ; 328e8c82
	v_mul_lo_u32 v66, v66, s18                                  ; d72c0042 00002542
	v_add_lshl_u32 v68, v66, v57, 2                             ; d6470044 020a7342
	v_add_lshl_u32 v66, v66, v55, 2                             ; d6470042 020a6f42
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v68, v68, v63, 3                             ; d6470044 020e7f44
	v_add_lshl_u32 v66, v66, v63, 3                             ; d6470042 020e7f42
	s_clause 0x3                                                ; bf850003
	image_load v[42:43], [v3, v132, v74], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00082a03 00004a84
	image_load v[58:59], [v3, v132, v75], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00083a03 00004b84
	image_load v[62:63], [v18, v133, v76], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00083e12 00004c85
	image_load v[78:79], [v18, v133, v77], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00084e12 00004d85
	v_and_b32_e32 v70, 3, v70                                   ; 368c8c83
	s_movk_i32 s49, 0xa0                                        ; b03100a0
	v_mul_lo_u32 v71, v71, s18                                  ; d72c0047 00002547
	v_add_nc_u32_e32 v91, s49, v37                              ; 4ab64a31
	v_add_nc_u32_e32 v73, s49, v30                              ; 4a923c31
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_lshrrev_b32_e32 v92, 2, v91                               ; 32b8b682
	v_and_b32_e32 v91, 3, v91                                   ; 36b6b683
	v_lshrrev_b32_e32 v88, 2, v73                               ; 32b09282
	v_and_b32_e32 v73, 3, v73                                   ; 36929283
	v_add_lshl_u32 v72, v71, v69, 2                             ; d6470048 020a8b47
	v_add_lshl_u32 v71, v71, v67, 2                             ; d6470047 020a8747
	v_mul_lo_u32 v92, v92, s18                                  ; d72c005c 0000255c
	v_mul_lo_u32 v88, v88, s18                                  ; d72c0058 00002558
	v_add_lshl_u32 v72, v72, v70, 3                             ; d6470048 020e8d48
	v_add_lshl_u32 v71, v71, v70, 3                             ; d6470047 020e8d47
	v_add_lshl_u32 v112, v92, v41, 2                            ; d6470070 020a535c
	v_add_lshl_u32 v92, v92, v39, 2                             ; d647005c 020a4f5c
	v_add_lshl_u32 v89, v88, v34, 2                             ; d6470059 020a4558
	v_add_lshl_u32 v88, v88, v32, 2                             ; d6470058 020a4158
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_add_lshl_u32 v112, v112, v91, 3                           ; d6470070 020eb770
	v_add_lshl_u32 v92, v92, v91, 3                             ; d647005c 020eb75c
	v_add_lshl_u32 v89, v89, v73, 3                             ; d6470059 020e9359
	v_add_lshl_u32 v88, v88, v73, 3                             ; d6470058 020e9358
	s_clause 0x9                                                ; bf850009
	buffer_load_b64 v[148:149], v178, s[24:27], 0 offen         ; e0540000 804694b2
	buffer_load_b64 v[150:151], v177, s[24:27], 0 offen         ; e0540000 804696b1
	buffer_load_b64 v[176:177], v68, s[24:27], 0 offen          ; e0540000 8046b044
	buffer_load_b64 v[178:179], v66, s[24:27], 0 offen          ; e0540000 8046b242
	buffer_load_b64 v[180:181], v72, s[24:27], 0 offen          ; e0540000 8046b448
	buffer_load_b64 v[182:183], v71, s[24:27], 0 offen          ; e0540000 8046b647
	buffer_load_b64 v[224:225], v89, s[24:27], 0 offen          ; e0540000 8046e059
	buffer_load_b64 v[226:227], v88, s[24:27], 0 offen          ; e0540000 8046e258
	buffer_load_b64 v[228:229], v112, s[24:27], 0 offen         ; e0540000 8046e470
	buffer_load_b64 v[230:231], v92, s[24:27], 0 offen          ; e0540000 8046e65c
	v_wmma_f32_16x16x16_f16 v[200:207], v[6:13], v[232:239], v[200:207] ; cc4040c8 1f23d106
	v_wmma_f32_16x16x16_f16 v[184:191], v[22:29], v[232:239], v[184:191] ; cc4040b8 1ee3d116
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
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	ds_store_b128 v60, v[168:171] offset:9728                   ; db7c2600 0000a83c
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	ds_store_b128 v15, v[120:123] offset:9728                   ; db7c2600 0000780f
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v52, v[172:175] offset:9728                   ; db7c2600 0000ac34
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v64, v[124:127] offset:9728                   ; db7c2600 00007c40
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[80:81], v147 offset:2560                      ; d9d80a00 50000093
	ds_load_b64 v[82:83], v147 offset:2568                      ; d9d80a08 52000093
	ds_load_b64 v[84:85], v147 offset:2576                      ; d9d80a10 54000093
	ds_load_b64 v[86:87], v147 offset:2584                      ; d9d80a18 56000093
	ds_load_b64 v[96:97], v147 offset:3840                      ; d9d80f00 60000093
	ds_load_b64 v[98:99], v147 offset:3848                      ; d9d80f08 62000093
	ds_load_b64 v[100:101], v147 offset:3856                    ; d9d80f10 64000093
	ds_load_b64 v[102:103], v147 offset:3864                    ; d9d80f18 66000093
	ds_load_u16_d16 v104, v4 offset:9728                        ; da982600 68000004
	ds_load_u16_d16_hi v104, v4 offset:9872                     ; da9c2690 68000004
	ds_load_u16_d16 v105, v4 offset:10016                       ; da982720 69000004
	ds_load_u16_d16_hi v105, v4 offset:10160                    ; da9c27b0 69000004
	ds_load_u16_d16 v106, v4 offset:10304                       ; da982840 6a000004
	ds_load_u16_d16_hi v106, v4 offset:10448                    ; da9c28d0 6a000004
	ds_load_u16_d16 v107, v4 offset:10592                       ; da982960 6b000004
	ds_load_u16_d16_hi v107, v4 offset:10736                    ; da9c29f0 6b000004
	ds_load_u16_d16 v108, v4 offset:10880                       ; da982a80 6c000004
	ds_load_u16_d16_hi v108, v4 offset:11024                    ; da9c2b10 6c000004
	ds_load_u16_d16 v109, v4 offset:11168                       ; da982ba0 6d000004
	ds_load_u16_d16_hi v109, v4 offset:11312                    ; da9c2c30 6d000004
	ds_load_u16_d16 v110, v4 offset:11456                       ; da982cc0 6e000004
	ds_load_u16_d16_hi v110, v4 offset:11600                    ; da9c2d50 6e000004
	ds_load_u16_d16 v111, v4 offset:11744                       ; da982de0 6f000004
	ds_load_u16_d16_hi v111, v4 offset:11888                    ; da9c2e70 6f000004
	ds_load_u16_d16 v112, v1 offset:9728                        ; da982600 70000001
	ds_load_u16_d16_hi v112, v1 offset:9872                     ; da9c2690 70000001
	ds_load_u16_d16 v113, v1 offset:10016                       ; da982720 71000001
	ds_load_u16_d16_hi v113, v1 offset:10160                    ; da9c27b0 71000001
	ds_load_u16_d16 v114, v1 offset:10304                       ; da982840 72000001
	ds_load_u16_d16_hi v114, v1 offset:10448                    ; da9c28d0 72000001
	ds_load_u16_d16 v115, v1 offset:10592                       ; da982960 73000001
	ds_load_u16_d16_hi v115, v1 offset:10736                    ; da9c29f0 73000001
	ds_load_u16_d16 v116, v1 offset:10880                       ; da982a80 74000001
	ds_load_u16_d16_hi v116, v1 offset:11024                    ; da9c2b10 74000001
	ds_load_u16_d16 v117, v1 offset:11168                       ; da982ba0 75000001
	ds_load_u16_d16_hi v117, v1 offset:11312                    ; da9c2c30 75000001
	ds_load_u16_d16 v118, v1 offset:11456                       ; da982cc0 76000001
	ds_load_u16_d16_hi v118, v1 offset:11600                    ; da9c2d50 76000001
	ds_load_u16_d16 v119, v1 offset:11744                       ; da982de0 77000001
	ds_load_u16_d16_hi v119, v1 offset:11888                    ; da9c2e70 77000001
	ds_load_b64 v[120:121], v147 offset:2592                    ; d9d80a20 78000093
	ds_load_b64 v[122:123], v147 offset:2600                    ; d9d80a28 7a000093
	ds_load_b64 v[124:125], v147 offset:2608                    ; d9d80a30 7c000093
	ds_load_b64 v[126:127], v147 offset:2616                    ; d9d80a38 7e000093
	ds_load_b64 v[152:153], v147 offset:3872                    ; d9d80f20 98000093
	ds_load_b64 v[154:155], v147 offset:3880                    ; d9d80f28 9a000093
	ds_load_b64 v[156:157], v147 offset:3888                    ; d9d80f30 9c000093
	ds_load_b64 v[158:159], v147 offset:3896                    ; d9d80f38 9e000093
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
	ds_load_u16_d16 v232, v1 offset:12032                       ; da982f00 e8000001
	ds_load_u16_d16_hi v232, v1 offset:12176                    ; da9c2f90 e8000001
	ds_load_u16_d16 v233, v1 offset:12320                       ; da983020 e9000001
	ds_load_u16_d16_hi v233, v1 offset:12464                    ; da9c30b0 e9000001
	ds_load_u16_d16 v234, v1 offset:12608                       ; da983140 ea000001
	ds_load_u16_d16_hi v234, v1 offset:12752                    ; da9c31d0 ea000001
	ds_load_u16_d16 v235, v1 offset:12896                       ; da983260 eb000001
	ds_load_u16_d16_hi v235, v1 offset:13040                    ; da9c32f0 eb000001
	ds_load_u16_d16 v236, v1 offset:13184                       ; da983380 ec000001
	ds_load_u16_d16_hi v236, v1 offset:13328                    ; da9c3410 ec000001
	ds_load_u16_d16 v237, v1 offset:13472                       ; da9834a0 ed000001
	ds_load_u16_d16_hi v237, v1 offset:13616                    ; da9c3530 ed000001
	ds_load_u16_d16 v238, v1 offset:13760                       ; da9835c0 ee000001
	ds_load_u16_d16_hi v238, v1 offset:13904                    ; da9c3650 ee000001
	ds_load_u16_d16 v239, v1 offset:14048                       ; da9836e0 ef000001
	ds_load_u16_d16_hi v239, v1 offset:14192                    ; da9c3770 ef000001
	v_add_nc_u32_e32 v132, s49, v53                             ; 4b086a31
	v_add_nc_u32_e32 v143, s49, v65                             ; 4b1e8231
	v_add_nc_u32_e32 v241, s40, v30                             ; 4be23c28
	v_add_nc_u32_e32 v244, s40, v37                             ; 4be84a28
	v_add_nc_u32_e32 v247, s40, v53                             ; 4bee6a28
	v_add_nc_u32_e32 v6, s40, v65                               ; 4a0c8228
	v_lshrrev_b32_e32 v133, 2, v132                             ; 330b0882
	v_and_b32_e32 v132, 3, v132                                 ; 37090883
	v_lshrrev_b32_e32 v144, 2, v143                             ; 33211e82
	v_and_b32_e32 v143, 3, v143                                 ; 371f1e83
	v_lshrrev_b32_e32 v242, 2, v241                             ; 33e5e282
	v_and_b32_e32 v241, 3, v241                                 ; 37e3e283
	v_lshrrev_b32_e32 v245, 2, v244                             ; 33ebe882
	v_and_b32_e32 v244, 3, v244                                 ; 37e9e883
	v_lshrrev_b32_e32 v3, 2, v247                               ; 3207ee82
	v_and_b32_e32 v247, 3, v247                                 ; 37efee83
	v_lshrrev_b32_e32 v7, 2, v6                                 ; 320e0c82
	v_and_b32_e32 v6, 3, v6                                     ; 360c0c83
	v_mul_lo_u32 v133, v133, s18                                ; d72c0085 00002585
	s_and_b32 s43, s43, s41                                     ; 8b2b292b
	v_mul_lo_u32 v144, v144, s18                                ; d72c0090 00002590
	v_wmma_f32_16x16x16_f16 v[248:255], v[160:167], v[208:215], v[248:255] ; cc4040f8 1fe3a1a0
	v_wmma_f32_16x16x16_f16 v[44:51], v[192:199], v[208:215], v[44:51] ; cc40402c 1cb3a1c0
	s_and_b32 s9, s9, s8                                        ; 8b090809
	v_cndmask_b32_e64 v12, 0, v5, s43                           ; d501000c 00ae0a80
	v_cndmask_b32_e64 v11, 0, v90, s43                          ; d501000b 00aeb480
	v_mul_lo_u32 v242, v242, s18                                ; d72c00f2 000025f2
	v_add_lshl_u32 v142, v133, v57, 2                           ; d647008e 020a7385
	v_add_lshl_u32 v133, v133, v55, 2                           ; d6470085 020a6f85
	v_add_lshl_u32 v240, v144, v69, 2                           ; d64700f0 020a8b90
	v_add_lshl_u32 v144, v144, v67, 2                           ; d6470090 020a8790
	v_mul_lo_u32 v245, v245, s18                                ; d72c00f5 000025f5
	v_cndmask_b32_e64 v26, 0, v19, s9                           ; d501001a 00262680
	v_cndmask_b32_e64 v25, 0, v93, s9                           ; d5010019 0026ba80
	v_mul_lo_u32 v3, v3, s18                                    ; d72c0003 00002503
	v_add_lshl_u32 v142, v142, v132, 3                          ; d647008e 020f098e
	v_add_lshl_u32 v133, v133, v132, 3                          ; d6470085 020f0985
	v_add_lshl_u32 v240, v240, v143, 3                          ; d64700f0 020f1ff0
	v_add_lshl_u32 v243, v242, v34, 2                           ; d64700f3 020a45f2
	v_add_lshl_u32 v242, v242, v32, 2                           ; d64700f2 020a41f2
	v_add_lshl_u32 v144, v144, v143, 3                          ; d6470090 020f1f90
	v_wmma_f32_16x16x16_f16 v[200:207], v[160:167], v[216:223], v[200:207] ; cc4040c8 1f23b1a0
	v_add_lshl_u32 v246, v245, v41, 2                           ; d64700f6 020a53f5
	v_add_lshl_u32 v245, v245, v39, 2                           ; d64700f5 020a4ff5
	v_mul_lo_u32 v7, v7, s18                                    ; d72c0007 00002507
	v_add_lshl_u32 v5, v3, v57, 2                               ; d6470005 020a7303
	v_add_lshl_u32 v3, v3, v55, 2                               ; d6470003 020a6f03
	v_add_lshl_u32 v243, v243, v241, 3                          ; d64700f3 020fe3f3
	v_add_lshl_u32 v242, v242, v241, 3                          ; d64700f2 020fe3f2
	v_add_lshl_u32 v246, v246, v244, 3                          ; d64700f6 020fe9f6
	s_clause 0x7                                                ; bf850007
	image_load v[18:19], [v11, v12, v40], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008120b 0000280c
	image_load v[22:23], [v11, v12, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008160b 00000e0c
	image_load v[28:29], [v25, v26, v20], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081c19 0000141a
	image_load v[20:21], [v25, v26, v21], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081419 0000151a
	image_load v[70:71], [v11, v12, v74], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008460b 00004a0c
	image_load v[10:11], [v11, v12, v75], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080a0b 00004b0c
	image_load v[12:13], [v25, v26, v76], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080c19 00004c1a
	image_load v[24:25], [v25, v26, v77], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081819 00004d1a
	v_add_lshl_u32 v245, v245, v244, 3                          ; d64700f5 020fe9f5
	s_movk_i32 s50, 0xe0                                        ; b03200e0
	v_add_lshl_u32 v5, v5, v247, 3                              ; d6470005 020fef05
	v_add_lshl_u32 v3, v3, v247, 3                              ; d6470003 020fef03
	v_add_lshl_u32 v8, v7, v69, 2                               ; d6470008 020a8b07
	v_add_lshl_u32 v7, v7, v67, 2                               ; d6470007 020a8707
	v_add_nc_u32_e32 v30, s50, v30                              ; 4a3c3c32
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_2) ; bf870143
	v_add_lshl_u32 v8, v8, v6, 3                                ; d6470008 020e0d08
	v_add_lshl_u32 v7, v7, v6, 3                                ; d6470007 020e0d07
	v_lshrrev_b32_e32 v9, 2, v30                                ; 32123c82
	v_and_b32_e32 v30, 3, v30                                   ; 363c3c83
	v_mul_lo_u32 v9, v9, s18                                    ; d72c0009 00002509
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_lshl_u32 v34, v9, v34, 2                              ; d6470022 020a4509
	v_add_lshl_u32 v34, v34, v30, 3                             ; d6470022 020e3d22
	s_clause 0xc                                                ; bf85000c
	buffer_load_b64 v[72:73], v142, s[24:27], 0 offen           ; e0540000 8046488e
	buffer_load_b64 v[74:75], v133, s[24:27], 0 offen           ; e0540000 80464a85
	buffer_load_b64 v[88:89], v240, s[24:27], 0 offen           ; e0540000 804658f0
	buffer_load_b64 v[90:91], v144, s[24:27], 0 offen           ; e0540000 80465a90
	buffer_load_b64 v[92:93], v243, s[24:27], 0 offen           ; e0540000 80465cf3
	buffer_load_b64 v[94:95], v242, s[24:27], 0 offen           ; e0540000 80465ef2
	buffer_load_b64 v[160:161], v246, s[24:27], 0 offen         ; e0540000 8046a0f6
	buffer_load_b64 v[162:163], v245, s[24:27], 0 offen         ; e0540000 8046a2f5
	buffer_load_b64 v[164:165], v5, s[24:27], 0 offen           ; e0540000 8046a405
	buffer_load_b64 v[166:167], v3, s[24:27], 0 offen           ; e0540000 8046a603
	buffer_load_b64 v[208:209], v8, s[24:27], 0 offen           ; e0540000 8046d008
	buffer_load_b64 v[210:211], v7, s[24:27], 0 offen           ; e0540000 8046d207
	buffer_load_b64 v[212:213], v34, s[24:27], 0 offen          ; e0540000 8046d422
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[80:87], v[104:111], v[248:255] ; cc4040f8 1fe2d150
	v_wmma_f32_16x16x16_f16 v[44:51], v[96:103], v[104:111], v[44:51] ; cc40402c 1cb2d160
	v_dual_cndmask_b32 v105, 0, v135 :: v_dual_cndmask_b32 v104, 0, v134 ; ca530e80 69690c80
	v_dual_cndmask_b32 v107, 0, v137 :: v_dual_cndmask_b32 v106, 0, v136 ; ca531280 6b6b1080
	v_wmma_f32_16x16x16_f16 v[184:191], v[192:199], v[216:223], v[184:191] ; cc4040b8 1ee3b1c0
	ds_store_b128 v2, v[104:107]                                ; db7c0000 00006802
	v_cndmask_b32_e64 v104, 0, v138, s22                        ; d5010068 005b1480
	v_cndmask_b32_e64 v105, 0, v139, s22                        ; d5010069 005b1680
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[200:207], v[80:87], v[112:119], v[200:207] ; cc4040c8 1f22e150
	v_cndmask_b32_e64 v106, 0, v140, s22                        ; d501006a 005b1880
	v_cndmask_b32_e64 v107, 0, v141, s22                        ; d501006b 005b1a80
	s_waitcnt lgkmcnt(17)                                       ; bf89fd17
	v_wmma_f32_16x16x16_f16 v[248:255], v[120:127], v[168:175], v[248:255] ; cc4040f8 1fe35178
	v_wmma_f32_16x16x16_f16 v[44:51], v[152:159], v[168:175], v[44:51] ; cc40402c 1cb35198
	v_wmma_f32_16x16x16_f16 v[184:191], v[96:103], v[112:119], v[184:191] ; cc4040b8 1ee2e160
	s_waitcnt lgkmcnt(1)                                        ; bf89fc17
	v_wmma_f32_16x16x16_f16 v[200:207], v[120:127], v[232:239], v[200:207] ; cc4040c8 1f23d178
	v_wmma_f32_16x16x16_f16 v[184:191], v[152:159], v[232:239], v[184:191] ; cc4040b8 1ee3d198
	ds_store_b128 v17, v[104:107]                               ; db7c0000 00006811
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	ds_store_b128 v60, v[128:131] offset:5120                   ; db7c1400 0000803c
	s_waitcnt vmcnt(29)                                         ; bf8977f7
	ds_store_b128 v15, v[148:151] offset:5120                   ; db7c1400 0000940f
	s_waitcnt vmcnt(27)                                         ; bf896ff7
	ds_store_b128 v52, v[176:179] offset:5120                   ; db7c1400 0000b034
	s_waitcnt vmcnt(25)                                         ; bf8967f7
	ds_store_b128 v64, v[180:183] offset:5120                   ; db7c1400 0000b440
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[80:81], v147                                  ; d9d80000 50000093
	ds_load_b64 v[82:83], v147 offset:8                         ; d9d80008 52000093
	ds_load_b64 v[84:85], v147 offset:16                        ; d9d80010 54000093
	ds_load_b64 v[86:87], v147 offset:24                        ; d9d80018 56000093
	ds_load_b64 v[96:97], v147 offset:1280                      ; d9d80500 60000093
	ds_load_b64 v[98:99], v147 offset:1288                      ; d9d80508 62000093
	ds_load_b64 v[100:101], v147 offset:1296                    ; d9d80510 64000093
	ds_load_b64 v[102:103], v147 offset:1304                    ; d9d80518 66000093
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
	v_add_lshl_u32 v9, v9, v32, 2                               ; d6470009 020a4109
	v_add_nc_u32_e32 v37, s50, v37                              ; 4a4a4a32
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c2
	v_add_lshl_u32 v9, v9, v30, 3                               ; d6470009 020e3d09
	v_lshrrev_b32_e32 v14, 2, v37                               ; 321c4a82
	v_add_nc_u32_e32 v53, s50, v53                              ; 4a6a6a32
	v_and_b32_e32 v37, 3, v37                                   ; 364a4a83
	v_mul_lo_u32 v14, v14, s18                                  ; d72c000e 0000250e
	v_lshrrev_b32_e32 v16, 2, v53                               ; 32206a82
	v_and_b32_e32 v53, 3, v53                                   ; 366a6a83
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_mul_lo_u32 v16, v16, s18                                  ; d72c0010 00002510
	v_add_lshl_u32 v41, v14, v41, 2                             ; d6470029 020a530e
	v_add_lshl_u32 v14, v14, v39, 2                             ; d647000e 020a4f0e
	v_add_lshl_u32 v41, v41, v37, 3                             ; d6470029 020e4b29
	v_add_lshl_u32 v14, v14, v37, 3                             ; d647000e 020e4b0e
	v_add_nc_u32_e32 v65, s50, v65                              ; 4a828232
	v_add_lshl_u32 v57, v16, v57, 2                             ; d6470039 020a7310
	v_add_lshl_u32 v16, v16, v55, 2                             ; d6470010 020a6f10
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870243
	v_lshrrev_b32_e32 v26, 2, v65                               ; 32348282
	v_and_b32_e32 v65, 3, v65                                   ; 36828283
	v_add_lshl_u32 v57, v57, v53, 3                             ; d6470039 020e6b39
	v_add_lshl_u32 v16, v16, v53, 3                             ; d6470010 020e6b10
	v_mul_lo_u32 v26, v26, s18                                  ; d72c001a 0000251a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v69, v26, v69, 2                             ; d6470045 020a8b1a
	v_add_lshl_u32 v26, v26, v67, 2                             ; d647001a 020a871a
	v_add_lshl_u32 v69, v69, v65, 3                             ; d6470045 020e8345
	v_add_lshl_u32 v26, v26, v65, 3                             ; d647001a 020e831a
	s_clause 0x6                                                ; bf850006
	buffer_load_b64 v[214:215], v9, s[24:27], 0 offen           ; e0540000 8046d609
	buffer_load_b64 v[32:33], v41, s[24:27], 0 offen            ; e0540000 80462029
	buffer_load_b64 v[34:35], v14, s[24:27], 0 offen            ; e0540000 8046220e
	buffer_load_b64 v[36:37], v57, s[24:27], 0 offen            ; e0540000 80462439
	buffer_load_b64 v[38:39], v16, s[24:27], 0 offen            ; e0540000 80462610
	buffer_load_b64 v[112:113], v69, s[24:27], 0 offen          ; e0540000 80467045
	buffer_load_b64 v[114:115], v26, s[24:27], 0 offen          ; e0540000 8046721a
	ds_load_u16_d16 v120, v1 offset:5120                        ; da981400 78000001
	ds_load_u16_d16_hi v120, v1 offset:5264                     ; da9c1490 78000001
	ds_load_u16_d16 v121, v1 offset:5408                        ; da981520 79000001
	ds_load_u16_d16_hi v121, v1 offset:5552                     ; da9c15b0 79000001
	ds_load_u16_d16 v122, v1 offset:5696                        ; da981640 7a000001
	ds_load_u16_d16_hi v122, v1 offset:5840                     ; da9c16d0 7a000001
	ds_load_u16_d16 v123, v1 offset:5984                        ; da981760 7b000001
	ds_load_u16_d16_hi v123, v1 offset:6128                     ; da9c17f0 7b000001
	ds_load_u16_d16 v124, v1 offset:6272                        ; da981880 7c000001
	ds_load_u16_d16_hi v124, v1 offset:6416                     ; da9c1910 7c000001
	ds_load_u16_d16 v125, v1 offset:6560                        ; da9819a0 7d000001
	ds_load_u16_d16_hi v125, v1 offset:6704                     ; da9c1a30 7d000001
	ds_load_u16_d16 v126, v1 offset:6848                        ; da981ac0 7e000001
	ds_load_u16_d16_hi v126, v1 offset:6992                     ; da9c1b50 7e000001
	ds_load_u16_d16 v127, v1 offset:7136                        ; da981be0 7f000001
	ds_load_u16_d16_hi v127, v1 offset:7280                     ; da9c1c70 7f000001
	ds_load_b64 v[128:129], v147 offset:32                      ; d9d80020 80000093
	ds_load_b64 v[130:131], v147 offset:40                      ; d9d80028 82000093
	ds_load_b64 v[132:133], v147 offset:48                      ; d9d80030 84000093
	ds_load_b64 v[134:135], v147 offset:56                      ; d9d80038 86000093
	ds_load_b64 v[136:137], v147 offset:1312                    ; d9d80520 88000093
	ds_load_b64 v[138:139], v147 offset:1320                    ; d9d80528 8a000093
	ds_load_b64 v[140:141], v147 offset:1328                    ; d9d80530 8c000093
	ds_load_b64 v[142:143], v147 offset:1336                    ; d9d80538 8e000093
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
	v_wmma_f32_16x16x16_f16 v[248:255], v[80:87], v[104:111], v[248:255] ; cc4040f8 1fe2d150
	v_wmma_f32_16x16x16_f16 v[44:51], v[96:103], v[104:111], v[44:51] ; cc40402c 1cb2d160
	v_dual_cndmask_b32 v105, 0, v43 :: v_dual_cndmask_b32 v104, 0, v42 ; ca525680 69685480
	v_dual_cndmask_b32 v107, 0, v59 :: v_dual_cndmask_b32 v106, 0, v58 ; ca527680 6b6a7480
	v_cndmask_b32_e64 v40, 0, v62, s22                          ; d5010028 005a7c80
	v_cndmask_b32_e64 v41, 0, v63, s22                          ; d5010029 005a7e80
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[200:207], v[80:87], v[120:127], v[200:207] ; cc4040c8 1f22f150
	v_wmma_f32_16x16x16_f16 v[184:191], v[96:103], v[120:127], v[184:191] ; cc4040b8 1ee2f160
	v_cndmask_b32_e64 v42, 0, v78, s22                          ; d501002a 005a9c80
	v_cndmask_b32_e64 v43, 0, v79, s22                          ; d501002b 005a9e80
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[248:255], v[128:135], v[152:159], v[248:255] ; cc4040f8 1fe33180
	v_wmma_f32_16x16x16_f16 v[44:51], v[136:143], v[152:159], v[44:51] ; cc40402c 1cb33188
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[200:207], v[128:135], v[168:175], v[200:207] ; cc4040c8 1f235180
	v_wmma_f32_16x16x16_f16 v[184:191], v[136:143], v[168:175], v[184:191] ; cc4040b8 1ee35188
	ds_store_b128 v2, v[104:107] offset:2560                    ; db7c0a00 00006802
	ds_store_b128 v17, v[40:43] offset:2560                     ; db7c0a00 00002811
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v60, v[224:227] offset:9728                   ; db7c2600 0000e03c
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v15, v[228:231] offset:9728                   ; db7c2600 0000e40f
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v52, v[72:75] offset:9728                     ; db7c2600 00004834
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v64, v[88:91] offset:9728                     ; db7c2600 00005840
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[72:73], v147 offset:2560                      ; d9d80a00 48000093
	ds_load_b64 v[74:75], v147 offset:2568                      ; d9d80a08 4a000093
	ds_load_b64 v[76:77], v147 offset:2576                      ; d9d80a10 4c000093
	ds_load_b64 v[78:79], v147 offset:2584                      ; d9d80a18 4e000093
	ds_load_b64 v[80:81], v147 offset:3840                      ; d9d80f00 50000093
	ds_load_b64 v[82:83], v147 offset:3848                      ; d9d80f08 52000093
	ds_load_b64 v[84:85], v147 offset:3856                      ; d9d80f10 54000093
	ds_load_b64 v[86:87], v147 offset:3864                      ; d9d80f18 56000093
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
	ds_load_b64 v[120:121], v147 offset:2592                    ; d9d80a20 78000093
	ds_load_b64 v[122:123], v147 offset:2600                    ; d9d80a28 7a000093
	ds_load_b64 v[124:125], v147 offset:2608                    ; d9d80a30 7c000093
	ds_load_b64 v[126:127], v147 offset:2616                    ; d9d80a38 7e000093
	ds_load_b64 v[128:129], v147 offset:3872                    ; d9d80f20 80000093
	ds_load_b64 v[130:131], v147 offset:3880                    ; d9d80f28 82000093
	ds_load_b64 v[132:133], v147 offset:3888                    ; d9d80f30 84000093
	ds_load_b64 v[134:135], v147 offset:3896                    ; d9d80f38 86000093
	ds_load_u16_d16 v136, v4 offset:12032                       ; da982f00 88000004
	ds_load_u16_d16_hi v136, v4 offset:12176                    ; da9c2f90 88000004
	ds_load_u16_d16 v137, v4 offset:12320                       ; da983020 89000004
	ds_load_u16_d16_hi v137, v4 offset:12464                    ; da9c30b0 89000004
	ds_load_u16_d16 v138, v4 offset:12608                       ; da983140 8a000004
	ds_load_u16_d16_hi v138, v4 offset:12752                    ; da9c31d0 8a000004
	ds_load_u16_d16 v139, v4 offset:12896                       ; da983260 8b000004
	ds_load_u16_d16_hi v139, v4 offset:13040                    ; da9c32f0 8b000004
	ds_load_u16_d16 v140, v4 offset:13184                       ; da983380 8c000004
	ds_load_u16_d16_hi v140, v4 offset:13328                    ; da9c3410 8c000004
	ds_load_u16_d16 v141, v4 offset:13472                       ; da9834a0 8d000004
	ds_load_u16_d16_hi v141, v4 offset:13616                    ; da9c3530 8d000004
	ds_load_u16_d16 v142, v4 offset:13760                       ; da9835c0 8e000004
	ds_load_u16_d16_hi v142, v4 offset:13904                    ; da9c3650 8e000004
	ds_load_u16_d16 v143, v4 offset:14048                       ; da9836e0 8f000004
	ds_load_u16_d16_hi v143, v4 offset:14192                    ; da9c3770 8f000004
	ds_load_u16_d16 v152, v1 offset:12032                       ; da982f00 98000001
	ds_load_u16_d16_hi v152, v1 offset:12176                    ; da9c2f90 98000001
	ds_load_u16_d16 v153, v1 offset:12320                       ; da983020 99000001
	ds_load_u16_d16_hi v153, v1 offset:12464                    ; da9c30b0 99000001
	ds_load_u16_d16 v154, v1 offset:12608                       ; da983140 9a000001
	ds_load_u16_d16_hi v154, v1 offset:12752                    ; da9c31d0 9a000001
	ds_load_u16_d16 v155, v1 offset:12896                       ; da983260 9b000001
	ds_load_u16_d16_hi v155, v1 offset:13040                    ; da9c32f0 9b000001
	ds_load_u16_d16 v156, v1 offset:13184                       ; da983380 9c000001
	ds_load_u16_d16_hi v156, v1 offset:13328                    ; da9c3410 9c000001
	ds_load_u16_d16 v157, v1 offset:13472                       ; da9834a0 9d000001
	ds_load_u16_d16_hi v157, v1 offset:13616                    ; da9c3530 9d000001
	ds_load_u16_d16 v158, v1 offset:13760                       ; da9835c0 9e000001
	ds_load_u16_d16_hi v158, v1 offset:13904                    ; da9c3650 9e000001
	ds_load_u16_d16 v159, v1 offset:14048                       ; da9836e0 9f000001
	ds_load_u16_d16_hi v159, v1 offset:14192                    ; da9c3770 9f000001
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[72:79], v[96:103], v[248:255] ; cc4040f8 1fe2c148
	v_wmma_f32_16x16x16_f16 v[44:51], v[80:87], v[96:103], v[44:51] ; cc40402c 1cb2c150
	v_cndmask_b32_e64 v40, 0, v18, s43                          ; d5010028 00ae2480
	v_cndmask_b32_e64 v41, 0, v19, s43                          ; d5010029 00ae2680
	v_cndmask_b32_e64 v42, 0, v22, s43                          ; d501002a 00ae2c80
	v_cndmask_b32_e64 v43, 0, v23, s43                          ; d501002b 00ae2e80
	ds_store_b128 v2, v[40:43]                                  ; db7c0000 00002802
	v_cndmask_b32_e64 v40, 0, v28, s9                           ; d5010028 00263880
	v_cndmask_b32_e64 v41, 0, v29, s9                           ; d5010029 00263a80
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[200:207], v[72:79], v[104:111], v[200:207] ; cc4040c8 1f22d148
	v_wmma_f32_16x16x16_f16 v[184:191], v[80:87], v[104:111], v[184:191] ; cc4040b8 1ee2d150
	v_cndmask_b32_e64 v42, 0, v20, s9                           ; d501002a 00262880
	v_cndmask_b32_e64 v43, 0, v21, s9                           ; d501002b 00262a80
	ds_store_b128 v17, v[40:43]                                 ; db7c0000 00002811
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v60, v[92:95] offset:5120                     ; db7c1400 00005c3c
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v15, v[160:163] offset:5120                   ; db7c1400 0000a00f
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	ds_store_b128 v52, v[164:167] offset:5120                   ; db7c1400 0000a434
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	ds_store_b128 v64, v[208:211] offset:5120                   ; db7c1400 0000d040
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[72:73], v147                                  ; d9d80000 48000093
	ds_load_b64 v[74:75], v147 offset:8                         ; d9d80008 4a000093
	ds_load_b64 v[76:77], v147 offset:16                        ; d9d80010 4c000093
	ds_load_b64 v[78:79], v147 offset:24                        ; d9d80018 4e000093
	ds_load_b64 v[80:81], v147 offset:1280                      ; d9d80500 50000093
	ds_load_b64 v[82:83], v147 offset:1288                      ; d9d80508 52000093
	ds_load_b64 v[84:85], v147 offset:1296                      ; d9d80510 54000093
	ds_load_b64 v[86:87], v147 offset:1304                      ; d9d80518 56000093
	ds_load_u16_d16 v88, v4 offset:5120                         ; da981400 58000004
	ds_load_u16_d16_hi v88, v4 offset:5264                      ; da9c1490 58000004
	ds_load_u16_d16 v89, v4 offset:5408                         ; da981520 59000004
	ds_load_u16_d16_hi v89, v4 offset:5552                      ; da9c15b0 59000004
	ds_load_u16_d16 v90, v4 offset:5696                         ; da981640 5a000004
	ds_load_u16_d16_hi v90, v4 offset:5840                      ; da9c16d0 5a000004
	ds_load_u16_d16 v91, v4 offset:5984                         ; da981760 5b000004
	ds_load_u16_d16_hi v91, v4 offset:6128                      ; da9c17f0 5b000004
	ds_load_u16_d16 v92, v4 offset:6272                         ; da981880 5c000004
	ds_load_u16_d16_hi v92, v4 offset:6416                      ; da9c1910 5c000004
	ds_load_u16_d16 v93, v4 offset:6560                         ; da9819a0 5d000004
	ds_load_u16_d16_hi v93, v4 offset:6704                      ; da9c1a30 5d000004
	ds_load_u16_d16 v94, v4 offset:6848                         ; da981ac0 5e000004
	ds_load_u16_d16_hi v94, v4 offset:6992                      ; da9c1b50 5e000004
	ds_load_u16_d16 v95, v4 offset:7136                         ; da981be0 5f000004
	ds_load_u16_d16_hi v95, v4 offset:7280                      ; da9c1c70 5f000004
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
	ds_load_b64 v[104:105], v147 offset:32                      ; d9d80020 68000093
	ds_load_b64 v[106:107], v147 offset:40                      ; d9d80028 6a000093
	ds_load_b64 v[108:109], v147 offset:48                      ; d9d80030 6c000093
	ds_load_b64 v[110:111], v147 offset:56                      ; d9d80038 6e000093
	ds_load_b64 v[160:161], v147 offset:1312                    ; d9d80520 a0000093
	ds_load_b64 v[162:163], v147 offset:1320                    ; d9d80528 a2000093
	ds_load_b64 v[164:165], v147 offset:1328                    ; d9d80530 a4000093
	ds_load_b64 v[166:167], v147 offset:1336                    ; d9d80538 a6000093
	ds_load_u16_d16 v168, v4 offset:7424                        ; da981d00 a8000004
	ds_load_u16_d16_hi v168, v4 offset:7568                     ; da9c1d90 a8000004
	ds_load_u16_d16 v169, v4 offset:7712                        ; da981e20 a9000004
	ds_load_u16_d16_hi v169, v4 offset:7856                     ; da9c1eb0 a9000004
	ds_load_u16_d16 v170, v4 offset:8000                        ; da981f40 aa000004
	ds_load_u16_d16_hi v170, v4 offset:8144                     ; da9c1fd0 aa000004
	ds_load_u16_d16 v171, v4 offset:8288                        ; da982060 ab000004
	ds_load_u16_d16_hi v171, v4 offset:8432                     ; da9c20f0 ab000004
	ds_load_u16_d16 v172, v4 offset:8576                        ; da982180 ac000004
	ds_load_u16_d16_hi v172, v4 offset:8720                     ; da9c2210 ac000004
	ds_load_u16_d16 v173, v4 offset:8864                        ; da9822a0 ad000004
	ds_load_u16_d16_hi v173, v4 offset:9008                     ; da9c2330 ad000004
	ds_load_u16_d16 v174, v4 offset:9152                        ; da9823c0 ae000004
	ds_load_u16_d16_hi v174, v4 offset:9296                     ; da9c2450 ae000004
	ds_load_u16_d16 v175, v4 offset:9440                        ; da9824e0 af000004
	ds_load_u16_d16_hi v175, v4 offset:9584                     ; da9c2570 af000004
	ds_load_u16_d16 v176, v1 offset:7424                        ; da981d00 b0000001
	ds_load_u16_d16_hi v176, v1 offset:7568                     ; da9c1d90 b0000001
	ds_load_u16_d16 v177, v1 offset:7712                        ; da981e20 b1000001
	ds_load_u16_d16_hi v177, v1 offset:7856                     ; da9c1eb0 b1000001
	ds_load_u16_d16 v178, v1 offset:8000                        ; da981f40 b2000001
	ds_load_u16_d16_hi v178, v1 offset:8144                     ; da9c1fd0 b2000001
	ds_load_u16_d16 v179, v1 offset:8288                        ; da982060 b3000001
	ds_load_u16_d16_hi v179, v1 offset:8432                     ; da9c20f0 b3000001
	ds_load_u16_d16 v180, v1 offset:8576                        ; da982180 b4000001
	ds_load_u16_d16_hi v180, v1 offset:8720                     ; da9c2210 b4000001
	ds_load_u16_d16 v181, v1 offset:8864                        ; da9822a0 b5000001
	ds_load_u16_d16_hi v181, v1 offset:9008                     ; da9c2330 b5000001
	ds_load_u16_d16 v182, v1 offset:9152                        ; da9823c0 b6000001
	ds_load_u16_d16_hi v182, v1 offset:9296                     ; da9c2450 b6000001
	ds_load_u16_d16 v183, v1 offset:9440                        ; da9824e0 b7000001
	ds_load_u16_d16_hi v183, v1 offset:9584                     ; da9c2570 b7000001
	v_wmma_f32_16x16x16_f16 v[248:255], v[120:127], v[136:143], v[248:255] ; cc4040f8 1fe31178
	v_wmma_f32_16x16x16_f16 v[44:51], v[128:135], v[136:143], v[44:51] ; cc40402c 1cb31180
	v_wmma_f32_16x16x16_f16 v[200:207], v[120:127], v[152:159], v[200:207] ; cc4040c8 1f233178
	v_wmma_f32_16x16x16_f16 v[184:191], v[128:135], v[152:159], v[184:191] ; cc4040b8 1ee33180
	v_cndmask_b32_e64 v20, 0, v70, s43                          ; d5010014 00ae8c80
	v_cndmask_b32_e64 v21, 0, v71, s43                          ; d5010015 00ae8e80
	v_cndmask_b32_e64 v22, 0, v10, s43                          ; d5010016 00ae1480
	v_cndmask_b32_e64 v23, 0, v11, s43                          ; d5010017 00ae1680
	v_cndmask_b32_e64 v8, 0, v12, s9                            ; d5010008 00261880
	v_cndmask_b32_e64 v9, 0, v13, s9                            ; d5010009 00261a80
	v_cndmask_b32_e64 v10, 0, v24, s9                           ; d501000a 00263080
	v_cndmask_b32_e64 v11, 0, v25, s9                           ; d501000b 00263280
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[72:79], v[88:95], v[248:255] ; cc4040f8 1fe2b148
	v_wmma_f32_16x16x16_f16 v[44:51], v[80:87], v[88:95], v[44:51] ; cc40402c 1cb2b150
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[200:207], v[72:79], v[96:103], v[200:207] ; cc4040c8 1f22c148
	v_wmma_f32_16x16x16_f16 v[184:191], v[80:87], v[96:103], v[184:191] ; cc4040b8 1ee2c150
	ds_store_b128 v2, v[20:23] offset:2560                      ; db7c0a00 00001402
	ds_store_b128 v17, v[8:11] offset:2560                      ; db7c0a00 00000811
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v60, v[212:215] offset:9728                   ; db7c2600 0000d43c
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v15, v[32:35] offset:9728                     ; db7c2600 0000200f
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v52, v[36:39] offset:9728                     ; db7c2600 00002434
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v64, v[112:115] offset:9728                   ; db7c2600 00007040
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v147 offset:2560                        ; d9d80a00 08000093
	ds_load_b64 v[10:11], v147 offset:2568                      ; d9d80a08 0a000093
	ds_load_b64 v[12:13], v147 offset:2576                      ; d9d80a10 0c000093
	ds_load_b64 v[14:15], v147 offset:2584                      ; d9d80a18 0e000093
	ds_load_b64 v[16:17], v147 offset:3840                      ; d9d80f00 10000093
	ds_load_b64 v[18:19], v147 offset:3848                      ; d9d80f08 12000093
	ds_load_b64 v[20:21], v147 offset:3856                      ; d9d80f10 14000093
	ds_load_b64 v[22:23], v147 offset:3864                      ; d9d80f18 16000093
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
	ds_load_b64 v[56:57], v147 offset:2592                      ; d9d80a20 38000093
	ds_load_b64 v[58:59], v147 offset:2600                      ; d9d80a28 3a000093
	ds_load_b64 v[60:61], v147 offset:2608                      ; d9d80a30 3c000093
	ds_load_b64 v[62:63], v147 offset:2616                      ; d9d80a38 3e000093
	ds_load_b64 v[64:65], v147 offset:3872                      ; d9d80f20 40000093
	ds_load_b64 v[66:67], v147 offset:3880                      ; d9d80f28 42000093
	ds_load_b64 v[68:69], v147 offset:3888                      ; d9d80f30 44000093
	ds_load_b64 v[70:71], v147 offset:3896                      ; d9d80f38 46000093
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
	v_wmma_f32_16x16x16_f16 v[248:255], v[104:111], v[168:175], v[248:255] ; cc4040f8 1fe35168
	v_wmma_f32_16x16x16_f16 v[44:51], v[160:167], v[168:175], v[44:51] ; cc40402c 1cb351a0
	v_wmma_f32_16x16x16_f16 v[200:207], v[104:111], v[176:183], v[200:207] ; cc4040c8 1f236168
	v_wmma_f32_16x16x16_f16 v[184:191], v[160:167], v[176:183], v[184:191] ; cc4040b8 1ee361a0
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[8:15], v[24:31], v[248:255] ; cc4040f8 1fe23108
	v_wmma_f32_16x16x16_f16 v[44:51], v[16:23], v[24:31], v[44:51] ; cc40402c 1cb23110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_and_b32_e32 v145, -16, v145                               ; 372322d0
	v_lshlrev_b32_e32 v146, 2, v146                             ; 31252482
	s_lshl_b32 s44, s44, 10                                     ; 842c8a2c
	v_wmma_f32_16x16x16_f16 v[200:207], v[8:15], v[32:39], v[200:207] ; cc4040c8 1f224108
	v_wmma_f32_16x16x16_f16 v[184:191], v[16:23], v[32:39], v[184:191] ; cc4040b8 1ee24110
	s_add_u32 s51, s44, s13                                     ; 80330d2c
	v_lshlrev_b32_e32 v28, 4, v145                              ; 30392284
	v_wmma_f32_16x16x16_f16 v[248:255], v[56:63], v[72:79], v[248:255] ; cc4040f8 1fe29138
	s_lshr_b32 s51, s51, 2                                      ; 85338233
	s_add_u32 s52, s44, s47                                     ; 80342f2c
	v_wmma_f32_16x16x16_f16 v[44:51], v[64:71], v[72:79], v[44:51] ; cc40402c 1cb29140
	v_add_lshl_u32 v27, s51, v145, 4                            ; d647001b 02132233
	v_lshl_add_u32 v29, s51, 4, v28                             ; d646001d 04710833
	s_lshr_b32 s52, s52, 2                                      ; 85348234
	s_addk_i32 s44, 0x400                                       ; b7ac0400
	v_lshl_add_u32 v31, s52, 4, v28                             ; d646001f 04710834
	v_add_lshl_u32 v30, s52, v145, 4                            ; d647001e 02132234
	s_add_u32 s13, s44, s13                                     ; 800d0d2c
	v_add_nc_u32_e32 v27, v27, v146                             ; 4a37251b
	v_add_nc_u32_e32 v29, v29, v146                             ; 4a3b251d
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	v_add_nc_u32_e32 v31, v31, v146                             ; 4a3f251f
	v_add_nc_u32_e32 v30, v30, v146                             ; 4a3d251e
	v_add_lshl_u32 v32, s13, v145, 4                            ; d6470020 0213220d
	s_add_u32 s44, s44, s47                                     ; 802c2f2c
	v_wmma_f32_16x16x16_f16 v[200:207], v[56:63], v[80:87], v[200:207] ; cc4040c8 1f22a138
	v_lshl_add_u32 v33, s13, 4, v28                             ; d6460021 0471080d
	v_wmma_f32_16x16x16_f16 v[184:191], v[64:71], v[80:87], v[184:191] ; cc4040b8 1ee2a140
	s_lshr_b32 s44, s44, 2                                      ; 852c822c
	v_add_nc_u32_e32 v32, v32, v146                             ; 4a412520
	v_add_nc_u32_e32 v33, v33, v146                             ; 4a432521
	v_add_lshl_u32 v145, s44, v145, 4                           ; d6470091 0213222c
	v_lshl_add_u32 v28, s44, 4, v28                             ; d646001c 0471082c
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_nc_u32_e32 v145, v145, v146                           ; 4b232591
	v_add_nc_u32_e32 v28, v28, v146                             ; 4a39251c
	ds_store_2addr_stride64_b32 v27, v248, v249 offset1:2       ; d83c0200 00f9f81b
	ds_store_2addr_stride64_b32 v29, v250, v251 offset0:4 offset1:6 ; d83c0604 00fbfa1d
	ds_store_2addr_stride64_b32 v29, v252, v253 offset0:8 offset1:10 ; d83c0a08 00fdfc1d
	ds_store_2addr_stride64_b32 v29, v254, v255 offset0:12 offset1:14 ; d83c0e0c 00fffe1d
	ds_store_2addr_stride64_b32 v30, v200, v201 offset1:2       ; d83c0200 00c9c81e
	ds_store_2addr_stride64_b32 v31, v202, v203 offset0:4 offset1:6 ; d83c0604 00cbca1f
	ds_store_2addr_stride64_b32 v31, v204, v205 offset0:8 offset1:10 ; d83c0a08 00cdcc1f
	ds_store_2addr_stride64_b32 v31, v206, v207 offset0:12 offset1:14 ; d83c0e0c 00cfce1f
	ds_store_2addr_stride64_b32 v32, v44, v45 offset1:2         ; d83c0200 002d2c20
	ds_store_2addr_stride64_b32 v33, v46, v47 offset0:4 offset1:6 ; d83c0604 002f2e21
	ds_store_2addr_stride64_b32 v33, v48, v49 offset0:8 offset1:10 ; d83c0a08 00313021
	ds_store_2addr_stride64_b32 v33, v50, v51 offset0:12 offset1:14 ; d83c0e0c 00333221
	ds_store_2addr_stride64_b32 v145, v184, v185 offset1:2      ; d83c0200 00b9b891
	ds_store_2addr_stride64_b32 v28, v186, v187 offset0:4 offset1:6 ; d83c0604 00bbba1c
	ds_store_2addr_stride64_b32 v28, v188, v189 offset0:8 offset1:10 ; d83c0a08 00bdbc1c
	ds_store_2addr_stride64_b32 v28, v190, v191 offset0:12 offset1:14 ; d83c0e0c 00bfbe1c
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
