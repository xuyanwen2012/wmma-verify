# The answers as JSON

`tv linear --json FILE`, `tv conv2d --json FILE` `tv attn --kernel K --json FILE` and `tv attn --passes PLAN --json FILE` write `wmma_verify.check.v1`. The schema is
[check.v1.json](../tv/linear/schemas/check.v1.json). `tool` says which of the three wrote the file, and with it which fields a layer has. All three
take a kernel that ExecuTorch does not know, if it has the interface of ExecuTorch's kernels.

| Exit code | Meaning |
|---|---|
| 0 | every layer `accept` |
| 1 | a layer `reject` |
| 3 | no `reject`, but an `unknown` |
| 2 | the question is wrong (option, file, layer); no JSON is written |

## A linear kernel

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
| `--no-values` | find out only whether the kernel is `harmless`, see [An unknown that does no harm](#an-unknown-that-does-no-harm). Takes a fraction of the time and never answers `accept` |

For 4w and 8da4w the shader needs the bindings, the uniforms and the constants 0 to 6 of the shipped shaders in `ref/linear-e21d1ed1c7`: the tool sets the constants for each layer as ExecuTorch does. The weight and the quantized input come from the shipped pack and quantize shaders, which run first. A shader whose constants are filled in already gets `unknown`, because its values belong to one layer only.

**8da4w layers to choose.** The shipped quantize shader has two limits, and a layer outside of them is a `reject` that is not the kernel's fault: K / group has to be a multiple of 4 for groups below 128 and of 2 from 128 on (else some lanes return before a barrier that others wait at), and M a multiple of 4 with `texture3d` (else it reads past the input). Each fault names the `shader` it is in: `pack` and `quantize` are ExecuTorch's, `linear` is the kernel.

**Integer sums** may be written with `dotPacked4x8EXT` and `dotPacked4x8AccSatEXT` (signed, unsigned, mixed), `dotEXT` on `i8vec4`, `u8vec4` and `ivec` types, `unpack8` and `pack32`, `bitfieldExtract` and `bitfieldInsert`, shifts and masks, integer products, or cooperative matrices of int8 with int32 sums. The tool proves for each sum that it stays inside int32, whatever the data, and says `unknown` if it cannot. A sum in 8 or 16 bits has to stay inside its own type in the same way. Examples: `tv/linear/kernel/dq8ca.comp`. ExecuTorch's kernels without cooperative matrices, `ref/linear-tiled-66ce9d4fb1`, are accepted with `--tile 32,64 --local 8,8,1 --sg 64`.

**Ways to write a 4w or fp16 kernel** that are understood besides those of the shipped kernels, with an example in `tv/linear/kernel/q4.comp`:

- `subgroupBarrier()` between shared accesses of one subgroup, if every invocation of the work group comes to it. It orders nothing between two subgroups.
- The bits of an integer read as a float, if the float is a linear function of one integer: `unpackFloat2x16(w | 0x6400) - 1032` for `w - 8`. Numbers that are denormal in 16 bits are `unknown`, because a device may flush them to 0.
- A cooperative matrix times a scalar.
- Everything that [all three tools](#what-all-three-tools-run) run: operations over the subgroup, 8- and 16-bit integers, single elements of a cooperative matrix, `.length()`.
- The weight and the quantized input as unsigned integers, also in cooperative matrices of uint8.
- The hint `nontemporal` on an image that is written.
- Loaded data under a mask that is 0, so that the compiler keeps the loads.

`unknown`, with the advice in `reason`: the quotient of a negative integer that leaves a remainder (SPIR-V does not say how it is rounded), a float that may be negative or too large converted to an integer that cannot hold it, bits of an integer that may be a denormal float, several float steps on constants unless they are `precise`, a reduction of constants whose result depends on the order.

## An fp16 layer

A layer without quantization is a line `name fp16 M N K - texture3d -` (or `buffer`), or `--op fp16 --shape M,N,K --io texture3d`. ExecuTorch's pack shader puts the weight into blocks of 4 output x 4 input channels, in one of four layouts, and the layout decides the interface. The host's choice is the default (`panel2` or `panel4` on the 780M, except for a buffer with K > 1536); `weight=LAYOUT` at the end of the line or `--weight LAYOUT` asks for another.

With `K4 = ceil(K / 4)`, `N4 = ceil(N / 4)`, the four outputs `4 * n4 ..` and the input channel `k = 4 * k4 + dk`:

| Layout | Where the `f16vec4` is | Bindings from 3 on | Push constants | Constants from 3 on |
|---|---|---|---|---|
| `panel2`, `panel4` (T = 2, 4) | buffer, `(((n4 / T) * K4 + k4) * T + n4 % T) * 4 + dk` | 3 bias (a dummy), 4 input sizes, 5 output sizes, 6 bias sizes | `int 1, float 1, float 1` | 3 bias = false, 4 one batch = true, 5 T |
| `buffer` | buffer, `(k4 * N4 + n4) * 4 + dk` | 3 input sizes, 4 output sizes | `int 1` | none |
| `texture2d` | texel `(n4 * 4 + dk, k4)` | 3 input sizes, 4 output sizes | `int 1` | none |

Bindings 0, 1 and 2 are output, input and weight. Sizes are `{K, M, 1, 1}` and `{N, M, 1, 1}`. Rows of a buffer are padded to a multiple of 4. With `texture2d`, N and K have to be multiples of 4, or the answer is `unknown`. The shaders are in `ref/linear-fp16-66ce9d4fb1`; `tv/linear/kernel/fp16.comp` is a small kernel with cooperative matrices for the layout `buffer`.

## A conv2d kernel

`tv conv2d` checks a kernel against conv2d on fp16 tensors, with groups 1 and batch 1.

```sh
tv/target/release/tv conv2d --kernel tv/conv2d/kernel/pw-right.spv --tile 32,32 --local 64,1,1 --sg 32 --shared 32768 \
  --shapes tv/conv2d/kernel/shapes_pw.txt --json answer.json
```

| Option | Meaning |
|---|---|
| `--tile P,C` | output pixels and output channels that one work group writes. The pixels are counted row by row over the whole image. Channels are on x of the dispatch and pixels on y |
| `--pixels-on x` | with `--tile P,C`: pixels on x and channels on y |
| `--block W,H` | with `--tile P,C`: the pixels are counted in blocks of W x H, the blocks row by row. P has to be a multiple of W * H |
| `--tile W,H,C` | instead: width, height and channels of the output that one work group writes, on x, y and z |
| `--local`, `--sg`, `--shared`, `--fp16-sums` | as for `tv linear` |
| `--constant ID=VALUE` | a constant of the kernel, with an id above 9 for 1x1 and above 14 for the rest |
| `--shapes FILE [--only NAME,..]` or `--layer LINE` | the layers, see below |
| `--threads N`, `--plan` | threads, and print the constants and work groups without a run |

The number of work groups follows from the tile, rounded up on each axis. A layer is a line

```
name C_in C_out K_h K_w stride_h stride_w pad_h pad_w dil_h dil_w in_h in_w
     [bias] [act=relu|clamp:MIN:MAX|leaky:SLOPE] [res=add:ALPHA|sub:ALPHA|mul] [scale] [weight=buffer|texture2d]
```

`res` adds, subtracts or multiplies by a second tensor, `scale` multiplies that tensor by a number per channel first, `act` comes last.

**The interface depends on the size of the kernel** and is that of ExecuTorch main 66ce9d4fb1 (`ref/conv2d-66ce9d4fb1`). Both have the bindings 0 output,
1 input, 2 packed weight, 3 bias, 4 residual and 5 scale. Input, output and residual are `texture3d` with four channels per texel, bias and scale
`texture2d` with one row. A tensor that the layer does not have is still bound; without a bias it holds zeros.

| | 1x1: `pointwise`, as `conv2d_pw_tiled` | the rest: `direct`, as `conv2d_tiled` |
|---|---|---|
| Uniforms | 6 input sizes `{W, H, C, 1}`, 7 output sizes | 6 `{W, H, ceil(C / 4)}` of the output, 7 input sizes, 8 kernel, stride, padding, dilation (x, y each), 9 `{dilation * (kernel - 1) + 1` in x and y, `C_in` rounded up to 4`}`, 10 activation_a, activation_b, residual_alpha |
| Push constants | stride_h, stride_w, padding_h, padding_w (int), activation_a, activation_b, residual_alpha (float) | none |
| Constants from 3 on | 3 stride 1 without padding | 3 groups = 1, 4 `C_in / 4`, 5 kernel width, 6 has_bias, 7 C_in, 8 C_out |
| Constants for the epilogue | 4 to 8: has_activation, activation_op, has_residual, has_scale, residual_op; 9 is 0 | 9 to 13: the same; 14 which taps lie outside of the input |
| Packed weight | `buffer`, or `weight=texture2d` | `texture2d`, or `weight=buffer` |

ExecuTorch's shader packs the weight first, in the storage that the host chooses on the 780M unless the layer says otherwise.

A layer in the JSON has the numbers of the line (`kernel`, `stride`, `padding`, `dilation`, `input` and `output` are `[height, width]`), `interface`
and `weight_storage`. A fault is in the shader `pack` or `conv2d`. `numberings_run` is 1 if nothing in the kernel depends on the subgroups, else 3.

A kernel that reads or writes single elements of a cooperative matrix (`m[i]`) runs with two orders of the elements, because Vulkan does not say which ones an
invocation holds, nor how many. One that is right only for the first is a `reject` whose text begins with "it depends on which elements", even if the driver at hand uses that order.

**Layers to choose**: more input channels than one step of the loop over them takes, so that a barrier in the loop runs; sizes that do not fill the last
work group; a stride and a padding; `res=sub`, because `add` and `mul` do not show a wrong sign or operator for it; an activation. The files
`shapes_pw.txt` and `shapes_direct.txt` in `tv/conv2d/kernel` do this for tiles of 32 x 32.

**Padding by the sampler.** The input may be read with `textureLod(t_in, (p + 0.5) / vec3(textureSize(t_in, 0)), 0)`, or `textureLodOffset`, as
ExecuTorch's `border` variants do. The tool then assumes a sampler that takes the nearest texel and gives zeros outside, and an image as large as the
tensor, and says so: `assumes: ["zero-border"]`. A shader that uses `textureSize(t_in, 0)` in another way gets the same entry. The host has to check this, as ExecuTorch does with `samples_zero_outside_tensor`.

`unknown`, besides the reasons for every tool: 8 bits in a buffer, an integer computed from the fp16 data, `textureLod` on another image than the input, with another Lod than 0 or near the edge of a texel, cooperative
matrices that are not 16 x 16 in fp16 or fp32, a cooperative matrix times a scalar, a division of a negative integer that leaves a remainder, more than 65535 work groups on an axis.
Convolutions in several dispatches, such as Winograd, cannot be asked for. Shared variables are taken to start at multiples of 16 bytes.

## An attention kernel

`tv attn --kernel FILE.spv` checks a kernel against causal attention, `sum exp(s_c) V[c] / sum exp(s_c)` over the columns `c <= input_pos + row`, with `s_c = scale * Q[row] K[c]`.

```sh
tv/target/release/tv attn --kernel tv/attn/kernel/right.spv --tile 32,16 --local 32,1,1 --sg 32 --shared 32768 \
  --shapes tv/attn/kernel/shapes.txt --json answer.json
```

| Option | Meaning |
|---|---|
| `--tile ROWS,COLUMNS` | rows of one query head that a work group computes, and columns of the context that it reads at a time (16, 32 or 64) |
| `--local`, `--sg`, `--shared` | as for `tv linear` |
| `--constant ID=VALUE` | a constant of the kernel with an id above 5 |
| `--shapes FILE [--only NAME,..]` or `--layer LINE` | `name D S H_q H_kv input_pos C_max [alone]`: head dimension, rows of Q, query heads, K/V heads, rows of the caches before this step, rows that the caches have room for |
| `--threads N`, `--plan` | threads (4), and print the constants and work groups without a run |

The interface is that of `sdpa_coopmat_prefill` in ExecuTorch commit cb889d560e (`ref/sdpa-cb889d560e`), the same as in 8c3479b140:

| What | Value |
|---|---|
| Bindings, fp16 buffers | 0 output and 1 Q as `[row][query head][d]`, 2 packed K, 3 packed V |
| Bindings, uniforms | 4 `ivec4 {D, H_q, S, 1}`, 5 `ivec4 {D, H_kv, C_max, 1}`, 6 `int input_pos` |
| Constants | 0 to 2 work-group size, 3 `scale` (float), 4 `H_q * D`, 5 capacity: C_max rounded up to a multiple of 64 |
| Work groups | 1 on x, `ceil(S / ROWS)` on y, H_q on z |

ExecuTorch's pack shader runs first. It writes the columns in tiles of 16 and fills the context with zeros up to a multiple of COLUMNS. With `tile = (kv_head * capacity / 16 + c / 16) * 16 * D`, K is at `tile + (d / 16) * 256 + (c % 16) * 16 + d % 16` and V at `tile + d * 16 + c % 16`.

The kernel runs with symbolic Q, K, V and `scale` in 9 orders of the scores (`orders_run`): the order decides which rows get a new maximum and when. `alone` at the end of a line adds one order for each row of a tile, in which only that row rises. Every order also runs on numbers at both ends of fp16. **An `accept` holds for the orders and layers that were run.** `outputs_compared` counts over all orders.

A layer has `head_dim`, `rows`, `query_heads`, `kv_heads`, `input_pos` and `context_max`. `numberings` is always `["shuffled"]`: invocation numbers in the subgroup have no relation to the local ones.

`unknown`, besides the reasons for every tool: cooperative matrices that are not 16 x 16 with fp16 x fp16 + fp32 (so there is no `--fp16-sums`), a work group with cooperative matrices that is not one subgroup in x, `gl_SubgroupID` and most subgroup operations, a number converted to fp16 that is not known to fit, or a branch on a comparison that the order of the scores does not decide.

Kernels to try are in `tv/attn/kernel`: `right`, three with one fault each (`mask`, `no-barrier`, `last-rows`), and `own-size`, which is `unknown`.

## Attention in several dispatches

`tv attn --passes PLAN` runs any shaders one after the other and compares the end with causal attention. It is for kernels that do not have the interface above, such as the three that ExecuTorch uses without cooperative matrices.

```sh
tv/target/release/tv attn --passes tv/attn/passes/right.plan --shared 65536 --json answer.json
```

```text
layer NAME D S H_q H_kv input_pos C_max
pass NAME FILE.spv SUBGROUP|- X,Y,Z RESOURCE,RESOURCE,..
```

A pass has the number of its work groups and what is bound at 0, 1, .. of it. Files are relative to the plan. All specialization constants have to be filled in, `scale = 1 / sqrt(D)` among them. The resources:

| Name | What |
|---|---|
| `output`, `q` | fp16 buffers, `[row][query head][d]` |
| `k`, `v` | the caches, fp16 buffers, `[column][kv head][d]`, with C_max columns. What lies behind the context is NaN |
| `weights_a`, `weights_b` | scratch, fp16 buffers of `H_q * up4(S) * up4(input_pos + S)` numbers. NaN before the first pass |
| `q_sizes`, `kv_sizes`, `input_pos` | uniforms: `ivec4 {D, H_q, S, 1}`, `ivec4 {D, H_kv, C_max, 1}`, `int` |

Races, bounds, writes to an input, elements that are written twice in a pass or never, and loops without an end are decided as above. **The numbers are only compared for six concrete inputs, in fp32 and fp16 arithmetic**, with a tolerance of 0.15 for V in -8 to 8: enough for a wrong mask, a lost column or a value from memory that nobody wrote, not a statement about precision. `largest_error` is the largest difference that was seen. `sha256` is a list with one entry for each pass, and a block in `blocks_never_run` names its `pass`.

Besides what `--kernel` takes, a shader may use

- the memory model GLSL450 with shared memory, sums of cooperative matrices in fp16, a cooperative matrix times a scalar;
- everything under [What all three tools run](#what-all-three-tools-run);
- buffers declared as fp16, `uint`, `uvec2`, `uvec4`, or 16-bit integers. Bytes can be read, not written;
- shared memory of any layout: structs, nested arrays, single variables, and several blocks over the same bytes;
- the bits of a float as an integer and back, also where only some of the bits are known: `packHalf2x16`, `floatBitsToUint`, a mask on two fp16 in one word, an exponential put together from an exponent field;
- `exp`, `exp2`, `log`, `log2`, `pow`, `sqrt`, `inversesqrt`, `floor`, `ceil`, `trunc`, `round`, `fract`, `mod`, `fma`, `dot`, `mix` and the like. The result of a function outside of its domain counts as undefined. `round` of a number that ends in .5 has no result, because its direction is left to the device; `roundEven` has one. Vulkan lets a device compute divisions and functions such as `log2` with a small error. If the kernel decides something by such a result (a comparison, a float that becomes a whole number, arithmetic on its bits), the tool also runs with results that are a little too small, too large, or some of each. So `uint(log2(8.0))`, `log2(8.0) == 3.0` and `mod(6.0, 3.0) == 0.0` are refused, and `uint(log2(8.0) + 0.5)` is not. The same goes for a small difference that is multiplied until it counts. A kernel that decides by such a result takes about three times as long to check, one that only uses it in sums up to twice as long. The directions of the errors are a sample: a fault that needs one certain combination of many can be missed.

`unknown`: a buffer that a pass both reads and writes, work groups that use subgroups and are not made of full ones of a required size, barriers of one subgroup among several, a branch, an index or a conversion to an integer that depends on NaN (what nobody wrote is NaN), a byte written to a buffer, 64-bit integers, cooperative matrices of integers or of another size than 16 x 16, function calls, atomics. Which invocations share a subgroup, and their lanes, are shuffled: Vulkan does not say it, so a shader has to go by `gl_SubgroupID` and `gl_SubgroupInvocationID`.

## What all three tools run

For attention this is about `--passes`. `tv attn --kernel` takes the narrow set of kernels that `tv/attn/kernel` shows.

- **Operations over the subgroup**: broadcast, shuffle, rotate, vote, ballot, reductions and scans, clusters, quads. The whole subgroup has to come to the operation in the same iteration, or the answer is `unknown`: SPIR-V lets a part of it take part, but which part is mostly up to the device. They order no shared memory; only a barrier does. An id for `subgroupBroadcast` that is not the same in the subgroup is a `reject`. A value from an invocation that does not exist, as `subgroupShuffleUp` gives to the first ones, is undefined, and the kernel must not use it.
- **8- and 16-bit integers**: arithmetic, conversions, `pack32`, `unpack16` and the like, shared memory. (64 bits are `unknown`.) The pipeline has to enable `shaderInt8`, `shaderInt16` and the 8- and 16-bit storage features; the tool does not look at that.
- **Single elements `m[i]` of a cooperative matrix**, if the result does not depend on which elements an invocation holds, nor on how many. Take the number from `m.length()` and treat every element alike. The tool runs two ways to deal the elements out; in the second, one invocation holds fewer and the next one more. A kernel that is right for the first only is refused, even if the driver at hand does it that way, and so is a loop to a fixed number.
- **`.length()`** of a buffer, if the kernel is right however much longer than its tensor the buffer is. The tool runs it with two sizes.

## Sums in fp16

The definition adds up in fp32 and the tool does not model rounding, so a sum or product of tensor data in fp16 gives `unknown`. ExecuTorch's own fp16 kernels add up in fp16 up to K = 4096. `--fp16-sums` takes such steps as right, and then also allows cooperative matrices with fp16 sums. The answer of a layer says so: `assumes` has `"fp16-sums"` if the shader has such a step. (The only other entry is `"zero-border"`, of a convolution.) **An `accept` with an assumption needs a second check on numbers**, with values that show rounding and overflow.

## Reading the answer

`verdict` of the file is `reject` if any layer is, else `unknown` if any layer is or if there is none, else `accept`.

| Verdict | Meaning |
|---|---|
| `accept` | no fault on this layer, in each of the `numberings`. **It holds for the layers that were run, not for others** |
| `reject` | `faults` names what is wrong and in which `shader`: `race`, `bounds`, `value`, `ownership` (an output written twice or never), `alignment`, `uniformity` (lanes that do not come to the same barrier) |
| `unknown` | `reason` says what the tool could not decide. It is not a pass |

### An unknown that does no harm

A layer of `tv linear` with the answer `unknown` may have `harmless: true`. Then the kernel ran to its end in every numbering, and the tool did not compute some number that ends in the output, and nothing else is open: no access is out of bounds, no two race, all invocations come to the same barriers, every output element is written once, and no address, branch or barrier depends on what was not computed. `opaque` lists the operations without a result; it is empty if the only doubt is about rounding (sums in fp16 without `--fp16-sums`). **It is not a pass**: whether the output is right has to be found out in another way, for example by numbers on a device, on which the kernel does not hang or write to a wrong place. The two fields are absent otherwise, also with every `accept` and `reject`.

`--no-values` asks for nothing more: data has no value then, `opaque` says so, and a kernel that is right gets `unknown` with `harmless: true`.

### Which layers

Choose the layers so that every part of the shader runs. A layer with a single chunk of K never comes to a barrier inside the loop over K: the kernel `no-barrier-in-loop` in `tv/linear/kernel/` is accepted for K = 32 and rejected for K = 96.

`blocks_never_run` helps with that: the basic blocks of the shader, out of `blocks`, that no lane came to on this layer, by the id of their `OpLabel`. A block counts if it holds more than jumps. A block that is in this list for every layer was never tested, and an `accept` says nothing about it. That can be right: a kernel may hold code for a bias that these layers do not have. Older versions do not write the two fields, nor `assumes`, nor the `shader` of a fault.

What an `accept` does not cover: rounding (values are compared in exact arithmetic), the driver's machine code, speed. See the FINDINGS files in this folder.
