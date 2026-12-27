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
	s_cbranch_scc0 BB16                                         ; bfa10b6e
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
	s_movk_i32 s23, 0x80                                        ; b0170080
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	v_add_nc_u32_e32 v48, s23, v0                               ; 4a600017
	v_min_u32_e32 v48, s21, v48                                 ; 26606015
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_lshrrev_b32_e32 v49, 5, v48                               ; 32626085
	v_and_b32_e32 v50, 3, v48                                   ; 36646083
	v_bfe_u32 v48, v48, 2, 3                                    ; d6100030 020d0530
	v_lshl_add_u32 v49, v49, 2, v50                             ; d6460031 04c90531
	v_lshl_add_u32 v51, v48, 1, s10                             ; d6460033 00290330
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870242
	v_lshrrev_b32_e32 v52, 2, v49                               ; 32686282
	v_and_b32_e32 v54, 3, v49                                   ; 366c6283
	v_min_u32_e32 v53, s22, v51                                 ; 266a6616
	v_add_nc_u32_e32 v51, 1, v51                                ; 4a666681
	v_mul_lo_u32 v52, v52, s18                                  ; d72c0034 00002534
	v_min_u32_e32 v51, s22, v51                                 ; 26666616
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_add_lshl_u32 v55, v52, v53, 2                             ; d6470037 020a6b34
	v_add_lshl_u32 v52, v52, v51, 2                             ; d6470034 020a6734
	v_add_lshl_u32 v55, v55, v54, 3                             ; d6470037 020e6d37
	v_add_lshl_u32 v52, v52, v54, 3                             ; d6470034 020e6d34
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[56:57], v55, s[24:27], 0 offen            ; e0540000 80463837
	buffer_load_b64 v[58:59], v52, s[24:27], 0 offen            ; e0540000 80463a34
	s_movk_i32 s28, 0xc0                                        ; b01c00c0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	v_add_nc_u32_e32 v60, s28, v0                               ; 4a78001c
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
	v_add_lshl_u32 v79, v79, v77, 3                             ; d647004f 020e9b4f
	v_add_lshl_u32 v84, v84, v63, 2                             ; d6470054 020a7f54
	v_add_lshl_u32 v78, v78, v77, 3                             ; d647004e 020e9b4e
	v_add_lshl_u32 v82, v82, v80, 3                             ; d6470052 020ea152
	v_add_nc_u32_e32 v98, 64, v49                               ; 4ac462c0
	v_add_nc_u32_e32 v101, 64, v61                              ; 4aca7ac0
	v_add_lshl_u32 v81, v81, v80, 3                             ; d6470051 020ea151
	v_lshrrev_b32_e32 v93, 2, v92                               ; 32bab882
	v_and_b32_e32 v92, 3, v92                                   ; 36b8b883
	v_lshrrev_b32_e32 v96, 2, v95                               ; 32c0be82
	v_and_b32_e32 v95, 3, v95                                   ; 36bebe83
	v_add_nc_u32_e32 v104, 24, v13                              ; 4ad01a98
	v_add_nc_u32_e32 v105, 25, v13                              ; 4ad21a99
	v_add_nc_u32_e32 v106, 24, v27                              ; 4ad43698
	v_add_lshl_u32 v85, v85, v83, 3                             ; d6470055 020ea755
	v_add_nc_u32_e32 v107, 25, v27                              ; 4ad63699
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
	image_load v[108:109], [v11, v12, v104], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00086c0b 0000680c
	image_load v[104:105], [v11, v12, v105], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008680b 0000690c
	image_load v[110:111], [v25, v26, v106], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00086e19 00006a1a
	image_load v[106:107], [v25, v26, v107], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00086a19 00006b1a
	v_add_lshl_u32 v99, v99, v51, 2                             ; d6470063 020a6763
	s_movk_i32 s29, 0x60                                        ; b01d0060
	v_add_lshl_u32 v94, v94, v92, 3                             ; d647005e 020eb95e
	v_add_lshl_u32 v93, v93, v92, 3                             ; d647005d 020eb95d
	v_add_lshl_u32 v103, v102, v65, 2                           ; d6470067 020a8366
	v_add_lshl_u32 v102, v102, v63, 2                           ; d6470066 020a7f66
	v_add_lshl_u32 v97, v97, v95, 3                             ; d6470061 020ebf61
	v_add_lshl_u32 v96, v96, v95, 3                             ; d6470060 020ebf60
	v_add_lshl_u32 v100, v100, v98, 3                           ; d6470064 020ec564
	v_add_nc_u32_e32 v118, s29, v49                             ; 4aec621d
	v_add_nc_u32_e32 v112, s29, v30                             ; 4ae03c1d
	v_add_nc_u32_e32 v121, s29, v61                             ; 4af27a1d
	v_add_nc_u32_e32 v115, s29, v37                             ; 4ae64a1d
	v_add_lshl_u32 v99, v99, v98, 3                             ; d6470063 020ec563
	v_add_nc_u32_e32 v124, 32, v13                              ; 4af81aa0
	v_add_nc_u32_e32 v125, 33, v13                              ; 4afa1aa1
	v_add_lshl_u32 v103, v103, v101, 3                          ; d6470067 020ecb67
	v_add_nc_u32_e32 v126, 32, v27                              ; 4afc36a0
	v_add_lshl_u32 v102, v102, v101, 3                          ; d6470066 020ecb66
	v_add_nc_u32_e32 v127, 33, v27                              ; 4afe36a1
	v_lshrrev_b32_e32 v119, 2, v118                             ; 32eeec82
	v_and_b32_e32 v118, 3, v118                                 ; 36ecec83
	v_lshrrev_b32_e32 v113, 2, v112                             ; 32e2e082
	v_and_b32_e32 v112, 3, v112                                 ; 36e0e083
	v_lshrrev_b32_e32 v122, 2, v121                             ; 32f4f282
	v_and_b32_e32 v121, 3, v121                                 ; 36f2f283
	v_lshrrev_b32_e32 v116, 2, v115                             ; 32e8e682
	v_and_b32_e32 v115, 3, v115                                 ; 36e6e683
	v_mul_lo_u32 v119, v119, s18                                ; d72c0077 00002577
	v_mul_lo_u32 v113, v113, s18                                ; d72c0071 00002571
	v_mul_lo_u32 v122, v122, s18                                ; d72c007a 0000257a
	v_mul_lo_u32 v116, v116, s18                                ; d72c0074 00002574
	v_add_lshl_u32 v120, v119, v53, 2                           ; d6470078 020a6b77
	v_add_lshl_u32 v119, v119, v51, 2                           ; d6470077 020a6777
	v_add_lshl_u32 v114, v113, v34, 2                           ; d6470072 020a4571
	v_add_lshl_u32 v113, v113, v32, 2                           ; d6470071 020a4171
	v_add_lshl_u32 v123, v122, v65, 2                           ; d647007b 020a837a
	s_clause 0x3                                                ; bf850003
	image_load v[128:129], [v11, v12, v124], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008800b 00007c0c
	image_load v[124:125], [v11, v12, v125], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00087c0b 00007d0c
	image_load v[130:131], [v25, v26, v126], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00088219 00007e1a
	image_load v[126:127], [v25, v26, v127], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00087e19 00007f1a
	v_add_lshl_u32 v122, v122, v63, 2                           ; d647007a 020a7f7a
	v_add_nc_u32_e32 v132, s23, v30                             ; 4b083c17
	v_add_nc_u32_e32 v135, s23, v37                             ; 4b0e4a17
	v_add_lshl_u32 v120, v120, v118, 3                          ; d6470078 020eed78
	v_add_lshl_u32 v119, v119, v118, 3                          ; d6470077 020eed77
	v_add_lshl_u32 v117, v116, v41, 2                           ; d6470075 020a5374
	v_add_lshl_u32 v116, v116, v39, 2                           ; d6470074 020a4f74
	v_add_lshl_u32 v114, v114, v112, 3                          ; d6470072 020ee172
	v_add_lshl_u32 v113, v113, v112, 3                          ; d6470071 020ee171
	v_add_lshl_u32 v123, v123, v121, 3                          ; d647007b 020ef37b
	v_add_lshl_u32 v122, v122, v121, 3                          ; d647007a 020ef37a
	v_lshrrev_b32_e32 v133, 2, v132                             ; 330b0882
	v_and_b32_e32 v132, 3, v132                                 ; 37090883
	v_lshrrev_b32_e32 v136, 2, v135                             ; 33110e82
	v_and_b32_e32 v135, 3, v135                                 ; 370f0e83
	v_add_lshl_u32 v117, v117, v115, 3                          ; d6470075 020ee775
	v_add_lshl_u32 v116, v116, v115, 3                          ; d6470074 020ee774
	v_mul_lo_u32 v133, v133, s18                                ; d72c0085 00002585
	v_mul_lo_u32 v136, v136, s18                                ; d72c0088 00002588
	v_add_lshl_u32 v134, v133, v34, 2                           ; d6470086 020a4585
	v_add_lshl_u32 v133, v133, v32, 2                           ; d6470085 020a4185
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870243
	v_add_lshl_u32 v137, v136, v41, 2                           ; d6470089 020a5388
	v_add_lshl_u32 v136, v136, v39, 2                           ; d6470088 020a4f88
	v_add_lshl_u32 v134, v134, v132, 3                          ; d6470086 020f0986
	v_add_lshl_u32 v133, v133, v132, 3                          ; d6470085 020f0985
	v_add_lshl_u32 v137, v137, v135, 3                          ; d6470089 020f0f89
	v_add_lshl_u32 v136, v136, v135, 3                          ; d6470088 020f0f88
	s_clause 0x1c                                               ; bf85001c
	buffer_load_b64 v[142:143], v64, s[24:27], 0 offen          ; e0540000 80468e40
	buffer_load_b64 v[144:145], v76, s[24:27], 0 offen          ; e0540000 8046904c
	buffer_load_b64 v[146:147], v75, s[24:27], 0 offen          ; e0540000 8046924b
	buffer_load_b64 v[148:149], v79, s[24:27], 0 offen          ; e0540000 8046944f
	buffer_load_b64 v[150:151], v78, s[24:27], 0 offen          ; e0540000 8046964e
	buffer_load_b64 v[76:77], v82, s[24:27], 0 offen            ; e0540000 80464c52
	buffer_load_b64 v[78:79], v81, s[24:27], 0 offen            ; e0540000 80464e51
	buffer_load_b64 v[80:81], v85, s[24:27], 0 offen            ; e0540000 80465055
	buffer_load_b64 v[82:83], v84, s[24:27], 0 offen            ; e0540000 80465254
	buffer_load_b64 v[152:153], v94, s[24:27], 0 offen          ; e0540000 8046985e
	buffer_load_b64 v[154:155], v93, s[24:27], 0 offen          ; e0540000 80469a5d
	buffer_load_b64 v[92:93], v97, s[24:27], 0 offen            ; e0540000 80465c61
	buffer_load_b64 v[94:95], v96, s[24:27], 0 offen            ; e0540000 80465e60
	buffer_load_b64 v[156:157], v100, s[24:27], 0 offen         ; e0540000 80469c64
	buffer_load_b64 v[158:159], v99, s[24:27], 0 offen          ; e0540000 80469e63
	buffer_load_b64 v[96:97], v103, s[24:27], 0 offen           ; e0540000 80466067
	buffer_load_b64 v[98:99], v102, s[24:27], 0 offen           ; e0540000 80466266
	buffer_load_b64 v[100:101], v114, s[24:27], 0 offen         ; e0540000 80466472
	buffer_load_b64 v[102:103], v113, s[24:27], 0 offen         ; e0540000 80466671
	buffer_load_b64 v[112:113], v117, s[24:27], 0 offen         ; e0540000 80467075
	buffer_load_b64 v[114:115], v116, s[24:27], 0 offen         ; e0540000 80467274
	buffer_load_b64 v[160:161], v120, s[24:27], 0 offen         ; e0540000 8046a078
	buffer_load_b64 v[162:163], v119, s[24:27], 0 offen         ; e0540000 8046a277
	buffer_load_b64 v[116:117], v123, s[24:27], 0 offen         ; e0540000 8046747b
	buffer_load_b64 v[118:119], v122, s[24:27], 0 offen         ; e0540000 8046767a
	buffer_load_b64 v[120:121], v134, s[24:27], 0 offen         ; e0540000 80467886
	buffer_load_b64 v[122:123], v133, s[24:27], 0 offen         ; e0540000 80467a85
	buffer_load_b64 v[132:133], v137, s[24:27], 0 offen         ; e0540000 80468489
	buffer_load_b64 v[134:135], v136, s[24:27], 0 offen         ; e0540000 80468688
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v17, 5, v17, v16                              ; d60b0011 04422285
	v_mad_u32_u24 v29, 9, v30, v29                              ; d60b001d 04763c89
	v_mad_u32_u24 v48, 9, v49, v48                              ; d60b0030 04c26289
	v_mad_u32_u24 v15, 9, v37, v15                              ; d60b000f 043e4a89
	v_mad_u32_u24 v60, 9, v61, v60                              ; d60b003c 04f27a89
	v_mbcnt_lo_u32_b32 v138, -1, 0                              ; d71f008a 000100c1
	s_waitcnt vmcnt(55)                                         ; bf89dff7
	v_dual_cndmask_b32 v169, 0, v5 :: v_dual_cndmask_b32 v168, 0, v4 ; ca520a80 a9a80880
	s_waitcnt vmcnt(54)                                         ; bf89dbf7
	v_dual_cndmask_b32 v171, 0, v7 :: v_dual_cndmask_b32 v170, 0, v6 ; ca520e80 abaa0c80
	s_bfe_u32 s30, s13, 0x40015                                 ; 931eff0d 00040015
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_lshlrev_b32_e32 v17, 4, v17                               ; 30222284
	v_lshlrev_b32_e32 v29, 4, v29                               ; 303a3a84
	v_lshlrev_b32_e32 v48, 4, v48                               ; 30606084
	v_lshlrev_b32_e32 v15, 4, v15                               ; 301e1e84
	v_lshlrev_b32_e32 v60, 4, v60                               ; 30787884
	s_mul_i32 s31, s30, 0xa00                                   ; 961fff1e 00000a00
	v_and_b32_e32 v139, 15, v138                                ; 3717148f
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	s_waitcnt vmcnt(53)                                         ; bf89d7f7
	v_cndmask_b32_e64 v4, 0, v8, s9                             ; d5010004 00261080
	v_cndmask_b32_e64 v5, 0, v9, s9                             ; d5010005 00261280
	s_waitcnt vmcnt(52)                                         ; bf89d3f7
	v_cndmask_b32_e64 v6, 0, v18, s9                            ; d5010006 00262480
	v_cndmask_b32_e64 v7, 0, v19, s9                            ; d5010007 00262680
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	v_mad_u32_u24 v140, 0x50, v139, s31                         ; d60b008c 007f16ff 00000050
	v_lshlrev_b32_e32 v141, 1, v139                             ; 311b1681
	s_lshr_b32 s40, s13, 3                                      ; 8528830d
	v_add_nc_u32_e32 v165, s23, v49                             ; 4b4a6217
	s_add_u32 s41, s13, 16                                      ; 8029900d
	v_mov_b32_e32 v1, v140                                      ; 7e02038c
	v_lshl_add_u32 v164, s40, 4, v141                           ; d64600a4 06350828
	s_lshr_b32 s42, s41, 3                                      ; 852a8329
	v_lshrrev_b32_e32 v166, 2, v165                             ; 334d4a82
	v_lshl_add_u32 v141, s42, 4, v141                           ; d646008d 0635082a
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_mul_lo_u32 v166, v166, s18                                ; d72c00a6 000025a6
	v_mov_b32_e32 v3, v141                                      ; 7e06038d
	s_waitcnt vmcnt(45)                                         ; bf89b7f7
	v_dual_mov_b32 v141, v69 :: v_dual_mov_b32 v140, v68        ; ca100145 8d8c0144
	ds_store_b128 v2, v[168:171]                                ; db7c0000 0000a802
	ds_store_b128 v17, v[4:7]                                   ; db7c0000 00000411
	ds_store_b128 v29, v[20:23] offset:5120                     ; db7c1400 0000141d
	ds_store_b128 v15, v[44:47] offset:5120                     ; db7c1400 00002c0f
	ds_store_b128 v48, v[56:59] offset:5120                     ; db7c1400 00003830
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v60, v[140:143] offset:5120                   ; db7c1400 00008c3c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[168:169], v1                                  ; d9d80000 a8000001
	ds_load_b64 v[170:171], v1 offset:8                         ; d9d80008 aa000001
	ds_load_b64 v[172:173], v1 offset:16                        ; d9d80010 ac000001
	ds_load_b64 v[174:175], v1 offset:24                        ; d9d80018 ae000001
	ds_load_b64 v[176:177], v1 offset:1280                      ; d9d80500 b0000001
	ds_load_b64 v[178:179], v1 offset:1288                      ; d9d80508 b2000001
	ds_load_b64 v[180:181], v1 offset:1296                      ; d9d80510 b4000001
	ds_load_b64 v[182:183], v1 offset:1304                      ; d9d80518 b6000001
	ds_load_u16_d16 v184, v164 offset:5120                      ; da981400 b80000a4
	ds_load_u16_d16_hi v184, v164 offset:5264                   ; da9c1490 b80000a4
	ds_load_u16_d16 v185, v164 offset:5408                      ; da981520 b90000a4
	ds_load_u16_d16_hi v185, v164 offset:5552                   ; da9c15b0 b90000a4
	ds_load_u16_d16 v186, v164 offset:5696                      ; da981640 ba0000a4
	ds_load_u16_d16_hi v186, v164 offset:5840                   ; da9c16d0 ba0000a4
	ds_load_u16_d16 v187, v164 offset:5984                      ; da981760 bb0000a4
	ds_load_u16_d16_hi v187, v164 offset:6128                   ; da9c17f0 bb0000a4
	ds_load_u16_d16 v188, v164 offset:6272                      ; da981880 bc0000a4
	ds_load_u16_d16_hi v188, v164 offset:6416                   ; da9c1910 bc0000a4
	ds_load_u16_d16 v189, v164 offset:6560                      ; da9819a0 bd0000a4
	ds_load_u16_d16_hi v189, v164 offset:6704                   ; da9c1a30 bd0000a4
	ds_load_u16_d16 v190, v164 offset:6848                      ; da981ac0 be0000a4
	ds_load_u16_d16_hi v190, v164 offset:6992                   ; da9c1b50 be0000a4
	ds_load_u16_d16 v191, v164 offset:7136                      ; da981be0 bf0000a4
	ds_load_u16_d16_hi v191, v164 offset:7280                   ; da9c1c70 bf0000a4
	ds_load_u16_d16 v192, v3 offset:5120                        ; da981400 c0000003
	ds_load_u16_d16_hi v192, v3 offset:5264                     ; da9c1490 c0000003
	ds_load_u16_d16 v193, v3 offset:5408                        ; da981520 c1000003
	ds_load_u16_d16_hi v193, v3 offset:5552                     ; da9c15b0 c1000003
	ds_load_u16_d16 v194, v3 offset:5696                        ; da981640 c2000003
	ds_load_u16_d16_hi v194, v3 offset:5840                     ; da9c16d0 c2000003
	ds_load_u16_d16 v195, v3 offset:5984                        ; da981760 c3000003
	ds_load_u16_d16_hi v195, v3 offset:6128                     ; da9c17f0 c3000003
	ds_load_u16_d16 v196, v3 offset:6272                        ; da981880 c4000003
	ds_load_u16_d16_hi v196, v3 offset:6416                     ; da9c1910 c4000003
	ds_load_u16_d16 v197, v3 offset:6560                        ; da9819a0 c5000003
	ds_load_u16_d16_hi v197, v3 offset:6704                     ; da9c1a30 c5000003
	ds_load_u16_d16 v198, v3 offset:6848                        ; da981ac0 c6000003
	ds_load_u16_d16_hi v198, v3 offset:6992                     ; da9c1b50 c6000003
	ds_load_u16_d16 v199, v3 offset:7136                        ; da981be0 c7000003
	ds_load_u16_d16_hi v199, v3 offset:7280                     ; da9c1c70 c7000003
	ds_load_b64 v[200:201], v1 offset:32                        ; d9d80020 c8000001
	ds_load_b64 v[202:203], v1 offset:40                        ; d9d80028 ca000001
	ds_load_b64 v[204:205], v1 offset:48                        ; d9d80030 cc000001
	ds_load_b64 v[206:207], v1 offset:56                        ; d9d80038 ce000001
	ds_load_b64 v[208:209], v1 offset:1312                      ; d9d80520 d0000001
	ds_load_b64 v[210:211], v1 offset:1320                      ; d9d80528 d2000001
	ds_load_b64 v[212:213], v1 offset:1328                      ; d9d80530 d4000001
	ds_load_b64 v[214:215], v1 offset:1336                      ; d9d80538 d6000001
	ds_load_u16_d16 v216, v164 offset:7424                      ; da981d00 d80000a4
	ds_load_u16_d16_hi v216, v164 offset:7568                   ; da9c1d90 d80000a4
	ds_load_u16_d16 v217, v164 offset:7712                      ; da981e20 d90000a4
	ds_load_u16_d16_hi v217, v164 offset:7856                   ; da9c1eb0 d90000a4
	ds_load_u16_d16 v218, v164 offset:8000                      ; da981f40 da0000a4
	ds_load_u16_d16_hi v218, v164 offset:8144                   ; da9c1fd0 da0000a4
	ds_load_u16_d16 v219, v164 offset:8288                      ; da982060 db0000a4
	ds_load_u16_d16_hi v219, v164 offset:8432                   ; da9c20f0 db0000a4
	ds_load_u16_d16 v220, v164 offset:8576                      ; da982180 dc0000a4
	ds_load_u16_d16_hi v220, v164 offset:8720                   ; da9c2210 dc0000a4
	ds_load_u16_d16 v221, v164 offset:8864                      ; da9822a0 dd0000a4
	ds_load_u16_d16_hi v221, v164 offset:9008                   ; da9c2330 dd0000a4
	ds_load_u16_d16 v222, v164 offset:9152                      ; da9823c0 de0000a4
	ds_load_u16_d16_hi v222, v164 offset:9296                   ; da9c2450 de0000a4
	ds_load_u16_d16 v223, v164 offset:9440                      ; da9824e0 df0000a4
	ds_load_u16_d16_hi v223, v164 offset:9584                   ; da9c2570 df0000a4
	ds_load_u16_d16 v224, v3 offset:7424                        ; da981d00 e0000003
	ds_load_u16_d16_hi v224, v3 offset:7568                     ; da9c1d90 e0000003
	ds_load_u16_d16 v225, v3 offset:7712                        ; da981e20 e1000003
	ds_load_u16_d16_hi v225, v3 offset:7856                     ; da9c1eb0 e1000003
	ds_load_u16_d16 v226, v3 offset:8000                        ; da981f40 e2000003
	ds_load_u16_d16_hi v226, v3 offset:8144                     ; da9c1fd0 e2000003
	ds_load_u16_d16 v227, v3 offset:8288                        ; da982060 e3000003
	ds_load_u16_d16_hi v227, v3 offset:8432                     ; da9c20f0 e3000003
	ds_load_u16_d16 v228, v3 offset:8576                        ; da982180 e4000003
	ds_load_u16_d16_hi v228, v3 offset:8720                     ; da9c2210 e4000003
	ds_load_u16_d16 v229, v3 offset:8864                        ; da9822a0 e5000003
	ds_load_u16_d16_hi v229, v3 offset:9008                     ; da9c2330 e5000003
	ds_load_u16_d16 v230, v3 offset:9152                        ; da9823c0 e6000003
	ds_load_u16_d16_hi v230, v3 offset:9296                     ; da9c2450 e6000003
	ds_load_u16_d16 v231, v3 offset:9440                        ; da9824e0 e7000003
	ds_load_u16_d16_hi v231, v3 offset:9584                     ; da9c2570 e7000003
	v_dual_cndmask_b32 v5, 0, v43 :: v_dual_cndmask_b32 v4, 0, v42 ; ca525680 05045480
	v_dual_cndmask_b32 v7, 0, v55 :: v_dual_cndmask_b32 v6, 0, v54 ; ca526e80 07066c80
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[232:239], v[168:175], v[184:191], 0 ; cc4040e8 1a0371a8
	v_wmma_f32_16x16x16_f16 v[240:247], v[176:183], v[184:191], 0 ; cc4040f0 1a0371b0
	ds_store_b128 v2, v[4:7] offset:2560                        ; db7c0a00 00000402
	v_cndmask_b32_e64 v4, 0, v66, s9                            ; d5010004 00268480
	v_cndmask_b32_e64 v5, 0, v67, s9                            ; d5010005 00268680
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[184:191], v[168:175], v[192:199], 0 ; cc4040b8 1a0381a8
	v_wmma_f32_16x16x16_f16 v[168:175], v[176:183], v[192:199], 0 ; cc4040a8 1a0381b0
	v_cndmask_b32_e64 v6, 0, v70, s9                            ; d5010006 00268c80
	v_cndmask_b32_e64 v7, 0, v71, s9                            ; d5010007 00268e80
	ds_store_b128 v17, v[4:7] offset:2560                       ; db7c0a00 00000411
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v29, v[144:147] offset:9728                   ; db7c2600 0000901d
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v15, v[148:151] offset:9728                   ; db7c2600 0000940f
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	ds_store_b128 v48, v[76:79] offset:9728                     ; db7c2600 00004c30
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	ds_store_b128 v60, v[80:83] offset:9728                     ; db7c2600 0000503c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[144:145], v1 offset:2560                      ; d9d80a00 90000001
	ds_load_b64 v[146:147], v1 offset:2568                      ; d9d80a08 92000001
	ds_load_b64 v[148:149], v1 offset:2576                      ; d9d80a10 94000001
	ds_load_b64 v[150:151], v1 offset:2584                      ; d9d80a18 96000001
	ds_load_b64 v[176:177], v1 offset:3840                      ; d9d80f00 b0000001
	ds_load_b64 v[178:179], v1 offset:3848                      ; d9d80f08 b2000001
	ds_load_b64 v[180:181], v1 offset:3856                      ; d9d80f10 b4000001
	ds_load_b64 v[182:183], v1 offset:3864                      ; d9d80f18 b6000001
	ds_load_u16_d16 v192, v164 offset:9728                      ; da982600 c00000a4
	ds_load_u16_d16_hi v192, v164 offset:9872                   ; da9c2690 c00000a4
	ds_load_u16_d16 v193, v164 offset:10016                     ; da982720 c10000a4
	ds_load_u16_d16_hi v193, v164 offset:10160                  ; da9c27b0 c10000a4
	ds_load_u16_d16 v194, v164 offset:10304                     ; da982840 c20000a4
	ds_load_u16_d16_hi v194, v164 offset:10448                  ; da9c28d0 c20000a4
	ds_load_u16_d16 v195, v164 offset:10592                     ; da982960 c30000a4
	ds_load_u16_d16_hi v195, v164 offset:10736                  ; da9c29f0 c30000a4
	ds_load_u16_d16 v196, v164 offset:10880                     ; da982a80 c40000a4
	ds_load_u16_d16_hi v196, v164 offset:11024                  ; da9c2b10 c40000a4
	ds_load_u16_d16 v197, v164 offset:11168                     ; da982ba0 c50000a4
	ds_load_u16_d16_hi v197, v164 offset:11312                  ; da9c2c30 c50000a4
	ds_load_u16_d16 v198, v164 offset:11456                     ; da982cc0 c60000a4
	ds_load_u16_d16_hi v198, v164 offset:11600                  ; da9c2d50 c60000a4
	ds_load_u16_d16 v199, v164 offset:11744                     ; da982de0 c70000a4
	ds_load_u16_d16_hi v199, v164 offset:11888                  ; da9c2e70 c70000a4
	ds_load_u16_d16 v248, v3 offset:9728                        ; da982600 f8000003
	ds_load_u16_d16_hi v248, v3 offset:9872                     ; da9c2690 f8000003
	ds_load_u16_d16 v249, v3 offset:10016                       ; da982720 f9000003
	ds_load_u16_d16_hi v249, v3 offset:10160                    ; da9c27b0 f9000003
	ds_load_u16_d16 v250, v3 offset:10304                       ; da982840 fa000003
	ds_load_u16_d16_hi v250, v3 offset:10448                    ; da9c28d0 fa000003
	ds_load_u16_d16 v251, v3 offset:10592                       ; da982960 fb000003
	ds_load_u16_d16_hi v251, v3 offset:10736                    ; da9c29f0 fb000003
	ds_load_u16_d16 v252, v3 offset:10880                       ; da982a80 fc000003
	ds_load_u16_d16_hi v252, v3 offset:11024                    ; da9c2b10 fc000003
	ds_load_u16_d16 v253, v3 offset:11168                       ; da982ba0 fd000003
	ds_load_u16_d16_hi v253, v3 offset:11312                    ; da9c2c30 fd000003
	ds_load_u16_d16 v254, v3 offset:11456                       ; da982cc0 fe000003
	ds_load_u16_d16_hi v254, v3 offset:11600                    ; da9c2d50 fe000003
	ds_load_u16_d16 v255, v3 offset:11744                       ; da982de0 ff000003
	ds_load_u16_d16_hi v255, v3 offset:11888                    ; da9c2e70 ff000003
	ds_load_b64 v[76:77], v1 offset:2592                        ; d9d80a20 4c000001
	ds_load_b64 v[78:79], v1 offset:2600                        ; d9d80a28 4e000001
	ds_load_b64 v[80:81], v1 offset:2608                        ; d9d80a30 50000001
	ds_load_b64 v[82:83], v1 offset:2616                        ; d9d80a38 52000001
	ds_load_b64 v[4:5], v1 offset:3872                          ; d9d80f20 04000001
	ds_load_b64 v[6:7], v1 offset:3880                          ; d9d80f28 06000001
	ds_load_b64 v[8:9], v1 offset:3888                          ; d9d80f30 08000001
	ds_load_b64 v[18:19], v1 offset:3896                        ; d9d80f38 12000001
	ds_load_u16_d16 v10, v164 offset:12032                      ; da982f00 0a0000a4
	ds_load_u16_d16_hi v10, v164 offset:12176                   ; da9c2f90 0a0000a4
	ds_load_u16_d16 v14, v164 offset:12320                      ; da983020 0e0000a4
	ds_load_u16_d16_hi v14, v164 offset:12464                   ; da9c30b0 0e0000a4
	ds_load_u16_d16 v16, v164 offset:12608                      ; da983140 100000a4
	ds_load_u16_d16_hi v16, v164 offset:12752                   ; da9c31d0 100000a4
	ds_load_u16_d16 v20, v164 offset:12896                      ; da983260 140000a4
	ds_load_u16_d16_hi v20, v164 offset:13040                   ; da9c32f0 140000a4
	ds_load_u16_d16 v21, v164 offset:13184                      ; da983380 150000a4
	ds_load_u16_d16_hi v21, v164 offset:13328                   ; da9c3410 150000a4
	ds_load_u16_d16 v22, v164 offset:13472                      ; da9834a0 160000a4
	ds_load_u16_d16_hi v22, v164 offset:13616                   ; da9c3530 160000a4
	ds_load_u16_d16 v23, v164 offset:13760                      ; da9835c0 170000a4
	ds_load_u16_d16_hi v23, v164 offset:13904                   ; da9c3650 170000a4
	ds_load_u16_d16 v24, v164 offset:14048                      ; da9836e0 180000a4
	ds_load_u16_d16_hi v24, v164 offset:14192                   ; da9c3770 180000a4
	ds_load_u16_d16 v28, v3 offset:12032                        ; da982f00 1c000003
	ds_load_u16_d16_hi v28, v3 offset:12176                     ; da9c2f90 1c000003
	ds_load_u16_d16 v31, v3 offset:12320                        ; da983020 1f000003
	ds_load_u16_d16_hi v31, v3 offset:12464                     ; da9c30b0 1f000003
	ds_load_u16_d16 v33, v3 offset:12608                        ; da983140 21000003
	ds_load_u16_d16_hi v33, v3 offset:12752                     ; da9c31d0 21000003
	v_wmma_f32_16x16x16_f16 v[232:239], v[200:207], v[216:223], v[232:239] ; cc4040e8 1fa3b1c8
	v_wmma_f32_16x16x16_f16 v[240:247], v[208:215], v[216:223], v[240:247] ; cc4040f0 1fc3b1d0
	ds_load_u16_d16 v219, v3 offset:12896                       ; da983260 db000003
	ds_load_u16_d16_hi v219, v3 offset:13040                    ; da9c32f0 db000003
	ds_load_u16_d16 v35, v3 offset:13184                        ; da983380 23000003
	ds_load_u16_d16_hi v35, v3 offset:13328                     ; da9c3410 23000003
	ds_load_u16_d16 v36, v3 offset:13472                        ; da9834a0 24000003
	ds_load_u16_d16_hi v36, v3 offset:13616                     ; da9c3530 24000003
	ds_load_u16_d16 v222, v3 offset:13760                       ; da9835c0 de000003
	ds_load_u16_d16_hi v222, v3 offset:13904                    ; da9c3650 de000003
	ds_load_u16_d16 v223, v3 offset:14048                       ; da9836e0 df000003
	ds_load_u16_d16_hi v223, v3 offset:14192                    ; da9c3770 df000003
	v_and_b32_e32 v165, 3, v165                                 ; 374b4a83
	v_add_nc_u32_e32 v40, s23, v61                              ; 4a507a17
	v_add_lshl_u32 v38, v166, v53, 2                            ; d6470026 020a6ba6
	v_add_lshl_u32 v166, v166, v51, 2                           ; d64700a6 020a67a6
	v_dual_cndmask_b32 v45, 0, v73 :: v_dual_cndmask_b32 v44, 0, v72 ; ca529280 2d2c9080
	v_dual_cndmask_b32 v47, 0, v87 :: v_dual_cndmask_b32 v46, 0, v86 ; ca52ae80 2f2eac80
	v_wmma_f32_16x16x16_f16 v[184:191], v[200:207], v[224:231], v[184:191] ; cc4040b8 1ee3c1c8
	v_wmma_f32_16x16x16_f16 v[168:175], v[208:215], v[224:231], v[168:175] ; cc4040a8 1ea3c1d0
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[232:239], v[144:151], v[192:199], v[232:239] ; cc4040e8 1fa38190
	v_lshrrev_b32_e32 v42, 2, v40                               ; 32545082
	v_and_b32_e32 v40, 3, v40                                   ; 36505083
	v_add_lshl_u32 v38, v38, v165, 3                            ; d6470026 020f4b26
	v_add_lshl_u32 v166, v166, v165, 3                          ; d64700a6 020f4ba6
	v_wmma_f32_16x16x16_f16 v[240:247], v[176:183], v[192:199], v[240:247] ; cc4040f0 1fc381b0
	v_mul_lo_u32 v42, v42, s18                                  ; d72c002a 0000252a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v43, v42, v65, 2                             ; d647002b 020a832a
	v_add_lshl_u32 v42, v42, v63, 2                             ; d647002a 020a7f2a
	v_add_lshl_u32 v43, v43, v40, 3                             ; d647002b 020e512b
	v_add_lshl_u32 v42, v42, v40, 3                             ; d647002a 020e512a
	ds_store_b128 v2, v[44:47]                                  ; db7c0000 00002c02
	v_cndmask_b32_e64 v44, 0, v90, s9                           ; d501002c 0026b480
	v_cndmask_b32_e64 v45, 0, v91, s9                           ; d501002d 0026b680
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[184:191], v[144:151], v[248:255], v[184:191] ; cc4040b8 1ee3f190
	v_cndmask_b32_e64 v46, 0, v88, s9                           ; d501002e 0026b080
	v_cndmask_b32_e64 v47, 0, v89, s9                           ; d501002f 0026b280
	v_wmma_f32_16x16x16_f16 v[168:175], v[176:183], v[248:255], v[168:175] ; cc4040a8 1ea3f1b0
	ds_store_b128 v17, v[44:47]                                 ; db7c0000 00002c11
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v29, v[152:155] offset:5120                   ; db7c1400 0000981d
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v15, v[92:95] offset:5120                     ; db7c1400 00005c0f
	v_mov_b32_e32 v44, v11                                      ; 7e58030b
	s_waitcnt lgkmcnt(34)                                       ; bf89fe27
	v_mov_b16_e32 v45.l, v10.l                                  ; 7e5a390a
	v_mov_b16_e32 v46.l, v10.h                                  ; 7e5c398a
	v_dual_mov_b32 v10, v18 :: v_dual_mov_b32 v11, v19          ; ca100112 0a0a0113
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v48, v[156:159] offset:5120                   ; db7c1400 00009c30
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v60, v[96:99] offset:5120                     ; db7c1400 0000603c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[88:89], v1                                    ; d9d80000 58000001
	ds_load_b64 v[90:91], v1 offset:8                           ; d9d80008 5a000001
	ds_load_b64 v[92:93], v1 offset:16                          ; d9d80010 5c000001
	ds_load_b64 v[94:95], v1 offset:24                          ; d9d80018 5e000001
	ds_load_b64 v[144:145], v1 offset:1280                      ; d9d80500 90000001
	ds_load_b64 v[146:147], v1 offset:1288                      ; d9d80508 92000001
	ds_load_b64 v[148:149], v1 offset:1296                      ; d9d80510 94000001
	ds_load_b64 v[150:151], v1 offset:1304                      ; d9d80518 96000001
	ds_load_u16_d16 v152, v164 offset:5120                      ; da981400 980000a4
	ds_load_u16_d16_hi v152, v164 offset:5264                   ; da9c1490 980000a4
	ds_load_u16_d16 v153, v164 offset:5408                      ; da981520 990000a4
	ds_load_u16_d16_hi v153, v164 offset:5552                   ; da9c15b0 990000a4
	ds_load_u16_d16 v154, v164 offset:5696                      ; da981640 9a0000a4
	ds_load_u16_d16_hi v154, v164 offset:5840                   ; da9c16d0 9a0000a4
	ds_load_u16_d16 v155, v164 offset:5984                      ; da981760 9b0000a4
	ds_load_u16_d16_hi v155, v164 offset:6128                   ; da9c17f0 9b0000a4
	ds_load_u16_d16 v156, v164 offset:6272                      ; da981880 9c0000a4
	ds_load_u16_d16_hi v156, v164 offset:6416                   ; da9c1910 9c0000a4
	ds_load_u16_d16 v157, v164 offset:6560                      ; da9819a0 9d0000a4
	ds_load_u16_d16_hi v157, v164 offset:6704                   ; da9c1a30 9d0000a4
	ds_load_u16_d16 v158, v164 offset:6848                      ; da981ac0 9e0000a4
	ds_load_u16_d16_hi v158, v164 offset:6992                   ; da9c1b50 9e0000a4
	ds_load_u16_d16 v159, v164 offset:7136                      ; da981be0 9f0000a4
	ds_load_u16_d16_hi v159, v164 offset:7280                   ; da9c1c70 9f0000a4
	ds_load_u16_d16 v176, v3 offset:5120                        ; da981400 b0000003
	ds_load_u16_d16_hi v176, v3 offset:5264                     ; da9c1490 b0000003
	ds_load_u16_d16 v177, v3 offset:5408                        ; da981520 b1000003
	ds_load_u16_d16_hi v177, v3 offset:5552                     ; da9c15b0 b1000003
	ds_load_u16_d16 v178, v3 offset:5696                        ; da981640 b2000003
	ds_load_u16_d16_hi v178, v3 offset:5840                     ; da9c16d0 b2000003
	ds_load_u16_d16 v179, v3 offset:5984                        ; da981760 b3000003
	ds_load_u16_d16_hi v179, v3 offset:6128                     ; da9c17f0 b3000003
	ds_load_u16_d16 v180, v3 offset:6272                        ; da981880 b4000003
	ds_load_u16_d16_hi v180, v3 offset:6416                     ; da9c1910 b4000003
	ds_load_u16_d16 v181, v3 offset:6560                        ; da9819a0 b5000003
	ds_load_u16_d16_hi v181, v3 offset:6704                     ; da9c1a30 b5000003
	ds_load_u16_d16 v182, v3 offset:6848                        ; da981ac0 b6000003
	ds_load_u16_d16_hi v182, v3 offset:6992                     ; da9c1b50 b6000003
	ds_load_u16_d16 v183, v3 offset:7136                        ; da981be0 b7000003
	ds_load_u16_d16_hi v183, v3 offset:7280                     ; da9c1c70 b7000003
	ds_load_b64 v[192:193], v1 offset:32                        ; d9d80020 c0000001
	ds_load_b64 v[194:195], v1 offset:40                        ; d9d80028 c2000001
	ds_load_b64 v[196:197], v1 offset:48                        ; d9d80030 c4000001
	ds_load_b64 v[198:199], v1 offset:56                        ; d9d80038 c6000001
	ds_load_b64 v[200:201], v1 offset:1312                      ; d9d80520 c8000001
	ds_load_b64 v[202:203], v1 offset:1320                      ; d9d80528 ca000001
	ds_load_b64 v[204:205], v1 offset:1328                      ; d9d80530 cc000001
	ds_load_b64 v[206:207], v1 offset:1336                      ; d9d80538 ce000001
	ds_load_u16_d16 v208, v164 offset:7424                      ; da981d00 d00000a4
	ds_load_u16_d16_hi v208, v164 offset:7568                   ; da9c1d90 d00000a4
	ds_load_u16_d16 v209, v164 offset:7712                      ; da981e20 d10000a4
	ds_load_u16_d16_hi v209, v164 offset:7856                   ; da9c1eb0 d10000a4
	ds_load_u16_d16 v210, v164 offset:8000                      ; da981f40 d20000a4
	ds_load_u16_d16_hi v210, v164 offset:8144                   ; da9c1fd0 d20000a4
	ds_load_u16_d16 v211, v164 offset:8288                      ; da982060 d30000a4
	ds_load_u16_d16_hi v211, v164 offset:8432                   ; da9c20f0 d30000a4
	ds_load_u16_d16 v212, v164 offset:8576                      ; da982180 d40000a4
	ds_load_u16_d16_hi v212, v164 offset:8720                   ; da9c2210 d40000a4
	ds_load_u16_d16 v213, v164 offset:8864                      ; da9822a0 d50000a4
	ds_load_u16_d16_hi v213, v164 offset:9008                   ; da9c2330 d50000a4
	ds_load_u16_d16 v214, v164 offset:9152                      ; da9823c0 d60000a4
	ds_load_u16_d16_hi v214, v164 offset:9296                   ; da9c2450 d60000a4
	ds_load_u16_d16 v215, v164 offset:9440                      ; da9824e0 d70000a4
	ds_load_u16_d16_hi v215, v164 offset:9584                   ; da9c2570 d70000a4
	ds_load_u16_d16 v224, v3 offset:7424                        ; da981d00 e0000003
	ds_load_u16_d16_hi v224, v3 offset:7568                     ; da9c1d90 e0000003
	ds_load_u16_d16 v225, v3 offset:7712                        ; da981e20 e1000003
	ds_load_u16_d16_hi v225, v3 offset:7856                     ; da9c1eb0 e1000003
	ds_load_u16_d16 v226, v3 offset:8000                        ; da981f40 e2000003
	ds_load_u16_d16_hi v226, v3 offset:8144                     ; da9c1fd0 e2000003
	ds_load_u16_d16 v227, v3 offset:8288                        ; da982060 e3000003
	ds_load_u16_d16_hi v227, v3 offset:8432                     ; da9c20f0 e3000003
	ds_load_u16_d16 v228, v3 offset:8576                        ; da982180 e4000003
	ds_load_u16_d16_hi v228, v3 offset:8720                     ; da9c2210 e4000003
	ds_load_u16_d16 v229, v3 offset:8864                        ; da9822a0 e5000003
	ds_load_u16_d16_hi v229, v3 offset:9008                     ; da9c2330 e5000003
	ds_load_u16_d16 v230, v3 offset:9152                        ; da9823c0 e6000003
	ds_load_u16_d16_hi v230, v3 offset:9296                     ; da9c2450 e6000003
	ds_load_u16_d16 v231, v3 offset:9440                        ; da9824e0 e7000003
	ds_load_u16_d16_hi v231, v3 offset:9584                     ; da9c2570 e7000003
	v_dual_mov_b32 v18, v14 :: v_dual_add_nc_u32 v55, 41, v27   ; ca20010e 123636a9
	v_add_nc_u32_e32 v50, 40, v13                               ; 4a641aa8
	v_dual_mov_b32 v47, v17 :: v_dual_add_nc_u32 v52, 41, v13   ; ca200111 2f341aa9
	v_dual_mov_b32 v19, v16 :: v_dual_add_nc_u32 v54, 40, v27   ; ca200110 133636a8
	s_clause 0x3                                                ; bf850003
	image_load v[56:57], [v44, v12, v50], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008382c 0000320c
	image_load v[58:59], [v44, v12, v52], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00083a2c 0000340c
	image_load v[66:67], [v25, v26, v54], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00084219 0000361a
	image_load v[54:55], [v25, v26, v55], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00083619 0000371a
	v_pack_b32_f16 v17, v45.l, v46.l                            ; d7110011 00025d2d
	s_movk_i32 s43, 0xa0                                        ; b02b00a0
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_add_nc_u32_e32 v62, s43, v30                              ; 4a7c3c2b
	v_add_nc_u32_e32 v69, s43, v37                              ; 4a8a4a2b
	v_dual_mov_b32 v218, v33 :: v_dual_add_nc_u32 v75, s43, v61 ; ca200121 da4a7a2b
	v_dual_mov_b32 v217, v31 :: v_dual_add_nc_u32 v72, s43, v49 ; ca20011f d948622b
	v_wmma_f32_16x16x16_f16 v[240:247], v[4:11], v[17:24], v[240:247] ; cc4040f0 1fc22304
	v_wmma_f32_16x16x16_f16 v[232:239], v[76:83], v[17:24], v[232:239] ; cc4040e8 1fa2234c
	v_lshrrev_b32_e32 v64, 2, v62                               ; 32807c82
	v_and_b32_e32 v62, 3, v62                                   ; 367c7c83
	v_lshrrev_b32_e32 v70, 2, v69                               ; 328c8a82
	v_dual_mov_b32 v216, v28 :: v_dual_and_b32 v69, 3, v69      ; ca24011c d8448a83
	v_lshrrev_b32_e32 v84, 2, v75                               ; 32a89682
	v_dual_mov_b32 v220, v35 :: v_dual_and_b32 v75, 3, v75      ; ca240123 dc4a9683
	v_lshrrev_b32_e32 v73, 2, v72                               ; 32929082
	v_dual_mov_b32 v221, v36 :: v_dual_and_b32 v72, 3, v72      ; ca240124 dd489083
	v_mul_lo_u32 v64, v64, s18                                  ; d72c0040 00002540
	v_mul_lo_u32 v70, v70, s18                                  ; d72c0046 00002546
	v_wmma_f32_16x16x16_f16 v[168:175], v[4:11], v[216:223], v[168:175] ; cc4040a8 1ea3b104
	v_dual_cndmask_b32 v5, 0, v109 :: v_dual_cndmask_b32 v4, 0, v108 ; ca52da80 0504d880
	v_dual_cndmask_b32 v6, 0, v104 :: v_dual_cndmask_b32 v7, 0, v105 ; ca52d080 0606d280
	v_mul_lo_u32 v73, v73, s18                                  ; d72c0049 00002549
	v_add_lshl_u32 v68, v64, v34, 2                             ; d6470044 020a4540
	v_add_lshl_u32 v64, v64, v32, 2                             ; d6470040 020a4140
	v_add_lshl_u32 v71, v70, v41, 2                             ; d6470047 020a5346
	v_add_lshl_u32 v70, v70, v39, 2                             ; d6470046 020a4f46
	v_mul_lo_u32 v84, v84, s18                                  ; d72c0054 00002554
	v_wmma_f32_16x16x16_f16 v[184:191], v[76:83], v[216:223], v[184:191] ; cc4040b8 1ee3b14c
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[232:239], v[88:95], v[152:159], v[232:239] ; cc4040e8 1fa33158
	v_wmma_f32_16x16x16_f16 v[240:247], v[144:151], v[152:159], v[240:247] ; cc4040f0 1fc33190
	v_add_lshl_u32 v68, v68, v62, 3                             ; d6470044 020e7d44
	v_add_lshl_u32 v64, v64, v62, 3                             ; d6470040 020e7d40
	v_add_lshl_u32 v74, v73, v53, 2                             ; d647004a 020a6b49
	v_add_lshl_u32 v73, v73, v51, 2                             ; d6470049 020a6749
	v_add_lshl_u32 v71, v71, v69, 3                             ; d6470047 020e8b47
	v_add_lshl_u32 v70, v70, v69, 3                             ; d6470046 020e8b46
	v_add_lshl_u32 v85, v84, v65, 2                             ; d6470055 020a8354
	v_add_lshl_u32 v84, v84, v63, 2                             ; d6470054 020a7f54
	v_add_lshl_u32 v74, v74, v72, 3                             ; d647004a 020e914a
	v_add_lshl_u32 v73, v73, v72, 3                             ; d6470049 020e9149
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_add_lshl_u32 v85, v85, v75, 3                             ; d6470055 020e9755
	v_add_lshl_u32 v84, v84, v75, 3                             ; d6470054 020e9754
	ds_store_b128 v2, v[4:7] offset:2560                        ; db7c0a00 00000402
	v_cndmask_b32_e64 v4, 0, v110, s9                           ; d5010004 0026dc80
	v_cndmask_b32_e64 v5, 0, v111, s9                           ; d5010005 0026de80
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[184:191], v[88:95], v[176:183], v[184:191] ; cc4040b8 1ee36158
	v_wmma_f32_16x16x16_f16 v[168:175], v[144:151], v[176:183], v[168:175] ; cc4040a8 1ea36190
	v_cndmask_b32_e64 v6, 0, v106, s9                           ; d5010006 0026d480
	v_cndmask_b32_e64 v7, 0, v107, s9                           ; d5010007 0026d680
	ds_store_b128 v47, v[4:7] offset:2560                       ; db7c0a00 0000042f
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v29, v[100:103] offset:9728                   ; db7c2600 0000641d
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v15, v[112:115] offset:9728                   ; db7c2600 0000700f
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	ds_store_b128 v48, v[160:163] offset:9728                   ; db7c2600 0000a030
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	ds_store_b128 v60, v[116:119] offset:9728                   ; db7c2600 0000743c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[16:17], v1 offset:2560                        ; d9d80a00 10000001
	ds_load_b64 v[18:19], v1 offset:2568                        ; d9d80a08 12000001
	ds_load_b64 v[20:21], v1 offset:2576                        ; d9d80a10 14000001
	ds_load_b64 v[22:23], v1 offset:2584                        ; d9d80a18 16000001
	ds_load_b64 v[88:89], v1 offset:3840                        ; d9d80f00 58000001
	ds_load_b64 v[90:91], v1 offset:3848                        ; d9d80f08 5a000001
	ds_load_b64 v[92:93], v1 offset:3856                        ; d9d80f10 5c000001
	ds_load_b64 v[94:95], v1 offset:3864                        ; d9d80f18 5e000001
	ds_load_u16_d16 v96, v164 offset:9728                       ; da982600 600000a4
	ds_load_u16_d16_hi v96, v164 offset:9872                    ; da9c2690 600000a4
	ds_load_u16_d16 v97, v164 offset:10016                      ; da982720 610000a4
	ds_load_u16_d16_hi v97, v164 offset:10160                   ; da9c27b0 610000a4
	ds_load_u16_d16 v98, v164 offset:10304                      ; da982840 620000a4
	ds_load_u16_d16_hi v98, v164 offset:10448                   ; da9c28d0 620000a4
	ds_load_u16_d16 v99, v164 offset:10592                      ; da982960 630000a4
	ds_load_u16_d16_hi v99, v164 offset:10736                   ; da9c29f0 630000a4
	ds_load_u16_d16 v100, v164 offset:10880                     ; da982a80 640000a4
	ds_load_u16_d16_hi v100, v164 offset:11024                  ; da9c2b10 640000a4
	ds_load_u16_d16 v101, v164 offset:11168                     ; da982ba0 650000a4
	ds_load_u16_d16_hi v101, v164 offset:11312                  ; da9c2c30 650000a4
	ds_load_u16_d16 v102, v164 offset:11456                     ; da982cc0 660000a4
	ds_load_u16_d16_hi v102, v164 offset:11600                  ; da9c2d50 660000a4
	ds_load_u16_d16 v103, v164 offset:11744                     ; da982de0 670000a4
	ds_load_u16_d16_hi v103, v164 offset:11888                  ; da9c2e70 670000a4
	ds_load_u16_d16 v104, v3 offset:9728                        ; da982600 68000003
	ds_load_u16_d16_hi v104, v3 offset:9872                     ; da9c2690 68000003
	ds_load_u16_d16 v105, v3 offset:10016                       ; da982720 69000003
	ds_load_u16_d16_hi v105, v3 offset:10160                    ; da9c27b0 69000003
	ds_load_u16_d16 v106, v3 offset:10304                       ; da982840 6a000003
	ds_load_u16_d16_hi v106, v3 offset:10448                    ; da9c28d0 6a000003
	ds_load_u16_d16 v107, v3 offset:10592                       ; da982960 6b000003
	ds_load_u16_d16_hi v107, v3 offset:10736                    ; da9c29f0 6b000003
	ds_load_u16_d16 v108, v3 offset:10880                       ; da982a80 6c000003
	ds_load_u16_d16_hi v108, v3 offset:11024                    ; da9c2b10 6c000003
	ds_load_u16_d16 v109, v3 offset:11168                       ; da982ba0 6d000003
	ds_load_u16_d16_hi v109, v3 offset:11312                    ; da9c2c30 6d000003
	ds_load_u16_d16 v110, v3 offset:11456                       ; da982cc0 6e000003
	ds_load_u16_d16_hi v110, v3 offset:11600                    ; da9c2d50 6e000003
	ds_load_u16_d16 v111, v3 offset:11744                       ; da982de0 6f000003
	ds_load_u16_d16_hi v111, v3 offset:11888                    ; da9c2e70 6f000003
	ds_load_b64 v[112:113], v1 offset:2592                      ; d9d80a20 70000001
	ds_load_b64 v[114:115], v1 offset:2600                      ; d9d80a28 72000001
	ds_load_b64 v[116:117], v1 offset:2608                      ; d9d80a30 74000001
	ds_load_b64 v[118:119], v1 offset:2616                      ; d9d80a38 76000001
	ds_load_b64 v[144:145], v1 offset:3872                      ; d9d80f20 90000001
	ds_load_b64 v[146:147], v1 offset:3880                      ; d9d80f28 92000001
	ds_load_b64 v[148:149], v1 offset:3888                      ; d9d80f30 94000001
	ds_load_b64 v[150:151], v1 offset:3896                      ; d9d80f38 96000001
	ds_load_u16_d16 v152, v164 offset:12032                     ; da982f00 980000a4
	ds_load_u16_d16_hi v152, v164 offset:12176                  ; da9c2f90 980000a4
	ds_load_u16_d16 v153, v164 offset:12320                     ; da983020 990000a4
	ds_load_u16_d16_hi v153, v164 offset:12464                  ; da9c30b0 990000a4
	ds_load_u16_d16 v154, v164 offset:12608                     ; da983140 9a0000a4
	ds_load_u16_d16_hi v154, v164 offset:12752                  ; da9c31d0 9a0000a4
	ds_load_u16_d16 v155, v164 offset:12896                     ; da983260 9b0000a4
	ds_load_u16_d16_hi v155, v164 offset:13040                  ; da9c32f0 9b0000a4
	ds_load_u16_d16 v156, v164 offset:13184                     ; da983380 9c0000a4
	ds_load_u16_d16_hi v156, v164 offset:13328                  ; da9c3410 9c0000a4
	ds_load_u16_d16 v157, v164 offset:13472                     ; da9834a0 9d0000a4
	ds_load_u16_d16_hi v157, v164 offset:13616                  ; da9c3530 9d0000a4
	ds_load_u16_d16 v158, v164 offset:13760                     ; da9835c0 9e0000a4
	ds_load_u16_d16_hi v158, v164 offset:13904                  ; da9c3650 9e0000a4
	ds_load_u16_d16 v159, v164 offset:14048                     ; da9836e0 9f0000a4
	ds_load_u16_d16_hi v159, v164 offset:14192                  ; da9c3770 9f0000a4
	ds_load_u16_d16 v176, v3 offset:12032                       ; da982f00 b0000003
	ds_load_u16_d16_hi v176, v3 offset:12176                    ; da9c2f90 b0000003
	ds_load_u16_d16 v177, v3 offset:12320                       ; da983020 b1000003
	ds_load_u16_d16_hi v177, v3 offset:12464                    ; da9c30b0 b1000003
	ds_load_u16_d16 v178, v3 offset:12608                       ; da983140 b2000003
	ds_load_u16_d16_hi v178, v3 offset:12752                    ; da9c31d0 b2000003
	ds_load_u16_d16 v179, v3 offset:12896                       ; da983260 b3000003
	ds_load_u16_d16_hi v179, v3 offset:13040                    ; da9c32f0 b3000003
	ds_load_u16_d16 v180, v3 offset:13184                       ; da983380 b4000003
	ds_load_u16_d16_hi v180, v3 offset:13328                    ; da9c3410 b4000003
	ds_load_u16_d16 v181, v3 offset:13472                       ; da9834a0 b5000003
	ds_load_u16_d16_hi v181, v3 offset:13616                    ; da9c3530 b5000003
	ds_load_u16_d16 v182, v3 offset:13760                       ; da9835c0 b6000003
	ds_load_u16_d16_hi v182, v3 offset:13904                    ; da9c3650 b6000003
	ds_load_u16_d16 v183, v3 offset:14048                       ; da9836e0 b7000003
	ds_load_u16_d16_hi v183, v3 offset:14192                    ; da9c3770 b7000003
	v_add_nc_u32_e32 v86, 48, v13                               ; 4aac1ab0
	v_add_nc_u32_e32 v87, 49, v13                               ; 4aae1ab1
	v_add_nc_u32_e32 v136, 48, v27                              ; 4b1036b0
	v_add_nc_u32_e32 v137, 49, v27                              ; 4b1236b1
	v_add_nc_u32_e32 v140, s28, v30                             ; 4b183c1c
	v_add_nc_u32_e32 v143, s28, v37                             ; 4b1e4a1c
	v_add_nc_u32_e32 v162, s28, v49                             ; 4b44621c
	v_add_nc_u32_e32 v167, s28, v61                             ; 4b4e7a1c
	v_wmma_f32_16x16x16_f16 v[232:239], v[192:199], v[208:215], v[232:239] ; cc4040e8 1fa3a1c0
	v_wmma_f32_16x16x16_f16 v[240:247], v[200:207], v[208:215], v[240:247] ; cc4040f0 1fc3a1c8
	v_lshrrev_b32_e32 v141, 2, v140                             ; 331b1882
	v_and_b32_e32 v140, 3, v140                                 ; 37191883
	v_lshrrev_b32_e32 v160, 2, v143                             ; 33411e82
	v_and_b32_e32 v143, 3, v143                                 ; 371f1e83
	v_lshrrev_b32_e32 v163, 2, v162                             ; 33474482
	v_and_b32_e32 v162, 3, v162                                 ; 37454483
	v_lshrrev_b32_e32 v208, 2, v167                             ; 33a14e82
	v_and_b32_e32 v167, 3, v167                                 ; 374f4e83
	v_mul_lo_u32 v141, v141, s18                                ; d72c008d 0000258d
	v_mul_lo_u32 v160, v160, s18                                ; d72c00a0 000025a0
	v_mul_lo_u32 v163, v163, s18                                ; d72c00a3 000025a3
	v_mul_lo_u32 v208, v208, s18                                ; d72c00d0 000025d0
	v_add_lshl_u32 v142, v141, v34, 2                           ; d647008e 020a458d
	v_add_lshl_u32 v141, v141, v32, 2                           ; d647008d 020a418d
	v_add_lshl_u32 v161, v160, v41, 2                           ; d64700a1 020a53a0
	v_add_lshl_u32 v160, v160, v39, 2                           ; d64700a0 020a4fa0
	v_add_lshl_u32 v165, v163, v53, 2                           ; d64700a5 020a6ba3
	v_add_lshl_u32 v163, v163, v51, 2                           ; d64700a3 020a67a3
	v_add_lshl_u32 v142, v142, v140, 3                          ; d647008e 020f198e
	v_add_lshl_u32 v141, v141, v140, 3                          ; d647008d 020f198d
	v_add_lshl_u32 v161, v161, v143, 3                          ; d64700a1 020f1fa1
	v_add_lshl_u32 v209, v208, v65, 2                           ; d64700d1 020a83d0
	v_add_lshl_u32 v208, v208, v63, 2                           ; d64700d0 020a7fd0
	v_add_lshl_u32 v160, v160, v143, 3                          ; d64700a0 020f1fa0
	v_add_lshl_u32 v165, v165, v162, 3                          ; d64700a5 020f45a5
	v_add_lshl_u32 v163, v163, v162, 3                          ; d64700a3 020f45a3
	v_add_lshl_u32 v209, v209, v167, 3                          ; d64700d1 020f4fd1
	v_add_lshl_u32 v208, v208, v167, 3                          ; d64700d0 020f4fd0
	s_clause 0x13                                               ; bf850013
	buffer_load_b64 v[4:5], v38, s[24:27], 0 offen              ; e0540000 80460426
	buffer_load_b64 v[6:7], v166, s[24:27], 0 offen             ; e0540000 804606a6
	buffer_load_b64 v[8:9], v43, s[24:27], 0 offen              ; e0540000 8046082b
	buffer_load_b64 v[10:11], v42, s[24:27], 0 offen            ; e0540000 80460a2a
	buffer_load_b64 v[76:77], v68, s[24:27], 0 offen            ; e0540000 80464c44
	buffer_load_b64 v[78:79], v64, s[24:27], 0 offen            ; e0540000 80464e40
	buffer_load_b64 v[80:81], v71, s[24:27], 0 offen            ; e0540000 80465047
	buffer_load_b64 v[82:83], v70, s[24:27], 0 offen            ; e0540000 80465246
	buffer_load_b64 v[68:69], v74, s[24:27], 0 offen            ; e0540000 8046444a
	buffer_load_b64 v[70:71], v73, s[24:27], 0 offen            ; e0540000 80464649
	buffer_load_b64 v[72:73], v85, s[24:27], 0 offen            ; e0540000 80464855
	buffer_load_b64 v[74:75], v84, s[24:27], 0 offen            ; e0540000 80464a54
	buffer_load_b64 v[212:213], v142, s[24:27], 0 offen         ; e0540000 8046d48e
	buffer_load_b64 v[214:215], v141, s[24:27], 0 offen         ; e0540000 8046d68d
	buffer_load_b64 v[140:141], v161, s[24:27], 0 offen         ; e0540000 80468ca1
	buffer_load_b64 v[142:143], v160, s[24:27], 0 offen         ; e0540000 80468ea0
	buffer_load_b64 v[216:217], v165, s[24:27], 0 offen         ; e0540000 8046d8a5
	buffer_load_b64 v[218:219], v163, s[24:27], 0 offen         ; e0540000 8046daa3
	buffer_load_b64 v[160:161], v209, s[24:27], 0 offen         ; e0540000 8046a0d1
	buffer_load_b64 v[162:163], v208, s[24:27], 0 offen         ; e0540000 8046a2d0
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[232:239], v[16:23], v[96:103], v[232:239] ; cc4040e8 1fa2c110
	v_wmma_f32_16x16x16_f16 v[240:247], v[88:95], v[96:103], v[240:247] ; cc4040f0 1fc2c158
	v_dual_cndmask_b32 v97, 0, v129 :: v_dual_cndmask_b32 v96, 0, v128 ; ca530280 61610080
	v_dual_cndmask_b32 v99, 0, v125 :: v_dual_cndmask_b32 v98, 0, v124 ; ca52fa80 6362f880
	v_wmma_f32_16x16x16_f16 v[184:191], v[192:199], v[224:231], v[184:191] ; cc4040b8 1ee3c1c0
	v_wmma_f32_16x16x16_f16 v[168:175], v[200:207], v[224:231], v[168:175] ; cc4040a8 1ea3c1c8
	ds_store_b128 v2, v[96:99]                                  ; db7c0000 00006002
	v_cndmask_b32_e64 v96, 0, v130, s9                          ; d5010060 00270480
	v_cndmask_b32_e64 v97, 0, v131, s9                          ; d5010061 00270680
	v_cndmask_b32_e64 v98, 0, v126, s9                          ; d5010062 0026fc80
	v_cndmask_b32_e64 v99, 0, v127, s9                          ; d5010063 0026fe80
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[184:191], v[16:23], v[104:111], v[184:191] ; cc4040b8 1ee2d110
	v_wmma_f32_16x16x16_f16 v[168:175], v[88:95], v[104:111], v[168:175] ; cc4040a8 1ea2d158
	ds_store_b128 v47, v[96:99]                                 ; db7c0000 0000602f
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v29, v[120:123] offset:5120                   ; db7c1400 0000781d
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v15, v[132:135] offset:5120                   ; db7c1400 0000840f
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v48, v[4:7] offset:5120                       ; db7c1400 00000430
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v60, v[8:11] offset:5120                      ; db7c1400 0000083c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[16:17], v1                                    ; d9d80000 10000001
	ds_load_b64 v[18:19], v1 offset:8                           ; d9d80008 12000001
	ds_load_b64 v[20:21], v1 offset:16                          ; d9d80010 14000001
	ds_load_b64 v[22:23], v1 offset:24                          ; d9d80018 16000001
	ds_load_b64 v[88:89], v1 offset:1280                        ; d9d80500 58000001
	ds_load_b64 v[90:91], v1 offset:1288                        ; d9d80508 5a000001
	ds_load_b64 v[92:93], v1 offset:1296                        ; d9d80510 5c000001
	ds_load_b64 v[94:95], v1 offset:1304                        ; d9d80518 5e000001
	ds_load_u16_d16 v96, v164 offset:5120                       ; da981400 600000a4
	ds_load_u16_d16_hi v96, v164 offset:5264                    ; da9c1490 600000a4
	ds_load_u16_d16 v97, v164 offset:5408                       ; da981520 610000a4
	ds_load_u16_d16_hi v97, v164 offset:5552                    ; da9c15b0 610000a4
	ds_load_u16_d16 v98, v164 offset:5696                       ; da981640 620000a4
	ds_load_u16_d16_hi v98, v164 offset:5840                    ; da9c16d0 620000a4
	ds_load_u16_d16 v99, v164 offset:5984                       ; da981760 630000a4
	ds_load_u16_d16_hi v99, v164 offset:6128                    ; da9c17f0 630000a4
	ds_load_u16_d16 v100, v164 offset:6272                      ; da981880 640000a4
	ds_load_u16_d16_hi v100, v164 offset:6416                   ; da9c1910 640000a4
	ds_load_u16_d16 v101, v164 offset:6560                      ; da9819a0 650000a4
	ds_load_u16_d16_hi v101, v164 offset:6704                   ; da9c1a30 650000a4
	ds_load_u16_d16 v102, v164 offset:6848                      ; da981ac0 660000a4
	ds_load_u16_d16_hi v102, v164 offset:6992                   ; da9c1b50 660000a4
	ds_load_u16_d16 v103, v164 offset:7136                      ; da981be0 670000a4
	ds_load_u16_d16_hi v103, v164 offset:7280                   ; da9c1c70 670000a4
	ds_load_u16_d16 v104, v3 offset:5120                        ; da981400 68000003
	ds_load_u16_d16_hi v104, v3 offset:5264                     ; da9c1490 68000003
	ds_load_u16_d16 v105, v3 offset:5408                        ; da981520 69000003
	ds_load_u16_d16_hi v105, v3 offset:5552                     ; da9c15b0 69000003
	ds_load_u16_d16 v106, v3 offset:5696                        ; da981640 6a000003
	ds_load_u16_d16_hi v106, v3 offset:5840                     ; da9c16d0 6a000003
	ds_load_u16_d16 v107, v3 offset:5984                        ; da981760 6b000003
	ds_load_u16_d16_hi v107, v3 offset:6128                     ; da9c17f0 6b000003
	ds_load_u16_d16 v108, v3 offset:6272                        ; da981880 6c000003
	ds_load_u16_d16_hi v108, v3 offset:6416                     ; da9c1910 6c000003
	ds_load_u16_d16 v109, v3 offset:6560                        ; da9819a0 6d000003
	ds_load_u16_d16_hi v109, v3 offset:6704                     ; da9c1a30 6d000003
	ds_load_u16_d16 v110, v3 offset:6848                        ; da981ac0 6e000003
	ds_load_u16_d16_hi v110, v3 offset:6992                     ; da9c1b50 6e000003
	ds_load_u16_d16 v111, v3 offset:7136                        ; da981be0 6f000003
	ds_load_u16_d16_hi v111, v3 offset:7280                     ; da9c1c70 6f000003
	ds_load_b64 v[120:121], v1 offset:32                        ; d9d80020 78000001
	ds_load_b64 v[122:123], v1 offset:40                        ; d9d80028 7a000001
	ds_load_b64 v[124:125], v1 offset:48                        ; d9d80030 7c000001
	ds_load_b64 v[126:127], v1 offset:56                        ; d9d80038 7e000001
	ds_load_b64 v[128:129], v1 offset:1312                      ; d9d80520 80000001
	ds_load_b64 v[130:131], v1 offset:1320                      ; d9d80528 82000001
	ds_load_b64 v[132:133], v1 offset:1328                      ; d9d80530 84000001
	ds_load_b64 v[134:135], v1 offset:1336                      ; d9d80538 86000001
	ds_load_u16_d16 v192, v164 offset:7424                      ; da981d00 c00000a4
	ds_load_u16_d16_hi v192, v164 offset:7568                   ; da9c1d90 c00000a4
	ds_load_u16_d16 v193, v164 offset:7712                      ; da981e20 c10000a4
	ds_load_u16_d16_hi v193, v164 offset:7856                   ; da9c1eb0 c10000a4
	ds_load_u16_d16 v194, v164 offset:8000                      ; da981f40 c20000a4
	ds_load_u16_d16_hi v194, v164 offset:8144                   ; da9c1fd0 c20000a4
	ds_load_u16_d16 v195, v164 offset:8288                      ; da982060 c30000a4
	ds_load_u16_d16_hi v195, v164 offset:8432                   ; da9c20f0 c30000a4
	ds_load_u16_d16 v196, v164 offset:8576                      ; da982180 c40000a4
	ds_load_u16_d16_hi v196, v164 offset:8720                   ; da9c2210 c40000a4
	ds_load_u16_d16 v197, v164 offset:8864                      ; da9822a0 c50000a4
	ds_load_u16_d16_hi v197, v164 offset:9008                   ; da9c2330 c50000a4
	ds_load_u16_d16 v198, v164 offset:9152                      ; da9823c0 c60000a4
	ds_load_u16_d16_hi v198, v164 offset:9296                   ; da9c2450 c60000a4
	ds_load_u16_d16 v199, v164 offset:9440                      ; da9824e0 c70000a4
	ds_load_u16_d16_hi v199, v164 offset:9584                   ; da9c2570 c70000a4
	ds_load_u16_d16 v200, v3 offset:7424                        ; da981d00 c8000003
	ds_load_u16_d16_hi v200, v3 offset:7568                     ; da9c1d90 c8000003
	ds_load_u16_d16 v201, v3 offset:7712                        ; da981e20 c9000003
	ds_load_u16_d16_hi v201, v3 offset:7856                     ; da9c1eb0 c9000003
	ds_load_u16_d16 v202, v3 offset:8000                        ; da981f40 ca000003
	ds_load_u16_d16_hi v202, v3 offset:8144                     ; da9c1fd0 ca000003
	ds_load_u16_d16 v203, v3 offset:8288                        ; da982060 cb000003
	ds_load_u16_d16_hi v203, v3 offset:8432                     ; da9c20f0 cb000003
	ds_load_u16_d16 v204, v3 offset:8576                        ; da982180 cc000003
	ds_load_u16_d16_hi v204, v3 offset:8720                     ; da9c2210 cc000003
	ds_load_u16_d16 v205, v3 offset:8864                        ; da9822a0 cd000003
	ds_load_u16_d16_hi v205, v3 offset:9008                     ; da9c2330 cd000003
	ds_load_u16_d16 v206, v3 offset:9152                        ; da9823c0 ce000003
	ds_load_u16_d16_hi v206, v3 offset:9296                     ; da9c2450 ce000003
	ds_load_u16_d16 v207, v3 offset:9440                        ; da9824e0 cf000003
	ds_load_u16_d16_hi v207, v3 offset:9584                     ; da9c2570 cf000003
	v_add_nc_u32_e32 v210, 56, v13                              ; 4ba41ab8
	v_add_nc_u32_e32 v13, 57, v13                               ; 4a1a1ab9
	v_add_nc_u32_e32 v211, 56, v27                              ; 4ba636b8
	v_add_nc_u32_e32 v27, 57, v27                               ; 4a3636b9
	s_clause 0x7                                                ; bf850007
	image_load v[4:5], [v44, v12, v86], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008042c 0000560c
	image_load v[6:7], [v44, v12, v87], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008062c 0000570c
	image_load v[8:9], [v25, v26, v136], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080819 0000881a
	image_load v[10:11], [v25, v26, v137], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080a19 0000891a
	image_load v[42:43], [v44, v12, v210], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00082a2c 0000d20c
	image_load v[12:13], [v44, v12, v13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080c2c 00000d0c
	image_load v[44:45], [v25, v26, v211], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00082c19 0000d31a
	image_load v[24:25], v[25:27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081819
	s_movk_i32 s44, 0xe0                                        ; b02c00e0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870249
	v_add_nc_u32_e32 v49, s44, v49                              ; 4a62622c
	v_add_nc_u32_e32 v37, s44, v37                              ; 4a4a4a2c
	v_add_nc_u32_e32 v30, s44, v30                              ; 4a3c3c2c
	v_add_nc_u32_e32 v61, s44, v61                              ; 4a7a7a2c
	v_lshrrev_b32_e32 v222, 2, v49                              ; 33bc6282
	v_and_b32_e32 v49, 3, v49                                   ; 36626283
	v_lshrrev_b32_e32 v221, 2, v37                              ; 33ba4a82
	v_and_b32_e32 v37, 3, v37                                   ; 364a4a83
	v_lshrrev_b32_e32 v220, 2, v30                              ; 33b83c82
	v_and_b32_e32 v30, 3, v30                                   ; 363c3c83
	v_lshrrev_b32_e32 v223, 2, v61                              ; 33be7a82
	v_and_b32_e32 v61, 3, v61                                   ; 367a7a83
	v_mul_lo_u32 v222, v222, s18                                ; d72c00de 000025de
	v_mul_lo_u32 v221, v221, s18                                ; d72c00dd 000025dd
	v_mul_lo_u32 v220, v220, s18                                ; d72c00dc 000025dc
	v_mul_lo_u32 v223, v223, s18                                ; d72c00df 000025df
	v_add_lshl_u32 v53, v222, v53, 2                            ; d6470035 020a6bde
	v_add_lshl_u32 v222, v222, v51, 2                           ; d64700de 020a67de
	v_add_lshl_u32 v41, v221, v41, 2                            ; d6470029 020a53dd
	v_add_lshl_u32 v221, v221, v39, 2                           ; d64700dd 020a4fdd
	v_add_lshl_u32 v34, v220, v34, 2                            ; d6470022 020a45dc
	v_add_lshl_u32 v220, v220, v32, 2                           ; d64700dc 020a41dc
	v_add_lshl_u32 v53, v53, v49, 3                             ; d6470035 020e6335
	v_add_lshl_u32 v222, v222, v49, 3                           ; d64700de 020e63de
	v_add_lshl_u32 v65, v223, v65, 2                            ; d6470041 020a83df
	v_add_lshl_u32 v223, v223, v63, 2                           ; d64700df 020a7fdf
	v_add_lshl_u32 v41, v41, v37, 3                             ; d6470029 020e4b29
	v_add_lshl_u32 v221, v221, v37, 3                           ; d64700dd 020e4bdd
	v_add_lshl_u32 v34, v34, v30, 3                             ; d6470022 020e3d22
	v_add_lshl_u32 v220, v220, v30, 3                           ; d64700dc 020e3ddc
	v_add_lshl_u32 v65, v65, v61, 3                             ; d6470041 020e7b41
	v_add_lshl_u32 v223, v223, v61, 3                           ; d64700df 020e7bdf
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[32:33], v34, s[24:27], 0 offen            ; e0540000 80462022
	buffer_load_b64 v[34:35], v220, s[24:27], 0 offen           ; e0540000 804622dc
	buffer_load_b64 v[36:37], v41, s[24:27], 0 offen            ; e0540000 80462429
	buffer_load_b64 v[38:39], v221, s[24:27], 0 offen           ; e0540000 804626dd
	buffer_load_b64 v[84:85], v53, s[24:27], 0 offen            ; e0540000 80465435
	buffer_load_b64 v[86:87], v222, s[24:27], 0 offen           ; e0540000 804656de
	buffer_load_b64 v[208:209], v65, s[24:27], 0 offen          ; e0540000 8046d041
	buffer_load_b64 v[210:211], v223, s[24:27], 0 offen         ; e0540000 8046d2df
	v_wmma_f32_16x16x16_f16 v[232:239], v[112:119], v[152:159], v[232:239] ; cc4040e8 1fa33170
	v_wmma_f32_16x16x16_f16 v[240:247], v[144:151], v[152:159], v[240:247] ; cc4040f0 1fc33190
	v_wmma_f32_16x16x16_f16 v[184:191], v[112:119], v[176:183], v[184:191] ; cc4040b8 1ee36170
	v_wmma_f32_16x16x16_f16 v[168:175], v[144:151], v[176:183], v[168:175] ; cc4040a8 1ea36190
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[232:239], v[16:23], v[96:103], v[232:239] ; cc4040e8 1fa2c110
	v_wmma_f32_16x16x16_f16 v[240:247], v[88:95], v[96:103], v[240:247] ; cc4040f0 1fc2c158
	v_dual_cndmask_b32 v97, 0, v57 :: v_dual_cndmask_b32 v96, 0, v56 ; ca527280 61607080
	v_dual_cndmask_b32 v99, 0, v59 :: v_dual_cndmask_b32 v98, 0, v58 ; ca527680 63627480
	v_cndmask_b32_e64 v56, 0, v66, s9                           ; d5010038 00268480
	v_cndmask_b32_e64 v57, 0, v67, s9                           ; d5010039 00268680
	v_cndmask_b32_e64 v58, 0, v54, s9                           ; d501003a 00266c80
	v_cndmask_b32_e64 v59, 0, v55, s9                           ; d501003b 00266e80
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[184:191], v[16:23], v[104:111], v[184:191] ; cc4040b8 1ee2d110
	v_wmma_f32_16x16x16_f16 v[168:175], v[88:95], v[104:111], v[168:175] ; cc4040a8 1ea2d158
	ds_store_b128 v2, v[96:99] offset:2560                      ; db7c0a00 00006002
	ds_store_b128 v47, v[56:59] offset:2560                     ; db7c0a00 0000382f
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v29, v[76:79] offset:9728                     ; db7c2600 00004c1d
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v15, v[80:83] offset:9728                     ; db7c2600 0000500f
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v48, v[68:71] offset:9728                     ; db7c2600 00004430
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v60, v[72:75] offset:9728                     ; db7c2600 0000483c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[16:17], v1 offset:2560                        ; d9d80a00 10000001
	ds_load_b64 v[18:19], v1 offset:2568                        ; d9d80a08 12000001
	ds_load_b64 v[20:21], v1 offset:2576                        ; d9d80a10 14000001
	ds_load_b64 v[22:23], v1 offset:2584                        ; d9d80a18 16000001
	ds_load_b64 v[64:65], v1 offset:3840                        ; d9d80f00 40000001
	ds_load_b64 v[66:67], v1 offset:3848                        ; d9d80f08 42000001
	ds_load_b64 v[68:69], v1 offset:3856                        ; d9d80f10 44000001
	ds_load_b64 v[70:71], v1 offset:3864                        ; d9d80f18 46000001
	ds_load_u16_d16 v72, v164 offset:9728                       ; da982600 480000a4
	ds_load_u16_d16_hi v72, v164 offset:9872                    ; da9c2690 480000a4
	ds_load_u16_d16 v73, v164 offset:10016                      ; da982720 490000a4
	ds_load_u16_d16_hi v73, v164 offset:10160                   ; da9c27b0 490000a4
	ds_load_u16_d16 v74, v164 offset:10304                      ; da982840 4a0000a4
	ds_load_u16_d16_hi v74, v164 offset:10448                   ; da9c28d0 4a0000a4
	ds_load_u16_d16 v75, v164 offset:10592                      ; da982960 4b0000a4
	ds_load_u16_d16_hi v75, v164 offset:10736                   ; da9c29f0 4b0000a4
	ds_load_u16_d16 v76, v164 offset:10880                      ; da982a80 4c0000a4
	ds_load_u16_d16_hi v76, v164 offset:11024                   ; da9c2b10 4c0000a4
	ds_load_u16_d16 v77, v164 offset:11168                      ; da982ba0 4d0000a4
	ds_load_u16_d16_hi v77, v164 offset:11312                   ; da9c2c30 4d0000a4
	ds_load_u16_d16 v78, v164 offset:11456                      ; da982cc0 4e0000a4
	ds_load_u16_d16_hi v78, v164 offset:11600                   ; da9c2d50 4e0000a4
	ds_load_u16_d16 v79, v164 offset:11744                      ; da982de0 4f0000a4
	ds_load_u16_d16_hi v79, v164 offset:11888                   ; da9c2e70 4f0000a4
	ds_load_u16_d16 v88, v3 offset:9728                         ; da982600 58000003
	ds_load_u16_d16_hi v88, v3 offset:9872                      ; da9c2690 58000003
	ds_load_u16_d16 v89, v3 offset:10016                        ; da982720 59000003
	ds_load_u16_d16_hi v89, v3 offset:10160                     ; da9c27b0 59000003
	ds_load_u16_d16 v90, v3 offset:10304                        ; da982840 5a000003
	ds_load_u16_d16_hi v90, v3 offset:10448                     ; da9c28d0 5a000003
	ds_load_u16_d16 v91, v3 offset:10592                        ; da982960 5b000003
	ds_load_u16_d16_hi v91, v3 offset:10736                     ; da9c29f0 5b000003
	ds_load_u16_d16 v92, v3 offset:10880                        ; da982a80 5c000003
	ds_load_u16_d16_hi v92, v3 offset:11024                     ; da9c2b10 5c000003
	ds_load_u16_d16 v93, v3 offset:11168                        ; da982ba0 5d000003
	ds_load_u16_d16_hi v93, v3 offset:11312                     ; da9c2c30 5d000003
	ds_load_u16_d16 v94, v3 offset:11456                        ; da982cc0 5e000003
	ds_load_u16_d16_hi v94, v3 offset:11600                     ; da9c2d50 5e000003
	ds_load_u16_d16 v95, v3 offset:11744                        ; da982de0 5f000003
	ds_load_u16_d16_hi v95, v3 offset:11888                     ; da9c2e70 5f000003
	ds_load_b64 v[96:97], v1 offset:2592                        ; d9d80a20 60000001
	ds_load_b64 v[98:99], v1 offset:2600                        ; d9d80a28 62000001
	ds_load_b64 v[100:101], v1 offset:2608                      ; d9d80a30 64000001
	ds_load_b64 v[102:103], v1 offset:2616                      ; d9d80a38 66000001
	ds_load_b64 v[104:105], v1 offset:3872                      ; d9d80f20 68000001
	ds_load_b64 v[106:107], v1 offset:3880                      ; d9d80f28 6a000001
	ds_load_b64 v[108:109], v1 offset:3888                      ; d9d80f30 6c000001
	ds_load_b64 v[110:111], v1 offset:3896                      ; d9d80f38 6e000001
	ds_load_u16_d16 v112, v164 offset:12032                     ; da982f00 700000a4
	ds_load_u16_d16_hi v112, v164 offset:12176                  ; da9c2f90 700000a4
	ds_load_u16_d16 v113, v164 offset:12320                     ; da983020 710000a4
	ds_load_u16_d16_hi v113, v164 offset:12464                  ; da9c30b0 710000a4
	ds_load_u16_d16 v114, v164 offset:12608                     ; da983140 720000a4
	ds_load_u16_d16_hi v114, v164 offset:12752                  ; da9c31d0 720000a4
	ds_load_u16_d16 v115, v164 offset:12896                     ; da983260 730000a4
	ds_load_u16_d16_hi v115, v164 offset:13040                  ; da9c32f0 730000a4
	ds_load_u16_d16 v116, v164 offset:13184                     ; da983380 740000a4
	ds_load_u16_d16_hi v116, v164 offset:13328                  ; da9c3410 740000a4
	ds_load_u16_d16 v117, v164 offset:13472                     ; da9834a0 750000a4
	ds_load_u16_d16_hi v117, v164 offset:13616                  ; da9c3530 750000a4
	ds_load_u16_d16 v118, v164 offset:13760                     ; da9835c0 760000a4
	ds_load_u16_d16_hi v118, v164 offset:13904                  ; da9c3650 760000a4
	ds_load_u16_d16 v119, v164 offset:14048                     ; da9836e0 770000a4
	ds_load_u16_d16_hi v119, v164 offset:14192                  ; da9c3770 770000a4
	ds_load_u16_d16 v144, v3 offset:12032                       ; da982f00 90000003
	ds_load_u16_d16_hi v144, v3 offset:12176                    ; da9c2f90 90000003
	ds_load_u16_d16 v145, v3 offset:12320                       ; da983020 91000003
	ds_load_u16_d16_hi v145, v3 offset:12464                    ; da9c30b0 91000003
	ds_load_u16_d16 v146, v3 offset:12608                       ; da983140 92000003
	ds_load_u16_d16_hi v146, v3 offset:12752                    ; da9c31d0 92000003
	ds_load_u16_d16 v147, v3 offset:12896                       ; da983260 93000003
	ds_load_u16_d16_hi v147, v3 offset:13040                    ; da9c32f0 93000003
	ds_load_u16_d16 v148, v3 offset:13184                       ; da983380 94000003
	ds_load_u16_d16_hi v148, v3 offset:13328                    ; da9c3410 94000003
	ds_load_u16_d16 v149, v3 offset:13472                       ; da9834a0 95000003
	ds_load_u16_d16_hi v149, v3 offset:13616                    ; da9c3530 95000003
	ds_load_u16_d16 v150, v3 offset:13760                       ; da9835c0 96000003
	ds_load_u16_d16_hi v150, v3 offset:13904                    ; da9c3650 96000003
	ds_load_u16_d16 v151, v3 offset:14048                       ; da9836e0 97000003
	ds_load_u16_d16_hi v151, v3 offset:14192                    ; da9c3770 97000003
	s_waitcnt vmcnt(15)                                         ; bf893ff7
	v_dual_cndmask_b32 v53, 0, v5 :: v_dual_cndmask_b32 v52, 0, v4 ; ca520a80 35340880
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	v_dual_cndmask_b32 v55, 0, v7 :: v_dual_cndmask_b32 v54, 0, v6 ; ca520e80 37360c80
	v_wmma_f32_16x16x16_f16 v[232:239], v[120:127], v[192:199], v[232:239] ; cc4040e8 1fa38178
	v_wmma_f32_16x16x16_f16 v[240:247], v[128:135], v[192:199], v[240:247] ; cc4040f0 1fc38180
	v_wmma_f32_16x16x16_f16 v[184:191], v[120:127], v[200:207], v[184:191] ; cc4040b8 1ee39178
	v_wmma_f32_16x16x16_f16 v[168:175], v[128:135], v[200:207], v[168:175] ; cc4040a8 1ea39180
	s_waitcnt vmcnt(13)                                         ; bf8937f7
	v_cndmask_b32_e64 v4, 0, v8, s9                             ; d5010004 00261080
	v_cndmask_b32_e64 v5, 0, v9, s9                             ; d5010005 00261280
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	v_cndmask_b32_e64 v6, 0, v10, s9                            ; d5010006 00261480
	v_cndmask_b32_e64 v7, 0, v11, s9                            ; d5010007 00261680
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[232:239], v[16:23], v[72:79], v[232:239] ; cc4040e8 1fa29110
	v_wmma_f32_16x16x16_f16 v[240:247], v[64:71], v[72:79], v[240:247] ; cc4040f0 1fc29140
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[184:191], v[16:23], v[88:95], v[184:191] ; cc4040b8 1ee2b110
	v_wmma_f32_16x16x16_f16 v[168:175], v[64:71], v[88:95], v[168:175] ; cc4040a8 1ea2b140
	ds_store_b128 v2, v[52:55]                                  ; db7c0000 00003402
	ds_store_b128 v47, v[4:7]                                   ; db7c0000 0000042f
	ds_store_b128 v29, v[212:215] offset:5120                   ; db7c1400 0000d41d
	ds_store_b128 v15, v[140:143] offset:5120                   ; db7c1400 00008c0f
	ds_store_b128 v48, v[216:219] offset:5120                   ; db7c1400 0000d830
	ds_store_b128 v60, v[160:163] offset:5120                   ; db7c1400 0000a03c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[16:17], v1                                    ; d9d80000 10000001
	ds_load_b64 v[18:19], v1 offset:8                           ; d9d80008 12000001
	ds_load_b64 v[20:21], v1 offset:16                          ; d9d80010 14000001
	ds_load_b64 v[22:23], v1 offset:24                          ; d9d80018 16000001
	ds_load_b64 v[64:65], v1 offset:1280                        ; d9d80500 40000001
	ds_load_b64 v[66:67], v1 offset:1288                        ; d9d80508 42000001
	ds_load_b64 v[68:69], v1 offset:1296                        ; d9d80510 44000001
	ds_load_b64 v[70:71], v1 offset:1304                        ; d9d80518 46000001
	ds_load_u16_d16 v72, v164 offset:5120                       ; da981400 480000a4
	ds_load_u16_d16_hi v72, v164 offset:5264                    ; da9c1490 480000a4
	ds_load_u16_d16 v73, v164 offset:5408                       ; da981520 490000a4
	ds_load_u16_d16_hi v73, v164 offset:5552                    ; da9c15b0 490000a4
	ds_load_u16_d16 v74, v164 offset:5696                       ; da981640 4a0000a4
	ds_load_u16_d16_hi v74, v164 offset:5840                    ; da9c16d0 4a0000a4
	ds_load_u16_d16 v75, v164 offset:5984                       ; da981760 4b0000a4
	ds_load_u16_d16_hi v75, v164 offset:6128                    ; da9c17f0 4b0000a4
	ds_load_u16_d16 v76, v164 offset:6272                       ; da981880 4c0000a4
	ds_load_u16_d16_hi v76, v164 offset:6416                    ; da9c1910 4c0000a4
	ds_load_u16_d16 v77, v164 offset:6560                       ; da9819a0 4d0000a4
	ds_load_u16_d16_hi v77, v164 offset:6704                    ; da9c1a30 4d0000a4
	ds_load_u16_d16 v78, v164 offset:6848                       ; da981ac0 4e0000a4
	ds_load_u16_d16_hi v78, v164 offset:6992                    ; da9c1b50 4e0000a4
	ds_load_u16_d16 v79, v164 offset:7136                       ; da981be0 4f0000a4
	ds_load_u16_d16_hi v79, v164 offset:7280                    ; da9c1c70 4f0000a4
	ds_load_u16_d16 v88, v3 offset:5120                         ; da981400 58000003
	ds_load_u16_d16_hi v88, v3 offset:5264                      ; da9c1490 58000003
	ds_load_u16_d16 v89, v3 offset:5408                         ; da981520 59000003
	ds_load_u16_d16_hi v89, v3 offset:5552                      ; da9c15b0 59000003
	ds_load_u16_d16 v90, v3 offset:5696                         ; da981640 5a000003
	ds_load_u16_d16_hi v90, v3 offset:5840                      ; da9c16d0 5a000003
	ds_load_u16_d16 v91, v3 offset:5984                         ; da981760 5b000003
	ds_load_u16_d16_hi v91, v3 offset:6128                      ; da9c17f0 5b000003
	ds_load_u16_d16 v92, v3 offset:6272                         ; da981880 5c000003
	ds_load_u16_d16_hi v92, v3 offset:6416                      ; da9c1910 5c000003
	ds_load_u16_d16 v93, v3 offset:6560                         ; da9819a0 5d000003
	ds_load_u16_d16_hi v93, v3 offset:6704                      ; da9c1a30 5d000003
	ds_load_u16_d16 v94, v3 offset:6848                         ; da981ac0 5e000003
	ds_load_u16_d16_hi v94, v3 offset:6992                      ; da9c1b50 5e000003
	ds_load_u16_d16 v95, v3 offset:7136                         ; da981be0 5f000003
	ds_load_u16_d16_hi v95, v3 offset:7280                      ; da9c1c70 5f000003
	ds_load_b64 v[120:121], v1 offset:32                        ; d9d80020 78000001
	ds_load_b64 v[122:123], v1 offset:40                        ; d9d80028 7a000001
	ds_load_b64 v[124:125], v1 offset:48                        ; d9d80030 7c000001
	ds_load_b64 v[126:127], v1 offset:56                        ; d9d80038 7e000001
	ds_load_b64 v[128:129], v1 offset:1312                      ; d9d80520 80000001
	ds_load_b64 v[130:131], v1 offset:1320                      ; d9d80528 82000001
	ds_load_b64 v[132:133], v1 offset:1328                      ; d9d80530 84000001
	ds_load_b64 v[134:135], v1 offset:1336                      ; d9d80538 86000001
	ds_load_u16_d16 v152, v164 offset:7424                      ; da981d00 980000a4
	ds_load_u16_d16_hi v152, v164 offset:7568                   ; da9c1d90 980000a4
	ds_load_u16_d16 v153, v164 offset:7712                      ; da981e20 990000a4
	ds_load_u16_d16_hi v153, v164 offset:7856                   ; da9c1eb0 990000a4
	ds_load_u16_d16 v154, v164 offset:8000                      ; da981f40 9a0000a4
	ds_load_u16_d16_hi v154, v164 offset:8144                   ; da9c1fd0 9a0000a4
	ds_load_u16_d16 v155, v164 offset:8288                      ; da982060 9b0000a4
	ds_load_u16_d16_hi v155, v164 offset:8432                   ; da9c20f0 9b0000a4
	ds_load_u16_d16 v156, v164 offset:8576                      ; da982180 9c0000a4
	ds_load_u16_d16_hi v156, v164 offset:8720                   ; da9c2210 9c0000a4
	ds_load_u16_d16 v157, v164 offset:8864                      ; da9822a0 9d0000a4
	ds_load_u16_d16_hi v157, v164 offset:9008                   ; da9c2330 9d0000a4
	ds_load_u16_d16 v158, v164 offset:9152                      ; da9823c0 9e0000a4
	ds_load_u16_d16_hi v158, v164 offset:9296                   ; da9c2450 9e0000a4
	ds_load_u16_d16 v159, v164 offset:9440                      ; da9824e0 9f0000a4
	ds_load_u16_d16_hi v159, v164 offset:9584                   ; da9c2570 9f0000a4
	ds_load_u16_d16 v176, v3 offset:7424                        ; da981d00 b0000003
	ds_load_u16_d16_hi v176, v3 offset:7568                     ; da9c1d90 b0000003
	ds_load_u16_d16 v177, v3 offset:7712                        ; da981e20 b1000003
	ds_load_u16_d16_hi v177, v3 offset:7856                     ; da9c1eb0 b1000003
	ds_load_u16_d16 v178, v3 offset:8000                        ; da981f40 b2000003
	ds_load_u16_d16_hi v178, v3 offset:8144                     ; da9c1fd0 b2000003
	ds_load_u16_d16 v179, v3 offset:8288                        ; da982060 b3000003
	ds_load_u16_d16_hi v179, v3 offset:8432                     ; da9c20f0 b3000003
	ds_load_u16_d16 v180, v3 offset:8576                        ; da982180 b4000003
	ds_load_u16_d16_hi v180, v3 offset:8720                     ; da9c2210 b4000003
	ds_load_u16_d16 v181, v3 offset:8864                        ; da9822a0 b5000003
	ds_load_u16_d16_hi v181, v3 offset:9008                     ; da9c2330 b5000003
	ds_load_u16_d16 v182, v3 offset:9152                        ; da9823c0 b6000003
	ds_load_u16_d16_hi v182, v3 offset:9296                     ; da9c2450 b6000003
	ds_load_u16_d16 v183, v3 offset:9440                        ; da9824e0 b7000003
	ds_load_u16_d16_hi v183, v3 offset:9584                     ; da9c2570 b7000003
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_dual_cndmask_b32 v5, 0, v43 :: v_dual_cndmask_b32 v4, 0, v42 ; ca525680 05045480
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_dual_cndmask_b32 v7, 0, v13 :: v_dual_cndmask_b32 v6, 0, v12 ; ca521a80 07061880
	v_wmma_f32_16x16x16_f16 v[232:239], v[96:103], v[112:119], v[232:239] ; cc4040e8 1fa2e160
	v_wmma_f32_16x16x16_f16 v[240:247], v[104:111], v[112:119], v[240:247] ; cc4040f0 1fc2e168
	v_wmma_f32_16x16x16_f16 v[184:191], v[96:103], v[144:151], v[184:191] ; cc4040b8 1ee32160
	v_wmma_f32_16x16x16_f16 v[168:175], v[104:111], v[144:151], v[168:175] ; cc4040a8 1ea32168
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[232:239], v[16:23], v[72:79], v[232:239] ; cc4040e8 1fa29110
	v_wmma_f32_16x16x16_f16 v[240:247], v[64:71], v[72:79], v[240:247] ; cc4040f0 1fc29140
	ds_store_b128 v2, v[4:7] offset:2560                        ; db7c0a00 00000402
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_cndmask_b32_e64 v4, 0, v44, s9                            ; d5010004 00265880
	v_cndmask_b32_e64 v5, 0, v45, s9                            ; d5010005 00265a80
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_cndmask_b32_e64 v6, 0, v24, s9                            ; d5010006 00263080
	v_cndmask_b32_e64 v7, 0, v25, s9                            ; d5010007 00263280
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[184:191], v[16:23], v[88:95], v[184:191] ; cc4040b8 1ee2b110
	v_wmma_f32_16x16x16_f16 v[168:175], v[64:71], v[88:95], v[168:175] ; cc4040a8 1ea2b140
	ds_store_b128 v47, v[4:7] offset:2560                       ; db7c0a00 0000042f
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v29, v[32:35] offset:9728                     ; db7c2600 0000201d
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v15, v[36:39] offset:9728                     ; db7c2600 0000240f
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v48, v[84:87] offset:9728                     ; db7c2600 00005430
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v60, v[208:211] offset:9728                   ; db7c2600 0000d03c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v1 offset:2560                          ; d9d80a00 08000001
	ds_load_b64 v[10:11], v1 offset:2568                        ; d9d80a08 0a000001
	ds_load_b64 v[12:13], v1 offset:2576                        ; d9d80a10 0c000001
	ds_load_b64 v[14:15], v1 offset:2584                        ; d9d80a18 0e000001
	ds_load_b64 v[16:17], v1 offset:3840                        ; d9d80f00 10000001
	ds_load_b64 v[18:19], v1 offset:3848                        ; d9d80f08 12000001
	ds_load_b64 v[20:21], v1 offset:3856                        ; d9d80f10 14000001
	ds_load_b64 v[22:23], v1 offset:3864                        ; d9d80f18 16000001
	ds_load_u16_d16 v24, v164 offset:9728                       ; da982600 180000a4
	ds_load_u16_d16_hi v24, v164 offset:9872                    ; da9c2690 180000a4
	ds_load_u16_d16 v25, v164 offset:10016                      ; da982720 190000a4
	ds_load_u16_d16_hi v25, v164 offset:10160                   ; da9c27b0 190000a4
	ds_load_u16_d16 v26, v164 offset:10304                      ; da982840 1a0000a4
	ds_load_u16_d16_hi v26, v164 offset:10448                   ; da9c28d0 1a0000a4
	ds_load_u16_d16 v27, v164 offset:10592                      ; da982960 1b0000a4
	ds_load_u16_d16_hi v27, v164 offset:10736                   ; da9c29f0 1b0000a4
	ds_load_u16_d16 v28, v164 offset:10880                      ; da982a80 1c0000a4
	ds_load_u16_d16_hi v28, v164 offset:11024                   ; da9c2b10 1c0000a4
	ds_load_u16_d16 v29, v164 offset:11168                      ; da982ba0 1d0000a4
	ds_load_u16_d16_hi v29, v164 offset:11312                   ; da9c2c30 1d0000a4
	ds_load_u16_d16 v30, v164 offset:11456                      ; da982cc0 1e0000a4
	ds_load_u16_d16_hi v30, v164 offset:11600                   ; da9c2d50 1e0000a4
	ds_load_u16_d16 v31, v164 offset:11744                      ; da982de0 1f0000a4
	ds_load_u16_d16_hi v31, v164 offset:11888                   ; da9c2e70 1f0000a4
	ds_load_u16_d16 v32, v3 offset:9728                         ; da982600 20000003
	ds_load_u16_d16_hi v32, v3 offset:9872                      ; da9c2690 20000003
	ds_load_u16_d16 v33, v3 offset:10016                        ; da982720 21000003
	ds_load_u16_d16_hi v33, v3 offset:10160                     ; da9c27b0 21000003
	ds_load_u16_d16 v34, v3 offset:10304                        ; da982840 22000003
	ds_load_u16_d16_hi v34, v3 offset:10448                     ; da9c28d0 22000003
	ds_load_u16_d16 v35, v3 offset:10592                        ; da982960 23000003
	ds_load_u16_d16_hi v35, v3 offset:10736                     ; da9c29f0 23000003
	ds_load_u16_d16 v36, v3 offset:10880                        ; da982a80 24000003
	ds_load_u16_d16_hi v36, v3 offset:11024                     ; da9c2b10 24000003
	ds_load_u16_d16 v37, v3 offset:11168                        ; da982ba0 25000003
	ds_load_u16_d16_hi v37, v3 offset:11312                     ; da9c2c30 25000003
	ds_load_u16_d16 v38, v3 offset:11456                        ; da982cc0 26000003
	ds_load_u16_d16_hi v38, v3 offset:11600                     ; da9c2d50 26000003
	ds_load_u16_d16 v39, v3 offset:11744                        ; da982de0 27000003
	ds_load_u16_d16_hi v39, v3 offset:11888                     ; da9c2e70 27000003
	ds_load_b64 v[40:41], v1 offset:2592                        ; d9d80a20 28000001
	ds_load_b64 v[42:43], v1 offset:2600                        ; d9d80a28 2a000001
	ds_load_b64 v[44:45], v1 offset:2608                        ; d9d80a30 2c000001
	ds_load_b64 v[46:47], v1 offset:2616                        ; d9d80a38 2e000001
	ds_load_b64 v[48:49], v1 offset:3872                        ; d9d80f20 30000001
	ds_load_b64 v[50:51], v1 offset:3880                        ; d9d80f28 32000001
	ds_load_b64 v[52:53], v1 offset:3888                        ; d9d80f30 34000001
	ds_load_b64 v[54:55], v1 offset:3896                        ; d9d80f38 36000001
	ds_load_u16_d16 v56, v164 offset:12032                      ; da982f00 380000a4
	ds_load_u16_d16_hi v56, v164 offset:12176                   ; da9c2f90 380000a4
	ds_load_u16_d16 v57, v164 offset:12320                      ; da983020 390000a4
	ds_load_u16_d16_hi v57, v164 offset:12464                   ; da9c30b0 390000a4
	ds_load_u16_d16 v58, v164 offset:12608                      ; da983140 3a0000a4
	ds_load_u16_d16_hi v58, v164 offset:12752                   ; da9c31d0 3a0000a4
	ds_load_u16_d16 v59, v164 offset:12896                      ; da983260 3b0000a4
	ds_load_u16_d16_hi v59, v164 offset:13040                   ; da9c32f0 3b0000a4
	ds_load_u16_d16 v60, v164 offset:13184                      ; da983380 3c0000a4
	ds_load_u16_d16_hi v60, v164 offset:13328                   ; da9c3410 3c0000a4
	ds_load_u16_d16 v61, v164 offset:13472                      ; da9834a0 3d0000a4
	ds_load_u16_d16_hi v61, v164 offset:13616                   ; da9c3530 3d0000a4
	ds_load_u16_d16 v62, v164 offset:13760                      ; da9835c0 3e0000a4
	ds_load_u16_d16_hi v62, v164 offset:13904                   ; da9c3650 3e0000a4
	ds_load_u16_d16 v63, v164 offset:14048                      ; da9836e0 3f0000a4
	ds_load_u16_d16_hi v63, v164 offset:14192                   ; da9c3770 3f0000a4
	ds_load_u16_d16 v64, v3 offset:12032                        ; da982f00 40000003
	ds_load_u16_d16_hi v64, v3 offset:12176                     ; da9c2f90 40000003
	ds_load_u16_d16 v65, v3 offset:12320                        ; da983020 41000003
	ds_load_u16_d16_hi v65, v3 offset:12464                     ; da9c30b0 41000003
	ds_load_u16_d16 v66, v3 offset:12608                        ; da983140 42000003
	ds_load_u16_d16_hi v66, v3 offset:12752                     ; da9c31d0 42000003
	ds_load_u16_d16 v67, v3 offset:12896                        ; da983260 43000003
	ds_load_u16_d16_hi v67, v3 offset:13040                     ; da9c32f0 43000003
	ds_load_u16_d16 v68, v3 offset:13184                        ; da983380 44000003
	ds_load_u16_d16_hi v68, v3 offset:13328                     ; da9c3410 44000003
	ds_load_u16_d16 v69, v3 offset:13472                        ; da9834a0 45000003
	ds_load_u16_d16_hi v69, v3 offset:13616                     ; da9c3530 45000003
	ds_load_u16_d16 v70, v3 offset:13760                        ; da9835c0 46000003
	ds_load_u16_d16_hi v70, v3 offset:13904                     ; da9c3650 46000003
	ds_load_u16_d16 v71, v3 offset:14048                        ; da9836e0 47000003
	ds_load_u16_d16_hi v71, v3 offset:14192                     ; da9c3770 47000003
	v_wmma_f32_16x16x16_f16 v[232:239], v[120:127], v[152:159], v[232:239] ; cc4040e8 1fa33178
	v_wmma_f32_16x16x16_f16 v[240:247], v[128:135], v[152:159], v[240:247] ; cc4040f0 1fc33180
	v_wmma_f32_16x16x16_f16 v[184:191], v[120:127], v[176:183], v[184:191] ; cc4040b8 1ee36178
	v_wmma_f32_16x16x16_f16 v[168:175], v[128:135], v[176:183], v[168:175] ; cc4040a8 1ea36180
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[232:239], v[8:15], v[24:31], v[232:239] ; cc4040e8 1fa23108
	v_wmma_f32_16x16x16_f16 v[240:247], v[16:23], v[24:31], v[240:247] ; cc4040f0 1fc23110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_and_b32_e32 v138, -16, v138                               ; 371514d0
	v_lshlrev_b32_e32 v139, 2, v139                             ; 31171682
	s_lshl_b32 s30, s30, 10                                     ; 841e8a1e
	v_wmma_f32_16x16x16_f16 v[184:191], v[8:15], v[32:39], v[184:191] ; cc4040b8 1ee24108
	v_wmma_f32_16x16x16_f16 v[168:175], v[16:23], v[32:39], v[168:175] ; cc4040a8 1ea24110
	s_add_u32 s45, s30, s13                                     ; 802d0d1e
	v_lshlrev_b32_e32 v225, 4, v138                             ; 31c31484
	v_wmma_f32_16x16x16_f16 v[232:239], v[40:47], v[56:63], v[232:239] ; cc4040e8 1fa27128
	s_lshr_b32 s45, s45, 2                                      ; 852d822d
	s_add_u32 s46, s30, s41                                     ; 802e291e
	v_wmma_f32_16x16x16_f16 v[240:247], v[48:55], v[56:63], v[240:247] ; cc4040f0 1fc27130
	v_add_lshl_u32 v224, s45, v138, 4                           ; d64700e0 0213142d
	v_lshl_add_u32 v226, s45, 4, v225                           ; d64600e2 0785082d
	s_lshr_b32 s46, s46, 2                                      ; 852e822e
	s_addk_i32 s30, 0x400                                       ; b79e0400
	v_lshl_add_u32 v228, s46, 4, v225                           ; d64600e4 0785082e
	v_add_lshl_u32 v227, s46, v138, 4                           ; d64700e3 0213142e
	s_add_u32 s13, s30, s13                                     ; 800d0d1e
	v_add_nc_u32_e32 v224, v224, v139                           ; 4bc117e0
	v_add_nc_u32_e32 v226, v226, v139                           ; 4bc517e2
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	v_add_nc_u32_e32 v228, v228, v139                           ; 4bc917e4
	v_add_nc_u32_e32 v227, v227, v139                           ; 4bc717e3
	v_add_lshl_u32 v229, s13, v138, 4                           ; d64700e5 0213140d
	s_add_u32 s30, s30, s41                                     ; 801e291e
	v_wmma_f32_16x16x16_f16 v[184:191], v[40:47], v[64:71], v[184:191] ; cc4040b8 1ee28128
	v_lshl_add_u32 v230, s13, 4, v225                           ; d64600e6 0785080d
	v_wmma_f32_16x16x16_f16 v[168:175], v[48:55], v[64:71], v[168:175] ; cc4040a8 1ea28130
	s_lshr_b32 s30, s30, 2                                      ; 851e821e
	v_add_nc_u32_e32 v229, v229, v139                           ; 4bcb17e5
	v_add_nc_u32_e32 v230, v230, v139                           ; 4bcd17e6
	v_add_lshl_u32 v138, s30, v138, 4                           ; d647008a 0213141e
	v_lshl_add_u32 v225, s30, 4, v225                           ; d64600e1 0785081e
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_nc_u32_e32 v138, v138, v139                           ; 4b15178a
	v_add_nc_u32_e32 v225, v225, v139                           ; 4bc317e1
	ds_store_2addr_stride64_b32 v224, v232, v233 offset1:2      ; d83c0200 00e9e8e0
	ds_store_2addr_stride64_b32 v226, v234, v235 offset0:4 offset1:6 ; d83c0604 00ebeae2
	ds_store_2addr_stride64_b32 v226, v236, v237 offset0:8 offset1:10 ; d83c0a08 00edece2
	ds_store_2addr_stride64_b32 v226, v238, v239 offset0:12 offset1:14 ; d83c0e0c 00efeee2
	ds_store_2addr_stride64_b32 v227, v184, v185 offset1:2      ; d83c0200 00b9b8e3
	ds_store_2addr_stride64_b32 v228, v186, v187 offset0:4 offset1:6 ; d83c0604 00bbbae4
	ds_store_2addr_stride64_b32 v228, v188, v189 offset0:8 offset1:10 ; d83c0a08 00bdbce4
	ds_store_2addr_stride64_b32 v228, v190, v191 offset0:12 offset1:14 ; d83c0e0c 00bfbee4
	ds_store_2addr_stride64_b32 v229, v240, v241 offset1:2      ; d83c0200 00f1f0e5
	ds_store_2addr_stride64_b32 v230, v242, v243 offset0:4 offset1:6 ; d83c0604 00f3f2e6
	ds_store_2addr_stride64_b32 v230, v244, v245 offset0:8 offset1:10 ; d83c0a08 00f5f4e6
	ds_store_2addr_stride64_b32 v230, v246, v247 offset0:12 offset1:14 ; d83c0e0c 00f7f6e6
	ds_store_2addr_stride64_b32 v138, v168, v169 offset1:2      ; d83c0200 00a9a88a
	ds_store_2addr_stride64_b32 v225, v170, v171 offset0:4 offset1:6 ; d83c0604 00abaae1
	ds_store_2addr_stride64_b32 v225, v172, v173 offset0:8 offset1:10 ; d83c0a08 00adace1
	ds_store_2addr_stride64_b32 v225, v174, v175 offset0:12 offset1:14 ; d83c0e0c 00afaee1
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
