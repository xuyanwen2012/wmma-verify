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
	s_cbranch_scc0 BB16                                         ; bfa1050c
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
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_readfirstlane_b32 s7, v4                                  ; 7e0e0504
	s_mul_i32 s12, s16, s7                                      ; 960c0710
	s_mov_b32 s15, 0xaaaaaaab                                   ; be8f00ff aaaaaaab
	s_sub_i32 s12, 0, s12                                       ; 818c0c80
	v_mul_hi_u32 v12, v11, s15                                  ; d72d000c 00001f0b
	s_mul_hi_u32 s12, s7, s12                                   ; 968c0c07
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_add_u32 s7, s7, s12                                       ; 80070c07
	v_mul_hi_u32 v5, v3, s7                                     ; d72d0005 00000f03
	v_lshrrev_b32_e32 v12, 1, v12                               ; 32181881
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_4) ; bf870251
	v_lshl_add_u32 v13, v12, 1, v12                             ; d646000d 0431030c
	v_mul_lo_u32 v6, v5, s16                                    ; d72c0006 00002105
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	v_sub_nc_u32_e32 v13, v11, v13                              ; 4c1a1b0b
	v_dual_mov_b32 v17, 0 :: v_dual_mov_b32 v14, 0xffff         ; ca100080 110e00ff 0000ffff
	v_sub_nc_u32_e32 v3, v3, v6                                 ; 4c060d03
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b1
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_cndmask_b32_e32 v5, v5, v9, vcc_lo                        ; 020a1305
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v10, 1, v5 ; ca600f03 030a0a81
	v_cmp_gt_u32_e32 vcc_lo, 9, v11                             ; 7c981689
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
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
	v_mul_hi_u32 v20, v19, s15                                  ; d72d0014 00001f13
	v_lshrrev_b32_e32 v20, 1, v20                               ; 32282881
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_lshl_add_u32 v21, v20, 1, v20                             ; d6460015 04510314
	v_dual_cndmask_b32 v15, 0, v13 :: v_dual_add_nc_u32 v20, v5, v20 ; ca601a80 0f142905
	v_sub_nc_u32_e32 v21, v19, v21                              ; 4c2a2b13
	v_cmp_gt_u32_e64 s21, s9, v20                               ; d44c0015 00022809
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_dual_cndmask_b32 v16, 0, v12 :: v_dual_add_nc_u32 v21, v3, v21 ; ca601880 10142b03
	v_cmp_gt_u32_e32 vcc_lo, s8, v21                            ; 7c982a08
	s_and_b32 s21, s21, vcc_lo                                  ; 8b156a15
	v_cmp_gt_u32_e32 vcc_lo, 9, v19                             ; 7c982689
	s_and_b32 vcc_lo, s21, vcc_lo                               ; 8b6a6a15
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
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
	v_mul_lo_u32 v28, v27, s16                                  ; d72c001c 0000211b
	v_add_nc_u32_e32 v31, 1, v27                                ; 4a3e3681
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_sub_nc_u32_e32 v26, v26, v28                              ; 4c34391a
	v_subrev_nc_u32_e32 v29, s16, v26                           ; 4e3a3410
	v_cmp_le_u32_e32 vcc_lo, s16, v26                           ; 7c963410
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_dual_cndmask_b32 v26, v26, v29 :: v_dual_lshlrev_b32 v33, 1, v24 ; ca623b1a 1a203081
	v_cndmask_b32_e32 v27, v27, v31, vcc_lo                     ; 02363f1b
	v_cmp_le_u32_e64 s22, s16, v26                              ; d44b0016 00023410
	v_mul_hi_u32 v34, v33, s15                                  ; d72d0022 00001f21
	v_subrev_nc_u32_e32 v30, s16, v26                           ; 4e3c3410
	v_add_nc_u32_e32 v32, 1, v27                                ; 4a403681
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_cndmask_b32_e64 v26, v26, v30, s22                        ; d501001a 005a3d1a
	v_cndmask_b32_e64 v27, v27, v32, s22                        ; d501001b 005a411b
	v_lshrrev_b32_e32 v34, 1, v34                               ; 32444481
	v_mul_lo_u32 v26, v26, s4                                   ; d72c001a 0000091a
	v_mul_lo_u32 v27, v27, s0                                   ; d72c001b 0000011b
	v_lshl_add_u32 v35, v34, 1, v34                             ; d6460023 04890322
	v_subrev_nc_u32_e32 v26, s6, v26                            ; 4e343406
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v35, v33, v35                              ; 4c464721
	v_subrev_nc_u32_e32 v27, s5, v27                            ; 4e363605
	v_add_nc_u32_e32 v35, v26, v35                              ; 4a46471a
	v_add_nc_u32_e32 v34, v27, v34                              ; 4a44451b
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d2
	v_cmp_gt_u32_e32 vcc_lo, s8, v35                            ; 7c984608
	v_cmp_gt_u32_e64 s23, s9, v34                               ; d44c0017 00024409
	s_and_b32 s23, s23, vcc_lo                                  ; 8b176a17
	v_cmp_gt_u32_e32 vcc_lo, 9, v33                             ; 7c984289
	s_and_b32 vcc_lo, s23, vcc_lo                               ; 8b6a6a17
	v_dual_cndmask_b32 v36, 0, v14 :: v_dual_add_nc_u32 v37, 1, v33 ; ca601c80 24244281
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v38, v37, s15                                  ; d72d0026 00001f25
	v_lshrrev_b32_e32 v38, 1, v38                               ; 324c4c81
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_lshl_add_u32 v39, v38, 1, v38                             ; d6460027 04990326
	v_dual_cndmask_b32 v15, 0, v35 :: v_dual_add_nc_u32 v38, v27, v38 ; ca604680 0f264d1b
	v_sub_nc_u32_e32 v39, v37, v39                              ; 4c4e4f25
	v_cmp_gt_u32_e64 s28, s9, v38                               ; d44c001c 00024c09
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_dual_cndmask_b32 v16, 0, v34 :: v_dual_add_nc_u32 v39, v26, v39 ; ca604480 10264f1a
	v_cmp_gt_u32_e32 vcc_lo, s8, v39                            ; 7c984e08
	s_and_b32 s28, s28, vcc_lo                                  ; 8b1c6a1c
	v_cmp_gt_u32_e32 vcc_lo, 9, v37                             ; 7c984a89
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
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_and_b32_e32 v43, 3, v41                                   ; 36565283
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
	v_and_b32_e32 v47, 3, v42                                   ; 365e5483
	v_lshrrev_b32_e32 v45, 2, v42                               ; 325a5482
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
	v_add_nc_u32_e32 v60, 0x80, v0                              ; 4a7800ff 00000080
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v60, s29, v60                                 ; 2678781d
	v_and_b32_e32 v62, 3, v60                                   ; 367c7883
	v_lshrrev_b32_e32 v61, 5, v60                               ; 327a7885
	v_bfe_u32 v60, v60, 2, 3                                    ; d610003c 020d053c
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v61, v61, 2, v62                             ; d646003d 04f9053d
	v_lshl_add_u32 v63, v60, 1, s10                             ; d646003f 0029033c
	v_and_b32_e32 v66, 3, v61                                   ; 36847a83
	v_lshrrev_b32_e32 v64, 2, v61                               ; 32807a82
	v_min_u32_e32 v65, s30, v63                                 ; 26827e1e
	v_add_nc_u32_e32 v63, 1, v63                                ; 4a7e7e81
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870123
	v_mul_lo_u32 v64, v64, s18                                  ; d72c0040 00002540
	v_min_u32_e32 v63, s30, v63                                 ; 267e7e1e
	v_add_lshl_u32 v67, v64, v65, 2                             ; d6470043 020a8340
	v_add_lshl_u32 v64, v64, v63, 2                             ; d6470040 020a7f40
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v67, v67, v66, 3                             ; d6470043 020e8543
	v_add_lshl_u32 v64, v64, v66, 3                             ; d6470040 020e8540
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[68:69], v67, s[24:27], 0 offen            ; e0540000 80464443
	buffer_load_b64 v[70:71], v64, s[24:27], 0 offen            ; e0540000 80464640
	v_add_nc_u32_e32 v72, 0xc0, v0                              ; 4a9000ff 000000c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v72, s29, v72                                 ; 2690901d
	v_and_b32_e32 v74, 3, v72                                   ; 36949083
	v_lshrrev_b32_e32 v73, 5, v72                               ; 32929085
	v_bfe_u32 v72, v72, 2, 3                                    ; d6100048 020d0548
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v73, v73, 2, v74                             ; d6460049 05290549
	v_lshl_add_u32 v75, v72, 1, s10                             ; d646004b 00290348
	v_and_b32_e32 v78, 3, v73                                   ; 369c9283
	v_lshrrev_b32_e32 v76, 2, v73                               ; 32989282
	v_min_u32_e32 v77, s30, v75                                 ; 269a961e
	v_add_nc_u32_e32 v75, 1, v75                                ; 4a969681
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870123
	v_mul_lo_u32 v76, v76, s18                                  ; d72c004c 0000254c
	v_min_u32_e32 v75, s30, v75                                 ; 2696961e
	v_add_lshl_u32 v79, v76, v77, 2                             ; d647004f 020a9b4c
	v_add_lshl_u32 v76, v76, v75, 2                             ; d647004c 020a974c
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v79, v79, v78, 3                             ; d647004f 020e9d4f
	v_add_lshl_u32 v76, v76, v78, 3                             ; d647004c 020e9d4c
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[80:81], v79, s[24:27], 0 offen            ; e0540000 8046504f
	buffer_load_b64 v[82:83], v76, s[24:27], 0 offen            ; e0540000 8046524c
	v_add_nc_u32_e32 v84, 8, v11                                ; 4aa81688
	v_add_nc_u32_e32 v11, 9, v11                                ; 4a161689
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_mul_hi_u32 v85, v84, s15                                  ; d72d0055 00001f54
	v_mul_hi_u32 v88, v11, s15                                  ; d72d0058 00001f0b
	v_lshrrev_b32_e32 v85, 1, v85                               ; 32aaaa81
	v_lshrrev_b32_e32 v88, 1, v88                               ; 32b0b081
	v_lshl_add_u32 v86, v85, 1, v85                             ; d6460056 05550355
	v_add_nc_u32_e32 v85, v5, v85                               ; 4aaaab05
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_lshl_add_u32 v89, v88, 1, v88                             ; d6460059 05610358
	v_sub_nc_u32_e32 v86, v84, v86                              ; 4cacad54
	v_cmp_gt_u32_e64 s31, s9, v85                               ; d44c001f 0002aa09
	v_sub_nc_u32_e32 v89, v11, v89                              ; 4cb2b30b
	v_add_nc_u32_e32 v91, 8, v33                                ; 4ab64288
	v_add_nc_u32_e32 v86, v3, v86                               ; 4aacad03
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_add_nc_u32_e32 v3, v3, v89                                ; 4a06b303
	v_mul_hi_u32 v92, v91, s15                                  ; d72d005c 00001f5b
	v_cmp_gt_u32_e32 vcc_lo, s8, v86                            ; 7c98ac08
	s_and_b32 s31, s31, vcc_lo                                  ; 8b1f6a1f
	v_cmp_gt_u32_e32 vcc_lo, 9, v84                             ; 7c98a889
	v_lshrrev_b32_e32 v92, 1, v92                               ; 32b8b881
	s_and_b32 vcc_lo, s31, vcc_lo                               ; 8b6a6a1f
	v_lshl_add_u32 v93, v92, 1, v92                             ; d646005d 0571035c
	v_cndmask_b32_e32 v87, 0, v14, vcc_lo                       ; 02ae1c80
	v_dual_cndmask_b32 v16, 0, v85 :: v_dual_add_nc_u32 v5, v5, v88 ; ca60aa80 1004b105
	v_cndmask_b32_e32 v15, 0, v86, vcc_lo                       ; 021eac80
	v_cmp_gt_u32_e32 vcc_lo, s8, v3                             ; 7c980608
	v_sub_nc_u32_e32 v93, v91, v93                              ; 4cbabb5b
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c4
	v_cmp_gt_u32_e64 s40, s9, v5                                ; d44c0028 00020a09
	s_and_b32 s40, s40, vcc_lo                                  ; 8b286a28
	v_cmp_gt_u32_e32 vcc_lo, 9, v11                             ; 7c981689
	s_and_b32 vcc_lo, s40, vcc_lo                               ; 8b6a6a28
	v_dual_cndmask_b32 v90, 0, v14 :: v_dual_add_nc_u32 v93, v26, v93 ; ca601c80 5a5cbb1a
	v_dual_cndmask_b32 v5, 0, v5 :: v_dual_add_nc_u32 v92, v27, v92 ; ca600a80 055cb91b
	v_cndmask_b32_e32 v3, 0, v3, vcc_lo                         ; 02060680
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d3
	v_cmp_gt_u32_e32 vcc_lo, s8, v93                            ; 7c98ba08
	v_cmp_gt_u32_e64 s41, s9, v92                               ; d44c0029 0002b809
	s_and_b32 s41, s41, vcc_lo                                  ; 8b296a29
	v_cmp_gt_u32_e32 vcc_lo, 9, v91                             ; 7c98b689
	s_and_b32 vcc_lo, s41, vcc_lo                               ; 8b6a6a29
	v_dual_cndmask_b32 v94, 0, v14 :: v_dual_add_nc_u32 v33, 9, v33 ; ca601c80 5e204289
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v95, v33, s15                                  ; d72d005f 00001f21
	v_lshrrev_b32_e32 v95, 1, v95                               ; 32bebe81
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_lshl_add_u32 v96, v95, 1, v95                             ; d6460060 057d035f
	v_dual_cndmask_b32 v92, 0, v92 :: v_dual_add_nc_u32 v27, v27, v95 ; ca60b880 5c1abf1b
	v_sub_nc_u32_e32 v96, v33, v96                              ; 4cc0c121
	v_cmp_gt_u32_e64 s9, s9, v27                                ; d44c0009 00023609
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_dual_cndmask_b32 v93, 0, v93 :: v_dual_add_nc_u32 v26, v26, v96 ; ca60ba80 5d1ac11a
	v_cmp_gt_u32_e32 vcc_lo, s8, v26                            ; 7c983408
	s_and_b32 s9, s9, vcc_lo                                    ; 8b096a09
	v_cmp_gt_u32_e32 vcc_lo, 9, v33                             ; 7c984289
	s_and_b32 vcc_lo, s9, vcc_lo                                ; 8b6a6a09
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v26, 0, v26 :: v_dual_cndmask_b32 v27, 0, v27 ; ca523480 1a1a3680
	s_clause 0x3                                                ; bf850003
	image_load v[10:11], v[15:17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080a0f
	image_load v[4:5], [v3, v5, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 00080403 00001105
	image_load v[32:33], [v93, v92, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008205d 0000115c
	image_load v[16:17], [v26, v27, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f89 0008101a 0000111b
	v_mad_u32_u24 v41, 9, v42, v41                              ; d60b0029 04a65489
	v_add_nc_u32_e32 v42, 32, v42                               ; 4a5454a0
	v_mad_u32_u24 v23, 9, v49, v23                              ; d60b0017 045e6289
	v_add_nc_u32_e32 v49, 32, v49                               ; 4a6262a0
	v_mad_u32_u24 v60, 9, v61, v60                              ; d60b003c 04f27a89
	v_add_nc_u32_e32 v61, 32, v61                               ; 4a7a7aa0
	v_cndmask_b32_e32 v14, 0, v14, vcc_lo                       ; 021c1c80
	v_mad_u32_u24 v72, 9, v73, v72                              ; d60b0048 05229289
	v_add_nc_u32_e32 v73, 32, v73                               ; 4a9292a0
	v_lshrrev_b32_e32 v97, 2, v42                               ; 32c25482
	v_and_b32_e32 v42, 3, v42                                   ; 36545483
	v_lshrrev_b32_e32 v98, 2, v49                               ; 32c46282
	v_and_b32_e32 v49, 3, v49                                   ; 36626283
	v_lshrrev_b32_e32 v99, 2, v61                               ; 32c67a82
	v_and_b32_e32 v61, 3, v61                                   ; 367a7a83
	v_lshrrev_b32_e32 v100, 2, v73                              ; 32c89282
	v_and_b32_e32 v73, 3, v73                                   ; 36929283
	v_mul_lo_u32 v97, v97, s18                                  ; d72c0061 00002561
	v_mul_lo_u32 v98, v98, s18                                  ; d72c0062 00002562
	v_mul_lo_u32 v99, v99, s18                                  ; d72c0063 00002563
	v_mul_lo_u32 v100, v100, s18                                ; d72c0064 00002564
	v_add_lshl_u32 v46, v97, v46, 2                             ; d647002e 020a5d61
	v_add_lshl_u32 v97, v97, v44, 2                             ; d6470061 020a5961
	v_add_lshl_u32 v53, v98, v53, 2                             ; d6470035 020a6b62
	v_add_lshl_u32 v98, v98, v51, 2                             ; d6470062 020a6762
	v_add_lshl_u32 v65, v99, v65, 2                             ; d6470041 020a8363
	v_add_lshl_u32 v99, v99, v63, 2                             ; d6470063 020a7f63
	v_add_lshl_u32 v46, v46, v42, 3                             ; d647002e 020e552e
	v_add_lshl_u32 v97, v97, v42, 3                             ; d6470061 020e5561
	v_add_lshl_u32 v53, v53, v49, 3                             ; d6470035 020e6335
	v_add_lshl_u32 v77, v100, v77, 2                            ; d647004d 020a9b64
	v_add_lshl_u32 v100, v100, v75, 2                           ; d6470064 020a9764
	v_add_lshl_u32 v98, v98, v49, 3                             ; d6470062 020e6362
	v_add_lshl_u32 v65, v65, v61, 3                             ; d6470041 020e7b41
	v_add_lshl_u32 v99, v99, v61, 3                             ; d6470063 020e7b63
	v_add_lshl_u32 v77, v77, v73, 3                             ; d647004d 020e934d
	v_add_lshl_u32 v100, v100, v73, 3                           ; d6470064 020e9364
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[44:45], v46, s[24:27], 0 offen            ; e0540000 80462c2e
	buffer_load_b64 v[46:47], v97, s[24:27], 0 offen            ; e0540000 80462e61
	buffer_load_b64 v[48:49], v53, s[24:27], 0 offen            ; e0540000 80463035
	buffer_load_b64 v[50:51], v98, s[24:27], 0 offen            ; e0540000 80463262
	buffer_load_b64 v[52:53], v65, s[24:27], 0 offen            ; e0540000 80463441
	buffer_load_b64 v[54:55], v99, s[24:27], 0 offen            ; e0540000 80463663
	buffer_load_b64 v[64:65], v77, s[24:27], 0 offen            ; e0540000 8046404d
	buffer_load_b64 v[66:67], v100, s[24:27], 0 offen           ; e0540000 80464264
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v25, 5, v25, v24                              ; d60b0019 04623285
	v_lshlrev_b32_e32 v41, 4, v41                               ; 30525284
	v_lshlrev_b32_e32 v60, 4, v60                               ; 30787884
	v_lshlrev_b32_e32 v23, 4, v23                               ; 302e2e84
	v_lshlrev_b32_e32 v72, 4, v72                               ; 30909084
	v_lshl_or_b32 v18, v18, 16, v18                             ; d6560012 04492112
	v_lshl_or_b32 v22, v22, 16, v22                             ; d6560016 04592116
	v_lshl_or_b32 v36, v36, 16, v36                             ; d6560024 04912124
	v_lshl_or_b32 v40, v40, 16, v40                             ; d6560028 04a12128
	v_lshl_or_b32 v87, v87, 16, v87                             ; d6560057 055d2157
	v_lshl_or_b32 v90, v90, 16, v90                             ; d656005a 0569215a
	v_lshl_or_b32 v94, v94, 16, v94                             ; d656005e 0579215e
	v_lshl_or_b32 v14, v14, 16, v14                             ; d656000e 0439210e
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_lshlrev_b32_e32 v25, 4, v25                               ; 30323284
	s_waitcnt vmcnt(23)                                         ; bf895ff7
	v_and_b32_e32 v77, v7, v18                                  ; 369a2507
	v_and_b32_e32 v76, v6, v18                                  ; 36982506
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	v_and_b32_e32 v79, v9, v22                                  ; 369e2d09
	v_and_b32_e32 v78, v8, v22                                  ; 369c2d08
	ds_store_b128 v2, v[76:79]                                  ; db7c0000 00004c02
	v_mbcnt_lo_u32_b32 v101, -1, 0                              ; d71f0065 000100c1
	s_bfe_u32 s42, s13, 0x40015                                 ; 932aff0d 00040015
	s_waitcnt vmcnt(21)                                         ; bf8957f7
	v_and_b32_e32 v76, v12, v36                                 ; 3698490c
	v_and_b32_e32 v77, v13, v36                                 ; 369a490d
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	v_and_b32_e32 v78, v20, v40                                 ; 369c5114
	v_and_b32_e32 v79, v21, v40                                 ; 369e5115
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	s_mul_i32 s43, s42, 0xa00                                   ; 962bff2a 00000a00
	v_and_b32_e32 v102, 15, v101                                ; 36ccca8f
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_lshlrev_b32_e32 v104, 1, v102                             ; 30d0cc81
	v_mad_u32_u24 v103, 0x50, v102, s43                         ; d60b0067 00aeccff 00000050
	ds_store_b128 v25, v[76:79]                                 ; db7c0000 00004c19
	v_and_b32_e32 v101, -16, v101                               ; 36cacad0
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	v_lshlrev_b32_e32 v102, 2, v102                             ; 30cccc82
	s_lshr_b32 s44, s13, 3                                      ; 852c830d
	s_add_u32 s45, s13, 16                                      ; 802d900d
	v_lshlrev_b32_e32 v107, 4, v101                             ; 30d6ca84
	v_lshl_add_u32 v105, s44, 4, v104                           ; d6460069 05a1082c
	s_lshr_b32 s46, s45, 3                                      ; 852e832d
	s_lshl_b32 s42, s42, 10                                     ; 842a8a2a
	v_lshl_add_u32 v104, s46, 4, v104                           ; d6460068 05a1082e
	s_add_u32 s47, s42, s13                                     ; 802f0d2a
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d9
	s_lshr_b32 s47, s47, 2                                      ; 852f822f
	s_add_u32 s48, s42, s45                                     ; 80302d2a
	v_add_lshl_u32 v106, s47, v101, 4                           ; d647006a 0212ca2f
	v_lshl_add_u32 v108, s47, 4, v107                           ; d646006c 05ad082f
	s_lshr_b32 s48, s48, 2                                      ; 85308230
	v_add_lshl_u32 v109, s48, v101, 4                           ; d647006d 0212ca30
	v_add_nc_u32_e32 v106, v106, v102                           ; 4ad4cd6a
	v_add_nc_u32_e32 v108, v108, v102                           ; 4ad8cd6c
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_add_nc_u32_e32 v109, v109, v102                           ; 4adacd6d
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v41, v[28:31] offset:5120                     ; db7c1400 00001c29
	s_addk_i32 s42, 0x400                                       ; b7aa0400
	v_lshl_add_u32 v110, s48, 4, v107                           ; d646006e 05ad0830
	s_add_u32 s13, s42, s13                                     ; 800d0d2a
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	s_add_u32 s42, s42, s45                                     ; 802a2d2a
	v_add_nc_u32_e32 v110, v110, v102                           ; 4adccd6e
	v_add_lshl_u32 v111, s13, v101, 4                           ; d647006f 0212ca0d
	v_lshl_add_u32 v112, s13, 4, v107                           ; d6460070 05ad080d
	s_lshr_b32 s42, s42, 2                                      ; 852a822a
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870249
	v_lshl_add_u32 v107, s42, 4, v107                           ; d646006b 05ad082a
	v_add_lshl_u32 v101, s42, v101, 4                           ; d6470065 0212ca2a
	v_add_nc_u32_e32 v111, v111, v102                           ; 4adecd6f
	v_add_nc_u32_e32 v112, v112, v102                           ; 4ae0cd70
	v_add_nc_u32_e32 v107, v107, v102                           ; 4ad6cd6b
	v_add_nc_u32_e32 v101, v101, v102                           ; 4acacd65
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v23, v[56:59] offset:5120                     ; db7c1400 00003817
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v60, v[68:71] offset:5120                     ; db7c1400 0000443c
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v72, v[80:83] offset:5120                     ; db7c1400 00005048
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[120:121], v103                                ; d9d80000 78000067
	ds_load_b64 v[122:123], v103 offset:8                       ; d9d80008 7a000067
	ds_load_b64 v[124:125], v103 offset:16                      ; d9d80010 7c000067
	ds_load_b64 v[126:127], v103 offset:24                      ; d9d80018 7e000067
	ds_load_b64 v[128:129], v103 offset:1280                    ; d9d80500 80000067
	ds_load_b64 v[130:131], v103 offset:1288                    ; d9d80508 82000067
	ds_load_b64 v[132:133], v103 offset:1296                    ; d9d80510 84000067
	ds_load_b64 v[134:135], v103 offset:1304                    ; d9d80518 86000067
	ds_load_u16_d16 v136, v105 offset:5120                      ; da981400 88000069
	ds_load_u16_d16_hi v136, v105 offset:5264                   ; da9c1490 88000069
	ds_load_u16_d16 v137, v105 offset:5408                      ; da981520 89000069
	ds_load_u16_d16_hi v137, v105 offset:5552                   ; da9c15b0 89000069
	ds_load_u16_d16 v138, v105 offset:5696                      ; da981640 8a000069
	ds_load_u16_d16_hi v138, v105 offset:5840                   ; da9c16d0 8a000069
	ds_load_u16_d16 v139, v105 offset:5984                      ; da981760 8b000069
	ds_load_u16_d16_hi v139, v105 offset:6128                   ; da9c17f0 8b000069
	ds_load_u16_d16 v140, v105 offset:6272                      ; da981880 8c000069
	ds_load_u16_d16_hi v140, v105 offset:6416                   ; da9c1910 8c000069
	ds_load_u16_d16 v141, v105 offset:6560                      ; da9819a0 8d000069
	ds_load_u16_d16_hi v141, v105 offset:6704                   ; da9c1a30 8d000069
	ds_load_u16_d16 v142, v105 offset:6848                      ; da981ac0 8e000069
	ds_load_u16_d16_hi v142, v105 offset:6992                   ; da9c1b50 8e000069
	ds_load_u16_d16 v143, v105 offset:7136                      ; da981be0 8f000069
	ds_load_u16_d16_hi v143, v105 offset:7280                   ; da9c1c70 8f000069
	ds_load_u16_d16 v144, v104 offset:5120                      ; da981400 90000068
	ds_load_u16_d16_hi v144, v104 offset:5264                   ; da9c1490 90000068
	ds_load_u16_d16 v145, v104 offset:5408                      ; da981520 91000068
	ds_load_u16_d16_hi v145, v104 offset:5552                   ; da9c15b0 91000068
	ds_load_u16_d16 v146, v104 offset:5696                      ; da981640 92000068
	ds_load_u16_d16_hi v146, v104 offset:5840                   ; da9c16d0 92000068
	ds_load_u16_d16 v147, v104 offset:5984                      ; da981760 93000068
	ds_load_u16_d16_hi v147, v104 offset:6128                   ; da9c17f0 93000068
	ds_load_u16_d16 v148, v104 offset:6272                      ; da981880 94000068
	ds_load_u16_d16_hi v148, v104 offset:6416                   ; da9c1910 94000068
	ds_load_u16_d16 v149, v104 offset:6560                      ; da9819a0 95000068
	ds_load_u16_d16_hi v149, v104 offset:6704                   ; da9c1a30 95000068
	ds_load_u16_d16 v150, v104 offset:6848                      ; da981ac0 96000068
	ds_load_u16_d16_hi v150, v104 offset:6992                   ; da9c1b50 96000068
	ds_load_u16_d16 v151, v104 offset:7136                      ; da981be0 97000068
	ds_load_u16_d16_hi v151, v104 offset:7280                   ; da9c1c70 97000068
	ds_load_b64 v[152:153], v103 offset:32                      ; d9d80020 98000067
	ds_load_b64 v[154:155], v103 offset:40                      ; d9d80028 9a000067
	ds_load_b64 v[156:157], v103 offset:48                      ; d9d80030 9c000067
	ds_load_b64 v[158:159], v103 offset:56                      ; d9d80038 9e000067
	ds_load_b64 v[160:161], v103 offset:1312                    ; d9d80520 a0000067
	ds_load_b64 v[162:163], v103 offset:1320                    ; d9d80528 a2000067
	ds_load_b64 v[164:165], v103 offset:1328                    ; d9d80530 a4000067
	ds_load_b64 v[166:167], v103 offset:1336                    ; d9d80538 a6000067
	ds_load_u16_d16 v168, v105 offset:7424                      ; da981d00 a8000069
	ds_load_u16_d16_hi v168, v105 offset:7568                   ; da9c1d90 a8000069
	ds_load_u16_d16 v169, v105 offset:7712                      ; da981e20 a9000069
	ds_load_u16_d16_hi v169, v105 offset:7856                   ; da9c1eb0 a9000069
	ds_load_u16_d16 v170, v105 offset:8000                      ; da981f40 aa000069
	ds_load_u16_d16_hi v170, v105 offset:8144                   ; da9c1fd0 aa000069
	ds_load_u16_d16 v171, v105 offset:8288                      ; da982060 ab000069
	ds_load_u16_d16_hi v171, v105 offset:8432                   ; da9c20f0 ab000069
	ds_load_u16_d16 v172, v105 offset:8576                      ; da982180 ac000069
	ds_load_u16_d16_hi v172, v105 offset:8720                   ; da9c2210 ac000069
	ds_load_u16_d16 v173, v105 offset:8864                      ; da9822a0 ad000069
	ds_load_u16_d16_hi v173, v105 offset:9008                   ; da9c2330 ad000069
	ds_load_u16_d16 v174, v105 offset:9152                      ; da9823c0 ae000069
	ds_load_u16_d16_hi v174, v105 offset:9296                   ; da9c2450 ae000069
	ds_load_u16_d16 v175, v105 offset:9440                      ; da9824e0 af000069
	ds_load_u16_d16_hi v175, v105 offset:9584                   ; da9c2570 af000069
	ds_load_u16_d16 v176, v104 offset:7424                      ; da981d00 b0000068
	ds_load_u16_d16_hi v176, v104 offset:7568                   ; da9c1d90 b0000068
	ds_load_u16_d16 v177, v104 offset:7712                      ; da981e20 b1000068
	ds_load_u16_d16_hi v177, v104 offset:7856                   ; da9c1eb0 b1000068
	ds_load_u16_d16 v178, v104 offset:8000                      ; da981f40 b2000068
	ds_load_u16_d16_hi v178, v104 offset:8144                   ; da9c1fd0 b2000068
	ds_load_u16_d16 v179, v104 offset:8288                      ; da982060 b3000068
	ds_load_u16_d16_hi v179, v104 offset:8432                   ; da9c20f0 b3000068
	ds_load_u16_d16 v180, v104 offset:8576                      ; da982180 b4000068
	ds_load_u16_d16_hi v180, v104 offset:8720                   ; da9c2210 b4000068
	ds_load_u16_d16 v181, v104 offset:8864                      ; da9822a0 b5000068
	ds_load_u16_d16_hi v181, v104 offset:9008                   ; da9c2330 b5000068
	ds_load_u16_d16 v182, v104 offset:9152                      ; da9823c0 b6000068
	ds_load_u16_d16_hi v182, v104 offset:9296                   ; da9c2450 b6000068
	ds_load_u16_d16 v183, v104 offset:9440                      ; da9824e0 b7000068
	ds_load_u16_d16_hi v183, v104 offset:9584                   ; da9c2570 b7000068
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[184:191], v[120:127], v[136:143], 0 ; cc4040b8 1a031178
	v_wmma_f32_16x16x16_f16 v[192:199], v[128:135], v[136:143], 0 ; cc4040c0 1a031180
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v28, v10, v87                                 ; 3638af0a
	v_and_b32_e32 v29, v11, v87                                 ; 363aaf0b
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[80:87], v[120:127], v[144:151], 0 ; cc404050 1a032178
	v_wmma_f32_16x16x16_f16 v[120:127], v[128:135], v[144:151], 0 ; cc404078 1a032180
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v31, v5, v90                                  ; 363eb505
	v_and_b32_e32 v30, v4, v90                                  ; 363cb504
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v5, v33, v94                                  ; 360abd21
	v_and_b32_e32 v4, v32, v94                                  ; 3608bd20
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v7, v17, v14                                  ; 360e1d11
	v_and_b32_e32 v6, v16, v14                                  ; 360c1d10
	ds_store_b128 v2, v[28:31] offset:2560                      ; db7c0a00 00001c02
	ds_store_b128 v25, v[4:7] offset:2560                       ; db7c0a00 00000419
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v41, v[44:47] offset:9728                     ; db7c2600 00002c29
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v23, v[48:51] offset:9728                     ; db7c2600 00003017
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v60, v[52:55] offset:9728                     ; db7c2600 0000343c
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v72, v[64:67] offset:9728                     ; db7c2600 00004048
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v103 offset:2560                        ; d9d80a00 08000067
	ds_load_b64 v[10:11], v103 offset:2568                      ; d9d80a08 0a000067
	ds_load_b64 v[12:13], v103 offset:2576                      ; d9d80a10 0c000067
	ds_load_b64 v[14:15], v103 offset:2584                      ; d9d80a18 0e000067
	ds_load_b64 v[16:17], v103 offset:3840                      ; d9d80f00 10000067
	ds_load_b64 v[18:19], v103 offset:3848                      ; d9d80f08 12000067
	ds_load_b64 v[20:21], v103 offset:3856                      ; d9d80f10 14000067
	ds_load_b64 v[22:23], v103 offset:3864                      ; d9d80f18 16000067
	ds_load_u16_d16 v24, v105 offset:9728                       ; da982600 18000069
	ds_load_u16_d16_hi v24, v105 offset:9872                    ; da9c2690 18000069
	ds_load_u16_d16 v25, v105 offset:10016                      ; da982720 19000069
	ds_load_u16_d16_hi v25, v105 offset:10160                   ; da9c27b0 19000069
	ds_load_u16_d16 v26, v105 offset:10304                      ; da982840 1a000069
	ds_load_u16_d16_hi v26, v105 offset:10448                   ; da9c28d0 1a000069
	ds_load_u16_d16 v27, v105 offset:10592                      ; da982960 1b000069
	ds_load_u16_d16_hi v27, v105 offset:10736                   ; da9c29f0 1b000069
	ds_load_u16_d16 v28, v105 offset:10880                      ; da982a80 1c000069
	ds_load_u16_d16_hi v28, v105 offset:11024                   ; da9c2b10 1c000069
	ds_load_u16_d16 v29, v105 offset:11168                      ; da982ba0 1d000069
	ds_load_u16_d16_hi v29, v105 offset:11312                   ; da9c2c30 1d000069
	ds_load_u16_d16 v30, v105 offset:11456                      ; da982cc0 1e000069
	ds_load_u16_d16_hi v30, v105 offset:11600                   ; da9c2d50 1e000069
	ds_load_u16_d16 v31, v105 offset:11744                      ; da982de0 1f000069
	ds_load_u16_d16_hi v31, v105 offset:11888                   ; da9c2e70 1f000069
	ds_load_u16_d16 v32, v104 offset:9728                       ; da982600 20000068
	ds_load_u16_d16_hi v32, v104 offset:9872                    ; da9c2690 20000068
	ds_load_u16_d16 v33, v104 offset:10016                      ; da982720 21000068
	ds_load_u16_d16_hi v33, v104 offset:10160                   ; da9c27b0 21000068
	ds_load_u16_d16 v34, v104 offset:10304                      ; da982840 22000068
	ds_load_u16_d16_hi v34, v104 offset:10448                   ; da9c28d0 22000068
	ds_load_u16_d16 v35, v104 offset:10592                      ; da982960 23000068
	ds_load_u16_d16_hi v35, v104 offset:10736                   ; da9c29f0 23000068
	ds_load_u16_d16 v36, v104 offset:10880                      ; da982a80 24000068
	ds_load_u16_d16_hi v36, v104 offset:11024                   ; da9c2b10 24000068
	ds_load_u16_d16 v37, v104 offset:11168                      ; da982ba0 25000068
	ds_load_u16_d16_hi v37, v104 offset:11312                   ; da9c2c30 25000068
	ds_load_u16_d16 v38, v104 offset:11456                      ; da982cc0 26000068
	ds_load_u16_d16_hi v38, v104 offset:11600                   ; da9c2d50 26000068
	ds_load_u16_d16 v39, v104 offset:11744                      ; da982de0 27000068
	ds_load_u16_d16_hi v39, v104 offset:11888                   ; da9c2e70 27000068
	ds_load_b64 v[40:41], v103 offset:2592                      ; d9d80a20 28000067
	ds_load_b64 v[42:43], v103 offset:2600                      ; d9d80a28 2a000067
	ds_load_b64 v[44:45], v103 offset:2608                      ; d9d80a30 2c000067
	ds_load_b64 v[46:47], v103 offset:2616                      ; d9d80a38 2e000067
	ds_load_b64 v[48:49], v103 offset:3872                      ; d9d80f20 30000067
	ds_load_b64 v[50:51], v103 offset:3880                      ; d9d80f28 32000067
	ds_load_b64 v[52:53], v103 offset:3888                      ; d9d80f30 34000067
	ds_load_b64 v[54:55], v103 offset:3896                      ; d9d80f38 36000067
	ds_load_u16_d16 v56, v105 offset:12032                      ; da982f00 38000069
	ds_load_u16_d16_hi v56, v105 offset:12176                   ; da9c2f90 38000069
	ds_load_u16_d16 v57, v105 offset:12320                      ; da983020 39000069
	ds_load_u16_d16_hi v57, v105 offset:12464                   ; da9c30b0 39000069
	ds_load_u16_d16 v58, v105 offset:12608                      ; da983140 3a000069
	ds_load_u16_d16_hi v58, v105 offset:12752                   ; da9c31d0 3a000069
	ds_load_u16_d16 v59, v105 offset:12896                      ; da983260 3b000069
	ds_load_u16_d16_hi v59, v105 offset:13040                   ; da9c32f0 3b000069
	ds_load_u16_d16 v60, v105 offset:13184                      ; da983380 3c000069
	ds_load_u16_d16_hi v60, v105 offset:13328                   ; da9c3410 3c000069
	ds_load_u16_d16 v61, v105 offset:13472                      ; da9834a0 3d000069
	ds_load_u16_d16_hi v61, v105 offset:13616                   ; da9c3530 3d000069
	ds_load_u16_d16 v62, v105 offset:13760                      ; da9835c0 3e000069
	ds_load_u16_d16_hi v62, v105 offset:13904                   ; da9c3650 3e000069
	ds_load_u16_d16 v63, v105 offset:14048                      ; da9836e0 3f000069
	ds_load_u16_d16_hi v63, v105 offset:14192                   ; da9c3770 3f000069
	ds_load_u16_d16 v64, v104 offset:12032                      ; da982f00 40000068
	ds_load_u16_d16_hi v64, v104 offset:12176                   ; da9c2f90 40000068
	ds_load_u16_d16 v65, v104 offset:12320                      ; da983020 41000068
	ds_load_u16_d16_hi v65, v104 offset:12464                   ; da9c30b0 41000068
	ds_load_u16_d16 v66, v104 offset:12608                      ; da983140 42000068
	ds_load_u16_d16_hi v66, v104 offset:12752                   ; da9c31d0 42000068
	ds_load_u16_d16 v67, v104 offset:12896                      ; da983260 43000068
	ds_load_u16_d16_hi v67, v104 offset:13040                   ; da9c32f0 43000068
	ds_load_u16_d16 v68, v104 offset:13184                      ; da983380 44000068
	ds_load_u16_d16_hi v68, v104 offset:13328                   ; da9c3410 44000068
	ds_load_u16_d16 v69, v104 offset:13472                      ; da9834a0 45000068
	ds_load_u16_d16_hi v69, v104 offset:13616                   ; da9c3530 45000068
	ds_load_u16_d16 v70, v104 offset:13760                      ; da9835c0 46000068
	ds_load_u16_d16_hi v70, v104 offset:13904                   ; da9c3650 46000068
	ds_load_u16_d16 v71, v104 offset:14048                      ; da9836e0 47000068
	ds_load_u16_d16_hi v71, v104 offset:14192                   ; da9c3770 47000068
	v_wmma_f32_16x16x16_f16 v[184:191], v[152:159], v[168:175], v[184:191] ; cc4040b8 1ee35198
	v_wmma_f32_16x16x16_f16 v[192:199], v[160:167], v[168:175], v[192:199] ; cc4040c0 1f0351a0
	v_wmma_f32_16x16x16_f16 v[80:87], v[152:159], v[176:183], v[80:87] ; cc404050 1d436198
	v_wmma_f32_16x16x16_f16 v[120:127], v[160:167], v[176:183], v[120:127] ; cc404078 1de361a0
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[184:191], v[8:15], v[24:31], v[184:191] ; cc4040b8 1ee23108
	v_wmma_f32_16x16x16_f16 v[192:199], v[16:23], v[24:31], v[192:199] ; cc4040c0 1f023110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_wmma_f32_16x16x16_f16 v[80:87], v[8:15], v[32:39], v[80:87] ; cc404050 1d424108
	v_wmma_f32_16x16x16_f16 v[120:127], v[16:23], v[32:39], v[120:127] ; cc404078 1de24110
	v_wmma_f32_16x16x16_f16 v[184:191], v[40:47], v[56:63], v[184:191] ; cc4040b8 1ee27128
	v_wmma_f32_16x16x16_f16 v[192:199], v[48:55], v[56:63], v[192:199] ; cc4040c0 1f027130
	v_wmma_f32_16x16x16_f16 v[80:87], v[40:47], v[64:71], v[80:87] ; cc404050 1d428128
	v_wmma_f32_16x16x16_f16 v[120:127], v[48:55], v[64:71], v[120:127] ; cc404078 1de28130
	ds_store_2addr_stride64_b32 v106, v184, v185 offset1:2      ; d83c0200 00b9b86a
	ds_store_2addr_stride64_b32 v108, v186, v187 offset0:4 offset1:6 ; d83c0604 00bbba6c
	ds_store_2addr_stride64_b32 v108, v188, v189 offset0:8 offset1:10 ; d83c0a08 00bdbc6c
	ds_store_2addr_stride64_b32 v108, v190, v191 offset0:12 offset1:14 ; d83c0e0c 00bfbe6c
	ds_store_2addr_stride64_b32 v109, v80, v81 offset1:2        ; d83c0200 0051506d
	ds_store_2addr_stride64_b32 v110, v82, v83 offset0:4 offset1:6 ; d83c0604 0053526e
	ds_store_2addr_stride64_b32 v110, v84, v85 offset0:8 offset1:10 ; d83c0a08 0055546e
	ds_store_2addr_stride64_b32 v110, v86, v87 offset0:12 offset1:14 ; d83c0e0c 0057566e
	ds_store_2addr_stride64_b32 v111, v192, v193 offset1:2      ; d83c0200 00c1c06f
	ds_store_2addr_stride64_b32 v112, v194, v195 offset0:4 offset1:6 ; d83c0604 00c3c270
	ds_store_2addr_stride64_b32 v112, v196, v197 offset0:8 offset1:10 ; d83c0a08 00c5c470
	ds_store_2addr_stride64_b32 v112, v198, v199 offset0:12 offset1:14 ; d83c0e0c 00c7c670
	ds_store_2addr_stride64_b32 v101, v120, v121 offset1:2      ; d83c0200 00797865
	ds_store_2addr_stride64_b32 v107, v122, v123 offset0:4 offset1:6 ; d83c0604 007b7a6b
	ds_store_2addr_stride64_b32 v107, v124, v125 offset0:8 offset1:10 ; d83c0a08 007d7c6b
	ds_store_2addr_stride64_b32 v107, v126, v127 offset0:12 offset1:14 ; d83c0e0c 007f7e6b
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
