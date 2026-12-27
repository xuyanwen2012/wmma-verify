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
	s_cbranch_scc0 BB16                                         ; bfa10ccc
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
	s_mov_b32 s15, 0x49249249                                   ; be8f00ff 49249249
	v_add_nc_u32_e64 v12, v11, 1 clamp                          ; d525800c 0001030b
	s_mul_hi_u32 s12, s7, s12                                   ; 968c0c07
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	s_add_u32 s7, s7, s12                                       ; 80070c07
	v_mul_hi_u32 v12, v12, s15                                  ; d72d000c 00001f0c
	v_mul_hi_u32 v5, v3, s7                                     ; d72d0005 00000f03
	v_lshrrev_b32_e32 v12, 1, v12                               ; 32181881
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_3) ; bf8701d2
	v_mul_lo_u32 v6, v5, s16                                    ; d72c0006 00002105
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	v_mul_lo_u32 v13, 7, v12                                    ; d72c000d 00021887
	v_sub_nc_u32_e32 v3, v3, v6                                 ; 4c060d03
	v_dual_mov_b32 v17, 0 :: v_dual_mov_b32 v14, 0xffff         ; ca100080 110e00ff 0000ffff
	v_sub_nc_u32_e32 v13, v11, v13                              ; 4c1a1b0b
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_cndmask_b32_e32 v5, v5, v9, vcc_lo                        ; 020a1305
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v10, 1, v5 ; ca600f03 030a0a81
	v_cmp_gt_u32_e32 vcc_lo, 49, v11                            ; 7c9816b1
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_2) ; bf870142
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	v_add_nc_u32_e32 v12, v5, v12                               ; 4a181905
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_add_nc_u32_e32 v13, v3, v13                               ; 4a1a1b03
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e64 s20, s9, v12                               ; d44c0014 00021809
	v_cmp_gt_u32_e64 s19, s8, v13                               ; d44c0013 00021a08
	s_and_b32 s20, s20, s19                                     ; 8b141314
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 vcc_lo, s20, vcc_lo                               ; 8b6a6a14
	v_dual_cndmask_b32 v18, 0, v14 :: v_dual_add_nc_u32 v19, 1, v11 ; ca601c80 12121681
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e64 v20, v19, 1 clamp                          ; d5258014 00010313
	v_mul_hi_u32 v20, v20, s15                                  ; d72d0014 00001f14
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v20, 1, v20                               ; 32282881
	v_mul_lo_u32 v21, 7, v20                                    ; d72c0015 00022887
	v_dual_cndmask_b32 v15, 0, v13 :: v_dual_add_nc_u32 v20, v5, v20 ; ca601a80 0f142905
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_cmp_gt_u32_e64 s21, s9, v20                               ; d44c0015 00022809
	v_sub_nc_u32_e32 v21, v19, v21                              ; 4c2a2b13
	v_dual_cndmask_b32 v16, 0, v12 :: v_dual_add_nc_u32 v21, v3, v21 ; ca601880 10142b03
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v21                            ; 7c982a08
	s_and_b32 s21, s21, vcc_lo                                  ; 8b156a15
	v_cmp_gt_u32_e32 vcc_lo, 49, v19                            ; 7c9826b1
	s_and_b32 vcc_lo, s21, vcc_lo                               ; 8b6a6a15
	v_dual_cndmask_b32 v20, 0, v20 :: v_dual_cndmask_b32 v21, 0, v21 ; ca522880 14142a80
	s_clause 0x1                                                ; bf850001
	image_load v[6:7], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008060f
	image_load v[8:9], [v21, v20, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080815 00001114
	v_add_nc_u32_e32 v23, 64, v0                                ; 4a2e00c0
	v_cndmask_b32_e32 v22, 0, v14, vcc_lo                       ; 022c1c80
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_min_u32_e32 v24, 0x7f, v23                                ; 26302eff 0000007f
	v_and_b32_e32 v25, 31, v24                                  ; 3632309f
	v_lshrrev_b32_e32 v24, 5, v24                               ; 32303085
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v26, s11, v25                              ; 4a34320b
	v_min_u32_e32 v26, s1, v26                                  ; 26343401
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v27, v26, s7                                   ; d72d001b 00000f1a
	v_add_nc_u32_e32 v31, 1, v27                                ; 4a3e3681
	v_mul_lo_u32 v28, v27, s16                                  ; d72c001c 0000211b
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_sub_nc_u32_e32 v26, v26, v28                              ; 4c34391a
	v_cmp_le_u32_e32 vcc_lo, s16, v26                           ; 7c963410
	v_subrev_nc_u32_e32 v29, s16, v26                           ; 4e3a3410
	v_cndmask_b32_e32 v27, v27, v31, vcc_lo                     ; 02363f1b
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_dual_cndmask_b32 v26, v26, v29 :: v_dual_lshlrev_b32 v33, 1, v24 ; ca623b1a 1a203081
	v_add_nc_u32_e32 v32, 1, v27                                ; 4a403681
	v_add_nc_u32_e64 v34, v33, 1 clamp                          ; d5258022 00010321
	v_cmp_le_u32_e64 s22, s16, v26                              ; d44b0016 00023410
	v_subrev_nc_u32_e32 v30, s16, v26                           ; 4e3c3410
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870133
	v_mul_hi_u32 v34, v34, s15                                  ; d72d0022 00001f22
	v_cndmask_b32_e64 v27, v27, v32, s22                        ; d501001b 005a411b
	v_cndmask_b32_e64 v26, v26, v30, s22                        ; d501001a 005a3d1a
	v_mul_lo_u32 v27, v27, s0                                   ; d72c001b 0000011b
	v_mul_lo_u32 v26, v26, s4                                   ; d72c001a 0000091a
	v_lshrrev_b32_e32 v34, 1, v34                               ; 32444481
	v_subrev_nc_u32_e32 v27, s5, v27                            ; 4e363605
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b2
	v_mul_lo_u32 v35, 7, v34                                    ; d72c0023 00024487
	v_subrev_nc_u32_e32 v26, s6, v26                            ; 4e343406
	v_add_nc_u32_e32 v34, v27, v34                              ; 4a44451b
	v_cmp_gt_u32_e64 s23, s9, v34                               ; d44c0017 00024409
	v_sub_nc_u32_e32 v35, v33, v35                              ; 4c464721
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e32 v35, v26, v35                              ; 4a46471a
	v_cmp_gt_u32_e32 vcc_lo, s8, v35                            ; 7c984608
	s_and_b32 s23, s23, vcc_lo                                  ; 8b176a17
	v_cmp_gt_u32_e32 vcc_lo, 49, v33                            ; 7c9842b1
	s_and_b32 vcc_lo, s23, vcc_lo                               ; 8b6a6a17
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	v_dual_cndmask_b32 v36, 0, v14 :: v_dual_add_nc_u32 v37, 1, v33 ; ca601c80 24244281
	v_add_nc_u32_e64 v38, v37, 1 clamp                          ; d5258026 00010325
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v38, v38, s15                                  ; d72d0026 00001f26
	v_lshrrev_b32_e32 v38, 1, v38                               ; 324c4c81
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_mul_lo_u32 v39, 7, v38                                    ; d72c0027 00024c87
	v_dual_cndmask_b32 v15, 0, v35 :: v_dual_add_nc_u32 v38, v27, v38 ; ca604680 0f264d1b
	v_cmp_gt_u32_e64 s28, s9, v38                               ; d44c001c 00024c09
	v_sub_nc_u32_e32 v39, v37, v39                              ; 4c4e4f25
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_dual_cndmask_b32 v16, 0, v34 :: v_dual_add_nc_u32 v39, v26, v39 ; ca604480 10264f1a
	v_cmp_gt_u32_e32 vcc_lo, s8, v39                            ; 7c984e08
	s_and_b32 s28, s28, vcc_lo                                  ; 8b1c6a1c
	v_cmp_gt_u32_e32 vcc_lo, 49, v37                            ; 7c984ab1
	s_and_b32 vcc_lo, s28, vcc_lo                               ; 8b6a6a1c
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v38, 0, v38 :: v_dual_cndmask_b32 v39, 0, v39 ; ca524c80 26264e80
	s_clause 0x1                                                ; bf850001
	image_load v[12:13], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080c0f
	image_load v[20:21], [v39, v38, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081427 00001126
	s_movk_i32 s29, 0xff                                        ; b01d00ff
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_cndmask_b32_e32 v40, 0, v14, vcc_lo                       ; 02501c80
	v_min_u32_e32 v41, s29, v0                                  ; 2652001d
	v_min_u32_e32 v23, s29, v23                                 ; 262e2e1d
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_and_b32_e32 v43, 3, v41                                   ; 36565283
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_lshrrev_b32_e32 v42, 5, v41                               ; 32545285
	v_bfe_u32 v41, v41, 2, 3                                    ; d6100029 020d0529
	v_and_b32_e32 v50, 3, v23                                   ; 36642e83
	v_lshrrev_b32_e32 v49, 5, v23                               ; 32622e85
	v_bfe_u32 v23, v23, 2, 3                                    ; d6100017 020d0517
	s_add_u32 s30, s18, -1                                      ; 801ec112
	v_lshl_add_u32 v42, v42, 2, v43                             ; d646002a 04ad052a
	v_lshl_add_u32 v44, v41, 1, s10                             ; d646002c 00290329
	v_lshl_add_u32 v49, v49, 2, v50                             ; d6460031 04c90531
	v_lshl_add_u32 v51, v23, 1, s10                             ; d6460033 00290317
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshrrev_b32_e32 v45, 2, v42                               ; 325a5482
	v_and_b32_e32 v47, 3, v42                                   ; 365e5483
	v_min_u32_e32 v46, s30, v44                                 ; 265c581e
	v_add_nc_u32_e32 v44, 1, v44                                ; 4a585881
	v_and_b32_e32 v54, 3, v49                                   ; 366c6283
	v_lshrrev_b32_e32 v52, 2, v49                               ; 32686282
	v_min_u32_e32 v53, s30, v51                                 ; 266a661e
	v_add_nc_u32_e32 v51, 1, v51                                ; 4a666681
	v_mul_lo_u32 v45, v45, s18                                  ; d72c002d 0000252d
	v_min_u32_e32 v44, s30, v44                                 ; 2658581e
	v_mul_lo_u32 v52, v52, s18                                  ; d72c0034 00002534
	v_min_u32_e32 v51, s30, v51                                 ; 2666661e
	v_add_lshl_u32 v48, v45, v46, 2                             ; d6470030 020a5d2d
	v_add_lshl_u32 v45, v45, v44, 2                             ; d647002d 020a592d
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870244
	v_add_lshl_u32 v55, v52, v53, 2                             ; d6470037 020a6b34
	v_add_lshl_u32 v52, v52, v51, 2                             ; d6470034 020a6734
	v_add_lshl_u32 v48, v48, v47, 3                             ; d6470030 020e5f30
	v_add_lshl_u32 v45, v45, v47, 3                             ; d647002d 020e5f2d
	v_add_lshl_u32 v55, v55, v54, 3                             ; d6470037 020e6d37
	v_add_lshl_u32 v52, v52, v54, 3                             ; d6470034 020e6d34
	s_clause 0x3                                                ; bf850003
	buffer_load_b64 v[28:29], v48, s[24:27], 0 offen            ; e0540000 80461c30
	buffer_load_b64 v[30:31], v45, s[24:27], 0 offen            ; e0540000 80461e2d
	buffer_load_b64 v[56:57], v55, s[24:27], 0 offen            ; e0540000 80463837
	buffer_load_b64 v[58:59], v52, s[24:27], 0 offen            ; e0540000 80463a34
	s_movk_i32 s31, 0x80                                        ; b01f0080
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	v_add_nc_u32_e32 v60, s31, v0                               ; 4a78001f
	v_min_u32_e32 v60, s29, v60                                 ; 2678781d
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_lshrrev_b32_e32 v61, 5, v60                               ; 327a7885
	v_and_b32_e32 v62, 3, v60                                   ; 367c7883
	v_bfe_u32 v60, v60, 2, 3                                    ; d610003c 020d053c
	v_lshl_add_u32 v61, v61, 2, v62                             ; d646003d 04f9053d
	v_lshl_add_u32 v63, v60, 1, s10                             ; d646003f 0029033c
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c2
	v_and_b32_e32 v66, 3, v61                                   ; 36847a83
	v_lshrrev_b32_e32 v64, 2, v61                               ; 32807a82
	v_min_u32_e32 v65, s30, v63                                 ; 26827e1e
	v_add_nc_u32_e32 v63, 1, v63                                ; 4a7e7e81
	v_mul_lo_u32 v64, v64, s18                                  ; d72c0040 00002540
	v_min_u32_e32 v63, s30, v63                                 ; 267e7e1e
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_add_lshl_u32 v67, v64, v65, 2                             ; d6470043 020a8340
	v_add_lshl_u32 v64, v64, v63, 2                             ; d6470040 020a7f40
	v_add_lshl_u32 v67, v67, v66, 3                             ; d6470043 020e8543
	v_add_lshl_u32 v64, v64, v66, 3                             ; d6470040 020e8540
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[68:69], v67, s[24:27], 0 offen            ; e0540000 80464443
	buffer_load_b64 v[70:71], v64, s[24:27], 0 offen            ; e0540000 80464640
	s_movk_i32 s40, 0xc0                                        ; b02800c0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	v_add_nc_u32_e32 v72, s40, v0                               ; 4a900028
	v_min_u32_e32 v72, s29, v72                                 ; 2690901d
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_and_b32_e32 v74, 3, v72                                   ; 36949083
	v_lshrrev_b32_e32 v73, 5, v72                               ; 32929085
	v_bfe_u32 v72, v72, 2, 3                                    ; d6100048 020d0548
	v_lshl_add_u32 v73, v73, 2, v74                             ; d6460049 05290549
	v_lshl_add_u32 v75, v72, 1, s10                             ; d646004b 00290348
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870242
	v_lshrrev_b32_e32 v76, 2, v73                               ; 32989282
	v_and_b32_e32 v78, 3, v73                                   ; 369c9283
	v_min_u32_e32 v77, s30, v75                                 ; 269a961e
	v_add_nc_u32_e32 v75, 1, v75                                ; 4a969681
	v_mul_lo_u32 v76, v76, s18                                  ; d72c004c 0000254c
	v_min_u32_e32 v75, s30, v75                                 ; 2696961e
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_add_lshl_u32 v79, v76, v77, 2                             ; d647004f 020a9b4c
	v_add_lshl_u32 v76, v76, v75, 2                             ; d647004c 020a974c
	v_add_lshl_u32 v79, v79, v78, 3                             ; d647004f 020e9d4f
	v_add_lshl_u32 v76, v76, v78, 3                             ; d647004c 020e9d4c
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[80:81], v79, s[24:27], 0 offen            ; e0540000 8046504f
	buffer_load_b64 v[82:83], v76, s[24:27], 0 offen            ; e0540000 8046524c
	v_add_nc_u32_e32 v84, 8, v11                                ; 4aa81688
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e64 v85, v84, 1 clamp                          ; d5258055 00010354
	v_mul_hi_u32 v85, v85, s15                                  ; d72d0055 00001f55
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v85, 1, v85                               ; 32aaaa81
	v_mul_lo_u32 v86, 7, v85                                    ; d72c0056 0002aa87
	v_add_nc_u32_e32 v85, v5, v85                               ; 4aaaab05
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_cmp_gt_u32_e64 s41, s9, v85                               ; d44c0029 0002aa09
	v_sub_nc_u32_e32 v86, v84, v86                              ; 4cacad54
	v_add_nc_u32_e32 v86, v3, v86                               ; 4aacad03
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v86                            ; 7c98ac08
	s_and_b32 s41, s41, vcc_lo                                  ; 8b296a29
	v_cmp_gt_u32_e32 vcc_lo, 49, v84                            ; 7c98a8b1
	s_and_b32 vcc_lo, s41, vcc_lo                               ; 8b6a6a29
	v_cndmask_b32_e32 v16, 0, v85, vcc_lo                       ; 0220aa80
	v_dual_cndmask_b32 v87, 0, v14 :: v_dual_add_nc_u32 v88, 9, v11 ; ca601c80 57581689
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e64 v89, v88, 1 clamp                          ; d5258059 00010358
	v_mul_hi_u32 v89, v89, s15                                  ; d72d0059 00001f59
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v89, 1, v89                               ; 32b2b281
	v_mul_lo_u32 v90, 7, v89                                    ; d72c005a 0002b287
	v_add_nc_u32_e32 v89, v5, v89                               ; 4ab2b305
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_cmp_gt_u32_e64 s42, s9, v89                               ; d44c002a 0002b209
	v_sub_nc_u32_e32 v90, v88, v90                              ; 4cb4b558
	v_dual_cndmask_b32 v15, 0, v86 :: v_dual_add_nc_u32 v90, v90, v3 ; ca60ac80 0f5a075a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v90                            ; 7c98b408
	s_and_b32 s42, s42, vcc_lo                                  ; 8b2a6a2a
	v_cmp_gt_u32_e32 vcc_lo, 49, v88                            ; 7c98b0b1
	s_and_b32 vcc_lo, s42, vcc_lo                               ; 8b6a6a2a
	v_dual_cndmask_b32 v91, 0, v14 :: v_dual_add_nc_u32 v92, 8, v33 ; ca601c80 5b5c4288
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e64 v93, v92, 1 clamp                          ; d525805d 0001035c
	v_mul_hi_u32 v93, v93, s15                                  ; d72d005d 00001f5d
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v93, 1, v93                               ; 32baba81
	v_mul_lo_u32 v94, 7, v93                                    ; d72c005e 0002ba87
	v_dual_cndmask_b32 v90, 0, v90 :: v_dual_add_nc_u32 v93, v27, v93 ; ca60b480 5a5cbb1b
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_cmp_gt_u32_e64 s43, s9, v93                               ; d44c002b 0002ba09
	v_sub_nc_u32_e32 v94, v92, v94                              ; 4cbcbd5c
	v_dual_cndmask_b32 v89, 0, v89 :: v_dual_add_nc_u32 v94, v26, v94 ; ca60b280 595ebd1a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v94                            ; 7c98bc08
	s_and_b32 s43, s43, vcc_lo                                  ; 8b2b6a2b
	v_cmp_gt_u32_e32 vcc_lo, 49, v92                            ; 7c98b8b1
	s_and_b32 vcc_lo, s43, vcc_lo                               ; 8b6a6a2b
	v_dual_cndmask_b32 v95, 0, v14 :: v_dual_add_nc_u32 v96, 9, v33 ; ca601c80 5f604289
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e64 v97, v96, 1 clamp                          ; d5258061 00010360
	v_mul_hi_u32 v97, v97, s15                                  ; d72d0061 00001f61
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v97, 1, v97                               ; 32c2c281
	v_mul_lo_u32 v98, 7, v97                                    ; d72c0062 0002c287
	v_dual_cndmask_b32 v94, 0, v94 :: v_dual_add_nc_u32 v97, v27, v97 ; ca60bc80 5e60c31b
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_cmp_gt_u32_e64 s44, s9, v97                               ; d44c002c 0002c209
	v_sub_nc_u32_e32 v98, v96, v98                              ; 4cc4c560
	v_dual_cndmask_b32 v93, 0, v93 :: v_dual_add_nc_u32 v98, v26, v98 ; ca60ba80 5d62c51a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v98                            ; 7c98c408
	s_and_b32 s44, s44, vcc_lo                                  ; 8b2c6a2c
	v_cmp_gt_u32_e32 vcc_lo, 49, v96                            ; 7c98c0b1
	s_and_b32 vcc_lo, s44, vcc_lo                               ; 8b6a6a2c
	v_dual_cndmask_b32 v97, 0, v97 :: v_dual_cndmask_b32 v98, 0, v98 ; ca52c280 6162c480
	s_clause 0x3                                                ; bf850003
	image_load v[34:35], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008220f
	image_load v[38:39], [v90, v89, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008265a 00001159
	image_load v[54:55], [v94, v93, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008365e 0000115d
	image_load v[66:67], [v98, v97, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00084262 00001161
	v_add_nc_u32_e32 v100, 32, v42                              ; 4ac854a0
	v_add_nc_u32_e32 v103, 32, v49                              ; 4ace62a0
	v_add_nc_u32_e32 v106, 32, v61                              ; 4ad47aa0
	v_add_nc_u32_e32 v109, 32, v73                              ; 4ada92a0
	v_cndmask_b32_e32 v99, 0, v14, vcc_lo                       ; 02c61c80
	v_add_nc_u32_e32 v112, 16, v11                              ; 4ae01690
	v_lshrrev_b32_e32 v101, 2, v100                             ; 32cac882
	v_and_b32_e32 v100, 3, v100                                 ; 36c8c883
	v_lshrrev_b32_e32 v104, 2, v103                             ; 32d0ce82
	v_and_b32_e32 v103, 3, v103                                 ; 36cece83
	v_lshrrev_b32_e32 v107, 2, v106                             ; 32d6d482
	v_and_b32_e32 v106, 3, v106                                 ; 36d4d483
	v_lshrrev_b32_e32 v110, 2, v109                             ; 32dcda82
	v_and_b32_e32 v109, 3, v109                                 ; 36dada83
	v_add_nc_u32_e64 v113, v112, 1 clamp                        ; d5258071 00010370
	v_mul_lo_u32 v101, v101, s18                                ; d72c0065 00002565
	v_mul_lo_u32 v104, v104, s18                                ; d72c0068 00002568
	v_mul_lo_u32 v107, v107, s18                                ; d72c006b 0000256b
	v_mul_hi_u32 v113, v113, s15                                ; d72d0071 00001f71
	v_add_lshl_u32 v102, v101, v46, 2                           ; d6470066 020a5d65
	v_add_lshl_u32 v101, v101, v44, 2                           ; d6470065 020a5965
	v_add_lshl_u32 v105, v104, v53, 2                           ; d6470069 020a6b68
	v_add_lshl_u32 v104, v104, v51, 2                           ; d6470068 020a6768
	v_add_lshl_u32 v108, v107, v65, 2                           ; d647006c 020a836b
	v_add_lshl_u32 v107, v107, v63, 2                           ; d647006b 020a7f6b
	v_add_lshl_u32 v102, v102, v100, 3                          ; d6470066 020ec966
	v_add_lshl_u32 v101, v101, v100, 3                          ; d6470065 020ec965
	v_mul_lo_u32 v110, v110, s18                                ; d72c006e 0000256e
	v_add_lshl_u32 v105, v105, v103, 3                          ; d6470069 020ecf69
	v_lshrrev_b32_e32 v113, 1, v113                             ; 32e2e281
	v_add_lshl_u32 v104, v104, v103, 3                          ; d6470068 020ecf68
	v_add_lshl_u32 v108, v108, v106, 3                          ; d647006c 020ed56c
	v_add_lshl_u32 v107, v107, v106, 3                          ; d647006b 020ed56b
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c4
	v_mul_lo_u32 v114, 7, v113                                  ; d72c0072 0002e287
	v_add_nc_u32_e32 v113, v5, v113                             ; 4ae2e305
	v_add_lshl_u32 v111, v110, v77, 2                           ; d647006f 020a9b6e
	v_add_lshl_u32 v110, v110, v75, 2                           ; d647006e 020a976e
	v_cmp_gt_u32_e64 s45, s9, v113                              ; d44c002d 0002e209
	v_add_lshl_u32 v111, v111, v109, 3                          ; d647006f 020edb6f
	v_sub_nc_u32_e32 v114, v112, v114                           ; 4ce4e570
	v_add_lshl_u32 v110, v110, v109, 3                          ; d647006e 020edb6e
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v114, v3, v114                             ; 4ae4e503
	v_cmp_gt_u32_e32 vcc_lo, s8, v114                           ; 7c98e408
	s_and_b32 s45, s45, vcc_lo                                  ; 8b2d6a2d
	v_cmp_gt_u32_e32 vcc_lo, 49, v112                           ; 7c98e0b1
	s_and_b32 vcc_lo, s45, vcc_lo                               ; 8b6a6a2d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870129
	v_dual_cndmask_b32 v115, 0, v14 :: v_dual_add_nc_u32 v116, 17, v11 ; ca601c80 73741691
	v_cndmask_b32_e32 v16, 0, v113, vcc_lo                      ; 0220e280
	v_add_nc_u32_e64 v117, v116, 1 clamp                        ; d5258075 00010374
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v117, v117, s15                                ; d72d0075 00001f75
	v_lshrrev_b32_e32 v117, 1, v117                             ; 32eaea81
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_mul_lo_u32 v118, 7, v117                                  ; d72c0076 0002ea87
	v_add_nc_u32_e32 v117, v5, v117                             ; 4aeaeb05
	v_cmp_gt_u32_e64 s46, s9, v117                              ; d44c002e 0002ea09
	v_sub_nc_u32_e32 v118, v116, v118                           ; 4ceced74
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_dual_cndmask_b32 v15, 0, v114 :: v_dual_add_nc_u32 v118, v118, v3 ; ca60e480 0f760776
	v_cmp_gt_u32_e32 vcc_lo, s8, v118                           ; 7c98ec08
	s_and_b32 s46, s46, vcc_lo                                  ; 8b2e6a2e
	v_cmp_gt_u32_e32 vcc_lo, 49, v116                           ; 7c98e8b1
	s_and_b32 vcc_lo, s46, vcc_lo                               ; 8b6a6a2e
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	v_dual_cndmask_b32 v119, 0, v14 :: v_dual_add_nc_u32 v120, 16, v33 ; ca601c80 77784290
	v_add_nc_u32_e64 v121, v120, 1 clamp                        ; d5258079 00010378
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v121, v121, s15                                ; d72d0079 00001f79
	v_lshrrev_b32_e32 v121, 1, v121                             ; 32f2f281
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_mul_lo_u32 v122, 7, v121                                  ; d72c007a 0002f287
	v_dual_cndmask_b32 v118, 0, v118 :: v_dual_add_nc_u32 v121, v27, v121 ; ca60ec80 7678f31b
	v_cmp_gt_u32_e64 s47, s9, v121                              ; d44c002f 0002f209
	v_sub_nc_u32_e32 v122, v120, v122                           ; 4cf4f578
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_dual_cndmask_b32 v117, 0, v117 :: v_dual_add_nc_u32 v122, v26, v122 ; ca60ea80 757af51a
	v_cmp_gt_u32_e32 vcc_lo, s8, v122                           ; 7c98f408
	s_and_b32 s47, s47, vcc_lo                                  ; 8b2f6a2f
	v_cmp_gt_u32_e32 vcc_lo, 49, v120                           ; 7c98f0b1
	s_and_b32 vcc_lo, s47, vcc_lo                               ; 8b6a6a2f
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	v_dual_cndmask_b32 v123, 0, v14 :: v_dual_add_nc_u32 v124, 17, v33 ; ca601c80 7b7c4291
	v_add_nc_u32_e64 v125, v124, 1 clamp                        ; d525807d 0001037c
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v125, v125, s15                                ; d72d007d 00001f7d
	v_lshrrev_b32_e32 v125, 1, v125                             ; 32fafa81
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_mul_lo_u32 v126, 7, v125                                  ; d72c007e 0002fa87
	v_dual_cndmask_b32 v122, 0, v122 :: v_dual_add_nc_u32 v125, v27, v125 ; ca60f480 7a7cfb1b
	v_cmp_gt_u32_e64 s48, s9, v125                              ; d44c0030 0002fa09
	v_sub_nc_u32_e32 v126, v124, v126                           ; 4cfcfd7c
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_dual_cndmask_b32 v121, 0, v121 :: v_dual_add_nc_u32 v126, v26, v126 ; ca60f280 797efd1a
	v_cmp_gt_u32_e32 vcc_lo, s8, v126                           ; 7c98fc08
	s_and_b32 s48, s48, vcc_lo                                  ; 8b306a30
	v_cmp_gt_u32_e32 vcc_lo, 49, v124                           ; 7c98f8b1
	s_and_b32 vcc_lo, s48, vcc_lo                               ; 8b6a6a30
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v125, 0, v125 :: v_dual_cndmask_b32 v126, 0, v126 ; ca52fa80 7d7efc80
	s_clause 0x3                                                ; bf850003
	image_load v[78:79], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00084e0f
	image_load v[84:85], [v118, v117, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00085476 00001175
	image_load v[88:89], [v122, v121, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008587a 00001179
	image_load v[92:93], [v126, v125, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00085c7e 0000117d
	v_add_nc_u32_e32 v128, 64, v42                              ; 4b0054c0
	v_add_nc_u32_e32 v131, 64, v49                              ; 4b0662c0
	v_add_nc_u32_e32 v134, 64, v61                              ; 4b0c7ac0
	v_add_nc_u32_e32 v137, 64, v73                              ; 4b1292c0
	v_cndmask_b32_e32 v127, 0, v14, vcc_lo                      ; 02fe1c80
	v_lshrrev_b32_e32 v129, 2, v128                             ; 33030082
	v_and_b32_e32 v128, 3, v128                                 ; 37010083
	v_lshrrev_b32_e32 v132, 2, v131                             ; 33090682
	v_and_b32_e32 v131, 3, v131                                 ; 37070683
	v_lshrrev_b32_e32 v135, 2, v134                             ; 330f0c82
	v_and_b32_e32 v134, 3, v134                                 ; 370d0c83
	v_lshrrev_b32_e32 v138, 2, v137                             ; 33151282
	v_and_b32_e32 v137, 3, v137                                 ; 37131283
	v_mul_lo_u32 v129, v129, s18                                ; d72c0081 00002581
	v_mul_lo_u32 v132, v132, s18                                ; d72c0084 00002584
	v_mul_lo_u32 v135, v135, s18                                ; d72c0087 00002587
	v_mul_lo_u32 v138, v138, s18                                ; d72c008a 0000258a
	v_add_lshl_u32 v130, v129, v46, 2                           ; d6470082 020a5d81
	v_add_lshl_u32 v129, v129, v44, 2                           ; d6470081 020a5981
	v_add_lshl_u32 v133, v132, v53, 2                           ; d6470085 020a6b84
	v_add_lshl_u32 v132, v132, v51, 2                           ; d6470084 020a6784
	v_add_lshl_u32 v136, v135, v65, 2                           ; d6470088 020a8387
	v_add_lshl_u32 v135, v135, v63, 2                           ; d6470087 020a7f87
	v_add_lshl_u32 v130, v130, v128, 3                          ; d6470082 020f0182
	v_add_lshl_u32 v129, v129, v128, 3                          ; d6470081 020f0181
	v_add_lshl_u32 v139, v138, v77, 2                           ; d647008b 020a9b8a
	v_add_lshl_u32 v133, v133, v131, 3                          ; d6470085 020f0785
	v_add_lshl_u32 v138, v138, v75, 2                           ; d647008a 020a978a
	v_add_lshl_u32 v132, v132, v131, 3                          ; d6470084 020f0784
	v_add_lshl_u32 v136, v136, v134, 3                          ; d6470088 020f0d88
	v_add_lshl_u32 v135, v135, v134, 3                          ; d6470087 020f0d87
	v_add_lshl_u32 v139, v139, v137, 3                          ; d647008b 020f138b
	v_add_lshl_u32 v138, v138, v137, 3                          ; d647008a 020f138a
	s_clause 0xf                                                ; bf85000f
	buffer_load_b64 v[140:141], v102, s[24:27], 0 offen         ; e0540000 80468c66
	buffer_load_b64 v[142:143], v101, s[24:27], 0 offen         ; e0540000 80468e65
	buffer_load_b64 v[100:101], v105, s[24:27], 0 offen         ; e0540000 80466469
	buffer_load_b64 v[102:103], v104, s[24:27], 0 offen         ; e0540000 80466668
	buffer_load_b64 v[144:145], v108, s[24:27], 0 offen         ; e0540000 8046906c
	buffer_load_b64 v[146:147], v107, s[24:27], 0 offen         ; e0540000 8046926b
	buffer_load_b64 v[104:105], v111, s[24:27], 0 offen         ; e0540000 8046686f
	buffer_load_b64 v[106:107], v110, s[24:27], 0 offen         ; e0540000 80466a6e
	buffer_load_b64 v[108:109], v130, s[24:27], 0 offen         ; e0540000 80466c82
	buffer_load_b64 v[110:111], v129, s[24:27], 0 offen         ; e0540000 80466e81
	buffer_load_b64 v[128:129], v133, s[24:27], 0 offen         ; e0540000 80468085
	buffer_load_b64 v[130:131], v132, s[24:27], 0 offen         ; e0540000 80468284
	buffer_load_b64 v[148:149], v136, s[24:27], 0 offen         ; e0540000 80469488
	buffer_load_b64 v[150:151], v135, s[24:27], 0 offen         ; e0540000 80469687
	buffer_load_b64 v[132:133], v139, s[24:27], 0 offen         ; e0540000 8046848b
	buffer_load_b64 v[134:135], v138, s[24:27], 0 offen         ; e0540000 8046868a
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v25, 5, v25, v24                              ; d60b0019 04623285
	v_mad_u32_u24 v41, 9, v42, v41                              ; d60b0029 04a65489
	v_mad_u32_u24 v60, 9, v61, v60                              ; d60b003c 04f27a89
	v_mad_u32_u24 v23, 9, v49, v23                              ; d60b0017 045e6289
	v_mad_u32_u24 v72, 9, v73, v72                              ; d60b0048 05229289
	v_lshl_or_b32 v152, v18, 16, v18                            ; d6560098 04492112
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v137, v7, v18                                 ; 37122507
	v_lshl_or_b32 v153, v22, 16, v22                            ; d6560099 04592116
	v_lshl_or_b32 v154, v36, 16, v36                            ; d656009a 04912124
	v_lshl_or_b32 v155, v40, 16, v40                            ; d656009b 04a12128
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v139, v9, v22                                 ; 37162d09
	v_lshl_or_b32 v156, v87, 16, v87                            ; d656009c 055d2157
	v_lshl_or_b32 v157, v91, 16, v91                            ; d656009d 056d215b
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_lshlrev_b32_e32 v25, 4, v25                               ; 30323284
	v_lshl_or_b32 v158, v95, 16, v95                            ; d656009e 057d215f
	v_lshlrev_b32_e32 v41, 4, v41                               ; 30525284
	v_lshlrev_b32_e32 v60, 4, v60                               ; 30787884
	v_lshlrev_b32_e32 v23, 4, v23                               ; 302e2e84
	v_lshlrev_b32_e32 v72, 4, v72                               ; 30909084
	v_and_b32_e32 v136, v6, v152                                ; 37113106
	v_and_b32_e32 v138, v8, v153                                ; 37153308
	ds_store_b128 v2, v[136:139]                                ; db7c0000 00008802
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v137, v13, v36                                ; 3712490d
	v_mbcnt_lo_u32_b32 v160, -1, 0                              ; d71f00a0 000100c1
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v139, v21, v40                                ; 37165115
	v_and_b32_e32 v136, v12, v154                               ; 3711350c
	v_lshl_or_b32 v159, v99, 16, v99                            ; d656009f 058d2163
	v_and_b32_e32 v138, v20, v155                               ; 37153714
	s_bfe_u32 s49, s13, 0x40015                                 ; 9331ff0d 00040015
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	v_lshl_or_b32 v165, v115, 16, v115                          ; d65600a5 05cd2173
	v_and_b32_e32 v161, 15, v160                                ; 3743408f
	v_lshl_or_b32 v166, v119, 16, v119                          ; d65600a6 05dd2177
	s_mul_i32 s50, s49, 0xa00                                   ; 9632ff31 00000a00
	v_lshl_or_b32 v167, v123, 16, v123                          ; d65600a7 05ed217b
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_mad_u32_u24 v162, 0x50, v161, s50                         ; d60b00a2 00cb42ff 00000050
	v_lshlrev_b32_e32 v163, 1, v161                             ; 31474281
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c9
	s_lshr_b32 s51, s13, 3                                      ; 8533830d
	s_add_u32 s52, s13, 16                                      ; 8034900d
	v_lshl_add_u32 v164, s51, 4, v163                           ; d64600a4 068d0833
	s_lshr_b32 s53, s52, 3                                      ; 85358334
	v_lshl_add_u32 v163, s53, 4, v163                           ; d64600a3 068d0835
	ds_store_b128 v25, v[136:139]                               ; db7c0000 00008819
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v41, v[28:31] offset:5120                     ; db7c1400 00001c29
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v23, v[56:59] offset:5120                     ; db7c1400 00003817
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v60, v[68:71] offset:5120                     ; db7c1400 0000443c
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v72, v[80:83] offset:5120                     ; db7c1400 00005048
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[168:169], v162                                ; d9d80000 a80000a2
	ds_load_b64 v[170:171], v162 offset:8                       ; d9d80008 aa0000a2
	ds_load_b64 v[172:173], v162 offset:16                      ; d9d80010 ac0000a2
	ds_load_b64 v[174:175], v162 offset:24                      ; d9d80018 ae0000a2
	ds_load_b64 v[176:177], v162 offset:1280                    ; d9d80500 b00000a2
	ds_load_b64 v[178:179], v162 offset:1288                    ; d9d80508 b20000a2
	ds_load_b64 v[180:181], v162 offset:1296                    ; d9d80510 b40000a2
	ds_load_b64 v[182:183], v162 offset:1304                    ; d9d80518 b60000a2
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
	v_add_nc_u32_e32 v191, 24, v11                              ; 4b7e1698
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e64 v192, v191, 1 clamp                        ; d52580c0 000103bf
	v_mul_hi_u32 v192, v192, s15                                ; d72d00c0 00001fc0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v192, 1, v192                             ; 33818081
	v_mul_lo_u32 v193, 7, v192                                  ; d72c00c1 00038087
	v_add_nc_u32_e32 v192, v5, v192                             ; 4b818105
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_cmp_gt_u32_e64 s54, s9, v192                              ; d44c0036 00038009
	v_sub_nc_u32_e32 v193, v191, v193                           ; 4d8383bf
	v_add_nc_u32_e32 v193, v3, v193                             ; 4b838303
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v193                           ; 7c998208
	s_and_b32 s54, s54, vcc_lo                                  ; 8b366a36
	v_cmp_gt_u32_e32 vcc_lo, 49, v191                           ; 7c997eb1
	s_and_b32 vcc_lo, s54, vcc_lo                               ; 8b6a6a36
	v_dual_cndmask_b32 v16, 0, v192 :: v_dual_cndmask_b32 v15, 0, v193 ; ca538080 100f8280
	image_load v[6:7], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008060f
	ds_load_u16_d16 v191, v164 offset:7136                      ; da981be0 bf0000a4
	ds_load_u16_d16_hi v191, v164 offset:7280                   ; da9c1c70 bf0000a4
	v_add_nc_u32_e32 v195, 25, v11                              ; 4b861699
	v_cndmask_b32_e32 v194, 0, v14, vcc_lo                      ; 03841c80
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e64 v196, v195, 1 clamp                        ; d52580c4 000103c3
	v_mul_hi_u32 v196, v196, s15                                ; d72d00c4 00001fc4
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v196, 1, v196                             ; 33898881
	v_mul_lo_u32 v197, 7, v196                                  ; d72c00c5 00038887
	v_add_nc_u32_e32 v196, v5, v196                             ; 4b898905
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_cmp_gt_u32_e64 s55, s9, v196                              ; d44c0037 00038809
	v_sub_nc_u32_e32 v197, v195, v197                           ; 4d8b8bc3
	v_add_nc_u32_e32 v197, v3, v197                             ; 4b8b8b03
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v197                           ; 7c998a08
	s_and_b32 s55, s55, vcc_lo                                  ; 8b376a37
	v_cmp_gt_u32_e32 vcc_lo, 49, v195                           ; 7c9986b1
	s_and_b32 vcc_lo, s55, vcc_lo                               ; 8b6a6a37
	v_dual_cndmask_b32 v16, 0, v196 :: v_dual_cndmask_b32 v15, 0, v197 ; ca538880 100f8a80
	image_load v[8:9], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008080f
	ds_load_u16_d16 v200, v163 offset:5120                      ; da981400 c80000a3
	ds_load_u16_d16_hi v200, v163 offset:5264                   ; da9c1490 c80000a3
	v_add_nc_u32_e32 v199, 24, v33                              ; 4b8e4298
	v_cndmask_b32_e32 v198, 0, v14, vcc_lo                      ; 038c1c80
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e64 v201, v199, 1 clamp                        ; d52580c9 000103c7
	v_mul_hi_u32 v201, v201, s15                                ; d72d00c9 00001fc9
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v201, 1, v201                             ; 33939281
	v_mul_lo_u32 v202, 7, v201                                  ; d72c00ca 00039287
	v_add_nc_u32_e32 v201, v27, v201                            ; 4b93931b
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_cmp_gt_u32_e64 s56, s9, v201                              ; d44c0038 00039209
	v_sub_nc_u32_e32 v202, v199, v202                           ; 4d9595c7
	v_add_nc_u32_e32 v202, v26, v202                            ; 4b95951a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v202                           ; 7c999408
	s_and_b32 s56, s56, vcc_lo                                  ; 8b386a38
	v_cmp_gt_u32_e32 vcc_lo, 49, v199                           ; 7c998eb1
	s_and_b32 vcc_lo, s56, vcc_lo                               ; 8b6a6a38
	v_dual_cndmask_b32 v15, 0, v202 :: v_dual_cndmask_b32 v16, 0, v201 ; ca539480 0f119280
	image_load v[12:13], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080c0f
	ds_load_u16_d16 v201, v163 offset:5408                      ; da981520 c90000a3
	ds_load_u16_d16_hi v201, v163 offset:5552                   ; da9c15b0 c90000a3
	v_add_nc_u32_e32 v204, 25, v33                              ; 4b984299
	v_cndmask_b32_e32 v203, 0, v14, vcc_lo                      ; 03961c80
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e64 v205, v204, 1 clamp                        ; d52580cd 000103cc
	v_mul_hi_u32 v205, v205, s15                                ; d72d00cd 00001fcd
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v205, 1, v205                             ; 339b9a81
	v_mul_lo_u32 v206, 7, v205                                  ; d72c00ce 00039a87
	v_add_nc_u32_e32 v205, v27, v205                            ; 4b9b9b1b
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_cmp_gt_u32_e64 s57, s9, v205                              ; d44c0039 00039a09
	v_sub_nc_u32_e32 v206, v204, v206                           ; 4d9d9dcc
	v_add_nc_u32_e32 v206, v26, v206                            ; 4b9d9d1a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v206                           ; 7c999c08
	s_and_b32 s57, s57, vcc_lo                                  ; 8b396a39
	v_cmp_gt_u32_e32 vcc_lo, 49, v204                           ; 7c9998b1
	s_and_b32 vcc_lo, s57, vcc_lo                               ; 8b6a6a39
	v_dual_cndmask_b32 v16, 0, v205 :: v_dual_cndmask_b32 v15, 0, v206 ; ca539a80 100f9c80
	image_load v[18:19], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008120f
	v_cndmask_b32_e32 v207, 0, v14, vcc_lo                      ; 039e1c80
	ds_load_u16_d16 v202, v163 offset:5696                      ; da981640 ca0000a3
	ds_load_u16_d16_hi v202, v163 offset:5840                   ; da9c16d0 ca0000a3
	ds_load_u16_d16 v211, v163 offset:5984                      ; da981760 d30000a3
	ds_load_u16_d16_hi v211, v163 offset:6128                   ; da9c17f0 d30000a3
	ds_load_u16_d16 v204, v163 offset:6272                      ; da981880 cc0000a3
	ds_load_u16_d16_hi v204, v163 offset:6416                   ; da9c1910 cc0000a3
	ds_load_u16_d16 v205, v163 offset:6560                      ; da9819a0 cd0000a3
	ds_load_u16_d16_hi v205, v163 offset:6704                   ; da9c1a30 cd0000a3
	ds_load_u16_d16 v206, v163 offset:6848                      ; da981ac0 ce0000a3
	ds_load_u16_d16_hi v206, v163 offset:6992                   ; da9c1b50 ce0000a3
	ds_load_u16_d16 v215, v163 offset:7136                      ; da981be0 d70000a3
	ds_load_u16_d16_hi v215, v163 offset:7280                   ; da9c1c70 d70000a3
	ds_load_b64 v[216:217], v162 offset:32                      ; d9d80020 d80000a2
	ds_load_b64 v[218:219], v162 offset:40                      ; d9d80028 da0000a2
	ds_load_b64 v[220:221], v162 offset:48                      ; d9d80030 dc0000a2
	ds_load_b64 v[222:223], v162 offset:56                      ; d9d80038 de0000a2
	ds_load_b64 v[224:225], v162 offset:1312                    ; d9d80520 e00000a2
	ds_load_b64 v[226:227], v162 offset:1320                    ; d9d80528 e20000a2
	ds_load_b64 v[228:229], v162 offset:1328                    ; d9d80530 e40000a2
	ds_load_b64 v[230:231], v162 offset:1336                    ; d9d80538 e60000a2
	ds_load_u16_d16 v232, v164 offset:7424                      ; da981d00 e80000a4
	ds_load_u16_d16_hi v232, v164 offset:7568                   ; da9c1d90 e80000a4
	ds_load_u16_d16 v233, v164 offset:7712                      ; da981e20 e90000a4
	ds_load_u16_d16_hi v233, v164 offset:7856                   ; da9c1eb0 e90000a4
	ds_load_u16_d16 v234, v164 offset:8000                      ; da981f40 ea0000a4
	ds_load_u16_d16_hi v234, v164 offset:8144                   ; da9c1fd0 ea0000a4
	ds_load_u16_d16 v235, v164 offset:8288                      ; da982060 eb0000a4
	ds_load_u16_d16_hi v235, v164 offset:8432                   ; da9c20f0 eb0000a4
	ds_load_u16_d16 v236, v164 offset:8576                      ; da982180 ec0000a4
	ds_load_u16_d16_hi v236, v164 offset:8720                   ; da9c2210 ec0000a4
	ds_load_u16_d16 v237, v164 offset:8864                      ; da9822a0 ed0000a4
	ds_load_u16_d16_hi v237, v164 offset:9008                   ; da9c2330 ed0000a4
	ds_load_u16_d16 v238, v164 offset:9152                      ; da9823c0 ee0000a4
	ds_load_u16_d16_hi v238, v164 offset:9296                   ; da9c2450 ee0000a4
	ds_load_u16_d16 v239, v164 offset:9440                      ; da9824e0 ef0000a4
	ds_load_u16_d16_hi v239, v164 offset:9584                   ; da9c2570 ef0000a4
	ds_load_u16_d16 v240, v163 offset:7424                      ; da981d00 f00000a3
	ds_load_u16_d16_hi v240, v163 offset:7568                   ; da9c1d90 f00000a3
	ds_load_u16_d16 v241, v163 offset:7712                      ; da981e20 f10000a3
	ds_load_u16_d16_hi v241, v163 offset:7856                   ; da9c1eb0 f10000a3
	ds_load_u16_d16 v242, v163 offset:8000                      ; da981f40 f20000a3
	ds_load_u16_d16_hi v242, v163 offset:8144                   ; da9c1fd0 f20000a3
	ds_load_u16_d16 v243, v163 offset:8288                      ; da982060 f30000a3
	ds_load_u16_d16_hi v243, v163 offset:8432                   ; da9c20f0 f30000a3
	ds_load_u16_d16 v244, v163 offset:8576                      ; da982180 f40000a3
	ds_load_u16_d16_hi v244, v163 offset:8720                   ; da9c2210 f40000a3
	ds_load_u16_d16 v245, v163 offset:8864                      ; da9822a0 f50000a3
	ds_load_u16_d16_hi v245, v163 offset:9008                   ; da9c2330 f50000a3
	ds_load_u16_d16 v246, v163 offset:9152                      ; da9823c0 f60000a3
	ds_load_u16_d16_hi v246, v163 offset:9296                   ; da9c2450 f60000a3
	ds_load_u16_d16 v247, v163 offset:9440                      ; da9824e0 f70000a3
	ds_load_u16_d16_hi v247, v163 offset:9584                   ; da9c2570 f70000a3
	v_mov_b32_e32 v4, v119                                      ; 7e080377
	s_waitcnt vmcnt(27)                                         ; bf896ff7
	v_and_b32_e32 v29, v35, v87                                 ; 363aaf23
	v_and_b32_e32 v28, v34, v156                                ; 36393922
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	v_dual_mov_b32 v1, v115 :: v_dual_and_b32 v30, v38, v157    ; ca240173 011f3b26
	v_and_b32_e32 v31, v39, v91                                 ; 363eb727
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[168:175], v[184:191], 0 ; cc4040f8 1a0371a8
	v_wmma_f32_16x16x16_f16 v[112:119], v[176:183], v[184:191], 0 ; cc404070 1a0371b0
	ds_store_b128 v2, v[28:31] offset:2560                      ; db7c0a00 00001c02
	v_dual_mov_b32 v15, v207 :: v_dual_add_nc_u32 v10, 0, v203  ; ca2001cf 0f0b9680
	s_waitcnt vmcnt(25) lgkmcnt(49)                             ; bf896717
	v_dual_mov_b32 v203, v211 :: v_dual_and_b32 v28, v54, v158  ; ca2401d3 cb1d3d36
	s_waitcnt vmcnt(24) lgkmcnt(41)                             ; bf896297
	v_dual_mov_b32 v207, v215 :: v_dual_and_b32 v30, v66, v159  ; ca2401d7 cf1f3f42
	v_and_b32_e32 v29, v55, v95                                 ; 363abf37
	v_and_b32_e32 v31, v67, v99                                 ; 363ec743
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_wmma_f32_16x16x16_f16 v[184:191], v[168:175], v[200:207], 0 ; cc4040b8 1a0391a8
	v_wmma_f32_16x16x16_f16 v[168:175], v[176:183], v[200:207], 0 ; cc4040a8 1a0391b0
	ds_store_b128 v25, v[28:31] offset:2560                     ; db7c0a00 00001c19
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v41, v[140:143] offset:9728                   ; db7c2600 00008c29
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v23, v[100:103] offset:9728                   ; db7c2600 00006417
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v60, v[144:147] offset:9728                   ; db7c2600 0000903c
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v72, v[104:107] offset:9728                   ; db7c2600 00006848
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[96:97], v162 offset:2560                      ; d9d80a00 600000a2
	ds_load_b64 v[98:99], v162 offset:2568                      ; d9d80a08 620000a2
	ds_load_b64 v[100:101], v162 offset:2576                    ; d9d80a10 640000a2
	ds_load_b64 v[102:103], v162 offset:2584                    ; d9d80a18 660000a2
	ds_load_b64 v[136:137], v162 offset:3840                    ; d9d80f00 880000a2
	ds_load_b64 v[138:139], v162 offset:3848                    ; d9d80f08 8a0000a2
	ds_load_b64 v[140:141], v162 offset:3856                    ; d9d80f10 8c0000a2
	ds_load_b64 v[142:143], v162 offset:3864                    ; d9d80f18 8e0000a2
	ds_load_u16_d16 v152, v164 offset:9728                      ; da982600 980000a4
	ds_load_u16_d16_hi v152, v164 offset:9872                   ; da9c2690 980000a4
	ds_load_u16_d16 v153, v164 offset:10016                     ; da982720 990000a4
	ds_load_u16_d16_hi v153, v164 offset:10160                  ; da9c27b0 990000a4
	ds_load_u16_d16 v154, v164 offset:10304                     ; da982840 9a0000a4
	ds_load_u16_d16_hi v154, v164 offset:10448                  ; da9c28d0 9a0000a4
	ds_load_u16_d16 v155, v164 offset:10592                     ; da982960 9b0000a4
	ds_load_u16_d16_hi v155, v164 offset:10736                  ; da9c29f0 9b0000a4
	ds_load_u16_d16 v156, v164 offset:10880                     ; da982a80 9c0000a4
	ds_load_u16_d16_hi v156, v164 offset:11024                  ; da9c2b10 9c0000a4
	ds_load_u16_d16 v157, v164 offset:11168                     ; da982ba0 9d0000a4
	ds_load_u16_d16_hi v157, v164 offset:11312                  ; da9c2c30 9d0000a4
	ds_load_u16_d16 v158, v164 offset:11456                     ; da982cc0 9e0000a4
	ds_load_u16_d16_hi v158, v164 offset:11600                  ; da9c2d50 9e0000a4
	ds_load_u16_d16 v159, v164 offset:11744                     ; da982de0 9f0000a4
	ds_load_u16_d16_hi v159, v164 offset:11888                  ; da9c2e70 9f0000a4
	ds_load_u16_d16 v176, v163 offset:9728                      ; da982600 b00000a3
	ds_load_u16_d16_hi v176, v163 offset:9872                   ; da9c2690 b00000a3
	ds_load_u16_d16 v177, v163 offset:10016                     ; da982720 b10000a3
	ds_load_u16_d16_hi v177, v163 offset:10160                  ; da9c27b0 b10000a3
	ds_load_u16_d16 v178, v163 offset:10304                     ; da982840 b20000a3
	ds_load_u16_d16_hi v178, v163 offset:10448                  ; da9c28d0 b20000a3
	ds_load_u16_d16 v179, v163 offset:10592                     ; da982960 b30000a3
	ds_load_u16_d16_hi v179, v163 offset:10736                  ; da9c29f0 b30000a3
	ds_load_u16_d16 v180, v163 offset:10880                     ; da982a80 b40000a3
	ds_load_u16_d16_hi v180, v163 offset:11024                  ; da9c2b10 b40000a3
	ds_load_u16_d16 v181, v163 offset:11168                     ; da982ba0 b50000a3
	ds_load_u16_d16_hi v181, v163 offset:11312                  ; da9c2c30 b50000a3
	ds_load_u16_d16 v182, v163 offset:11456                     ; da982cc0 b60000a3
	ds_load_u16_d16_hi v182, v163 offset:11600                  ; da9c2d50 b60000a3
	ds_load_u16_d16 v183, v163 offset:11744                     ; da982de0 b70000a3
	ds_load_u16_d16_hi v183, v163 offset:11888                  ; da9c2e70 b70000a3
	ds_load_b64 v[200:201], v162 offset:2592                    ; d9d80a20 c80000a2
	ds_load_b64 v[202:203], v162 offset:2600                    ; d9d80a28 ca0000a2
	ds_load_b64 v[204:205], v162 offset:2608                    ; d9d80a30 cc0000a2
	ds_load_b64 v[206:207], v162 offset:2616                    ; d9d80a38 ce0000a2
	ds_load_b64 v[208:209], v162 offset:3872                    ; d9d80f20 d00000a2
	ds_load_b64 v[210:211], v162 offset:3880                    ; d9d80f28 d20000a2
	ds_load_b64 v[212:213], v162 offset:3888                    ; d9d80f30 d40000a2
	ds_load_b64 v[214:215], v162 offset:3896                    ; d9d80f38 d60000a2
	ds_load_u16_d16 v16, v164 offset:12032                      ; da982f00 100000a4
	ds_load_u16_d16_hi v16, v164 offset:12176                   ; da9c2f90 100000a4
	ds_load_u16_d16 v20, v164 offset:12320                      ; da983020 140000a4
	ds_load_u16_d16_hi v20, v164 offset:12464                   ; da9c30b0 140000a4
	ds_load_u16_d16 v21, v164 offset:12608                      ; da983140 150000a4
	ds_load_u16_d16_hi v21, v164 offset:12752                   ; da9c31d0 150000a4
	ds_load_u16_d16 v22, v164 offset:12896                      ; da983260 160000a4
	ds_load_u16_d16_hi v22, v164 offset:13040                   ; da9c32f0 160000a4
	ds_load_u16_d16 v24, v164 offset:13184                      ; da983380 180000a4
	ds_load_u16_d16_hi v24, v164 offset:13328                   ; da9c3410 180000a4
	ds_load_u16_d16 v28, v164 offset:13472                      ; da9834a0 1c0000a4
	ds_load_u16_d16_hi v28, v164 offset:13616                   ; da9c3530 1c0000a4
	ds_load_u16_d16 v29, v164 offset:13760                      ; da9835c0 1d0000a4
	ds_load_u16_d16_hi v29, v164 offset:13904                   ; da9c3650 1d0000a4
	ds_load_u16_d16 v30, v164 offset:14048                      ; da9836e0 1e0000a4
	ds_load_u16_d16_hi v30, v164 offset:14192                   ; da9c3770 1e0000a4
	ds_load_u16_d16 v31, v163 offset:12032                      ; da982f00 1f0000a3
	ds_load_u16_d16_hi v31, v163 offset:12176                   ; da9c2f90 1f0000a3
	ds_load_u16_d16 v32, v163 offset:12320                      ; da983020 200000a3
	ds_load_u16_d16_hi v32, v163 offset:12464                   ; da9c30b0 200000a3
	ds_load_u16_d16 v34, v163 offset:12608                      ; da983140 220000a3
	ds_load_u16_d16_hi v34, v163 offset:12752                   ; da9c31d0 220000a3
	ds_load_u16_d16 v35, v163 offset:12896                      ; da983260 230000a3
	ds_load_u16_d16_hi v35, v163 offset:13040                   ; da9c32f0 230000a3
	ds_load_u16_d16 v36, v163 offset:13184                      ; da983380 240000a3
	ds_load_u16_d16_hi v36, v163 offset:13328                   ; da9c3410 240000a3
	ds_load_u16_d16 v37, v163 offset:13472                      ; da9834a0 250000a3
	ds_load_u16_d16_hi v37, v163 offset:13616                   ; da9c3530 250000a3
	ds_load_u16_d16 v38, v163 offset:13760                      ; da9835c0 260000a3
	ds_load_u16_d16_hi v38, v163 offset:13904                   ; da9c3650 260000a3
	ds_load_u16_d16 v39, v163 offset:14048                      ; da9836e0 270000a3
	ds_load_u16_d16_hi v39, v163 offset:14192                   ; da9c3770 270000a3
	s_movk_i32 s58, 0x60                                        ; b03a0060
	v_add_nc_u32_e32 v62, 32, v11                               ; 4a7c16a0
	v_lshl_or_b32 v40, v127, 16, v127                           ; d6560028 05fd217f
	v_add_nc_u32_e32 v48, s58, v49                              ; 4a60623a
	v_add_nc_u32_e32 v43, s58, v42                              ; 4a56543a
	v_add_nc_u32_e32 v57, s58, v73                              ; 4a72923a
	v_add_nc_u32_e32 v54, s58, v61                              ; 4a6c7a3a
	v_add_nc_u32_e64 v64, v62, 1 clamp                          ; d5258040 0001033e
	v_lshrrev_b32_e32 v50, 2, v48                               ; 32646082
	v_and_b32_e32 v48, 3, v48                                   ; 36606083
	v_lshrrev_b32_e32 v45, 2, v43                               ; 325a5682
	v_and_b32_e32 v43, 3, v43                                   ; 36565683
	v_lshrrev_b32_e32 v55, 2, v54                               ; 326e6c82
	v_and_b32_e32 v54, 3, v54                                   ; 366c6c83
	v_mul_hi_u32 v64, v64, s15                                  ; d72d0040 00001f40
	v_mul_lo_u32 v50, v50, s18                                  ; d72c0032 00002532
	v_mul_lo_u32 v45, v45, s18                                  ; d72c002d 0000252d
	v_wmma_f32_16x16x16_f16 v[248:255], v[216:223], v[232:239], v[248:255] ; cc4040f8 1fe3d1d8
	v_wmma_f32_16x16x16_f16 v[112:119], v[224:231], v[232:239], v[112:119] ; cc404070 1dc3d1e0
	v_mul_lo_u32 v55, v55, s18                                  ; d72c0037 00002537
	v_lshrrev_b32_e32 v64, 1, v64                               ; 32808081
	v_add_lshl_u32 v52, v50, v53, 2                             ; d6470034 020a6b32
	v_add_lshl_u32 v50, v50, v51, 2                             ; d6470032 020a6732
	v_add_lshl_u32 v47, v45, v46, 2                             ; d647002f 020a5d2d
	v_add_lshl_u32 v45, v45, v44, 2                             ; d647002d 020a592d
	v_lshrrev_b32_e32 v58, 2, v57                               ; 32747282
	v_mul_lo_u32 v66, 7, v64                                    ; d72c0042 00028087
	v_add_nc_u32_e32 v64, v5, v64                               ; 4a808105
	v_add_lshl_u32 v52, v52, v48, 3                             ; d6470034 020e6134
	v_add_lshl_u32 v50, v50, v48, 3                             ; d6470032 020e6132
	v_add_lshl_u32 v56, v55, v65, 2                             ; d6470038 020a8337
	v_add_lshl_u32 v55, v55, v63, 2                             ; d6470037 020a7f37
	v_add_lshl_u32 v47, v47, v43, 3                             ; d647002f 020e572f
	v_add_lshl_u32 v45, v45, v43, 3                             ; d647002d 020e572d
	v_mul_lo_u32 v58, v58, s18                                  ; d72c003a 0000253a
	v_add_nc_u32_e32 v68, 33, v11                               ; 4a8816a1
	v_cmp_gt_u32_e64 s59, s9, v64                               ; d44c003b 00028009
	v_sub_nc_u32_e32 v66, v62, v66                              ; 4c84853e
	v_add_lshl_u32 v56, v56, v54, 3                             ; d6470038 020e6d38
	v_add_lshl_u32 v55, v55, v54, 3                             ; d6470037 020e6d37
	v_add_nc_u32_e64 v69, v68, 1 clamp                          ; d5258045 00010344
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_add_nc_u32_e32 v66, v3, v66                               ; 4a848503
	v_add_lshl_u32 v59, v58, v77, 2                             ; d647003b 020a9b3a
	v_add_lshl_u32 v58, v58, v75, 2                             ; d647003a 020a973a
	v_mul_hi_u32 v69, v69, s15                                  ; d72d0045 00001f45
	v_cmp_gt_u32_e32 vcc_lo, s8, v66                            ; 7c988408
	s_and_b32 s59, s59, vcc_lo                                  ; 8b3b6a3b
	v_cmp_gt_u32_e32 vcc_lo, 49, v62                            ; 7c987cb1
	v_lshrrev_b32_e32 v69, 1, v69                               ; 328a8a81
	v_add_nc_u32_e32 v74, 32, v33                               ; 4a9442a0
	s_and_b32 vcc_lo, s59, vcc_lo                               ; 8b6a6a3b
	v_mul_lo_u32 v70, 7, v69                                    ; d72c0046 00028a87
	v_add_nc_u32_e64 v76, v74, 1 clamp                          ; d525804c 0001034a
	v_dual_cndmask_b32 v66, 0, v66 :: v_dual_and_b32 v57, 3, v57 ; ca648480 42387283
	v_dual_cndmask_b32 v64, 0, v64 :: v_dual_add_nc_u32 v69, v5, v69 ; ca608080 40448b05
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870153
	v_mul_hi_u32 v76, v76, s15                                  ; d72d004c 00001f4c
	v_add_lshl_u32 v58, v58, v57, 3                             ; d647003a 020e733a
	v_add_lshl_u32 v59, v59, v57, 3                             ; d647003b 020e733b
	v_sub_nc_u32_e32 v70, v68, v70                              ; 4c8c8d44
	v_cmp_gt_u32_e64 s60, s9, v69                               ; d44c003c 00028a09
	v_dual_cndmask_b32 v67, 0, v14 :: v_dual_add_nc_u32 v70, v70, v3 ; ca601c80 43460746
	v_lshrrev_b32_e32 v76, 1, v76                               ; 32989881
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_2) ; bf870142
	v_cmp_gt_u32_e32 vcc_lo, s8, v70                            ; 7c988c08
	v_mul_lo_u32 v80, 7, v76                                    ; d72c0050 00029887
	s_and_b32 s60, s60, vcc_lo                                  ; 8b3c6a3c
	v_cmp_gt_u32_e32 vcc_lo, 49, v68                            ; 7c9888b1
	v_sub_nc_u32_e32 v80, v74, v80                              ; 4ca0a14a
	s_and_b32 vcc_lo, s60, vcc_lo                               ; 8b6a6a3c
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870139
	v_cndmask_b32_e32 v70, 0, v70, vcc_lo                       ; 028c8c80
	v_dual_cndmask_b32 v69, 0, v69 :: v_dual_add_nc_u32 v76, v27, v76 ; ca608a80 454c991b
	v_dual_cndmask_b32 v71, 0, v14 :: v_dual_add_nc_u32 v80, v26, v80 ; ca601c80 4750a11a
	v_cmp_gt_u32_e64 s61, s9, v76                               ; d44c003d 00029809
	v_cmp_gt_u32_e32 vcc_lo, s8, v80                            ; 7c98a008
	s_and_b32 s61, s61, vcc_lo                                  ; 8b3d6a3d
	v_cmp_gt_u32_e32 vcc_lo, 49, v74                            ; 7c9894b1
	s_and_b32 vcc_lo, s61, vcc_lo                               ; 8b6a6a3d
	v_wmma_f32_16x16x16_f16 v[184:191], v[216:223], v[240:247], v[184:191] ; cc4040b8 1ee3e1d8
	v_cndmask_b32_e32 v80, 0, v80, vcc_lo                       ; 02a0a080
	v_dual_cndmask_b32 v81, 0, v14 :: v_dual_add_nc_u32 v82, 33, v33 ; ca601c80 515242a1
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e64 v83, v82, 1 clamp                          ; d5258053 00010352
	v_mul_hi_u32 v83, v83, s15                                  ; d72d0053 00001f53
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v83, 1, v83                               ; 32a6a681
	v_mul_lo_u32 v86, 7, v83                                    ; d72c0056 0002a687
	v_dual_cndmask_b32 v76, 0, v76 :: v_dual_add_nc_u32 v83, v27, v83 ; ca609880 4c52a71b
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_cmp_gt_u32_e64 s62, s9, v83                               ; d44c003e 0002a609
	v_sub_nc_u32_e32 v86, v82, v86                              ; 4cacad52
	v_add_nc_u32_e32 v86, v26, v86                              ; 4aacad1a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v86                            ; 7c98ac08
	s_and_b32 s62, s62, vcc_lo                                  ; 8b3e6a3e
	v_cmp_gt_u32_e32 vcc_lo, 49, v82                            ; 7c98a4b1
	s_and_b32 vcc_lo, s62, vcc_lo                               ; 8b6a6a3e
	v_dual_cndmask_b32 v83, 0, v83 :: v_dual_cndmask_b32 v86, 0, v86 ; ca52a680 5356ac80
	s_clause 0x3                                                ; bf850003
	image_load v[90:91], [v66, v64, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00085a42 00001140
	image_load v[68:69], [v70, v69, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00084446 00001145
	image_load v[94:95], [v80, v76, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00085e50 0000114c
	image_load v[82:83], [v86, v83, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00085256 00001153
	v_add_nc_u32_e32 v104, s31, v42                             ; 4ad0541f
	v_cndmask_b32_e32 v87, 0, v14, vcc_lo                       ; 02ae1c80
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v105, 2, v104                             ; 32d2d082
	v_and_b32_e32 v104, 3, v104                                 ; 36d0d083
	v_mul_lo_u32 v105, v105, s18                                ; d72c0069 00002569
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v106, v105, v46, 2                           ; d647006a 020a5d69
	v_add_lshl_u32 v105, v105, v44, 2                           ; d6470069 020a5969
	v_add_lshl_u32 v106, v106, v104, 3                          ; d647006a 020ed16a
	v_add_lshl_u32 v105, v105, v104, 3                          ; d6470069 020ed169
	s_clause 0x9                                                ; bf850009
	buffer_load_b64 v[144:145], v47, s[24:27], 0 offen          ; e0540000 8046902f
	buffer_load_b64 v[146:147], v45, s[24:27], 0 offen          ; e0540000 8046922d
	buffer_load_b64 v[216:217], v52, s[24:27], 0 offen          ; e0540000 8046d834
	buffer_load_b64 v[218:219], v50, s[24:27], 0 offen          ; e0540000 8046da32
	buffer_load_b64 v[220:221], v56, s[24:27], 0 offen          ; e0540000 8046dc38
	buffer_load_b64 v[222:223], v55, s[24:27], 0 offen          ; e0540000 8046de37
	buffer_load_b64 v[232:233], v59, s[24:27], 0 offen          ; e0540000 8046e83b
	buffer_load_b64 v[234:235], v58, s[24:27], 0 offen          ; e0540000 8046ea3a
	buffer_load_b64 v[56:57], v106, s[24:27], 0 offen           ; e0540000 8046386a
	buffer_load_b64 v[58:59], v105, s[24:27], 0 offen           ; e0540000 80463a69
	v_and_b32_e32 v104, v78, v165                               ; 36d14b4e
	v_and_b32_e32 v105, v79, v1                                 ; 36d2034f
	v_and_b32_e32 v106, v84, v166                               ; 36d54d54
	v_and_b32_e32 v107, v85, v4                                 ; 36d60955
	v_wmma_f32_16x16x16_f16 v[168:175], v[224:231], v[240:247], v[168:175] ; cc4040a8 1ea3e1e0
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[96:103], v[152:159], v[248:255] ; cc4040f8 1fe33160
	v_wmma_f32_16x16x16_f16 v[112:119], v[136:143], v[152:159], v[112:119] ; cc404070 1dc33188
	ds_store_b128 v2, v[104:107]                                ; db7c0000 00006802
	v_and_b32_e32 v104, v88, v167                               ; 36d14f58
	v_and_b32_e32 v105, v89, v123                               ; 36d2f759
	v_and_b32_e32 v106, v92, v40                                ; 36d4515c
	v_and_b32_e32 v107, v93, v127                               ; 36d6ff5d
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[184:191], v[96:103], v[176:183], v[184:191] ; cc4040b8 1ee36160
	v_wmma_f32_16x16x16_f16 v[168:175], v[136:143], v[176:183], v[168:175] ; cc4040a8 1ea36188
	ds_store_b128 v25, v[104:107]                               ; db7c0000 00006819
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v41, v[108:111] offset:5120                   ; db7c1400 00006c29
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	ds_store_b128 v23, v[128:131] offset:5120                   ; db7c1400 00008017
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	ds_store_b128 v60, v[148:151] offset:5120                   ; db7c1400 0000943c
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v72, v[132:135] offset:5120                   ; db7c1400 00008448
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[96:97], v162                                  ; d9d80000 600000a2
	ds_load_b64 v[98:99], v162 offset:8                         ; d9d80008 620000a2
	ds_load_b64 v[100:101], v162 offset:16                      ; d9d80010 640000a2
	ds_load_b64 v[102:103], v162 offset:24                      ; d9d80018 660000a2
	ds_load_b64 v[104:105], v162 offset:1280                    ; d9d80500 680000a2
	ds_load_b64 v[106:107], v162 offset:1288                    ; d9d80508 6a0000a2
	ds_load_b64 v[108:109], v162 offset:1296                    ; d9d80510 6c0000a2
	ds_load_b64 v[110:111], v162 offset:1304                    ; d9d80518 6e0000a2
	ds_load_u16_d16 v120, v164 offset:5120                      ; da981400 780000a4
	ds_load_u16_d16_hi v120, v164 offset:5264                   ; da9c1490 780000a4
	ds_load_u16_d16 v121, v164 offset:5408                      ; da981520 790000a4
	ds_load_u16_d16_hi v121, v164 offset:5552                   ; da9c15b0 790000a4
	ds_load_u16_d16 v122, v164 offset:5696                      ; da981640 7a0000a4
	ds_load_u16_d16_hi v122, v164 offset:5840                   ; da9c16d0 7a0000a4
	ds_load_u16_d16 v123, v164 offset:5984                      ; da981760 7b0000a4
	ds_load_u16_d16_hi v123, v164 offset:6128                   ; da9c17f0 7b0000a4
	ds_load_u16_d16 v124, v164 offset:6272                      ; da981880 7c0000a4
	ds_load_u16_d16_hi v124, v164 offset:6416                   ; da9c1910 7c0000a4
	ds_load_u16_d16 v125, v164 offset:6560                      ; da9819a0 7d0000a4
	ds_load_u16_d16_hi v125, v164 offset:6704                   ; da9c1a30 7d0000a4
	ds_load_u16_d16 v126, v164 offset:6848                      ; da981ac0 7e0000a4
	ds_load_u16_d16_hi v126, v164 offset:6992                   ; da9c1b50 7e0000a4
	ds_load_u16_d16 v127, v164 offset:7136                      ; da981be0 7f0000a4
	ds_load_u16_d16_hi v127, v164 offset:7280                   ; da9c1c70 7f0000a4
	ds_load_u16_d16 v128, v163 offset:5120                      ; da981400 800000a3
	ds_load_u16_d16_hi v128, v163 offset:5264                   ; da9c1490 800000a3
	ds_load_u16_d16 v129, v163 offset:5408                      ; da981520 810000a3
	ds_load_u16_d16_hi v129, v163 offset:5552                   ; da9c15b0 810000a3
	ds_load_u16_d16 v130, v163 offset:5696                      ; da981640 820000a3
	ds_load_u16_d16_hi v130, v163 offset:5840                   ; da9c16d0 820000a3
	ds_load_u16_d16 v131, v163 offset:5984                      ; da981760 830000a3
	ds_load_u16_d16_hi v131, v163 offset:6128                   ; da9c17f0 830000a3
	ds_load_u16_d16 v132, v163 offset:6272                      ; da981880 840000a3
	ds_load_u16_d16_hi v132, v163 offset:6416                   ; da9c1910 840000a3
	ds_load_u16_d16 v133, v163 offset:6560                      ; da9819a0 850000a3
	ds_load_u16_d16_hi v133, v163 offset:6704                   ; da9c1a30 850000a3
	ds_load_u16_d16 v134, v163 offset:6848                      ; da981ac0 860000a3
	ds_load_u16_d16_hi v134, v163 offset:6992                   ; da9c1b50 860000a3
	ds_load_u16_d16 v135, v163 offset:7136                      ; da981be0 870000a3
	ds_load_u16_d16_hi v135, v163 offset:7280                   ; da9c1c70 870000a3
	ds_load_b64 v[136:137], v162 offset:32                      ; d9d80020 880000a2
	ds_load_b64 v[138:139], v162 offset:40                      ; d9d80028 8a0000a2
	ds_load_b64 v[140:141], v162 offset:48                      ; d9d80030 8c0000a2
	ds_load_b64 v[142:143], v162 offset:56                      ; d9d80038 8e0000a2
	ds_load_b64 v[152:153], v162 offset:1312                    ; d9d80520 980000a2
	ds_load_b64 v[154:155], v162 offset:1320                    ; d9d80528 9a0000a2
	ds_load_b64 v[156:157], v162 offset:1328                    ; d9d80530 9c0000a2
	ds_load_b64 v[158:159], v162 offset:1336                    ; d9d80538 9e0000a2
	ds_load_u16_d16 v176, v164 offset:7424                      ; da981d00 b00000a4
	ds_load_u16_d16_hi v176, v164 offset:7568                   ; da9c1d90 b00000a4
	ds_load_u16_d16 v177, v164 offset:7712                      ; da981e20 b10000a4
	ds_load_u16_d16_hi v177, v164 offset:7856                   ; da9c1eb0 b10000a4
	ds_load_u16_d16 v178, v164 offset:8000                      ; da981f40 b20000a4
	ds_load_u16_d16_hi v178, v164 offset:8144                   ; da9c1fd0 b20000a4
	ds_load_u16_d16 v179, v164 offset:8288                      ; da982060 b30000a4
	ds_load_u16_d16_hi v179, v164 offset:8432                   ; da9c20f0 b30000a4
	ds_load_u16_d16 v180, v164 offset:8576                      ; da982180 b40000a4
	ds_load_u16_d16_hi v180, v164 offset:8720                   ; da9c2210 b40000a4
	ds_load_u16_d16 v181, v164 offset:8864                      ; da9822a0 b50000a4
	ds_load_u16_d16_hi v181, v164 offset:9008                   ; da9c2330 b50000a4
	ds_load_u16_d16 v182, v164 offset:9152                      ; da9823c0 b60000a4
	ds_load_u16_d16_hi v182, v164 offset:9296                   ; da9c2450 b60000a4
	ds_load_u16_d16 v183, v164 offset:9440                      ; da9824e0 b70000a4
	ds_load_u16_d16_hi v183, v164 offset:9584                   ; da9c2570 b70000a4
	ds_load_u16_d16 v224, v163 offset:7424                      ; da981d00 e00000a3
	ds_load_u16_d16_hi v224, v163 offset:7568                   ; da9c1d90 e00000a3
	ds_load_u16_d16 v225, v163 offset:7712                      ; da981e20 e10000a3
	ds_load_u16_d16_hi v225, v163 offset:7856                   ; da9c1eb0 e10000a3
	ds_load_u16_d16 v226, v163 offset:8000                      ; da981f40 e20000a3
	ds_load_u16_d16_hi v226, v163 offset:8144                   ; da9c1fd0 e20000a3
	ds_load_u16_d16 v227, v163 offset:8288                      ; da982060 e30000a3
	ds_load_u16_d16_hi v227, v163 offset:8432                   ; da9c20f0 e30000a3
	ds_load_u16_d16 v228, v163 offset:8576                      ; da982180 e40000a3
	ds_load_u16_d16_hi v228, v163 offset:8720                   ; da9c2210 e40000a3
	ds_load_u16_d16 v229, v163 offset:8864                      ; da9822a0 e50000a3
	ds_load_u16_d16_hi v229, v163 offset:9008                   ; da9c2330 e50000a3
	ds_load_u16_d16 v230, v163 offset:9152                      ; da9823c0 e60000a3
	ds_load_u16_d16_hi v230, v163 offset:9296                   ; da9c2450 e60000a3
	ds_load_u16_d16 v231, v163 offset:9440                      ; da9824e0 e70000a3
	ds_load_u16_d16_hi v231, v163 offset:9584                   ; da9c2570 e70000a3
	v_mov_b32_e32 v241, v20                                     ; 7fe20314
	v_dual_mov_b32 v243, v22 :: v_dual_add_nc_u32 v148, s31, v49 ; ca200116 f394621f
	v_add_nc_u32_e32 v195, 40, v11                              ; 4b8616a8
	v_dual_mov_b32 v240, v16 :: v_dual_add_nc_u32 v151, s31, v61 ; ca200110 f0967a1f
	v_dual_mov_b32 v244, v24 :: v_dual_add_nc_u32 v167, s31, v73 ; ca200118 f4a6921f
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshrrev_b32_e32 v149, 2, v148                             ; 332b2882
	v_dual_mov_b32 v245, v28 :: v_dual_and_b32 v148, 3, v148    ; ca24011c f5952883
	v_add_nc_u32_e64 v196, v195, 1 clamp                        ; d52580c4 000103c3
	v_lshrrev_b32_e32 v165, 2, v151                             ; 334b2e82
	v_dual_mov_b32 v242, v21 :: v_dual_and_b32 v151, 3, v151    ; ca240115 f2972e83
	v_lshrrev_b32_e32 v192, 2, v167                             ; 33814e82
	v_dual_mov_b32 v246, v29 :: v_dual_and_b32 v167, 3, v167    ; ca24011d f6a74e83
	v_mul_lo_u32 v149, v149, s18                                ; d72c0095 00002595
	v_mul_hi_u32 v196, v196, s15                                ; d72d00c4 00001fc4
	v_mul_lo_u32 v165, v165, s18                                ; d72c00a5 000025a5
	v_mul_lo_u32 v192, v192, s18                                ; d72c00c0 000025c0
	v_add_lshl_u32 v150, v149, v53, 2                           ; d6470096 020a6b95
	v_add_lshl_u32 v149, v149, v51, 2                           ; d6470095 020a6795
	v_lshrrev_b32_e32 v196, 1, v196                             ; 33898881
	v_add_lshl_u32 v166, v165, v65, 2                           ; d64700a6 020a83a5
	v_add_lshl_u32 v165, v165, v63, 2                           ; d64700a5 020a7fa5
	v_add_lshl_u32 v150, v150, v148, 3                          ; d6470096 020f2996
	v_add_lshl_u32 v149, v149, v148, 3                          ; d6470095 020f2995
	v_mul_lo_u32 v197, 7, v196                                  ; d72c00c5 00038887
	v_dual_mov_b32 v247, v30 :: v_dual_add_nc_u32 v196, v5, v196 ; ca20011e f7c58905
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_wmma_f32_16x16x16_f16 v[112:119], v[208:215], v[240:247], v[112:119] ; cc404070 1dc3e1d0
	v_wmma_f32_16x16x16_f16 v[248:255], v[200:207], v[240:247], v[248:255] ; cc4040f8 1fe3e1c8
	v_add_lshl_u32 v193, v192, v77, 2                           ; d64700c1 020a9bc0
	v_add_lshl_u32 v166, v166, v151, 3                          ; d64700a6 020f2fa6
	v_add_lshl_u32 v165, v165, v151, 3                          ; d64700a5 020f2fa5
	v_add_lshl_u32 v192, v192, v75, 2                           ; d64700c0 020a97c0
	v_cmp_gt_u32_e64 s63, s9, v196                              ; d44c003f 00038809
	v_sub_nc_u32_e32 v197, v195, v197                           ; 4d8b8bc3
	v_add_nc_u32_e32 v4, 41, v11                                ; 4a0816a9
	v_add_lshl_u32 v193, v193, v167, 3                          ; d64700c1 020f4fc1
	v_lshl_or_b32 v236, v194, 16, v194                          ; d65600ec 070921c2
	v_add_lshl_u32 v192, v192, v167, 3                          ; d64700c0 020f4fc0
	v_add_nc_u32_e32 v197, v3, v197                             ; 4b8b8b03
	v_add_nc_u32_e64 v16, v4, 1 clamp                           ; d5258010 00010304
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_2) ; bf870142
	v_cmp_gt_u32_e32 vcc_lo, s8, v197                           ; 7c998a08
	v_mul_hi_u32 v16, v16, s15                                  ; d72d0010 00001f10
	s_and_b32 s63, s63, vcc_lo                                  ; 8b3f6a3f
	v_cmp_gt_u32_e32 vcc_lo, 49, v195                           ; 7c9986b1
	v_lshrrev_b32_e32 v16, 1, v16                               ; 32202081
	s_and_b32 vcc_lo, s63, vcc_lo                               ; 8b6a6a3f
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870159
	v_dual_mov_b32 v1, v33 :: v_dual_cndmask_b32 v196, 0, v196  ; ca120121 01c58880
	v_dual_mov_b32 v32, v31 :: v_dual_mov_b32 v33, v32          ; ca10011f 20200120
	v_mul_lo_u32 v20, 7, v16                                    ; d72c0014 00022087
	v_dual_cndmask_b32 v197, 0, v197 :: v_dual_add_nc_u32 v16, v5, v16 ; ca618a80 c5102105
	v_add_nc_u32_e32 v22, 40, v1                                ; 4a2c02a8
	v_cmp_gt_u32_e64 s64, s9, v16                               ; d44c0040 00022009
	v_add_nc_u32_e64 v24, v22, 1 clamp                          ; d5258018 00010316
	v_sub_nc_u32_e32 v20, v4, v20                               ; 4c282904
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a2
	v_mul_hi_u32 v24, v24, s15                                  ; d72d0018 00001f18
	v_dual_cndmask_b32 v199, 0, v14 :: v_dual_add_nc_u32 v20, v3, v20 ; ca601c80 c7142903
	v_cmp_gt_u32_e32 vcc_lo, s8, v20                            ; 7c982808
	v_lshrrev_b32_e32 v24, 1, v24                               ; 32303081
	v_add_nc_u32_e32 v30, 41, v1                                ; 4a3c02a9
	s_and_b32 s64, s64, vcc_lo                                  ; 8b406a40
	v_cmp_gt_u32_e32 vcc_lo, 49, v4                             ; 7c9808b1
	v_mul_lo_u32 v28, 7, v24                                    ; d72c001c 00023087
	v_add_nc_u32_e64 v31, v30, 1 clamp                          ; d525801f 0001031e
	s_and_b32 vcc_lo, s64, vcc_lo                               ; 8b6a6a40
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e32 v16, 0, v16, vcc_lo                       ; 02202080
	v_cndmask_b32_e32 v20, 0, v20, vcc_lo                       ; 02282880
	v_dual_cndmask_b32 v21, 0, v14 :: v_dual_add_nc_u32 v24, v27, v24 ; ca601c80 1518311b
	v_mul_hi_u32 v31, v31, s15                                  ; d72d001f 00001f1f
	v_sub_nc_u32_e32 v28, v22, v28                              ; 4c383916
	v_cmp_gt_u32_e64 s65, s9, v24                               ; d44c0041 00023009
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_add_nc_u32_e32 v28, v26, v28                              ; 4a38391a
	v_lshrrev_b32_e32 v31, 1, v31                               ; 323e3e81
	v_cmp_gt_u32_e32 vcc_lo, s8, v28                            ; 7c983808
	v_mul_lo_u32 v40, 7, v31                                    ; d72c0028 00023e87
	s_and_b32 s65, s65, vcc_lo                                  ; 8b416a41
	v_cmp_gt_u32_e32 vcc_lo, 49, v22                            ; 7c982cb1
	s_and_b32 vcc_lo, s65, vcc_lo                               ; 8b6a6a41
	v_sub_nc_u32_e32 v40, v30, v40                              ; 4c50511e
	v_dual_cndmask_b32 v24, 0, v24 :: v_dual_add_nc_u32 v31, v27, v31 ; ca603080 181e3f1b
	v_cndmask_b32_e32 v28, 0, v28, vcc_lo                       ; 02383880
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870123
	v_dual_cndmask_b32 v29, 0, v14 :: v_dual_add_nc_u32 v40, v26, v40 ; ca601c80 1d28511a
	v_cmp_gt_u32_e64 s66, s9, v31                               ; d44c0042 00023e09
	v_cmp_gt_u32_e32 vcc_lo, s8, v40                            ; 7c985008
	s_and_b32 s66, s66, vcc_lo                                  ; 8b426a42
	v_cmp_gt_u32_e32 vcc_lo, 49, v30                            ; 7c983cb1
	s_and_b32 vcc_lo, s66, vcc_lo                               ; 8b6a6a42
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v31, 0, v31 :: v_dual_cndmask_b32 v40, 0, v40 ; ca523e80 1f285080
	s_clause 0x3                                                ; bf850003
	image_load v[54:55], [v197, v196, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 000836c5 000011c4
	image_load v[78:79], [v20, v16, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00084e14 00001110
	image_load v[84:85], [v28, v24, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008541c 00001118
	image_load v[30:31], [v40, v31, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00081e28 0000111f
	s_movk_i32 s67, 0xa0                                        ; b04300a0
	v_cndmask_b32_e32 v43, 0, v14, vcc_lo                       ; 02561c80
	v_wmma_f32_16x16x16_f16 v[184:191], v[200:207], v[32:39], v[184:191] ; cc4040b8 1ee241c8
	v_add_nc_u32_e32 v50, s67, v49                              ; 4a646243
	v_add_nc_u32_e32 v45, s67, v42                              ; 4a5a5443
	v_add_nc_u32_e32 v64, s67, v61                              ; 4a807a43
	v_add_nc_u32_e32 v74, s67, v73                              ; 4a949243
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshrrev_b32_e32 v52, 2, v50                               ; 32686482
	v_and_b32_e32 v50, 3, v50                                   ; 36646483
	v_lshrrev_b32_e32 v47, 2, v45                               ; 325e5a82
	v_and_b32_e32 v45, 3, v45                                   ; 365a5a83
	v_lshrrev_b32_e32 v66, 2, v64                               ; 32848082
	v_and_b32_e32 v64, 3, v64                                   ; 36808083
	v_lshrrev_b32_e32 v76, 2, v74                               ; 32989482
	v_and_b32_e32 v74, 3, v74                                   ; 36949483
	v_wmma_f32_16x16x16_f16 v[168:175], v[208:215], v[32:39], v[168:175] ; cc4040a8 1ea241d0
	v_mul_lo_u32 v52, v52, s18                                  ; d72c0034 00002534
	v_mul_lo_u32 v47, v47, s18                                  ; d72c002f 0000252f
	v_mul_lo_u32 v66, v66, s18                                  ; d72c0042 00002542
	v_mul_lo_u32 v76, v76, s18                                  ; d72c004c 0000254c
	v_add_lshl_u32 v62, v52, v53, 2                             ; d647003e 020a6b34
	v_add_lshl_u32 v52, v52, v51, 2                             ; d6470034 020a6734
	v_add_lshl_u32 v48, v47, v46, 2                             ; d6470030 020a5d2f
	v_add_lshl_u32 v47, v47, v44, 2                             ; d647002f 020a592f
	v_add_lshl_u32 v70, v66, v65, 2                             ; d6470046 020a8342
	v_add_lshl_u32 v66, v66, v63, 2                             ; d6470042 020a7f42
	v_add_lshl_u32 v62, v62, v50, 3                             ; d647003e 020e653e
	v_add_lshl_u32 v52, v52, v50, 3                             ; d6470034 020e6534
	v_add_lshl_u32 v80, v76, v77, 2                             ; d6470050 020a9b4c
	v_add_lshl_u32 v76, v76, v75, 2                             ; d647004c 020a974c
	v_add_lshl_u32 v48, v48, v45, 3                             ; d6470030 020e5b30
	v_add_lshl_u32 v47, v47, v45, 3                             ; d647002f 020e5b2f
	v_add_lshl_u32 v70, v70, v64, 3                             ; d6470046 020e8146
	v_add_lshl_u32 v66, v66, v64, 3                             ; d6470042 020e8142
	v_add_lshl_u32 v80, v80, v74, 3                             ; d6470050 020e9550
	v_add_lshl_u32 v76, v76, v74, 3                             ; d647004c 020e954c
	s_clause 0xd                                                ; bf85000d
	buffer_load_b64 v[32:33], v150, s[24:27], 0 offen           ; e0540000 80462096
	buffer_load_b64 v[34:35], v149, s[24:27], 0 offen           ; e0540000 80462295
	buffer_load_b64 v[36:37], v166, s[24:27], 0 offen           ; e0540000 804624a6
	buffer_load_b64 v[38:39], v165, s[24:27], 0 offen           ; e0540000 804626a5
	buffer_load_b64 v[148:149], v193, s[24:27], 0 offen         ; e0540000 804694c1
	buffer_load_b64 v[150:151], v192, s[24:27], 0 offen         ; e0540000 804696c0
	buffer_load_b64 v[200:201], v48, s[24:27], 0 offen          ; e0540000 8046c830
	buffer_load_b64 v[202:203], v47, s[24:27], 0 offen          ; e0540000 8046ca2f
	buffer_load_b64 v[204:205], v62, s[24:27], 0 offen          ; e0540000 8046cc3e
	buffer_load_b64 v[206:207], v52, s[24:27], 0 offen          ; e0540000 8046ce34
	buffer_load_b64 v[208:209], v70, s[24:27], 0 offen          ; e0540000 8046d046
	buffer_load_b64 v[210:211], v66, s[24:27], 0 offen          ; e0540000 8046d242
	buffer_load_b64 v[212:213], v80, s[24:27], 0 offen          ; e0540000 8046d450
	buffer_load_b64 v[214:215], v76, s[24:27], 0 offen          ; e0540000 8046d64c
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[96:103], v[120:127], v[248:255] ; cc4040f8 1fe2f160
	v_wmma_f32_16x16x16_f16 v[112:119], v[104:111], v[120:127], v[112:119] ; cc404070 1dc2f168
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v120, v6, v236                                ; 36f1d906
	v_and_b32_e32 v121, v7, v194                                ; 36f38507
	v_lshl_or_b32 v86, v198, 16, v198                           ; d6560056 071921c6
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v123, v9, v198                                ; 36f78d09
	v_lshl_or_b32 v88, v10, 16, v10                             ; d6560058 0429210a
	v_lshl_or_b32 v89, v15, 16, v15                             ; d6560059 043d210f
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_and_b32_e32 v122, v8, v86                                 ; 36f4ad08
	ds_store_b128 v2, v[120:123] offset:2560                    ; db7c0a00 00007802
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v121, v13, v10                                ; 36f2150d
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v123, v19, v15                                ; 36f61f13
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[184:191], v[96:103], v[128:135], v[184:191] ; cc4040b8 1ee30160
	v_wmma_f32_16x16x16_f16 v[168:175], v[104:111], v[128:135], v[168:175] ; cc4040a8 1ea30168
	v_lshl_or_b32 v92, v67, 16, v67                             ; d656005c 050d2143
	s_waitcnt lgkmcnt(17)                                       ; bf89fd17
	v_wmma_f32_16x16x16_f16 v[248:255], v[136:143], v[176:183], v[248:255] ; cc4040f8 1fe36188
	v_lshl_or_b32 v93, v71, 16, v71                             ; d656005d 051d2147
	v_and_b32_e32 v120, v12, v88                                ; 36f0b10c
	v_lshl_or_b32 v96, v81, 16, v81                             ; d6560060 05452151
	v_and_b32_e32 v122, v18, v89                                ; 36f4b312
	v_wmma_f32_16x16x16_f16 v[112:119], v[152:159], v[176:183], v[112:119] ; cc404070 1dc36198
	s_waitcnt lgkmcnt(1)                                        ; bf89fc17
	v_wmma_f32_16x16x16_f16 v[184:191], v[136:143], v[224:231], v[184:191] ; cc4040b8 1ee3c188
	v_wmma_f32_16x16x16_f16 v[168:175], v[152:159], v[224:231], v[168:175] ; cc4040a8 1ea3c198
	ds_store_b128 v25, v[120:123] offset:2560                   ; db7c0a00 00007819
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v41, v[144:147] offset:9728                   ; db7c2600 00009029
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v23, v[216:219] offset:9728                   ; db7c2600 0000d817
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	ds_store_b128 v60, v[220:223] offset:9728                   ; db7c2600 0000dc3c
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	ds_store_b128 v72, v[232:235] offset:9728                   ; db7c2600 0000e848
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[104:105], v162 offset:2560                    ; d9d80a00 680000a2
	ds_load_b64 v[106:107], v162 offset:2568                    ; d9d80a08 6a0000a2
	ds_load_b64 v[108:109], v162 offset:2576                    ; d9d80a10 6c0000a2
	ds_load_b64 v[110:111], v162 offset:2584                    ; d9d80a18 6e0000a2
	ds_load_b64 v[120:121], v162 offset:3840                    ; d9d80f00 780000a2
	ds_load_b64 v[122:123], v162 offset:3848                    ; d9d80f08 7a0000a2
	ds_load_b64 v[124:125], v162 offset:3856                    ; d9d80f10 7c0000a2
	ds_load_b64 v[126:127], v162 offset:3864                    ; d9d80f18 7e0000a2
	ds_load_u16_d16 v128, v164 offset:9728                      ; da982600 800000a4
	ds_load_u16_d16_hi v128, v164 offset:9872                   ; da9c2690 800000a4
	ds_load_u16_d16 v129, v164 offset:10016                     ; da982720 810000a4
	ds_load_u16_d16_hi v129, v164 offset:10160                  ; da9c27b0 810000a4
	ds_load_u16_d16 v130, v164 offset:10304                     ; da982840 820000a4
	ds_load_u16_d16_hi v130, v164 offset:10448                  ; da9c28d0 820000a4
	ds_load_u16_d16 v131, v164 offset:10592                     ; da982960 830000a4
	ds_load_u16_d16_hi v131, v164 offset:10736                  ; da9c29f0 830000a4
	ds_load_u16_d16 v132, v164 offset:10880                     ; da982a80 840000a4
	ds_load_u16_d16_hi v132, v164 offset:11024                  ; da9c2b10 840000a4
	ds_load_u16_d16 v133, v164 offset:11168                     ; da982ba0 850000a4
	ds_load_u16_d16_hi v133, v164 offset:11312                  ; da9c2c30 850000a4
	ds_load_u16_d16 v134, v164 offset:11456                     ; da982cc0 860000a4
	ds_load_u16_d16_hi v134, v164 offset:11600                  ; da9c2d50 860000a4
	ds_load_u16_d16 v135, v164 offset:11744                     ; da982de0 870000a4
	ds_load_u16_d16_hi v135, v164 offset:11888                  ; da9c2e70 870000a4
	ds_load_u16_d16 v136, v163 offset:9728                      ; da982600 880000a3
	ds_load_u16_d16_hi v136, v163 offset:9872                   ; da9c2690 880000a3
	v_add_nc_u32_e32 v97, 48, v11                               ; 4ac216b0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e64 v98, v97, 1 clamp                          ; d5258062 00010361
	v_mul_hi_u32 v98, v98, s15                                  ; d72d0062 00001f62
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v98, 1, v98                               ; 32c4c481
	v_mul_lo_u32 v99, 7, v98                                    ; d72c0063 0002c487
	v_add_nc_u32_e32 v98, v5, v98                               ; 4ac4c505
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_cmp_gt_u32_e64 s68, s9, v98                               ; d44c0044 0002c409
	v_sub_nc_u32_e32 v99, v97, v99                              ; 4cc6c761
	v_add_nc_u32_e32 v99, v3, v99                               ; 4ac6c703
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v99                            ; 7c98c608
	s_and_b32 s68, s68, vcc_lo                                  ; 8b446a44
	v_cmp_gt_u32_e32 vcc_lo, 49, v97                            ; 7c98c2b1
	s_and_b32 vcc_lo, s68, vcc_lo                               ; 8b6a6a44
	v_dual_cndmask_b32 v16, 0, v98 :: v_dual_cndmask_b32 v15, 0, v99 ; ca52c480 100ec680
	image_load v[6:7], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008060f
	ds_load_u16_d16 v137, v163 offset:10016                     ; da982720 890000a3
	ds_load_u16_d16_hi v137, v163 offset:10160                  ; da9c27b0 890000a3
	v_add_nc_u32_e32 v11, 49, v11                               ; 4a1616b1
	v_cndmask_b32_e32 v100, 0, v14, vcc_lo                      ; 02c81c80
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e64 v101, v11, 1 clamp                         ; d5258065 0001030b
	v_mul_hi_u32 v101, v101, s15                                ; d72d0065 00001f65
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v101, 1, v101                             ; 32caca81
	v_add_nc_u32_e32 v5, v5, v101                               ; 4a0acb05
	v_mul_lo_u32 v102, 7, v101                                  ; d72c0066 0002ca87
	v_cmp_gt_u32_e64 s69, s9, v5                                ; d44c0045 00020a09
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_sub_nc_u32_e32 v102, v11, v102                            ; 4ccccd0b
	v_add_nc_u32_e32 v3, v3, v102                               ; 4a06cd03
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v3                             ; 7c980608
	s_and_b32 s69, s69, vcc_lo                                  ; 8b456a45
	v_cmp_gt_u32_e32 vcc_lo, 49, v11                            ; 7c9816b1
	s_and_b32 vcc_lo, s69, vcc_lo                               ; 8b6a6a45
	v_dual_cndmask_b32 v15, 0, v3 :: v_dual_cndmask_b32 v16, 0, v5 ; ca520680 0f100a80
	image_load v[4:5], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008040f
	ds_load_u16_d16 v138, v163 offset:10304                     ; da982840 8a0000a3
	ds_load_u16_d16_hi v138, v163 offset:10448                  ; da9c28d0 8a0000a3
	v_add_nc_u32_e32 v139, 48, v1                               ; 4b1602b0
	v_cndmask_b32_e32 v103, 0, v14, vcc_lo                      ; 02ce1c80
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e64 v140, v139, 1 clamp                        ; d525808c 0001038b
	v_mul_hi_u32 v140, v140, s15                                ; d72d008c 00001f8c
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v140, 1, v140                             ; 33191881
	v_mul_lo_u32 v141, 7, v140                                  ; d72c008d 00031887
	v_add_nc_u32_e32 v140, v27, v140                            ; 4b19191b
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_cmp_gt_u32_e64 s70, s9, v140                              ; d44c0046 00031809
	v_sub_nc_u32_e32 v141, v139, v141                           ; 4d1b1b8b
	v_add_nc_u32_e32 v141, v26, v141                            ; 4b1b1b1a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v141                           ; 7c991a08
	s_and_b32 s70, s70, vcc_lo                                  ; 8b466a46
	v_cmp_gt_u32_e32 vcc_lo, 49, v139                           ; 7c9916b1
	s_and_b32 vcc_lo, s70, vcc_lo                               ; 8b6a6a46
	v_dual_cndmask_b32 v16, 0, v140 :: v_dual_cndmask_b32 v15, 0, v141 ; ca531880 100f1a80
	image_load v[8:9], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008080f
	ds_load_u16_d16 v139, v163 offset:10592                     ; da982960 8b0000a3
	ds_load_u16_d16_hi v139, v163 offset:10736                  ; da9c29f0 8b0000a3
	v_add_nc_u32_e32 v1, 49, v1                                 ; 4a0202b1
	v_cndmask_b32_e32 v142, 0, v14, vcc_lo                      ; 031c1c80
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e64 v143, v1, 1 clamp                          ; d525808f 00010301
	v_mul_hi_u32 v143, v143, s15                                ; d72d008f 00001f8f
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v143, 1, v143                             ; 331f1e81
	v_mul_lo_u32 v144, 7, v143                                  ; d72c0090 00031e87
	v_add_nc_u32_e32 v27, v27, v143                             ; 4a371f1b
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_cmp_gt_u32_e64 s9, s9, v27                                ; d44c0009 00023609
	v_sub_nc_u32_e32 v144, v1, v144                             ; 4d212101
	v_add_nc_u32_e32 v26, v26, v144                             ; 4a35211a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v26                            ; 7c983408
	s_and_b32 s9, s9, vcc_lo                                    ; 8b096a09
	v_cmp_gt_u32_e32 vcc_lo, 49, v1                             ; 7c9802b1
	s_and_b32 vcc_lo, s9, vcc_lo                                ; 8b6a6a09
	v_dual_cndmask_b32 v16, 0, v27 :: v_dual_cndmask_b32 v15, 0, v26 ; ca523680 100e3480
	image_load v[10:11], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080a0f
	ds_load_u16_d16 v140, v163 offset:10880                     ; da982a80 8c0000a3
	v_add_nc_u32_e32 v42, s40, v42                              ; 4a545428
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v145, 2, v42                              ; 33225482
	v_add_nc_u32_e32 v49, s40, v49                              ; 4a626228
	v_and_b32_e32 v42, 3, v42                                   ; 36545483
	v_mul_lo_u32 v145, v145, s18                                ; d72c0091 00002591
	v_cndmask_b32_e32 v14, 0, v14, vcc_lo                       ; 021c1c80
	v_lshrrev_b32_e32 v146, 2, v49                              ; 33246282
	v_and_b32_e32 v49, 3, v49                                   ; 36626283
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_mul_lo_u32 v146, v146, s18                                ; d72c0092 00002592
	v_add_lshl_u32 v46, v145, v46, 2                            ; d647002e 020a5d91
	v_add_lshl_u32 v145, v145, v44, 2                           ; d6470091 020a5991
	v_add_lshl_u32 v46, v46, v42, 3                             ; d647002e 020e552e
	v_add_nc_u32_e32 v61, s40, v61                              ; 4a7a7a28
	v_add_lshl_u32 v145, v145, v42, 3                           ; d6470091 020e5591
	v_add_lshl_u32 v53, v146, v53, 2                            ; d6470035 020a6b92
	v_add_lshl_u32 v146, v146, v51, 2                           ; d6470092 020a6792
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870244
	v_lshrrev_b32_e32 v147, 2, v61                              ; 33267a82
	v_and_b32_e32 v61, 3, v61                                   ; 367a7a83
	v_add_lshl_u32 v53, v53, v49, 3                             ; d6470035 020e6335
	v_add_lshl_u32 v146, v146, v49, 3                           ; d6470092 020e6392
	v_mul_lo_u32 v147, v147, s18                                ; d72c0093 00002593
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_add_lshl_u32 v65, v147, v65, 2                            ; d6470041 020a8393
	v_add_nc_u32_e32 v73, s40, v73                              ; 4a929228
	v_add_lshl_u32 v147, v147, v63, 2                           ; d6470093 020a7f93
	v_add_lshl_u32 v65, v65, v61, 3                             ; d6470041 020e7b41
	v_lshrrev_b32_e32 v152, 2, v73                              ; 33309282
	v_and_b32_e32 v73, 3, v73                                   ; 36929283
	v_add_lshl_u32 v147, v147, v61, 3                           ; d6470093 020e7b93
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_mul_lo_u32 v152, v152, s18                                ; d72c0098 00002598
	v_add_lshl_u32 v77, v152, v77, 2                            ; d647004d 020a9b98
	v_add_lshl_u32 v152, v152, v75, 2                           ; d6470098 020a9798
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v77, v77, v73, 3                             ; d647004d 020e934d
	v_add_lshl_u32 v152, v152, v73, 3                           ; d6470098 020e9398
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[16:17], v46, s[24:27], 0 offen            ; e0540000 8046102e
	buffer_load_b64 v[18:19], v145, s[24:27], 0 offen           ; e0540000 80461291
	buffer_load_b64 v[44:45], v53, s[24:27], 0 offen            ; e0540000 80462c35
	buffer_load_b64 v[46:47], v146, s[24:27], 0 offen           ; e0540000 80462e92
	buffer_load_b64 v[48:49], v65, s[24:27], 0 offen            ; e0540000 80463041
	buffer_load_b64 v[50:51], v147, s[24:27], 0 offen           ; e0540000 80463293
	buffer_load_b64 v[144:145], v77, s[24:27], 0 offen          ; e0540000 8046904d
	buffer_load_b64 v[146:147], v152, s[24:27], 0 offen         ; e0540000 80469298
	ds_load_u16_d16_hi v140, v163 offset:11024                  ; da9c2b10 8c0000a3
	ds_load_u16_d16 v141, v163 offset:11168                     ; da982ba0 8d0000a3
	ds_load_u16_d16_hi v141, v163 offset:11312                  ; da9c2c30 8d0000a3
	ds_load_u16_d16 v158, v163 offset:11456                     ; da982cc0 9e0000a3
	ds_load_u16_d16_hi v158, v163 offset:11600                  ; da9c2d50 9e0000a3
	ds_load_u16_d16 v143, v163 offset:11744                     ; da982de0 8f0000a3
	ds_load_u16_d16_hi v143, v163 offset:11888                  ; da9c2e70 8f0000a3
	ds_load_b64 v[176:177], v162 offset:2592                    ; d9d80a20 b00000a2
	ds_load_b64 v[178:179], v162 offset:2600                    ; d9d80a28 b20000a2
	ds_load_b64 v[180:181], v162 offset:2608                    ; d9d80a30 b40000a2
	ds_load_b64 v[182:183], v162 offset:2616                    ; d9d80a38 b60000a2
	ds_load_b64 v[216:217], v162 offset:3872                    ; d9d80f20 d80000a2
	ds_load_b64 v[218:219], v162 offset:3880                    ; d9d80f28 da0000a2
	ds_load_b64 v[220:221], v162 offset:3888                    ; d9d80f30 dc0000a2
	ds_load_b64 v[222:223], v162 offset:3896                    ; d9d80f38 de0000a2
	ds_load_u16_d16 v224, v164 offset:12032                     ; da982f00 e00000a4
	ds_load_u16_d16_hi v224, v164 offset:12176                  ; da9c2f90 e00000a4
	ds_load_u16_d16 v225, v164 offset:12320                     ; da983020 e10000a4
	ds_load_u16_d16_hi v225, v164 offset:12464                  ; da9c30b0 e10000a4
	ds_load_u16_d16 v226, v164 offset:12608                     ; da983140 e20000a4
	ds_load_u16_d16_hi v226, v164 offset:12752                  ; da9c31d0 e20000a4
	ds_load_u16_d16 v227, v164 offset:12896                     ; da983260 e30000a4
	ds_load_u16_d16_hi v227, v164 offset:13040                  ; da9c32f0 e30000a4
	ds_load_u16_d16 v228, v164 offset:13184                     ; da983380 e40000a4
	ds_load_u16_d16_hi v228, v164 offset:13328                  ; da9c3410 e40000a4
	ds_load_u16_d16 v229, v164 offset:13472                     ; da9834a0 e50000a4
	ds_load_u16_d16_hi v229, v164 offset:13616                  ; da9c3530 e50000a4
	ds_load_u16_d16 v230, v164 offset:13760                     ; da9835c0 e60000a4
	ds_load_u16_d16_hi v230, v164 offset:13904                  ; da9c3650 e60000a4
	ds_load_u16_d16 v231, v164 offset:14048                     ; da9836e0 e70000a4
	ds_load_u16_d16_hi v231, v164 offset:14192                  ; da9c3770 e70000a4
	ds_load_u16_d16 v232, v163 offset:12032                     ; da982f00 e80000a3
	ds_load_u16_d16_hi v232, v163 offset:12176                  ; da9c2f90 e80000a3
	ds_load_u16_d16 v233, v163 offset:12320                     ; da983020 e90000a3
	ds_load_u16_d16_hi v233, v163 offset:12464                  ; da9c30b0 e90000a3
	ds_load_u16_d16 v234, v163 offset:12608                     ; da983140 ea0000a3
	ds_load_u16_d16_hi v234, v163 offset:12752                  ; da9c31d0 ea0000a3
	ds_load_u16_d16 v235, v163 offset:12896                     ; da983260 eb0000a3
	ds_load_u16_d16_hi v235, v163 offset:13040                  ; da9c32f0 eb0000a3
	ds_load_u16_d16 v236, v163 offset:13184                     ; da983380 ec0000a3
	ds_load_u16_d16_hi v236, v163 offset:13328                  ; da9c3410 ec0000a3
	ds_load_u16_d16 v237, v163 offset:13472                     ; da9834a0 ed0000a3
	ds_load_u16_d16_hi v237, v163 offset:13616                  ; da9c3530 ed0000a3
	ds_load_u16_d16 v238, v163 offset:13760                     ; da9835c0 ee0000a3
	ds_load_u16_d16_hi v238, v163 offset:13904                  ; da9c3650 ee0000a3
	ds_load_u16_d16 v239, v163 offset:14048                     ; da9836e0 ef0000a3
	ds_load_u16_d16_hi v239, v163 offset:14192                  ; da9c3770 ef0000a3
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[104:111], v[128:135], v[248:255] ; cc4040f8 1fe30168
	v_wmma_f32_16x16x16_f16 v[112:119], v[120:127], v[128:135], v[112:119] ; cc404070 1dc30178
	v_and_b32_e32 v128, v90, v92                                ; 3700b95a
	v_and_b32_e32 v129, v91, v67                                ; 3702875b
	v_and_b32_e32 v130, v68, v93                                ; 3704bb44
	v_and_b32_e32 v131, v69, v71                                ; 37068f45
	v_lshl_or_b32 v153, v87, 16, v87                            ; d6560099 055d2157
	v_and_b32_e32 v64, v94, v96                                 ; 3680c15e
	v_and_b32_e32 v65, v95, v81                                 ; 3682a35f
	v_lshl_or_b32 v3, v199, 16, v199                            ; d6560003 071d21c7
	v_lshl_or_b32 v12, v21, 16, v21                             ; d656000c 04552115
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[248:255], v[176:183], v[224:231], v[248:255] ; cc4040f8 1fe3c1b0
	v_lshl_or_b32 v13, v29, 16, v29                             ; d656000d 0475211d
	v_dual_mov_b32 v1, v142 :: v_dual_and_b32 v66, v153, v82    ; ca24018e 0142a599
	v_dual_mov_b32 v142, v158 :: v_dual_and_b32 v67, v83, v87   ; ca24019e 8e42af53
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_wmma_f32_16x16x16_f16 v[184:191], v[104:111], v[136:143], v[184:191] ; cc4040b8 1ee31168
	v_wmma_f32_16x16x16_f16 v[168:175], v[120:127], v[136:143], v[168:175] ; cc4040a8 1ea31178
	v_wmma_f32_16x16x16_f16 v[112:119], v[216:223], v[224:231], v[112:119] ; cc404070 1dc3c1d8
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[184:191], v[176:183], v[232:239], v[184:191] ; cc4040b8 1ee3d1b0
	v_wmma_f32_16x16x16_f16 v[168:175], v[216:223], v[232:239], v[168:175] ; cc4040a8 1ea3d1d8
	ds_store_b128 v2, v[128:131]                                ; db7c0000 00008002
	ds_store_b128 v25, v[64:67]                                 ; db7c0000 00004019
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v41, v[56:59] offset:5120                     ; db7c1400 00003829
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v23, v[32:35] offset:5120                     ; db7c1400 00002017
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	ds_store_b128 v60, v[36:39] offset:5120                     ; db7c1400 0000243c
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	ds_store_b128 v72, v[148:151] offset:5120                   ; db7c1400 00009448
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[32:33], v162                                  ; d9d80000 200000a2
	ds_load_b64 v[34:35], v162 offset:8                         ; d9d80008 220000a2
	ds_load_b64 v[36:37], v162 offset:16                        ; d9d80010 240000a2
	ds_load_b64 v[38:39], v162 offset:24                        ; d9d80018 260000a2
	ds_load_b64 v[64:65], v162 offset:1280                      ; d9d80500 400000a2
	ds_load_b64 v[66:67], v162 offset:1288                      ; d9d80508 420000a2
	ds_load_b64 v[68:69], v162 offset:1296                      ; d9d80510 440000a2
	ds_load_b64 v[70:71], v162 offset:1304                      ; d9d80518 460000a2
	ds_load_u16_d16 v88, v164 offset:5120                       ; da981400 580000a4
	ds_load_u16_d16_hi v88, v164 offset:5264                    ; da9c1490 580000a4
	ds_load_u16_d16 v89, v164 offset:5408                       ; da981520 590000a4
	ds_load_u16_d16_hi v89, v164 offset:5552                    ; da9c15b0 590000a4
	ds_load_u16_d16 v90, v164 offset:5696                       ; da981640 5a0000a4
	ds_load_u16_d16_hi v90, v164 offset:5840                    ; da9c16d0 5a0000a4
	ds_load_u16_d16 v91, v164 offset:5984                       ; da981760 5b0000a4
	ds_load_u16_d16_hi v91, v164 offset:6128                    ; da9c17f0 5b0000a4
	ds_load_u16_d16 v92, v164 offset:6272                       ; da981880 5c0000a4
	ds_load_u16_d16_hi v92, v164 offset:6416                    ; da9c1910 5c0000a4
	ds_load_u16_d16 v93, v164 offset:6560                       ; da9819a0 5d0000a4
	ds_load_u16_d16_hi v93, v164 offset:6704                    ; da9c1a30 5d0000a4
	ds_load_u16_d16 v94, v164 offset:6848                       ; da981ac0 5e0000a4
	ds_load_u16_d16_hi v94, v164 offset:6992                    ; da9c1b50 5e0000a4
	ds_load_u16_d16 v95, v164 offset:7136                       ; da981be0 5f0000a4
	ds_load_u16_d16_hi v95, v164 offset:7280                    ; da9c1c70 5f0000a4
	ds_load_u16_d16 v104, v163 offset:5120                      ; da981400 680000a3
	ds_load_u16_d16_hi v104, v163 offset:5264                   ; da9c1490 680000a3
	ds_load_u16_d16 v105, v163 offset:5408                      ; da981520 690000a3
	ds_load_u16_d16_hi v105, v163 offset:5552                   ; da9c15b0 690000a3
	ds_load_u16_d16 v106, v163 offset:5696                      ; da981640 6a0000a3
	ds_load_u16_d16_hi v106, v163 offset:5840                   ; da9c16d0 6a0000a3
	ds_load_u16_d16 v107, v163 offset:5984                      ; da981760 6b0000a3
	ds_load_u16_d16_hi v107, v163 offset:6128                   ; da9c17f0 6b0000a3
	ds_load_u16_d16 v108, v163 offset:6272                      ; da981880 6c0000a3
	ds_load_u16_d16_hi v108, v163 offset:6416                   ; da9c1910 6c0000a3
	ds_load_u16_d16 v109, v163 offset:6560                      ; da9819a0 6d0000a3
	ds_load_u16_d16_hi v109, v163 offset:6704                   ; da9c1a30 6d0000a3
	ds_load_u16_d16 v110, v163 offset:6848                      ; da981ac0 6e0000a3
	ds_load_u16_d16_hi v110, v163 offset:6992                   ; da9c1b50 6e0000a3
	ds_load_u16_d16 v111, v163 offset:7136                      ; da981be0 6f0000a3
	ds_load_u16_d16_hi v111, v163 offset:7280                   ; da9c1c70 6f0000a3
	ds_load_b64 v[120:121], v162 offset:32                      ; d9d80020 780000a2
	ds_load_b64 v[122:123], v162 offset:40                      ; d9d80028 7a0000a2
	ds_load_b64 v[124:125], v162 offset:48                      ; d9d80030 7c0000a2
	ds_load_b64 v[126:127], v162 offset:56                      ; d9d80038 7e0000a2
	ds_load_b64 v[128:129], v162 offset:1312                    ; d9d80520 800000a2
	ds_load_b64 v[130:131], v162 offset:1320                    ; d9d80528 820000a2
	ds_load_b64 v[132:133], v162 offset:1328                    ; d9d80530 840000a2
	ds_load_b64 v[134:135], v162 offset:1336                    ; d9d80538 860000a2
	ds_load_u16_d16 v136, v164 offset:7424                      ; da981d00 880000a4
	ds_load_u16_d16_hi v136, v164 offset:7568                   ; da9c1d90 880000a4
	ds_load_u16_d16 v137, v164 offset:7712                      ; da981e20 890000a4
	ds_load_u16_d16_hi v137, v164 offset:7856                   ; da9c1eb0 890000a4
	ds_load_u16_d16 v138, v164 offset:8000                      ; da981f40 8a0000a4
	ds_load_u16_d16_hi v138, v164 offset:8144                   ; da9c1fd0 8a0000a4
	ds_load_u16_d16 v139, v164 offset:8288                      ; da982060 8b0000a4
	ds_load_u16_d16_hi v139, v164 offset:8432                   ; da9c20f0 8b0000a4
	ds_load_u16_d16 v140, v164 offset:8576                      ; da982180 8c0000a4
	ds_load_u16_d16_hi v140, v164 offset:8720                   ; da9c2210 8c0000a4
	ds_load_u16_d16 v141, v164 offset:8864                      ; da9822a0 8d0000a4
	ds_load_u16_d16_hi v141, v164 offset:9008                   ; da9c2330 8d0000a4
	ds_load_u16_d16 v142, v164 offset:9152                      ; da9823c0 8e0000a4
	ds_load_u16_d16_hi v142, v164 offset:9296                   ; da9c2450 8e0000a4
	ds_load_u16_d16 v143, v164 offset:9440                      ; da9824e0 8f0000a4
	ds_load_u16_d16_hi v143, v164 offset:9584                   ; da9c2570 8f0000a4
	ds_load_u16_d16 v152, v163 offset:7424                      ; da981d00 980000a3
	ds_load_u16_d16_hi v152, v163 offset:7568                   ; da9c1d90 980000a3
	ds_load_u16_d16 v153, v163 offset:7712                      ; da981e20 990000a3
	ds_load_u16_d16_hi v153, v163 offset:7856                   ; da9c1eb0 990000a3
	ds_load_u16_d16 v154, v163 offset:8000                      ; da981f40 9a0000a3
	ds_load_u16_d16_hi v154, v163 offset:8144                   ; da9c1fd0 9a0000a3
	ds_load_u16_d16 v155, v163 offset:8288                      ; da982060 9b0000a3
	ds_load_u16_d16_hi v155, v163 offset:8432                   ; da9c20f0 9b0000a3
	ds_load_u16_d16 v156, v163 offset:8576                      ; da982180 9c0000a3
	ds_load_u16_d16_hi v156, v163 offset:8720                   ; da9c2210 9c0000a3
	ds_load_u16_d16 v157, v163 offset:8864                      ; da9822a0 9d0000a3
	ds_load_u16_d16_hi v157, v163 offset:9008                   ; da9c2330 9d0000a3
	ds_load_u16_d16 v158, v163 offset:9152                      ; da9823c0 9e0000a3
	ds_load_u16_d16_hi v158, v163 offset:9296                   ; da9c2450 9e0000a3
	ds_load_u16_d16 v159, v163 offset:9440                      ; da9824e0 9f0000a3
	ds_load_u16_d16_hi v159, v163 offset:9584                   ; da9c2570 9f0000a3
	v_and_b32_e32 v56, v54, v3                                  ; 36700736
	v_and_b32_e32 v57, v55, v199                                ; 36738f37
	v_and_b32_e32 v58, v78, v12                                 ; 3674194e
	v_and_b32_e32 v59, v79, v21                                 ; 36762b4f
	v_lshl_or_b32 v15, v43, 16, v43                             ; d656000f 04ad212b
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[32:39], v[88:95], v[248:255] ; cc4040f8 1fe2b120
	v_wmma_f32_16x16x16_f16 v[112:119], v[64:71], v[88:95], v[112:119] ; cc404070 1dc2b140
	v_and_b32_e32 v52, v84, v13                                 ; 36681b54
	v_and_b32_e32 v53, v85, v29                                 ; 366a3b55
	v_and_b32_e32 v55, v31, v43                                 ; 366e571f
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[184:191], v[32:39], v[104:111], v[184:191] ; cc4040b8 1ee2d120
	v_wmma_f32_16x16x16_f16 v[168:175], v[64:71], v[104:111], v[168:175] ; cc4040a8 1ea2d140
	v_and_b32_e32 v54, v30, v15                                 ; 366c1f1e
	ds_store_b128 v2, v[56:59] offset:2560                      ; db7c0a00 00003802
	ds_store_b128 v25, v[52:55] offset:2560                     ; db7c0a00 00003419
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v41, v[200:203] offset:9728                   ; db7c2600 0000c829
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v23, v[204:207] offset:9728                   ; db7c2600 0000cc17
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v60, v[208:211] offset:9728                   ; db7c2600 0000d03c
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v72, v[212:215] offset:9728                   ; db7c2600 0000d448
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[32:33], v162 offset:2560                      ; d9d80a00 200000a2
	ds_load_b64 v[34:35], v162 offset:2568                      ; d9d80a08 220000a2
	ds_load_b64 v[36:37], v162 offset:2576                      ; d9d80a10 240000a2
	ds_load_b64 v[38:39], v162 offset:2584                      ; d9d80a18 260000a2
	ds_load_b64 v[64:65], v162 offset:3840                      ; d9d80f00 400000a2
	ds_load_b64 v[66:67], v162 offset:3848                      ; d9d80f08 420000a2
	ds_load_b64 v[68:69], v162 offset:3856                      ; d9d80f10 440000a2
	ds_load_b64 v[70:71], v162 offset:3864                      ; d9d80f18 460000a2
	ds_load_u16_d16 v80, v164 offset:9728                       ; da982600 500000a4
	ds_load_u16_d16_hi v80, v164 offset:9872                    ; da9c2690 500000a4
	ds_load_u16_d16 v81, v164 offset:10016                      ; da982720 510000a4
	ds_load_u16_d16_hi v81, v164 offset:10160                   ; da9c27b0 510000a4
	ds_load_u16_d16 v82, v164 offset:10304                      ; da982840 520000a4
	ds_load_u16_d16_hi v82, v164 offset:10448                   ; da9c28d0 520000a4
	ds_load_u16_d16 v83, v164 offset:10592                      ; da982960 530000a4
	ds_load_u16_d16_hi v83, v164 offset:10736                   ; da9c29f0 530000a4
	ds_load_u16_d16 v84, v164 offset:10880                      ; da982a80 540000a4
	ds_load_u16_d16_hi v84, v164 offset:11024                   ; da9c2b10 540000a4
	ds_load_u16_d16 v85, v164 offset:11168                      ; da982ba0 550000a4
	ds_load_u16_d16_hi v85, v164 offset:11312                   ; da9c2c30 550000a4
	ds_load_u16_d16 v86, v164 offset:11456                      ; da982cc0 560000a4
	ds_load_u16_d16_hi v86, v164 offset:11600                   ; da9c2d50 560000a4
	ds_load_u16_d16 v87, v164 offset:11744                      ; da982de0 570000a4
	ds_load_u16_d16_hi v87, v164 offset:11888                   ; da9c2e70 570000a4
	ds_load_u16_d16 v88, v163 offset:9728                       ; da982600 580000a3
	ds_load_u16_d16_hi v88, v163 offset:9872                    ; da9c2690 580000a3
	ds_load_u16_d16 v89, v163 offset:10016                      ; da982720 590000a3
	ds_load_u16_d16_hi v89, v163 offset:10160                   ; da9c27b0 590000a3
	ds_load_u16_d16 v90, v163 offset:10304                      ; da982840 5a0000a3
	ds_load_u16_d16_hi v90, v163 offset:10448                   ; da9c28d0 5a0000a3
	ds_load_u16_d16 v91, v163 offset:10592                      ; da982960 5b0000a3
	ds_load_u16_d16_hi v91, v163 offset:10736                   ; da9c29f0 5b0000a3
	ds_load_u16_d16 v92, v163 offset:10880                      ; da982a80 5c0000a3
	ds_load_u16_d16_hi v92, v163 offset:11024                   ; da9c2b10 5c0000a3
	ds_load_u16_d16 v93, v163 offset:11168                      ; da982ba0 5d0000a3
	ds_load_u16_d16_hi v93, v163 offset:11312                   ; da9c2c30 5d0000a3
	ds_load_u16_d16 v94, v163 offset:11456                      ; da982cc0 5e0000a3
	ds_load_u16_d16_hi v94, v163 offset:11600                   ; da9c2d50 5e0000a3
	ds_load_u16_d16 v95, v163 offset:11744                      ; da982de0 5f0000a3
	ds_load_u16_d16_hi v95, v163 offset:11888                   ; da9c2e70 5f0000a3
	ds_load_b64 v[104:105], v162 offset:2592                    ; d9d80a20 680000a2
	ds_load_b64 v[106:107], v162 offset:2600                    ; d9d80a28 6a0000a2
	ds_load_b64 v[108:109], v162 offset:2608                    ; d9d80a30 6c0000a2
	ds_load_b64 v[110:111], v162 offset:2616                    ; d9d80a38 6e0000a2
	ds_load_b64 v[176:177], v162 offset:3872                    ; d9d80f20 b00000a2
	ds_load_b64 v[178:179], v162 offset:3880                    ; d9d80f28 b20000a2
	ds_load_b64 v[180:181], v162 offset:3888                    ; d9d80f30 b40000a2
	ds_load_b64 v[182:183], v162 offset:3896                    ; d9d80f38 b60000a2
	ds_load_u16_d16 v192, v164 offset:12032                     ; da982f00 c00000a4
	ds_load_u16_d16_hi v192, v164 offset:12176                  ; da9c2f90 c00000a4
	ds_load_u16_d16 v193, v164 offset:12320                     ; da983020 c10000a4
	ds_load_u16_d16_hi v193, v164 offset:12464                  ; da9c30b0 c10000a4
	ds_load_u16_d16 v194, v164 offset:12608                     ; da983140 c20000a4
	ds_load_u16_d16_hi v194, v164 offset:12752                  ; da9c31d0 c20000a4
	ds_load_u16_d16 v195, v164 offset:12896                     ; da983260 c30000a4
	ds_load_u16_d16_hi v195, v164 offset:13040                  ; da9c32f0 c30000a4
	ds_load_u16_d16 v196, v164 offset:13184                     ; da983380 c40000a4
	ds_load_u16_d16_hi v196, v164 offset:13328                  ; da9c3410 c40000a4
	ds_load_u16_d16 v197, v164 offset:13472                     ; da9834a0 c50000a4
	ds_load_u16_d16_hi v197, v164 offset:13616                  ; da9c3530 c50000a4
	ds_load_u16_d16 v198, v164 offset:13760                     ; da9835c0 c60000a4
	ds_load_u16_d16_hi v198, v164 offset:13904                  ; da9c3650 c60000a4
	ds_load_u16_d16 v199, v164 offset:14048                     ; da9836e0 c70000a4
	ds_load_u16_d16_hi v199, v164 offset:14192                  ; da9c3770 c70000a4
	ds_load_u16_d16 v200, v163 offset:12032                     ; da982f00 c80000a3
	ds_load_u16_d16_hi v200, v163 offset:12176                  ; da9c2f90 c80000a3
	ds_load_u16_d16 v201, v163 offset:12320                     ; da983020 c90000a3
	ds_load_u16_d16_hi v201, v163 offset:12464                  ; da9c30b0 c90000a3
	ds_load_u16_d16 v202, v163 offset:12608                     ; da983140 ca0000a3
	ds_load_u16_d16_hi v202, v163 offset:12752                  ; da9c31d0 ca0000a3
	ds_load_u16_d16 v203, v163 offset:12896                     ; da983260 cb0000a3
	ds_load_u16_d16_hi v203, v163 offset:13040                  ; da9c32f0 cb0000a3
	ds_load_u16_d16 v204, v163 offset:13184                     ; da983380 cc0000a3
	ds_load_u16_d16_hi v204, v163 offset:13328                  ; da9c3410 cc0000a3
	ds_load_u16_d16 v205, v163 offset:13472                     ; da9834a0 cd0000a3
	ds_load_u16_d16_hi v205, v163 offset:13616                  ; da9c3530 cd0000a3
	ds_load_u16_d16 v206, v163 offset:13760                     ; da9835c0 ce0000a3
	ds_load_u16_d16_hi v206, v163 offset:13904                  ; da9c3650 ce0000a3
	ds_load_u16_d16 v207, v163 offset:14048                     ; da9836e0 cf0000a3
	ds_load_u16_d16_hi v207, v163 offset:14192                  ; da9c3770 cf0000a3
	v_lshl_or_b32 v20, v100, 16, v100                           ; d6560014 05912164
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v29, v7, v100                                 ; 363ac907
	v_lshl_or_b32 v21, v103, 16, v103                           ; d6560015 059d2167
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v31, v5, v103                                 ; 363ecf05
	v_wmma_f32_16x16x16_f16 v[248:255], v[120:127], v[136:143], v[248:255] ; cc4040f8 1fe31178
	v_wmma_f32_16x16x16_f16 v[112:119], v[128:135], v[136:143], v[112:119] ; cc404070 1dc31180
	v_wmma_f32_16x16x16_f16 v[184:191], v[120:127], v[152:159], v[184:191] ; cc4040b8 1ee33178
	v_wmma_f32_16x16x16_f16 v[168:175], v[128:135], v[152:159], v[168:175] ; cc4040a8 1ea33180
	v_lshl_or_b32 v22, v1, 16, v1                               ; d6560016 04052101
	v_lshl_or_b32 v24, v14, 16, v14                             ; d6560018 0439210e
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v5, v9, v1                                    ; 360a0309
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v7, v11, v14                                  ; 360e1d0b
	v_and_b32_e32 v28, v6, v20                                  ; 36382906
	v_and_b32_e32 v30, v4, v21                                  ; 363c2b04
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[32:39], v[80:87], v[248:255] ; cc4040f8 1fe2a120
	v_wmma_f32_16x16x16_f16 v[112:119], v[64:71], v[80:87], v[112:119] ; cc404070 1dc2a140
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[184:191], v[32:39], v[88:95], v[184:191] ; cc4040b8 1ee2b120
	v_and_b32_e32 v4, v8, v22                                   ; 36082d08
	v_and_b32_e32 v6, v10, v24                                  ; 360c310a
	v_wmma_f32_16x16x16_f16 v[168:175], v[64:71], v[88:95], v[168:175] ; cc4040a8 1ea2b140
	ds_store_b128 v2, v[28:31]                                  ; db7c0000 00001c02
	ds_store_b128 v25, v[4:7]                                   ; db7c0000 00000419
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v41, v[16:19] offset:5120                     ; db7c1400 00001029
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v23, v[44:47] offset:5120                     ; db7c1400 00002c17
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v60, v[48:51] offset:5120                     ; db7c1400 0000303c
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v72, v[144:147] offset:5120                   ; db7c1400 00009048
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v162                                    ; d9d80000 080000a2
	ds_load_b64 v[10:11], v162 offset:8                         ; d9d80008 0a0000a2
	ds_load_b64 v[12:13], v162 offset:16                        ; d9d80010 0c0000a2
	ds_load_b64 v[14:15], v162 offset:24                        ; d9d80018 0e0000a2
	ds_load_b64 v[16:17], v162 offset:1280                      ; d9d80500 100000a2
	ds_load_b64 v[18:19], v162 offset:1288                      ; d9d80508 120000a2
	ds_load_b64 v[20:21], v162 offset:1296                      ; d9d80510 140000a2
	ds_load_b64 v[22:23], v162 offset:1304                      ; d9d80518 160000a2
	ds_load_u16_d16 v24, v164 offset:5120                       ; da981400 180000a4
	ds_load_u16_d16_hi v24, v164 offset:5264                    ; da9c1490 180000a4
	ds_load_u16_d16 v25, v164 offset:5408                       ; da981520 190000a4
	ds_load_u16_d16_hi v25, v164 offset:5552                    ; da9c15b0 190000a4
	ds_load_u16_d16 v26, v164 offset:5696                       ; da981640 1a0000a4
	ds_load_u16_d16_hi v26, v164 offset:5840                    ; da9c16d0 1a0000a4
	ds_load_u16_d16 v27, v164 offset:5984                       ; da981760 1b0000a4
	ds_load_u16_d16_hi v27, v164 offset:6128                    ; da9c17f0 1b0000a4
	ds_load_u16_d16 v28, v164 offset:6272                       ; da981880 1c0000a4
	ds_load_u16_d16_hi v28, v164 offset:6416                    ; da9c1910 1c0000a4
	ds_load_u16_d16 v29, v164 offset:6560                       ; da9819a0 1d0000a4
	ds_load_u16_d16_hi v29, v164 offset:6704                    ; da9c1a30 1d0000a4
	ds_load_u16_d16 v30, v164 offset:6848                       ; da981ac0 1e0000a4
	ds_load_u16_d16_hi v30, v164 offset:6992                    ; da9c1b50 1e0000a4
	ds_load_u16_d16 v31, v164 offset:7136                       ; da981be0 1f0000a4
	ds_load_u16_d16_hi v31, v164 offset:7280                    ; da9c1c70 1f0000a4
	ds_load_u16_d16 v32, v163 offset:5120                       ; da981400 200000a3
	ds_load_u16_d16_hi v32, v163 offset:5264                    ; da9c1490 200000a3
	ds_load_u16_d16 v33, v163 offset:5408                       ; da981520 210000a3
	ds_load_u16_d16_hi v33, v163 offset:5552                    ; da9c15b0 210000a3
	ds_load_u16_d16 v34, v163 offset:5696                       ; da981640 220000a3
	ds_load_u16_d16_hi v34, v163 offset:5840                    ; da9c16d0 220000a3
	ds_load_u16_d16 v35, v163 offset:5984                       ; da981760 230000a3
	ds_load_u16_d16_hi v35, v163 offset:6128                    ; da9c17f0 230000a3
	ds_load_u16_d16 v36, v163 offset:6272                       ; da981880 240000a3
	ds_load_u16_d16_hi v36, v163 offset:6416                    ; da9c1910 240000a3
	ds_load_u16_d16 v37, v163 offset:6560                       ; da9819a0 250000a3
	ds_load_u16_d16_hi v37, v163 offset:6704                    ; da9c1a30 250000a3
	ds_load_u16_d16 v38, v163 offset:6848                       ; da981ac0 260000a3
	ds_load_u16_d16_hi v38, v163 offset:6992                    ; da9c1b50 260000a3
	ds_load_u16_d16 v39, v163 offset:7136                       ; da981be0 270000a3
	ds_load_u16_d16_hi v39, v163 offset:7280                    ; da9c1c70 270000a3
	ds_load_b64 v[40:41], v162 offset:32                        ; d9d80020 280000a2
	ds_load_b64 v[42:43], v162 offset:40                        ; d9d80028 2a0000a2
	ds_load_b64 v[44:45], v162 offset:48                        ; d9d80030 2c0000a2
	ds_load_b64 v[46:47], v162 offset:56                        ; d9d80038 2e0000a2
	ds_load_b64 v[48:49], v162 offset:1312                      ; d9d80520 300000a2
	ds_load_b64 v[50:51], v162 offset:1320                      ; d9d80528 320000a2
	ds_load_b64 v[52:53], v162 offset:1328                      ; d9d80530 340000a2
	ds_load_b64 v[54:55], v162 offset:1336                      ; d9d80538 360000a2
	ds_load_u16_d16 v56, v164 offset:7424                       ; da981d00 380000a4
	ds_load_u16_d16_hi v56, v164 offset:7568                    ; da9c1d90 380000a4
	ds_load_u16_d16 v57, v164 offset:7712                       ; da981e20 390000a4
	ds_load_u16_d16_hi v57, v164 offset:7856                    ; da9c1eb0 390000a4
	ds_load_u16_d16 v58, v164 offset:8000                       ; da981f40 3a0000a4
	ds_load_u16_d16_hi v58, v164 offset:8144                    ; da9c1fd0 3a0000a4
	ds_load_u16_d16 v59, v164 offset:8288                       ; da982060 3b0000a4
	ds_load_u16_d16_hi v59, v164 offset:8432                    ; da9c20f0 3b0000a4
	ds_load_u16_d16 v60, v164 offset:8576                       ; da982180 3c0000a4
	ds_load_u16_d16_hi v60, v164 offset:8720                    ; da9c2210 3c0000a4
	ds_load_u16_d16 v61, v164 offset:8864                       ; da9822a0 3d0000a4
	ds_load_u16_d16_hi v61, v164 offset:9008                    ; da9c2330 3d0000a4
	ds_load_u16_d16 v62, v164 offset:9152                       ; da9823c0 3e0000a4
	ds_load_u16_d16_hi v62, v164 offset:9296                    ; da9c2450 3e0000a4
	ds_load_u16_d16 v63, v164 offset:9440                       ; da9824e0 3f0000a4
	ds_load_u16_d16_hi v63, v164 offset:9584                    ; da9c2570 3f0000a4
	ds_load_u16_d16 v64, v163 offset:7424                       ; da981d00 400000a3
	ds_load_u16_d16_hi v64, v163 offset:7568                    ; da9c1d90 400000a3
	ds_load_u16_d16 v65, v163 offset:7712                       ; da981e20 410000a3
	ds_load_u16_d16_hi v65, v163 offset:7856                    ; da9c1eb0 410000a3
	ds_load_u16_d16 v66, v163 offset:8000                       ; da981f40 420000a3
	ds_load_u16_d16_hi v66, v163 offset:8144                    ; da9c1fd0 420000a3
	ds_load_u16_d16 v67, v163 offset:8288                       ; da982060 430000a3
	ds_load_u16_d16_hi v67, v163 offset:8432                    ; da9c20f0 430000a3
	ds_load_u16_d16 v68, v163 offset:8576                       ; da982180 440000a3
	ds_load_u16_d16_hi v68, v163 offset:8720                    ; da9c2210 440000a3
	ds_load_u16_d16 v69, v163 offset:8864                       ; da9822a0 450000a3
	ds_load_u16_d16_hi v69, v163 offset:9008                    ; da9c2330 450000a3
	ds_load_u16_d16 v70, v163 offset:9152                       ; da9823c0 460000a3
	ds_load_u16_d16_hi v70, v163 offset:9296                    ; da9c2450 460000a3
	ds_load_u16_d16 v71, v163 offset:9440                       ; da9824e0 470000a3
	ds_load_u16_d16_hi v71, v163 offset:9584                    ; da9c2570 470000a3
	v_wmma_f32_16x16x16_f16 v[248:255], v[104:111], v[192:199], v[248:255] ; cc4040f8 1fe38168
	v_wmma_f32_16x16x16_f16 v[112:119], v[176:183], v[192:199], v[112:119] ; cc404070 1dc381b0
	v_wmma_f32_16x16x16_f16 v[184:191], v[104:111], v[200:207], v[184:191] ; cc4040b8 1ee39168
	v_wmma_f32_16x16x16_f16 v[168:175], v[176:183], v[200:207], v[168:175] ; cc4040a8 1ea391b0
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[248:255], v[8:15], v[24:31], v[248:255] ; cc4040f8 1fe23108
	v_wmma_f32_16x16x16_f16 v[112:119], v[16:23], v[24:31], v[112:119] ; cc404070 1dc23110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_and_b32_e32 v160, -16, v160                               ; 374140d0
	v_lshlrev_b32_e32 v161, 2, v161                             ; 31434282
	s_lshl_b32 s49, s49, 10                                     ; 84318a31
	v_wmma_f32_16x16x16_f16 v[184:191], v[8:15], v[32:39], v[184:191] ; cc4040b8 1ee24108
	v_wmma_f32_16x16x16_f16 v[168:175], v[16:23], v[32:39], v[168:175] ; cc4040a8 1ea24110
	s_add_u32 s71, s49, s13                                     ; 80470d31
	v_lshlrev_b32_e32 v26, 4, v160                              ; 30354084
	v_wmma_f32_16x16x16_f16 v[248:255], v[40:47], v[56:63], v[248:255] ; cc4040f8 1fe27128
	s_lshr_b32 s71, s71, 2                                      ; 85478247
	s_add_u32 s72, s49, s52                                     ; 80483431
	v_wmma_f32_16x16x16_f16 v[112:119], v[48:55], v[56:63], v[112:119] ; cc404070 1dc27130
	v_lshl_add_u32 v27, s71, 4, v26                             ; d646001b 04690847
	v_add_lshl_u32 v25, s71, v160, 4                            ; d6470019 02134047
	s_lshr_b32 s72, s72, 2                                      ; 85488248
	s_addk_i32 s49, 0x400                                       ; b7b10400
	v_lshl_add_u32 v29, s72, 4, v26                             ; d646001d 04690848
	v_add_lshl_u32 v28, s72, v160, 4                            ; d647001c 02134048
	s_add_u32 s13, s49, s13                                     ; 800d0d31
	v_add_nc_u32_e32 v27, v27, v161                             ; 4a37431b
	v_add_nc_u32_e32 v25, v25, v161                             ; 4a334319
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	v_add_nc_u32_e32 v29, v29, v161                             ; 4a3b431d
	v_add_nc_u32_e32 v28, v28, v161                             ; 4a39431c
	v_add_lshl_u32 v30, s13, v160, 4                            ; d647001e 0213400d
	s_add_u32 s49, s49, s52                                     ; 80313431
	v_wmma_f32_16x16x16_f16 v[184:191], v[40:47], v[64:71], v[184:191] ; cc4040b8 1ee28128
	v_wmma_f32_16x16x16_f16 v[168:175], v[48:55], v[64:71], v[168:175] ; cc4040a8 1ea28130
	v_lshl_add_u32 v31, s13, 4, v26                             ; d646001f 0469080d
	s_lshr_b32 s49, s49, 2                                      ; 85318231
	v_add_nc_u32_e32 v30, v30, v161                             ; 4a3d431e
	v_add_lshl_u32 v160, s49, v160, 4                           ; d64700a0 02134031
	v_lshl_add_u32 v26, s49, 4, v26                             ; d646001a 04690831
	v_add_nc_u32_e32 v31, v31, v161                             ; 4a3f431f
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_add_nc_u32_e32 v160, v160, v161                           ; 4b4143a0
	v_add_nc_u32_e32 v26, v26, v161                             ; 4a35431a
	ds_store_2addr_stride64_b32 v25, v248, v249 offset1:2       ; d83c0200 00f9f819
	ds_store_2addr_stride64_b32 v27, v250, v251 offset0:4 offset1:6 ; d83c0604 00fbfa1b
	ds_store_2addr_stride64_b32 v27, v252, v253 offset0:8 offset1:10 ; d83c0a08 00fdfc1b
	ds_store_2addr_stride64_b32 v27, v254, v255 offset0:12 offset1:14 ; d83c0e0c 00fffe1b
	ds_store_2addr_stride64_b32 v28, v184, v185 offset1:2       ; d83c0200 00b9b81c
	ds_store_2addr_stride64_b32 v29, v186, v187 offset0:4 offset1:6 ; d83c0604 00bbba1d
	ds_store_2addr_stride64_b32 v29, v188, v189 offset0:8 offset1:10 ; d83c0a08 00bdbc1d
	ds_store_2addr_stride64_b32 v29, v190, v191 offset0:12 offset1:14 ; d83c0e0c 00bfbe1d
	ds_store_2addr_stride64_b32 v30, v112, v113 offset1:2       ; d83c0200 0071701e
	ds_store_2addr_stride64_b32 v31, v114, v115 offset0:4 offset1:6 ; d83c0604 0073721f
	ds_store_2addr_stride64_b32 v31, v116, v117 offset0:8 offset1:10 ; d83c0a08 0075741f
	ds_store_2addr_stride64_b32 v31, v118, v119 offset0:12 offset1:14 ; d83c0e0c 0077761f
	ds_store_2addr_stride64_b32 v160, v168, v169 offset1:2      ; d83c0200 00a9a8a0
	ds_store_2addr_stride64_b32 v26, v170, v171 offset0:4 offset1:6 ; d83c0604 00abaa1a
	ds_store_2addr_stride64_b32 v26, v172, v173 offset0:8 offset1:10 ; d83c0a08 00adac1a
	ds_store_2addr_stride64_b32 v26, v174, v175 offset0:12 offset1:14 ; d83c0e0c 00afae1a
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
