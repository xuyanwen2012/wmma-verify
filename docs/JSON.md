# The answers of `tv linear` as JSON

`tv linear --json FILE` writes `wmma_verify.check.v1`. The schema is [check.v1.json](../tv/linear/schemas/check.v1.json).

## A kernel that the host does not know

```sh
tv/target/release/tv linear --kernel FILE.spv --tile 128,128 --local 256,1,1 --sg 32 --shared 65536 \
  --shapes tv/linear/kernel/shapes.txt --json answer.json
```

| Option | Meaning |
|---|---|
| `--tile M,N` | rows and columns of the output that one work group writes. The number of work groups follows from it |
| `--local X,Y,Z` | the work-group size, given to the shader in the constants 0 to 2 |
| `--sg SIZE` | the subgroup size that the pipeline requires, with full subgroups |
| `--shared BYTES` | the shared memory of the device |
| `--constant ID=VALUE` | a constant of the shader with an id above 6 |
| `--rows-on x` | the work groups count the rows of the output on x and the columns on y. Without it it is the other way round |
| `--fp16-sums` | take sums and products in fp16 as right, see below |

For 4w and 8da4w the shader needs the bindings, the uniforms and the constants 0 to 6 of the shipped shaders in `ref/linear-e21d1ed1c7`: the tool sets the constants for each layer as ExecuTorch does. The weight and the quantized input come from the shipped pack and quantize shaders, which run first. A shader whose constants are filled in already gets `unknown`, because its values belong to one layer only.

**8da4w layers to choose.** The shipped quantize shader has two limits, and a layer outside of them is a `reject` that is not the kernel's fault: K / group has to be a multiple of 4 for groups below 128 and of 2 from 128 on (else some lanes return before a barrier that others wait at), and M a multiple of 4 with `texture3d` (else it reads past the input). Each fault names the `shader` it is in: `pack` and `quantize` are ExecuTorch's, `linear` is the kernel.

**Integer sums** may be written with `dotPacked4x8EXT` and `dotPacked4x8AccSatEXT` (signed, unsigned, mixed), `dotEXT` on `i8vec4`, `u8vec4` and `ivec` types, `unpack8` and `pack32`, `bitfieldExtract` and `bitfieldInsert`, shifts and masks, integer products, or cooperative matrices of int8 with int32 sums. The tool proves for each sum that it stays inside int32, whatever the data, and says `unknown` if it cannot. Arithmetic on 8-bit types and 8-bit types in memory are `unknown`. Examples: `tv/linear/kernel/dq8ca.comp`. ExecuTorch's kernels without cooperative matrices, `ref/linear-tiled-66ce9d4fb1`, are accepted with `--tile 32,64 --local 8,8,1 --sg 64`.

## An fp16 layer

A layer without quantization is a line `name fp16 M N K - texture3d -` (or `buffer`), or `--op fp16 --shape M,N,K --io texture3d`. ExecuTorch's pack shader puts the weight into blocks of 4 output x 4 input channels, in one of four layouts, and the layout decides the interface. The host's choice is the default (`panel2` or `panel4` on the 780M, except for a buffer with K > 1536); `weight=LAYOUT` at the end of the line or `--weight LAYOUT` asks for another.

With `K4 = ceil(K / 4)`, `N4 = ceil(N / 4)`, the four outputs `4 * n4 ..` and the input channel `k = 4 * k4 + dk`:

| Layout | Where the `f16vec4` is | Bindings from 3 on | Push constants | Constants from 3 on |
|---|---|---|---|---|
| `panel2`, `panel4` (T = 2, 4) | buffer, `(((n4 / T) * K4 + k4) * T + n4 % T) * 4 + dk` | 3 bias (a dummy), 4 input sizes, 5 output sizes, 6 bias sizes | `int 1, float 1, float 1` | 3 bias = false, 4 one batch = true, 5 T |
| `buffer` | buffer, `(k4 * N4 + n4) * 4 + dk` | 3 input sizes, 4 output sizes | `int 1` | none |
| `texture2d` | texel `(n4 * 4 + dk, k4)` | 3 input sizes, 4 output sizes | `int 1` | none |

Bindings 0, 1 and 2 are output, input and weight. Sizes are `{K, M, 1, 1}` and `{N, M, 1, 1}`. Rows of a buffer are padded to a multiple of 4. With `texture2d`, N and K have to be multiples of 4, or the answer is `unknown`. The shaders are in `ref/linear-fp16-66ce9d4fb1`; `tv/linear/kernel/fp16.comp` is a small kernel with cooperative matrices for the layout `buffer`.

## Sums in fp16

The definition adds up in fp32 and the tool does not model rounding, so a sum or product of tensor data in fp16 gives `unknown`. ExecuTorch's own fp16 kernels add up in fp16 up to K = 4096. `--fp16-sums` takes such steps as right, and then also allows cooperative matrices with fp16 sums. The answer of a layer says so: `assumes` is `["fp16-sums"]` if the shader has such a step, else `[]`. **An `accept` with an assumption needs a second check on numbers**, with values that show rounding and overflow.

## Reading the answer

`verdict` of the file is `reject` if any layer is, else `unknown` if any layer is or if there is none, else `accept`.

| Verdict | Meaning |
|---|---|
| `accept` | no fault on this layer, in each of the `numberings`. **It holds for the layers that were run, not for others** |
| `reject` | `faults` names what is wrong and in which `shader`: `race`, `bounds`, `value`, `ownership` (an output written twice or never), `alignment`, `uniformity` (lanes that do not come to the same barrier) |
| `unknown` | `reason` says what the tool could not decide. It is not a pass |

Choose the layers so that every part of the shader runs. A layer with a single chunk of K never comes to a barrier inside the loop over K: the kernel `no-barrier-in-loop` in `tv/linear/kernel/` is accepted for K = 32 and rejected for K = 96.

`blocks_never_run` helps with that: the basic blocks of the shader, out of `blocks`, that no lane came to on this layer, by the id of their `OpLabel`. A block counts if it holds more than jumps. A block that is in this list for every layer was never tested, and an `accept` says nothing about it. That can be right: a kernel may hold code for a bias that these layers do not have. Older versions do not write the two fields, nor `assumes`, nor the `shader` of a fault.

What an `accept` does not cover: rounding (values are compared in exact arithmetic), the driver's machine code, speed. See [FINDINGS-item13.md](FINDINGS-item13.md) and [FINDINGS-item14.md](FINDINGS-item14.md).
