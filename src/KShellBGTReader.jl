module KShellBGTReader

export extract_bgt, extract_bgt_pairs

const SUMMARY_ENERGY_RE = r"^\s*1\s+\S+\s+\S+\s+\S+\s+\S+\s+(-?\d+(?:\.\d+)?)"
const LOG_ROW_RE = r"^\s*(\d+)\(\s*\d+\)\s+(-?\d+\.\d{3})\s*\d+\(\s*\d+\)\s+(-?\d+(?:\.\d+)?)\s+(-?\d+(?:\.\d+)?)\s+(-?\d+(?:\.\d+)?)\s+(-?\d+(?:\.\d+)?)\s+(-?\d+(?:\.\d+)?)\s+(-?\d+(?:\.\d+)?)\s*$"
const GT_HEADING_RE = r"parity\s+([+-]?\d+)\s+[+-]?\d+"

function parse_ground_state_energy(summary_file::AbstractString)::Float64
    for line in eachline(summary_file)
        match_result = match(SUMMARY_ENERGY_RE, line)
        if match_result !== nothing
            return parse(Float64, match_result.captures[1])
        end
    end

    throw(ArgumentError("Could not find the first-state energy in $(basename(summary_file))."))
end

function parse_log_rows(log_file::AbstractString, ground_state_energy::Float64)
    rows = Tuple{Float64, Float64, Float64, Float64}[]
    in_table = false
    daughter_parity = nothing

    for line in eachline(log_file)
        if !in_table
            heading_match = match(GT_HEADING_RE, line)
            if heading_match !== nothing
                daughter_parity = parse(Int, heading_match.captures[1]) == 1 ? 1.0 : -1.0
            end
        end
        if occursin("B(EM)<-", line)
            in_table = true
            continue
        end
        in_table || continue

        match_result = match(LOG_ROW_RE, line)
        match_result === nothing && continue

        daughter_spin = parse(Float64, match_result.captures[1]) / 2
        ef = parse(Float64, match_result.captures[2])
        b_gt_back = parse(Float64, match_result.captures[7])
        daughter_parity === nothing && throw(ArgumentError("Could not find GT transition heading in $(basename(log_file))."))
        push!(rows, (ef - ground_state_energy, b_gt_back, daughter_spin, daughter_parity))
    end

    isempty(rows) && throw(ArgumentError("Could not find transition rows in $(basename(log_file))."))
    return rows
end

function normalize_log_files(log_files::AbstractVector{<:AbstractString})
    if !(1 <= length(log_files) <= 3)
        throw(ArgumentError("Please provide between 1 and 3 log files."))
    end

    return collect(log_files)
end

function is_summary_file(path::AbstractString)
    return startswith(basename(path), "summary_")
end

function resolve_summary_and_logs(files::AbstractVector{<:AbstractString})
    if length(files) < 2
        throw(ArgumentError("Please provide one summary file and between 1 and 3 log files."))
    end

    first_is_summary = is_summary_file(first(files))
    last_is_summary = is_summary_file(last(files))

    if first_is_summary == last_is_summary
        throw(ArgumentError("Please provide exactly one summary file, either first or last."))
    end

    if first_is_summary
        summary_file = first(files)
        log_files = files[2:end]
    else
        summary_file = last(files)
        log_files = files[1:end-1]
    end

    return summary_file, normalize_log_files(log_files)
end

function extract_bgt_pairs(
    log_files::AbstractVector{<:AbstractString},
    summary_file::AbstractString,
)
    normalized_logs = normalize_log_files(log_files)
    ground_state_energy = parse_ground_state_energy(summary_file)

    rows = Tuple{Float64, Float64, Float64, Float64}[]
    for log_file in normalized_logs
        append!(rows, parse_log_rows(log_file, ground_state_energy))
    end

    sort!(rows, by = first)
    return rows
end

function extract_bgt_pairs(
    summary_file::AbstractString,
    log_files::AbstractVector{<:AbstractString},
)
    return extract_bgt_pairs(log_files, summary_file)
end

function extract_bgt(
    log_files::AbstractVector{<:AbstractString},
    summary_file::AbstractString,
)::Matrix{Float64}
    rows = extract_bgt_pairs(log_files, summary_file)
    output = Matrix{Float64}(undef, length(rows), 4)

    for (index, (excitation_energy, b_gt_back, daughter_spin, daughter_parity)) in enumerate(rows)
        output[index, 1] = excitation_energy
        output[index, 2] = b_gt_back
        output[index, 3] = daughter_spin
        output[index, 4] = daughter_parity
    end

    return output
end

function extract_bgt(
    summary_file::AbstractString,
    log_files::AbstractVector{<:AbstractString},
)::Matrix{Float64}
    return extract_bgt(log_files, summary_file)
end

function extract_bgt(files::AbstractString...)::Matrix{Float64}
    summary_file, log_files = resolve_summary_and_logs(collect(files))
    return extract_bgt(log_files, summary_file)
end

function extract_bgt_pairs(files::AbstractString...)
    summary_file, log_files = resolve_summary_and_logs(collect(files))
    return extract_bgt_pairs(log_files, summary_file)
end

end
