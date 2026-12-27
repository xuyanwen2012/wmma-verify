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
	s_cbranch_scc0 BB16                                         ; bfa1034a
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
	image_load v[10:11], [v25, v26, v28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080a19 00001c1a
	s_movk_i32 s21, 0xff                                        ; b01500ff
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_min_u32_e32 v15, s21, v15                                 ; 261e1e15
	v_min_u32_e32 v29, s21, v0                                  ; 263a0015
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_and_b32_e32 v37, 3, v15                                   ; 364a1e83
	v_lshrrev_b32_e32 v36, 5, v15                               ; 32481e85
	v_bfe_u32 v15, v15, 2, 3                                    ; d610000f 020d050f
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_lshrrev_b32_e32 v30, 5, v29                               ; 323c3a85
	v_and_b32_e32 v31, 3, v29                                   ; 363e3a83
	v_bfe_u32 v29, v29, 2, 3                                    ; d610001d 020d051d
	s_add_u32 s22, s18, -1                                      ; 8016c112
	v_lshl_add_u32 v36, v36, 2, v37                             ; d6460024 04950524
	v_lshl_add_u32 v38, v15, 1, s10                             ; d6460026 0029030f
	v_lshl_add_u32 v30, v30, 2, v31                             ; d646001e 047d051e
	v_lshl_add_u32 v32, v29, 1, s10                             ; d6460020 0029031d
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshrrev_b32_e32 v39, 2, v36                               ; 324e4882
	v_and_b32_e32 v41, 3, v36                                   ; 36524883
	v_min_u32_e32 v40, s22, v38                                 ; 26504c16
	v_add_nc_u32_e32 v38, 1, v38                                ; 4a4c4c81
	v_and_b32_e32 v35, 3, v30                                   ; 36463c83
	v_lshrrev_b32_e32 v33, 2, v30                               ; 32423c82
	v_min_u32_e32 v34, s22, v32                                 ; 26444016
	v_add_nc_u32_e32 v32, 1, v32                                ; 4a404081
	v_mul_lo_u32 v39, v39, s18                                  ; d72c0027 00002527
	v_min_u32_e32 v38, s22, v38                                 ; 264c4c16
	v_mul_lo_u32 v33, v33, s18                                  ; d72c0021 00002521
	v_min_u32_e32 v32, s22, v32                                 ; 26404016
	v_add_lshl_u32 v40, v39, v40, 2                             ; d6470028 020a5127
	v_add_lshl_u32 v39, v39, v38, 2                             ; d6470027 020a4d27
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870244
	v_add_lshl_u32 v34, v33, v34, 2                             ; d6470022 020a4521
	v_add_lshl_u32 v33, v33, v32, 2                             ; d6470021 020a4121
	v_add_lshl_u32 v40, v40, v41, 3                             ; d6470028 020e5328
	v_add_lshl_u32 v39, v39, v41, 3                             ; d6470027 020e5327
	v_add_lshl_u32 v34, v34, v35, 3                             ; d6470022 020e4722
	v_add_lshl_u32 v33, v33, v35, 3                             ; d6470021 020e4721
	s_clause 0x3                                                ; bf850003
	buffer_load_b64 v[20:21], v34, s[24:27], 0 offen            ; e0540000 80461422
	buffer_load_b64 v[22:23], v33, s[24:27], 0 offen            ; e0540000 80461621
	buffer_load_b64 v[24:25], v40, s[24:27], 0 offen            ; e0540000 80461828
	buffer_load_b64 v[26:27], v39, s[24:27], 0 offen            ; e0540000 80461a27
	v_add_nc_u32_e32 v42, 0x80, v0                              ; 4a5400ff 00000080
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v42, s21, v42                                 ; 26545415
	v_lshrrev_b32_e32 v43, 5, v42                               ; 32565485
	v_and_b32_e32 v44, 3, v42                                   ; 36585483
	v_bfe_u32 v42, v42, 2, 3                                    ; d610002a 020d052a
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v43, v43, 2, v44                             ; d646002b 04b1052b
	v_lshl_add_u32 v45, v42, 1, s10                             ; d646002d 0029032a
	v_lshrrev_b32_e32 v46, 2, v43                               ; 325c5682
	v_and_b32_e32 v48, 3, v43                                   ; 36605683
	v_min_u32_e32 v47, s22, v45                                 ; 265e5a16
	v_add_nc_u32_e32 v45, 1, v45                                ; 4a5a5a81
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870124
	v_mul_lo_u32 v46, v46, s18                                  ; d72c002e 0000252e
	v_min_u32_e32 v45, s22, v45                                 ; 265a5a16
	v_add_lshl_u32 v47, v46, v47, 2                             ; d647002f 020a5f2e
	v_add_lshl_u32 v46, v46, v45, 2                             ; d647002e 020a5b2e
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b2
	v_add_lshl_u32 v47, v47, v48, 3                             ; d647002f 020e612f
	v_add_lshl_u32 v46, v46, v48, 3                             ; d647002e 020e612e
	v_add_nc_u32_e32 v49, 0xc0, v0                              ; 4a6200ff 000000c0
	v_min_u32_e32 v49, s21, v49                                 ; 26626215
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_and_b32_e32 v51, 3, v49                                   ; 36666283
	v_lshrrev_b32_e32 v50, 5, v49                               ; 32646285
	v_bfe_u32 v49, v49, 2, 3                                    ; d6100031 020d0531
	v_lshl_add_u32 v50, v50, 2, v51                             ; d6460032 04cd0532
	v_lshl_add_u32 v52, v49, 1, s10                             ; d6460034 00290331
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870242
	v_lshrrev_b32_e32 v53, 2, v50                               ; 326a6482
	v_and_b32_e32 v55, 3, v50                                   ; 366e6483
	v_min_u32_e32 v54, s22, v52                                 ; 266c6816
	v_add_nc_u32_e32 v52, 1, v52                                ; 4a686881
	v_mul_lo_u32 v53, v53, s18                                  ; d72c0035 00002535
	v_min_u32_e32 v52, s22, v52                                 ; 26686816
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_add_lshl_u32 v54, v53, v54, 2                             ; d6470036 020a6d35
	v_add_lshl_u32 v53, v53, v52, 2                             ; d6470035 020a6935
	v_add_lshl_u32 v54, v54, v55, 3                             ; d6470036 020e6f36
	v_add_lshl_u32 v53, v53, v55, 3                             ; d6470035 020e6f35
	s_clause 0x3                                                ; bf850003
	buffer_load_b64 v[32:33], v47, s[24:27], 0 offen            ; e0540000 8046202f
	buffer_load_b64 v[34:35], v46, s[24:27], 0 offen            ; e0540000 8046222e
	buffer_load_b64 v[44:45], v54, s[24:27], 0 offen            ; e0540000 80462c36
	buffer_load_b64 v[46:47], v53, s[24:27], 0 offen            ; e0540000 80462e35
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v17, 5, v17, v16                              ; d60b0011 04422285
	v_mad_u32_u24 v30, 9, v30, v29                              ; d60b001e 04763c89
	v_mad_u32_u24 v43, 9, v43, v42                              ; d60b002b 04aa5689
	v_mad_u32_u24 v36, 9, v36, v15                              ; d60b0024 043e4889
	v_mbcnt_lo_u32_b32 v56, -1, 0                               ; d71f0038 000100c1
	v_mad_u32_u24 v50, 9, v50, v49                              ; d60b0032 04c66489
	s_bfe_u32 s23, s13, 0x40015                                 ; 9317ff0d 00040015
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_lshlrev_b32_e32 v17, 4, v17                               ; 30222284
	v_lshlrev_b32_e32 v30, 4, v30                               ; 303c3c84
	v_lshlrev_b32_e32 v43, 4, v43                               ; 30565684
	v_lshlrev_b32_e32 v36, 4, v36                               ; 30484884
	s_mul_i32 s24, s23, 0xa00                                   ; 9618ff17 00000a00
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_and_b32_e32 v57, 15, v56                                  ; 3672708f
	v_and_b32_e32 v56, -16, v56                                 ; 367070d0
	v_lshlrev_b32_e32 v50, 4, v50                               ; 30646484
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_mad_u32_u24 v58, 0x50, v57, s24                           ; d60b003a 006272ff 00000050
	s_lshr_b32 s25, s13, 3                                      ; 8519830d
	v_lshlrev_b32_e32 v59, 1, v57                               ; 30767281
	v_lshlrev_b32_e32 v57, 2, v57                               ; 30727282
	s_add_u32 s26, s13, 16                                      ; 801a900d
	v_lshlrev_b32_e32 v62, 4, v56                               ; 307c7084
	s_lshr_b32 s27, s26, 3                                      ; 851b831a
	s_lshl_b32 s23, s23, 10                                     ; 84178a17
	v_lshl_add_u32 v60, s25, 4, v59                             ; d646003c 04ed0819
	v_lshl_add_u32 v59, s27, 4, v59                             ; d646003b 04ed081b
	s_add_u32 s28, s23, s13                                     ; 801c0d17
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s28, s28, 2                                      ; 851c821c
	s_add_u32 s29, s23, s26                                     ; 801d1a17
	v_add_lshl_u32 v61, s28, v56, 4                             ; d647003d 0212701c
	v_lshl_add_u32 v63, s28, 4, v62                             ; d646003f 04f9081c
	s_lshr_b32 s29, s29, 2                                      ; 851d821d
	s_addk_i32 s23, 0x400                                       ; b7970400
	v_add_lshl_u32 v64, s29, v56, 4                             ; d6470040 0212701d
	v_lshl_add_u32 v65, s29, 4, v62                             ; d6460041 04f9081d
	v_add_nc_u32_e32 v61, v61, v57                              ; 4a7a733d
	s_add_u32 s13, s23, s13                                     ; 800d0d17
	v_add_nc_u32_e32 v63, v63, v57                              ; 4a7e733f
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_dual_cndmask_b32 v12, 0, v4 :: v_dual_cndmask_b32 v13, 0, v5 ; ca520880 0c0c0a80
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_dual_cndmask_b32 v14, 0, v6 :: v_dual_cndmask_b32 v15, 0, v7 ; ca520c80 0e0e0e80
	v_add_nc_u32_e32 v64, v64, v57                              ; 4a807340
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	s_add_u32 s23, s23, s26                                     ; 80171a17
	v_add_nc_u32_e32 v65, v65, v57                              ; 4a827341
	v_add_lshl_u32 v66, s13, v56, 4                             ; d6470042 0212700d
	v_lshl_add_u32 v67, s13, 4, v62                             ; d6460043 04f9080d
	s_lshr_b32 s23, s23, 2                                      ; 85178217
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870249
	v_add_lshl_u32 v56, s23, v56, 4                             ; d6470038 02127017
	v_lshl_add_u32 v62, s23, 4, v62                             ; d646003e 04f90817
	v_add_nc_u32_e32 v66, v66, v57                              ; 4a847342
	v_add_nc_u32_e32 v67, v67, v57                              ; 4a867343
	v_add_nc_u32_e32 v56, v56, v57                              ; 4a707338
	v_add_nc_u32_e32 v62, v62, v57                              ; 4a7c733e
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_cndmask_b32_e64 v4, 0, v8, s9                             ; d5010004 00261080
	v_cndmask_b32_e64 v5, 0, v9, s9                             ; d5010005 00261280
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_cndmask_b32_e64 v6, 0, v10, s9                            ; d5010006 00261480
	v_cndmask_b32_e64 v7, 0, v11, s9                            ; d5010007 00261680
	ds_store_b128 v2, v[12:15]                                  ; db7c0000 00000c02
	ds_store_b128 v17, v[4:7]                                   ; db7c0000 00000411
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v30, v[20:23] offset:5120                     ; db7c1400 0000141e
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v36, v[24:27] offset:5120                     ; db7c1400 00001824
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v43, v[32:35] offset:5120                     ; db7c1400 0000202b
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v50, v[44:47] offset:5120                     ; db7c1400 00002c32
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v58                                     ; d9d80000 0800003a
	ds_load_b64 v[10:11], v58 offset:8                          ; d9d80008 0a00003a
	ds_load_b64 v[12:13], v58 offset:16                         ; d9d80010 0c00003a
	ds_load_b64 v[14:15], v58 offset:24                         ; d9d80018 0e00003a
	ds_load_b64 v[16:17], v58 offset:1280                       ; d9d80500 1000003a
	ds_load_b64 v[18:19], v58 offset:1288                       ; d9d80508 1200003a
	ds_load_b64 v[20:21], v58 offset:1296                       ; d9d80510 1400003a
	ds_load_b64 v[22:23], v58 offset:1304                       ; d9d80518 1600003a
	ds_load_u16_d16 v24, v60 offset:5120                        ; da981400 1800003c
	ds_load_u16_d16_hi v24, v60 offset:5264                     ; da9c1490 1800003c
	ds_load_u16_d16 v25, v60 offset:5408                        ; da981520 1900003c
	ds_load_u16_d16_hi v25, v60 offset:5552                     ; da9c15b0 1900003c
	ds_load_u16_d16 v26, v60 offset:5696                        ; da981640 1a00003c
	ds_load_u16_d16_hi v26, v60 offset:5840                     ; da9c16d0 1a00003c
	ds_load_u16_d16 v27, v60 offset:5984                        ; da981760 1b00003c
	ds_load_u16_d16_hi v27, v60 offset:6128                     ; da9c17f0 1b00003c
	ds_load_u16_d16 v28, v60 offset:6272                        ; da981880 1c00003c
	ds_load_u16_d16_hi v28, v60 offset:6416                     ; da9c1910 1c00003c
	ds_load_u16_d16 v29, v60 offset:6560                        ; da9819a0 1d00003c
	ds_load_u16_d16_hi v29, v60 offset:6704                     ; da9c1a30 1d00003c
	ds_load_u16_d16 v30, v60 offset:6848                        ; da981ac0 1e00003c
	ds_load_u16_d16_hi v30, v60 offset:6992                     ; da9c1b50 1e00003c
	ds_load_u16_d16 v31, v60 offset:7136                        ; da981be0 1f00003c
	ds_load_u16_d16_hi v31, v60 offset:7280                     ; da9c1c70 1f00003c
	ds_load_u16_d16 v32, v59 offset:5120                        ; da981400 2000003b
	ds_load_u16_d16_hi v32, v59 offset:5264                     ; da9c1490 2000003b
	ds_load_u16_d16 v33, v59 offset:5408                        ; da981520 2100003b
	ds_load_u16_d16_hi v33, v59 offset:5552                     ; da9c15b0 2100003b
	ds_load_u16_d16 v34, v59 offset:5696                        ; da981640 2200003b
	ds_load_u16_d16_hi v34, v59 offset:5840                     ; da9c16d0 2200003b
	ds_load_u16_d16 v35, v59 offset:5984                        ; da981760 2300003b
	ds_load_u16_d16_hi v35, v59 offset:6128                     ; da9c17f0 2300003b
	ds_load_u16_d16 v36, v59 offset:6272                        ; da981880 2400003b
	ds_load_u16_d16_hi v36, v59 offset:6416                     ; da9c1910 2400003b
	ds_load_u16_d16 v37, v59 offset:6560                        ; da9819a0 2500003b
	ds_load_u16_d16_hi v37, v59 offset:6704                     ; da9c1a30 2500003b
	ds_load_u16_d16 v38, v59 offset:6848                        ; da981ac0 2600003b
	ds_load_u16_d16_hi v38, v59 offset:6992                     ; da9c1b50 2600003b
	ds_load_u16_d16 v39, v59 offset:7136                        ; da981be0 2700003b
	ds_load_u16_d16_hi v39, v59 offset:7280                     ; da9c1c70 2700003b
	ds_load_b64 v[40:41], v58 offset:32                         ; d9d80020 2800003a
	ds_load_b64 v[42:43], v58 offset:40                         ; d9d80028 2a00003a
	ds_load_b64 v[44:45], v58 offset:48                         ; d9d80030 2c00003a
	ds_load_b64 v[46:47], v58 offset:56                         ; d9d80038 2e00003a
	ds_load_b64 v[48:49], v58 offset:1312                       ; d9d80520 3000003a
	ds_load_b64 v[50:51], v58 offset:1320                       ; d9d80528 3200003a
	ds_load_b64 v[52:53], v58 offset:1328                       ; d9d80530 3400003a
	ds_load_b64 v[54:55], v58 offset:1336                       ; d9d80538 3600003a
	ds_load_u16_d16 v72, v60 offset:7424                        ; da981d00 4800003c
	ds_load_u16_d16_hi v72, v60 offset:7568                     ; da9c1d90 4800003c
	ds_load_u16_d16 v73, v60 offset:7712                        ; da981e20 4900003c
	ds_load_u16_d16_hi v73, v60 offset:7856                     ; da9c1eb0 4900003c
	ds_load_u16_d16 v74, v60 offset:8000                        ; da981f40 4a00003c
	ds_load_u16_d16_hi v74, v60 offset:8144                     ; da9c1fd0 4a00003c
	ds_load_u16_d16 v75, v60 offset:8288                        ; da982060 4b00003c
	ds_load_u16_d16_hi v75, v60 offset:8432                     ; da9c20f0 4b00003c
	ds_load_u16_d16 v76, v60 offset:8576                        ; da982180 4c00003c
	ds_load_u16_d16_hi v76, v60 offset:8720                     ; da9c2210 4c00003c
	ds_load_u16_d16 v77, v60 offset:8864                        ; da9822a0 4d00003c
	ds_load_u16_d16_hi v77, v60 offset:9008                     ; da9c2330 4d00003c
	ds_load_u16_d16 v78, v60 offset:9152                        ; da9823c0 4e00003c
	ds_load_u16_d16_hi v78, v60 offset:9296                     ; da9c2450 4e00003c
	ds_load_u16_d16 v79, v60 offset:9440                        ; da9824e0 4f00003c
	ds_load_u16_d16_hi v79, v60 offset:9584                     ; da9c2570 4f00003c
	ds_load_u16_d16 v80, v59 offset:7424                        ; da981d00 5000003b
	ds_load_u16_d16_hi v80, v59 offset:7568                     ; da9c1d90 5000003b
	ds_load_u16_d16 v81, v59 offset:7712                        ; da981e20 5100003b
	ds_load_u16_d16_hi v81, v59 offset:7856                     ; da9c1eb0 5100003b
	ds_load_u16_d16 v82, v59 offset:8000                        ; da981f40 5200003b
	ds_load_u16_d16_hi v82, v59 offset:8144                     ; da9c1fd0 5200003b
	ds_load_u16_d16 v83, v59 offset:8288                        ; da982060 5300003b
	ds_load_u16_d16_hi v83, v59 offset:8432                     ; da9c20f0 5300003b
	ds_load_u16_d16 v84, v59 offset:8576                        ; da982180 5400003b
	ds_load_u16_d16_hi v84, v59 offset:8720                     ; da9c2210 5400003b
	ds_load_u16_d16 v85, v59 offset:8864                        ; da9822a0 5500003b
	ds_load_u16_d16_hi v85, v59 offset:9008                     ; da9c2330 5500003b
	ds_load_u16_d16 v86, v59 offset:9152                        ; da9823c0 5600003b
	ds_load_u16_d16_hi v86, v59 offset:9296                     ; da9c2450 5600003b
	ds_load_u16_d16 v87, v59 offset:9440                        ; da9824e0 5700003b
	ds_load_u16_d16_hi v87, v59 offset:9584                     ; da9c2570 5700003b
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[88:95], v[8:15], v[24:31], 0      ; cc404058 1a023108
	v_wmma_f32_16x16x16_f16 v[96:103], v[16:23], v[24:31], 0    ; cc404060 1a023110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_wmma_f32_16x16x16_f16 v[24:31], v[8:15], v[32:39], 0      ; cc404018 1a024108
	v_wmma_f32_16x16x16_f16 v[8:15], v[16:23], v[32:39], 0      ; cc404008 1a024110
	v_wmma_f32_16x16x16_f16 v[88:95], v[40:47], v[72:79], v[88:95] ; cc404058 1d629128
	v_wmma_f32_16x16x16_f16 v[96:103], v[48:55], v[72:79], v[96:103] ; cc404060 1d829130
	v_wmma_f32_16x16x16_f16 v[24:31], v[40:47], v[80:87], v[24:31] ; cc404018 1c62a128
	v_wmma_f32_16x16x16_f16 v[8:15], v[48:55], v[80:87], v[8:15] ; cc404008 1c22a130
	ds_store_2addr_stride64_b32 v61, v88, v89 offset1:2         ; d83c0200 0059583d
	ds_store_2addr_stride64_b32 v63, v90, v91 offset0:4 offset1:6 ; d83c0604 005b5a3f
	ds_store_2addr_stride64_b32 v63, v92, v93 offset0:8 offset1:10 ; d83c0a08 005d5c3f
	ds_store_2addr_stride64_b32 v63, v94, v95 offset0:12 offset1:14 ; d83c0e0c 005f5e3f
	ds_store_2addr_stride64_b32 v64, v24, v25 offset1:2         ; d83c0200 00191840
	ds_store_2addr_stride64_b32 v65, v26, v27 offset0:4 offset1:6 ; d83c0604 001b1a41
	ds_store_2addr_stride64_b32 v65, v28, v29 offset0:8 offset1:10 ; d83c0a08 001d1c41
	ds_store_2addr_stride64_b32 v65, v30, v31 offset0:12 offset1:14 ; d83c0e0c 001f1e41
	ds_store_2addr_stride64_b32 v66, v96, v97 offset1:2         ; d83c0200 00616042
	ds_store_2addr_stride64_b32 v67, v98, v99 offset0:4 offset1:6 ; d83c0604 00636243
	ds_store_2addr_stride64_b32 v67, v100, v101 offset0:8 offset1:10 ; d83c0a08 00656443
	ds_store_2addr_stride64_b32 v67, v102, v103 offset0:12 offset1:14 ; d83c0e0c 00676643
	ds_store_2addr_stride64_b32 v56, v8, v9 offset1:2           ; d83c0200 00090838
	ds_store_2addr_stride64_b32 v62, v10, v11 offset0:4 offset1:6 ; d83c0604 000b0a3e
	ds_store_2addr_stride64_b32 v62, v12, v13 offset0:8 offset1:10 ; d83c0a08 000d0c3e
	ds_store_2addr_stride64_b32 v62, v14, v15 offset0:12 offset1:14 ; d83c0e0c 000f0e3e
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
