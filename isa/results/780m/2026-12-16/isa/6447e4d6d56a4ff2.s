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
	s_cbranch_scc0 BB20                                         ; bfa1060b
BB1:
	s_clause 0x1                                                ; bf850001
	s_load_b256 s[24:31], s[2:3], 0x120                         ; f40c0601 f8000120
	s_load_b256 s[32:39], s[2:3], 0x20                          ; f40c0801 f8000020
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_buffer_load_b64 s[8:9], s[28:31], null                    ; f424020e f8000000
	v_min_u32_e32 v1, 0x7f, v0                                  ; 260200ff 0000007f
	s_add_u32 s1, s17, -1                                       ; 8001c111
	v_cvt_f32_u32_e32 v4, s16                                   ; 7e080c10
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_and_b32_e32 v2, 31, v1                                    ; 3604029f
	v_lshrrev_b32_e32 v1, 5, v1                                 ; 32020285
	v_rcp_f32_e32 v4, v4                                        ; 7e085504
	v_add_nc_u32_e32 v3, s11, v2                                ; 4a06040b
	s_movk_i32 s15, 0xff80                                      ; b00fff80
	v_lshlrev_b32_e32 v11, 1, v1                                ; 30160281
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b2
	v_min_u32_e32 v3, s1, v3                                    ; 26060601
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_mul_f32_e32 v4, 0x4f7ffffe, v4                            ; 100808ff 4f7ffffe
	v_cvt_u32_f32_e32 v4, v4                                    ; 7e080f04
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_readfirstlane_b32 s7, v4                                  ; 7e0e0504
	s_mul_i32 s12, s16, s7                                      ; 960c0710
	v_lshrrev_b32_e32 v13, 7, v11                               ; 321a1687
	s_sub_i32 s12, 0, s12                                       ; 818c0c80
	s_mul_hi_u32 s12, s7, s12                                   ; 968c0c07
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_add_u32 s7, s7, s12                                       ; 80070c07
	v_mul_hi_u32 v5, v3, s7                                     ; d72d0005 00000f03
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_mul_lo_u32 v6, v5, s16                                    ; d72c0006 00002105
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	v_sub_nc_u32_e32 v3, v3, v6                                 ; 4c060d03
	v_add_nc_u32_e32 v21, 1, v11                                ; 4a2a1681
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_1) ; bf8700d2
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_and_b32_e32 v22, s15, v21                                 ; 362c2a0f
	s_movk_i32 s19, 0x200                                       ; b0130200
	v_dual_cndmask_b32 v5, v5, v9 :: v_dual_and_b32 v12, s15, v11 ; ca641305 050c160f
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v10, 1, v5 ; ca600f03 030a0a81
	v_sub_nc_u32_e32 v12, v11, v12                              ; 4c18190b
	v_sub_nc_u32_e32 v22, v21, v22                              ; 4c2c2d15
	v_cmp_eq_i32_e32 vcc_lo, 0, v13                             ; 7c841a80
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_lshlrev_b32_e32 v15, 2, v12                               ; 301e1882
	v_lshlrev_b32_e32 v24, 2, v22                               ; 30302c82
	v_lshrrev_b32_e32 v21, 7, v21                               ; 322a2a87
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	v_cmp_gt_u32_e64 s20, s19, v15                              ; d44c0014 00021e13
	v_add_nc_u32_e32 v16, 1, v15                                ; 4a201e81
	v_add_nc_u32_e32 v17, 2, v15                                ; 4a221e82
	v_add_nc_u32_e32 v15, 3, v15                                ; 4a1e1e83
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_cmp_gt_u32_e64 s21, s19, v16                              ; d44c0015 00022013
	v_cmp_gt_u32_e64 s22, s19, v17                              ; d44c0016 00022213
	v_cmp_gt_u32_e64 s23, s19, v15                              ; d44c0017 00021e13
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b2
	v_cmp_gt_u32_e64 s28, s8, v3                                ; d44c001c 00020608
	v_cmp_gt_u32_e64 s31, s19, v24                              ; d44c001f 00023013
	v_add_nc_u32_e32 v14, v5, v13                               ; 4a1c1b05
	v_cmp_gt_u32_e64 s29, s9, v14                               ; d44c001d 00021c09
	s_and_b32 s29, s29, s28                                     ; 8b1d1c1d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 vcc_lo, s29, vcc_lo                               ; 8b6a6a1d
	s_and_b32 s20, vcc_lo, s20                                  ; 8b14146a
	s_and_b32 s21, vcc_lo, s21                                  ; 8b15156a
	v_dual_cndmask_b32 v18, 0, v3 :: v_dual_add_nc_u32 v25, 1, v24 ; ca600680 12183081
	v_dual_cndmask_b32 v19, 0, v14 :: v_dual_add_nc_u32 v26, 2, v24 ; ca601c80 131a3082
	s_and_b32 s22, vcc_lo, s22                                  ; 8b16166a
	s_and_b32 s23, vcc_lo, s23                                  ; 8b17176a
	v_dual_cndmask_b32 v20, 0, v12 :: v_dual_add_nc_u32 v23, v5, v21 ; ca601880 14162b05
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s9, v23                            ; 7c982e09
	s_and_b32 s30, vcc_lo, s28                                  ; 8b1e1c6a
	v_cmp_eq_i32_e32 vcc_lo, 0, v21                             ; 7c842a80
	s_and_b32 vcc_lo, s30, vcc_lo                               ; 8b6a6a1e
	v_dual_cndmask_b32 v27, 0, v3 :: v_dual_add_nc_u32 v24, 3, v24 ; ca600680 1b183083
	v_dual_cndmask_b32 v28, 0, v23 :: v_dual_cndmask_b32 v29, 0, v22 ; ca522e80 1c1c2c80
	s_clause 0x1                                                ; bf850001
	image_load v[6:7], v[18:20], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080612
	image_load v[8:9], v[27:29], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008081b
	v_add_nc_u32_e32 v30, 64, v0                                ; 4a3c00c0
	v_cmp_gt_u32_e64 s40, s19, v25                              ; d44c0028 00023213
	v_cmp_gt_u32_e64 s41, s19, v26                              ; d44c0029 00023413
	s_and_b32 s31, vcc_lo, s31                                  ; 8b1f1f6a
	v_cmp_gt_u32_e64 s42, s19, v24                              ; d44c002a 00023013
	v_min_u32_e32 v31, 0x7f, v30                                ; 263e3cff 0000007f
	s_and_b32 s40, vcc_lo, s40                                  ; 8b28286a
	s_and_b32 s41, vcc_lo, s41                                  ; 8b29296a
	s_and_b32 s42, vcc_lo, s42                                  ; 8b2a2a6a
	v_and_b32_e32 v32, 31, v31                                  ; 36403e9f
	v_lshrrev_b32_e32 v31, 5, v31                               ; 323e3e85
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v33, s11, v32                              ; 4a42400b
	v_min_u32_e32 v33, s1, v33                                  ; 26424201
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v34, v33, s7                                   ; d72d0022 00000f21
	v_mul_lo_u32 v35, v34, s16                                  ; d72c0023 00002122
	v_add_nc_u32_e32 v38, 1, v34                                ; 4a4c4481
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_sub_nc_u32_e32 v33, v33, v35                              ; 4c424721
	v_subrev_nc_u32_e32 v36, s16, v33                           ; 4e484210
	v_cmp_le_u32_e32 vcc_lo, s16, v33                           ; 7c964210
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_dual_cndmask_b32 v33, v33, v36 :: v_dual_lshlrev_b32 v40, 1, v31 ; ca624921 21283e81
	v_cndmask_b32_e32 v34, v34, v38, vcc_lo                     ; 02444d22
	v_cmp_le_u32_e64 s43, s16, v33                              ; d44b002b 00024210
	v_add_nc_u32_e32 v50, 1, v40                                ; 4a645081
	v_lshrrev_b32_e32 v42, 7, v40                               ; 32545087
	v_subrev_nc_u32_e32 v37, s16, v33                           ; 4e4a4210
	v_and_b32_e32 v41, s15, v40                                 ; 3652500f
	v_add_nc_u32_e32 v39, 1, v34                                ; 4a4e4481
	v_and_b32_e32 v51, s15, v50                                 ; 3666640f
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_cndmask_b32_e64 v33, v33, v37, s43                        ; d5010021 00ae4b21
	v_sub_nc_u32_e32 v41, v40, v41                              ; 4c525328
	v_cndmask_b32_e64 v34, v34, v39, s43                        ; d5010022 00ae4f22
	v_sub_nc_u32_e32 v51, v50, v51                              ; 4c666732
	v_lshrrev_b32_e32 v50, 7, v50                               ; 32646487
	v_mul_lo_u32 v33, v33, s4                                   ; d72c0021 00000921
	v_lshlrev_b32_e32 v44, 2, v41                               ; 30585282
	v_mul_lo_u32 v34, v34, s0                                   ; d72c0022 00000122
	v_lshlrev_b32_e32 v53, 2, v51                               ; 306a6682
	v_add_nc_u32_e32 v46, 2, v44                                ; 4a5c5882
	v_cmp_gt_u32_e64 s46, s19, v44                              ; d44c002e 00025813
	v_cmp_eq_i32_e64 s45, 0, v42                                ; d442002d 00025480
	v_add_nc_u32_e32 v45, 1, v44                                ; 4a5a5881
	v_add_nc_u32_e32 v44, 3, v44                                ; 4a585883
	v_subrev_nc_u32_e32 v33, s6, v33                            ; 4e424206
	v_add_nc_u32_e32 v55, 2, v53                                ; 4a6e6a82
	v_add_nc_u32_e32 v54, 1, v53                                ; 4a6c6a81
	v_cmp_gt_u32_e64 s52, s19, v53                              ; d44c0034 00026a13
	v_add_nc_u32_e32 v53, 3, v53                                ; 4a6a6a83
	v_cmp_gt_u32_e64 s48, s19, v46                              ; d44c0030 00025c13
	v_subrev_nc_u32_e32 v34, s5, v34                            ; 4e444405
	v_cmp_gt_u32_e64 s47, s19, v45                              ; d44c002f 00025a13
	v_cmp_gt_u32_e64 s49, s19, v44                              ; d44c0031 00025813
	v_cmp_gt_u32_e32 vcc_lo, s8, v33                            ; 7c984208
	v_cmp_eq_i32_e64 s51, 0, v50                                ; d4420033 00026480
	v_add_nc_u32_e32 v43, v34, v42                              ; 4a565522
	v_add_nc_u32_e32 v52, v34, v50                              ; 4a686522
	v_cmp_gt_u32_e64 s53, s19, v54                              ; d44c0035 00026c13
	v_cmp_gt_u32_e64 s54, s19, v55                              ; d44c0036 00026e13
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c4
	v_cmp_gt_u32_e64 s44, s9, v43                               ; d44c002c 00025609
	v_cmp_gt_u32_e64 s50, s9, v52                               ; d44c0032 00026809
	v_cmp_gt_u32_e64 s19, s19, v53                              ; d44c0013 00026a13
	s_and_b32 s44, s44, vcc_lo                                  ; 8b2c6a2c
	s_and_b32 s44, s44, s45                                     ; 8b2c2d2c
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_and_b32 s46, s44, s46                                     ; 8b2e2e2c
	v_cndmask_b32_e64 v49, 0, v41, s44                          ; d5010031 00b25280
	v_cndmask_b32_e64 v48, 0, v43, s44                          ; d5010030 00b25680
	s_and_b32 s47, s44, s47                                     ; 8b2f2f2c
	s_and_b32 s48, s44, s48                                     ; 8b30302c
	s_and_b32 s49, s44, s49                                     ; 8b31312c
	s_and_b32 s50, s50, vcc_lo                                  ; 8b326a32
	v_cndmask_b32_e64 v47, 0, v33, s44                          ; d501002f 00b24280
	s_and_b32 s50, s50, s51                                     ; 8b323332
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v58, 0, v51, s50                          ; d501003a 00ca6680
	v_cndmask_b32_e64 v57, 0, v52, s50                          ; d5010039 00ca6880
	v_cndmask_b32_e64 v56, 0, v33, s50                          ; d5010038 00ca4280
	s_clause 0x1                                                ; bf850001
	image_load v[12:13], v[47:49], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080c2f
	image_load v[14:15], v[56:58], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080e38
	s_movk_i32 s55, 0xff                                        ; b03700ff
	s_and_b32 s52, s50, s52                                     ; 8b343432
	s_and_b32 s53, s50, s53                                     ; 8b353532
	s_and_b32 s54, s50, s54                                     ; 8b363632
	s_and_b32 s19, s50, s19                                     ; 8b131332
	v_add_nc_u32_e32 v74, 0x80, v0                              ; 4a9400ff 00000080
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_min_u32_e32 v30, s55, v30                                 ; 263c3c37
	v_min_u32_e32 v59, s55, v0                                  ; 26760037
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	v_min_u32_e32 v74, s55, v74                                 ; 26949437
	v_and_b32_e32 v68, 3, v30                                   ; 36883c83
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_lshrrev_b32_e32 v67, 5, v30                               ; 32863c85
	v_bfe_u32 v30, v30, 2, 3                                    ; d610001e 020d051e
	v_and_b32_e32 v61, 3, v59                                   ; 367a7683
	v_lshrrev_b32_e32 v60, 5, v59                               ; 32787685
	v_bfe_u32 v59, v59, 2, 3                                    ; d610003b 020d053b
	v_and_b32_e32 v76, 3, v74                                   ; 36989483
	s_add_u32 s56, s18, -1                                      ; 8038c112
	v_lshrrev_b32_e32 v75, 5, v74                               ; 32969485
	v_bfe_u32 v74, v74, 2, 3                                    ; d610004a 020d054a
	v_lshl_add_u32 v69, v30, 1, s10                             ; d6460045 0029031e
	v_lshl_add_u32 v60, v60, 2, v61                             ; d646003c 04f5053c
	v_lshl_add_u32 v62, v59, 1, s10                             ; d646003e 0029033b
	v_lshl_add_u32 v67, v67, 2, v68                             ; d6460043 05110543
	v_lshl_add_u32 v77, v74, 1, s10                             ; d646004d 0029034a
	v_min_u32_e32 v71, s56, v69                                 ; 268e8a38
	v_add_nc_u32_e32 v82, 0xc0, v0                              ; 4aa400ff 000000c0
	v_add_nc_u32_e32 v69, 1, v69                                ; 4a8a8a81
	v_and_b32_e32 v65, 3, v60                                   ; 36827883
	v_lshrrev_b32_e32 v63, 2, v60                               ; 327e7882
	v_min_u32_e32 v64, s56, v62                                 ; 26807c38
	v_add_nc_u32_e32 v62, 1, v62                                ; 4a7c7c81
	v_and_b32_e32 v72, 3, v67                                   ; 36908683
	v_lshrrev_b32_e32 v70, 2, v67                               ; 328c8682
	v_min_u32_e32 v79, s56, v77                                 ; 269e9a38
	v_add_nc_u32_e32 v77, 1, v77                                ; 4a9a9a81
	v_min_u32_e32 v82, s55, v82                                 ; 26a4a437
	v_min_u32_e32 v69, s56, v69                                 ; 268a8a38
	v_mul_lo_u32 v63, v63, s18                                  ; d72c003f 0000253f
	v_min_u32_e32 v62, s56, v62                                 ; 267c7c38
	v_mul_lo_u32 v70, v70, s18                                  ; d72c0046 00002546
	v_and_b32_e32 v84, 3, v82                                   ; 36a8a483
	v_lshrrev_b32_e32 v83, 5, v82                               ; 32a6a485
	v_bfe_u32 v82, v82, 2, 3                                    ; d6100052 020d0552
	v_lshl_add_u32 v75, v75, 2, v76                             ; d646004b 0531054b
	v_add_lshl_u32 v66, v63, v64, 2                             ; d6470042 020a813f
	v_add_lshl_u32 v63, v63, v62, 2                             ; d647003f 020a7d3f
	v_lshl_add_u32 v83, v83, 2, v84                             ; d6460053 05510553
	v_lshl_add_u32 v85, v82, 1, s10                             ; d6460055 00290352
	v_min_u32_e32 v77, s56, v77                                 ; 269a9a38
	v_add_lshl_u32 v73, v70, v71, 2                             ; d6470049 020a8f46
	v_add_lshl_u32 v70, v70, v69, 2                             ; d6470046 020a8b46
	v_and_b32_e32 v80, 3, v75                                   ; 36a09683
	v_lshrrev_b32_e32 v78, 2, v75                               ; 329c9682
	v_add_lshl_u32 v66, v66, v65, 3                             ; d6470042 020e8342
	v_add_lshl_u32 v63, v63, v65, 3                             ; d647003f 020e833f
	v_lshrrev_b32_e32 v86, 2, v83                               ; 32aca682
	v_and_b32_e32 v88, 3, v83                                   ; 36b0a683
	v_min_u32_e32 v87, s56, v85                                 ; 26aeaa38
	v_add_nc_u32_e32 v85, 1, v85                                ; 4aaaaa81
	v_add_lshl_u32 v73, v73, v72, 3                             ; d6470049 020e9149
	v_add_lshl_u32 v70, v70, v72, 3                             ; d6470046 020e9146
	v_mul_lo_u32 v78, v78, s18                                  ; d72c004e 0000254e
	v_mul_lo_u32 v86, v86, s18                                  ; d72c0056 00002556
	v_min_u32_e32 v85, s56, v85                                 ; 26aaaa38
	v_add_lshl_u32 v81, v78, v79, 2                             ; d6470051 020a9f4e
	v_add_lshl_u32 v78, v78, v77, 2                             ; d647004e 020a9b4e
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870244
	v_add_lshl_u32 v89, v86, v87, 2                             ; d6470059 020aaf56
	v_add_lshl_u32 v86, v86, v85, 2                             ; d6470056 020aab56
	v_add_lshl_u32 v81, v81, v80, 3                             ; d6470051 020ea151
	v_add_lshl_u32 v78, v78, v80, 3                             ; d647004e 020ea14e
	v_add_lshl_u32 v89, v89, v88, 3                             ; d6470059 020eb159
	v_add_lshl_u32 v86, v86, v88, 3                             ; d6470056 020eb156
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[16:17], v66, s[24:27], 0 offen            ; e0540000 80461042
	buffer_load_b64 v[18:19], v63, s[24:27], 0 offen            ; e0540000 8046123f
	buffer_load_b64 v[20:21], v73, s[24:27], 0 offen            ; e0540000 80461449
	buffer_load_b64 v[22:23], v70, s[24:27], 0 offen            ; e0540000 80461646
	buffer_load_b64 v[24:25], v81, s[24:27], 0 offen            ; e0540000 80461851
	buffer_load_b64 v[26:27], v78, s[24:27], 0 offen            ; e0540000 80461a4e
	buffer_load_b64 v[36:37], v89, s[24:27], 0 offen            ; e0540000 80462459
	buffer_load_b64 v[38:39], v86, s[24:27], 0 offen            ; e0540000 80462656
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v32, 5, v32, v31                              ; d60b0020 047e4085
	v_mad_u32_u24 v59, 9, v60, v59                              ; d60b003b 04ee7889
	v_mad_u32_u24 v30, 9, v67, v30                              ; d60b001e 047a8689
	v_mad_u32_u24 v74, 9, v75, v74                              ; d60b004a 052a9689
	v_mad_u32_u24 v82, 9, v83, v82                              ; d60b0052 054aa689
	v_mbcnt_lo_u32_b32 v112, -1, 0                              ; d71f0070 000100c1
	v_lshlrev_b32_e32 v106, 4, v2                               ; 30d40484
	v_lshlrev_b32_e32 v107, 4, v32                              ; 30d64084
	v_lshlrev_b32_e32 v108, 4, v59                              ; 30d87684
	v_lshlrev_b32_e32 v109, 4, v30                              ; 30da3c84
	v_lshlrev_b32_e32 v110, 4, v74                              ; 30dc9484
	v_lshlrev_b32_e32 v111, 4, v82                              ; 30dea484
	v_dual_mov_b32 v90, 0xffff :: v_dual_and_b32 v113, 15, v112 ; ca2400ff 5a70e08f 0000ffff
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_cndmask_b32_e64 v91, 0, v90, s21                          ; d501005b 0056b480
	v_cndmask_b32_e64 v95, 0, v90, s40                          ; d501005f 00a2b480
	v_cndmask_b32_e64 v92, 0, v90, s20                          ; d501005c 0052b480
	v_cndmask_b32_e64 v100, 0, v90, s46                         ; d5010064 00bab480
	v_cndmask_b32_e64 v93, 0, v90, s23                          ; d501005d 005eb480
	v_cndmask_b32_e64 v97, 0, v90, s42                          ; d5010061 00aab480
	v_cndmask_b32_e64 v94, 0, v90, s22                          ; d501005e 005ab480
	v_cndmask_b32_e64 v98, 0, v90, s41                          ; d5010062 00a6b480
	v_cndmask_b32_e64 v96, 0, v90, s31                          ; d5010060 007eb480
	v_cndmask_b32_e64 v99, 0, v90, s47                          ; d5010063 00beb480
	v_cndmask_b32_e64 v101, 0, v90, s49                         ; d5010065 00c6b480
	v_cndmask_b32_e64 v102, 0, v90, s48                         ; d5010066 00c2b480
	v_cndmask_b32_e64 v103, 0, v90, s53                         ; d5010067 00d6b480
	v_cndmask_b32_e64 v104, 0, v90, s52                         ; d5010068 00d2b480
	v_cndmask_b32_e64 v105, 0, v90, s19                         ; d5010069 004eb480
	v_lshl_or_b32 v91, v91, 16, v92                             ; d656005b 0571215b
	v_cndmask_b32_e64 v90, 0, v90, s54                          ; d501005a 00dab480
	v_lshlrev_b32_e32 v115, 1, v113                             ; 30e6e281
	v_lshl_or_b32 v93, v93, 16, v94                             ; d656005d 0579215d
	v_lshl_or_b32 v97, v97, 16, v98                             ; d6560061 05892161
	s_bfe_u32 s57, s13, 0x50014                                 ; 9339ff0d 00050014
	v_lshl_or_b32 v95, v95, 16, v96                             ; d656005f 0581215f
	v_lshl_or_b32 v99, v99, 16, v100                            ; d6560063 05912163
	v_lshl_or_b32 v101, v101, 16, v102                          ; d6560065 05992165
	v_mul_u32_u24_e32 v114, 0x50, v113                          ; 16e4e2ff 00000050
	v_lshl_or_b32 v103, v103, 16, v104                          ; d6560067 05a12167
	v_lshl_or_b32 v105, v105, 16, v90                           ; d6560069 05692169
	s_and_b32 s57, s57, 1                                       ; 8b398139
	s_bfe_u32 s13, s13, 0x40015                                 ; 930dff0d 00040015
	s_lshl_b32 s57, s57, 5                                      ; 84398539
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s58, s57, 3                                      ; 853a8339
	s_add_u32 s59, s57, 16                                      ; 803b9039
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v44, v6, v91                                  ; 3658b706
	v_and_b32_e32 v45, v7, v93                                  ; 365abb07
	s_lshr_b32 s60, s59, 3                                      ; 853c833b
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v46, v8, v95                                  ; 365cbf08
	v_and_b32_e32 v47, v9, v97                                  ; 365ec309
	ds_store_b128 v106, v[44:47]                                ; db7c0000 00002c6a
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v45, v13, v101                                ; 365acb0d
	v_and_b32_e32 v44, v12, v99                                 ; 3658c70c
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v47, v15, v105                                ; 365ed30f
	v_and_b32_e32 v46, v14, v103                                ; 365ccf0e
	ds_store_b128 v107, v[44:47]                                ; db7c0000 00002c6b
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v108, v[16:19] offset:5120                    ; db7c1400 0000106c
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v109, v[20:23] offset:5120                    ; db7c1400 0000146d
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v110, v[24:27] offset:5120                    ; db7c1400 0000186e
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v111, v[36:39] offset:5120                    ; db7c1400 0000246f
	v_dual_mov_b32 v17, 0 :: v_dual_mov_b32 v16, 0              ; ca100080 11100080
	v_dual_mov_b32 v19, 0 :: v_dual_mov_b32 v18, 0              ; ca100080 13120080
	v_dual_mov_b32 v21, 0 :: v_dual_mov_b32 v20, 0              ; ca100080 15140080
	v_dual_mov_b32 v23, 0 :: v_dual_mov_b32 v22, 0              ; ca100080 17160080
	v_dual_mov_b32 v49, 0 :: v_dual_mov_b32 v48, 0              ; ca100080 31300080
	v_dual_mov_b32 v51, 0 :: v_dual_mov_b32 v50, 0              ; ca100080 33320080
	v_dual_mov_b32 v53, 0 :: v_dual_mov_b32 v52, 0              ; ca100080 35340080
	s_bfm_b64 s[0:1], 1, 32                                     ; 9580a081
	v_dual_mov_b32 v55, 0 :: v_dual_mov_b32 v54, 0              ; ca100080 37360080
	v_dual_mov_b32 v89, 0 :: v_dual_mov_b32 v88, 0              ; ca100080 59580080
	v_dual_mov_b32 v91, 0 :: v_dual_mov_b32 v90, 0              ; ca100080 5b5a0080
	v_dual_mov_b32 v93, 0 :: v_dual_mov_b32 v92, 0              ; ca100080 5d5c0080
	v_dual_mov_b32 v95, 0 :: v_dual_mov_b32 v94, 0              ; ca100080 5f5e0080
	v_dual_mov_b32 v97, 0 :: v_dual_mov_b32 v96, 0              ; ca100080 61600080
	v_dual_mov_b32 v99, 0 :: v_dual_mov_b32 v98, 0              ; ca100080 63620080
	v_dual_mov_b32 v101, 0 :: v_dual_mov_b32 v100, 0            ; ca100080 65640080
	v_dual_mov_b32 v103, 0 :: v_dual_mov_b32 v102, 0            ; ca100080 67660080
	s_branch BB2                                                ; bfa00007
	s_nop 0                                                     ; bf800000
	(then repeated 2 times)
BB4:
	s_xor_b32 s1, s1, s0                                        ; 8d010001
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_xor_b32 s0, s1, s0                                        ; 8d000001
	s_xor_b32 s1, s1, s0                                        ; 8d010001
BB2:
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c9
	s_lshl_b32 s4, s1, 5                                        ; 84048501
	s_movk_i32 s6, 0xff80                                       ; b006ff80
	s_movk_i32 s14, 0x200                                       ; b00e0200
	s_lshr_b32 s5, s4, 2                                        ; 85058204
	v_add_nc_u32_e32 v1, s5, v11                                ; 4a021605
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_and_b32_e32 v4, s6, v1                                    ; 36080206
	v_lshrrev_b32_e32 v6, 7, v1                                 ; 320c0287
	v_sub_nc_u32_e32 v4, v1, v4                                 ; 4c080901
	v_cmp_eq_i32_e64 s12, 0, v6                                 ; d442000c 00020c80
	v_add_nc_u32_e32 v7, v5, v6                                 ; 4a0e0d05
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870113
	v_lshlrev_b32_e32 v8, 2, v4                                 ; 30100882
	v_cmp_gt_u32_e64 s8, s9, v7                                 ; d44c0008 00020e09
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1) ; bf8704b2
	v_add_nc_u32_e32 v9, 1, v8                                  ; 4a121081
	v_add_nc_u32_e32 v10, 2, v8                                 ; 4a141082
	s_and_b32 s8, s8, s28                                       ; 8b081c08
	s_and_b32 s8, s8, s12                                       ; 8b080c08
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v12, 0, v3, s8                            ; d501000c 00220680
	v_cndmask_b32_e64 v13, 0, v7, s8                            ; d501000d 00220e80
	v_cndmask_b32_e64 v14, 0, v4, s8                            ; d501000e 00220880
	image_load v[6:7], v[12:14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008060c
	v_cmp_gt_u32_e64 s15, s14, v8                               ; d44c000f 0002100e
	v_add_nc_u32_e32 v8, 3, v8                                  ; 4a101083
	v_add_nc_u32_e32 v1, 1, v1                                  ; 4a020281
	v_cmp_gt_u32_e64 s19, s14, v9                               ; d44c0013 0002120e
	v_cmp_gt_u32_e64 s20, s14, v10                              ; d44c0014 0002140e
	s_and_b32 s15, s8, s15                                      ; 8b0f0f08
	v_cmp_gt_u32_e64 s21, s14, v8                               ; d44c0015 0002100e
	v_and_b32_e32 v15, s6, v1                                   ; 361e0206
	s_and_b32 s19, s8, s19                                      ; 8b131308
	s_and_b32 s20, s8, s20                                      ; 8b141408
	s_and_b32 s21, s8, s21                                      ; 8b151508
	v_sub_nc_u32_e32 v15, v1, v15                               ; 4c1e1f01
	v_lshrrev_b32_e32 v1, 7, v1                                 ; 32020287
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v25, 2, v15                               ; 30321e82
	v_add_nc_u32_e32 v24, v5, v1                                ; 4a300305
	v_cmp_eq_i32_e64 s23, 0, v1                                 ; d4420017 00020280
	v_add_nc_u32_e32 v26, 1, v25                                ; 4a343281
	v_add_nc_u32_e32 v27, 2, v25                                ; 4a363282
	v_cmp_gt_u32_e64 s29, s14, v25                              ; d44c001d 0002320e
	v_cmp_gt_u32_e64 s22, s9, v24                               ; d44c0016 00023009
	s_and_b32 s22, s22, s28                                     ; 8b161c16
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s22, s22, s23                                     ; 8b161716
	v_cndmask_b32_e64 v35, 0, v3, s22                           ; d5010023 005a0680
	v_cndmask_b32_e64 v37, 0, v15, s22                          ; d5010025 005a1e80
	v_cndmask_b32_e64 v36, 0, v24, s22                          ; d5010024 005a3080
	image_load v[8:9], v[35:37], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080823
	v_add_nc_u32_e32 v25, 3, v25                                ; 4a323283
	v_add_nc_u32_e32 v38, s5, v40                               ; 4a4c5005
	v_cmp_gt_u32_e64 s30, s14, v26                              ; d44c001e 0002340e
	v_cmp_gt_u32_e64 s31, s14, v27                              ; d44c001f 0002360e
	s_and_b32 s29, s22, s29                                     ; 8b1d1d16
	v_cmp_gt_u32_e64 s40, s14, v25                              ; d44c0028 0002320e
	v_and_b32_e32 v39, s6, v38                                  ; 364e4c06
	v_lshrrev_b32_e32 v41, 7, v38                               ; 32524c87
	s_and_b32 s30, s22, s30                                     ; 8b1e1e16
	s_and_b32 s31, s22, s31                                     ; 8b1f1f16
	s_and_b32 s40, s22, s40                                     ; 8b282816
	v_sub_nc_u32_e32 v39, v38, v39                              ; 4c4e4f26
	v_add_nc_u32_e32 v38, 1, v38                                ; 4a4c4c81
	v_add_nc_u32_e32 v42, v34, v41                              ; 4a545322
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870243
	v_lshlrev_b32_e32 v43, 2, v39                               ; 30564e82
	v_cmp_eq_i32_e64 s42, 0, v41                                ; d442002a 00025280
	v_and_b32_e32 v61, s6, v38                                  ; 367a4c06
	v_cmp_gt_u32_e64 s41, s9, v42                               ; d44c0029 00025409
	v_cmp_gt_u32_e64 s43, s14, v43                              ; d44c002b 0002560e
	v_add_nc_u32_e32 v44, 1, v43                                ; 4a585681
	v_add_nc_u32_e32 v45, 2, v43                                ; 4a5a5682
	v_add_nc_u32_e32 v43, 3, v43                                ; 4a565683
	v_sub_nc_u32_e32 v61, v38, v61                              ; 4c7a7b26
	v_lshrrev_b32_e32 v38, 7, v38                               ; 324c4c87
	s_and_b32 s41, s41, vcc_lo                                  ; 8b296a29
	v_cmp_gt_u32_e64 s44, s14, v44                              ; d44c002c 0002580e
	v_cmp_gt_u32_e64 s45, s14, v45                              ; d44c002d 00025a0e
	v_cmp_gt_u32_e64 s46, s14, v43                              ; d44c002e 0002560e
	s_and_b32 s41, s41, s42                                     ; 8b292a29
	v_lshlrev_b32_e32 v65, 2, v61                               ; 30827a82
	v_add_nc_u32_e32 v63, v34, v38                              ; 4a7e4d22
	v_cmp_eq_i32_e64 s48, 0, v38                                ; d4420030 00024c80
	v_cndmask_b32_e64 v56, 0, v33, s41                          ; d5010038 00a64280
	v_cndmask_b32_e64 v57, 0, v42, s41                          ; d5010039 00a65480
	v_cndmask_b32_e64 v58, 0, v39, s41                          ; d501003a 00a64e80
	s_and_b32 s43, s41, s43                                     ; 8b2b2b29
	s_and_b32 s44, s41, s44                                     ; 8b2c2c29
	s_and_b32 s45, s41, s45                                     ; 8b2d2d29
	s_and_b32 s46, s41, s46                                     ; 8b2e2e29
	v_add_nc_u32_e32 v68, 2, v65                                ; 4a888282
	v_cmp_gt_u32_e64 s49, s14, v65                              ; d44c0031 0002820e
	v_add_nc_u32_e32 v66, 1, v65                                ; 4a848281
	v_add_nc_u32_e32 v65, 3, v65                                ; 4a828283
	v_cmp_gt_u32_e64 s47, s9, v63                               ; d44c002f 00027e09
	s_and_b32 s47, s47, vcc_lo                                  ; 8b2f6a2f
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s47, s47, s48                                     ; 8b2f302f
	v_cndmask_b32_e64 v105, 0, v63, s47                         ; d5010069 00be7e80
	v_cndmask_b32_e64 v106, 0, v61, s47                         ; d501006a 00be7a80
	v_cndmask_b32_e64 v104, 0, v33, s47                         ; d5010068 00be4280
	s_clause 0x1                                                ; bf850001
	image_load v[12:13], v[56:58], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080c38
	image_load v[14:15], v[104:106], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080e68
	v_add_nc_u32_e32 v107, s4, v60                              ; 4ad67804
	v_add_nc_u32_e32 v110, s4, v67                              ; 4adc8604
	v_cmp_gt_u32_e64 s51, s14, v68                              ; d44c0033 0002880e
	v_cmp_gt_u32_e64 s50, s14, v66                              ; d44c0032 0002840e
	v_cmp_gt_u32_e64 s14, s14, v65                              ; d44c000e 0002820e
	s_and_b32 s49, s47, s49                                     ; 8b31312f
	v_add_nc_u32_e32 v117, s4, v75                              ; 4aea9604
	v_add_nc_u32_e32 v120, s4, v83                              ; 4af0a604
	v_lshrrev_b32_e32 v108, 2, v107                             ; 32d8d682
	v_and_b32_e32 v107, 3, v107                                 ; 36d6d683
	v_lshrrev_b32_e32 v111, 2, v110                             ; 32dedc82
	v_and_b32_e32 v110, 3, v110                                 ; 36dcdc83
	s_and_b32 s50, s47, s50                                     ; 8b32322f
	s_and_b32 s51, s47, s51                                     ; 8b33332f
	s_and_b32 s14, s47, s14                                     ; 8b0e0e2f
	v_lshrrev_b32_e32 v118, 2, v117                             ; 32ecea82
	v_and_b32_e32 v117, 3, v117                                 ; 36eaea83
	v_lshrrev_b32_e32 v121, 2, v120                             ; 32f2f082
	v_and_b32_e32 v120, 3, v120                                 ; 36f0f083
	v_mul_lo_u32 v108, v108, s18                                ; d72c006c 0000256c
	v_mul_lo_u32 v111, v111, s18                                ; d72c006f 0000256f
	v_mul_lo_u32 v118, v118, s18                                ; d72c0076 00002576
	v_mul_lo_u32 v121, v121, s18                                ; d72c0079 00002579
	v_add_lshl_u32 v109, v108, v64, 2                           ; d647006d 020a816c
	v_add_lshl_u32 v108, v108, v62, 2                           ; d647006c 020a7d6c
	v_add_lshl_u32 v116, v111, v71, 2                           ; d6470074 020a8f6f
	v_add_lshl_u32 v111, v111, v69, 2                           ; d647006f 020a8b6f
	v_add_lshl_u32 v119, v118, v79, 2                           ; d6470077 020a9f76
	v_add_lshl_u32 v118, v118, v77, 2                           ; d6470076 020a9b76
	v_add_lshl_u32 v109, v109, v107, 3                          ; d647006d 020ed76d
	v_add_lshl_u32 v108, v108, v107, 3                          ; d647006c 020ed76c
	v_add_lshl_u32 v116, v116, v110, 3                          ; d6470074 020edd74
	v_add_lshl_u32 v122, v121, v87, 2                           ; d647007a 020aaf79
	v_add_lshl_u32 v121, v121, v85, 2                           ; d6470079 020aab79
	v_add_lshl_u32 v111, v111, v110, 3                          ; d647006f 020edd6f
	v_add_lshl_u32 v119, v119, v117, 3                          ; d6470077 020eeb77
	v_add_lshl_u32 v118, v118, v117, 3                          ; d6470076 020eeb76
	v_add_lshl_u32 v122, v122, v120, 3                          ; d647007a 020ef17a
	v_add_lshl_u32 v121, v121, v120, 3                          ; d6470079 020ef179
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[24:25], v109, s[24:27], 0 offen           ; e0540000 8046186d
	buffer_load_b64 v[26:27], v108, s[24:27], 0 offen           ; e0540000 80461a6c
	buffer_load_b64 v[36:37], v116, s[24:27], 0 offen           ; e0540000 80462474
	buffer_load_b64 v[38:39], v111, s[24:27], 0 offen           ; e0540000 8046266f
	buffer_load_b64 v[44:45], v119, s[24:27], 0 offen           ; e0540000 80462c77
	buffer_load_b64 v[46:47], v118, s[24:27], 0 offen           ; e0540000 80462e76
	buffer_load_b64 v[104:105], v122, s[24:27], 0 offen         ; e0540000 8046687a
	buffer_load_b64 v[106:107], v121, s[24:27], 0 offen         ; e0540000 80466a79
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_mov_b32_e32 v123, 0xffff                                  ; 7ef602ff 0000ffff
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_cndmask_b32_e64 v128, 0, v123, s30                        ; d5010080 007af680
	v_cndmask_b32_e64 v132, 0, v123, s44                        ; d5010084 00b2f680
	v_cndmask_b32_e64 v131, 0, v123, s31                        ; d5010083 007ef680
	v_cndmask_b32_e64 v129, 0, v123, s29                        ; d5010081 0076f680
	v_cndmask_b32_e64 v134, 0, v123, s46                        ; d5010086 00baf680
	v_cndmask_b32_e64 v126, 0, v123, s21                        ; d501007e 0056f680
	v_cndmask_b32_e64 v130, 0, v123, s40                        ; d5010082 00a2f680
	v_cndmask_b32_e64 v133, 0, v123, s43                        ; d5010085 00aef680
	v_cndmask_b32_e64 v125, 0, v123, s15                        ; d501007d 003ef680
	v_cndmask_b32_e64 v127, 0, v123, s20                        ; d501007f 0052f680
	v_cndmask_b32_e64 v124, 0, v123, s19                        ; d501007c 004ef680
	v_cndmask_b32_e64 v135, 0, v123, s45                        ; d5010087 00b6f680
	v_cndmask_b32_e64 v136, 0, v123, s50                        ; d5010088 00caf680
	v_cndmask_b32_e64 v137, 0, v123, s49                        ; d5010089 00c6f680
	v_cndmask_b32_e64 v138, 0, v123, s14                        ; d501008a 003af680
	v_cndmask_b32_e64 v123, 0, v123, s51                        ; d501007b 00cef680
	v_lshl_or_b32 v128, v128, 16, v129                          ; d6560080 06052180
	s_and_b32 s0, s0, 1                                         ; 8b008100
	v_lshl_or_b32 v130, v130, 16, v131                          ; d6560082 060d2182
	v_lshl_or_b32 v132, v132, 16, v133                          ; d6560084 06152184
	s_add_u32 s52, s0, s13                                      ; 80340d00
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_mad_u32_u24 v139, s52, 0xa00, v114                        ; d60b008b 05c9fe34 00000a00
	ds_load_b64 v[144:145], v139                                ; d9d80000 9000008b
	ds_load_b64 v[146:147], v139 offset:8                       ; d9d80008 9200008b
	ds_load_b64 v[148:149], v139 offset:16                      ; d9d80010 9400008b
	ds_load_b64 v[150:151], v139 offset:24                      ; d9d80018 9600008b
	ds_load_b64 v[152:153], v139 offset:1280                    ; d9d80500 9800008b
	ds_load_b64 v[154:155], v139 offset:1288                    ; d9d80508 9a00008b
	ds_load_b64 v[156:157], v139 offset:1296                    ; d9d80510 9c00008b
	ds_load_b64 v[158:159], v139 offset:1304                    ; d9d80518 9e00008b
	v_lshl_or_b32 v126, v126, 16, v127                          ; d656007e 05fd217e
	v_lshl_or_b32 v124, v124, 16, v125                          ; d656007c 05f5217c
	v_lshl_or_b32 v134, v134, 16, v135                          ; d6560086 061d2186
	v_lshl_or_b32 v136, v136, 16, v137                          ; d6560088 06252188
	s_mulk_i32 s0, 0x120                                        ; b8000120
	v_lshl_or_b32 v138, v138, 16, v123                          ; d656008a 05ed218a
	s_add_u32 s53, s0, s58                                      ; 80353a00
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_lshl_add_u32 v140, s53, 4, v115                           ; d646008c 05cd0835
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
	v_lshl_add_u32 v141, s0, 4, v115                            ; d646008d 05cd0800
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
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[16:23], v[144:151], v[160:167], v[16:23] ; cc404010 1c434190
	v_wmma_f32_16x16x16_f16 v[48:55], v[152:159], v[160:167], v[48:55] ; cc404030 1cc34198
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[88:95], v[144:151], v[168:175], v[88:95] ; cc404058 1d635190
	v_wmma_f32_16x16x16_f16 v[96:103], v[152:159], v[168:175], v[96:103] ; cc404060 1d835198
	s_and_b32 s54, s1, 1                                        ; 8b368101
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v108, v6, v124                                ; 36d8f906
	v_and_b32_e32 v109, v7, v126                                ; 36dafd07
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v111, v9, v130                                ; 36df0509
	v_and_b32_e32 v110, v8, v128                                ; 36dd0108
	s_mul_i32 s55, s54, 0xa0                                    ; 9637ff36 000000a0
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_add_lshl_u32 v142, s55, v2, 4                             ; d647008e 02120437
	ds_store_b128 v142, v[108:111]                              ; db7c0000 00006c8e
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v108, v12, v132                               ; 36d9090c
	v_and_b32_e32 v109, v13, v134                               ; 36db0d0d
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v111, v15, v138                               ; 36df150f
	v_and_b32_e32 v110, v14, v136                               ; 36dd110e
	s_add_u32 s0, s1, 1                                         ; 80008101
	s_mul_i32 s56, s54, 0x120                                   ; 9638ff36 00000120
	v_add_lshl_u32 v143, s55, v32, 4                            ; d647008f 02124037
	s_waitcnt lgkmcnt(17)                                       ; bf89fd17
	v_wmma_f32_16x16x16_f16 v[16:23], v[176:183], v[192:199], v[16:23] ; cc404010 1c4381b0
	v_wmma_f32_16x16x16_f16 v[48:55], v[184:191], v[192:199], v[48:55] ; cc404030 1cc381b8
	s_cmp_ge_u32 s0, 16                                         ; bf099000
	v_add_lshl_u32 v144, s56, v59, 4                            ; d6470090 02127638
	v_add_lshl_u32 v147, s56, v82, 4                            ; d6470093 0212a438
	v_add_lshl_u32 v145, s56, v30, 4                            ; d6470091 02123c38
	v_add_lshl_u32 v146, s56, v74, 4                            ; d6470092 02129438
	ds_store_b128 v143, v[108:111]                              ; db7c0000 00006c8f
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v144, v[24:27] offset:5120                    ; db7c1400 00001890
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v145, v[36:39] offset:5120                    ; db7c1400 00002491
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v146, v[44:47] offset:5120                    ; db7c1400 00002c92
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v147, v[104:107] offset:5120                  ; db7c1400 00006893
	s_waitcnt lgkmcnt(6)                                        ; bf89fc67
	v_wmma_f32_16x16x16_f16 v[88:95], v[176:183], v[200:207], v[88:95] ; cc404058 1d6391b0
	v_wmma_f32_16x16x16_f16 v[96:103], v[184:191], v[200:207], v[96:103] ; cc404060 1d8391b8
	s_cbranch_scc0 BB4                                          ; bfa1fdf4
BB5:
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_add_u32 s54, s54, s13                                     ; 80360d36
	s_add_u32 s58, s56, s58                                     ; 803a3a38
	v_mad_u32_u24 v114, s54, 0xa00, v114                        ; d60b0072 05c9fe36 00000a00
	v_lshl_add_u32 v1, s58, 4, v115                             ; d6460001 05cd083a
	ds_load_b64 v[8:9], v114                                    ; d9d80000 08000072
	ds_load_b64 v[10:11], v114 offset:8                         ; d9d80008 0a000072
	ds_load_b64 v[12:13], v114 offset:16                        ; d9d80010 0c000072
	ds_load_b64 v[14:15], v114 offset:24                        ; d9d80018 0e000072
	ds_load_b64 v[24:25], v114 offset:1280                      ; d9d80500 18000072
	ds_load_b64 v[26:27], v114 offset:1288                      ; d9d80508 1a000072
	ds_load_b64 v[28:29], v114 offset:1296                      ; d9d80510 1c000072
	ds_load_b64 v[30:31], v114 offset:1304                      ; d9d80518 1e000072
	ds_load_u16_d16 v32, v1 offset:5120                         ; da981400 20000001
	ds_load_u16_d16_hi v32, v1 offset:5264                      ; da9c1490 20000001
	ds_load_u16_d16 v33, v1 offset:5408                         ; da981520 21000001
	ds_load_u16_d16_hi v33, v1 offset:5552                      ; da9c15b0 21000001
	ds_load_u16_d16 v34, v1 offset:5696                         ; da981640 22000001
	ds_load_u16_d16_hi v34, v1 offset:5840                      ; da9c16d0 22000001
	ds_load_u16_d16 v35, v1 offset:5984                         ; da981760 23000001
	ds_load_u16_d16_hi v35, v1 offset:6128                      ; da9c17f0 23000001
	ds_load_u16_d16 v36, v1 offset:6272                         ; da981880 24000001
	ds_load_u16_d16_hi v36, v1 offset:6416                      ; da9c1910 24000001
	ds_load_u16_d16 v37, v1 offset:6560                         ; da9819a0 25000001
	ds_load_u16_d16_hi v37, v1 offset:6704                      ; da9c1a30 25000001
	ds_load_u16_d16 v38, v1 offset:6848                         ; da981ac0 26000001
	ds_load_u16_d16_hi v38, v1 offset:6992                      ; da9c1b50 26000001
	ds_load_u16_d16 v39, v1 offset:7136                         ; da981be0 27000001
	ds_load_u16_d16_hi v39, v1 offset:7280                      ; da9c1c70 27000001
	s_add_u32 s56, s56, s60                                     ; 80383c38
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_lshl_add_u32 v115, s56, 4, v115                           ; d6460073 05cd0838
	ds_load_u16_d16 v40, v115 offset:5120                       ; da981400 28000073
	ds_load_u16_d16_hi v40, v115 offset:5264                    ; da9c1490 28000073
	ds_load_u16_d16 v41, v115 offset:5408                       ; da981520 29000073
	ds_load_u16_d16_hi v41, v115 offset:5552                    ; da9c15b0 29000073
	ds_load_u16_d16 v42, v115 offset:5696                       ; da981640 2a000073
	ds_load_u16_d16_hi v42, v115 offset:5840                    ; da9c16d0 2a000073
	ds_load_u16_d16 v43, v115 offset:5984                       ; da981760 2b000073
	ds_load_u16_d16_hi v43, v115 offset:6128                    ; da9c17f0 2b000073
	ds_load_u16_d16 v44, v115 offset:6272                       ; da981880 2c000073
	ds_load_u16_d16_hi v44, v115 offset:6416                    ; da9c1910 2c000073
	ds_load_u16_d16 v45, v115 offset:6560                       ; da9819a0 2d000073
	ds_load_u16_d16_hi v45, v115 offset:6704                    ; da9c1a30 2d000073
	ds_load_u16_d16 v46, v115 offset:6848                       ; da981ac0 2e000073
	ds_load_u16_d16_hi v46, v115 offset:6992                    ; da9c1b50 2e000073
	ds_load_u16_d16 v47, v115 offset:7136                       ; da981be0 2f000073
	ds_load_u16_d16_hi v47, v115 offset:7280                    ; da9c1c70 2f000073
	ds_load_b64 v[56:57], v114 offset:32                        ; d9d80020 38000072
	ds_load_b64 v[58:59], v114 offset:40                        ; d9d80028 3a000072
	ds_load_b64 v[60:61], v114 offset:48                        ; d9d80030 3c000072
	ds_load_b64 v[62:63], v114 offset:56                        ; d9d80038 3e000072
	ds_load_b64 v[64:65], v114 offset:1312                      ; d9d80520 40000072
	ds_load_b64 v[66:67], v114 offset:1320                      ; d9d80528 42000072
	ds_load_b64 v[68:69], v114 offset:1328                      ; d9d80530 44000072
	ds_load_b64 v[70:71], v114 offset:1336                      ; d9d80538 46000072
	ds_load_u16_d16 v72, v1 offset:7424                         ; da981d00 48000001
	ds_load_u16_d16_hi v72, v1 offset:7568                      ; da9c1d90 48000001
	ds_load_u16_d16 v73, v1 offset:7712                         ; da981e20 49000001
	ds_load_u16_d16_hi v73, v1 offset:7856                      ; da9c1eb0 49000001
	ds_load_u16_d16 v74, v1 offset:8000                         ; da981f40 4a000001
	ds_load_u16_d16_hi v74, v1 offset:8144                      ; da9c1fd0 4a000001
	ds_load_u16_d16 v75, v1 offset:8288                         ; da982060 4b000001
	ds_load_u16_d16_hi v75, v1 offset:8432                      ; da9c20f0 4b000001
	ds_load_u16_d16 v76, v1 offset:8576                         ; da982180 4c000001
	ds_load_u16_d16_hi v76, v1 offset:8720                      ; da9c2210 4c000001
	ds_load_u16_d16 v77, v1 offset:8864                         ; da9822a0 4d000001
	ds_load_u16_d16_hi v77, v1 offset:9008                      ; da9c2330 4d000001
	ds_load_u16_d16 v78, v1 offset:9152                         ; da9823c0 4e000001
	ds_load_u16_d16_hi v78, v1 offset:9296                      ; da9c2450 4e000001
	ds_load_u16_d16 v79, v1 offset:9440                         ; da9824e0 4f000001
	ds_load_u16_d16_hi v79, v1 offset:9584                      ; da9c2570 4f000001
	ds_load_u16_d16 v80, v115 offset:7424                       ; da981d00 50000073
	ds_load_u16_d16_hi v80, v115 offset:7568                    ; da9c1d90 50000073
	ds_load_u16_d16 v81, v115 offset:7712                       ; da981e20 51000073
	ds_load_u16_d16_hi v81, v115 offset:7856                    ; da9c1eb0 51000073
	ds_load_u16_d16 v82, v115 offset:8000                       ; da981f40 52000073
	ds_load_u16_d16_hi v82, v115 offset:8144                    ; da9c1fd0 52000073
	ds_load_u16_d16 v83, v115 offset:8288                       ; da982060 53000073
	ds_load_u16_d16_hi v83, v115 offset:8432                    ; da9c20f0 53000073
	ds_load_u16_d16 v84, v115 offset:8576                       ; da982180 54000073
	ds_load_u16_d16_hi v84, v115 offset:8720                    ; da9c2210 54000073
	ds_load_u16_d16 v85, v115 offset:8864                       ; da9822a0 55000073
	ds_load_u16_d16_hi v85, v115 offset:9008                    ; da9c2330 55000073
	ds_load_u16_d16 v86, v115 offset:9152                       ; da9823c0 56000073
	ds_load_u16_d16_hi v86, v115 offset:9296                    ; da9c2450 56000073
	ds_load_u16_d16 v87, v115 offset:9440                       ; da9824e0 57000073
	ds_load_u16_d16_hi v87, v115 offset:9584                    ; da9c2570 57000073
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[16:23], v[8:15], v[32:39], v[16:23] ; cc404010 1c424108
	v_wmma_f32_16x16x16_f16 v[48:55], v[24:31], v[32:39], v[48:55] ; cc404030 1cc24118
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_and_b32_e32 v112, -16, v112                               ; 36e0e0d0
	v_lshlrev_b32_e32 v113, 2, v113                             ; 30e2e282
	s_lshl_b32 s13, s13, 10                                     ; 840d8a0d
	v_wmma_f32_16x16x16_f16 v[88:95], v[8:15], v[40:47], v[88:95] ; cc404058 1d625108
	v_wmma_f32_16x16x16_f16 v[96:103], v[24:31], v[40:47], v[96:103] ; cc404060 1d825118
	s_add_u32 s0, s13, s57                                      ; 8000390d
	v_lshlrev_b32_e32 v3, 4, v112                               ; 3006e084
	v_wmma_f32_16x16x16_f16 v[16:23], v[56:63], v[72:79], v[16:23] ; cc404010 1c429138
	s_lshr_b32 s0, s0, 2                                        ; 85008200
	s_add_u32 s1, s13, s59                                      ; 80013b0d
	v_wmma_f32_16x16x16_f16 v[48:55], v[64:71], v[72:79], v[48:55] ; cc404030 1cc29140
	v_add_lshl_u32 v2, s0, v112, 4                              ; d6470002 0212e000
	v_lshl_add_u32 v4, s0, 4, v3                                ; d6460004 040d0800
	s_lshr_b32 s1, s1, 2                                        ; 85018201
	s_addk_i32 s13, 0x400                                       ; b78d0400
	v_add_lshl_u32 v5, s1, v112, 4                              ; d6470005 0212e001
	v_lshl_add_u32 v6, s1, 4, v3                                ; d6460006 040d0801
	s_add_u32 s57, s13, s57                                     ; 8039390d
	v_add_nc_u32_e32 v2, v2, v113                               ; 4a04e302
	v_add_nc_u32_e32 v4, v4, v113                               ; 4a08e304
	s_lshr_b32 s57, s57, 2                                      ; 85398239
	v_add_nc_u32_e32 v5, v5, v113                               ; 4a0ae305
	v_add_nc_u32_e32 v6, v6, v113                               ; 4a0ce306
	v_add_lshl_u32 v7, s57, v112, 4                             ; d6470007 0212e039
	s_add_u32 s13, s13, s59                                     ; 800d3b0d
	v_wmma_f32_16x16x16_f16 v[88:95], v[56:63], v[80:87], v[88:95] ; cc404058 1d62a138
	v_lshl_add_u32 v8, s57, 4, v3                               ; d6460008 040d0839
	v_wmma_f32_16x16x16_f16 v[96:103], v[64:71], v[80:87], v[96:103] ; cc404060 1d82a140
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	v_add_nc_u32_e32 v7, v7, v113                               ; 4a0ee307
	v_add_nc_u32_e32 v8, v8, v113                               ; 4a10e308
	v_lshl_add_u32 v3, s13, 4, v3                               ; d6460003 040d080d
	v_add_lshl_u32 v112, s13, v112, 4                           ; d6470070 0212e00d
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_nc_u32_e32 v3, v3, v113                               ; 4a06e303
	v_add_nc_u32_e32 v112, v112, v113                           ; 4ae0e370
	ds_store_2addr_stride64_b32 v2, v16, v17 offset1:2          ; d83c0200 00111002
	ds_store_2addr_stride64_b32 v4, v18, v19 offset0:4 offset1:6 ; d83c0604 00131204
	ds_store_2addr_stride64_b32 v4, v20, v21 offset0:8 offset1:10 ; d83c0a08 00151404
	ds_store_2addr_stride64_b32 v4, v22, v23 offset0:12 offset1:14 ; d83c0e0c 00171604
	ds_store_2addr_stride64_b32 v5, v88, v89 offset1:2          ; d83c0200 00595805
	ds_store_2addr_stride64_b32 v6, v90, v91 offset0:4 offset1:6 ; d83c0604 005b5a06
	ds_store_2addr_stride64_b32 v6, v92, v93 offset0:8 offset1:10 ; d83c0a08 005d5c06
	ds_store_2addr_stride64_b32 v6, v94, v95 offset0:12 offset1:14 ; d83c0e0c 005f5e06
	ds_store_2addr_stride64_b32 v7, v48, v49 offset1:2          ; d83c0200 00313007
	ds_store_2addr_stride64_b32 v8, v50, v51 offset0:4 offset1:6 ; d83c0604 00333208
	ds_store_2addr_stride64_b32 v8, v52, v53 offset0:8 offset1:10 ; d83c0a08 00353408
	ds_store_2addr_stride64_b32 v8, v54, v55 offset0:12 offset1:14 ; d83c0e0c 00373608
	ds_store_2addr_stride64_b32 v112, v96, v97 offset1:2        ; d83c0200 00616070
	ds_store_2addr_stride64_b32 v3, v98, v99 offset0:4 offset1:6 ; d83c0604 00636203
	ds_store_2addr_stride64_b32 v3, v100, v101 offset0:8 offset1:10 ; d83c0a08 00656403
	ds_store_2addr_stride64_b32 v3, v102, v103 offset0:12 offset1:14 ; d83c0e0c 00676603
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
