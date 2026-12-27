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
	s_cbranch_scc0 BB16                                         ; bfa106c0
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
	image_load v[4:5], v[11:13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008040b
	image_load v[6:7], [v11, v12, v14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008060b 00000e0c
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
	v_cmp_gt_u32_e64 s8, s8, v18                                ; d44c0008 00022408
	v_cmp_gt_u32_e64 s9, s9, v19                                ; d44c0009 00022609
	s_and_b32 s9, s9, s8                                        ; 8b090809
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v25, 0, v18, s9                           ; d5010019 00262480
	v_cndmask_b32_e64 v26, 0, v19, s9                           ; d501001a 00262680
	s_clause 0x1                                                ; bf850001
	image_load v[8:9], v[25:27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080819
	image_load v[18:19], [v25, v26, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081219 00001c1a
	s_movk_i32 s21, 0xff                                        ; b01500ff
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_min_u32_e32 v15, s21, v15                                 ; 261e1e15
	v_min_u32_e32 v29, s21, v0                                  ; 263a0015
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
	s_add_u32 s22, s18, -1                                      ; 8016c112
	v_lshl_add_u32 v37, v37, 2, v38                             ; d6460025 04990525
	v_lshl_add_u32 v39, v15, 1, s10                             ; d6460027 0029030f
	v_lshl_add_u32 v30, v30, 2, v31                             ; d646001e 047d051e
	v_lshl_add_u32 v32, v29, 1, s10                             ; d6460020 0029031d
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshrrev_b32_e32 v40, 2, v37                               ; 32504a82
	v_and_b32_e32 v42, 3, v37                                   ; 36544a83
	v_min_u32_e32 v41, s22, v39                                 ; 26524e16
	v_add_nc_u32_e32 v39, 1, v39                                ; 4a4e4e81
	v_and_b32_e32 v35, 3, v30                                   ; 36463c83
	v_lshrrev_b32_e32 v33, 2, v30                               ; 32423c82
	v_min_u32_e32 v34, s22, v32                                 ; 26444016
	v_add_nc_u32_e32 v32, 1, v32                                ; 4a404081
	v_mul_lo_u32 v40, v40, s18                                  ; d72c0028 00002528
	v_min_u32_e32 v39, s22, v39                                 ; 264e4e16
	v_mul_lo_u32 v33, v33, s18                                  ; d72c0021 00002521
	v_min_u32_e32 v32, s22, v32                                 ; 26404016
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
	buffer_load_b64 v[20:21], v36, s[24:27], 0 offen            ; e0540000 80461424
	buffer_load_b64 v[22:23], v33, s[24:27], 0 offen            ; e0540000 80461621
	buffer_load_b64 v[44:45], v43, s[24:27], 0 offen            ; e0540000 80462c2b
	buffer_load_b64 v[46:47], v40, s[24:27], 0 offen            ; e0540000 80462e28
	v_add_nc_u32_e32 v48, 0x80, v0                              ; 4a6000ff 00000080
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v48, s21, v48                                 ; 26606015
	v_lshrrev_b32_e32 v49, 5, v48                               ; 32626085
	v_and_b32_e32 v50, 3, v48                                   ; 36646083
	v_bfe_u32 v48, v48, 2, 3                                    ; d6100030 020d0530
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v49, v49, 2, v50                             ; d6460031 04c90531
	v_lshl_add_u32 v51, v48, 1, s10                             ; d6460033 00290330
	v_lshrrev_b32_e32 v52, 2, v49                               ; 32686282
	v_and_b32_e32 v54, 3, v49                                   ; 366c6283
	v_min_u32_e32 v53, s22, v51                                 ; 266a6616
	v_add_nc_u32_e32 v51, 1, v51                                ; 4a666681
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870124
	v_mul_lo_u32 v52, v52, s18                                  ; d72c0034 00002534
	v_min_u32_e32 v51, s22, v51                                 ; 26666616
	v_add_lshl_u32 v55, v52, v53, 2                             ; d6470037 020a6b34
	v_add_lshl_u32 v52, v52, v51, 2                             ; d6470034 020a6734
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b2
	v_add_lshl_u32 v55, v55, v54, 3                             ; d6470037 020e6d37
	v_add_lshl_u32 v52, v52, v54, 3                             ; d6470034 020e6d34
	v_add_nc_u32_e32 v60, 0xc0, v0                              ; 4a7800ff 000000c0
	v_min_u32_e32 v60, s21, v60                                 ; 26787815
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_and_b32_e32 v62, 3, v60                                   ; 367c7883
	v_lshrrev_b32_e32 v61, 5, v60                               ; 327a7885
	v_bfe_u32 v60, v60, 2, 3                                    ; d610003c 020d053c
	v_lshl_add_u32 v61, v61, 2, v62                             ; d646003d 04f9053d
	v_lshl_add_u32 v63, v60, 1, s10                             ; d646003f 0029033c
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshrrev_b32_e32 v64, 2, v61                               ; 32807a82
	v_and_b32_e32 v66, 3, v61                                   ; 36847a83
	v_min_u32_e32 v65, s22, v63                                 ; 26827e16
	v_mul_lo_u32 v64, v64, s18                                  ; d72c0040 00002540
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_lshl_u32 v67, v64, v65, 2                             ; d6470043 020a8340
	v_add_lshl_u32 v67, v67, v66, 3                             ; d6470043 020e8543
	s_clause 0x2                                                ; bf850002
	buffer_load_b64 v[56:57], v55, s[24:27], 0 offen            ; e0540000 80463837
	buffer_load_b64 v[58:59], v52, s[24:27], 0 offen            ; e0540000 80463a34
	buffer_load_b64 v[68:69], v67, s[24:27], 0 offen            ; e0540000 80464443
	v_add_nc_u32_e32 v70, 8, v13                                ; 4a8c1a88
	v_add_nc_u32_e32 v71, 9, v13                                ; 4a8e1a89
	v_add_nc_u32_e32 v72, 8, v27                                ; 4a903688
	v_add_nc_u32_e32 v73, 9, v27                                ; 4a923689
	v_add_nc_u32_e32 v63, 1, v63                                ; 4a7e7e81
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v63, s22, v63                                 ; 267e7e16
	v_add_lshl_u32 v64, v64, v63, 2                             ; d6470040 020a7f40
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_add_lshl_u32 v64, v64, v66, 3                             ; d6470040 020e8540
	s_clause 0x3                                                ; bf850003
	image_load v[42:43], [v11, v12, v70], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00082a0b 0000460c
	image_load v[54:55], [v11, v12, v71], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008360b 0000470c
	image_load v[66:67], [v25, v26, v72], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00084219 0000481a
	image_load v[70:71], [v25, v26, v73], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00084619 0000491a
	v_add_nc_u32_e32 v74, 32, v30                               ; 4a943ca0
	v_add_nc_u32_e32 v77, 32, v37                               ; 4a9a4aa0
	v_add_nc_u32_e32 v80, 32, v49                               ; 4aa062a0
	v_add_nc_u32_e32 v83, 32, v61                               ; 4aa67aa0
	v_add_nc_u32_e32 v86, 16, v13                               ; 4aac1a90
	v_add_nc_u32_e32 v87, 17, v13                               ; 4aae1a91
	v_add_nc_u32_e32 v88, 16, v27                               ; 4ab03690
	v_add_nc_u32_e32 v89, 17, v27                               ; 4ab23691
	v_lshrrev_b32_e32 v75, 2, v74                               ; 32969482
	v_and_b32_e32 v74, 3, v74                                   ; 36949483
	v_lshrrev_b32_e32 v78, 2, v77                               ; 329c9a82
	v_and_b32_e32 v77, 3, v77                                   ; 369a9a83
	v_lshrrev_b32_e32 v81, 2, v80                               ; 32a2a082
	v_and_b32_e32 v80, 3, v80                                   ; 36a0a083
	v_lshrrev_b32_e32 v84, 2, v83                               ; 32a8a682
	v_and_b32_e32 v83, 3, v83                                   ; 36a6a683
	v_mul_lo_u32 v75, v75, s18                                  ; d72c004b 0000254b
	v_mul_lo_u32 v78, v78, s18                                  ; d72c004e 0000254e
	v_mul_lo_u32 v81, v81, s18                                  ; d72c0051 00002551
	v_mul_lo_u32 v84, v84, s18                                  ; d72c0054 00002554
	v_add_lshl_u32 v76, v75, v34, 2                             ; d647004c 020a454b
	v_add_lshl_u32 v75, v75, v32, 2                             ; d647004b 020a414b
	v_add_lshl_u32 v79, v78, v41, 2                             ; d647004f 020a534e
	v_add_lshl_u32 v78, v78, v39, 2                             ; d647004e 020a4f4e
	v_add_lshl_u32 v82, v81, v53, 2                             ; d6470052 020a6b51
	s_clause 0x3                                                ; bf850003
	image_load v[72:73], [v11, v12, v86], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008480b 0000560c
	image_load v[86:87], [v11, v12, v87], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008560b 0000570c
	image_load v[90:91], [v25, v26, v88], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00085a19 0000581a
	image_load v[88:89], [v25, v26, v89], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00085819 0000591a
	v_add_lshl_u32 v81, v81, v51, 2                             ; d6470051 020a6751
	v_add_nc_u32_e32 v92, 64, v30                               ; 4ab83cc0
	v_add_nc_u32_e32 v95, 64, v37                               ; 4abe4ac0
	v_add_lshl_u32 v76, v76, v74, 3                             ; d647004c 020e954c
	v_add_lshl_u32 v75, v75, v74, 3                             ; d647004b 020e954b
	v_add_lshl_u32 v85, v84, v65, 2                             ; d6470055 020a8354
	v_add_lshl_u32 v84, v84, v63, 2                             ; d6470054 020a7f54
	v_add_lshl_u32 v79, v79, v77, 3                             ; d647004f 020e9b4f
	v_add_lshl_u32 v78, v78, v77, 3                             ; d647004e 020e9b4e
	v_add_lshl_u32 v82, v82, v80, 3                             ; d6470052 020ea152
	v_add_nc_u32_e32 v98, 64, v49                               ; 4ac462c0
	v_add_nc_u32_e32 v101, 64, v61                              ; 4aca7ac0
	v_add_lshl_u32 v81, v81, v80, 3                             ; d6470051 020ea151
	v_lshrrev_b32_e32 v93, 2, v92                               ; 32bab882
	v_and_b32_e32 v92, 3, v92                                   ; 36b8b883
	v_add_nc_u32_e32 v104, 24, v13                              ; 4ad01a98
	v_lshrrev_b32_e32 v96, 2, v95                               ; 32c0be82
	v_and_b32_e32 v95, 3, v95                                   ; 36bebe83
	v_add_nc_u32_e32 v13, 25, v13                               ; 4a1a1a99
	v_add_nc_u32_e32 v105, 24, v27                              ; 4ad23698
	v_add_lshl_u32 v85, v85, v83, 3                             ; d6470055 020ea755
	v_add_nc_u32_e32 v27, 25, v27                               ; 4a363699
	v_add_lshl_u32 v84, v84, v83, 3                             ; d6470054 020ea754
	v_lshrrev_b32_e32 v99, 2, v98                               ; 32c6c482
	v_and_b32_e32 v98, 3, v98                                   ; 36c4c483
	v_lshrrev_b32_e32 v102, 2, v101                             ; 32ccca82
	v_and_b32_e32 v101, 3, v101                                 ; 36caca83
	v_mul_lo_u32 v93, v93, s18                                  ; d72c005d 0000255d
	v_mul_lo_u32 v96, v96, s18                                  ; d72c0060 00002560
	v_mul_lo_u32 v99, v99, s18                                  ; d72c0063 00002563
	v_mul_lo_u32 v102, v102, s18                                ; d72c0066 00002566
	v_add_lshl_u32 v94, v93, v34, 2                             ; d647005e 020a455d
	v_add_lshl_u32 v93, v93, v32, 2                             ; d647005d 020a415d
	v_add_lshl_u32 v97, v96, v41, 2                             ; d6470061 020a5360
	v_add_lshl_u32 v96, v96, v39, 2                             ; d6470060 020a4f60
	v_add_lshl_u32 v100, v99, v53, 2                            ; d6470064 020a6b63
	s_clause 0x3                                                ; bf850003
	image_load v[106:107], [v11, v12, v104], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00086a0b 0000680c
	image_load v[10:11], v[11:13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080a0b
	image_load v[12:13], [v25, v26, v105], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080c19 0000691a
	image_load v[24:25], v[25:27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081819
	v_add_lshl_u32 v99, v99, v51, 2                             ; d6470063 020a6763
	v_mad_u32_u24 v29, 9, v30, v29                              ; d60b001d 04763c89
	v_add_lshl_u32 v94, v94, v92, 3                             ; d647005e 020eb95e
	s_movk_i32 s23, 0x60                                        ; b0170060
	v_add_lshl_u32 v93, v93, v92, 3                             ; d647005d 020eb95d
	v_add_lshl_u32 v103, v102, v65, 2                           ; d6470067 020a8366
	v_add_lshl_u32 v102, v102, v63, 2                           ; d6470066 020a7f66
	v_add_lshl_u32 v97, v97, v95, 3                             ; d6470061 020ebf61
	v_mad_u32_u24 v15, 9, v37, v15                              ; d60b000f 043e4a89
	v_add_lshl_u32 v96, v96, v95, 3                             ; d6470060 020ebf60
	v_add_lshl_u32 v100, v100, v98, 3                           ; d6470064 020ec564
	v_mad_u32_u24 v48, 9, v49, v48                              ; d60b0030 04c26289
	v_add_nc_u32_e32 v30, s23, v30                              ; 4a3c3c17
	v_add_lshl_u32 v99, v99, v98, 3                             ; d6470063 020ec563
	v_add_nc_u32_e32 v49, s23, v49                              ; 4a626217
	v_add_nc_u32_e32 v37, s23, v37                              ; 4a4a4a17
	v_mad_u32_u24 v60, 9, v61, v60                              ; d60b003c 04f27a89
	v_add_nc_u32_e32 v61, s23, v61                              ; 4a7a7a17
	v_add_lshl_u32 v103, v103, v101, 3                          ; d6470067 020ecb67
	v_add_lshl_u32 v102, v102, v101, 3                          ; d6470066 020ecb66
	v_lshrrev_b32_e32 v108, 2, v30                              ; 32d83c82
	v_and_b32_e32 v30, 3, v30                                   ; 363c3c83
	v_lshrrev_b32_e32 v110, 2, v49                              ; 32dc6282
	v_and_b32_e32 v49, 3, v49                                   ; 36626283
	v_lshrrev_b32_e32 v109, 2, v37                              ; 32da4a82
	v_and_b32_e32 v37, 3, v37                                   ; 364a4a83
	v_lshrrev_b32_e32 v111, 2, v61                              ; 32de7a82
	v_and_b32_e32 v61, 3, v61                                   ; 367a7a83
	v_mul_lo_u32 v108, v108, s18                                ; d72c006c 0000256c
	v_mul_lo_u32 v110, v110, s18                                ; d72c006e 0000256e
	v_mul_lo_u32 v109, v109, s18                                ; d72c006d 0000256d
	v_mul_lo_u32 v111, v111, s18                                ; d72c006f 0000256f
	v_add_lshl_u32 v34, v108, v34, 2                            ; d6470022 020a456c
	v_add_lshl_u32 v108, v108, v32, 2                           ; d647006c 020a416c
	v_add_lshl_u32 v53, v110, v53, 2                            ; d6470035 020a6b6e
	v_add_lshl_u32 v110, v110, v51, 2                           ; d647006e 020a676e
	v_add_lshl_u32 v41, v109, v41, 2                            ; d6470029 020a536d
	v_add_lshl_u32 v109, v109, v39, 2                           ; d647006d 020a4f6d
	v_add_lshl_u32 v34, v34, v30, 3                             ; d6470022 020e3d22
	v_add_lshl_u32 v108, v108, v30, 3                           ; d647006c 020e3d6c
	v_add_lshl_u32 v65, v111, v65, 2                            ; d6470041 020a836f
	v_add_lshl_u32 v111, v111, v63, 2                           ; d647006f 020a7f6f
	v_add_lshl_u32 v53, v53, v49, 3                             ; d6470035 020e6335
	v_add_lshl_u32 v110, v110, v49, 3                           ; d647006e 020e636e
	v_add_lshl_u32 v41, v41, v37, 3                             ; d6470029 020e4b29
	v_add_lshl_u32 v109, v109, v37, 3                           ; d647006d 020e4b6d
	v_add_lshl_u32 v65, v65, v61, 3                             ; d6470041 020e7b41
	v_add_lshl_u32 v111, v111, v61, 3                           ; d647006f 020e7b6f
	s_clause 0x18                                               ; bf850018
	buffer_load_b64 v[38:39], v64, s[24:27], 0 offen            ; e0540000 80462640
	buffer_load_b64 v[112:113], v76, s[24:27], 0 offen          ; e0540000 8046704c
	buffer_load_b64 v[114:115], v75, s[24:27], 0 offen          ; e0540000 8046724b
	buffer_load_b64 v[116:117], v79, s[24:27], 0 offen          ; e0540000 8046744f
	buffer_load_b64 v[118:119], v78, s[24:27], 0 offen          ; e0540000 8046764e
	buffer_load_b64 v[76:77], v82, s[24:27], 0 offen            ; e0540000 80464c52
	buffer_load_b64 v[78:79], v81, s[24:27], 0 offen            ; e0540000 80464e51
	buffer_load_b64 v[80:81], v85, s[24:27], 0 offen            ; e0540000 80465055
	buffer_load_b64 v[82:83], v84, s[24:27], 0 offen            ; e0540000 80465254
	buffer_load_b64 v[120:121], v94, s[24:27], 0 offen          ; e0540000 8046785e
	buffer_load_b64 v[122:123], v93, s[24:27], 0 offen          ; e0540000 80467a5d
	buffer_load_b64 v[92:93], v97, s[24:27], 0 offen            ; e0540000 80465c61
	buffer_load_b64 v[94:95], v96, s[24:27], 0 offen            ; e0540000 80465e60
	buffer_load_b64 v[124:125], v100, s[24:27], 0 offen         ; e0540000 80467c64
	buffer_load_b64 v[126:127], v99, s[24:27], 0 offen          ; e0540000 80467e63
	buffer_load_b64 v[96:97], v103, s[24:27], 0 offen           ; e0540000 80466067
	buffer_load_b64 v[98:99], v102, s[24:27], 0 offen           ; e0540000 80466266
	buffer_load_b64 v[32:33], v34, s[24:27], 0 offen            ; e0540000 80462022
	buffer_load_b64 v[34:35], v108, s[24:27], 0 offen           ; e0540000 8046226c
	buffer_load_b64 v[100:101], v41, s[24:27], 0 offen          ; e0540000 80466429
	buffer_load_b64 v[102:103], v109, s[24:27], 0 offen         ; e0540000 8046666d
	buffer_load_b64 v[128:129], v53, s[24:27], 0 offen          ; e0540000 80468035
	buffer_load_b64 v[130:131], v110, s[24:27], 0 offen         ; e0540000 8046826e
	buffer_load_b64 v[132:133], v65, s[24:27], 0 offen          ; e0540000 80468441
	buffer_load_b64 v[134:135], v111, s[24:27], 0 offen         ; e0540000 8046866f
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v17, 5, v17, v16                              ; d60b0011 04422285
	v_lshlrev_b32_e32 v29, 4, v29                               ; 303a3a84
	v_lshlrev_b32_e32 v48, 4, v48                               ; 30606084
	v_lshlrev_b32_e32 v15, 4, v15                               ; 301e1e84
	v_lshlrev_b32_e32 v60, 4, v60                               ; 30787884
	v_mbcnt_lo_u32_b32 v136, -1, 0                              ; d71f0088 000100c1
	s_waitcnt vmcnt(47)                                         ; bf89bff7
	v_dual_cndmask_b32 v109, 0, v5 :: v_dual_cndmask_b32 v108, 0, v4 ; ca520a80 6d6c0880
	s_waitcnt vmcnt(46)                                         ; bf89bbf7
	v_dual_cndmask_b32 v111, 0, v7 :: v_dual_cndmask_b32 v110, 0, v6 ; ca520e80 6f6e0c80
	s_bfe_u32 s24, s13, 0x40015                                 ; 9318ff0d 00040015
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_lshlrev_b32_e32 v17, 4, v17                               ; 30222284
	v_and_b32_e32 v137, 15, v136                                ; 3713108f
	s_waitcnt vmcnt(45)                                         ; bf89b7f7
	v_cndmask_b32_e64 v4, 0, v8, s9                             ; d5010004 00261080
	v_cndmask_b32_e64 v5, 0, v9, s9                             ; d5010005 00261280
	s_waitcnt vmcnt(44)                                         ; bf89b3f7
	v_cndmask_b32_e64 v6, 0, v18, s9                            ; d5010006 00262480
	s_mul_i32 s25, s24, 0xa00                                   ; 9619ff18 00000a00
	v_cndmask_b32_e64 v7, 0, v19, s9                            ; d5010007 00262680
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_lshlrev_b32_e32 v139, 1, v137                             ; 31171281
	v_mad_u32_u24 v138, 0x50, v137, s25                         ; d60b008a 006712ff 00000050
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c9
	s_lshr_b32 s26, s13, 3                                      ; 851a830d
	s_add_u32 s27, s13, 16                                      ; 801b900d
	v_lshl_add_u32 v140, s26, 4, v139                           ; d646008c 062d081a
	s_lshr_b32 s28, s27, 3                                      ; 851c831b
	v_lshl_add_u32 v139, s28, 4, v139                           ; d646008b 062d081c
	ds_store_b128 v2, v[108:111]                                ; db7c0000 00006c02
	ds_store_b128 v17, v[4:7]                                   ; db7c0000 00000411
	s_waitcnt vmcnt(42)                                         ; bf89abf7
	ds_store_b128 v29, v[20:23] offset:5120                     ; db7c1400 0000141d
	s_waitcnt vmcnt(40)                                         ; bf89a3f7
	ds_store_b128 v15, v[44:47] offset:5120                     ; db7c1400 00002c0f
	v_and_b32_e32 v136, -16, v136                               ; 371110d0
	s_lshl_b32 s24, s24, 10                                     ; 84188a18
	v_lshlrev_b32_e32 v137, 2, v137                             ; 31131282
	s_add_u32 s29, s24, s13                                     ; 801d0d18
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_lshlrev_b32_e32 v142, 4, v136                             ; 311d1084
	s_lshr_b32 s29, s29, 2                                      ; 851d821d
	s_add_u32 s30, s24, s27                                     ; 801e1b18
	v_add_lshl_u32 v141, s29, v136, 4                           ; d647008d 0213101d
	s_lshr_b32 s30, s30, 2                                      ; 851e821e
	v_lshl_add_u32 v143, s29, 4, v142                           ; d646008f 0639081d
	v_add_lshl_u32 v144, s30, v136, 4                           ; d6470090 0213101e
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3) ; bf870193
	v_add_nc_u32_e32 v141, v141, v137                           ; 4b1b138d
	v_add_nc_u32_e32 v143, v143, v137                           ; 4b1f138f
	v_add_nc_u32_e32 v144, v144, v137                           ; 4b211390
	s_waitcnt vmcnt(38)                                         ; bf899bf7
	ds_store_b128 v48, v[56:59] offset:5120                     ; db7c1400 00003830
	s_addk_i32 s24, 0x400                                       ; b7980400
	v_lshl_add_u32 v145, s30, 4, v142                           ; d6460091 0639081e
	s_waitcnt vmcnt(37)                                         ; bf8997f7
	v_dual_mov_b32 v36, v68 :: v_dual_mov_b32 v37, v69          ; ca100144 24240145
	s_add_u32 s13, s24, s13                                     ; 800d0d18
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_nc_u32_e32 v145, v145, v137                           ; 4b231391
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	s_add_u32 s24, s24, s27                                     ; 80181b18
	v_add_lshl_u32 v146, s13, v136, 4                           ; d6470092 0213100d
	v_lshl_add_u32 v147, s13, 4, v142                           ; d6460093 0639080d
	s_lshr_b32 s24, s24, 2                                      ; 85188218
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870249
	v_lshl_add_u32 v142, s24, 4, v142                           ; d646008e 06390818
	v_add_lshl_u32 v136, s24, v136, 4                           ; d6470088 02131018
	v_add_nc_u32_e32 v146, v146, v137                           ; 4b251392
	v_add_nc_u32_e32 v147, v147, v137                           ; 4b271393
	v_add_nc_u32_e32 v142, v142, v137                           ; 4b1d138e
	v_add_nc_u32_e32 v136, v136, v137                           ; 4b111388
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v60, v[36:39] offset:5120                     ; db7c1400 0000243c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[152:153], v138                                ; d9d80000 9800008a
	ds_load_b64 v[154:155], v138 offset:8                       ; d9d80008 9a00008a
	ds_load_b64 v[156:157], v138 offset:16                      ; d9d80010 9c00008a
	ds_load_b64 v[158:159], v138 offset:24                      ; d9d80018 9e00008a
	ds_load_b64 v[160:161], v138 offset:1280                    ; d9d80500 a000008a
	ds_load_b64 v[162:163], v138 offset:1288                    ; d9d80508 a200008a
	ds_load_b64 v[164:165], v138 offset:1296                    ; d9d80510 a400008a
	ds_load_b64 v[166:167], v138 offset:1304                    ; d9d80518 a600008a
	ds_load_u16_d16 v168, v140 offset:5120                      ; da981400 a800008c
	ds_load_u16_d16_hi v168, v140 offset:5264                   ; da9c1490 a800008c
	ds_load_u16_d16 v169, v140 offset:5408                      ; da981520 a900008c
	ds_load_u16_d16_hi v169, v140 offset:5552                   ; da9c15b0 a900008c
	ds_load_u16_d16 v170, v140 offset:5696                      ; da981640 aa00008c
	ds_load_u16_d16_hi v170, v140 offset:5840                   ; da9c16d0 aa00008c
	ds_load_u16_d16 v171, v140 offset:5984                      ; da981760 ab00008c
	ds_load_u16_d16_hi v171, v140 offset:6128                   ; da9c17f0 ab00008c
	ds_load_u16_d16 v172, v140 offset:6272                      ; da981880 ac00008c
	ds_load_u16_d16_hi v172, v140 offset:6416                   ; da9c1910 ac00008c
	ds_load_u16_d16 v173, v140 offset:6560                      ; da9819a0 ad00008c
	ds_load_u16_d16_hi v173, v140 offset:6704                   ; da9c1a30 ad00008c
	ds_load_u16_d16 v174, v140 offset:6848                      ; da981ac0 ae00008c
	ds_load_u16_d16_hi v174, v140 offset:6992                   ; da9c1b50 ae00008c
	ds_load_u16_d16 v175, v140 offset:7136                      ; da981be0 af00008c
	ds_load_u16_d16_hi v175, v140 offset:7280                   ; da9c1c70 af00008c
	ds_load_u16_d16 v176, v139 offset:5120                      ; da981400 b000008b
	ds_load_u16_d16_hi v176, v139 offset:5264                   ; da9c1490 b000008b
	ds_load_u16_d16 v177, v139 offset:5408                      ; da981520 b100008b
	ds_load_u16_d16_hi v177, v139 offset:5552                   ; da9c15b0 b100008b
	ds_load_u16_d16 v178, v139 offset:5696                      ; da981640 b200008b
	ds_load_u16_d16_hi v178, v139 offset:5840                   ; da9c16d0 b200008b
	ds_load_u16_d16 v179, v139 offset:5984                      ; da981760 b300008b
	ds_load_u16_d16_hi v179, v139 offset:6128                   ; da9c17f0 b300008b
	ds_load_u16_d16 v180, v139 offset:6272                      ; da981880 b400008b
	ds_load_u16_d16_hi v180, v139 offset:6416                   ; da9c1910 b400008b
	ds_load_u16_d16 v181, v139 offset:6560                      ; da9819a0 b500008b
	ds_load_u16_d16_hi v181, v139 offset:6704                   ; da9c1a30 b500008b
	ds_load_u16_d16 v182, v139 offset:6848                      ; da981ac0 b600008b
	ds_load_u16_d16_hi v182, v139 offset:6992                   ; da9c1b50 b600008b
	ds_load_u16_d16 v183, v139 offset:7136                      ; da981be0 b700008b
	ds_load_u16_d16_hi v183, v139 offset:7280                   ; da9c1c70 b700008b
	ds_load_b64 v[184:185], v138 offset:32                      ; d9d80020 b800008a
	ds_load_b64 v[186:187], v138 offset:40                      ; d9d80028 ba00008a
	ds_load_b64 v[188:189], v138 offset:48                      ; d9d80030 bc00008a
	ds_load_b64 v[190:191], v138 offset:56                      ; d9d80038 be00008a
	ds_load_b64 v[192:193], v138 offset:1312                    ; d9d80520 c000008a
	ds_load_b64 v[194:195], v138 offset:1320                    ; d9d80528 c200008a
	ds_load_b64 v[196:197], v138 offset:1328                    ; d9d80530 c400008a
	ds_load_b64 v[198:199], v138 offset:1336                    ; d9d80538 c600008a
	ds_load_u16_d16 v200, v140 offset:7424                      ; da981d00 c800008c
	ds_load_u16_d16_hi v200, v140 offset:7568                   ; da9c1d90 c800008c
	ds_load_u16_d16 v201, v140 offset:7712                      ; da981e20 c900008c
	ds_load_u16_d16_hi v201, v140 offset:7856                   ; da9c1eb0 c900008c
	ds_load_u16_d16 v202, v140 offset:8000                      ; da981f40 ca00008c
	ds_load_u16_d16_hi v202, v140 offset:8144                   ; da9c1fd0 ca00008c
	ds_load_u16_d16 v203, v140 offset:8288                      ; da982060 cb00008c
	ds_load_u16_d16_hi v203, v140 offset:8432                   ; da9c20f0 cb00008c
	ds_load_u16_d16 v204, v140 offset:8576                      ; da982180 cc00008c
	ds_load_u16_d16_hi v204, v140 offset:8720                   ; da9c2210 cc00008c
	ds_load_u16_d16 v205, v140 offset:8864                      ; da9822a0 cd00008c
	ds_load_u16_d16_hi v205, v140 offset:9008                   ; da9c2330 cd00008c
	ds_load_u16_d16 v206, v140 offset:9152                      ; da9823c0 ce00008c
	ds_load_u16_d16_hi v206, v140 offset:9296                   ; da9c2450 ce00008c
	ds_load_u16_d16 v207, v140 offset:9440                      ; da9824e0 cf00008c
	ds_load_u16_d16_hi v207, v140 offset:9584                   ; da9c2570 cf00008c
	ds_load_u16_d16 v208, v139 offset:7424                      ; da981d00 d000008b
	ds_load_u16_d16_hi v208, v139 offset:7568                   ; da9c1d90 d000008b
	ds_load_u16_d16 v209, v139 offset:7712                      ; da981e20 d100008b
	ds_load_u16_d16_hi v209, v139 offset:7856                   ; da9c1eb0 d100008b
	ds_load_u16_d16 v210, v139 offset:8000                      ; da981f40 d200008b
	ds_load_u16_d16_hi v210, v139 offset:8144                   ; da9c1fd0 d200008b
	ds_load_u16_d16 v211, v139 offset:8288                      ; da982060 d300008b
	ds_load_u16_d16_hi v211, v139 offset:8432                   ; da9c20f0 d300008b
	ds_load_u16_d16 v212, v139 offset:8576                      ; da982180 d400008b
	ds_load_u16_d16_hi v212, v139 offset:8720                   ; da9c2210 d400008b
	ds_load_u16_d16 v213, v139 offset:8864                      ; da9822a0 d500008b
	ds_load_u16_d16_hi v213, v139 offset:9008                   ; da9c2330 d500008b
	ds_load_u16_d16 v214, v139 offset:9152                      ; da9823c0 d600008b
	ds_load_u16_d16_hi v214, v139 offset:9296                   ; da9c2450 d600008b
	ds_load_u16_d16 v215, v139 offset:9440                      ; da9824e0 d700008b
	ds_load_u16_d16_hi v215, v139 offset:9584                   ; da9c2570 d700008b
	v_dual_cndmask_b32 v5, 0, v43 :: v_dual_cndmask_b32 v4, 0, v42 ; ca525680 05045480
	v_dual_cndmask_b32 v7, 0, v55 :: v_dual_cndmask_b32 v6, 0, v54 ; ca526e80 07066c80
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[216:223], v[152:159], v[168:175], 0 ; cc4040d8 1a035198
	v_wmma_f32_16x16x16_f16 v[224:231], v[160:167], v[168:175], 0 ; cc4040e0 1a0351a0
	ds_store_b128 v2, v[4:7] offset:2560                        ; db7c0a00 00000402
	v_cndmask_b32_e64 v4, 0, v66, s9                            ; d5010004 00268480
	v_cndmask_b32_e64 v5, 0, v67, s9                            ; d5010005 00268680
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[40:47], v[152:159], v[176:183], 0 ; cc404028 1a036198
	v_wmma_f32_16x16x16_f16 v[152:159], v[160:167], v[176:183], 0 ; cc404098 1a0361a0
	v_cndmask_b32_e64 v6, 0, v70, s9                            ; d5010006 00268c80
	v_cndmask_b32_e64 v7, 0, v71, s9                            ; d5010007 00268e80
	ds_store_b128 v17, v[4:7] offset:2560                       ; db7c0a00 00000411
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	ds_store_b128 v29, v[112:115] offset:9728                   ; db7c2600 0000701d
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	ds_store_b128 v15, v[116:119] offset:9728                   ; db7c2600 0000740f
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v48, v[76:79] offset:9728                     ; db7c2600 00004c30
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v60, v[80:83] offset:9728                     ; db7c2600 0000503c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[64:65], v138 offset:2560                      ; d9d80a00 4000008a
	ds_load_b64 v[66:67], v138 offset:2568                      ; d9d80a08 4200008a
	ds_load_b64 v[68:69], v138 offset:2576                      ; d9d80a10 4400008a
	ds_load_b64 v[70:71], v138 offset:2584                      ; d9d80a18 4600008a
	ds_load_b64 v[112:113], v138 offset:3840                    ; d9d80f00 7000008a
	ds_load_b64 v[114:115], v138 offset:3848                    ; d9d80f08 7200008a
	ds_load_b64 v[116:117], v138 offset:3856                    ; d9d80f10 7400008a
	ds_load_b64 v[118:119], v138 offset:3864                    ; d9d80f18 7600008a
	ds_load_u16_d16 v160, v140 offset:9728                      ; da982600 a000008c
	ds_load_u16_d16_hi v160, v140 offset:9872                   ; da9c2690 a000008c
	ds_load_u16_d16 v161, v140 offset:10016                     ; da982720 a100008c
	ds_load_u16_d16_hi v161, v140 offset:10160                  ; da9c27b0 a100008c
	ds_load_u16_d16 v162, v140 offset:10304                     ; da982840 a200008c
	ds_load_u16_d16_hi v162, v140 offset:10448                  ; da9c28d0 a200008c
	ds_load_u16_d16 v163, v140 offset:10592                     ; da982960 a300008c
	ds_load_u16_d16_hi v163, v140 offset:10736                  ; da9c29f0 a300008c
	ds_load_u16_d16 v164, v140 offset:10880                     ; da982a80 a400008c
	ds_load_u16_d16_hi v164, v140 offset:11024                  ; da9c2b10 a400008c
	ds_load_u16_d16 v165, v140 offset:11168                     ; da982ba0 a500008c
	ds_load_u16_d16_hi v165, v140 offset:11312                  ; da9c2c30 a500008c
	ds_load_u16_d16 v166, v140 offset:11456                     ; da982cc0 a600008c
	ds_load_u16_d16_hi v166, v140 offset:11600                  ; da9c2d50 a600008c
	ds_load_u16_d16 v167, v140 offset:11744                     ; da982de0 a700008c
	ds_load_u16_d16_hi v167, v140 offset:11888                  ; da9c2e70 a700008c
	ds_load_u16_d16 v168, v139 offset:9728                      ; da982600 a800008b
	ds_load_u16_d16_hi v168, v139 offset:9872                   ; da9c2690 a800008b
	ds_load_u16_d16 v169, v139 offset:10016                     ; da982720 a900008b
	ds_load_u16_d16_hi v169, v139 offset:10160                  ; da9c27b0 a900008b
	ds_load_u16_d16 v170, v139 offset:10304                     ; da982840 aa00008b
	ds_load_u16_d16_hi v170, v139 offset:10448                  ; da9c28d0 aa00008b
	ds_load_u16_d16 v171, v139 offset:10592                     ; da982960 ab00008b
	ds_load_u16_d16_hi v171, v139 offset:10736                  ; da9c29f0 ab00008b
	ds_load_u16_d16 v172, v139 offset:10880                     ; da982a80 ac00008b
	ds_load_u16_d16_hi v172, v139 offset:11024                  ; da9c2b10 ac00008b
	ds_load_u16_d16 v173, v139 offset:11168                     ; da982ba0 ad00008b
	ds_load_u16_d16_hi v173, v139 offset:11312                  ; da9c2c30 ad00008b
	ds_load_u16_d16 v174, v139 offset:11456                     ; da982cc0 ae00008b
	ds_load_u16_d16_hi v174, v139 offset:11600                  ; da9c2d50 ae00008b
	ds_load_u16_d16 v175, v139 offset:11744                     ; da982de0 af00008b
	ds_load_u16_d16_hi v175, v139 offset:11888                  ; da9c2e70 af00008b
	ds_load_b64 v[176:177], v138 offset:2592                    ; d9d80a20 b000008a
	ds_load_b64 v[178:179], v138 offset:2600                    ; d9d80a28 b200008a
	ds_load_b64 v[180:181], v138 offset:2608                    ; d9d80a30 b400008a
	ds_load_b64 v[182:183], v138 offset:2616                    ; d9d80a38 b600008a
	ds_load_b64 v[232:233], v138 offset:3872                    ; d9d80f20 e800008a
	ds_load_b64 v[234:235], v138 offset:3880                    ; d9d80f28 ea00008a
	ds_load_b64 v[236:237], v138 offset:3888                    ; d9d80f30 ec00008a
	ds_load_b64 v[238:239], v138 offset:3896                    ; d9d80f38 ee00008a
	ds_load_u16_d16 v240, v140 offset:12032                     ; da982f00 f000008c
	ds_load_u16_d16_hi v240, v140 offset:12176                  ; da9c2f90 f000008c
	ds_load_u16_d16 v241, v140 offset:12320                     ; da983020 f100008c
	ds_load_u16_d16_hi v241, v140 offset:12464                  ; da9c30b0 f100008c
	ds_load_u16_d16 v242, v140 offset:12608                     ; da983140 f200008c
	ds_load_u16_d16_hi v242, v140 offset:12752                  ; da9c31d0 f200008c
	ds_load_u16_d16 v243, v140 offset:12896                     ; da983260 f300008c
	ds_load_u16_d16_hi v243, v140 offset:13040                  ; da9c32f0 f300008c
	ds_load_u16_d16 v244, v140 offset:13184                     ; da983380 f400008c
	ds_load_u16_d16_hi v244, v140 offset:13328                  ; da9c3410 f400008c
	ds_load_u16_d16 v245, v140 offset:13472                     ; da9834a0 f500008c
	ds_load_u16_d16_hi v245, v140 offset:13616                  ; da9c3530 f500008c
	ds_load_u16_d16 v246, v140 offset:13760                     ; da9835c0 f600008c
	ds_load_u16_d16_hi v246, v140 offset:13904                  ; da9c3650 f600008c
	ds_load_u16_d16 v247, v140 offset:14048                     ; da9836e0 f700008c
	ds_load_u16_d16_hi v247, v140 offset:14192                  ; da9c3770 f700008c
	ds_load_u16_d16 v248, v139 offset:12032                     ; da982f00 f800008b
	ds_load_u16_d16_hi v248, v139 offset:12176                  ; da9c2f90 f800008b
	ds_load_u16_d16 v249, v139 offset:12320                     ; da983020 f900008b
	ds_load_u16_d16_hi v249, v139 offset:12464                  ; da9c30b0 f900008b
	ds_load_u16_d16 v250, v139 offset:12608                     ; da983140 fa00008b
	ds_load_u16_d16_hi v250, v139 offset:12752                  ; da9c31d0 fa00008b
	ds_load_u16_d16 v251, v139 offset:12896                     ; da983260 fb00008b
	ds_load_u16_d16_hi v251, v139 offset:13040                  ; da9c32f0 fb00008b
	ds_load_u16_d16 v252, v139 offset:13184                     ; da983380 fc00008b
	ds_load_u16_d16_hi v252, v139 offset:13328                  ; da9c3410 fc00008b
	ds_load_u16_d16 v253, v139 offset:13472                     ; da9834a0 fd00008b
	ds_load_u16_d16_hi v253, v139 offset:13616                  ; da9c3530 fd00008b
	ds_load_u16_d16 v254, v139 offset:13760                     ; da9835c0 fe00008b
	ds_load_u16_d16_hi v254, v139 offset:13904                  ; da9c3650 fe00008b
	ds_load_u16_d16 v255, v139 offset:14048                     ; da9836e0 ff00008b
	ds_load_u16_d16_hi v255, v139 offset:14192                  ; da9c3770 ff00008b
	v_dual_cndmask_b32 v5, 0, v73 :: v_dual_cndmask_b32 v4, 0, v72 ; ca529280 05049080
	v_dual_cndmask_b32 v7, 0, v87 :: v_dual_cndmask_b32 v6, 0, v86 ; ca52ae80 0706ac80
	v_wmma_f32_16x16x16_f16 v[216:223], v[184:191], v[200:207], v[216:223] ; cc4040d8 1f6391b8
	v_wmma_f32_16x16x16_f16 v[224:231], v[192:199], v[200:207], v[224:231] ; cc4040e0 1f8391c0
	v_wmma_f32_16x16x16_f16 v[40:47], v[184:191], v[208:215], v[40:47] ; cc404028 1ca3a1b8
	v_wmma_f32_16x16x16_f16 v[152:159], v[192:199], v[208:215], v[152:159] ; cc404098 1e63a1c0
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[216:223], v[64:71], v[160:167], v[216:223] ; cc4040d8 1f634140
	v_wmma_f32_16x16x16_f16 v[224:231], v[112:119], v[160:167], v[224:231] ; cc4040e0 1f834170
	ds_store_b128 v2, v[4:7]                                    ; db7c0000 00000402
	v_cndmask_b32_e64 v4, 0, v90, s9                            ; d5010004 0026b480
	v_cndmask_b32_e64 v5, 0, v91, s9                            ; d5010005 0026b680
	v_cndmask_b32_e64 v6, 0, v88, s9                            ; d5010006 0026b080
	v_cndmask_b32_e64 v7, 0, v89, s9                            ; d5010007 0026b280
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[40:47], v[64:71], v[168:175], v[40:47] ; cc404028 1ca35140
	v_wmma_f32_16x16x16_f16 v[152:159], v[112:119], v[168:175], v[152:159] ; cc404098 1e635170
	ds_store_b128 v17, v[4:7]                                   ; db7c0000 00000411
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v29, v[120:123] offset:5120                   ; db7c1400 0000781d
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v15, v[92:95] offset:5120                     ; db7c1400 00005c0f
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	ds_store_b128 v48, v[124:127] offset:5120                   ; db7c1400 00007c30
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	ds_store_b128 v60, v[96:99] offset:5120                     ; db7c1400 0000603c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[64:65], v138                                  ; d9d80000 4000008a
	ds_load_b64 v[66:67], v138 offset:8                         ; d9d80008 4200008a
	ds_load_b64 v[68:69], v138 offset:16                        ; d9d80010 4400008a
	ds_load_b64 v[70:71], v138 offset:24                        ; d9d80018 4600008a
	ds_load_b64 v[72:73], v138 offset:1280                      ; d9d80500 4800008a
	ds_load_b64 v[74:75], v138 offset:1288                      ; d9d80508 4a00008a
	ds_load_b64 v[76:77], v138 offset:1296                      ; d9d80510 4c00008a
	ds_load_b64 v[78:79], v138 offset:1304                      ; d9d80518 4e00008a
	ds_load_u16_d16 v80, v140 offset:5120                       ; da981400 5000008c
	ds_load_u16_d16_hi v80, v140 offset:5264                    ; da9c1490 5000008c
	ds_load_u16_d16 v81, v140 offset:5408                       ; da981520 5100008c
	ds_load_u16_d16_hi v81, v140 offset:5552                    ; da9c15b0 5100008c
	ds_load_u16_d16 v82, v140 offset:5696                       ; da981640 5200008c
	ds_load_u16_d16_hi v82, v140 offset:5840                    ; da9c16d0 5200008c
	ds_load_u16_d16 v83, v140 offset:5984                       ; da981760 5300008c
	ds_load_u16_d16_hi v83, v140 offset:6128                    ; da9c17f0 5300008c
	ds_load_u16_d16 v84, v140 offset:6272                       ; da981880 5400008c
	ds_load_u16_d16_hi v84, v140 offset:6416                    ; da9c1910 5400008c
	ds_load_u16_d16 v85, v140 offset:6560                       ; da9819a0 5500008c
	ds_load_u16_d16_hi v85, v140 offset:6704                    ; da9c1a30 5500008c
	ds_load_u16_d16 v86, v140 offset:6848                       ; da981ac0 5600008c
	ds_load_u16_d16_hi v86, v140 offset:6992                    ; da9c1b50 5600008c
	ds_load_u16_d16 v87, v140 offset:7136                       ; da981be0 5700008c
	ds_load_u16_d16_hi v87, v140 offset:7280                    ; da9c1c70 5700008c
	ds_load_u16_d16 v88, v139 offset:5120                       ; da981400 5800008b
	ds_load_u16_d16_hi v88, v139 offset:5264                    ; da9c1490 5800008b
	ds_load_u16_d16 v89, v139 offset:5408                       ; da981520 5900008b
	ds_load_u16_d16_hi v89, v139 offset:5552                    ; da9c15b0 5900008b
	ds_load_u16_d16 v90, v139 offset:5696                       ; da981640 5a00008b
	ds_load_u16_d16_hi v90, v139 offset:5840                    ; da9c16d0 5a00008b
	ds_load_u16_d16 v91, v139 offset:5984                       ; da981760 5b00008b
	ds_load_u16_d16_hi v91, v139 offset:6128                    ; da9c17f0 5b00008b
	ds_load_u16_d16 v92, v139 offset:6272                       ; da981880 5c00008b
	ds_load_u16_d16_hi v92, v139 offset:6416                    ; da9c1910 5c00008b
	ds_load_u16_d16 v93, v139 offset:6560                       ; da9819a0 5d00008b
	ds_load_u16_d16_hi v93, v139 offset:6704                    ; da9c1a30 5d00008b
	ds_load_u16_d16 v94, v139 offset:6848                       ; da981ac0 5e00008b
	ds_load_u16_d16_hi v94, v139 offset:6992                    ; da9c1b50 5e00008b
	ds_load_u16_d16 v95, v139 offset:7136                       ; da981be0 5f00008b
	ds_load_u16_d16_hi v95, v139 offset:7280                    ; da9c1c70 5f00008b
	ds_load_b64 v[112:113], v138 offset:32                      ; d9d80020 7000008a
	ds_load_b64 v[114:115], v138 offset:40                      ; d9d80028 7200008a
	ds_load_b64 v[116:117], v138 offset:48                      ; d9d80030 7400008a
	ds_load_b64 v[118:119], v138 offset:56                      ; d9d80038 7600008a
	ds_load_b64 v[120:121], v138 offset:1312                    ; d9d80520 7800008a
	ds_load_b64 v[122:123], v138 offset:1320                    ; d9d80528 7a00008a
	ds_load_b64 v[124:125], v138 offset:1328                    ; d9d80530 7c00008a
	ds_load_b64 v[126:127], v138 offset:1336                    ; d9d80538 7e00008a
	ds_load_u16_d16 v160, v140 offset:7424                      ; da981d00 a000008c
	ds_load_u16_d16_hi v160, v140 offset:7568                   ; da9c1d90 a000008c
	ds_load_u16_d16 v161, v140 offset:7712                      ; da981e20 a100008c
	ds_load_u16_d16_hi v161, v140 offset:7856                   ; da9c1eb0 a100008c
	ds_load_u16_d16 v162, v140 offset:8000                      ; da981f40 a200008c
	ds_load_u16_d16_hi v162, v140 offset:8144                   ; da9c1fd0 a200008c
	ds_load_u16_d16 v163, v140 offset:8288                      ; da982060 a300008c
	ds_load_u16_d16_hi v163, v140 offset:8432                   ; da9c20f0 a300008c
	ds_load_u16_d16 v164, v140 offset:8576                      ; da982180 a400008c
	ds_load_u16_d16_hi v164, v140 offset:8720                   ; da9c2210 a400008c
	ds_load_u16_d16 v165, v140 offset:8864                      ; da9822a0 a500008c
	ds_load_u16_d16_hi v165, v140 offset:9008                   ; da9c2330 a500008c
	ds_load_u16_d16 v166, v140 offset:9152                      ; da9823c0 a600008c
	ds_load_u16_d16_hi v166, v140 offset:9296                   ; da9c2450 a600008c
	ds_load_u16_d16 v167, v140 offset:9440                      ; da9824e0 a700008c
	ds_load_u16_d16_hi v167, v140 offset:9584                   ; da9c2570 a700008c
	ds_load_u16_d16 v168, v139 offset:7424                      ; da981d00 a800008b
	ds_load_u16_d16_hi v168, v139 offset:7568                   ; da9c1d90 a800008b
	ds_load_u16_d16 v169, v139 offset:7712                      ; da981e20 a900008b
	ds_load_u16_d16_hi v169, v139 offset:7856                   ; da9c1eb0 a900008b
	ds_load_u16_d16 v170, v139 offset:8000                      ; da981f40 aa00008b
	ds_load_u16_d16_hi v170, v139 offset:8144                   ; da9c1fd0 aa00008b
	ds_load_u16_d16 v171, v139 offset:8288                      ; da982060 ab00008b
	ds_load_u16_d16_hi v171, v139 offset:8432                   ; da9c20f0 ab00008b
	ds_load_u16_d16 v172, v139 offset:8576                      ; da982180 ac00008b
	ds_load_u16_d16_hi v172, v139 offset:8720                   ; da9c2210 ac00008b
	ds_load_u16_d16 v173, v139 offset:8864                      ; da9822a0 ad00008b
	ds_load_u16_d16_hi v173, v139 offset:9008                   ; da9c2330 ad00008b
	ds_load_u16_d16 v174, v139 offset:9152                      ; da9823c0 ae00008b
	ds_load_u16_d16_hi v174, v139 offset:9296                   ; da9c2450 ae00008b
	ds_load_u16_d16 v175, v139 offset:9440                      ; da9824e0 af00008b
	ds_load_u16_d16_hi v175, v139 offset:9584                   ; da9c2570 af00008b
	v_dual_cndmask_b32 v5, 0, v107 :: v_dual_cndmask_b32 v4, 0, v106 ; ca52d680 0504d480
	v_dual_cndmask_b32 v7, 0, v11 :: v_dual_cndmask_b32 v6, 0, v10 ; ca521680 07061480
	v_wmma_f32_16x16x16_f16 v[216:223], v[176:183], v[240:247], v[216:223] ; cc4040d8 1f63e1b0
	v_wmma_f32_16x16x16_f16 v[224:231], v[232:239], v[240:247], v[224:231] ; cc4040e0 1f83e1e8
	v_wmma_f32_16x16x16_f16 v[40:47], v[176:183], v[248:255], v[40:47] ; cc404028 1ca3f1b0
	v_wmma_f32_16x16x16_f16 v[152:159], v[232:239], v[248:255], v[152:159] ; cc404098 1e63f1e8
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[216:223], v[64:71], v[80:87], v[216:223] ; cc4040d8 1f62a140
	v_wmma_f32_16x16x16_f16 v[224:231], v[72:79], v[80:87], v[224:231] ; cc4040e0 1f82a148
	ds_store_b128 v2, v[4:7] offset:2560                        ; db7c0a00 00000402
	v_cndmask_b32_e64 v4, 0, v12, s9                            ; d5010004 00261880
	v_cndmask_b32_e64 v5, 0, v13, s9                            ; d5010005 00261a80
	v_cndmask_b32_e64 v6, 0, v24, s9                            ; d5010006 00263080
	v_cndmask_b32_e64 v7, 0, v25, s9                            ; d5010007 00263280
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[40:47], v[64:71], v[88:95], v[40:47] ; cc404028 1ca2b140
	v_wmma_f32_16x16x16_f16 v[152:159], v[72:79], v[88:95], v[152:159] ; cc404098 1e62b148
	ds_store_b128 v17, v[4:7] offset:2560                       ; db7c0a00 00000411
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v29, v[32:35] offset:9728                     ; db7c2600 0000201d
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v15, v[100:103] offset:9728                   ; db7c2600 0000640f
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v48, v[128:131] offset:9728                   ; db7c2600 00008030
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v60, v[132:135] offset:9728                   ; db7c2600 0000843c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v138 offset:2560                        ; d9d80a00 0800008a
	ds_load_b64 v[10:11], v138 offset:2568                      ; d9d80a08 0a00008a
	ds_load_b64 v[12:13], v138 offset:2576                      ; d9d80a10 0c00008a
	ds_load_b64 v[14:15], v138 offset:2584                      ; d9d80a18 0e00008a
	ds_load_b64 v[16:17], v138 offset:3840                      ; d9d80f00 1000008a
	ds_load_b64 v[18:19], v138 offset:3848                      ; d9d80f08 1200008a
	ds_load_b64 v[20:21], v138 offset:3856                      ; d9d80f10 1400008a
	ds_load_b64 v[22:23], v138 offset:3864                      ; d9d80f18 1600008a
	ds_load_u16_d16 v24, v140 offset:9728                       ; da982600 1800008c
	ds_load_u16_d16_hi v24, v140 offset:9872                    ; da9c2690 1800008c
	ds_load_u16_d16 v25, v140 offset:10016                      ; da982720 1900008c
	ds_load_u16_d16_hi v25, v140 offset:10160                   ; da9c27b0 1900008c
	ds_load_u16_d16 v26, v140 offset:10304                      ; da982840 1a00008c
	ds_load_u16_d16_hi v26, v140 offset:10448                   ; da9c28d0 1a00008c
	ds_load_u16_d16 v27, v140 offset:10592                      ; da982960 1b00008c
	ds_load_u16_d16_hi v27, v140 offset:10736                   ; da9c29f0 1b00008c
	ds_load_u16_d16 v28, v140 offset:10880                      ; da982a80 1c00008c
	ds_load_u16_d16_hi v28, v140 offset:11024                   ; da9c2b10 1c00008c
	ds_load_u16_d16 v29, v140 offset:11168                      ; da982ba0 1d00008c
	ds_load_u16_d16_hi v29, v140 offset:11312                   ; da9c2c30 1d00008c
	ds_load_u16_d16 v30, v140 offset:11456                      ; da982cc0 1e00008c
	ds_load_u16_d16_hi v30, v140 offset:11600                   ; da9c2d50 1e00008c
	ds_load_u16_d16 v31, v140 offset:11744                      ; da982de0 1f00008c
	ds_load_u16_d16_hi v31, v140 offset:11888                   ; da9c2e70 1f00008c
	ds_load_u16_d16 v32, v139 offset:9728                       ; da982600 2000008b
	ds_load_u16_d16_hi v32, v139 offset:9872                    ; da9c2690 2000008b
	ds_load_u16_d16 v33, v139 offset:10016                      ; da982720 2100008b
	ds_load_u16_d16_hi v33, v139 offset:10160                   ; da9c27b0 2100008b
	ds_load_u16_d16 v34, v139 offset:10304                      ; da982840 2200008b
	ds_load_u16_d16_hi v34, v139 offset:10448                   ; da9c28d0 2200008b
	ds_load_u16_d16 v35, v139 offset:10592                      ; da982960 2300008b
	ds_load_u16_d16_hi v35, v139 offset:10736                   ; da9c29f0 2300008b
	ds_load_u16_d16 v36, v139 offset:10880                      ; da982a80 2400008b
	ds_load_u16_d16_hi v36, v139 offset:11024                   ; da9c2b10 2400008b
	ds_load_u16_d16 v37, v139 offset:11168                      ; da982ba0 2500008b
	ds_load_u16_d16_hi v37, v139 offset:11312                   ; da9c2c30 2500008b
	ds_load_u16_d16 v38, v139 offset:11456                      ; da982cc0 2600008b
	ds_load_u16_d16_hi v38, v139 offset:11600                   ; da9c2d50 2600008b
	ds_load_u16_d16 v39, v139 offset:11744                      ; da982de0 2700008b
	ds_load_u16_d16_hi v39, v139 offset:11888                   ; da9c2e70 2700008b
	ds_load_b64 v[48:49], v138 offset:2592                      ; d9d80a20 3000008a
	ds_load_b64 v[50:51], v138 offset:2600                      ; d9d80a28 3200008a
	ds_load_b64 v[52:53], v138 offset:2608                      ; d9d80a30 3400008a
	ds_load_b64 v[54:55], v138 offset:2616                      ; d9d80a38 3600008a
	ds_load_b64 v[56:57], v138 offset:3872                      ; d9d80f20 3800008a
	ds_load_b64 v[58:59], v138 offset:3880                      ; d9d80f28 3a00008a
	ds_load_b64 v[60:61], v138 offset:3888                      ; d9d80f30 3c00008a
	ds_load_b64 v[62:63], v138 offset:3896                      ; d9d80f38 3e00008a
	ds_load_u16_d16 v64, v140 offset:12032                      ; da982f00 4000008c
	ds_load_u16_d16_hi v64, v140 offset:12176                   ; da9c2f90 4000008c
	ds_load_u16_d16 v65, v140 offset:12320                      ; da983020 4100008c
	ds_load_u16_d16_hi v65, v140 offset:12464                   ; da9c30b0 4100008c
	ds_load_u16_d16 v66, v140 offset:12608                      ; da983140 4200008c
	ds_load_u16_d16_hi v66, v140 offset:12752                   ; da9c31d0 4200008c
	ds_load_u16_d16 v67, v140 offset:12896                      ; da983260 4300008c
	ds_load_u16_d16_hi v67, v140 offset:13040                   ; da9c32f0 4300008c
	ds_load_u16_d16 v68, v140 offset:13184                      ; da983380 4400008c
	ds_load_u16_d16_hi v68, v140 offset:13328                   ; da9c3410 4400008c
	ds_load_u16_d16 v69, v140 offset:13472                      ; da9834a0 4500008c
	ds_load_u16_d16_hi v69, v140 offset:13616                   ; da9c3530 4500008c
	ds_load_u16_d16 v70, v140 offset:13760                      ; da9835c0 4600008c
	ds_load_u16_d16_hi v70, v140 offset:13904                   ; da9c3650 4600008c
	ds_load_u16_d16 v71, v140 offset:14048                      ; da9836e0 4700008c
	ds_load_u16_d16_hi v71, v140 offset:14192                   ; da9c3770 4700008c
	ds_load_u16_d16 v72, v139 offset:12032                      ; da982f00 4800008b
	ds_load_u16_d16_hi v72, v139 offset:12176                   ; da9c2f90 4800008b
	ds_load_u16_d16 v73, v139 offset:12320                      ; da983020 4900008b
	ds_load_u16_d16_hi v73, v139 offset:12464                   ; da9c30b0 4900008b
	ds_load_u16_d16 v74, v139 offset:12608                      ; da983140 4a00008b
	ds_load_u16_d16_hi v74, v139 offset:12752                   ; da9c31d0 4a00008b
	ds_load_u16_d16 v75, v139 offset:12896                      ; da983260 4b00008b
	ds_load_u16_d16_hi v75, v139 offset:13040                   ; da9c32f0 4b00008b
	ds_load_u16_d16 v76, v139 offset:13184                      ; da983380 4c00008b
	ds_load_u16_d16_hi v76, v139 offset:13328                   ; da9c3410 4c00008b
	ds_load_u16_d16 v77, v139 offset:13472                      ; da9834a0 4d00008b
	ds_load_u16_d16_hi v77, v139 offset:13616                   ; da9c3530 4d00008b
	ds_load_u16_d16 v78, v139 offset:13760                      ; da9835c0 4e00008b
	ds_load_u16_d16_hi v78, v139 offset:13904                   ; da9c3650 4e00008b
	ds_load_u16_d16 v79, v139 offset:14048                      ; da9836e0 4f00008b
	ds_load_u16_d16_hi v79, v139 offset:14192                   ; da9c3770 4f00008b
	v_wmma_f32_16x16x16_f16 v[216:223], v[112:119], v[160:167], v[216:223] ; cc4040d8 1f634170
	v_wmma_f32_16x16x16_f16 v[224:231], v[120:127], v[160:167], v[224:231] ; cc4040e0 1f834178
	v_wmma_f32_16x16x16_f16 v[40:47], v[112:119], v[168:175], v[40:47] ; cc404028 1ca35170
	v_wmma_f32_16x16x16_f16 v[152:159], v[120:127], v[168:175], v[152:159] ; cc404098 1e635178
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[216:223], v[8:15], v[24:31], v[216:223] ; cc4040d8 1f623108
	v_wmma_f32_16x16x16_f16 v[224:231], v[16:23], v[24:31], v[224:231] ; cc4040e0 1f823110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_wmma_f32_16x16x16_f16 v[40:47], v[8:15], v[32:39], v[40:47] ; cc404028 1ca24108
	v_wmma_f32_16x16x16_f16 v[152:159], v[16:23], v[32:39], v[152:159] ; cc404098 1e624110
	v_wmma_f32_16x16x16_f16 v[216:223], v[48:55], v[64:71], v[216:223] ; cc4040d8 1f628130
	v_wmma_f32_16x16x16_f16 v[224:231], v[56:63], v[64:71], v[224:231] ; cc4040e0 1f828138
	v_wmma_f32_16x16x16_f16 v[40:47], v[48:55], v[72:79], v[40:47] ; cc404028 1ca29130
	v_wmma_f32_16x16x16_f16 v[152:159], v[56:63], v[72:79], v[152:159] ; cc404098 1e629138
	ds_store_2addr_stride64_b32 v141, v216, v217 offset1:2      ; d83c0200 00d9d88d
	ds_store_2addr_stride64_b32 v143, v218, v219 offset0:4 offset1:6 ; d83c0604 00dbda8f
	ds_store_2addr_stride64_b32 v143, v220, v221 offset0:8 offset1:10 ; d83c0a08 00dddc8f
	ds_store_2addr_stride64_b32 v143, v222, v223 offset0:12 offset1:14 ; d83c0e0c 00dfde8f
	ds_store_2addr_stride64_b32 v144, v40, v41 offset1:2        ; d83c0200 00292890
	ds_store_2addr_stride64_b32 v145, v42, v43 offset0:4 offset1:6 ; d83c0604 002b2a91
	ds_store_2addr_stride64_b32 v145, v44, v45 offset0:8 offset1:10 ; d83c0a08 002d2c91
	ds_store_2addr_stride64_b32 v145, v46, v47 offset0:12 offset1:14 ; d83c0e0c 002f2e91
	ds_store_2addr_stride64_b32 v146, v224, v225 offset1:2      ; d83c0200 00e1e092
	ds_store_2addr_stride64_b32 v147, v226, v227 offset0:4 offset1:6 ; d83c0604 00e3e293
	ds_store_2addr_stride64_b32 v147, v228, v229 offset0:8 offset1:10 ; d83c0a08 00e5e493
	ds_store_2addr_stride64_b32 v147, v230, v231 offset0:12 offset1:14 ; d83c0e0c 00e7e693
	ds_store_2addr_stride64_b32 v136, v152, v153 offset1:2      ; d83c0200 00999888
	ds_store_2addr_stride64_b32 v142, v154, v155 offset0:4 offset1:6 ; d83c0604 009b9a8e
	ds_store_2addr_stride64_b32 v142, v156, v157 offset0:8 offset1:10 ; d83c0a08 009d9c8e
	ds_store_2addr_stride64_b32 v142, v158, v159 offset0:12 offset1:14 ; d83c0e0c 009f9e8e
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
