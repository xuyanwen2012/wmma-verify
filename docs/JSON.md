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

The shader needs the bindings, the uniforms and the constants 0 to 6 of the shipped shaders in `ref/linear-e21d1ed1c7`: the tool sets the constants for each layer as ExecuTorch does. The weight and the quantized input come from the shipped pack and quantize shaders, which run first. A shader whose constants are filled in already gets `unknown`, because its values belong to one layer only.

## Reading the answer

`verdict` of the file is `reject` if any layer is, else `unknown` if any layer is or if there is none, else `accept`.

| Verdict | Meaning |
|---|---|
| `accept` | no fault on this layer, in each of the `numberings`. **It holds for the layers that were run, not for others** |
| `reject` | `faults` names what is wrong: `race`, `bounds`, `value`, `ownership` (an output written twice or never), `alignment`, `uniformity` (lanes that do not come to the same barrier) |
| `unknown` | `reason` says what the tool could not decide. It is not a pass |

Choose the layers so that every part of the shader runs. A layer with a single chunk of K never comes to a barrier inside the loop over K: the kernel `no-barrier-in-loop` in `tv/linear/kernel/` is accepted for K = 32 and rejected for K = 96.

`blocks_never_run` helps with that: the basic blocks of the shader, out of `blocks`, that no lane came to on this layer, by the id of their `OpLabel`. A block counts if it holds more than jumps. A block that is in this list for every layer was never tested, and an `accept` says nothing about it. That can be right: a kernel may hold code for a bias that these layers do not have. Older versions do not write the two fields.

What an `accept` does not cover: rounding (values are compared in exact arithmetic), the driver's machine code, speed. See [FINDINGS-item13.md](FINDINGS-item13.md) and [FINDINGS-item14.md](FINDINGS-item14.md).
