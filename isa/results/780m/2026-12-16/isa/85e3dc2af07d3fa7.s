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
	s_cbranch_scc0 BB16                                         ; bfa10976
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
	s_movk_i32 s19, 0xffe0                                      ; b013ffe0
	v_lshlrev_b32_e32 v11, 1, v1                                ; 30160281
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b2
	v_min_u32_e32 v3, s1, v3                                    ; 26060601
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_mul_f32_e32 v4, 0x4f7ffffe, v4                            ; 100808ff 4f7ffffe
	v_cvt_u32_f32_e32 v4, v4                                    ; 7e080f04
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_readfirstlane_b32 s7, v4                                  ; 7e0e0504
	s_mul_i32 s12, s16, s7                                      ; 960c0710
	v_lshrrev_b32_e32 v13, 5, v11                               ; 321a1685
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
	v_and_b32_e32 v22, s19, v21                                 ; 362c2a13
	s_movk_i32 s15, 0x80                                        ; b00f0080
	v_dual_cndmask_b32 v5, v5, v9 :: v_dual_and_b32 v12, s19, v11 ; ca641305 050c1613
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v10, 1, v5 ; ca600f03 030a0a81
	v_sub_nc_u32_e32 v12, v11, v12                              ; 4c18190b
	v_sub_nc_u32_e32 v22, v21, v22                              ; 4c2c2d15
	v_cmp_eq_i32_e32 vcc_lo, 0, v13                             ; 7c841a80
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_lshlrev_b32_e32 v15, 2, v12                               ; 301e1882
	v_lshlrev_b32_e32 v24, 2, v22                               ; 30302c82
	v_lshrrev_b32_e32 v21, 5, v21                               ; 322a2a85
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	v_cmp_gt_u32_e64 s20, s15, v15                              ; d44c0014 00021e0f
	v_add_nc_u32_e32 v16, 1, v15                                ; 4a201e81
	v_add_nc_u32_e32 v17, 2, v15                                ; 4a221e82
	v_add_nc_u32_e32 v15, 3, v15                                ; 4a1e1e83
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_cmp_gt_u32_e64 s21, s15, v16                              ; d44c0015 0002200f
	v_cmp_gt_u32_e64 s22, s15, v17                              ; d44c0016 0002220f
	v_cmp_gt_u32_e64 s23, s15, v15                              ; d44c0017 00021e0f
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b2
	v_cmp_gt_u32_e64 s28, s8, v3                                ; d44c001c 00020608
	v_cmp_gt_u32_e64 s31, s15, v24                              ; d44c001f 0002300f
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
	v_cmp_gt_u32_e64 s40, s15, v25                              ; d44c0028 0002320f
	v_cmp_gt_u32_e64 s41, s15, v26                              ; d44c0029 0002340f
	s_and_b32 s31, vcc_lo, s31                                  ; 8b1f1f6a
	v_cmp_gt_u32_e64 s42, s15, v24                              ; d44c002a 0002300f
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
	v_lshrrev_b32_e32 v42, 5, v40                               ; 32545085
	v_subrev_nc_u32_e32 v37, s16, v33                           ; 4e4a4210
	v_and_b32_e32 v41, s19, v40                                 ; 36525013
	v_add_nc_u32_e32 v39, 1, v34                                ; 4a4e4481
	v_and_b32_e32 v51, s19, v50                                 ; 36666413
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_cndmask_b32_e64 v33, v33, v37, s43                        ; d5010021 00ae4b21
	v_sub_nc_u32_e32 v41, v40, v41                              ; 4c525328
	v_cndmask_b32_e64 v34, v34, v39, s43                        ; d5010022 00ae4f22
	v_sub_nc_u32_e32 v51, v50, v51                              ; 4c666732
	v_lshrrev_b32_e32 v50, 5, v50                               ; 32646485
	v_mul_lo_u32 v33, v33, s4                                   ; d72c0021 00000921
	v_lshlrev_b32_e32 v44, 2, v41                               ; 30585282
	v_mul_lo_u32 v34, v34, s0                                   ; d72c0022 00000122
	v_lshlrev_b32_e32 v53, 2, v51                               ; 306a6682
	v_add_nc_u32_e32 v46, 2, v44                                ; 4a5c5882
	v_cmp_gt_u32_e64 s46, s15, v44                              ; d44c002e 0002580f
	v_cmp_eq_i32_e64 s45, 0, v42                                ; d442002d 00025480
	v_add_nc_u32_e32 v45, 1, v44                                ; 4a5a5881
	v_add_nc_u32_e32 v44, 3, v44                                ; 4a585883
	v_subrev_nc_u32_e32 v33, s6, v33                            ; 4e424206
	v_add_nc_u32_e32 v55, 2, v53                                ; 4a6e6a82
	v_add_nc_u32_e32 v54, 1, v53                                ; 4a6c6a81
	v_cmp_gt_u32_e64 s52, s15, v53                              ; d44c0034 00026a0f
	v_add_nc_u32_e32 v53, 3, v53                                ; 4a6a6a83
	v_cmp_gt_u32_e64 s48, s15, v46                              ; d44c0030 00025c0f
	v_subrev_nc_u32_e32 v34, s5, v34                            ; 4e444405
	v_cmp_gt_u32_e64 s47, s15, v45                              ; d44c002f 00025a0f
	v_cmp_gt_u32_e64 s49, s15, v44                              ; d44c0031 0002580f
	v_cmp_gt_u32_e32 vcc_lo, s8, v33                            ; 7c984208
	v_cmp_eq_i32_e64 s51, 0, v50                                ; d4420033 00026480
	v_add_nc_u32_e32 v43, v34, v42                              ; 4a565522
	v_add_nc_u32_e32 v52, v34, v50                              ; 4a686522
	v_cmp_gt_u32_e64 s53, s15, v54                              ; d44c0035 00026c0f
	v_cmp_gt_u32_e64 s54, s15, v55                              ; d44c0036 00026e0f
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c4
	v_cmp_gt_u32_e64 s44, s9, v43                               ; d44c002c 00025609
	v_cmp_gt_u32_e64 s50, s9, v52                               ; d44c0032 00026809
	v_cmp_gt_u32_e64 s55, s15, v53                              ; d44c0037 00026a0f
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
	v_add_nc_u32_e32 v74, s15, v0                               ; 4a94000f
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_min_u32_e32 v30, s56, v30                                 ; 263c3c38
	v_min_u32_e32 v59, s56, v0                                  ; 26760038
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	v_min_u32_e32 v74, s56, v74                                 ; 26949438
	v_and_b32_e32 v68, 3, v30                                   ; 36883c83
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_lshrrev_b32_e32 v67, 5, v30                               ; 32863c85
	v_bfe_u32 v30, v30, 2, 3                                    ; d610001e 020d051e
	v_and_b32_e32 v61, 3, v59                                   ; 367a7683
	v_lshrrev_b32_e32 v60, 5, v59                               ; 32787685
	v_bfe_u32 v59, v59, 2, 3                                    ; d610003b 020d053b
	v_and_b32_e32 v76, 3, v74                                   ; 36989483
	s_add_u32 s57, s18, -1                                      ; 8039c112
	v_lshrrev_b32_e32 v75, 5, v74                               ; 32969485
	v_bfe_u32 v74, v74, 2, 3                                    ; d610004a 020d054a
	v_lshl_add_u32 v69, v30, 1, s10                             ; d6460045 0029031e
	v_lshl_add_u32 v60, v60, 2, v61                             ; d646003c 04f5053c
	v_lshl_add_u32 v62, v59, 1, s10                             ; d646003e 0029033b
	v_lshl_add_u32 v67, v67, 2, v68                             ; d6460043 05110543
	v_lshl_add_u32 v77, v74, 1, s10                             ; d646004d 0029034a
	v_min_u32_e32 v71, s57, v69                                 ; 268e8a39
	v_add_nc_u32_e32 v82, 0xc0, v0                              ; 4aa400ff 000000c0
	v_add_nc_u32_e32 v69, 1, v69                                ; 4a8a8a81
	v_and_b32_e32 v65, 3, v60                                   ; 36827883
	v_lshrrev_b32_e32 v63, 2, v60                               ; 327e7882
	v_min_u32_e32 v64, s57, v62                                 ; 26807c39
	v_add_nc_u32_e32 v62, 1, v62                                ; 4a7c7c81
	v_and_b32_e32 v72, 3, v67                                   ; 36908683
	v_lshrrev_b32_e32 v70, 2, v67                               ; 328c8682
	v_min_u32_e32 v79, s57, v77                                 ; 269e9a39
	v_add_nc_u32_e32 v77, 1, v77                                ; 4a9a9a81
	v_min_u32_e32 v82, s56, v82                                 ; 26a4a438
	v_min_u32_e32 v69, s57, v69                                 ; 268a8a39
	v_mul_lo_u32 v63, v63, s18                                  ; d72c003f 0000253f
	v_min_u32_e32 v62, s57, v62                                 ; 267c7c39
	v_mul_lo_u32 v70, v70, s18                                  ; d72c0046 00002546
	v_and_b32_e32 v84, 3, v82                                   ; 36a8a483
	v_lshrrev_b32_e32 v83, 5, v82                               ; 32a6a485
	v_bfe_u32 v82, v82, 2, 3                                    ; d6100052 020d0552
	v_lshl_add_u32 v75, v75, 2, v76                             ; d646004b 0531054b
	v_add_lshl_u32 v66, v63, v64, 2                             ; d6470042 020a813f
	v_add_lshl_u32 v63, v63, v62, 2                             ; d647003f 020a7d3f
	v_lshl_add_u32 v83, v83, 2, v84                             ; d6460053 05510553
	v_lshl_add_u32 v85, v82, 1, s10                             ; d6460055 00290352
	v_min_u32_e32 v77, s57, v77                                 ; 269a9a39
	v_add_lshl_u32 v73, v70, v71, 2                             ; d6470049 020a8f46
	v_add_lshl_u32 v70, v70, v69, 2                             ; d6470046 020a8b46
	v_and_b32_e32 v80, 3, v75                                   ; 36a09683
	v_lshrrev_b32_e32 v78, 2, v75                               ; 329c9682
	v_add_lshl_u32 v66, v66, v65, 3                             ; d6470042 020e8342
	v_add_lshl_u32 v63, v63, v65, 3                             ; d647003f 020e833f
	v_lshrrev_b32_e32 v86, 2, v83                               ; 32aca682
	v_and_b32_e32 v88, 3, v83                                   ; 36b0a683
	v_min_u32_e32 v87, s57, v85                                 ; 26aeaa39
	v_add_nc_u32_e32 v85, 1, v85                                ; 4aaaaa81
	v_add_lshl_u32 v73, v73, v72, 3                             ; d6470049 020e9149
	v_add_lshl_u32 v70, v70, v72, 3                             ; d6470046 020e9146
	v_mul_lo_u32 v78, v78, s18                                  ; d72c004e 0000254e
	v_mul_lo_u32 v86, v86, s18                                  ; d72c0056 00002556
	v_min_u32_e32 v85, s57, v85                                 ; 26aaaa39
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
	v_add_nc_u32_e32 v90, 8, v11                                ; 4ab41688
	v_add_nc_u32_e32 v99, 9, v11                                ; 4ac61689
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_and_b32_e32 v91, s19, v90                                 ; 36b6b413
	v_and_b32_e32 v100, s19, v99                                ; 36c8c613
	v_sub_nc_u32_e32 v91, v90, v91                              ; 4cb6b75a
	v_lshrrev_b32_e32 v90, 5, v90                               ; 32b4b485
	v_sub_nc_u32_e32 v100, v99, v100                            ; 4cc8c963
	v_lshrrev_b32_e32 v99, 5, v99                               ; 32c6c685
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshlrev_b32_e32 v93, 2, v91                               ; 30bab682
	v_add_nc_u32_e32 v92, v5, v90                               ; 4ab8b505
	v_add_nc_u32_e32 v108, 8, v40                               ; 4ad85088
	v_cmp_eq_i32_e64 s59, 0, v90                                ; d442003b 0002b480
	v_lshlrev_b32_e32 v102, 2, v100                             ; 30ccc882
	v_add_nc_u32_e32 v101, v5, v99                              ; 4acac705
	v_cmp_gt_u32_e64 s60, s15, v93                              ; d44c003c 0002ba0f
	v_add_nc_u32_e32 v94, 1, v93                                ; 4abcba81
	v_add_nc_u32_e32 v95, 2, v93                                ; 4abeba82
	v_add_nc_u32_e32 v93, 3, v93                                ; 4ababa83
	v_cmp_gt_u32_e64 s58, s9, v92                               ; d44c003a 0002b809
	v_and_b32_e32 v109, s19, v108                               ; 36dad813
	v_add_nc_u32_e32 v104, 2, v102                              ; 4ad0cc82
	v_cmp_gt_u32_e64 s66, s15, v102                             ; d44c0042 0002cc0f
	v_add_nc_u32_e32 v103, 1, v102                              ; 4acecc81
	v_add_nc_u32_e32 v102, 3, v102                              ; 4acccc83
	v_cmp_gt_u32_e64 s61, s15, v94                              ; d44c003d 0002bc0f
	v_cmp_gt_u32_e64 s62, s15, v95                              ; d44c003e 0002be0f
	v_cmp_gt_u32_e64 s63, s15, v93                              ; d44c003f 0002ba0f
	s_and_b32 s58, s58, s28                                     ; 8b3a1c3a
	v_sub_nc_u32_e32 v109, v108, v109                           ; 4cdadb6c
	v_lshrrev_b32_e32 v108, 5, v108                             ; 32d8d885
	v_cmp_gt_u32_e64 s64, s9, v101                              ; d44c0040 0002ca09
	s_and_b32 s58, s58, s59                                     ; 8b3a3b3a
	v_cmp_eq_i32_e64 s65, 0, v99                                ; d4420041 0002c680
	v_add_nc_u32_e32 v117, 9, v40                               ; 4aea5089
	v_cndmask_b32_e64 v96, 0, v3, s58                           ; d5010060 00ea0680
	v_lshlrev_b32_e32 v111, 2, v109                             ; 30deda82
	v_cndmask_b32_e64 v97, 0, v92, s58                          ; d5010061 00eab880
	s_and_b32 s60, s58, s60                                     ; 8b3c3c3a
	s_and_b32 s61, s58, s61                                     ; 8b3d3d3a
	s_and_b32 s62, s58, s62                                     ; 8b3e3e3a
	s_and_b32 s63, s58, s63                                     ; 8b3f3f3a
	v_cndmask_b32_e64 v98, 0, v91, s58                          ; d5010062 00eab680
	v_add_nc_u32_e32 v110, v34, v108                            ; 4adcd922
	v_cmp_gt_u32_e64 s67, s15, v103                             ; d44c0043 0002ce0f
	s_and_b32 s64, s64, s28                                     ; 8b401c40
	v_and_b32_e32 v118, s19, v117                               ; 36ecea13
	v_cmp_gt_u32_e64 s68, s15, v104                             ; d44c0044 0002d00f
	v_cmp_gt_u32_e64 s72, s15, v111                             ; d44c0048 0002de0f
	v_add_nc_u32_e32 v113, 2, v111                              ; 4ae2de82
	v_add_nc_u32_e32 v112, 1, v111                              ; 4ae0de81
	v_add_nc_u32_e32 v111, 3, v111                              ; 4adede83
	v_cmp_gt_u32_e64 s69, s15, v102                             ; d44c0045 0002cc0f
	s_and_b32 s64, s64, s65                                     ; 8b404140
	v_sub_nc_u32_e32 v118, v117, v118                           ; 4ceced75
	v_lshrrev_b32_e32 v117, 5, v117                             ; 32eaea85
	v_cmp_gt_u32_e64 s70, s9, v110                              ; d44c0046 0002dc09
	v_cmp_eq_i32_e64 s71, 0, v108                               ; d4420047 0002d880
	v_cndmask_b32_e64 v106, 0, v101, s64                        ; d501006a 0102ca80
	s_and_b32 s66, s64, s66                                     ; 8b424240
	s_and_b32 s67, s64, s67                                     ; 8b434340
	s_and_b32 s68, s64, s68                                     ; 8b444440
	v_cndmask_b32_e64 v107, 0, v100, s64                        ; d501006b 0102c880
	v_cndmask_b32_e64 v105, 0, v3, s64                          ; d5010069 01020680
	s_and_b32 s69, s64, s69                                     ; 8b454540
	v_cmp_gt_u32_e64 s73, s15, v112                             ; d44c0049 0002e00f
	v_lshlrev_b32_e32 v120, 2, v118                             ; 30f0ec82
	v_add_nc_u32_e32 v119, v34, v117                            ; 4aeeeb22
	v_cmp_gt_u32_e64 s74, s15, v113                             ; d44c004a 0002e20f
	s_and_b32 s70, s70, vcc_lo                                  ; 8b466a46
	v_cmp_gt_u32_e64 s75, s15, v111                             ; d44c004b 0002de0f
	v_cmp_eq_i32_e64 s77, 0, v117                               ; d442004d 0002ea80
	s_and_b32 s70, s70, s71                                     ; 8b464746
	v_cmp_gt_u32_e64 s78, s15, v120                             ; d44c004e 0002f00f
	v_add_nc_u32_e32 v121, 1, v120                              ; 4af2f081
	v_add_nc_u32_e32 v122, 2, v120                              ; 4af4f082
	v_add_nc_u32_e32 v120, 3, v120                              ; 4af0f083
	v_cmp_gt_u32_e64 s76, s9, v119                              ; d44c004c 0002ee09
	s_and_b32 s72, s70, s72                                     ; 8b484846
	v_cndmask_b32_e64 v115, 0, v110, s70                        ; d5010073 011adc80
	s_and_b32 s73, s70, s73                                     ; 8b494946
	v_cndmask_b32_e64 v114, 0, v33, s70                         ; d5010072 011a4280
	s_and_b32 s74, s70, s74                                     ; 8b4a4a46
	v_cndmask_b32_e64 v116, 0, v109, s70                        ; d5010074 011ada80
	s_and_b32 s75, s70, s75                                     ; 8b4b4b46
	v_cmp_gt_u32_e64 s79, s15, v121                             ; d44c004f 0002f20f
	s_and_b32 s76, s76, vcc_lo                                  ; 8b4c6a4c
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s76, s76, s77                                     ; 8b4c4d4c
	v_cndmask_b32_e64 v123, 0, v33, s76                         ; d501007b 01324280
	v_cndmask_b32_e64 v124, 0, v119, s76                        ; d501007c 0132ee80
	v_cndmask_b32_e64 v125, 0, v118, s76                        ; d501007d 0132ec80
	s_clause 0x3                                                ; bf850003
	image_load v[28:29], v[96:98], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081c60
	image_load v[42:43], v[105:107], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082a69
	image_load v[44:45], v[114:116], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082c72
	image_load v[46:47], v[123:125], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082e7b
	v_cmp_gt_u32_e64 s80, s15, v122                             ; d44c0050 0002f40f
	v_cmp_gt_u32_e64 s81, s15, v120                             ; d44c0051 0002f00f
	v_add_nc_u32_e32 v126, 32, v60                              ; 4afc78a0
	v_add_nc_u32_e32 v129, 32, v67                              ; 4b0286a0
	s_and_b32 s78, s76, s78                                     ; 8b4e4e4c
	s_and_b32 s79, s76, s79                                     ; 8b4f4f4c
	v_add_nc_u32_e32 v132, 32, v75                              ; 4b0896a0
	v_add_nc_u32_e32 v135, 32, v83                              ; 4b0ea6a0
	s_and_b32 s80, s76, s80                                     ; 8b50504c
	s_and_b32 s81, s76, s81                                     ; 8b51514c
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
	v_and_b32_e32 v143, s19, v142                               ; 371f1c13
	v_sub_nc_u32_e32 v143, v142, v143                           ; 4d1f1f8e
	v_lshrrev_b32_e32 v142, 5, v142                             ; 331d1c85
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v145, 2, v143                             ; 31231e82
	v_cmp_eq_i32_e64 s83, 0, v142                               ; d4420053 00031c80
	v_add_nc_u32_e32 v144, v5, v142                             ; 4b211d05
	v_add_nc_u32_e32 v146, 1, v145                              ; 4b252281
	v_cmp_gt_u32_e64 s84, s15, v145                             ; d44c0054 0003220f
	v_add_nc_u32_e32 v147, 2, v145                              ; 4b272282
	v_dual_mov_b32 v138, 0xffff :: v_dual_add_nc_u32 v145, 3, v145 ; ca2000ff 8a912283 0000ffff
	v_cmp_gt_u32_e64 s82, s9, v144                              ; d44c0052 00032009
	v_cmp_gt_u32_e64 s85, s15, v146                             ; d44c0055 0003240f
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a4
	v_cmp_gt_u32_e64 s86, s15, v147                             ; d44c0056 0003260f
	s_and_b32 s82, s82, s28                                     ; 8b521c52
	s_and_b32 s82, s82, s83                                     ; 8b525352
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v149, 0, v144, s82                        ; d5010095 014b2080
	v_cndmask_b32_e64 v150, 0, v143, s82                        ; d5010096 014b1e80
	v_cndmask_b32_e64 v148, 0, v3, s82                          ; d5010094 014a0680
	image_load v[56:57], v[148:150], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00083894
	v_add_nc_u32_e32 v156, 17, v11                              ; 4b381691
	v_cmp_gt_u32_e64 s87, s15, v145                             ; d44c0057 0003220f
	v_cndmask_b32_e64 v140, 0, v138, s20                        ; d501008c 00531480
	v_cndmask_b32_e64 v141, 0, v138, s23                        ; d501008d 005f1480
	v_cndmask_b32_e64 v139, 0, v138, s21                        ; d501008b 00571480
	s_and_b32 s84, s82, s84                                     ; 8b545452
	s_and_b32 s85, s82, s85                                     ; 8b555552
	s_and_b32 s86, s82, s86                                     ; 8b565652
	v_cndmask_b32_e64 v151, 0, v138, s22                        ; d5010097 005b1480
	v_and_b32_e32 v157, s19, v156                               ; 373b3813
	v_cndmask_b32_e64 v152, 0, v138, s40                        ; d5010098 00a31480
	v_cndmask_b32_e64 v153, 0, v138, s31                        ; d5010099 007f1480
	s_and_b32 s87, s82, s87                                     ; 8b575752
	v_cndmask_b32_e64 v154, 0, v138, s42                        ; d501009a 00ab1480
	v_lshl_or_b32 v139, v139, 16, v140                          ; d656008b 0631218b
	v_cndmask_b32_e64 v155, 0, v138, s41                        ; d501009b 00a71480
	v_lshl_or_b32 v141, v141, 16, v151                          ; d656008d 065d218d
	v_sub_nc_u32_e32 v157, v156, v157                           ; 4d3b3b9c
	v_lshrrev_b32_e32 v156, 5, v156                             ; 33393885
	v_lshl_or_b32 v152, v152, 16, v153                          ; d6560098 06652198
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_lshlrev_b32_e32 v159, 2, v157                             ; 313f3a82
	v_cmp_eq_i32_e64 s89, 0, v156                               ; d4420059 00033880
	v_add_nc_u32_e32 v158, v5, v156                             ; 4b3d3905
	v_add_nc_u32_e32 v160, 1, v159                              ; 4b413e81
	v_add_nc_u32_e32 v161, 2, v159                              ; 4b433e82
	v_cmp_gt_u32_e64 s90, s15, v159                             ; d44c005a 00033e0f
	v_cmp_gt_u32_e64 s88, s9, v158                              ; d44c0058 00033c09
	s_and_b32 s88, s88, s28                                     ; 8b581c58
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s88, s88, s89                                     ; 8b585958
	v_cndmask_b32_e64 v164, 0, v157, s88                        ; d50100a4 01633a80
	v_cndmask_b32_e64 v162, 0, v3, s88                          ; d50100a2 01620680
	v_cndmask_b32_e64 v163, 0, v158, s88                        ; d50100a3 01633c80
	image_load v[72:73], v[162:164], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000848a2
	v_add_nc_u32_e32 v159, 3, v159                              ; 4b3f3e83
	v_add_nc_u32_e32 v169, 16, v40                              ; 4b525090
	v_cmp_gt_u32_e64 s91, s15, v160                             ; d44c005b 0003400f
	v_cmp_gt_u32_e64 s92, s15, v161                             ; d44c005c 0003420f
	s_and_b32 s90, s88, s90                                     ; 8b5a5a58
	v_lshl_or_b32 v154, v154, 16, v155                          ; d656009a 066d219a
	v_cndmask_b32_e64 v165, 0, v138, s47                        ; d50100a5 00bf1480
	v_cndmask_b32_e64 v166, 0, v138, s46                        ; d50100a6 00bb1480
	v_cmp_gt_u32_e64 s93, s15, v159                             ; d44c005d 00033e0f
	v_cndmask_b32_e64 v167, 0, v138, s49                        ; d50100a7 00c71480
	v_and_b32_e32 v170, s19, v169                               ; 37555213
	v_cndmask_b32_e64 v168, 0, v138, s48                        ; d50100a8 00c31480
	s_and_b32 s91, s88, s91                                     ; 8b5b5b58
	s_and_b32 s92, s88, s92                                     ; 8b5c5c58
	v_lshl_or_b32 v165, v165, 16, v166                          ; d65600a5 069921a5
	s_and_b32 s93, s88, s93                                     ; 8b5d5d58
	v_sub_nc_u32_e32 v170, v169, v170                           ; 4d5555a9
	v_lshrrev_b32_e32 v169, 5, v169                             ; 33535285
	v_lshl_or_b32 v167, v167, 16, v168                          ; d65600a7 06a121a7
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_lshlrev_b32_e32 v172, 2, v170                             ; 31595482
	v_add_nc_u32_e32 v171, v34, v169                            ; 4b575322
	v_cmp_eq_i32_e64 s95, 0, v169                               ; d442005f 00035280
	v_add_nc_u32_e32 v174, 2, v172                              ; 4b5d5882
	v_add_nc_u32_e32 v173, 1, v172                              ; 4b5b5881
	v_cmp_gt_u32_e64 s96, s15, v172                             ; d44c0060 0003580f
	v_cmp_gt_u32_e64 s94, s9, v171                              ; d44c005e 00035609
	s_and_b32 s94, s94, vcc_lo                                  ; 8b5e6a5e
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s94, s94, s95                                     ; 8b5e5f5e
	v_cndmask_b32_e64 v175, 0, v33, s94                         ; d50100af 017a4280
	v_cndmask_b32_e64 v176, 0, v171, s94                        ; d50100b0 017b5680
	v_cndmask_b32_e64 v177, 0, v170, s94                        ; d50100b1 017b5480
	image_load v[80:81], v[175:177], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000850af
	v_add_nc_u32_e32 v172, 3, v172                              ; 4b595883
	v_add_nc_u32_e32 v182, 17, v40                              ; 4b6c5091
	v_cmp_gt_u32_e64 s98, s15, v174                             ; d44c0062 00035c0f
	v_cmp_gt_u32_e64 s97, s15, v173                             ; d44c0061 00035a0f
	s_and_b32 s96, s94, s96                                     ; 8b60605e
	v_cndmask_b32_e64 v178, 0, v138, s53                        ; d50100b2 00d71480
	v_cndmask_b32_e64 v179, 0, v138, s52                        ; d50100b3 00d31480
	v_cndmask_b32_e64 v180, 0, v138, s55                        ; d50100b4 00df1480
	v_cmp_gt_u32_e64 s99, s15, v172                             ; d44c0063 0003580f
	v_and_b32_e32 v183, s19, v182                               ; 376f6c13
	v_cndmask_b32_e64 v181, 0, v138, s54                        ; d50100b5 00db1480
	s_and_b32 s97, s94, s97                                     ; 8b61615e
	s_and_b32 s98, s94, s98                                     ; 8b62625e
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_lshl_or_b32 v178, v178, 16, v179                          ; d65600b2 06cd21b2
	s_and_b32 s99, s94, s99                                     ; 8b63635e
	v_sub_nc_u32_e32 v183, v182, v183                           ; 4d6f6fb6
	v_lshrrev_b32_e32 v182, 5, v182                             ; 336d6c85
	v_lshl_or_b32 v180, v180, 16, v181                          ; d65600b4 06d521b4
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_lshlrev_b32_e32 v185, 2, v183                             ; 31736e82
	v_add_nc_u32_e32 v184, v34, v182                            ; 4b716d22
	v_cmp_eq_i32_e64 s101, 0, v182                              ; d4420065 00036c80
	v_add_nc_u32_e32 v186, 1, v185                              ; 4b757281
	v_cmp_gt_u32_e64 s102, s15, v185                            ; d44c0066 0003720f
	v_add_nc_u32_e32 v187, 2, v185                              ; 4b777282
	v_cmp_gt_u32_e64 s100, s9, v184                             ; d44c0064 00037009
	s_and_b32 s100, s100, vcc_lo                                ; 8b646a64
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s100, s100, s101                                  ; 8b646564
	v_cndmask_b32_e64 v188, 0, v33, s100                        ; d50100bc 01924280
	v_cndmask_b32_e64 v190, 0, v183, s100                       ; d50100be 01936e80
	v_cndmask_b32_e64 v189, 0, v184, s100                       ; d50100bd 01937080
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
	v_cmp_gt_u32_e64 s103, s15, v186                            ; d44c0067 0003740f
	v_add_nc_u32_e32 v194, 64, v67                              ; 4b8486c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v195, 2, v194                             ; 33878482
	v_cmp_gt_u32_e64 s104, s15, v187                            ; d44c0068 0003760f
	v_and_b32_e32 v194, 3, v194                                 ; 37858483
	v_mul_lo_u32 v195, v195, s18                                ; d72c00c3 000025c3
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v196, v195, v71, 2                           ; d64700c4 020a8fc3
	v_add_lshl_u32 v195, v195, v69, 2                           ; d64700c3 020a8bc3
	v_add_lshl_u32 v196, v196, v194, 3                          ; d64700c4 020f85c4
	v_add_lshl_u32 v195, v195, v194, 3                          ; d64700c3 020f85c3
	s_and_b32 s102, s100, s102                                  ; 8b666664
	v_add_nc_u32_e32 v197, 64, v75                              ; 4b8a96c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v198, 2, v197                             ; 338d8a82
	v_cmp_gt_u32_e64 s105, s15, v185                            ; d44c0069 0003720f
	v_and_b32_e32 v197, 3, v197                                 ; 378b8a83
	v_mul_lo_u32 v198, v198, s18                                ; d72c00c6 000025c6
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v199, v198, v79, 2                           ; d64700c7 020a9fc6
	v_add_lshl_u32 v198, v198, v77, 2                           ; d64700c6 020a9bc6
	v_add_lshl_u32 v199, v199, v197, 3                          ; d64700c7 020f8bc7
	v_add_lshl_u32 v198, v198, v197, 3                          ; d64700c6 020f8bc6
	s_and_b32 s103, s100, s103                                  ; 8b676764
	v_add_nc_u32_e32 v200, 64, v83                              ; 4b90a6c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_lshrrev_b32_e32 v201, 2, v200                             ; 33939082
	s_and_b32 s104, s100, s104                                  ; 8b686864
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
	s_and_b32 s105, s100, s105                                  ; 8b696964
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
	v_cndmask_b32_e64 v203, 0, v138, s61                        ; d50100cb 00f71480
	v_cndmask_b32_e64 v204, 0, v138, s60                        ; d50100cc 00f31480
	v_cndmask_b32_e64 v205, 0, v138, s63                        ; d50100cd 00ff1480
	v_cndmask_b32_e64 v206, 0, v138, s62                        ; d50100ce 00fb1480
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
	v_cndmask_b32_e64 v207, 0, v138, s67                        ; d50100cf 010f1480
	v_cndmask_b32_e64 v208, 0, v138, s66                        ; d50100d0 010b1480
	v_cndmask_b32_e64 v209, 0, v138, s69                        ; d50100d1 01171480
	v_cndmask_b32_e64 v210, 0, v138, s68                        ; d50100d2 01131480
	v_cndmask_b32_e64 v211, 0, v138, s73                        ; d50100d3 01271480
	v_cndmask_b32_e64 v212, 0, v138, s72                        ; d50100d4 01231480
	v_cndmask_b32_e64 v213, 0, v138, s75                        ; d50100d5 012f1480
	v_cndmask_b32_e64 v214, 0, v138, s74                        ; d50100d6 012b1480
	v_cndmask_b32_e64 v215, 0, v138, s79                        ; d50100d7 013f1480
	v_cndmask_b32_e64 v216, 0, v138, s78                        ; d50100d8 013b1480
	v_cndmask_b32_e64 v217, 0, v138, s81                        ; d50100d9 01471480
	v_cndmask_b32_e64 v218, 0, v138, s80                        ; d50100da 01431480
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
	s_bfe_u32 vcc_hi, s13, 0x40015                              ; 936bff0d 00040015
	v_and_b32_e32 v220, 15, v219                                ; 37b9b68f
	s_mul_i32 s0, vcc_hi, 0xa00                                 ; 9600ff6b 00000a00
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c9
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_lshlrev_b32_e32 v222, 1, v220                             ; 31bdb881
	v_mad_u32_u24 v221, 0x50, v220, s0                          ; d60b00dd 0003b8ff 00000050
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_lshr_b32 s1, s13, 3                                       ; 8501830d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_lshl_add_u32 v223, s1, 4, v222                            ; d64600df 07790801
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
	s_add_u32 s4, s13, 16                                       ; 8004900d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_lshr_b32 s5, s4, 3                                        ; 85058304
	v_lshl_add_u32 v222, s5, 4, v222                            ; d64600de 07790805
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
	v_and_b32_e32 v225, s19, v224                               ; 37c3c013
	v_sub_nc_u32_e32 v225, v224, v225                           ; 4dc3c3e0
	v_lshrrev_b32_e32 v224, 5, v224                             ; 33c1c085
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v227, 2, v225                             ; 31c7c282
	v_cmp_eq_i32_e64 s8, 0, v224                                ; d4420008 0003c080
	v_add_nc_u32_e32 v226, v5, v224                             ; 4bc5c105
	v_add_nc_u32_e32 v228, 1, v227                              ; 4bc9c681
	v_add_nc_u32_e32 v229, 2, v227                              ; 4bcbc682
	v_cmp_gt_u32_e64 s12, s15, v227                             ; d44c000c 0003c60f
	v_cmp_gt_u32_e64 s6, s9, v226                               ; d44c0006 0003c409
	s_and_b32 s6, s6, s28                                       ; 8b061c06
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s6, s6, s8                                        ; 8b060806
	v_cndmask_b32_e64 v232, 0, v225, s6                         ; d50100e8 001bc280
	v_cndmask_b32_e64 v230, 0, v3, s6                           ; d50100e6 001a0680
	v_cndmask_b32_e64 v231, 0, v226, s6                         ; d50100e7 001bc480
	image_load v[6:7], v[230:232], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000806e6
	ds_load_u16_d16_hi v168, v223 offset:7568                   ; da9c1d90 a80000df
	ds_load_u16_d16 v169, v223 offset:7712                      ; da981e20 a90000df
	ds_load_u16_d16_hi v169, v223 offset:7856                   ; da9c1eb0 a90000df
	ds_load_u16_d16 v170, v223 offset:8000                      ; da981f40 aa0000df
	ds_load_u16_d16_hi v170, v223 offset:8144                   ; da9c1fd0 aa0000df
	ds_load_u16_d16 v171, v223 offset:8288                      ; da982060 ab0000df
	ds_load_u16_d16_hi v171, v223 offset:8432                   ; da9c20f0 ab0000df
	v_add_nc_u32_e32 v227, 3, v227                              ; 4bc7c683
	v_cmp_gt_u32_e64 s14, s15, v228                             ; d44c000e 0003c80f
	v_cmp_gt_u32_e64 s20, s15, v229                             ; d44c0014 0003ca0f
	s_and_b32 s12, s6, s12                                      ; 8b0c0c06
	v_add_nc_u32_e32 v11, 25, v11                               ; 4a161699
	v_cmp_gt_u32_e64 s21, s15, v227                             ; d44c0015 0003c60f
	s_and_b32 s14, s6, s14                                      ; 8b0e0e06
	s_and_b32 s20, s6, s20                                      ; 8b141406
	v_and_b32_e32 v233, s19, v11                                ; 37d21613
	s_and_b32 s21, s6, s21                                      ; 8b151506
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v233, v11, v233                            ; 4dd3d30b
	v_lshrrev_b32_e32 v11, 5, v11                               ; 32161685
	v_lshlrev_b32_e32 v234, 2, v233                             ; 31d5d282
	v_cmp_eq_i32_e64 s23, 0, v11                                ; d4420017 00021680
	v_add_nc_u32_e32 v5, v5, v11                                ; 4a0a1705
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c3
	v_add_nc_u32_e32 v236, 2, v234                              ; 4bd9d482
	v_add_nc_u32_e32 v235, 1, v234                              ; 4bd7d481
	v_cmp_gt_u32_e64 s22, s9, v5                                ; d44c0016 00020a09
	s_and_b32 s22, s22, s28                                     ; 8b161c16
	s_and_b32 s22, s22, s23                                     ; 8b161716
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v239, 0, v233, s22                        ; d50100ef 005bd280
	v_cndmask_b32_e64 v237, 0, v3, s22                          ; d50100ed 005a0680
	v_cndmask_b32_e64 v238, 0, v5, s22                          ; d50100ee 005a0a80
	image_load v[4:5], v[237:239], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000804ed
	v_cmp_gt_u32_e64 s28, s15, v234                             ; d44c001c 0003d40f
	ds_load_u16_d16 v172, v223 offset:8576                      ; da982180 ac0000df
	ds_load_u16_d16_hi v172, v223 offset:8720                   ; da9c2210 ac0000df
	ds_load_u16_d16 v173, v223 offset:8864                      ; da9822a0 ad0000df
	ds_load_u16_d16_hi v173, v223 offset:9008                   ; da9c2330 ad0000df
	ds_load_u16_d16 v174, v223 offset:9152                      ; da9823c0 ae0000df
	ds_load_u16_d16_hi v174, v223 offset:9296                   ; da9c2450 ae0000df
	ds_load_u16_d16 v175, v223 offset:9440                      ; da9824e0 af0000df
	v_add_nc_u32_e32 v234, 3, v234                              ; 4bd5d483
	v_cmp_gt_u32_e64 s30, s15, v236                             ; d44c001e 0003d80f
	v_cmp_gt_u32_e64 s29, s15, v235                             ; d44c001d 0003d60f
	v_add_nc_u32_e32 v240, 24, v40                              ; 4be05098
	s_and_b32 s28, s22, s28                                     ; 8b1c1c16
	v_cmp_gt_u32_e64 s31, s15, v234                             ; d44c001f 0003d40f
	s_and_b32 s29, s22, s29                                     ; 8b1d1d16
	s_and_b32 s30, s22, s30                                     ; 8b1e1e16
	v_and_b32_e32 v241, s19, v240                               ; 37e3e013
	s_and_b32 s31, s22, s31                                     ; 8b1f1f16
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v241, v240, v241                           ; 4de3e3f0
	v_lshrrev_b32_e32 v240, 5, v240                             ; 33e1e085
	v_lshlrev_b32_e32 v243, 2, v241                             ; 31e7e282
	v_cmp_eq_i32_e64 s41, 0, v240                               ; d4420029 0003e080
	v_add_nc_u32_e32 v242, v34, v240                            ; 4be5e122
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d3
	v_cmp_gt_u32_e64 s42, s15, v243                             ; d44c002a 0003e60f
	v_add_nc_u32_e32 v244, 1, v243                              ; 4be9e681
	v_add_nc_u32_e32 v245, 2, v243                              ; 4bebe682
	v_cmp_gt_u32_e64 s40, s9, v242                              ; d44c0028 0003e409
	s_and_b32 s40, s40, vcc_lo                                  ; 8b286a28
	s_and_b32 s40, s40, s41                                     ; 8b282928
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v246, 0, v33, s40                         ; d50100f6 00a24280
	v_cndmask_b32_e64 v248, 0, v241, s40                        ; d50100f8 00a3e280
	v_cndmask_b32_e64 v247, 0, v242, s40                        ; d50100f7 00a3e480
	image_load v[8:9], v[246:248], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000808f6
	ds_load_u16_d16_hi v175, v223 offset:9584                   ; da9c2570 af0000df
	ds_load_u16_d16 v176, v222 offset:7424                      ; da981d00 b00000de
	ds_load_u16_d16_hi v176, v222 offset:7568                   ; da9c1d90 b00000de
	ds_load_u16_d16 v177, v222 offset:7712                      ; da981e20 b10000de
	ds_load_u16_d16_hi v177, v222 offset:7856                   ; da9c1eb0 b10000de
	ds_load_u16_d16 v178, v222 offset:8000                      ; da981f40 b20000de
	ds_load_u16_d16_hi v178, v222 offset:8144                   ; da9c1fd0 b20000de
	v_add_nc_u32_e32 v243, 3, v243                              ; 4be7e683
	v_cmp_gt_u32_e64 s43, s15, v244                             ; d44c002b 0003e80f
	v_cmp_gt_u32_e64 s44, s15, v245                             ; d44c002c 0003ea0f
	s_and_b32 s42, s40, s42                                     ; 8b2a2a28
	v_add_nc_u32_e32 v40, 25, v40                               ; 4a505099
	v_cmp_gt_u32_e64 s45, s15, v243                             ; d44c002d 0003e60f
	s_and_b32 s43, s40, s43                                     ; 8b2b2b28
	s_and_b32 s44, s40, s44                                     ; 8b2c2c28
	v_and_b32_e32 v249, s19, v40                                ; 37f25013
	s_and_b32 s45, s40, s45                                     ; 8b2d2d28
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v249, v40, v249                            ; 4df3f328
	v_lshrrev_b32_e32 v40, 5, v40                               ; 32505085
	v_lshlrev_b32_e32 v250, 2, v249                             ; 31f5f282
	v_add_nc_u32_e32 v34, v34, v40                              ; 4a445122
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_nc_u32_e32 v251, 1, v250                              ; 4bf7f481
	v_add_nc_u32_e32 v252, 2, v250                              ; 4bf9f482
	v_cmp_gt_u32_e64 s46, s15, v250                             ; d44c002e 0003f40f
	v_cmp_gt_u32_e64 s9, s9, v34                                ; d44c0009 00024409
	s_and_b32 s9, s9, vcc_lo                                    ; 8b096a09
	v_cmp_eq_i32_e32 vcc_lo, 0, v40                             ; 7c845080
	s_and_b32 vcc_lo, s9, vcc_lo                                ; 8b6a6a09
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d9
	v_dual_cndmask_b32 v254, 0, v34 :: v_dual_cndmask_b32 v255, 0, v249 ; ca524480 fefff280
	v_dual_cndmask_b32 v253, 0, v33 :: v_dual_add_nc_u32 v250, 3, v250 ; ca604280 fdfbf483
	image_load v[10:11], v[253:255], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080afd
	ds_load_u16_d16 v179, v222 offset:8288                      ; da982060 b30000de
	s_movk_i32 s49, 0x60                                        ; b0310060
	v_add_nc_u32_e32 v60, s49, v60                              ; 4a787831
	v_cmp_gt_u32_e64 s47, s15, v251                             ; d44c002f 0003f60f
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v253, 2, v60                              ; 33fa7882
	v_and_b32_e32 v60, 3, v60                                   ; 36787883
	v_mul_lo_u32 v253, v253, s18                                ; d72c00fd 000025fd
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v64, v253, v64, 2                            ; d6470040 020a81fd
	v_add_lshl_u32 v253, v253, v62, 2                           ; d64700fd 020a7dfd
	v_add_lshl_u32 v64, v64, v60, 3                             ; d6470040 020e7940
	v_cmp_gt_u32_e64 s48, s15, v252                             ; d44c0030 0003f80f
	v_add_nc_u32_e32 v67, s49, v67                              ; 4a868631
	v_add_lshl_u32 v253, v253, v60, 3                           ; d64700fd 020e79fd
	s_and_b32 s46, vcc_lo, s46                                  ; 8b2e2e6a
	v_lshrrev_b32_e32 v254, 2, v67                              ; 33fc8682
	v_and_b32_e32 v67, 3, v67                                   ; 36868683
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v254, v254, s18                                ; d72c00fe 000025fe
	v_add_lshl_u32 v71, v254, v71, 2                            ; d6470047 020a8ffe
	v_add_lshl_u32 v254, v254, v69, 2                           ; d64700fe 020a8bfe
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v71, v71, v67, 3                             ; d6470047 020e8747
	v_cmp_gt_u32_e64 s15, s15, v250                             ; d44c000f 0003f40f
	v_add_nc_u32_e32 v75, s49, v75                              ; 4a969631
	v_add_lshl_u32 v254, v254, v67, 3                           ; d64700fe 020e87fe
	s_and_b32 s47, vcc_lo, s47                                  ; 8b2f2f6a
	v_lshrrev_b32_e32 v255, 2, v75                              ; 33fe9682
	v_and_b32_e32 v75, 3, v75                                   ; 36969683
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v255, v255, s18                                ; d72c00ff 000025ff
	v_add_lshl_u32 v79, v255, v79, 2                            ; d647004f 020a9fff
	v_add_lshl_u32 v255, v255, v77, 2                           ; d64700ff 020a9bff
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v79, v79, v75, 3                             ; d647004f 020e974f
	v_add_lshl_u32 v255, v255, v75, 3                           ; d64700ff 020e97ff
	s_clause 0x5                                                ; bf850005
	buffer_load_b64 v[12:13], v64, s[24:27], 0 offen            ; e0540000 80460c40
	buffer_load_b64 v[14:15], v253, s[24:27], 0 offen           ; e0540000 80460efd
	buffer_load_b64 v[24:25], v71, s[24:27], 0 offen            ; e0540000 80461847
	buffer_load_b64 v[26:27], v254, s[24:27], 0 offen           ; e0540000 80461afe
	buffer_load_b64 v[36:37], v79, s[24:27], 0 offen            ; e0540000 8046244f
	buffer_load_b64 v[38:39], v255, s[24:27], 0 offen           ; e0540000 804626ff
	v_add_nc_u32_e32 v83, s49, v83                              ; 4aa6a631
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_lshrrev_b32_e32 v255, 2, v83                              ; 33fea682
	v_and_b32_e32 v83, 3, v83                                   ; 36a6a683
	v_mul_lo_u32 v255, v255, s18                                ; d72c00ff 000025ff
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v87, v255, v87, 2                            ; d6470057 020aafff
	v_add_lshl_u32 v255, v255, v85, 2                           ; d64700ff 020aabff
	v_add_lshl_u32 v87, v87, v83, 3                             ; d6470057 020ea757
	v_add_lshl_u32 v255, v255, v83, 3                           ; d64700ff 020ea7ff
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[60:61], v87, s[24:27], 0 offen            ; e0540000 80463c57
	buffer_load_b64 v[62:63], v255, s[24:27], 0 offen           ; e0540000 80463eff
	ds_load_u16_d16_hi v179, v222 offset:8432                   ; da9c20f0 b30000de
	ds_load_u16_d16 v180, v222 offset:8576                      ; da982180 b40000de
	ds_load_u16_d16_hi v180, v222 offset:8720                   ; da9c2210 b40000de
	ds_load_u16_d16 v181, v222 offset:8864                      ; da9822a0 b50000de
	ds_load_u16_d16_hi v181, v222 offset:9008                   ; da9c2330 b50000de
	ds_load_u16_d16 v182, v222 offset:9152                      ; da9823c0 b60000de
	ds_load_u16_d16_hi v182, v222 offset:9296                   ; da9c2450 b60000de
	ds_load_u16_d16 v183, v222 offset:9440                      ; da9824e0 b70000de
	ds_load_u16_d16_hi v183, v222 offset:9584                   ; da9c2570 b70000de
	s_and_b32 s48, vcc_lo, s48                                  ; 8b30306a
	s_and_b32 s15, vcc_lo, s15                                  ; 8b0f0f6a
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v76, v28, v203                                ; 3699971c
	v_and_b32_e32 v77, v29, v205                                ; 369b9b1d
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v78, v42, v207                                ; 369d9f2a
	v_and_b32_e32 v79, v43, v209                                ; 369fa32b
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[64:71], v[16:23], v[128:135], 0   ; cc404040 1a030110
	v_wmma_f32_16x16x16_f16 v[184:191], v[120:127], v[128:135], 0 ; cc4040b8 1a030178
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v40, v44, v211                                ; 3651a72c
	v_and_b32_e32 v41, v45, v213                                ; 3653ab2d
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v42, v46, v215                                ; 3655af2e
	v_and_b32_e32 v43, v47, v217                                ; 3657b32f
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[16:23], v[144:151], 0 ; cc404080 1a032110
	v_wmma_f32_16x16x16_f16 v[16:23], v[120:127], v[144:151], 0 ; cc404010 1a032178
	ds_store_b128 v2, v[76:79] offset:2560                      ; db7c0a00 00004c02
	ds_store_b128 v32, v[40:43] offset:2560                     ; db7c0a00 00002820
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
	v_wmma_f32_16x16x16_f16 v[64:71], v[152:159], v[168:175], v[64:71] ; cc404040 1d035198
	v_wmma_f32_16x16x16_f16 v[184:191], v[160:167], v[168:175], v[184:191] ; cc4040b8 1ee351a0
	v_cndmask_b32_e64 v255, 0, v138, s85                        ; d50100ff 01571480
	ds_load_b64 v[40:41], v221 offset:2560                      ; d9d80a00 280000dd
	ds_load_b64 v[42:43], v221 offset:2568                      ; d9d80a08 2a0000dd
	ds_load_b64 v[44:45], v221 offset:2576                      ; d9d80a10 2c0000dd
	ds_load_b64 v[46:47], v221 offset:2584                      ; d9d80a18 2e0000dd
	ds_load_b64 v[48:49], v221 offset:3840                      ; d9d80f00 300000dd
	ds_load_b64 v[50:51], v221 offset:3848                      ; d9d80f08 320000dd
	ds_load_b64 v[52:53], v221 offset:3856                      ; d9d80f10 340000dd
	ds_load_b64 v[54:55], v221 offset:3864                      ; d9d80f18 360000dd
	ds_load_u16_d16 v88, v223 offset:9728                       ; da982600 580000df
	ds_load_u16_d16_hi v88, v223 offset:9872                    ; da9c2690 580000df
	ds_load_u16_d16 v89, v223 offset:10016                      ; da982720 590000df
	ds_load_u16_d16_hi v89, v223 offset:10160                   ; da9c27b0 590000df
	ds_load_u16_d16 v90, v223 offset:10304                      ; da982840 5a0000df
	ds_load_u16_d16_hi v90, v223 offset:10448                   ; da9c28d0 5a0000df
	ds_load_u16_d16 v91, v223 offset:10592                      ; da982960 5b0000df
	ds_load_u16_d16_hi v91, v223 offset:10736                   ; da9c29f0 5b0000df
	ds_load_u16_d16 v92, v223 offset:10880                      ; da982a80 5c0000df
	ds_load_u16_d16_hi v92, v223 offset:11024                   ; da9c2b10 5c0000df
	ds_load_u16_d16 v93, v223 offset:11168                      ; da982ba0 5d0000df
	ds_load_u16_d16_hi v93, v223 offset:11312                   ; da9c2c30 5d0000df
	ds_load_u16_d16 v94, v223 offset:11456                      ; da982cc0 5e0000df
	ds_load_u16_d16_hi v94, v223 offset:11600                   ; da9c2d50 5e0000df
	ds_load_u16_d16 v95, v223 offset:11744                      ; da982de0 5f0000df
	ds_load_u16_d16_hi v95, v223 offset:11888                   ; da9c2e70 5f0000df
	ds_load_u16_d16 v120, v222 offset:9728                      ; da982600 780000de
	ds_load_u16_d16_hi v120, v222 offset:9872                   ; da9c2690 780000de
	ds_load_u16_d16 v121, v222 offset:10016                     ; da982720 790000de
	ds_load_u16_d16_hi v121, v222 offset:10160                  ; da9c27b0 790000de
	ds_load_u16_d16 v122, v222 offset:10304                     ; da982840 7a0000de
	ds_load_u16_d16_hi v122, v222 offset:10448                  ; da9c28d0 7a0000de
	ds_load_u16_d16 v123, v222 offset:10592                     ; da982960 7b0000de
	ds_load_u16_d16_hi v123, v222 offset:10736                  ; da9c29f0 7b0000de
	ds_load_u16_d16 v124, v222 offset:10880                     ; da982a80 7c0000de
	ds_load_u16_d16_hi v124, v222 offset:11024                  ; da9c2b10 7c0000de
	ds_load_u16_d16 v125, v222 offset:11168                     ; da982ba0 7d0000de
	ds_load_u16_d16_hi v125, v222 offset:11312                  ; da9c2c30 7d0000de
	ds_load_u16_d16 v126, v222 offset:11456                     ; da982cc0 7e0000de
	ds_load_u16_d16_hi v126, v222 offset:11600                  ; da9c2d50 7e0000de
	ds_load_u16_d16 v127, v222 offset:11744                     ; da982de0 7f0000de
	ds_load_u16_d16_hi v127, v222 offset:11888                  ; da9c2e70 7f0000de
	ds_load_b64 v[144:145], v221 offset:2592                    ; d9d80a20 900000dd
	ds_load_b64 v[146:147], v221 offset:2600                    ; d9d80a28 920000dd
	ds_load_b64 v[148:149], v221 offset:2608                    ; d9d80a30 940000dd
	ds_load_b64 v[150:151], v221 offset:2616                    ; d9d80a38 960000dd
	v_cndmask_b32_e64 v1, 0, v138, s84                          ; d5010001 01531480
	v_cndmask_b32_e64 v3, 0, v138, s87                          ; d5010003 015f1480
	v_cndmask_b32_e64 v28, 0, v138, s86                         ; d501001c 015b1480
	v_wmma_f32_16x16x16_f16 v[128:135], v[152:159], v[176:183], v[128:135] ; cc404080 1e036198
	v_wmma_f32_16x16x16_f16 v[16:23], v[160:167], v[176:183], v[16:23] ; cc404010 1c4361a0
	v_lshl_or_b32 v255, v255, 16, v1                            ; d65600ff 040521ff
	v_lshl_or_b32 v3, v3, 16, v28                               ; d6560003 04712103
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
	ds_load_u16_d16 v168, v222 offset:12032                     ; da982f00 a80000de
	ds_load_u16_d16_hi v168, v222 offset:12176                  ; da9c2f90 a80000de
	ds_load_u16_d16 v169, v222 offset:12320                     ; da983020 a90000de
	ds_load_u16_d16_hi v169, v222 offset:12464                  ; da9c30b0 a90000de
	ds_load_u16_d16 v170, v222 offset:12608                     ; da983140 aa0000de
	ds_load_u16_d16_hi v170, v222 offset:12752                  ; da9c31d0 aa0000de
	ds_load_u16_d16 v171, v222 offset:12896                     ; da983260 ab0000de
	ds_load_u16_d16_hi v171, v222 offset:13040                  ; da9c32f0 ab0000de
	ds_load_u16_d16 v172, v222 offset:13184                     ; da983380 ac0000de
	ds_load_u16_d16_hi v172, v222 offset:13328                  ; da9c3410 ac0000de
	ds_load_u16_d16 v173, v222 offset:13472                     ; da9834a0 ad0000de
	ds_load_u16_d16_hi v173, v222 offset:13616                  ; da9c3530 ad0000de
	ds_load_u16_d16 v174, v222 offset:13760                     ; da9835c0 ae0000de
	ds_load_u16_d16_hi v174, v222 offset:13904                  ; da9c3650 ae0000de
	ds_load_u16_d16 v175, v222 offset:14048                     ; da9836e0 af0000de
	ds_load_u16_d16_hi v175, v222 offset:14192                  ; da9c3770 af0000de
	v_cndmask_b32_e64 v29, 0, v138, s91                         ; d501001d 016f1480
	v_cndmask_b32_e64 v31, 0, v138, s90                         ; d501001f 016b1480
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[64:71], v[40:47], v[88:95], v[64:71] ; cc404040 1d02b128
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[40:47], v[120:127], v[128:135] ; cc404080 1e02f128
	s_waitcnt vmcnt(23)                                         ; bf895ff7
	v_and_b32_e32 v40, v56, v255                                ; 3651ff38
	v_and_b32_e32 v41, v57, v3                                  ; 36520739
	v_cndmask_b32_e64 v33, 0, v138, s93                         ; d5010021 01771480
	v_cndmask_b32_e64 v34, 0, v138, s92                         ; d5010022 01731480
	v_cndmask_b32_e64 v35, 0, v138, s97                         ; d5010023 01871480
	v_cndmask_b32_e64 v58, 0, v138, s96                         ; d501003a 01831480
	v_cndmask_b32_e64 v75, 0, v138, s99                         ; d501004b 018f1480
	v_cndmask_b32_e64 v76, 0, v138, s98                         ; d501004c 018b1480
	v_lshl_or_b32 v29, v29, 16, v31                             ; d656001d 047d211d
	v_cndmask_b32_e64 v77, 0, v138, s103                        ; d501004d 019f1480
	v_cndmask_b32_e64 v78, 0, v138, s102                        ; d501004e 019b1480
	v_cndmask_b32_e64 v79, 0, v138, s105                        ; d501004f 01a71480
	v_cndmask_b32_e64 v83, 0, v138, s104                        ; d5010053 01a31480
	v_wmma_f32_16x16x16_f16 v[184:191], v[48:55], v[88:95], v[184:191] ; cc4040b8 1ee2b130
	v_wmma_f32_16x16x16_f16 v[16:23], v[48:55], v[120:127], v[16:23] ; cc404010 1c42f130
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[64:71], v[144:151], v[160:167], v[64:71] ; cc404040 1d034190
	v_lshl_or_b32 v33, v33, 16, v34                             ; d6560021 04892121
	v_lshl_or_b32 v35, v35, 16, v58                             ; d6560023 04e92123
	v_lshl_or_b32 v75, v75, 16, v76                             ; d656004b 0531214b
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	v_and_b32_e32 v42, v72, v29                                 ; 36543b48
	v_lshl_or_b32 v77, v77, 16, v78                             ; d656004d 0539214d
	v_lshl_or_b32 v79, v79, 16, v83                             ; d656004f 054d214f
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[128:135], v[144:151], v[168:175], v[128:135] ; cc404080 1e035190
	v_wmma_f32_16x16x16_f16 v[184:191], v[152:159], v[160:167], v[184:191] ; cc4040b8 1ee34198
	v_wmma_f32_16x16x16_f16 v[16:23], v[152:159], v[168:175], v[16:23] ; cc404010 1c435198
	v_and_b32_e32 v43, v73, v33                                 ; 36564349
	ds_store_b128 v2, v[40:43]                                  ; db7c0000 00002802
	s_waitcnt vmcnt(21)                                         ; bf8957f7
	v_and_b32_e32 v40, v80, v35                                 ; 36504750
	v_and_b32_e32 v41, v81, v75                                 ; 36529751
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	v_and_b32_e32 v42, v96, v77                                 ; 36549b60
	v_and_b32_e32 v43, v97, v79                                 ; 36569f61
	ds_store_b128 v32, v[40:43]                                 ; db7c0000 00002820
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v59, v[100:103] offset:5120                   ; db7c1400 0000643b
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v30, v[104:107] offset:5120                   ; db7c1400 0000681e
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v74, v[108:111] offset:5120                   ; db7c1400 00006c4a
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v82, v[112:115] offset:5120                   ; db7c1400 00007052
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[40:41], v221                                  ; d9d80000 280000dd
	ds_load_b64 v[42:43], v221 offset:8                         ; d9d80008 2a0000dd
	ds_load_b64 v[44:45], v221 offset:16                        ; d9d80010 2c0000dd
	ds_load_b64 v[46:47], v221 offset:24                        ; d9d80018 2e0000dd
	ds_load_b64 v[48:49], v221 offset:1280                      ; d9d80500 300000dd
	ds_load_b64 v[50:51], v221 offset:1288                      ; d9d80508 320000dd
	ds_load_b64 v[52:53], v221 offset:1296                      ; d9d80510 340000dd
	ds_load_b64 v[54:55], v221 offset:1304                      ; d9d80518 360000dd
	ds_load_u16_d16 v88, v223 offset:5120                       ; da981400 580000df
	ds_load_u16_d16_hi v88, v223 offset:5264                    ; da9c1490 580000df
	ds_load_u16_d16 v89, v223 offset:5408                       ; da981520 590000df
	ds_load_u16_d16_hi v89, v223 offset:5552                    ; da9c15b0 590000df
	ds_load_u16_d16 v90, v223 offset:5696                       ; da981640 5a0000df
	ds_load_u16_d16_hi v90, v223 offset:5840                    ; da9c16d0 5a0000df
	ds_load_u16_d16 v91, v223 offset:5984                       ; da981760 5b0000df
	ds_load_u16_d16_hi v91, v223 offset:6128                    ; da9c17f0 5b0000df
	ds_load_u16_d16 v92, v223 offset:6272                       ; da981880 5c0000df
	ds_load_u16_d16_hi v92, v223 offset:6416                    ; da9c1910 5c0000df
	ds_load_u16_d16 v93, v223 offset:6560                       ; da9819a0 5d0000df
	ds_load_u16_d16_hi v93, v223 offset:6704                    ; da9c1a30 5d0000df
	ds_load_u16_d16 v94, v223 offset:6848                       ; da981ac0 5e0000df
	ds_load_u16_d16_hi v94, v223 offset:6992                    ; da9c1b50 5e0000df
	ds_load_u16_d16 v95, v223 offset:7136                       ; da981be0 5f0000df
	ds_load_u16_d16_hi v95, v223 offset:7280                    ; da9c1c70 5f0000df
	ds_load_u16_d16 v96, v222 offset:5120                       ; da981400 600000de
	ds_load_u16_d16_hi v96, v222 offset:5264                    ; da9c1490 600000de
	ds_load_u16_d16 v97, v222 offset:5408                       ; da981520 610000de
	ds_load_u16_d16_hi v97, v222 offset:5552                    ; da9c15b0 610000de
	ds_load_u16_d16 v98, v222 offset:5696                       ; da981640 620000de
	ds_load_u16_d16_hi v98, v222 offset:5840                    ; da9c16d0 620000de
	ds_load_u16_d16 v99, v222 offset:5984                       ; da981760 630000de
	ds_load_u16_d16_hi v99, v222 offset:6128                    ; da9c17f0 630000de
	ds_load_u16_d16 v100, v222 offset:6272                      ; da981880 640000de
	ds_load_u16_d16_hi v100, v222 offset:6416                   ; da9c1910 640000de
	ds_load_u16_d16 v101, v222 offset:6560                      ; da9819a0 650000de
	ds_load_u16_d16_hi v101, v222 offset:6704                   ; da9c1a30 650000de
	ds_load_u16_d16 v102, v222 offset:6848                      ; da981ac0 660000de
	ds_load_u16_d16_hi v102, v222 offset:6992                   ; da9c1b50 660000de
	ds_load_u16_d16 v103, v222 offset:7136                      ; da981be0 670000de
	ds_load_u16_d16_hi v103, v222 offset:7280                   ; da9c1c70 670000de
	ds_load_b64 v[104:105], v221 offset:32                      ; d9d80020 680000dd
	ds_load_b64 v[106:107], v221 offset:40                      ; d9d80028 6a0000dd
	ds_load_b64 v[108:109], v221 offset:48                      ; d9d80030 6c0000dd
	ds_load_b64 v[110:111], v221 offset:56                      ; d9d80038 6e0000dd
	ds_load_b64 v[112:113], v221 offset:1312                    ; d9d80520 700000dd
	ds_load_b64 v[114:115], v221 offset:1320                    ; d9d80528 720000dd
	ds_load_b64 v[116:117], v221 offset:1328                    ; d9d80530 740000dd
	ds_load_b64 v[118:119], v221 offset:1336                    ; d9d80538 760000dd
	ds_load_u16_d16 v120, v223 offset:7424                      ; da981d00 780000df
	ds_load_u16_d16_hi v120, v223 offset:7568                   ; da9c1d90 780000df
	ds_load_u16_d16 v121, v223 offset:7712                      ; da981e20 790000df
	ds_load_u16_d16_hi v121, v223 offset:7856                   ; da9c1eb0 790000df
	ds_load_u16_d16 v122, v223 offset:8000                      ; da981f40 7a0000df
	ds_load_u16_d16_hi v122, v223 offset:8144                   ; da9c1fd0 7a0000df
	ds_load_u16_d16 v123, v223 offset:8288                      ; da982060 7b0000df
	ds_load_u16_d16_hi v123, v223 offset:8432                   ; da9c20f0 7b0000df
	ds_load_u16_d16 v124, v223 offset:8576                      ; da982180 7c0000df
	ds_load_u16_d16_hi v124, v223 offset:8720                   ; da9c2210 7c0000df
	ds_load_u16_d16 v125, v223 offset:8864                      ; da9822a0 7d0000df
	ds_load_u16_d16_hi v125, v223 offset:9008                   ; da9c2330 7d0000df
	ds_load_u16_d16 v126, v223 offset:9152                      ; da9823c0 7e0000df
	ds_load_u16_d16_hi v126, v223 offset:9296                   ; da9c2450 7e0000df
	ds_load_u16_d16 v127, v223 offset:9440                      ; da9824e0 7f0000df
	ds_load_u16_d16_hi v127, v223 offset:9584                   ; da9c2570 7f0000df
	ds_load_u16_d16 v144, v222 offset:7424                      ; da981d00 900000de
	ds_load_u16_d16_hi v144, v222 offset:7568                   ; da9c1d90 900000de
	ds_load_u16_d16 v145, v222 offset:7712                      ; da981e20 910000de
	ds_load_u16_d16_hi v145, v222 offset:7856                   ; da9c1eb0 910000de
	ds_load_u16_d16 v146, v222 offset:8000                      ; da981f40 920000de
	ds_load_u16_d16_hi v146, v222 offset:8144                   ; da9c1fd0 920000de
	ds_load_u16_d16 v147, v222 offset:8288                      ; da982060 930000de
	ds_load_u16_d16_hi v147, v222 offset:8432                   ; da9c20f0 930000de
	ds_load_u16_d16 v148, v222 offset:8576                      ; da982180 940000de
	ds_load_u16_d16_hi v148, v222 offset:8720                   ; da9c2210 940000de
	ds_load_u16_d16 v149, v222 offset:8864                      ; da9822a0 950000de
	ds_load_u16_d16_hi v149, v222 offset:9008                   ; da9c2330 950000de
	ds_load_u16_d16 v150, v222 offset:9152                      ; da9823c0 960000de
	ds_load_u16_d16_hi v150, v222 offset:9296                   ; da9c2450 960000de
	ds_load_u16_d16 v151, v222 offset:9440                      ; da9824e0 970000de
	ds_load_u16_d16_hi v151, v222 offset:9584                   ; da9c2570 970000de
	v_cndmask_b32_e64 v84, 0, v138, s14                         ; d5010054 003b1480
	v_cndmask_b32_e64 v85, 0, v138, s12                         ; d5010055 00331480
	v_cndmask_b32_e64 v86, 0, v138, s21                         ; d5010056 00571480
	v_cndmask_b32_e64 v87, 0, v138, s20                         ; d5010057 00531480
	v_cndmask_b32_e64 v136, 0, v138, s29                        ; d5010088 00771480
	v_cndmask_b32_e64 v137, 0, v138, s28                        ; d5010089 00731480
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[64:71], v[40:47], v[88:95], v[64:71] ; cc404040 1d02b128
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[40:47], v[96:103], v[128:135] ; cc404080 1e02c128
	v_cndmask_b32_e64 v139, 0, v138, s31                        ; d501008b 007f1480
	v_cndmask_b32_e64 v140, 0, v138, s30                        ; d501008c 007b1480
	v_cndmask_b32_e64 v141, 0, v138, s43                        ; d501008d 00af1480
	v_cndmask_b32_e64 v142, 0, v138, s42                        ; d501008e 00ab1480
	v_cndmask_b32_e64 v143, 0, v138, s45                        ; d501008f 00b71480
	v_lshl_or_b32 v84, v84, 16, v85                             ; d6560054 05552154
	v_lshl_or_b32 v86, v86, 16, v87                             ; d6560056 055d2156
	v_lshl_or_b32 v136, v136, 16, v137                          ; d6560088 06252188
	v_cndmask_b32_e64 v152, 0, v138, s44                        ; d5010098 00b31480
	v_cndmask_b32_e64 v153, 0, v138, s47                        ; d5010099 00bf1480
	v_cndmask_b32_e64 v154, 0, v138, s46                        ; d501009a 00bb1480
	v_cndmask_b32_e64 v155, 0, v138, s15                        ; d501009b 003f1480
	v_cndmask_b32_e64 v138, 0, v138, s48                        ; d501008a 00c31480
	v_lshl_or_b32 v139, v139, 16, v140                          ; d656008b 0631218b
	v_wmma_f32_16x16x16_f16 v[184:191], v[48:55], v[88:95], v[184:191] ; cc4040b8 1ee2b130
	v_wmma_f32_16x16x16_f16 v[16:23], v[48:55], v[96:103], v[16:23] ; cc404010 1c42c130
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[64:71], v[104:111], v[120:127], v[64:71] ; cc404040 1d02f168
	v_lshl_or_b32 v141, v141, 16, v142                          ; d656008d 0639218d
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v40, v6, v84                                  ; 3650a906
	v_and_b32_e32 v41, v7, v86                                  ; 3652ad07
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v42, v4, v136                                 ; 36551104
	v_lshl_or_b32 v143, v143, 16, v152                          ; d656008f 0661218f
	v_lshl_or_b32 v153, v153, 16, v154                          ; d6560099 06692199
	v_lshl_or_b32 v155, v155, 16, v138                          ; d656009b 0629219b
	v_and_b32_e32 v43, v5, v139                                 ; 36571705
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[128:135], v[104:111], v[144:151], v[128:135] ; cc404080 1e032168
	v_wmma_f32_16x16x16_f16 v[184:191], v[112:119], v[120:127], v[184:191] ; cc4040b8 1ee2f170
	v_wmma_f32_16x16x16_f16 v[16:23], v[112:119], v[144:151], v[16:23] ; cc404010 1c432170
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v4, v8, v141                                  ; 36091b08
	v_and_b32_e32 v5, v9, v143                                  ; 360b1f09
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v6, v10, v153                                 ; 360d330a
	v_and_b32_e32 v7, v11, v155                                 ; 360f370b
	ds_store_b128 v2, v[40:43] offset:2560                      ; db7c0a00 00002802
	ds_store_b128 v32, v[4:7] offset:2560                       ; db7c0a00 00000420
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v59, v[12:15] offset:9728                     ; db7c2600 00000c3b
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v30, v[24:27] offset:9728                     ; db7c2600 0000181e
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v74, v[36:39] offset:9728                     ; db7c2600 0000244a
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v82, v[60:63] offset:9728                     ; db7c2600 00003c52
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
	ds_load_u16_d16 v72, v223 offset:12032                      ; da982f00 480000df
	ds_load_u16_d16_hi v72, v223 offset:12176                   ; da9c2f90 480000df
	ds_load_u16_d16 v73, v223 offset:12320                      ; da983020 490000df
	ds_load_u16_d16_hi v73, v223 offset:12464                   ; da9c30b0 490000df
	ds_load_u16_d16 v74, v223 offset:12608                      ; da983140 4a0000df
	ds_load_u16_d16_hi v74, v223 offset:12752                   ; da9c31d0 4a0000df
	ds_load_u16_d16 v75, v223 offset:12896                      ; da983260 4b0000df
	ds_load_u16_d16_hi v75, v223 offset:13040                   ; da9c32f0 4b0000df
	ds_load_u16_d16 v76, v223 offset:13184                      ; da983380 4c0000df
	ds_load_u16_d16_hi v76, v223 offset:13328                   ; da9c3410 4c0000df
	ds_load_u16_d16 v77, v223 offset:13472                      ; da9834a0 4d0000df
	ds_load_u16_d16_hi v77, v223 offset:13616                   ; da9c3530 4d0000df
	ds_load_u16_d16 v78, v223 offset:13760                      ; da9835c0 4e0000df
	ds_load_u16_d16_hi v78, v223 offset:13904                   ; da9c3650 4e0000df
	ds_load_u16_d16 v79, v223 offset:14048                      ; da9836e0 4f0000df
	ds_load_u16_d16_hi v79, v223 offset:14192                   ; da9c3770 4f0000df
	ds_load_u16_d16 v80, v222 offset:12032                      ; da982f00 500000de
	ds_load_u16_d16_hi v80, v222 offset:12176                   ; da9c2f90 500000de
	ds_load_u16_d16 v81, v222 offset:12320                      ; da983020 510000de
	ds_load_u16_d16_hi v81, v222 offset:12464                   ; da9c30b0 510000de
	ds_load_u16_d16 v82, v222 offset:12608                      ; da983140 520000de
	ds_load_u16_d16_hi v82, v222 offset:12752                   ; da9c31d0 520000de
	ds_load_u16_d16 v83, v222 offset:12896                      ; da983260 530000de
	ds_load_u16_d16_hi v83, v222 offset:13040                   ; da9c32f0 530000de
	ds_load_u16_d16 v84, v222 offset:13184                      ; da983380 540000de
	ds_load_u16_d16_hi v84, v222 offset:13328                   ; da9c3410 540000de
	ds_load_u16_d16 v85, v222 offset:13472                      ; da9834a0 550000de
	ds_load_u16_d16_hi v85, v222 offset:13616                   ; da9c3530 550000de
	ds_load_u16_d16 v86, v222 offset:13760                      ; da9835c0 560000de
	ds_load_u16_d16_hi v86, v222 offset:13904                   ; da9c3650 560000de
	ds_load_u16_d16 v87, v222 offset:14048                      ; da9836e0 570000de
	ds_load_u16_d16_hi v87, v222 offset:14192                   ; da9c3770 570000de
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[64:71], v[8:15], v[32:39], v[64:71] ; cc404040 1d024108
	v_wmma_f32_16x16x16_f16 v[184:191], v[24:31], v[32:39], v[184:191] ; cc4040b8 1ee24118
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_and_b32_e32 v219, -16, v219                               ; 37b7b6d0
	v_lshlrev_b32_e32 v220, 2, v220                             ; 31b9b882
	s_lshl_b32 s50, vcc_hi, 10                                  ; 84328a6b
	v_wmma_f32_16x16x16_f16 v[128:135], v[8:15], v[40:47], v[128:135] ; cc404080 1e025108
	v_wmma_f32_16x16x16_f16 v[16:23], v[24:31], v[40:47], v[16:23] ; cc404010 1c425118
	s_add_u32 s51, s50, s13                                     ; 80330d32
	v_lshlrev_b32_e32 v157, 4, v219                             ; 313bb684
	v_wmma_f32_16x16x16_f16 v[64:71], v[48:55], v[72:79], v[64:71] ; cc404040 1d029130
	s_lshr_b32 s51, s51, 2                                      ; 85338233
	s_add_u32 s52, s50, s4                                      ; 80340432
	v_wmma_f32_16x16x16_f16 v[184:191], v[56:63], v[72:79], v[184:191] ; cc4040b8 1ee29138
	v_lshl_add_u32 v158, s51, 4, v157                           ; d646009e 06750833
	v_add_lshl_u32 v156, s51, v219, 4                           ; d647009c 0213b633
	s_lshr_b32 s52, s52, 2                                      ; 85348234
	s_addk_i32 s50, 0x400                                       ; b7b20400
	v_lshl_add_u32 v160, s52, 4, v157                           ; d64600a0 06750834
	v_add_lshl_u32 v159, s52, v219, 4                           ; d647009f 0213b634
	s_add_u32 s13, s50, s13                                     ; 800d0d32
	v_add_nc_u32_e32 v158, v158, v220                           ; 4b3db99e
	v_add_nc_u32_e32 v156, v156, v220                           ; 4b39b99c
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	v_add_nc_u32_e32 v160, v160, v220                           ; 4b41b9a0
	v_add_nc_u32_e32 v159, v159, v220                           ; 4b3fb99f
	v_add_lshl_u32 v161, s13, v219, 4                           ; d64700a1 0213b60d
	s_add_u32 s50, s50, s4                                      ; 80320432
	v_wmma_f32_16x16x16_f16 v[128:135], v[48:55], v[80:87], v[128:135] ; cc404080 1e02a130
	v_wmma_f32_16x16x16_f16 v[16:23], v[56:63], v[80:87], v[16:23] ; cc404010 1c42a138
	v_lshl_add_u32 v162, s13, 4, v157                           ; d64600a2 0675080d
	s_lshr_b32 s50, s50, 2                                      ; 85328232
	v_add_nc_u32_e32 v161, v161, v220                           ; 4b43b9a1
	v_lshl_add_u32 v157, s50, 4, v157                           ; d646009d 06750832
	v_add_lshl_u32 v219, s50, v219, 4                           ; d64700db 0213b632
	v_add_nc_u32_e32 v162, v162, v220                           ; 4b45b9a2
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_add_nc_u32_e32 v157, v157, v220                           ; 4b3bb99d
	v_add_nc_u32_e32 v219, v219, v220                           ; 4bb7b9db
	ds_store_2addr_stride64_b32 v156, v64, v65 offset1:2        ; d83c0200 0041409c
	ds_store_2addr_stride64_b32 v158, v66, v67 offset0:4 offset1:6 ; d83c0604 0043429e
	ds_store_2addr_stride64_b32 v158, v68, v69 offset0:8 offset1:10 ; d83c0a08 0045449e
	ds_store_2addr_stride64_b32 v158, v70, v71 offset0:12 offset1:14 ; d83c0e0c 0047469e
	ds_store_2addr_stride64_b32 v159, v128, v129 offset1:2      ; d83c0200 0081809f
	ds_store_2addr_stride64_b32 v160, v130, v131 offset0:4 offset1:6 ; d83c0604 008382a0
	ds_store_2addr_stride64_b32 v160, v132, v133 offset0:8 offset1:10 ; d83c0a08 008584a0
	ds_store_2addr_stride64_b32 v160, v134, v135 offset0:12 offset1:14 ; d83c0e0c 008786a0
	ds_store_2addr_stride64_b32 v161, v184, v185 offset1:2      ; d83c0200 00b9b8a1
	ds_store_2addr_stride64_b32 v162, v186, v187 offset0:4 offset1:6 ; d83c0604 00bbbaa2
	ds_store_2addr_stride64_b32 v162, v188, v189 offset0:8 offset1:10 ; d83c0a08 00bdbca2
	ds_store_2addr_stride64_b32 v162, v190, v191 offset0:12 offset1:14 ; d83c0e0c 00bfbea2
	ds_store_2addr_stride64_b32 v219, v16, v17 offset1:2        ; d83c0200 001110db
	ds_store_2addr_stride64_b32 v157, v18, v19 offset0:4 offset1:6 ; d83c0604 0013129d
	ds_store_2addr_stride64_b32 v157, v20, v21 offset0:8 offset1:10 ; d83c0a08 0015149d
	ds_store_2addr_stride64_b32 v157, v22, v23 offset0:12 offset1:14 ; d83c0e0c 0017169d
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
