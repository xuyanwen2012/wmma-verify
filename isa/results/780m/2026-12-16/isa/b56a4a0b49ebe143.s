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
	s_cbranch_scc0 BB16                                         ; bfa1036d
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
	v_cndmask_b32_e32 v5, v5, v9, vcc_lo                        ; 020a1305
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v10, 1, v5 ; ca600f03 030a0a81
	v_cmp_eq_i32_e32 vcc_lo, 0, v11                             ; 7c841680
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_2) ; bf870142
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	v_dual_mov_b32 v13, 0xffff :: v_dual_add_nc_u32 v12, v5, v11 ; ca2000ff 0d0c1705 0000ffff
	v_add_nc_u32_e32 v11, 1, v11                                ; 4a161681
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1) ; bf8704b3
	v_cmp_gt_u32_e64 s15, s8, v3                                ; d44c000f 00020608
	v_cmp_gt_u32_e64 s19, s9, v12                               ; d44c0013 00021809
	s_and_b32 s19, s19, s15                                     ; 8b130f13
	s_and_b32 vcc_lo, s19, vcc_lo                               ; 8b6a6a13
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b9
	v_cndmask_b32_e32 v17, 0, v13, vcc_lo                       ; 02221a80
	v_cndmask_b32_e32 v15, 0, v12, vcc_lo                       ; 021e1880
	v_dual_cndmask_b32 v14, 0, v3 :: v_dual_add_nc_u32 v5, v11, v5 ; ca600680 0e040b0b
	v_cmp_gt_u32_e32 vcc_lo, s9, v5                             ; 7c980a09
	s_and_b32 s15, vcc_lo, s15                                  ; 8b0f0f6a
	v_cmp_eq_i32_e32 vcc_lo, 0, v11                             ; 7c841680
	s_and_b32 vcc_lo, s15, vcc_lo                               ; 8b6a6a0f
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v3, 0, v3 :: v_dual_cndmask_b32 v18, 0, v13 ; ca520680 03121a80
	v_dual_cndmask_b32 v5, 0, v5 :: v_dual_mov_b32 v16, 0       ; ca500a80 05100080
	s_clause 0x1                                                ; bf850001
	image_load v[6:7], v[14:16], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008060e
	image_load v[4:5], [v3, v5, v16], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080403 00001005
	v_add_nc_u32_e32 v19, 64, v0                                ; 4a2600c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v20, 0x7f, v19                                ; 262826ff 0000007f
	v_and_b32_e32 v21, 31, v20                                  ; 362a289f
	v_lshrrev_b32_e32 v20, 5, v20                               ; 32282885
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v22, s11, v21                              ; 4a2c2a0b
	v_min_u32_e32 v22, s1, v22                                  ; 262c2c01
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v23, v22, s7                                   ; d72d0017 00000f16
	v_add_nc_u32_e32 v27, 1, v23                                ; 4a362e81
	v_mul_lo_u32 v24, v23, s16                                  ; d72c0018 00002117
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_sub_nc_u32_e32 v22, v22, v24                              ; 4c2c3116
	v_subrev_nc_u32_e32 v25, s16, v22                           ; 4e322c10
	v_cmp_le_u32_e32 vcc_lo, s16, v22                           ; 7c962c10
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_dual_cndmask_b32 v22, v22, v25 :: v_dual_lshlrev_b32 v29, 1, v20 ; ca623316 161c2881
	v_cndmask_b32_e32 v23, v23, v27, vcc_lo                     ; 022e3717
	v_subrev_nc_u32_e32 v26, s16, v22                           ; 4e342c10
	v_cmp_eq_i32_e64 s22, 0, v29                                ; d4420016 00023a80
	v_cmp_le_u32_e64 s20, s16, v22                              ; d44b0014 00022c10
	v_add_nc_u32_e32 v28, 1, v23                                ; 4a382e81
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870114
	v_cndmask_b32_e64 v22, v22, v26, s20                        ; d5010016 00523516
	v_cndmask_b32_e64 v23, v23, v28, s20                        ; d5010017 00523917
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_mul_lo_u32 v22, v22, s4                                   ; d72c0016 00000916
	v_mul_lo_u32 v23, v23, s0                                   ; d72c0017 00000117
	v_subrev_nc_u32_e32 v22, s6, v22                            ; 4e2c2c06
	v_subrev_nc_u32_e32 v23, s5, v23                            ; 4e2e2e05
	v_cmp_gt_u32_e32 vcc_lo, s8, v22                            ; 7c982c08
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_add_nc_u32_e32 v30, v23, v29                              ; 4a3c3b17
	v_add_nc_u32_e32 v29, 1, v29                                ; 4a3a3a81
	v_cmp_gt_u32_e64 s21, s9, v30                               ; d44c0015 00023c09
	v_add_nc_u32_e32 v23, v23, v29                              ; 4a2e3b17
	s_and_b32 s21, s21, vcc_lo                                  ; 8b156a15
	v_cmp_gt_u32_e64 s9, s9, v23                                ; d44c0009 00022e09
	s_and_b32 s21, s21, s22                                     ; 8b151615
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d9
	v_cndmask_b32_e64 v15, 0, v30, s21                          ; d501000f 00563c80
	v_cndmask_b32_e64 v14, 0, v22, s21                          ; d501000e 00562c80
	s_and_b32 s9, s9, vcc_lo                                    ; 8b096a09
	v_cmp_eq_i32_e32 vcc_lo, 0, v29                             ; 7c843a80
	s_and_b32 vcc_lo, s9, vcc_lo                                ; 8b6a6a09
	v_dual_cndmask_b32 v23, 0, v23 :: v_dual_cndmask_b32 v22, 0, v22 ; ca522e80 17162c80
	s_clause 0x1                                                ; bf850001
	image_load v[8:9], v[14:16], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008080e
	image_load v[10:11], [v22, v23, v16], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080a16 00001017
	s_movk_i32 s23, 0xff                                        ; b01700ff
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_cndmask_b32_e64 v31, 0, v13, s21                          ; d501001f 00561a80
	v_cndmask_b32_e32 v13, 0, v13, vcc_lo                       ; 021a1a80
	v_min_u32_e32 v19, s23, v19                                 ; 26262617
	v_min_u32_e32 v32, s23, v0                                  ; 26400017
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_and_b32_e32 v40, 3, v19                                   ; 36502683
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_lshrrev_b32_e32 v39, 5, v19                               ; 324e2685
	v_bfe_u32 v19, v19, 2, 3                                    ; d6100013 020d0513
	v_and_b32_e32 v34, 3, v32                                   ; 36444083
	v_lshrrev_b32_e32 v33, 5, v32                               ; 32424085
	v_bfe_u32 v32, v32, 2, 3                                    ; d6100020 020d0520
	s_add_u32 s28, s18, -1                                      ; 801cc112
	v_lshl_add_u32 v39, v39, 2, v40                             ; d6460027 04a10527
	v_lshl_add_u32 v41, v19, 1, s10                             ; d6460029 00290313
	v_lshl_add_u32 v33, v33, 2, v34                             ; d6460021 04890521
	v_lshl_add_u32 v35, v32, 1, s10                             ; d6460023 00290320
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshrrev_b32_e32 v42, 2, v39                               ; 32544e82
	v_and_b32_e32 v44, 3, v39                                   ; 36584e83
	v_min_u32_e32 v43, s28, v41                                 ; 2656521c
	v_add_nc_u32_e32 v41, 1, v41                                ; 4a525281
	v_and_b32_e32 v38, 3, v33                                   ; 364c4283
	v_lshrrev_b32_e32 v36, 2, v33                               ; 32484282
	v_min_u32_e32 v37, s28, v35                                 ; 264a461c
	v_add_nc_u32_e32 v35, 1, v35                                ; 4a464681
	v_mul_lo_u32 v42, v42, s18                                  ; d72c002a 0000252a
	v_min_u32_e32 v41, s28, v41                                 ; 2652521c
	v_mul_lo_u32 v36, v36, s18                                  ; d72c0024 00002524
	v_min_u32_e32 v35, s28, v35                                 ; 2646461c
	v_add_lshl_u32 v43, v42, v43, 2                             ; d647002b 020a572a
	v_add_lshl_u32 v42, v42, v41, 2                             ; d647002a 020a532a
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870244
	v_add_lshl_u32 v37, v36, v37, 2                             ; d6470025 020a4b24
	v_add_lshl_u32 v36, v36, v35, 2                             ; d6470024 020a4724
	v_add_lshl_u32 v43, v43, v44, 3                             ; d647002b 020e592b
	v_add_lshl_u32 v42, v42, v44, 3                             ; d647002a 020e592a
	v_add_lshl_u32 v37, v37, v38, 3                             ; d6470025 020e4d25
	v_add_lshl_u32 v36, v36, v38, 3                             ; d6470024 020e4d24
	s_clause 0x3                                                ; bf850003
	buffer_load_b64 v[24:25], v37, s[24:27], 0 offen            ; e0540000 80461825
	buffer_load_b64 v[26:27], v36, s[24:27], 0 offen            ; e0540000 80461a24
	buffer_load_b64 v[44:45], v43, s[24:27], 0 offen            ; e0540000 80462c2b
	buffer_load_b64 v[46:47], v42, s[24:27], 0 offen            ; e0540000 80462e2a
	v_add_nc_u32_e32 v48, 0x80, v0                              ; 4a6000ff 00000080
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v48, s23, v48                                 ; 26606017
	v_and_b32_e32 v50, 3, v48                                   ; 36646083
	v_lshrrev_b32_e32 v49, 5, v48                               ; 32626085
	v_bfe_u32 v48, v48, 2, 3                                    ; d6100030 020d0530
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v49, v49, 2, v50                             ; d6460031 04c90531
	v_lshl_add_u32 v51, v48, 1, s10                             ; d6460033 00290330
	v_and_b32_e32 v54, 3, v49                                   ; 366c6283
	v_lshrrev_b32_e32 v52, 2, v49                               ; 32686282
	v_min_u32_e32 v53, s28, v51                                 ; 266a661c
	v_add_nc_u32_e32 v51, 1, v51                                ; 4a666681
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870123
	v_mul_lo_u32 v52, v52, s18                                  ; d72c0034 00002534
	v_min_u32_e32 v51, s28, v51                                 ; 2666661c
	v_add_lshl_u32 v53, v52, v53, 2                             ; d6470035 020a6b34
	v_add_lshl_u32 v52, v52, v51, 2                             ; d6470034 020a6734
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v53, v53, v54, 3                             ; d6470035 020e6d35
	v_add_lshl_u32 v52, v52, v54, 3                             ; d6470034 020e6d34
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[40:41], v53, s[24:27], 0 offen            ; e0540000 80462835
	buffer_load_b64 v[42:43], v52, s[24:27], 0 offen            ; e0540000 80462a34
	v_add_nc_u32_e32 v55, 0xc0, v0                              ; 4a6e00ff 000000c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v55, s23, v55                                 ; 266e6e17
	v_lshrrev_b32_e32 v56, 5, v55                               ; 32706e85
	v_and_b32_e32 v57, 3, v55                                   ; 36726e83
	v_bfe_u32 v55, v55, 2, 3                                    ; d6100037 020d0537
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v56, v56, 2, v57                             ; d6460038 04e50538
	v_lshl_add_u32 v58, v55, 1, s10                             ; d646003a 00290337
	v_and_b32_e32 v61, 3, v56                                   ; 367a7083
	v_lshrrev_b32_e32 v59, 2, v56                               ; 32767082
	v_min_u32_e32 v60, s28, v58                                 ; 2678741c
	v_add_nc_u32_e32 v58, 1, v58                                ; 4a747481
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870123
	v_mul_lo_u32 v59, v59, s18                                  ; d72c003b 0000253b
	v_min_u32_e32 v58, s28, v58                                 ; 2674741c
	v_add_lshl_u32 v60, v59, v60, 2                             ; d647003c 020a793b
	v_add_lshl_u32 v59, v59, v58, 2                             ; d647003b 020a753b
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v60, v60, v61, 3                             ; d647003c 020e7b3c
	v_add_lshl_u32 v59, v59, v61, 3                             ; d647003b 020e7b3b
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[60:61], v60, s[24:27], 0 offen            ; e0540000 80463c3c
	buffer_load_b64 v[62:63], v59, s[24:27], 0 offen            ; e0540000 80463e3b
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v21, 5, v21, v20                              ; d60b0015 04522a85
	v_mad_u32_u24 v33, 9, v33, v32                              ; d60b0021 04824289
	v_mad_u32_u24 v56, 9, v56, v55                              ; d60b0038 04de7089
	v_mbcnt_lo_u32_b32 v64, -1, 0                               ; d71f0040 000100c1
	v_mad_u32_u24 v39, 9, v39, v19                              ; d60b0027 044e4e89
	v_lshl_or_b32 v17, v17, 16, v17                             ; d6560011 04452111
	v_lshl_or_b32 v18, v18, 16, v18                             ; d6560012 04492112
	v_lshl_or_b32 v31, v31, 16, v31                             ; d656001f 047d211f
	v_lshl_or_b32 v13, v13, 16, v13                             ; d656000d 0435210d
	v_mad_u32_u24 v49, 9, v49, v48                              ; d60b0031 04c26289
	s_bfe_u32 s29, s13, 0x40015                                 ; 931dff0d 00040015
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_lshlrev_b32_e32 v21, 4, v21                               ; 302a2a84
	v_lshlrev_b32_e32 v33, 4, v33                               ; 30424284
	v_lshlrev_b32_e32 v56, 4, v56                               ; 30707084
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	v_and_b32_e32 v65, 15, v64                                  ; 3682808f
	v_and_b32_e32 v64, -16, v64                                 ; 368080d0
	v_lshlrev_b32_e32 v39, 4, v39                               ; 304e4e84
	s_mul_i32 s30, s29, 0xa00                                   ; 961eff1d 00000a00
	v_lshlrev_b32_e32 v49, 4, v49                               ; 30626284
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_mad_u32_u24 v66, 0x50, v65, s30                           ; d60b0042 007a82ff 00000050
	v_lshlrev_b32_e32 v67, 1, v65                               ; 30868281
	v_lshlrev_b32_e32 v65, 2, v65                               ; 30828282
	v_lshlrev_b32_e32 v70, 4, v64                               ; 308c8084
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s31, s13, 3                                      ; 851f830d
	s_add_u32 s32, s13, 16                                      ; 8020900d
	v_lshl_add_u32 v68, s31, 4, v67                             ; d6460044 050d081f
	s_lshr_b32 s33, s32, 3                                      ; 85218320
	s_lshl_b32 s29, s29, 10                                     ; 841d8a1d
	v_lshl_add_u32 v67, s33, 4, v67                             ; d6460043 050d0821
	s_add_u32 s34, s29, s13                                     ; 80220d1d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s34, s34, 2                                      ; 85228222
	s_add_u32 s35, s29, s32                                     ; 8023201d
	v_lshl_add_u32 v71, s34, 4, v70                             ; d6460047 05190822
	v_add_lshl_u32 v69, s34, v64, 4                             ; d6470045 02128022
	s_lshr_b32 s35, s35, 2                                      ; 85238223
	s_addk_i32 s29, 0x400                                       ; b79d0400
	v_add_lshl_u32 v72, s35, v64, 4                             ; d6470048 02128023
	v_lshl_add_u32 v73, s35, 4, v70                             ; d6460049 05190823
	v_add_nc_u32_e32 v71, v71, v65                              ; 4a8e8347
	s_add_u32 s13, s29, s13                                     ; 800d0d1d
	v_add_nc_u32_e32 v69, v69, v65                              ; 4a8a8345
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v53, v7, v17                                  ; 366a2307
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v55, v5, v18                                  ; 366e2505
	v_and_b32_e32 v52, v6, v17                                  ; 36682306
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	s_add_u32 s29, s29, s32                                     ; 801d201d
	v_and_b32_e32 v54, v4, v18                                  ; 366c2504
	v_add_nc_u32_e32 v72, v72, v65                              ; 4a908348
	v_add_nc_u32_e32 v73, v73, v65                              ; 4a928349
	v_add_lshl_u32 v74, s13, v64, 4                             ; d647004a 0212800d
	v_lshl_add_u32 v75, s13, 4, v70                             ; d646004b 0519080d
	s_lshr_b32 s29, s29, 2                                      ; 851d821d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870249
	v_add_lshl_u32 v64, s29, v64, 4                             ; d6470040 0212801d
	v_lshl_add_u32 v70, s29, 4, v70                             ; d6460046 0519081d
	v_add_nc_u32_e32 v74, v74, v65                              ; 4a94834a
	v_add_nc_u32_e32 v75, v75, v65                              ; 4a96834b
	v_add_nc_u32_e32 v64, v64, v65                              ; 4a808340
	v_add_nc_u32_e32 v70, v70, v65                              ; 4a8c8346
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v5, v9, v31                                   ; 360a3f09
	v_and_b32_e32 v4, v8, v31                                   ; 36083f08
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v7, v11, v13                                  ; 360e1b0b
	v_and_b32_e32 v6, v10, v13                                  ; 360c1b0a
	ds_store_b128 v2, v[52:55]                                  ; db7c0000 00003402
	ds_store_b128 v21, v[4:7]                                   ; db7c0000 00000415
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v33, v[24:27] offset:5120                     ; db7c1400 00001821
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v39, v[44:47] offset:5120                     ; db7c1400 00002c27
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v49, v[40:43] offset:5120                     ; db7c1400 00002831
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v56, v[60:63] offset:5120                     ; db7c1400 00003c38
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v66                                     ; d9d80000 08000042
	ds_load_b64 v[10:11], v66 offset:8                          ; d9d80008 0a000042
	ds_load_b64 v[12:13], v66 offset:16                         ; d9d80010 0c000042
	ds_load_b64 v[14:15], v66 offset:24                         ; d9d80018 0e000042
	ds_load_b64 v[16:17], v66 offset:1280                       ; d9d80500 10000042
	ds_load_b64 v[18:19], v66 offset:1288                       ; d9d80508 12000042
	ds_load_b64 v[20:21], v66 offset:1296                       ; d9d80510 14000042
	ds_load_b64 v[22:23], v66 offset:1304                       ; d9d80518 16000042
	ds_load_u16_d16 v24, v68 offset:5120                        ; da981400 18000044
	ds_load_u16_d16_hi v24, v68 offset:5264                     ; da9c1490 18000044
	ds_load_u16_d16 v25, v68 offset:5408                        ; da981520 19000044
	ds_load_u16_d16_hi v25, v68 offset:5552                     ; da9c15b0 19000044
	ds_load_u16_d16 v26, v68 offset:5696                        ; da981640 1a000044
	ds_load_u16_d16_hi v26, v68 offset:5840                     ; da9c16d0 1a000044
	ds_load_u16_d16 v27, v68 offset:5984                        ; da981760 1b000044
	ds_load_u16_d16_hi v27, v68 offset:6128                     ; da9c17f0 1b000044
	ds_load_u16_d16 v28, v68 offset:6272                        ; da981880 1c000044
	ds_load_u16_d16_hi v28, v68 offset:6416                     ; da9c1910 1c000044
	ds_load_u16_d16 v29, v68 offset:6560                        ; da9819a0 1d000044
	ds_load_u16_d16_hi v29, v68 offset:6704                     ; da9c1a30 1d000044
	ds_load_u16_d16 v30, v68 offset:6848                        ; da981ac0 1e000044
	ds_load_u16_d16_hi v30, v68 offset:6992                     ; da9c1b50 1e000044
	ds_load_u16_d16 v31, v68 offset:7136                        ; da981be0 1f000044
	ds_load_u16_d16_hi v31, v68 offset:7280                     ; da9c1c70 1f000044
	ds_load_u16_d16 v32, v67 offset:5120                        ; da981400 20000043
	ds_load_u16_d16_hi v32, v67 offset:5264                     ; da9c1490 20000043
	ds_load_u16_d16 v33, v67 offset:5408                        ; da981520 21000043
	ds_load_u16_d16_hi v33, v67 offset:5552                     ; da9c15b0 21000043
	ds_load_u16_d16 v34, v67 offset:5696                        ; da981640 22000043
	ds_load_u16_d16_hi v34, v67 offset:5840                     ; da9c16d0 22000043
	ds_load_u16_d16 v35, v67 offset:5984                        ; da981760 23000043
	ds_load_u16_d16_hi v35, v67 offset:6128                     ; da9c17f0 23000043
	ds_load_u16_d16 v36, v67 offset:6272                        ; da981880 24000043
	ds_load_u16_d16_hi v36, v67 offset:6416                     ; da9c1910 24000043
	ds_load_u16_d16 v37, v67 offset:6560                        ; da9819a0 25000043
	ds_load_u16_d16_hi v37, v67 offset:6704                     ; da9c1a30 25000043
	ds_load_u16_d16 v38, v67 offset:6848                        ; da981ac0 26000043
	ds_load_u16_d16_hi v38, v67 offset:6992                     ; da9c1b50 26000043
	ds_load_u16_d16 v39, v67 offset:7136                        ; da981be0 27000043
	ds_load_u16_d16_hi v39, v67 offset:7280                     ; da9c1c70 27000043
	ds_load_b64 v[40:41], v66 offset:32                         ; d9d80020 28000042
	ds_load_b64 v[42:43], v66 offset:40                         ; d9d80028 2a000042
	ds_load_b64 v[44:45], v66 offset:48                         ; d9d80030 2c000042
	ds_load_b64 v[46:47], v66 offset:56                         ; d9d80038 2e000042
	ds_load_b64 v[48:49], v66 offset:1312                       ; d9d80520 30000042
	ds_load_b64 v[50:51], v66 offset:1320                       ; d9d80528 32000042
	ds_load_b64 v[52:53], v66 offset:1328                       ; d9d80530 34000042
	ds_load_b64 v[54:55], v66 offset:1336                       ; d9d80538 36000042
	ds_load_u16_d16 v56, v68 offset:7424                        ; da981d00 38000044
	ds_load_u16_d16_hi v56, v68 offset:7568                     ; da9c1d90 38000044
	ds_load_u16_d16 v57, v68 offset:7712                        ; da981e20 39000044
	ds_load_u16_d16_hi v57, v68 offset:7856                     ; da9c1eb0 39000044
	ds_load_u16_d16 v58, v68 offset:8000                        ; da981f40 3a000044
	ds_load_u16_d16_hi v58, v68 offset:8144                     ; da9c1fd0 3a000044
	ds_load_u16_d16 v59, v68 offset:8288                        ; da982060 3b000044
	ds_load_u16_d16_hi v59, v68 offset:8432                     ; da9c20f0 3b000044
	ds_load_u16_d16 v60, v68 offset:8576                        ; da982180 3c000044
	ds_load_u16_d16_hi v60, v68 offset:8720                     ; da9c2210 3c000044
	ds_load_u16_d16 v61, v68 offset:8864                        ; da9822a0 3d000044
	ds_load_u16_d16_hi v61, v68 offset:9008                     ; da9c2330 3d000044
	ds_load_u16_d16 v62, v68 offset:9152                        ; da9823c0 3e000044
	ds_load_u16_d16_hi v62, v68 offset:9296                     ; da9c2450 3e000044
	ds_load_u16_d16 v63, v68 offset:9440                        ; da9824e0 3f000044
	ds_load_u16_d16_hi v63, v68 offset:9584                     ; da9c2570 3f000044
	ds_load_u16_d16 v80, v67 offset:7424                        ; da981d00 50000043
	ds_load_u16_d16_hi v80, v67 offset:7568                     ; da9c1d90 50000043
	ds_load_u16_d16 v81, v67 offset:7712                        ; da981e20 51000043
	ds_load_u16_d16_hi v81, v67 offset:7856                     ; da9c1eb0 51000043
	ds_load_u16_d16 v82, v67 offset:8000                        ; da981f40 52000043
	ds_load_u16_d16_hi v82, v67 offset:8144                     ; da9c1fd0 52000043
	ds_load_u16_d16 v83, v67 offset:8288                        ; da982060 53000043
	ds_load_u16_d16_hi v83, v67 offset:8432                     ; da9c20f0 53000043
	ds_load_u16_d16 v84, v67 offset:8576                        ; da982180 54000043
	ds_load_u16_d16_hi v84, v67 offset:8720                     ; da9c2210 54000043
	ds_load_u16_d16 v85, v67 offset:8864                        ; da9822a0 55000043
	ds_load_u16_d16_hi v85, v67 offset:9008                     ; da9c2330 55000043
	ds_load_u16_d16 v86, v67 offset:9152                        ; da9823c0 56000043
	ds_load_u16_d16_hi v86, v67 offset:9296                     ; da9c2450 56000043
	ds_load_u16_d16 v87, v67 offset:9440                        ; da9824e0 57000043
	ds_load_u16_d16_hi v87, v67 offset:9584                     ; da9c2570 57000043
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
	ds_store_2addr_stride64_b32 v69, v88, v89 offset1:2         ; d83c0200 00595845
	ds_store_2addr_stride64_b32 v71, v90, v91 offset0:4 offset1:6 ; d83c0604 005b5a47
	ds_store_2addr_stride64_b32 v71, v92, v93 offset0:8 offset1:10 ; d83c0a08 005d5c47
	ds_store_2addr_stride64_b32 v71, v94, v95 offset0:12 offset1:14 ; d83c0e0c 005f5e47
	ds_store_2addr_stride64_b32 v72, v24, v25 offset1:2         ; d83c0200 00191848
	ds_store_2addr_stride64_b32 v73, v26, v27 offset0:4 offset1:6 ; d83c0604 001b1a49
	ds_store_2addr_stride64_b32 v73, v28, v29 offset0:8 offset1:10 ; d83c0a08 001d1c49
	ds_store_2addr_stride64_b32 v73, v30, v31 offset0:12 offset1:14 ; d83c0e0c 001f1e49
	ds_store_2addr_stride64_b32 v74, v96, v97 offset1:2         ; d83c0200 0061604a
	ds_store_2addr_stride64_b32 v75, v98, v99 offset0:4 offset1:6 ; d83c0604 0063624b
	ds_store_2addr_stride64_b32 v75, v100, v101 offset0:8 offset1:10 ; d83c0a08 0065644b
	ds_store_2addr_stride64_b32 v75, v102, v103 offset0:12 offset1:14 ; d83c0e0c 0067664b
	ds_store_2addr_stride64_b32 v64, v8, v9 offset1:2           ; d83c0200 00090840
	ds_store_2addr_stride64_b32 v70, v10, v11 offset0:4 offset1:6 ; d83c0604 000b0a46
	ds_store_2addr_stride64_b32 v70, v12, v13 offset0:8 offset1:10 ; d83c0a08 000d0c46
	ds_store_2addr_stride64_b32 v70, v14, v15 offset0:12 offset1:14 ; d83c0e0c 000f0e46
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
