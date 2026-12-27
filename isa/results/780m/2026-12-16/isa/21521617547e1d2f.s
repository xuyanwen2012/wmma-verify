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
	s_cbranch_scc0 BB20                                         ; bfa1066d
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
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c9
	s_mul_hi_u32 s12, s7, s12                                   ; 968c0c07
	s_mov_b32 s15, 0x9009009                                    ; be8f00ff 09009009
	v_add_nc_u32_e64 v12, v11, 1 clamp                          ; d525800c 0001030b
	s_add_u32 s7, s7, s12                                       ; 80070c07
	v_mul_hi_u32 v5, v3, s7                                     ; d72d0005 00000f03
	v_mul_hi_u32 v12, v12, s15                                  ; d72d000c 00001f0c
	s_mov_b32 s20, 0xaaaaaaab                                   ; be9400ff aaaaaaab
	v_mul_lo_u32 v6, v5, s16                                    ; d72c0006 00002105
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	v_lshrrev_b32_e32 v12, 4, v12                               ; 32181884
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_mul_hi_u32 v14, v12, s20                                  ; d72d000e 0000290c
	v_sub_nc_u32_e32 v3, v3, v6                                 ; 4c060d03
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	s_movk_i32 s19, 0x1c7                                       ; b01301c7
	v_lshrrev_b32_e32 v14, 1, v14                               ; 321c1c81
	v_mul_lo_u32 v13, s19, v12                                  ; d72c000d 00021813
	v_cndmask_b32_e32 v5, v5, v9, vcc_lo                        ; 020a1305
	v_lshl_add_u32 v15, v14, 1, v14                             ; d646000f 0439030e
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v10, 1, v5 ; ca600f03 030a0a81
	s_movk_i32 s21, 0x71c                                       ; b015071c
	v_sub_nc_u32_e32 v15, v12, v15                              ; 4c1e1f0c
	v_sub_nc_u32_e32 v13, v11, v13                              ; 4c1a1b0b
	v_add_nc_u32_e32 v22, 1, v11                                ; 4a2c1681
	v_cmp_gt_u32_e32 vcc_lo, 9, v12                             ; 7c981889
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_lshlrev_b32_e32 v16, 2, v13                               ; 30201a82
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	v_add_nc_u32_e64 v23, v22, 1 clamp                          ; d5258017 00010316
	v_add_nc_u32_e32 v18, 2, v16                                ; 4a242082
	v_add_nc_u32_e32 v17, 1, v16                                ; 4a222081
	v_cmp_gt_u32_e64 s22, s21, v16                              ; d44c0016 00022015
	v_add_nc_u32_e32 v16, 3, v16                                ; 4a202083
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_mul_hi_u32 v23, v23, s15                                  ; d72d0017 00001f17
	v_cmp_gt_u32_e64 s23, s21, v17                              ; d44c0017 00022215
	v_cmp_gt_u32_e64 s28, s21, v18                              ; d44c001c 00022415
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	v_cmp_gt_u32_e64 s29, s21, v16                              ; d44c001d 00022015
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	v_lshrrev_b32_e32 v23, 4, v23                               ; 322e2e84
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3) ; bf870194
	v_add_nc_u32_e32 v14, v5, v14                               ; 4a1c1d05
	v_add_nc_u32_e32 v15, v3, v15                               ; 4a1e1f03
	v_mul_hi_u32 v25, v23, s20                                  ; d72d0019 00002917
	v_mul_lo_u32 v24, s19, v23                                  ; d72c0018 00022e13
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e64 s31, s9, v14                               ; d44c001f 00021c09
	v_cmp_gt_u32_e64 s30, s8, v15                               ; d44c001e 00021e08
	v_lshrrev_b32_e32 v25, 1, v25                               ; 32323281
	s_and_b32 s31, s31, s30                                     ; 8b1f1e1f
	v_sub_nc_u32_e32 v22, v22, v24                              ; 4c2c3116
	v_lshl_add_u32 v26, v25, 1, v25                             ; d646001a 04650319
	v_add_nc_u32_e32 v25, v5, v25                               ; 4a323305
	s_and_b32 vcc_lo, s31, vcc_lo                               ; 8b6a6a1f
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_lshlrev_b32_e32 v27, 2, v22                               ; 30362c82
	s_and_b32 s22, vcc_lo, s22                                  ; 8b16166a
	s_and_b32 s23, vcc_lo, s23                                  ; 8b17176a
	s_and_b32 s28, vcc_lo, s28                                  ; 8b1c1c6a
	s_and_b32 s29, vcc_lo, s29                                  ; 8b1d1d6a
	v_sub_nc_u32_e32 v26, v23, v26                              ; 4c343517
	v_cmp_gt_u32_e64 s40, s9, v25                               ; d44c0028 00023209
	v_dual_cndmask_b32 v20, 0, v14 :: v_dual_add_nc_u32 v29, 2, v27 ; ca601c80 141c3682
	v_cmp_gt_u32_e64 s41, s21, v27                              ; d44c0029 00023615
	v_dual_cndmask_b32 v21, 0, v13 :: v_dual_add_nc_u32 v28, 1, v27 ; ca601a80 151c3681
	v_dual_cndmask_b32 v19, 0, v15 :: v_dual_add_nc_u32 v26, v3, v26 ; ca601e80 131a3503
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v26                            ; 7c983408
	s_and_b32 s40, s40, vcc_lo                                  ; 8b286a28
	v_cmp_gt_u32_e32 vcc_lo, 9, v23                             ; 7c982e89
	s_and_b32 vcc_lo, s40, vcc_lo                               ; 8b6a6a28
	v_dual_cndmask_b32 v31, 0, v25 :: v_dual_cndmask_b32 v32, 0, v22 ; ca523280 1f202c80
	v_dual_cndmask_b32 v30, 0, v26 :: v_dual_add_nc_u32 v27, 3, v27 ; ca603480 1e1a3683
	s_clause 0x1                                                ; bf850001
	image_load v[6:7], v[19:21], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080613
	image_load v[8:9], v[30:32], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008081e
	v_add_nc_u32_e32 v33, 64, v0                                ; 4a4200c0
	v_cmp_gt_u32_e64 s43, s21, v29                              ; d44c002b 00023a15
	v_cmp_gt_u32_e64 s42, s21, v28                              ; d44c002a 00023815
	s_and_b32 s41, vcc_lo, s41                                  ; 8b29296a
	v_cmp_gt_u32_e64 s44, s21, v27                              ; d44c002c 00023615
	v_min_u32_e32 v34, 0x7f, v33                                ; 264442ff 0000007f
	s_and_b32 s42, vcc_lo, s42                                  ; 8b2a2a6a
	s_and_b32 s43, vcc_lo, s43                                  ; 8b2b2b6a
	s_and_b32 s44, vcc_lo, s44                                  ; 8b2c2c6a
	v_and_b32_e32 v35, 31, v34                                  ; 3646449f
	v_lshrrev_b32_e32 v34, 5, v34                               ; 32444485
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v36, s11, v35                              ; 4a48460b
	v_min_u32_e32 v36, s1, v36                                  ; 26484801
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v37, v36, s7                                   ; d72d0025 00000f24
	v_mul_lo_u32 v38, v37, s16                                  ; d72c0026 00002125
	v_add_nc_u32_e32 v41, 1, v37                                ; 4a524a81
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_sub_nc_u32_e32 v36, v36, v38                              ; 4c484d24
	v_cmp_le_u32_e32 vcc_lo, s16, v36                           ; 7c964810
	v_subrev_nc_u32_e32 v39, s16, v36                           ; 4e4e4810
	v_cndmask_b32_e32 v37, v37, v41, vcc_lo                     ; 024a5325
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_dual_cndmask_b32 v36, v36, v39 :: v_dual_lshlrev_b32 v43, 1, v34 ; ca624f24 242a4481
	v_add_nc_u32_e32 v42, 1, v37                                ; 4a544a81
	v_subrev_nc_u32_e32 v40, s16, v36                           ; 4e504810
	v_cmp_le_u32_e64 s45, s16, v36                              ; d44b002d 00024810
	v_add_nc_u32_e64 v44, v43, 1 clamp                          ; d525802c 0001032b
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_cndmask_b32_e64 v36, v36, v40, s45                        ; d5010024 00b65124
	v_cndmask_b32_e64 v37, v37, v42, s45                        ; d5010025 00b65525
	v_mul_hi_u32 v44, v44, s15                                  ; d72d002c 00001f2c
	v_mul_lo_u32 v36, v36, s4                                   ; d72c0024 00000924
	v_add_nc_u32_e32 v54, 1, v43                                ; 4a6c5681
	v_mul_lo_u32 v37, v37, s0                                   ; d72c0025 00000125
	v_lshrrev_b32_e32 v44, 4, v44                               ; 32585884
	v_add_nc_u32_e64 v55, v54, 1 clamp                          ; d5258037 00010336
	v_subrev_nc_u32_e32 v36, s6, v36                            ; 4e484806
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_mul_hi_u32 v46, v44, s20                                  ; d72d002e 0000292c
	v_mul_lo_u32 v45, s19, v44                                  ; d72c002d 00025813
	v_mul_hi_u32 v55, v55, s15                                  ; d72d0037 00001f37
	v_subrev_nc_u32_e32 v37, s5, v37                            ; 4e4a4a05
	v_lshrrev_b32_e32 v46, 1, v46                               ; 325c5c81
	v_sub_nc_u32_e32 v45, v43, v45                              ; 4c5a5b2b
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870242
	v_lshl_add_u32 v47, v46, 1, v46                             ; d646002f 04b9032e
	v_add_nc_u32_e32 v46, v37, v46                              ; 4a5c5d25
	v_lshrrev_b32_e32 v55, 4, v55                               ; 326e6e84
	v_lshlrev_b32_e32 v48, 2, v45                               ; 30605a82
	v_sub_nc_u32_e32 v47, v44, v47                              ; 4c5e5f2c
	v_cmp_gt_u32_e64 s46, s9, v46                               ; d44c002e 00025c09
	v_mul_hi_u32 v57, v55, s20                                  ; d72d0039 00002937
	v_mul_lo_u32 v56, s19, v55                                  ; d72c0038 00026e13
	v_add_nc_u32_e32 v49, 1, v48                                ; 4a626081
	v_add_nc_u32_e32 v50, 2, v48                                ; 4a646082
	v_cmp_gt_u32_e64 s47, s21, v48                              ; d44c002f 00026015
	v_add_nc_u32_e32 v48, 3, v48                                ; 4a606083
	v_add_nc_u32_e32 v47, v36, v47                              ; 4a5e5f24
	v_lshrrev_b32_e32 v57, 1, v57                               ; 32727281
	v_cmp_gt_u32_e64 s48, s21, v49                              ; d44c0030 00026215
	v_cmp_gt_u32_e64 s49, s21, v50                              ; d44c0031 00026415
	v_sub_nc_u32_e32 v54, v54, v56                              ; 4c6c7136
	v_cmp_gt_u32_e64 s50, s21, v48                              ; d44c0032 00026015
	v_cmp_gt_u32_e32 vcc_lo, s8, v47                            ; 7c985e08
	v_lshl_add_u32 v58, v57, 1, v57                             ; d646003a 04e50339
	v_add_nc_u32_e32 v57, v37, v57                              ; 4a727325
	v_lshlrev_b32_e32 v59, 2, v54                               ; 30766c82
	s_and_b32 s46, s46, vcc_lo                                  ; 8b2e6a2e
	v_cmp_gt_u32_e32 vcc_lo, 9, v44                             ; 7c985889
	v_sub_nc_u32_e32 v58, v55, v58                              ; 4c747537
	v_cmp_gt_u32_e64 s51, s9, v57                               ; d44c0033 00027209
	v_cmp_gt_u32_e64 s52, s21, v59                              ; d44c0034 00027615
	s_and_b32 vcc_lo, s46, vcc_lo                               ; 8b6a6a2e
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v52, 0, v46 :: v_dual_add_nc_u32 v61, 2, v59 ; ca605c80 343c7682
	v_dual_cndmask_b32 v53, 0, v45 :: v_dual_add_nc_u32 v60, 1, v59 ; ca605a80 353c7681
	s_and_b32 s47, vcc_lo, s47                                  ; 8b2f2f6a
	v_dual_cndmask_b32 v51, 0, v47 :: v_dual_add_nc_u32 v58, v36, v58 ; ca605e80 333a7524
	s_and_b32 s48, vcc_lo, s48                                  ; 8b30306a
	s_and_b32 s49, vcc_lo, s49                                  ; 8b31316a
	s_and_b32 s50, vcc_lo, s50                                  ; 8b32326a
	v_cmp_gt_u32_e32 vcc_lo, s8, v58                            ; 7c987408
	s_and_b32 s51, s51, vcc_lo                                  ; 8b336a33
	v_cmp_gt_u32_e32 vcc_lo, 9, v55                             ; 7c986e89
	s_and_b32 vcc_lo, s51, vcc_lo                               ; 8b6a6a33
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v63, 0, v57 :: v_dual_cndmask_b32 v64, 0, v54 ; ca527280 3f406c80
	v_dual_cndmask_b32 v62, 0, v58 :: v_dual_add_nc_u32 v59, 3, v59 ; ca607480 3e3a7683
	s_clause 0x1                                                ; bf850001
	image_load v[12:13], v[51:53], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080c33
	image_load v[14:15], v[62:64], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080e3e
	v_cmp_gt_u32_e64 s54, s21, v61                              ; d44c0036 00027a15
	s_movk_i32 s55, 0xff                                        ; b03700ff
	v_cmp_gt_u32_e64 s53, s21, v60                              ; d44c0035 00027815
	s_and_b32 s52, vcc_lo, s52                                  ; 8b34346a
	v_cmp_gt_u32_e64 s21, s21, v59                              ; d44c0015 00027615
	v_add_nc_u32_e32 v80, 0x80, v0                              ; 4aa000ff 00000080
	v_min_u32_e32 v65, s55, v0                                  ; 26820037
	v_min_u32_e32 v33, s55, v33                                 ; 26424237
	s_and_b32 s53, vcc_lo, s53                                  ; 8b35356a
	s_and_b32 s54, vcc_lo, s54                                  ; 8b36366a
	s_and_b32 s21, vcc_lo, s21                                  ; 8b15156a
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_lshrrev_b32_e32 v66, 5, v65                               ; 32848285
	v_min_u32_e32 v80, s55, v80                                 ; 26a0a037
	v_and_b32_e32 v67, 3, v65                                   ; 36868283
	v_bfe_u32 v65, v65, 2, 3                                    ; d6100041 020d0541
	v_lshrrev_b32_e32 v73, 5, v33                               ; 32924285
	v_and_b32_e32 v74, 3, v33                                   ; 36944283
	v_bfe_u32 v33, v33, 2, 3                                    ; d6100021 020d0521
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	v_and_b32_e32 v82, 3, v80                                   ; 36a4a083
	v_lshrrev_b32_e32 v81, 5, v80                               ; 32a2a085
	v_bfe_u32 v80, v80, 2, 3                                    ; d6100050 020d0550
	v_lshl_add_u32 v66, v66, 2, v67                             ; d6460042 050d0542
	v_lshl_add_u32 v68, v65, 1, s10                             ; d6460044 00290341
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_lshl_add_u32 v75, v33, 1, s10                             ; d646004b 00290321
	s_add_u32 s56, s18, -1                                      ; 8038c112
	v_lshl_add_u32 v83, v80, 1, s10                             ; d6460053 00290350
	v_lshl_add_u32 v73, v73, 2, v74                             ; d6460049 05290549
	v_and_b32_e32 v71, 3, v66                                   ; 368e8483
	v_lshrrev_b32_e32 v69, 2, v66                               ; 328a8482
	v_min_u32_e32 v70, s56, v68                                 ; 268c8838
	v_add_nc_u32_e32 v68, 1, v68                                ; 4a888881
	v_add_nc_u32_e32 v88, 0xc0, v0                              ; 4ab000ff 000000c0
	v_min_u32_e32 v77, s56, v75                                 ; 269a9638
	v_add_nc_u32_e32 v75, 1, v75                                ; 4a969681
	v_min_u32_e32 v85, s56, v83                                 ; 26aaa638
	v_add_nc_u32_e32 v83, 1, v83                                ; 4aa6a681
	v_lshrrev_b32_e32 v76, 2, v73                               ; 32989282
	v_and_b32_e32 v78, 3, v73                                   ; 369c9283
	v_mul_lo_u32 v69, v69, s18                                  ; d72c0045 00002545
	v_min_u32_e32 v68, s56, v68                                 ; 26888838
	v_min_u32_e32 v88, s55, v88                                 ; 26b0b037
	v_min_u32_e32 v75, s56, v75                                 ; 26969638
	v_mul_lo_u32 v76, v76, s18                                  ; d72c004c 0000254c
	v_lshl_add_u32 v81, v81, 2, v82                             ; d6460051 05490551
	v_lshrrev_b32_e32 v89, 5, v88                               ; 32b2b085
	v_and_b32_e32 v90, 3, v88                                   ; 36b4b083
	v_bfe_u32 v88, v88, 2, 3                                    ; d6100058 020d0558
	v_add_lshl_u32 v72, v69, v70, 2                             ; d6470048 020a8d45
	v_add_lshl_u32 v69, v69, v68, 2                             ; d6470045 020a8945
	v_lshrrev_b32_e32 v84, 2, v81                               ; 32a8a282
	v_and_b32_e32 v86, 3, v81                                   ; 36aca283
	v_min_u32_e32 v83, s56, v83                                 ; 26a6a638
	v_lshl_add_u32 v89, v89, 2, v90                             ; d6460059 05690559
	v_add_lshl_u32 v79, v76, v77, 2                             ; d647004f 020a9b4c
	v_add_lshl_u32 v76, v76, v75, 2                             ; d647004c 020a974c
	v_lshl_add_u32 v91, v88, 1, s10                             ; d646005b 00290358
	v_add_lshl_u32 v72, v72, v71, 3                             ; d6470048 020e8f48
	v_add_lshl_u32 v69, v69, v71, 3                             ; d6470045 020e8f45
	v_mul_lo_u32 v84, v84, s18                                  ; d72c0054 00002554
	v_and_b32_e32 v94, 3, v89                                   ; 36bcb283
	v_lshrrev_b32_e32 v92, 2, v89                               ; 32b8b282
	v_add_lshl_u32 v79, v79, v78, 3                             ; d647004f 020e9d4f
	v_add_lshl_u32 v76, v76, v78, 3                             ; d647004c 020e9d4c
	v_min_u32_e32 v93, s56, v91                                 ; 26bab638
	v_add_nc_u32_e32 v91, 1, v91                                ; 4ab6b681
	v_mul_lo_u32 v92, v92, s18                                  ; d72c005c 0000255c
	v_add_lshl_u32 v87, v84, v85, 2                             ; d6470057 020aab54
	v_add_lshl_u32 v84, v84, v83, 2                             ; d6470054 020aa754
	v_min_u32_e32 v91, s56, v91                                 ; 26b6b638
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_2) ; bf870143
	v_add_lshl_u32 v87, v87, v86, 3                             ; d6470057 020ead57
	v_add_lshl_u32 v84, v84, v86, 3                             ; d6470054 020ead54
	v_add_lshl_u32 v95, v92, v93, 2                             ; d647005f 020abb5c
	v_add_lshl_u32 v92, v92, v91, 2                             ; d647005c 020ab75c
	v_add_lshl_u32 v95, v95, v94, 3                             ; d647005f 020ebd5f
	v_add_lshl_u32 v92, v92, v94, 3                             ; d647005c 020ebd5c
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[16:17], v72, s[24:27], 0 offen            ; e0540000 80461048
	buffer_load_b64 v[18:19], v69, s[24:27], 0 offen            ; e0540000 80461245
	buffer_load_b64 v[20:21], v79, s[24:27], 0 offen            ; e0540000 8046144f
	buffer_load_b64 v[22:23], v76, s[24:27], 0 offen            ; e0540000 8046164c
	buffer_load_b64 v[24:25], v87, s[24:27], 0 offen            ; e0540000 80461857
	buffer_load_b64 v[26:27], v84, s[24:27], 0 offen            ; e0540000 80461a54
	buffer_load_b64 v[28:29], v95, s[24:27], 0 offen            ; e0540000 80461c5f
	buffer_load_b64 v[30:31], v92, s[24:27], 0 offen            ; e0540000 80461e5c
	v_mov_b32_e32 v96, 0xffff                                   ; 7ec002ff 0000ffff
	v_mad_u32_u24 v35, 5, v35, v34                              ; d60b0023 048a4685
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v65, 9, v66, v65                              ; d60b0041 05068489
	v_mad_u32_u24 v33, 9, v73, v33                              ; d60b0021 04869289
	v_mad_u32_u24 v80, 9, v81, v80                              ; d60b0050 0542a289
	v_mad_u32_u24 v88, 9, v89, v88                              ; d60b0058 0562b289
	v_cndmask_b32_e64 v100, 0, v96, s28                         ; d5010064 0072c080
	v_cndmask_b32_e64 v101, 0, v96, s42                         ; d5010065 00aac080
	v_cndmask_b32_e64 v98, 0, v96, s22                          ; d5010062 005ac080
	v_cndmask_b32_e64 v99, 0, v96, s29                          ; d5010063 0076c080
	v_cndmask_b32_e64 v97, 0, v96, s23                          ; d5010061 005ec080
	v_lshlrev_b32_e32 v113, 4, v35                              ; 30e24684
	v_cndmask_b32_e64 v102, 0, v96, s41                         ; d5010066 00a6c080
	v_lshlrev_b32_e32 v112, 4, v2                               ; 30e00484
	v_cndmask_b32_e64 v103, 0, v96, s44                         ; d5010067 00b2c080
	v_lshlrev_b32_e32 v114, 4, v65                              ; 30e48284
	v_cndmask_b32_e64 v104, 0, v96, s43                         ; d5010068 00aec080
	v_lshlrev_b32_e32 v115, 4, v33                              ; 30e64284
	v_lshlrev_b32_e32 v116, 4, v80                              ; 30e8a084
	v_lshlrev_b32_e32 v117, 4, v88                              ; 30eab084
	v_cndmask_b32_e64 v105, 0, v96, s48                         ; d5010069 00c2c080
	v_cndmask_b32_e64 v106, 0, v96, s47                         ; d501006a 00bec080
	v_cndmask_b32_e64 v107, 0, v96, s50                         ; d501006b 00cac080
	v_cndmask_b32_e64 v108, 0, v96, s49                         ; d501006c 00c6c080
	v_lshl_or_b32 v99, v99, 16, v100                            ; d6560063 05912163
	v_lshl_or_b32 v97, v97, 16, v98                             ; d6560061 05892161
	v_cndmask_b32_e64 v109, 0, v96, s53                         ; d501006d 00d6c080
	v_lshl_or_b32 v101, v101, 16, v102                          ; d6560065 05992165
	v_cndmask_b32_e64 v110, 0, v96, s52                         ; d501006e 00d2c080
	v_cndmask_b32_e64 v111, 0, v96, s21                         ; d501006f 0056c080
	v_cndmask_b32_e64 v96, 0, v96, s54                          ; d5010060 00dac080
	v_lshl_or_b32 v103, v103, 16, v104                          ; d6560067 05a12167
	v_mbcnt_lo_u32_b32 v118, -1, 0                              ; d71f0076 000100c1
	v_lshl_or_b32 v105, v105, 16, v106                          ; d6560069 05a92169
	s_bfe_u32 s57, s13, 0x50014                                 ; 9339ff0d 00050014
	v_lshl_or_b32 v107, v107, 16, v108                          ; d656006b 05b1216b
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v45, v7, v99                                  ; 365ac707
	v_and_b32_e32 v44, v6, v97                                  ; 3658c306
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v46, v8, v101                                 ; 365ccb08
	v_lshl_or_b32 v109, v109, 16, v110                          ; d656006d 05b9216d
	v_lshl_or_b32 v111, v111, 16, v96                           ; d656006f 0581216f
	v_and_b32_e32 v47, v9, v103                                 ; 365ecf09
	s_and_b32 s57, s57, 1                                       ; 8b398139
	s_bfe_u32 s13, s13, 0x40015                                 ; 930dff0d 00040015
	v_and_b32_e32 v119, 15, v118                                ; 36eeec8f
	s_lshl_b32 s57, s57, 5                                      ; 84398539
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s58, s57, 3                                      ; 853a8339
	s_add_u32 s59, s57, 16                                      ; 803b9039
	v_lshlrev_b32_e32 v121, 1, v119                             ; 30f2ee81
	v_mul_u32_u24_e32 v120, 0x50, v119                          ; 16f0eeff 00000050
	s_lshr_b32 s60, s59, 3                                      ; 853c833b
	ds_store_b128 v112, v[44:47]                                ; db7c0000 00002c70
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v45, v13, v107                                ; 365ad70d
	v_and_b32_e32 v44, v12, v105                                ; 3658d30c
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v47, v15, v111                                ; 365edf0f
	v_and_b32_e32 v46, v14, v109                                ; 365cdb0e
	ds_store_b128 v113, v[44:47]                                ; db7c0000 00002c71
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v114, v[16:19] offset:5120                    ; db7c1400 00001072
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v115, v[20:23] offset:5120                    ; db7c1400 00001473
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v116, v[24:27] offset:5120                    ; db7c1400 00001874
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v117, v[28:31] offset:5120                    ; db7c1400 00001c75
	v_dual_mov_b32 v17, 0 :: v_dual_mov_b32 v16, 0              ; ca100080 11100080
	v_dual_mov_b32 v19, 0 :: v_dual_mov_b32 v18, 0              ; ca100080 13120080
	v_dual_mov_b32 v21, 0 :: v_dual_mov_b32 v20, 0              ; ca100080 15140080
	v_dual_mov_b32 v23, 0 :: v_dual_mov_b32 v22, 0              ; ca100080 17160080
	v_dual_mov_b32 v25, 0 :: v_dual_mov_b32 v24, 0              ; ca100080 19180080
	v_dual_mov_b32 v27, 0 :: v_dual_mov_b32 v26, 0              ; ca100080 1b1a0080
	v_dual_mov_b32 v29, 0 :: v_dual_mov_b32 v28, 0              ; ca100080 1d1c0080
	s_bfm_b64 s[0:1], 1, 32                                     ; 9580a081
	v_dual_mov_b32 v31, 0 :: v_dual_mov_b32 v30, 0              ; ca100080 1f1e0080
	v_dual_mov_b32 v49, 0 :: v_dual_mov_b32 v48, 0              ; ca100080 31300080
	v_dual_mov_b32 v51, 0 :: v_dual_mov_b32 v50, 0              ; ca100080 33320080
	v_dual_mov_b32 v53, 0 :: v_dual_mov_b32 v52, 0              ; ca100080 35340080
	v_dual_mov_b32 v55, 0 :: v_dual_mov_b32 v54, 0              ; ca100080 37360080
	v_dual_mov_b32 v57, 0 :: v_dual_mov_b32 v56, 0              ; ca100080 39380080
	v_dual_mov_b32 v59, 0 :: v_dual_mov_b32 v58, 0              ; ca100080 3b3a0080
	v_dual_mov_b32 v61, 0 :: v_dual_mov_b32 v60, 0              ; ca100080 3d3c0080
	v_dual_mov_b32 v63, 0 :: v_dual_mov_b32 v62, 0              ; ca100080 3f3e0080
	s_branch BB2                                                ; bfa00008
	s_nop 0                                                     ; bf800000
	(then repeated 3 times)
BB4:
	s_xor_b32 s1, s1, s0                                        ; 8d010001
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_xor_b32 s0, s1, s0                                        ; 8d000001
	s_xor_b32 s1, s1, s0                                        ; 8d010001
BB2:
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshl_b32 s4, s1, 5                                        ; 84048501
	s_mov_b32 s6, 0x9009009                                     ; be8600ff 09009009
	s_mov_b32 s14, 0xaaaaaaab                                   ; be8e00ff aaaaaaab
	s_movk_i32 s12, 0x1c7                                       ; b00c01c7
	s_lshr_b32 s5, s4, 2                                        ; 85058204
	s_movk_i32 s19, 0x71c                                       ; b013071c
	v_add_nc_u32_e32 v1, s5, v11                                ; 4a021605
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e64 v4, v1, 1 clamp                            ; d5258004 00010301
	v_mul_hi_u32 v4, v4, s6                                     ; d72d0004 00000d04
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v4, 4, v4                                 ; 32080884
	v_mul_hi_u32 v7, v4, s14                                    ; d72d0007 00001d04
	v_mul_lo_u32 v6, s12, v4                                    ; d72c0006 0002080c
	v_lshrrev_b32_e32 v7, 1, v7                                 ; 320e0e81
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_sub_nc_u32_e32 v6, v1, v6                                 ; 4c0c0d01
	v_lshl_add_u32 v8, v7, 1, v7                                ; d6460008 041d0307
	v_add_nc_u32_e32 v7, v5, v7                                 ; 4a0e0f05
	v_lshlrev_b32_e32 v9, 2, v6                                 ; 30120c82
	v_sub_nc_u32_e32 v8, v4, v8                                 ; 4c101104
	v_cmp_gt_u32_e64 s15, s9, v7                                ; d44c000f 00020e09
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_1) ; bf8700d3
	v_cmp_gt_u32_e64 s20, s19, v9                               ; d44c0014 00021213
	v_add_nc_u32_e32 v10, 1, v9                                 ; 4a141281
	v_add_nc_u32_e32 v12, 2, v9                                 ; 4a181282
	v_add_nc_u32_e32 v9, 3, v9                                  ; 4a121283
	v_add_nc_u32_e32 v8, v3, v8                                 ; 4a101103
	v_cmp_gt_u32_e32 vcc_lo, s8, v8                             ; 7c981008
	s_and_b32 s15, s15, vcc_lo                                  ; 8b0f6a0f
	v_cmp_gt_u32_e32 vcc_lo, 9, v4                              ; 7c980889
	s_and_b32 vcc_lo, s15, vcc_lo                               ; 8b6a6a0f
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v15, 0, v6 :: v_dual_cndmask_b32 v14, 0, v7 ; ca520c80 0f0e0e80
	v_cndmask_b32_e32 v13, 0, v8, vcc_lo                        ; 021a1080
	image_load v[6:7], v[13:15], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008060d
	v_add_nc_u32_e32 v1, 1, v1                                  ; 4a020281
	v_cmp_gt_u32_e64 s21, s19, v10                              ; d44c0015 00021413
	v_cmp_gt_u32_e64 s22, s19, v12                              ; d44c0016 00021813
	v_cmp_gt_u32_e64 s23, s19, v9                               ; d44c0017 00021213
	s_and_b32 s20, vcc_lo, s20                                  ; 8b14146a
	v_add_nc_u32_e64 v32, v1, 1 clamp                           ; d5258020 00010301
	s_and_b32 s21, vcc_lo, s21                                  ; 8b15156a
	s_and_b32 s22, vcc_lo, s22                                  ; 8b16166a
	s_and_b32 s23, vcc_lo, s23                                  ; 8b17176a
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v32, v32, s6                                   ; d72d0020 00000d20
	v_lshrrev_b32_e32 v32, 4, v32                               ; 32404084
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_mul_hi_u32 v38, v32, s14                                  ; d72d0026 00001d20
	v_mul_lo_u32 v34, s12, v32                                  ; d72c0022 0002400c
	v_lshrrev_b32_e32 v38, 1, v38                               ; 324c4c81
	v_sub_nc_u32_e32 v1, v1, v34                                ; 4c024501
	v_lshl_add_u32 v39, v38, 1, v38                             ; d6460027 04990326
	v_add_nc_u32_e32 v38, v5, v38                               ; 4a4c4d05
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_lshlrev_b32_e32 v40, 2, v1                                ; 30500282
	v_sub_nc_u32_e32 v39, v32, v39                              ; 4c4e4f20
	v_cmp_gt_u32_e64 s28, s9, v38                               ; d44c001c 00024c09
	v_cmp_gt_u32_e64 s29, s19, v40                              ; d44c001d 00025013
	v_add_nc_u32_e32 v41, 1, v40                                ; 4a525081
	v_add_nc_u32_e32 v42, 2, v40                                ; 4a545082
	v_add_nc_u32_e32 v40, 3, v40                                ; 4a505083
	v_add_nc_u32_e32 v39, v3, v39                               ; 4a4e4f03
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v39                            ; 7c984e08
	s_and_b32 s28, s28, vcc_lo                                  ; 8b1c6a1c
	v_cmp_gt_u32_e32 vcc_lo, 9, v32                             ; 7c984089
	s_and_b32 vcc_lo, s28, vcc_lo                               ; 8b6a6a1c
	v_dual_cndmask_b32 v46, 0, v1 :: v_dual_cndmask_b32 v45, 0, v38 ; ca520280 2e2c4c80
	v_cndmask_b32_e32 v44, 0, v39, vcc_lo                       ; 02584e80
	image_load v[8:9], v[44:46], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008082c
	v_add_nc_u32_e32 v47, s5, v43                               ; 4a5e5605
	v_cmp_gt_u32_e64 s30, s19, v41                              ; d44c001e 00025213
	v_cmp_gt_u32_e64 s31, s19, v42                              ; d44c001f 00025413
	v_cmp_gt_u32_e64 s40, s19, v40                              ; d44c0028 00025013
	s_and_b32 s29, vcc_lo, s29                                  ; 8b1d1d6a
	v_add_nc_u32_e64 v64, v47, 1 clamp                          ; d5258040 0001032f
	s_and_b32 s30, vcc_lo, s30                                  ; 8b1e1e6a
	s_and_b32 s31, vcc_lo, s31                                  ; 8b1f1f6a
	s_and_b32 s40, vcc_lo, s40                                  ; 8b28286a
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v64, v64, s6                                   ; d72d0040 00000d40
	v_lshrrev_b32_e32 v64, 4, v64                               ; 32808084
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_mul_lo_u32 v67, s12, v64                                  ; d72c0043 0002800c
	v_mul_hi_u32 v69, v64, s14                                  ; d72d0045 00001d40
	v_sub_nc_u32_e32 v67, v47, v67                              ; 4c86872f
	v_lshrrev_b32_e32 v69, 1, v69                               ; 328a8a81
	v_lshlrev_b32_e32 v72, 2, v67                               ; 30908682
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_lshl_add_u32 v71, v69, 1, v69                             ; d6460047 05150345
	v_add_nc_u32_e32 v69, v37, v69                              ; 4a8a8b25
	v_cmp_gt_u32_e64 s42, s19, v72                              ; d44c002a 00029013
	v_add_nc_u32_e32 v76, 2, v72                                ; 4a989082
	v_add_nc_u32_e32 v74, 1, v72                                ; 4a949081
	v_add_nc_u32_e32 v72, 3, v72                                ; 4a909083
	v_sub_nc_u32_e32 v71, v64, v71                              ; 4c8e8f40
	v_cmp_gt_u32_e64 s41, s9, v69                               ; d44c0029 00028a09
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v71, v36, v71                              ; 4a8e8f24
	v_cmp_gt_u32_e32 vcc_lo, s8, v71                            ; 7c988e08
	s_and_b32 s41, s41, vcc_lo                                  ; 8b296a29
	v_cmp_gt_u32_e32 vcc_lo, 9, v64                             ; 7c988089
	s_and_b32 vcc_lo, s41, vcc_lo                               ; 8b6a6a29
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v96, 0, v67 :: v_dual_cndmask_b32 v95, 0, v69 ; ca528680 605e8a80
	v_cndmask_b32_e32 v94, 0, v71, vcc_lo                       ; 02bc8e80
	image_load v[12:13], v[94:96], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080c5e
	v_add_nc_u32_e32 v47, 1, v47                                ; 4a5e5e81
	v_cmp_gt_u32_e64 s44, s19, v76                              ; d44c002c 00029813
	v_cmp_gt_u32_e64 s43, s19, v74                              ; d44c002b 00029413
	v_cmp_gt_u32_e64 s45, s19, v72                              ; d44c002d 00029013
	s_and_b32 s42, vcc_lo, s42                                  ; 8b2a2a6a
	v_add_nc_u32_e64 v97, v47, 1 clamp                          ; d5258061 0001032f
	s_and_b32 s43, vcc_lo, s43                                  ; 8b2b2b6a
	s_and_b32 s44, vcc_lo, s44                                  ; 8b2c2c6a
	s_and_b32 s45, vcc_lo, s45                                  ; 8b2d2d6a
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v97, v97, s6                                   ; d72d0061 00000d61
	v_lshrrev_b32_e32 v97, 4, v97                               ; 32c2c284
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_mul_lo_u32 v98, s12, v97                                  ; d72c0062 0002c20c
	v_mul_hi_u32 v99, v97, s14                                  ; d72d0063 00001d61
	v_sub_nc_u32_e32 v47, v47, v98                              ; 4c5ec52f
	v_lshrrev_b32_e32 v99, 1, v99                               ; 32c6c681
	v_lshlrev_b32_e32 v101, 2, v47                              ; 30ca5e82
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_lshl_add_u32 v100, v99, 1, v99                            ; d6460064 058d0363
	v_add_nc_u32_e32 v99, v37, v99                              ; 4ac6c725
	v_add_nc_u32_e32 v102, 1, v101                              ; 4accca81
	v_cmp_gt_u32_e64 s47, s19, v101                             ; d44c002f 0002ca13
	v_add_nc_u32_e32 v103, 2, v101                              ; 4aceca82
	v_sub_nc_u32_e32 v100, v97, v100                            ; 4cc8c961
	v_cmp_gt_u32_e64 s46, s9, v99                               ; d44c002e 0002c609
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v100, v36, v100                            ; 4ac8c924
	v_cmp_gt_u32_e32 vcc_lo, s8, v100                           ; 7c98c808
	s_and_b32 s46, s46, vcc_lo                                  ; 8b2e6a2e
	v_cmp_gt_u32_e32 vcc_lo, 9, v97                             ; 7c98c289
	s_and_b32 vcc_lo, s46, vcc_lo                               ; 8b6a6a2e
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v105, 0, v99 :: v_dual_cndmask_b32 v104, 0, v100 ; ca52c680 6968c880
	v_dual_cndmask_b32 v106, 0, v47 :: v_dual_add_nc_u32 v101, 3, v101 ; ca605e80 6a64ca83
	image_load v[14:15], v[104:106], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080e68
	v_add_nc_u32_e32 v107, s4, v66                              ; 4ad68404
	v_cmp_gt_u32_e64 s48, s19, v102                             ; d44c0030 0002cc13
	v_cmp_gt_u32_e64 s49, s19, v103                             ; d44c0031 0002ce13
	v_add_nc_u32_e32 v110, s4, v73                              ; 4adc9204
	s_and_b32 s47, vcc_lo, s47                                  ; 8b2f2f6a
	v_add_nc_u32_e32 v113, s4, v81                              ; 4ae2a204
	v_add_nc_u32_e32 v116, s4, v89                              ; 4ae8b204
	v_cmp_gt_u32_e64 s19, s19, v101                             ; d44c0013 0002ca13
	v_lshrrev_b32_e32 v108, 2, v107                             ; 32d8d682
	v_and_b32_e32 v107, 3, v107                                 ; 36d6d683
	s_and_b32 s48, vcc_lo, s48                                  ; 8b30306a
	s_and_b32 s49, vcc_lo, s49                                  ; 8b31316a
	v_lshrrev_b32_e32 v111, 2, v110                             ; 32dedc82
	v_and_b32_e32 v110, 3, v110                                 ; 36dcdc83
	v_lshrrev_b32_e32 v114, 2, v113                             ; 32e4e282
	v_and_b32_e32 v113, 3, v113                                 ; 36e2e283
	v_lshrrev_b32_e32 v117, 2, v116                             ; 32eae882
	v_and_b32_e32 v116, 3, v116                                 ; 36e8e883
	s_and_b32 s19, vcc_lo, s19                                  ; 8b13136a
	v_mul_lo_u32 v108, v108, s18                                ; d72c006c 0000256c
	v_mul_lo_u32 v111, v111, s18                                ; d72c006f 0000256f
	v_mul_lo_u32 v114, v114, s18                                ; d72c0072 00002572
	v_mul_lo_u32 v117, v117, s18                                ; d72c0075 00002575
	v_add_lshl_u32 v109, v108, v70, 2                           ; d647006d 020a8d6c
	v_add_lshl_u32 v108, v108, v68, 2                           ; d647006c 020a896c
	v_add_lshl_u32 v112, v111, v77, 2                           ; d6470070 020a9b6f
	v_add_lshl_u32 v111, v111, v75, 2                           ; d647006f 020a976f
	v_add_lshl_u32 v115, v114, v85, 2                           ; d6470073 020aab72
	v_add_lshl_u32 v114, v114, v83, 2                           ; d6470072 020aa772
	v_add_lshl_u32 v109, v109, v107, 3                          ; d647006d 020ed76d
	v_add_lshl_u32 v108, v108, v107, 3                          ; d647006c 020ed76c
	v_add_lshl_u32 v122, v117, v93, 2                           ; d647007a 020abb75
	v_add_lshl_u32 v117, v117, v91, 2                           ; d6470075 020ab775
	v_add_lshl_u32 v112, v112, v110, 3                          ; d6470070 020edd70
	v_add_lshl_u32 v111, v111, v110, 3                          ; d647006f 020edd6f
	v_add_lshl_u32 v115, v115, v113, 3                          ; d6470073 020ee373
	v_add_lshl_u32 v114, v114, v113, 3                          ; d6470072 020ee372
	v_add_lshl_u32 v122, v122, v116, 3                          ; d647007a 020ee97a
	v_add_lshl_u32 v117, v117, v116, 3                          ; d6470075 020ee975
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[44:45], v109, s[24:27], 0 offen           ; e0540000 80462c6d
	buffer_load_b64 v[46:47], v108, s[24:27], 0 offen           ; e0540000 80462e6c
	buffer_load_b64 v[96:97], v112, s[24:27], 0 offen           ; e0540000 80466070
	buffer_load_b64 v[98:99], v111, s[24:27], 0 offen           ; e0540000 8046626f
	buffer_load_b64 v[100:101], v115, s[24:27], 0 offen         ; e0540000 80466473
	buffer_load_b64 v[102:103], v114, s[24:27], 0 offen         ; e0540000 80466672
	buffer_load_b64 v[104:105], v122, s[24:27], 0 offen         ; e0540000 8046687a
	buffer_load_b64 v[106:107], v117, s[24:27], 0 offen         ; e0540000 80466a75
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_mov_b32_e32 v123, 0xffff                                  ; 7ef602ff 0000ffff
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_cndmask_b32_e64 v131, 0, v123, s31                        ; d5010083 007ef680
	v_cndmask_b32_e64 v124, 0, v123, s21                        ; d501007c 0056f680
	v_cndmask_b32_e64 v128, 0, v123, s30                        ; d5010080 007af680
	v_cndmask_b32_e64 v129, 0, v123, s29                        ; d5010081 0076f680
	v_cndmask_b32_e64 v130, 0, v123, s40                        ; d5010082 00a2f680
	v_cndmask_b32_e64 v133, 0, v123, s42                        ; d5010085 00aaf680
	v_cndmask_b32_e64 v132, 0, v123, s43                        ; d5010084 00aef680
	v_cndmask_b32_e64 v134, 0, v123, s45                        ; d5010086 00b6f680
	v_cndmask_b32_e64 v125, 0, v123, s20                        ; d501007d 0052f680
	v_cndmask_b32_e64 v126, 0, v123, s23                        ; d501007e 005ef680
	v_cndmask_b32_e64 v127, 0, v123, s22                        ; d501007f 005af680
	v_cndmask_b32_e64 v135, 0, v123, s44                        ; d5010087 00b2f680
	v_cndmask_b32_e64 v136, 0, v123, s48                        ; d5010088 00c2f680
	v_cndmask_b32_e64 v137, 0, v123, s47                        ; d5010089 00bef680
	v_cndmask_b32_e64 v138, 0, v123, s19                        ; d501008a 004ef680
	v_cndmask_b32_e64 v123, 0, v123, s49                        ; d501007b 00c6f680
	s_and_b32 s0, s0, 1                                         ; 8b008100
	v_lshl_or_b32 v128, v128, 16, v129                          ; d6560080 06052180
	v_lshl_or_b32 v130, v130, 16, v131                          ; d6560082 060d2182
	v_lshl_or_b32 v132, v132, 16, v133                          ; d6560084 06152184
	s_add_u32 s50, s0, s13                                      ; 80320d00
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_mad_u32_u24 v139, s50, 0xa00, v120                        ; d60b008b 05e1fe32 00000a00
	ds_load_b64 v[144:145], v139                                ; d9d80000 9000008b
	ds_load_b64 v[146:147], v139 offset:8                       ; d9d80008 9200008b
	ds_load_b64 v[148:149], v139 offset:16                      ; d9d80010 9400008b
	ds_load_b64 v[150:151], v139 offset:24                      ; d9d80018 9600008b
	ds_load_b64 v[152:153], v139 offset:1280                    ; d9d80500 9800008b
	ds_load_b64 v[154:155], v139 offset:1288                    ; d9d80508 9a00008b
	ds_load_b64 v[156:157], v139 offset:1296                    ; d9d80510 9c00008b
	ds_load_b64 v[158:159], v139 offset:1304                    ; d9d80518 9e00008b
	v_lshl_or_b32 v124, v124, 16, v125                          ; d656007c 05f5217c
	v_lshl_or_b32 v126, v126, 16, v127                          ; d656007e 05fd217e
	v_lshl_or_b32 v134, v134, 16, v135                          ; d6560086 061d2186
	v_lshl_or_b32 v136, v136, 16, v137                          ; d6560088 06252188
	s_mulk_i32 s0, 0x120                                        ; b8000120
	v_lshl_or_b32 v138, v138, 16, v123                          ; d656008a 05ed218a
	s_add_u32 s51, s0, s58                                      ; 80333a00
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_lshl_add_u32 v140, s51, 4, v121                           ; d646008c 05e50833
	ds_load_u16_d16 v160, v140 offset:5120                      ; da981400 a000008c
	ds_load_u16_d16_hi v160, v140 offset:5264                   ; da9c1490 a000008c
	ds_load_u16_d16 v161, v140 offset:5408                      ; da981520 a100008c
	ds_load_u16_d16_hi v161, v140 offset:5552                   ; da9c15b0 a100008c
	ds_load_u16_d16 v162, v140 offset:5696                      ; da981640 a200008c
	ds_load_u16_d16_hi v162, v140 offset:5840                   ; da9c16d0 a200008c
	ds_load_u16_d16 v163, v140 offset:5984                      ; da981760 a300008c
	ds_load_u16_d16_hi v163, v140 offset:6128                   ; da9c17f0 a300008c
	ds_load_u16_d16 v164, v140 offset:6272                      ; da981880 a400008c
	ds_load_u16_d16_hi v164, v140 offset:6416                   ; da9c1910 a400008c
	ds_load_u16_d16 v165, v140 offset:6560                      ; da9819a0 a500008c
	ds_load_u16_d16_hi v165, v140 offset:6704                   ; da9c1a30 a500008c
	ds_load_u16_d16 v166, v140 offset:6848                      ; da981ac0 a600008c
	ds_load_u16_d16_hi v166, v140 offset:6992                   ; da9c1b50 a600008c
	ds_load_u16_d16 v167, v140 offset:7136                      ; da981be0 a700008c
	ds_load_u16_d16_hi v167, v140 offset:7280                   ; da9c1c70 a700008c
	s_add_u32 s0, s0, s60                                       ; 80003c00
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_lshl_add_u32 v141, s0, 4, v121                            ; d646008d 05e50800
	ds_load_u16_d16 v168, v141 offset:5120                      ; da981400 a800008d
	ds_load_u16_d16_hi v168, v141 offset:5264                   ; da9c1490 a800008d
	ds_load_u16_d16 v169, v141 offset:5408                      ; da981520 a900008d
	ds_load_u16_d16_hi v169, v141 offset:5552                   ; da9c15b0 a900008d
	ds_load_u16_d16 v170, v141 offset:5696                      ; da981640 aa00008d
	ds_load_u16_d16_hi v170, v141 offset:5840                   ; da9c16d0 aa00008d
	ds_load_u16_d16 v171, v141 offset:5984                      ; da981760 ab00008d
	ds_load_u16_d16_hi v171, v141 offset:6128                   ; da9c17f0 ab00008d
	ds_load_u16_d16 v172, v141 offset:6272                      ; da981880 ac00008d
	ds_load_u16_d16_hi v172, v141 offset:6416                   ; da9c1910 ac00008d
	ds_load_u16_d16 v173, v141 offset:6560                      ; da9819a0 ad00008d
	ds_load_u16_d16_hi v173, v141 offset:6704                   ; da9c1a30 ad00008d
	ds_load_u16_d16 v174, v141 offset:6848                      ; da981ac0 ae00008d
	ds_load_u16_d16_hi v174, v141 offset:6992                   ; da9c1b50 ae00008d
	ds_load_u16_d16 v175, v141 offset:7136                      ; da981be0 af00008d
	ds_load_u16_d16_hi v175, v141 offset:7280                   ; da9c1c70 af00008d
	ds_load_b64 v[176:177], v139 offset:32                      ; d9d80020 b000008b
	ds_load_b64 v[178:179], v139 offset:40                      ; d9d80028 b200008b
	ds_load_b64 v[180:181], v139 offset:48                      ; d9d80030 b400008b
	ds_load_b64 v[182:183], v139 offset:56                      ; d9d80038 b600008b
	ds_load_b64 v[184:185], v139 offset:1312                    ; d9d80520 b800008b
	ds_load_b64 v[186:187], v139 offset:1320                    ; d9d80528 ba00008b
	ds_load_b64 v[188:189], v139 offset:1328                    ; d9d80530 bc00008b
	ds_load_b64 v[190:191], v139 offset:1336                    ; d9d80538 be00008b
	ds_load_u16_d16 v192, v140 offset:7424                      ; da981d00 c000008c
	ds_load_u16_d16_hi v192, v140 offset:7568                   ; da9c1d90 c000008c
	ds_load_u16_d16 v193, v140 offset:7712                      ; da981e20 c100008c
	ds_load_u16_d16_hi v193, v140 offset:7856                   ; da9c1eb0 c100008c
	ds_load_u16_d16 v194, v140 offset:8000                      ; da981f40 c200008c
	ds_load_u16_d16_hi v194, v140 offset:8144                   ; da9c1fd0 c200008c
	ds_load_u16_d16 v195, v140 offset:8288                      ; da982060 c300008c
	ds_load_u16_d16_hi v195, v140 offset:8432                   ; da9c20f0 c300008c
	ds_load_u16_d16 v196, v140 offset:8576                      ; da982180 c400008c
	ds_load_u16_d16_hi v196, v140 offset:8720                   ; da9c2210 c400008c
	ds_load_u16_d16 v197, v140 offset:8864                      ; da9822a0 c500008c
	ds_load_u16_d16_hi v197, v140 offset:9008                   ; da9c2330 c500008c
	ds_load_u16_d16 v198, v140 offset:9152                      ; da9823c0 c600008c
	ds_load_u16_d16_hi v198, v140 offset:9296                   ; da9c2450 c600008c
	ds_load_u16_d16 v199, v140 offset:9440                      ; da9824e0 c700008c
	ds_load_u16_d16_hi v199, v140 offset:9584                   ; da9c2570 c700008c
	ds_load_u16_d16 v200, v141 offset:7424                      ; da981d00 c800008d
	ds_load_u16_d16_hi v200, v141 offset:7568                   ; da9c1d90 c800008d
	ds_load_u16_d16 v201, v141 offset:7712                      ; da981e20 c900008d
	ds_load_u16_d16_hi v201, v141 offset:7856                   ; da9c1eb0 c900008d
	ds_load_u16_d16 v202, v141 offset:8000                      ; da981f40 ca00008d
	ds_load_u16_d16_hi v202, v141 offset:8144                   ; da9c1fd0 ca00008d
	ds_load_u16_d16 v203, v141 offset:8288                      ; da982060 cb00008d
	ds_load_u16_d16_hi v203, v141 offset:8432                   ; da9c20f0 cb00008d
	ds_load_u16_d16 v204, v141 offset:8576                      ; da982180 cc00008d
	ds_load_u16_d16_hi v204, v141 offset:8720                   ; da9c2210 cc00008d
	ds_load_u16_d16 v205, v141 offset:8864                      ; da9822a0 cd00008d
	ds_load_u16_d16_hi v205, v141 offset:9008                   ; da9c2330 cd00008d
	ds_load_u16_d16 v206, v141 offset:9152                      ; da9823c0 ce00008d
	ds_load_u16_d16_hi v206, v141 offset:9296                   ; da9c2450 ce00008d
	ds_load_u16_d16 v207, v141 offset:9440                      ; da9824e0 cf00008d
	ds_load_u16_d16_hi v207, v141 offset:9584                   ; da9c2570 cf00008d
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v108, v6, v124                                ; 36d8f906
	v_and_b32_e32 v109, v7, v126                                ; 36dafd07
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v110, v8, v128                                ; 36dd0108
	v_and_b32_e32 v111, v9, v130                                ; 36df0509
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[16:23], v[144:151], v[160:167], v[16:23] ; cc404010 1c434190
	v_wmma_f32_16x16x16_f16 v[24:31], v[152:159], v[160:167], v[24:31] ; cc404018 1c634198
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[48:55], v[144:151], v[168:175], v[48:55] ; cc404030 1cc35190
	v_wmma_f32_16x16x16_f16 v[56:63], v[152:159], v[168:175], v[56:63] ; cc404038 1ce35198
	s_and_b32 s52, s1, 1                                        ; 8b348101
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_mul_i32 s53, s52, 0xa0                                    ; 9635ff34 000000a0
	v_add_lshl_u32 v142, s53, v2, 4                             ; d647008e 02120435
	ds_store_b128 v142, v[108:111]                              ; db7c0000 00006c8e
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v109, v13, v134                               ; 36db0d0d
	v_and_b32_e32 v108, v12, v132                               ; 36d9090c
	s_add_u32 s0, s1, 1                                         ; 80008101
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v110, v14, v136                               ; 36dd110e
	v_and_b32_e32 v111, v15, v138                               ; 36df150f
	s_mul_i32 s54, s52, 0x120                                   ; 9636ff34 00000120
	v_add_lshl_u32 v143, s53, v35, 4                            ; d647008f 02124635
	s_waitcnt lgkmcnt(17)                                       ; bf89fd17
	v_wmma_f32_16x16x16_f16 v[16:23], v[176:183], v[192:199], v[16:23] ; cc404010 1c4381b0
	v_wmma_f32_16x16x16_f16 v[24:31], v[184:191], v[192:199], v[24:31] ; cc404018 1c6381b8
	s_cmpk_ge_u32 s0, 0x200                                     ; b6000200
	v_add_lshl_u32 v145, s54, v33, 4                            ; d6470091 02124236
	v_add_lshl_u32 v144, s54, v65, 4                            ; d6470090 02128236
	v_add_lshl_u32 v146, s54, v80, 4                            ; d6470092 0212a036
	v_add_lshl_u32 v147, s54, v88, 4                            ; d6470093 0212b036
	ds_store_b128 v143, v[108:111]                              ; db7c0000 00006c8f
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v144, v[44:47] offset:5120                    ; db7c1400 00002c90
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v145, v[96:99] offset:5120                    ; db7c1400 00006091
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v146, v[100:103] offset:5120                  ; db7c1400 00006492
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v147, v[104:107] offset:5120                  ; db7c1400 00006893
	s_waitcnt lgkmcnt(6)                                        ; bf89fc67
	v_wmma_f32_16x16x16_f16 v[48:55], v[176:183], v[200:207], v[48:55] ; cc404030 1cc391b0
	v_wmma_f32_16x16x16_f16 v[56:63], v[184:191], v[200:207], v[56:63] ; cc404038 1ce391b8
	s_cbranch_scc0 BB4                                          ; bfa1fdc2
BB5:
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_add_u32 s52, s52, s13                                     ; 80340d34
	s_add_u32 s58, s54, s58                                     ; 803a3a36
	v_mad_u32_u24 v120, s52, 0xa00, v120                        ; d60b0078 05e1fe34 00000a00
	v_lshl_add_u32 v1, s58, 4, v121                             ; d6460001 05e5083a
	ds_load_b64 v[8:9], v120                                    ; d9d80000 08000078
	ds_load_b64 v[10:11], v120 offset:8                         ; d9d80008 0a000078
	ds_load_b64 v[12:13], v120 offset:16                        ; d9d80010 0c000078
	ds_load_b64 v[14:15], v120 offset:24                        ; d9d80018 0e000078
	ds_load_b64 v[32:33], v120 offset:1280                      ; d9d80500 20000078
	ds_load_b64 v[34:35], v120 offset:1288                      ; d9d80508 22000078
	ds_load_b64 v[36:37], v120 offset:1296                      ; d9d80510 24000078
	ds_load_b64 v[38:39], v120 offset:1304                      ; d9d80518 26000078
	ds_load_u16_d16 v40, v1 offset:5120                         ; da981400 28000001
	ds_load_u16_d16_hi v40, v1 offset:5264                      ; da9c1490 28000001
	ds_load_u16_d16 v41, v1 offset:5408                         ; da981520 29000001
	ds_load_u16_d16_hi v41, v1 offset:5552                      ; da9c15b0 29000001
	ds_load_u16_d16 v42, v1 offset:5696                         ; da981640 2a000001
	ds_load_u16_d16_hi v42, v1 offset:5840                      ; da9c16d0 2a000001
	ds_load_u16_d16 v43, v1 offset:5984                         ; da981760 2b000001
	ds_load_u16_d16_hi v43, v1 offset:6128                      ; da9c17f0 2b000001
	ds_load_u16_d16 v44, v1 offset:6272                         ; da981880 2c000001
	ds_load_u16_d16_hi v44, v1 offset:6416                      ; da9c1910 2c000001
	ds_load_u16_d16 v45, v1 offset:6560                         ; da9819a0 2d000001
	ds_load_u16_d16_hi v45, v1 offset:6704                      ; da9c1a30 2d000001
	ds_load_u16_d16 v46, v1 offset:6848                         ; da981ac0 2e000001
	ds_load_u16_d16_hi v46, v1 offset:6992                      ; da9c1b50 2e000001
	ds_load_u16_d16 v47, v1 offset:7136                         ; da981be0 2f000001
	ds_load_u16_d16_hi v47, v1 offset:7280                      ; da9c1c70 2f000001
	s_add_u32 s54, s54, s60                                     ; 80363c36
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_lshl_add_u32 v121, s54, 4, v121                           ; d6460079 05e50836
	ds_load_u16_d16 v64, v121 offset:5120                       ; da981400 40000079
	ds_load_u16_d16_hi v64, v121 offset:5264                    ; da9c1490 40000079
	ds_load_u16_d16 v65, v121 offset:5408                       ; da981520 41000079
	ds_load_u16_d16_hi v65, v121 offset:5552                    ; da9c15b0 41000079
	ds_load_u16_d16 v66, v121 offset:5696                       ; da981640 42000079
	ds_load_u16_d16_hi v66, v121 offset:5840                    ; da9c16d0 42000079
	ds_load_u16_d16 v67, v121 offset:5984                       ; da981760 43000079
	ds_load_u16_d16_hi v67, v121 offset:6128                    ; da9c17f0 43000079
	ds_load_u16_d16 v68, v121 offset:6272                       ; da981880 44000079
	ds_load_u16_d16_hi v68, v121 offset:6416                    ; da9c1910 44000079
	ds_load_u16_d16 v69, v121 offset:6560                       ; da9819a0 45000079
	ds_load_u16_d16_hi v69, v121 offset:6704                    ; da9c1a30 45000079
	ds_load_u16_d16 v70, v121 offset:6848                       ; da981ac0 46000079
	ds_load_u16_d16_hi v70, v121 offset:6992                    ; da9c1b50 46000079
	ds_load_u16_d16 v71, v121 offset:7136                       ; da981be0 47000079
	ds_load_u16_d16_hi v71, v121 offset:7280                    ; da9c1c70 47000079
	ds_load_b64 v[72:73], v120 offset:32                        ; d9d80020 48000078
	ds_load_b64 v[74:75], v120 offset:40                        ; d9d80028 4a000078
	ds_load_b64 v[76:77], v120 offset:48                        ; d9d80030 4c000078
	ds_load_b64 v[78:79], v120 offset:56                        ; d9d80038 4e000078
	ds_load_b64 v[80:81], v120 offset:1312                      ; d9d80520 50000078
	ds_load_b64 v[82:83], v120 offset:1320                      ; d9d80528 52000078
	ds_load_b64 v[84:85], v120 offset:1328                      ; d9d80530 54000078
	ds_load_b64 v[86:87], v120 offset:1336                      ; d9d80538 56000078
	ds_load_u16_d16 v88, v1 offset:7424                         ; da981d00 58000001
	ds_load_u16_d16_hi v88, v1 offset:7568                      ; da9c1d90 58000001
	ds_load_u16_d16 v89, v1 offset:7712                         ; da981e20 59000001
	ds_load_u16_d16_hi v89, v1 offset:7856                      ; da9c1eb0 59000001
	ds_load_u16_d16 v90, v1 offset:8000                         ; da981f40 5a000001
	ds_load_u16_d16_hi v90, v1 offset:8144                      ; da9c1fd0 5a000001
	ds_load_u16_d16 v91, v1 offset:8288                         ; da982060 5b000001
	ds_load_u16_d16_hi v91, v1 offset:8432                      ; da9c20f0 5b000001
	ds_load_u16_d16 v92, v1 offset:8576                         ; da982180 5c000001
	ds_load_u16_d16_hi v92, v1 offset:8720                      ; da9c2210 5c000001
	ds_load_u16_d16 v93, v1 offset:8864                         ; da9822a0 5d000001
	ds_load_u16_d16_hi v93, v1 offset:9008                      ; da9c2330 5d000001
	ds_load_u16_d16 v94, v1 offset:9152                         ; da9823c0 5e000001
	ds_load_u16_d16_hi v94, v1 offset:9296                      ; da9c2450 5e000001
	ds_load_u16_d16 v95, v1 offset:9440                         ; da9824e0 5f000001
	ds_load_u16_d16_hi v95, v1 offset:9584                      ; da9c2570 5f000001
	ds_load_u16_d16 v96, v121 offset:7424                       ; da981d00 60000079
	ds_load_u16_d16_hi v96, v121 offset:7568                    ; da9c1d90 60000079
	ds_load_u16_d16 v97, v121 offset:7712                       ; da981e20 61000079
	ds_load_u16_d16_hi v97, v121 offset:7856                    ; da9c1eb0 61000079
	ds_load_u16_d16 v98, v121 offset:8000                       ; da981f40 62000079
	ds_load_u16_d16_hi v98, v121 offset:8144                    ; da9c1fd0 62000079
	ds_load_u16_d16 v99, v121 offset:8288                       ; da982060 63000079
	ds_load_u16_d16_hi v99, v121 offset:8432                    ; da9c20f0 63000079
	ds_load_u16_d16 v100, v121 offset:8576                      ; da982180 64000079
	ds_load_u16_d16_hi v100, v121 offset:8720                   ; da9c2210 64000079
	ds_load_u16_d16 v101, v121 offset:8864                      ; da9822a0 65000079
	ds_load_u16_d16_hi v101, v121 offset:9008                   ; da9c2330 65000079
	ds_load_u16_d16 v102, v121 offset:9152                      ; da9823c0 66000079
	ds_load_u16_d16_hi v102, v121 offset:9296                   ; da9c2450 66000079
	ds_load_u16_d16 v103, v121 offset:9440                      ; da9824e0 67000079
	ds_load_u16_d16_hi v103, v121 offset:9584                   ; da9c2570 67000079
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[16:23], v[8:15], v[40:47], v[16:23] ; cc404010 1c425108
	v_wmma_f32_16x16x16_f16 v[24:31], v[32:39], v[40:47], v[24:31] ; cc404018 1c625120
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_and_b32_e32 v118, -16, v118                               ; 36ececd0
	v_lshlrev_b32_e32 v119, 2, v119                             ; 30eeee82
	s_lshl_b32 s13, s13, 10                                     ; 840d8a0d
	v_wmma_f32_16x16x16_f16 v[48:55], v[8:15], v[64:71], v[48:55] ; cc404030 1cc28108
	v_wmma_f32_16x16x16_f16 v[56:63], v[32:39], v[64:71], v[56:63] ; cc404038 1ce28120
	s_add_u32 s0, s13, s57                                      ; 8000390d
	v_lshlrev_b32_e32 v3, 4, v118                               ; 3006ec84
	v_wmma_f32_16x16x16_f16 v[16:23], v[72:79], v[88:95], v[16:23] ; cc404010 1c42b148
	s_lshr_b32 s0, s0, 2                                        ; 85008200
	s_add_u32 s1, s13, s59                                      ; 80013b0d
	v_wmma_f32_16x16x16_f16 v[24:31], v[80:87], v[88:95], v[24:31] ; cc404018 1c62b150
	v_add_lshl_u32 v2, s0, v118, 4                              ; d6470002 0212ec00
	v_lshl_add_u32 v4, s0, 4, v3                                ; d6460004 040d0800
	s_lshr_b32 s1, s1, 2                                        ; 85018201
	s_addk_i32 s13, 0x400                                       ; b78d0400
	v_add_lshl_u32 v5, s1, v118, 4                              ; d6470005 0212ec01
	v_lshl_add_u32 v6, s1, 4, v3                                ; d6460006 040d0801
	s_add_u32 s57, s13, s57                                     ; 8039390d
	v_add_nc_u32_e32 v2, v2, v119                               ; 4a04ef02
	v_add_nc_u32_e32 v4, v4, v119                               ; 4a08ef04
	s_lshr_b32 s57, s57, 2                                      ; 85398239
	v_add_nc_u32_e32 v5, v5, v119                               ; 4a0aef05
	v_add_nc_u32_e32 v6, v6, v119                               ; 4a0cef06
	v_add_lshl_u32 v7, s57, v118, 4                             ; d6470007 0212ec39
	s_add_u32 s13, s13, s59                                     ; 800d3b0d
	v_wmma_f32_16x16x16_f16 v[48:55], v[72:79], v[96:103], v[48:55] ; cc404030 1cc2c148
	v_lshl_add_u32 v8, s57, 4, v3                               ; d6460008 040d0839
	v_wmma_f32_16x16x16_f16 v[56:63], v[80:87], v[96:103], v[56:63] ; cc404038 1ce2c150
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	v_add_nc_u32_e32 v7, v7, v119                               ; 4a0eef07
	v_add_nc_u32_e32 v8, v8, v119                               ; 4a10ef08
	v_lshl_add_u32 v3, s13, 4, v3                               ; d6460003 040d080d
	v_add_lshl_u32 v118, s13, v118, 4                           ; d6470076 0212ec0d
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_nc_u32_e32 v3, v3, v119                               ; 4a06ef03
	v_add_nc_u32_e32 v118, v118, v119                           ; 4aecef76
	ds_store_2addr_stride64_b32 v2, v16, v17 offset1:2          ; d83c0200 00111002
	ds_store_2addr_stride64_b32 v4, v18, v19 offset0:4 offset1:6 ; d83c0604 00131204
	ds_store_2addr_stride64_b32 v4, v20, v21 offset0:8 offset1:10 ; d83c0a08 00151404
	ds_store_2addr_stride64_b32 v4, v22, v23 offset0:12 offset1:14 ; d83c0e0c 00171604
	ds_store_2addr_stride64_b32 v5, v48, v49 offset1:2          ; d83c0200 00313005
	ds_store_2addr_stride64_b32 v6, v50, v51 offset0:4 offset1:6 ; d83c0604 00333206
	ds_store_2addr_stride64_b32 v6, v52, v53 offset0:8 offset1:10 ; d83c0a08 00353406
	ds_store_2addr_stride64_b32 v6, v54, v55 offset0:12 offset1:14 ; d83c0e0c 00373606
	ds_store_2addr_stride64_b32 v7, v24, v25 offset1:2          ; d83c0200 00191807
	ds_store_2addr_stride64_b32 v8, v26, v27 offset0:4 offset1:6 ; d83c0604 001b1a08
	ds_store_2addr_stride64_b32 v8, v28, v29 offset0:8 offset1:10 ; d83c0a08 001d1c08
	ds_store_2addr_stride64_b32 v8, v30, v31 offset0:12 offset1:14 ; d83c0e0c 001f1e08
	ds_store_2addr_stride64_b32 v118, v56, v57 offset1:2        ; d83c0200 00393876
	ds_store_2addr_stride64_b32 v3, v58, v59 offset0:4 offset1:6 ; d83c0604 003b3a03
	ds_store_2addr_stride64_b32 v3, v60, v61 offset0:8 offset1:10 ; d83c0a08 003d3c03
	ds_store_2addr_stride64_b32 v3, v62, v63 offset0:12 offset1:14 ; d83c0e0c 003f3e03
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_mov_b32 s0, exec_lo                                       ; be80007e
BB6:
	v_cmpx_le_u32_e32 0x200, v0                                 ; 7d9600ff 00000200
BB7:
	s_and_not1_b32 s0, s0, exec_lo                              ; 91007e00
	s_cbranch_scc0 BB20                                         ; bfa100f2
BB11:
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
	s_cbranch_execz BB17                                        ; bfa500dc
BB12:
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
BB17:
	s_mov_b32 exec_lo, s0                                       ; befe0000
	v_add_nc_u32_e32 v0, 64, v0                                 ; 4a0000c0
	s_branch BB6                                                ; bfa0ff0a
BB20:
	s_nop 0                                                     ; bf800000
	s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)                        ; bfb60003
	s_endpgm                                                    ; bfb00000
