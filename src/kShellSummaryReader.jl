module KShellSummaryReader

export extract_summary

"""
    extract_summary(summary_file) -> Matrix{Float64}

Extract the excitation energy, angular momentum, and parity from a KSHELL
summary file.  Each returned row has the form `[Ex, J, parity]`, with `Ex` in
MeV and parity represented as `+1.0` or `-1.0`.
"""
function extract_summary(summary_file::AbstractString)::Matrix{Float64}
    rows = Vector{NTuple{3, Float64}}()

    for line in eachline(summary_file)
        fields = split(strip(line))
        length(fields) < 8 && continue

        level = tryparse(Int, fields[1])
        spin = tryparse(Float64, fields[2])
        level === nothing && continue
        spin === nothing && continue

        parity = if fields[3] == "+"
            1.0
        elseif fields[3] == "-"
            -1.0
        else
            continue
        end

        excitation_energy = tryparse(Float64, fields[7])
        excitation_energy === nothing && continue
        push!(rows, (excitation_energy, spin, parity))
    end

    isempty(rows) && throw(ArgumentError("Could not find energy levels in $(basename(summary_file))."))

    output = Matrix{Float64}(undef, length(rows), 3)
    for (index, row) in enumerate(rows)
        output[index, :] .= row
    end
    return output
end

end
