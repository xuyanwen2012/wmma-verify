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
	s_cbranch_scc0 BB16                                         ; bfa1039c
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
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_min_u32_e32 v3, s1, v3                                    ; 26060601
	v_lshrrev_b32_e32 v1, 5, v1                                 ; 32020285
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_mul_f32_e32 v4, 0x4f7ffffe, v4                            ; 100808ff 4f7ffffe
	v_lshlrev_b32_e32 v11, 1, v1                                ; 30160281
	v_and_b32_e32 v13, 0x7fffffff, v1                           ; 361a02ff 7fffffff
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_cvt_u32_f32_e32 v4, v4                                    ; 7e080f04
	v_readfirstlane_b32 s7, v4                                  ; 7e0e0504
	s_mul_i32 s12, s16, s7                                      ; 960c0710
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(VALU_DEP_1) ; bf8700d9
	s_sub_i32 s12, 0, s12                                       ; 818c0c80
	v_lshrrev_b32_e32 v12, 2, v11                               ; 32181682
	s_mul_hi_u32 s12, s7, s12                                   ; 968c0c07
	s_mov_b32 s15, 0x157f0                                      ; be8f00ff 000157f0
	s_add_u32 s7, s7, s12                                       ; 80070c07
	v_mad_i32_i24 v14, v12, -2, v13                             ; d60a000e 0435850c
	v_mul_hi_u32 v5, v3, s7                                     ; d72d0005 00000f03
	v_mul_lo_u32 v14, s15, v14                                  ; d72c000e 00021c0f
	v_mul_lo_u32 v6, v5, s16                                    ; d72c0006 00002105
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_sub_nc_u32_e32 v3, v3, v6                                 ; 4c060d03
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_cndmask_b32_e32 v5, v5, v9, vcc_lo                        ; 020a1305
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v10, 1, v5 ; ca600f03 030a0a81
	v_cmp_gt_u32_e32 vcc_lo, 4, v13                             ; 7c981a84
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_dual_mov_b32 v18, 0 :: v_dual_add_nc_u32 v11, 1, v11      ; ca200080 120a1681
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870243
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	v_lshrrev_b32_e32 v20, 2, v11                               ; 32281682
	v_lshrrev_b32_e32 v11, 1, v11                               ; 32161681
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_mad_i32_i24 v21, v20, -2, v11                             ; d60a0015 042d8514
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_mul_lo_u32 v21, s15, v21                                  ; d72c0015 00022a0f
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	v_dual_mov_b32 v15, 0xffff :: v_dual_add_nc_u32 v14, v3, v14 ; ca2000ff 0f0e1d03 0000ffff
	v_mad_u32_u24 v12, s15, v12, v5                             ; d60b000c 0416180f
	v_mad_u32_u24 v20, s15, v20, v5                             ; d60b0014 0416280f
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e64 s19, s8, v14                               ; d44c0013 00021c08
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1) ; bf8704b3
	v_cmp_gt_u32_e64 s20, s9, v12                               ; d44c0014 00021809
	v_cmp_gt_u32_e64 s21, s9, v20                               ; d44c0015 00022809
	s_and_b32 s20, s20, s19                                     ; 8b141314
	s_and_b32 vcc_lo, s20, vcc_lo                               ; 8b6a6a14
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b9
	v_cndmask_b32_e32 v19, 0, v15, vcc_lo                       ; 02261e80
	v_cndmask_b32_e32 v17, 0, v12, vcc_lo                       ; 02221880
	v_dual_cndmask_b32 v16, 0, v14 :: v_dual_add_nc_u32 v3, v3, v21 ; ca601c80 10022b03
	v_cmp_gt_u32_e32 vcc_lo, s8, v3                             ; 7c980608
	s_and_b32 s21, s21, vcc_lo                                  ; 8b156a15
	v_cmp_gt_u32_e32 vcc_lo, 4, v11                             ; 7c981684
	s_and_b32 vcc_lo, s21, vcc_lo                               ; 8b6a6a15
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v24, 0, 1, vcc_lo                         ; d5010018 01a90280
	v_dual_cndmask_b32 v23, 0, v20 :: v_dual_cndmask_b32 v22, 0, v3 ; ca522880 17160680
	s_clause 0x1                                                ; bf850001
	image_load v[4:5], v[16:18], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080410
	image_load v22, v[22:24], s[32:39] dmask:0x3 dim:SQ_RSRC_IMG_3D unorm d16 ; f0020388 00081616
	v_add_nc_u32_e32 v25, 64, v0                                ; 4a3200c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v26, 0x7f, v25                                ; 263432ff 0000007f
	v_and_b32_e32 v27, 31, v26                                  ; 3636349f
	v_lshrrev_b32_e32 v26, 5, v26                               ; 32343485
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_add_nc_u32_e32 v28, s11, v27                              ; 4a38360b
	v_and_b32_e32 v37, 0x7fffffff, v26                          ; 364a34ff 7fffffff
	v_lshlrev_b32_e32 v35, 1, v26                               ; 30463481
	v_min_u32_e32 v28, s1, v28                                  ; 26383801
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870112
	v_lshrrev_b32_e32 v36, 2, v35                               ; 32484682
	v_mul_hi_u32 v29, v28, s7                                   ; d72d001d 00000f1c
	v_mad_i32_i24 v38, v36, -2, v37                             ; d60a0026 04958524
	v_add_nc_u32_e32 v35, 1, v35                                ; 4a464681
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_1) ; bf8700d2
	v_mul_lo_u32 v38, s15, v38                                  ; d72c0026 00024c0f
	v_lshrrev_b32_e32 v40, 2, v35                               ; 32504682
	v_add_nc_u32_e32 v33, 1, v29                                ; 4a423a81
	v_mul_lo_u32 v30, v29, s16                                  ; d72c001e 0000211d
	v_lshrrev_b32_e32 v35, 1, v35                               ; 32464681
	v_mad_i32_i24 v41, v40, -2, v35                             ; d60a0029 048d8528
	v_sub_nc_u32_e32 v28, v28, v30                              ; 4c383d1c
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_mul_lo_u32 v41, s15, v41                                  ; d72c0029 0002520f
	v_subrev_nc_u32_e32 v31, s16, v28                           ; 4e3e3810
	v_cmp_le_u32_e64 s22, s16, v28                              ; d44b0016 00023810
	v_cndmask_b32_e64 v28, v28, v31, s22                        ; d501001c 005a3f1c
	v_cndmask_b32_e64 v29, v29, v33, s22                        ; d501001d 005a431d
	v_cmp_gt_u32_e64 s30, 4, v37                                ; d44c001e 00024a84
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_subrev_nc_u32_e32 v32, s16, v28                           ; 4e403810
	v_cmp_le_u32_e64 s23, s16, v28                              ; d44b0017 00023810
	v_add_nc_u32_e32 v34, 1, v29                                ; 4a443a81
	v_cndmask_b32_e64 v28, v28, v32, s23                        ; d501001c 005e411c
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870112
	v_cndmask_b32_e64 v29, v29, v34, s23                        ; d501001d 005e451d
	v_mul_lo_u32 v28, v28, s4                                   ; d72c001c 0000091c
	v_mul_lo_u32 v29, v29, s0                                   ; d72c001d 0000011d
	v_subrev_nc_u32_e32 v28, s6, v28                            ; 4e383806
	v_cmp_gt_u32_e64 s31, 4, v35                                ; d44c001f 00024684
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_subrev_nc_u32_e32 v29, s5, v29                            ; 4e3a3a05
	v_add_nc_u32_e32 v38, v28, v38                              ; 4a4c4d1c
	v_add_nc_u32_e32 v28, v28, v41                              ; 4a38531c
	v_mad_u32_u24 v40, s15, v40, v29                            ; d60b0028 0476500f
	v_mad_u32_u24 v36, s15, v36, v29                            ; d60b0024 0476480f
	v_cmp_gt_u32_e64 s28, s8, v38                               ; d44c001c 00024c08
	v_cmp_gt_u32_e64 s8, s8, v28                                ; d44c0008 00023808
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1) ; bf8704b3
	v_cmp_gt_u32_e64 s29, s9, v36                               ; d44c001d 00024809
	v_cmp_gt_u32_e64 s9, s9, v40                                ; d44c0009 00025009
	s_and_b32 s29, s29, s28                                     ; 8b1d1c1d
	s_and_b32 s29, s29, s30                                     ; 8b1d1e1d
	s_and_b32 s9, s9, s8                                        ; 8b090809
	v_cndmask_b32_e64 v16, 0, v38, s29                          ; d5010010 00764c80
	v_cndmask_b32_e64 v17, 0, v36, s29                          ; d5010011 00764880
	s_and_b32 s9, s9, s31                                       ; 8b091f09
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v43, 0, v40, s9                           ; d501002b 00265080
	v_cndmask_b32_e64 v44, 0, 1, s9                             ; d501002c 00250280
	v_cndmask_b32_e64 v42, 0, v28, s9                           ; d501002a 00263880
	s_clause 0x1                                                ; bf850001
	image_load v[6:7], v[16:18], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080610
	image_load v42, v[42:44], s[32:39] dmask:0x3 dim:SQ_RSRC_IMG_3D unorm d16 ; f0020388 00082a2a
	s_movk_i32 s32, 0xff                                        ; b02000ff
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_cndmask_b32_e64 v39, 0, v15, s29                          ; d5010027 00761e80
	v_min_u32_e32 v25, s32, v25                                 ; 26323220
	v_min_u32_e32 v45, s32, v0                                  ; 265a0020
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_lshrrev_b32_e32 v52, 5, v25                               ; 32683285
	v_and_b32_e32 v53, 3, v25                                   ; 366a3283
	v_bfe_u32 v25, v25, 2, 3                                    ; d6100019 020d0519
	v_lshrrev_b32_e32 v46, 5, v45                               ; 325c5a85
	v_and_b32_e32 v47, 3, v45                                   ; 365e5a83
	v_bfe_u32 v45, v45, 2, 3                                    ; d610002d 020d052d
	s_add_u32 s33, s18, -1                                      ; 8021c112
	v_lshl_add_u32 v52, v52, 2, v53                             ; d6460034 04d50534
	v_lshl_add_u32 v54, v25, 1, s10                             ; d6460036 00290319
	v_lshl_add_u32 v46, v46, 2, v47                             ; d646002e 04bd052e
	v_lshl_add_u32 v48, v45, 1, s10                             ; d6460030 0029032d
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_and_b32_e32 v57, 3, v52                                   ; 36726883
	v_lshrrev_b32_e32 v55, 2, v52                               ; 326e6882
	v_min_u32_e32 v56, s33, v54                                 ; 26706c21
	v_add_nc_u32_e32 v54, 1, v54                                ; 4a6c6c81
	v_and_b32_e32 v51, 3, v46                                   ; 36665c83
	v_lshrrev_b32_e32 v49, 2, v46                               ; 32625c82
	v_min_u32_e32 v50, s33, v48                                 ; 26646021
	v_add_nc_u32_e32 v48, 1, v48                                ; 4a606081
	v_mul_lo_u32 v55, v55, s18                                  ; d72c0037 00002537
	v_min_u32_e32 v54, s33, v54                                 ; 266c6c21
	v_mul_lo_u32 v49, v49, s18                                  ; d72c0031 00002531
	v_min_u32_e32 v48, s33, v48                                 ; 26606021
	v_add_lshl_u32 v56, v55, v56, 2                             ; d6470038 020a7137
	v_add_lshl_u32 v55, v55, v54, 2                             ; d6470037 020a6d37
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870244
	v_add_lshl_u32 v50, v49, v50, 2                             ; d6470032 020a6531
	v_add_lshl_u32 v49, v49, v48, 2                             ; d6470031 020a6131
	v_add_lshl_u32 v56, v56, v57, 3                             ; d6470038 020e7338
	v_add_lshl_u32 v55, v55, v57, 3                             ; d6470037 020e7337
	v_add_lshl_u32 v50, v50, v51, 3                             ; d6470032 020e6732
	v_add_lshl_u32 v49, v49, v51, 3                             ; d6470031 020e6731
	s_clause 0x3                                                ; bf850003
	buffer_load_b64 v[8:9], v50, s[24:27], 0 offen              ; e0540000 80460832
	buffer_load_b64 v[10:11], v49, s[24:27], 0 offen            ; e0540000 80460a31
	buffer_load_b64 v[28:29], v56, s[24:27], 0 offen            ; e0540000 80461c38
	buffer_load_b64 v[30:31], v55, s[24:27], 0 offen            ; e0540000 80461e37
	v_add_nc_u32_e32 v58, 0x80, v0                              ; 4a7400ff 00000080
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v58, s32, v58                                 ; 26747420
	v_lshrrev_b32_e32 v59, 5, v58                               ; 32767485
	v_and_b32_e32 v60, 3, v58                                   ; 36787483
	v_bfe_u32 v58, v58, 2, 3                                    ; d610003a 020d053a
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v59, v59, 2, v60                             ; d646003b 04f1053b
	v_lshl_add_u32 v61, v58, 1, s10                             ; d646003d 0029033a
	v_lshrrev_b32_e32 v62, 2, v59                               ; 327c7682
	v_and_b32_e32 v64, 3, v59                                   ; 36807683
	v_min_u32_e32 v63, s33, v61                                 ; 267e7a21
	v_add_nc_u32_e32 v61, 1, v61                                ; 4a7a7a81
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870124
	v_mul_lo_u32 v62, v62, s18                                  ; d72c003e 0000253e
	v_min_u32_e32 v61, s33, v61                                 ; 267a7a21
	v_add_lshl_u32 v63, v62, v63, 2                             ; d647003f 020a7f3e
	v_add_lshl_u32 v62, v62, v61, 2                             ; d647003e 020a7b3e
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v63, v63, v64, 3                             ; d647003f 020e813f
	v_add_lshl_u32 v62, v62, v64, 3                             ; d647003e 020e813e
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[32:33], v63, s[24:27], 0 offen            ; e0540000 8046203f
	buffer_load_b64 v[34:35], v62, s[24:27], 0 offen            ; e0540000 8046223e
	v_add_nc_u32_e32 v65, 0xc0, v0                              ; 4a8200ff 000000c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v65, s32, v65                                 ; 26828220
	v_lshrrev_b32_e32 v66, 5, v65                               ; 32848285
	v_and_b32_e32 v67, 3, v65                                   ; 36868283
	v_bfe_u32 v65, v65, 2, 3                                    ; d6100041 020d0541
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v66, v66, 2, v67                             ; d6460042 050d0542
	v_lshl_add_u32 v68, v65, 1, s10                             ; d6460044 00290341
	v_lshrrev_b32_e32 v69, 2, v66                               ; 328a8482
	v_and_b32_e32 v71, 3, v66                                   ; 368e8483
	v_min_u32_e32 v70, s33, v68                                 ; 268c8821
	v_add_nc_u32_e32 v68, 1, v68                                ; 4a888881
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870124
	v_mul_lo_u32 v69, v69, s18                                  ; d72c0045 00002545
	v_min_u32_e32 v68, s33, v68                                 ; 26888821
	v_add_lshl_u32 v70, v69, v70, 2                             ; d6470046 020a8d45
	v_add_lshl_u32 v69, v69, v68, 2                             ; d6470045 020a8945
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v70, v70, v71, 3                             ; d6470046 020e8f46
	v_add_lshl_u32 v69, v69, v71, 3                             ; d6470045 020e8f45
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[48:49], v70, s[24:27], 0 offen            ; e0540000 80463046
	buffer_load_b64 v[50:51], v69, s[24:27], 0 offen            ; e0540000 80463245
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v27, 5, v27, v26                              ; d60b001b 046a3685
	v_mad_u32_u24 v46, 9, v46, v45                              ; d60b002e 04b65c89
	v_mad_u32_u24 v59, 9, v59, v58                              ; d60b003b 04ea7689
	v_mbcnt_lo_u32_b32 v73, -1, 0                               ; d71f0049 000100c1
	v_mad_u32_u24 v52, 9, v52, v25                              ; d60b0034 04666889
	v_lshl_or_b32 v19, v19, 16, v19                             ; d6560013 044d2113
	v_lshl_or_b32 v39, v39, 16, v39                             ; d6560027 049d2127
	v_mad_u32_u24 v66, 9, v66, v65                              ; d60b0042 05068489
	s_bfe_u32 s34, s13, 0x40015                                 ; 9322ff0d 00040015
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_lshlrev_b32_e32 v27, 4, v27                               ; 30363684
	v_lshlrev_b32_e32 v46, 4, v46                               ; 305c5c84
	v_lshlrev_b32_e32 v59, 4, v59                               ; 30767684
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	v_and_b32_e32 v74, 15, v73                                  ; 3694928f
	v_and_b32_e32 v73, -16, v73                                 ; 369292d0
	v_lshlrev_b32_e32 v52, 4, v52                               ; 30686884
	s_mul_i32 s35, s34, 0xa00                                   ; 9623ff22 00000a00
	v_lshlrev_b32_e32 v66, 4, v66                               ; 30848484
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_mad_u32_u24 v75, 0x50, v74, s35                           ; d60b004b 008e94ff 00000050
	v_lshlrev_b32_e32 v76, 1, v74                               ; 30989481
	v_lshlrev_b32_e32 v74, 2, v74                               ; 30949482
	v_dual_cndmask_b32 v72, 0, v15 :: v_dual_lshlrev_b32 v79, 4, v73 ; ca621e80 484e9284
	v_cndmask_b32_e64 v15, 0, v15, s9                           ; d501000f 00261e80
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s36, s13, 3                                      ; 8524830d
	s_add_u32 s37, s13, 16                                      ; 8025900d
	v_lshl_add_u32 v77, s36, 4, v76                             ; d646004d 05310824
	s_lshr_b32 s38, s37, 3                                      ; 85268325
	s_lshl_b32 s34, s34, 10                                     ; 84228a22
	v_lshl_add_u32 v76, s38, 4, v76                             ; d646004c 05310826
	s_add_u32 s39, s34, s13                                     ; 80270d22
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s39, s39, 2                                      ; 85278227
	s_add_u32 s40, s34, s37                                     ; 80282522
	v_lshl_add_u32 v80, s39, 4, v79                             ; d6460050 053d0827
	v_add_lshl_u32 v78, s39, v73, 4                             ; d647004e 02129227
	s_lshr_b32 s40, s40, 2                                      ; 85288228
	s_addk_i32 s34, 0x400                                       ; b7a20400
	v_add_lshl_u32 v81, s40, v73, 4                             ; d6470051 02129228
	v_lshl_add_u32 v82, s40, 4, v79                             ; d6460052 053d0828
	s_add_u32 s13, s34, s13                                     ; 800d0d22
	v_add_nc_u32_e32 v80, v80, v74                              ; 4aa09550
	v_add_nc_u32_e32 v78, v78, v74                              ; 4a9c954e
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v60, v4, v19                                  ; 36782704
	v_and_b32_e32 v61, v5, v19                                  ; 367a2705
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_dual_mov_b32 v63, 0 :: v_dual_and_b32 v62, v22, v72       ; ca240080 3f3e9116
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	s_add_u32 s34, s34, s37                                     ; 80222522
	v_add_nc_u32_e32 v81, v81, v74                              ; 4aa29551
	v_add_nc_u32_e32 v82, v82, v74                              ; 4aa49552
	v_add_lshl_u32 v83, s13, v73, 4                             ; d6470053 0212920d
	v_lshl_add_u32 v84, s13, 4, v79                             ; d6460054 053d080d
	s_lshr_b32 s34, s34, 2                                      ; 85228222
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870249
	v_add_lshl_u32 v73, s34, v73, 4                             ; d6470049 02129222
	v_lshl_add_u32 v79, s34, 4, v79                             ; d646004f 053d0822
	v_add_nc_u32_e32 v83, v83, v74                              ; 4aa69553
	v_add_nc_u32_e32 v84, v84, v74                              ; 4aa89554
	v_add_nc_u32_e32 v73, v73, v74                              ; 4a929549
	v_add_nc_u32_e32 v79, v79, v74                              ; 4a9e954f
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v17, v7, v39                                  ; 36224f07
	v_and_b32_e32 v16, v6, v39                                  ; 36204f06
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_dual_mov_b32 v19, 0 :: v_dual_and_b32 v18, v42, v15       ; ca240080 13121f2a
	ds_store_b128 v2, v[60:63]                                  ; db7c0000 00003c02
	ds_store_b128 v27, v[16:19]                                 ; db7c0000 0000101b
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v46, v[8:11] offset:5120                      ; db7c1400 0000082e
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v52, v[28:31] offset:5120                     ; db7c1400 00001c34
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v59, v[32:35] offset:5120                     ; db7c1400 0000203b
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v66, v[48:51] offset:5120                     ; db7c1400 00003042
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v75                                     ; d9d80000 0800004b
	ds_load_b64 v[10:11], v75 offset:8                          ; d9d80008 0a00004b
	ds_load_b64 v[12:13], v75 offset:16                         ; d9d80010 0c00004b
	ds_load_b64 v[14:15], v75 offset:24                         ; d9d80018 0e00004b
	ds_load_b64 v[16:17], v75 offset:1280                       ; d9d80500 1000004b
	ds_load_b64 v[18:19], v75 offset:1288                       ; d9d80508 1200004b
	ds_load_b64 v[20:21], v75 offset:1296                       ; d9d80510 1400004b
	ds_load_b64 v[22:23], v75 offset:1304                       ; d9d80518 1600004b
	ds_load_u16_d16 v24, v77 offset:5120                        ; da981400 1800004d
	ds_load_u16_d16_hi v24, v77 offset:5264                     ; da9c1490 1800004d
	ds_load_u16_d16 v25, v77 offset:5408                        ; da981520 1900004d
	ds_load_u16_d16_hi v25, v77 offset:5552                     ; da9c15b0 1900004d
	ds_load_u16_d16 v26, v77 offset:5696                        ; da981640 1a00004d
	ds_load_u16_d16_hi v26, v77 offset:5840                     ; da9c16d0 1a00004d
	ds_load_u16_d16 v27, v77 offset:5984                        ; da981760 1b00004d
	ds_load_u16_d16_hi v27, v77 offset:6128                     ; da9c17f0 1b00004d
	ds_load_u16_d16 v28, v77 offset:6272                        ; da981880 1c00004d
	ds_load_u16_d16_hi v28, v77 offset:6416                     ; da9c1910 1c00004d
	ds_load_u16_d16 v29, v77 offset:6560                        ; da9819a0 1d00004d
	ds_load_u16_d16_hi v29, v77 offset:6704                     ; da9c1a30 1d00004d
	ds_load_u16_d16 v30, v77 offset:6848                        ; da981ac0 1e00004d
	ds_load_u16_d16_hi v30, v77 offset:6992                     ; da9c1b50 1e00004d
	ds_load_u16_d16 v31, v77 offset:7136                        ; da981be0 1f00004d
	ds_load_u16_d16_hi v31, v77 offset:7280                     ; da9c1c70 1f00004d
	ds_load_u16_d16 v32, v76 offset:5120                        ; da981400 2000004c
	ds_load_u16_d16_hi v32, v76 offset:5264                     ; da9c1490 2000004c
	ds_load_u16_d16 v33, v76 offset:5408                        ; da981520 2100004c
	ds_load_u16_d16_hi v33, v76 offset:5552                     ; da9c15b0 2100004c
	ds_load_u16_d16 v34, v76 offset:5696                        ; da981640 2200004c
	ds_load_u16_d16_hi v34, v76 offset:5840                     ; da9c16d0 2200004c
	ds_load_u16_d16 v35, v76 offset:5984                        ; da981760 2300004c
	ds_load_u16_d16_hi v35, v76 offset:6128                     ; da9c17f0 2300004c
	ds_load_u16_d16 v36, v76 offset:6272                        ; da981880 2400004c
	ds_load_u16_d16_hi v36, v76 offset:6416                     ; da9c1910 2400004c
	ds_load_u16_d16 v37, v76 offset:6560                        ; da9819a0 2500004c
	ds_load_u16_d16_hi v37, v76 offset:6704                     ; da9c1a30 2500004c
	ds_load_u16_d16 v38, v76 offset:6848                        ; da981ac0 2600004c
	ds_load_u16_d16_hi v38, v76 offset:6992                     ; da9c1b50 2600004c
	ds_load_u16_d16 v39, v76 offset:7136                        ; da981be0 2700004c
	ds_load_u16_d16_hi v39, v76 offset:7280                     ; da9c1c70 2700004c
	ds_load_b64 v[40:41], v75 offset:32                         ; d9d80020 2800004b
	ds_load_b64 v[42:43], v75 offset:40                         ; d9d80028 2a00004b
	ds_load_b64 v[44:45], v75 offset:48                         ; d9d80030 2c00004b
	ds_load_b64 v[46:47], v75 offset:56                         ; d9d80038 2e00004b
	ds_load_b64 v[48:49], v75 offset:1312                       ; d9d80520 3000004b
	ds_load_b64 v[50:51], v75 offset:1320                       ; d9d80528 3200004b
	ds_load_b64 v[52:53], v75 offset:1328                       ; d9d80530 3400004b
	ds_load_b64 v[54:55], v75 offset:1336                       ; d9d80538 3600004b
	ds_load_u16_d16 v56, v77 offset:7424                        ; da981d00 3800004d
	ds_load_u16_d16_hi v56, v77 offset:7568                     ; da9c1d90 3800004d
	ds_load_u16_d16 v57, v77 offset:7712                        ; da981e20 3900004d
	ds_load_u16_d16_hi v57, v77 offset:7856                     ; da9c1eb0 3900004d
	ds_load_u16_d16 v58, v77 offset:8000                        ; da981f40 3a00004d
	ds_load_u16_d16_hi v58, v77 offset:8144                     ; da9c1fd0 3a00004d
	ds_load_u16_d16 v59, v77 offset:8288                        ; da982060 3b00004d
	ds_load_u16_d16_hi v59, v77 offset:8432                     ; da9c20f0 3b00004d
	ds_load_u16_d16 v60, v77 offset:8576                        ; da982180 3c00004d
	ds_load_u16_d16_hi v60, v77 offset:8720                     ; da9c2210 3c00004d
	ds_load_u16_d16 v61, v77 offset:8864                        ; da9822a0 3d00004d
	ds_load_u16_d16_hi v61, v77 offset:9008                     ; da9c2330 3d00004d
	ds_load_u16_d16 v62, v77 offset:9152                        ; da9823c0 3e00004d
	ds_load_u16_d16_hi v62, v77 offset:9296                     ; da9c2450 3e00004d
	ds_load_u16_d16 v63, v77 offset:9440                        ; da9824e0 3f00004d
	ds_load_u16_d16_hi v63, v77 offset:9584                     ; da9c2570 3f00004d
	ds_load_u16_d16 v64, v76 offset:7424                        ; da981d00 4000004c
	ds_load_u16_d16_hi v64, v76 offset:7568                     ; da9c1d90 4000004c
	ds_load_u16_d16 v65, v76 offset:7712                        ; da981e20 4100004c
	ds_load_u16_d16_hi v65, v76 offset:7856                     ; da9c1eb0 4100004c
	ds_load_u16_d16 v66, v76 offset:8000                        ; da981f40 4200004c
	ds_load_u16_d16_hi v66, v76 offset:8144                     ; da9c1fd0 4200004c
	ds_load_u16_d16 v67, v76 offset:8288                        ; da982060 4300004c
	ds_load_u16_d16_hi v67, v76 offset:8432                     ; da9c20f0 4300004c
	ds_load_u16_d16 v68, v76 offset:8576                        ; da982180 4400004c
	ds_load_u16_d16_hi v68, v76 offset:8720                     ; da9c2210 4400004c
	ds_load_u16_d16 v69, v76 offset:8864                        ; da9822a0 4500004c
	ds_load_u16_d16_hi v69, v76 offset:9008                     ; da9c2330 4500004c
	ds_load_u16_d16 v70, v76 offset:9152                        ; da9823c0 4600004c
	ds_load_u16_d16_hi v70, v76 offset:9296                     ; da9c2450 4600004c
	ds_load_u16_d16 v71, v76 offset:9440                        ; da9824e0 4700004c
	ds_load_u16_d16_hi v71, v76 offset:9584                     ; da9c2570 4700004c
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[88:95], v[8:15], v[24:31], 0      ; cc404058 1a023108
	v_wmma_f32_16x16x16_f16 v[96:103], v[16:23], v[24:31], 0    ; cc404060 1a023110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_wmma_f32_16x16x16_f16 v[24:31], v[8:15], v[32:39], 0      ; cc404018 1a024108
	v_wmma_f32_16x16x16_f16 v[8:15], v[16:23], v[32:39], 0      ; cc404008 1a024110
	v_wmma_f32_16x16x16_f16 v[88:95], v[40:47], v[56:63], v[88:95] ; cc404058 1d627128
	v_wmma_f32_16x16x16_f16 v[96:103], v[48:55], v[56:63], v[96:103] ; cc404060 1d827130
	v_wmma_f32_16x16x16_f16 v[24:31], v[40:47], v[64:71], v[24:31] ; cc404018 1c628128
	v_wmma_f32_16x16x16_f16 v[8:15], v[48:55], v[64:71], v[8:15] ; cc404008 1c228130
	ds_store_2addr_stride64_b32 v78, v88, v89 offset1:2         ; d83c0200 0059584e
	ds_store_2addr_stride64_b32 v80, v90, v91 offset0:4 offset1:6 ; d83c0604 005b5a50
	ds_store_2addr_stride64_b32 v80, v92, v93 offset0:8 offset1:10 ; d83c0a08 005d5c50
	ds_store_2addr_stride64_b32 v80, v94, v95 offset0:12 offset1:14 ; d83c0e0c 005f5e50
	ds_store_2addr_stride64_b32 v81, v24, v25 offset1:2         ; d83c0200 00191851
	ds_store_2addr_stride64_b32 v82, v26, v27 offset0:4 offset1:6 ; d83c0604 001b1a52
	ds_store_2addr_stride64_b32 v82, v28, v29 offset0:8 offset1:10 ; d83c0a08 001d1c52
	ds_store_2addr_stride64_b32 v82, v30, v31 offset0:12 offset1:14 ; d83c0e0c 001f1e52
	ds_store_2addr_stride64_b32 v83, v96, v97 offset1:2         ; d83c0200 00616053
	ds_store_2addr_stride64_b32 v84, v98, v99 offset0:4 offset1:6 ; d83c0604 00636254
	ds_store_2addr_stride64_b32 v84, v100, v101 offset0:8 offset1:10 ; d83c0a08 00656454
	ds_store_2addr_stride64_b32 v84, v102, v103 offset0:12 offset1:14 ; d83c0e0c 00676654
	ds_store_2addr_stride64_b32 v73, v8, v9 offset1:2           ; d83c0200 00090849
	ds_store_2addr_stride64_b32 v79, v10, v11 offset0:4 offset1:6 ; d83c0604 000b0a4f
	ds_store_2addr_stride64_b32 v79, v12, v13 offset0:8 offset1:10 ; d83c0a08 000d0c4f
	ds_store_2addr_stride64_b32 v79, v14, v15 offset0:12 offset1:14 ; d83c0e0c 000f0e4f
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
