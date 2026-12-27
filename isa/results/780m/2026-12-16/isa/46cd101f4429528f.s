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
	s_cbranch_scc0 BB16                                         ; bfa10bd6
BB1:
	s_clause 0x1                                                ; bf850001
	s_load_b256 s[24:31], s[2:3], 0x120                         ; f40c0601 f8000120
	s_load_b256 s[32:39], s[2:3], 0x20                          ; f40c0801 f8000020
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_buffer_load_b64 s[8:9], s[28:31], null                    ; f424020e f8000000
	v_min_u32_e32 v1, 0x7f, v0                                  ; 260200ff 0000007f
	s_add_u32 s1, s17, -1                                       ; 8001c111
	v_cvt_f32_u32_e32 v4, s16                                   ; 7e080c10
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870152
	v_and_b32_e32 v2, 31, v1                                    ; 3604029f
	v_lshrrev_b32_e32 v1, 5, v1                                 ; 32020285
	v_rcp_f32_e32 v4, v4                                        ; 7e085504
	v_add_nc_u32_e32 v3, s11, v2                                ; 4a06040b
	v_lshlrev_b32_e32 v11, 1, v1                                ; 30160281
	v_min_u32_e32 v3, s1, v3                                    ; 26060601
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_mul_f32_e32 v4, 0x4f7ffffe, v4                            ; 100808ff 4f7ffffe
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_cvt_u32_f32_e32 v4, v4                                    ; 7e080f04
	v_readfirstlane_b32 s7, v4                                  ; 7e0e0504
	s_mul_i32 s12, s16, s7                                      ; 960c0710
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c9
	s_sub_i32 s12, 0, s12                                       ; 818c0c80
	s_mov_b32 s15, 0xaaaaaaab                                   ; be8f00ff aaaaaaab
	v_lshrrev_b32_e32 v14, 2, v11                               ; 321c1682
	s_mul_hi_u32 s12, s7, s12                                   ; 968c0c07
	s_add_u32 s7, s7, s12                                       ; 80070c07
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_mul_hi_u32 v15, v14, s15                                  ; d72d000f 00001f0e
	v_mul_hi_u32 v5, v3, s7                                     ; d72d0005 00000f03
	v_lshrrev_b32_e32 v15, 1, v15                               ; 321e1e81
	v_mul_lo_u32 v6, v5, s16                                    ; d72c0006 00002105
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	v_lshl_add_u32 v16, v15, 1, v15                             ; d6460010 043d030f
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_sub_nc_u32_e32 v16, v14, v16                              ; 4c20210e
	v_sub_nc_u32_e32 v3, v3, v6                                 ; 4c060d03
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_add_nc_u32_e32 v23, 1, v11                                ; 4a2e1681
	v_dual_cndmask_b32 v5, v5, v9 :: v_dual_and_b32 v12, -4, v11 ; ca641305 050c16c4
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c2
	v_and_b32_e32 v24, -4, v23                                  ; 36302ec4
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v10, 1, v5 ; ca600f03 030a0a81
	v_sub_nc_u32_e32 v13, v11, v12                              ; 4c1a190b
	v_cmp_gt_u32_e32 vcc_lo, 9, v14                             ; 7c981c89
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_lshlrev_b32_e32 v17, 2, v13                               ; 30221a82
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	v_add_nc_u32_e32 v18, 1, v17                                ; 4a242281
	v_cmp_gt_u32_e64 s19, 13, v17                               ; d44c0013 0002228d
	v_add_nc_u32_e32 v19, 2, v17                                ; 4a262282
	v_add_nc_u32_e32 v17, 3, v17                                ; 4a222283
	v_sub_nc_u32_e32 v24, v23, v24                              ; 4c303117
	v_lshrrev_b32_e32 v23, 2, v23                               ; 322e2e82
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_cmp_gt_u32_e64 s20, 13, v18                               ; d44c0014 0002248d
	v_cmp_gt_u32_e64 s21, 13, v19                               ; d44c0015 0002268d
	v_mul_hi_u32 v25, v23, s15                                  ; d72d0019 00001f17
	v_cmp_gt_u32_e64 s22, 13, v17                               ; d44c0016 0002228d
	v_lshlrev_b32_e32 v27, 2, v24                               ; 30363082
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c3
	v_add_nc_u32_e32 v28, 1, v27                                ; 4a383681
	v_lshrrev_b32_e32 v25, 1, v25                               ; 32323281
	v_add_nc_u32_e32 v16, v3, v16                               ; 4a202103
	v_add_nc_u32_e32 v15, v5, v15                               ; 4a1e1f05
	v_lshl_add_u32 v26, v25, 1, v25                             ; d646001a 04650319
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e64 s23, s8, v16                               ; d44c0017 00022008
	v_cmp_gt_u32_e64 s28, s9, v15                               ; d44c001c 00021e09
	v_cmp_gt_u32_e64 s30, 13, v27                               ; d44c001e 0002368d
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a4
	v_sub_nc_u32_e32 v26, v23, v26                              ; 4c343517
	s_and_b32 s28, s28, s23                                     ; 8b1c171c
	s_and_b32 vcc_lo, s28, vcc_lo                               ; 8b6a6a1c
	v_cmp_gt_u32_e64 s31, 13, v28                               ; d44c001f 0002388d
	v_dual_cndmask_b32 v21, 0, v15 :: v_dual_add_nc_u32 v26, v3, v26 ; ca601e80 151a3503
	v_dual_cndmask_b32 v22, 0, v13 :: v_dual_add_nc_u32 v29, 2, v27 ; ca601a80 161c3682
	s_and_b32 s19, vcc_lo, s19                                  ; 8b13136a
	s_and_b32 s20, vcc_lo, s20                                  ; 8b14146a
	s_and_b32 s21, vcc_lo, s21                                  ; 8b15156a
	s_and_b32 s22, vcc_lo, s22                                  ; 8b16166a
	v_dual_cndmask_b32 v20, 0, v16 :: v_dual_add_nc_u32 v25, v5, v25 ; ca602080 14183305
	v_cmp_gt_u32_e32 vcc_lo, s8, v26                            ; 7c983408
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c2
	v_cmp_gt_u32_e64 s29, s9, v25                               ; d44c001d 00023209
	s_and_b32 s29, s29, vcc_lo                                  ; 8b1d6a1d
	v_cmp_gt_u32_e32 vcc_lo, 9, v23                             ; 7c982e89
	s_and_b32 vcc_lo, s29, vcc_lo                               ; 8b6a6a1d
	v_dual_cndmask_b32 v30, 0, v26 :: v_dual_add_nc_u32 v27, 3, v27 ; ca603480 1e1a3683
	v_dual_cndmask_b32 v31, 0, v25 :: v_dual_cndmask_b32 v32, 0, v24 ; ca523280 1f203080
	s_clause 0x1                                                ; bf850001
	image_load v[6:7], v[20:22], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080614
	image_load v[8:9], v[30:32], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008081e
	v_cmp_gt_u32_e64 s40, 13, v29                               ; d44c0028 00023a8d
	v_add_nc_u32_e32 v33, 64, v0                                ; 4a4200c0
	s_and_b32 s30, vcc_lo, s30                                  ; 8b1e1e6a
	s_and_b32 s31, vcc_lo, s31                                  ; 8b1f1f6a
	v_cmp_gt_u32_e64 s41, 13, v27                               ; d44c0029 0002368d
	s_and_b32 s40, vcc_lo, s40                                  ; 8b28286a
	v_min_u32_e32 v34, 0x7f, v33                                ; 264442ff 0000007f
	s_and_b32 s41, vcc_lo, s41                                  ; 8b29296a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_and_b32_e32 v35, 31, v34                                  ; 3646449f
	v_lshrrev_b32_e32 v34, 5, v34                               ; 32444485
	v_add_nc_u32_e32 v36, s11, v35                              ; 4a48460b
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v36, s1, v36                                  ; 26484801
	v_mul_hi_u32 v37, v36, s7                                   ; d72d0025 00000f24
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_add_nc_u32_e32 v41, 1, v37                                ; 4a524a81
	v_mul_lo_u32 v38, v37, s16                                  ; d72c0026 00002125
	v_sub_nc_u32_e32 v36, v36, v38                              ; 4c484d24
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_subrev_nc_u32_e32 v39, s16, v36                           ; 4e4e4810
	v_cmp_le_u32_e32 vcc_lo, s16, v36                           ; 7c964810
	v_cndmask_b32_e32 v37, v37, v41, vcc_lo                     ; 024a5325
	v_dual_cndmask_b32 v36, v36, v39 :: v_dual_lshlrev_b32 v43, 1, v34 ; ca624f24 242a4481
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870112
	v_add_nc_u32_e32 v42, 1, v37                                ; 4a544a81
	v_lshrrev_b32_e32 v46, 2, v43                               ; 325c5682
	v_and_b32_e32 v44, -4, v43                                  ; 365856c4
	v_cmp_le_u32_e64 s42, s16, v36                              ; d44b002a 00024810
	v_subrev_nc_u32_e32 v40, s16, v36                           ; 4e504810
	v_add_nc_u32_e32 v55, 1, v43                                ; 4a6e5681
	v_mul_hi_u32 v47, v46, s15                                  ; d72d002f 00001f2e
	v_sub_nc_u32_e32 v45, v43, v44                              ; 4c5a592b
	v_cndmask_b32_e64 v37, v37, v42, s42                        ; d5010025 00aa5525
	v_cndmask_b32_e64 v36, v36, v40, s42                        ; d5010024 00aa5124
	v_and_b32_e32 v56, -4, v55                                  ; 36706ec4
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshlrev_b32_e32 v49, 2, v45                               ; 30625a82
	v_mul_lo_u32 v37, v37, s0                                   ; d72c0025 00000125
	v_lshrrev_b32_e32 v47, 1, v47                               ; 325e5e81
	v_mul_lo_u32 v36, v36, s4                                   ; d72c0024 00000924
	v_sub_nc_u32_e32 v56, v55, v56                              ; 4c707137
	v_add_nc_u32_e32 v51, 2, v49                                ; 4a666282
	v_add_nc_u32_e32 v50, 1, v49                                ; 4a646281
	v_cmp_gt_u32_e64 s44, 13, v49                               ; d44c002c 0002628d
	v_add_nc_u32_e32 v49, 3, v49                                ; 4a626283
	v_lshl_add_u32 v48, v47, 1, v47                             ; d6460030 04bd032f
	v_lshrrev_b32_e32 v55, 2, v55                               ; 326e6e82
	v_subrev_nc_u32_e32 v37, s5, v37                            ; 4e4a4a05
	v_lshlrev_b32_e32 v59, 2, v56                               ; 30767082
	v_subrev_nc_u32_e32 v36, s6, v36                            ; 4e484806
	v_cmp_gt_u32_e64 s45, 13, v50                               ; d44c002d 0002648d
	v_sub_nc_u32_e32 v48, v46, v48                              ; 4c60612e
	v_mul_hi_u32 v57, v55, s15                                  ; d72d0039 00001f37
	v_add_nc_u32_e32 v47, v37, v47                              ; 4a5e5f25
	v_add_nc_u32_e32 v60, 1, v59                                ; 4a787681
	v_cmp_gt_u32_e64 s46, 13, v51                               ; d44c002e 0002668d
	v_add_nc_u32_e32 v48, v36, v48                              ; 4a606124
	v_cmp_gt_u32_e64 s47, 13, v49                               ; d44c002f 0002628d
	v_cmp_gt_u32_e64 s43, s9, v47                               ; d44c002b 00025e09
	v_lshrrev_b32_e32 v57, 1, v57                               ; 32727281
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870114
	v_cmp_gt_u32_e32 vcc_lo, s8, v48                            ; 7c986008
	v_lshl_add_u32 v58, v57, 1, v57                             ; d646003a 04e50339
	s_and_b32 s43, s43, vcc_lo                                  ; 8b2b6a2b
	v_cmp_gt_u32_e32 vcc_lo, 9, v46                             ; 7c985c89
	v_cmp_gt_u32_e64 s49, 13, v59                               ; d44c0031 0002768d
	v_sub_nc_u32_e32 v58, v55, v58                              ; 4c747537
	s_and_b32 vcc_lo, s43, vcc_lo                               ; 8b6a6a2b
	v_cmp_gt_u32_e64 s50, 13, v60                               ; d44c0032 0002788d
	s_and_b32 s44, vcc_lo, s44                                  ; 8b2c2c6a
	s_and_b32 s45, vcc_lo, s45                                  ; 8b2d2d6a
	v_dual_cndmask_b32 v52, 0, v48 :: v_dual_add_nc_u32 v57, v37, v57 ; ca606080 34387325
	v_dual_cndmask_b32 v54, 0, v45 :: v_dual_add_nc_u32 v61, 2, v59 ; ca605a80 363c7682
	s_and_b32 s46, vcc_lo, s46                                  ; 8b2e2e6a
	s_and_b32 s47, vcc_lo, s47                                  ; 8b2f2f6a
	v_dual_cndmask_b32 v53, 0, v47 :: v_dual_add_nc_u32 v58, v36, v58 ; ca605e80 353a7524
	v_cmp_gt_u32_e64 s48, s9, v57                               ; d44c0030 00027209
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c2
	v_cmp_gt_u32_e32 vcc_lo, s8, v58                            ; 7c987408
	s_and_b32 s48, s48, vcc_lo                                  ; 8b306a30
	v_cmp_gt_u32_e32 vcc_lo, 9, v55                             ; 7c986e89
	s_and_b32 vcc_lo, s48, vcc_lo                               ; 8b6a6a30
	v_dual_cndmask_b32 v62, 0, v58 :: v_dual_add_nc_u32 v59, 3, v59 ; ca607480 3e3a7683
	v_dual_cndmask_b32 v63, 0, v57 :: v_dual_cndmask_b32 v64, 0, v56 ; ca527280 3f407080
	s_clause 0x1                                                ; bf850001
	image_load v[14:15], v[52:54], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080e34
	image_load v[16:17], v[62:64], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008103e
	s_movk_i32 s53, 0xff                                        ; b03500ff
	v_cmp_gt_u32_e64 s51, 13, v61                               ; d44c0033 00027a8d
	s_and_b32 s49, vcc_lo, s49                                  ; 8b31316a
	s_and_b32 s50, vcc_lo, s50                                  ; 8b32326a
	v_cmp_gt_u32_e64 s52, 13, v59                               ; d44c0034 0002768d
	v_min_u32_e32 v65, s53, v0                                  ; 26820035
	v_min_u32_e32 v33, s53, v33                                 ; 26424235
	s_and_b32 s51, vcc_lo, s51                                  ; 8b33336a
	s_and_b32 s52, vcc_lo, s52                                  ; 8b34346a
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_lshrrev_b32_e32 v66, 5, v65                               ; 32848285
	v_and_b32_e32 v67, 3, v65                                   ; 36868283
	v_bfe_u32 v65, v65, 2, 3                                    ; d6100041 020d0541
	v_lshrrev_b32_e32 v73, 5, v33                               ; 32924285
	v_and_b32_e32 v74, 3, v33                                   ; 36944283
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
	v_add_nc_u32_e32 v88, 0xc0, v0                              ; 4ab000ff 000000c0
	v_mul_lo_u32 v69, v69, s18                                  ; d72c0045 00002545
	v_min_u32_e32 v68, s54, v68                                 ; 26888836
	v_and_b32_e32 v82, 3, v80                                   ; 36a4a083
	v_lshrrev_b32_e32 v81, 5, v80                               ; 32a2a085
	v_bfe_u32 v80, v80, 2, 3                                    ; d6100050 020d0550
	v_lshrrev_b32_e32 v76, 2, v73                               ; 32989282
	v_and_b32_e32 v78, 3, v73                                   ; 369c9283
	v_min_u32_e32 v88, s53, v88                                 ; 26b0b035
	v_min_u32_e32 v75, s54, v75                                 ; 26969636
	v_add_lshl_u32 v72, v69, v70, 2                             ; d6470048 020a8d45
	v_add_lshl_u32 v69, v69, v68, 2                             ; d6470045 020a8945
	v_lshl_add_u32 v83, v80, 1, s10                             ; d6460053 00290350
	v_mul_lo_u32 v76, v76, s18                                  ; d72c004c 0000254c
	v_lshl_add_u32 v81, v81, 2, v82                             ; d6460051 05490551
	v_and_b32_e32 v90, 3, v88                                   ; 36b4b083
	v_lshrrev_b32_e32 v89, 5, v88                               ; 32b2b085
	v_bfe_u32 v88, v88, 2, 3                                    ; d6100058 020d0558
	v_add_lshl_u32 v72, v72, v71, 3                             ; d6470048 020e8f48
	v_add_lshl_u32 v69, v69, v71, 3                             ; d6470045 020e8f45
	v_min_u32_e32 v85, s54, v83                                 ; 26aaa636
	v_add_nc_u32_e32 v83, 1, v83                                ; 4aa6a681
	v_lshrrev_b32_e32 v84, 2, v81                               ; 32a8a282
	v_and_b32_e32 v86, 3, v81                                   ; 36aca283
	v_lshl_add_u32 v89, v89, 2, v90                             ; d6460059 05690559
	v_add_lshl_u32 v79, v76, v77, 2                             ; d647004f 020a9b4c
	v_add_lshl_u32 v76, v76, v75, 2                             ; d647004c 020a974c
	v_lshl_add_u32 v91, v88, 1, s10                             ; d646005b 00290358
	v_min_u32_e32 v83, s54, v83                                 ; 26a6a636
	v_mul_lo_u32 v84, v84, s18                                  ; d72c0054 00002554
	v_and_b32_e32 v94, 3, v89                                   ; 36bcb283
	v_lshrrev_b32_e32 v92, 2, v89                               ; 32b8b282
	v_add_lshl_u32 v79, v79, v78, 3                             ; d647004f 020e9d4f
	v_add_lshl_u32 v76, v76, v78, 3                             ; d647004c 020e9d4c
	v_min_u32_e32 v93, s54, v91                                 ; 26bab636
	v_add_nc_u32_e32 v91, 1, v91                                ; 4ab6b681
	v_mul_lo_u32 v92, v92, s18                                  ; d72c005c 0000255c
	v_add_lshl_u32 v87, v84, v85, 2                             ; d6470057 020aab54
	v_add_lshl_u32 v84, v84, v83, 2                             ; d6470054 020aa754
	v_min_u32_e32 v91, s54, v91                                 ; 26b6b636
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_2) ; bf870143
	v_add_lshl_u32 v87, v87, v86, 3                             ; d6470057 020ead57
	v_add_lshl_u32 v84, v84, v86, 3                             ; d6470054 020ead54
	v_add_lshl_u32 v95, v92, v93, 2                             ; d647005f 020abb5c
	v_add_lshl_u32 v92, v92, v91, 2                             ; d647005c 020ab75c
	v_add_lshl_u32 v95, v95, v94, 3                             ; d647005f 020ebd5f
	v_add_lshl_u32 v92, v92, v94, 3                             ; d647005c 020ebd5c
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[20:21], v72, s[24:27], 0 offen            ; e0540000 80461448
	buffer_load_b64 v[22:23], v69, s[24:27], 0 offen            ; e0540000 80461645
	buffer_load_b64 v[24:25], v79, s[24:27], 0 offen            ; e0540000 8046184f
	buffer_load_b64 v[26:27], v76, s[24:27], 0 offen            ; e0540000 80461a4c
	buffer_load_b64 v[28:29], v87, s[24:27], 0 offen            ; e0540000 80461c57
	buffer_load_b64 v[30:31], v84, s[24:27], 0 offen            ; e0540000 80461e54
	buffer_load_b64 v[48:49], v95, s[24:27], 0 offen            ; e0540000 8046305f
	buffer_load_b64 v[50:51], v92, s[24:27], 0 offen            ; e0540000 8046325c
	v_add_nc_u32_e32 v96, 8, v12                                ; 4ac01888
	v_add_nc_u32_e32 v97, 8, v11                                ; 4ac21688
	v_add_nc_u32_e32 v106, 9, v11                               ; 4ad41689
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_sub_nc_u32_e32 v96, v97, v96                              ; 4cc0c161
	v_lshrrev_b32_e32 v97, 2, v97                               ; 32c2c282
	v_and_b32_e32 v107, -4, v106                                ; 36d6d4c4
	v_lshlrev_b32_e32 v100, 2, v96                              ; 30c8c082
	v_mul_hi_u32 v98, v97, s15                                  ; d72d0062 00001f61
	v_sub_nc_u32_e32 v107, v106, v107                           ; 4cd6d76a
	v_lshrrev_b32_e32 v106, 2, v106                             ; 32d4d482
	v_add_nc_u32_e32 v101, 1, v100                              ; 4acac881
	v_add_nc_u32_e32 v102, 2, v100                              ; 4accc882
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshlrev_b32_e32 v110, 2, v107                             ; 30dcd682
	v_mul_hi_u32 v108, v106, s15                                ; d72d006c 00001f6a
	v_lshrrev_b32_e32 v98, 1, v98                               ; 32c4c481
	v_cmp_gt_u32_e64 s57, 13, v100                              ; d44c0039 0002c88d
	v_add_nc_u32_e32 v100, 3, v100                              ; 4ac8c883
	v_add_nc_u32_e32 v111, 1, v110                              ; 4adedc81
	v_cmp_gt_u32_e64 s58, 13, v101                              ; d44c003a 0002ca8d
	v_lshl_add_u32 v99, v98, 1, v98                             ; d6460063 05890362
	v_add_nc_u32_e32 v98, v5, v98                               ; 4ac4c505
	v_lshrrev_b32_e32 v108, 1, v108                             ; 32d8d881
	v_cmp_gt_u32_e64 s59, 13, v102                              ; d44c003b 0002cc8d
	v_cmp_gt_u32_e64 s60, 13, v100                              ; d44c003c 0002c88d
	v_sub_nc_u32_e32 v99, v97, v99                              ; 4cc6c761
	v_cmp_gt_u32_e64 s56, s9, v98                               ; d44c0038 0002c409
	v_lshl_add_u32 v109, v108, 1, v108                          ; d646006d 05b1036c
	v_add_nc_u32_e32 v108, v5, v108                             ; 4ad8d905
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3) ; bf870194
	v_add_nc_u32_e32 v99, v3, v99                               ; 4ac6c703
	v_sub_nc_u32_e32 v109, v106, v109                           ; 4cdadb6a
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870112
	v_cmp_gt_u32_e32 vcc_lo, s8, v99                            ; 7c98c608
	v_add_nc_u32_e32 v109, v3, v109                             ; 4adadb03
	s_and_b32 s56, s56, vcc_lo                                  ; 8b386a38
	v_cmp_gt_u32_e32 vcc_lo, 9, v97                             ; 7c98c289
	v_cmp_gt_u32_e64 s62, 13, v110                              ; d44c003e 0002dc8d
	s_and_b32 vcc_lo, s56, vcc_lo                               ; 8b6a6a38
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v104, 0, v98 :: v_dual_add_nc_u32 v117, 8, v43 ; ca60c480 68745688
	s_and_b32 s57, vcc_lo, s57                                  ; 8b39396a
	v_dual_cndmask_b32 v103, 0, v99 :: v_dual_add_nc_u32 v116, 8, v44 ; ca60c680 67745888
	s_and_b32 s58, vcc_lo, s58                                  ; 8b3a3a6a
	s_and_b32 s59, vcc_lo, s59                                  ; 8b3b3b6a
	v_dual_cndmask_b32 v105, 0, v96 :: v_dual_add_nc_u32 v112, 2, v110 ; ca60c080 6970dc82
	v_add_nc_u32_e32 v110, 3, v110                              ; 4adcdc83
	s_and_b32 s60, vcc_lo, s60                                  ; 8b3c3c6a
	v_cmp_gt_u32_e32 vcc_lo, s8, v109                           ; 7c98da08
	v_cmp_gt_u32_e64 s61, s9, v108                              ; d44c003d 0002d809
	v_sub_nc_u32_e32 v116, v117, v116                           ; 4ce8e975
	v_lshrrev_b32_e32 v117, 2, v117                             ; 32eaea82
	v_cmp_gt_u32_e64 s63, 13, v111                              ; d44c003f 0002de8d
	v_cmp_gt_u32_e64 s64, 13, v112                              ; d44c0040 0002e08d
	v_cmp_gt_u32_e64 s65, 13, v110                              ; d44c0041 0002dc8d
	s_and_b32 s61, s61, vcc_lo                                  ; 8b3d6a3d
	v_cmp_gt_u32_e32 vcc_lo, 9, v106                            ; 7c98d489
	v_mul_hi_u32 v118, v117, s15                                ; d72d0076 00001f75
	s_and_b32 vcc_lo, s61, vcc_lo                               ; 8b6a6a3d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v113, 0, v109 :: v_dual_add_nc_u32 v126, 9, v43 ; ca60da80 717e5689
	s_and_b32 s62, vcc_lo, s62                                  ; 8b3e3e6a
	s_and_b32 s63, vcc_lo, s63                                  ; 8b3f3f6a
	s_and_b32 s64, vcc_lo, s64                                  ; 8b40406a
	s_and_b32 s65, vcc_lo, s65                                  ; 8b41416a
	v_dual_cndmask_b32 v115, 0, v107 :: v_dual_lshlrev_b32 v120, 2, v116 ; ca62d680 7378e882
	v_lshrrev_b32_e32 v118, 1, v118                             ; 32ecec81
	v_dual_cndmask_b32 v114, 0, v108 :: v_dual_and_b32 v127, -4, v126 ; ca64d880 727efcc4
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_add_nc_u32_e32 v122, 2, v120                              ; 4af4f082
	v_cmp_gt_u32_e64 s67, 13, v120                              ; d44c0043 0002f08d
	v_add_nc_u32_e32 v121, 1, v120                              ; 4af2f081
	v_add_nc_u32_e32 v120, 3, v120                              ; 4af0f083
	v_lshl_add_u32 v119, v118, 1, v118                          ; d6460077 05d90376
	v_add_nc_u32_e32 v118, v37, v118                            ; 4aeced25
	v_sub_nc_u32_e32 v127, v126, v127                           ; 4cfeff7e
	v_lshrrev_b32_e32 v126, 2, v126                             ; 32fcfc82
	v_cmp_gt_u32_e64 s68, 13, v121                              ; d44c0044 0002f28d
	v_sub_nc_u32_e32 v119, v117, v119                           ; 4ceeef75
	v_cmp_gt_u32_e64 s66, s9, v118                              ; d44c0042 0002ec09
	v_cmp_gt_u32_e64 s69, 13, v122                              ; d44c0045 0002f48d
	v_lshlrev_b32_e32 v130, 2, v127                             ; 3104fe82
	v_mul_hi_u32 v128, v126, s15                                ; d72d0080 00001f7e
	v_cmp_gt_u32_e64 s70, 13, v120                              ; d44c0046 0002f08d
	v_add_nc_u32_e32 v119, v36, v119                            ; 4aeeef24
	v_add_nc_u32_e32 v131, 1, v130                              ; 4b070481
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_cmp_gt_u32_e32 vcc_lo, s8, v119                           ; 7c98ee08
	v_lshrrev_b32_e32 v128, 1, v128                             ; 33010081
	s_and_b32 s66, s66, vcc_lo                                  ; 8b426a42
	v_cmp_gt_u32_e32 vcc_lo, 9, v117                            ; 7c98ea89
	v_lshl_add_u32 v129, v128, 1, v128                          ; d6460081 06010380
	v_cmp_gt_u32_e64 s72, 13, v130                              ; d44c0048 0003048d
	s_and_b32 vcc_lo, s66, vcc_lo                               ; 8b6a6a42
	v_sub_nc_u32_e32 v129, v126, v129                           ; 4d03037e
	v_cmp_gt_u32_e64 s73, 13, v131                              ; d44c0049 0003068d
	s_and_b32 s67, vcc_lo, s67                                  ; 8b43436a
	s_and_b32 s68, vcc_lo, s68                                  ; 8b44446a
	s_and_b32 s69, vcc_lo, s69                                  ; 8b45456a
	s_and_b32 s70, vcc_lo, s70                                  ; 8b46466a
	v_dual_cndmask_b32 v125, 0, v116 :: v_dual_add_nc_u32 v132, 2, v130 ; ca60e880 7d850482
	v_dual_cndmask_b32 v123, 0, v119 :: v_dual_add_nc_u32 v128, v37, v128 ; ca60ee80 7b810125
	v_dual_cndmask_b32 v124, 0, v118 :: v_dual_add_nc_u32 v129, v36, v129 ; ca60ec80 7c810324
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_cmp_gt_u32_e64 s74, 13, v132                              ; d44c004a 0003088d
	v_cmp_gt_u32_e64 s71, s9, v128                              ; d44c0047 00030009
	v_cmp_gt_u32_e32 vcc_lo, s8, v129                           ; 7c990208
	s_and_b32 s71, s71, vcc_lo                                  ; 8b476a47
	v_cmp_gt_u32_e32 vcc_lo, 9, v126                            ; 7c98fc89
	s_and_b32 vcc_lo, s71, vcc_lo                               ; 8b6a6a47
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v133, 0, v129 :: v_dual_add_nc_u32 v130, 3, v130 ; ca610280 85830483
	v_dual_cndmask_b32 v134, 0, v128 :: v_dual_cndmask_b32 v135, 0, v127 ; ca530080 8686fe80
	s_clause 0x3                                                ; bf850003
	image_load v[18:19], v[103:105], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081267
	image_load v[38:39], v[113:115], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082671
	image_load v[40:41], v[123:125], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008287b
	image_load v[46:47], v[133:135], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082e85
	v_add_nc_u32_e32 v136, 32, v66                              ; 4b1084a0
	v_add_nc_u32_e32 v139, 32, v73                              ; 4b1692a0
	s_and_b32 s72, vcc_lo, s72                                  ; 8b48486a
	s_and_b32 s73, vcc_lo, s73                                  ; 8b49496a
	s_and_b32 s74, vcc_lo, s74                                  ; 8b4a4a6a
	v_add_nc_u32_e32 v142, 32, v81                              ; 4b1ca2a0
	v_add_nc_u32_e32 v145, 32, v89                              ; 4b22b2a0
	v_cmp_gt_u32_e64 s75, 13, v130                              ; d44c004b 0003048d
	v_lshrrev_b32_e32 v137, 2, v136                             ; 33131082
	v_and_b32_e32 v136, 3, v136                                 ; 37111083
	v_lshrrev_b32_e32 v140, 2, v139                             ; 33191682
	v_and_b32_e32 v139, 3, v139                                 ; 37171683
	v_lshrrev_b32_e32 v143, 2, v142                             ; 331f1c82
	v_and_b32_e32 v142, 3, v142                                 ; 371d1c83
	v_lshrrev_b32_e32 v146, 2, v145                             ; 33252282
	v_and_b32_e32 v145, 3, v145                                 ; 37232283
	s_and_b32 s75, vcc_lo, s75                                  ; 8b4b4b6a
	v_mul_lo_u32 v137, v137, s18                                ; d72c0089 00002589
	v_mul_lo_u32 v140, v140, s18                                ; d72c008c 0000258c
	v_mul_lo_u32 v143, v143, s18                                ; d72c008f 0000258f
	v_mul_lo_u32 v146, v146, s18                                ; d72c0092 00002592
	v_add_lshl_u32 v138, v137, v70, 2                           ; d647008a 020a8d89
	v_add_lshl_u32 v137, v137, v68, 2                           ; d6470089 020a8989
	v_add_lshl_u32 v141, v140, v77, 2                           ; d647008d 020a9b8c
	v_add_lshl_u32 v140, v140, v75, 2                           ; d647008c 020a978c
	v_add_lshl_u32 v144, v143, v85, 2                           ; d6470090 020aab8f
	v_add_lshl_u32 v143, v143, v83, 2                           ; d647008f 020aa78f
	v_add_lshl_u32 v138, v138, v136, 3                          ; d647008a 020f118a
	v_add_lshl_u32 v137, v137, v136, 3                          ; d6470089 020f1189
	v_add_lshl_u32 v147, v146, v93, 2                           ; d6470093 020abb92
	v_add_lshl_u32 v146, v146, v91, 2                           ; d6470092 020ab792
	v_add_lshl_u32 v141, v141, v139, 3                          ; d647008d 020f178d
	v_add_lshl_u32 v140, v140, v139, 3                          ; d647008c 020f178c
	v_add_lshl_u32 v144, v144, v142, 3                          ; d6470090 020f1d90
	v_add_lshl_u32 v143, v143, v142, 3                          ; d647008f 020f1d8f
	v_add_lshl_u32 v147, v147, v145, 3                          ; d6470093 020f2393
	v_add_lshl_u32 v146, v146, v145, 3                          ; d6470092 020f2392
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[52:53], v138, s[24:27], 0 offen           ; e0540000 8046348a
	buffer_load_b64 v[54:55], v137, s[24:27], 0 offen           ; e0540000 80463689
	buffer_load_b64 v[56:57], v141, s[24:27], 0 offen           ; e0540000 8046388d
	buffer_load_b64 v[58:59], v140, s[24:27], 0 offen           ; e0540000 80463a8c
	buffer_load_b64 v[60:61], v144, s[24:27], 0 offen           ; e0540000 80463c90
	buffer_load_b64 v[62:63], v143, s[24:27], 0 offen           ; e0540000 80463e8f
	buffer_load_b64 v[96:97], v147, s[24:27], 0 offen           ; e0540000 80466093
	buffer_load_b64 v[98:99], v146, s[24:27], 0 offen           ; e0540000 80466292
	v_add_nc_u32_e32 v152, 16, v12                              ; 4b301890
	v_add_nc_u32_e32 v153, 16, v11                              ; 4b321690
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v152, v153, v152                           ; 4d313199
	v_lshrrev_b32_e32 v153, 2, v153                             ; 33333282
	v_lshlrev_b32_e32 v156, 2, v152                             ; 31393082
	v_mul_hi_u32 v154, v153, s15                                ; d72d009a 00001f99
	v_dual_mov_b32 v148, 0xffff :: v_dual_add_nc_u32 v157, 1, v156 ; ca2000ff 949d3881 0000ffff
	v_add_nc_u32_e32 v158, 2, v156                              ; 4b3d3882
	v_cmp_gt_u32_e64 s77, 13, v156                              ; d44c004d 0003388d
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_cndmask_b32_e64 v150, 0, v148, s19                        ; d5010096 004f2880
	v_cndmask_b32_e64 v151, 0, v148, s22                        ; d5010097 005b2880
	v_cndmask_b32_e64 v149, 0, v148, s20                        ; d5010095 00532880
	v_lshrrev_b32_e32 v154, 1, v154                             ; 33353481
	v_cmp_gt_u32_e64 s78, 13, v157                              ; d44c004e 00033a8d
	v_cmp_gt_u32_e64 s79, 13, v158                              ; d44c004f 00033c8d
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870134
	v_lshl_or_b32 v149, v149, 16, v150                          ; d6560095 06592195
	v_lshl_add_u32 v155, v154, 1, v154                          ; d646009b 0669039a
	v_add_nc_u32_e32 v154, v5, v154                             ; 4b353505
	v_sub_nc_u32_e32 v155, v153, v155                           ; 4d373799
	v_cmp_gt_u32_e64 s76, s9, v154                              ; d44c004c 00033409
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v155, v3, v155                             ; 4b373703
	v_cmp_gt_u32_e32 vcc_lo, s8, v155                           ; 7c993608
	s_and_b32 s76, s76, vcc_lo                                  ; 8b4c6a4c
	v_cmp_gt_u32_e32 vcc_lo, 9, v153                            ; 7c993289
	s_and_b32 vcc_lo, s76, vcc_lo                               ; 8b6a6a4c
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v160, 0, v154 :: v_dual_cndmask_b32 v161, 0, v152 ; ca533480 a0a13080
	v_dual_cndmask_b32 v159, 0, v155 :: v_dual_add_nc_u32 v156, 3, v156 ; ca613680 9f9d3883
	image_load v[78:79], v[159:161], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00084e9f
	v_add_nc_u32_e32 v167, 17, v11                              ; 4b4e1691
	s_and_b32 s77, vcc_lo, s77                                  ; 8b4d4d6a
	s_and_b32 s78, vcc_lo, s78                                  ; 8b4e4e6a
	s_and_b32 s79, vcc_lo, s79                                  ; 8b4f4f6a
	v_cmp_gt_u32_e64 s80, 13, v156                              ; d44c0050 0003388d
	v_cndmask_b32_e64 v162, 0, v148, s21                        ; d50100a2 00572880
	v_cndmask_b32_e64 v163, 0, v148, s31                        ; d50100a3 007f2880
	v_and_b32_e32 v168, -4, v167                                ; 37514ec4
	v_cndmask_b32_e64 v164, 0, v148, s30                        ; d50100a4 007b2880
	v_cndmask_b32_e64 v165, 0, v148, s41                        ; d50100a5 00a72880
	v_cndmask_b32_e64 v166, 0, v148, s40                        ; d50100a6 00a32880
	s_and_b32 s80, vcc_lo, s80                                  ; 8b50506a
	v_lshl_or_b32 v151, v151, 16, v162                          ; d6560097 06892197
	v_sub_nc_u32_e32 v168, v167, v168                           ; 4d5151a7
	v_lshrrev_b32_e32 v167, 2, v167                             ; 334f4e82
	v_lshl_or_b32 v163, v163, 16, v164                          ; d65600a3 069121a3
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_3) ; bf8701d3
	v_lshlrev_b32_e32 v171, 2, v168                             ; 31575082
	v_mul_hi_u32 v169, v167, s15                                ; d72d00a9 00001fa7
	v_add_nc_u32_e32 v173, 2, v171                              ; 4b5b5682
	v_cmp_gt_u32_e64 s82, 13, v171                              ; d44c0052 0003568d
	v_add_nc_u32_e32 v172, 1, v171                              ; 4b595681
	v_cmp_gt_u32_e64 s84, 13, v173                              ; d44c0054 00035a8d
	v_lshrrev_b32_e32 v169, 1, v169                             ; 33535281
	v_cmp_gt_u32_e64 s83, 13, v172                              ; d44c0053 0003588d
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v170, v169, 1, v169                          ; d64600aa 06a503a9
	v_add_nc_u32_e32 v169, v5, v169                             ; 4b535305
	v_sub_nc_u32_e32 v170, v167, v170                           ; 4d5555a7
	v_cmp_gt_u32_e64 s81, s9, v169                              ; d44c0051 00035209
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v170, v3, v170                             ; 4b555503
	v_cmp_gt_u32_e32 vcc_lo, s8, v170                           ; 7c995408
	s_and_b32 s81, s81, vcc_lo                                  ; 8b516a51
	v_cmp_gt_u32_e32 vcc_lo, 9, v167                            ; 7c994e89
	s_and_b32 vcc_lo, s81, vcc_lo                               ; 8b6a6a51
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v174, 0, v170 :: v_dual_add_nc_u32 v171, 3, v171 ; ca615480 aeab5683
	v_dual_cndmask_b32 v175, 0, v169 :: v_dual_cndmask_b32 v176, 0, v168 ; ca535280 afb15080
	image_load v[86:87], v[174:176], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000856ae
	v_add_nc_u32_e32 v181, 16, v44                              ; 4b6a5890
	v_add_nc_u32_e32 v182, 16, v43                              ; 4b6c5690
	s_and_b32 s82, vcc_lo, s82                                  ; 8b52526a
	s_and_b32 s83, vcc_lo, s83                                  ; 8b53536a
	s_and_b32 s84, vcc_lo, s84                                  ; 8b54546a
	v_cmp_gt_u32_e64 s85, 13, v171                              ; d44c0055 0003568d
	v_lshl_or_b32 v165, v165, 16, v166                          ; d65600a5 069921a5
	v_cndmask_b32_e64 v177, 0, v148, s45                        ; d50100b1 00b72880
	v_cndmask_b32_e64 v178, 0, v148, s44                        ; d50100b2 00b32880
	v_cndmask_b32_e64 v179, 0, v148, s47                        ; d50100b3 00bf2880
	v_sub_nc_u32_e32 v181, v182, v181                           ; 4d6b6bb6
	v_lshrrev_b32_e32 v182, 2, v182                             ; 336d6c82
	v_cndmask_b32_e64 v180, 0, v148, s46                        ; d50100b4 00bb2880
	s_and_b32 s85, vcc_lo, s85                                  ; 8b55556a
	v_lshl_or_b32 v177, v177, 16, v178                          ; d65600b1 06c921b1
	v_lshlrev_b32_e32 v185, 2, v181                             ; 31736a82
	v_mul_hi_u32 v183, v182, s15                                ; d72d00b7 00001fb6
	v_lshl_or_b32 v179, v179, 16, v180                          ; d65600b3 06d121b3
	v_add_nc_u32_e32 v187, 2, v185                              ; 4b777282
	v_cmp_gt_u32_e64 s87, 13, v185                              ; d44c0057 0003728d
	v_add_nc_u32_e32 v186, 1, v185                              ; 4b757281
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870133
	v_cmp_gt_u32_e64 s89, 13, v187                              ; d44c0059 0003768d
	v_lshrrev_b32_e32 v183, 1, v183                             ; 336f6e81
	v_cmp_gt_u32_e64 s88, 13, v186                              ; d44c0058 0003748d
	v_lshl_add_u32 v184, v183, 1, v183                          ; d64600b8 06dd03b7
	v_add_nc_u32_e32 v183, v37, v183                            ; 4b6f6f25
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v184, v182, v184                           ; 4d7171b6
	v_cmp_gt_u32_e64 s86, s9, v183                              ; d44c0056 00036e09
	v_add_nc_u32_e32 v184, v36, v184                            ; 4b717124
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v184                           ; 7c997008
	s_and_b32 s86, s86, vcc_lo                                  ; 8b566a56
	v_cmp_gt_u32_e32 vcc_lo, 9, v182                            ; 7c996c89
	s_and_b32 vcc_lo, s86, vcc_lo                               ; 8b6a6a56
	v_dual_cndmask_b32 v188, 0, v184 :: v_dual_add_nc_u32 v185, 3, v185 ; ca617080 bcb97283
	v_dual_cndmask_b32 v189, 0, v183 :: v_dual_cndmask_b32 v190, 0, v181 ; ca536e80 bdbf6a80
	image_load v[94:95], v[188:190], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00085ebc
	v_add_nc_u32_e32 v195, 17, v43                              ; 4b865691
	s_and_b32 s87, vcc_lo, s87                                  ; 8b57576a
	s_and_b32 s88, vcc_lo, s88                                  ; 8b58586a
	s_and_b32 s89, vcc_lo, s89                                  ; 8b59596a
	v_cmp_gt_u32_e64 s90, 13, v185                              ; d44c005a 0003728d
	v_cndmask_b32_e64 v191, 0, v148, s50                        ; d50100bf 00cb2880
	v_cndmask_b32_e64 v192, 0, v148, s49                        ; d50100c0 00c72880
	v_and_b32_e32 v196, -4, v195                                ; 378986c4
	v_cndmask_b32_e64 v193, 0, v148, s52                        ; d50100c1 00d32880
	v_cndmask_b32_e64 v194, 0, v148, s51                        ; d50100c2 00cf2880
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	s_and_b32 s90, vcc_lo, s90                                  ; 8b5a5a6a
	v_lshl_or_b32 v191, v191, 16, v192                          ; d65600bf 070121bf
	v_sub_nc_u32_e32 v196, v195, v196                           ; 4d8989c3
	v_lshrrev_b32_e32 v195, 2, v195                             ; 33878682
	v_lshl_or_b32 v193, v193, 16, v194                          ; d65600c1 070921c1
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_4) ; bf870253
	v_lshlrev_b32_e32 v199, 2, v196                             ; 318f8882
	v_mul_hi_u32 v197, v195, s15                                ; d72d00c5 00001fc3
	v_cmp_gt_u32_e64 s92, 13, v199                              ; d44c005c 00038e8d
	v_add_nc_u32_e32 v200, 1, v199                              ; 4b918e81
	v_add_nc_u32_e32 v201, 2, v199                              ; 4b938e82
	v_lshrrev_b32_e32 v197, 1, v197                             ; 338b8a81
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3) ; bf8701a3
	v_cmp_gt_u32_e64 s93, 13, v200                              ; d44c005d 0003908d
	v_cmp_gt_u32_e64 s94, 13, v201                              ; d44c005e 0003928d
	v_lshl_add_u32 v198, v197, 1, v197                          ; d64600c6 071503c5
	v_add_nc_u32_e32 v197, v37, v197                            ; 4b8b8b25
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v198, v195, v198                           ; 4d8d8dc3
	v_cmp_gt_u32_e64 s91, s9, v197                              ; d44c005b 00038a09
	v_add_nc_u32_e32 v198, v36, v198                            ; 4b8d8d24
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v198                           ; 7c998c08
	s_and_b32 s91, s91, vcc_lo                                  ; 8b5b6a5b
	v_cmp_gt_u32_e32 vcc_lo, 9, v195                            ; 7c998689
	s_and_b32 vcc_lo, s91, vcc_lo                               ; 8b6a6a5b
	v_dual_cndmask_b32 v203, 0, v197 :: v_dual_cndmask_b32 v204, 0, v196 ; ca538a80 cbcd8880
	v_dual_cndmask_b32 v202, 0, v198 :: v_dual_add_nc_u32 v199, 3, v199 ; ca618c80 cac78e83
	image_load v[100:101], v[202:204], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000864ca
	v_add_nc_u32_e32 v205, 64, v66                              ; 4b9a84c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_lshrrev_b32_e32 v206, 2, v205                             ; 339d9a82
	v_and_b32_e32 v205, 3, v205                                 ; 379b9a83
	v_mul_lo_u32 v206, v206, s18                                ; d72c00ce 000025ce
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c1
	v_add_lshl_u32 v207, v206, v70, 2                           ; d64700cf 020a8dce
	v_add_lshl_u32 v206, v206, v68, 2                           ; d64700ce 020a89ce
	s_and_b32 s92, vcc_lo, s92                                  ; 8b5c5c6a
	v_add_nc_u32_e32 v208, 64, v73                              ; 4ba092c0
	v_add_lshl_u32 v207, v207, v205, 3                          ; d64700cf 020f9bcf
	s_and_b32 s93, vcc_lo, s93                                  ; 8b5d5d6a
	v_add_lshl_u32 v206, v206, v205, 3                          ; d64700ce 020f9bce
	v_lshrrev_b32_e32 v209, 2, v208                             ; 33a3a082
	v_and_b32_e32 v208, 3, v208                                 ; 37a1a083
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v209, v209, s18                                ; d72c00d1 000025d1
	v_add_lshl_u32 v210, v209, v77, 2                           ; d64700d2 020a9bd1
	v_add_lshl_u32 v209, v209, v75, 2                           ; d64700d1 020a97d1
	s_and_b32 s94, vcc_lo, s94                                  ; 8b5e5e6a
	v_add_nc_u32_e32 v211, 64, v81                              ; 4ba6a2c0
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870153
	v_add_lshl_u32 v210, v210, v208, 3                          ; d64700d2 020fa1d2
	v_cmp_gt_u32_e64 s95, 13, v199                              ; d44c005f 00038e8d
	v_add_lshl_u32 v209, v209, v208, 3                          ; d64700d1 020fa1d1
	v_lshrrev_b32_e32 v212, 2, v211                             ; 33a9a682
	v_and_b32_e32 v211, 3, v211                                 ; 37a7a683
	v_mul_lo_u32 v212, v212, s18                                ; d72c00d4 000025d4
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_add_lshl_u32 v213, v212, v85, 2                           ; d64700d5 020aabd4
	v_add_lshl_u32 v212, v212, v83, 2                           ; d64700d4 020aa7d4
	v_add_nc_u32_e32 v214, 64, v89                              ; 4bacb2c0
	v_add_lshl_u32 v213, v213, v211, 3                          ; d64700d5 020fa7d5
	v_add_lshl_u32 v212, v212, v211, 3                          ; d64700d4 020fa7d4
	s_and_b32 s95, vcc_lo, s95                                  ; 8b5f5f6a
	v_lshrrev_b32_e32 v215, 2, v214                             ; 33afac82
	v_and_b32_e32 v214, 3, v214                                 ; 37adac83
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v215, v215, s18                                ; d72c00d7 000025d7
	v_add_lshl_u32 v216, v215, v93, 2                           ; d64700d8 020abbd7
	v_add_lshl_u32 v215, v215, v91, 2                           ; d64700d7 020ab7d7
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v216, v216, v214, 3                          ; d64700d8 020fadd8
	v_add_lshl_u32 v215, v215, v214, 3                          ; d64700d7 020fadd7
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[104:105], v207, s[24:27], 0 offen         ; e0540000 804668cf
	buffer_load_b64 v[106:107], v206, s[24:27], 0 offen         ; e0540000 80466ace
	buffer_load_b64 v[108:109], v210, s[24:27], 0 offen         ; e0540000 80466cd2
	buffer_load_b64 v[110:111], v209, s[24:27], 0 offen         ; e0540000 80466ed1
	buffer_load_b64 v[112:113], v213, s[24:27], 0 offen         ; e0540000 804670d5
	buffer_load_b64 v[114:115], v212, s[24:27], 0 offen         ; e0540000 804672d4
	buffer_load_b64 v[116:117], v216, s[24:27], 0 offen         ; e0540000 804674d8
	buffer_load_b64 v[118:119], v215, s[24:27], 0 offen         ; e0540000 804676d7
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v120, v6, v149                                ; 36f12b06
	v_and_b32_e32 v121, v7, v151                                ; 36f32f07
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_mad_u32_u24 v35, 5, v35, v34                              ; d60b0023 048a4685
	v_mad_u32_u24 v65, 9, v66, v65                              ; d60b0041 05068489
	v_mad_u32_u24 v80, 9, v81, v80                              ; d60b0050 0542a289
	v_mad_u32_u24 v33, 9, v73, v33                              ; d60b0021 04869289
	v_mad_u32_u24 v88, 9, v89, v88                              ; d60b0058 0562b289
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v122, v8, v163                                ; 36f54708
	v_and_b32_e32 v123, v9, v165                                ; 36f74b09
	v_lshlrev_b32_e32 v35, 4, v35                               ; 30464684
	v_lshlrev_b32_e32 v65, 4, v65                               ; 30828284
	v_lshlrev_b32_e32 v80, 4, v80                               ; 30a0a084
	v_lshlrev_b32_e32 v33, 4, v33                               ; 30424284
	v_lshlrev_b32_e32 v88, 4, v88                               ; 30b0b084
	ds_store_b128 v2, v[120:123]                                ; db7c0000 00007802
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v120, v14, v177                               ; 36f1630e
	v_and_b32_e32 v121, v15, v179                               ; 36f3670f
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v122, v16, v191                               ; 36f57f10
	v_and_b32_e32 v123, v17, v193                               ; 36f78311
	v_cndmask_b32_e64 v217, 0, v148, s58                        ; d50100d9 00eb2880
	v_cndmask_b32_e64 v218, 0, v148, s57                        ; d50100da 00e72880
	v_cndmask_b32_e64 v219, 0, v148, s60                        ; d50100db 00f32880
	v_cndmask_b32_e64 v220, 0, v148, s59                        ; d50100dc 00ef2880
	v_cndmask_b32_e64 v221, 0, v148, s63                        ; d50100dd 00ff2880
	v_cndmask_b32_e64 v222, 0, v148, s62                        ; d50100de 00fb2880
	v_cndmask_b32_e64 v223, 0, v148, s65                        ; d50100df 01072880
	v_cndmask_b32_e64 v224, 0, v148, s64                        ; d50100e0 01032880
	v_cndmask_b32_e64 v225, 0, v148, s68                        ; d50100e1 01132880
	v_cndmask_b32_e64 v226, 0, v148, s67                        ; d50100e2 010f2880
	v_cndmask_b32_e64 v227, 0, v148, s70                        ; d50100e3 011b2880
	v_cndmask_b32_e64 v228, 0, v148, s69                        ; d50100e4 01172880
	v_cndmask_b32_e64 v229, 0, v148, s73                        ; d50100e5 01272880
	v_cndmask_b32_e64 v230, 0, v148, s72                        ; d50100e6 01232880
	v_lshl_or_b32 v217, v217, 16, v218                          ; d65600d9 076921d9
	v_lshl_or_b32 v219, v219, 16, v220                          ; d65600db 077121db
	v_cndmask_b32_e64 v231, 0, v148, s75                        ; d50100e7 012f2880
	v_cndmask_b32_e64 v232, 0, v148, s74                        ; d50100e8 012b2880
	v_lshl_or_b32 v221, v221, 16, v222                          ; d65600dd 077921dd
	v_lshl_or_b32 v223, v223, 16, v224                          ; d65600df 078121df
	v_lshl_or_b32 v225, v225, 16, v226                          ; d65600e1 078921e1
	v_lshl_or_b32 v227, v227, 16, v228                          ; d65600e3 079121e3
	v_lshl_or_b32 v229, v229, 16, v230                          ; d65600e5 079921e5
	v_lshl_or_b32 v231, v231, 16, v232                          ; d65600e7 07a121e7
	ds_store_b128 v35, v[120:123]                               ; db7c0000 00007823
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v65, v[20:23] offset:5120                     ; db7c1400 00001441
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v33, v[24:27] offset:5120                     ; db7c1400 00001821
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v80, v[28:31] offset:5120                     ; db7c1400 00001c50
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v88, v[48:51] offset:5120                     ; db7c1400 00003058
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_mbcnt_lo_u32_b32 v233, -1, 0                              ; d71f00e9 000100c1
	s_bfe_u32 s96, s13, 0x40015                                 ; 9360ff0d 00040015
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	s_mul_i32 s97, s96, 0xa00                                   ; 9661ff60 00000a00
	v_and_b32_e32 v234, 15, v233                                ; 37d5d28f
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_mad_u32_u24 v235, 0x50, v234, s97                         ; d60b00eb 0187d4ff 00000050
	v_lshlrev_b32_e32 v236, 1, v234                             ; 31d9d481
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s98, s13, 3                                      ; 8562830d
	s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)     ; bf870481
	v_lshl_add_u32 v237, s98, 4, v236                           ; d64600ed 07b10862
	ds_load_b64 v[24:25], v235                                  ; d9d80000 180000eb
	ds_load_b64 v[26:27], v235 offset:8                         ; d9d80008 1a0000eb
	ds_load_b64 v[28:29], v235 offset:16                        ; d9d80010 1c0000eb
	ds_load_b64 v[30:31], v235 offset:24                        ; d9d80018 1e0000eb
	ds_load_b64 v[120:121], v235 offset:1280                    ; d9d80500 780000eb
	ds_load_b64 v[122:123], v235 offset:1288                    ; d9d80508 7a0000eb
	ds_load_b64 v[124:125], v235 offset:1296                    ; d9d80510 7c0000eb
	ds_load_b64 v[126:127], v235 offset:1304                    ; d9d80518 7e0000eb
	ds_load_u16_d16 v128, v237 offset:5120                      ; da981400 800000ed
	ds_load_u16_d16_hi v128, v237 offset:5264                   ; da9c1490 800000ed
	ds_load_u16_d16 v129, v237 offset:5408                      ; da981520 810000ed
	ds_load_u16_d16_hi v129, v237 offset:5552                   ; da9c15b0 810000ed
	ds_load_u16_d16 v130, v237 offset:5696                      ; da981640 820000ed
	ds_load_u16_d16_hi v130, v237 offset:5840                   ; da9c16d0 820000ed
	ds_load_u16_d16 v131, v237 offset:5984                      ; da981760 830000ed
	ds_load_u16_d16_hi v131, v237 offset:6128                   ; da9c17f0 830000ed
	ds_load_u16_d16 v132, v237 offset:6272                      ; da981880 840000ed
	ds_load_u16_d16_hi v132, v237 offset:6416                   ; da9c1910 840000ed
	ds_load_u16_d16 v133, v237 offset:6560                      ; da9819a0 850000ed
	ds_load_u16_d16_hi v133, v237 offset:6704                   ; da9c1a30 850000ed
	ds_load_u16_d16 v134, v237 offset:6848                      ; da981ac0 860000ed
	ds_load_u16_d16_hi v134, v237 offset:6992                   ; da9c1b50 860000ed
	ds_load_u16_d16 v135, v237 offset:7136                      ; da981be0 870000ed
	ds_load_u16_d16_hi v135, v237 offset:7280                   ; da9c1c70 870000ed
	s_add_u32 s99, s13, 16                                      ; 8063900d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_lshr_b32 s100, s99, 3                                     ; 85648363
	v_lshl_add_u32 v236, s100, 4, v236                          ; d64600ec 07b10864
	ds_load_u16_d16 v136, v236 offset:5120                      ; da981400 880000ec
	ds_load_u16_d16_hi v136, v236 offset:5264                   ; da9c1490 880000ec
	ds_load_u16_d16 v137, v236 offset:5408                      ; da981520 890000ec
	ds_load_u16_d16_hi v137, v236 offset:5552                   ; da9c15b0 890000ec
	ds_load_u16_d16 v138, v236 offset:5696                      ; da981640 8a0000ec
	ds_load_u16_d16_hi v138, v236 offset:5840                   ; da9c16d0 8a0000ec
	ds_load_u16_d16 v139, v236 offset:5984                      ; da981760 8b0000ec
	ds_load_u16_d16_hi v139, v236 offset:6128                   ; da9c17f0 8b0000ec
	ds_load_u16_d16 v140, v236 offset:6272                      ; da981880 8c0000ec
	ds_load_u16_d16_hi v140, v236 offset:6416                   ; da9c1910 8c0000ec
	ds_load_u16_d16 v141, v236 offset:6560                      ; da9819a0 8d0000ec
	ds_load_u16_d16_hi v141, v236 offset:6704                   ; da9c1a30 8d0000ec
	ds_load_u16_d16 v142, v236 offset:6848                      ; da981ac0 8e0000ec
	ds_load_u16_d16_hi v142, v236 offset:6992                   ; da9c1b50 8e0000ec
	ds_load_u16_d16 v143, v236 offset:7136                      ; da981be0 8f0000ec
	ds_load_u16_d16_hi v143, v236 offset:7280                   ; da9c1c70 8f0000ec
	ds_load_b64 v[152:153], v235 offset:32                      ; d9d80020 980000eb
	ds_load_b64 v[154:155], v235 offset:40                      ; d9d80028 9a0000eb
	ds_load_b64 v[156:157], v235 offset:48                      ; d9d80030 9c0000eb
	ds_load_b64 v[158:159], v235 offset:56                      ; d9d80038 9e0000eb
	ds_load_b64 v[160:161], v235 offset:1312                    ; d9d80520 a00000eb
	ds_load_b64 v[162:163], v235 offset:1320                    ; d9d80528 a20000eb
	ds_load_b64 v[164:165], v235 offset:1328                    ; d9d80530 a40000eb
	ds_load_b64 v[166:167], v235 offset:1336                    ; d9d80538 a60000eb
	v_add_nc_u32_e32 v238, 24, v12                              ; 4bdc1898
	v_add_nc_u32_e32 v239, 24, v11                              ; 4bde1698
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v238, v239, v238                           ; 4dddddef
	v_lshrrev_b32_e32 v239, 2, v239                             ; 33dfde82
	v_lshlrev_b32_e32 v242, 2, v238                             ; 31e5dc82
	v_mul_hi_u32 v240, v239, s15                                ; d72d00f0 00001fef
	v_cmp_gt_u32_e64 s102, 13, v242                             ; d44c0066 0003e48d
	v_add_nc_u32_e32 v244, 2, v242                              ; 4be9e482
	v_add_nc_u32_e32 v243, 1, v242                              ; 4be7e481
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3) ; bf870194
	v_lshrrev_b32_e32 v240, 1, v240                             ; 33e1e081
	v_cmp_gt_u32_e64 s104, 13, v244                             ; d44c0068 0003e88d
	v_cmp_gt_u32_e64 s103, 13, v243                             ; d44c0067 0003e68d
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870123
	v_lshl_add_u32 v241, v240, 1, v240                          ; d64600f1 07c103f0
	v_add_nc_u32_e32 v240, v5, v240                             ; 4be1e105
	v_sub_nc_u32_e32 v241, v239, v241                           ; 4de3e3ef
	v_cmp_gt_u32_e64 s101, s9, v240                             ; d44c0065 0003e009
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v241, v3, v241                             ; 4be3e303
	v_cmp_gt_u32_e32 vcc_lo, s8, v241                           ; 7c99e208
	s_and_b32 s101, s101, vcc_lo                                ; 8b656a65
	v_cmp_gt_u32_e32 vcc_lo, 9, v239                            ; 7c99de89
	s_and_b32 vcc_lo, s101, vcc_lo                              ; 8b6a6a65
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v245, 0, v241 :: v_dual_add_nc_u32 v242, 3, v242 ; ca61e280 f5f3e483
	v_dual_cndmask_b32 v246, 0, v240 :: v_dual_cndmask_b32 v247, 0, v238 ; ca53e080 f6f7dc80
	image_load v[6:7], v[245:247], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000806f5
	ds_load_u16_d16 v168, v237 offset:7424                      ; da981d00 a80000ed
	ds_load_u16_d16_hi v168, v237 offset:7568                   ; da9c1d90 a80000ed
	ds_load_u16_d16 v169, v237 offset:7712                      ; da981e20 a90000ed
	ds_load_u16_d16_hi v169, v237 offset:7856                   ; da9c1eb0 a90000ed
	ds_load_u16_d16 v170, v237 offset:8000                      ; da981f40 aa0000ed
	ds_load_u16_d16_hi v170, v237 offset:8144                   ; da9c1fd0 aa0000ed
	ds_load_u16_d16 v171, v237 offset:8288                      ; da982060 ab0000ed
	v_add_nc_u32_e32 v248, 25, v11                              ; 4bf01699
	s_and_b32 s102, vcc_lo, s102                                ; 8b66666a
	s_and_b32 s103, vcc_lo, s103                                ; 8b67676a
	s_and_b32 s104, vcc_lo, s104                                ; 8b68686a
	v_cmp_gt_u32_e64 s105, 13, v242                             ; d44c0069 0003e48d
	v_and_b32_e32 v249, -4, v248                                ; 37f3f0c4
	s_and_b32 s105, vcc_lo, s105                                ; 8b69696a
	v_sub_nc_u32_e32 v249, v248, v249                           ; 4df3f3f8
	v_lshrrev_b32_e32 v248, 2, v248                             ; 33f1f082
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c2
	v_lshlrev_b32_e32 v252, 2, v249                             ; 31f9f282
	v_mul_hi_u32 v250, v248, s15                                ; d72d00fa 00001ff8
	v_add_nc_u32_e32 v254, 2, v252                              ; 4bfdf882
	v_add_nc_u32_e32 v253, 1, v252                              ; 4bfbf881
	v_lshrrev_b32_e32 v250, 1, v250                             ; 33f5f481
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3) ; bf8701a2
	v_cmp_gt_u32_e64 s0, 13, v253                               ; d44c0000 0003fa8d
	v_cmp_gt_u32_e64 s1, 13, v254                               ; d44c0001 0003fc8d
	v_lshl_add_u32 v251, v250, 1, v250                          ; d64600fb 07e903fa
	v_add_nc_u32_e32 v250, v5, v250                             ; 4bf5f505
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v251, v248, v251                           ; 4df7f7f8
	v_cmp_gt_u32_e64 vcc_hi, s9, v250                           ; d44c006b 0003f409
	v_add_nc_u32_e32 v251, v3, v251                             ; 4bf7f703
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v251                           ; 7c99f608
	s_and_b32 vcc_lo, vcc_hi, vcc_lo                            ; 8b6a6a6b
	v_cmp_gt_u32_e64 vcc_hi, 9, v248                            ; d44c006b 0003f089
	s_and_b32 vcc_lo, vcc_lo, vcc_hi                            ; 8b6a6b6a
	v_dual_cndmask_b32 v10, 0, v249 :: v_dual_cndmask_b32 v9, 0, v250 ; ca53f280 0a09f480
	v_cndmask_b32_e32 v8, 0, v251, vcc_lo                       ; 0211f680
	image_load v[8:9], v[8:10], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080808
	ds_load_u16_d16_hi v171, v237 offset:8432                   ; da9c20f0 ab0000ed
	ds_load_u16_d16 v172, v237 offset:8576                      ; da982180 ac0000ed
	ds_load_u16_d16_hi v172, v237 offset:8720                   ; da9c2210 ac0000ed
	ds_load_u16_d16 v173, v237 offset:8864                      ; da9822a0 ad0000ed
	ds_load_u16_d16_hi v173, v237 offset:9008                   ; da9c2330 ad0000ed
	ds_load_u16_d16 v174, v237 offset:9152                      ; da9823c0 ae0000ed
	ds_load_u16_d16_hi v174, v237 offset:9296                   ; da9c2450 ae0000ed
	v_cmp_gt_u32_e64 vcc_hi, 13, v252                           ; d44c006b 0003f88d
	v_add_nc_u32_e32 v252, 3, v252                              ; 4bf9f883
	v_add_nc_u32_e32 v13, 24, v44                               ; 4a1a5898
	v_add_nc_u32_e32 v14, 24, v43                               ; 4a1c5698
	s_and_b32 vcc_hi, vcc_lo, vcc_hi                            ; 8b6b6b6a
	s_and_b32 s0, vcc_lo, s0                                    ; 8b00006a
	s_and_b32 s1, vcc_lo, s1                                    ; 8b01016a
	v_cmp_gt_u32_e64 s4, 13, v252                               ; d44c0004 0003f88d
	v_sub_nc_u32_e32 v13, v14, v13                              ; 4c1a1b0e
	v_lshrrev_b32_e32 v14, 2, v14                               ; 321c1c82
	s_and_b32 s4, vcc_lo, s4                                    ; 8b04046a
	v_lshlrev_b32_e32 v17, 2, v13                               ; 30221a82
	v_mul_hi_u32 v15, v14, s15                                  ; d72d000f 00001f0e
	v_cmp_gt_u32_e64 s6, 13, v17                                ; d44c0006 0002228d
	v_add_nc_u32_e32 v21, 2, v17                                ; 4a2a2282
	v_add_nc_u32_e32 v20, 1, v17                                ; 4a282281
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3) ; bf870194
	v_lshrrev_b32_e32 v15, 1, v15                               ; 321e1e81
	v_cmp_gt_u32_e64 s14, 13, v21                               ; d44c000e 00022a8d
	v_cmp_gt_u32_e64 s12, 13, v20                               ; d44c000c 0002288d
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870123
	v_lshl_add_u32 v16, v15, 1, v15                             ; d6460010 043d030f
	v_add_nc_u32_e32 v15, v37, v15                              ; 4a1e1f25
	v_sub_nc_u32_e32 v16, v14, v16                              ; 4c20210e
	v_cmp_gt_u32_e64 s5, s9, v15                                ; d44c0005 00021e09
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v16, v36, v16                              ; 4a202124
	v_cmp_gt_u32_e32 vcc_lo, s8, v16                            ; 7c982008
	s_and_b32 s5, s5, vcc_lo                                    ; 8b056a05
	v_cmp_gt_u32_e32 vcc_lo, 9, v14                             ; 7c981c89
	s_and_b32 vcc_lo, s5, vcc_lo                                ; 8b6a6a05
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v48, 0, v16 :: v_dual_add_nc_u32 v17, 3, v17 ; ca602080 30102283
	v_dual_cndmask_b32 v49, 0, v15 :: v_dual_cndmask_b32 v50, 0, v13 ; ca521e80 31321a80
	image_load v[14:15], v[48:50], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080e30
	ds_load_u16_d16 v175, v237 offset:9440                      ; da9824e0 af0000ed
	ds_load_u16_d16_hi v175, v237 offset:9584                   ; da9c2570 af0000ed
	ds_load_u16_d16 v176, v236 offset:7424                      ; da981d00 b00000ec
	ds_load_u16_d16_hi v176, v236 offset:7568                   ; da9c1d90 b00000ec
	ds_load_u16_d16 v177, v236 offset:7712                      ; da981e20 b10000ec
	ds_load_u16_d16_hi v177, v236 offset:7856                   ; da9c1eb0 b10000ec
	ds_load_u16_d16 v178, v236 offset:8000                      ; da981f40 b20000ec
	v_add_nc_u32_e32 v51, 25, v43                               ; 4a665699
	s_and_b32 s6, vcc_lo, s6                                    ; 8b06066a
	s_and_b32 s12, vcc_lo, s12                                  ; 8b0c0c6a
	s_and_b32 s14, vcc_lo, s14                                  ; 8b0e0e6a
	v_cmp_gt_u32_e64 s19, 13, v17                               ; d44c0013 0002228d
	v_and_b32_e32 v64, -4, v51                                  ; 368066c4
	s_and_b32 s19, vcc_lo, s19                                  ; 8b13136a
	v_sub_nc_u32_e32 v64, v51, v64                              ; 4c808133
	v_lshrrev_b32_e32 v51, 2, v51                               ; 32666682
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_3) ; bf8701d2
	v_lshlrev_b32_e32 v71, 2, v64                               ; 308e8082
	v_mul_hi_u32 v67, v51, s15                                  ; d72d0043 00001f33
	v_add_nc_u32_e32 v74, 2, v71                                ; 4a948e82
	v_add_nc_u32_e32 v72, 1, v71                                ; 4a908e81
	v_cmp_gt_u32_e64 s21, 13, v71                               ; d44c0015 00028e8d
	v_cmp_gt_u32_e64 s23, 13, v74                               ; d44c0017 0002948d
	v_cmp_gt_u32_e64 s22, 13, v72                               ; d44c0016 0002908d
	v_lshrrev_b32_e32 v67, 1, v67                               ; 32868681
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_lshl_add_u32 v69, v67, 1, v67                             ; d6460045 050d0343
	v_add_nc_u32_e32 v67, v37, v67                              ; 4a868725
	v_sub_nc_u32_e32 v69, v51, v69                              ; 4c8a8b33
	v_cmp_gt_u32_e64 s20, s9, v67                               ; d44c0014 00028609
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v69, v36, v69                              ; 4a8a8b24
	v_cmp_gt_u32_e32 vcc_lo, s8, v69                            ; 7c988a08
	s_and_b32 s20, s20, vcc_lo                                  ; 8b146a14
	v_cmp_gt_u32_e32 vcc_lo, 9, v51                             ; 7c986689
	s_and_b32 vcc_lo, s20, vcc_lo                               ; 8b6a6a14
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d9
	v_dual_cndmask_b32 v145, 0, v67 :: v_dual_cndmask_b32 v146, 0, v64 ; ca528680 91928080
	v_dual_cndmask_b32 v144, 0, v69 :: v_dual_add_nc_u32 v71, 3, v71 ; ca608a80 90468e83
	image_load v[16:17], v[144:146], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081090
	ds_load_u16_d16_hi v178, v236 offset:8144                   ; da9c1fd0 b20000ec
	s_movk_i32 s29, 0x60                                        ; b01d0060
	v_add_nc_u32_e32 v147, s29, v66                             ; 4b26841d
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_lshrrev_b32_e32 v149, 2, v147                             ; 332b2682
	v_and_b32_e32 v147, 3, v147                                 ; 37272683
	v_mul_lo_u32 v149, v149, s18                                ; d72c0095 00002595
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c1
	v_add_lshl_u32 v150, v149, v70, 2                           ; d6470096 020a8d95
	v_add_lshl_u32 v149, v149, v68, 2                           ; d6470095 020a8995
	s_and_b32 s21, vcc_lo, s21                                  ; 8b15156a
	v_add_nc_u32_e32 v151, s29, v73                             ; 4b2e921d
	v_add_lshl_u32 v150, v150, v147, 3                          ; d6470096 020f2796
	s_and_b32 s22, vcc_lo, s22                                  ; 8b16166a
	v_add_lshl_u32 v149, v149, v147, 3                          ; d6470095 020f2795
	v_lshrrev_b32_e32 v179, 2, v151                             ; 33672e82
	v_and_b32_e32 v151, 3, v151                                 ; 372f2e83
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v179, v179, s18                                ; d72c00b3 000025b3
	v_add_lshl_u32 v180, v179, v77, 2                           ; d64700b4 020a9bb3
	v_add_lshl_u32 v179, v179, v75, 2                           ; d64700b3 020a97b3
	s_and_b32 s23, vcc_lo, s23                                  ; 8b17176a
	v_add_nc_u32_e32 v181, s29, v81                             ; 4b6aa21d
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870153
	v_add_lshl_u32 v180, v180, v151, 3                          ; d64700b4 020f2fb4
	v_cmp_gt_u32_e64 s28, 13, v71                               ; d44c001c 00028e8d
	v_add_lshl_u32 v179, v179, v151, 3                          ; d64700b3 020f2fb3
	v_lshrrev_b32_e32 v182, 2, v181                             ; 336d6a82
	v_and_b32_e32 v181, 3, v181                                 ; 376b6a83
	v_mul_lo_u32 v182, v182, s18                                ; d72c00b6 000025b6
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_add_lshl_u32 v183, v182, v85, 2                           ; d64700b7 020aabb6
	v_add_lshl_u32 v182, v182, v83, 2                           ; d64700b6 020aa7b6
	v_add_nc_u32_e32 v184, s29, v89                             ; 4b70b21d
	v_add_lshl_u32 v183, v183, v181, 3                          ; d64700b7 020f6bb7
	v_add_lshl_u32 v182, v182, v181, 3                          ; d64700b6 020f6bb6
	s_and_b32 s28, vcc_lo, s28                                  ; 8b1c1c6a
	v_lshrrev_b32_e32 v185, 2, v184                             ; 33737082
	v_and_b32_e32 v184, 3, v184                                 ; 37717083
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v185, v185, s18                                ; d72c00b9 000025b9
	v_add_lshl_u32 v186, v185, v93, 2                           ; d64700ba 020abbb9
	v_add_lshl_u32 v185, v185, v91, 2                           ; d64700b9 020ab7b9
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v186, v186, v184, 3                          ; d64700ba 020f71ba
	v_add_lshl_u32 v185, v185, v184, 3                          ; d64700b9 020f71b9
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[20:21], v150, s[24:27], 0 offen           ; e0540000 80461496
	buffer_load_b64 v[22:23], v149, s[24:27], 0 offen           ; e0540000 80461695
	buffer_load_b64 v[48:49], v180, s[24:27], 0 offen           ; e0540000 804630b4
	buffer_load_b64 v[50:51], v179, s[24:27], 0 offen           ; e0540000 804632b3
	buffer_load_b64 v[144:145], v183, s[24:27], 0 offen         ; e0540000 804690b7
	buffer_load_b64 v[146:147], v182, s[24:27], 0 offen         ; e0540000 804692b6
	buffer_load_b64 v[180:181], v186, s[24:27], 0 offen         ; e0540000 8046b4ba
	buffer_load_b64 v[182:183], v185, s[24:27], 0 offen         ; e0540000 8046b6b9
	ds_load_u16_d16 v179, v236 offset:8288                      ; da982060 b30000ec
	ds_load_u16_d16_hi v179, v236 offset:8432                   ; da9c20f0 b30000ec
	ds_load_u16_d16 v188, v236 offset:8576                      ; da982180 bc0000ec
	ds_load_u16_d16_hi v188, v236 offset:8720                   ; da9c2210 bc0000ec
	ds_load_u16_d16 v189, v236 offset:8864                      ; da9822a0 bd0000ec
	ds_load_u16_d16_hi v189, v236 offset:9008                   ; da9c2330 bd0000ec
	ds_load_u16_d16 v190, v236 offset:9152                      ; da9823c0 be0000ec
	ds_load_u16_d16_hi v190, v236 offset:9296                   ; da9c2450 be0000ec
	ds_load_u16_d16 v191, v236 offset:9440                      ; da9824e0 bf0000ec
	ds_load_u16_d16_hi v191, v236 offset:9584                   ; da9c2570 bf0000ec
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[24:31], v[128:135], 0 ; cc4040c0 1a030118
	v_wmma_f32_16x16x16_f16 v[200:207], v[120:127], v[128:135], 0 ; cc4040c8 1a030178
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v128, v18, v217                               ; 3701b312
	v_and_b32_e32 v129, v19, v219                               ; 3703b713
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v130, v38, v221                               ; 3705bb26
	v_and_b32_e32 v131, v39, v223                               ; 3707bf27
	ds_store_b128 v2, v[128:131] offset:2560                    ; db7c0a00 00008002
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[128:135], v[24:31], v[136:143], 0 ; cc404080 1a031118
	v_wmma_f32_16x16x16_f16 v[24:31], v[120:127], v[136:143], 0 ; cc404018 1a031178
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v120, v40, v225                               ; 36f1c328
	v_and_b32_e32 v121, v41, v227                               ; 36f3c729
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v122, v46, v229                               ; 36f5cb2e
	v_and_b32_e32 v123, v47, v231                               ; 36f7cf2f
	ds_store_b128 v35, v[120:123] offset:2560                   ; db7c0a00 00007823
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v65, v[52:55] offset:9728                     ; db7c2600 00003441
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v33, v[56:59] offset:9728                     ; db7c2600 00003821
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v80, v[60:63] offset:9728                     ; db7c2600 00003c50
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v88, v[96:99] offset:9728                     ; db7c2600 00006058
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_wmma_f32_16x16x16_f16 v[192:199], v[152:159], v[168:175], v[192:199] ; cc4040c0 1f035198
	v_wmma_f32_16x16x16_f16 v[200:207], v[160:167], v[168:175], v[200:207] ; cc4040c8 1f2351a0
	v_cndmask_b32_e64 v187, 0, v148, s78                        ; d50100bb 013b2880
	ds_load_b64 v[56:57], v235 offset:2560                      ; d9d80a00 380000eb
	ds_load_b64 v[58:59], v235 offset:2568                      ; d9d80a08 3a0000eb
	ds_load_b64 v[60:61], v235 offset:2576                      ; d9d80a10 3c0000eb
	ds_load_b64 v[62:63], v235 offset:2584                      ; d9d80a18 3e0000eb
	ds_load_b64 v[120:121], v235 offset:3840                    ; d9d80f00 780000eb
	ds_load_b64 v[122:123], v235 offset:3848                    ; d9d80f08 7a0000eb
	ds_load_b64 v[124:125], v235 offset:3856                    ; d9d80f10 7c0000eb
	ds_load_b64 v[126:127], v235 offset:3864                    ; d9d80f18 7e0000eb
	ds_load_u16_d16 v136, v237 offset:9728                      ; da982600 880000ed
	ds_load_u16_d16_hi v136, v237 offset:9872                   ; da9c2690 880000ed
	ds_load_u16_d16 v137, v237 offset:10016                     ; da982720 890000ed
	ds_load_u16_d16_hi v137, v237 offset:10160                  ; da9c27b0 890000ed
	ds_load_u16_d16 v138, v237 offset:10304                     ; da982840 8a0000ed
	ds_load_u16_d16_hi v138, v237 offset:10448                  ; da9c28d0 8a0000ed
	ds_load_u16_d16 v139, v237 offset:10592                     ; da982960 8b0000ed
	ds_load_u16_d16_hi v139, v237 offset:10736                  ; da9c29f0 8b0000ed
	ds_load_u16_d16 v140, v237 offset:10880                     ; da982a80 8c0000ed
	ds_load_u16_d16_hi v140, v237 offset:11024                  ; da9c2b10 8c0000ed
	ds_load_u16_d16 v141, v237 offset:11168                     ; da982ba0 8d0000ed
	ds_load_u16_d16_hi v141, v237 offset:11312                  ; da9c2c30 8d0000ed
	ds_load_u16_d16 v142, v237 offset:11456                     ; da982cc0 8e0000ed
	ds_load_u16_d16_hi v142, v237 offset:11600                  ; da9c2d50 8e0000ed
	ds_load_u16_d16 v143, v237 offset:11744                     ; da982de0 8f0000ed
	ds_load_u16_d16_hi v143, v237 offset:11888                  ; da9c2e70 8f0000ed
	ds_load_u16_d16 v168, v236 offset:9728                      ; da982600 a80000ec
	ds_load_u16_d16_hi v168, v236 offset:9872                   ; da9c2690 a80000ec
	ds_load_u16_d16 v169, v236 offset:10016                     ; da982720 a90000ec
	ds_load_u16_d16_hi v169, v236 offset:10160                  ; da9c27b0 a90000ec
	ds_load_u16_d16 v170, v236 offset:10304                     ; da982840 aa0000ec
	ds_load_u16_d16_hi v170, v236 offset:10448                  ; da9c28d0 aa0000ec
	ds_load_u16_d16 v171, v236 offset:10592                     ; da982960 ab0000ec
	ds_load_u16_d16_hi v171, v236 offset:10736                  ; da9c29f0 ab0000ec
	ds_load_u16_d16 v172, v236 offset:10880                     ; da982a80 ac0000ec
	ds_load_u16_d16_hi v172, v236 offset:11024                  ; da9c2b10 ac0000ec
	ds_load_u16_d16 v173, v236 offset:11168                     ; da982ba0 ad0000ec
	ds_load_u16_d16_hi v173, v236 offset:11312                  ; da9c2c30 ad0000ec
	ds_load_u16_d16 v174, v236 offset:11456                     ; da982cc0 ae0000ec
	ds_load_u16_d16_hi v174, v236 offset:11600                  ; da9c2d50 ae0000ec
	ds_load_u16_d16 v175, v236 offset:11744                     ; da982de0 af0000ec
	ds_load_u16_d16_hi v175, v236 offset:11888                  ; da9c2e70 af0000ec
	v_cndmask_b32_e64 v208, 0, v148, s77                        ; d50100d0 01372880
	v_cndmask_b32_e64 v209, 0, v148, s80                        ; d50100d1 01432880
	v_dual_mov_b32 v185, v177 :: v_dual_mov_b32 v184, v176      ; ca1001b1 b9b801b0
	v_cndmask_b32_e64 v4, 0, v148, s79                          ; d5010004 013f2880
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870114
	v_lshl_or_b32 v187, v187, 16, v208                          ; d65600bb 074121bb
	v_lshl_or_b32 v209, v209, 16, v4                            ; d65600d1 041121d1
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a2
	v_mov_b32_e32 v1, v187                                      ; 7e0203bb
	v_dual_mov_b32 v187, v179 :: v_dual_mov_b32 v186, v178      ; ca1001b3 bbba01b2
	v_wmma_f32_16x16x16_f16 v[24:31], v[160:167], v[184:191], v[24:31] ; cc404018 1c6371a0
	v_wmma_f32_16x16x16_f16 v[128:135], v[152:159], v[184:191], v[128:135] ; cc404080 1e037198
	ds_load_b64 v[152:153], v235 offset:2592                    ; d9d80a20 980000eb
	ds_load_b64 v[154:155], v235 offset:2600                    ; d9d80a28 9a0000eb
	ds_load_b64 v[156:157], v235 offset:2608                    ; d9d80a30 9c0000eb
	ds_load_b64 v[158:159], v235 offset:2616                    ; d9d80a38 9e0000eb
	ds_load_b64 v[160:161], v235 offset:3872                    ; d9d80f20 a00000eb
	ds_load_b64 v[162:163], v235 offset:3880                    ; d9d80f28 a20000eb
	ds_load_b64 v[164:165], v235 offset:3888                    ; d9d80f30 a40000eb
	ds_load_b64 v[166:167], v235 offset:3896                    ; d9d80f38 a60000eb
	ds_load_u16_d16 v184, v237 offset:12032                     ; da982f00 b80000ed
	ds_load_u16_d16_hi v184, v237 offset:12176                  ; da9c2f90 b80000ed
	ds_load_u16_d16 v185, v237 offset:12320                     ; da983020 b90000ed
	ds_load_u16_d16_hi v185, v237 offset:12464                  ; da9c30b0 b90000ed
	ds_load_u16_d16 v186, v237 offset:12608                     ; da983140 ba0000ed
	ds_load_u16_d16_hi v186, v237 offset:12752                  ; da9c31d0 ba0000ed
	ds_load_u16_d16 v187, v237 offset:12896                     ; da983260 bb0000ed
	ds_load_u16_d16_hi v187, v237 offset:13040                  ; da9c32f0 bb0000ed
	ds_load_u16_d16 v188, v237 offset:13184                     ; da983380 bc0000ed
	ds_load_u16_d16_hi v188, v237 offset:13328                  ; da9c3410 bc0000ed
	ds_load_u16_d16 v189, v237 offset:13472                     ; da9834a0 bd0000ed
	ds_load_u16_d16_hi v189, v237 offset:13616                  ; da9c3530 bd0000ed
	ds_load_u16_d16 v190, v237 offset:13760                     ; da9835c0 be0000ed
	ds_load_u16_d16_hi v190, v237 offset:13904                  ; da9c3650 be0000ed
	ds_load_u16_d16 v191, v237 offset:14048                     ; da9836e0 bf0000ed
	ds_load_u16_d16_hi v191, v237 offset:14192                  ; da9c3770 bf0000ed
	ds_load_u16_d16 v216, v236 offset:12032                     ; da982f00 d80000ec
	v_cndmask_b32_e64 v10, 0, v148, s83                         ; d501000a 014f2880
	v_cndmask_b32_e64 v13, 0, v148, s82                         ; d501000d 014b2880
	v_add_nc_u32_e32 v12, 32, v12                               ; 4a1818a0
	v_add_nc_u32_e32 v18, 32, v11                               ; 4a2416a0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v12, v18, v12                              ; 4c181912
	v_lshrrev_b32_e32 v18, 2, v18                               ; 32242482
	v_lshlrev_b32_e32 v34, 2, v12                               ; 30441882
	v_mul_hi_u32 v19, v18, s15                                  ; d72d0013 00001f12
	v_add_nc_u32_e32 v38, 1, v34                                ; 4a4c4481
	v_cmp_gt_u32_e64 s31, 13, v34                               ; d44c001f 0002448d
	v_add_nc_u32_e32 v39, 2, v34                                ; 4a4e4482
	v_add_nc_u32_e32 v34, 3, v34                                ; 4a444483
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c4
	v_cmp_gt_u32_e64 s40, 13, v38                               ; d44c0028 00024c8d
	v_lshrrev_b32_e32 v19, 1, v19                               ; 32262681
	v_cmp_gt_u32_e64 s41, 13, v39                               ; d44c0029 00024e8d
	v_cmp_gt_u32_e64 s42, 13, v34                               ; d44c002a 0002448d
	v_lshl_add_u32 v32, v19, 1, v19                             ; d6460020 044d0313
	v_add_nc_u32_e32 v19, v5, v19                               ; 4a262705
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v32, v18, v32                              ; 4c404112
	v_cmp_gt_u32_e64 s30, s9, v19                               ; d44c001e 00022609
	v_add_nc_u32_e32 v32, v3, v32                               ; 4a404103
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v32                            ; 7c984008
	s_and_b32 s30, s30, vcc_lo                                  ; 8b1e6a1e
	v_cmp_gt_u32_e32 vcc_lo, 9, v18                             ; 7c982489
	s_and_b32 vcc_lo, s30, vcc_lo                               ; 8b6a6a1e
	v_dual_cndmask_b32 v42, 0, v12 :: v_dual_cndmask_b32 v41, 0, v19 ; ca521880 2a282680
	v_cndmask_b32_e32 v40, 0, v32, vcc_lo                       ; 02504080
	image_load v[18:19], v[40:42], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081228
	ds_load_u16_d16_hi v216, v236 offset:12176                  ; da9c2f90 d80000ec
	ds_load_u16_d16 v217, v236 offset:12320                     ; da983020 d90000ec
	ds_load_u16_d16_hi v217, v236 offset:12464                  ; da9c30b0 d90000ec
	ds_load_u16_d16 v218, v236 offset:12608                     ; da983140 da0000ec
	ds_load_u16_d16_hi v218, v236 offset:12752                  ; da9c31d0 da0000ec
	ds_load_u16_d16 v219, v236 offset:12896                     ; da983260 db0000ec
	ds_load_u16_d16_hi v219, v236 offset:13040                  ; da9c32f0 db0000ec
	v_add_nc_u32_e32 v11, 33, v11                               ; 4a1616a1
	s_and_b32 s31, vcc_lo, s31                                  ; 8b1f1f6a
	s_and_b32 s40, vcc_lo, s40                                  ; 8b28286a
	s_and_b32 s41, vcc_lo, s41                                  ; 8b29296a
	s_and_b32 s42, vcc_lo, s42                                  ; 8b2a2a6a
	v_and_b32_e32 v45, -4, v11                                  ; 365a16c4
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v45, v11, v45                              ; 4c5a5b0b
	v_lshrrev_b32_e32 v11, 2, v11                               ; 32161682
	v_lshlrev_b32_e32 v52, 2, v45                               ; 30685a82
	v_mul_hi_u32 v46, v11, s15                                  ; d72d002e 00001f0b
	v_add_nc_u32_e32 v53, 1, v52                                ; 4a6a6881
	v_cmp_gt_u32_e64 s44, 13, v52                               ; d44c002c 0002688d
	v_add_nc_u32_e32 v54, 2, v52                                ; 4a6c6882
	v_add_nc_u32_e32 v52, 3, v52                                ; 4a686883
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c4
	v_cmp_gt_u32_e64 s45, 13, v53                               ; d44c002d 00026a8d
	v_lshrrev_b32_e32 v46, 1, v46                               ; 325c5c81
	v_cmp_gt_u32_e64 s46, 13, v54                               ; d44c002e 00026c8d
	v_cmp_gt_u32_e64 s47, 13, v52                               ; d44c002f 0002688d
	v_lshl_add_u32 v47, v46, 1, v46                             ; d646002f 04b9032e
	v_add_nc_u32_e32 v5, v5, v46                                ; 4a0a5d05
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v47, v11, v47                              ; 4c5e5f0b
	v_cmp_gt_u32_e64 s43, s9, v5                                ; d44c002b 00020a09
	v_add_nc_u32_e32 v3, v3, v47                                ; 4a065f03
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v3                             ; 7c980608
	s_and_b32 s43, s43, vcc_lo                                  ; 8b2b6a2b
	v_cmp_gt_u32_e32 vcc_lo, 9, v11                             ; 7c981689
	s_and_b32 vcc_lo, s43, vcc_lo                               ; 8b6a6a2b
	v_cndmask_b32_e32 v98, 0, v45, vcc_lo                       ; 02c45a80
	v_dual_cndmask_b32 v97, 0, v5 :: v_dual_cndmask_b32 v96, 0, v3 ; ca520a80 61600680
	image_load v[4:5], v[96:98], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080460
	ds_load_u16_d16 v220, v236 offset:13184                     ; da983380 dc0000ec
	ds_load_u16_d16_hi v220, v236 offset:13328                  ; da9c3410 dc0000ec
	ds_load_u16_d16 v221, v236 offset:13472                     ; da9834a0 dd0000ec
	ds_load_u16_d16_hi v221, v236 offset:13616                  ; da9c3530 dd0000ec
	ds_load_u16_d16 v222, v236 offset:13760                     ; da9835c0 de0000ec
	ds_load_u16_d16_hi v222, v236 offset:13904                  ; da9c3650 de0000ec
	ds_load_u16_d16 v223, v236 offset:14048                     ; da9836e0 df0000ec
	v_add_nc_u32_e32 v44, 32, v44                               ; 4a5858a0
	v_add_nc_u32_e32 v99, 32, v43                               ; 4ac656a0
	s_and_b32 s44, vcc_lo, s44                                  ; 8b2c2c6a
	s_and_b32 s45, vcc_lo, s45                                  ; 8b2d2d6a
	s_and_b32 s46, vcc_lo, s46                                  ; 8b2e2e6a
	s_and_b32 s47, vcc_lo, s47                                  ; 8b2f2f6a
	v_sub_nc_u32_e32 v44, v99, v44                              ; 4c585963
	v_lshrrev_b32_e32 v99, 2, v99                               ; 32c6c682
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_4) ; bf870252
	v_lshlrev_b32_e32 v149, 2, v44                              ; 312a5882
	v_mul_hi_u32 v102, v99, s15                                 ; d72d0066 00001f63
	v_cmp_gt_u32_e64 s49, 13, v149                              ; d44c0031 00032a8d
	v_add_nc_u32_e32 v150, 1, v149                              ; 4b2d2a81
	v_add_nc_u32_e32 v151, 2, v149                              ; 4b2f2a82
	v_lshrrev_b32_e32 v102, 1, v102                             ; 32cccc81
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3) ; bf8701a3
	v_cmp_gt_u32_e64 s50, 13, v150                              ; d44c0032 00032c8d
	v_cmp_gt_u32_e64 s51, 13, v151                              ; d44c0033 00032e8d
	v_lshl_add_u32 v103, v102, 1, v102                          ; d6460067 05990366
	v_add_nc_u32_e32 v102, v37, v102                            ; 4acccd25
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v103, v99, v103                            ; 4ccecf63
	v_cmp_gt_u32_e64 s48, s9, v102                              ; d44c0030 0002cc09
	v_add_nc_u32_e32 v103, v36, v103                            ; 4acecf24
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v103                           ; 7c98ce08
	s_and_b32 s48, s48, vcc_lo                                  ; 8b306a30
	v_cmp_gt_u32_e32 vcc_lo, 9, v99                             ; 7c98c689
	s_and_b32 vcc_lo, s48, vcc_lo                               ; 8b6a6a30
	v_dual_cndmask_b32 v177, 0, v102 :: v_dual_cndmask_b32 v178, 0, v44 ; ca52cc80 b1b25880
	v_dual_cndmask_b32 v176, 0, v103 :: v_dual_add_nc_u32 v149, 3, v149 ; ca60ce80 b0952a83
	image_load v[38:39], v[176:178], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000826b0
	ds_load_u16_d16_hi v223, v236 offset:14192                  ; da9c3770 df0000ec
	v_add_nc_u32_e32 v43, 33, v43                               ; 4a5656a1
	s_and_b32 s49, vcc_lo, s49                                  ; 8b31316a
	s_and_b32 s50, vcc_lo, s50                                  ; 8b32326a
	s_and_b32 s51, vcc_lo, s51                                  ; 8b33336a
	v_cmp_gt_u32_e64 s52, 13, v149                              ; d44c0034 00032a8d
	v_lshl_or_b32 v10, v10, 16, v13                             ; d656000a 0435210a
	v_cndmask_b32_e64 v179, 0, v148, s85                        ; d50100b3 01572880
	v_cndmask_b32_e64 v208, 0, v148, s84                        ; d50100d0 01532880
	v_and_b32_e32 v211, -4, v43                                 ; 37a656c4
	v_cndmask_b32_e64 v210, 0, v148, s88                        ; d50100d2 01632880
	s_and_b32 s52, vcc_lo, s52                                  ; 8b34346a
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870133
	v_lshl_or_b32 v179, v179, 16, v208                          ; d65600b3 074121b3
	v_sub_nc_u32_e32 v211, v43, v211                            ; 4da7a72b
	v_lshrrev_b32_e32 v43, 2, v43                               ; 32565682
	v_lshlrev_b32_e32 v214, 2, v211                             ; 31ada682
	v_mul_hi_u32 v212, v43, s15                                 ; d72d00d4 00001f2b
	v_add_nc_u32_e32 v215, 1, v214                              ; 4bafac81
	v_add_nc_u32_e32 v224, 2, v214                              ; 4bc1ac82
	v_cmp_gt_u32_e64 s53, 13, v214                              ; d44c0035 0003ac8d
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870133
	v_cmp_gt_u32_e64 s54, 13, v215                              ; d44c0036 0003ae8d
	v_lshrrev_b32_e32 v212, 1, v212                             ; 33a9a881
	v_cmp_gt_u32_e64 s56, 13, v224                              ; d44c0038 0003c08d
	v_add_nc_u32_e32 v37, v37, v212                             ; 4a4ba925
	v_lshl_add_u32 v213, v212, 1, v212                          ; d64600d5 075103d4
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a2
	v_cmp_gt_u32_e64 s9, s9, v37                                ; d44c0009 00024a09
	v_sub_nc_u32_e32 v213, v43, v213                            ; 4dabab2b
	v_add_nc_u32_e32 v36, v36, v213                             ; 4a49ab24
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v36                            ; 7c984808
	s_and_b32 s9, s9, vcc_lo                                    ; 8b096a09
	v_cmp_gt_u32_e32 vcc_lo, 9, v43                             ; 7c985689
	s_and_b32 vcc_lo, s9, vcc_lo                                ; 8b6a6a09
	v_dual_cndmask_b32 v225, 0, v36 :: v_dual_add_nc_u32 v214, 3, v214 ; ca604880 e1d7ac83
	v_dual_cndmask_b32 v226, 0, v37 :: v_dual_cndmask_b32 v227, 0, v211 ; ca524a80 e2e3a680
	image_load v[12:13], v[225:227], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080ce1
	v_add_nc_u32_e32 v66, s55, v66                              ; 4a848437
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_lshrrev_b32_e32 v229, 2, v66                              ; 33ca8482
	v_and_b32_e32 v66, 3, v66                                   ; 36848483
	v_mul_lo_u32 v229, v229, s18                                ; d72c00e5 000025e5
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v70, v229, v70, 2                            ; d6470046 020a8de5
	v_add_lshl_u32 v229, v229, v68, 2                           ; d64700e5 020a89e5
	v_add_lshl_u32 v70, v70, v66, 3                             ; d6470046 020e8546
	v_cndmask_b32_e64 v228, 0, v148, s87                        ; d50100e4 015f2880
	v_add_nc_u32_e32 v73, s55, v73                              ; 4a929237
	v_add_lshl_u32 v229, v229, v66, 3                           ; d64700e5 020e85e5
	s_and_b32 s53, vcc_lo, s53                                  ; 8b35356a
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v230, 2, v73                              ; 33cc9282
	v_and_b32_e32 v73, 3, v73                                   ; 36929283
	v_mul_lo_u32 v230, v230, s18                                ; d72c00e6 000025e6
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v77, v230, v77, 2                            ; d647004d 020a9be6
	v_add_lshl_u32 v230, v230, v75, 2                           ; d64700e6 020a97e6
	v_add_lshl_u32 v77, v77, v73, 3                             ; d647004d 020e934d
	s_and_b32 s54, vcc_lo, s54                                  ; 8b36366a
	v_add_nc_u32_e32 v81, s55, v81                              ; 4aa2a237
	v_add_lshl_u32 v230, v230, v73, 3                           ; d64700e6 020e93e6
	s_and_b32 s56, vcc_lo, s56                                  ; 8b38386a
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v231, 2, v81                              ; 33cea282
	v_and_b32_e32 v81, 3, v81                                   ; 36a2a283
	v_mul_lo_u32 v231, v231, s18                                ; d72c00e7 000025e7
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v85, v231, v85, 2                            ; d6470055 020aabe7
	v_add_lshl_u32 v231, v231, v83, 2                           ; d64700e7 020aa7e7
	v_add_lshl_u32 v85, v85, v81, 3                             ; d6470055 020ea355
	v_cmp_gt_u32_e64 s57, 13, v214                              ; d44c0039 0003ac8d
	v_add_nc_u32_e32 v89, s55, v89                              ; 4ab2b237
	v_add_lshl_u32 v231, v231, v81, 3                           ; d64700e7 020ea3e7
	s_and_b32 s57, vcc_lo, s57                                  ; 8b39396a
	v_lshrrev_b32_e32 v232, 2, v89                              ; 33d0b282
	v_and_b32_e32 v89, 3, v89                                   ; 36b2b283
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v232, v232, s18                                ; d72c00e8 000025e8
	v_add_lshl_u32 v93, v232, v93, 2                            ; d647005d 020abbe8
	v_add_lshl_u32 v232, v232, v91, 2                           ; d64700e8 020ab7e8
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v93, v93, v89, 3                             ; d647005d 020eb35d
	v_add_lshl_u32 v232, v232, v89, 3                           ; d64700e8 020eb3e8
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[40:41], v70, s[24:27], 0 offen            ; e0540000 80462846
	buffer_load_b64 v[42:43], v229, s[24:27], 0 offen           ; e0540000 80462ae5
	buffer_load_b64 v[44:45], v77, s[24:27], 0 offen            ; e0540000 80462c4d
	buffer_load_b64 v[46:47], v230, s[24:27], 0 offen           ; e0540000 80462ee6
	buffer_load_b64 v[52:53], v85, s[24:27], 0 offen            ; e0540000 80463455
	buffer_load_b64 v[54:55], v231, s[24:27], 0 offen           ; e0540000 804636e7
	buffer_load_b64 v[68:69], v93, s[24:27], 0 offen            ; e0540000 8046445d
	buffer_load_b64 v[70:71], v232, s[24:27], 0 offen           ; e0540000 804646e8
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[56:63], v[136:143], v[192:199] ; cc4040c0 1f031138
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[56:63], v[168:175], v[128:135] ; cc404080 1e035138
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v56, v78, v1                                  ; 3670034e
	v_and_b32_e32 v57, v79, v209                                ; 3673a34f
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v58, v86, v10                                 ; 36741556
	v_and_b32_e32 v59, v87, v179                                ; 36776757
	v_lshl_or_b32 v210, v210, 16, v228                          ; d65600d2 079121d2
	v_cndmask_b32_e64 v238, 0, v148, s90                        ; d50100ee 016b2880
	v_cndmask_b32_e64 v239, 0, v148, s89                        ; d50100ef 01672880
	v_cndmask_b32_e64 v240, 0, v148, s93                        ; d50100f0 01772880
	v_cndmask_b32_e64 v241, 0, v148, s92                        ; d50100f1 01732880
	v_cndmask_b32_e64 v242, 0, v148, s95                        ; d50100f2 017f2880
	v_cndmask_b32_e64 v243, 0, v148, s94                        ; d50100f3 017b2880
	v_wmma_f32_16x16x16_f16 v[200:207], v[120:127], v[136:143], v[200:207] ; cc4040c8 1f231178
	v_wmma_f32_16x16x16_f16 v[24:31], v[120:127], v[168:175], v[24:31] ; cc404018 1c635178
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[192:199], v[152:159], v[184:191], v[192:199] ; cc4040c0 1f037198
	v_lshl_or_b32 v238, v238, 16, v239                          ; d65600ee 07bd21ee
	v_lshl_or_b32 v240, v240, 16, v241                          ; d65600f0 07c521f0
	v_lshl_or_b32 v242, v242, 16, v243                          ; d65600f2 07cd21f2
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[128:135], v[152:159], v[216:223], v[128:135] ; cc404080 1e03b198
	v_wmma_f32_16x16x16_f16 v[200:207], v[160:167], v[184:191], v[200:207] ; cc4040c8 1f2371a0
	v_wmma_f32_16x16x16_f16 v[24:31], v[160:167], v[216:223], v[24:31] ; cc404018 1c63b1a0
	ds_store_b128 v2, v[56:59]                                  ; db7c0000 00003802
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v56, v94, v210                                ; 3671a55e
	v_and_b32_e32 v57, v95, v238                                ; 3673dd5f
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v58, v100, v240                               ; 3675e164
	v_and_b32_e32 v59, v101, v242                               ; 3677e565
	ds_store_b128 v35, v[56:59]                                 ; db7c0000 00003823
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v65, v[104:107] offset:5120                   ; db7c1400 00006841
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v33, v[108:111] offset:5120                   ; db7c1400 00006c21
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v80, v[112:115] offset:5120                   ; db7c1400 00007050
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v88, v[116:119] offset:5120                   ; db7c1400 00007458
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[56:57], v235                                  ; d9d80000 380000eb
	ds_load_b64 v[58:59], v235 offset:8                         ; d9d80008 3a0000eb
	ds_load_b64 v[60:61], v235 offset:16                        ; d9d80010 3c0000eb
	ds_load_b64 v[62:63], v235 offset:24                        ; d9d80018 3e0000eb
	ds_load_b64 v[72:73], v235 offset:1280                      ; d9d80500 480000eb
	ds_load_b64 v[74:75], v235 offset:1288                      ; d9d80508 4a0000eb
	ds_load_b64 v[76:77], v235 offset:1296                      ; d9d80510 4c0000eb
	ds_load_b64 v[78:79], v235 offset:1304                      ; d9d80518 4e0000eb
	ds_load_u16_d16 v96, v237 offset:5120                       ; da981400 600000ed
	ds_load_u16_d16_hi v96, v237 offset:5264                    ; da9c1490 600000ed
	ds_load_u16_d16 v97, v237 offset:5408                       ; da981520 610000ed
	ds_load_u16_d16_hi v97, v237 offset:5552                    ; da9c15b0 610000ed
	ds_load_u16_d16 v98, v237 offset:5696                       ; da981640 620000ed
	ds_load_u16_d16_hi v98, v237 offset:5840                    ; da9c16d0 620000ed
	ds_load_u16_d16 v99, v237 offset:5984                       ; da981760 630000ed
	ds_load_u16_d16_hi v99, v237 offset:6128                    ; da9c17f0 630000ed
	ds_load_u16_d16 v100, v237 offset:6272                      ; da981880 640000ed
	ds_load_u16_d16_hi v100, v237 offset:6416                   ; da9c1910 640000ed
	ds_load_u16_d16 v101, v237 offset:6560                      ; da9819a0 650000ed
	ds_load_u16_d16_hi v101, v237 offset:6704                   ; da9c1a30 650000ed
	ds_load_u16_d16 v102, v237 offset:6848                      ; da981ac0 660000ed
	ds_load_u16_d16_hi v102, v237 offset:6992                   ; da9c1b50 660000ed
	ds_load_u16_d16 v103, v237 offset:7136                      ; da981be0 670000ed
	ds_load_u16_d16_hi v103, v237 offset:7280                   ; da9c1c70 670000ed
	ds_load_u16_d16 v104, v236 offset:5120                      ; da981400 680000ec
	ds_load_u16_d16_hi v104, v236 offset:5264                   ; da9c1490 680000ec
	ds_load_u16_d16 v105, v236 offset:5408                      ; da981520 690000ec
	ds_load_u16_d16_hi v105, v236 offset:5552                   ; da9c15b0 690000ec
	ds_load_u16_d16 v106, v236 offset:5696                      ; da981640 6a0000ec
	ds_load_u16_d16_hi v106, v236 offset:5840                   ; da9c16d0 6a0000ec
	ds_load_u16_d16 v107, v236 offset:5984                      ; da981760 6b0000ec
	ds_load_u16_d16_hi v107, v236 offset:6128                   ; da9c17f0 6b0000ec
	ds_load_u16_d16 v108, v236 offset:6272                      ; da981880 6c0000ec
	ds_load_u16_d16_hi v108, v236 offset:6416                   ; da9c1910 6c0000ec
	ds_load_u16_d16 v109, v236 offset:6560                      ; da9819a0 6d0000ec
	ds_load_u16_d16_hi v109, v236 offset:6704                   ; da9c1a30 6d0000ec
	ds_load_u16_d16 v110, v236 offset:6848                      ; da981ac0 6e0000ec
	ds_load_u16_d16_hi v110, v236 offset:6992                   ; da9c1b50 6e0000ec
	ds_load_u16_d16 v111, v236 offset:7136                      ; da981be0 6f0000ec
	ds_load_u16_d16_hi v111, v236 offset:7280                   ; da9c1c70 6f0000ec
	ds_load_b64 v[112:113], v235 offset:32                      ; d9d80020 700000eb
	ds_load_b64 v[114:115], v235 offset:40                      ; d9d80028 720000eb
	ds_load_b64 v[116:117], v235 offset:48                      ; d9d80030 740000eb
	ds_load_b64 v[118:119], v235 offset:56                      ; d9d80038 760000eb
	ds_load_b64 v[120:121], v235 offset:1312                    ; d9d80520 780000eb
	ds_load_b64 v[122:123], v235 offset:1320                    ; d9d80528 7a0000eb
	ds_load_b64 v[124:125], v235 offset:1328                    ; d9d80530 7c0000eb
	ds_load_b64 v[126:127], v235 offset:1336                    ; d9d80538 7e0000eb
	ds_load_u16_d16 v136, v237 offset:7424                      ; da981d00 880000ed
	ds_load_u16_d16_hi v136, v237 offset:7568                   ; da9c1d90 880000ed
	ds_load_u16_d16 v137, v237 offset:7712                      ; da981e20 890000ed
	ds_load_u16_d16_hi v137, v237 offset:7856                   ; da9c1eb0 890000ed
	ds_load_u16_d16 v138, v237 offset:8000                      ; da981f40 8a0000ed
	ds_load_u16_d16_hi v138, v237 offset:8144                   ; da9c1fd0 8a0000ed
	ds_load_u16_d16 v139, v237 offset:8288                      ; da982060 8b0000ed
	ds_load_u16_d16_hi v139, v237 offset:8432                   ; da9c20f0 8b0000ed
	ds_load_u16_d16 v140, v237 offset:8576                      ; da982180 8c0000ed
	ds_load_u16_d16_hi v140, v237 offset:8720                   ; da9c2210 8c0000ed
	ds_load_u16_d16 v141, v237 offset:8864                      ; da9822a0 8d0000ed
	ds_load_u16_d16_hi v141, v237 offset:9008                   ; da9c2330 8d0000ed
	ds_load_u16_d16 v142, v237 offset:9152                      ; da9823c0 8e0000ed
	ds_load_u16_d16_hi v142, v237 offset:9296                   ; da9c2450 8e0000ed
	ds_load_u16_d16 v143, v237 offset:9440                      ; da9824e0 8f0000ed
	ds_load_u16_d16_hi v143, v237 offset:9584                   ; da9c2570 8f0000ed
	ds_load_u16_d16 v152, v236 offset:7424                      ; da981d00 980000ec
	ds_load_u16_d16_hi v152, v236 offset:7568                   ; da9c1d90 980000ec
	ds_load_u16_d16 v153, v236 offset:7712                      ; da981e20 990000ec
	ds_load_u16_d16_hi v153, v236 offset:7856                   ; da9c1eb0 990000ec
	ds_load_u16_d16 v154, v236 offset:8000                      ; da981f40 9a0000ec
	ds_load_u16_d16_hi v154, v236 offset:8144                   ; da9c1fd0 9a0000ec
	ds_load_u16_d16 v155, v236 offset:8288                      ; da982060 9b0000ec
	ds_load_u16_d16_hi v155, v236 offset:8432                   ; da9c20f0 9b0000ec
	ds_load_u16_d16 v156, v236 offset:8576                      ; da982180 9c0000ec
	ds_load_u16_d16_hi v156, v236 offset:8720                   ; da9c2210 9c0000ec
	ds_load_u16_d16 v157, v236 offset:8864                      ; da9822a0 9d0000ec
	ds_load_u16_d16_hi v157, v236 offset:9008                   ; da9c2330 9d0000ec
	ds_load_u16_d16 v158, v236 offset:9152                      ; da9823c0 9e0000ec
	ds_load_u16_d16_hi v158, v236 offset:9296                   ; da9c2450 9e0000ec
	ds_load_u16_d16 v159, v236 offset:9440                      ; da9824e0 9f0000ec
	ds_load_u16_d16_hi v159, v236 offset:9584                   ; da9c2570 9f0000ec
	v_cndmask_b32_e64 v244, 0, v148, s103                       ; d50100f4 019f2880
	v_cndmask_b32_e64 v245, 0, v148, s102                       ; d50100f5 019b2880
	v_cndmask_b32_e64 v246, 0, v148, s105                       ; d50100f6 01a72880
	v_cndmask_b32_e64 v247, 0, v148, s104                       ; d50100f7 01a32880
	v_cndmask_b32_e64 v248, 0, v148, s0                         ; d50100f8 00032880
	v_cndmask_b32_e64 v249, 0, v148, vcc_hi                     ; d50100f9 01af2880
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[56:63], v[96:103], v[192:199] ; cc4040c0 1f02c138
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[56:63], v[104:111], v[128:135] ; cc404080 1e02d138
	v_cndmask_b32_e64 v250, 0, v148, s4                         ; d50100fa 00132880
	v_cndmask_b32_e64 v251, 0, v148, s1                         ; d50100fb 00072880
	v_cndmask_b32_e64 v252, 0, v148, s12                        ; d50100fc 00332880
	v_cndmask_b32_e64 v253, 0, v148, s6                         ; d50100fd 001b2880
	v_cndmask_b32_e64 v254, 0, v148, s19                        ; d50100fe 004f2880
	v_lshl_or_b32 v244, v244, 16, v245                          ; d65600f4 07d521f4
	v_lshl_or_b32 v246, v246, 16, v247                          ; d65600f6 07dd21f6
	v_lshl_or_b32 v248, v248, 16, v249                          ; d65600f8 07e521f8
	v_cndmask_b32_e64 v255, 0, v148, s14                        ; d50100ff 003b2880
	v_cndmask_b32_e64 v1, 0, v148, s21                          ; d5010001 00572880
	v_cndmask_b32_e64 v3, 0, v148, s28                          ; d5010003 00732880
	v_cndmask_b32_e64 v10, 0, v148, s23                         ; d501000a 005f2880
	v_wmma_f32_16x16x16_f16 v[200:207], v[72:79], v[96:103], v[200:207] ; cc4040c8 1f22c148
	v_lshl_or_b32 v250, v250, 16, v251                          ; d65600fa 07ed21fa
	v_wmma_f32_16x16x16_f16 v[24:31], v[72:79], v[104:111], v[24:31] ; cc404018 1c62d148
	v_lshl_or_b32 v252, v252, 16, v253                          ; d65600fc 07f521fc
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[192:199], v[112:119], v[136:143], v[192:199] ; cc4040c0 1f031170
	s_waitcnt vmcnt(23)                                         ; bf895ff7
	v_and_b32_e32 v56, v6, v244                                 ; 3671e906
	v_and_b32_e32 v57, v7, v246                                 ; 3673ed07
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	v_and_b32_e32 v58, v8, v248                                 ; 3675f108
	v_lshl_or_b32 v254, v254, 16, v255                          ; d65600fe 07fd21fe
	v_cndmask_b32_e64 v255, 0, v148, s22                        ; d50100ff 005b2880
	v_lshl_or_b32 v3, v3, 16, v10                               ; d6560003 04292103
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[128:135], v[112:119], v[152:159], v[128:135] ; cc404080 1e033170
	v_and_b32_e32 v59, v9, v250                                 ; 3677f509
	v_wmma_f32_16x16x16_f16 v[200:207], v[120:127], v[136:143], v[200:207] ; cc4040c8 1f231178
	s_waitcnt vmcnt(21)                                         ; bf8957f7
	v_and_b32_e32 v8, v14, v252                                 ; 3611f90e
	v_wmma_f32_16x16x16_f16 v[24:31], v[120:127], v[152:159], v[24:31] ; cc404018 1c633178
	v_and_b32_e32 v9, v15, v254                                 ; 3613fd0f
	v_lshl_or_b32 v255, v255, 16, v1                            ; d65600ff 040521ff
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	v_and_b32_e32 v11, v17, v3                                  ; 36160711
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_and_b32_e32 v10, v16, v255                                ; 3615ff10
	ds_store_b128 v2, v[56:59] offset:2560                      ; db7c0a00 00003802
	ds_store_b128 v35, v[8:11] offset:2560                      ; db7c0a00 00000823
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v65, v[20:23] offset:9728                     ; db7c2600 00001441
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v33, v[48:51] offset:9728                     ; db7c2600 00003021
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v80, v[144:147] offset:9728                   ; db7c2600 00009050
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v88, v[180:183] offset:9728                   ; db7c2600 0000b458
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[56:57], v235 offset:2560                      ; d9d80a00 380000eb
	ds_load_b64 v[58:59], v235 offset:2568                      ; d9d80a08 3a0000eb
	ds_load_b64 v[60:61], v235 offset:2576                      ; d9d80a10 3c0000eb
	ds_load_b64 v[62:63], v235 offset:2584                      ; d9d80a18 3e0000eb
	ds_load_b64 v[72:73], v235 offset:3840                      ; d9d80f00 480000eb
	ds_load_b64 v[74:75], v235 offset:3848                      ; d9d80f08 4a0000eb
	ds_load_b64 v[76:77], v235 offset:3856                      ; d9d80f10 4c0000eb
	ds_load_b64 v[78:79], v235 offset:3864                      ; d9d80f18 4e0000eb
	ds_load_u16_d16 v96, v237 offset:9728                       ; da982600 600000ed
	ds_load_u16_d16_hi v96, v237 offset:9872                    ; da9c2690 600000ed
	ds_load_u16_d16 v97, v237 offset:10016                      ; da982720 610000ed
	ds_load_u16_d16_hi v97, v237 offset:10160                   ; da9c27b0 610000ed
	ds_load_u16_d16 v98, v237 offset:10304                      ; da982840 620000ed
	ds_load_u16_d16_hi v98, v237 offset:10448                   ; da9c28d0 620000ed
	ds_load_u16_d16 v99, v237 offset:10592                      ; da982960 630000ed
	ds_load_u16_d16_hi v99, v237 offset:10736                   ; da9c29f0 630000ed
	ds_load_u16_d16 v100, v237 offset:10880                     ; da982a80 640000ed
	ds_load_u16_d16_hi v100, v237 offset:11024                  ; da9c2b10 640000ed
	ds_load_u16_d16 v101, v237 offset:11168                     ; da982ba0 650000ed
	ds_load_u16_d16_hi v101, v237 offset:11312                  ; da9c2c30 650000ed
	ds_load_u16_d16 v102, v237 offset:11456                     ; da982cc0 660000ed
	ds_load_u16_d16_hi v102, v237 offset:11600                  ; da9c2d50 660000ed
	ds_load_u16_d16 v103, v237 offset:11744                     ; da982de0 670000ed
	ds_load_u16_d16_hi v103, v237 offset:11888                  ; da9c2e70 670000ed
	ds_load_u16_d16 v104, v236 offset:9728                      ; da982600 680000ec
	ds_load_u16_d16_hi v104, v236 offset:9872                   ; da9c2690 680000ec
	ds_load_u16_d16 v105, v236 offset:10016                     ; da982720 690000ec
	ds_load_u16_d16_hi v105, v236 offset:10160                  ; da9c27b0 690000ec
	ds_load_u16_d16 v106, v236 offset:10304                     ; da982840 6a0000ec
	ds_load_u16_d16_hi v106, v236 offset:10448                  ; da9c28d0 6a0000ec
	ds_load_u16_d16 v107, v236 offset:10592                     ; da982960 6b0000ec
	ds_load_u16_d16_hi v107, v236 offset:10736                  ; da9c29f0 6b0000ec
	ds_load_u16_d16 v108, v236 offset:10880                     ; da982a80 6c0000ec
	ds_load_u16_d16_hi v108, v236 offset:11024                  ; da9c2b10 6c0000ec
	ds_load_u16_d16 v109, v236 offset:11168                     ; da982ba0 6d0000ec
	ds_load_u16_d16_hi v109, v236 offset:11312                  ; da9c2c30 6d0000ec
	ds_load_u16_d16 v110, v236 offset:11456                     ; da982cc0 6e0000ec
	ds_load_u16_d16_hi v110, v236 offset:11600                  ; da9c2d50 6e0000ec
	ds_load_u16_d16 v111, v236 offset:11744                     ; da982de0 6f0000ec
	ds_load_u16_d16_hi v111, v236 offset:11888                  ; da9c2e70 6f0000ec
	ds_load_b64 v[112:113], v235 offset:2592                    ; d9d80a20 700000eb
	ds_load_b64 v[114:115], v235 offset:2600                    ; d9d80a28 720000eb
	ds_load_b64 v[116:117], v235 offset:2608                    ; d9d80a30 740000eb
	ds_load_b64 v[118:119], v235 offset:2616                    ; d9d80a38 760000eb
	ds_load_b64 v[120:121], v235 offset:3872                    ; d9d80f20 780000eb
	ds_load_b64 v[122:123], v235 offset:3880                    ; d9d80f28 7a0000eb
	ds_load_b64 v[124:125], v235 offset:3888                    ; d9d80f30 7c0000eb
	ds_load_b64 v[126:127], v235 offset:3896                    ; d9d80f38 7e0000eb
	ds_load_u16_d16 v136, v237 offset:12032                     ; da982f00 880000ed
	ds_load_u16_d16_hi v136, v237 offset:12176                  ; da9c2f90 880000ed
	ds_load_u16_d16 v137, v237 offset:12320                     ; da983020 890000ed
	ds_load_u16_d16_hi v137, v237 offset:12464                  ; da9c30b0 890000ed
	ds_load_u16_d16 v138, v237 offset:12608                     ; da983140 8a0000ed
	ds_load_u16_d16_hi v138, v237 offset:12752                  ; da9c31d0 8a0000ed
	ds_load_u16_d16 v139, v237 offset:12896                     ; da983260 8b0000ed
	ds_load_u16_d16_hi v139, v237 offset:13040                  ; da9c32f0 8b0000ed
	ds_load_u16_d16 v140, v237 offset:13184                     ; da983380 8c0000ed
	ds_load_u16_d16_hi v140, v237 offset:13328                  ; da9c3410 8c0000ed
	ds_load_u16_d16 v141, v237 offset:13472                     ; da9834a0 8d0000ed
	ds_load_u16_d16_hi v141, v237 offset:13616                  ; da9c3530 8d0000ed
	ds_load_u16_d16 v142, v237 offset:13760                     ; da9835c0 8e0000ed
	ds_load_u16_d16_hi v142, v237 offset:13904                  ; da9c3650 8e0000ed
	ds_load_u16_d16 v143, v237 offset:14048                     ; da9836e0 8f0000ed
	ds_load_u16_d16_hi v143, v237 offset:14192                  ; da9c3770 8f0000ed
	ds_load_u16_d16 v152, v236 offset:12032                     ; da982f00 980000ec
	ds_load_u16_d16_hi v152, v236 offset:12176                  ; da9c2f90 980000ec
	ds_load_u16_d16 v153, v236 offset:12320                     ; da983020 990000ec
	ds_load_u16_d16_hi v153, v236 offset:12464                  ; da9c30b0 990000ec
	ds_load_u16_d16 v154, v236 offset:12608                     ; da983140 9a0000ec
	ds_load_u16_d16_hi v154, v236 offset:12752                  ; da9c31d0 9a0000ec
	ds_load_u16_d16 v155, v236 offset:12896                     ; da983260 9b0000ec
	ds_load_u16_d16_hi v155, v236 offset:13040                  ; da9c32f0 9b0000ec
	ds_load_u16_d16 v156, v236 offset:13184                     ; da983380 9c0000ec
	ds_load_u16_d16_hi v156, v236 offset:13328                  ; da9c3410 9c0000ec
	ds_load_u16_d16 v157, v236 offset:13472                     ; da9834a0 9d0000ec
	ds_load_u16_d16_hi v157, v236 offset:13616                  ; da9c3530 9d0000ec
	ds_load_u16_d16 v158, v236 offset:13760                     ; da9835c0 9e0000ec
	ds_load_u16_d16_hi v158, v236 offset:13904                  ; da9c3650 9e0000ec
	ds_load_u16_d16 v159, v236 offset:14048                     ; da9836e0 9f0000ec
	ds_load_u16_d16_hi v159, v236 offset:14192                  ; da9c3770 9f0000ec
	v_cndmask_b32_e64 v11, 0, v148, s40                         ; d501000b 00a32880
	v_cndmask_b32_e64 v14, 0, v148, s31                         ; d501000e 007f2880
	v_cndmask_b32_e64 v15, 0, v148, s42                         ; d501000f 00ab2880
	v_cndmask_b32_e64 v16, 0, v148, s41                         ; d5010010 00a72880
	v_cndmask_b32_e64 v17, 0, v148, s45                         ; d5010011 00b72880
	v_cndmask_b32_e64 v20, 0, v148, s44                         ; d5010014 00b32880
	v_cndmask_b32_e64 v21, 0, v148, s47                         ; d5010015 00bf2880
	v_cndmask_b32_e64 v22, 0, v148, s46                         ; d5010016 00bb2880
	v_cndmask_b32_e64 v23, 0, v148, s50                         ; d5010017 00cb2880
	v_cndmask_b32_e64 v32, 0, v148, s49                         ; d5010020 00c72880
	v_cndmask_b32_e64 v34, 0, v148, s52                         ; d5010022 00d32880
	v_cndmask_b32_e64 v36, 0, v148, s51                         ; d5010024 00cf2880
	v_cndmask_b32_e64 v37, 0, v148, s54                         ; d5010025 00db2880
	v_lshl_or_b32 v11, v11, 16, v14                             ; d656000b 0439210b
	v_cndmask_b32_e64 v48, 0, v148, s53                         ; d5010030 00d72880
	v_lshl_or_b32 v15, v15, 16, v16                             ; d656000f 0441210f
	v_cndmask_b32_e64 v49, 0, v148, s57                         ; d5010031 00e72880
	v_lshl_or_b32 v17, v17, 16, v20                             ; d6560011 04512111
	v_cndmask_b32_e64 v148, 0, v148, s56                        ; d5010094 00e32880
	v_lshl_or_b32 v21, v21, 16, v22                             ; d6560015 04592115
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[56:63], v[96:103], v[192:199] ; cc4040c0 1f02c138
	v_wmma_f32_16x16x16_f16 v[200:207], v[72:79], v[96:103], v[200:207] ; cc4040c8 1f22c148
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[56:63], v[104:111], v[128:135] ; cc404080 1e02d138
	v_lshl_or_b32 v23, v23, 16, v32                             ; d6560017 04812117
	v_wmma_f32_16x16x16_f16 v[24:31], v[72:79], v[104:111], v[24:31] ; cc404018 1c62d148
	v_lshl_or_b32 v34, v34, 16, v36                             ; d6560022 04912122
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v8, v18, v11                                  ; 36101712
	v_lshl_or_b32 v37, v37, 16, v48                             ; d6560025 04c12125
	v_and_b32_e32 v9, v19, v15                                  ; 36121f13
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v10, v4, v17                                  ; 36142304
	v_lshl_or_b32 v49, v49, 16, v148                            ; d6560031 06512131
	v_and_b32_e32 v11, v5, v21                                  ; 36162b05
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[192:199], v[112:119], v[136:143], v[192:199] ; cc4040c0 1f031170
	v_wmma_f32_16x16x16_f16 v[200:207], v[120:127], v[136:143], v[200:207] ; cc4040c8 1f231178
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v4, v38, v23                                  ; 36082f26
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[128:135], v[112:119], v[152:159], v[128:135] ; cc404080 1e033170
	v_and_b32_e32 v5, v39, v34                                  ; 360a4527
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v6, v12, v37                                  ; 360c4b0c
	v_and_b32_e32 v7, v13, v49                                  ; 360e630d
	v_wmma_f32_16x16x16_f16 v[24:31], v[120:127], v[152:159], v[24:31] ; cc404018 1c633178
	ds_store_b128 v2, v[8:11]                                   ; db7c0000 00000802
	ds_store_b128 v35, v[4:7]                                   ; db7c0000 00000423
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v65, v[40:43] offset:5120                     ; db7c1400 00002841
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v33, v[44:47] offset:5120                     ; db7c1400 00002c21
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v80, v[52:55] offset:5120                     ; db7c1400 00003450
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v88, v[68:71] offset:5120                     ; db7c1400 00004458
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v235                                    ; d9d80000 080000eb
	ds_load_b64 v[10:11], v235 offset:8                         ; d9d80008 0a0000eb
	ds_load_b64 v[12:13], v235 offset:16                        ; d9d80010 0c0000eb
	ds_load_b64 v[14:15], v235 offset:24                        ; d9d80018 0e0000eb
	ds_load_b64 v[16:17], v235 offset:1280                      ; d9d80500 100000eb
	ds_load_b64 v[18:19], v235 offset:1288                      ; d9d80508 120000eb
	ds_load_b64 v[20:21], v235 offset:1296                      ; d9d80510 140000eb
	ds_load_b64 v[22:23], v235 offset:1304                      ; d9d80518 160000eb
	ds_load_u16_d16 v32, v237 offset:5120                       ; da981400 200000ed
	ds_load_u16_d16_hi v32, v237 offset:5264                    ; da9c1490 200000ed
	ds_load_u16_d16 v33, v237 offset:5408                       ; da981520 210000ed
	ds_load_u16_d16_hi v33, v237 offset:5552                    ; da9c15b0 210000ed
	ds_load_u16_d16 v34, v237 offset:5696                       ; da981640 220000ed
	ds_load_u16_d16_hi v34, v237 offset:5840                    ; da9c16d0 220000ed
	ds_load_u16_d16 v35, v237 offset:5984                       ; da981760 230000ed
	ds_load_u16_d16_hi v35, v237 offset:6128                    ; da9c17f0 230000ed
	ds_load_u16_d16 v36, v237 offset:6272                       ; da981880 240000ed
	ds_load_u16_d16_hi v36, v237 offset:6416                    ; da9c1910 240000ed
	ds_load_u16_d16 v37, v237 offset:6560                       ; da9819a0 250000ed
	ds_load_u16_d16_hi v37, v237 offset:6704                    ; da9c1a30 250000ed
	ds_load_u16_d16 v38, v237 offset:6848                       ; da981ac0 260000ed
	ds_load_u16_d16_hi v38, v237 offset:6992                    ; da9c1b50 260000ed
	ds_load_u16_d16 v39, v237 offset:7136                       ; da981be0 270000ed
	ds_load_u16_d16_hi v39, v237 offset:7280                    ; da9c1c70 270000ed
	ds_load_u16_d16 v40, v236 offset:5120                       ; da981400 280000ec
	ds_load_u16_d16_hi v40, v236 offset:5264                    ; da9c1490 280000ec
	ds_load_u16_d16 v41, v236 offset:5408                       ; da981520 290000ec
	ds_load_u16_d16_hi v41, v236 offset:5552                    ; da9c15b0 290000ec
	ds_load_u16_d16 v42, v236 offset:5696                       ; da981640 2a0000ec
	ds_load_u16_d16_hi v42, v236 offset:5840                    ; da9c16d0 2a0000ec
	ds_load_u16_d16 v43, v236 offset:5984                       ; da981760 2b0000ec
	ds_load_u16_d16_hi v43, v236 offset:6128                    ; da9c17f0 2b0000ec
	ds_load_u16_d16 v44, v236 offset:6272                       ; da981880 2c0000ec
	ds_load_u16_d16_hi v44, v236 offset:6416                    ; da9c1910 2c0000ec
	ds_load_u16_d16 v45, v236 offset:6560                       ; da9819a0 2d0000ec
	ds_load_u16_d16_hi v45, v236 offset:6704                    ; da9c1a30 2d0000ec
	ds_load_u16_d16 v46, v236 offset:6848                       ; da981ac0 2e0000ec
	ds_load_u16_d16_hi v46, v236 offset:6992                    ; da9c1b50 2e0000ec
	ds_load_u16_d16 v47, v236 offset:7136                       ; da981be0 2f0000ec
	ds_load_u16_d16_hi v47, v236 offset:7280                    ; da9c1c70 2f0000ec
	ds_load_b64 v[48:49], v235 offset:32                        ; d9d80020 300000eb
	ds_load_b64 v[50:51], v235 offset:40                        ; d9d80028 320000eb
	ds_load_b64 v[52:53], v235 offset:48                        ; d9d80030 340000eb
	ds_load_b64 v[54:55], v235 offset:56                        ; d9d80038 360000eb
	ds_load_b64 v[56:57], v235 offset:1312                      ; d9d80520 380000eb
	ds_load_b64 v[58:59], v235 offset:1320                      ; d9d80528 3a0000eb
	ds_load_b64 v[60:61], v235 offset:1328                      ; d9d80530 3c0000eb
	ds_load_b64 v[62:63], v235 offset:1336                      ; d9d80538 3e0000eb
	ds_load_u16_d16 v64, v237 offset:7424                       ; da981d00 400000ed
	ds_load_u16_d16_hi v64, v237 offset:7568                    ; da9c1d90 400000ed
	ds_load_u16_d16 v65, v237 offset:7712                       ; da981e20 410000ed
	ds_load_u16_d16_hi v65, v237 offset:7856                    ; da9c1eb0 410000ed
	ds_load_u16_d16 v66, v237 offset:8000                       ; da981f40 420000ed
	ds_load_u16_d16_hi v66, v237 offset:8144                    ; da9c1fd0 420000ed
	ds_load_u16_d16 v67, v237 offset:8288                       ; da982060 430000ed
	ds_load_u16_d16_hi v67, v237 offset:8432                    ; da9c20f0 430000ed
	ds_load_u16_d16 v68, v237 offset:8576                       ; da982180 440000ed
	ds_load_u16_d16_hi v68, v237 offset:8720                    ; da9c2210 440000ed
	ds_load_u16_d16 v69, v237 offset:8864                       ; da9822a0 450000ed
	ds_load_u16_d16_hi v69, v237 offset:9008                    ; da9c2330 450000ed
	ds_load_u16_d16 v70, v237 offset:9152                       ; da9823c0 460000ed
	ds_load_u16_d16_hi v70, v237 offset:9296                    ; da9c2450 460000ed
	ds_load_u16_d16 v71, v237 offset:9440                       ; da9824e0 470000ed
	ds_load_u16_d16_hi v71, v237 offset:9584                    ; da9c2570 470000ed
	ds_load_u16_d16 v72, v236 offset:7424                       ; da981d00 480000ec
	ds_load_u16_d16_hi v72, v236 offset:7568                    ; da9c1d90 480000ec
	ds_load_u16_d16 v73, v236 offset:7712                       ; da981e20 490000ec
	ds_load_u16_d16_hi v73, v236 offset:7856                    ; da9c1eb0 490000ec
	ds_load_u16_d16 v74, v236 offset:8000                       ; da981f40 4a0000ec
	ds_load_u16_d16_hi v74, v236 offset:8144                    ; da9c1fd0 4a0000ec
	ds_load_u16_d16 v75, v236 offset:8288                       ; da982060 4b0000ec
	ds_load_u16_d16_hi v75, v236 offset:8432                    ; da9c20f0 4b0000ec
	ds_load_u16_d16 v76, v236 offset:8576                       ; da982180 4c0000ec
	ds_load_u16_d16_hi v76, v236 offset:8720                    ; da9c2210 4c0000ec
	ds_load_u16_d16 v77, v236 offset:8864                       ; da9822a0 4d0000ec
	ds_load_u16_d16_hi v77, v236 offset:9008                    ; da9c2330 4d0000ec
	ds_load_u16_d16 v78, v236 offset:9152                       ; da9823c0 4e0000ec
	ds_load_u16_d16_hi v78, v236 offset:9296                    ; da9c2450 4e0000ec
	ds_load_u16_d16 v79, v236 offset:9440                       ; da9824e0 4f0000ec
	ds_load_u16_d16_hi v79, v236 offset:9584                    ; da9c2570 4f0000ec
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[8:15], v[32:39], v[192:199] ; cc4040c0 1f024108
	v_wmma_f32_16x16x16_f16 v[200:207], v[16:23], v[32:39], v[200:207] ; cc4040c8 1f224110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_and_b32_e32 v233, -16, v233                               ; 37d3d2d0
	v_lshlrev_b32_e32 v234, 2, v234                             ; 31d5d482
	s_lshl_b32 s96, s96, 10                                     ; 84608a60
	v_wmma_f32_16x16x16_f16 v[128:135], v[8:15], v[40:47], v[128:135] ; cc404080 1e025108
	v_wmma_f32_16x16x16_f16 v[24:31], v[16:23], v[40:47], v[24:31] ; cc404018 1c625110
	s_add_u32 s58, s96, s13                                     ; 803a0d60
	v_lshlrev_b32_e32 v81, 4, v233                              ; 30a3d284
	v_wmma_f32_16x16x16_f16 v[192:199], v[48:55], v[64:71], v[192:199] ; cc4040c0 1f028130
	s_lshr_b32 s58, s58, 2                                      ; 853a823a
	s_add_u32 s59, s96, s99                                     ; 803b6360
	v_wmma_f32_16x16x16_f16 v[200:207], v[56:63], v[64:71], v[200:207] ; cc4040c8 1f228138
	v_lshl_add_u32 v82, s58, 4, v81                             ; d6460052 0545083a
	v_add_lshl_u32 v80, s58, v233, 4                            ; d6470050 0213d23a
	s_lshr_b32 s59, s59, 2                                      ; 853b823b
	s_addk_i32 s96, 0x400                                       ; b7e00400
	v_lshl_add_u32 v84, s59, 4, v81                             ; d6460054 0545083b
	v_add_lshl_u32 v83, s59, v233, 4                            ; d6470053 0213d23b
	s_add_u32 s13, s96, s13                                     ; 800d0d60
	v_add_nc_u32_e32 v82, v82, v234                             ; 4aa5d552
	v_add_nc_u32_e32 v80, v80, v234                             ; 4aa1d550
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	v_add_nc_u32_e32 v84, v84, v234                             ; 4aa9d554
	v_add_nc_u32_e32 v83, v83, v234                             ; 4aa7d553
	v_add_lshl_u32 v85, s13, v233, 4                            ; d6470055 0213d20d
	s_add_u32 s96, s96, s99                                     ; 80606360
	v_wmma_f32_16x16x16_f16 v[128:135], v[48:55], v[72:79], v[128:135] ; cc404080 1e029130
	v_lshl_add_u32 v86, s13, 4, v81                             ; d6460056 0545080d
	v_wmma_f32_16x16x16_f16 v[24:31], v[56:63], v[72:79], v[24:31] ; cc404018 1c629138
	s_lshr_b32 s96, s96, 2                                      ; 85608260
	v_add_nc_u32_e32 v85, v85, v234                             ; 4aabd555
	v_add_nc_u32_e32 v86, v86, v234                             ; 4aadd556
	v_add_lshl_u32 v233, s96, v233, 4                           ; d64700e9 0213d260
	v_lshl_add_u32 v81, s96, 4, v81                             ; d6460051 05450860
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_nc_u32_e32 v233, v233, v234                           ; 4bd3d5e9
	v_add_nc_u32_e32 v81, v81, v234                             ; 4aa3d551
	ds_store_2addr_stride64_b32 v80, v192, v193 offset1:2       ; d83c0200 00c1c050
	ds_store_2addr_stride64_b32 v82, v194, v195 offset0:4 offset1:6 ; d83c0604 00c3c252
	ds_store_2addr_stride64_b32 v82, v196, v197 offset0:8 offset1:10 ; d83c0a08 00c5c452
	ds_store_2addr_stride64_b32 v82, v198, v199 offset0:12 offset1:14 ; d83c0e0c 00c7c652
	ds_store_2addr_stride64_b32 v83, v128, v129 offset1:2       ; d83c0200 00818053
	ds_store_2addr_stride64_b32 v84, v130, v131 offset0:4 offset1:6 ; d83c0604 00838254
	ds_store_2addr_stride64_b32 v84, v132, v133 offset0:8 offset1:10 ; d83c0a08 00858454
	ds_store_2addr_stride64_b32 v84, v134, v135 offset0:12 offset1:14 ; d83c0e0c 00878654
	ds_store_2addr_stride64_b32 v85, v200, v201 offset1:2       ; d83c0200 00c9c855
	ds_store_2addr_stride64_b32 v86, v202, v203 offset0:4 offset1:6 ; d83c0604 00cbca56
	ds_store_2addr_stride64_b32 v86, v204, v205 offset0:8 offset1:10 ; d83c0a08 00cdcc56
	ds_store_2addr_stride64_b32 v86, v206, v207 offset0:12 offset1:14 ; d83c0e0c 00cfce56
	ds_store_2addr_stride64_b32 v233, v24, v25 offset1:2        ; d83c0200 001918e9
	ds_store_2addr_stride64_b32 v81, v26, v27 offset0:4 offset1:6 ; d83c0604 001b1a51
	ds_store_2addr_stride64_b32 v81, v28, v29 offset0:8 offset1:10 ; d83c0a08 001d1c51
	ds_store_2addr_stride64_b32 v81, v30, v31 offset0:12 offset1:14 ; d83c0e0c 001f1e51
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
