# KShell BGT Reader

This repository includes a Julia module for extracting excitation energies and `B(GT)<-` values from KSHELL transition log files.

The Julia module lives in [src/KShellBGTReader.jl] and is named `KShellBGTReader`.

## What It Does

Given:

- one summary file
- between 1 and 3 `log_` files

the module:

- reads the ground-state energy from the summary file
- finds the transition table in each log file
- computes excitation energy as `Ef - E_ground`
- extracts the backward transition-strength column as `B(GT)<-`
- extracts the daughter-state spin (`2xJf / 2`) from the first log-table column
- extracts the daughter-state parity from the GT transition heading
- merges and sorts all rows by excitation energy

## Returned Data

The main function returns a `Matrix{Float64}` with 4 columns:

- column 1: excitation energy
- column 2: `B(GT)<-`
- column 3: daughter-state spin (`Jf`)
- column 4: daughter-state parity (`+1` or `-1`)

So the result looks like:

```julia
N x 4 Matrix{Float64}
```

where each row is:

```julia
[excitation_energy  b_gt_back  daughter_spin  daughter_parity]
```

## Loading The Module

From the project root in Julia:

```julia
include("src/KShellBGTReader.jl")
using .KShellBGTReader
```

## Reading Summary Levels

The [src/kShellSummaryReader.jl](src/kShellSummaryReader.jl) module parses the
energy-level table in a KSHELL summary file. Load it with:

```julia
include("src/kShellSummaryReader.jl")
using .KShellSummaryReader
```

Call `extract_summary` with the summary-file path:

```julia
levels = extract_summary("data/summary_Cd130_jj66_n3lovlowk-4hw.txt")
```

The result is an `N x 3 Matrix{Float64}`. Each row contains:

```julia
[excitation_energy  spin  parity]
```

The excitation energy is in MeV, and parity symbols are converted from `+` to
`+1.0` and from `-` to `-1.0`.

## Main Function

Use `extract_bgt`.

### Option 1: pass log files first and summary last

```julia
data = extract_bgt(
    [
        "data/log_Ne29_F29_sdpf-m_tr_j3p_j5p.txt",
        "data/log_Ne29_F29_sdpf-m_tr_j5p_j5p.txt",
        "data/log_Ne29_F29_sdpf-m_tr_j7p_j5p.txt",
    ],
    "data/summary_Ne29_sdpf-m.txt",
)
```

### Option 2: pass the summary file first, then log files

```julia
data = extract_bgt(
    "data/summary_Ne29_sdpf-m.txt",
    "data/log_Ne29_F29_sdpf-m_tr_j3p_j5p.txt",
    "data/log_Ne29_F29_sdpf-m_tr_j5p_j5p.txt",
    "data/log_Ne29_F29_sdpf-m_tr_j7p_j5p.txt",
)
```

### Option 3: pass the summary file first and a vector of log files

```julia
data = extract_bgt(
    "data/summary_Ne29_sdpf-m.txt",
    [
        "data/log_Ne29_F29_sdpf-m_tr_j3p_j5p.txt",
        "data/log_Ne29_F29_sdpf-m_tr_j5p_j5p.txt",
        "data/log_Ne29_F29_sdpf-m_tr_j7p_j5p.txt",
    ],
)
```

## Pair Output

If you want tuples instead of a matrix, use `extract_bgt_pairs`.

```julia
pairs = extract_bgt_pairs(
    ["data/log_Ne29_F29_sdpf-m_tr_j3p_j5p.txt"],
    "data/summary_Ne29_sdpf-m.txt",
)
```

You can also pass the summary file first:

```julia
pairs = extract_bgt_pairs(
    "data/summary_Ne29_sdpf-m.txt",
    ["data/log_Ne29_F29_sdpf-m_tr_j3p_j5p.txt"],
)
```

This returns:

```julia
Vector{Tuple{Float64, Float64, Float64}}
```

where each tuple is:

```julia
(excitation_energy, b_gt_back, daughter_twice_spin)
```

## Basic Example

```julia
include("src/KShellBGTReader.jl")
using .KShellBGTReader

data = extract_bgt(
    ["data/log_Ne29_F29_sdpf-m_tr_j3p_j5p.txt"],
    "data/summary_Ne29_sdpf-m.txt",
)

println(size(data))
println(data[1:5, :])
```

## Input Requirements

- The summary file must contain the first state energy on the line beginning with state `1`.
- Each log file must contain a transition table with the backward strength column used for `B(GT)<-` output.
- You must provide between 1 and 3 log files.
- When passing only strings, the summary file can be first or last, but it must be the only `summary_` file in the call.

## Errors

The module throws an `ArgumentError` if:

- fewer than 1 or more than 3 log files are provided
- the summary file is not provided exactly once as the first or last file in an all-string call
- the summary ground-state energy cannot be found
- no transition rows can be found in a log file

## Example Command Line Usage

You can run Julia directly from the project root:

```bash
julia --project=. -e 'include("src/KShellBGTReader.jl"); using .KShellBGTReader; data = extract_bgt(["data/log_Ne29_F29_sdpf-m_tr_j3p_j5p.txt"], "data/summary_Ne29_sdpf-m.txt"); println(size(data))'
```
