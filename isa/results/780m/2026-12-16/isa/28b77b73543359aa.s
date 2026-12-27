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
	s_cbranch_scc0 BB16                                         ; bfa106ed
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
	image_load v[10:11], v[25:27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080a19
	image_load v[20:21], [v25, v26, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081419 00001c1a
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
	v_add_nc_u32_e32 v52, 0x80, v0                              ; 4a6800ff 00000080
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v52, s29, v52                                 ; 2668681d
	v_and_b32_e32 v54, 3, v52                                   ; 366c6883
	v_lshrrev_b32_e32 v53, 5, v52                               ; 326a6885
	v_bfe_u32 v52, v52, 2, 3                                    ; d6100034 020d0534
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v53, v53, 2, v54                             ; d6460035 04d90535
	v_lshl_add_u32 v55, v52, 1, s10                             ; d6460037 00290334
	v_lshrrev_b32_e32 v56, 2, v53                               ; 32706a82
	v_and_b32_e32 v58, 3, v53                                   ; 36746a83
	v_min_u32_e32 v57, s30, v55                                 ; 26726e1e
	v_add_nc_u32_e32 v55, 1, v55                                ; 4a6e6e81
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870124
	v_mul_lo_u32 v56, v56, s18                                  ; d72c0038 00002538
	v_min_u32_e32 v55, s30, v55                                 ; 266e6e1e
	v_add_lshl_u32 v59, v56, v57, 2                             ; d647003b 020a7338
	v_add_lshl_u32 v56, v56, v55, 2                             ; d6470038 020a6f38
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b2
	v_add_lshl_u32 v59, v59, v58, 3                             ; d647003b 020e753b
	v_add_lshl_u32 v56, v56, v58, 3                             ; d6470038 020e7538
	v_add_nc_u32_e32 v64, 0xc0, v0                              ; 4a8000ff 000000c0
	v_min_u32_e32 v64, s29, v64                                 ; 2680801d
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_and_b32_e32 v66, 3, v64                                   ; 36848083
	v_lshrrev_b32_e32 v65, 5, v64                               ; 32828085
	v_bfe_u32 v64, v64, 2, 3                                    ; d6100040 020d0540
	v_lshl_add_u32 v65, v65, 2, v66                             ; d6460041 05090541
	v_lshl_add_u32 v67, v64, 1, s10                             ; d6460043 00290340
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870242
	v_lshrrev_b32_e32 v68, 2, v65                               ; 32888282
	v_and_b32_e32 v70, 3, v65                                   ; 368c8283
	v_min_u32_e32 v69, s30, v67                                 ; 268a861e
	v_add_nc_u32_e32 v67, 1, v67                                ; 4a868681
	v_mul_lo_u32 v68, v68, s18                                  ; d72c0044 00002544
	v_min_u32_e32 v67, s30, v67                                 ; 2686861e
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
	s_mov_b32 s31, 0x157f0                                      ; be9f00ff 000157f0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a9
	v_add_nc_u32_e32 v79, s31, v18                              ; 4a9e241f
	v_add_nc_u32_e32 v76, s31, v3                               ; 4a98061f
	v_cmp_gt_u32_e64 s40, s8, v76                               ; d44c0028 00029808
	v_cmp_gt_u32_e64 s8, s8, v79                                ; d44c0008 00029e08
	s_and_b32 s15, s15, s40                                     ; 8b0f280f
	s_and_b32 s23, s23, s8                                      ; 8b170817
	v_cndmask_b32_e64 v78, 0, v5, s15                           ; d501004e 003e0a80
	v_cndmask_b32_e64 v77, 0, v76, s15                          ; d501004d 003e9880
	v_cndmask_b32_e64 v25, 0, v79, s23                          ; d5010019 005e9e80
	v_cndmask_b32_e64 v26, 0, v19, s23                          ; d501001a 005e2680
	s_clause 0x3                                                ; bf850003
	image_load v[22:23], [v77, v78, v13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008164d 00000d4e
	image_load v[42:43], [v77, v78, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00082a4d 00000e4e
	image_load v[58:59], v[25:27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00083a19
	image_load v[24:25], [v25, v26, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081819 00001c1a
	v_add_nc_u32_e32 v80, 32, v30                               ; 4aa03ca0
	v_add_nc_u32_e32 v83, 32, v37                               ; 4aa64aa0
	v_add_nc_u32_e32 v86, 32, v53                               ; 4aac6aa0
	v_add_nc_u32_e32 v89, 32, v65                               ; 4ab282a0
	v_add_nc_u32_e32 v5, s31, v5                                ; 4a0a0a1f
	v_lshrrev_b32_e32 v81, 2, v80                               ; 32a2a082
	v_and_b32_e32 v80, 3, v80                                   ; 36a0a083
	v_lshrrev_b32_e32 v84, 2, v83                               ; 32a8a682
	v_and_b32_e32 v83, 3, v83                                   ; 36a6a683
	v_lshrrev_b32_e32 v87, 2, v86                               ; 32aeac82
	v_lshrrev_b32_e32 v90, 2, v89                               ; 32b4b282
	v_and_b32_e32 v89, 3, v89                                   ; 36b2b283
	v_cmp_gt_u32_e64 s41, s9, v5                                ; d44c0029 00020a09
	v_mul_lo_u32 v81, v81, s18                                  ; d72c0051 00002551
	v_mul_lo_u32 v84, v84, s18                                  ; d72c0054 00002554
	v_mul_lo_u32 v87, v87, s18                                  ; d72c0057 00002557
	s_and_b32 vcc_lo, s41, vcc_lo                               ; 8b6a6a29
	v_mul_lo_u32 v90, v90, s18                                  ; d72c005a 0000255a
	v_add_lshl_u32 v82, v81, v34, 2                             ; d6470052 020a4551
	v_add_lshl_u32 v81, v81, v32, 2                             ; d6470051 020a4151
	v_dual_cndmask_b32 v92, 0, v5 :: v_dual_add_nc_u32 v19, s31, v19 ; ca600a80 5c12261f
	v_dual_cndmask_b32 v3, 0, v3 :: v_dual_and_b32 v86, 3, v86  ; ca640680 0356ac83
	v_add_lshl_u32 v85, v84, v41, 2                             ; d6470055 020a5354
	v_add_lshl_u32 v84, v84, v39, 2                             ; d6470054 020a4f54
	v_add_lshl_u32 v88, v87, v57, 2                             ; d6470058 020a7357
	v_add_lshl_u32 v87, v87, v55, 2                             ; d6470057 020a6f57
	v_add_lshl_u32 v82, v82, v80, 3                             ; d6470052 020ea152
	v_add_lshl_u32 v81, v81, v80, 3                             ; d6470051 020ea151
	v_cmp_gt_u32_e64 s9, s9, v19                                ; d44c0009 00022609
	s_and_b32 s22, s9, s22                                      ; 8b161609
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v93, 0, v19, s22                          ; d501005d 005a2680
	v_cndmask_b32_e64 v18, 0, v18, s22                          ; d5010012 005a2480
	s_clause 0x3                                                ; bf850003
	image_load v[70:71], [v3, v92, v13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00084603 00000d5c
	image_load v[94:95], [v3, v92, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00085e03 00000e5c
	image_load v[96:97], [v18, v93, v27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00086012 00001b5d
	image_load v[92:93], [v18, v93, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00085c12 00001c5d
	v_add_lshl_u32 v91, v90, v69, 2                             ; d647005b 020a8b5a
	v_add_lshl_u32 v90, v90, v67, 2                             ; d647005a 020a875a
	v_add_lshl_u32 v85, v85, v83, 3                             ; d6470055 020ea755
	v_add_nc_u32_e32 v98, 64, v30                               ; 4ac43cc0
	v_add_lshl_u32 v84, v84, v83, 3                             ; d6470054 020ea754
	v_add_lshl_u32 v88, v88, v86, 3                             ; d6470058 020ead58
	v_add_lshl_u32 v87, v87, v86, 3                             ; d6470057 020ead57
	v_add_nc_u32_e32 v101, 64, v37                              ; 4aca4ac0
	v_add_nc_u32_e32 v104, 64, v53                              ; 4ad06ac0
	v_add_nc_u32_e32 v107, 64, v65                              ; 4ad682c0
	v_add_lshl_u32 v91, v91, v89, 3                             ; d647005b 020eb35b
	v_add_lshl_u32 v90, v90, v89, 3                             ; d647005a 020eb35a
	v_lshrrev_b32_e32 v99, 2, v98                               ; 32c6c482
	v_and_b32_e32 v98, 3, v98                                   ; 36c4c483
	v_lshrrev_b32_e32 v102, 2, v101                             ; 32ccca82
	v_and_b32_e32 v101, 3, v101                                 ; 36caca83
	v_lshrrev_b32_e32 v105, 2, v104                             ; 32d2d082
	v_and_b32_e32 v104, 3, v104                                 ; 36d0d083
	v_lshrrev_b32_e32 v108, 2, v107                             ; 32d8d682
	v_and_b32_e32 v107, 3, v107                                 ; 36d6d683
	v_mul_lo_u32 v99, v99, s18                                  ; d72c0063 00002563
	v_mul_lo_u32 v102, v102, s18                                ; d72c0066 00002566
	v_mul_lo_u32 v105, v105, s18                                ; d72c0069 00002569
	v_mul_lo_u32 v108, v108, s18                                ; d72c006c 0000256c
	v_add_lshl_u32 v100, v99, v34, 2                            ; d6470064 020a4563
	v_add_lshl_u32 v99, v99, v32, 2                             ; d6470063 020a4163
	v_add_lshl_u32 v103, v102, v41, 2                           ; d6470067 020a5366
	v_add_lshl_u32 v102, v102, v39, 2                           ; d6470066 020a4f66
	s_and_b32 s41, s41, s40                                     ; 8b292829
	s_and_b32 s9, s9, s8                                        ; 8b090809
	v_add_lshl_u32 v106, v105, v57, 2                           ; d647006a 020a7369
	v_add_lshl_u32 v105, v105, v55, 2                           ; d6470069 020a6f69
	v_add_lshl_u32 v100, v100, v98, 3                           ; d6470064 020ec564
	v_cndmask_b32_e64 v5, 0, v5, s41                            ; d5010005 00a60a80
	v_add_lshl_u32 v99, v99, v98, 3                             ; d6470063 020ec563
	v_cndmask_b32_e64 v76, 0, v76, s41                          ; d501004c 00a69880
	v_cndmask_b32_e64 v19, 0, v19, s9                           ; d5010013 00262680
	v_cndmask_b32_e64 v79, 0, v79, s9                           ; d501004f 00269e80
	s_clause 0x3                                                ; bf850003
	image_load v[12:13], [v76, v5, v13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080c4c 00000d05
	image_load v[4:5], [v76, v5, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008044c 00000e05
	image_load v[26:27], [v79, v19, v27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081a4f 00001b13
	image_load v[18:19], [v79, v19, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008124f 00001c13
	v_add_lshl_u32 v103, v103, v101, 3                          ; d6470067 020ecb67
	v_add_lshl_u32 v109, v108, v69, 2                           ; d647006d 020a8b6c
	v_add_lshl_u32 v108, v108, v67, 2                           ; d647006c 020a876c
	v_add_lshl_u32 v102, v102, v101, 3                          ; d6470066 020ecb66
	v_mad_u32_u24 v29, 9, v30, v29                              ; d60b001d 04763c89
	s_movk_i32 s42, 0x60                                        ; b02a0060
	v_add_lshl_u32 v106, v106, v104, 3                          ; d647006a 020ed16a
	v_add_lshl_u32 v105, v105, v104, 3                          ; d6470069 020ed169
	v_mad_u32_u24 v15, 9, v37, v15                              ; d60b000f 043e4a89
	v_mad_u32_u24 v52, 9, v53, v52                              ; d60b0034 04d26a89
	v_mad_u32_u24 v64, 9, v65, v64                              ; d60b0040 05028289
	v_add_lshl_u32 v109, v109, v107, 3                          ; d647006d 020ed76d
	v_add_nc_u32_e32 v30, s42, v30                              ; 4a3c3c2a
	v_add_nc_u32_e32 v37, s42, v37                              ; 4a4a4a2a
	v_add_lshl_u32 v108, v108, v107, 3                          ; d647006c 020ed76c
	v_add_nc_u32_e32 v65, s42, v65                              ; 4a82822a
	v_add_nc_u32_e32 v53, s42, v53                              ; 4a6a6a2a
	v_lshrrev_b32_e32 v110, 2, v30                              ; 32dc3c82
	v_and_b32_e32 v30, 3, v30                                   ; 363c3c83
	v_lshrrev_b32_e32 v111, 2, v37                              ; 32de4a82
	v_and_b32_e32 v37, 3, v37                                   ; 364a4a83
	v_lshrrev_b32_e32 v113, 2, v65                              ; 32e28282
	v_and_b32_e32 v65, 3, v65                                   ; 36828283
	v_lshrrev_b32_e32 v112, 2, v53                              ; 32e06a82
	v_and_b32_e32 v53, 3, v53                                   ; 366a6a83
	v_mul_lo_u32 v110, v110, s18                                ; d72c006e 0000256e
	v_mul_lo_u32 v111, v111, s18                                ; d72c006f 0000256f
	v_mul_lo_u32 v113, v113, s18                                ; d72c0071 00002571
	v_mul_lo_u32 v112, v112, s18                                ; d72c0070 00002570
	v_add_lshl_u32 v34, v110, v34, 2                            ; d6470022 020a456e
	v_add_lshl_u32 v110, v110, v32, 2                           ; d647006e 020a416e
	v_add_lshl_u32 v41, v111, v41, 2                            ; d6470029 020a536f
	v_add_lshl_u32 v111, v111, v39, 2                           ; d647006f 020a4f6f
	v_add_lshl_u32 v69, v113, v69, 2                            ; d6470045 020a8b71
	v_add_lshl_u32 v113, v113, v67, 2                           ; d6470071 020a8771
	v_add_lshl_u32 v34, v34, v30, 3                             ; d6470022 020e3d22
	v_add_lshl_u32 v110, v110, v30, 3                           ; d647006e 020e3d6e
	v_add_lshl_u32 v57, v112, v57, 2                            ; d6470039 020a7370
	v_add_lshl_u32 v41, v41, v37, 3                             ; d6470029 020e4b29
	v_add_lshl_u32 v112, v112, v55, 2                           ; d6470070 020a6f70
	v_add_lshl_u32 v111, v111, v37, 3                           ; d647006f 020e4b6f
	v_add_lshl_u32 v69, v69, v65, 3                             ; d6470045 020e8345
	v_add_lshl_u32 v113, v113, v65, 3                           ; d6470071 020e8371
	v_add_lshl_u32 v57, v57, v53, 3                             ; d6470039 020e6b39
	v_add_lshl_u32 v112, v112, v53, 3                           ; d6470070 020e6b70
	s_clause 0x17                                               ; bf850017
	buffer_load_b64 v[36:37], v82, s[24:27], 0 offen            ; e0540000 80462452
	buffer_load_b64 v[38:39], v81, s[24:27], 0 offen            ; e0540000 80462651
	buffer_load_b64 v[76:77], v85, s[24:27], 0 offen            ; e0540000 80464c55
	buffer_load_b64 v[78:79], v84, s[24:27], 0 offen            ; e0540000 80464e54
	buffer_load_b64 v[80:81], v88, s[24:27], 0 offen            ; e0540000 80465058
	buffer_load_b64 v[82:83], v87, s[24:27], 0 offen            ; e0540000 80465257
	buffer_load_b64 v[84:85], v91, s[24:27], 0 offen            ; e0540000 8046545b
	buffer_load_b64 v[86:87], v90, s[24:27], 0 offen            ; e0540000 8046565a
	buffer_load_b64 v[88:89], v100, s[24:27], 0 offen           ; e0540000 80465864
	buffer_load_b64 v[90:91], v99, s[24:27], 0 offen            ; e0540000 80465a63
	buffer_load_b64 v[116:117], v103, s[24:27], 0 offen         ; e0540000 80467467
	buffer_load_b64 v[118:119], v102, s[24:27], 0 offen         ; e0540000 80467666
	buffer_load_b64 v[100:101], v106, s[24:27], 0 offen         ; e0540000 8046646a
	buffer_load_b64 v[102:103], v105, s[24:27], 0 offen         ; e0540000 80466669
	buffer_load_b64 v[104:105], v109, s[24:27], 0 offen         ; e0540000 8046686d
	buffer_load_b64 v[106:107], v108, s[24:27], 0 offen         ; e0540000 80466a6c
	buffer_load_b64 v[32:33], v34, s[24:27], 0 offen            ; e0540000 80462022
	buffer_load_b64 v[34:35], v110, s[24:27], 0 offen           ; e0540000 8046226e
	buffer_load_b64 v[120:121], v41, s[24:27], 0 offen          ; e0540000 80467829
	buffer_load_b64 v[122:123], v111, s[24:27], 0 offen         ; e0540000 80467a6f
	buffer_load_b64 v[108:109], v57, s[24:27], 0 offen          ; e0540000 80466c39
	buffer_load_b64 v[110:111], v112, s[24:27], 0 offen         ; e0540000 80466e70
	buffer_load_b64 v[124:125], v69, s[24:27], 0 offen          ; e0540000 80467c45
	buffer_load_b64 v[126:127], v113, s[24:27], 0 offen         ; e0540000 80467e71
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v17, 5, v17, v16                              ; d60b0011 04422285
	v_lshlrev_b32_e32 v29, 4, v29                               ; 303a3a84
	v_lshlrev_b32_e32 v52, 4, v52                               ; 30686884
	v_lshlrev_b32_e32 v15, 4, v15                               ; 301e1e84
	v_lshlrev_b32_e32 v64, 4, v64                               ; 30808084
	v_mbcnt_lo_u32_b32 v114, -1, 0                              ; d71f0072 000100c1
	s_bfe_u32 s43, s13, 0x40015                                 ; 932bff0d 00040015
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_lshlrev_b32_e32 v17, 4, v17                               ; 30222284
	s_waitcnt vmcnt(47)                                         ; bf89bff7
	v_cndmask_b32_e64 v132, 0, v6, s19                          ; d5010084 004e0c80
	v_cndmask_b32_e64 v133, 0, v7, s19                          ; d5010085 004e0e80
	s_waitcnt vmcnt(46)                                         ; bf89bbf7
	v_cndmask_b32_e64 v134, 0, v8, s19                          ; d5010086 004e1080
	s_mul_i32 s44, s43, 0xa00                                   ; 962cff2b 00000a00
	v_cndmask_b32_e64 v135, 0, v9, s19                          ; d5010087 004e1280
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_and_b32_e32 v115, 15, v114                                ; 36e6e48f
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(VALU_DEP_1) ; bf8700d9
	s_lshr_b32 s45, s13, 3                                      ; 852d830d
	s_add_u32 s46, s13, 16                                      ; 802e900d
	v_mad_u32_u24 v128, 0x50, v115, s44                         ; d60b0080 00b2e6ff 00000050
	v_lshlrev_b32_e32 v129, 1, v115                             ; 3102e681
	s_lshr_b32 s47, s46, 3                                      ; 852f832e
	v_lshl_add_u32 v130, s45, 4, v129                           ; d6460082 0605082d
	v_lshl_add_u32 v129, s47, 4, v129                           ; d6460081 0605082f
	ds_store_b128 v2, v[132:135]                                ; db7c0000 00008402
	s_waitcnt vmcnt(45)                                         ; bf89b7f7
	v_cndmask_b32_e64 v132, 0, v10, s28                         ; d5010084 00721480
	v_cndmask_b32_e64 v133, 0, v11, s28                         ; d5010085 00721680
	s_waitcnt vmcnt(44)                                         ; bf89b3f7
	v_cndmask_b32_e64 v134, 0, v20, s28                         ; d5010086 00722880
	v_cndmask_b32_e64 v135, 0, v21, s28                         ; d5010087 00722a80
	ds_store_b128 v17, v[132:135]                               ; db7c0000 00008411
	s_waitcnt vmcnt(42)                                         ; bf89abf7
	ds_store_b128 v29, v[44:47] offset:5120                     ; db7c1400 00002c1d
	s_waitcnt vmcnt(40)                                         ; bf89a3f7
	ds_store_b128 v15, v[48:51] offset:5120                     ; db7c1400 0000300f
	s_waitcnt vmcnt(38)                                         ; bf899bf7
	ds_store_b128 v52, v[60:63] offset:5120                     ; db7c1400 00003c34
	v_and_b32_e32 v114, -16, v114                               ; 36e4e4d0
	v_lshlrev_b32_e32 v115, 2, v115                             ; 30e6e682
	s_lshl_b32 s43, s43, 10                                     ; 842b8a2b
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_add_u32 s48, s43, s13                                     ; 80300d2b
	v_lshlrev_b32_e32 v132, 4, v114                             ; 3108e484
	s_lshr_b32 s48, s48, 2                                      ; 85308230
	s_add_u32 s49, s43, s46                                     ; 80312e2b
	v_add_lshl_u32 v131, s48, v114, 4                           ; d6470083 0212e430
	s_lshr_b32 s49, s49, 2                                      ; 85318231
	v_lshl_add_u32 v133, s48, 4, v132                           ; d6460085 06110830
	v_lshl_add_u32 v135, s49, 4, v132                           ; d6460087 06110831
	v_add_lshl_u32 v134, s49, v114, 4                           ; d6470086 0212e431
	v_add_nc_u32_e32 v131, v131, v115                           ; 4b06e783
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_add_nc_u32_e32 v133, v133, v115                           ; 4b0ae785
	v_add_nc_u32_e32 v135, v135, v115                           ; 4b0ee787
	v_add_nc_u32_e32 v134, v134, v115                           ; 4b0ce786
	s_waitcnt vmcnt(36)                                         ; bf8993f7
	ds_store_b128 v64, v[72:75] offset:5120                     ; db7c1400 00004840
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[136:137], v128                                ; d9d80000 88000080
	ds_load_b64 v[138:139], v128 offset:8                       ; d9d80008 8a000080
	ds_load_b64 v[140:141], v128 offset:16                      ; d9d80010 8c000080
	ds_load_b64 v[142:143], v128 offset:24                      ; d9d80018 8e000080
	ds_load_b64 v[144:145], v128 offset:1280                    ; d9d80500 90000080
	ds_load_b64 v[146:147], v128 offset:1288                    ; d9d80508 92000080
	ds_load_b64 v[148:149], v128 offset:1296                    ; d9d80510 94000080
	ds_load_b64 v[150:151], v128 offset:1304                    ; d9d80518 96000080
	ds_load_u16_d16 v152, v130 offset:5120                      ; da981400 98000082
	ds_load_u16_d16_hi v152, v130 offset:5264                   ; da9c1490 98000082
	ds_load_u16_d16 v153, v130 offset:5408                      ; da981520 99000082
	ds_load_u16_d16_hi v153, v130 offset:5552                   ; da9c15b0 99000082
	ds_load_u16_d16 v154, v130 offset:5696                      ; da981640 9a000082
	ds_load_u16_d16_hi v154, v130 offset:5840                   ; da9c16d0 9a000082
	ds_load_u16_d16 v155, v130 offset:5984                      ; da981760 9b000082
	ds_load_u16_d16_hi v155, v130 offset:6128                   ; da9c17f0 9b000082
	ds_load_u16_d16 v156, v130 offset:6272                      ; da981880 9c000082
	ds_load_u16_d16_hi v156, v130 offset:6416                   ; da9c1910 9c000082
	ds_load_u16_d16 v157, v130 offset:6560                      ; da9819a0 9d000082
	ds_load_u16_d16_hi v157, v130 offset:6704                   ; da9c1a30 9d000082
	ds_load_u16_d16 v158, v130 offset:6848                      ; da981ac0 9e000082
	ds_load_u16_d16_hi v158, v130 offset:6992                   ; da9c1b50 9e000082
	ds_load_u16_d16 v159, v130 offset:7136                      ; da981be0 9f000082
	ds_load_u16_d16_hi v159, v130 offset:7280                   ; da9c1c70 9f000082
	ds_load_u16_d16 v160, v129 offset:5120                      ; da981400 a0000081
	ds_load_u16_d16_hi v160, v129 offset:5264                   ; da9c1490 a0000081
	ds_load_u16_d16 v161, v129 offset:5408                      ; da981520 a1000081
	ds_load_u16_d16_hi v161, v129 offset:5552                   ; da9c15b0 a1000081
	ds_load_u16_d16 v162, v129 offset:5696                      ; da981640 a2000081
	ds_load_u16_d16_hi v162, v129 offset:5840                   ; da9c16d0 a2000081
	ds_load_u16_d16 v163, v129 offset:5984                      ; da981760 a3000081
	ds_load_u16_d16_hi v163, v129 offset:6128                   ; da9c17f0 a3000081
	ds_load_u16_d16 v164, v129 offset:6272                      ; da981880 a4000081
	ds_load_u16_d16_hi v164, v129 offset:6416                   ; da9c1910 a4000081
	ds_load_u16_d16 v165, v129 offset:6560                      ; da9819a0 a5000081
	ds_load_u16_d16_hi v165, v129 offset:6704                   ; da9c1a30 a5000081
	ds_load_u16_d16 v166, v129 offset:6848                      ; da981ac0 a6000081
	ds_load_u16_d16_hi v166, v129 offset:6992                   ; da9c1b50 a6000081
	ds_load_u16_d16 v167, v129 offset:7136                      ; da981be0 a7000081
	ds_load_u16_d16_hi v167, v129 offset:7280                   ; da9c1c70 a7000081
	ds_load_b64 v[168:169], v128 offset:32                      ; d9d80020 a8000080
	ds_load_b64 v[170:171], v128 offset:40                      ; d9d80028 aa000080
	ds_load_b64 v[172:173], v128 offset:48                      ; d9d80030 ac000080
	ds_load_b64 v[174:175], v128 offset:56                      ; d9d80038 ae000080
	ds_load_b64 v[176:177], v128 offset:1312                    ; d9d80520 b0000080
	ds_load_b64 v[178:179], v128 offset:1320                    ; d9d80528 b2000080
	ds_load_b64 v[180:181], v128 offset:1328                    ; d9d80530 b4000080
	ds_load_b64 v[182:183], v128 offset:1336                    ; d9d80538 b6000080
	ds_load_u16_d16 v184, v130 offset:7424                      ; da981d00 b8000082
	ds_load_u16_d16_hi v184, v130 offset:7568                   ; da9c1d90 b8000082
	ds_load_u16_d16 v185, v130 offset:7712                      ; da981e20 b9000082
	ds_load_u16_d16_hi v185, v130 offset:7856                   ; da9c1eb0 b9000082
	ds_load_u16_d16 v186, v130 offset:8000                      ; da981f40 ba000082
	ds_load_u16_d16_hi v186, v130 offset:8144                   ; da9c1fd0 ba000082
	ds_load_u16_d16 v187, v130 offset:8288                      ; da982060 bb000082
	ds_load_u16_d16_hi v187, v130 offset:8432                   ; da9c20f0 bb000082
	ds_load_u16_d16 v188, v130 offset:8576                      ; da982180 bc000082
	ds_load_u16_d16_hi v188, v130 offset:8720                   ; da9c2210 bc000082
	ds_load_u16_d16 v189, v130 offset:8864                      ; da9822a0 bd000082
	ds_load_u16_d16_hi v189, v130 offset:9008                   ; da9c2330 bd000082
	ds_load_u16_d16 v190, v130 offset:9152                      ; da9823c0 be000082
	ds_load_u16_d16_hi v190, v130 offset:9296                   ; da9c2450 be000082
	ds_load_u16_d16 v191, v130 offset:9440                      ; da9824e0 bf000082
	ds_load_u16_d16_hi v191, v130 offset:9584                   ; da9c2570 bf000082
	ds_load_u16_d16 v192, v129 offset:7424                      ; da981d00 c0000081
	ds_load_u16_d16_hi v192, v129 offset:7568                   ; da9c1d90 c0000081
	ds_load_u16_d16 v193, v129 offset:7712                      ; da981e20 c1000081
	ds_load_u16_d16_hi v193, v129 offset:7856                   ; da9c1eb0 c1000081
	ds_load_u16_d16 v194, v129 offset:8000                      ; da981f40 c2000081
	ds_load_u16_d16_hi v194, v129 offset:8144                   ; da9c1fd0 c2000081
	ds_load_u16_d16 v195, v129 offset:8288                      ; da982060 c3000081
	ds_load_u16_d16_hi v195, v129 offset:8432                   ; da9c20f0 c3000081
	ds_load_u16_d16 v196, v129 offset:8576                      ; da982180 c4000081
	ds_load_u16_d16_hi v196, v129 offset:8720                   ; da9c2210 c4000081
	ds_load_u16_d16 v197, v129 offset:8864                      ; da9822a0 c5000081
	ds_load_u16_d16_hi v197, v129 offset:9008                   ; da9c2330 c5000081
	ds_load_u16_d16 v198, v129 offset:9152                      ; da9823c0 c6000081
	ds_load_u16_d16_hi v198, v129 offset:9296                   ; da9c2450 c6000081
	ds_load_u16_d16 v199, v129 offset:9440                      ; da9824e0 c7000081
	ds_load_u16_d16_hi v199, v129 offset:9584                   ; da9c2570 c7000081
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[200:207], v[136:143], v[152:159], 0 ; cc4040c8 1a033188
	v_wmma_f32_16x16x16_f16 v[208:215], v[144:151], v[152:159], 0 ; cc4040d0 1a033190
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_cndmask_b32_e64 v8, 0, v22, s15                           ; d5010008 003e2c80
	v_cndmask_b32_e64 v9, 0, v23, s15                           ; d5010009 003e2e80
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_cndmask_b32_e64 v10, 0, v42, s15                          ; d501000a 003e5480
	v_cndmask_b32_e64 v11, 0, v43, s15                          ; d501000b 003e5680
	ds_store_b128 v2, v[8:11] offset:2560                       ; db7c0a00 00000802
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_cndmask_b32_e64 v8, 0, v58, s23                           ; d5010008 005e7480
	v_cndmask_b32_e64 v9, 0, v59, s23                           ; d5010009 005e7680
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[40:47], v[136:143], v[160:167], 0 ; cc404028 1a034188
	v_wmma_f32_16x16x16_f16 v[56:63], v[144:151], v[160:167], 0 ; cc404038 1a034190
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_cndmask_b32_e64 v10, 0, v24, s23                          ; d501000a 005e3080
	v_cndmask_b32_e64 v11, 0, v25, s23                          ; d501000b 005e3280
	ds_store_b128 v17, v[8:11] offset:2560                      ; db7c0a00 00000811
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	ds_store_b128 v29, v[36:39] offset:9728                     ; db7c2600 0000241d
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	ds_store_b128 v15, v[76:79] offset:9728                     ; db7c2600 00004c0f
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v52, v[80:83] offset:9728                     ; db7c2600 00005034
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v64, v[84:87] offset:9728                     ; db7c2600 00005440
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[72:73], v128 offset:2560                      ; d9d80a00 48000080
	ds_load_b64 v[74:75], v128 offset:2568                      ; d9d80a08 4a000080
	ds_load_b64 v[76:77], v128 offset:2576                      ; d9d80a10 4c000080
	ds_load_b64 v[78:79], v128 offset:2584                      ; d9d80a18 4e000080
	ds_load_b64 v[80:81], v128 offset:3840                      ; d9d80f00 50000080
	ds_load_b64 v[82:83], v128 offset:3848                      ; d9d80f08 52000080
	ds_load_b64 v[84:85], v128 offset:3856                      ; d9d80f10 54000080
	ds_load_b64 v[86:87], v128 offset:3864                      ; d9d80f18 56000080
	ds_load_u16_d16 v136, v130 offset:9728                      ; da982600 88000082
	ds_load_u16_d16_hi v136, v130 offset:9872                   ; da9c2690 88000082
	ds_load_u16_d16 v137, v130 offset:10016                     ; da982720 89000082
	ds_load_u16_d16_hi v137, v130 offset:10160                  ; da9c27b0 89000082
	ds_load_u16_d16 v138, v130 offset:10304                     ; da982840 8a000082
	ds_load_u16_d16_hi v138, v130 offset:10448                  ; da9c28d0 8a000082
	ds_load_u16_d16 v139, v130 offset:10592                     ; da982960 8b000082
	ds_load_u16_d16_hi v139, v130 offset:10736                  ; da9c29f0 8b000082
	ds_load_u16_d16 v140, v130 offset:10880                     ; da982a80 8c000082
	ds_load_u16_d16_hi v140, v130 offset:11024                  ; da9c2b10 8c000082
	ds_load_u16_d16 v141, v130 offset:11168                     ; da982ba0 8d000082
	ds_load_u16_d16_hi v141, v130 offset:11312                  ; da9c2c30 8d000082
	ds_load_u16_d16 v142, v130 offset:11456                     ; da982cc0 8e000082
	ds_load_u16_d16_hi v142, v130 offset:11600                  ; da9c2d50 8e000082
	ds_load_u16_d16 v143, v130 offset:11744                     ; da982de0 8f000082
	ds_load_u16_d16_hi v143, v130 offset:11888                  ; da9c2e70 8f000082
	ds_load_u16_d16 v144, v129 offset:9728                      ; da982600 90000081
	ds_load_u16_d16_hi v144, v129 offset:9872                   ; da9c2690 90000081
	ds_load_u16_d16 v145, v129 offset:10016                     ; da982720 91000081
	ds_load_u16_d16_hi v145, v129 offset:10160                  ; da9c27b0 91000081
	ds_load_u16_d16 v146, v129 offset:10304                     ; da982840 92000081
	ds_load_u16_d16_hi v146, v129 offset:10448                  ; da9c28d0 92000081
	ds_load_u16_d16 v147, v129 offset:10592                     ; da982960 93000081
	ds_load_u16_d16_hi v147, v129 offset:10736                  ; da9c29f0 93000081
	ds_load_u16_d16 v148, v129 offset:10880                     ; da982a80 94000081
	ds_load_u16_d16_hi v148, v129 offset:11024                  ; da9c2b10 94000081
	ds_load_u16_d16 v149, v129 offset:11168                     ; da982ba0 95000081
	ds_load_u16_d16_hi v149, v129 offset:11312                  ; da9c2c30 95000081
	ds_load_u16_d16 v150, v129 offset:11456                     ; da982cc0 96000081
	ds_load_u16_d16_hi v150, v129 offset:11600                  ; da9c2d50 96000081
	ds_load_u16_d16 v151, v129 offset:11744                     ; da982de0 97000081
	ds_load_u16_d16_hi v151, v129 offset:11888                  ; da9c2e70 97000081
	ds_load_b64 v[152:153], v128 offset:2592                    ; d9d80a20 98000080
	ds_load_b64 v[154:155], v128 offset:2600                    ; d9d80a28 9a000080
	ds_load_b64 v[156:157], v128 offset:2608                    ; d9d80a30 9c000080
	ds_load_b64 v[158:159], v128 offset:2616                    ; d9d80a38 9e000080
	ds_load_b64 v[160:161], v128 offset:3872                    ; d9d80f20 a0000080
	ds_load_b64 v[162:163], v128 offset:3880                    ; d9d80f28 a2000080
	ds_load_b64 v[164:165], v128 offset:3888                    ; d9d80f30 a4000080
	ds_load_b64 v[166:167], v128 offset:3896                    ; d9d80f38 a6000080
	ds_load_u16_d16 v216, v130 offset:12032                     ; da982f00 d8000082
	ds_load_u16_d16_hi v216, v130 offset:12176                  ; da9c2f90 d8000082
	ds_load_u16_d16 v217, v130 offset:12320                     ; da983020 d9000082
	ds_load_u16_d16_hi v217, v130 offset:12464                  ; da9c30b0 d9000082
	ds_load_u16_d16 v218, v130 offset:12608                     ; da983140 da000082
	ds_load_u16_d16_hi v218, v130 offset:12752                  ; da9c31d0 da000082
	ds_load_u16_d16 v219, v130 offset:12896                     ; da983260 db000082
	ds_load_u16_d16_hi v219, v130 offset:13040                  ; da9c32f0 db000082
	ds_load_u16_d16 v220, v130 offset:13184                     ; da983380 dc000082
	ds_load_u16_d16_hi v220, v130 offset:13328                  ; da9c3410 dc000082
	ds_load_u16_d16 v221, v130 offset:13472                     ; da9834a0 dd000082
	ds_load_u16_d16_hi v221, v130 offset:13616                  ; da9c3530 dd000082
	ds_load_u16_d16 v222, v130 offset:13760                     ; da9835c0 de000082
	ds_load_u16_d16_hi v222, v130 offset:13904                  ; da9c3650 de000082
	ds_load_u16_d16 v223, v130 offset:14048                     ; da9836e0 df000082
	ds_load_u16_d16_hi v223, v130 offset:14192                  ; da9c3770 df000082
	ds_load_u16_d16 v224, v129 offset:12032                     ; da982f00 e0000081
	ds_load_u16_d16_hi v224, v129 offset:12176                  ; da9c2f90 e0000081
	ds_load_u16_d16 v225, v129 offset:12320                     ; da983020 e1000081
	ds_load_u16_d16_hi v225, v129 offset:12464                  ; da9c30b0 e1000081
	ds_load_u16_d16 v226, v129 offset:12608                     ; da983140 e2000081
	ds_load_u16_d16_hi v226, v129 offset:12752                  ; da9c31d0 e2000081
	ds_load_u16_d16 v227, v129 offset:12896                     ; da983260 e3000081
	ds_load_u16_d16_hi v227, v129 offset:13040                  ; da9c32f0 e3000081
	ds_load_u16_d16 v228, v129 offset:13184                     ; da983380 e4000081
	ds_load_u16_d16_hi v228, v129 offset:13328                  ; da9c3410 e4000081
	ds_load_u16_d16 v229, v129 offset:13472                     ; da9834a0 e5000081
	ds_load_u16_d16_hi v229, v129 offset:13616                  ; da9c3530 e5000081
	ds_load_u16_d16 v230, v129 offset:13760                     ; da9835c0 e6000081
	ds_load_u16_d16_hi v230, v129 offset:13904                  ; da9c3650 e6000081
	ds_load_u16_d16 v231, v129 offset:14048                     ; da9836e0 e7000081
	ds_load_u16_d16_hi v231, v129 offset:14192                  ; da9c3770 e7000081
	v_dual_cndmask_b32 v9, 0, v71 :: v_dual_cndmask_b32 v8, 0, v70 ; ca528e80 09088c80
	v_dual_cndmask_b32 v11, 0, v95 :: v_dual_cndmask_b32 v10, 0, v94 ; ca52be80 0b0abc80
	v_wmma_f32_16x16x16_f16 v[200:207], v[168:175], v[184:191], v[200:207] ; cc4040c8 1f2371a8
	v_wmma_f32_16x16x16_f16 v[208:215], v[176:183], v[184:191], v[208:215] ; cc4040d0 1f4371b0
	v_wmma_f32_16x16x16_f16 v[40:47], v[168:175], v[192:199], v[40:47] ; cc404028 1ca381a8
	v_wmma_f32_16x16x16_f16 v[56:63], v[176:183], v[192:199], v[56:63] ; cc404038 1ce381b0
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[200:207], v[72:79], v[136:143], v[200:207] ; cc4040c8 1f231148
	v_wmma_f32_16x16x16_f16 v[208:215], v[80:87], v[136:143], v[208:215] ; cc4040d0 1f431150
	ds_store_b128 v2, v[8:11]                                   ; db7c0000 00000802
	v_cndmask_b32_e64 v8, 0, v96, s22                           ; d5010008 005ac080
	v_cndmask_b32_e64 v9, 0, v97, s22                           ; d5010009 005ac280
	v_cndmask_b32_e64 v10, 0, v92, s22                          ; d501000a 005ab880
	v_cndmask_b32_e64 v11, 0, v93, s22                          ; d501000b 005aba80
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[40:47], v[72:79], v[144:151], v[40:47] ; cc404028 1ca32148
	v_wmma_f32_16x16x16_f16 v[56:63], v[80:87], v[144:151], v[56:63] ; cc404038 1ce32150
	ds_store_b128 v17, v[8:11]                                  ; db7c0000 00000811
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v29, v[88:91] offset:5120                     ; db7c1400 0000581d
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v15, v[116:119] offset:5120                   ; db7c1400 0000740f
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	ds_store_b128 v52, v[100:103] offset:5120                   ; db7c1400 00006434
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	ds_store_b128 v64, v[104:107] offset:5120                   ; db7c1400 00006840
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[72:73], v128                                  ; d9d80000 48000080
	ds_load_b64 v[74:75], v128 offset:8                         ; d9d80008 4a000080
	ds_load_b64 v[76:77], v128 offset:16                        ; d9d80010 4c000080
	ds_load_b64 v[78:79], v128 offset:24                        ; d9d80018 4e000080
	ds_load_b64 v[80:81], v128 offset:1280                      ; d9d80500 50000080
	ds_load_b64 v[82:83], v128 offset:1288                      ; d9d80508 52000080
	ds_load_b64 v[84:85], v128 offset:1296                      ; d9d80510 54000080
	ds_load_b64 v[86:87], v128 offset:1304                      ; d9d80518 56000080
	ds_load_u16_d16 v88, v130 offset:5120                       ; da981400 58000082
	ds_load_u16_d16_hi v88, v130 offset:5264                    ; da9c1490 58000082
	ds_load_u16_d16 v89, v130 offset:5408                       ; da981520 59000082
	ds_load_u16_d16_hi v89, v130 offset:5552                    ; da9c15b0 59000082
	ds_load_u16_d16 v90, v130 offset:5696                       ; da981640 5a000082
	ds_load_u16_d16_hi v90, v130 offset:5840                    ; da9c16d0 5a000082
	ds_load_u16_d16 v91, v130 offset:5984                       ; da981760 5b000082
	ds_load_u16_d16_hi v91, v130 offset:6128                    ; da9c17f0 5b000082
	ds_load_u16_d16 v92, v130 offset:6272                       ; da981880 5c000082
	ds_load_u16_d16_hi v92, v130 offset:6416                    ; da9c1910 5c000082
	ds_load_u16_d16 v93, v130 offset:6560                       ; da9819a0 5d000082
	ds_load_u16_d16_hi v93, v130 offset:6704                    ; da9c1a30 5d000082
	ds_load_u16_d16 v94, v130 offset:6848                       ; da981ac0 5e000082
	ds_load_u16_d16_hi v94, v130 offset:6992                    ; da9c1b50 5e000082
	ds_load_u16_d16 v95, v130 offset:7136                       ; da981be0 5f000082
	ds_load_u16_d16_hi v95, v130 offset:7280                    ; da9c1c70 5f000082
	ds_load_u16_d16 v96, v129 offset:5120                       ; da981400 60000081
	ds_load_u16_d16_hi v96, v129 offset:5264                    ; da9c1490 60000081
	ds_load_u16_d16 v97, v129 offset:5408                       ; da981520 61000081
	ds_load_u16_d16_hi v97, v129 offset:5552                    ; da9c15b0 61000081
	ds_load_u16_d16 v98, v129 offset:5696                       ; da981640 62000081
	ds_load_u16_d16_hi v98, v129 offset:5840                    ; da9c16d0 62000081
	ds_load_u16_d16 v99, v129 offset:5984                       ; da981760 63000081
	ds_load_u16_d16_hi v99, v129 offset:6128                    ; da9c17f0 63000081
	ds_load_u16_d16 v100, v129 offset:6272                      ; da981880 64000081
	ds_load_u16_d16_hi v100, v129 offset:6416                   ; da9c1910 64000081
	ds_load_u16_d16 v101, v129 offset:6560                      ; da9819a0 65000081
	ds_load_u16_d16_hi v101, v129 offset:6704                   ; da9c1a30 65000081
	ds_load_u16_d16 v102, v129 offset:6848                      ; da981ac0 66000081
	ds_load_u16_d16_hi v102, v129 offset:6992                   ; da9c1b50 66000081
	ds_load_u16_d16 v103, v129 offset:7136                      ; da981be0 67000081
	ds_load_u16_d16_hi v103, v129 offset:7280                   ; da9c1c70 67000081
	ds_load_b64 v[136:137], v128 offset:32                      ; d9d80020 88000080
	ds_load_b64 v[138:139], v128 offset:40                      ; d9d80028 8a000080
	ds_load_b64 v[140:141], v128 offset:48                      ; d9d80030 8c000080
	ds_load_b64 v[142:143], v128 offset:56                      ; d9d80038 8e000080
	ds_load_b64 v[144:145], v128 offset:1312                    ; d9d80520 90000080
	ds_load_b64 v[146:147], v128 offset:1320                    ; d9d80528 92000080
	ds_load_b64 v[148:149], v128 offset:1328                    ; d9d80530 94000080
	ds_load_b64 v[150:151], v128 offset:1336                    ; d9d80538 96000080
	ds_load_u16_d16 v168, v130 offset:7424                      ; da981d00 a8000082
	ds_load_u16_d16_hi v168, v130 offset:7568                   ; da9c1d90 a8000082
	ds_load_u16_d16 v169, v130 offset:7712                      ; da981e20 a9000082
	ds_load_u16_d16_hi v169, v130 offset:7856                   ; da9c1eb0 a9000082
	ds_load_u16_d16 v170, v130 offset:8000                      ; da981f40 aa000082
	ds_load_u16_d16_hi v170, v130 offset:8144                   ; da9c1fd0 aa000082
	ds_load_u16_d16 v171, v130 offset:8288                      ; da982060 ab000082
	ds_load_u16_d16_hi v171, v130 offset:8432                   ; da9c20f0 ab000082
	ds_load_u16_d16 v172, v130 offset:8576                      ; da982180 ac000082
	ds_load_u16_d16_hi v172, v130 offset:8720                   ; da9c2210 ac000082
	ds_load_u16_d16 v173, v130 offset:8864                      ; da9822a0 ad000082
	ds_load_u16_d16_hi v173, v130 offset:9008                   ; da9c2330 ad000082
	ds_load_u16_d16 v174, v130 offset:9152                      ; da9823c0 ae000082
	ds_load_u16_d16_hi v174, v130 offset:9296                   ; da9c2450 ae000082
	ds_load_u16_d16 v175, v130 offset:9440                      ; da9824e0 af000082
	ds_load_u16_d16_hi v175, v130 offset:9584                   ; da9c2570 af000082
	ds_load_u16_d16 v176, v129 offset:7424                      ; da981d00 b0000081
	ds_load_u16_d16_hi v176, v129 offset:7568                   ; da9c1d90 b0000081
	ds_load_u16_d16 v177, v129 offset:7712                      ; da981e20 b1000081
	ds_load_u16_d16_hi v177, v129 offset:7856                   ; da9c1eb0 b1000081
	ds_load_u16_d16 v178, v129 offset:8000                      ; da981f40 b2000081
	ds_load_u16_d16_hi v178, v129 offset:8144                   ; da9c1fd0 b2000081
	ds_load_u16_d16 v179, v129 offset:8288                      ; da982060 b3000081
	ds_load_u16_d16_hi v179, v129 offset:8432                   ; da9c20f0 b3000081
	ds_load_u16_d16 v180, v129 offset:8576                      ; da982180 b4000081
	ds_load_u16_d16_hi v180, v129 offset:8720                   ; da9c2210 b4000081
	ds_load_u16_d16 v181, v129 offset:8864                      ; da9822a0 b5000081
	ds_load_u16_d16_hi v181, v129 offset:9008                   ; da9c2330 b5000081
	ds_load_u16_d16 v182, v129 offset:9152                      ; da9823c0 b6000081
	ds_load_u16_d16_hi v182, v129 offset:9296                   ; da9c2450 b6000081
	ds_load_u16_d16 v183, v129 offset:9440                      ; da9824e0 b7000081
	ds_load_u16_d16_hi v183, v129 offset:9584                   ; da9c2570 b7000081
	v_wmma_f32_16x16x16_f16 v[200:207], v[152:159], v[216:223], v[200:207] ; cc4040c8 1f23b198
	v_wmma_f32_16x16x16_f16 v[208:215], v[160:167], v[216:223], v[208:215] ; cc4040d0 1f43b1a0
	v_wmma_f32_16x16x16_f16 v[40:47], v[152:159], v[224:231], v[40:47] ; cc404028 1ca3c198
	v_wmma_f32_16x16x16_f16 v[56:63], v[160:167], v[224:231], v[56:63] ; cc404038 1ce3c1a0
	v_cndmask_b32_e64 v8, 0, v12, s41                           ; d5010008 00a61880
	v_cndmask_b32_e64 v9, 0, v13, s41                           ; d5010009 00a61a80
	v_cndmask_b32_e64 v10, 0, v4, s41                           ; d501000a 00a60880
	v_cndmask_b32_e64 v11, 0, v5, s41                           ; d501000b 00a60a80
	v_cndmask_b32_e64 v4, 0, v26, s9                            ; d5010004 00263480
	v_cndmask_b32_e64 v5, 0, v27, s9                            ; d5010005 00263680
	v_cndmask_b32_e64 v6, 0, v18, s9                            ; d5010006 00262480
	v_cndmask_b32_e64 v7, 0, v19, s9                            ; d5010007 00262680
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[200:207], v[72:79], v[88:95], v[200:207] ; cc4040c8 1f22b148
	v_wmma_f32_16x16x16_f16 v[208:215], v[80:87], v[88:95], v[208:215] ; cc4040d0 1f42b150
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[40:47], v[72:79], v[96:103], v[40:47] ; cc404028 1ca2c148
	v_wmma_f32_16x16x16_f16 v[56:63], v[80:87], v[96:103], v[56:63] ; cc404038 1ce2c150
	ds_store_b128 v2, v[8:11] offset:2560                       ; db7c0a00 00000802
	ds_store_b128 v17, v[4:7] offset:2560                       ; db7c0a00 00000411
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v29, v[32:35] offset:9728                     ; db7c2600 0000201d
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v15, v[120:123] offset:9728                   ; db7c2600 0000780f
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v52, v[108:111] offset:9728                   ; db7c2600 00006c34
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v64, v[124:127] offset:9728                   ; db7c2600 00007c40
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v128 offset:2560                        ; d9d80a00 08000080
	ds_load_b64 v[10:11], v128 offset:2568                      ; d9d80a08 0a000080
	ds_load_b64 v[12:13], v128 offset:2576                      ; d9d80a10 0c000080
	ds_load_b64 v[14:15], v128 offset:2584                      ; d9d80a18 0e000080
	ds_load_b64 v[16:17], v128 offset:3840                      ; d9d80f00 10000080
	ds_load_b64 v[18:19], v128 offset:3848                      ; d9d80f08 12000080
	ds_load_b64 v[20:21], v128 offset:3856                      ; d9d80f10 14000080
	ds_load_b64 v[22:23], v128 offset:3864                      ; d9d80f18 16000080
	ds_load_u16_d16 v24, v130 offset:9728                       ; da982600 18000082
	ds_load_u16_d16_hi v24, v130 offset:9872                    ; da9c2690 18000082
	ds_load_u16_d16 v25, v130 offset:10016                      ; da982720 19000082
	ds_load_u16_d16_hi v25, v130 offset:10160                   ; da9c27b0 19000082
	ds_load_u16_d16 v26, v130 offset:10304                      ; da982840 1a000082
	ds_load_u16_d16_hi v26, v130 offset:10448                   ; da9c28d0 1a000082
	ds_load_u16_d16 v27, v130 offset:10592                      ; da982960 1b000082
	ds_load_u16_d16_hi v27, v130 offset:10736                   ; da9c29f0 1b000082
	ds_load_u16_d16 v28, v130 offset:10880                      ; da982a80 1c000082
	ds_load_u16_d16_hi v28, v130 offset:11024                   ; da9c2b10 1c000082
	ds_load_u16_d16 v29, v130 offset:11168                      ; da982ba0 1d000082
	ds_load_u16_d16_hi v29, v130 offset:11312                   ; da9c2c30 1d000082
	ds_load_u16_d16 v30, v130 offset:11456                      ; da982cc0 1e000082
	ds_load_u16_d16_hi v30, v130 offset:11600                   ; da9c2d50 1e000082
	ds_load_u16_d16 v31, v130 offset:11744                      ; da982de0 1f000082
	ds_load_u16_d16_hi v31, v130 offset:11888                   ; da9c2e70 1f000082
	ds_load_u16_d16 v32, v129 offset:9728                       ; da982600 20000081
	ds_load_u16_d16_hi v32, v129 offset:9872                    ; da9c2690 20000081
	ds_load_u16_d16 v33, v129 offset:10016                      ; da982720 21000081
	ds_load_u16_d16_hi v33, v129 offset:10160                   ; da9c27b0 21000081
	ds_load_u16_d16 v34, v129 offset:10304                      ; da982840 22000081
	ds_load_u16_d16_hi v34, v129 offset:10448                   ; da9c28d0 22000081
	ds_load_u16_d16 v35, v129 offset:10592                      ; da982960 23000081
	ds_load_u16_d16_hi v35, v129 offset:10736                   ; da9c29f0 23000081
	ds_load_u16_d16 v36, v129 offset:10880                      ; da982a80 24000081
	ds_load_u16_d16_hi v36, v129 offset:11024                   ; da9c2b10 24000081
	ds_load_u16_d16 v37, v129 offset:11168                      ; da982ba0 25000081
	ds_load_u16_d16_hi v37, v129 offset:11312                   ; da9c2c30 25000081
	ds_load_u16_d16 v38, v129 offset:11456                      ; da982cc0 26000081
	ds_load_u16_d16_hi v38, v129 offset:11600                   ; da9c2d50 26000081
	ds_load_u16_d16 v39, v129 offset:11744                      ; da982de0 27000081
	ds_load_u16_d16_hi v39, v129 offset:11888                   ; da9c2e70 27000081
	ds_load_b64 v[48:49], v128 offset:2592                      ; d9d80a20 30000080
	ds_load_b64 v[50:51], v128 offset:2600                      ; d9d80a28 32000080
	ds_load_b64 v[52:53], v128 offset:2608                      ; d9d80a30 34000080
	ds_load_b64 v[54:55], v128 offset:2616                      ; d9d80a38 36000080
	ds_load_b64 v[64:65], v128 offset:3872                      ; d9d80f20 40000080
	ds_load_b64 v[66:67], v128 offset:3880                      ; d9d80f28 42000080
	ds_load_b64 v[68:69], v128 offset:3888                      ; d9d80f30 44000080
	ds_load_b64 v[70:71], v128 offset:3896                      ; d9d80f38 46000080
	ds_load_u16_d16 v72, v130 offset:12032                      ; da982f00 48000082
	ds_load_u16_d16_hi v72, v130 offset:12176                   ; da9c2f90 48000082
	ds_load_u16_d16 v73, v130 offset:12320                      ; da983020 49000082
	ds_load_u16_d16_hi v73, v130 offset:12464                   ; da9c30b0 49000082
	ds_load_u16_d16 v74, v130 offset:12608                      ; da983140 4a000082
	ds_load_u16_d16_hi v74, v130 offset:12752                   ; da9c31d0 4a000082
	ds_load_u16_d16 v75, v130 offset:12896                      ; da983260 4b000082
	ds_load_u16_d16_hi v75, v130 offset:13040                   ; da9c32f0 4b000082
	ds_load_u16_d16 v76, v130 offset:13184                      ; da983380 4c000082
	ds_load_u16_d16_hi v76, v130 offset:13328                   ; da9c3410 4c000082
	ds_load_u16_d16 v77, v130 offset:13472                      ; da9834a0 4d000082
	ds_load_u16_d16_hi v77, v130 offset:13616                   ; da9c3530 4d000082
	ds_load_u16_d16 v78, v130 offset:13760                      ; da9835c0 4e000082
	ds_load_u16_d16_hi v78, v130 offset:13904                   ; da9c3650 4e000082
	ds_load_u16_d16 v79, v130 offset:14048                      ; da9836e0 4f000082
	ds_load_u16_d16_hi v79, v130 offset:14192                   ; da9c3770 4f000082
	ds_load_u16_d16 v80, v129 offset:12032                      ; da982f00 50000081
	ds_load_u16_d16_hi v80, v129 offset:12176                   ; da9c2f90 50000081
	ds_load_u16_d16 v81, v129 offset:12320                      ; da983020 51000081
	ds_load_u16_d16_hi v81, v129 offset:12464                   ; da9c30b0 51000081
	ds_load_u16_d16 v82, v129 offset:12608                      ; da983140 52000081
	ds_load_u16_d16_hi v82, v129 offset:12752                   ; da9c31d0 52000081
	ds_load_u16_d16 v83, v129 offset:12896                      ; da983260 53000081
	ds_load_u16_d16_hi v83, v129 offset:13040                   ; da9c32f0 53000081
	ds_load_u16_d16 v84, v129 offset:13184                      ; da983380 54000081
	ds_load_u16_d16_hi v84, v129 offset:13328                   ; da9c3410 54000081
	ds_load_u16_d16 v85, v129 offset:13472                      ; da9834a0 55000081
	ds_load_u16_d16_hi v85, v129 offset:13616                   ; da9c3530 55000081
	ds_load_u16_d16 v86, v129 offset:13760                      ; da9835c0 56000081
	ds_load_u16_d16_hi v86, v129 offset:13904                   ; da9c3650 56000081
	ds_load_u16_d16 v87, v129 offset:14048                      ; da9836e0 57000081
	ds_load_u16_d16_hi v87, v129 offset:14192                   ; da9c3770 57000081
	v_wmma_f32_16x16x16_f16 v[200:207], v[136:143], v[168:175], v[200:207] ; cc4040c8 1f235188
	v_wmma_f32_16x16x16_f16 v[208:215], v[144:151], v[168:175], v[208:215] ; cc4040d0 1f435190
	v_wmma_f32_16x16x16_f16 v[40:47], v[136:143], v[176:183], v[40:47] ; cc404028 1ca36188
	v_wmma_f32_16x16x16_f16 v[56:63], v[144:151], v[176:183], v[56:63] ; cc404038 1ce36190
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[200:207], v[8:15], v[24:31], v[200:207] ; cc4040c8 1f223108
	v_wmma_f32_16x16x16_f16 v[208:215], v[16:23], v[24:31], v[208:215] ; cc4040d0 1f423110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_addk_i32 s43, 0x400                                       ; b7ab0400
	v_wmma_f32_16x16x16_f16 v[40:47], v[8:15], v[32:39], v[40:47] ; cc404028 1ca24108
	v_wmma_f32_16x16x16_f16 v[56:63], v[16:23], v[32:39], v[56:63] ; cc404038 1ce24110
	s_add_u32 s13, s43, s13                                     ; 800d0d2b
	v_wmma_f32_16x16x16_f16 v[200:207], v[48:55], v[72:79], v[200:207] ; cc4040c8 1f229130
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	s_add_u32 s43, s43, s46                                     ; 802b2e2b
	v_wmma_f32_16x16x16_f16 v[208:215], v[64:71], v[72:79], v[208:215] ; cc4040d0 1f429140
	v_wmma_f32_16x16x16_f16 v[40:47], v[48:55], v[80:87], v[40:47] ; cc404028 1ca2a130
	v_lshl_add_u32 v137, s13, 4, v132                           ; d6460089 0611080d
	v_add_lshl_u32 v136, s13, v114, 4                           ; d6470088 0212e40d
	s_lshr_b32 s43, s43, 2                                      ; 852b822b
	v_wmma_f32_16x16x16_f16 v[56:63], v[64:71], v[80:87], v[56:63] ; cc404038 1ce2a140
	v_lshl_add_u32 v132, s43, 4, v132                           ; d6460084 0611082b
	v_add_lshl_u32 v114, s43, v114, 4                           ; d6470072 0212e42b
	v_add_nc_u32_e32 v137, v137, v115                           ; 4b12e789
	v_add_nc_u32_e32 v136, v136, v115                           ; 4b10e788
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_add_nc_u32_e32 v132, v132, v115                           ; 4b08e784
	v_add_nc_u32_e32 v114, v114, v115                           ; 4ae4e772
	ds_store_2addr_stride64_b32 v131, v200, v201 offset1:2      ; d83c0200 00c9c883
	ds_store_2addr_stride64_b32 v133, v202, v203 offset0:4 offset1:6 ; d83c0604 00cbca85
	ds_store_2addr_stride64_b32 v133, v204, v205 offset0:8 offset1:10 ; d83c0a08 00cdcc85
	ds_store_2addr_stride64_b32 v133, v206, v207 offset0:12 offset1:14 ; d83c0e0c 00cfce85
	ds_store_2addr_stride64_b32 v134, v40, v41 offset1:2        ; d83c0200 00292886
	ds_store_2addr_stride64_b32 v135, v42, v43 offset0:4 offset1:6 ; d83c0604 002b2a87
	ds_store_2addr_stride64_b32 v135, v44, v45 offset0:8 offset1:10 ; d83c0a08 002d2c87
	ds_store_2addr_stride64_b32 v135, v46, v47 offset0:12 offset1:14 ; d83c0e0c 002f2e87
	ds_store_2addr_stride64_b32 v136, v208, v209 offset1:2      ; d83c0200 00d1d088
	ds_store_2addr_stride64_b32 v137, v210, v211 offset0:4 offset1:6 ; d83c0604 00d3d289
	ds_store_2addr_stride64_b32 v137, v212, v213 offset0:8 offset1:10 ; d83c0a08 00d5d489
	ds_store_2addr_stride64_b32 v137, v214, v215 offset0:12 offset1:14 ; d83c0e0c 00d7d689
	ds_store_2addr_stride64_b32 v114, v56, v57 offset1:2        ; d83c0200 00393872
	ds_store_2addr_stride64_b32 v132, v58, v59 offset0:4 offset1:6 ; d83c0604 003b3a84
	ds_store_2addr_stride64_b32 v132, v60, v61 offset0:8 offset1:10 ; d83c0a08 003d3c84
	ds_store_2addr_stride64_b32 v132, v62, v63 offset0:12 offset1:14 ; d83c0e0c 003f3e84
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
