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
	s_cbranch_scc0 BB16                                         ; bfa11116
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
	s_movk_i32 s15, 0xffc0                                      ; b00fffc0
	v_lshlrev_b32_e32 v11, 1, v1                                ; 30160281
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b2
	v_min_u32_e32 v3, s1, v3                                    ; 26060601
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_mul_f32_e32 v4, 0x4f7ffffe, v4                            ; 100808ff 4f7ffffe
	v_cvt_u32_f32_e32 v4, v4                                    ; 7e080f04
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_readfirstlane_b32 s7, v4                                  ; 7e0e0504
	s_mul_i32 s12, s16, s7                                      ; 960c0710
	v_lshrrev_b32_e32 v13, 6, v11                               ; 321a1686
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
	s_movk_i32 s19, 0x100                                       ; b0130100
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
	v_lshrrev_b32_e32 v21, 6, v21                               ; 322a2a86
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
	v_lshrrev_b32_e32 v42, 6, v40                               ; 32545086
	v_subrev_nc_u32_e32 v37, s16, v33                           ; 4e4a4210
	v_and_b32_e32 v41, s15, v40                                 ; 3652500f
	v_add_nc_u32_e32 v39, 1, v34                                ; 4a4e4481
	v_and_b32_e32 v51, s15, v50                                 ; 3666640f
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_cndmask_b32_e64 v33, v33, v37, s43                        ; d5010021 00ae4b21
	v_sub_nc_u32_e32 v41, v40, v41                              ; 4c525328
	v_cndmask_b32_e64 v34, v34, v39, s43                        ; d5010022 00ae4f22
	v_sub_nc_u32_e32 v51, v50, v51                              ; 4c666732
	v_lshrrev_b32_e32 v50, 6, v50                               ; 32646486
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
	v_cmp_gt_u32_e64 s55, s19, v53                              ; d44c0037 00026a13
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
	s_movk_i32 s56, 0xff                                        ; b03800ff
	s_and_b32 s52, s50, s52                                     ; 8b343432
	s_and_b32 s53, s50, s53                                     ; 8b353532
	s_and_b32 s54, s50, s54                                     ; 8b363632
	s_and_b32 s55, s50, s55                                     ; 8b373732
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_min_u32_e32 v59, s56, v0                                  ; 26760038
	v_min_u32_e32 v30, s56, v30                                 ; 263c3c38
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_lshrrev_b32_e32 v60, 5, v59                               ; 32787685
	v_and_b32_e32 v61, 3, v59                                   ; 367a7683
	v_bfe_u32 v59, v59, 2, 3                                    ; d610003b 020d053b
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_and_b32_e32 v68, 3, v30                                   ; 36883c83
	s_movk_i32 s58, 0x80                                        ; b03a0080
	v_lshrrev_b32_e32 v67, 5, v30                               ; 32863c85
	v_bfe_u32 v30, v30, 2, 3                                    ; d610001e 020d051e
	s_add_u32 s57, s18, -1                                      ; 8039c112
	v_lshl_add_u32 v60, v60, 2, v61                             ; d646003c 04f5053c
	v_lshl_add_u32 v62, v59, 1, s10                             ; d646003e 0029033b
	v_add_nc_u32_e32 v74, s58, v0                               ; 4a94003a
	v_lshl_add_u32 v69, v30, 1, s10                             ; d6460045 0029031e
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshrrev_b32_e32 v63, 2, v60                               ; 327e7882
	v_and_b32_e32 v65, 3, v60                                   ; 36827883
	v_min_u32_e32 v64, s57, v62                                 ; 26807c39
	v_add_nc_u32_e32 v62, 1, v62                                ; 4a7c7c81
	v_min_u32_e32 v74, s56, v74                                 ; 26949438
	v_lshl_add_u32 v67, v67, 2, v68                             ; d6460043 05110543
	v_min_u32_e32 v71, s57, v69                                 ; 268e8a39
	v_add_nc_u32_e32 v69, 1, v69                                ; 4a8a8a81
	s_movk_i32 s59, 0xc0                                        ; b03b00c0
	v_mul_lo_u32 v63, v63, s18                                  ; d72c003f 0000253f
	v_min_u32_e32 v62, s57, v62                                 ; 267c7c39
	v_and_b32_e32 v76, 3, v74                                   ; 36989483
	v_lshrrev_b32_e32 v75, 5, v74                               ; 32969485
	v_bfe_u32 v74, v74, 2, 3                                    ; d610004a 020d054a
	v_add_nc_u32_e32 v82, s59, v0                               ; 4aa4003b
	v_lshrrev_b32_e32 v70, 2, v67                               ; 328c8682
	v_and_b32_e32 v72, 3, v67                                   ; 36908683
	v_min_u32_e32 v69, s57, v69                                 ; 268a8a39
	v_add_lshl_u32 v66, v63, v64, 2                             ; d6470042 020a813f
	v_add_lshl_u32 v63, v63, v62, 2                             ; d647003f 020a7d3f
	v_lshl_add_u32 v77, v74, 1, s10                             ; d646004d 0029034a
	v_min_u32_e32 v82, s56, v82                                 ; 26a4a438
	v_mul_lo_u32 v70, v70, s18                                  ; d72c0046 00002546
	v_lshl_add_u32 v75, v75, 2, v76                             ; d646004b 0531054b
	v_add_lshl_u32 v66, v66, v65, 3                             ; d6470042 020e8342
	v_add_lshl_u32 v63, v63, v65, 3                             ; d647003f 020e833f
	v_min_u32_e32 v79, s57, v77                                 ; 269e9a39
	v_add_nc_u32_e32 v77, 1, v77                                ; 4a9a9a81
	v_and_b32_e32 v84, 3, v82                                   ; 36a8a483
	v_lshrrev_b32_e32 v83, 5, v82                               ; 32a6a485
	v_bfe_u32 v82, v82, 2, 3                                    ; d6100052 020d0552
	v_lshrrev_b32_e32 v78, 2, v75                               ; 329c9682
	v_and_b32_e32 v80, 3, v75                                   ; 36a09683
	v_add_lshl_u32 v73, v70, v71, 2                             ; d6470049 020a8f46
	v_add_lshl_u32 v70, v70, v69, 2                             ; d6470046 020a8b46
	v_min_u32_e32 v77, s57, v77                                 ; 269a9a39
	v_lshl_add_u32 v83, v83, 2, v84                             ; d6460053 05510553
	v_lshl_add_u32 v85, v82, 1, s10                             ; d6460055 00290352
	v_mul_lo_u32 v78, v78, s18                                  ; d72c004e 0000254e
	v_add_lshl_u32 v73, v73, v72, 3                             ; d6470049 020e9149
	v_add_lshl_u32 v70, v70, v72, 3                             ; d6470046 020e9146
	v_lshrrev_b32_e32 v86, 2, v83                               ; 32aca682
	v_and_b32_e32 v88, 3, v83                                   ; 36b0a683
	v_min_u32_e32 v87, s57, v85                                 ; 26aeaa39
	v_add_nc_u32_e32 v85, 1, v85                                ; 4aaaaa81
	v_add_lshl_u32 v81, v78, v79, 2                             ; d6470051 020a9f4e
	v_mul_lo_u32 v86, v86, s18                                  ; d72c0056 00002556
	v_add_lshl_u32 v78, v78, v77, 2                             ; d647004e 020a9b4e
	v_min_u32_e32 v85, s57, v85                                 ; 26aaaa39
	v_add_lshl_u32 v81, v81, v80, 3                             ; d6470051 020ea151
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870133
	v_add_lshl_u32 v78, v78, v80, 3                             ; d647004e 020ea14e
	v_add_lshl_u32 v89, v86, v87, 2                             ; d6470059 020aaf56
	v_add_lshl_u32 v86, v86, v85, 2                             ; d6470056 020aab56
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
	v_add_nc_u32_e32 v90, 8, v11                                ; 4ab41688
	v_add_nc_u32_e32 v99, 9, v11                                ; 4ac61689
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_and_b32_e32 v91, s15, v90                                 ; 36b6b40f
	v_and_b32_e32 v100, s15, v99                                ; 36c8c60f
	v_sub_nc_u32_e32 v91, v90, v91                              ; 4cb6b75a
	v_lshrrev_b32_e32 v90, 6, v90                               ; 32b4b486
	v_sub_nc_u32_e32 v100, v99, v100                            ; 4cc8c963
	v_lshrrev_b32_e32 v99, 6, v99                               ; 32c6c686
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshlrev_b32_e32 v93, 2, v91                               ; 30bab682
	v_cmp_eq_i32_e64 s61, 0, v90                                ; d442003d 0002b480
	v_add_nc_u32_e32 v92, v5, v90                               ; 4ab8b505
	v_add_nc_u32_e32 v108, 8, v40                               ; 4ad85088
	v_lshlrev_b32_e32 v102, 2, v100                             ; 30ccc882
	v_add_nc_u32_e32 v101, v5, v99                              ; 4acac705
	v_cmp_gt_u32_e64 s62, s19, v93                              ; d44c003e 0002ba13
	v_add_nc_u32_e32 v94, 1, v93                                ; 4abcba81
	v_add_nc_u32_e32 v95, 2, v93                                ; 4abeba82
	v_add_nc_u32_e32 v93, 3, v93                                ; 4ababa83
	v_cmp_gt_u32_e64 s60, s9, v92                               ; d44c003c 0002b809
	v_and_b32_e32 v109, s15, v108                               ; 36dad80f
	v_add_nc_u32_e32 v104, 2, v102                              ; 4ad0cc82
	v_cmp_gt_u32_e64 s68, s19, v102                             ; d44c0044 0002cc13
	v_add_nc_u32_e32 v103, 1, v102                              ; 4acecc81
	v_add_nc_u32_e32 v102, 3, v102                              ; 4acccc83
	v_cmp_gt_u32_e64 s63, s19, v94                              ; d44c003f 0002bc13
	v_cmp_gt_u32_e64 s64, s19, v95                              ; d44c0040 0002be13
	v_cmp_gt_u32_e64 s65, s19, v93                              ; d44c0041 0002ba13
	s_and_b32 s60, s60, s28                                     ; 8b3c1c3c
	v_sub_nc_u32_e32 v109, v108, v109                           ; 4cdadb6c
	v_lshrrev_b32_e32 v108, 6, v108                             ; 32d8d886
	v_cmp_gt_u32_e64 s66, s9, v101                              ; d44c0042 0002ca09
	s_and_b32 s60, s60, s61                                     ; 8b3c3d3c
	v_cmp_eq_i32_e64 s67, 0, v99                                ; d4420043 0002c680
	v_add_nc_u32_e32 v117, 9, v40                               ; 4aea5089
	v_cndmask_b32_e64 v96, 0, v3, s60                           ; d5010060 00f20680
	v_lshlrev_b32_e32 v111, 2, v109                             ; 30deda82
	s_and_b32 s62, s60, s62                                     ; 8b3e3e3c
	s_and_b32 s63, s60, s63                                     ; 8b3f3f3c
	v_cndmask_b32_e64 v97, 0, v92, s60                          ; d5010061 00f2b880
	v_cndmask_b32_e64 v98, 0, v91, s60                          ; d5010062 00f2b680
	s_and_b32 s64, s60, s64                                     ; 8b40403c
	s_and_b32 s65, s60, s65                                     ; 8b41413c
	v_add_nc_u32_e32 v110, v34, v108                            ; 4adcd922
	v_cmp_gt_u32_e64 s69, s19, v103                             ; d44c0045 0002ce13
	s_and_b32 s66, s66, s28                                     ; 8b421c42
	v_and_b32_e32 v118, s15, v117                               ; 36ecea0f
	v_cmp_gt_u32_e64 s70, s19, v104                             ; d44c0046 0002d013
	v_cmp_gt_u32_e64 s74, s19, v111                             ; d44c004a 0002de13
	v_add_nc_u32_e32 v112, 1, v111                              ; 4ae0de81
	v_add_nc_u32_e32 v113, 2, v111                              ; 4ae2de82
	v_add_nc_u32_e32 v111, 3, v111                              ; 4adede83
	v_cmp_gt_u32_e64 s71, s19, v102                             ; d44c0047 0002cc13
	s_and_b32 s66, s66, s67                                     ; 8b424342
	v_sub_nc_u32_e32 v118, v117, v118                           ; 4ceced75
	v_lshrrev_b32_e32 v117, 6, v117                             ; 32eaea86
	v_cmp_gt_u32_e64 s72, s9, v110                              ; d44c0048 0002dc09
	v_cmp_eq_i32_e64 s73, 0, v108                               ; d4420049 0002d880
	s_and_b32 s68, s66, s68                                     ; 8b444442
	s_and_b32 s69, s66, s69                                     ; 8b454542
	v_cndmask_b32_e64 v105, 0, v3, s66                          ; d5010069 010a0680
	v_cndmask_b32_e64 v107, 0, v100, s66                        ; d501006b 010ac880
	v_cndmask_b32_e64 v106, 0, v101, s66                        ; d501006a 010aca80
	s_and_b32 s70, s66, s70                                     ; 8b464642
	s_and_b32 s71, s66, s71                                     ; 8b474742
	v_cmp_gt_u32_e64 s75, s19, v112                             ; d44c004b 0002e013
	v_lshlrev_b32_e32 v120, 2, v118                             ; 30f0ec82
	v_cmp_gt_u32_e64 s76, s19, v113                             ; d44c004c 0002e213
	v_add_nc_u32_e32 v119, v34, v117                            ; 4aeeeb22
	s_and_b32 s72, s72, vcc_lo                                  ; 8b486a48
	v_cmp_gt_u32_e64 s77, s19, v111                             ; d44c004d 0002de13
	v_cmp_eq_i32_e64 s79, 0, v117                               ; d442004f 0002ea80
	v_cmp_gt_u32_e64 s80, s19, v120                             ; d44c0050 0002f013
	v_add_nc_u32_e32 v122, 2, v120                              ; 4af4f082
	s_and_b32 s72, s72, s73                                     ; 8b484948
	v_add_nc_u32_e32 v121, 1, v120                              ; 4af2f081
	v_add_nc_u32_e32 v120, 3, v120                              ; 4af0f083
	v_cmp_gt_u32_e64 s78, s9, v119                              ; d44c004e 0002ee09
	s_and_b32 s74, s72, s74                                     ; 8b4a4a48
	v_cndmask_b32_e64 v115, 0, v110, s72                        ; d5010073 0122dc80
	v_cndmask_b32_e64 v114, 0, v33, s72                         ; d5010072 01224280
	s_and_b32 s75, s72, s75                                     ; 8b4b4b48
	v_cndmask_b32_e64 v116, 0, v109, s72                        ; d5010074 0122da80
	s_and_b32 s76, s72, s76                                     ; 8b4c4c48
	s_and_b32 s77, s72, s77                                     ; 8b4d4d48
	v_cmp_gt_u32_e64 s82, s19, v122                             ; d44c0052 0002f413
	s_and_b32 s78, s78, vcc_lo                                  ; 8b4e6a4e
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s78, s78, s79                                     ; 8b4e4f4e
	v_cndmask_b32_e64 v123, 0, v33, s78                         ; d501007b 013a4280
	v_cndmask_b32_e64 v124, 0, v119, s78                        ; d501007c 013aee80
	v_cndmask_b32_e64 v125, 0, v118, s78                        ; d501007d 013aec80
	s_clause 0x3                                                ; bf850003
	image_load v[28:29], v[96:98], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081c60
	image_load v[42:43], v[105:107], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082a69
	image_load v[44:45], v[114:116], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082c72
	image_load v[46:47], v[123:125], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082e7b
	v_cmp_gt_u32_e64 s81, s19, v121                             ; d44c0051 0002f213
	v_cmp_gt_u32_e64 s83, s19, v120                             ; d44c0053 0002f013
	v_add_nc_u32_e32 v126, 32, v60                              ; 4afc78a0
	v_add_nc_u32_e32 v129, 32, v67                              ; 4b0286a0
	s_and_b32 s80, s78, s80                                     ; 8b50504e
	v_add_nc_u32_e32 v132, 32, v75                              ; 4b0896a0
	v_add_nc_u32_e32 v135, 32, v83                              ; 4b0ea6a0
	s_and_b32 s81, s78, s81                                     ; 8b51514e
	s_and_b32 s82, s78, s82                                     ; 8b52524e
	s_and_b32 s83, s78, s83                                     ; 8b53534e
	v_lshrrev_b32_e32 v127, 2, v126                             ; 32fefc82
	v_and_b32_e32 v126, 3, v126                                 ; 36fcfc83
	v_lshrrev_b32_e32 v130, 2, v129                             ; 33050282
	v_and_b32_e32 v129, 3, v129                                 ; 37030283
	v_lshrrev_b32_e32 v133, 2, v132                             ; 330b0882
	v_and_b32_e32 v132, 3, v132                                 ; 37090883
	v_lshrrev_b32_e32 v136, 2, v135                             ; 33110e82
	v_and_b32_e32 v135, 3, v135                                 ; 370f0e83
	v_mul_lo_u32 v127, v127, s18                                ; d72c007f 0000257f
	v_mul_lo_u32 v130, v130, s18                                ; d72c0082 00002582
	v_mul_lo_u32 v133, v133, s18                                ; d72c0085 00002585
	v_mul_lo_u32 v136, v136, s18                                ; d72c0088 00002588
	v_add_lshl_u32 v128, v127, v64, 2                           ; d6470080 020a817f
	v_add_lshl_u32 v127, v127, v62, 2                           ; d647007f 020a7d7f
	v_add_lshl_u32 v131, v130, v71, 2                           ; d6470083 020a8f82
	v_add_lshl_u32 v130, v130, v69, 2                           ; d6470082 020a8b82
	v_add_lshl_u32 v134, v133, v79, 2                           ; d6470086 020a9f85
	v_add_lshl_u32 v133, v133, v77, 2                           ; d6470085 020a9b85
	v_add_lshl_u32 v128, v128, v126, 3                          ; d6470080 020efd80
	v_add_lshl_u32 v127, v127, v126, 3                          ; d647007f 020efd7f
	v_add_lshl_u32 v137, v136, v87, 2                           ; d6470089 020aaf88
	v_add_lshl_u32 v136, v136, v85, 2                           ; d6470088 020aab88
	v_add_lshl_u32 v131, v131, v129, 3                          ; d6470083 020f0383
	v_add_lshl_u32 v130, v130, v129, 3                          ; d6470082 020f0382
	v_add_lshl_u32 v134, v134, v132, 3                          ; d6470086 020f0986
	v_add_lshl_u32 v133, v133, v132, 3                          ; d6470085 020f0985
	v_add_lshl_u32 v137, v137, v135, 3                          ; d6470089 020f0f89
	v_add_lshl_u32 v136, v136, v135, 3                          ; d6470088 020f0f88
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[48:49], v128, s[24:27], 0 offen           ; e0540000 80463080
	buffer_load_b64 v[50:51], v127, s[24:27], 0 offen           ; e0540000 8046327f
	buffer_load_b64 v[52:53], v131, s[24:27], 0 offen           ; e0540000 80463483
	buffer_load_b64 v[54:55], v130, s[24:27], 0 offen           ; e0540000 80463682
	buffer_load_b64 v[88:89], v134, s[24:27], 0 offen           ; e0540000 80465886
	buffer_load_b64 v[90:91], v133, s[24:27], 0 offen           ; e0540000 80465a85
	buffer_load_b64 v[92:93], v137, s[24:27], 0 offen           ; e0540000 80465c89
	buffer_load_b64 v[94:95], v136, s[24:27], 0 offen           ; e0540000 80465e88
	v_add_nc_u32_e32 v142, 16, v11                              ; 4b1c1690
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_and_b32_e32 v143, s15, v142                               ; 371f1c0f
	v_sub_nc_u32_e32 v143, v142, v143                           ; 4d1f1f8e
	v_lshrrev_b32_e32 v142, 6, v142                             ; 331d1c86
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v145, 2, v143                             ; 31231e82
	v_cmp_eq_i32_e64 s85, 0, v142                               ; d4420055 00031c80
	v_add_nc_u32_e32 v144, v5, v142                             ; 4b211d05
	v_add_nc_u32_e32 v146, 1, v145                              ; 4b252281
	v_cmp_gt_u32_e64 s86, s19, v145                             ; d44c0056 00032213
	v_add_nc_u32_e32 v147, 2, v145                              ; 4b272282
	v_dual_mov_b32 v138, 0xffff :: v_dual_add_nc_u32 v145, 3, v145 ; ca2000ff 8a912283 0000ffff
	v_cmp_gt_u32_e64 s84, s9, v144                              ; d44c0054 00032009
	v_cmp_gt_u32_e64 s87, s19, v146                             ; d44c0057 00032413
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a4
	v_cmp_gt_u32_e64 s88, s19, v147                             ; d44c0058 00032613
	s_and_b32 s84, s84, s28                                     ; 8b541c54
	s_and_b32 s84, s84, s85                                     ; 8b545554
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v150, 0, v143, s84                        ; d5010096 01531e80
	v_cndmask_b32_e64 v149, 0, v144, s84                        ; d5010095 01532080
	v_cndmask_b32_e64 v148, 0, v3, s84                          ; d5010094 01520680
	image_load v[56:57], v[148:150], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00083894
	v_cmp_gt_u32_e64 s89, s19, v145                             ; d44c0059 00032213
	v_add_nc_u32_e32 v156, 17, v11                              ; 4b381691
	v_cndmask_b32_e64 v140, 0, v138, s20                        ; d501008c 00531480
	v_cndmask_b32_e64 v139, 0, v138, s21                        ; d501008b 00571480
	v_cndmask_b32_e64 v141, 0, v138, s23                        ; d501008d 005f1480
	s_and_b32 s86, s84, s86                                     ; 8b565654
	s_and_b32 s87, s84, s87                                     ; 8b575754
	s_and_b32 s88, s84, s88                                     ; 8b585854
	v_cndmask_b32_e64 v151, 0, v138, s22                        ; d5010097 005b1480
	v_cndmask_b32_e64 v152, 0, v138, s40                        ; d5010098 00a31480
	s_and_b32 s89, s84, s89                                     ; 8b595954
	v_cndmask_b32_e64 v153, 0, v138, s31                        ; d5010099 007f1480
	v_and_b32_e32 v157, s15, v156                               ; 373b380f
	v_lshl_or_b32 v139, v139, 16, v140                          ; d656008b 0631218b
	v_cndmask_b32_e64 v154, 0, v138, s42                        ; d501009a 00ab1480
	v_cndmask_b32_e64 v155, 0, v138, s41                        ; d501009b 00a71480
	v_lshl_or_b32 v141, v141, 16, v151                          ; d656008d 065d218d
	v_lshl_or_b32 v152, v152, 16, v153                          ; d6560098 06652198
	v_sub_nc_u32_e32 v157, v156, v157                           ; 4d3b3b9c
	v_lshrrev_b32_e32 v156, 6, v156                             ; 33393886
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v159, 2, v157                             ; 313f3a82
	v_add_nc_u32_e32 v158, v5, v156                             ; 4b3d3905
	v_cmp_eq_i32_e64 s91, 0, v156                               ; d442005b 00033880
	v_add_nc_u32_e32 v160, 1, v159                              ; 4b413e81
	v_add_nc_u32_e32 v161, 2, v159                              ; 4b433e82
	v_cmp_gt_u32_e64 s92, s19, v159                             ; d44c005c 00033e13
	v_cmp_gt_u32_e64 s90, s9, v158                              ; d44c005a 00033c09
	s_and_b32 s90, s90, s28                                     ; 8b5a1c5a
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s90, s90, s91                                     ; 8b5a5b5a
	v_cndmask_b32_e64 v164, 0, v157, s90                        ; d50100a4 016b3a80
	v_cndmask_b32_e64 v162, 0, v3, s90                          ; d50100a2 016a0680
	v_cndmask_b32_e64 v163, 0, v158, s90                        ; d50100a3 016b3c80
	image_load v[72:73], v[162:164], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000848a2
	v_add_nc_u32_e32 v159, 3, v159                              ; 4b3f3e83
	v_add_nc_u32_e32 v169, 16, v40                              ; 4b525090
	v_cmp_gt_u32_e64 s93, s19, v160                             ; d44c005d 00034013
	v_cmp_gt_u32_e64 s94, s19, v161                             ; d44c005e 00034213
	s_and_b32 s92, s90, s92                                     ; 8b5c5c5a
	v_lshl_or_b32 v154, v154, 16, v155                          ; d656009a 066d219a
	v_cndmask_b32_e64 v165, 0, v138, s47                        ; d50100a5 00bf1480
	v_cndmask_b32_e64 v166, 0, v138, s46                        ; d50100a6 00bb1480
	v_cmp_gt_u32_e64 s95, s19, v159                             ; d44c005f 00033e13
	v_cndmask_b32_e64 v167, 0, v138, s49                        ; d50100a7 00c71480
	v_and_b32_e32 v170, s15, v169                               ; 3755520f
	v_cndmask_b32_e64 v168, 0, v138, s48                        ; d50100a8 00c31480
	s_and_b32 s93, s90, s93                                     ; 8b5d5d5a
	s_and_b32 s94, s90, s94                                     ; 8b5e5e5a
	v_lshl_or_b32 v165, v165, 16, v166                          ; d65600a5 069921a5
	s_and_b32 s95, s90, s95                                     ; 8b5f5f5a
	v_sub_nc_u32_e32 v170, v169, v170                           ; 4d5555a9
	v_lshrrev_b32_e32 v169, 6, v169                             ; 33535286
	v_lshl_or_b32 v167, v167, 16, v168                          ; d65600a7 06a121a7
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_lshlrev_b32_e32 v172, 2, v170                             ; 31595482
	v_add_nc_u32_e32 v171, v34, v169                            ; 4b575322
	v_cmp_eq_i32_e64 s97, 0, v169                               ; d4420061 00035280
	v_add_nc_u32_e32 v174, 2, v172                              ; 4b5d5882
	v_add_nc_u32_e32 v173, 1, v172                              ; 4b5b5881
	v_cmp_gt_u32_e64 s98, s19, v172                             ; d44c0062 00035813
	v_cmp_gt_u32_e64 s96, s9, v171                              ; d44c0060 00035609
	s_and_b32 s96, s96, vcc_lo                                  ; 8b606a60
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s96, s96, s97                                     ; 8b606160
	v_cndmask_b32_e64 v175, 0, v33, s96                         ; d50100af 01824280
	v_cndmask_b32_e64 v177, 0, v170, s96                        ; d50100b1 01835480
	v_cndmask_b32_e64 v176, 0, v171, s96                        ; d50100b0 01835680
	image_load v[80:81], v[175:177], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000850af
	v_add_nc_u32_e32 v172, 3, v172                              ; 4b595883
	v_add_nc_u32_e32 v182, 17, v40                              ; 4b6c5091
	v_cmp_gt_u32_e64 s100, s19, v174                            ; d44c0064 00035c13
	v_cmp_gt_u32_e64 s99, s19, v173                             ; d44c0063 00035a13
	s_and_b32 s98, s96, s98                                     ; 8b626260
	v_cndmask_b32_e64 v178, 0, v138, s53                        ; d50100b2 00d71480
	v_cndmask_b32_e64 v179, 0, v138, s52                        ; d50100b3 00d31480
	v_cndmask_b32_e64 v180, 0, v138, s55                        ; d50100b4 00df1480
	v_cmp_gt_u32_e64 s101, s19, v172                            ; d44c0065 00035813
	v_cndmask_b32_e64 v181, 0, v138, s54                        ; d50100b5 00db1480
	v_and_b32_e32 v183, s15, v182                               ; 376f6c0f
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	s_and_b32 s99, s96, s99                                     ; 8b636360
	s_and_b32 s100, s96, s100                                   ; 8b646460
	v_lshl_or_b32 v178, v178, 16, v179                          ; d65600b2 06cd21b2
	s_and_b32 s101, s96, s101                                   ; 8b656560
	v_lshl_or_b32 v180, v180, 16, v181                          ; d65600b4 06d521b4
	v_sub_nc_u32_e32 v183, v182, v183                           ; 4d6f6fb6
	v_lshrrev_b32_e32 v182, 6, v182                             ; 336d6c86
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v185, 2, v183                             ; 31736e82
	v_add_nc_u32_e32 v184, v34, v182                            ; 4b716d22
	v_cmp_eq_i32_e64 s103, 0, v182                              ; d4420067 00036c80
	v_cmp_gt_u32_e64 s104, s19, v185                            ; d44c0068 00037213
	v_add_nc_u32_e32 v187, 2, v185                              ; 4b777282
	v_add_nc_u32_e32 v186, 1, v185                              ; 4b757281
	v_cmp_gt_u32_e64 s102, s9, v184                             ; d44c0066 00037009
	s_and_b32 s102, s102, vcc_lo                                ; 8b666a66
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s102, s102, s103                                  ; 8b666766
	v_cndmask_b32_e64 v188, 0, v33, s102                        ; d50100bc 019a4280
	v_cndmask_b32_e64 v189, 0, v184, s102                       ; d50100bd 019b7080
	v_cndmask_b32_e64 v190, 0, v183, s102                       ; d50100be 019b6e80
	image_load v[96:97], v[188:190], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000860bc
	v_add_nc_u32_e32 v185, 3, v185                              ; 4b737283
	v_add_nc_u32_e32 v191, 64, v60                              ; 4b7e78c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v192, 2, v191                             ; 33817e82
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_and_b32_e32 v191, 3, v191                                 ; 377f7e83
	v_mul_lo_u32 v192, v192, s18                                ; d72c00c0 000025c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v193, v192, v64, 2                           ; d64700c1 020a81c0
	v_add_lshl_u32 v192, v192, v62, 2                           ; d64700c0 020a7dc0
	v_add_lshl_u32 v193, v193, v191, 3                          ; d64700c1 020f7fc1
	v_add_lshl_u32 v192, v192, v191, 3                          ; d64700c0 020f7fc0
	v_cmp_gt_u32_e64 vcc_hi, s19, v187                          ; d44c006b 00037613
	v_add_nc_u32_e32 v194, 64, v67                              ; 4b8486c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v195, 2, v194                             ; 33878482
	v_cmp_gt_u32_e64 s105, s19, v186                            ; d44c0069 00037413
	v_and_b32_e32 v194, 3, v194                                 ; 37858483
	v_mul_lo_u32 v195, v195, s18                                ; d72c00c3 000025c3
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v196, v195, v71, 2                           ; d64700c4 020a8fc3
	v_add_lshl_u32 v195, v195, v69, 2                           ; d64700c3 020a8bc3
	v_add_lshl_u32 v196, v196, v194, 3                          ; d64700c4 020f85c4
	v_add_lshl_u32 v195, v195, v194, 3                          ; d64700c3 020f85c3
	s_and_b32 s104, s102, s104                                  ; 8b686866
	v_add_nc_u32_e32 v197, 64, v75                              ; 4b8a96c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v198, 2, v197                             ; 338d8a82
	v_cmp_gt_u32_e64 s0, s19, v185                              ; d44c0000 00037213
	v_and_b32_e32 v197, 3, v197                                 ; 378b8a83
	v_mul_lo_u32 v198, v198, s18                                ; d72c00c6 000025c6
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v199, v198, v79, 2                           ; d64700c7 020a9fc6
	v_add_lshl_u32 v198, v198, v77, 2                           ; d64700c6 020a9bc6
	v_add_lshl_u32 v199, v199, v197, 3                          ; d64700c7 020f8bc7
	v_add_lshl_u32 v198, v198, v197, 3                          ; d64700c6 020f8bc6
	s_and_b32 s105, s102, s105                                  ; 8b696966
	v_add_nc_u32_e32 v200, 64, v83                              ; 4b90a6c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_lshrrev_b32_e32 v201, 2, v200                             ; 33939082
	s_and_b32 vcc_hi, s102, vcc_hi                              ; 8b6b6b66
	v_and_b32_e32 v200, 3, v200                                 ; 37919083
	v_mul_lo_u32 v201, v201, s18                                ; d72c00c9 000025c9
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v202, v201, v87, 2                           ; d64700ca 020aafc9
	v_add_lshl_u32 v201, v201, v85, 2                           ; d64700c9 020aabc9
	v_add_lshl_u32 v202, v202, v200, 3                          ; d64700ca 020f91ca
	v_add_lshl_u32 v201, v201, v200, 3                          ; d64700c9 020f91c9
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[100:101], v193, s[24:27], 0 offen         ; e0540000 804664c1
	buffer_load_b64 v[102:103], v192, s[24:27], 0 offen         ; e0540000 804666c0
	buffer_load_b64 v[104:105], v196, s[24:27], 0 offen         ; e0540000 804668c4
	buffer_load_b64 v[106:107], v195, s[24:27], 0 offen         ; e0540000 80466ac3
	buffer_load_b64 v[108:109], v199, s[24:27], 0 offen         ; e0540000 80466cc7
	buffer_load_b64 v[110:111], v198, s[24:27], 0 offen         ; e0540000 80466ec6
	buffer_load_b64 v[112:113], v202, s[24:27], 0 offen         ; e0540000 804670ca
	buffer_load_b64 v[114:115], v201, s[24:27], 0 offen         ; e0540000 804672c9
	s_and_b32 s0, s102, s0                                      ; 8b000066
	v_mad_u32_u24 v32, 5, v32, v31                              ; d60b0020 047e4085
	v_mad_u32_u24 v59, 9, v60, v59                              ; d60b003b 04ee7889
	v_mad_u32_u24 v30, 9, v67, v30                              ; d60b001e 047a8689
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v117, v7, v141                                ; 36eb1b07
	v_mad_u32_u24 v74, 9, v75, v74                              ; d60b004a 052a9689
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v119, v9, v154                                ; 36ef3509
	v_mad_u32_u24 v82, 9, v83, v82                              ; d60b0052 054aa689
	v_and_b32_e32 v116, v6, v139                                ; 36e91706
	v_and_b32_e32 v118, v8, v152                                ; 36ed3108
	v_cndmask_b32_e64 v203, 0, v138, s63                        ; d50100cb 00ff1480
	v_cndmask_b32_e64 v204, 0, v138, s62                        ; d50100cc 00fb1480
	v_cndmask_b32_e64 v205, 0, v138, s65                        ; d50100cd 01071480
	v_cndmask_b32_e64 v206, 0, v138, s64                        ; d50100ce 01031480
	v_lshlrev_b32_e32 v32, 4, v32                               ; 30404084
	v_lshlrev_b32_e32 v59, 4, v59                               ; 30767684
	v_lshlrev_b32_e32 v30, 4, v30                               ; 303c3c84
	v_lshlrev_b32_e32 v74, 4, v74                               ; 30949484
	v_lshlrev_b32_e32 v82, 4, v82                               ; 30a4a484
	v_lshl_or_b32 v203, v203, 16, v204                          ; d65600cb 073121cb
	v_lshl_or_b32 v205, v205, 16, v206                          ; d65600cd 073921cd
	ds_store_b128 v2, v[116:119]                                ; db7c0000 00007402
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v116, v12, v165                               ; 36e94b0c
	v_and_b32_e32 v117, v13, v167                               ; 36eb4f0d
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v118, v14, v178                               ; 36ed650e
	v_and_b32_e32 v119, v15, v180                               ; 36ef690f
	v_cndmask_b32_e64 v207, 0, v138, s69                        ; d50100cf 01171480
	v_cndmask_b32_e64 v208, 0, v138, s68                        ; d50100d0 01131480
	v_cndmask_b32_e64 v209, 0, v138, s71                        ; d50100d1 011f1480
	v_cndmask_b32_e64 v210, 0, v138, s70                        ; d50100d2 011b1480
	v_cndmask_b32_e64 v211, 0, v138, s75                        ; d50100d3 012f1480
	v_cndmask_b32_e64 v212, 0, v138, s74                        ; d50100d4 012b1480
	v_cndmask_b32_e64 v213, 0, v138, s77                        ; d50100d5 01371480
	v_cndmask_b32_e64 v214, 0, v138, s76                        ; d50100d6 01331480
	v_cndmask_b32_e64 v215, 0, v138, s81                        ; d50100d7 01471480
	v_cndmask_b32_e64 v216, 0, v138, s80                        ; d50100d8 01431480
	v_cndmask_b32_e64 v217, 0, v138, s83                        ; d50100d9 014f1480
	v_cndmask_b32_e64 v218, 0, v138, s82                        ; d50100da 014b1480
	v_lshl_or_b32 v207, v207, 16, v208                          ; d65600cf 074121cf
	v_mbcnt_lo_u32_b32 v219, -1, 0                              ; d71f00db 000100c1
	v_lshl_or_b32 v209, v209, 16, v210                          ; d65600d1 074921d1
	v_lshl_or_b32 v211, v211, 16, v212                          ; d65600d3 075121d3
	v_lshl_or_b32 v213, v213, 16, v214                          ; d65600d5 075921d5
	v_lshl_or_b32 v215, v215, 16, v216                          ; d65600d7 076121d7
	v_lshl_or_b32 v217, v217, 16, v218                          ; d65600d9 076921d9
	ds_store_b128 v32, v[116:119]                               ; db7c0000 00007420
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v59, v[16:19] offset:5120                     ; db7c1400 0000103b
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v30, v[20:23] offset:5120                     ; db7c1400 0000141e
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v74, v[24:27] offset:5120                     ; db7c1400 0000184a
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v82, v[36:39] offset:5120                     ; db7c1400 00002452
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_bfe_u32 s1, s13, 0x40015                                  ; 9301ff0d 00040015
	v_and_b32_e32 v220, 15, v219                                ; 37b9b68f
	s_mul_i32 s4, s1, 0xa00                                     ; 9604ff01 00000a00
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c9
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_mad_u32_u24 v221, 0x50, v220, s4                          ; d60b00dd 0013b8ff 00000050
	v_lshlrev_b32_e32 v222, 1, v220                             ; 31bdb881
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_lshr_b32 s5, s13, 3                                       ; 8505830d
	s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)     ; bf870481
	v_lshl_add_u32 v223, s5, 4, v222                            ; d64600df 07790805
	ds_load_b64 v[16:17], v221                                  ; d9d80000 100000dd
	ds_load_b64 v[18:19], v221 offset:8                         ; d9d80008 120000dd
	ds_load_b64 v[20:21], v221 offset:16                        ; d9d80010 140000dd
	ds_load_b64 v[22:23], v221 offset:24                        ; d9d80018 160000dd
	ds_load_b64 v[120:121], v221 offset:1280                    ; d9d80500 780000dd
	ds_load_b64 v[122:123], v221 offset:1288                    ; d9d80508 7a0000dd
	ds_load_b64 v[124:125], v221 offset:1296                    ; d9d80510 7c0000dd
	ds_load_b64 v[126:127], v221 offset:1304                    ; d9d80518 7e0000dd
	ds_load_u16_d16 v128, v223 offset:5120                      ; da981400 800000df
	ds_load_u16_d16_hi v128, v223 offset:5264                   ; da9c1490 800000df
	ds_load_u16_d16 v129, v223 offset:5408                      ; da981520 810000df
	ds_load_u16_d16_hi v129, v223 offset:5552                   ; da9c15b0 810000df
	ds_load_u16_d16 v130, v223 offset:5696                      ; da981640 820000df
	ds_load_u16_d16_hi v130, v223 offset:5840                   ; da9c16d0 820000df
	ds_load_u16_d16 v131, v223 offset:5984                      ; da981760 830000df
	ds_load_u16_d16_hi v131, v223 offset:6128                   ; da9c17f0 830000df
	ds_load_u16_d16 v132, v223 offset:6272                      ; da981880 840000df
	ds_load_u16_d16_hi v132, v223 offset:6416                   ; da9c1910 840000df
	ds_load_u16_d16 v133, v223 offset:6560                      ; da9819a0 850000df
	ds_load_u16_d16_hi v133, v223 offset:6704                   ; da9c1a30 850000df
	ds_load_u16_d16 v134, v223 offset:6848                      ; da981ac0 860000df
	ds_load_u16_d16_hi v134, v223 offset:6992                   ; da9c1b50 860000df
	ds_load_u16_d16 v135, v223 offset:7136                      ; da981be0 870000df
	ds_load_u16_d16_hi v135, v223 offset:7280                   ; da9c1c70 870000df
	s_add_u32 s6, s13, 16                                       ; 8006900d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_lshr_b32 s8, s6, 3                                        ; 85088306
	v_lshl_add_u32 v222, s8, 4, v222                            ; d64600de 07790808
	ds_load_u16_d16 v144, v222 offset:5120                      ; da981400 900000de
	ds_load_u16_d16_hi v144, v222 offset:5264                   ; da9c1490 900000de
	ds_load_u16_d16 v145, v222 offset:5408                      ; da981520 910000de
	ds_load_u16_d16_hi v145, v222 offset:5552                   ; da9c15b0 910000de
	ds_load_u16_d16 v146, v222 offset:5696                      ; da981640 920000de
	ds_load_u16_d16_hi v146, v222 offset:5840                   ; da9c16d0 920000de
	ds_load_u16_d16 v147, v222 offset:5984                      ; da981760 930000de
	ds_load_u16_d16_hi v147, v222 offset:6128                   ; da9c17f0 930000de
	ds_load_u16_d16 v148, v222 offset:6272                      ; da981880 940000de
	ds_load_u16_d16_hi v148, v222 offset:6416                   ; da9c1910 940000de
	ds_load_u16_d16 v149, v222 offset:6560                      ; da9819a0 950000de
	ds_load_u16_d16_hi v149, v222 offset:6704                   ; da9c1a30 950000de
	ds_load_u16_d16 v150, v222 offset:6848                      ; da981ac0 960000de
	ds_load_u16_d16_hi v150, v222 offset:6992                   ; da9c1b50 960000de
	ds_load_u16_d16 v151, v222 offset:7136                      ; da981be0 970000de
	ds_load_u16_d16_hi v151, v222 offset:7280                   ; da9c1c70 970000de
	ds_load_b64 v[152:153], v221 offset:32                      ; d9d80020 980000dd
	ds_load_b64 v[154:155], v221 offset:40                      ; d9d80028 9a0000dd
	ds_load_b64 v[156:157], v221 offset:48                      ; d9d80030 9c0000dd
	ds_load_b64 v[158:159], v221 offset:56                      ; d9d80038 9e0000dd
	ds_load_b64 v[160:161], v221 offset:1312                    ; d9d80520 a00000dd
	ds_load_b64 v[162:163], v221 offset:1320                    ; d9d80528 a20000dd
	ds_load_b64 v[164:165], v221 offset:1328                    ; d9d80530 a40000dd
	ds_load_b64 v[166:167], v221 offset:1336                    ; d9d80538 a60000dd
	ds_load_u16_d16 v168, v223 offset:7424                      ; da981d00 a80000df
	v_add_nc_u32_e32 v224, 24, v11                              ; 4bc01698
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_and_b32_e32 v225, s15, v224                               ; 37c3c00f
	v_sub_nc_u32_e32 v225, v224, v225                           ; 4dc3c3e0
	v_lshrrev_b32_e32 v224, 6, v224                             ; 33c1c086
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v227, 2, v225                             ; 31c7c282
	v_add_nc_u32_e32 v226, v5, v224                             ; 4bc5c105
	v_cmp_eq_i32_e64 s14, 0, v224                               ; d442000e 0003c080
	v_add_nc_u32_e32 v228, 1, v227                              ; 4bc9c681
	v_add_nc_u32_e32 v229, 2, v227                              ; 4bcbc682
	v_cmp_gt_u32_e64 s20, s19, v227                             ; d44c0014 0003c613
	v_cmp_gt_u32_e64 s12, s9, v226                              ; d44c000c 0003c409
	s_and_b32 s12, s12, s28                                     ; 8b0c1c0c
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s12, s12, s14                                     ; 8b0c0e0c
	v_cndmask_b32_e64 v232, 0, v225, s12                        ; d50100e8 0033c280
	v_cndmask_b32_e64 v230, 0, v3, s12                          ; d50100e6 00320680
	v_cndmask_b32_e64 v231, 0, v226, s12                        ; d50100e7 0033c480
	image_load v[6:7], v[230:232], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000806e6
	ds_load_u16_d16_hi v168, v223 offset:7568                   ; da9c1d90 a80000df
	ds_load_u16_d16 v169, v223 offset:7712                      ; da981e20 a90000df
	ds_load_u16_d16_hi v169, v223 offset:7856                   ; da9c1eb0 a90000df
	ds_load_u16_d16 v170, v223 offset:8000                      ; da981f40 aa0000df
	ds_load_u16_d16_hi v170, v223 offset:8144                   ; da9c1fd0 aa0000df
	ds_load_u16_d16 v171, v223 offset:8288                      ; da982060 ab0000df
	ds_load_u16_d16_hi v171, v223 offset:8432                   ; da9c20f0 ab0000df
	v_add_nc_u32_e32 v227, 3, v227                              ; 4bc7c683
	v_cmp_gt_u32_e64 s21, s19, v228                             ; d44c0015 0003c813
	v_cmp_gt_u32_e64 s22, s19, v229                             ; d44c0016 0003ca13
	s_and_b32 s20, s12, s20                                     ; 8b14140c
	v_add_nc_u32_e32 v233, 25, v11                              ; 4bd21699
	v_cmp_gt_u32_e64 s23, s19, v227                             ; d44c0017 0003c613
	s_and_b32 s21, s12, s21                                     ; 8b15150c
	s_and_b32 s22, s12, s22                                     ; 8b16160c
	v_and_b32_e32 v234, s15, v233                               ; 37d5d20f
	s_and_b32 s23, s12, s23                                     ; 8b17170c
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v234, v233, v234                           ; 4dd5d5e9
	v_lshrrev_b32_e32 v233, 6, v233                             ; 33d3d286
	v_lshlrev_b32_e32 v236, 2, v234                             ; 31d9d482
	v_cmp_eq_i32_e64 s30, 0, v233                               ; d442001e 0003d280
	v_add_nc_u32_e32 v235, v5, v233                             ; 4bd7d305
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d3
	v_cmp_gt_u32_e64 s31, s19, v236                             ; d44c001f 0003d813
	v_add_nc_u32_e32 v237, 1, v236                              ; 4bdbd881
	v_add_nc_u32_e32 v238, 2, v236                              ; 4bddd882
	v_cmp_gt_u32_e64 s29, s9, v235                              ; d44c001d 0003d609
	s_and_b32 s29, s29, s28                                     ; 8b1d1c1d
	s_and_b32 s29, s29, s30                                     ; 8b1d1e1d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v241, 0, v234, s29                        ; d50100f1 0077d480
	v_cndmask_b32_e64 v239, 0, v3, s29                          ; d50100ef 00760680
	v_cndmask_b32_e64 v240, 0, v235, s29                        ; d50100f0 0077d680
	image_load v[8:9], v[239:241], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000808ef
	ds_load_u16_d16 v172, v223 offset:8576                      ; da982180 ac0000df
	ds_load_u16_d16_hi v172, v223 offset:8720                   ; da9c2210 ac0000df
	ds_load_u16_d16 v173, v223 offset:8864                      ; da9822a0 ad0000df
	ds_load_u16_d16_hi v173, v223 offset:9008                   ; da9c2330 ad0000df
	ds_load_u16_d16 v174, v223 offset:9152                      ; da9823c0 ae0000df
	ds_load_u16_d16_hi v174, v223 offset:9296                   ; da9c2450 ae0000df
	ds_load_u16_d16 v175, v223 offset:9440                      ; da9824e0 af0000df
	v_add_nc_u32_e32 v236, 3, v236                              ; 4bd9d883
	v_cmp_gt_u32_e64 s40, s19, v237                             ; d44c0028 0003da13
	v_cmp_gt_u32_e64 s41, s19, v238                             ; d44c0029 0003dc13
	s_and_b32 s31, s29, s31                                     ; 8b1f1f1d
	v_add_nc_u32_e32 v242, 24, v40                              ; 4be45098
	v_cmp_gt_u32_e64 s42, s19, v236                             ; d44c002a 0003d813
	s_and_b32 s40, s29, s40                                     ; 8b28281d
	s_and_b32 s41, s29, s41                                     ; 8b29291d
	v_and_b32_e32 v243, s15, v242                               ; 37e7e40f
	s_and_b32 s42, s29, s42                                     ; 8b2a2a1d
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v243, v242, v243                           ; 4de7e7f2
	v_lshrrev_b32_e32 v242, 6, v242                             ; 33e5e486
	v_lshlrev_b32_e32 v245, 2, v243                             ; 31ebe682
	v_add_nc_u32_e32 v244, v34, v242                            ; 4be9e522
	v_cmp_eq_i32_e64 s44, 0, v242                               ; d442002c 0003e480
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d3
	v_add_nc_u32_e32 v246, 1, v245                              ; 4bedea81
	v_add_nc_u32_e32 v247, 2, v245                              ; 4befea82
	v_cmp_gt_u32_e64 s45, s19, v245                             ; d44c002d 0003ea13
	v_cmp_gt_u32_e64 s43, s9, v244                              ; d44c002b 0003e809
	s_and_b32 s43, s43, vcc_lo                                  ; 8b2b6a2b
	s_and_b32 s43, s43, s44                                     ; 8b2b2c2b
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v250, 0, v243, s43                        ; d50100fa 00afe680
	v_cndmask_b32_e64 v248, 0, v33, s43                         ; d50100f8 00ae4280
	v_cndmask_b32_e64 v249, 0, v244, s43                        ; d50100f9 00afe880
	image_load v[12:13], v[248:250], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080cf8
	ds_load_u16_d16_hi v175, v223 offset:9584                   ; da9c2570 af0000df
	ds_load_u16_d16 v176, v222 offset:7424                      ; da981d00 b00000de
	ds_load_u16_d16_hi v176, v222 offset:7568                   ; da9c1d90 b00000de
	ds_load_u16_d16 v177, v222 offset:7712                      ; da981e20 b10000de
	ds_load_u16_d16_hi v177, v222 offset:7856                   ; da9c1eb0 b10000de
	ds_load_u16_d16 v178, v222 offset:8000                      ; da981f40 b20000de
	ds_load_u16_d16_hi v178, v222 offset:8144                   ; da9c1fd0 b20000de
	v_add_nc_u32_e32 v245, 3, v245                              ; 4bebea83
	v_cmp_gt_u32_e64 s46, s19, v246                             ; d44c002e 0003ec13
	v_cmp_gt_u32_e64 s47, s19, v247                             ; d44c002f 0003ee13
	s_and_b32 s45, s43, s45                                     ; 8b2d2d2b
	v_add_nc_u32_e32 v251, 25, v40                              ; 4bf65099
	v_cmp_gt_u32_e64 s48, s19, v245                             ; d44c0030 0003ea13
	s_and_b32 s46, s43, s46                                     ; 8b2e2e2b
	s_and_b32 s47, s43, s47                                     ; 8b2f2f2b
	v_and_b32_e32 v252, s15, v251                               ; 37f9f60f
	s_and_b32 s48, s43, s48                                     ; 8b30302b
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v252, v251, v252                           ; 4df9f9fb
	v_lshrrev_b32_e32 v251, 6, v251                             ; 33f7f686
	v_lshlrev_b32_e32 v254, 2, v252                             ; 31fdf882
	v_add_nc_u32_e32 v253, v34, v251                            ; 4bfbf722
	v_cmp_eq_i32_e64 s50, 0, v251                               ; d4420032 0003f680
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c3
	v_add_nc_u32_e32 v255, 1, v254                              ; 4bfffc81
	v_cmp_gt_u32_e64 s51, s19, v254                             ; d44c0033 0003fc13
	v_cmp_gt_u32_e64 s49, s9, v253                              ; d44c0031 0003fa09
	s_and_b32 s49, s49, vcc_lo                                  ; 8b316a31
	s_and_b32 s49, s49, s50                                     ; 8b313231
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v24, 0, v33, s49                          ; d5010018 00c64280
	v_cndmask_b32_e64 v25, 0, v253, s49                         ; d5010019 00c7fa80
	v_cndmask_b32_e64 v26, 0, v252, s49                         ; d501001a 00c7f880
	image_load v[14:15], v[24:26], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080e18
	ds_load_u16_d16 v179, v222 offset:8288                      ; da982060 b30000de
	v_cmp_gt_u32_e64 s52, s19, v255                             ; d44c0034 0003fe13
	v_add_nc_u32_e32 v255, 2, v254                              ; 4bfffc82
	s_movk_i32 s55, 0x60                                        ; b0370060
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870129
	v_add_nc_u32_e32 v27, s55, v60                              ; 4a367837
	v_add_nc_u32_e32 v254, 3, v254                              ; 4bfdfc83
	v_lshrrev_b32_e32 v31, 2, v27                               ; 323e3682
	v_and_b32_e32 v27, 3, v27                                   ; 36363683
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v31, v31, s18                                  ; d72c001f 0000251f
	v_add_lshl_u32 v35, v31, v64, 2                             ; d6470023 020a811f
	v_add_lshl_u32 v31, v31, v62, 2                             ; d647001f 020a7d1f
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870152
	v_add_lshl_u32 v35, v35, v27, 3                             ; d6470023 020e3723
	s_and_b32 s51, s49, s51                                     ; 8b333331
	v_add_nc_u32_e32 v41, s55, v67                              ; 4a528637
	v_add_lshl_u32 v31, v31, v27, 3                             ; d647001f 020e371f
	s_and_b32 s52, s49, s52                                     ; 8b343431
	v_lshrrev_b32_e32 v58, 2, v41                               ; 32745282
	v_and_b32_e32 v41, 3, v41                                   ; 36525283
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v58, v58, s18                                  ; d72c003a 0000253a
	v_add_lshl_u32 v61, v58, v71, 2                             ; d647003d 020a8f3a
	v_add_lshl_u32 v58, v58, v69, 2                             ; d647003a 020a8b3a
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_3) ; bf8701d2
	v_add_lshl_u32 v61, v61, v41, 3                             ; d647003d 020e533d
	v_cmp_gt_u32_e64 s53, s19, v255                             ; d44c0035 0003fe13
	v_add_nc_u32_e32 v63, s55, v75                              ; 4a7e9637
	v_add_lshl_u32 v58, v58, v41, 3                             ; d647003a 020e533a
	v_cmp_gt_u32_e64 s54, s19, v254                             ; d44c0036 0003fc13
	v_lshrrev_b32_e32 v65, 2, v63                               ; 32827e82
	v_and_b32_e32 v63, 3, v63                                   ; 367e7e83
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v65, v65, s18                                  ; d72c0041 00002541
	v_add_lshl_u32 v66, v65, v79, 2                             ; d6470042 020a9f41
	v_add_lshl_u32 v65, v65, v77, 2                             ; d6470041 020a9b41
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_add_lshl_u32 v66, v66, v63, 3                             ; d6470042 020e7f42
	v_add_nc_u32_e32 v68, s55, v83                              ; 4a88a637
	v_add_lshl_u32 v65, v65, v63, 3                             ; d6470041 020e7f41
	v_lshrrev_b32_e32 v70, 2, v68                               ; 328c8882
	s_and_b32 s53, s49, s53                                     ; 8b353531
	v_and_b32_e32 v68, 3, v68                                   ; 36888883
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v70, v70, s18                                  ; d72c0046 00002546
	v_add_lshl_u32 v76, v70, v87, 2                             ; d647004c 020aaf46
	v_add_lshl_u32 v70, v70, v85, 2                             ; d6470046 020aab46
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v76, v76, v68, 3                             ; d647004c 020e894c
	v_add_lshl_u32 v70, v70, v68, 3                             ; d6470046 020e8946
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[36:37], v35, s[24:27], 0 offen            ; e0540000 80462423
	buffer_load_b64 v[38:39], v31, s[24:27], 0 offen            ; e0540000 8046261f
	buffer_load_b64 v[24:25], v61, s[24:27], 0 offen            ; e0540000 8046183d
	buffer_load_b64 v[26:27], v58, s[24:27], 0 offen            ; e0540000 80461a3a
	buffer_load_b64 v[116:117], v66, s[24:27], 0 offen          ; e0540000 80467442
	buffer_load_b64 v[118:119], v65, s[24:27], 0 offen          ; e0540000 80467641
	buffer_load_b64 v[140:141], v76, s[24:27], 0 offen          ; e0540000 80468c4c
	buffer_load_b64 v[142:143], v70, s[24:27], 0 offen          ; e0540000 80468e46
	ds_load_u16_d16_hi v179, v222 offset:8432                   ; da9c20f0 b30000de
	ds_load_u16_d16 v180, v222 offset:8576                      ; da982180 b40000de
	ds_load_u16_d16_hi v180, v222 offset:8720                   ; da9c2210 b40000de
	ds_load_u16_d16 v181, v222 offset:8864                      ; da9822a0 b50000de
	ds_load_u16_d16_hi v181, v222 offset:9008                   ; da9c2330 b50000de
	ds_load_u16_d16 v182, v222 offset:9152                      ; da9823c0 b60000de
	ds_load_u16_d16_hi v182, v222 offset:9296                   ; da9c2450 b60000de
	ds_load_u16_d16 v183, v222 offset:9440                      ; da9824e0 b70000de
	ds_load_u16_d16_hi v183, v222 offset:9584                   ; da9c2570 b70000de
	s_and_b32 s54, s49, s54                                     ; 8b363631
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[184:191], v[16:23], v[128:135], 0 ; cc4040b8 1a030110
	v_wmma_f32_16x16x16_f16 v[192:199], v[120:127], v[128:135], 0 ; cc4040c0 1a030178
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v128, v28, v203                               ; 3701971c
	v_and_b32_e32 v129, v29, v205                               ; 37039b1d
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v130, v42, v207                               ; 37059f2a
	v_and_b32_e32 v131, v43, v209                               ; 3707a32b
	ds_store_b128 v2, v[128:131] offset:2560                    ; db7c0a00 00008002
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[128:135], v[16:23], v[144:151], 0 ; cc404080 1a032110
	v_wmma_f32_16x16x16_f16 v[16:23], v[120:127], v[144:151], 0 ; cc404010 1a032178
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v120, v44, v211                               ; 36f1a72c
	v_and_b32_e32 v121, v45, v213                               ; 36f3ab2d
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v122, v46, v215                               ; 36f5af2e
	v_and_b32_e32 v123, v47, v217                               ; 36f7b32f
	ds_store_b128 v32, v[120:123] offset:2560                   ; db7c0a00 00007820
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v59, v[48:51] offset:9728                     ; db7c2600 0000303b
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v30, v[52:55] offset:9728                     ; db7c2600 0000341e
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v74, v[88:91] offset:9728                     ; db7c2600 0000584a
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v82, v[92:95] offset:9728                     ; db7c2600 00005c52
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_wmma_f32_16x16x16_f16 v[184:191], v[152:159], v[168:175], v[184:191] ; cc4040b8 1ee35198
	v_wmma_f32_16x16x16_f16 v[192:199], v[160:167], v[168:175], v[192:199] ; cc4040c0 1f0351a0
	v_cndmask_b32_e64 v78, 0, v138, s87                         ; d501004e 015f1480
	ds_load_b64 v[48:49], v221 offset:2560                      ; d9d80a00 300000dd
	ds_load_b64 v[50:51], v221 offset:2568                      ; d9d80a08 320000dd
	ds_load_b64 v[52:53], v221 offset:2576                      ; d9d80a10 340000dd
	ds_load_b64 v[54:55], v221 offset:2584                      ; d9d80a18 360000dd
	ds_load_b64 v[88:89], v221 offset:3840                      ; d9d80f00 580000dd
	ds_load_b64 v[90:91], v221 offset:3848                      ; d9d80f08 5a0000dd
	ds_load_b64 v[92:93], v221 offset:3856                      ; d9d80f10 5c0000dd
	ds_load_b64 v[94:95], v221 offset:3864                      ; d9d80f18 5e0000dd
	ds_load_u16_d16 v120, v223 offset:9728                      ; da982600 780000df
	ds_load_u16_d16_hi v120, v223 offset:9872                   ; da9c2690 780000df
	ds_load_u16_d16 v121, v223 offset:10016                     ; da982720 790000df
	ds_load_u16_d16_hi v121, v223 offset:10160                  ; da9c27b0 790000df
	ds_load_u16_d16 v122, v223 offset:10304                     ; da982840 7a0000df
	ds_load_u16_d16_hi v122, v223 offset:10448                  ; da9c28d0 7a0000df
	ds_load_u16_d16 v123, v223 offset:10592                     ; da982960 7b0000df
	ds_load_u16_d16_hi v123, v223 offset:10736                  ; da9c29f0 7b0000df
	ds_load_u16_d16 v124, v223 offset:10880                     ; da982a80 7c0000df
	ds_load_u16_d16_hi v124, v223 offset:11024                  ; da9c2b10 7c0000df
	ds_load_u16_d16 v125, v223 offset:11168                     ; da982ba0 7d0000df
	ds_load_u16_d16_hi v125, v223 offset:11312                  ; da9c2c30 7d0000df
	ds_load_u16_d16 v126, v223 offset:11456                     ; da982cc0 7e0000df
	ds_load_u16_d16_hi v126, v223 offset:11600                  ; da9c2d50 7e0000df
	ds_load_u16_d16 v127, v223 offset:11744                     ; da982de0 7f0000df
	ds_load_u16_d16_hi v127, v223 offset:11888                  ; da9c2e70 7f0000df
	ds_load_u16_d16 v144, v222 offset:9728                      ; da982600 900000de
	ds_load_u16_d16_hi v144, v222 offset:9872                   ; da9c2690 900000de
	ds_load_u16_d16 v145, v222 offset:10016                     ; da982720 910000de
	ds_load_u16_d16_hi v145, v222 offset:10160                  ; da9c27b0 910000de
	ds_load_u16_d16 v146, v222 offset:10304                     ; da982840 920000de
	ds_load_u16_d16_hi v146, v222 offset:10448                  ; da9c28d0 920000de
	ds_load_u16_d16 v147, v222 offset:10592                     ; da982960 930000de
	ds_load_u16_d16_hi v147, v222 offset:10736                  ; da9c29f0 930000de
	ds_load_u16_d16 v148, v222 offset:10880                     ; da982a80 940000de
	ds_load_u16_d16_hi v148, v222 offset:11024                  ; da9c2b10 940000de
	ds_load_u16_d16 v149, v222 offset:11168                     ; da982ba0 950000de
	ds_load_u16_d16_hi v149, v222 offset:11312                  ; da9c2c30 950000de
	ds_load_u16_d16 v150, v222 offset:11456                     ; da982cc0 960000de
	ds_load_u16_d16_hi v150, v222 offset:11600                  ; da9c2d50 960000de
	ds_load_u16_d16 v151, v222 offset:11744                     ; da982de0 970000de
	ds_load_u16_d16_hi v151, v222 offset:11888                  ; da9c2e70 970000de
	ds_load_b64 v[168:169], v221 offset:2592                    ; d9d80a20 a80000dd
	ds_load_b64 v[170:171], v221 offset:2600                    ; d9d80a28 aa0000dd
	ds_load_b64 v[172:173], v221 offset:2608                    ; d9d80a30 ac0000dd
	ds_load_b64 v[174:175], v221 offset:2616                    ; d9d80a38 ae0000dd
	v_cndmask_b32_e64 v84, 0, v138, s86                         ; d5010054 015b1480
	v_cndmask_b32_e64 v86, 0, v138, s89                         ; d5010056 01671480
	v_cndmask_b32_e64 v98, 0, v138, s88                         ; d5010062 01631480
	v_wmma_f32_16x16x16_f16 v[128:135], v[152:159], v[176:183], v[128:135] ; cc404080 1e036198
	v_wmma_f32_16x16x16_f16 v[16:23], v[160:167], v[176:183], v[16:23] ; cc404010 1c4361a0
	v_lshl_or_b32 v78, v78, 16, v84                             ; d656004e 0551214e
	v_lshl_or_b32 v86, v86, 16, v98                             ; d6560056 05892156
	ds_load_b64 v[152:153], v221 offset:3872                    ; d9d80f20 980000dd
	ds_load_b64 v[154:155], v221 offset:3880                    ; d9d80f28 9a0000dd
	ds_load_b64 v[156:157], v221 offset:3888                    ; d9d80f30 9c0000dd
	ds_load_b64 v[158:159], v221 offset:3896                    ; d9d80f38 9e0000dd
	ds_load_u16_d16 v160, v223 offset:12032                     ; da982f00 a00000df
	ds_load_u16_d16_hi v160, v223 offset:12176                  ; da9c2f90 a00000df
	ds_load_u16_d16 v161, v223 offset:12320                     ; da983020 a10000df
	ds_load_u16_d16_hi v161, v223 offset:12464                  ; da9c30b0 a10000df
	ds_load_u16_d16 v162, v223 offset:12608                     ; da983140 a20000df
	ds_load_u16_d16_hi v162, v223 offset:12752                  ; da9c31d0 a20000df
	ds_load_u16_d16 v163, v223 offset:12896                     ; da983260 a30000df
	ds_load_u16_d16_hi v163, v223 offset:13040                  ; da9c32f0 a30000df
	ds_load_u16_d16 v164, v223 offset:13184                     ; da983380 a40000df
	ds_load_u16_d16_hi v164, v223 offset:13328                  ; da9c3410 a40000df
	ds_load_u16_d16 v165, v223 offset:13472                     ; da9834a0 a50000df
	ds_load_u16_d16_hi v165, v223 offset:13616                  ; da9c3530 a50000df
	ds_load_u16_d16 v166, v223 offset:13760                     ; da9835c0 a60000df
	ds_load_u16_d16_hi v166, v223 offset:13904                  ; da9c3650 a60000df
	ds_load_u16_d16 v167, v223 offset:14048                     ; da9836e0 a70000df
	ds_load_u16_d16_hi v167, v223 offset:14192                  ; da9c3770 a70000df
	ds_load_u16_d16 v176, v222 offset:12032                     ; da982f00 b00000de
	v_cndmask_b32_e64 v99, 0, v138, s93                         ; d5010063 01771480
	v_cndmask_b32_e64 v136, 0, v138, s92                        ; d5010088 01731480
	v_add_nc_u32_e32 v137, 32, v11                              ; 4b1216a0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_and_b32_e32 v139, s15, v137                               ; 3717120f
	v_sub_nc_u32_e32 v139, v137, v139                           ; 4d171789
	v_lshrrev_b32_e32 v137, 6, v137                             ; 33131286
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v178, 2, v139                             ; 31651682
	v_cmp_eq_i32_e64 s57, 0, v137                               ; d4420039 00031280
	v_add_nc_u32_e32 v177, v5, v137                             ; 4b631305
	v_add_nc_u32_e32 v180, 2, v178                              ; 4b696482
	v_add_nc_u32_e32 v179, 1, v178                              ; 4b676481
	v_cmp_gt_u32_e64 s60, s19, v178                             ; d44c003c 00036413
	v_cmp_gt_u32_e64 s56, s9, v177                              ; d44c0038 00036209
	s_and_b32 s56, s56, s28                                     ; 8b381c38
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s56, s56, s57                                     ; 8b383938
	v_cndmask_b32_e64 v183, 0, v139, s56                        ; d50100b7 00e31680
	v_cndmask_b32_e64 v181, 0, v3, s56                          ; d50100b5 00e20680
	v_cndmask_b32_e64 v182, 0, v177, s56                        ; d50100b6 00e36280
	image_load v[28:29], v[181:183], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081cb5
	v_add_nc_u32_e32 v178, 3, v178                              ; 4b656483
	v_cmp_gt_u32_e64 s61, s19, v179                             ; d44c003d 00036613
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_cmp_gt_u32_e64 s63, s19, v178                             ; d44c003f 00036413
	ds_load_u16_d16_hi v176, v222 offset:12176                  ; da9c2f90 b00000de
	ds_load_u16_d16 v177, v222 offset:12320                     ; da983020 b10000de
	ds_load_u16_d16_hi v177, v222 offset:12464                  ; da9c30b0 b10000de
	ds_load_u16_d16 v178, v222 offset:12608                     ; da983140 b20000de
	ds_load_u16_d16_hi v178, v222 offset:12752                  ; da9c31d0 b20000de
	ds_load_u16_d16 v179, v222 offset:12896                     ; da983260 b30000de
	ds_load_u16_d16_hi v179, v222 offset:13040                  ; da9c32f0 b30000de
	v_cmp_gt_u32_e64 s62, s19, v180                             ; d44c003e 00036813
	s_and_b32 s60, s56, s60                                     ; 8b3c3c38
	v_add_nc_u32_e32 v200, 33, v11                              ; 4b9016a1
	s_and_b32 s61, s56, s61                                     ; 8b3d3d38
	s_and_b32 s62, s56, s62                                     ; 8b3e3e38
	s_and_b32 s63, s56, s63                                     ; 8b3f3f38
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_and_b32_e32 v201, s15, v200                               ; 3793900f
	v_sub_nc_u32_e32 v201, v200, v201                           ; 4d9393c8
	v_lshrrev_b32_e32 v200, 6, v200                             ; 33919086
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v203, 2, v201                             ; 31979282
	v_cmp_eq_i32_e64 s65, 0, v200                               ; d4420041 00039080
	v_add_nc_u32_e32 v202, v5, v200                             ; 4b959105
	v_cmp_gt_u32_e64 s66, s19, v203                             ; d44c0042 00039613
	v_add_nc_u32_e32 v205, 2, v203                              ; 4b9b9682
	v_add_nc_u32_e32 v204, 1, v203                              ; 4b999681
	v_cmp_gt_u32_e64 s64, s9, v202                              ; d44c0040 00039409
	s_and_b32 s64, s64, s28                                     ; 8b401c40
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s64, s64, s65                                     ; 8b404140
	v_cndmask_b32_e64 v208, 0, v201, s64                        ; d50100d0 01039280
	v_cndmask_b32_e64 v206, 0, v3, s64                          ; d50100ce 01020680
	v_cndmask_b32_e64 v207, 0, v202, s64                        ; d50100cf 01039480
	image_load v[42:43], v[206:208], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082ace
	ds_load_u16_d16 v180, v222 offset:13184                     ; da983380 b40000de
	ds_load_u16_d16_hi v180, v222 offset:13328                  ; da9c3410 b40000de
	ds_load_u16_d16 v181, v222 offset:13472                     ; da9834a0 b50000de
	ds_load_u16_d16_hi v181, v222 offset:13616                  ; da9c3530 b50000de
	ds_load_u16_d16 v182, v222 offset:13760                     ; da9835c0 b60000de
	ds_load_u16_d16_hi v182, v222 offset:13904                  ; da9c3650 b60000de
	ds_load_u16_d16 v183, v222 offset:14048                     ; da9836e0 b70000de
	v_add_nc_u32_e32 v203, 3, v203                              ; 4b979683
	v_cmp_gt_u32_e64 s68, s19, v205                             ; d44c0044 00039a13
	v_cmp_gt_u32_e64 s67, s19, v204                             ; d44c0043 00039813
	s_and_b32 s66, s64, s66                                     ; 8b424240
	v_add_nc_u32_e32 v209, 32, v40                              ; 4ba250a0
	v_cmp_gt_u32_e64 s69, s19, v203                             ; d44c0045 00039613
	s_and_b32 s67, s64, s67                                     ; 8b434340
	s_and_b32 s68, s64, s68                                     ; 8b444440
	v_and_b32_e32 v210, s15, v209                               ; 37a5a20f
	s_and_b32 s69, s64, s69                                     ; 8b454540
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v210, v209, v210                           ; 4da5a5d1
	v_lshrrev_b32_e32 v209, 6, v209                             ; 33a3a286
	v_lshlrev_b32_e32 v212, 2, v210                             ; 31a9a482
	v_cmp_eq_i32_e64 s71, 0, v209                               ; d4420047 0003a280
	v_add_nc_u32_e32 v211, v34, v209                            ; 4ba7a322
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d3
	v_add_nc_u32_e32 v213, 1, v212                              ; 4baba881
	v_cmp_gt_u32_e64 s72, s19, v212                             ; d44c0048 0003a813
	v_add_nc_u32_e32 v214, 2, v212                              ; 4bada882
	v_cmp_gt_u32_e64 s70, s9, v211                              ; d44c0046 0003a609
	s_and_b32 s70, s70, vcc_lo                                  ; 8b466a46
	s_and_b32 s70, s70, s71                                     ; 8b464746
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v217, 0, v210, s70                        ; d50100d9 011ba480
	v_cndmask_b32_e64 v215, 0, v33, s70                         ; d50100d7 011a4280
	v_cndmask_b32_e64 v216, 0, v211, s70                        ; d50100d8 011ba680
	image_load v[44:45], v[215:217], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082cd7
	ds_load_u16_d16_hi v183, v222 offset:14192                  ; da9c3770 b70000de
	v_add_nc_u32_e32 v212, 3, v212                              ; 4ba9a883
	v_add_nc_u32_e32 v226, 33, v40                              ; 4bc450a1
	v_cmp_gt_u32_e64 s73, s19, v213                             ; d44c0049 0003aa13
	v_cmp_gt_u32_e64 s74, s19, v214                             ; d44c004a 0003ac13
	s_and_b32 s72, s70, s72                                     ; 8b484846
	v_lshl_or_b32 v99, v99, 16, v136                            ; d6560063 06212163
	v_cndmask_b32_e64 v218, 0, v138, s95                        ; d50100da 017f1480
	v_cndmask_b32_e64 v224, 0, v138, s94                        ; d50100e0 017b1480
	v_cmp_gt_u32_e64 s75, s19, v212                             ; d44c004b 0003a813
	v_cndmask_b32_e64 v225, 0, v138, s99                        ; d50100e1 018f1480
	v_and_b32_e32 v227, s15, v226                               ; 37c7c40f
	s_and_b32 s73, s70, s73                                     ; 8b494946
	s_and_b32 s74, s70, s74                                     ; 8b4a4a46
	v_lshl_or_b32 v218, v218, 16, v224                          ; d65600da 078121da
	s_and_b32 s75, s70, s75                                     ; 8b4b4b46
	v_sub_nc_u32_e32 v227, v226, v227                           ; 4dc7c7e2
	v_lshrrev_b32_e32 v226, 6, v226                             ; 33c5c486
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v229, 2, v227                             ; 31cbc682
	v_add_nc_u32_e32 v228, v34, v226                            ; 4bc9c522
	v_cmp_eq_i32_e64 s77, 0, v226                               ; d442004d 0003c480
	v_add_nc_u32_e32 v230, 1, v229                              ; 4bcdca81
	v_cmp_gt_u32_e64 s78, s19, v229                             ; d44c004e 0003ca13
	v_add_nc_u32_e32 v231, 2, v229                              ; 4bcfca82
	v_cmp_gt_u32_e64 s76, s9, v228                              ; d44c004c 0003c809
	s_and_b32 s76, s76, vcc_lo                                  ; 8b4c6a4c
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s76, s76, s77                                     ; 8b4c4d4c
	v_cndmask_b32_e64 v232, 0, v33, s76                         ; d50100e8 01324280
	v_cndmask_b32_e64 v233, 0, v228, s76                        ; d50100e9 0133c880
	v_cndmask_b32_e64 v234, 0, v227, s76                        ; d50100ea 0133c680
	image_load v[46:47], v[232:234], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082ee8
	v_add_nc_u32_e32 v229, 3, v229                              ; 4bcbca83
	v_add_nc_u32_e32 v236, s58, v60                             ; 4bd8783a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v237, 2, v236                             ; 33dbd882
	v_cmp_gt_u32_e64 s79, s19, v230                             ; d44c004f 0003cc13
	v_and_b32_e32 v236, 3, v236                                 ; 37d9d883
	v_mul_lo_u32 v237, v237, s18                                ; d72c00ed 000025ed
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v238, v237, v64, 2                           ; d64700ee 020a81ed
	v_add_lshl_u32 v237, v237, v62, 2                           ; d64700ed 020a7ded
	v_add_lshl_u32 v238, v238, v236, 3                          ; d64700ee 020fd9ee
	v_add_lshl_u32 v237, v237, v236, 3                          ; d64700ed 020fd9ed
	v_cmp_gt_u32_e64 s80, s19, v231                             ; d44c0050 0003ce13
	v_add_nc_u32_e32 v239, s58, v67                             ; 4bde863a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v240, 2, v239                             ; 33e1de82
	v_cndmask_b32_e64 v235, 0, v138, s98                        ; d50100eb 018b1480
	v_and_b32_e32 v239, 3, v239                                 ; 37dfde83
	v_mul_lo_u32 v240, v240, s18                                ; d72c00f0 000025f0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v241, v240, v71, 2                           ; d64700f1 020a8ff0
	v_add_lshl_u32 v240, v240, v69, 2                           ; d64700f0 020a8bf0
	v_add_lshl_u32 v241, v241, v239, 3                          ; d64700f1 020fdff1
	v_add_lshl_u32 v240, v240, v239, 3                          ; d64700f0 020fdff0
	s_and_b32 s78, s76, s78                                     ; 8b4e4e4c
	v_add_nc_u32_e32 v242, s58, v75                             ; 4be4963a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v243, 2, v242                             ; 33e7e482
	v_cmp_gt_u32_e64 s81, s19, v229                             ; d44c0051 0003ca13
	v_and_b32_e32 v242, 3, v242                                 ; 37e5e483
	v_mul_lo_u32 v243, v243, s18                                ; d72c00f3 000025f3
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v244, v243, v79, 2                           ; d64700f4 020a9ff3
	v_add_lshl_u32 v243, v243, v77, 2                           ; d64700f3 020a9bf3
	v_add_lshl_u32 v244, v244, v242, 3                          ; d64700f4 020fe5f4
	v_add_lshl_u32 v243, v243, v242, 3                          ; d64700f3 020fe5f3
	s_and_b32 s79, s76, s79                                     ; 8b4f4f4c
	v_add_nc_u32_e32 v245, s58, v83                             ; 4beaa63a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_lshrrev_b32_e32 v246, 2, v245                             ; 33edea82
	s_and_b32 s80, s76, s80                                     ; 8b50504c
	v_and_b32_e32 v245, 3, v245                                 ; 37ebea83
	v_mul_lo_u32 v246, v246, s18                                ; d72c00f6 000025f6
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v247, v246, v87, 2                           ; d64700f7 020aaff6
	v_add_lshl_u32 v246, v246, v85, 2                           ; d64700f6 020aabf6
	v_add_lshl_u32 v247, v247, v245, 3                          ; d64700f7 020febf7
	v_add_lshl_u32 v246, v246, v245, 3                          ; d64700f6 020febf6
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[200:201], v238, s[24:27], 0 offen         ; e0540000 8046c8ee
	buffer_load_b64 v[202:203], v237, s[24:27], 0 offen         ; e0540000 8046caed
	buffer_load_b64 v[204:205], v241, s[24:27], 0 offen         ; e0540000 8046ccf1
	buffer_load_b64 v[206:207], v240, s[24:27], 0 offen         ; e0540000 8046cef0
	buffer_load_b64 v[208:209], v244, s[24:27], 0 offen         ; e0540000 8046d0f4
	buffer_load_b64 v[210:211], v243, s[24:27], 0 offen         ; e0540000 8046d2f3
	buffer_load_b64 v[212:213], v247, s[24:27], 0 offen         ; e0540000 8046d4f7
	buffer_load_b64 v[214:215], v246, s[24:27], 0 offen         ; e0540000 8046d6f6
	s_and_b32 s81, s76, s81                                     ; 8b51514c
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[184:191], v[48:55], v[120:127], v[184:191] ; cc4040b8 1ee2f130
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[48:55], v[144:151], v[128:135] ; cc404080 1e032130
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v48, v56, v78                                 ; 36609d38
	v_and_b32_e32 v49, v57, v86                                 ; 3662ad39
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v50, v72, v99                                 ; 3664c748
	v_and_b32_e32 v51, v73, v218                                ; 3667b549
	v_lshl_or_b32 v225, v225, 16, v235                          ; d65600e1 07ad21e1
	v_cndmask_b32_e64 v248, 0, v138, s101                       ; d50100f8 01971480
	v_cndmask_b32_e64 v249, 0, v138, s100                       ; d50100f9 01931480
	v_cndmask_b32_e64 v250, 0, v138, s105                       ; d50100fa 01a71480
	v_cndmask_b32_e64 v251, 0, v138, s104                       ; d50100fb 01a31480
	v_cndmask_b32_e64 v252, 0, v138, s0                         ; d50100fc 00031480
	v_cndmask_b32_e64 v253, 0, v138, vcc_hi                     ; d50100fd 01af1480
	v_wmma_f32_16x16x16_f16 v[192:199], v[88:95], v[120:127], v[192:199] ; cc4040c0 1f02f158
	v_wmma_f32_16x16x16_f16 v[16:23], v[88:95], v[144:151], v[16:23] ; cc404010 1c432158
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[184:191], v[168:175], v[160:167], v[184:191] ; cc4040b8 1ee341a8
	v_lshl_or_b32 v248, v248, 16, v249                          ; d65600f8 07e521f8
	v_lshl_or_b32 v250, v250, 16, v251                          ; d65600fa 07ed21fa
	v_lshl_or_b32 v252, v252, 16, v253                          ; d65600fc 07f521fc
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[128:135], v[168:175], v[176:183], v[128:135] ; cc404080 1e0361a8
	v_wmma_f32_16x16x16_f16 v[192:199], v[152:159], v[160:167], v[192:199] ; cc4040c0 1f034198
	v_wmma_f32_16x16x16_f16 v[16:23], v[152:159], v[176:183], v[16:23] ; cc404010 1c436198
	ds_store_b128 v2, v[48:51]                                  ; db7c0000 00003002
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v48, v80, v225                                ; 3661c350
	v_and_b32_e32 v49, v81, v248                                ; 3663f151
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v50, v96, v250                                ; 3665f560
	v_and_b32_e32 v51, v97, v252                                ; 3667f961
	ds_store_b128 v32, v[48:51]                                 ; db7c0000 00003020
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v59, v[100:103] offset:5120                   ; db7c1400 0000643b
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v30, v[104:107] offset:5120                   ; db7c1400 0000681e
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v74, v[108:111] offset:5120                   ; db7c1400 00006c4a
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v82, v[112:115] offset:5120                   ; db7c1400 00007052
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[48:49], v221                                  ; d9d80000 300000dd
	ds_load_b64 v[50:51], v221 offset:8                         ; d9d80008 320000dd
	ds_load_b64 v[52:53], v221 offset:16                        ; d9d80010 340000dd
	ds_load_b64 v[54:55], v221 offset:24                        ; d9d80018 360000dd
	ds_load_b64 v[88:89], v221 offset:1280                      ; d9d80500 580000dd
	ds_load_b64 v[90:91], v221 offset:1288                      ; d9d80508 5a0000dd
	ds_load_b64 v[92:93], v221 offset:1296                      ; d9d80510 5c0000dd
	ds_load_b64 v[94:95], v221 offset:1304                      ; d9d80518 5e0000dd
	ds_load_u16_d16 v96, v223 offset:5120                       ; da981400 600000df
	ds_load_u16_d16_hi v96, v223 offset:5264                    ; da9c1490 600000df
	ds_load_u16_d16 v97, v223 offset:5408                       ; da981520 610000df
	ds_load_u16_d16_hi v97, v223 offset:5552                    ; da9c15b0 610000df
	ds_load_u16_d16 v98, v223 offset:5696                       ; da981640 620000df
	ds_load_u16_d16_hi v98, v223 offset:5840                    ; da9c16d0 620000df
	ds_load_u16_d16 v99, v223 offset:5984                       ; da981760 630000df
	ds_load_u16_d16_hi v99, v223 offset:6128                    ; da9c17f0 630000df
	ds_load_u16_d16 v100, v223 offset:6272                      ; da981880 640000df
	ds_load_u16_d16_hi v100, v223 offset:6416                   ; da9c1910 640000df
	ds_load_u16_d16 v101, v223 offset:6560                      ; da9819a0 650000df
	ds_load_u16_d16_hi v101, v223 offset:6704                   ; da9c1a30 650000df
	ds_load_u16_d16 v102, v223 offset:6848                      ; da981ac0 660000df
	ds_load_u16_d16_hi v102, v223 offset:6992                   ; da9c1b50 660000df
	ds_load_u16_d16 v103, v223 offset:7136                      ; da981be0 670000df
	ds_load_u16_d16_hi v103, v223 offset:7280                   ; da9c1c70 670000df
	ds_load_u16_d16 v104, v222 offset:5120                      ; da981400 680000de
	ds_load_u16_d16_hi v104, v222 offset:5264                   ; da9c1490 680000de
	ds_load_u16_d16 v105, v222 offset:5408                      ; da981520 690000de
	ds_load_u16_d16_hi v105, v222 offset:5552                   ; da9c15b0 690000de
	ds_load_u16_d16 v106, v222 offset:5696                      ; da981640 6a0000de
	ds_load_u16_d16_hi v106, v222 offset:5840                   ; da9c16d0 6a0000de
	ds_load_u16_d16 v107, v222 offset:5984                      ; da981760 6b0000de
	ds_load_u16_d16_hi v107, v222 offset:6128                   ; da9c17f0 6b0000de
	ds_load_u16_d16 v108, v222 offset:6272                      ; da981880 6c0000de
	ds_load_u16_d16_hi v108, v222 offset:6416                   ; da9c1910 6c0000de
	ds_load_u16_d16 v109, v222 offset:6560                      ; da9819a0 6d0000de
	ds_load_u16_d16_hi v109, v222 offset:6704                   ; da9c1a30 6d0000de
	ds_load_u16_d16 v110, v222 offset:6848                      ; da981ac0 6e0000de
	ds_load_u16_d16_hi v110, v222 offset:6992                   ; da9c1b50 6e0000de
	ds_load_u16_d16 v111, v222 offset:7136                      ; da981be0 6f0000de
	ds_load_u16_d16_hi v111, v222 offset:7280                   ; da9c1c70 6f0000de
	ds_load_b64 v[120:121], v221 offset:32                      ; d9d80020 780000dd
	ds_load_b64 v[122:123], v221 offset:40                      ; d9d80028 7a0000dd
	ds_load_b64 v[124:125], v221 offset:48                      ; d9d80030 7c0000dd
	ds_load_b64 v[126:127], v221 offset:56                      ; d9d80038 7e0000dd
	ds_load_b64 v[144:145], v221 offset:1312                    ; d9d80520 900000dd
	ds_load_b64 v[146:147], v221 offset:1320                    ; d9d80528 920000dd
	ds_load_b64 v[148:149], v221 offset:1328                    ; d9d80530 940000dd
	ds_load_b64 v[150:151], v221 offset:1336                    ; d9d80538 960000dd
	ds_load_u16_d16 v152, v223 offset:7424                      ; da981d00 980000df
	ds_load_u16_d16_hi v152, v223 offset:7568                   ; da9c1d90 980000df
	ds_load_u16_d16 v153, v223 offset:7712                      ; da981e20 990000df
	ds_load_u16_d16_hi v153, v223 offset:7856                   ; da9c1eb0 990000df
	ds_load_u16_d16 v154, v223 offset:8000                      ; da981f40 9a0000df
	ds_load_u16_d16_hi v154, v223 offset:8144                   ; da9c1fd0 9a0000df
	ds_load_u16_d16 v155, v223 offset:8288                      ; da982060 9b0000df
	ds_load_u16_d16_hi v155, v223 offset:8432                   ; da9c20f0 9b0000df
	ds_load_u16_d16 v156, v223 offset:8576                      ; da982180 9c0000df
	ds_load_u16_d16_hi v156, v223 offset:8720                   ; da9c2210 9c0000df
	ds_load_u16_d16 v157, v223 offset:8864                      ; da9822a0 9d0000df
	ds_load_u16_d16_hi v157, v223 offset:9008                   ; da9c2330 9d0000df
	ds_load_u16_d16 v158, v223 offset:9152                      ; da9823c0 9e0000df
	ds_load_u16_d16_hi v158, v223 offset:9296                   ; da9c2450 9e0000df
	ds_load_u16_d16 v159, v223 offset:9440                      ; da9824e0 9f0000df
	ds_load_u16_d16_hi v159, v223 offset:9584                   ; da9c2570 9f0000df
	ds_load_u16_d16 v160, v222 offset:7424                      ; da981d00 a00000de
	ds_load_u16_d16_hi v160, v222 offset:7568                   ; da9c1d90 a00000de
	ds_load_u16_d16 v161, v222 offset:7712                      ; da981e20 a10000de
	ds_load_u16_d16_hi v161, v222 offset:7856                   ; da9c1eb0 a10000de
	ds_load_u16_d16 v162, v222 offset:8000                      ; da981f40 a20000de
	ds_load_u16_d16_hi v162, v222 offset:8144                   ; da9c1fd0 a20000de
	ds_load_u16_d16 v163, v222 offset:8288                      ; da982060 a30000de
	ds_load_u16_d16_hi v163, v222 offset:8432                   ; da9c20f0 a30000de
	ds_load_u16_d16 v164, v222 offset:8576                      ; da982180 a40000de
	v_cndmask_b32_e64 v254, 0, v138, s21                        ; d50100fe 00571480
	v_add_nc_u32_e32 v255, 40, v11                              ; 4bfe16a8
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_and_b32_e32 v1, s15, v255                                 ; 3603fe0f
	v_sub_nc_u32_e32 v1, v255, v1                               ; 4c0203ff
	v_lshrrev_b32_e32 v255, 6, v255                             ; 33fffe86
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v10, 2, v1                                ; 30140282
	v_add_nc_u32_e32 v4, v5, v255                               ; 4a09ff05
	v_cmp_eq_i32_e64 s83, 0, v255                               ; d4420053 0003fe80
	v_add_nc_u32_e32 v31, 1, v10                                ; 4a3e1481
	v_cmp_gt_u32_e64 s84, s19, v10                              ; d44c0054 00021413
	v_add_nc_u32_e32 v35, 2, v10                                ; 4a461482
	v_cmp_gt_u32_e64 s82, s9, v4                                ; d44c0052 00020809
	s_and_b32 s82, s82, s28                                     ; 8b521c52
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s82, s82, s83                                     ; 8b525352
	v_cndmask_b32_e64 v58, 0, v1, s82                           ; d501003a 014a0280
	v_cndmask_b32_e64 v56, 0, v3, s82                           ; d5010038 014a0680
	v_cndmask_b32_e64 v57, 0, v4, s82                           ; d5010039 014a0880
	image_load v[56:57], v[56:58], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00083838
	ds_load_u16_d16_hi v164, v222 offset:8720                   ; da9c2210 a40000de
	ds_load_u16_d16 v165, v222 offset:8864                      ; da9822a0 a50000de
	ds_load_u16_d16_hi v165, v222 offset:9008                   ; da9c2330 a50000de
	ds_load_u16_d16 v166, v222 offset:9152                      ; da9823c0 a60000de
	v_add_nc_u32_e32 v10, 3, v10                                ; 4a141483
	v_cndmask_b32_e64 v61, 0, v138, s20                         ; d501003d 00531480
	v_cmp_gt_u32_e64 s85, s19, v31                              ; d44c0055 00023e13
	v_cmp_gt_u32_e64 s86, s19, v35                              ; d44c0056 00024613
	s_and_b32 s84, s82, s84                                     ; 8b545452
	v_add_nc_u32_e32 v65, 41, v11                               ; 4a8216a9
	v_cndmask_b32_e64 v63, 0, v138, s23                         ; d501003f 005f1480
	v_cmp_gt_u32_e64 s87, s19, v10                              ; d44c0057 00021413
	v_lshl_or_b32 v254, v254, 16, v61                           ; d65600fe 04f521fe
	s_and_b32 s85, s82, s85                                     ; 8b555552
	s_and_b32 s86, s82, s86                                     ; 8b565652
	v_and_b32_e32 v66, s15, v65                                 ; 3684820f
	s_and_b32 s87, s82, s87                                     ; 8b575752
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v66, v65, v66                              ; 4c848541
	v_lshrrev_b32_e32 v65, 6, v65                               ; 32828286
	v_lshlrev_b32_e32 v70, 2, v66                               ; 308c8482
	v_add_nc_u32_e32 v68, v5, v65                               ; 4a888305
	v_cmp_eq_i32_e64 s89, 0, v65                                ; d4420059 00028280
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870243
	v_add_nc_u32_e32 v72, 1, v70                                ; 4a908c81
	v_add_nc_u32_e32 v73, 2, v70                                ; 4a928c82
	v_cmp_gt_u32_e64 s90, s19, v70                              ; d44c005a 00028c13
	v_cmp_gt_u32_e64 s88, s9, v68                               ; d44c0058 00028809
	v_cmp_gt_u32_e64 s91, s19, v72                              ; d44c005b 00029013
	v_cmp_gt_u32_e64 s92, s19, v73                              ; d44c005c 00029213
	s_and_b32 s88, s88, s28                                     ; 8b581c58
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s88, s88, s89                                     ; 8b585958
	v_cndmask_b32_e64 v112, 0, v3, s88                          ; d5010070 01620680
	v_cndmask_b32_e64 v114, 0, v66, s88                         ; d5010072 01628480
	v_cndmask_b32_e64 v113, 0, v68, s88                         ; d5010071 01628880
	image_load v[72:73], v[112:114], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00084870
	ds_load_u16_d16_hi v166, v222 offset:9296                   ; da9c2450 a60000de
	ds_load_u16_d16 v167, v222 offset:9440                      ; da9824e0 a70000de
	v_add_nc_u32_e32 v70, 3, v70                                ; 4a8c8c83
	v_cndmask_b32_e64 v115, 0, v138, s22                        ; d5010073 005b1480
	v_cndmask_b32_e64 v136, 0, v138, s40                        ; d5010088 00a31480
	v_cndmask_b32_e64 v137, 0, v138, s31                        ; d5010089 007f1480
	s_and_b32 s90, s88, s90                                     ; 8b5a5a58
	s_and_b32 s91, s88, s91                                     ; 8b5b5b58
	s_and_b32 s92, s88, s92                                     ; 8b5c5c58
	v_add_nc_u32_e32 v139, 40, v40                              ; 4b1650a8
	v_cmp_gt_u32_e64 s93, s19, v70                              ; d44c005d 00028c13
	v_lshl_or_b32 v63, v63, 16, v115                            ; d656003f 05cd213f
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a3
	v_and_b32_e32 v168, s15, v139                               ; 3751160f
	s_and_b32 s93, s88, s93                                     ; 8b5d5d58
	v_sub_nc_u32_e32 v168, v139, v168                           ; 4d51518b
	v_lshrrev_b32_e32 v139, 6, v139                             ; 33171686
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v170, 2, v168                             ; 31555082
	v_add_nc_u32_e32 v169, v34, v139                            ; 4b531722
	v_cmp_eq_i32_e64 s95, 0, v139                               ; d442005f 00031680
	v_cmp_gt_u32_e64 s96, s19, v170                             ; d44c0060 00035413
	v_add_nc_u32_e32 v171, 1, v170                              ; 4b575481
	v_add_nc_u32_e32 v172, 2, v170                              ; 4b595482
	v_cmp_gt_u32_e64 s94, s9, v169                              ; d44c005e 00035209
	s_and_b32 s94, s94, vcc_lo                                  ; 8b5e6a5e
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s94, s94, s95                                     ; 8b5e5f5e
	v_cndmask_b32_e64 v175, 0, v168, s94                        ; d50100af 017b5080
	v_cndmask_b32_e64 v173, 0, v33, s94                         ; d50100ad 017a4280
	v_cndmask_b32_e64 v174, 0, v169, s94                        ; d50100ae 017b5280
	image_load v[80:81], v[173:175], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000850ad
	ds_load_u16_d16_hi v167, v222 offset:9584                   ; da9c2570 a70000de
	v_add_nc_u32_e32 v170, 3, v170                              ; 4b555483
	v_add_nc_u32_e32 v179, 41, v40                              ; 4b6650a9
	v_cmp_gt_u32_e64 s97, s19, v171                             ; d44c0061 00035613
	v_cmp_gt_u32_e64 s98, s19, v172                             ; d44c0062 00035813
	s_and_b32 s96, s94, s96                                     ; 8b60605e
	v_lshl_or_b32 v136, v136, 16, v137                          ; d6560088 06252188
	v_cndmask_b32_e64 v176, 0, v138, s42                        ; d50100b0 00ab1480
	v_cndmask_b32_e64 v177, 0, v138, s41                        ; d50100b1 00a71480
	v_cmp_gt_u32_e64 s99, s19, v170                             ; d44c0063 00035413
	v_cndmask_b32_e64 v178, 0, v138, s46                        ; d50100b2 00bb1480
	v_and_b32_e32 v180, s15, v179                               ; 3769660f
	s_and_b32 s97, s94, s97                                     ; 8b61615e
	s_and_b32 s98, s94, s98                                     ; 8b62625e
	v_lshl_or_b32 v176, v176, 16, v177                          ; d65600b0 06c521b0
	s_and_b32 s99, s94, s99                                     ; 8b63635e
	v_sub_nc_u32_e32 v180, v179, v180                           ; 4d6969b3
	v_lshrrev_b32_e32 v179, 6, v179                             ; 33676686
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v182, 2, v180                             ; 316d6882
	v_add_nc_u32_e32 v181, v34, v179                            ; 4b6b6722
	v_cmp_eq_i32_e64 s101, 0, v179                              ; d4420065 00036680
	v_cmp_gt_u32_e64 s102, s19, v182                            ; d44c0066 00036c13
	v_add_nc_u32_e32 v183, 1, v182                              ; 4b6f6c81
	v_add_nc_u32_e32 v216, 2, v182                              ; 4bb16c82
	v_cmp_gt_u32_e64 s100, s9, v181                             ; d44c0064 00036a09
	s_and_b32 s100, s100, vcc_lo                                ; 8b646a64
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s100, s100, s101                                  ; 8b646564
	v_cndmask_b32_e64 v226, 0, v180, s100                       ; d50100e2 01936880
	v_cndmask_b32_e64 v224, 0, v33, s100                        ; d50100e0 01924280
	v_cndmask_b32_e64 v225, 0, v181, s100                       ; d50100e1 01936a80
	image_load v[112:113], v[224:226], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000870e0
	v_add_nc_u32_e32 v182, 3, v182                              ; 4b6d6c83
	s_movk_i32 vcc_hi, 0xa0                                     ; b06b00a0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	v_add_nc_u32_e32 v228, vcc_hi, v60                          ; 4bc8786b
	v_lshrrev_b32_e32 v229, 2, v228                             ; 33cbc882
	v_cmp_gt_u32_e64 s103, s19, v183                            ; d44c0067 00036e13
	v_and_b32_e32 v228, 3, v228                                 ; 37c9c883
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_mul_lo_u32 v229, v229, s18                                ; d72c00e5 000025e5
	v_add_lshl_u32 v230, v229, v64, 2                           ; d64700e6 020a81e5
	v_add_lshl_u32 v229, v229, v62, 2                           ; d64700e5 020a7de5
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c2
	v_add_lshl_u32 v230, v230, v228, 3                          ; d64700e6 020fc9e6
	v_add_lshl_u32 v229, v229, v228, 3                          ; d64700e5 020fc9e5
	v_cmp_gt_u32_e64 s104, s19, v216                            ; d44c0068 0003b013
	v_add_nc_u32_e32 v231, vcc_hi, v67                          ; 4bce866b
	v_lshrrev_b32_e32 v232, 2, v231                             ; 33d1ce82
	s_and_b32 s102, s100, s102                                  ; 8b666664
	v_and_b32_e32 v231, 3, v231                                 ; 37cfce83
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v232, v232, s18                                ; d72c00e8 000025e8
	v_add_lshl_u32 v233, v232, v71, 2                           ; d64700e9 020a8fe8
	v_add_lshl_u32 v232, v232, v69, 2                           ; d64700e8 020a8be8
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c2
	v_add_lshl_u32 v233, v233, v231, 3                          ; d64700e9 020fcfe9
	v_add_lshl_u32 v232, v232, v231, 3                          ; d64700e8 020fcfe8
	v_cndmask_b32_e64 v227, 0, v138, s45                        ; d50100e3 00b71480
	v_add_nc_u32_e32 v234, vcc_hi, v75                          ; 4bd4966b
	v_lshrrev_b32_e32 v235, 2, v234                             ; 33d7d482
	v_cmp_gt_u32_e64 s105, s19, v182                            ; d44c0069 00036c13
	v_and_b32_e32 v234, 3, v234                                 ; 37d5d483
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_mul_lo_u32 v235, v235, s18                                ; d72c00eb 000025eb
	v_add_lshl_u32 v236, v235, v79, 2                           ; d64700ec 020a9feb
	v_add_lshl_u32 v235, v235, v77, 2                           ; d64700eb 020a9beb
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c2
	v_add_lshl_u32 v236, v236, v234, 3                          ; d64700ec 020fd5ec
	v_add_lshl_u32 v235, v235, v234, 3                          ; d64700eb 020fd5eb
	s_and_b32 s103, s100, s103                                  ; 8b676764
	v_add_nc_u32_e32 v237, vcc_hi, v83                          ; 4bdaa66b
	v_lshrrev_b32_e32 v238, 2, v237                             ; 33ddda82
	s_and_b32 s104, s100, s104                                  ; 8b686864
	v_and_b32_e32 v237, 3, v237                                 ; 37dbda83
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v238, v238, s18                                ; d72c00ee 000025ee
	v_add_lshl_u32 v239, v238, v87, 2                           ; d64700ef 020aafee
	v_add_lshl_u32 v238, v238, v85, 2                           ; d64700ee 020aabee
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v239, v239, v237, 3                          ; d64700ef 020fdbef
	v_add_lshl_u32 v238, v238, v237, 3                          ; d64700ee 020fdbee
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[168:169], v230, s[24:27], 0 offen         ; e0540000 8046a8e6
	buffer_load_b64 v[170:171], v229, s[24:27], 0 offen         ; e0540000 8046aae5
	buffer_load_b64 v[172:173], v233, s[24:27], 0 offen         ; e0540000 8046ace9
	buffer_load_b64 v[174:175], v232, s[24:27], 0 offen         ; e0540000 8046aee8
	buffer_load_b64 v[180:181], v236, s[24:27], 0 offen         ; e0540000 8046b4ec
	buffer_load_b64 v[182:183], v235, s[24:27], 0 offen         ; e0540000 8046b6eb
	buffer_load_b64 v[228:229], v239, s[24:27], 0 offen         ; e0540000 8046e4ef
	buffer_load_b64 v[230:231], v238, s[24:27], 0 offen         ; e0540000 8046e6ee
	s_and_b32 s105, s100, s105                                  ; 8b696964
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[184:191], v[48:55], v[96:103], v[184:191] ; cc4040b8 1ee2c130
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[48:55], v[104:111], v[128:135] ; cc404080 1e02d130
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v48, v6, v254                                 ; 3661fd06
	v_and_b32_e32 v49, v7, v63                                  ; 36627f07
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v50, v8, v136                                 ; 36651108
	v_and_b32_e32 v51, v9, v176                                 ; 36676109
	v_lshl_or_b32 v178, v178, 16, v227                          ; d65600b2 078d21b2
	v_cndmask_b32_e64 v240, 0, v138, s48                        ; d50100f0 00c31480
	v_cndmask_b32_e64 v241, 0, v138, s47                        ; d50100f1 00bf1480
	v_cndmask_b32_e64 v242, 0, v138, s52                        ; d50100f2 00d31480
	v_cndmask_b32_e64 v243, 0, v138, s51                        ; d50100f3 00cf1480
	v_cndmask_b32_e64 v244, 0, v138, s54                        ; d50100f4 00db1480
	v_cndmask_b32_e64 v245, 0, v138, s53                        ; d50100f5 00d71480
	v_wmma_f32_16x16x16_f16 v[192:199], v[88:95], v[96:103], v[192:199] ; cc4040c0 1f02c158
	v_wmma_f32_16x16x16_f16 v[16:23], v[88:95], v[104:111], v[16:23] ; cc404010 1c42d158
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[184:191], v[120:127], v[152:159], v[184:191] ; cc4040b8 1ee33178
	v_lshl_or_b32 v240, v240, 16, v241                          ; d65600f0 07c521f0
	v_lshl_or_b32 v242, v242, 16, v243                          ; d65600f2 07cd21f2
	v_lshl_or_b32 v244, v244, 16, v245                          ; d65600f4 07d521f4
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[128:135], v[120:127], v[160:167], v[128:135] ; cc404080 1e034178
	v_wmma_f32_16x16x16_f16 v[192:199], v[144:151], v[152:159], v[192:199] ; cc4040c0 1f033190
	v_wmma_f32_16x16x16_f16 v[16:23], v[144:151], v[160:167], v[16:23] ; cc404010 1c434190
	ds_store_b128 v2, v[48:51] offset:2560                      ; db7c0a00 00003002
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v48, v12, v178                                ; 3661650c
	v_and_b32_e32 v49, v13, v240                                ; 3663e10d
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v50, v14, v242                                ; 3665e50e
	v_and_b32_e32 v51, v15, v244                                ; 3667e90f
	ds_store_b128 v32, v[48:51] offset:2560                     ; db7c0a00 00003020
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v59, v[36:39] offset:9728                     ; db7c2600 0000243b
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v30, v[24:27] offset:9728                     ; db7c2600 0000181e
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v74, v[116:119] offset:9728                   ; db7c2600 0000744a
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v82, v[140:143] offset:9728                   ; db7c2600 00008c52
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[48:49], v221 offset:2560                      ; d9d80a00 300000dd
	ds_load_b64 v[50:51], v221 offset:2568                      ; d9d80a08 320000dd
	ds_load_b64 v[52:53], v221 offset:2576                      ; d9d80a10 340000dd
	ds_load_b64 v[54:55], v221 offset:2584                      ; d9d80a18 360000dd
	ds_load_b64 v[88:89], v221 offset:3840                      ; d9d80f00 580000dd
	ds_load_b64 v[90:91], v221 offset:3848                      ; d9d80f08 5a0000dd
	ds_load_b64 v[92:93], v221 offset:3856                      ; d9d80f10 5c0000dd
	ds_load_b64 v[94:95], v221 offset:3864                      ; d9d80f18 5e0000dd
	ds_load_u16_d16 v96, v223 offset:9728                       ; da982600 600000df
	ds_load_u16_d16_hi v96, v223 offset:9872                    ; da9c2690 600000df
	ds_load_u16_d16 v97, v223 offset:10016                      ; da982720 610000df
	ds_load_u16_d16_hi v97, v223 offset:10160                   ; da9c27b0 610000df
	ds_load_u16_d16 v98, v223 offset:10304                      ; da982840 620000df
	ds_load_u16_d16_hi v98, v223 offset:10448                   ; da9c28d0 620000df
	ds_load_u16_d16 v99, v223 offset:10592                      ; da982960 630000df
	ds_load_u16_d16_hi v99, v223 offset:10736                   ; da9c29f0 630000df
	ds_load_u16_d16 v100, v223 offset:10880                     ; da982a80 640000df
	ds_load_u16_d16_hi v100, v223 offset:11024                  ; da9c2b10 640000df
	ds_load_u16_d16 v101, v223 offset:11168                     ; da982ba0 650000df
	ds_load_u16_d16_hi v101, v223 offset:11312                  ; da9c2c30 650000df
	ds_load_u16_d16 v102, v223 offset:11456                     ; da982cc0 660000df
	ds_load_u16_d16_hi v102, v223 offset:11600                  ; da9c2d50 660000df
	ds_load_u16_d16 v103, v223 offset:11744                     ; da982de0 670000df
	ds_load_u16_d16_hi v103, v223 offset:11888                  ; da9c2e70 670000df
	ds_load_u16_d16 v104, v222 offset:9728                      ; da982600 680000de
	ds_load_u16_d16_hi v104, v222 offset:9872                   ; da9c2690 680000de
	ds_load_u16_d16 v105, v222 offset:10016                     ; da982720 690000de
	ds_load_u16_d16_hi v105, v222 offset:10160                  ; da9c27b0 690000de
	ds_load_u16_d16 v106, v222 offset:10304                     ; da982840 6a0000de
	ds_load_u16_d16_hi v106, v222 offset:10448                  ; da9c28d0 6a0000de
	ds_load_u16_d16 v107, v222 offset:10592                     ; da982960 6b0000de
	ds_load_u16_d16_hi v107, v222 offset:10736                  ; da9c29f0 6b0000de
	ds_load_u16_d16 v108, v222 offset:10880                     ; da982a80 6c0000de
	ds_load_u16_d16_hi v108, v222 offset:11024                  ; da9c2b10 6c0000de
	ds_load_u16_d16 v109, v222 offset:11168                     ; da982ba0 6d0000de
	ds_load_u16_d16_hi v109, v222 offset:11312                  ; da9c2c30 6d0000de
	ds_load_u16_d16 v110, v222 offset:11456                     ; da982cc0 6e0000de
	ds_load_u16_d16_hi v110, v222 offset:11600                  ; da9c2d50 6e0000de
	ds_load_u16_d16 v111, v222 offset:11744                     ; da982de0 6f0000de
	ds_load_u16_d16_hi v111, v222 offset:11888                  ; da9c2e70 6f0000de
	ds_load_b64 v[120:121], v221 offset:2592                    ; d9d80a20 780000dd
	ds_load_b64 v[122:123], v221 offset:2600                    ; d9d80a28 7a0000dd
	ds_load_b64 v[124:125], v221 offset:2608                    ; d9d80a30 7c0000dd
	ds_load_b64 v[126:127], v221 offset:2616                    ; d9d80a38 7e0000dd
	ds_load_b64 v[144:145], v221 offset:3872                    ; d9d80f20 900000dd
	ds_load_b64 v[146:147], v221 offset:3880                    ; d9d80f28 920000dd
	ds_load_b64 v[148:149], v221 offset:3888                    ; d9d80f30 940000dd
	ds_load_b64 v[150:151], v221 offset:3896                    ; d9d80f38 960000dd
	ds_load_u16_d16 v152, v223 offset:12032                     ; da982f00 980000df
	ds_load_u16_d16_hi v152, v223 offset:12176                  ; da9c2f90 980000df
	ds_load_u16_d16 v153, v223 offset:12320                     ; da983020 990000df
	ds_load_u16_d16_hi v153, v223 offset:12464                  ; da9c30b0 990000df
	ds_load_u16_d16 v154, v223 offset:12608                     ; da983140 9a0000df
	ds_load_u16_d16_hi v154, v223 offset:12752                  ; da9c31d0 9a0000df
	ds_load_u16_d16 v155, v223 offset:12896                     ; da983260 9b0000df
	ds_load_u16_d16_hi v155, v223 offset:13040                  ; da9c32f0 9b0000df
	ds_load_u16_d16 v156, v223 offset:13184                     ; da983380 9c0000df
	ds_load_u16_d16_hi v156, v223 offset:13328                  ; da9c3410 9c0000df
	ds_load_u16_d16 v157, v223 offset:13472                     ; da9834a0 9d0000df
	ds_load_u16_d16_hi v157, v223 offset:13616                  ; da9c3530 9d0000df
	ds_load_u16_d16 v158, v223 offset:13760                     ; da9835c0 9e0000df
	ds_load_u16_d16_hi v158, v223 offset:13904                  ; da9c3650 9e0000df
	ds_load_u16_d16 v159, v223 offset:14048                     ; da9836e0 9f0000df
	ds_load_u16_d16_hi v159, v223 offset:14192                  ; da9c3770 9f0000df
	ds_load_u16_d16 v160, v222 offset:12032                     ; da982f00 a00000de
	ds_load_u16_d16_hi v160, v222 offset:12176                  ; da9c2f90 a00000de
	ds_load_u16_d16 v161, v222 offset:12320                     ; da983020 a10000de
	ds_load_u16_d16_hi v161, v222 offset:12464                  ; da9c30b0 a10000de
	ds_load_u16_d16 v162, v222 offset:12608                     ; da983140 a20000de
	ds_load_u16_d16_hi v162, v222 offset:12752                  ; da9c31d0 a20000de
	ds_load_u16_d16 v163, v222 offset:12896                     ; da983260 a30000de
	ds_load_u16_d16_hi v163, v222 offset:13040                  ; da9c32f0 a30000de
	ds_load_u16_d16 v164, v222 offset:13184                     ; da983380 a40000de
	v_cndmask_b32_e64 v246, 0, v138, s61                        ; d50100f6 00f71480
	v_add_nc_u32_e32 v247, 48, v11                              ; 4bee16b0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_and_b32_e32 v248, s15, v247                               ; 37f1ee0f
	v_sub_nc_u32_e32 v248, v247, v248                           ; 4df1f1f7
	v_lshrrev_b32_e32 v247, 6, v247                             ; 33efee86
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v250, 2, v248                             ; 31f5f082
	v_add_nc_u32_e32 v249, v5, v247                             ; 4bf3ef05
	v_cmp_eq_i32_e64 s0, 0, v247                                ; d4420000 0003ee80
	v_add_nc_u32_e32 v251, 1, v250                              ; 4bf7f481
	v_add_nc_u32_e32 v252, 2, v250                              ; 4bf9f482
	v_cmp_gt_u32_e64 s4, s19, v250                              ; d44c0004 0003f413
	v_cmp_gt_u32_e64 vcc_hi, s9, v249                           ; d44c006b 0003f209
	s_and_b32 vcc_hi, vcc_hi, s28                               ; 8b6b1c6b
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s0, vcc_hi, s0                                    ; 8b00006b
	v_cndmask_b32_e64 v255, 0, v248, s0                         ; d50100ff 0003f080
	v_cndmask_b32_e64 v253, 0, v3, s0                           ; d50100fd 00020680
	v_cndmask_b32_e64 v254, 0, v249, s0                         ; d50100fe 0003f280
	image_load v[6:7], v[253:255], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000806fd
	ds_load_u16_d16_hi v164, v222 offset:13328                  ; da9c3410 a40000de
	ds_load_u16_d16 v165, v222 offset:13472                     ; da9834a0 a50000de
	ds_load_u16_d16_hi v165, v222 offset:13616                  ; da9c3530 a50000de
	ds_load_u16_d16 v166, v222 offset:13760                     ; da9835c0 a60000de
	v_add_nc_u32_e32 v250, 3, v250                              ; 4bf5f483
	v_cndmask_b32_e64 v253, 0, v138, s60                        ; d50100fd 00f31480
	v_cmp_gt_u32_e64 s5, s19, v251                              ; d44c0005 0003f613
	v_cmp_gt_u32_e64 s8, s19, v252                              ; d44c0008 0003f813
	s_and_b32 s4, s0, s4                                        ; 8b040400
	v_add_nc_u32_e32 v255, 49, v11                              ; 4bfe16b1
	v_cndmask_b32_e64 v254, 0, v138, s63                        ; d50100fe 00ff1480
	v_cmp_gt_u32_e64 s12, s19, v250                             ; d44c000c 0003f413
	v_lshl_or_b32 v246, v246, 16, v253                          ; d65600f6 07f521f6
	s_and_b32 s5, s0, s5                                        ; 8b050500
	s_and_b32 s8, s0, s8                                        ; 8b080800
	v_and_b32_e32 v1, s15, v255                                 ; 3603fe0f
	s_and_b32 s12, s0, s12                                      ; 8b0c0c00
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v1, v255, v1                               ; 4c0203ff
	v_lshrrev_b32_e32 v255, 6, v255                             ; 33fffe86
	v_lshlrev_b32_e32 v8, 2, v1                                 ; 30100282
	v_cmp_eq_i32_e64 s20, 0, v255                               ; d4420014 0003fe80
	v_add_nc_u32_e32 v4, v5, v255                               ; 4a09ff05
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_4) ; bf870253
	v_add_nc_u32_e32 v10, 2, v8                                 ; 4a141082
	v_add_nc_u32_e32 v9, 1, v8                                  ; 4a121081
	v_cmp_gt_u32_e64 s21, s19, v8                               ; d44c0015 00021013
	v_add_nc_u32_e32 v8, 3, v8                                  ; 4a101083
	v_cmp_gt_u32_e64 s14, s9, v4                                ; d44c000e 00020809
	v_cmp_gt_u32_e64 s22, s19, v9                               ; d44c0016 00021213
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a3
	v_cmp_gt_u32_e64 s29, s19, v8                               ; d44c001d 00021013
	s_and_b32 s14, s14, s28                                     ; 8b0e1c0e
	s_and_b32 s14, s14, s20                                     ; 8b0e140e
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v14, 0, v1, s14                           ; d501000e 003a0280
	v_cndmask_b32_e64 v12, 0, v3, s14                           ; d501000c 003a0680
	v_cndmask_b32_e64 v13, 0, v4, s14                           ; d501000d 003a0880
	image_load v[8:9], v[12:14], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008080c
	ds_load_u16_d16_hi v166, v222 offset:13904                  ; da9c3650 a60000de
	ds_load_u16_d16 v167, v222 offset:14048                     ; da9836e0 a70000de
	v_cndmask_b32_e64 v15, 0, v138, s62                         ; d501000f 00fb1480
	v_cndmask_b32_e64 v24, 0, v138, s67                         ; d5010018 010f1480
	v_cmp_gt_u32_e64 s23, s19, v10                              ; d44c0017 00021413
	v_cndmask_b32_e64 v25, 0, v138, s66                         ; d5010019 010b1480
	v_add_nc_u32_e32 v26, 48, v40                               ; 4a3450b0
	s_and_b32 s21, s14, s21                                     ; 8b15150e
	s_and_b32 s22, s14, s22                                     ; 8b16160e
	v_lshl_or_b32 v254, v254, 16, v15                           ; d65600fe 043d21fe
	s_and_b32 s23, s14, s23                                     ; 8b17170e
	s_and_b32 s29, s14, s29                                     ; 8b1d1d0e
	v_and_b32_e32 v27, s15, v26                                 ; 3636340f
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v27, v26, v27                              ; 4c36371a
	v_lshrrev_b32_e32 v26, 6, v26                               ; 32343486
	v_lshlrev_b32_e32 v35, 2, v27                               ; 30463682
	v_cmp_eq_i32_e64 s31, 0, v26                                ; d442001f 00023480
	v_add_nc_u32_e32 v31, v34, v26                              ; 4a3e3522
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d3
	v_add_nc_u32_e32 v36, 1, v35                                ; 4a484681
	v_cmp_gt_u32_e64 s40, s19, v35                              ; d44c0028 00024613
	v_add_nc_u32_e32 v37, 2, v35                                ; 4a4a4682
	v_cmp_gt_u32_e64 s30, s9, v31                               ; d44c001e 00023e09
	s_and_b32 s30, s30, vcc_lo                                  ; 8b1e6a1e
	s_and_b32 s30, s30, s31                                     ; 8b1e1f1e
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v114, 0, v33, s30                         ; d5010072 007a4280
	v_cndmask_b32_e64 v116, 0, v27, s30                         ; d5010074 007a3680
	v_cndmask_b32_e64 v115, 0, v31, s30                         ; d5010073 007a3e80
	image_load v[12:13], v[114:116], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080c72
	ds_load_u16_d16_hi v167, v222 offset:14192                  ; da9c3770 a70000de
	v_add_nc_u32_e32 v35, 3, v35                                ; 4a464683
	v_add_nc_u32_e32 v136, 49, v40                              ; 4b1050b1
	v_cmp_gt_u32_e64 s41, s19, v36                              ; d44c0029 00024813
	v_cmp_gt_u32_e64 s42, s19, v37                              ; d44c002a 00024a13
	s_and_b32 s40, s30, s40                                     ; 8b28281e
	v_lshl_or_b32 v24, v24, 16, v25                             ; d6560018 04652118
	v_cndmask_b32_e64 v117, 0, v138, s69                        ; d5010075 01171480
	v_cndmask_b32_e64 v118, 0, v138, s68                        ; d5010076 01131480
	v_cmp_gt_u32_e64 s43, s19, v35                              ; d44c002b 00024613
	v_cndmask_b32_e64 v119, 0, v138, s73                        ; d5010077 01271480
	v_and_b32_e32 v137, s15, v136                               ; 3713100f
	s_and_b32 s41, s30, s41                                     ; 8b29291e
	s_and_b32 s42, s30, s42                                     ; 8b2a2a1e
	v_lshl_or_b32 v117, v117, 16, v118                          ; d6560075 05d92175
	s_and_b32 s43, s30, s43                                     ; 8b2b2b1e
	v_sub_nc_u32_e32 v137, v136, v137                           ; 4d131388
	v_lshrrev_b32_e32 v136, 6, v136                             ; 33111086
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v140, 2, v137                             ; 31191282
	v_cmp_eq_i32_e64 s45, 0, v136                               ; d442002d 00031080
	v_add_nc_u32_e32 v139, v34, v136                            ; 4b171122
	v_add_nc_u32_e32 v141, 1, v140                              ; 4b1b1881
	v_cmp_gt_u32_e64 s46, s19, v140                             ; d44c002e 00031813
	v_add_nc_u32_e32 v142, 2, v140                              ; 4b1d1882
	v_cmp_gt_u32_e64 s44, s9, v139                              ; d44c002c 00031609
	s_and_b32 s44, s44, vcc_lo                                  ; 8b2c6a2c
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s44, s44, s45                                     ; 8b2c2d2c
	v_cndmask_b32_e64 v176, 0, v33, s44                         ; d50100b0 00b24280
	v_cndmask_b32_e64 v177, 0, v139, s44                        ; d50100b1 00b31680
	v_cndmask_b32_e64 v178, 0, v137, s44                        ; d50100b2 00b31280
	image_load v[14:15], v[176:178], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080eb0
	v_add_nc_u32_e32 v140, 3, v140                              ; 4b191883
	v_add_nc_u32_e32 v216, s59, v60                             ; 4bb0783b
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v217, 2, v216                             ; 33b3b082
	v_cmp_gt_u32_e64 s47, s19, v141                             ; d44c002f 00031a13
	v_and_b32_e32 v216, 3, v216                                 ; 37b1b083
	v_mul_lo_u32 v217, v217, s18                                ; d72c00d9 000025d9
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v218, v217, v64, 2                           ; d64700da 020a81d9
	v_add_lshl_u32 v217, v217, v62, 2                           ; d64700d9 020a7dd9
	v_add_lshl_u32 v218, v218, v216, 3                          ; d64700da 020fb1da
	v_add_lshl_u32 v217, v217, v216, 3                          ; d64700d9 020fb1d9
	v_cmp_gt_u32_e64 s48, s19, v142                             ; d44c0030 00031c13
	v_cmp_gt_u32_e64 s49, s19, v140                             ; d44c0031 00031813
	v_add_nc_u32_e32 v224, s59, v67                             ; 4bc0863b
	v_cndmask_b32_e64 v179, 0, v138, s72                        ; d50100b3 01231480
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v225, 2, v224                             ; 33c3c082
	v_and_b32_e32 v224, 3, v224                                 ; 37c1c083
	v_mul_lo_u32 v225, v225, s18                                ; d72c00e1 000025e1
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v226, v225, v71, 2                           ; d64700e2 020a8fe1
	v_add_lshl_u32 v225, v225, v69, 2                           ; d64700e1 020a8be1
	v_add_lshl_u32 v226, v226, v224, 3                          ; d64700e2 020fc1e2
	s_and_b32 s46, s44, s46                                     ; 8b2e2e2c
	v_add_nc_u32_e32 v227, s59, v75                             ; 4bc6963b
	v_add_lshl_u32 v225, v225, v224, 3                          ; d64700e1 020fc1e1
	s_and_b32 s47, s44, s47                                     ; 8b2f2f2c
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v232, 2, v227                             ; 33d1c682
	v_and_b32_e32 v227, 3, v227                                 ; 37c7c683
	v_mul_lo_u32 v232, v232, s18                                ; d72c00e8 000025e8
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v233, v232, v79, 2                           ; d64700e9 020a9fe8
	v_add_lshl_u32 v232, v232, v77, 2                           ; d64700e8 020a9be8
	v_add_lshl_u32 v233, v233, v227, 3                          ; d64700e9 020fc7e9
	s_and_b32 s48, s44, s48                                     ; 8b30302c
	v_add_nc_u32_e32 v234, s59, v83                             ; 4bd4a63b
	v_add_lshl_u32 v232, v232, v227, 3                          ; d64700e8 020fc7e8
	s_and_b32 s49, s44, s49                                     ; 8b31312c
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v235, 2, v234                             ; 33d7d482
	v_and_b32_e32 v234, 3, v234                                 ; 37d5d483
	v_mul_lo_u32 v235, v235, s18                                ; d72c00eb 000025eb
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v240, v235, v87, 2                           ; d64700f0 020aafeb
	v_add_lshl_u32 v235, v235, v85, 2                           ; d64700eb 020aabeb
	v_add_lshl_u32 v240, v240, v234, 3                          ; d64700f0 020fd5f0
	v_add_lshl_u32 v235, v235, v234, 3                          ; d64700eb 020fd5eb
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[36:37], v218, s[24:27], 0 offen           ; e0540000 804624da
	buffer_load_b64 v[38:39], v217, s[24:27], 0 offen           ; e0540000 804626d9
	buffer_load_b64 v[140:141], v226, s[24:27], 0 offen         ; e0540000 80468ce2
	buffer_load_b64 v[142:143], v225, s[24:27], 0 offen         ; e0540000 80468ee1
	buffer_load_b64 v[236:237], v233, s[24:27], 0 offen         ; e0540000 8046ece9
	buffer_load_b64 v[238:239], v232, s[24:27], 0 offen         ; e0540000 8046eee8
	buffer_load_b64 v[224:225], v240, s[24:27], 0 offen         ; e0540000 8046e0f0
	buffer_load_b64 v[226:227], v235, s[24:27], 0 offen         ; e0540000 8046e2eb
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[184:191], v[48:55], v[96:103], v[184:191] ; cc4040b8 1ee2c130
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[48:55], v[104:111], v[128:135] ; cc404080 1e02d130
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v48, v28, v246                                ; 3661ed1c
	v_and_b32_e32 v49, v29, v254                                ; 3663fd1d
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v50, v42, v24                                 ; 3664312a
	v_and_b32_e32 v51, v43, v117                                ; 3666eb2b
	v_lshl_or_b32 v119, v119, 16, v179                          ; d6560077 06cd2177
	v_cndmask_b32_e64 v241, 0, v138, s75                        ; d50100f1 012f1480
	v_cndmask_b32_e64 v242, 0, v138, s74                        ; d50100f2 012b1480
	v_cndmask_b32_e64 v243, 0, v138, s79                        ; d50100f3 013f1480
	v_cndmask_b32_e64 v244, 0, v138, s78                        ; d50100f4 013b1480
	v_cndmask_b32_e64 v245, 0, v138, s81                        ; d50100f5 01471480
	v_cndmask_b32_e64 v247, 0, v138, s80                        ; d50100f7 01431480
	v_wmma_f32_16x16x16_f16 v[192:199], v[88:95], v[96:103], v[192:199] ; cc4040c0 1f02c158
	v_wmma_f32_16x16x16_f16 v[16:23], v[88:95], v[104:111], v[16:23] ; cc404010 1c42d158
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[184:191], v[120:127], v[152:159], v[184:191] ; cc4040b8 1ee33178
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v24, v44, v119                                ; 3630ef2c
	v_lshl_or_b32 v241, v241, 16, v242                          ; d65600f1 07c921f1
	v_lshl_or_b32 v243, v243, 16, v244                          ; d65600f3 07d121f3
	v_lshl_or_b32 v245, v245, 16, v247                          ; d65600f5 07dd21f5
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[128:135], v[120:127], v[160:167], v[128:135] ; cc404080 1e034178
	v_wmma_f32_16x16x16_f16 v[192:199], v[144:151], v[152:159], v[192:199] ; cc4040c0 1f033190
	v_wmma_f32_16x16x16_f16 v[16:23], v[144:151], v[160:167], v[16:23] ; cc404010 1c434190
	v_and_b32_e32 v25, v45, v241                                ; 3633e32d
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v26, v46, v243                                ; 3635e72e
	v_and_b32_e32 v27, v47, v245                                ; 3637eb2f
	ds_store_b128 v2, v[48:51]                                  ; db7c0000 00003002
	ds_store_b128 v32, v[24:27]                                 ; db7c0000 00001820
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v59, v[200:203] offset:5120                   ; db7c1400 0000c83b
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v30, v[204:207] offset:5120                   ; db7c1400 0000cc1e
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v74, v[208:211] offset:5120                   ; db7c1400 0000d04a
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v82, v[212:215] offset:5120                   ; db7c1400 0000d452
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[48:49], v221                                  ; d9d80000 300000dd
	ds_load_b64 v[50:51], v221 offset:8                         ; d9d80008 320000dd
	ds_load_b64 v[52:53], v221 offset:16                        ; d9d80010 340000dd
	ds_load_b64 v[54:55], v221 offset:24                        ; d9d80018 360000dd
	ds_load_b64 v[88:89], v221 offset:1280                      ; d9d80500 580000dd
	ds_load_b64 v[90:91], v221 offset:1288                      ; d9d80508 5a0000dd
	ds_load_b64 v[92:93], v221 offset:1296                      ; d9d80510 5c0000dd
	ds_load_b64 v[94:95], v221 offset:1304                      ; d9d80518 5e0000dd
	ds_load_u16_d16 v96, v223 offset:5120                       ; da981400 600000df
	ds_load_u16_d16_hi v96, v223 offset:5264                    ; da9c1490 600000df
	ds_load_u16_d16 v97, v223 offset:5408                       ; da981520 610000df
	ds_load_u16_d16_hi v97, v223 offset:5552                    ; da9c15b0 610000df
	ds_load_u16_d16 v98, v223 offset:5696                       ; da981640 620000df
	ds_load_u16_d16_hi v98, v223 offset:5840                    ; da9c16d0 620000df
	ds_load_u16_d16 v99, v223 offset:5984                       ; da981760 630000df
	ds_load_u16_d16_hi v99, v223 offset:6128                    ; da9c17f0 630000df
	ds_load_u16_d16 v100, v223 offset:6272                      ; da981880 640000df
	ds_load_u16_d16_hi v100, v223 offset:6416                   ; da9c1910 640000df
	ds_load_u16_d16 v101, v223 offset:6560                      ; da9819a0 650000df
	ds_load_u16_d16_hi v101, v223 offset:6704                   ; da9c1a30 650000df
	ds_load_u16_d16 v102, v223 offset:6848                      ; da981ac0 660000df
	ds_load_u16_d16_hi v102, v223 offset:6992                   ; da9c1b50 660000df
	ds_load_u16_d16 v103, v223 offset:7136                      ; da981be0 670000df
	ds_load_u16_d16_hi v103, v223 offset:7280                   ; da9c1c70 670000df
	ds_load_u16_d16 v104, v222 offset:5120                      ; da981400 680000de
	ds_load_u16_d16_hi v104, v222 offset:5264                   ; da9c1490 680000de
	ds_load_u16_d16 v105, v222 offset:5408                      ; da981520 690000de
	ds_load_u16_d16_hi v105, v222 offset:5552                   ; da9c15b0 690000de
	ds_load_u16_d16 v106, v222 offset:5696                      ; da981640 6a0000de
	ds_load_u16_d16_hi v106, v222 offset:5840                   ; da9c16d0 6a0000de
	ds_load_u16_d16 v107, v222 offset:5984                      ; da981760 6b0000de
	ds_load_u16_d16_hi v107, v222 offset:6128                   ; da9c17f0 6b0000de
	ds_load_u16_d16 v108, v222 offset:6272                      ; da981880 6c0000de
	ds_load_u16_d16_hi v108, v222 offset:6416                   ; da9c1910 6c0000de
	ds_load_u16_d16 v109, v222 offset:6560                      ; da9819a0 6d0000de
	ds_load_u16_d16_hi v109, v222 offset:6704                   ; da9c1a30 6d0000de
	ds_load_u16_d16 v110, v222 offset:6848                      ; da981ac0 6e0000de
	ds_load_u16_d16_hi v110, v222 offset:6992                   ; da9c1b50 6e0000de
	ds_load_u16_d16 v111, v222 offset:7136                      ; da981be0 6f0000de
	ds_load_u16_d16_hi v111, v222 offset:7280                   ; da9c1c70 6f0000de
	ds_load_b64 v[120:121], v221 offset:32                      ; d9d80020 780000dd
	ds_load_b64 v[122:123], v221 offset:40                      ; d9d80028 7a0000dd
	ds_load_b64 v[124:125], v221 offset:48                      ; d9d80030 7c0000dd
	ds_load_b64 v[126:127], v221 offset:56                      ; d9d80038 7e0000dd
	ds_load_b64 v[144:145], v221 offset:1312                    ; d9d80520 900000dd
	ds_load_b64 v[146:147], v221 offset:1320                    ; d9d80528 920000dd
	ds_load_b64 v[148:149], v221 offset:1328                    ; d9d80530 940000dd
	ds_load_b64 v[150:151], v221 offset:1336                    ; d9d80538 960000dd
	ds_load_u16_d16 v152, v223 offset:7424                      ; da981d00 980000df
	ds_load_u16_d16_hi v152, v223 offset:7568                   ; da9c1d90 980000df
	ds_load_u16_d16 v153, v223 offset:7712                      ; da981e20 990000df
	ds_load_u16_d16_hi v153, v223 offset:7856                   ; da9c1eb0 990000df
	ds_load_u16_d16 v154, v223 offset:8000                      ; da981f40 9a0000df
	ds_load_u16_d16_hi v154, v223 offset:8144                   ; da9c1fd0 9a0000df
	ds_load_u16_d16 v155, v223 offset:8288                      ; da982060 9b0000df
	ds_load_u16_d16_hi v155, v223 offset:8432                   ; da9c20f0 9b0000df
	ds_load_u16_d16 v156, v223 offset:8576                      ; da982180 9c0000df
	ds_load_u16_d16_hi v156, v223 offset:8720                   ; da9c2210 9c0000df
	ds_load_u16_d16 v157, v223 offset:8864                      ; da9822a0 9d0000df
	ds_load_u16_d16_hi v157, v223 offset:9008                   ; da9c2330 9d0000df
	ds_load_u16_d16 v158, v223 offset:9152                      ; da9823c0 9e0000df
	ds_load_u16_d16_hi v158, v223 offset:9296                   ; da9c2450 9e0000df
	ds_load_u16_d16 v159, v223 offset:9440                      ; da9824e0 9f0000df
	ds_load_u16_d16_hi v159, v223 offset:9584                   ; da9c2570 9f0000df
	ds_load_u16_d16 v160, v222 offset:7424                      ; da981d00 a00000de
	ds_load_u16_d16_hi v160, v222 offset:7568                   ; da9c1d90 a00000de
	ds_load_u16_d16 v161, v222 offset:7712                      ; da981e20 a10000de
	ds_load_u16_d16_hi v161, v222 offset:7856                   ; da9c1eb0 a10000de
	ds_load_u16_d16 v162, v222 offset:8000                      ; da981f40 a20000de
	ds_load_u16_d16_hi v162, v222 offset:8144                   ; da9c1fd0 a20000de
	ds_load_u16_d16 v163, v222 offset:8288                      ; da982060 a30000de
	ds_load_u16_d16_hi v163, v222 offset:8432                   ; da9c20f0 a30000de
	ds_load_u16_d16 v164, v222 offset:8576                      ; da982180 a40000de
	v_cndmask_b32_e64 v248, 0, v138, s85                        ; d50100f8 01571480
	v_add_nc_u32_e32 v249, 56, v11                              ; 4bf216b8
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_and_b32_e32 v250, s15, v249                               ; 37f5f20f
	v_sub_nc_u32_e32 v250, v249, v250                           ; 4df5f5f9
	v_lshrrev_b32_e32 v249, 6, v249                             ; 33f3f286
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v252, 2, v250                             ; 31f9f482
	v_cmp_eq_i32_e64 s51, 0, v249                               ; d4420033 0003f280
	v_add_nc_u32_e32 v251, v5, v249                             ; 4bf7f305
	v_cmp_gt_u32_e64 s52, s19, v252                             ; d44c0034 0003f813
	v_add_nc_u32_e32 v253, 1, v252                              ; 4bfbf881
	v_add_nc_u32_e32 v254, 2, v252                              ; 4bfdf882
	v_cmp_gt_u32_e64 s50, s9, v251                              ; d44c0032 0003f609
	s_and_b32 s50, s50, s28                                     ; 8b321c32
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s50, s50, s51                                     ; 8b323332
	v_cndmask_b32_e64 v24, 0, v3, s50                           ; d5010018 00ca0680
	v_cndmask_b32_e64 v26, 0, v250, s50                         ; d501001a 00cbf480
	v_cndmask_b32_e64 v25, 0, v251, s50                         ; d5010019 00cbf680
	image_load v[24:25], v[24:26], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081818
	ds_load_u16_d16_hi v164, v222 offset:8720                   ; da9c2210 a40000de
	ds_load_u16_d16 v165, v222 offset:8864                      ; da9822a0 a50000de
	ds_load_u16_d16_hi v165, v222 offset:9008                   ; da9c2330 a50000de
	ds_load_u16_d16 v166, v222 offset:9152                      ; da9823c0 a60000de
	v_add_nc_u32_e32 v252, 3, v252                              ; 4bf9f883
	v_cndmask_b32_e64 v27, 0, v138, s84                         ; d501001b 01531480
	v_cmp_gt_u32_e64 s53, s19, v253                             ; d44c0035 0003fa13
	v_cmp_gt_u32_e64 s54, s19, v254                             ; d44c0036 0003fc13
	s_and_b32 s52, s50, s52                                     ; 8b343432
	v_add_nc_u32_e32 v11, 57, v11                               ; 4a1616b9
	v_cndmask_b32_e64 v28, 0, v138, s87                         ; d501001c 015f1480
	v_cmp_gt_u32_e64 s55, s19, v252                             ; d44c0037 0003f813
	v_lshl_or_b32 v248, v248, 16, v27                           ; d65600f8 046d21f8
	s_and_b32 s53, s50, s53                                     ; 8b353532
	s_and_b32 s54, s50, s54                                     ; 8b363632
	v_and_b32_e32 v29, s15, v11                                 ; 363a160f
	s_and_b32 s55, s50, s55                                     ; 8b373732
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v29, v11, v29                              ; 4c3a3b0b
	v_lshrrev_b32_e32 v11, 6, v11                               ; 32161686
	v_lshlrev_b32_e32 v31, 2, v29                               ; 303e3a82
	v_cmp_eq_i32_e64 s57, 0, v11                                ; d4420039 00021680
	v_add_nc_u32_e32 v5, v5, v11                                ; 4a0a1705
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d3
	v_add_nc_u32_e32 v35, 1, v31                                ; 4a463e81
	v_cmp_gt_u32_e64 s58, s19, v31                              ; d44c003a 00023e13
	v_add_nc_u32_e32 v41, 2, v31                                ; 4a523e82
	v_cmp_gt_u32_e64 s56, s9, v5                                ; d44c0038 00020a09
	s_and_b32 s56, s56, s28                                     ; 8b381c38
	s_and_b32 s56, s56, s57                                     ; 8b383938
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v44, 0, v29, s56                          ; d501002c 00e23a80
	v_cndmask_b32_e64 v42, 0, v3, s56                           ; d501002a 00e20680
	v_cndmask_b32_e64 v43, 0, v5, s56                           ; d501002b 00e20a80
	image_load v[4:5], v[42:44], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008042a
	ds_load_u16_d16_hi v166, v222 offset:9296                   ; da9c2450 a60000de
	ds_load_u16_d16 v167, v222 offset:9440                      ; da9824e0 a70000de
	v_add_nc_u32_e32 v31, 3, v31                                ; 4a3e3e83
	v_cndmask_b32_e64 v45, 0, v138, s86                         ; d501002d 015b1480
	v_cmp_gt_u32_e64 s59, s19, v35                              ; d44c003b 00024613
	v_cmp_gt_u32_e64 s60, s19, v41                              ; d44c003c 00025213
	v_cndmask_b32_e64 v46, 0, v138, s91                         ; d501002e 016f1480
	v_cndmask_b32_e64 v47, 0, v138, s90                         ; d501002f 016b1480
	s_and_b32 s58, s56, s58                                     ; 8b3a3a38
	v_add_nc_u32_e32 v58, 56, v40                               ; 4a7450b8
	v_cmp_gt_u32_e64 s61, s19, v31                              ; d44c003d 00023e13
	v_lshl_or_b32 v28, v28, 16, v45                             ; d656001c 04b5211c
	s_and_b32 s59, s56, s59                                     ; 8b3b3b38
	s_and_b32 s60, s56, s60                                     ; 8b3c3c38
	v_and_b32_e32 v61, s15, v58                                 ; 367a740f
	s_and_b32 s61, s56, s61                                     ; 8b3d3d38
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v61, v58, v61                              ; 4c7a7b3a
	v_lshrrev_b32_e32 v58, 6, v58                               ; 32747486
	v_lshlrev_b32_e32 v65, 2, v61                               ; 30827a82
	v_add_nc_u32_e32 v63, v34, v58                              ; 4a7e7522
	v_cmp_eq_i32_e64 s63, 0, v58                                ; d442003f 00027480
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d3
	v_add_nc_u32_e32 v68, 2, v65                                ; 4a888282
	v_add_nc_u32_e32 v66, 1, v65                                ; 4a848281
	v_cmp_gt_u32_e64 s64, s19, v65                              ; d44c0040 00028213
	v_cmp_gt_u32_e64 s62, s9, v63                               ; d44c003e 00027e09
	s_and_b32 s62, s62, vcc_lo                                  ; 8b3e6a3e
	s_and_b32 s62, s62, s63                                     ; 8b3e3f3e
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v114, 0, v33, s62                         ; d5010072 00fa4280
	v_cndmask_b32_e64 v116, 0, v61, s62                         ; d5010074 00fa7a80
	v_cndmask_b32_e64 v115, 0, v63, s62                         ; d5010073 00fa7e80
	image_load v[10:11], v[114:116], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080a72
	ds_load_u16_d16_hi v167, v222 offset:9584                   ; da9c2570 a70000de
	v_add_nc_u32_e32 v65, 3, v65                                ; 4a828283
	v_add_nc_u32_e32 v40, 57, v40                               ; 4a5050b9
	v_cmp_gt_u32_e64 s66, s19, v68                              ; d44c0042 00028813
	v_cmp_gt_u32_e64 s65, s19, v66                              ; d44c0041 00028413
	s_and_b32 s64, s62, s64                                     ; 8b40403e
	v_cmp_gt_u32_e64 s67, s19, v65                              ; d44c0043 00028213
	v_and_b32_e32 v136, s15, v40                                ; 3710500f
	s_and_b32 s65, s62, s65                                     ; 8b41413e
	s_and_b32 s66, s62, s66                                     ; 8b42423e
	v_lshl_or_b32 v46, v46, 16, v47                             ; d656002e 04bd212e
	v_cndmask_b32_e64 v117, 0, v138, s93                        ; d5010075 01771480
	s_and_b32 s67, s62, s67                                     ; 8b43433e
	v_cndmask_b32_e64 v118, 0, v138, s92                        ; d5010076 01731480
	v_sub_nc_u32_e32 v136, v40, v136                            ; 4d111128
	v_lshrrev_b32_e32 v40, 6, v40                               ; 32505086
	v_cndmask_b32_e64 v119, 0, v138, s97                        ; d5010077 01871480
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870134
	v_lshl_or_b32 v117, v117, 16, v118                          ; d6560075 05d92175
	v_lshlrev_b32_e32 v137, 2, v136                             ; 31131082
	v_add_nc_u32_e32 v34, v34, v40                              ; 4a445122
	v_add_nc_u32_e32 v139, 1, v137                              ; 4b171281
	v_add_nc_u32_e32 v176, 2, v137                              ; 4b611282
	v_cmp_gt_u32_e64 s68, s19, v137                             ; d44c0044 00031213
	v_cmp_gt_u32_e64 s9, s9, v34                                ; d44c0009 00024409
	s_and_b32 s9, s9, vcc_lo                                    ; 8b096a09
	v_cmp_eq_i32_e32 vcc_lo, 0, v40                             ; 7c845080
	s_and_b32 vcc_lo, s9, vcc_lo                                ; 8b6a6a09
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d9
	v_cndmask_b32_e32 v177, 0, v33, vcc_lo                      ; 03624280
	v_dual_cndmask_b32 v179, 0, v136 :: v_dual_cndmask_b32 v178, 0, v34 ; ca531080 b3b24480
	image_load v[26:27], v[177:179], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081ab1
	v_add_nc_u32_e32 v137, 3, v137                              ; 4b131283
	s_movk_i32 s71, 0xe0                                        ; b04700e0
	v_add_nc_u32_e32 v60, s71, v60                              ; 4a787847
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v201, 2, v60                              ; 33927882
	v_cmp_gt_u32_e64 s69, s19, v139                             ; d44c0045 00031613
	v_and_b32_e32 v60, 3, v60                                   ; 36787883
	v_mul_lo_u32 v201, v201, s18                                ; d72c00c9 000025c9
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v64, v201, v64, 2                            ; d6470040 020a81c9
	v_add_lshl_u32 v201, v201, v62, 2                           ; d64700c9 020a7dc9
	v_add_lshl_u32 v64, v64, v60, 3                             ; d6470040 020e7940
	v_add_lshl_u32 v201, v201, v60, 3                           ; d64700c9 020e79c9
	v_cmp_gt_u32_e64 s70, s19, v176                             ; d44c0046 00036013
	v_add_nc_u32_e32 v67, s71, v67                              ; 4a868647
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v202, 2, v67                              ; 33948682
	v_cndmask_b32_e64 v200, 0, v138, s96                        ; d50100c8 01831480
	v_and_b32_e32 v67, 3, v67                                   ; 36868683
	v_mul_lo_u32 v202, v202, s18                                ; d72c00ca 000025ca
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v71, v202, v71, 2                            ; d6470047 020a8fca
	v_add_lshl_u32 v202, v202, v69, 2                           ; d64700ca 020a8bca
	v_add_lshl_u32 v71, v71, v67, 3                             ; d6470047 020e8747
	v_add_lshl_u32 v202, v202, v67, 3                           ; d64700ca 020e87ca
	s_and_b32 s68, vcc_lo, s68                                  ; 8b44446a
	v_add_nc_u32_e32 v75, s71, v75                              ; 4a969647
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v203, 2, v75                              ; 33969682
	v_cmp_gt_u32_e64 s19, s19, v137                             ; d44c0013 00031213
	v_and_b32_e32 v75, 3, v75                                   ; 36969683
	v_mul_lo_u32 v203, v203, s18                                ; d72c00cb 000025cb
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v79, v203, v79, 2                            ; d647004f 020a9fcb
	v_add_lshl_u32 v203, v203, v77, 2                           ; d64700cb 020a9bcb
	v_add_lshl_u32 v79, v79, v75, 3                             ; d647004f 020e974f
	v_add_lshl_u32 v203, v203, v75, 3                           ; d64700cb 020e97cb
	s_and_b32 s69, vcc_lo, s69                                  ; 8b45456a
	v_add_nc_u32_e32 v83, s71, v83                              ; 4aa6a647
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_lshrrev_b32_e32 v204, 2, v83                              ; 3398a682
	s_and_b32 s70, vcc_lo, s70                                  ; 8b46466a
	v_and_b32_e32 v83, 3, v83                                   ; 36a6a683
	v_mul_lo_u32 v204, v204, s18                                ; d72c00cc 000025cc
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v87, v204, v87, 2                            ; d6470057 020aafcc
	v_add_lshl_u32 v204, v204, v85, 2                           ; d64700cc 020aabcc
	v_add_lshl_u32 v87, v87, v83, 3                             ; d6470057 020ea757
	v_add_lshl_u32 v204, v204, v83, 3                           ; d64700cc 020ea7cc
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[40:41], v64, s[24:27], 0 offen            ; e0540000 80462840
	buffer_load_b64 v[42:43], v201, s[24:27], 0 offen           ; e0540000 80462ac9
	buffer_load_b64 v[60:61], v71, s[24:27], 0 offen            ; e0540000 80463c47
	buffer_load_b64 v[62:63], v202, s[24:27], 0 offen           ; e0540000 80463eca
	buffer_load_b64 v[64:65], v79, s[24:27], 0 offen            ; e0540000 8046404f
	buffer_load_b64 v[66:67], v203, s[24:27], 0 offen           ; e0540000 804642cb
	buffer_load_b64 v[68:69], v87, s[24:27], 0 offen            ; e0540000 80464457
	buffer_load_b64 v[70:71], v204, s[24:27], 0 offen           ; e0540000 804646cc
	s_and_b32 s19, vcc_lo, s19                                  ; 8b13136a
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[184:191], v[48:55], v[96:103], v[184:191] ; cc4040b8 1ee2c130
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[48:55], v[104:111], v[128:135] ; cc404080 1e02d130
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v48, v56, v248                                ; 3661f138
	v_and_b32_e32 v49, v57, v28                                 ; 36623939
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v50, v72, v46                                 ; 36645d48
	v_and_b32_e32 v51, v73, v117                                ; 3666eb49
	v_lshl_or_b32 v119, v119, 16, v200                          ; d6560077 07212177
	v_cndmask_b32_e64 v205, 0, v138, s99                        ; d50100cd 018f1480
	v_cndmask_b32_e64 v206, 0, v138, s98                        ; d50100ce 018b1480
	v_cndmask_b32_e64 v207, 0, v138, s103                       ; d50100cf 019f1480
	v_cndmask_b32_e64 v208, 0, v138, s102                       ; d50100d0 019b1480
	v_cndmask_b32_e64 v209, 0, v138, s105                       ; d50100d1 01a71480
	v_cndmask_b32_e64 v210, 0, v138, s104                       ; d50100d2 01a31480
	v_wmma_f32_16x16x16_f16 v[192:199], v[88:95], v[96:103], v[192:199] ; cc4040c0 1f02c158
	v_wmma_f32_16x16x16_f16 v[16:23], v[88:95], v[104:111], v[16:23] ; cc404010 1c42d158
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[184:191], v[120:127], v[152:159], v[184:191] ; cc4040b8 1ee33178
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v44, v80, v119                                ; 3658ef50
	v_lshl_or_b32 v205, v205, 16, v206                          ; d65600cd 073921cd
	v_lshl_or_b32 v207, v207, 16, v208                          ; d65600cf 074121cf
	v_lshl_or_b32 v209, v209, 16, v210                          ; d65600d1 074921d1
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[128:135], v[120:127], v[160:167], v[128:135] ; cc404080 1e034178
	v_wmma_f32_16x16x16_f16 v[192:199], v[144:151], v[152:159], v[192:199] ; cc4040c0 1f033190
	v_wmma_f32_16x16x16_f16 v[16:23], v[144:151], v[160:167], v[16:23] ; cc404010 1c434190
	v_and_b32_e32 v45, v81, v205                                ; 365b9b51
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v46, v112, v207                               ; 365d9f70
	v_and_b32_e32 v47, v113, v209                               ; 365fa371
	ds_store_b128 v2, v[48:51] offset:2560                      ; db7c0a00 00003002
	ds_store_b128 v32, v[44:47] offset:2560                     ; db7c0a00 00002c20
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v59, v[168:171] offset:9728                   ; db7c2600 0000a83b
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v30, v[172:175] offset:9728                   ; db7c2600 0000ac1e
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v74, v[180:183] offset:9728                   ; db7c2600 0000b44a
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v82, v[228:231] offset:9728                   ; db7c2600 0000e452
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[48:49], v221 offset:2560                      ; d9d80a00 300000dd
	ds_load_b64 v[50:51], v221 offset:2568                      ; d9d80a08 320000dd
	ds_load_b64 v[52:53], v221 offset:2576                      ; d9d80a10 340000dd
	ds_load_b64 v[54:55], v221 offset:2584                      ; d9d80a18 360000dd
	ds_load_b64 v[88:89], v221 offset:3840                      ; d9d80f00 580000dd
	ds_load_b64 v[90:91], v221 offset:3848                      ; d9d80f08 5a0000dd
	ds_load_b64 v[92:93], v221 offset:3856                      ; d9d80f10 5c0000dd
	ds_load_b64 v[94:95], v221 offset:3864                      ; d9d80f18 5e0000dd
	ds_load_u16_d16 v96, v223 offset:9728                       ; da982600 600000df
	ds_load_u16_d16_hi v96, v223 offset:9872                    ; da9c2690 600000df
	ds_load_u16_d16 v97, v223 offset:10016                      ; da982720 610000df
	ds_load_u16_d16_hi v97, v223 offset:10160                   ; da9c27b0 610000df
	ds_load_u16_d16 v98, v223 offset:10304                      ; da982840 620000df
	ds_load_u16_d16_hi v98, v223 offset:10448                   ; da9c28d0 620000df
	ds_load_u16_d16 v99, v223 offset:10592                      ; da982960 630000df
	ds_load_u16_d16_hi v99, v223 offset:10736                   ; da9c29f0 630000df
	ds_load_u16_d16 v100, v223 offset:10880                     ; da982a80 640000df
	ds_load_u16_d16_hi v100, v223 offset:11024                  ; da9c2b10 640000df
	ds_load_u16_d16 v101, v223 offset:11168                     ; da982ba0 650000df
	ds_load_u16_d16_hi v101, v223 offset:11312                  ; da9c2c30 650000df
	ds_load_u16_d16 v102, v223 offset:11456                     ; da982cc0 660000df
	ds_load_u16_d16_hi v102, v223 offset:11600                  ; da9c2d50 660000df
	ds_load_u16_d16 v103, v223 offset:11744                     ; da982de0 670000df
	ds_load_u16_d16_hi v103, v223 offset:11888                  ; da9c2e70 670000df
	ds_load_u16_d16 v104, v222 offset:9728                      ; da982600 680000de
	ds_load_u16_d16_hi v104, v222 offset:9872                   ; da9c2690 680000de
	ds_load_u16_d16 v105, v222 offset:10016                     ; da982720 690000de
	ds_load_u16_d16_hi v105, v222 offset:10160                  ; da9c27b0 690000de
	ds_load_u16_d16 v106, v222 offset:10304                     ; da982840 6a0000de
	ds_load_u16_d16_hi v106, v222 offset:10448                  ; da9c28d0 6a0000de
	ds_load_u16_d16 v107, v222 offset:10592                     ; da982960 6b0000de
	ds_load_u16_d16_hi v107, v222 offset:10736                  ; da9c29f0 6b0000de
	ds_load_u16_d16 v108, v222 offset:10880                     ; da982a80 6c0000de
	ds_load_u16_d16_hi v108, v222 offset:11024                  ; da9c2b10 6c0000de
	ds_load_u16_d16 v109, v222 offset:11168                     ; da982ba0 6d0000de
	ds_load_u16_d16_hi v109, v222 offset:11312                  ; da9c2c30 6d0000de
	ds_load_u16_d16 v110, v222 offset:11456                     ; da982cc0 6e0000de
	ds_load_u16_d16_hi v110, v222 offset:11600                  ; da9c2d50 6e0000de
	ds_load_u16_d16 v111, v222 offset:11744                     ; da982de0 6f0000de
	ds_load_u16_d16_hi v111, v222 offset:11888                  ; da9c2e70 6f0000de
	ds_load_b64 v[112:113], v221 offset:2592                    ; d9d80a20 700000dd
	ds_load_b64 v[114:115], v221 offset:2600                    ; d9d80a28 720000dd
	ds_load_b64 v[116:117], v221 offset:2608                    ; d9d80a30 740000dd
	ds_load_b64 v[118:119], v221 offset:2616                    ; d9d80a38 760000dd
	ds_load_b64 v[120:121], v221 offset:3872                    ; d9d80f20 780000dd
	ds_load_b64 v[122:123], v221 offset:3880                    ; d9d80f28 7a0000dd
	ds_load_b64 v[124:125], v221 offset:3888                    ; d9d80f30 7c0000dd
	ds_load_b64 v[126:127], v221 offset:3896                    ; d9d80f38 7e0000dd
	ds_load_u16_d16 v144, v223 offset:12032                     ; da982f00 900000df
	ds_load_u16_d16_hi v144, v223 offset:12176                  ; da9c2f90 900000df
	ds_load_u16_d16 v145, v223 offset:12320                     ; da983020 910000df
	ds_load_u16_d16_hi v145, v223 offset:12464                  ; da9c30b0 910000df
	ds_load_u16_d16 v146, v223 offset:12608                     ; da983140 920000df
	ds_load_u16_d16_hi v146, v223 offset:12752                  ; da9c31d0 920000df
	ds_load_u16_d16 v147, v223 offset:12896                     ; da983260 930000df
	ds_load_u16_d16_hi v147, v223 offset:13040                  ; da9c32f0 930000df
	ds_load_u16_d16 v148, v223 offset:13184                     ; da983380 940000df
	ds_load_u16_d16_hi v148, v223 offset:13328                  ; da9c3410 940000df
	ds_load_u16_d16 v149, v223 offset:13472                     ; da9834a0 950000df
	ds_load_u16_d16_hi v149, v223 offset:13616                  ; da9c3530 950000df
	ds_load_u16_d16 v150, v223 offset:13760                     ; da9835c0 960000df
	ds_load_u16_d16_hi v150, v223 offset:13904                  ; da9c3650 960000df
	ds_load_u16_d16 v151, v223 offset:14048                     ; da9836e0 970000df
	ds_load_u16_d16_hi v151, v223 offset:14192                  ; da9c3770 970000df
	ds_load_u16_d16 v152, v222 offset:12032                     ; da982f00 980000de
	ds_load_u16_d16_hi v152, v222 offset:12176                  ; da9c2f90 980000de
	ds_load_u16_d16 v153, v222 offset:12320                     ; da983020 990000de
	ds_load_u16_d16_hi v153, v222 offset:12464                  ; da9c30b0 990000de
	ds_load_u16_d16 v154, v222 offset:12608                     ; da983140 9a0000de
	ds_load_u16_d16_hi v154, v222 offset:12752                  ; da9c31d0 9a0000de
	ds_load_u16_d16 v155, v222 offset:12896                     ; da983260 9b0000de
	ds_load_u16_d16_hi v155, v222 offset:13040                  ; da9c32f0 9b0000de
	ds_load_u16_d16 v156, v222 offset:13184                     ; da983380 9c0000de
	ds_load_u16_d16_hi v156, v222 offset:13328                  ; da9c3410 9c0000de
	ds_load_u16_d16 v157, v222 offset:13472                     ; da9834a0 9d0000de
	ds_load_u16_d16_hi v157, v222 offset:13616                  ; da9c3530 9d0000de
	ds_load_u16_d16 v158, v222 offset:13760                     ; da9835c0 9e0000de
	ds_load_u16_d16_hi v158, v222 offset:13904                  ; da9c3650 9e0000de
	ds_load_u16_d16 v159, v222 offset:14048                     ; da9836e0 9f0000de
	ds_load_u16_d16_hi v159, v222 offset:14192                  ; da9c3770 9f0000de
	v_cndmask_b32_e64 v211, 0, v138, s5                         ; d50100d3 00171480
	v_cndmask_b32_e64 v212, 0, v138, s4                         ; d50100d4 00131480
	v_cndmask_b32_e64 v213, 0, v138, s12                        ; d50100d5 00331480
	v_cndmask_b32_e64 v214, 0, v138, s8                         ; d50100d6 00231480
	v_cndmask_b32_e64 v215, 0, v138, s22                        ; d50100d7 005b1480
	v_cndmask_b32_e64 v216, 0, v138, s21                        ; d50100d8 00571480
	v_cndmask_b32_e64 v217, 0, v138, s29                        ; d50100d9 00771480
	v_cndmask_b32_e64 v218, 0, v138, s23                        ; d50100da 005f1480
	v_cndmask_b32_e64 v228, 0, v138, s41                        ; d50100e4 00a71480
	v_cndmask_b32_e64 v229, 0, v138, s40                        ; d50100e5 00a31480
	v_cndmask_b32_e64 v230, 0, v138, s43                        ; d50100e6 00af1480
	v_cndmask_b32_e64 v231, 0, v138, s42                        ; d50100e7 00ab1480
	v_cndmask_b32_e64 v232, 0, v138, s47                        ; d50100e8 00bf1480
	v_lshl_or_b32 v211, v211, 16, v212                          ; d65600d3 075121d3
	v_cndmask_b32_e64 v233, 0, v138, s46                        ; d50100e9 00bb1480
	v_lshl_or_b32 v213, v213, 16, v214                          ; d65600d5 075921d5
	v_cndmask_b32_e64 v234, 0, v138, s49                        ; d50100ea 00c71480
	v_lshl_or_b32 v215, v215, 16, v216                          ; d65600d7 076121d7
	v_cndmask_b32_e64 v235, 0, v138, s48                        ; d50100eb 00c31480
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[184:191], v[48:55], v[96:103], v[184:191] ; cc4040b8 1ee2c130
	v_lshl_or_b32 v217, v217, 16, v218                          ; d65600d9 076921d9
	v_wmma_f32_16x16x16_f16 v[192:199], v[88:95], v[96:103], v[192:199] ; cc4040c0 1f02c158
	v_lshl_or_b32 v228, v228, 16, v229                          ; d65600e4 079521e4
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[48:55], v[104:111], v[128:135] ; cc404080 1e02d130
	v_wmma_f32_16x16x16_f16 v[16:23], v[88:95], v[104:111], v[16:23] ; cc404010 1c42d158
	v_lshl_or_b32 v230, v230, 16, v231                          ; d65600e6 079d21e6
	s_waitcnt vmcnt(23)                                         ; bf895ff7
	v_and_b32_e32 v44, v6, v211                                 ; 3659a706
	v_lshl_or_b32 v232, v232, 16, v233                          ; d65600e8 07a521e8
	v_and_b32_e32 v45, v7, v213                                 ; 365bab07
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	v_and_b32_e32 v46, v8, v215                                 ; 365daf08
	v_lshl_or_b32 v234, v234, 16, v235                          ; d65600ea 07ad21ea
	v_and_b32_e32 v47, v9, v217                                 ; 365fb309
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[184:191], v[112:119], v[144:151], v[184:191] ; cc4040b8 1ee32170
	v_wmma_f32_16x16x16_f16 v[192:199], v[120:127], v[144:151], v[192:199] ; cc4040c0 1f032178
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[128:135], v[112:119], v[152:159], v[128:135] ; cc404080 1e033170
	v_wmma_f32_16x16x16_f16 v[16:23], v[120:127], v[152:159], v[16:23] ; cc404010 1c433178
	ds_store_b128 v2, v[44:47]                                  ; db7c0000 00002c02
	s_waitcnt vmcnt(21)                                         ; bf8957f7
	v_and_b32_e32 v44, v12, v228                                ; 3659c90c
	v_and_b32_e32 v45, v13, v230                                ; 365bcd0d
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	v_and_b32_e32 v46, v14, v232                                ; 365dd10e
	v_and_b32_e32 v47, v15, v234                                ; 365fd50f
	ds_store_b128 v32, v[44:47]                                 ; db7c0000 00002c20
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v59, v[36:39] offset:5120                     ; db7c1400 0000243b
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v30, v[140:143] offset:5120                   ; db7c1400 00008c1e
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v74, v[236:239] offset:5120                   ; db7c1400 0000ec4a
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v82, v[224:227] offset:5120                   ; db7c1400 0000e052
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[48:49], v221                                  ; d9d80000 300000dd
	ds_load_b64 v[50:51], v221 offset:8                         ; d9d80008 320000dd
	ds_load_b64 v[52:53], v221 offset:16                        ; d9d80010 340000dd
	ds_load_b64 v[54:55], v221 offset:24                        ; d9d80018 360000dd
	ds_load_b64 v[88:89], v221 offset:1280                      ; d9d80500 580000dd
	ds_load_b64 v[90:91], v221 offset:1288                      ; d9d80508 5a0000dd
	ds_load_b64 v[92:93], v221 offset:1296                      ; d9d80510 5c0000dd
	ds_load_b64 v[94:95], v221 offset:1304                      ; d9d80518 5e0000dd
	ds_load_u16_d16 v96, v223 offset:5120                       ; da981400 600000df
	ds_load_u16_d16_hi v96, v223 offset:5264                    ; da9c1490 600000df
	ds_load_u16_d16 v97, v223 offset:5408                       ; da981520 610000df
	ds_load_u16_d16_hi v97, v223 offset:5552                    ; da9c15b0 610000df
	ds_load_u16_d16 v98, v223 offset:5696                       ; da981640 620000df
	ds_load_u16_d16_hi v98, v223 offset:5840                    ; da9c16d0 620000df
	ds_load_u16_d16 v99, v223 offset:5984                       ; da981760 630000df
	ds_load_u16_d16_hi v99, v223 offset:6128                    ; da9c17f0 630000df
	ds_load_u16_d16 v100, v223 offset:6272                      ; da981880 640000df
	ds_load_u16_d16_hi v100, v223 offset:6416                   ; da9c1910 640000df
	ds_load_u16_d16 v101, v223 offset:6560                      ; da9819a0 650000df
	ds_load_u16_d16_hi v101, v223 offset:6704                   ; da9c1a30 650000df
	ds_load_u16_d16 v102, v223 offset:6848                      ; da981ac0 660000df
	ds_load_u16_d16_hi v102, v223 offset:6992                   ; da9c1b50 660000df
	ds_load_u16_d16 v103, v223 offset:7136                      ; da981be0 670000df
	ds_load_u16_d16_hi v103, v223 offset:7280                   ; da9c1c70 670000df
	ds_load_u16_d16 v104, v222 offset:5120                      ; da981400 680000de
	ds_load_u16_d16_hi v104, v222 offset:5264                   ; da9c1490 680000de
	ds_load_u16_d16 v105, v222 offset:5408                      ; da981520 690000de
	ds_load_u16_d16_hi v105, v222 offset:5552                   ; da9c15b0 690000de
	ds_load_u16_d16 v106, v222 offset:5696                      ; da981640 6a0000de
	ds_load_u16_d16_hi v106, v222 offset:5840                   ; da9c16d0 6a0000de
	ds_load_u16_d16 v107, v222 offset:5984                      ; da981760 6b0000de
	ds_load_u16_d16_hi v107, v222 offset:6128                   ; da9c17f0 6b0000de
	ds_load_u16_d16 v108, v222 offset:6272                      ; da981880 6c0000de
	ds_load_u16_d16_hi v108, v222 offset:6416                   ; da9c1910 6c0000de
	ds_load_u16_d16 v109, v222 offset:6560                      ; da9819a0 6d0000de
	ds_load_u16_d16_hi v109, v222 offset:6704                   ; da9c1a30 6d0000de
	ds_load_u16_d16 v110, v222 offset:6848                      ; da981ac0 6e0000de
	ds_load_u16_d16_hi v110, v222 offset:6992                   ; da9c1b50 6e0000de
	ds_load_u16_d16 v111, v222 offset:7136                      ; da981be0 6f0000de
	ds_load_u16_d16_hi v111, v222 offset:7280                   ; da9c1c70 6f0000de
	ds_load_b64 v[112:113], v221 offset:32                      ; d9d80020 700000dd
	ds_load_b64 v[114:115], v221 offset:40                      ; d9d80028 720000dd
	ds_load_b64 v[116:117], v221 offset:48                      ; d9d80030 740000dd
	ds_load_b64 v[118:119], v221 offset:56                      ; d9d80038 760000dd
	ds_load_b64 v[120:121], v221 offset:1312                    ; d9d80520 780000dd
	ds_load_b64 v[122:123], v221 offset:1320                    ; d9d80528 7a0000dd
	ds_load_b64 v[124:125], v221 offset:1328                    ; d9d80530 7c0000dd
	ds_load_b64 v[126:127], v221 offset:1336                    ; d9d80538 7e0000dd
	ds_load_u16_d16 v144, v223 offset:7424                      ; da981d00 900000df
	ds_load_u16_d16_hi v144, v223 offset:7568                   ; da9c1d90 900000df
	ds_load_u16_d16 v145, v223 offset:7712                      ; da981e20 910000df
	ds_load_u16_d16_hi v145, v223 offset:7856                   ; da9c1eb0 910000df
	ds_load_u16_d16 v146, v223 offset:8000                      ; da981f40 920000df
	ds_load_u16_d16_hi v146, v223 offset:8144                   ; da9c1fd0 920000df
	ds_load_u16_d16 v147, v223 offset:8288                      ; da982060 930000df
	ds_load_u16_d16_hi v147, v223 offset:8432                   ; da9c20f0 930000df
	ds_load_u16_d16 v148, v223 offset:8576                      ; da982180 940000df
	ds_load_u16_d16_hi v148, v223 offset:8720                   ; da9c2210 940000df
	ds_load_u16_d16 v149, v223 offset:8864                      ; da9822a0 950000df
	ds_load_u16_d16_hi v149, v223 offset:9008                   ; da9c2330 950000df
	ds_load_u16_d16 v150, v223 offset:9152                      ; da9823c0 960000df
	ds_load_u16_d16_hi v150, v223 offset:9296                   ; da9c2450 960000df
	ds_load_u16_d16 v151, v223 offset:9440                      ; da9824e0 970000df
	ds_load_u16_d16_hi v151, v223 offset:9584                   ; da9c2570 970000df
	ds_load_u16_d16 v152, v222 offset:7424                      ; da981d00 980000de
	ds_load_u16_d16_hi v152, v222 offset:7568                   ; da9c1d90 980000de
	ds_load_u16_d16 v153, v222 offset:7712                      ; da981e20 990000de
	ds_load_u16_d16_hi v153, v222 offset:7856                   ; da9c1eb0 990000de
	ds_load_u16_d16 v154, v222 offset:8000                      ; da981f40 9a0000de
	ds_load_u16_d16_hi v154, v222 offset:8144                   ; da9c1fd0 9a0000de
	ds_load_u16_d16 v155, v222 offset:8288                      ; da982060 9b0000de
	ds_load_u16_d16_hi v155, v222 offset:8432                   ; da9c20f0 9b0000de
	ds_load_u16_d16 v156, v222 offset:8576                      ; da982180 9c0000de
	ds_load_u16_d16_hi v156, v222 offset:8720                   ; da9c2210 9c0000de
	ds_load_u16_d16 v157, v222 offset:8864                      ; da9822a0 9d0000de
	ds_load_u16_d16_hi v157, v222 offset:9008                   ; da9c2330 9d0000de
	ds_load_u16_d16 v158, v222 offset:9152                      ; da9823c0 9e0000de
	ds_load_u16_d16_hi v158, v222 offset:9296                   ; da9c2450 9e0000de
	ds_load_u16_d16 v159, v222 offset:9440                      ; da9824e0 9f0000de
	ds_load_u16_d16_hi v159, v222 offset:9584                   ; da9c2570 9f0000de
	v_cndmask_b32_e64 v236, 0, v138, s53                        ; d50100ec 00d71480
	v_cndmask_b32_e64 v237, 0, v138, s52                        ; d50100ed 00d31480
	v_cndmask_b32_e64 v238, 0, v138, s55                        ; d50100ee 00df1480
	v_cndmask_b32_e64 v239, 0, v138, s54                        ; d50100ef 00db1480
	v_cndmask_b32_e64 v240, 0, v138, s59                        ; d50100f0 00ef1480
	v_cndmask_b32_e64 v241, 0, v138, s58                        ; d50100f1 00eb1480
	v_cndmask_b32_e64 v242, 0, v138, s61                        ; d50100f2 00f71480
	v_cndmask_b32_e64 v243, 0, v138, s60                        ; d50100f3 00f31480
	v_cndmask_b32_e64 v244, 0, v138, s65                        ; d50100f4 01071480
	v_cndmask_b32_e64 v245, 0, v138, s64                        ; d50100f5 01031480
	v_cndmask_b32_e64 v246, 0, v138, s67                        ; d50100f6 010f1480
	v_cndmask_b32_e64 v247, 0, v138, s66                        ; d50100f7 010b1480
	v_lshl_or_b32 v236, v236, 16, v237                          ; d65600ec 07b521ec
	v_cndmask_b32_e64 v248, 0, v138, s69                        ; d50100f8 01171480
	v_cndmask_b32_e64 v249, 0, v138, s68                        ; d50100f9 01131480
	v_lshl_or_b32 v238, v238, 16, v239                          ; d65600ee 07bd21ee
	v_cndmask_b32_e64 v250, 0, v138, s19                        ; d50100fa 004f1480
	v_cndmask_b32_e64 v138, 0, v138, s70                        ; d501008a 011b1480
	v_lshl_or_b32 v240, v240, 16, v241                          ; d65600f0 07c521f0
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[184:191], v[48:55], v[96:103], v[184:191] ; cc4040b8 1ee2c130
	v_lshl_or_b32 v242, v242, 16, v243                          ; d65600f2 07cd21f2
	v_wmma_f32_16x16x16_f16 v[192:199], v[88:95], v[96:103], v[192:199] ; cc4040c0 1f02c158
	v_lshl_or_b32 v244, v244, 16, v245                          ; d65600f4 07d521f4
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[48:55], v[104:111], v[128:135] ; cc404080 1e02d130
	v_wmma_f32_16x16x16_f16 v[16:23], v[88:95], v[104:111], v[16:23] ; cc404010 1c42d158
	v_lshl_or_b32 v246, v246, 16, v247                          ; d65600f6 07dd21f6
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v12, v24, v236                                ; 3619d918
	v_lshl_or_b32 v248, v248, 16, v249                          ; d65600f8 07e521f8
	v_and_b32_e32 v13, v25, v238                                ; 361bdd19
	v_lshl_or_b32 v250, v250, 16, v138                          ; d65600fa 062921fa
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v14, v4, v240                                 ; 361de104
	v_and_b32_e32 v15, v5, v242                                 ; 361fe505
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[184:191], v[112:119], v[144:151], v[184:191] ; cc4040b8 1ee32170
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v4, v10, v244                                 ; 3609e90a
	v_wmma_f32_16x16x16_f16 v[192:199], v[120:127], v[144:151], v[192:199] ; cc4040c0 1f032178
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[128:135], v[112:119], v[152:159], v[128:135] ; cc404080 1e033170
	v_and_b32_e32 v5, v11, v246                                 ; 360bed0b
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v6, v26, v248                                 ; 360df11a
	v_and_b32_e32 v7, v27, v250                                 ; 360ff51b
	v_wmma_f32_16x16x16_f16 v[16:23], v[120:127], v[152:159], v[16:23] ; cc404010 1c433178
	ds_store_b128 v2, v[12:15] offset:2560                      ; db7c0a00 00000c02
	ds_store_b128 v32, v[4:7] offset:2560                       ; db7c0a00 00000420
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v59, v[40:43] offset:9728                     ; db7c2600 0000283b
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v30, v[60:63] offset:9728                     ; db7c2600 00003c1e
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v74, v[64:67] offset:9728                     ; db7c2600 0000404a
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v82, v[68:71] offset:9728                     ; db7c2600 00004452
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v221 offset:2560                        ; d9d80a00 080000dd
	ds_load_b64 v[10:11], v221 offset:2568                      ; d9d80a08 0a0000dd
	ds_load_b64 v[12:13], v221 offset:2576                      ; d9d80a10 0c0000dd
	ds_load_b64 v[14:15], v221 offset:2584                      ; d9d80a18 0e0000dd
	ds_load_b64 v[24:25], v221 offset:3840                      ; d9d80f00 180000dd
	ds_load_b64 v[26:27], v221 offset:3848                      ; d9d80f08 1a0000dd
	ds_load_b64 v[28:29], v221 offset:3856                      ; d9d80f10 1c0000dd
	ds_load_b64 v[30:31], v221 offset:3864                      ; d9d80f18 1e0000dd
	ds_load_u16_d16 v32, v223 offset:9728                       ; da982600 200000df
	ds_load_u16_d16_hi v32, v223 offset:9872                    ; da9c2690 200000df
	ds_load_u16_d16 v33, v223 offset:10016                      ; da982720 210000df
	ds_load_u16_d16_hi v33, v223 offset:10160                   ; da9c27b0 210000df
	ds_load_u16_d16 v34, v223 offset:10304                      ; da982840 220000df
	ds_load_u16_d16_hi v34, v223 offset:10448                   ; da9c28d0 220000df
	ds_load_u16_d16 v35, v223 offset:10592                      ; da982960 230000df
	ds_load_u16_d16_hi v35, v223 offset:10736                   ; da9c29f0 230000df
	ds_load_u16_d16 v36, v223 offset:10880                      ; da982a80 240000df
	ds_load_u16_d16_hi v36, v223 offset:11024                   ; da9c2b10 240000df
	ds_load_u16_d16 v37, v223 offset:11168                      ; da982ba0 250000df
	ds_load_u16_d16_hi v37, v223 offset:11312                   ; da9c2c30 250000df
	ds_load_u16_d16 v38, v223 offset:11456                      ; da982cc0 260000df
	ds_load_u16_d16_hi v38, v223 offset:11600                   ; da9c2d50 260000df
	ds_load_u16_d16 v39, v223 offset:11744                      ; da982de0 270000df
	ds_load_u16_d16_hi v39, v223 offset:11888                   ; da9c2e70 270000df
	ds_load_u16_d16 v40, v222 offset:9728                       ; da982600 280000de
	ds_load_u16_d16_hi v40, v222 offset:9872                    ; da9c2690 280000de
	ds_load_u16_d16 v41, v222 offset:10016                      ; da982720 290000de
	ds_load_u16_d16_hi v41, v222 offset:10160                   ; da9c27b0 290000de
	ds_load_u16_d16 v42, v222 offset:10304                      ; da982840 2a0000de
	ds_load_u16_d16_hi v42, v222 offset:10448                   ; da9c28d0 2a0000de
	ds_load_u16_d16 v43, v222 offset:10592                      ; da982960 2b0000de
	ds_load_u16_d16_hi v43, v222 offset:10736                   ; da9c29f0 2b0000de
	ds_load_u16_d16 v44, v222 offset:10880                      ; da982a80 2c0000de
	ds_load_u16_d16_hi v44, v222 offset:11024                   ; da9c2b10 2c0000de
	ds_load_u16_d16 v45, v222 offset:11168                      ; da982ba0 2d0000de
	ds_load_u16_d16_hi v45, v222 offset:11312                   ; da9c2c30 2d0000de
	ds_load_u16_d16 v46, v222 offset:11456                      ; da982cc0 2e0000de
	ds_load_u16_d16_hi v46, v222 offset:11600                   ; da9c2d50 2e0000de
	ds_load_u16_d16 v47, v222 offset:11744                      ; da982de0 2f0000de
	ds_load_u16_d16_hi v47, v222 offset:11888                   ; da9c2e70 2f0000de
	ds_load_b64 v[48:49], v221 offset:2592                      ; d9d80a20 300000dd
	ds_load_b64 v[50:51], v221 offset:2600                      ; d9d80a28 320000dd
	ds_load_b64 v[52:53], v221 offset:2608                      ; d9d80a30 340000dd
	ds_load_b64 v[54:55], v221 offset:2616                      ; d9d80a38 360000dd
	ds_load_b64 v[56:57], v221 offset:3872                      ; d9d80f20 380000dd
	ds_load_b64 v[58:59], v221 offset:3880                      ; d9d80f28 3a0000dd
	ds_load_b64 v[60:61], v221 offset:3888                      ; d9d80f30 3c0000dd
	ds_load_b64 v[62:63], v221 offset:3896                      ; d9d80f38 3e0000dd
	ds_load_u16_d16 v64, v223 offset:12032                      ; da982f00 400000df
	ds_load_u16_d16_hi v64, v223 offset:12176                   ; da9c2f90 400000df
	ds_load_u16_d16 v65, v223 offset:12320                      ; da983020 410000df
	ds_load_u16_d16_hi v65, v223 offset:12464                   ; da9c30b0 410000df
	ds_load_u16_d16 v66, v223 offset:12608                      ; da983140 420000df
	ds_load_u16_d16_hi v66, v223 offset:12752                   ; da9c31d0 420000df
	ds_load_u16_d16 v67, v223 offset:12896                      ; da983260 430000df
	ds_load_u16_d16_hi v67, v223 offset:13040                   ; da9c32f0 430000df
	ds_load_u16_d16 v68, v223 offset:13184                      ; da983380 440000df
	ds_load_u16_d16_hi v68, v223 offset:13328                   ; da9c3410 440000df
	ds_load_u16_d16 v69, v223 offset:13472                      ; da9834a0 450000df
	ds_load_u16_d16_hi v69, v223 offset:13616                   ; da9c3530 450000df
	ds_load_u16_d16 v70, v223 offset:13760                      ; da9835c0 460000df
	ds_load_u16_d16_hi v70, v223 offset:13904                   ; da9c3650 460000df
	ds_load_u16_d16 v71, v223 offset:14048                      ; da9836e0 470000df
	ds_load_u16_d16_hi v71, v223 offset:14192                   ; da9c3770 470000df
	ds_load_u16_d16 v72, v222 offset:12032                      ; da982f00 480000de
	ds_load_u16_d16_hi v72, v222 offset:12176                   ; da9c2f90 480000de
	ds_load_u16_d16 v73, v222 offset:12320                      ; da983020 490000de
	ds_load_u16_d16_hi v73, v222 offset:12464                   ; da9c30b0 490000de
	ds_load_u16_d16 v74, v222 offset:12608                      ; da983140 4a0000de
	ds_load_u16_d16_hi v74, v222 offset:12752                   ; da9c31d0 4a0000de
	ds_load_u16_d16 v75, v222 offset:12896                      ; da983260 4b0000de
	ds_load_u16_d16_hi v75, v222 offset:13040                   ; da9c32f0 4b0000de
	ds_load_u16_d16 v76, v222 offset:13184                      ; da983380 4c0000de
	ds_load_u16_d16_hi v76, v222 offset:13328                   ; da9c3410 4c0000de
	ds_load_u16_d16 v77, v222 offset:13472                      ; da9834a0 4d0000de
	ds_load_u16_d16_hi v77, v222 offset:13616                   ; da9c3530 4d0000de
	ds_load_u16_d16 v78, v222 offset:13760                      ; da9835c0 4e0000de
	ds_load_u16_d16_hi v78, v222 offset:13904                   ; da9c3650 4e0000de
	ds_load_u16_d16 v79, v222 offset:14048                      ; da9836e0 4f0000de
	ds_load_u16_d16_hi v79, v222 offset:14192                   ; da9c3770 4f0000de
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[184:191], v[8:15], v[32:39], v[184:191] ; cc4040b8 1ee24108
	v_wmma_f32_16x16x16_f16 v[192:199], v[24:31], v[32:39], v[192:199] ; cc4040c0 1f024118
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_and_b32_e32 v219, -16, v219                               ; 37b7b6d0
	v_lshlrev_b32_e32 v220, 2, v220                             ; 31b9b882
	s_lshl_b32 s1, s1, 10                                       ; 84018a01
	v_wmma_f32_16x16x16_f16 v[128:135], v[8:15], v[40:47], v[128:135] ; cc404080 1e025108
	v_wmma_f32_16x16x16_f16 v[16:23], v[24:31], v[40:47], v[16:23] ; cc404010 1c425118
	s_add_u32 s72, s1, s13                                      ; 80480d01
	v_lshlrev_b32_e32 v252, 4, v219                             ; 31f9b684
	v_wmma_f32_16x16x16_f16 v[184:191], v[48:55], v[64:71], v[184:191] ; cc4040b8 1ee28130
	s_lshr_b32 s72, s72, 2                                      ; 85488248
	s_add_u32 s73, s1, s6                                       ; 80490601
	v_wmma_f32_16x16x16_f16 v[192:199], v[56:63], v[64:71], v[192:199] ; cc4040c0 1f028138
	v_add_lshl_u32 v251, s72, v219, 4                           ; d64700fb 0213b648
	v_lshl_add_u32 v253, s72, 4, v252                           ; d64600fd 07f10848
	s_lshr_b32 s73, s73, 2                                      ; 85498249
	s_addk_i32 s1, 0x400                                        ; b7810400
	v_lshl_add_u32 v255, s73, 4, v252                           ; d64600ff 07f10849
	v_add_lshl_u32 v254, s73, v219, 4                           ; d64700fe 0213b649
	s_add_u32 s13, s1, s13                                      ; 800d0d01
	v_add_nc_u32_e32 v251, v251, v220                           ; 4bf7b9fb
	v_add_nc_u32_e32 v253, v253, v220                           ; 4bfbb9fd
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	v_add_nc_u32_e32 v255, v255, v220                           ; 4bffb9ff
	v_add_nc_u32_e32 v254, v254, v220                           ; 4bfdb9fe
	v_add_lshl_u32 v1, s13, v219, 4                             ; d6470001 0213b60d
	s_add_u32 s1, s1, s6                                        ; 80010601
	v_wmma_f32_16x16x16_f16 v[128:135], v[48:55], v[72:79], v[128:135] ; cc404080 1e029130
	v_wmma_f32_16x16x16_f16 v[16:23], v[56:63], v[72:79], v[16:23] ; cc404010 1c429138
	v_lshl_add_u32 v2, s13, 4, v252                             ; d6460002 07f1080d
	s_lshr_b32 s1, s1, 2                                        ; 85018201
	v_add_nc_u32_e32 v1, v1, v220                               ; 4a03b901
	v_add_lshl_u32 v219, s1, v219, 4                            ; d64700db 0213b601
	v_lshl_add_u32 v252, s1, 4, v252                            ; d64600fc 07f10801
	v_add_nc_u32_e32 v2, v2, v220                               ; 4a05b902
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_add_nc_u32_e32 v219, v219, v220                           ; 4bb7b9db
	v_add_nc_u32_e32 v252, v252, v220                           ; 4bf9b9fc
	ds_store_2addr_stride64_b32 v251, v184, v185 offset1:2      ; d83c0200 00b9b8fb
	ds_store_2addr_stride64_b32 v253, v186, v187 offset0:4 offset1:6 ; d83c0604 00bbbafd
	ds_store_2addr_stride64_b32 v253, v188, v189 offset0:8 offset1:10 ; d83c0a08 00bdbcfd
	ds_store_2addr_stride64_b32 v253, v190, v191 offset0:12 offset1:14 ; d83c0e0c 00bfbefd
	ds_store_2addr_stride64_b32 v254, v128, v129 offset1:2      ; d83c0200 008180fe
	ds_store_2addr_stride64_b32 v255, v130, v131 offset0:4 offset1:6 ; d83c0604 008382ff
	ds_store_2addr_stride64_b32 v255, v132, v133 offset0:8 offset1:10 ; d83c0a08 008584ff
	ds_store_2addr_stride64_b32 v255, v134, v135 offset0:12 offset1:14 ; d83c0e0c 008786ff
	ds_store_2addr_stride64_b32 v1, v192, v193 offset1:2        ; d83c0200 00c1c001
	ds_store_2addr_stride64_b32 v2, v194, v195 offset0:4 offset1:6 ; d83c0604 00c3c202
	ds_store_2addr_stride64_b32 v2, v196, v197 offset0:8 offset1:10 ; d83c0a08 00c5c402
	ds_store_2addr_stride64_b32 v2, v198, v199 offset0:12 offset1:14 ; d83c0e0c 00c7c602
	ds_store_2addr_stride64_b32 v219, v16, v17 offset1:2        ; d83c0200 001110db
	ds_store_2addr_stride64_b32 v252, v18, v19 offset0:4 offset1:6 ; d83c0604 001312fc
	ds_store_2addr_stride64_b32 v252, v20, v21 offset0:8 offset1:10 ; d83c0a08 001514fc
	ds_store_2addr_stride64_b32 v252, v22, v23 offset0:12 offset1:14 ; d83c0e0c 001716fc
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
