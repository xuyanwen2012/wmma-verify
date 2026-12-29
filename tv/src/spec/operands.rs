//! Every operand word of every instruction, for `tv spec` and, with the additions of `known_to_linear`, `tv linear`.
//!
//! An operand that the interpreter (`exec.rs`) accepts and never reads may be a promise to the compiler
//! ("no dependencies between iterations", "no side effects", "aligned to 4096 bytes"). If the promise is
//! false, the compiler's result is another one than the interpreter's. So `known` is asked about every
//! instruction of a module, executed or not, before anything runs, and an opcode or operand without an
//! entry is UNKNOWN. An entry says for each operand that it is
//! - *used*: its value decides what `exec.rs` does;
//! - *listed*: compared with a list of values here or in `Prog::new`, anything else is UNKNOWN;
//! - *hint*: the specification says that it does not change the result;
//! - *form*: it only has to fit the rest of the module, which `spirv-val` checks, also for the module
//!   with the constants of the question (`Prog::frozen`): result types, structure of control flow, the
//!   number of operands.
//!
//! | Instruction | Operands |
//! |---|---|
//! | header | version, generator, bound, schema: form |
//! | OpNop, OpSource, OpSourceContinued, OpSourceExtension, OpName, OpMemberName, OpString, OpLine, OpNoLine, OpModuleProcessed | debug information "with no semantic impact": hint |
//! | OpExtension | name: listed |
//! | OpExtInstImport | name: listed (GLSL.std.450) |
//! | OpCapability | listed |
//! | OpMemoryModel | addressing: listed (Logical); memory: listed (GLSL450, Vulkan; shared memory needs Vulkan) |
//! | OpEntryPoint | model: listed (GLCompute), only one; function: used; name: listed (`main`, which the host asks for); interface: form |
//! | OpExecutionMode, OpExecutionModeId | entry point: form, there is one; mode: listed (LocalSize, LocalSizeId), only one of them; sizes: used unless WorkgroupSize is decorated, which has precedence; x has to be a multiple of the subgroup size (`Machine::new`) |
//! | OpDecorate, OpMemberDecorate | decoration: listed, see `decoration`; literals: used (SpecId, ArrayStride, BuiltIn, Binding, Offset) or listed (DescriptorSet 0) |
//! | OpTypeVoid, OpTypeBool | none |
//! | OpTypeInt | width: listed (8, 16, 32); signedness: not needed, the opcode says how a number is read, and an integer with RelaxedPrecision is the same with and without sign (`exec::relaxed_operands`) |
//! | OpTypeFloat | width: listed (16, 32); encoding: refused |
//! | OpTypeVector, OpTypeRuntimeArray, OpTypeStruct, OpTypePointer, OpTypeSampledImage | used. A push constant block has to lie in the range the host passes (`Machine::new`) |
//! | OpTypeArray | element, length: used; a length of 0 is refused |
//! | OpTypeImage | sampled type, dimension, depth, arrayed, multisampled, sampled, format: listed for each binding (`Machine::new`); access qualifier: refused |
//! | OpTypeFunction | form (OpFunction, its parameters and calls are used) |
//! | OpTypeCooperativeMatrixKHR | component, scope, use: listed; rows, columns: used |
//! | OpTypeMatrix, OpTypeSampler | refused |
//! | OpConstantTrue, OpConstantFalse, OpConstantNull, OpUndef, OpSpecConstantTrue, OpSpecConstantFalse | type: used |
//! | OpConstant, OpSpecConstant | type, value: used |
//! | OpConstantComposite, OpSpecConstantComposite, OpCompositeConstruct | type, constituents: used; their number has to be that of the type |
//! | OpSpecConstantOp | opcode: listed (`Prog::pure`); operands: used |
//! | OpFunction | result type, function type: form; control: listed (None, Inline, DontInline: "performance hint"). Pure and Const let the compiler merge or drop calls |
//! | OpFunctionParameter, OpFunctionEnd, OpLabel | none but the result, used |
//! | OpFunctionCall | function, arguments: used; pointer arguments: see `Prog::no_alias` |
//! | OpVariable | storage class: used; initializer: used (Function, Private), otherwise refused |
//! | OpLoad, OpStore, OpCooperativeMatrixLoadKHR, OpCooperativeMatrixStoreKHR | pointer, object, layout, stride: used; memory operands in every storage class: see `memory` |
//! | OpAccessChain, OpInBoundsAccessChain | base, indices: used. That the indices are in bounds is checked for both |
//! | OpVectorShuffle, OpCompositeExtract, OpCompositeInsert, OpCopyObject, OpCopyLogical, OpSelect, OpPhi, OpVectorExtractDynamic, OpVectorInsertDynamic | used |
//! | OpImage | used |
//! | OpImageFetch | image, coordinate: used; image operands: listed (none, or Lod 0) |
//! | OpImageWrite | image, coordinate, texel: used; image operands: refused |
//! | arithmetic, comparison, conversion, logic, OpBitcast, OpBitField..., OpBitCount, OpBitReverse | operands: used; OpDecorate says what is allowed about their precision |
//! | OpExtInst | set, instruction: listed (`Prog::ext`); operands: used |
//! | OpControlBarrier | execution scope, memory scope, semantics: used or listed (`barrier_class`) |
//! | OpMemoryBarrier | scope, semantics: not read. It can only add an order, and accesses that would need that order are never accepted (`touch`) |
//! | OpSelectionMerge | merge block: form; control: listed (None, Flatten, DontFlatten: "performance hint") |
//! | OpLoopMerge | merge block: used; continue target: form; control: listed (None, Unroll, DontUnroll: "performance hint"). DependencyInfinite and DependencyLength "guarantee" independent iterations, MinIterations, MaxIterations and IterationMultiple are "unchecked assertions". PeelCount and PartialCount are hints too, but no shader here needs them |
//! | OpBranch, OpSwitch, OpReturnValue | used |
//! | OpBranchConditional | condition, labels: used; weights: hint ("branch weights are only hints") |
//! | OpReturn | none |
//! | OpCooperativeMatrixMulAddKHR | A, B, C: used; cooperative matrix operands: refused unless 0 |
//! | OpCooperativeMatrixLengthKHR | type: used |
//! | OpGroupNonUniform... | scope: listed (Subgroup); operands: used (`groups.rs`, `exec::Machine::meet`) |
//! | OpArrayLength | structure, member: used |
//! | OpUnreachable, OpKill, OpSampledImage, OpImageRead | not supported: UNKNOWN when one is executed |
//! | OpMatrixTimesScalar, OpSDot, OpUDot, OpSUDot and these with AccSat, OpFRem, OpFMod | refused |

use super::exec::sc;
use crate::groups;
use crate::spirv::{decode_string, op, op_name, Inst, Module};

const EXTENSIONS: [&str; 6] = [
    "SPV_KHR_8bit_storage",
    "SPV_KHR_cooperative_matrix",
    "SPV_KHR_vulkan_memory_model",
    "SPV_KHR_storage_buffer_storage_class",
    "SPV_KHR_16bit_storage",
    "SPV_KHR_subgroup_rotate",
];

/// Whether every operand of the instruction has an entry in the table above. An error says which has not.
pub fn known(m: &Module, i: &Inst) -> Result<(), String> {
    use op::*;
    let w = &i.w;
    let no = |t: String| Err(format!("{} at word {}: {t}", op_name(i.op).unwrap_or("?"), i.word));
    match i.op {
        NOP | SOURCE_CONTINUED | SOURCE | SOURCE_EXTENSION | NAME | MEMBER_NAME | STRING | LINE | NO_LINE | MODULE_PROCESSED => Ok(()),
        EXTENSION => {
            let n = decode_string(w).0;
            if EXTENSIONS.contains(&n.as_str()) { Ok(()) } else { no(format!("extension {n}")) }
        }
        // listed in `Prog::new`
        EXT_INST_IMPORT | CAPABILITY => Ok(()),
        MEMORY_MODEL if w[0] == 0 && matches!(w[1], 1 | 3) => Ok(()),
        MEMORY_MODEL => no(format!("addressing model {}, memory model {}", w[0], w[1])),
        ENTRY_POINT => {
            let n = decode_string(&w[2..]).0;
            if n == "main" { Ok(()) } else { no(format!("the entry point is called {n}, not main")) }
        }
        EXECUTION_MODE if w[1] == 17 => Ok(()),
        EXECUTION_MODE_ID if w[1] == 38 => Ok(()),
        EXECUTION_MODE | EXECUTION_MODE_ID => no(format!("execution mode {}", w[1])),
        DECORATE => decoration(m, w[0], w[1], false).or_else(no),
        MEMBER_DECORATE => decoration(m, w[0], w[2], true).or_else(no),
        TYPE_VOID | TYPE_BOOL | TYPE_INT | TYPE_VECTOR | TYPE_ARRAY | TYPE_RUNTIME_ARRAY | TYPE_STRUCT | TYPE_POINTER
        | TYPE_SAMPLED_IMAGE | TYPE_FUNCTION | TYPE_COOPERATIVE_MATRIX_KHR | TYPE_MATRIX | TYPE_SAMPLER => Ok(()),
        TYPE_FLOAT if w.len() == 2 => Ok(()),
        TYPE_FLOAT => no("a float encoding".into()),
        TYPE_IMAGE if w.len() == 8 => Ok(()),
        TYPE_IMAGE => no("an access qualifier".into()),
        CONSTANT_TRUE | CONSTANT_FALSE | CONSTANT | CONSTANT_COMPOSITE | CONSTANT_NULL | SPEC_CONSTANT_TRUE | SPEC_CONSTANT_FALSE
        | SPEC_CONSTANT | SPEC_CONSTANT_COMPOSITE | UNDEF => Ok(()),
        SPEC_CONSTANT_OP if w[2] <= 0xffff => Ok(()),
        SPEC_CONSTANT_OP => no(format!("opcode {}", w[2])),
        // `groups.rs`, `exec::Machine::meet`; only `tv conv2d` reads modules with these (`Module::parse_with`)
        o if groups::is(o) => Ok(()),
        ARRAY_LENGTH => Ok(()),
        // Only `tv attn` and `tv linear` execute these.
        MATRIX_TIMES_SCALAR | S_DOT..=SU_DOT_ACC_SAT | F_REM | F_MOD => no("not executed here".into()),
        VECTOR_EXTRACT_DYNAMIC | VECTOR_INSERT_DYNAMIC | BIT_FIELD_INSERT..=BIT_COUNT | U_CONVERT | S_CONVERT | COPY_LOGICAL
        | F_UNORD_EQUAL | F_UNORD_LESS_THAN | F_UNORD_GREATER_THAN | F_UNORD_LESS_THAN_EQUAL | F_UNORD_GREATER_THAN_EQUAL => Ok(()),
        FUNCTION if w[2] <= 2 => Ok(()),
        FUNCTION => no(format!("function control {:#x} (only None, Inline and DontInline are hints)", w[2])),
        FUNCTION_PARAMETER | FUNCTION_END | FUNCTION_CALL | LABEL => Ok(()),
        VARIABLE if w.len() == 3 || matches!(w[2], sc::FUNCTION | sc::PRIVATE) => Ok(()),
        VARIABLE => no("an initializer in this storage class".into()),
        LOAD => memory(&w[3..]).or_else(no),
        STORE => memory(&w[2..]).or_else(no),
        COOPERATIVE_MATRIX_LOAD_KHR => memory(w.get(5..).unwrap_or(&[])).or_else(no),
        COOPERATIVE_MATRIX_STORE_KHR => memory(w.get(4..).unwrap_or(&[])).or_else(no),
        ACCESS_CHAIN | IN_BOUNDS_ACCESS_CHAIN | VECTOR_SHUFFLE | COMPOSITE_CONSTRUCT | COMPOSITE_EXTRACT | COMPOSITE_INSERT | COPY_OBJECT
        | SELECT | PHI | IMAGE => Ok(()),
        // image operands: `Machine::run`, where the value of Lod is known
        IMAGE_FETCH | IMAGE_SAMPLE_EXPLICIT_LOD | IMAGE_QUERY_SIZE_LOD | IMAGE_WRITE => Ok(()),
        CONVERT_F_TO_U | CONVERT_F_TO_S | CONVERT_S_TO_F | CONVERT_U_TO_F | F_CONVERT | BITCAST | S_NEGATE | F_NEGATE | I_ADD | F_ADD
        | I_SUB | F_SUB | I_MUL | F_MUL | U_DIV | S_DIV | F_DIV | U_MOD | S_REM | S_MOD | VECTOR_TIMES_SCALAR | DOT | ANY | ALL | IS_NAN
        | IS_INF | LOGICAL_EQUAL | LOGICAL_NOT_EQUAL | LOGICAL_OR | LOGICAL_AND | LOGICAL_NOT | I_EQUAL | I_NOT_EQUAL | U_GREATER_THAN
        | S_GREATER_THAN | U_GREATER_THAN_EQUAL | S_GREATER_THAN_EQUAL | U_LESS_THAN | S_LESS_THAN | U_LESS_THAN_EQUAL
        | S_LESS_THAN_EQUAL | F_ORD_EQUAL | F_ORD_NOT_EQUAL | F_UNORD_NOT_EQUAL | F_ORD_LESS_THAN | F_ORD_GREATER_THAN
        | F_ORD_LESS_THAN_EQUAL | F_ORD_GREATER_THAN_EQUAL | SHIFT_RIGHT_LOGICAL | SHIFT_RIGHT_ARITHMETIC | SHIFT_LEFT_LOGICAL
        | BITWISE_OR | BITWISE_XOR | BITWISE_AND | NOT | EXT_INST => Ok(()),
        CONTROL_BARRIER | MEMORY_BARRIER => Ok(()),
        SELECTION_MERGE if w[1] <= 2 => Ok(()),
        SELECTION_MERGE => no(format!("selection control {:#x}", w[1])),
        LOOP_MERGE if w[2] <= 2 => Ok(()),
        LOOP_MERGE => no(format!("loop control {:#x} (only None, Unroll and DontUnroll are hints)", w[2])),
        BRANCH | BRANCH_CONDITIONAL | SWITCH | RETURN | RETURN_VALUE => Ok(()),
        COOPERATIVE_MATRIX_LENGTH_KHR => Ok(()),
        COOPERATIVE_MATRIX_MUL_ADD_KHR if w.len() == 5 || w.len() == 6 && w[5] == 0 => Ok(()),
        COOPERATIVE_MATRIX_MUL_ADD_KHR => no("cooperative matrix operands".into()),
        // no arm in `Machine::run`: UNKNOWN when executed
        UNREACHABLE | KILL | SAMPLED_IMAGE | IMAGE_READ => Ok(()),
        _ => no(NO_ENTRY.into()),
    }
}

/// `known` for `tv linear`, which executes a little more:
/// - OpExtension SPV_KHR_integer_dot_product. OpSDot, OpUDot, OpSUDot and these with AccSat: operands and packed
///   format used.
/// - OpBitFieldInsert, OpBitFieldSExtract, OpBitFieldUExtract: operands used.
/// - OpVectorExtractDynamic, OpVectorInsertDynamic, OpMatrixTimesScalar: operands used, or UNKNOWN when executed.
/// - OpGroupNonUniform...: operands used (`groups.rs`, `linear::exec::Machine::meet`).
/// - OpArrayLength: structure and member used.
/// - OpCooperativeMatrixMulAddKHR: cooperative matrix operands used (`linear::exec`: none, or all four signed).
pub fn known_to_linear(m: &Module, i: &Inst) -> Result<(), String> {
    match i.op {
        op::EXTENSION if matches!(&decode_string(&i.w).0[..], "SPV_KHR_integer_dot_product") => Ok(()),
        op::S_DOT..=op::SU_DOT_ACC_SAT | op::BIT_FIELD_INSERT..=op::BIT_FIELD_U_EXTRACT => Ok(()),
        o if groups::is(o) => Ok(()),
        op::ARRAY_LENGTH => Ok(()),
        op::COOPERATIVE_MATRIX_MUL_ADD_KHR | op::VECTOR_EXTRACT_DYNAMIC | op::VECTOR_INSERT_DYNAMIC | op::MATRIX_TIMES_SCALAR => Ok(()),
        _ => known(m, i),
    }
}
const NO_ENTRY: &str = "no entry for this opcode";

/// The memory operands of a load or store, in any storage class. Volatile forbids optimizations and
/// Nontemporal is a hint: neither changes the value. MakePointerAvailable, MakePointerVisible and
/// NonPrivatePointer only add an order; `Prog::synchronized` reads them for shared memory, and elsewhere
/// the tool relies on no order. Aligned is a promise about the address and refused: the address includes
/// the place where the host binds the buffer, or the driver puts shared memory, which is not known here.
fn memory(ops: &[u32]) -> Result<(), String> {
    match ops.first() {
        Some(k) if k & 2 != 0 => Err(format!("memory operands {k:#x}: Aligned {} cannot be checked", ops.get(1).unwrap_or(&0))),
        Some(k) if k & !0x3d != 0 => Err(format!("memory operands {k:#x}")),
        _ => Ok(()),
    }
}

/// - RelaxedPrecision (0): `exec::narrow`, `exec::relaxed_operands`; refused on a member.
/// - SpecId (1), ArrayStride (6), BuiltIn (11), Binding (33), Offset (35): used.
/// - Block (2): says that a struct is an interface block: form.
/// - Restrict (19): "allowed, but has no effect" in the GLSL450 and Vulkan memory models, which assume no
///   aliasing anyway; `Prog::new` and `Prog::no_alias` see to that.
/// - Coherent (23): only adds an order, which the tool does not use.
/// - NonWritable (24), NonReadable (25): checked at the access, for the variables of the host's resources;
///   refused on anything else, for example a function parameter.
/// - DescriptorSet (34): listed (0).
/// - NoContraction (42): forbids optimizations. The rules for constants hold without it.
fn decoration(m: &Module, id: u32, d: u32, member: bool) -> Result<(), String> {
    let on = m.def.get(&id).map(|k| &m.insts[*k]);
    match d {
        0 if member => Err("member decoration 0".into()),
        0 | 1 | 2 | 6 | 11 | 19 | 23 | 33 | 34 | 35 | 42 => Ok(()),
        24 | 25 if member => Ok(()),
        24 | 25 => match on {
            Some(i) if i.op == op::VARIABLE && matches!(i.w[2], sc::UNIFORM_CONSTANT | sc::UNIFORM | sc::STORAGE_BUFFER) => Ok(()),
            _ => Err(format!("decoration {d} on something that is not a resource of the host")),
        },
        _ => Err(format!("{}decoration {d}", if member { "member " } else { "" })),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Every opcode the parser knows has an entry, and no other.
    #[test]
    fn every_opcode_has_an_entry() {
        let m = Module::parse(&[0x0723_0203u32, 0x0001_0300, 0, 1, 0].iter().flat_map(|x| x.to_le_bytes()).collect::<Vec<_>>()).unwrap();
        for o in 0..=u16::MAX {
            let r = known(&m, &Inst { op: o, w: vec![0; 8], word: 0 });
            assert_eq!(r.is_err_and(|e| e.contains(NO_ENTRY)), op_name(o).is_none(), "{o}");
        }
    }

    /// Only hints pass: the controls and memory operands with a promise are refused, each alone and with
    /// the ones that are allowed.
    #[test]
    fn promises_are_refused() {
        let m = Module::parse(&[0x0723_0203u32, 0x0001_0300, 0, 1, 0].iter().flat_map(|x| x.to_le_bytes()).collect::<Vec<_>>()).unwrap();
        let ok = |o: u16, w: &[u32]| known(&m, &Inst { op: o, w: w.to_vec(), word: 0 }).is_ok();
        for k in 0..=0x1ff {
            assert_eq!(ok(op::LOOP_MERGE, &[1, 2, k, 1, 1, 1, 1, 1, 1, 1]), k <= 2, "{k:#x}");
            assert_eq!(ok(op::FUNCTION, &[1, 2, k, 3]), k <= 2, "{k:#x}");
            assert_eq!(ok(op::LOAD, &[1, 2, 3, k, 4, 4, 4]), k & !0x3d == 0, "{k:#x}");
            assert_eq!(ok(op::STORE, &[1, 2, k, 4, 4, 4]), k & !0x3d == 0, "{k:#x}");
            assert_eq!(ok(op::COOPERATIVE_MATRIX_LOAD_KHR, &[1, 2, 3, 4, 5, k, 4, 4, 4]), k & !0x3d == 0, "{k:#x}");
            assert_eq!(ok(op::COOPERATIVE_MATRIX_STORE_KHR, &[1, 2, 3, 4, k, 4, 4, 4]), k & !0x3d == 0, "{k:#x}");
        }
    }
}
