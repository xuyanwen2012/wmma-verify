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
	s_cbranch_scc0 BB16                                         ; bfa11028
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
	s_mov_b32 s15, 0xaaaaaaab                                   ; be8f00ff aaaaaaab
	s_mul_hi_u32 s12, s7, s12                                   ; 968c0c07
	v_mul_hi_u32 v12, v11, s15                                  ; d72d000c 00001f0b
	s_add_u32 s7, s7, s12                                       ; 80070c07
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a9
	v_mul_hi_u32 v5, v3, s7                                     ; d72d0005 00000f03
	v_lshrrev_b32_e32 v12, 2, v12                               ; 32181882
	v_mul_hi_u32 v14, v12, s15                                  ; d72d000e 00001f0c
	v_mul_lo_u32 v6, v5, s16                                    ; d72c0006 00002105
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	v_lshrrev_b32_e32 v14, 1, v14                               ; 321c1c81
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870113
	v_sub_nc_u32_e32 v3, v3, v6                                 ; 4c060d03
	v_lshl_add_u32 v15, v14, 1, v14                             ; d646000f 0439030e
	v_mul_lo_u32 v13, 6, v12                                    ; d72c000d 00021886
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_sub_nc_u32_e32 v15, v12, v15                              ; 4c1e1f0c
	v_cndmask_b32_e32 v5, v5, v9, vcc_lo                        ; 020a1305
	v_sub_nc_u32_e32 v13, v11, v13                              ; 4c1a1b0b
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870242
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v10, 1, v5 ; ca600f03 030a0a81
	v_add_nc_u32_e32 v22, 1, v11                                ; 4a2c1681
	v_cmp_gt_u32_e32 vcc_lo, 9, v12                             ; 7c981889
	v_lshlrev_b32_e32 v16, 2, v13                               ; 30201a82
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_add_nc_u32_e32 v18, 2, v16                                ; 4a242082
	v_cmp_gt_u32_e64 s19, 24, v16                               ; d44c0013 00022098
	v_add_nc_u32_e32 v17, 1, v16                                ; 4a222081
	v_add_nc_u32_e32 v16, 3, v16                                ; 4a202083
	v_mul_hi_u32 v23, v22, s15                                  ; d72d0017 00001f16
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_lshrrev_b32_e32 v23, 2, v23                               ; 322e2e82
	v_cmp_gt_u32_e64 s20, 24, v17                               ; d44c0014 00022298
	v_cmp_gt_u32_e64 s21, 24, v18                               ; d44c0015 00022498
	v_cmp_gt_u32_e64 s22, 24, v16                               ; d44c0016 00022098
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	v_mul_hi_u32 v25, v23, s15                                  ; d72d0019 00001f17
	v_mul_lo_u32 v24, 6, v23                                    ; d72c0018 00022e86
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	v_add_nc_u32_e32 v14, v5, v14                               ; 4a1c1d05
	v_lshrrev_b32_e32 v25, 1, v25                               ; 32323281
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_add_nc_u32_e32 v15, v3, v15                               ; 4a1e1f03
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e64 s28, s9, v14                               ; d44c001c 00021c09
	v_sub_nc_u32_e32 v22, v22, v24                              ; 4c2c3116
	v_lshl_add_u32 v26, v25, 1, v25                             ; d646001a 04650319
	v_add_nc_u32_e32 v25, v5, v25                               ; 4a323305
	v_cmp_gt_u32_e64 s23, s8, v15                               ; d44c0017 00021e08
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshlrev_b32_e32 v27, 2, v22                               ; 30362c82
	v_sub_nc_u32_e32 v26, v23, v26                              ; 4c343517
	v_cmp_gt_u32_e64 s29, s9, v25                               ; d44c001d 00023209
	s_and_b32 s28, s28, s23                                     ; 8b1c171c
	v_cmp_gt_u32_e64 s30, 24, v27                               ; d44c001e 00023698
	s_and_b32 vcc_lo, s28, vcc_lo                               ; 8b6a6a1c
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v20, 0, v14 :: v_dual_add_nc_u32 v29, 2, v27 ; ca601c80 141c3682
	s_and_b32 s19, vcc_lo, s19                                  ; 8b13136a
	s_and_b32 s20, vcc_lo, s20                                  ; 8b14146a
	v_dual_cndmask_b32 v21, 0, v13 :: v_dual_add_nc_u32 v28, 1, v27 ; ca601a80 151c3681
	v_dual_cndmask_b32 v19, 0, v15 :: v_dual_add_nc_u32 v26, v3, v26 ; ca601e80 131a3503
	s_and_b32 s21, vcc_lo, s21                                  ; 8b15156a
	s_and_b32 s22, vcc_lo, s22                                  ; 8b16166a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v26                            ; 7c983408
	s_and_b32 s29, s29, vcc_lo                                  ; 8b1d6a1d
	v_cmp_gt_u32_e32 vcc_lo, 9, v23                             ; 7c982e89
	s_and_b32 vcc_lo, s29, vcc_lo                               ; 8b6a6a1d
	v_dual_cndmask_b32 v31, 0, v25 :: v_dual_cndmask_b32 v32, 0, v22 ; ca523280 1f202c80
	v_dual_cndmask_b32 v30, 0, v26 :: v_dual_add_nc_u32 v27, 3, v27 ; ca603480 1e1a3683
	s_clause 0x1                                                ; bf850001
	image_load v[6:7], v[19:21], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080613
	image_load v[8:9], v[30:32], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008081e
	v_cmp_gt_u32_e64 s40, 24, v29                               ; d44c0028 00023a98
	v_add_nc_u32_e32 v33, 64, v0                                ; 4a4200c0
	v_cmp_gt_u32_e64 s31, 24, v28                               ; d44c001f 00023898
	s_and_b32 s30, vcc_lo, s30                                  ; 8b1e1e6a
	v_cmp_gt_u32_e64 s41, 24, v27                               ; d44c0029 00023698
	v_min_u32_e32 v34, 0x7f, v33                                ; 264442ff 0000007f
	s_and_b32 s31, vcc_lo, s31                                  ; 8b1f1f6a
	s_and_b32 s40, vcc_lo, s40                                  ; 8b28286a
	s_and_b32 s41, vcc_lo, s41                                  ; 8b29296a
	v_and_b32_e32 v35, 31, v34                                  ; 3646449f
	v_lshrrev_b32_e32 v34, 5, v34                               ; 32444485
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v36, s11, v35                              ; 4a48460b
	v_min_u32_e32 v36, s1, v36                                  ; 26484801
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v37, v36, s7                                   ; d72d0025 00000f24
	v_add_nc_u32_e32 v41, 1, v37                                ; 4a524a81
	v_mul_lo_u32 v38, v37, s16                                  ; d72c0026 00002125
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_sub_nc_u32_e32 v36, v36, v38                              ; 4c484d24
	v_cmp_le_u32_e32 vcc_lo, s16, v36                           ; 7c964810
	v_subrev_nc_u32_e32 v39, s16, v36                           ; 4e4e4810
	v_cndmask_b32_e32 v37, v37, v41, vcc_lo                     ; 024a5325
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_dual_cndmask_b32 v36, v36, v39 :: v_dual_lshlrev_b32 v43, 1, v34 ; ca624f24 242a4481
	v_add_nc_u32_e32 v42, 1, v37                                ; 4a544a81
	v_mul_hi_u32 v44, v43, s15                                  ; d72d002c 00001f2b
	v_subrev_nc_u32_e32 v40, s16, v36                           ; 4e504810
	v_cmp_le_u32_e64 s42, s16, v36                              ; d44b002a 00024810
	v_cndmask_b32_e64 v37, v37, v42, s42                        ; d5010025 00aa5525
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_cndmask_b32_e64 v36, v36, v40, s42                        ; d5010024 00aa5124
	v_lshrrev_b32_e32 v44, 2, v44                               ; 32585882
	v_add_nc_u32_e32 v54, 1, v43                                ; 4a6c5681
	v_mul_lo_u32 v37, v37, s0                                   ; d72c0025 00000125
	v_mul_lo_u32 v36, v36, s4                                   ; d72c0024 00000924
	v_mul_hi_u32 v46, v44, s15                                  ; d72d002e 00001f2c
	v_mul_lo_u32 v45, 6, v44                                    ; d72c002d 00025886
	v_mul_hi_u32 v55, v54, s15                                  ; d72d0037 00001f36
	v_subrev_nc_u32_e32 v37, s5, v37                            ; 4e4a4a05
	v_subrev_nc_u32_e32 v36, s6, v36                            ; 4e484806
	v_lshrrev_b32_e32 v46, 1, v46                               ; 325c5c81
	v_sub_nc_u32_e32 v45, v43, v45                              ; 4c5a5b2b
	v_lshrrev_b32_e32 v55, 2, v55                               ; 326e6e82
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_lshl_add_u32 v47, v46, 1, v46                             ; d646002f 04b9032e
	v_add_nc_u32_e32 v46, v37, v46                              ; 4a5c5d25
	v_lshlrev_b32_e32 v48, 2, v45                               ; 30605a82
	v_mul_hi_u32 v57, v55, s15                                  ; d72d0039 00001f37
	v_sub_nc_u32_e32 v47, v44, v47                              ; 4c5e5f2c
	v_cmp_gt_u32_e64 s43, s9, v46                               ; d44c002b 00025c09
	v_add_nc_u32_e32 v50, 2, v48                                ; 4a646082
	v_add_nc_u32_e32 v49, 1, v48                                ; 4a626081
	v_cmp_gt_u32_e64 s44, 24, v48                               ; d44c002c 00026098
	v_add_nc_u32_e32 v48, 3, v48                                ; 4a606083
	v_mul_lo_u32 v56, 6, v55                                    ; d72c0038 00026e86
	v_add_nc_u32_e32 v47, v36, v47                              ; 4a5e5f24
	v_lshrrev_b32_e32 v57, 1, v57                               ; 32727281
	v_cmp_gt_u32_e64 s45, 24, v49                               ; d44c002d 00026298
	v_cmp_gt_u32_e64 s46, 24, v50                               ; d44c002e 00026498
	v_cmp_gt_u32_e64 s47, 24, v48                               ; d44c002f 00026098
	v_cmp_gt_u32_e32 vcc_lo, s8, v47                            ; 7c985e08
	v_lshl_add_u32 v58, v57, 1, v57                             ; d646003a 04e50339
	v_add_nc_u32_e32 v57, v37, v57                              ; 4a727325
	v_sub_nc_u32_e32 v54, v54, v56                              ; 4c6c7136
	s_and_b32 s43, s43, vcc_lo                                  ; 8b2b6a2b
	v_cmp_gt_u32_e32 vcc_lo, 9, v44                             ; 7c985889
	v_sub_nc_u32_e32 v58, v55, v58                              ; 4c747537
	v_cmp_gt_u32_e64 s48, s9, v57                               ; d44c0030 00027209
	v_lshlrev_b32_e32 v59, 2, v54                               ; 30766c82
	s_and_b32 vcc_lo, s43, vcc_lo                               ; 8b6a6a2b
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v53, 0, v45 :: v_dual_add_nc_u32 v60, 1, v59 ; ca605a80 353c7681
	v_dual_cndmask_b32 v52, 0, v46 :: v_dual_add_nc_u32 v61, 2, v59 ; ca605c80 343c7682
	v_dual_cndmask_b32 v51, 0, v47 :: v_dual_add_nc_u32 v58, v36, v58 ; ca605e80 333a7524
	v_cmp_gt_u32_e64 s49, 24, v59                               ; d44c0031 00027698
	s_and_b32 s44, vcc_lo, s44                                  ; 8b2c2c6a
	s_and_b32 s45, vcc_lo, s45                                  ; 8b2d2d6a
	s_and_b32 s46, vcc_lo, s46                                  ; 8b2e2e6a
	s_and_b32 s47, vcc_lo, s47                                  ; 8b2f2f6a
	v_cmp_gt_u32_e32 vcc_lo, s8, v58                            ; 7c987408
	s_and_b32 s48, s48, vcc_lo                                  ; 8b306a30
	v_cmp_gt_u32_e32 vcc_lo, 9, v55                             ; 7c986e89
	s_and_b32 vcc_lo, s48, vcc_lo                               ; 8b6a6a30
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v63, 0, v57 :: v_dual_cndmask_b32 v64, 0, v54 ; ca527280 3f406c80
	v_dual_cndmask_b32 v62, 0, v58 :: v_dual_add_nc_u32 v59, 3, v59 ; ca607480 3e3a7683
	s_clause 0x1                                                ; bf850001
	image_load v[12:13], v[51:53], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080c33
	image_load v[14:15], v[62:64], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080e3e
	v_cmp_gt_u32_e64 s50, 24, v60                               ; d44c0032 00027898
	v_cmp_gt_u32_e64 s51, 24, v61                               ; d44c0033 00027a98
	s_movk_i32 s53, 0xff                                        ; b03500ff
	s_and_b32 s49, vcc_lo, s49                                  ; 8b31316a
	v_cmp_gt_u32_e64 s52, 24, v59                               ; d44c0034 00027698
	v_min_u32_e32 v65, s53, v0                                  ; 26820035
	s_and_b32 s50, vcc_lo, s50                                  ; 8b32326a
	v_min_u32_e32 v33, s53, v33                                 ; 26424235
	s_and_b32 s51, vcc_lo, s51                                  ; 8b33336a
	s_and_b32 s52, vcc_lo, s52                                  ; 8b34346a
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_lshrrev_b32_e32 v66, 5, v65                               ; 32848285
	v_and_b32_e32 v67, 3, v65                                   ; 36868283
	v_bfe_u32 v65, v65, 2, 3                                    ; d6100041 020d0541
	v_and_b32_e32 v74, 3, v33                                   ; 36944283
	v_lshrrev_b32_e32 v73, 5, v33                               ; 32924285
	v_bfe_u32 v33, v33, 2, 3                                    ; d6100021 020d0521
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	s_movk_i32 s55, 0x80                                        ; b0370080
	v_lshl_add_u32 v66, v66, 2, v67                             ; d6460042 050d0542
	v_lshl_add_u32 v68, v65, 1, s10                             ; d6460044 00290341
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_add_nc_u32_e32 v80, s55, v0                               ; 4aa00037
	v_lshl_add_u32 v75, v33, 1, s10                             ; d646004b 00290321
	s_add_u32 s54, s18, -1                                      ; 8036c112
	v_lshrrev_b32_e32 v69, 2, v66                               ; 328a8482
	v_and_b32_e32 v71, 3, v66                                   ; 368e8483
	v_min_u32_e32 v70, s54, v68                                 ; 268c8836
	v_add_nc_u32_e32 v68, 1, v68                                ; 4a888881
	v_min_u32_e32 v80, s53, v80                                 ; 26a0a035
	v_min_u32_e32 v77, s54, v75                                 ; 269a9636
	v_lshl_add_u32 v73, v73, 2, v74                             ; d6460049 05290549
	v_add_nc_u32_e32 v75, 1, v75                                ; 4a969681
	s_movk_i32 s56, 0xc0                                        ; b03800c0
	v_mul_lo_u32 v69, v69, s18                                  ; d72c0045 00002545
	v_min_u32_e32 v68, s54, v68                                 ; 26888836
	v_lshrrev_b32_e32 v81, 5, v80                               ; 32a2a085
	v_and_b32_e32 v82, 3, v80                                   ; 36a4a083
	v_bfe_u32 v80, v80, 2, 3                                    ; d6100050 020d0550
	v_add_nc_u32_e32 v88, s56, v0                               ; 4ab00038
	v_lshrrev_b32_e32 v76, 2, v73                               ; 32989282
	v_and_b32_e32 v78, 3, v73                                   ; 369c9283
	v_min_u32_e32 v75, s54, v75                                 ; 26969636
	v_add_lshl_u32 v72, v69, v70, 2                             ; d6470048 020a8d45
	v_add_lshl_u32 v69, v69, v68, 2                             ; d6470045 020a8945
	v_lshl_add_u32 v83, v80, 1, s10                             ; d6460053 00290350
	v_min_u32_e32 v88, s53, v88                                 ; 26b0b035
	v_mul_lo_u32 v76, v76, s18                                  ; d72c004c 0000254c
	v_lshl_add_u32 v81, v81, 2, v82                             ; d6460051 05490551
	v_add_lshl_u32 v72, v72, v71, 3                             ; d6470048 020e8f48
	v_add_lshl_u32 v69, v69, v71, 3                             ; d6470045 020e8f45
	v_min_u32_e32 v85, s54, v83                                 ; 26aaa636
	v_add_nc_u32_e32 v83, 1, v83                                ; 4aa6a681
	v_and_b32_e32 v90, 3, v88                                   ; 36b4b083
	v_lshrrev_b32_e32 v89, 5, v88                               ; 32b2b085
	v_bfe_u32 v88, v88, 2, 3                                    ; d6100058 020d0558
	v_lshrrev_b32_e32 v84, 2, v81                               ; 32a8a282
	v_and_b32_e32 v86, 3, v81                                   ; 36aca283
	v_add_lshl_u32 v79, v76, v77, 2                             ; d647004f 020a9b4c
	v_add_lshl_u32 v76, v76, v75, 2                             ; d647004c 020a974c
	v_min_u32_e32 v83, s54, v83                                 ; 26a6a636
	v_lshl_add_u32 v89, v89, 2, v90                             ; d6460059 05690559
	v_lshl_add_u32 v91, v88, 1, s10                             ; d646005b 00290358
	v_mul_lo_u32 v84, v84, s18                                  ; d72c0054 00002554
	v_add_lshl_u32 v79, v79, v78, 3                             ; d647004f 020e9d4f
	v_add_lshl_u32 v76, v76, v78, 3                             ; d647004c 020e9d4c
	v_lshrrev_b32_e32 v92, 2, v89                               ; 32b8b282
	v_and_b32_e32 v94, 3, v89                                   ; 36bcb283
	v_min_u32_e32 v93, s54, v91                                 ; 26bab636
	v_add_nc_u32_e32 v91, 1, v91                                ; 4ab6b681
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c4
	v_mul_lo_u32 v92, v92, s18                                  ; d72c005c 0000255c
	v_add_lshl_u32 v87, v84, v85, 2                             ; d6470057 020aab54
	v_add_lshl_u32 v84, v84, v83, 2                             ; d6470054 020aa754
	v_min_u32_e32 v91, s54, v91                                 ; 26b6b636
	v_add_lshl_u32 v87, v87, v86, 3                             ; d6470057 020ead57
	v_add_lshl_u32 v84, v84, v86, 3                             ; d6470054 020ead54
	v_add_lshl_u32 v95, v92, v93, 2                             ; d647005f 020abb5c
	v_add_lshl_u32 v92, v92, v91, 2                             ; d647005c 020ab75c
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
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
	v_add_nc_u32_e32 v96, 8, v11                                ; 4ac01688
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v97, v96, s15                                  ; d72d0061 00001f60
	v_lshrrev_b32_e32 v97, 2, v97                               ; 32c2c282
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_mul_hi_u32 v99, v97, s15                                  ; d72d0063 00001f61
	v_mul_lo_u32 v98, 6, v97                                    ; d72c0062 0002c286
	v_lshrrev_b32_e32 v99, 1, v99                               ; 32c6c681
	v_sub_nc_u32_e32 v96, v96, v98                              ; 4cc0c560
	v_lshl_add_u32 v100, v99, 1, v99                            ; d6460064 058d0363
	v_add_nc_u32_e32 v99, v5, v99                               ; 4ac6c705
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_lshlrev_b32_e32 v101, 2, v96                              ; 30cac082
	v_sub_nc_u32_e32 v100, v97, v100                            ; 4cc8c961
	v_cmp_gt_u32_e64 s57, s9, v99                               ; d44c0039 0002c609
	v_cmp_gt_u32_e64 s58, 24, v101                              ; d44c003a 0002ca98
	v_add_nc_u32_e32 v102, 1, v101                              ; 4accca81
	v_add_nc_u32_e32 v103, 2, v101                              ; 4aceca82
	v_add_nc_u32_e32 v101, 3, v101                              ; 4acaca83
	v_add_nc_u32_e32 v100, v3, v100                             ; 4ac8c903
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3) ; bf8701a4
	v_cmp_gt_u32_e64 s59, 24, v102                              ; d44c003b 0002cc98
	v_cmp_gt_u32_e64 s60, 24, v103                              ; d44c003c 0002ce98
	v_cmp_gt_u32_e32 vcc_lo, s8, v100                           ; 7c98c808
	s_and_b32 s57, s57, vcc_lo                                  ; 8b396a39
	v_cmp_gt_u32_e32 vcc_lo, 9, v97                             ; 7c98c289
	s_and_b32 vcc_lo, s57, vcc_lo                               ; 8b6a6a39
	v_cmp_gt_u32_e64 s61, 24, v101                              ; d44c003d 0002ca98
	v_dual_cndmask_b32 v104, 0, v100 :: v_dual_add_nc_u32 v107, 9, v11 ; ca60c880 686a1689
	s_and_b32 s58, vcc_lo, s58                                  ; 8b3a3a6a
	s_and_b32 s59, vcc_lo, s59                                  ; 8b3b3b6a
	s_and_b32 s60, vcc_lo, s60                                  ; 8b3c3c6a
	v_add_nc_u32_e32 v118, 8, v43                               ; 4aec5688
	s_and_b32 s61, vcc_lo, s61                                  ; 8b3d3d6a
	v_mul_hi_u32 v108, v107, s15                                ; d72d006c 00001f6b
	v_mul_hi_u32 v119, v118, s15                                ; d72d0077 00001f76
	v_lshrrev_b32_e32 v108, 2, v108                             ; 32d8d882
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_lshrrev_b32_e32 v119, 2, v119                             ; 32eeee82
	v_mul_lo_u32 v109, 6, v108                                  ; d72c006d 0002d886
	v_mul_hi_u32 v110, v108, s15                                ; d72d006e 00001f6c
	v_mul_hi_u32 v121, v119, s15                                ; d72d0079 00001f77
	v_sub_nc_u32_e32 v107, v107, v109                           ; 4cd6db6b
	v_lshrrev_b32_e32 v110, 1, v110                             ; 32dcdc81
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870242
	v_lshlrev_b32_e32 v112, 2, v107                             ; 30e0d682
	v_lshrrev_b32_e32 v121, 1, v121                             ; 32f2f281
	v_lshl_add_u32 v111, v110, 1, v110                          ; d646006f 05b9036e
	v_dual_cndmask_b32 v105, 0, v99 :: v_dual_add_nc_u32 v110, v5, v110 ; ca60c680 696edd05
	v_add_nc_u32_e32 v113, 1, v112                              ; 4ae2e081
	v_add_nc_u32_e32 v114, 2, v112                              ; 4ae4e082
	v_cmp_gt_u32_e64 s63, 24, v112                              ; d44c003f 0002e098
	v_lshl_add_u32 v122, v121, 1, v121                          ; d646007a 05e50379
	v_add_nc_u32_e32 v121, v37, v121                            ; 4af2f325
	v_mul_lo_u32 v120, 6, v119                                  ; d72c0078 0002ee86
	v_sub_nc_u32_e32 v111, v108, v111                           ; 4cdedf6c
	v_cmp_gt_u32_e64 s62, s9, v110                              ; d44c003e 0002dc09
	v_cmp_gt_u32_e64 s64, 24, v113                              ; d44c0040 0002e298
	v_sub_nc_u32_e32 v122, v119, v122                           ; 4cf4f577
	v_cmp_gt_u32_e64 s65, 24, v114                              ; d44c0041 0002e498
	v_dual_cndmask_b32 v106, 0, v96 :: v_dual_add_nc_u32 v111, v3, v111 ; ca60c080 6a6edf03
	v_sub_nc_u32_e32 v118, v118, v120                           ; 4cecf176
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_cmp_gt_u32_e32 vcc_lo, s8, v111                           ; 7c98de08
	v_lshlrev_b32_e32 v123, 2, v118                             ; 30f6ec82
	s_and_b32 s62, s62, vcc_lo                                  ; 8b3e6a3e
	v_cmp_gt_u32_e32 vcc_lo, 9, v108                            ; 7c98d889
	v_add_nc_u32_e32 v124, 1, v123                              ; 4af8f681
	v_add_nc_u32_e32 v125, 2, v123                              ; 4afaf682
	s_and_b32 vcc_lo, s62, vcc_lo                               ; 8b6a6a3e
	v_cmp_gt_u32_e64 s67, s9, v121                              ; d44c0043 0002f209
	v_dual_cndmask_b32 v115, 0, v111 :: v_dual_add_nc_u32 v112, 3, v112 ; ca60de80 7370e083
	s_and_b32 s63, vcc_lo, s63                                  ; 8b3f3f6a
	v_dual_cndmask_b32 v117, 0, v107 :: v_dual_add_nc_u32 v122, v36, v122 ; ca60d680 757af524
	s_and_b32 s64, vcc_lo, s64                                  ; 8b40406a
	s_and_b32 s65, vcc_lo, s65                                  ; 8b41416a
	v_dual_cndmask_b32 v116, 0, v110 :: v_dual_add_nc_u32 v129, 9, v43 ; ca60dc80 74805689
	v_cmp_gt_u32_e64 s68, 24, v123                              ; d44c0044 0002f698
	v_cmp_gt_u32_e64 s66, 24, v112                              ; d44c0042 0002e098
	v_cmp_gt_u32_e64 s69, 24, v124                              ; d44c0045 0002f898
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_mul_hi_u32 v130, v129, s15                                ; d72d0082 00001f81
	s_and_b32 s66, vcc_lo, s66                                  ; 8b42426a
	v_cmp_gt_u32_e32 vcc_lo, s8, v122                           ; 7c98f408
	s_and_b32 s67, s67, vcc_lo                                  ; 8b436a43
	v_cmp_gt_u32_e32 vcc_lo, 9, v119                            ; 7c98ee89
	v_lshrrev_b32_e32 v130, 2, v130                             ; 33050482
	v_cmp_gt_u32_e64 s70, 24, v125                              ; d44c0046 0002fa98
	s_and_b32 vcc_lo, s67, vcc_lo                               ; 8b6a6a43
	v_mul_lo_u32 v131, 6, v130                                  ; d72c0083 00030486
	v_mul_hi_u32 v132, v130, s15                                ; d72d0084 00001f82
	s_and_b32 s68, vcc_lo, s68                                  ; 8b44446a
	s_and_b32 s69, vcc_lo, s69                                  ; 8b45456a
	s_and_b32 s70, vcc_lo, s70                                  ; 8b46466a
	v_dual_cndmask_b32 v126, 0, v122 :: v_dual_add_nc_u32 v123, 3, v123 ; ca60f480 7e7af683
	v_sub_nc_u32_e32 v129, v129, v131                           ; 4d030781
	v_lshrrev_b32_e32 v132, 1, v132                             ; 33090881
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_cmp_gt_u32_e64 s71, 24, v123                              ; d44c0047 0002f698
	v_lshlrev_b32_e32 v134, 2, v129                             ; 310d0282
	v_lshl_add_u32 v133, v132, 1, v132                          ; d6460085 06110384
	v_add_nc_u32_e32 v132, v37, v132                            ; 4b090925
	s_and_b32 s71, vcc_lo, s71                                  ; 8b47476a
	v_dual_cndmask_b32 v127, 0, v121 :: v_dual_add_nc_u32 v136, 2, v134 ; ca60f280 7f890c82
	v_add_nc_u32_e32 v135, 1, v134                              ; 4b0f0c81
	v_cmp_gt_u32_e64 s73, 24, v134                              ; d44c0049 00030c98
	v_sub_nc_u32_e32 v133, v130, v133                           ; 4d0b0b82
	v_cmp_gt_u32_e64 s72, s9, v132                              ; d44c0048 00030809
	v_cmp_gt_u32_e64 s75, 24, v136                              ; d44c004b 00031098
	v_cmp_gt_u32_e64 s74, 24, v135                              ; d44c004a 00030e98
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870094
	v_dual_cndmask_b32 v128, 0, v118 :: v_dual_add_nc_u32 v133, v36, v133 ; ca60ec80 80850b24
	v_cmp_gt_u32_e32 vcc_lo, s8, v133                           ; 7c990a08
	s_and_b32 s72, s72, vcc_lo                                  ; 8b486a48
	v_cmp_gt_u32_e32 vcc_lo, 9, v130                            ; 7c990489
	s_and_b32 vcc_lo, s72, vcc_lo                               ; 8b6a6a48
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v138, 0, v132 :: v_dual_cndmask_b32 v139, 0, v129 ; ca530880 8a8b0280
	v_dual_cndmask_b32 v137, 0, v133 :: v_dual_add_nc_u32 v134, 3, v134 ; ca610a80 89870c83
	s_clause 0x3                                                ; bf850003
	image_load v[38:39], v[104:106], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082668
	image_load v[40:41], v[115:117], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082873
	image_load v[44:45], v[126:128], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082c7e
	image_load v[46:47], v[137:139], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082e89
	v_add_nc_u32_e32 v140, 32, v66                              ; 4b1884a0
	v_add_nc_u32_e32 v143, 32, v73                              ; 4b1e92a0
	s_and_b32 s73, vcc_lo, s73                                  ; 8b49496a
	s_and_b32 s74, vcc_lo, s74                                  ; 8b4a4a6a
	s_and_b32 s75, vcc_lo, s75                                  ; 8b4b4b6a
	v_add_nc_u32_e32 v146, 32, v81                              ; 4b24a2a0
	v_add_nc_u32_e32 v149, 32, v89                              ; 4b2ab2a0
	v_cmp_gt_u32_e64 s76, 24, v134                              ; d44c004c 00030c98
	v_lshrrev_b32_e32 v141, 2, v140                             ; 331b1882
	v_and_b32_e32 v140, 3, v140                                 ; 37191883
	v_lshrrev_b32_e32 v144, 2, v143                             ; 33211e82
	v_and_b32_e32 v143, 3, v143                                 ; 371f1e83
	v_lshrrev_b32_e32 v147, 2, v146                             ; 33272482
	v_and_b32_e32 v146, 3, v146                                 ; 37252483
	v_lshrrev_b32_e32 v150, 2, v149                             ; 332d2a82
	v_and_b32_e32 v149, 3, v149                                 ; 372b2a83
	s_and_b32 s76, vcc_lo, s76                                  ; 8b4c4c6a
	v_mul_lo_u32 v141, v141, s18                                ; d72c008d 0000258d
	v_mul_lo_u32 v144, v144, s18                                ; d72c0090 00002590
	v_mul_lo_u32 v147, v147, s18                                ; d72c0093 00002593
	v_mul_lo_u32 v150, v150, s18                                ; d72c0096 00002596
	v_add_lshl_u32 v142, v141, v70, 2                           ; d647008e 020a8d8d
	v_add_lshl_u32 v141, v141, v68, 2                           ; d647008d 020a898d
	v_add_lshl_u32 v145, v144, v77, 2                           ; d6470091 020a9b90
	v_add_lshl_u32 v144, v144, v75, 2                           ; d6470090 020a9790
	v_add_lshl_u32 v148, v147, v85, 2                           ; d6470094 020aab93
	v_add_lshl_u32 v147, v147, v83, 2                           ; d6470093 020aa793
	v_add_lshl_u32 v142, v142, v140, 3                          ; d647008e 020f198e
	v_add_lshl_u32 v141, v141, v140, 3                          ; d647008d 020f198d
	v_add_lshl_u32 v145, v145, v143, 3                          ; d6470091 020f1f91
	v_add_lshl_u32 v151, v150, v93, 2                           ; d6470097 020abb96
	v_add_lshl_u32 v150, v150, v91, 2                           ; d6470096 020ab796
	v_add_lshl_u32 v144, v144, v143, 3                          ; d6470090 020f1f90
	v_add_lshl_u32 v148, v148, v146, 3                          ; d6470094 020f2594
	v_add_lshl_u32 v147, v147, v146, 3                          ; d6470093 020f2593
	v_add_lshl_u32 v151, v151, v149, 3                          ; d6470097 020f2b97
	v_add_lshl_u32 v150, v150, v149, 3                          ; d6470096 020f2b96
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[48:49], v142, s[24:27], 0 offen           ; e0540000 8046308e
	buffer_load_b64 v[50:51], v141, s[24:27], 0 offen           ; e0540000 8046328d
	buffer_load_b64 v[52:53], v145, s[24:27], 0 offen           ; e0540000 80463491
	buffer_load_b64 v[54:55], v144, s[24:27], 0 offen           ; e0540000 80463690
	buffer_load_b64 v[56:57], v148, s[24:27], 0 offen           ; e0540000 80463894
	buffer_load_b64 v[58:59], v147, s[24:27], 0 offen           ; e0540000 80463a93
	buffer_load_b64 v[60:61], v151, s[24:27], 0 offen           ; e0540000 80463c97
	buffer_load_b64 v[62:63], v150, s[24:27], 0 offen           ; e0540000 80463e96
	v_add_nc_u32_e32 v156, 16, v11                              ; 4b381690
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v157, v156, s15                                ; d72d009d 00001f9c
	v_lshrrev_b32_e32 v157, 2, v157                             ; 333b3a82
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_mul_lo_u32 v158, 6, v157                                  ; d72c009e 00033a86
	v_mul_hi_u32 v159, v157, s15                                ; d72d009f 00001f9d
	v_sub_nc_u32_e32 v156, v156, v158                           ; 4d393d9c
	v_lshrrev_b32_e32 v159, 1, v159                             ; 333f3e81
	v_lshlrev_b32_e32 v161, 2, v156                             ; 31433882
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_lshl_add_u32 v160, v159, 1, v159                          ; d64600a0 067d039f
	v_add_nc_u32_e32 v159, v5, v159                             ; 4b3f3f05
	v_cmp_gt_u32_e64 s78, 24, v161                              ; d44c004e 00034298
	v_dual_mov_b32 v152, 0xffff :: v_dual_add_nc_u32 v163, 2, v161 ; ca2000ff 98a34282 0000ffff
	v_add_nc_u32_e32 v162, 1, v161                              ; 4b454281
	v_sub_nc_u32_e32 v160, v157, v160                           ; 4d41419d
	v_cmp_gt_u32_e64 s77, s9, v159                              ; d44c004d 00033e09
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_1) ; bf8700d4
	v_cmp_gt_u32_e64 s80, 24, v163                              ; d44c0050 00034698
	v_cndmask_b32_e64 v153, 0, v152, s20                        ; d5010099 00533080
	v_cndmask_b32_e64 v155, 0, v152, s22                        ; d501009b 005b3080
	v_cndmask_b32_e64 v154, 0, v152, s19                        ; d501009a 004f3080
	v_add_nc_u32_e32 v160, v3, v160                             ; 4b414103
	v_cmp_gt_u32_e32 vcc_lo, s8, v160                           ; 7c994008
	s_and_b32 s77, s77, vcc_lo                                  ; 8b4d6a4d
	v_cmp_gt_u32_e32 vcc_lo, 9, v157                            ; 7c993a89
	s_and_b32 vcc_lo, s77, vcc_lo                               ; 8b6a6a4d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v165, 0, v159 :: v_dual_cndmask_b32 v166, 0, v156 ; ca533e80 a5a73880
	v_dual_cndmask_b32 v164, 0, v160 :: v_dual_add_nc_u32 v161, 3, v161 ; ca614080 a4a14283
	image_load v[78:79], v[164:166], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00084ea4
	v_cmp_gt_u32_e64 s79, 24, v162                              ; d44c004f 00034498
	v_add_nc_u32_e32 v172, 17, v11                              ; 4b581691
	v_lshl_or_b32 v153, v153, 16, v154                          ; d6560099 06692199
	s_and_b32 s78, vcc_lo, s78                                  ; 8b4e4e6a
	v_cmp_gt_u32_e64 s81, 24, v161                              ; d44c0051 00034298
	s_and_b32 s79, vcc_lo, s79                                  ; 8b4f4f6a
	s_and_b32 s80, vcc_lo, s80                                  ; 8b50506a
	v_mul_hi_u32 v173, v172, s15                                ; d72d00ad 00001fac
	v_cndmask_b32_e64 v167, 0, v152, s21                        ; d50100a7 00573080
	s_and_b32 s81, vcc_lo, s81                                  ; 8b51516a
	v_cndmask_b32_e64 v168, 0, v152, s31                        ; d50100a8 007f3080
	v_cndmask_b32_e64 v169, 0, v152, s30                        ; d50100a9 007b3080
	v_cndmask_b32_e64 v170, 0, v152, s41                        ; d50100aa 00a73080
	v_cndmask_b32_e64 v171, 0, v152, s40                        ; d50100ab 00a33080
	v_lshl_or_b32 v155, v155, 16, v167                          ; d656009b 069d219b
	v_lshrrev_b32_e32 v173, 2, v173                             ; 335b5a82
	v_lshl_or_b32 v168, v168, 16, v169                          ; d65600a8 06a521a8
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_mul_lo_u32 v174, 6, v173                                  ; d72c00ae 00035a86
	v_mul_hi_u32 v175, v173, s15                                ; d72d00af 00001fad
	v_sub_nc_u32_e32 v172, v172, v174                           ; 4d595dac
	v_lshrrev_b32_e32 v175, 1, v175                             ; 335f5e81
	v_lshlrev_b32_e32 v177, 2, v172                             ; 31635882
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_lshl_add_u32 v176, v175, 1, v175                          ; d64600b0 06bd03af
	v_add_nc_u32_e32 v175, v5, v175                             ; 4b5f5f05
	v_add_nc_u32_e32 v178, 1, v177                              ; 4b656281
	v_add_nc_u32_e32 v179, 2, v177                              ; 4b676282
	v_cmp_gt_u32_e64 s83, 24, v177                              ; d44c0053 00036298
	v_sub_nc_u32_e32 v176, v173, v176                           ; 4d6161ad
	v_cmp_gt_u32_e64 s82, s9, v175                              ; d44c0052 00035e09
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v176, v3, v176                             ; 4b616103
	v_cmp_gt_u32_e32 vcc_lo, s8, v176                           ; 7c996008
	s_and_b32 s82, s82, vcc_lo                                  ; 8b526a52
	v_cmp_gt_u32_e32 vcc_lo, 9, v173                            ; 7c995a89
	s_and_b32 vcc_lo, s82, vcc_lo                               ; 8b6a6a52
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v181, 0, v175 :: v_dual_cndmask_b32 v182, 0, v172 ; ca535e80 b5b75880
	v_dual_cndmask_b32 v180, 0, v176 :: v_dual_add_nc_u32 v177, 3, v177 ; ca616080 b4b16283
	image_load v[86:87], v[180:182], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000856b4
	v_cmp_gt_u32_e64 s84, 24, v178                              ; d44c0054 00036498
	v_add_nc_u32_e32 v187, 16, v43                              ; 4b765690
	v_cmp_gt_u32_e64 s85, 24, v179                              ; d44c0055 00036698
	s_and_b32 s83, vcc_lo, s83                                  ; 8b53536a
	v_cmp_gt_u32_e64 s86, 24, v177                              ; d44c0056 00036298
	s_and_b32 s84, vcc_lo, s84                                  ; 8b54546a
	v_lshl_or_b32 v170, v170, 16, v171                          ; d65600aa 06ad21aa
	v_mul_hi_u32 v188, v187, s15                                ; d72d00bc 00001fbb
	s_and_b32 s85, vcc_lo, s85                                  ; 8b55556a
	v_cndmask_b32_e64 v183, 0, v152, s45                        ; d50100b7 00b73080
	s_and_b32 s86, vcc_lo, s86                                  ; 8b56566a
	v_cndmask_b32_e64 v184, 0, v152, s44                        ; d50100b8 00b33080
	v_cndmask_b32_e64 v185, 0, v152, s47                        ; d50100b9 00bf3080
	v_cndmask_b32_e64 v186, 0, v152, s46                        ; d50100ba 00bb3080
	v_lshrrev_b32_e32 v188, 2, v188                             ; 33797882
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3) ; bf870194
	v_lshl_or_b32 v183, v183, 16, v184                          ; d65600b7 06e121b7
	v_lshl_or_b32 v185, v185, 16, v186                          ; d65600b9 06e921b9
	v_mul_hi_u32 v190, v188, s15                                ; d72d00be 00001fbc
	v_mul_lo_u32 v189, 6, v188                                  ; d72c00bd 00037886
	v_lshrrev_b32_e32 v190, 1, v190                             ; 337d7c81
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_sub_nc_u32_e32 v187, v187, v189                           ; 4d777bbb
	v_lshl_add_u32 v191, v190, 1, v190                          ; d64600bf 06f903be
	v_add_nc_u32_e32 v190, v37, v190                            ; 4b7d7d25
	v_lshlrev_b32_e32 v192, 2, v187                             ; 31817682
	v_sub_nc_u32_e32 v191, v188, v191                           ; 4d7f7fbc
	v_cmp_gt_u32_e64 s87, s9, v190                              ; d44c0057 00037c09
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c3
	v_cmp_gt_u32_e64 s88, 24, v192                              ; d44c0058 00038098
	v_add_nc_u32_e32 v193, 1, v192                              ; 4b838081
	v_add_nc_u32_e32 v194, 2, v192                              ; 4b858082
	v_add_nc_u32_e32 v191, v36, v191                            ; 4b7f7f24
	v_cmp_gt_u32_e32 vcc_lo, s8, v191                           ; 7c997e08
	s_and_b32 s87, s87, vcc_lo                                  ; 8b576a57
	v_cmp_gt_u32_e32 vcc_lo, 9, v188                            ; 7c997889
	s_and_b32 vcc_lo, s87, vcc_lo                               ; 8b6a6a57
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v195, 0, v191 :: v_dual_add_nc_u32 v192, 3, v192 ; ca617e80 c3c18083
	v_dual_cndmask_b32 v196, 0, v190 :: v_dual_cndmask_b32 v197, 0, v187 ; ca537c80 c4c57680
	image_load v[94:95], v[195:197], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00085ec3
	v_add_nc_u32_e32 v202, 17, v43                              ; 4b945691
	v_cmp_gt_u32_e64 s89, 24, v193                              ; d44c0059 00038298
	v_cmp_gt_u32_e64 s90, 24, v194                              ; d44c005a 00038498
	s_and_b32 s88, vcc_lo, s88                                  ; 8b58586a
	v_cmp_gt_u32_e64 s91, 24, v192                              ; d44c005b 00038098
	v_mul_hi_u32 v203, v202, s15                                ; d72d00cb 00001fca
	s_and_b32 s89, vcc_lo, s89                                  ; 8b59596a
	s_and_b32 s90, vcc_lo, s90                                  ; 8b5a5a6a
	s_and_b32 s91, vcc_lo, s91                                  ; 8b5b5b6a
	v_cndmask_b32_e64 v198, 0, v152, s50                        ; d50100c6 00cb3080
	v_cndmask_b32_e64 v199, 0, v152, s49                        ; d50100c7 00c73080
	v_cndmask_b32_e64 v200, 0, v152, s52                        ; d50100c8 00d33080
	v_cndmask_b32_e64 v201, 0, v152, s51                        ; d50100c9 00cf3080
	v_lshrrev_b32_e32 v203, 2, v203                             ; 33979682
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3) ; bf870194
	v_lshl_or_b32 v198, v198, 16, v199                          ; d65600c6 071d21c6
	v_lshl_or_b32 v200, v200, 16, v201                          ; d65600c8 072521c8
	v_mul_hi_u32 v205, v203, s15                                ; d72d00cd 00001fcb
	v_mul_lo_u32 v204, 6, v203                                  ; d72c00cc 00039686
	v_lshrrev_b32_e32 v205, 1, v205                             ; 339b9a81
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_sub_nc_u32_e32 v202, v202, v204                           ; 4d9599ca
	v_lshl_add_u32 v206, v205, 1, v205                          ; d64600ce 073503cd
	v_add_nc_u32_e32 v205, v37, v205                            ; 4b9b9b25
	v_lshlrev_b32_e32 v207, 2, v202                             ; 319f9482
	v_sub_nc_u32_e32 v206, v203, v206                           ; 4d9d9dcb
	v_cmp_gt_u32_e64 s92, s9, v205                              ; d44c005c 00039a09
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c3
	v_cmp_gt_u32_e64 s93, 24, v207                              ; d44c005d 00039e98
	v_add_nc_u32_e32 v209, 2, v207                              ; 4ba39e82
	v_add_nc_u32_e32 v208, 1, v207                              ; 4ba19e81
	v_add_nc_u32_e32 v206, v36, v206                            ; 4b9d9d24
	v_cmp_gt_u32_e32 vcc_lo, s8, v206                           ; 7c999c08
	s_and_b32 s92, s92, vcc_lo                                  ; 8b5c6a5c
	v_cmp_gt_u32_e32 vcc_lo, 9, v203                            ; 7c999689
	s_and_b32 vcc_lo, s92, vcc_lo                               ; 8b6a6a5c
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c9
	v_dual_cndmask_b32 v211, 0, v205 :: v_dual_cndmask_b32 v212, 0, v202 ; ca539a80 d3d59480
	v_dual_cndmask_b32 v210, 0, v206 :: v_dual_add_nc_u32 v207, 3, v207 ; ca619c80 d2cf9e83
	image_load v[96:97], v[210:212], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000860d2
	v_add_nc_u32_e32 v213, 64, v66                              ; 4baa84c0
	v_lshrrev_b32_e32 v214, 2, v213                             ; 33adaa82
	v_cmp_gt_u32_e64 s95, 24, v209                              ; d44c005f 0003a298
	v_and_b32_e32 v213, 3, v213                                 ; 37abaa83
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_mul_lo_u32 v214, v214, s18                                ; d72c00d6 000025d6
	v_add_lshl_u32 v215, v214, v70, 2                           ; d64700d7 020a8dd6
	v_add_lshl_u32 v214, v214, v68, 2                           ; d64700d6 020a89d6
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c2
	v_add_lshl_u32 v215, v215, v213, 3                          ; d64700d7 020fabd7
	v_add_lshl_u32 v214, v214, v213, 3                          ; d64700d6 020fabd6
	v_cmp_gt_u32_e64 s94, 24, v208                              ; d44c005e 0003a098
	v_add_nc_u32_e32 v216, 64, v73                              ; 4bb092c0
	v_lshrrev_b32_e32 v217, 2, v216                             ; 33b3b082
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_and_b32_e32 v216, 3, v216                                 ; 37b1b083
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_mul_lo_u32 v217, v217, s18                                ; d72c00d9 000025d9
	v_add_lshl_u32 v218, v217, v77, 2                           ; d64700da 020a9bd9
	v_add_lshl_u32 v217, v217, v75, 2                           ; d64700d9 020a97d9
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c2
	v_add_lshl_u32 v218, v218, v216, 3                          ; d64700da 020fb1da
	v_add_lshl_u32 v217, v217, v216, 3                          ; d64700d9 020fb1d9
	s_and_b32 s93, vcc_lo, s93                                  ; 8b5d5d6a
	v_add_nc_u32_e32 v219, 64, v81                              ; 4bb6a2c0
	v_lshrrev_b32_e32 v220, 2, v219                             ; 33b9b682
	v_cmp_gt_u32_e64 s96, 24, v207                              ; d44c0060 00039e98
	v_and_b32_e32 v219, 3, v219                                 ; 37b7b683
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_mul_lo_u32 v220, v220, s18                                ; d72c00dc 000025dc
	v_add_lshl_u32 v221, v220, v85, 2                           ; d64700dd 020aabdc
	v_add_lshl_u32 v220, v220, v83, 2                           ; d64700dc 020aa7dc
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c2
	v_add_lshl_u32 v221, v221, v219, 3                          ; d64700dd 020fb7dd
	v_add_lshl_u32 v220, v220, v219, 3                          ; d64700dc 020fb7dc
	s_and_b32 s94, vcc_lo, s94                                  ; 8b5e5e6a
	v_add_nc_u32_e32 v222, 64, v89                              ; 4bbcb2c0
	v_lshrrev_b32_e32 v223, 2, v222                             ; 33bfbc82
	s_and_b32 s95, vcc_lo, s95                                  ; 8b5f5f6a
	v_and_b32_e32 v222, 3, v222                                 ; 37bdbc83
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v223, v223, s18                                ; d72c00df 000025df
	v_add_lshl_u32 v224, v223, v93, 2                           ; d64700e0 020abbdf
	v_add_lshl_u32 v223, v223, v91, 2                           ; d64700df 020ab7df
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v224, v224, v222, 3                          ; d64700e0 020fbde0
	v_add_lshl_u32 v223, v223, v222, 3                          ; d64700df 020fbddf
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[100:101], v215, s[24:27], 0 offen         ; e0540000 804664d7
	buffer_load_b64 v[102:103], v214, s[24:27], 0 offen         ; e0540000 804666d6
	buffer_load_b64 v[104:105], v218, s[24:27], 0 offen         ; e0540000 804668da
	buffer_load_b64 v[106:107], v217, s[24:27], 0 offen         ; e0540000 80466ad9
	buffer_load_b64 v[108:109], v221, s[24:27], 0 offen         ; e0540000 80466cdd
	buffer_load_b64 v[110:111], v220, s[24:27], 0 offen         ; e0540000 80466edc
	buffer_load_b64 v[112:113], v224, s[24:27], 0 offen         ; e0540000 804670e0
	buffer_load_b64 v[114:115], v223, s[24:27], 0 offen         ; e0540000 804672df
	s_and_b32 s96, vcc_lo, s96                                  ; 8b60606a
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v116, v6, v153                                ; 36e93306
	v_and_b32_e32 v117, v7, v155                                ; 36eb3707
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_mad_u32_u24 v35, 5, v35, v34                              ; d60b0023 048a4685
	v_mad_u32_u24 v65, 9, v66, v65                              ; d60b0041 05068489
	v_mad_u32_u24 v80, 9, v81, v80                              ; d60b0050 0542a289
	v_mad_u32_u24 v33, 9, v73, v33                              ; d60b0021 04869289
	v_mad_u32_u24 v88, 9, v89, v88                              ; d60b0058 0562b289
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v118, v8, v168                                ; 36ed5108
	v_and_b32_e32 v119, v9, v170                                ; 36ef5509
	v_lshlrev_b32_e32 v35, 4, v35                               ; 30464684
	v_lshlrev_b32_e32 v65, 4, v65                               ; 30828284
	v_lshlrev_b32_e32 v80, 4, v80                               ; 30a0a084
	v_lshlrev_b32_e32 v33, 4, v33                               ; 30424284
	v_lshlrev_b32_e32 v88, 4, v88                               ; 30b0b084
	ds_store_b128 v2, v[116:119]                                ; db7c0000 00007402
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v116, v12, v183                               ; 36e96f0c
	v_and_b32_e32 v117, v13, v185                               ; 36eb730d
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v118, v14, v198                               ; 36ed8d0e
	v_and_b32_e32 v119, v15, v200                               ; 36ef910f
	v_cndmask_b32_e64 v225, 0, v152, s59                        ; d50100e1 00ef3080
	v_cndmask_b32_e64 v226, 0, v152, s58                        ; d50100e2 00eb3080
	v_cndmask_b32_e64 v227, 0, v152, s61                        ; d50100e3 00f73080
	v_cndmask_b32_e64 v228, 0, v152, s60                        ; d50100e4 00f33080
	v_cndmask_b32_e64 v229, 0, v152, s64                        ; d50100e5 01033080
	v_cndmask_b32_e64 v230, 0, v152, s63                        ; d50100e6 00ff3080
	v_cndmask_b32_e64 v231, 0, v152, s66                        ; d50100e7 010b3080
	v_cndmask_b32_e64 v232, 0, v152, s65                        ; d50100e8 01073080
	v_cndmask_b32_e64 v233, 0, v152, s69                        ; d50100e9 01173080
	v_cndmask_b32_e64 v234, 0, v152, s68                        ; d50100ea 01133080
	v_cndmask_b32_e64 v235, 0, v152, s71                        ; d50100eb 011f3080
	v_cndmask_b32_e64 v236, 0, v152, s70                        ; d50100ec 011b3080
	v_cndmask_b32_e64 v237, 0, v152, s74                        ; d50100ed 012b3080
	v_cndmask_b32_e64 v238, 0, v152, s73                        ; d50100ee 01273080
	v_lshl_or_b32 v225, v225, 16, v226                          ; d65600e1 078921e1
	v_cndmask_b32_e64 v239, 0, v152, s76                        ; d50100ef 01333080
	v_lshl_or_b32 v227, v227, 16, v228                          ; d65600e3 079121e3
	v_cndmask_b32_e64 v240, 0, v152, s75                        ; d50100f0 012f3080
	v_lshl_or_b32 v229, v229, 16, v230                          ; d65600e5 079921e5
	v_lshl_or_b32 v231, v231, 16, v232                          ; d65600e7 07a121e7
	v_lshl_or_b32 v233, v233, 16, v234                          ; d65600e9 07a921e9
	v_lshl_or_b32 v235, v235, 16, v236                          ; d65600eb 07b121eb
	v_lshl_or_b32 v237, v237, 16, v238                          ; d65600ed 07b921ed
	v_lshl_or_b32 v239, v239, 16, v240                          ; d65600ef 07c121ef
	ds_store_b128 v35, v[116:119]                               ; db7c0000 00007423
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v65, v[16:19] offset:5120                     ; db7c1400 00001041
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v33, v[20:23] offset:5120                     ; db7c1400 00001421
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v80, v[24:27] offset:5120                     ; db7c1400 00001850
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v88, v[28:31] offset:5120                     ; db7c1400 00001c58
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_mbcnt_lo_u32_b32 v241, -1, 0                              ; d71f00f1 000100c1
	s_bfe_u32 s97, s13, 0x40015                                 ; 9361ff0d 00040015
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	s_mul_i32 s98, s97, 0xa00                                   ; 9662ff61 00000a00
	v_and_b32_e32 v242, 15, v241                                ; 37e5e28f
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_lshlrev_b32_e32 v244, 1, v242                             ; 31e9e481
	v_mad_u32_u24 v243, 0x50, v242, s98                         ; d60b00f3 018be4ff 00000050
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_lshr_b32 s99, s13, 3                                      ; 8563830d
	v_lshl_add_u32 v245, s99, 4, v244                           ; d64600f5 07d10863
	ds_load_b64 v[16:17], v243                                  ; d9d80000 100000f3
	ds_load_b64 v[18:19], v243 offset:8                         ; d9d80008 120000f3
	ds_load_b64 v[20:21], v243 offset:16                        ; d9d80010 140000f3
	ds_load_b64 v[22:23], v243 offset:24                        ; d9d80018 160000f3
	ds_load_b64 v[24:25], v243 offset:1280                      ; d9d80500 180000f3
	ds_load_b64 v[26:27], v243 offset:1288                      ; d9d80508 1a0000f3
	ds_load_b64 v[28:29], v243 offset:1296                      ; d9d80510 1c0000f3
	ds_load_b64 v[30:31], v243 offset:1304                      ; d9d80518 1e0000f3
	ds_load_u16_d16 v120, v245 offset:5120                      ; da981400 780000f5
	ds_load_u16_d16_hi v120, v245 offset:5264                   ; da9c1490 780000f5
	ds_load_u16_d16 v121, v245 offset:5408                      ; da981520 790000f5
	ds_load_u16_d16_hi v121, v245 offset:5552                   ; da9c15b0 790000f5
	ds_load_u16_d16 v122, v245 offset:5696                      ; da981640 7a0000f5
	ds_load_u16_d16_hi v122, v245 offset:5840                   ; da9c16d0 7a0000f5
	ds_load_u16_d16 v123, v245 offset:5984                      ; da981760 7b0000f5
	ds_load_u16_d16_hi v123, v245 offset:6128                   ; da9c17f0 7b0000f5
	ds_load_u16_d16 v124, v245 offset:6272                      ; da981880 7c0000f5
	ds_load_u16_d16_hi v124, v245 offset:6416                   ; da9c1910 7c0000f5
	ds_load_u16_d16 v125, v245 offset:6560                      ; da9819a0 7d0000f5
	ds_load_u16_d16_hi v125, v245 offset:6704                   ; da9c1a30 7d0000f5
	ds_load_u16_d16 v126, v245 offset:6848                      ; da981ac0 7e0000f5
	ds_load_u16_d16_hi v126, v245 offset:6992                   ; da9c1b50 7e0000f5
	ds_load_u16_d16 v127, v245 offset:7136                      ; da981be0 7f0000f5
	ds_load_u16_d16_hi v127, v245 offset:7280                   ; da9c1c70 7f0000f5
	s_add_u32 s100, s13, 16                                     ; 8064900d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_lshr_b32 s101, s100, 3                                    ; 85658364
	v_lshl_add_u32 v244, s101, 4, v244                          ; d64600f4 07d10865
	ds_load_u16_d16 v128, v244 offset:5120                      ; da981400 800000f4
	ds_load_u16_d16_hi v128, v244 offset:5264                   ; da9c1490 800000f4
	ds_load_u16_d16 v129, v244 offset:5408                      ; da981520 810000f4
	ds_load_u16_d16_hi v129, v244 offset:5552                   ; da9c15b0 810000f4
	ds_load_u16_d16 v130, v244 offset:5696                      ; da981640 820000f4
	ds_load_u16_d16_hi v130, v244 offset:5840                   ; da9c16d0 820000f4
	ds_load_u16_d16 v131, v244 offset:5984                      ; da981760 830000f4
	ds_load_u16_d16_hi v131, v244 offset:6128                   ; da9c17f0 830000f4
	ds_load_u16_d16 v132, v244 offset:6272                      ; da981880 840000f4
	ds_load_u16_d16_hi v132, v244 offset:6416                   ; da9c1910 840000f4
	ds_load_u16_d16 v133, v244 offset:6560                      ; da9819a0 850000f4
	ds_load_u16_d16_hi v133, v244 offset:6704                   ; da9c1a30 850000f4
	ds_load_u16_d16 v134, v244 offset:6848                      ; da981ac0 860000f4
	ds_load_u16_d16_hi v134, v244 offset:6992                   ; da9c1b50 860000f4
	ds_load_u16_d16 v135, v244 offset:7136                      ; da981be0 870000f4
	ds_load_u16_d16_hi v135, v244 offset:7280                   ; da9c1c70 870000f4
	ds_load_b64 v[136:137], v243 offset:32                      ; d9d80020 880000f3
	ds_load_b64 v[138:139], v243 offset:40                      ; d9d80028 8a0000f3
	ds_load_b64 v[140:141], v243 offset:48                      ; d9d80030 8c0000f3
	ds_load_b64 v[142:143], v243 offset:56                      ; d9d80038 8e0000f3
	ds_load_b64 v[144:145], v243 offset:1312                    ; d9d80520 900000f3
	ds_load_b64 v[146:147], v243 offset:1320                    ; d9d80528 920000f3
	ds_load_b64 v[148:149], v243 offset:1328                    ; d9d80530 940000f3
	ds_load_b64 v[150:151], v243 offset:1336                    ; d9d80538 960000f3
	v_add_nc_u32_e32 v246, 24, v11                              ; 4bec1698
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v247, v246, s15                                ; d72d00f7 00001ff6
	v_lshrrev_b32_e32 v247, 2, v247                             ; 33efee82
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_mul_hi_u32 v249, v247, s15                                ; d72d00f9 00001ff7
	v_mul_lo_u32 v248, 6, v247                                  ; d72c00f8 0003ee86
	v_lshrrev_b32_e32 v249, 1, v249                             ; 33f3f281
	v_sub_nc_u32_e32 v246, v246, v248                           ; 4dedf1f6
	v_lshl_add_u32 v250, v249, 1, v249                          ; d64600fa 07e503f9
	v_add_nc_u32_e32 v249, v5, v249                             ; 4bf3f305
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_lshlrev_b32_e32 v251, 2, v246                             ; 31f7ec82
	v_sub_nc_u32_e32 v250, v247, v250                           ; 4df5f5f7
	v_cmp_gt_u32_e64 s102, s9, v249                             ; d44c0066 0003f209
	v_cmp_gt_u32_e64 s103, 24, v251                             ; d44c0067 0003f698
	v_add_nc_u32_e32 v253, 2, v251                              ; 4bfbf682
	v_add_nc_u32_e32 v252, 1, v251                              ; 4bf9f681
	v_add_nc_u32_e32 v250, v3, v250                             ; 4bf5f503
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v250                           ; 7c99f408
	s_and_b32 s102, s102, vcc_lo                                ; 8b666a66
	v_cmp_gt_u32_e32 vcc_lo, 9, v247                            ; 7c99ee89
	s_and_b32 vcc_lo, s102, vcc_lo                              ; 8b6a6a66
	v_dual_cndmask_b32 v6, 0, v250 :: v_dual_add_nc_u32 v251, 3, v251 ; ca61f480 06fbf683
	v_dual_cndmask_b32 v7, 0, v249 :: v_dual_cndmask_b32 v8, 0, v246 ; ca53f280 0709ec80
	image_load v[6:7], v[6:8], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080606
	ds_load_u16_d16 v160, v245 offset:7424                      ; da981d00 a00000f5
	ds_load_u16_d16_hi v160, v245 offset:7568                   ; da9c1d90 a00000f5
	ds_load_u16_d16 v161, v245 offset:7712                      ; da981e20 a10000f5
	ds_load_u16_d16_hi v161, v245 offset:7856                   ; da9c1eb0 a10000f5
	ds_load_u16_d16 v162, v245 offset:8000                      ; da981f40 a20000f5
	ds_load_u16_d16_hi v162, v245 offset:8144                   ; da9c1fd0 a20000f5
	ds_load_u16_d16 v163, v245 offset:8288                      ; da982060 a30000f5
	v_cmp_gt_u32_e64 s105, 24, v253                             ; d44c0069 0003fa98
	v_cmp_gt_u32_e64 s104, 24, v252                             ; d44c0068 0003f898
	s_and_b32 s103, vcc_lo, s103                                ; 8b67676a
	v_add_nc_u32_e32 v9, 25, v11                                ; 4a121699
	v_cmp_gt_u32_e64 vcc_hi, 24, v251                           ; d44c006b 0003f698
	s_and_b32 s104, vcc_lo, s104                                ; 8b68686a
	s_and_b32 s105, vcc_lo, s105                                ; 8b69696a
	v_mul_hi_u32 v10, v9, s15                                   ; d72d000a 00001f09
	s_and_b32 vcc_hi, vcc_lo, vcc_hi                            ; 8b6b6b6a
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v10, 2, v10                               ; 32141482
	v_mul_hi_u32 v13, v10, s15                                  ; d72d000d 00001f0a
	v_mul_lo_u32 v12, 6, v10                                    ; d72c000c 00021486
	v_lshrrev_b32_e32 v13, 1, v13                               ; 321a1a81
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_sub_nc_u32_e32 v9, v9, v12                                ; 4c121909
	v_lshl_add_u32 v14, v13, 1, v13                             ; d646000e 0435030d
	v_add_nc_u32_e32 v13, v5, v13                               ; 4a1a1b05
	v_lshlrev_b32_e32 v15, 2, v9                                ; 301e1282
	v_sub_nc_u32_e32 v14, v10, v14                              ; 4c1c1d0a
	v_cmp_gt_u32_e64 s0, s9, v13                                ; d44c0000 00021a09
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c3
	v_add_nc_u32_e32 v34, 2, v15                                ; 4a441e82
	v_cmp_gt_u32_e64 s1, 24, v15                                ; d44c0001 00021e98
	v_add_nc_u32_e32 v32, 1, v15                                ; 4a401e81
	v_add_nc_u32_e32 v14, v3, v14                               ; 4a1c1d03
	v_cmp_gt_u32_e32 vcc_lo, s8, v14                            ; 7c981c08
	s_and_b32 s0, s0, vcc_lo                                    ; 8b006a00
	v_cmp_gt_u32_e32 vcc_lo, 9, v10                             ; 7c981489
	s_and_b32 vcc_lo, s0, vcc_lo                                ; 8b6a6a00
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v116, 0, v14 :: v_dual_cndmask_b32 v117, 0, v13 ; ca521c80 74741a80
	v_dual_cndmask_b32 v118, 0, v9 :: v_dual_add_nc_u32 v15, 3, v15 ; ca601280 760e1e83
	image_load v[8:9], v[116:118], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080874
	ds_load_u16_d16_hi v163, v245 offset:8432                   ; da9c20f0 a30000f5
	ds_load_u16_d16 v164, v245 offset:8576                      ; da982180 a40000f5
	ds_load_u16_d16_hi v164, v245 offset:8720                   ; da9c2210 a40000f5
	ds_load_u16_d16 v165, v245 offset:8864                      ; da9822a0 a50000f5
	ds_load_u16_d16_hi v165, v245 offset:9008                   ; da9c2330 a50000f5
	ds_load_u16_d16 v166, v245 offset:9152                      ; da9823c0 a60000f5
	ds_load_u16_d16_hi v166, v245 offset:9296                   ; da9c2450 a60000f5
	v_cmp_gt_u32_e64 s5, 24, v34                                ; d44c0005 00024498
	v_cmp_gt_u32_e64 s4, 24, v32                                ; d44c0004 00024098
	s_and_b32 s1, vcc_lo, s1                                    ; 8b01016a
	v_add_nc_u32_e32 v119, 24, v43                              ; 4aee5698
	v_cmp_gt_u32_e64 s6, 24, v15                                ; d44c0006 00021e98
	s_and_b32 s4, vcc_lo, s4                                    ; 8b04046a
	s_and_b32 s5, vcc_lo, s5                                    ; 8b05056a
	v_mul_hi_u32 v153, v119, s15                                ; d72d0099 00001f77
	s_and_b32 s6, vcc_lo, s6                                    ; 8b06066a
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v153, 2, v153                             ; 33333282
	v_mul_lo_u32 v154, 6, v153                                  ; d72c009a 00033286
	v_mul_hi_u32 v155, v153, s15                                ; d72d009b 00001f99
	v_sub_nc_u32_e32 v119, v119, v154                           ; 4cef3577
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v155, 1, v155                             ; 33373681
	v_lshlrev_b32_e32 v157, 2, v119                             ; 313aee82
	v_lshl_add_u32 v156, v155, 1, v155                          ; d646009c 066d039b
	v_add_nc_u32_e32 v155, v37, v155                            ; 4b373725
	v_add_nc_u32_e32 v158, 1, v157                              ; 4b3d3a81
	v_add_nc_u32_e32 v159, 2, v157                              ; 4b3f3a82
	v_cmp_gt_u32_e64 s14, 24, v157                              ; d44c000e 00033a98
	v_add_nc_u32_e32 v157, 3, v157                              ; 4b3b3a83
	v_sub_nc_u32_e32 v156, v153, v156                           ; 4d393999
	v_cmp_gt_u32_e64 s12, s9, v155                              ; d44c000c 00033609
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v156, v36, v156                            ; 4b393924
	v_cmp_gt_u32_e32 vcc_lo, s8, v156                           ; 7c993808
	s_and_b32 s12, s12, vcc_lo                                  ; 8b0c6a0c
	v_cmp_gt_u32_e32 vcc_lo, 9, v153                            ; 7c993289
	s_and_b32 vcc_lo, s12, vcc_lo                               ; 8b6a6a0c
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v167, 0, v156 :: v_dual_cndmask_b32 v168, 0, v155 ; ca533880 a7a93680
	v_cndmask_b32_e32 v169, 0, v119, vcc_lo                     ; 0352ee80
	image_load v[12:13], v[167:169], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080ca7
	ds_load_u16_d16 v167, v245 offset:9440                      ; da9824e0 a70000f5
	ds_load_u16_d16_hi v167, v245 offset:9584                   ; da9c2570 a70000f5
	ds_load_u16_d16 v168, v244 offset:7424                      ; da981d00 a80000f4
	ds_load_u16_d16_hi v168, v244 offset:7568                   ; da9c1d90 a80000f4
	ds_load_u16_d16 v169, v244 offset:7712                      ; da981e20 a90000f4
	ds_load_u16_d16_hi v169, v244 offset:7856                   ; da9c1eb0 a90000f4
	ds_load_u16_d16 v170, v244 offset:8000                      ; da981f40 aa0000f4
	v_cmp_gt_u32_e64 s19, 24, v158                              ; d44c0013 00033c98
	v_cmp_gt_u32_e64 s20, 24, v159                              ; d44c0014 00033e98
	v_cmp_gt_u32_e64 s21, 24, v157                              ; d44c0015 00033a98
	s_and_b32 s14, vcc_lo, s14                                  ; 8b0e0e6a
	v_add_nc_u32_e32 v171, 25, v43                              ; 4b565699
	s_and_b32 s19, vcc_lo, s19                                  ; 8b13136a
	s_and_b32 s20, vcc_lo, s20                                  ; 8b14146a
	s_and_b32 s21, vcc_lo, s21                                  ; 8b15156a
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v172, v171, s15                                ; d72d00ac 00001fab
	v_lshrrev_b32_e32 v172, 2, v172                             ; 33595882
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_mul_lo_u32 v173, 6, v172                                  ; d72c00ad 00035886
	v_mul_hi_u32 v174, v172, s15                                ; d72d00ae 00001fac
	v_sub_nc_u32_e32 v171, v171, v173                           ; 4d575bab
	v_lshrrev_b32_e32 v174, 1, v174                             ; 335d5c81
	v_lshlrev_b32_e32 v176, 2, v171                             ; 31615682
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_lshl_add_u32 v175, v174, 1, v174                          ; d64600af 06b903ae
	v_add_nc_u32_e32 v174, v37, v174                            ; 4b5d5d25
	v_cmp_gt_u32_e64 s23, 24, v176                              ; d44c0017 00036098
	v_add_nc_u32_e32 v177, 1, v176                              ; 4b636081
	v_add_nc_u32_e32 v178, 2, v176                              ; 4b656082
	v_sub_nc_u32_e32 v175, v172, v175                           ; 4d5f5fac
	v_cmp_gt_u32_e64 s22, s9, v174                              ; d44c0016 00035c09
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v175, v36, v175                            ; 4b5f5f24
	v_cmp_gt_u32_e32 vcc_lo, s8, v175                           ; 7c995e08
	s_and_b32 s22, s22, vcc_lo                                  ; 8b166a16
	v_cmp_gt_u32_e32 vcc_lo, 9, v172                            ; 7c995889
	s_and_b32 vcc_lo, s22, vcc_lo                               ; 8b6a6a16
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d9
	v_dual_cndmask_b32 v180, 0, v174 :: v_dual_cndmask_b32 v181, 0, v171 ; ca535c80 b4b55680
	v_dual_cndmask_b32 v179, 0, v175 :: v_dual_add_nc_u32 v176, 3, v176 ; ca615e80 b3b16083
	image_load v[14:15], v[179:181], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080eb3
	ds_load_u16_d16_hi v170, v244 offset:8144                   ; da9c1fd0 aa0000f4
	s_movk_i32 s31, 0x60                                        ; b01f0060
	v_add_nc_u32_e32 v182, s31, v66                             ; 4b6c841f
	v_cmp_gt_u32_e64 s28, 24, v177                              ; d44c001c 00036298
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v183, 2, v182                             ; 336f6c82
	v_and_b32_e32 v182, 3, v182                                 ; 376d6c83
	v_mul_lo_u32 v183, v183, s18                                ; d72c00b7 000025b7
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v184, v183, v70, 2                           ; d64700b8 020a8db7
	v_add_lshl_u32 v183, v183, v68, 2                           ; d64700b7 020a89b7
	v_add_lshl_u32 v184, v184, v182, 3                          ; d64700b8 020f6db8
	v_cmp_gt_u32_e64 s29, 24, v178                              ; d44c001d 00036498
	v_add_nc_u32_e32 v185, s31, v73                             ; 4b72921f
	v_add_lshl_u32 v183, v183, v182, 3                          ; d64700b7 020f6db7
	s_and_b32 s23, vcc_lo, s23                                  ; 8b17176a
	v_lshrrev_b32_e32 v186, 2, v185                             ; 33757282
	v_and_b32_e32 v185, 3, v185                                 ; 37737283
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v186, v186, s18                                ; d72c00ba 000025ba
	v_add_lshl_u32 v187, v186, v77, 2                           ; d64700bb 020a9bba
	v_add_lshl_u32 v186, v186, v75, 2                           ; d64700ba 020a97ba
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v187, v187, v185, 3                          ; d64700bb 020f73bb
	v_cmp_gt_u32_e64 s30, 24, v176                              ; d44c001e 00036098
	v_add_nc_u32_e32 v188, s31, v81                             ; 4b78a21f
	v_add_lshl_u32 v186, v186, v185, 3                          ; d64700ba 020f73ba
	s_and_b32 s28, vcc_lo, s28                                  ; 8b1c1c6a
	v_lshrrev_b32_e32 v189, 2, v188                             ; 337b7882
	v_and_b32_e32 v188, 3, v188                                 ; 37797883
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v189, v189, s18                                ; d72c00bd 000025bd
	v_add_lshl_u32 v190, v189, v85, 2                           ; d64700be 020aabbd
	v_add_lshl_u32 v189, v189, v83, 2                           ; d64700bd 020aa7bd
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870152
	v_add_lshl_u32 v190, v190, v188, 3                          ; d64700be 020f79be
	s_and_b32 s29, vcc_lo, s29                                  ; 8b1d1d6a
	v_add_nc_u32_e32 v191, s31, v89                             ; 4b7eb21f
	v_add_lshl_u32 v189, v189, v188, 3                          ; d64700bd 020f79bd
	s_and_b32 s30, vcc_lo, s30                                  ; 8b1e1e6a
	v_lshrrev_b32_e32 v192, 2, v191                             ; 33817e82
	v_and_b32_e32 v191, 3, v191                                 ; 377f7e83
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v192, v192, s18                                ; d72c00c0 000025c0
	v_add_lshl_u32 v193, v192, v93, 2                           ; d64700c1 020abbc0
	v_add_lshl_u32 v192, v192, v91, 2                           ; d64700c0 020ab7c0
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v193, v193, v191, 3                          ; d64700c1 020f7fc1
	v_add_lshl_u32 v192, v192, v191, 3                          ; d64700c0 020f7fc0
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[116:117], v184, s[24:27], 0 offen         ; e0540000 804674b8
	buffer_load_b64 v[118:119], v183, s[24:27], 0 offen         ; e0540000 804676b7
	buffer_load_b64 v[156:157], v187, s[24:27], 0 offen         ; e0540000 80469cbb
	buffer_load_b64 v[158:159], v186, s[24:27], 0 offen         ; e0540000 80469eba
	buffer_load_b64 v[172:173], v190, s[24:27], 0 offen         ; e0540000 8046acbe
	buffer_load_b64 v[174:175], v189, s[24:27], 0 offen         ; e0540000 8046aebd
	buffer_load_b64 v[176:177], v193, s[24:27], 0 offen         ; e0540000 8046b0c1
	buffer_load_b64 v[178:179], v192, s[24:27], 0 offen         ; e0540000 8046b2c0
	ds_load_u16_d16 v171, v244 offset:8288                      ; da982060 ab0000f4
	ds_load_u16_d16_hi v171, v244 offset:8432                   ; da9c20f0 ab0000f4
	ds_load_u16_d16 v188, v244 offset:8576                      ; da982180 bc0000f4
	ds_load_u16_d16_hi v188, v244 offset:8720                   ; da9c2210 bc0000f4
	ds_load_u16_d16 v189, v244 offset:8864                      ; da9822a0 bd0000f4
	ds_load_u16_d16_hi v189, v244 offset:9008                   ; da9c2330 bd0000f4
	ds_load_u16_d16 v190, v244 offset:9152                      ; da9823c0 be0000f4
	ds_load_u16_d16_hi v190, v244 offset:9296                   ; da9c2450 be0000f4
	ds_load_u16_d16 v191, v244 offset:9440                      ; da9824e0 bf0000f4
	ds_load_u16_d16_hi v191, v244 offset:9584                   ; da9c2570 bf0000f4
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[16:23], v[120:127], 0 ; cc4040c0 1a02f110
	v_wmma_f32_16x16x16_f16 v[200:207], v[24:31], v[120:127], 0 ; cc4040c8 1a02f118
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v120, v38, v225                               ; 36f1c326
	v_and_b32_e32 v121, v39, v227                               ; 36f3c727
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v122, v40, v229                               ; 36f5cb28
	v_and_b32_e32 v123, v41, v231                               ; 36f7cf29
	ds_store_b128 v2, v[120:123] offset:2560                    ; db7c0a00 00007802
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[120:127], v[16:23], v[128:135], 0 ; cc404078 1a030110
	v_wmma_f32_16x16x16_f16 v[16:23], v[24:31], v[128:135], 0   ; cc404010 1a030118
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v24, v44, v233                                ; 3631d32c
	v_and_b32_e32 v25, v45, v235                                ; 3633d72d
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v26, v46, v237                                ; 3635db2e
	v_and_b32_e32 v27, v47, v239                                ; 3637df2f
	ds_store_b128 v35, v[24:27] offset:2560                     ; db7c0a00 00001823
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v65, v[48:51] offset:9728                     ; db7c2600 00003041
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v33, v[52:55] offset:9728                     ; db7c2600 00003421
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v80, v[56:59] offset:9728                     ; db7c2600 00003850
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v88, v[60:63] offset:9728                     ; db7c2600 00003c58
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_wmma_f32_16x16x16_f16 v[192:199], v[136:143], v[160:167], v[192:199] ; cc4040c0 1f034188
	v_wmma_f32_16x16x16_f16 v[200:207], v[144:151], v[160:167], v[200:207] ; cc4040c8 1f234190
	v_cndmask_b32_e64 v208, 0, v152, s79                        ; d50100d0 013f3080
	ds_load_b64 v[24:25], v243 offset:2560                      ; d9d80a00 180000f3
	ds_load_b64 v[26:27], v243 offset:2568                      ; d9d80a08 1a0000f3
	ds_load_b64 v[28:29], v243 offset:2576                      ; d9d80a10 1c0000f3
	ds_load_b64 v[30:31], v243 offset:2584                      ; d9d80a18 1e0000f3
	ds_load_b64 v[48:49], v243 offset:3840                      ; d9d80f00 300000f3
	ds_load_b64 v[50:51], v243 offset:3848                      ; d9d80f08 320000f3
	ds_load_b64 v[52:53], v243 offset:3856                      ; d9d80f10 340000f3
	ds_load_b64 v[54:55], v243 offset:3864                      ; d9d80f18 360000f3
	ds_load_u16_d16 v56, v245 offset:9728                       ; da982600 380000f5
	ds_load_u16_d16_hi v56, v245 offset:9872                    ; da9c2690 380000f5
	ds_load_u16_d16 v57, v245 offset:10016                      ; da982720 390000f5
	ds_load_u16_d16_hi v57, v245 offset:10160                   ; da9c27b0 390000f5
	ds_load_u16_d16 v58, v245 offset:10304                      ; da982840 3a0000f5
	ds_load_u16_d16_hi v58, v245 offset:10448                   ; da9c28d0 3a0000f5
	ds_load_u16_d16 v59, v245 offset:10592                      ; da982960 3b0000f5
	ds_load_u16_d16_hi v59, v245 offset:10736                   ; da9c29f0 3b0000f5
	ds_load_u16_d16 v60, v245 offset:10880                      ; da982a80 3c0000f5
	ds_load_u16_d16_hi v60, v245 offset:11024                   ; da9c2b10 3c0000f5
	ds_load_u16_d16 v61, v245 offset:11168                      ; da982ba0 3d0000f5
	ds_load_u16_d16_hi v61, v245 offset:11312                   ; da9c2c30 3d0000f5
	ds_load_u16_d16 v62, v245 offset:11456                      ; da982cc0 3e0000f5
	ds_load_u16_d16_hi v62, v245 offset:11600                   ; da9c2d50 3e0000f5
	ds_load_u16_d16 v63, v245 offset:11744                      ; da982de0 3f0000f5
	ds_load_u16_d16_hi v63, v245 offset:11888                   ; da9c2e70 3f0000f5
	ds_load_u16_d16 v128, v244 offset:9728                      ; da982600 800000f4
	ds_load_u16_d16_hi v128, v244 offset:9872                   ; da9c2690 800000f4
	ds_load_u16_d16 v129, v244 offset:10016                     ; da982720 810000f4
	ds_load_u16_d16_hi v129, v244 offset:10160                  ; da9c27b0 810000f4
	ds_load_u16_d16 v130, v244 offset:10304                     ; da982840 820000f4
	ds_load_u16_d16_hi v130, v244 offset:10448                  ; da9c28d0 820000f4
	ds_load_u16_d16 v131, v244 offset:10592                     ; da982960 830000f4
	ds_load_u16_d16_hi v131, v244 offset:10736                  ; da9c29f0 830000f4
	ds_load_u16_d16 v132, v244 offset:10880                     ; da982a80 840000f4
	ds_load_u16_d16_hi v132, v244 offset:11024                  ; da9c2b10 840000f4
	ds_load_u16_d16 v133, v244 offset:11168                     ; da982ba0 850000f4
	ds_load_u16_d16_hi v133, v244 offset:11312                  ; da9c2c30 850000f4
	ds_load_u16_d16 v134, v244 offset:11456                     ; da982cc0 860000f4
	ds_load_u16_d16_hi v134, v244 offset:11600                  ; da9c2d50 860000f4
	ds_load_u16_d16 v135, v244 offset:11744                     ; da982de0 870000f4
	ds_load_u16_d16_hi v135, v244 offset:11888                  ; da9c2e70 870000f4
	v_dual_mov_b32 v185, v169 :: v_dual_mov_b32 v184, v168      ; ca1001a9 b9b801a8
	v_dual_mov_b32 v187, v171 :: v_dual_mov_b32 v186, v170      ; ca1001ab bbba01aa
	v_cndmask_b32_e64 v209, 0, v152, s78                        ; d50100d1 013b3080
	v_cndmask_b32_e64 v210, 0, v152, s81                        ; d50100d2 01473080
	v_cndmask_b32_e64 v211, 0, v152, s80                        ; d50100d3 01433080
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_wmma_f32_16x16x16_f16 v[16:23], v[144:151], v[184:191], v[16:23] ; cc404010 1c437190
	v_wmma_f32_16x16x16_f16 v[120:127], v[136:143], v[184:191], v[120:127] ; cc404078 1de37188
	v_lshl_or_b32 v208, v208, 16, v209                          ; d65600d0 074521d0
	v_lshl_or_b32 v210, v210, 16, v211                          ; d65600d2 074d21d2
	ds_load_b64 v[136:137], v243 offset:2592                    ; d9d80a20 880000f3
	ds_load_b64 v[138:139], v243 offset:2600                    ; d9d80a28 8a0000f3
	ds_load_b64 v[140:141], v243 offset:2608                    ; d9d80a30 8c0000f3
	ds_load_b64 v[142:143], v243 offset:2616                    ; d9d80a38 8e0000f3
	ds_load_b64 v[144:145], v243 offset:3872                    ; d9d80f20 900000f3
	ds_load_b64 v[146:147], v243 offset:3880                    ; d9d80f28 920000f3
	ds_load_b64 v[148:149], v243 offset:3888                    ; d9d80f30 940000f3
	ds_load_b64 v[150:151], v243 offset:3896                    ; d9d80f38 960000f3
	ds_load_u16_d16 v160, v245 offset:12032                     ; da982f00 a00000f5
	ds_load_u16_d16_hi v160, v245 offset:12176                  ; da9c2f90 a00000f5
	ds_load_u16_d16 v161, v245 offset:12320                     ; da983020 a10000f5
	ds_load_u16_d16_hi v161, v245 offset:12464                  ; da9c30b0 a10000f5
	ds_load_u16_d16 v162, v245 offset:12608                     ; da983140 a20000f5
	ds_load_u16_d16_hi v162, v245 offset:12752                  ; da9c31d0 a20000f5
	ds_load_u16_d16 v163, v245 offset:12896                     ; da983260 a30000f5
	ds_load_u16_d16_hi v163, v245 offset:13040                  ; da9c32f0 a30000f5
	ds_load_u16_d16 v164, v245 offset:13184                     ; da983380 a40000f5
	ds_load_u16_d16_hi v164, v245 offset:13328                  ; da9c3410 a40000f5
	ds_load_u16_d16 v165, v245 offset:13472                     ; da9834a0 a50000f5
	ds_load_u16_d16_hi v165, v245 offset:13616                  ; da9c3530 a50000f5
	ds_load_u16_d16 v166, v245 offset:13760                     ; da9835c0 a60000f5
	ds_load_u16_d16_hi v166, v245 offset:13904                  ; da9c3650 a60000f5
	ds_load_u16_d16 v167, v245 offset:14048                     ; da9836e0 a70000f5
	ds_load_u16_d16_hi v167, v245 offset:14192                  ; da9c3770 a70000f5
	ds_load_u16_d16 v184, v244 offset:12032                     ; da982f00 b80000f4
	v_cndmask_b32_e64 v212, 0, v152, s84                        ; d50100d4 01533080
	v_cndmask_b32_e64 v213, 0, v152, s83                        ; d50100d5 014f3080
	v_add_nc_u32_e32 v214, 32, v11                              ; 4bac16a0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v215, v214, s15                                ; d72d00d7 00001fd6
	v_lshrrev_b32_e32 v215, 2, v215                             ; 33afae82
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_mul_lo_u32 v216, 6, v215                                  ; d72c00d8 0003ae86
	v_mul_hi_u32 v217, v215, s15                                ; d72d00d9 00001fd7
	v_sub_nc_u32_e32 v214, v214, v216                           ; 4dadb1d6
	v_lshrrev_b32_e32 v217, 1, v217                             ; 33b3b281
	v_lshlrev_b32_e32 v219, 2, v214                             ; 31b7ac82
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_lshl_add_u32 v218, v217, 1, v217                          ; d64600da 076503d9
	v_add_nc_u32_e32 v217, v5, v217                             ; 4bb3b305
	v_add_nc_u32_e32 v221, 2, v219                              ; 4bbbb682
	v_cmp_gt_u32_e64 s41, 24, v219                              ; d44c0029 0003b698
	v_add_nc_u32_e32 v220, 1, v219                              ; 4bb9b681
	v_sub_nc_u32_e32 v218, v215, v218                           ; 4db5b5d7
	v_cmp_gt_u32_e64 s40, s9, v217                              ; d44c0028 0003b209
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v218, v3, v218                             ; 4bb5b503
	v_cmp_gt_u32_e32 vcc_lo, s8, v218                           ; 7c99b408
	s_and_b32 s40, s40, vcc_lo                                  ; 8b286a28
	v_cmp_gt_u32_e32 vcc_lo, 9, v215                            ; 7c99ae89
	s_and_b32 vcc_lo, s40, vcc_lo                               ; 8b6a6a28
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v223, 0, v217 :: v_dual_cndmask_b32 v224, 0, v214 ; ca53b280 dfe1ac80
	v_dual_cndmask_b32 v222, 0, v218 :: v_dual_add_nc_u32 v219, 3, v219 ; ca61b480 dedbb683
	image_load v[38:39], v[222:224], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000826de
	ds_load_u16_d16_hi v184, v244 offset:12176                  ; da9c2f90 b80000f4
	ds_load_u16_d16 v185, v244 offset:12320                     ; da983020 b90000f4
	ds_load_u16_d16_hi v185, v244 offset:12464                  ; da9c30b0 b90000f4
	ds_load_u16_d16 v186, v244 offset:12608                     ; da983140 ba0000f4
	ds_load_u16_d16_hi v186, v244 offset:12752                  ; da9c31d0 ba0000f4
	ds_load_u16_d16 v187, v244 offset:12896                     ; da983260 bb0000f4
	ds_load_u16_d16_hi v187, v244 offset:13040                  ; da9c32f0 bb0000f4
	v_cmp_gt_u32_e64 s43, 24, v221                              ; d44c002b 0003ba98
	v_cmp_gt_u32_e64 s42, 24, v220                              ; d44c002a 0003b898
	s_and_b32 s41, vcc_lo, s41                                  ; 8b29296a
	v_add_nc_u32_e32 v225, 33, v11                              ; 4bc216a1
	v_cmp_gt_u32_e64 s44, 24, v219                              ; d44c002c 0003b698
	s_and_b32 s42, vcc_lo, s42                                  ; 8b2a2a6a
	s_and_b32 s43, vcc_lo, s43                                  ; 8b2b2b6a
	v_mul_hi_u32 v226, v225, s15                                ; d72d00e2 00001fe1
	s_and_b32 s44, vcc_lo, s44                                  ; 8b2c2c6a
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v226, 2, v226                             ; 33c5c482
	v_mul_lo_u32 v227, 6, v226                                  ; d72c00e3 0003c486
	v_mul_hi_u32 v228, v226, s15                                ; d72d00e4 00001fe2
	v_sub_nc_u32_e32 v225, v225, v227                           ; 4dc3c7e1
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v228, 1, v228                             ; 33c9c881
	v_lshlrev_b32_e32 v230, 2, v225                             ; 31cdc282
	v_lshl_add_u32 v229, v228, 1, v228                          ; d64600e5 079103e4
	v_add_nc_u32_e32 v228, v5, v228                             ; 4bc9c905
	v_cmp_gt_u32_e64 s46, 24, v230                              ; d44c002e 0003cc98
	v_add_nc_u32_e32 v232, 2, v230                              ; 4bd1cc82
	v_add_nc_u32_e32 v231, 1, v230                              ; 4bcfcc81
	v_sub_nc_u32_e32 v229, v226, v229                           ; 4dcbcbe2
	v_cmp_gt_u32_e64 s45, s9, v228                              ; d44c002d 0003c809
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v229, v3, v229                             ; 4bcbcb03
	v_cmp_gt_u32_e32 vcc_lo, s8, v229                           ; 7c99ca08
	s_and_b32 s45, s45, vcc_lo                                  ; 8b2d6a2d
	v_cmp_gt_u32_e32 vcc_lo, 9, v226                            ; 7c99c489
	s_and_b32 vcc_lo, s45, vcc_lo                               ; 8b6a6a2d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v234, 0, v228 :: v_dual_cndmask_b32 v235, 0, v225 ; ca53c880 eaebc280
	v_dual_cndmask_b32 v233, 0, v229 :: v_dual_add_nc_u32 v230, 3, v230 ; ca61ca80 e9e7cc83
	image_load v[40:41], v[233:235], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000828e9
	ds_load_u16_d16 v188, v244 offset:13184                     ; da983380 bc0000f4
	ds_load_u16_d16_hi v188, v244 offset:13328                  ; da9c3410 bc0000f4
	ds_load_u16_d16 v189, v244 offset:13472                     ; da9834a0 bd0000f4
	ds_load_u16_d16_hi v189, v244 offset:13616                  ; da9c3530 bd0000f4
	ds_load_u16_d16 v190, v244 offset:13760                     ; da9835c0 be0000f4
	ds_load_u16_d16_hi v190, v244 offset:13904                  ; da9c3650 be0000f4
	ds_load_u16_d16 v191, v244 offset:14048                     ; da9836e0 bf0000f4
	v_cmp_gt_u32_e64 s48, 24, v232                              ; d44c0030 0003d098
	v_cmp_gt_u32_e64 s47, 24, v231                              ; d44c002f 0003ce98
	s_and_b32 s46, vcc_lo, s46                                  ; 8b2e2e6a
	v_add_nc_u32_e32 v236, 32, v43                              ; 4bd856a0
	v_cmp_gt_u32_e64 s49, 24, v230                              ; d44c0031 0003cc98
	s_and_b32 s47, vcc_lo, s47                                  ; 8b2f2f6a
	s_and_b32 s48, vcc_lo, s48                                  ; 8b30306a
	v_mul_hi_u32 v237, v236, s15                                ; d72d00ed 00001fec
	s_and_b32 s49, vcc_lo, s49                                  ; 8b31316a
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v237, 2, v237                             ; 33dbda82
	v_mul_hi_u32 v239, v237, s15                                ; d72d00ef 00001fed
	v_mul_lo_u32 v238, 6, v237                                  ; d72c00ee 0003da86
	v_lshrrev_b32_e32 v239, 1, v239                             ; 33dfde81
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_sub_nc_u32_e32 v236, v236, v238                           ; 4dd9ddec
	v_lshl_add_u32 v240, v239, 1, v239                          ; d64600f0 07bd03ef
	v_add_nc_u32_e32 v239, v37, v239                            ; 4bdfdf25
	v_lshlrev_b32_e32 v246, 2, v236                             ; 31edd882
	v_sub_nc_u32_e32 v240, v237, v240                           ; 4de1e1ed
	v_cmp_gt_u32_e64 s50, s9, v239                              ; d44c0032 0003de09
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c3
	v_add_nc_u32_e32 v248, 2, v246                              ; 4bf1ec82
	v_add_nc_u32_e32 v247, 1, v246                              ; 4befec81
	v_cmp_gt_u32_e64 s51, 24, v246                              ; d44c0033 0003ec98
	v_add_nc_u32_e32 v240, v36, v240                            ; 4be1e124
	v_cmp_gt_u32_e32 vcc_lo, s8, v240                           ; 7c99e008
	s_and_b32 s50, s50, vcc_lo                                  ; 8b326a32
	v_cmp_gt_u32_e32 vcc_lo, 9, v237                            ; 7c99da89
	s_and_b32 vcc_lo, s50, vcc_lo                               ; 8b6a6a32
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v250, 0, v239 :: v_dual_cndmask_b32 v251, 0, v236 ; ca53de80 fafbd880
	v_dual_cndmask_b32 v249, 0, v240 :: v_dual_add_nc_u32 v246, 3, v246 ; ca61e080 f9f7ec83
	image_load v[44:45], v[249:251], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082cf9
	ds_load_u16_d16_hi v191, v244 offset:14192                  ; da9c3770 bf0000f4
	v_add_nc_u32_e32 v255, 33, v43                              ; 4bfe56a1
	v_cmp_gt_u32_e64 s53, 24, v248                              ; d44c0035 0003f098
	v_cmp_gt_u32_e64 s52, 24, v247                              ; d44c0034 0003ee98
	s_and_b32 s51, vcc_lo, s51                                  ; 8b33336a
	v_cmp_gt_u32_e64 s54, 24, v246                              ; d44c0036 0003ec98
	v_mul_hi_u32 v1, v255, s15                                  ; d72d0001 00001fff
	s_and_b32 s52, vcc_lo, s52                                  ; 8b34346a
	s_and_b32 s53, vcc_lo, s53                                  ; 8b35356a
	s_and_b32 s54, vcc_lo, s54                                  ; 8b36366a
	v_lshl_or_b32 v212, v212, 16, v213                          ; d65600d4 075521d4
	v_cndmask_b32_e64 v252, 0, v152, s86                        ; d50100fc 015b3080
	v_cndmask_b32_e64 v253, 0, v152, s85                        ; d50100fd 01573080
	v_cndmask_b32_e64 v254, 0, v152, s89                        ; d50100fe 01673080
	v_lshrrev_b32_e32 v1, 2, v1                                 ; 32020282
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870113
	v_lshl_or_b32 v252, v252, 16, v253                          ; d65600fc 07f521fc
	v_mul_lo_u32 v4, 6, v1                                      ; d72c0004 00020286
	v_mul_hi_u32 v10, v1, s15                                   ; d72d000a 00001f01
	v_sub_nc_u32_e32 v255, v255, v4                             ; 4dfe09ff
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v10, 1, v10                               ; 32141481
	v_lshlrev_b32_e32 v34, 2, v255                              ; 3045fe82
	v_lshl_add_u32 v32, v10, 1, v10                             ; d6460020 0429030a
	v_add_nc_u32_e32 v10, v37, v10                              ; 4a141525
	v_add_nc_u32_e32 v46, 2, v34                                ; 4a5c4482
	v_add_nc_u32_e32 v42, 1, v34                                ; 4a544481
	v_cmp_gt_u32_e64 s58, 24, v34                               ; d44c003a 00024498
	v_sub_nc_u32_e32 v32, v1, v32                               ; 4c404101
	v_cmp_gt_u32_e64 s57, s9, v10                               ; d44c0039 00021409
	v_cmp_gt_u32_e64 s60, 24, v46                               ; d44c003c 00025c98
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_add_nc_u32_e32 v32, v36, v32                              ; 4a404124
	v_cmp_gt_u32_e32 vcc_lo, s8, v32                            ; 7c984008
	s_and_b32 s57, s57, vcc_lo                                  ; 8b396a39
	v_cmp_gt_u32_e32 vcc_lo, 9, v1                              ; 7c980289
	s_and_b32 vcc_lo, s57, vcc_lo                               ; 8b6a6a39
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870159
	v_dual_cndmask_b32 v154, 0, v10 :: v_dual_cndmask_b32 v155, 0, v255 ; ca521480 9a9bfe80
	v_dual_cndmask_b32 v153, 0, v32 :: v_dual_add_nc_u32 v34, 3, v34 ; ca604080 99224483
	image_load v[46:47], v[153:155], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082e99
	v_add_nc_u32_e32 v169, s55, v66                             ; 4b528437
	v_cmp_gt_u32_e64 s59, 24, v42                               ; d44c003b 00025498
	v_lshrrev_b32_e32 v170, 2, v169                             ; 33555282
	v_and_b32_e32 v169, 3, v169                                 ; 37535283
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v170, v170, s18                                ; d72c00aa 000025aa
	v_add_lshl_u32 v171, v170, v70, 2                           ; d64700ab 020a8daa
	v_add_lshl_u32 v170, v170, v68, 2                           ; d64700aa 020a89aa
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870152
	v_add_lshl_u32 v171, v171, v169, 3                          ; d64700ab 020f53ab
	v_cndmask_b32_e64 v168, 0, v152, s88                        ; d50100a8 01633080
	v_add_nc_u32_e32 v209, s55, v73                             ; 4ba29237
	v_add_lshl_u32 v170, v170, v169, 3                          ; d64700aa 020f53aa
	s_and_b32 s58, vcc_lo, s58                                  ; 8b3a3a6a
	v_lshrrev_b32_e32 v211, 2, v209                             ; 33a7a282
	v_and_b32_e32 v209, 3, v209                                 ; 37a3a283
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v211, v211, s18                                ; d72c00d3 000025d3
	v_add_lshl_u32 v213, v211, v77, 2                           ; d64700d5 020a9bd3
	v_add_lshl_u32 v211, v211, v75, 2                           ; d64700d3 020a97d3
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v213, v213, v209, 3                          ; d64700d5 020fa3d5
	v_cmp_gt_u32_e64 s61, 24, v34                               ; d44c003d 00024498
	v_add_nc_u32_e32 v214, s55, v81                             ; 4baca237
	v_add_lshl_u32 v211, v211, v209, 3                          ; d64700d3 020fa3d3
	s_and_b32 s59, vcc_lo, s59                                  ; 8b3b3b6a
	v_lshrrev_b32_e32 v215, 2, v214                             ; 33afac82
	v_and_b32_e32 v214, 3, v214                                 ; 37adac83
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v215, v215, s18                                ; d72c00d7 000025d7
	v_add_lshl_u32 v220, v215, v85, 2                           ; d64700dc 020aabd7
	v_add_lshl_u32 v215, v215, v83, 2                           ; d64700d7 020aa7d7
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870152
	v_add_lshl_u32 v220, v220, v214, 3                          ; d64700dc 020faddc
	s_and_b32 s60, vcc_lo, s60                                  ; 8b3c3c6a
	v_add_nc_u32_e32 v224, s55, v89                             ; 4bc0b237
	v_add_lshl_u32 v215, v215, v214, 3                          ; d64700d7 020fadd7
	s_and_b32 s61, vcc_lo, s61                                  ; 8b3d3d6a
	v_lshrrev_b32_e32 v225, 2, v224                             ; 33c3c082
	v_and_b32_e32 v224, 3, v224                                 ; 37c1c083
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v225, v225, s18                                ; d72c00e1 000025e1
	v_add_lshl_u32 v226, v225, v93, 2                           ; d64700e2 020abbe1
	v_add_lshl_u32 v225, v225, v91, 2                           ; d64700e1 020ab7e1
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v226, v226, v224, 3                          ; d64700e2 020fc1e2
	v_add_lshl_u32 v225, v225, v224, 3                          ; d64700e1 020fc1e1
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[180:181], v171, s[24:27], 0 offen         ; e0540000 8046b4ab
	buffer_load_b64 v[182:183], v170, s[24:27], 0 offen         ; e0540000 8046b6aa
	buffer_load_b64 v[216:217], v213, s[24:27], 0 offen         ; e0540000 8046d8d5
	buffer_load_b64 v[218:219], v211, s[24:27], 0 offen         ; e0540000 8046dad3
	buffer_load_b64 v[220:221], v220, s[24:27], 0 offen         ; e0540000 8046dcdc
	buffer_load_b64 v[222:223], v215, s[24:27], 0 offen         ; e0540000 8046ded7
	buffer_load_b64 v[228:229], v226, s[24:27], 0 offen         ; e0540000 8046e4e2
	buffer_load_b64 v[230:231], v225, s[24:27], 0 offen         ; e0540000 8046e6e1
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[24:31], v[56:63], v[192:199] ; cc4040c0 1f027118
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[120:127], v[24:31], v[128:135], v[120:127] ; cc404078 1de30118
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v24, v78, v208                                ; 3631a14e
	v_and_b32_e32 v25, v79, v210                                ; 3633a54f
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v26, v86, v212                                ; 3635a956
	v_and_b32_e32 v27, v87, v252                                ; 3637f957
	v_lshl_or_b32 v254, v254, 16, v168                          ; d65600fe 06a121fe
	v_cndmask_b32_e64 v227, 0, v152, s91                        ; d50100e3 016f3080
	v_cndmask_b32_e64 v232, 0, v152, s90                        ; d50100e8 016b3080
	v_cndmask_b32_e64 v233, 0, v152, s94                        ; d50100e9 017b3080
	v_cndmask_b32_e64 v234, 0, v152, s93                        ; d50100ea 01773080
	v_cndmask_b32_e64 v235, 0, v152, s96                        ; d50100eb 01833080
	v_cndmask_b32_e64 v236, 0, v152, s95                        ; d50100ec 017f3080
	v_wmma_f32_16x16x16_f16 v[200:207], v[48:55], v[56:63], v[200:207] ; cc4040c8 1f227130
	v_wmma_f32_16x16x16_f16 v[16:23], v[48:55], v[128:135], v[16:23] ; cc404010 1c430130
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[192:199], v[136:143], v[160:167], v[192:199] ; cc4040c0 1f034188
	v_lshl_or_b32 v227, v227, 16, v232                          ; d65600e3 07a121e3
	v_lshl_or_b32 v233, v233, 16, v234                          ; d65600e9 07a921e9
	v_lshl_or_b32 v235, v235, 16, v236                          ; d65600eb 07b121eb
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[120:127], v[136:143], v[184:191], v[120:127] ; cc404078 1de37188
	v_wmma_f32_16x16x16_f16 v[200:207], v[144:151], v[160:167], v[200:207] ; cc4040c8 1f234190
	v_wmma_f32_16x16x16_f16 v[16:23], v[144:151], v[184:191], v[16:23] ; cc404010 1c437190
	ds_store_b128 v2, v[24:27]                                  ; db7c0000 00001802
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v24, v94, v254                                ; 3631fd5e
	v_and_b32_e32 v25, v95, v227                                ; 3633c75f
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v26, v96, v233                                ; 3635d360
	v_and_b32_e32 v27, v97, v235                                ; 3637d761
	ds_store_b128 v35, v[24:27]                                 ; db7c0000 00001823
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v65, v[100:103] offset:5120                   ; db7c1400 00006441
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v33, v[104:107] offset:5120                   ; db7c1400 00006821
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v80, v[108:111] offset:5120                   ; db7c1400 00006c50
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v88, v[112:115] offset:5120                   ; db7c1400 00007058
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[24:25], v243                                  ; d9d80000 180000f3
	ds_load_b64 v[26:27], v243 offset:8                         ; d9d80008 1a0000f3
	ds_load_b64 v[28:29], v243 offset:16                        ; d9d80010 1c0000f3
	ds_load_b64 v[30:31], v243 offset:24                        ; d9d80018 1e0000f3
	ds_load_b64 v[48:49], v243 offset:1280                      ; d9d80500 300000f3
	ds_load_b64 v[50:51], v243 offset:1288                      ; d9d80508 320000f3
	ds_load_b64 v[52:53], v243 offset:1296                      ; d9d80510 340000f3
	ds_load_b64 v[54:55], v243 offset:1304                      ; d9d80518 360000f3
	ds_load_u16_d16 v56, v245 offset:5120                       ; da981400 380000f5
	ds_load_u16_d16_hi v56, v245 offset:5264                    ; da9c1490 380000f5
	ds_load_u16_d16 v57, v245 offset:5408                       ; da981520 390000f5
	ds_load_u16_d16_hi v57, v245 offset:5552                    ; da9c15b0 390000f5
	ds_load_u16_d16 v58, v245 offset:5696                       ; da981640 3a0000f5
	ds_load_u16_d16_hi v58, v245 offset:5840                    ; da9c16d0 3a0000f5
	ds_load_u16_d16 v59, v245 offset:5984                       ; da981760 3b0000f5
	ds_load_u16_d16_hi v59, v245 offset:6128                    ; da9c17f0 3b0000f5
	ds_load_u16_d16 v60, v245 offset:6272                       ; da981880 3c0000f5
	ds_load_u16_d16_hi v60, v245 offset:6416                    ; da9c1910 3c0000f5
	ds_load_u16_d16 v61, v245 offset:6560                       ; da9819a0 3d0000f5
	ds_load_u16_d16_hi v61, v245 offset:6704                    ; da9c1a30 3d0000f5
	ds_load_u16_d16 v62, v245 offset:6848                       ; da981ac0 3e0000f5
	ds_load_u16_d16_hi v62, v245 offset:6992                    ; da9c1b50 3e0000f5
	ds_load_u16_d16 v63, v245 offset:7136                       ; da981be0 3f0000f5
	ds_load_u16_d16_hi v63, v245 offset:7280                    ; da9c1c70 3f0000f5
	ds_load_u16_d16 v96, v244 offset:5120                       ; da981400 600000f4
	ds_load_u16_d16_hi v96, v244 offset:5264                    ; da9c1490 600000f4
	ds_load_u16_d16 v97, v244 offset:5408                       ; da981520 610000f4
	ds_load_u16_d16_hi v97, v244 offset:5552                    ; da9c15b0 610000f4
	ds_load_u16_d16 v98, v244 offset:5696                       ; da981640 620000f4
	ds_load_u16_d16_hi v98, v244 offset:5840                    ; da9c16d0 620000f4
	ds_load_u16_d16 v99, v244 offset:5984                       ; da981760 630000f4
	ds_load_u16_d16_hi v99, v244 offset:6128                    ; da9c17f0 630000f4
	ds_load_u16_d16 v100, v244 offset:6272                      ; da981880 640000f4
	ds_load_u16_d16_hi v100, v244 offset:6416                   ; da9c1910 640000f4
	ds_load_u16_d16 v101, v244 offset:6560                      ; da9819a0 650000f4
	ds_load_u16_d16_hi v101, v244 offset:6704                   ; da9c1a30 650000f4
	ds_load_u16_d16 v102, v244 offset:6848                      ; da981ac0 660000f4
	ds_load_u16_d16_hi v102, v244 offset:6992                   ; da9c1b50 660000f4
	ds_load_u16_d16 v103, v244 offset:7136                      ; da981be0 670000f4
	ds_load_u16_d16_hi v103, v244 offset:7280                   ; da9c1c70 670000f4
	ds_load_b64 v[104:105], v243 offset:32                      ; d9d80020 680000f3
	ds_load_b64 v[106:107], v243 offset:40                      ; d9d80028 6a0000f3
	ds_load_b64 v[108:109], v243 offset:48                      ; d9d80030 6c0000f3
	ds_load_b64 v[110:111], v243 offset:56                      ; d9d80038 6e0000f3
	ds_load_b64 v[128:129], v243 offset:1312                    ; d9d80520 800000f3
	ds_load_b64 v[130:131], v243 offset:1320                    ; d9d80528 820000f3
	ds_load_b64 v[132:133], v243 offset:1328                    ; d9d80530 840000f3
	ds_load_b64 v[134:135], v243 offset:1336                    ; d9d80538 860000f3
	ds_load_u16_d16 v136, v245 offset:7424                      ; da981d00 880000f5
	ds_load_u16_d16_hi v136, v245 offset:7568                   ; da9c1d90 880000f5
	ds_load_u16_d16 v137, v245 offset:7712                      ; da981e20 890000f5
	ds_load_u16_d16_hi v137, v245 offset:7856                   ; da9c1eb0 890000f5
	ds_load_u16_d16 v138, v245 offset:8000                      ; da981f40 8a0000f5
	ds_load_u16_d16_hi v138, v245 offset:8144                   ; da9c1fd0 8a0000f5
	ds_load_u16_d16 v139, v245 offset:8288                      ; da982060 8b0000f5
	ds_load_u16_d16_hi v139, v245 offset:8432                   ; da9c20f0 8b0000f5
	ds_load_u16_d16 v140, v245 offset:8576                      ; da982180 8c0000f5
	ds_load_u16_d16_hi v140, v245 offset:8720                   ; da9c2210 8c0000f5
	ds_load_u16_d16 v141, v245 offset:8864                      ; da9822a0 8d0000f5
	ds_load_u16_d16_hi v141, v245 offset:9008                   ; da9c2330 8d0000f5
	ds_load_u16_d16 v142, v245 offset:9152                      ; da9823c0 8e0000f5
	ds_load_u16_d16_hi v142, v245 offset:9296                   ; da9c2450 8e0000f5
	ds_load_u16_d16 v143, v245 offset:9440                      ; da9824e0 8f0000f5
	ds_load_u16_d16_hi v143, v245 offset:9584                   ; da9c2570 8f0000f5
	ds_load_u16_d16 v144, v244 offset:7424                      ; da981d00 900000f4
	ds_load_u16_d16_hi v144, v244 offset:7568                   ; da9c1d90 900000f4
	ds_load_u16_d16 v145, v244 offset:7712                      ; da981e20 910000f4
	ds_load_u16_d16_hi v145, v244 offset:7856                   ; da9c1eb0 910000f4
	ds_load_u16_d16 v146, v244 offset:8000                      ; da981f40 920000f4
	ds_load_u16_d16_hi v146, v244 offset:8144                   ; da9c1fd0 920000f4
	ds_load_u16_d16 v147, v244 offset:8288                      ; da982060 930000f4
	ds_load_u16_d16_hi v147, v244 offset:8432                   ; da9c20f0 930000f4
	ds_load_u16_d16 v148, v244 offset:8576                      ; da982180 940000f4
	v_cndmask_b32_e64 v237, 0, v152, s104                       ; d50100ed 01a33080
	v_add_nc_u32_e32 v238, 40, v11                              ; 4bdc16a8
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v239, v238, s15                                ; d72d00ef 00001fee
	v_lshrrev_b32_e32 v239, 2, v239                             ; 33dfde82
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_mul_lo_u32 v240, 6, v239                                  ; d72c00f0 0003de86
	v_mul_hi_u32 v246, v239, s15                                ; d72d00f6 00001fef
	v_sub_nc_u32_e32 v238, v238, v240                           ; 4ddde1ee
	v_lshrrev_b32_e32 v246, 1, v246                             ; 33edec81
	v_lshlrev_b32_e32 v248, 2, v238                             ; 31f1dc82
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_lshl_add_u32 v247, v246, 1, v246                          ; d64600f7 07d903f6
	v_add_nc_u32_e32 v246, v5, v246                             ; 4beded05
	v_cmp_gt_u32_e64 s63, 24, v248                              ; d44c003f 0003f098
	v_add_nc_u32_e32 v249, 1, v248                              ; 4bf3f081
	v_add_nc_u32_e32 v250, 2, v248                              ; 4bf5f082
	v_sub_nc_u32_e32 v247, v239, v247                           ; 4defefef
	v_cmp_gt_u32_e64 s62, s9, v246                              ; d44c003e 0003ec09
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v247, v3, v247                             ; 4befef03
	v_cmp_gt_u32_e32 vcc_lo, s8, v247                           ; 7c99ee08
	s_and_b32 s62, s62, vcc_lo                                  ; 8b3e6a3e
	v_cmp_gt_u32_e32 vcc_lo, 9, v239                            ; 7c99de89
	s_and_b32 vcc_lo, s62, vcc_lo                               ; 8b6a6a3e
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v252, 0, v246 :: v_dual_cndmask_b32 v251, 0, v247 ; ca53ec80 fcfbee80
	v_dual_cndmask_b32 v253, 0, v238 :: v_dual_add_nc_u32 v248, 3, v248 ; ca61dc80 fdf9f083
	image_load v[78:79], v[251:253], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00084efb
	ds_load_u16_d16_hi v148, v244 offset:8720                   ; da9c2210 940000f4
	ds_load_u16_d16 v149, v244 offset:8864                      ; da9822a0 950000f4
	ds_load_u16_d16_hi v149, v244 offset:9008                   ; da9c2330 950000f4
	ds_load_u16_d16 v150, v244 offset:9152                      ; da9823c0 960000f4
	v_cndmask_b32_e64 v254, 0, v152, s103                       ; d50100fe 019f3080
	v_cmp_gt_u32_e64 s64, 24, v249                              ; d44c0040 0003f298
	v_cmp_gt_u32_e64 s65, 24, v250                              ; d44c0041 0003f498
	v_add_nc_u32_e32 v1, 41, v11                                ; 4a0216a9
	s_and_b32 s63, vcc_lo, s63                                  ; 8b3f3f6a
	v_cmp_gt_u32_e64 s66, 24, v248                              ; d44c0042 0003f098
	s_and_b32 s64, vcc_lo, s64                                  ; 8b40406a
	v_lshl_or_b32 v237, v237, 16, v254                          ; d65600ed 07f921ed
	s_and_b32 s65, vcc_lo, s65                                  ; 8b41416a
	v_cndmask_b32_e64 v255, 0, v152, vcc_hi                     ; d50100ff 01af3080
	v_mul_hi_u32 v4, v1, s15                                    ; d72d0004 00001f01
	s_and_b32 s66, vcc_lo, s66                                  ; 8b42426a
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v4, 2, v4                                 ; 32080882
	v_mul_lo_u32 v10, 6, v4                                     ; d72c000a 00020886
	v_mul_hi_u32 v32, v4, s15                                   ; d72d0020 00001f04
	v_sub_nc_u32_e32 v1, v1, v10                                ; 4c021501
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v32, 1, v32                               ; 32404081
	v_lshlrev_b32_e32 v42, 2, v1                                ; 30540282
	v_lshl_add_u32 v34, v32, 1, v32                             ; d6460022 04810320
	v_add_nc_u32_e32 v32, v5, v32                               ; 4a404105
	v_cmp_gt_u32_e64 s68, 24, v42                               ; d44c0044 00025498
	v_add_nc_u32_e32 v64, 1, v42                                ; 4a805481
	v_add_nc_u32_e32 v67, 2, v42                                ; 4a865482
	v_add_nc_u32_e32 v42, 3, v42                                ; 4a545483
	v_sub_nc_u32_e32 v34, v4, v34                               ; 4c444504
	v_cmp_gt_u32_e64 s67, s9, v32                               ; d44c0043 00024009
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v34, v3, v34                               ; 4a444503
	v_cmp_gt_u32_e32 vcc_lo, s8, v34                            ; 7c984408
	s_and_b32 s67, s67, vcc_lo                                  ; 8b436a43
	v_cmp_gt_u32_e32 vcc_lo, 9, v4                              ; 7c980889
	s_and_b32 vcc_lo, s67, vcc_lo                               ; 8b6a6a43
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v114, 0, v1 :: v_dual_cndmask_b32 v113, 0, v32 ; ca520280 72704080
	v_cndmask_b32_e32 v112, 0, v34, vcc_lo                      ; 02e04480
	image_load v[86:87], v[112:114], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00085670
	ds_load_u16_d16_hi v150, v244 offset:9296                   ; da9c2450 960000f4
	ds_load_u16_d16 v167, v244 offset:9440                      ; da9824e0 a70000f4
	v_cndmask_b32_e64 v115, 0, v152, s105                       ; d5010073 01a73080
	v_cmp_gt_u32_e64 s69, 24, v64                               ; d44c0045 00028098
	v_cmp_gt_u32_e64 s70, 24, v67                               ; d44c0046 00028698
	v_cmp_gt_u32_e64 s71, 24, v42                               ; d44c0047 00025498
	v_cndmask_b32_e64 v151, 0, v152, s4                         ; d5010097 00133080
	v_cndmask_b32_e64 v153, 0, v152, s1                         ; d5010099 00073080
	s_and_b32 s68, vcc_lo, s68                                  ; 8b44446a
	v_add_nc_u32_e32 v154, 40, v43                              ; 4b3456a8
	v_lshl_or_b32 v255, v255, 16, v115                          ; d65600ff 05cd21ff
	s_and_b32 s69, vcc_lo, s69                                  ; 8b45456a
	s_and_b32 s70, vcc_lo, s70                                  ; 8b46466a
	s_and_b32 s71, vcc_lo, s71                                  ; 8b47476a
	v_mul_hi_u32 v155, v154, s15                                ; d72d009b 00001f9a
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v155, 2, v155                             ; 33373682
	v_mul_lo_u32 v160, 6, v155                                  ; d72c00a0 00033686
	v_mul_hi_u32 v161, v155, s15                                ; d72d00a1 00001f9b
	v_sub_nc_u32_e32 v154, v154, v160                           ; 4d35419a
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v161, 1, v161                             ; 33434281
	v_lshlrev_b32_e32 v163, 2, v154                             ; 31473482
	v_lshl_add_u32 v162, v161, 1, v161                          ; d64600a2 068503a1
	v_add_nc_u32_e32 v161, v37, v161                            ; 4b434325
	v_cmp_gt_u32_e64 s73, 24, v163                              ; d44c0049 00034698
	v_add_nc_u32_e32 v164, 1, v163                              ; 4b494681
	v_add_nc_u32_e32 v165, 2, v163                              ; 4b4b4682
	v_sub_nc_u32_e32 v162, v155, v162                           ; 4d45459b
	v_cmp_gt_u32_e64 s72, s9, v161                              ; d44c0048 00034209
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v162, v36, v162                            ; 4b454524
	v_cmp_gt_u32_e32 vcc_lo, s8, v162                           ; 7c994408
	s_and_b32 s72, s72, vcc_lo                                  ; 8b486a48
	v_cmp_gt_u32_e32 vcc_lo, 9, v155                            ; 7c993689
	s_and_b32 vcc_lo, s72, vcc_lo                               ; 8b6a6a48
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v168, 0, v162 :: v_dual_add_nc_u32 v163, 3, v163 ; ca614480 a8a34683
	v_dual_cndmask_b32 v169, 0, v161 :: v_dual_cndmask_b32 v170, 0, v154 ; ca534280 a9ab3480
	image_load v[94:95], v[168:170], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00085ea8
	ds_load_u16_d16_hi v167, v244 offset:9584                   ; da9c2570 a70000f4
	v_cmp_gt_u32_e64 s74, 24, v164                              ; d44c004a 00034898
	v_cmp_gt_u32_e64 s75, 24, v165                              ; d44c004b 00034a98
	v_add_nc_u32_e32 v186, 41, v43                              ; 4b7456a9
	s_and_b32 s73, vcc_lo, s73                                  ; 8b49496a
	v_cmp_gt_u32_e64 s76, 24, v163                              ; d44c004c 00034698
	s_and_b32 s74, vcc_lo, s74                                  ; 8b4a4a6a
	s_and_b32 s75, vcc_lo, s75                                  ; 8b4b4b6a
	v_lshl_or_b32 v151, v151, 16, v153                          ; d6560097 06652197
	v_cndmask_b32_e64 v171, 0, v152, s6                         ; d50100ab 001b3080
	v_mul_hi_u32 v187, v186, s15                                ; d72d00bb 00001fba
	v_cndmask_b32_e64 v184, 0, v152, s5                         ; d50100b8 00173080
	s_and_b32 s76, vcc_lo, s76                                  ; 8b4c4c6a
	v_cndmask_b32_e64 v185, 0, v152, s19                        ; d50100b9 004f3080
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a2
	v_lshl_or_b32 v171, v171, 16, v184                          ; d65600ab 06e121ab
	v_lshrrev_b32_e32 v187, 2, v187                             ; 33777682
	v_mul_hi_u32 v189, v187, s15                                ; d72d00bd 00001fbb
	v_mul_lo_u32 v188, 6, v187                                  ; d72c00bc 00037686
	v_lshrrev_b32_e32 v189, 1, v189                             ; 337b7a81
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_sub_nc_u32_e32 v186, v186, v188                           ; 4d7579ba
	v_lshl_add_u32 v190, v189, 1, v189                          ; d64600be 06f503bd
	v_add_nc_u32_e32 v189, v37, v189                            ; 4b7b7b25
	v_lshlrev_b32_e32 v191, 2, v186                             ; 317f7482
	v_sub_nc_u32_e32 v190, v187, v190                           ; 4d7d7dbb
	v_cmp_gt_u32_e64 s77, s9, v189                              ; d44c004d 00037a09
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c3
	v_add_nc_u32_e32 v209, 2, v191                              ; 4ba37e82
	v_cmp_gt_u32_e64 s78, 24, v191                              ; d44c004e 00037e98
	v_add_nc_u32_e32 v208, 1, v191                              ; 4ba17e81
	v_add_nc_u32_e32 v190, v36, v190                            ; 4b7d7d24
	v_cmp_gt_u32_e32 vcc_lo, s8, v190                           ; 7c997c08
	s_and_b32 s77, s77, vcc_lo                                  ; 8b4d6a4d
	v_cmp_gt_u32_e32 vcc_lo, 9, v187                            ; 7c997689
	s_and_b32 vcc_lo, s77, vcc_lo                               ; 8b6a6a4d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c9
	v_dual_cndmask_b32 v210, 0, v190 :: v_dual_add_nc_u32 v191, 3, v191 ; ca617c80 d2bf7e83
	v_dual_cndmask_b32 v211, 0, v189 :: v_dual_cndmask_b32 v212, 0, v186 ; ca537a80 d3d57480
	image_load v[112:113], v[210:212], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000870d2
	s_movk_i32 s82, 0xa0                                        ; b05200a0
	v_add_nc_u32_e32 v214, s82, v66                             ; 4bac8452
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v215, 2, v214                             ; 33afac82
	v_cmp_gt_u32_e64 s80, 24, v209                              ; d44c0050 0003a298
	v_and_b32_e32 v214, 3, v214                                 ; 37adac83
	v_mul_lo_u32 v215, v215, s18                                ; d72c00d7 000025d7
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v224, v215, v70, 2                           ; d64700e0 020a8dd7
	v_add_lshl_u32 v215, v215, v68, 2                           ; d64700d7 020a89d7
	v_add_lshl_u32 v224, v224, v214, 3                          ; d64700e0 020fade0
	v_add_lshl_u32 v215, v215, v214, 3                          ; d64700d7 020fadd7
	v_cmp_gt_u32_e64 s79, 24, v208                              ; d44c004f 0003a098
	v_add_nc_u32_e32 v225, s82, v73                             ; 4bc29252
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870241
	v_lshrrev_b32_e32 v226, 2, v225                             ; 33c5c282
	v_cndmask_b32_e64 v213, 0, v152, s14                        ; d50100d5 003b3080
	v_cmp_gt_u32_e64 s81, 24, v191                              ; d44c0051 00037e98
	v_and_b32_e32 v225, 3, v225                                 ; 37c3c283
	v_mul_lo_u32 v226, v226, s18                                ; d72c00e2 000025e2
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v227, v226, v77, 2                           ; d64700e3 020a9be2
	v_add_lshl_u32 v226, v226, v75, 2                           ; d64700e2 020a97e2
	v_add_lshl_u32 v227, v227, v225, 3                          ; d64700e3 020fc3e3
	s_and_b32 s78, vcc_lo, s78                                  ; 8b4e4e6a
	v_add_nc_u32_e32 v232, s82, v81                             ; 4bd0a252
	v_add_lshl_u32 v226, v226, v225, 3                          ; d64700e2 020fc3e2
	s_and_b32 s79, vcc_lo, s79                                  ; 8b4f4f6a
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v233, 2, v232                             ; 33d3d082
	v_and_b32_e32 v232, 3, v232                                 ; 37d1d083
	v_mul_lo_u32 v233, v233, s18                                ; d72c00e9 000025e9
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v234, v233, v85, 2                           ; d64700ea 020aabe9
	v_add_lshl_u32 v233, v233, v83, 2                           ; d64700e9 020aa7e9
	v_add_lshl_u32 v234, v234, v232, 3                          ; d64700ea 020fd1ea
	s_and_b32 s80, vcc_lo, s80                                  ; 8b50506a
	v_add_nc_u32_e32 v235, s82, v89                             ; 4bd6b252
	v_add_lshl_u32 v233, v233, v232, 3                          ; d64700e9 020fd1e9
	s_and_b32 s81, vcc_lo, s81                                  ; 8b51516a
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v236, 2, v235                             ; 33d9d682
	v_and_b32_e32 v235, 3, v235                                 ; 37d7d683
	v_mul_lo_u32 v236, v236, s18                                ; d72c00ec 000025ec
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v238, v236, v93, 2                           ; d64700ee 020abbec
	v_add_lshl_u32 v236, v236, v91, 2                           ; d64700ec 020ab7ec
	v_add_lshl_u32 v238, v238, v235, 3                          ; d64700ee 020fd7ee
	v_add_lshl_u32 v236, v236, v235, 3                          ; d64700ec 020fd7ec
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[160:161], v224, s[24:27], 0 offen         ; e0540000 8046a0e0
	buffer_load_b64 v[162:163], v215, s[24:27], 0 offen         ; e0540000 8046a2d7
	buffer_load_b64 v[188:189], v227, s[24:27], 0 offen         ; e0540000 8046bce3
	buffer_load_b64 v[190:191], v226, s[24:27], 0 offen         ; e0540000 8046bee2
	buffer_load_b64 v[208:209], v234, s[24:27], 0 offen         ; e0540000 8046d0ea
	buffer_load_b64 v[210:211], v233, s[24:27], 0 offen         ; e0540000 8046d2e9
	buffer_load_b64 v[224:225], v238, s[24:27], 0 offen         ; e0540000 8046e0ee
	buffer_load_b64 v[226:227], v236, s[24:27], 0 offen         ; e0540000 8046e2ec
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[24:31], v[56:63], v[192:199] ; cc4040c0 1f027118
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[120:127], v[24:31], v[96:103], v[120:127] ; cc404078 1de2c118
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_dual_mov_b32 v1, v151 :: v_dual_and_b32 v24, v6, v237     ; ca240197 0119db06
	v_and_b32_e32 v25, v7, v255                                 ; 3633ff07
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v27, v9, v171                                 ; 36375709
	v_lshl_or_b32 v185, v185, 16, v213                          ; d65600b9 075521b9
	v_cndmask_b32_e64 v239, 0, v152, s21                        ; d50100ef 00573080
	v_cndmask_b32_e64 v240, 0, v152, s20                        ; d50100f0 00533080
	v_cndmask_b32_e64 v246, 0, v152, s28                        ; d50100f6 00733080
	v_cndmask_b32_e64 v247, 0, v152, s23                        ; d50100f7 005f3080
	v_cndmask_b32_e64 v248, 0, v152, s30                        ; d50100f8 007b3080
	v_cndmask_b32_e64 v249, 0, v152, s29                        ; d50100f9 00773080
	v_wmma_f32_16x16x16_f16 v[200:207], v[48:55], v[56:63], v[200:207] ; cc4040c8 1f227130
	v_wmma_f32_16x16x16_f16 v[16:23], v[48:55], v[96:103], v[16:23] ; cc404010 1c42c130
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[192:199], v[104:111], v[136:143], v[192:199] ; cc4040c0 1f031168
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_dual_mov_b32 v151, v167 :: v_dual_and_b32 v26, v8, v1     ; ca2401a7 971a0308
	v_lshl_or_b32 v239, v239, 16, v240                          ; d65600ef 07c121ef
	v_lshl_or_b32 v246, v246, 16, v247                          ; d65600f6 07dd21f6
	v_lshl_or_b32 v248, v248, 16, v249                          ; d65600f8 07e521f8
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_wmma_f32_16x16x16_f16 v[120:127], v[104:111], v[144:151], v[120:127] ; cc404078 1de32168
	v_wmma_f32_16x16x16_f16 v[200:207], v[128:135], v[136:143], v[200:207] ; cc4040c8 1f231180
	v_wmma_f32_16x16x16_f16 v[16:23], v[128:135], v[144:151], v[16:23] ; cc404010 1c432180
	ds_store_b128 v2, v[24:27] offset:2560                      ; db7c0a00 00001802
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v24, v12, v185                                ; 3631730c
	v_and_b32_e32 v25, v13, v239                                ; 3633df0d
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v26, v14, v246                                ; 3635ed0e
	v_and_b32_e32 v27, v15, v248                                ; 3637f10f
	ds_store_b128 v35, v[24:27] offset:2560                     ; db7c0a00 00001823
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v65, v[116:119] offset:9728                   ; db7c2600 00007441
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v33, v[156:159] offset:9728                   ; db7c2600 00009c21
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v80, v[172:175] offset:9728                   ; db7c2600 0000ac50
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v88, v[176:179] offset:9728                   ; db7c2600 0000b058
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[24:25], v243 offset:2560                      ; d9d80a00 180000f3
	ds_load_b64 v[26:27], v243 offset:2568                      ; d9d80a08 1a0000f3
	ds_load_b64 v[28:29], v243 offset:2576                      ; d9d80a10 1c0000f3
	ds_load_b64 v[30:31], v243 offset:2584                      ; d9d80a18 1e0000f3
	ds_load_b64 v[48:49], v243 offset:3840                      ; d9d80f00 300000f3
	ds_load_b64 v[50:51], v243 offset:3848                      ; d9d80f08 320000f3
	ds_load_b64 v[52:53], v243 offset:3856                      ; d9d80f10 340000f3
	ds_load_b64 v[54:55], v243 offset:3864                      ; d9d80f18 360000f3
	ds_load_u16_d16 v56, v245 offset:9728                       ; da982600 380000f5
	ds_load_u16_d16_hi v56, v245 offset:9872                    ; da9c2690 380000f5
	ds_load_u16_d16 v57, v245 offset:10016                      ; da982720 390000f5
	ds_load_u16_d16_hi v57, v245 offset:10160                   ; da9c27b0 390000f5
	ds_load_u16_d16 v58, v245 offset:10304                      ; da982840 3a0000f5
	ds_load_u16_d16_hi v58, v245 offset:10448                   ; da9c28d0 3a0000f5
	ds_load_u16_d16 v59, v245 offset:10592                      ; da982960 3b0000f5
	ds_load_u16_d16_hi v59, v245 offset:10736                   ; da9c29f0 3b0000f5
	ds_load_u16_d16 v60, v245 offset:10880                      ; da982a80 3c0000f5
	ds_load_u16_d16_hi v60, v245 offset:11024                   ; da9c2b10 3c0000f5
	ds_load_u16_d16 v61, v245 offset:11168                      ; da982ba0 3d0000f5
	ds_load_u16_d16_hi v61, v245 offset:11312                   ; da9c2c30 3d0000f5
	ds_load_u16_d16 v62, v245 offset:11456                      ; da982cc0 3e0000f5
	ds_load_u16_d16_hi v62, v245 offset:11600                   ; da9c2d50 3e0000f5
	ds_load_u16_d16 v63, v245 offset:11744                      ; da982de0 3f0000f5
	ds_load_u16_d16_hi v63, v245 offset:11888                   ; da9c2e70 3f0000f5
	ds_load_u16_d16 v96, v244 offset:9728                       ; da982600 600000f4
	ds_load_u16_d16_hi v96, v244 offset:9872                    ; da9c2690 600000f4
	ds_load_u16_d16 v97, v244 offset:10016                      ; da982720 610000f4
	ds_load_u16_d16_hi v97, v244 offset:10160                   ; da9c27b0 610000f4
	ds_load_u16_d16 v98, v244 offset:10304                      ; da982840 620000f4
	ds_load_u16_d16_hi v98, v244 offset:10448                   ; da9c28d0 620000f4
	ds_load_u16_d16 v99, v244 offset:10592                      ; da982960 630000f4
	ds_load_u16_d16_hi v99, v244 offset:10736                   ; da9c29f0 630000f4
	ds_load_u16_d16 v100, v244 offset:10880                     ; da982a80 640000f4
	ds_load_u16_d16_hi v100, v244 offset:11024                  ; da9c2b10 640000f4
	ds_load_u16_d16 v101, v244 offset:11168                     ; da982ba0 650000f4
	ds_load_u16_d16_hi v101, v244 offset:11312                  ; da9c2c30 650000f4
	ds_load_u16_d16 v102, v244 offset:11456                     ; da982cc0 660000f4
	ds_load_u16_d16_hi v102, v244 offset:11600                  ; da9c2d50 660000f4
	ds_load_u16_d16 v103, v244 offset:11744                     ; da982de0 670000f4
	ds_load_u16_d16_hi v103, v244 offset:11888                  ; da9c2e70 670000f4
	ds_load_b64 v[104:105], v243 offset:2592                    ; d9d80a20 680000f3
	ds_load_b64 v[106:107], v243 offset:2600                    ; d9d80a28 6a0000f3
	ds_load_b64 v[108:109], v243 offset:2608                    ; d9d80a30 6c0000f3
	ds_load_b64 v[110:111], v243 offset:2616                    ; d9d80a38 6e0000f3
	ds_load_b64 v[128:129], v243 offset:3872                    ; d9d80f20 800000f3
	ds_load_b64 v[130:131], v243 offset:3880                    ; d9d80f28 820000f3
	ds_load_b64 v[132:133], v243 offset:3888                    ; d9d80f30 840000f3
	ds_load_b64 v[134:135], v243 offset:3896                    ; d9d80f38 860000f3
	ds_load_u16_d16 v136, v245 offset:12032                     ; da982f00 880000f5
	ds_load_u16_d16_hi v136, v245 offset:12176                  ; da9c2f90 880000f5
	ds_load_u16_d16 v137, v245 offset:12320                     ; da983020 890000f5
	ds_load_u16_d16_hi v137, v245 offset:12464                  ; da9c30b0 890000f5
	ds_load_u16_d16 v138, v245 offset:12608                     ; da983140 8a0000f5
	ds_load_u16_d16_hi v138, v245 offset:12752                  ; da9c31d0 8a0000f5
	ds_load_u16_d16 v139, v245 offset:12896                     ; da983260 8b0000f5
	ds_load_u16_d16_hi v139, v245 offset:13040                  ; da9c32f0 8b0000f5
	ds_load_u16_d16 v140, v245 offset:13184                     ; da983380 8c0000f5
	ds_load_u16_d16_hi v140, v245 offset:13328                  ; da9c3410 8c0000f5
	ds_load_u16_d16 v141, v245 offset:13472                     ; da9834a0 8d0000f5
	ds_load_u16_d16_hi v141, v245 offset:13616                  ; da9c3530 8d0000f5
	ds_load_u16_d16 v142, v245 offset:13760                     ; da9835c0 8e0000f5
	ds_load_u16_d16_hi v142, v245 offset:13904                  ; da9c3650 8e0000f5
	ds_load_u16_d16 v143, v245 offset:14048                     ; da9836e0 8f0000f5
	ds_load_u16_d16_hi v143, v245 offset:14192                  ; da9c3770 8f0000f5
	ds_load_u16_d16 v144, v244 offset:12032                     ; da982f00 900000f4
	ds_load_u16_d16_hi v144, v244 offset:12176                  ; da9c2f90 900000f4
	ds_load_u16_d16 v145, v244 offset:12320                     ; da983020 910000f4
	ds_load_u16_d16_hi v145, v244 offset:12464                  ; da9c30b0 910000f4
	ds_load_u16_d16 v146, v244 offset:12608                     ; da983140 920000f4
	ds_load_u16_d16_hi v146, v244 offset:12752                  ; da9c31d0 920000f4
	ds_load_u16_d16 v147, v244 offset:12896                     ; da983260 930000f4
	ds_load_u16_d16_hi v147, v244 offset:13040                  ; da9c32f0 930000f4
	ds_load_u16_d16 v148, v244 offset:13184                     ; da983380 940000f4
	v_cndmask_b32_e64 v4, 0, v152, s42                          ; d5010004 00ab3080
	v_add_nc_u32_e32 v6, 48, v11                                ; 4a0c16b0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v7, v6, s15                                    ; d72d0007 00001f06
	v_lshrrev_b32_e32 v7, 2, v7                                 ; 320e0e82
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_mul_hi_u32 v9, v7, s15                                    ; d72d0009 00001f07
	v_mul_lo_u32 v8, 6, v7                                      ; d72c0008 00020e86
	v_lshrrev_b32_e32 v9, 1, v9                                 ; 32121281
	v_sub_nc_u32_e32 v6, v6, v8                                 ; 4c0c1106
	v_lshl_add_u32 v10, v9, 1, v9                               ; d646000a 04250309
	v_add_nc_u32_e32 v9, v5, v9                                 ; 4a121305
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_lshlrev_b32_e32 v12, 2, v6                                ; 30180c82
	v_sub_nc_u32_e32 v10, v7, v10                               ; 4c141507
	v_cmp_gt_u32_e64 s83, s9, v9                                ; d44c0053 00021209
	v_add_nc_u32_e32 v14, 2, v12                                ; 4a1c1882
	v_cmp_gt_u32_e64 s84, 24, v12                               ; d44c0054 00021898
	v_add_nc_u32_e32 v13, 1, v12                                ; 4a1a1881
	v_add_nc_u32_e32 v12, 3, v12                                ; 4a181883
	v_add_nc_u32_e32 v10, v3, v10                               ; 4a141503
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v10                            ; 7c981408
	s_and_b32 s83, s83, vcc_lo                                  ; 8b536a53
	v_cmp_gt_u32_e32 vcc_lo, 9, v7                              ; 7c980e89
	s_and_b32 vcc_lo, s83, vcc_lo                               ; 8b6a6a53
	v_cndmask_b32_e32 v114, 0, v10, vcc_lo                      ; 02e41480
	v_dual_cndmask_b32 v116, 0, v6 :: v_dual_cndmask_b32 v115, 0, v9 ; ca520c80 74721280
	image_load v[6:7], v[114:116], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080672
	ds_load_u16_d16_hi v148, v244 offset:13328                  ; da9c3410 940000f4
	ds_load_u16_d16 v149, v244 offset:13472                     ; da9834a0 950000f4
	ds_load_u16_d16_hi v149, v244 offset:13616                  ; da9c3530 950000f4
	ds_load_u16_d16 v150, v244 offset:13760                     ; da9835c0 960000f4
	v_cndmask_b32_e64 v117, 0, v152, s41                        ; d5010075 00a73080
	v_cmp_gt_u32_e64 s86, 24, v14                               ; d44c0056 00021c98
	v_cmp_gt_u32_e64 s85, 24, v13                               ; d44c0055 00021a98
	v_cmp_gt_u32_e64 s87, 24, v12                               ; d44c0057 00021898
	v_add_nc_u32_e32 v11, 49, v11                               ; 4a1616b1
	s_and_b32 s84, vcc_lo, s84                                  ; 8b54546a
	v_lshl_or_b32 v4, v4, 16, v117                              ; d6560004 05d52104
	v_cndmask_b32_e64 v118, 0, v152, s44                        ; d5010076 00b33080
	s_and_b32 s85, vcc_lo, s85                                  ; 8b55556a
	s_and_b32 s86, vcc_lo, s86                                  ; 8b56566a
	s_and_b32 s87, vcc_lo, s87                                  ; 8b57576a
	v_mul_hi_u32 v119, v11, s15                                 ; d72d0077 00001f0b
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v119, 2, v119                             ; 32eeee82
	v_mul_lo_u32 v151, 6, v119                                  ; d72c0097 0002ee86
	v_mul_hi_u32 v153, v119, s15                                ; d72d0099 00001f77
	v_sub_nc_u32_e32 v11, v11, v151                             ; 4c172f0b
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v153, 1, v153                             ; 33333281
	v_lshlrev_b32_e32 v155, 2, v11                              ; 31361682
	v_lshl_add_u32 v154, v153, 1, v153                          ; d646009a 06650399
	v_add_nc_u32_e32 v5, v5, v153                               ; 4a0b3305
	v_add_nc_u32_e32 v157, 2, v155                              ; 4b3b3682
	v_cmp_gt_u32_e64 s89, 24, v155                              ; d44c0059 00033698
	v_add_nc_u32_e32 v156, 1, v155                              ; 4b393681
	v_add_nc_u32_e32 v155, 3, v155                              ; 4b373683
	v_sub_nc_u32_e32 v154, v119, v154                           ; 4d353577
	v_cmp_gt_u32_e64 s88, s9, v5                                ; d44c0058 00020a09
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v3, v3, v154                               ; 4a073503
	v_cmp_gt_u32_e32 vcc_lo, s8, v3                             ; 7c980608
	s_and_b32 s88, s88, vcc_lo                                  ; 8b586a58
	v_cmp_gt_u32_e32 vcc_lo, 9, v119                            ; 7c98ee89
	s_and_b32 vcc_lo, s88, vcc_lo                               ; 8b6a6a58
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v165, 0, v5 :: v_dual_cndmask_b32 v166, 0, v11 ; ca520a80 a5a61680
	v_cndmask_b32_e32 v164, 0, v3, vcc_lo                       ; 03480680
	image_load v[8:9], v[164:166], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000808a4
	ds_load_u16_d16_hi v150, v244 offset:13904                  ; da9c3650 960000f4
	ds_load_u16_d16 v151, v244 offset:14048                     ; da9836e0 970000f4
	v_cmp_gt_u32_e64 s91, 24, v157                              ; d44c005b 00033a98
	v_cndmask_b32_e64 v167, 0, v152, s43                        ; d50100a7 00af3080
	v_cmp_gt_u32_e64 s90, 24, v156                              ; d44c005a 00033898
	v_cmp_gt_u32_e64 s92, 24, v155                              ; d44c005c 00033698
	v_cndmask_b32_e64 v168, 0, v152, s47                        ; d50100a8 00bf3080
	v_cndmask_b32_e64 v169, 0, v152, s46                        ; d50100a9 00bb3080
	s_and_b32 s89, vcc_lo, s89                                  ; 8b59596a
	v_add_nc_u32_e32 v170, 48, v43                              ; 4b5456b0
	v_lshl_or_b32 v118, v118, 16, v167                          ; d6560076 069d2176
	s_and_b32 s90, vcc_lo, s90                                  ; 8b5a5a6a
	s_and_b32 s91, vcc_lo, s91                                  ; 8b5b5b6a
	s_and_b32 s92, vcc_lo, s92                                  ; 8b5c5c6a
	v_mul_hi_u32 v171, v170, s15                                ; d72d00ab 00001faa
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v171, 2, v171                             ; 33575682
	v_mul_lo_u32 v172, 6, v171                                  ; d72c00ac 00035686
	v_mul_hi_u32 v173, v171, s15                                ; d72d00ad 00001fab
	v_sub_nc_u32_e32 v170, v170, v172                           ; 4d5559aa
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v173, 1, v173                             ; 335b5a81
	v_lshlrev_b32_e32 v175, 2, v170                             ; 315f5482
	v_lshl_add_u32 v174, v173, 1, v173                          ; d64600ae 06b503ad
	v_add_nc_u32_e32 v173, v37, v173                            ; 4b5b5b25
	v_add_nc_u32_e32 v176, 1, v175                              ; 4b615e81
	v_cmp_gt_u32_e64 s94, 24, v175                              ; d44c005e 00035e98
	v_add_nc_u32_e32 v177, 2, v175                              ; 4b635e82
	v_sub_nc_u32_e32 v174, v171, v174                           ; 4d5d5dab
	v_cmp_gt_u32_e64 s93, s9, v173                              ; d44c005d 00035a09
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v174, v36, v174                            ; 4b5d5d24
	v_cmp_gt_u32_e32 vcc_lo, s8, v174                           ; 7c995c08
	s_and_b32 s93, s93, vcc_lo                                  ; 8b5d6a5d
	v_cmp_gt_u32_e32 vcc_lo, 9, v171                            ; 7c995689
	s_and_b32 vcc_lo, s93, vcc_lo                               ; 8b6a6a5d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v185, 0, v173 :: v_dual_cndmask_b32 v186, 0, v170 ; ca535a80 b9bb5480
	v_dual_cndmask_b32 v184, 0, v174 :: v_dual_add_nc_u32 v175, 3, v175 ; ca615c80 b8af5e83
	image_load v[10:11], v[184:186], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080ab8
	ds_load_u16_d16_hi v151, v244 offset:14192                  ; da9c3770 970000f4
	v_cmp_gt_u32_e64 s95, 24, v176                              ; d44c005f 00036098
	v_cmp_gt_u32_e64 s96, 24, v177                              ; d44c0060 00036298
	v_add_nc_u32_e32 v43, 49, v43                               ; 4a5656b1
	s_and_b32 s94, vcc_lo, s94                                  ; 8b5e5e6a
	v_cmp_gt_u32_e64 s98, 24, v175                              ; d44c0062 00035e98
	s_and_b32 s95, vcc_lo, s95                                  ; 8b5f5f6a
	s_and_b32 s96, vcc_lo, s96                                  ; 8b60606a
	v_lshl_or_b32 v168, v168, 16, v169                          ; d65600a8 06a521a8
	v_cndmask_b32_e64 v187, 0, v152, s49                        ; d50100bb 00c73080
	v_mul_hi_u32 v214, v43, s15                                 ; d72d00d6 00001f2b
	v_cndmask_b32_e64 v212, 0, v152, s48                        ; d50100d4 00c33080
	s_and_b32 s98, vcc_lo, s98                                  ; 8b62626a
	v_cndmask_b32_e64 v213, 0, v152, s52                        ; d50100d5 00d33080
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a2
	v_lshl_or_b32 v187, v187, 16, v212                          ; d65600bb 075121bb
	v_lshrrev_b32_e32 v214, 2, v214                             ; 33adac82
	v_mul_lo_u32 v215, 6, v214                                  ; d72c00d7 0003ac86
	v_mul_hi_u32 v232, v214, s15                                ; d72d00e8 00001fd6
	v_sub_nc_u32_e32 v43, v43, v215                             ; 4c57af2b
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v232, 1, v232                             ; 33d1d081
	v_lshlrev_b32_e32 v234, 2, v43                              ; 31d45682
	v_lshl_add_u32 v233, v232, 1, v232                          ; d64600e9 07a103e8
	v_add_nc_u32_e32 v37, v37, v232                             ; 4a4bd125
	v_add_nc_u32_e32 v236, 2, v234                              ; 4bd9d482
	v_cmp_gt_u32_e64 s99, 24, v234                              ; d44c0063 0003d498
	v_add_nc_u32_e32 v235, 1, v234                              ; 4bd7d481
	v_sub_nc_u32_e32 v233, v214, v233                           ; 4dd3d3d6
	v_cmp_gt_u32_e64 s9, s9, v37                                ; d44c0009 00024a09
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v36, v36, v233                             ; 4a49d324
	v_cmp_gt_u32_e32 vcc_lo, s8, v36                            ; 7c984808
	s_and_b32 s9, s9, vcc_lo                                    ; 8b096a09
	v_cmp_gt_u32_e32 vcc_lo, 9, v214                            ; 7c99ac89
	s_and_b32 vcc_lo, s9, vcc_lo                                ; 8b6a6a09
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c9
	v_dual_cndmask_b32 v238, 0, v37 :: v_dual_cndmask_b32 v239, 0, v43 ; ca524a80 eeee5680
	v_dual_cndmask_b32 v237, 0, v36 :: v_dual_add_nc_u32 v234, 3, v234 ; ca604880 edebd483
	image_load v[12:13], v[237:239], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080ced
	v_add_nc_u32_e32 v66, s56, v66                              ; 4a848438
	v_lshrrev_b32_e32 v246, 2, v66                              ; 33ec8482
	v_cmp_gt_u32_e64 s102, 24, v236                             ; d44c0066 0003d898
	v_and_b32_e32 v66, 3, v66                                   ; 36848483
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_mul_lo_u32 v246, v246, s18                                ; d72c00f6 000025f6
	v_add_lshl_u32 v70, v246, v70, 2                            ; d6470046 020a8df6
	v_add_lshl_u32 v246, v246, v68, 2                           ; d64700f6 020a89f6
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c2
	v_add_lshl_u32 v70, v70, v66, 3                             ; d6470046 020e8546
	v_add_lshl_u32 v246, v246, v66, 3                           ; d64700f6 020e85f6
	v_cmp_gt_u32_e64 s101, 24, v235                             ; d44c0065 0003d698
	v_add_nc_u32_e32 v73, s56, v73                              ; 4a929238
	v_lshrrev_b32_e32 v247, 2, v73                              ; 33ee9282
	v_cndmask_b32_e64 v240, 0, v152, s51                        ; d50100f0 00cf3080
	v_and_b32_e32 v73, 3, v73                                   ; 36929283
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_mul_lo_u32 v247, v247, s18                                ; d72c00f7 000025f7
	v_add_lshl_u32 v77, v247, v77, 2                            ; d647004d 020a9bf7
	v_add_lshl_u32 v247, v247, v75, 2                           ; d64700f7 020a97f7
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c2
	v_add_lshl_u32 v77, v77, v73, 3                             ; d647004d 020e934d
	v_add_lshl_u32 v247, v247, v73, 3                           ; d64700f7 020e93f7
	s_and_b32 s99, vcc_lo, s99                                  ; 8b63636a
	v_add_nc_u32_e32 v81, s56, v81                              ; 4aa2a238
	v_lshrrev_b32_e32 v248, 2, v81                              ; 33f0a282
	v_cmp_gt_u32_e64 s103, 24, v234                             ; d44c0067 0003d498
	v_and_b32_e32 v81, 3, v81                                   ; 36a2a283
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_mul_lo_u32 v248, v248, s18                                ; d72c00f8 000025f8
	v_add_lshl_u32 v85, v248, v85, 2                            ; d6470055 020aabf8
	v_add_lshl_u32 v248, v248, v83, 2                           ; d64700f8 020aa7f8
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c2
	v_add_lshl_u32 v85, v85, v81, 3                             ; d6470055 020ea355
	v_add_lshl_u32 v248, v248, v81, 3                           ; d64700f8 020ea3f8
	s_and_b32 s101, vcc_lo, s101                                ; 8b65656a
	v_add_nc_u32_e32 v89, s56, v89                              ; 4ab2b238
	v_lshrrev_b32_e32 v249, 2, v89                              ; 33f2b282
	s_and_b32 s102, vcc_lo, s102                                ; 8b66666a
	v_and_b32_e32 v89, 3, v89                                   ; 36b2b283
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v249, v249, s18                                ; d72c00f9 000025f9
	v_add_lshl_u32 v93, v249, v93, 2                            ; d647005d 020abbf9
	v_add_lshl_u32 v249, v249, v91, 2                           ; d64700f9 020ab7f9
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v93, v93, v89, 3                             ; d647005d 020eb35d
	v_add_lshl_u32 v249, v249, v89, 3                           ; d64700f9 020eb3f9
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[156:157], v70, s[24:27], 0 offen          ; e0540000 80469c46
	buffer_load_b64 v[158:159], v246, s[24:27], 0 offen         ; e0540000 80469ef6
	buffer_load_b64 v[68:69], v77, s[24:27], 0 offen            ; e0540000 8046444d
	buffer_load_b64 v[70:71], v247, s[24:27], 0 offen           ; e0540000 804646f7
	buffer_load_b64 v[72:73], v85, s[24:27], 0 offen            ; e0540000 80464855
	buffer_load_b64 v[74:75], v248, s[24:27], 0 offen           ; e0540000 80464af8
	buffer_load_b64 v[164:165], v93, s[24:27], 0 offen          ; e0540000 8046a45d
	buffer_load_b64 v[166:167], v249, s[24:27], 0 offen         ; e0540000 8046a6f9
	s_and_b32 s103, vcc_lo, s103                                ; 8b67676a
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[24:31], v[56:63], v[192:199] ; cc4040c0 1f027118
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[120:127], v[24:31], v[96:103], v[120:127] ; cc404078 1de2c118
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v24, v38, v4                                  ; 36300926
	v_and_b32_e32 v25, v39, v118                                ; 3632ed27
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v26, v40, v168                                ; 36355128
	v_and_b32_e32 v27, v41, v187                                ; 36377729
	v_lshl_or_b32 v213, v213, 16, v240                          ; d65600d5 07c121d5
	v_cndmask_b32_e64 v250, 0, v152, s54                        ; d50100fa 00db3080
	v_cndmask_b32_e64 v251, 0, v152, s53                        ; d50100fb 00d73080
	v_cndmask_b32_e64 v252, 0, v152, s59                        ; d50100fc 00ef3080
	v_cndmask_b32_e64 v253, 0, v152, s58                        ; d50100fd 00eb3080
	v_cndmask_b32_e64 v254, 0, v152, s61                        ; d50100fe 00f73080
	v_cndmask_b32_e64 v255, 0, v152, s60                        ; d50100ff 00f33080
	v_wmma_f32_16x16x16_f16 v[200:207], v[48:55], v[56:63], v[200:207] ; cc4040c8 1f227130
	v_wmma_f32_16x16x16_f16 v[16:23], v[48:55], v[96:103], v[16:23] ; cc404010 1c42c130
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[192:199], v[104:111], v[136:143], v[192:199] ; cc4040c0 1f031168
	v_lshl_or_b32 v250, v250, 16, v251                          ; d65600fa 07ed21fa
	v_lshl_or_b32 v252, v252, 16, v253                          ; d65600fc 07f521fc
	v_lshl_or_b32 v254, v254, 16, v255                          ; d65600fe 07fd21fe
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[120:127], v[104:111], v[144:151], v[120:127] ; cc404078 1de32168
	v_wmma_f32_16x16x16_f16 v[200:207], v[128:135], v[136:143], v[200:207] ; cc4040c8 1f231180
	v_wmma_f32_16x16x16_f16 v[16:23], v[128:135], v[144:151], v[16:23] ; cc404010 1c432180
	ds_store_b128 v2, v[24:27]                                  ; db7c0000 00001802
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v24, v44, v213                                ; 3631ab2c
	v_and_b32_e32 v25, v45, v250                                ; 3633f52d
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v26, v46, v252                                ; 3635f92e
	v_and_b32_e32 v27, v47, v254                                ; 3637fd2f
	ds_store_b128 v35, v[24:27]                                 ; db7c0000 00001823
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v65, v[180:183] offset:5120                   ; db7c1400 0000b441
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v33, v[216:219] offset:5120                   ; db7c1400 0000d821
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v80, v[220:223] offset:5120                   ; db7c1400 0000dc50
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v88, v[228:231] offset:5120                   ; db7c1400 0000e458
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[24:25], v243                                  ; d9d80000 180000f3
	ds_load_b64 v[26:27], v243 offset:8                         ; d9d80008 1a0000f3
	ds_load_b64 v[28:29], v243 offset:16                        ; d9d80010 1c0000f3
	ds_load_b64 v[30:31], v243 offset:24                        ; d9d80018 1e0000f3
	ds_load_b64 v[40:41], v243 offset:1280                      ; d9d80500 280000f3
	ds_load_b64 v[42:43], v243 offset:1288                      ; d9d80508 2a0000f3
	ds_load_b64 v[44:45], v243 offset:1296                      ; d9d80510 2c0000f3
	ds_load_b64 v[46:47], v243 offset:1304                      ; d9d80518 2e0000f3
	ds_load_u16_d16 v48, v245 offset:5120                       ; da981400 300000f5
	ds_load_u16_d16_hi v48, v245 offset:5264                    ; da9c1490 300000f5
	ds_load_u16_d16 v49, v245 offset:5408                       ; da981520 310000f5
	ds_load_u16_d16_hi v49, v245 offset:5552                    ; da9c15b0 310000f5
	ds_load_u16_d16 v50, v245 offset:5696                       ; da981640 320000f5
	ds_load_u16_d16_hi v50, v245 offset:5840                    ; da9c16d0 320000f5
	ds_load_u16_d16 v51, v245 offset:5984                       ; da981760 330000f5
	ds_load_u16_d16_hi v51, v245 offset:6128                    ; da9c17f0 330000f5
	ds_load_u16_d16 v52, v245 offset:6272                       ; da981880 340000f5
	ds_load_u16_d16_hi v52, v245 offset:6416                    ; da9c1910 340000f5
	ds_load_u16_d16 v53, v245 offset:6560                       ; da9819a0 350000f5
	ds_load_u16_d16_hi v53, v245 offset:6704                    ; da9c1a30 350000f5
	ds_load_u16_d16 v54, v245 offset:6848                       ; da981ac0 360000f5
	ds_load_u16_d16_hi v54, v245 offset:6992                    ; da9c1b50 360000f5
	ds_load_u16_d16 v55, v245 offset:7136                       ; da981be0 370000f5
	ds_load_u16_d16_hi v55, v245 offset:7280                    ; da9c1c70 370000f5
	ds_load_u16_d16 v56, v244 offset:5120                       ; da981400 380000f4
	ds_load_u16_d16_hi v56, v244 offset:5264                    ; da9c1490 380000f4
	ds_load_u16_d16 v57, v244 offset:5408                       ; da981520 390000f4
	ds_load_u16_d16_hi v57, v244 offset:5552                    ; da9c15b0 390000f4
	ds_load_u16_d16 v58, v244 offset:5696                       ; da981640 3a0000f4
	ds_load_u16_d16_hi v58, v244 offset:5840                    ; da9c16d0 3a0000f4
	ds_load_u16_d16 v59, v244 offset:5984                       ; da981760 3b0000f4
	ds_load_u16_d16_hi v59, v244 offset:6128                    ; da9c17f0 3b0000f4
	ds_load_u16_d16 v60, v244 offset:6272                       ; da981880 3c0000f4
	ds_load_u16_d16_hi v60, v244 offset:6416                    ; da9c1910 3c0000f4
	ds_load_u16_d16 v61, v244 offset:6560                       ; da9819a0 3d0000f4
	ds_load_u16_d16_hi v61, v244 offset:6704                    ; da9c1a30 3d0000f4
	ds_load_u16_d16 v62, v244 offset:6848                       ; da981ac0 3e0000f4
	ds_load_u16_d16_hi v62, v244 offset:6992                    ; da9c1b50 3e0000f4
	ds_load_u16_d16 v63, v244 offset:7136                       ; da981be0 3f0000f4
	ds_load_u16_d16_hi v63, v244 offset:7280                    ; da9c1c70 3f0000f4
	ds_load_b64 v[96:97], v243 offset:32                        ; d9d80020 600000f3
	ds_load_b64 v[98:99], v243 offset:40                        ; d9d80028 620000f3
	ds_load_b64 v[100:101], v243 offset:48                      ; d9d80030 640000f3
	ds_load_b64 v[102:103], v243 offset:56                      ; d9d80038 660000f3
	ds_load_b64 v[104:105], v243 offset:1312                    ; d9d80520 680000f3
	ds_load_b64 v[106:107], v243 offset:1320                    ; d9d80528 6a0000f3
	ds_load_b64 v[108:109], v243 offset:1328                    ; d9d80530 6c0000f3
	ds_load_b64 v[110:111], v243 offset:1336                    ; d9d80538 6e0000f3
	ds_load_u16_d16 v128, v245 offset:7424                      ; da981d00 800000f5
	ds_load_u16_d16_hi v128, v245 offset:7568                   ; da9c1d90 800000f5
	ds_load_u16_d16 v129, v245 offset:7712                      ; da981e20 810000f5
	ds_load_u16_d16_hi v129, v245 offset:7856                   ; da9c1eb0 810000f5
	ds_load_u16_d16 v130, v245 offset:8000                      ; da981f40 820000f5
	ds_load_u16_d16_hi v130, v245 offset:8144                   ; da9c1fd0 820000f5
	ds_load_u16_d16 v131, v245 offset:8288                      ; da982060 830000f5
	ds_load_u16_d16_hi v131, v245 offset:8432                   ; da9c20f0 830000f5
	ds_load_u16_d16 v132, v245 offset:8576                      ; da982180 840000f5
	ds_load_u16_d16_hi v132, v245 offset:8720                   ; da9c2210 840000f5
	ds_load_u16_d16 v133, v245 offset:8864                      ; da9822a0 850000f5
	ds_load_u16_d16_hi v133, v245 offset:9008                   ; da9c2330 850000f5
	ds_load_u16_d16 v134, v245 offset:9152                      ; da9823c0 860000f5
	ds_load_u16_d16_hi v134, v245 offset:9296                   ; da9c2450 860000f5
	ds_load_u16_d16 v135, v245 offset:9440                      ; da9824e0 870000f5
	ds_load_u16_d16_hi v135, v245 offset:9584                   ; da9c2570 870000f5
	ds_load_u16_d16 v136, v244 offset:7424                      ; da981d00 880000f4
	ds_load_u16_d16_hi v136, v244 offset:7568                   ; da9c1d90 880000f4
	ds_load_u16_d16 v137, v244 offset:7712                      ; da981e20 890000f4
	ds_load_u16_d16_hi v137, v244 offset:7856                   ; da9c1eb0 890000f4
	ds_load_u16_d16 v138, v244 offset:8000                      ; da981f40 8a0000f4
	ds_load_u16_d16_hi v138, v244 offset:8144                   ; da9c1fd0 8a0000f4
	ds_load_u16_d16 v139, v244 offset:8288                      ; da982060 8b0000f4
	ds_load_u16_d16_hi v139, v244 offset:8432                   ; da9c20f0 8b0000f4
	ds_load_u16_d16 v140, v244 offset:8576                      ; da982180 8c0000f4
	ds_load_u16_d16_hi v140, v244 offset:8720                   ; da9c2210 8c0000f4
	ds_load_u16_d16 v141, v244 offset:8864                      ; da9822a0 8d0000f4
	ds_load_u16_d16_hi v141, v244 offset:9008                   ; da9c2330 8d0000f4
	ds_load_u16_d16 v142, v244 offset:9152                      ; da9823c0 8e0000f4
	ds_load_u16_d16_hi v142, v244 offset:9296                   ; da9c2450 8e0000f4
	ds_load_u16_d16 v143, v244 offset:9440                      ; da9824e0 8f0000f4
	ds_load_u16_d16_hi v143, v244 offset:9584                   ; da9c2570 8f0000f4
	v_cndmask_b32_e64 v255, 0, v152, s64                        ; d50100ff 01033080
	v_cndmask_b32_e64 v1, 0, v152, s63                          ; d5010001 00ff3080
	v_cndmask_b32_e64 v3, 0, v152, s66                          ; d5010003 010b3080
	v_cndmask_b32_e64 v4, 0, v152, s65                          ; d5010004 01073080
	v_cndmask_b32_e64 v5, 0, v152, s69                          ; d5010005 01173080
	v_cndmask_b32_e64 v14, 0, v152, s68                         ; d501000e 01133080
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[24:31], v[48:55], v[192:199] ; cc4040c0 1f026118
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[120:127], v[24:31], v[56:63], v[120:127] ; cc404078 1de27118
	v_cndmask_b32_e64 v15, 0, v152, s71                         ; d501000f 011f3080
	v_cndmask_b32_e64 v32, 0, v152, s70                         ; d5010020 011b3080
	v_cndmask_b32_e64 v34, 0, v152, s74                         ; d5010022 012b3080
	v_cndmask_b32_e64 v36, 0, v152, s73                         ; d5010024 01273080
	v_cndmask_b32_e64 v37, 0, v152, s76                         ; d5010025 01333080
	v_lshl_or_b32 v255, v255, 16, v1                            ; d65600ff 040521ff
	v_lshl_or_b32 v3, v3, 16, v4                                ; d6560003 04112103
	v_lshl_or_b32 v5, v5, 16, v14                               ; d6560005 04392105
	v_cndmask_b32_e64 v38, 0, v152, s75                         ; d5010026 012f3080
	v_cndmask_b32_e64 v39, 0, v152, s79                         ; d5010027 013f3080
	v_cndmask_b32_e64 v64, 0, v152, s78                         ; d5010040 013b3080
	v_cndmask_b32_e64 v66, 0, v152, s81                         ; d5010042 01473080
	v_cndmask_b32_e64 v67, 0, v152, s80                         ; d5010043 01433080
	v_wmma_f32_16x16x16_f16 v[200:207], v[40:47], v[48:55], v[200:207] ; cc4040c8 1f226128
	v_lshl_or_b32 v15, v15, 16, v32                             ; d656000f 0481210f
	v_wmma_f32_16x16x16_f16 v[16:23], v[40:47], v[56:63], v[16:23] ; cc404010 1c427128
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[192:199], v[96:103], v[128:135], v[192:199] ; cc4040c0 1f030160
	v_lshl_or_b32 v34, v34, 16, v36                             ; d6560022 04912122
	s_waitcnt vmcnt(23)                                         ; bf895ff7
	v_and_b32_e32 v24, v78, v255                                ; 3631ff4e
	v_and_b32_e32 v25, v79, v3                                  ; 3632074f
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	v_and_b32_e32 v26, v86, v5                                  ; 36340b56
	v_lshl_or_b32 v37, v37, 16, v38                             ; d6560025 04992125
	v_lshl_or_b32 v39, v39, 16, v64                             ; d6560027 05012127
	v_lshl_or_b32 v66, v66, 16, v67                             ; d6560042 050d2142
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[120:127], v[96:103], v[136:143], v[120:127] ; cc404078 1de31160
	v_and_b32_e32 v27, v87, v15                                 ; 36361f57
	v_wmma_f32_16x16x16_f16 v[200:207], v[104:111], v[128:135], v[200:207] ; cc4040c8 1f230168
	v_wmma_f32_16x16x16_f16 v[16:23], v[104:111], v[136:143], v[16:23] ; cc404010 1c431168
	ds_store_b128 v2, v[24:27] offset:2560                      ; db7c0a00 00001802
	s_waitcnt vmcnt(21)                                         ; bf8957f7
	v_and_b32_e32 v24, v94, v34                                 ; 3630455e
	v_and_b32_e32 v25, v95, v37                                 ; 36324b5f
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	v_and_b32_e32 v26, v112, v39                                ; 36344f70
	v_and_b32_e32 v27, v113, v66                                ; 36368571
	ds_store_b128 v35, v[24:27] offset:2560                     ; db7c0a00 00001823
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v65, v[160:163] offset:9728                   ; db7c2600 0000a041
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v33, v[188:191] offset:9728                   ; db7c2600 0000bc21
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v80, v[208:211] offset:9728                   ; db7c2600 0000d050
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v88, v[224:227] offset:9728                   ; db7c2600 0000e058
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[24:25], v243 offset:2560                      ; d9d80a00 180000f3
	ds_load_b64 v[26:27], v243 offset:2568                      ; d9d80a08 1a0000f3
	ds_load_b64 v[28:29], v243 offset:2576                      ; d9d80a10 1c0000f3
	ds_load_b64 v[30:31], v243 offset:2584                      ; d9d80a18 1e0000f3
	ds_load_b64 v[40:41], v243 offset:3840                      ; d9d80f00 280000f3
	ds_load_b64 v[42:43], v243 offset:3848                      ; d9d80f08 2a0000f3
	ds_load_b64 v[44:45], v243 offset:3856                      ; d9d80f10 2c0000f3
	ds_load_b64 v[46:47], v243 offset:3864                      ; d9d80f18 2e0000f3
	ds_load_u16_d16 v48, v245 offset:9728                       ; da982600 300000f5
	ds_load_u16_d16_hi v48, v245 offset:9872                    ; da9c2690 300000f5
	ds_load_u16_d16 v49, v245 offset:10016                      ; da982720 310000f5
	ds_load_u16_d16_hi v49, v245 offset:10160                   ; da9c27b0 310000f5
	ds_load_u16_d16 v50, v245 offset:10304                      ; da982840 320000f5
	ds_load_u16_d16_hi v50, v245 offset:10448                   ; da9c28d0 320000f5
	ds_load_u16_d16 v51, v245 offset:10592                      ; da982960 330000f5
	ds_load_u16_d16_hi v51, v245 offset:10736                   ; da9c29f0 330000f5
	ds_load_u16_d16 v52, v245 offset:10880                      ; da982a80 340000f5
	ds_load_u16_d16_hi v52, v245 offset:11024                   ; da9c2b10 340000f5
	ds_load_u16_d16 v53, v245 offset:11168                      ; da982ba0 350000f5
	ds_load_u16_d16_hi v53, v245 offset:11312                   ; da9c2c30 350000f5
	ds_load_u16_d16 v54, v245 offset:11456                      ; da982cc0 360000f5
	ds_load_u16_d16_hi v54, v245 offset:11600                   ; da9c2d50 360000f5
	ds_load_u16_d16 v55, v245 offset:11744                      ; da982de0 370000f5
	ds_load_u16_d16_hi v55, v245 offset:11888                   ; da9c2e70 370000f5
	ds_load_u16_d16 v56, v244 offset:9728                       ; da982600 380000f4
	ds_load_u16_d16_hi v56, v244 offset:9872                    ; da9c2690 380000f4
	ds_load_u16_d16 v57, v244 offset:10016                      ; da982720 390000f4
	ds_load_u16_d16_hi v57, v244 offset:10160                   ; da9c27b0 390000f4
	ds_load_u16_d16 v58, v244 offset:10304                      ; da982840 3a0000f4
	ds_load_u16_d16_hi v58, v244 offset:10448                   ; da9c28d0 3a0000f4
	ds_load_u16_d16 v59, v244 offset:10592                      ; da982960 3b0000f4
	ds_load_u16_d16_hi v59, v244 offset:10736                   ; da9c29f0 3b0000f4
	ds_load_u16_d16 v60, v244 offset:10880                      ; da982a80 3c0000f4
	ds_load_u16_d16_hi v60, v244 offset:11024                   ; da9c2b10 3c0000f4
	ds_load_u16_d16 v61, v244 offset:11168                      ; da982ba0 3d0000f4
	ds_load_u16_d16_hi v61, v244 offset:11312                   ; da9c2c30 3d0000f4
	ds_load_u16_d16 v62, v244 offset:11456                      ; da982cc0 3e0000f4
	ds_load_u16_d16_hi v62, v244 offset:11600                   ; da9c2d50 3e0000f4
	ds_load_u16_d16 v63, v244 offset:11744                      ; da982de0 3f0000f4
	ds_load_u16_d16_hi v63, v244 offset:11888                   ; da9c2e70 3f0000f4
	ds_load_b64 v[96:97], v243 offset:2592                      ; d9d80a20 600000f3
	ds_load_b64 v[98:99], v243 offset:2600                      ; d9d80a28 620000f3
	ds_load_b64 v[100:101], v243 offset:2608                    ; d9d80a30 640000f3
	ds_load_b64 v[102:103], v243 offset:2616                    ; d9d80a38 660000f3
	ds_load_b64 v[104:105], v243 offset:3872                    ; d9d80f20 680000f3
	ds_load_b64 v[106:107], v243 offset:3880                    ; d9d80f28 6a0000f3
	ds_load_b64 v[108:109], v243 offset:3888                    ; d9d80f30 6c0000f3
	ds_load_b64 v[110:111], v243 offset:3896                    ; d9d80f38 6e0000f3
	ds_load_u16_d16 v112, v245 offset:12032                     ; da982f00 700000f5
	ds_load_u16_d16_hi v112, v245 offset:12176                  ; da9c2f90 700000f5
	ds_load_u16_d16 v113, v245 offset:12320                     ; da983020 710000f5
	ds_load_u16_d16_hi v113, v245 offset:12464                  ; da9c30b0 710000f5
	ds_load_u16_d16 v114, v245 offset:12608                     ; da983140 720000f5
	ds_load_u16_d16_hi v114, v245 offset:12752                  ; da9c31d0 720000f5
	ds_load_u16_d16 v115, v245 offset:12896                     ; da983260 730000f5
	ds_load_u16_d16_hi v115, v245 offset:13040                  ; da9c32f0 730000f5
	ds_load_u16_d16 v116, v245 offset:13184                     ; da983380 740000f5
	ds_load_u16_d16_hi v116, v245 offset:13328                  ; da9c3410 740000f5
	ds_load_u16_d16 v117, v245 offset:13472                     ; da9834a0 750000f5
	ds_load_u16_d16_hi v117, v245 offset:13616                  ; da9c3530 750000f5
	ds_load_u16_d16 v118, v245 offset:13760                     ; da9835c0 760000f5
	ds_load_u16_d16_hi v118, v245 offset:13904                  ; da9c3650 760000f5
	ds_load_u16_d16 v119, v245 offset:14048                     ; da9836e0 770000f5
	ds_load_u16_d16_hi v119, v245 offset:14192                  ; da9c3770 770000f5
	ds_load_u16_d16 v128, v244 offset:12032                     ; da982f00 800000f4
	ds_load_u16_d16_hi v128, v244 offset:12176                  ; da9c2f90 800000f4
	ds_load_u16_d16 v129, v244 offset:12320                     ; da983020 810000f4
	ds_load_u16_d16_hi v129, v244 offset:12464                  ; da9c30b0 810000f4
	ds_load_u16_d16 v130, v244 offset:12608                     ; da983140 820000f4
	ds_load_u16_d16_hi v130, v244 offset:12752                  ; da9c31d0 820000f4
	ds_load_u16_d16 v131, v244 offset:12896                     ; da983260 830000f4
	ds_load_u16_d16_hi v131, v244 offset:13040                  ; da9c32f0 830000f4
	ds_load_u16_d16 v132, v244 offset:13184                     ; da983380 840000f4
	ds_load_u16_d16_hi v132, v244 offset:13328                  ; da9c3410 840000f4
	ds_load_u16_d16 v133, v244 offset:13472                     ; da9834a0 850000f4
	ds_load_u16_d16_hi v133, v244 offset:13616                  ; da9c3530 850000f4
	ds_load_u16_d16 v134, v244 offset:13760                     ; da9835c0 860000f4
	ds_load_u16_d16_hi v134, v244 offset:13904                  ; da9c3650 860000f4
	ds_load_u16_d16 v135, v244 offset:14048                     ; da9836e0 870000f4
	ds_load_u16_d16_hi v135, v244 offset:14192                  ; da9c3770 870000f4
	v_cndmask_b32_e64 v76, 0, v152, s85                         ; d501004c 01573080
	v_cndmask_b32_e64 v77, 0, v152, s84                         ; d501004d 01533080
	v_cndmask_b32_e64 v78, 0, v152, s87                         ; d501004e 015f3080
	v_cndmask_b32_e64 v79, 0, v152, s86                         ; d501004f 015b3080
	v_cndmask_b32_e64 v81, 0, v152, s90                         ; d5010051 016b3080
	v_cndmask_b32_e64 v82, 0, v152, s89                         ; d5010052 01673080
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[24:31], v[48:55], v[192:199] ; cc4040c0 1f026118
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[120:127], v[24:31], v[56:63], v[120:127] ; cc404078 1de27118
	v_cndmask_b32_e64 v83, 0, v152, s92                         ; d5010053 01733080
	v_cndmask_b32_e64 v84, 0, v152, s91                         ; d5010054 016f3080
	v_cndmask_b32_e64 v85, 0, v152, s95                         ; d5010055 017f3080
	v_cndmask_b32_e64 v86, 0, v152, s94                         ; d5010056 017b3080
	v_cndmask_b32_e64 v87, 0, v152, s98                         ; d5010057 018b3080
	v_lshl_or_b32 v76, v76, 16, v77                             ; d656004c 0535214c
	v_lshl_or_b32 v78, v78, 16, v79                             ; d656004e 053d214e
	v_lshl_or_b32 v81, v81, 16, v82                             ; d6560051 05492151
	v_cndmask_b32_e64 v89, 0, v152, s96                         ; d5010059 01833080
	v_cndmask_b32_e64 v90, 0, v152, s101                        ; d501005a 01973080
	v_cndmask_b32_e64 v91, 0, v152, s99                         ; d501005b 018f3080
	v_cndmask_b32_e64 v92, 0, v152, s103                        ; d501005c 019f3080
	v_cndmask_b32_e64 v152, 0, v152, s102                       ; d5010098 019b3080
	v_wmma_f32_16x16x16_f16 v[200:207], v[40:47], v[48:55], v[200:207] ; cc4040c8 1f226128
	v_lshl_or_b32 v83, v83, 16, v84                             ; d6560053 05512153
	v_wmma_f32_16x16x16_f16 v[16:23], v[40:47], v[56:63], v[16:23] ; cc404010 1c427128
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[192:199], v[96:103], v[112:119], v[192:199] ; cc4040c0 1f02e160
	v_lshl_or_b32 v85, v85, 16, v86                             ; d6560055 05592155
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v24, v6, v76                                  ; 36309906
	v_and_b32_e32 v25, v7, v78                                  ; 36329d07
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v26, v8, v81                                  ; 3634a308
	v_lshl_or_b32 v87, v87, 16, v89                             ; d6560057 05652157
	v_lshl_or_b32 v90, v90, 16, v91                             ; d656005a 056d215a
	v_lshl_or_b32 v92, v92, 16, v152                            ; d656005c 0661215c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[120:127], v[96:103], v[128:135], v[120:127] ; cc404078 1de30160
	v_and_b32_e32 v27, v9, v83                                  ; 3636a709
	v_wmma_f32_16x16x16_f16 v[200:207], v[104:111], v[112:119], v[200:207] ; cc4040c8 1f22e168
	v_wmma_f32_16x16x16_f16 v[16:23], v[104:111], v[128:135], v[16:23] ; cc404010 1c430168
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v4, v10, v85                                  ; 3608ab0a
	v_and_b32_e32 v5, v11, v87                                  ; 360aaf0b
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v6, v12, v90                                  ; 360cb50c
	v_and_b32_e32 v7, v13, v92                                  ; 360eb90d
	ds_store_b128 v2, v[24:27]                                  ; db7c0000 00001802
	ds_store_b128 v35, v[4:7]                                   ; db7c0000 00000423
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v65, v[156:159] offset:5120                   ; db7c1400 00009c41
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v33, v[68:71] offset:5120                     ; db7c1400 00004421
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v80, v[72:75] offset:5120                     ; db7c1400 00004850
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v88, v[164:167] offset:5120                   ; db7c1400 0000a458
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v243                                    ; d9d80000 080000f3
	ds_load_b64 v[10:11], v243 offset:8                         ; d9d80008 0a0000f3
	ds_load_b64 v[12:13], v243 offset:16                        ; d9d80010 0c0000f3
	ds_load_b64 v[14:15], v243 offset:24                        ; d9d80018 0e0000f3
	ds_load_b64 v[24:25], v243 offset:1280                      ; d9d80500 180000f3
	ds_load_b64 v[26:27], v243 offset:1288                      ; d9d80508 1a0000f3
	ds_load_b64 v[28:29], v243 offset:1296                      ; d9d80510 1c0000f3
	ds_load_b64 v[30:31], v243 offset:1304                      ; d9d80518 1e0000f3
	ds_load_u16_d16 v32, v245 offset:5120                       ; da981400 200000f5
	ds_load_u16_d16_hi v32, v245 offset:5264                    ; da9c1490 200000f5
	ds_load_u16_d16 v33, v245 offset:5408                       ; da981520 210000f5
	ds_load_u16_d16_hi v33, v245 offset:5552                    ; da9c15b0 210000f5
	ds_load_u16_d16 v34, v245 offset:5696                       ; da981640 220000f5
	ds_load_u16_d16_hi v34, v245 offset:5840                    ; da9c16d0 220000f5
	ds_load_u16_d16 v35, v245 offset:5984                       ; da981760 230000f5
	ds_load_u16_d16_hi v35, v245 offset:6128                    ; da9c17f0 230000f5
	ds_load_u16_d16 v36, v245 offset:6272                       ; da981880 240000f5
	ds_load_u16_d16_hi v36, v245 offset:6416                    ; da9c1910 240000f5
	ds_load_u16_d16 v37, v245 offset:6560                       ; da9819a0 250000f5
	ds_load_u16_d16_hi v37, v245 offset:6704                    ; da9c1a30 250000f5
	ds_load_u16_d16 v38, v245 offset:6848                       ; da981ac0 260000f5
	ds_load_u16_d16_hi v38, v245 offset:6992                    ; da9c1b50 260000f5
	ds_load_u16_d16 v39, v245 offset:7136                       ; da981be0 270000f5
	ds_load_u16_d16_hi v39, v245 offset:7280                    ; da9c1c70 270000f5
	ds_load_u16_d16 v40, v244 offset:5120                       ; da981400 280000f4
	ds_load_u16_d16_hi v40, v244 offset:5264                    ; da9c1490 280000f4
	ds_load_u16_d16 v41, v244 offset:5408                       ; da981520 290000f4
	ds_load_u16_d16_hi v41, v244 offset:5552                    ; da9c15b0 290000f4
	ds_load_u16_d16 v42, v244 offset:5696                       ; da981640 2a0000f4
	ds_load_u16_d16_hi v42, v244 offset:5840                    ; da9c16d0 2a0000f4
	ds_load_u16_d16 v43, v244 offset:5984                       ; da981760 2b0000f4
	ds_load_u16_d16_hi v43, v244 offset:6128                    ; da9c17f0 2b0000f4
	ds_load_u16_d16 v44, v244 offset:6272                       ; da981880 2c0000f4
	ds_load_u16_d16_hi v44, v244 offset:6416                    ; da9c1910 2c0000f4
	ds_load_u16_d16 v45, v244 offset:6560                       ; da9819a0 2d0000f4
	ds_load_u16_d16_hi v45, v244 offset:6704                    ; da9c1a30 2d0000f4
	ds_load_u16_d16 v46, v244 offset:6848                       ; da981ac0 2e0000f4
	ds_load_u16_d16_hi v46, v244 offset:6992                    ; da9c1b50 2e0000f4
	ds_load_u16_d16 v47, v244 offset:7136                       ; da981be0 2f0000f4
	ds_load_u16_d16_hi v47, v244 offset:7280                    ; da9c1c70 2f0000f4
	ds_load_b64 v[48:49], v243 offset:32                        ; d9d80020 300000f3
	ds_load_b64 v[50:51], v243 offset:40                        ; d9d80028 320000f3
	ds_load_b64 v[52:53], v243 offset:48                        ; d9d80030 340000f3
	ds_load_b64 v[54:55], v243 offset:56                        ; d9d80038 360000f3
	ds_load_b64 v[56:57], v243 offset:1312                      ; d9d80520 380000f3
	ds_load_b64 v[58:59], v243 offset:1320                      ; d9d80528 3a0000f3
	ds_load_b64 v[60:61], v243 offset:1328                      ; d9d80530 3c0000f3
	ds_load_b64 v[62:63], v243 offset:1336                      ; d9d80538 3e0000f3
	ds_load_u16_d16 v64, v245 offset:7424                       ; da981d00 400000f5
	ds_load_u16_d16_hi v64, v245 offset:7568                    ; da9c1d90 400000f5
	ds_load_u16_d16 v65, v245 offset:7712                       ; da981e20 410000f5
	ds_load_u16_d16_hi v65, v245 offset:7856                    ; da9c1eb0 410000f5
	ds_load_u16_d16 v66, v245 offset:8000                       ; da981f40 420000f5
	ds_load_u16_d16_hi v66, v245 offset:8144                    ; da9c1fd0 420000f5
	ds_load_u16_d16 v67, v245 offset:8288                       ; da982060 430000f5
	ds_load_u16_d16_hi v67, v245 offset:8432                    ; da9c20f0 430000f5
	ds_load_u16_d16 v68, v245 offset:8576                       ; da982180 440000f5
	ds_load_u16_d16_hi v68, v245 offset:8720                    ; da9c2210 440000f5
	ds_load_u16_d16 v69, v245 offset:8864                       ; da9822a0 450000f5
	ds_load_u16_d16_hi v69, v245 offset:9008                    ; da9c2330 450000f5
	ds_load_u16_d16 v70, v245 offset:9152                       ; da9823c0 460000f5
	ds_load_u16_d16_hi v70, v245 offset:9296                    ; da9c2450 460000f5
	ds_load_u16_d16 v71, v245 offset:9440                       ; da9824e0 470000f5
	ds_load_u16_d16_hi v71, v245 offset:9584                    ; da9c2570 470000f5
	ds_load_u16_d16 v72, v244 offset:7424                       ; da981d00 480000f4
	ds_load_u16_d16_hi v72, v244 offset:7568                    ; da9c1d90 480000f4
	ds_load_u16_d16 v73, v244 offset:7712                       ; da981e20 490000f4
	ds_load_u16_d16_hi v73, v244 offset:7856                    ; da9c1eb0 490000f4
	ds_load_u16_d16 v74, v244 offset:8000                       ; da981f40 4a0000f4
	ds_load_u16_d16_hi v74, v244 offset:8144                    ; da9c1fd0 4a0000f4
	ds_load_u16_d16 v75, v244 offset:8288                       ; da982060 4b0000f4
	ds_load_u16_d16_hi v75, v244 offset:8432                    ; da9c20f0 4b0000f4
	ds_load_u16_d16 v76, v244 offset:8576                       ; da982180 4c0000f4
	ds_load_u16_d16_hi v76, v244 offset:8720                    ; da9c2210 4c0000f4
	ds_load_u16_d16 v77, v244 offset:8864                       ; da9822a0 4d0000f4
	ds_load_u16_d16_hi v77, v244 offset:9008                    ; da9c2330 4d0000f4
	ds_load_u16_d16 v78, v244 offset:9152                       ; da9823c0 4e0000f4
	ds_load_u16_d16_hi v78, v244 offset:9296                    ; da9c2450 4e0000f4
	ds_load_u16_d16 v79, v244 offset:9440                       ; da9824e0 4f0000f4
	ds_load_u16_d16_hi v79, v244 offset:9584                    ; da9c2570 4f0000f4
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[8:15], v[32:39], v[192:199] ; cc4040c0 1f024108
	v_wmma_f32_16x16x16_f16 v[200:207], v[24:31], v[32:39], v[200:207] ; cc4040c8 1f224118
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_and_b32_e32 v241, -16, v241                               ; 37e3e2d0
	v_lshlrev_b32_e32 v242, 2, v242                             ; 31e5e482
	s_lshl_b32 s97, s97, 10                                     ; 84618a61
	v_wmma_f32_16x16x16_f16 v[120:127], v[8:15], v[40:47], v[120:127] ; cc404078 1de25108
	v_wmma_f32_16x16x16_f16 v[16:23], v[24:31], v[40:47], v[16:23] ; cc404010 1c425118
	s_add_u32 s104, s97, s13                                    ; 80680d61
	v_lshlrev_b32_e32 v94, 4, v241                              ; 30bde284
	v_wmma_f32_16x16x16_f16 v[192:199], v[48:55], v[64:71], v[192:199] ; cc4040c0 1f028130
	s_lshr_b32 s104, s104, 2                                    ; 85688268
	s_add_u32 s105, s97, s100                                   ; 80696461
	v_wmma_f32_16x16x16_f16 v[200:207], v[56:63], v[64:71], v[200:207] ; cc4040c8 1f228138
	v_add_lshl_u32 v93, s104, v241, 4                           ; d647005d 0213e268
	v_lshl_add_u32 v95, s104, 4, v94                            ; d646005f 05790868
	s_lshr_b32 s105, s105, 2                                    ; 85698269
	s_addk_i32 s97, 0x400                                       ; b7e10400
	v_lshl_add_u32 v97, s105, 4, v94                            ; d6460061 05790869
	v_add_lshl_u32 v96, s105, v241, 4                           ; d6470060 0213e269
	v_add_nc_u32_e32 v93, v93, v242                             ; 4abbe55d
	s_add_u32 s13, s97, s13                                     ; 800d0d61
	v_add_nc_u32_e32 v95, v95, v242                             ; 4abfe55f
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	v_add_nc_u32_e32 v97, v97, v242                             ; 4ac3e561
	v_add_nc_u32_e32 v96, v96, v242                             ; 4ac1e560
	v_add_lshl_u32 v98, s13, v241, 4                            ; d6470062 0213e20d
	s_add_u32 s97, s97, s100                                    ; 80616461
	v_wmma_f32_16x16x16_f16 v[120:127], v[48:55], v[72:79], v[120:127] ; cc404078 1de29130
	v_lshl_add_u32 v99, s13, 4, v94                             ; d6460063 0579080d
	v_wmma_f32_16x16x16_f16 v[16:23], v[56:63], v[72:79], v[16:23] ; cc404010 1c429138
	s_lshr_b32 s97, s97, 2                                      ; 85618261
	v_add_nc_u32_e32 v98, v98, v242                             ; 4ac5e562
	v_add_nc_u32_e32 v99, v99, v242                             ; 4ac7e563
	v_add_lshl_u32 v241, s97, v241, 4                           ; d64700f1 0213e261
	v_lshl_add_u32 v94, s97, 4, v94                             ; d646005e 05790861
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_nc_u32_e32 v241, v241, v242                           ; 4be3e5f1
	v_add_nc_u32_e32 v94, v94, v242                             ; 4abde55e
	ds_store_2addr_stride64_b32 v93, v192, v193 offset1:2       ; d83c0200 00c1c05d
	ds_store_2addr_stride64_b32 v95, v194, v195 offset0:4 offset1:6 ; d83c0604 00c3c25f
	ds_store_2addr_stride64_b32 v95, v196, v197 offset0:8 offset1:10 ; d83c0a08 00c5c45f
	ds_store_2addr_stride64_b32 v95, v198, v199 offset0:12 offset1:14 ; d83c0e0c 00c7c65f
	ds_store_2addr_stride64_b32 v96, v120, v121 offset1:2       ; d83c0200 00797860
	ds_store_2addr_stride64_b32 v97, v122, v123 offset0:4 offset1:6 ; d83c0604 007b7a61
	ds_store_2addr_stride64_b32 v97, v124, v125 offset0:8 offset1:10 ; d83c0a08 007d7c61
	ds_store_2addr_stride64_b32 v97, v126, v127 offset0:12 offset1:14 ; d83c0e0c 007f7e61
	ds_store_2addr_stride64_b32 v98, v200, v201 offset1:2       ; d83c0200 00c9c862
	ds_store_2addr_stride64_b32 v99, v202, v203 offset0:4 offset1:6 ; d83c0604 00cbca63
	ds_store_2addr_stride64_b32 v99, v204, v205 offset0:8 offset1:10 ; d83c0a08 00cdcc63
	ds_store_2addr_stride64_b32 v99, v206, v207 offset0:12 offset1:14 ; d83c0e0c 00cfce63
	ds_store_2addr_stride64_b32 v241, v16, v17 offset1:2        ; d83c0200 001110f1
	ds_store_2addr_stride64_b32 v94, v18, v19 offset0:4 offset1:6 ; d83c0604 0013125e
	ds_store_2addr_stride64_b32 v94, v20, v21 offset0:8 offset1:10 ; d83c0a08 0015145e
	ds_store_2addr_stride64_b32 v94, v22, v23 offset0:12 offset1:14 ; d83c0e0c 0017165e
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
