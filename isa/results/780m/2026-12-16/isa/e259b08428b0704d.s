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
	s_cbranch_scc0 BB16                                         ; bfa10376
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
	v_and_b32_e32 v11, 0x7fffffff, v1                           ; 361602ff 7fffffff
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
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v10, 1, v5 ; ca600f03 030a0a81
	v_cmp_eq_i32_e32 vcc_lo, 0, v11                             ; 7c841680
	v_lshl_add_u32 v18, v1, 1, 1                                ; d6460012 02050301
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_lshrrev_b32_e32 v18, 1, v18                               ; 32242481
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870113
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	v_dual_mov_b32 v13, 0xffff :: v_dual_add_nc_u32 v12, v5, v11 ; ca2000ff 0d0c1705 0000ffff
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e64 s15, s8, v3                                ; d44c000f 00020608
	v_cmp_gt_u32_e64 s19, s9, v12                               ; d44c0013 00021809
	s_and_b32 s19, s19, s15                                     ; 8b130f13
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 vcc_lo, s19, vcc_lo                               ; 8b6a6a13
	v_cndmask_b32_e32 v17, 0, v13, vcc_lo                       ; 02221a80
	v_cndmask_b32_e32 v15, 0, v12, vcc_lo                       ; 021e1880
	v_dual_cndmask_b32 v14, 0, v3 :: v_dual_add_nc_u32 v5, v5, v18 ; ca600680 0e042505
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s9, v5                             ; 7c980a09
	s_and_b32 s15, vcc_lo, s15                                  ; 8b0f0f6a
	v_cmp_eq_i32_e32 vcc_lo, 0, v18                             ; 7c842480
	s_and_b32 vcc_lo, s15, vcc_lo                               ; 8b6a6a0f
	v_dual_cndmask_b32 v21, 0, v5 :: v_dual_cndmask_b32 v20, 0, v3 ; ca520a80 15140680
	v_dual_cndmask_b32 v19, 0, v13 :: v_dual_mov_b32 v16, 0     ; ca501a80 13100080
	v_cndmask_b32_e64 v22, 0, 1, vcc_lo                         ; d5010016 01a90280
	s_clause 0x1                                                ; bf850001
	image_load v[4:5], v[14:16], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008040e
	image_load v[6:7], v[20:22], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080614
	v_add_nc_u32_e32 v23, 64, v0                                ; 4a2e00c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v24, 0x7f, v23                                ; 26302eff 0000007f
	v_and_b32_e32 v25, 31, v24                                  ; 3632309f
	v_lshrrev_b32_e32 v24, 5, v24                               ; 32303085
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_add_nc_u32_e32 v26, s11, v25                              ; 4a34320b
	v_lshl_add_u32 v36, v24, 1, 1                               ; d6460024 02050318
	v_min_u32_e32 v26, s1, v26                                  ; 26343401
	v_lshrrev_b32_e32 v36, 1, v36                               ; 32484881
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_hi_u32 v27, v26, s7                                   ; d72d001b 00000f1a
	v_add_nc_u32_e32 v31, 1, v27                                ; 4a3e3681
	v_mul_lo_u32 v28, v27, s16                                  ; d72c001c 0000211b
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_sub_nc_u32_e32 v26, v26, v28                              ; 4c34391a
	v_cmp_le_u32_e32 vcc_lo, s16, v26                           ; 7c963410
	v_subrev_nc_u32_e32 v29, s16, v26                           ; 4e3a3410
	v_cndmask_b32_e32 v27, v27, v31, vcc_lo                     ; 02363f1b
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_dual_cndmask_b32 v26, v26, v29 :: v_dual_and_b32 v33, 0x7fffffff, v24 ; ca643b1a 1a2030ff 7fffffff
	v_add_nc_u32_e32 v32, 1, v27                                ; 4a403681
	v_subrev_nc_u32_e32 v30, s16, v26                           ; 4e3c3410
	v_cmp_le_u32_e64 s20, s16, v26                              ; d44b0014 00023410
	v_cmp_eq_i32_e64 s22, 0, v33                                ; d4420016 00024280
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870123
	v_cndmask_b32_e64 v26, v26, v30, s20                        ; d501001a 00523d1a
	v_cndmask_b32_e64 v27, v27, v32, s20                        ; d501001b 0052411b
	v_mul_lo_u32 v26, v26, s4                                   ; d72c001a 0000091a
	v_mul_lo_u32 v27, v27, s0                                   ; d72c001b 0000011b
	v_subrev_nc_u32_e32 v26, s6, v26                            ; 4e343406
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_subrev_nc_u32_e32 v27, s5, v27                            ; 4e363605
	v_cmp_gt_u32_e32 vcc_lo, s8, v26                            ; 7c983408
	v_add_nc_u32_e32 v34, v27, v33                              ; 4a44431b
	v_add_nc_u32_e32 v27, v27, v36                              ; 4a36491b
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1) ; bf8704b2
	v_cmp_gt_u32_e64 s21, s9, v34                               ; d44c0015 00024409
	v_cmp_gt_u32_e64 s9, s9, v27                                ; d44c0009 00023609
	s_and_b32 s21, s21, vcc_lo                                  ; 8b156a15
	s_and_b32 s21, s21, s22                                     ; 8b151615
	s_and_b32 s9, s9, vcc_lo                                    ; 8b096a09
	v_cmp_eq_i32_e32 vcc_lo, 0, v36                             ; 7c844880
	v_cndmask_b32_e64 v14, 0, v26, s21                          ; d501000e 00563480
	v_cndmask_b32_e64 v15, 0, v34, s21                          ; d501000f 00564480
	s_and_b32 vcc_lo, s9, vcc_lo                                ; 8b6a6a09
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v39, 0, 1, vcc_lo                         ; d5010027 01a90280
	v_dual_cndmask_b32 v37, 0, v26 :: v_dual_cndmask_b32 v38, 0, v27 ; ca523480 25263680
	s_clause 0x1                                                ; bf850001
	image_load v[8:9], v[14:16], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008080e
	image_load v[10:11], v[37:39], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080a25
	s_movk_i32 s23, 0xff                                        ; b01700ff
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_cndmask_b32_e64 v35, 0, v13, s21                          ; d5010023 00561a80
	v_cndmask_b32_e32 v13, 0, v13, vcc_lo                       ; 021a1a80
	v_min_u32_e32 v40, s23, v0                                  ; 26500017
	v_min_u32_e32 v23, s23, v23                                 ; 262e2e17
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_and_b32_e32 v42, 3, v40                                   ; 36545083
	v_lshrrev_b32_e32 v41, 5, v40                               ; 32525085
	v_bfe_u32 v40, v40, 2, 3                                    ; d6100028 020d0528
	v_and_b32_e32 v48, 3, v23                                   ; 36602e83
	v_lshrrev_b32_e32 v47, 5, v23                               ; 325e2e85
	v_bfe_u32 v23, v23, 2, 3                                    ; d6100017 020d0517
	s_add_u32 s28, s18, -1                                      ; 801cc112
	v_lshl_add_u32 v41, v41, 2, v42                             ; d6460029 04a90529
	v_lshl_add_u32 v43, v40, 1, s10                             ; d646002b 00290328
	v_lshl_add_u32 v47, v47, 2, v48                             ; d646002f 04c1052f
	v_lshl_add_u32 v49, v23, 1, s10                             ; d6460031 00290317
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_and_b32_e32 v46, 3, v41                                   ; 365c5283
	v_lshrrev_b32_e32 v44, 2, v41                               ; 32585282
	v_min_u32_e32 v45, s28, v43                                 ; 265a561c
	v_add_nc_u32_e32 v43, 1, v43                                ; 4a565681
	v_lshrrev_b32_e32 v50, 2, v47                               ; 32645e82
	v_and_b32_e32 v52, 3, v47                                   ; 36685e83
	v_min_u32_e32 v51, s28, v49                                 ; 2666621c
	v_add_nc_u32_e32 v49, 1, v49                                ; 4a626281
	v_mul_lo_u32 v44, v44, s18                                  ; d72c002c 0000252c
	v_min_u32_e32 v43, s28, v43                                 ; 2656561c
	v_mul_lo_u32 v50, v50, s18                                  ; d72c0032 00002532
	v_min_u32_e32 v49, s28, v49                                 ; 2662621c
	v_add_lshl_u32 v45, v44, v45, 2                             ; d647002d 020a5b2c
	v_add_lshl_u32 v44, v44, v43, 2                             ; d647002c 020a572c
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870244
	v_add_lshl_u32 v51, v50, v51, 2                             ; d6470033 020a6732
	v_add_lshl_u32 v50, v50, v49, 2                             ; d6470032 020a6332
	v_add_lshl_u32 v45, v45, v46, 3                             ; d647002d 020e5d2d
	v_add_lshl_u32 v44, v44, v46, 3                             ; d647002c 020e5d2c
	v_add_lshl_u32 v51, v51, v52, 3                             ; d6470033 020e6933
	v_add_lshl_u32 v50, v50, v52, 3                             ; d6470032 020e6932
	s_clause 0x3                                                ; bf850003
	buffer_load_b64 v[28:29], v45, s[24:27], 0 offen            ; e0540000 80461c2d
	buffer_load_b64 v[30:31], v44, s[24:27], 0 offen            ; e0540000 80461e2c
	buffer_load_b64 v[36:37], v51, s[24:27], 0 offen            ; e0540000 80462433
	buffer_load_b64 v[38:39], v50, s[24:27], 0 offen            ; e0540000 80462632
	v_add_nc_u32_e32 v53, 0x80, v0                              ; 4a6a00ff 00000080
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v53, s23, v53                                 ; 266a6a17
	v_and_b32_e32 v55, 3, v53                                   ; 366e6a83
	v_lshrrev_b32_e32 v54, 5, v53                               ; 326c6a85
	v_bfe_u32 v53, v53, 2, 3                                    ; d6100035 020d0535
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v54, v54, 2, v55                             ; d6460036 04dd0536
	v_lshl_add_u32 v56, v53, 1, s10                             ; d6460038 00290335
	v_lshrrev_b32_e32 v57, 2, v54                               ; 32726c82
	v_and_b32_e32 v59, 3, v54                                   ; 36766c83
	v_min_u32_e32 v58, s28, v56                                 ; 2674701c
	v_add_nc_u32_e32 v56, 1, v56                                ; 4a707081
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870124
	v_mul_lo_u32 v57, v57, s18                                  ; d72c0039 00002539
	v_min_u32_e32 v56, s28, v56                                 ; 2670701c
	v_add_lshl_u32 v58, v57, v58, 2                             ; d647003a 020a7539
	v_add_lshl_u32 v57, v57, v56, 2                             ; d6470039 020a7139
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v58, v58, v59, 3                             ; d647003a 020e773a
	v_add_lshl_u32 v57, v57, v59, 3                             ; d6470039 020e7739
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[48:49], v58, s[24:27], 0 offen            ; e0540000 8046303a
	buffer_load_b64 v[50:51], v57, s[24:27], 0 offen            ; e0540000 80463239
	v_add_nc_u32_e32 v60, 0xc0, v0                              ; 4a7800ff 000000c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v60, s23, v60                                 ; 26787817
	v_lshrrev_b32_e32 v61, 5, v60                               ; 327a7885
	v_and_b32_e32 v62, 3, v60                                   ; 367c7883
	v_bfe_u32 v60, v60, 2, 3                                    ; d610003c 020d053c
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v61, v61, 2, v62                             ; d646003d 04f9053d
	v_lshl_add_u32 v63, v60, 1, s10                             ; d646003f 0029033c
	v_lshrrev_b32_e32 v64, 2, v61                               ; 32807a82
	v_and_b32_e32 v66, 3, v61                                   ; 36847a83
	v_min_u32_e32 v65, s28, v63                                 ; 26827e1c
	v_add_nc_u32_e32 v63, 1, v63                                ; 4a7e7e81
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870124
	v_mul_lo_u32 v64, v64, s18                                  ; d72c0040 00002540
	v_min_u32_e32 v63, s28, v63                                 ; 267e7e1c
	v_add_lshl_u32 v65, v64, v65, 2                             ; d6470041 020a8340
	v_add_lshl_u32 v64, v64, v63, 2                             ; d6470040 020a7f40
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v65, v65, v66, 3                             ; d6470041 020e8541
	v_add_lshl_u32 v64, v64, v66, 3                             ; d6470040 020e8540
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[56:57], v65, s[24:27], 0 offen            ; e0540000 80463841
	buffer_load_b64 v[58:59], v64, s[24:27], 0 offen            ; e0540000 80463a40
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v25, 5, v25, v24                              ; d60b0019 04623285
	v_mad_u32_u24 v41, 9, v41, v40                              ; d60b0029 04a25289
	v_mad_u32_u24 v54, 9, v54, v53                              ; d60b0036 04d66c89
	v_mad_u32_u24 v47, 9, v47, v23                              ; d60b002f 045e5e89
	v_mbcnt_lo_u32_b32 v69, -1, 0                               ; d71f0045 000100c1
	v_mad_u32_u24 v61, 9, v61, v60                              ; d60b003d 04f27a89
	v_lshl_or_b32 v17, v17, 16, v17                             ; d6560011 04452111
	v_lshl_or_b32 v67, v19, 16, v19                             ; d6560043 044d2113
	v_lshl_or_b32 v35, v35, 16, v35                             ; d6560023 048d2123
	v_lshl_or_b32 v68, v13, 16, v13                             ; d6560044 0435210d
	s_bfe_u32 s29, s13, 0x40015                                 ; 931dff0d 00040015
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_lshlrev_b32_e32 v25, 4, v25                               ; 30323284
	v_lshlrev_b32_e32 v41, 4, v41                               ; 30525284
	v_lshlrev_b32_e32 v54, 4, v54                               ; 306c6c84
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	v_lshlrev_b32_e32 v47, 4, v47                               ; 305e5e84
	v_and_b32_e32 v70, 15, v69                                  ; 368c8a8f
	v_and_b32_e32 v69, -16, v69                                 ; 368a8ad0
	v_lshlrev_b32_e32 v61, 4, v61                               ; 307a7a84
	s_mul_i32 s30, s29, 0xa00                                   ; 961eff1d 00000a00
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_lshlrev_b32_e32 v72, 1, v70                               ; 30908c81
	v_mad_u32_u24 v71, 0x50, v70, s30                           ; d60b0047 007a8cff 00000050
	v_lshlrev_b32_e32 v70, 2, v70                               ; 308c8c82
	v_lshlrev_b32_e32 v75, 4, v69                               ; 30968a84
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s31, s13, 3                                      ; 851f830d
	s_add_u32 s32, s13, 16                                      ; 8020900d
	v_lshl_add_u32 v73, s31, 4, v72                             ; d6460049 0521081f
	s_lshr_b32 s33, s32, 3                                      ; 85218320
	s_lshl_b32 s29, s29, 10                                     ; 841d8a1d
	v_lshl_add_u32 v72, s33, 4, v72                             ; d6460048 05210821
	s_add_u32 s34, s29, s13                                     ; 80220d1d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s34, s34, 2                                      ; 85228222
	s_add_u32 s35, s29, s32                                     ; 8023201d
	v_add_lshl_u32 v74, s34, v69, 4                             ; d647004a 02128a22
	v_lshl_add_u32 v76, s34, 4, v75                             ; d646004c 052d0822
	s_lshr_b32 s35, s35, 2                                      ; 85238223
	s_addk_i32 s29, 0x400                                       ; b79d0400
	v_lshl_add_u32 v78, s35, 4, v75                             ; d646004e 052d0823
	v_add_lshl_u32 v77, s35, v69, 4                             ; d647004d 02128a23
	v_add_nc_u32_e32 v74, v74, v70                              ; 4a948d4a
	s_add_u32 s13, s29, s13                                     ; 800d0d1d
	v_add_nc_u32_e32 v76, v76, v70                              ; 4a988d4c
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v20, v4, v17                                  ; 36282304
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v22, v6, v67                                  ; 362c8706
	v_and_b32_e32 v21, v5, v17                                  ; 362a2305
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	s_add_u32 s29, s29, s32                                     ; 801d201d
	v_add_nc_u32_e32 v78, v78, v70                              ; 4a9c8d4e
	v_and_b32_e32 v23, v7, v19                                  ; 362e2707
	v_add_nc_u32_e32 v77, v77, v70                              ; 4a9a8d4d
	v_lshl_add_u32 v80, s13, 4, v75                             ; d6460050 052d080d
	v_add_lshl_u32 v79, s13, v69, 4                             ; d647004f 02128a0d
	s_lshr_b32 s29, s29, 2                                      ; 851d821d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870249
	v_lshl_add_u32 v75, s29, 4, v75                             ; d646004b 052d081d
	v_add_lshl_u32 v69, s29, v69, 4                             ; d6470045 02128a1d
	v_add_nc_u32_e32 v80, v80, v70                              ; 4aa08d50
	v_add_nc_u32_e32 v79, v79, v70                              ; 4a9e8d4f
	v_add_nc_u32_e32 v75, v75, v70                              ; 4a968d4b
	v_add_nc_u32_e32 v69, v69, v70                              ; 4a8a8d45
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v4, v8, v35                                   ; 36084708
	v_and_b32_e32 v5, v9, v35                                   ; 360a4709
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v6, v10, v68                                  ; 360c890a
	v_and_b32_e32 v7, v11, v13                                  ; 360e1b0b
	ds_store_b128 v2, v[20:23]                                  ; db7c0000 00001402
	ds_store_b128 v25, v[4:7]                                   ; db7c0000 00000419
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v41, v[28:31] offset:5120                     ; db7c1400 00001c29
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v47, v[36:39] offset:5120                     ; db7c1400 0000242f
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v54, v[48:51] offset:5120                     ; db7c1400 00003036
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v61, v[56:59] offset:5120                     ; db7c1400 0000383d
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v71                                     ; d9d80000 08000047
	ds_load_b64 v[10:11], v71 offset:8                          ; d9d80008 0a000047
	ds_load_b64 v[12:13], v71 offset:16                         ; d9d80010 0c000047
	ds_load_b64 v[14:15], v71 offset:24                         ; d9d80018 0e000047
	ds_load_b64 v[16:17], v71 offset:1280                       ; d9d80500 10000047
	ds_load_b64 v[18:19], v71 offset:1288                       ; d9d80508 12000047
	ds_load_b64 v[20:21], v71 offset:1296                       ; d9d80510 14000047
	ds_load_b64 v[22:23], v71 offset:1304                       ; d9d80518 16000047
	ds_load_u16_d16 v24, v73 offset:5120                        ; da981400 18000049
	ds_load_u16_d16_hi v24, v73 offset:5264                     ; da9c1490 18000049
	ds_load_u16_d16 v25, v73 offset:5408                        ; da981520 19000049
	ds_load_u16_d16_hi v25, v73 offset:5552                     ; da9c15b0 19000049
	ds_load_u16_d16 v26, v73 offset:5696                        ; da981640 1a000049
	ds_load_u16_d16_hi v26, v73 offset:5840                     ; da9c16d0 1a000049
	ds_load_u16_d16 v27, v73 offset:5984                        ; da981760 1b000049
	ds_load_u16_d16_hi v27, v73 offset:6128                     ; da9c17f0 1b000049
	ds_load_u16_d16 v28, v73 offset:6272                        ; da981880 1c000049
	ds_load_u16_d16_hi v28, v73 offset:6416                     ; da9c1910 1c000049
	ds_load_u16_d16 v29, v73 offset:6560                        ; da9819a0 1d000049
	ds_load_u16_d16_hi v29, v73 offset:6704                     ; da9c1a30 1d000049
	ds_load_u16_d16 v30, v73 offset:6848                        ; da981ac0 1e000049
	ds_load_u16_d16_hi v30, v73 offset:6992                     ; da9c1b50 1e000049
	ds_load_u16_d16 v31, v73 offset:7136                        ; da981be0 1f000049
	ds_load_u16_d16_hi v31, v73 offset:7280                     ; da9c1c70 1f000049
	ds_load_u16_d16 v32, v72 offset:5120                        ; da981400 20000048
	ds_load_u16_d16_hi v32, v72 offset:5264                     ; da9c1490 20000048
	ds_load_u16_d16 v33, v72 offset:5408                        ; da981520 21000048
	ds_load_u16_d16_hi v33, v72 offset:5552                     ; da9c15b0 21000048
	ds_load_u16_d16 v34, v72 offset:5696                        ; da981640 22000048
	ds_load_u16_d16_hi v34, v72 offset:5840                     ; da9c16d0 22000048
	ds_load_u16_d16 v35, v72 offset:5984                        ; da981760 23000048
	ds_load_u16_d16_hi v35, v72 offset:6128                     ; da9c17f0 23000048
	ds_load_u16_d16 v36, v72 offset:6272                        ; da981880 24000048
	ds_load_u16_d16_hi v36, v72 offset:6416                     ; da9c1910 24000048
	ds_load_u16_d16 v37, v72 offset:6560                        ; da9819a0 25000048
	ds_load_u16_d16_hi v37, v72 offset:6704                     ; da9c1a30 25000048
	ds_load_u16_d16 v38, v72 offset:6848                        ; da981ac0 26000048
	ds_load_u16_d16_hi v38, v72 offset:6992                     ; da9c1b50 26000048
	ds_load_u16_d16 v39, v72 offset:7136                        ; da981be0 27000048
	ds_load_u16_d16_hi v39, v72 offset:7280                     ; da9c1c70 27000048
	ds_load_b64 v[40:41], v71 offset:32                         ; d9d80020 28000047
	ds_load_b64 v[42:43], v71 offset:40                         ; d9d80028 2a000047
	ds_load_b64 v[44:45], v71 offset:48                         ; d9d80030 2c000047
	ds_load_b64 v[46:47], v71 offset:56                         ; d9d80038 2e000047
	ds_load_b64 v[48:49], v71 offset:1312                       ; d9d80520 30000047
	ds_load_b64 v[50:51], v71 offset:1320                       ; d9d80528 32000047
	ds_load_b64 v[52:53], v71 offset:1328                       ; d9d80530 34000047
	ds_load_b64 v[54:55], v71 offset:1336                       ; d9d80538 36000047
	ds_load_u16_d16 v56, v73 offset:7424                        ; da981d00 38000049
	ds_load_u16_d16_hi v56, v73 offset:7568                     ; da9c1d90 38000049
	ds_load_u16_d16 v57, v73 offset:7712                        ; da981e20 39000049
	ds_load_u16_d16_hi v57, v73 offset:7856                     ; da9c1eb0 39000049
	ds_load_u16_d16 v58, v73 offset:8000                        ; da981f40 3a000049
	ds_load_u16_d16_hi v58, v73 offset:8144                     ; da9c1fd0 3a000049
	ds_load_u16_d16 v59, v73 offset:8288                        ; da982060 3b000049
	ds_load_u16_d16_hi v59, v73 offset:8432                     ; da9c20f0 3b000049
	ds_load_u16_d16 v60, v73 offset:8576                        ; da982180 3c000049
	ds_load_u16_d16_hi v60, v73 offset:8720                     ; da9c2210 3c000049
	ds_load_u16_d16 v61, v73 offset:8864                        ; da9822a0 3d000049
	ds_load_u16_d16_hi v61, v73 offset:9008                     ; da9c2330 3d000049
	ds_load_u16_d16 v62, v73 offset:9152                        ; da9823c0 3e000049
	ds_load_u16_d16_hi v62, v73 offset:9296                     ; da9c2450 3e000049
	ds_load_u16_d16 v63, v73 offset:9440                        ; da9824e0 3f000049
	ds_load_u16_d16_hi v63, v73 offset:9584                     ; da9c2570 3f000049
	ds_load_u16_d16 v88, v72 offset:7424                        ; da981d00 58000048
	ds_load_u16_d16_hi v88, v72 offset:7568                     ; da9c1d90 58000048
	ds_load_u16_d16 v89, v72 offset:7712                        ; da981e20 59000048
	ds_load_u16_d16_hi v89, v72 offset:7856                     ; da9c1eb0 59000048
	ds_load_u16_d16 v90, v72 offset:8000                        ; da981f40 5a000048
	ds_load_u16_d16_hi v90, v72 offset:8144                     ; da9c1fd0 5a000048
	ds_load_u16_d16 v91, v72 offset:8288                        ; da982060 5b000048
	ds_load_u16_d16_hi v91, v72 offset:8432                     ; da9c20f0 5b000048
	ds_load_u16_d16 v92, v72 offset:8576                        ; da982180 5c000048
	ds_load_u16_d16_hi v92, v72 offset:8720                     ; da9c2210 5c000048
	ds_load_u16_d16 v93, v72 offset:8864                        ; da9822a0 5d000048
	ds_load_u16_d16_hi v93, v72 offset:9008                     ; da9c2330 5d000048
	ds_load_u16_d16 v94, v72 offset:9152                        ; da9823c0 5e000048
	ds_load_u16_d16_hi v94, v72 offset:9296                     ; da9c2450 5e000048
	ds_load_u16_d16 v95, v72 offset:9440                        ; da9824e0 5f000048
	ds_load_u16_d16_hi v95, v72 offset:9584                     ; da9c2570 5f000048
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[96:103], v[8:15], v[24:31], 0     ; cc404060 1a023108
	v_wmma_f32_16x16x16_f16 v[104:111], v[16:23], v[24:31], 0   ; cc404068 1a023110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_wmma_f32_16x16x16_f16 v[24:31], v[8:15], v[32:39], 0      ; cc404018 1a024108
	v_wmma_f32_16x16x16_f16 v[8:15], v[16:23], v[32:39], 0      ; cc404008 1a024110
	v_wmma_f32_16x16x16_f16 v[96:103], v[40:47], v[56:63], v[96:103] ; cc404060 1d827128
	v_wmma_f32_16x16x16_f16 v[104:111], v[48:55], v[56:63], v[104:111] ; cc404068 1da27130
	v_wmma_f32_16x16x16_f16 v[24:31], v[40:47], v[88:95], v[24:31] ; cc404018 1c62b128
	v_wmma_f32_16x16x16_f16 v[8:15], v[48:55], v[88:95], v[8:15] ; cc404008 1c22b130
	ds_store_2addr_stride64_b32 v74, v96, v97 offset1:2         ; d83c0200 0061604a
	ds_store_2addr_stride64_b32 v76, v98, v99 offset0:4 offset1:6 ; d83c0604 0063624c
	ds_store_2addr_stride64_b32 v76, v100, v101 offset0:8 offset1:10 ; d83c0a08 0065644c
	ds_store_2addr_stride64_b32 v76, v102, v103 offset0:12 offset1:14 ; d83c0e0c 0067664c
	ds_store_2addr_stride64_b32 v77, v24, v25 offset1:2         ; d83c0200 0019184d
	ds_store_2addr_stride64_b32 v78, v26, v27 offset0:4 offset1:6 ; d83c0604 001b1a4e
	ds_store_2addr_stride64_b32 v78, v28, v29 offset0:8 offset1:10 ; d83c0a08 001d1c4e
	ds_store_2addr_stride64_b32 v78, v30, v31 offset0:12 offset1:14 ; d83c0e0c 001f1e4e
	ds_store_2addr_stride64_b32 v79, v104, v105 offset1:2       ; d83c0200 0069684f
	ds_store_2addr_stride64_b32 v80, v106, v107 offset0:4 offset1:6 ; d83c0604 006b6a50
	ds_store_2addr_stride64_b32 v80, v108, v109 offset0:8 offset1:10 ; d83c0a08 006d6c50
	ds_store_2addr_stride64_b32 v80, v110, v111 offset0:12 offset1:14 ; d83c0e0c 006f6e50
	ds_store_2addr_stride64_b32 v69, v8, v9 offset1:2           ; d83c0200 00090845
	ds_store_2addr_stride64_b32 v75, v10, v11 offset0:4 offset1:6 ; d83c0604 000b0a4b
	ds_store_2addr_stride64_b32 v75, v12, v13 offset0:8 offset1:10 ; d83c0a08 000d0c4b
	ds_store_2addr_stride64_b32 v75, v14, v15 offset0:12 offset1:14 ; d83c0e0c 000f0e4b
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_mov_b32 s0, exec_lo                                       ; be80007e
	s_nop 0                                                     ; bf800000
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
