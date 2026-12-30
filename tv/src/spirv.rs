//! SPIR-V binary reader for the subset the conv2d_wmma kernels and the weight-pack shader use.
//! Only the word layout is decoded here; meaning is in `interp.rs` and `analysis.rs`.
//! `tests/disasm.rs` checks the opcode names and result ids against `spirv-dis`.

use std::collections::HashMap;

pub type Id = u32;

pub mod op {
    pub const NOP: u16 = 0;
    pub const UNDEF: u16 = 1;
    pub const SOURCE_CONTINUED: u16 = 2;
    pub const SOURCE: u16 = 3;
    pub const SOURCE_EXTENSION: u16 = 4;
    pub const NAME: u16 = 5;
    pub const MEMBER_NAME: u16 = 6;
    pub const STRING: u16 = 7;
    pub const LINE: u16 = 8;
    pub const EXTENSION: u16 = 10;
    pub const EXT_INST_IMPORT: u16 = 11;
    pub const EXT_INST: u16 = 12;
    pub const MEMORY_MODEL: u16 = 14;
    pub const ENTRY_POINT: u16 = 15;
    pub const EXECUTION_MODE: u16 = 16;
    pub const CAPABILITY: u16 = 17;
    pub const TYPE_VOID: u16 = 19;
    pub const TYPE_BOOL: u16 = 20;
    pub const TYPE_INT: u16 = 21;
    pub const TYPE_FLOAT: u16 = 22;
    pub const TYPE_VECTOR: u16 = 23;
    pub const TYPE_MATRIX: u16 = 24;
    pub const TYPE_IMAGE: u16 = 25;
    pub const TYPE_SAMPLER: u16 = 26;
    pub const TYPE_SAMPLED_IMAGE: u16 = 27;
    pub const TYPE_ARRAY: u16 = 28;
    pub const TYPE_RUNTIME_ARRAY: u16 = 29;
    pub const TYPE_STRUCT: u16 = 30;
    pub const TYPE_POINTER: u16 = 32;
    pub const TYPE_FUNCTION: u16 = 33;
    pub const CONSTANT_TRUE: u16 = 41;
    pub const CONSTANT_FALSE: u16 = 42;
    pub const CONSTANT: u16 = 43;
    pub const CONSTANT_COMPOSITE: u16 = 44;
    pub const CONSTANT_NULL: u16 = 46;
    pub const SPEC_CONSTANT_TRUE: u16 = 48;
    pub const SPEC_CONSTANT_FALSE: u16 = 49;
    pub const SPEC_CONSTANT: u16 = 50;
    pub const SPEC_CONSTANT_COMPOSITE: u16 = 51;
    pub const SPEC_CONSTANT_OP: u16 = 52;
    pub const FUNCTION: u16 = 54;
    pub const FUNCTION_PARAMETER: u16 = 55;
    pub const FUNCTION_END: u16 = 56;
    pub const FUNCTION_CALL: u16 = 57;
    pub const VARIABLE: u16 = 59;
    pub const LOAD: u16 = 61;
    pub const STORE: u16 = 62;
    pub const ACCESS_CHAIN: u16 = 65;
    pub const IN_BOUNDS_ACCESS_CHAIN: u16 = 66;
    pub const DECORATE: u16 = 71;
    pub const MEMBER_DECORATE: u16 = 72;
    pub const VECTOR_EXTRACT_DYNAMIC: u16 = 77;
    pub const VECTOR_INSERT_DYNAMIC: u16 = 78;
    pub const VECTOR_SHUFFLE: u16 = 79;
    pub const COMPOSITE_CONSTRUCT: u16 = 80;
    pub const COMPOSITE_EXTRACT: u16 = 81;
    pub const COMPOSITE_INSERT: u16 = 82;
    pub const COPY_OBJECT: u16 = 83;
    pub const SAMPLED_IMAGE: u16 = 86;
    pub const IMAGE_SAMPLE_EXPLICIT_LOD: u16 = 88;
    pub const IMAGE_FETCH: u16 = 95;
    pub const IMAGE_READ: u16 = 98;
    pub const IMAGE_WRITE: u16 = 99;
    pub const IMAGE: u16 = 100;
    pub const IMAGE_QUERY_SIZE_LOD: u16 = 103;
    pub const CONVERT_F_TO_U: u16 = 109;
    pub const CONVERT_F_TO_S: u16 = 110;
    pub const CONVERT_S_TO_F: u16 = 111;
    pub const CONVERT_U_TO_F: u16 = 112;
    pub const U_CONVERT: u16 = 113;
    pub const S_CONVERT: u16 = 114;
    pub const F_CONVERT: u16 = 115;
    pub const BITCAST: u16 = 124;
    pub const S_NEGATE: u16 = 126;
    pub const F_NEGATE: u16 = 127;
    pub const I_ADD: u16 = 128;
    pub const F_ADD: u16 = 129;
    pub const I_SUB: u16 = 130;
    pub const F_SUB: u16 = 131;
    pub const I_MUL: u16 = 132;
    pub const F_MUL: u16 = 133;
    pub const U_DIV: u16 = 134;
    pub const S_DIV: u16 = 135;
    pub const F_DIV: u16 = 136;
    pub const U_MOD: u16 = 137;
    pub const S_REM: u16 = 138;
    pub const S_MOD: u16 = 139;
    pub const VECTOR_TIMES_SCALAR: u16 = 142;
    pub const MATRIX_TIMES_SCALAR: u16 = 143;
    pub const ANY: u16 = 154;
    pub const ALL: u16 = 155;
    pub const IS_NAN: u16 = 156;
    pub const IS_INF: u16 = 157;
    pub const LOGICAL_EQUAL: u16 = 164;
    pub const LOGICAL_NOT_EQUAL: u16 = 165;
    pub const LOGICAL_OR: u16 = 166;
    pub const LOGICAL_AND: u16 = 167;
    pub const LOGICAL_NOT: u16 = 168;
    pub const SELECT: u16 = 169;
    pub const I_EQUAL: u16 = 170;
    pub const I_NOT_EQUAL: u16 = 171;
    pub const U_GREATER_THAN: u16 = 172;
    pub const S_GREATER_THAN: u16 = 173;
    pub const U_GREATER_THAN_EQUAL: u16 = 174;
    pub const S_GREATER_THAN_EQUAL: u16 = 175;
    pub const U_LESS_THAN: u16 = 176;
    pub const S_LESS_THAN: u16 = 177;
    pub const U_LESS_THAN_EQUAL: u16 = 178;
    pub const S_LESS_THAN_EQUAL: u16 = 179;
    pub const F_ORD_EQUAL: u16 = 180;
    pub const F_ORD_NOT_EQUAL: u16 = 182;
    pub const F_ORD_LESS_THAN: u16 = 184;
    pub const F_ORD_GREATER_THAN: u16 = 186;
    pub const F_ORD_LESS_THAN_EQUAL: u16 = 188;
    pub const F_ORD_GREATER_THAN_EQUAL: u16 = 190;
    pub const F_UNORD_NOT_EQUAL: u16 = 183;
    pub const DOT: u16 = 148;
    pub const SHIFT_RIGHT_LOGICAL: u16 = 194;
    pub const SHIFT_RIGHT_ARITHMETIC: u16 = 195;
    pub const SHIFT_LEFT_LOGICAL: u16 = 196;
    pub const BITWISE_OR: u16 = 197;
    pub const BITWISE_XOR: u16 = 198;
    pub const BITWISE_AND: u16 = 199;
    pub const NOT: u16 = 200;
    pub const BIT_FIELD_INSERT: u16 = 201;
    pub const BIT_FIELD_S_EXTRACT: u16 = 202;
    pub const BIT_FIELD_U_EXTRACT: u16 = 203;
    pub const BIT_REVERSE: u16 = 204;
    pub const BIT_COUNT: u16 = 205;
    pub const F_REM: u16 = 140;
    pub const F_MOD: u16 = 141;
    pub const F_UNORD_EQUAL: u16 = 181;
    pub const F_UNORD_LESS_THAN: u16 = 185;
    pub const F_UNORD_GREATER_THAN: u16 = 187;
    pub const F_UNORD_LESS_THAN_EQUAL: u16 = 189;
    pub const F_UNORD_GREATER_THAN_EQUAL: u16 = 191;
    pub const COPY_LOGICAL: u16 = 400;
    pub const CONTROL_BARRIER: u16 = 224;
    pub const MEMORY_BARRIER: u16 = 225;
    pub const PHI: u16 = 245;
    pub const LOOP_MERGE: u16 = 246;
    pub const SELECTION_MERGE: u16 = 247;
    pub const LABEL: u16 = 248;
    pub const BRANCH: u16 = 249;
    pub const BRANCH_CONDITIONAL: u16 = 250;
    pub const SWITCH: u16 = 251;
    pub const KILL: u16 = 252;
    pub const RETURN: u16 = 253;
    pub const RETURN_VALUE: u16 = 254;
    pub const UNREACHABLE: u16 = 255;
    pub const NO_LINE: u16 = 317;
    pub const ARRAY_LENGTH: u16 = 68;
    pub const GROUP_NON_UNIFORM_ELECT: u16 = 333;
    pub const GROUP_NON_UNIFORM_ALL: u16 = 334;
    pub const GROUP_NON_UNIFORM_ANY: u16 = 335;
    pub const GROUP_NON_UNIFORM_ALL_EQUAL: u16 = 336;
    pub const GROUP_NON_UNIFORM_BROADCAST: u16 = 337;
    pub const GROUP_NON_UNIFORM_BROADCAST_FIRST: u16 = 338;
    pub const GROUP_NON_UNIFORM_BALLOT: u16 = 339;
    pub const GROUP_NON_UNIFORM_INVERSE_BALLOT: u16 = 340;
    pub const GROUP_NON_UNIFORM_BALLOT_BIT_EXTRACT: u16 = 341;
    pub const GROUP_NON_UNIFORM_BALLOT_BIT_COUNT: u16 = 342;
    pub const GROUP_NON_UNIFORM_BALLOT_FIND_LSB: u16 = 343;
    pub const GROUP_NON_UNIFORM_BALLOT_FIND_MSB: u16 = 344;
    pub const GROUP_NON_UNIFORM_SHUFFLE: u16 = 345;
    pub const GROUP_NON_UNIFORM_SHUFFLE_XOR: u16 = 346;
    pub const GROUP_NON_UNIFORM_SHUFFLE_UP: u16 = 347;
    pub const GROUP_NON_UNIFORM_SHUFFLE_DOWN: u16 = 348;
    pub const GROUP_NON_UNIFORM_I_ADD: u16 = 349;
    pub const GROUP_NON_UNIFORM_F_ADD: u16 = 350;
    pub const GROUP_NON_UNIFORM_I_MUL: u16 = 351;
    pub const GROUP_NON_UNIFORM_F_MUL: u16 = 352;
    pub const GROUP_NON_UNIFORM_S_MIN: u16 = 353;
    pub const GROUP_NON_UNIFORM_U_MIN: u16 = 354;
    pub const GROUP_NON_UNIFORM_F_MIN: u16 = 355;
    pub const GROUP_NON_UNIFORM_S_MAX: u16 = 356;
    pub const GROUP_NON_UNIFORM_U_MAX: u16 = 357;
    pub const GROUP_NON_UNIFORM_F_MAX: u16 = 358;
    pub const GROUP_NON_UNIFORM_BITWISE_AND: u16 = 359;
    pub const GROUP_NON_UNIFORM_BITWISE_OR: u16 = 360;
    pub const GROUP_NON_UNIFORM_BITWISE_XOR: u16 = 361;
    pub const GROUP_NON_UNIFORM_LOGICAL_AND: u16 = 362;
    pub const GROUP_NON_UNIFORM_LOGICAL_OR: u16 = 363;
    pub const GROUP_NON_UNIFORM_LOGICAL_XOR: u16 = 364;
    pub const GROUP_NON_UNIFORM_QUAD_BROADCAST: u16 = 365;
    pub const GROUP_NON_UNIFORM_QUAD_SWAP: u16 = 366;
    pub const GROUP_NON_UNIFORM_ROTATE_KHR: u16 = 4431;
    pub const MODULE_PROCESSED: u16 = 330;
    pub const S_DOT: u16 = 4450;
    pub const U_DOT: u16 = 4451;
    pub const SU_DOT: u16 = 4452;
    pub const S_DOT_ACC_SAT: u16 = 4453;
    pub const U_DOT_ACC_SAT: u16 = 4454;
    pub const SU_DOT_ACC_SAT: u16 = 4455;
    pub const EXECUTION_MODE_ID: u16 = 331;
    pub const TYPE_COOPERATIVE_MATRIX_KHR: u16 = 4456;
    pub const COOPERATIVE_MATRIX_LOAD_KHR: u16 = 4457;
    pub const COOPERATIVE_MATRIX_STORE_KHR: u16 = 4458;
    pub const COOPERATIVE_MATRIX_MUL_ADD_KHR: u16 = 4459;
    pub const COOPERATIVE_MATRIX_LENGTH_KHR: u16 = 4460;
}

/// Name of an opcode as `spirv-dis` prints it, `None` outside the supported subset.
pub fn op_name(o: u16) -> Option<&'static str> {
    use op::*;
    Some(match o {
        NOP => "OpNop",
        UNDEF => "OpUndef",
        SOURCE_CONTINUED => "OpSourceContinued",
        SOURCE => "OpSource",
        SOURCE_EXTENSION => "OpSourceExtension",
        NAME => "OpName",
        MEMBER_NAME => "OpMemberName",
        STRING => "OpString",
        LINE => "OpLine",
        EXTENSION => "OpExtension",
        EXT_INST_IMPORT => "OpExtInstImport",
        EXT_INST => "OpExtInst",
        MEMORY_MODEL => "OpMemoryModel",
        ENTRY_POINT => "OpEntryPoint",
        EXECUTION_MODE => "OpExecutionMode",
        CAPABILITY => "OpCapability",
        TYPE_VOID => "OpTypeVoid",
        TYPE_BOOL => "OpTypeBool",
        TYPE_INT => "OpTypeInt",
        TYPE_FLOAT => "OpTypeFloat",
        TYPE_VECTOR => "OpTypeVector",
        TYPE_MATRIX => "OpTypeMatrix",
        TYPE_IMAGE => "OpTypeImage",
        TYPE_SAMPLER => "OpTypeSampler",
        TYPE_SAMPLED_IMAGE => "OpTypeSampledImage",
        TYPE_ARRAY => "OpTypeArray",
        TYPE_RUNTIME_ARRAY => "OpTypeRuntimeArray",
        TYPE_STRUCT => "OpTypeStruct",
        TYPE_POINTER => "OpTypePointer",
        TYPE_FUNCTION => "OpTypeFunction",
        CONSTANT_TRUE => "OpConstantTrue",
        CONSTANT_FALSE => "OpConstantFalse",
        CONSTANT => "OpConstant",
        CONSTANT_COMPOSITE => "OpConstantComposite",
        CONSTANT_NULL => "OpConstantNull",
        SPEC_CONSTANT_TRUE => "OpSpecConstantTrue",
        SPEC_CONSTANT_FALSE => "OpSpecConstantFalse",
        SPEC_CONSTANT => "OpSpecConstant",
        SPEC_CONSTANT_COMPOSITE => "OpSpecConstantComposite",
        SPEC_CONSTANT_OP => "OpSpecConstantOp",
        FUNCTION => "OpFunction",
        FUNCTION_PARAMETER => "OpFunctionParameter",
        FUNCTION_END => "OpFunctionEnd",
        FUNCTION_CALL => "OpFunctionCall",
        VARIABLE => "OpVariable",
        LOAD => "OpLoad",
        STORE => "OpStore",
        ACCESS_CHAIN => "OpAccessChain",
        IN_BOUNDS_ACCESS_CHAIN => "OpInBoundsAccessChain",
        DECORATE => "OpDecorate",
        MEMBER_DECORATE => "OpMemberDecorate",
        VECTOR_EXTRACT_DYNAMIC => "OpVectorExtractDynamic",
        VECTOR_INSERT_DYNAMIC => "OpVectorInsertDynamic",
        BIT_REVERSE => "OpBitReverse",
        BIT_COUNT => "OpBitCount",
        F_REM => "OpFRem",
        F_MOD => "OpFMod",
        F_UNORD_EQUAL => "OpFUnordEqual",
        F_UNORD_LESS_THAN => "OpFUnordLessThan",
        F_UNORD_GREATER_THAN => "OpFUnordGreaterThan",
        F_UNORD_LESS_THAN_EQUAL => "OpFUnordLessThanEqual",
        F_UNORD_GREATER_THAN_EQUAL => "OpFUnordGreaterThanEqual",
        COPY_LOGICAL => "OpCopyLogical",
        VECTOR_SHUFFLE => "OpVectorShuffle",
        COMPOSITE_CONSTRUCT => "OpCompositeConstruct",
        COMPOSITE_EXTRACT => "OpCompositeExtract",
        COMPOSITE_INSERT => "OpCompositeInsert",
        COPY_OBJECT => "OpCopyObject",
        SAMPLED_IMAGE => "OpSampledImage",
        IMAGE_SAMPLE_EXPLICIT_LOD => "OpImageSampleExplicitLod",
        IMAGE_FETCH => "OpImageFetch",
        IMAGE_READ => "OpImageRead",
        IMAGE_WRITE => "OpImageWrite",
        IMAGE => "OpImage",
        IMAGE_QUERY_SIZE_LOD => "OpImageQuerySizeLod",
        CONVERT_F_TO_U => "OpConvertFToU",
        CONVERT_F_TO_S => "OpConvertFToS",
        CONVERT_S_TO_F => "OpConvertSToF",
        CONVERT_U_TO_F => "OpConvertUToF",
        U_CONVERT => "OpUConvert",
        S_CONVERT => "OpSConvert",
        F_CONVERT => "OpFConvert",
        BITCAST => "OpBitcast",
        S_NEGATE => "OpSNegate",
        F_NEGATE => "OpFNegate",
        I_ADD => "OpIAdd",
        F_ADD => "OpFAdd",
        I_SUB => "OpISub",
        F_SUB => "OpFSub",
        I_MUL => "OpIMul",
        F_MUL => "OpFMul",
        U_DIV => "OpUDiv",
        S_DIV => "OpSDiv",
        F_DIV => "OpFDiv",
        U_MOD => "OpUMod",
        S_REM => "OpSRem",
        S_MOD => "OpSMod",
        VECTOR_TIMES_SCALAR => "OpVectorTimesScalar",
        MATRIX_TIMES_SCALAR => "OpMatrixTimesScalar",
        ARRAY_LENGTH => "OpArrayLength",
        GROUP_NON_UNIFORM_ELECT => "OpGroupNonUniformElect",
        GROUP_NON_UNIFORM_ALL => "OpGroupNonUniformAll",
        GROUP_NON_UNIFORM_ANY => "OpGroupNonUniformAny",
        GROUP_NON_UNIFORM_ALL_EQUAL => "OpGroupNonUniformAllEqual",
        GROUP_NON_UNIFORM_BROADCAST => "OpGroupNonUniformBroadcast",
        GROUP_NON_UNIFORM_BROADCAST_FIRST => "OpGroupNonUniformBroadcastFirst",
        GROUP_NON_UNIFORM_BALLOT => "OpGroupNonUniformBallot",
        GROUP_NON_UNIFORM_INVERSE_BALLOT => "OpGroupNonUniformInverseBallot",
        GROUP_NON_UNIFORM_BALLOT_BIT_EXTRACT => "OpGroupNonUniformBallotBitExtract",
        GROUP_NON_UNIFORM_BALLOT_BIT_COUNT => "OpGroupNonUniformBallotBitCount",
        GROUP_NON_UNIFORM_BALLOT_FIND_LSB => "OpGroupNonUniformBallotFindLSB",
        GROUP_NON_UNIFORM_BALLOT_FIND_MSB => "OpGroupNonUniformBallotFindMSB",
        GROUP_NON_UNIFORM_SHUFFLE => "OpGroupNonUniformShuffle",
        GROUP_NON_UNIFORM_SHUFFLE_XOR => "OpGroupNonUniformShuffleXor",
        GROUP_NON_UNIFORM_SHUFFLE_UP => "OpGroupNonUniformShuffleUp",
        GROUP_NON_UNIFORM_SHUFFLE_DOWN => "OpGroupNonUniformShuffleDown",
        GROUP_NON_UNIFORM_I_ADD => "OpGroupNonUniformIAdd",
        GROUP_NON_UNIFORM_F_ADD => "OpGroupNonUniformFAdd",
        GROUP_NON_UNIFORM_I_MUL => "OpGroupNonUniformIMul",
        GROUP_NON_UNIFORM_F_MUL => "OpGroupNonUniformFMul",
        GROUP_NON_UNIFORM_S_MIN => "OpGroupNonUniformSMin",
        GROUP_NON_UNIFORM_U_MIN => "OpGroupNonUniformUMin",
        GROUP_NON_UNIFORM_F_MIN => "OpGroupNonUniformFMin",
        GROUP_NON_UNIFORM_S_MAX => "OpGroupNonUniformSMax",
        GROUP_NON_UNIFORM_U_MAX => "OpGroupNonUniformUMax",
        GROUP_NON_UNIFORM_F_MAX => "OpGroupNonUniformFMax",
        GROUP_NON_UNIFORM_BITWISE_AND => "OpGroupNonUniformBitwiseAnd",
        GROUP_NON_UNIFORM_BITWISE_OR => "OpGroupNonUniformBitwiseOr",
        GROUP_NON_UNIFORM_BITWISE_XOR => "OpGroupNonUniformBitwiseXor",
        GROUP_NON_UNIFORM_LOGICAL_AND => "OpGroupNonUniformLogicalAnd",
        GROUP_NON_UNIFORM_LOGICAL_OR => "OpGroupNonUniformLogicalOr",
        GROUP_NON_UNIFORM_LOGICAL_XOR => "OpGroupNonUniformLogicalXor",
        GROUP_NON_UNIFORM_QUAD_BROADCAST => "OpGroupNonUniformQuadBroadcast",
        GROUP_NON_UNIFORM_QUAD_SWAP => "OpGroupNonUniformQuadSwap",
        GROUP_NON_UNIFORM_ROTATE_KHR => "OpGroupNonUniformRotateKHR",
        ANY => "OpAny",
        ALL => "OpAll",
        IS_NAN => "OpIsNan",
        IS_INF => "OpIsInf",
        LOGICAL_EQUAL => "OpLogicalEqual",
        LOGICAL_NOT_EQUAL => "OpLogicalNotEqual",
        LOGICAL_OR => "OpLogicalOr",
        LOGICAL_AND => "OpLogicalAnd",
        LOGICAL_NOT => "OpLogicalNot",
        SELECT => "OpSelect",
        I_EQUAL => "OpIEqual",
        I_NOT_EQUAL => "OpINotEqual",
        U_GREATER_THAN => "OpUGreaterThan",
        S_GREATER_THAN => "OpSGreaterThan",
        U_GREATER_THAN_EQUAL => "OpUGreaterThanEqual",
        S_GREATER_THAN_EQUAL => "OpSGreaterThanEqual",
        U_LESS_THAN => "OpULessThan",
        S_LESS_THAN => "OpSLessThan",
        U_LESS_THAN_EQUAL => "OpULessThanEqual",
        S_LESS_THAN_EQUAL => "OpSLessThanEqual",
        F_ORD_EQUAL => "OpFOrdEqual",
        F_ORD_NOT_EQUAL => "OpFOrdNotEqual",
        F_ORD_LESS_THAN => "OpFOrdLessThan",
        F_ORD_GREATER_THAN => "OpFOrdGreaterThan",
        F_ORD_LESS_THAN_EQUAL => "OpFOrdLessThanEqual",
        F_ORD_GREATER_THAN_EQUAL => "OpFOrdGreaterThanEqual",
        F_UNORD_NOT_EQUAL => "OpFUnordNotEqual",
        DOT => "OpDot",
        SHIFT_RIGHT_LOGICAL => "OpShiftRightLogical",
        SHIFT_RIGHT_ARITHMETIC => "OpShiftRightArithmetic",
        SHIFT_LEFT_LOGICAL => "OpShiftLeftLogical",
        BITWISE_OR => "OpBitwiseOr",
        BITWISE_XOR => "OpBitwiseXor",
        BITWISE_AND => "OpBitwiseAnd",
        NOT => "OpNot",
        CONTROL_BARRIER => "OpControlBarrier",
        MEMORY_BARRIER => "OpMemoryBarrier",
        PHI => "OpPhi",
        LOOP_MERGE => "OpLoopMerge",
        SELECTION_MERGE => "OpSelectionMerge",
        LABEL => "OpLabel",
        BRANCH => "OpBranch",
        BRANCH_CONDITIONAL => "OpBranchConditional",
        SWITCH => "OpSwitch",
        KILL => "OpKill",
        RETURN => "OpReturn",
        RETURN_VALUE => "OpReturnValue",
        UNREACHABLE => "OpUnreachable",
        NO_LINE => "OpNoLine",
        MODULE_PROCESSED => "OpModuleProcessed",
        BIT_FIELD_INSERT => "OpBitFieldInsert",
        BIT_FIELD_S_EXTRACT => "OpBitFieldSExtract",
        BIT_FIELD_U_EXTRACT => "OpBitFieldUExtract",
        S_DOT => "OpSDot",
        U_DOT => "OpUDot",
        SU_DOT => "OpSUDot",
        S_DOT_ACC_SAT => "OpSDotAccSat",
        U_DOT_ACC_SAT => "OpUDotAccSat",
        SU_DOT_ACC_SAT => "OpSUDotAccSat",
        EXECUTION_MODE_ID => "OpExecutionModeId",
        TYPE_COOPERATIVE_MATRIX_KHR => "OpTypeCooperativeMatrixKHR",
        COOPERATIVE_MATRIX_LOAD_KHR => "OpCooperativeMatrixLoadKHR",
        COOPERATIVE_MATRIX_STORE_KHR => "OpCooperativeMatrixStoreKHR",
        COOPERATIVE_MATRIX_MUL_ADD_KHR => "OpCooperativeMatrixMulAddKHR",
        COOPERATIVE_MATRIX_LENGTH_KHR => "OpCooperativeMatrixLengthKHR",
        _ => return None,
    })
}

/// (has result type, has result id) of an opcode.
pub fn result_layout(o: u16) -> (bool, bool) {
    use op::*;
    match o {
        TYPE_VOID | TYPE_BOOL | TYPE_INT | TYPE_FLOAT | TYPE_VECTOR | TYPE_MATRIX | TYPE_IMAGE
        | TYPE_SAMPLER | TYPE_SAMPLED_IMAGE | TYPE_ARRAY | TYPE_RUNTIME_ARRAY | TYPE_STRUCT
        | TYPE_POINTER | TYPE_FUNCTION | TYPE_COOPERATIVE_MATRIX_KHR | LABEL | EXT_INST_IMPORT
        | STRING => (false, true),
        NOP | SOURCE_CONTINUED | SOURCE | SOURCE_EXTENSION | NAME | MEMBER_NAME | LINE
        | NO_LINE | EXTENSION | MEMORY_MODEL | ENTRY_POINT | EXECUTION_MODE | EXECUTION_MODE_ID | CAPABILITY
        | DECORATE | MEMBER_DECORATE | FUNCTION_END | STORE | IMAGE_WRITE | CONTROL_BARRIER
        | MEMORY_BARRIER | LOOP_MERGE | SELECTION_MERGE | BRANCH | BRANCH_CONDITIONAL
        | SWITCH | KILL | RETURN | RETURN_VALUE | UNREACHABLE | MODULE_PROCESSED
        | COOPERATIVE_MATRIX_STORE_KHR => (false, false),
        _ => (true, true),
    }
}

#[derive(Clone, Debug)]
pub struct Inst {
    pub op: u16,
    /// Operand words after the opcode word.
    pub w: Vec<u32>,
    /// Word offset of the instruction in the module (for reports).
    pub word: usize,
}

impl Inst {
    pub fn result_type(&self) -> Option<Id> {
        let (rt, _) = result_layout(self.op);
        if rt { Some(self.w[0]) } else { None }
    }
    pub fn result(&self) -> Option<Id> {
        match result_layout(self.op) {
            (true, true) => Some(self.w[1]),
            (false, true) => Some(self.w[0]),
            _ => None,
        }
    }
    /// Operands after the result type and result id.
    pub fn args(&self) -> &[u32] {
        match result_layout(self.op) {
            (true, true) => &self.w[2..],
            (false, true) => &self.w[1..],
            _ => &self.w[..],
        }
    }
}

pub struct Module {
    /// The five words before the first instruction.
    pub head: [u32; 5],
    pub bound: u32,
    pub insts: Vec<Inst>,
    /// result id -> instruction index
    pub def: HashMap<Id, usize>,
    /// id -> list of (decoration, literal operands)
    pub decor: HashMap<Id, Vec<(u32, Vec<u32>)>>,
    pub names: HashMap<Id, String>,
}

pub fn read_words(bytes: &[u8]) -> Result<Vec<u32>, String> {
    if bytes.len() % 4 != 0 {
        return Err("SPIR-V size is not a multiple of 4".into());
    }
    let w: Vec<u32> = bytes
        .chunks(4)
        .map(|c| u32::from_le_bytes([c[0], c[1], c[2], c[3]]))
        .collect();
    if w.len() < 5 || w[0] != 0x0723_0203 {
        return Err("not a little-endian SPIR-V module".into());
    }
    Ok(w)
}

pub fn decode_string(words: &[u32]) -> (String, usize) {
    let mut bytes = Vec::new();
    for (i, w) in words.iter().enumerate() {
        for b in w.to_le_bytes() {
            if b == 0 {
                return (String::from_utf8_lossy(&bytes).into_owned(), i + 1);
            }
            bytes.push(b);
        }
    }
    (String::from_utf8_lossy(&bytes).into_owned(), words.len())
}

impl Module {
    pub fn parse(bytes: &[u8]) -> Result<Module, String> {
        Module::parse_with(bytes, false)
    }

    /// `groups`: with operations over the subgroup and the length of a buffer, which only `tv linear`, `tv conv2d` and
    /// `tv attn --passes` can run.
    pub fn parse_with(bytes: &[u8], groups: bool) -> Result<Module, String> {
        let w = read_words(bytes)?;
        let bound = w[3];
        let mut insts = Vec::new();
        let mut i = 5;
        while i < w.len() {
            let n = (w[i] >> 16) as usize;
            let o = (w[i] & 0xffff) as u16;
            if n == 0 || i + n > w.len() {
                return Err(format!("bad instruction length at word {i}"));
            }
            let more = o == op::ARRAY_LENGTH || crate::groups::is(o) && !matches!(o, op::GROUP_NON_UNIFORM_ALL | op::GROUP_NON_UNIFORM_ANY);
            match op_name(o) {
                None => return Err(format!("unsupported opcode {o} at word {i}")),
                Some(name) if more && !groups => return Err(format!("unsupported opcode {o} ({name}) at word {i}")),
                _ => {}
            }
            insts.push(Inst { op: o, w: w[i + 1..i + n].to_vec(), word: i });
            i += n;
        }
        let mut def = HashMap::new();
        let mut decor: HashMap<Id, Vec<(u32, Vec<u32>)>> = HashMap::new();
        let mut names = HashMap::new();
        for (k, ins) in insts.iter().enumerate() {
            if let Some(r) = ins.result() {
                def.insert(r, k);
            }
            match ins.op {
                op::DECORATE => {
                    decor.entry(ins.w[0]).or_default().push((ins.w[1], ins.w[2..].to_vec()))
                }
                op::NAME => {
                    names.insert(ins.w[0], decode_string(&ins.w[1..]).0);
                }
                _ => {}
            }
        }
        Ok(Module { head: [w[0], w[1], w[2], w[3], w[4]], bound, insts, def, decor, names })
    }

    pub fn inst(&self, id: Id) -> &Inst {
        &self.insts[*self.def.get(&id).unwrap_or_else(|| panic!("undefined id %{id}"))]
    }

    pub fn decoration(&self, id: Id, d: u32) -> Option<&Vec<u32>> {
        self.decor.get(&id)?.iter().find(|(k, _)| *k == d).map(|(_, v)| v)
    }

    pub fn binding(&self, id: Id) -> Option<u32> {
        self.decoration(id, 33).map(|v| v[0])
    }
    pub fn spec_id(&self, id: Id) -> Option<u32> {
        self.decoration(id, 1).map(|v| v[0])
    }
    pub fn builtin(&self, id: Id) -> Option<u32> {
        self.decoration(id, 11).map(|v| v[0])
    }

    /// Display name of an id as spirv-dis prints it in friendly mode, else `%n`.
    pub fn name(&self, id: Id) -> String {
        match self.names.get(&id) {
            Some(n) if !n.is_empty() => format!("%{n}"),
            _ => format!("%{id}"),
        }
    }

    pub fn memory_model(&self) -> (u32, u32) {
        let i = self.insts.iter().find(|i| i.op == op::MEMORY_MODEL).expect("no OpMemoryModel");
        (i.w[0], i.w[1])
    }

    pub fn entry_function(&self) -> Id {
        self.insts.iter().find(|i| i.op == op::ENTRY_POINT).expect("no entry point").w[1]
    }
}

/// SHA-256 (FIPS 180-4), to check the modules against the hashes of `ref/a6ac00794b/build/README.md`.
pub fn sha256(data: &[u8]) -> String {
    const K: [u32; 64] = [
        0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4,
        0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe,
        0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f,
        0x4a7484aa, 0x5cb0a9dc, 0x76f988da, 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7,
        0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc,
        0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
        0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070, 0x19a4c116,
        0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
        0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7,
        0xc67178f2,
    ];
    let mut h: [u32; 8] = [
        0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab,
        0x5be0cd19,
    ];
    let mut msg = data.to_vec();
    let bits = (data.len() as u64) * 8;
    msg.push(0x80);
    while msg.len() % 64 != 56 {
        msg.push(0);
    }
    msg.extend_from_slice(&bits.to_be_bytes());
    for chunk in msg.chunks(64) {
        let mut w = [0u32; 64];
        for t in 0..16 {
            w[t] = u32::from_be_bytes([chunk[4 * t], chunk[4 * t + 1], chunk[4 * t + 2], chunk[4 * t + 3]]);
        }
        for t in 16..64 {
            let s0 = w[t - 15].rotate_right(7) ^ w[t - 15].rotate_right(18) ^ (w[t - 15] >> 3);
            let s1 = w[t - 2].rotate_right(17) ^ w[t - 2].rotate_right(19) ^ (w[t - 2] >> 10);
            w[t] = w[t - 16].wrapping_add(s0).wrapping_add(w[t - 7]).wrapping_add(s1);
        }
        let [mut a, mut b, mut c, mut d, mut e, mut f, mut g, mut hh] = h;
        for t in 0..64 {
            let s1 = e.rotate_right(6) ^ e.rotate_right(11) ^ e.rotate_right(25);
            let ch = (e & f) ^ (!e & g);
            let t1 = hh.wrapping_add(s1).wrapping_add(ch).wrapping_add(K[t]).wrapping_add(w[t]);
            let s0 = a.rotate_right(2) ^ a.rotate_right(13) ^ a.rotate_right(22);
            let maj = (a & b) ^ (a & c) ^ (b & c);
            let t2 = s0.wrapping_add(maj);
            hh = g;
            g = f;
            f = e;
            e = d.wrapping_add(t1);
            d = c;
            c = b;
            b = a;
            a = t1.wrapping_add(t2);
        }
        for (x, y) in h.iter_mut().zip([a, b, c, d, e, f, g, hh]) {
            *x = x.wrapping_add(y);
        }
    }
    h.iter().map(|x| format!("{x:08x}")).collect()
}

#[cfg(test)]
mod tests {
    #[test]
    fn sha256_vectors() {
        assert_eq!(
            super::sha256(b""),
            "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
        );
        assert_eq!(
            super::sha256(b"abc"),
            "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
        );
    }
}
