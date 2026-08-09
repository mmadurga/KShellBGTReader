using Test

include(joinpath(@__DIR__, "..", "src", "KShellBGTReader.jl"))
include(joinpath(@__DIR__, "..", "src", "kShellSummaryReader.jl"))
using .KShellBGTReader
using .KShellSummaryReader

function write_fixture(directory, name, contents)
    path = joinpath(directory, name)
    write(path, contents)
    return path
end

@testset "KSHELL summary parsing" begin
    mktempdir() do directory
        summary = write_fixture(
            directory,
            "summary_test.txt",
            """
             Energy levels
                N    J prty N_Jp    T     E(MeV)  Ex(MeV)  log-file
                1    0 +     1     17   -10.000    0.000  log_1.txt
                2    3 -     1     17    -9.250    0.750  log_2.txt
            """,
        )

        @test extract_summary(summary) ≈ [0.000 0.0 1.0; 0.750 3.0 -1.0]
    end

    levels = extract_summary(joinpath(@__DIR__, "..", "data", "summary_Al39_sdpf-m.txt"))
    @test size(levels) == (56, 3)
    @test levels[1, :] ≈ [0.000, 2.5, 1.0]
    @test levels[24, :] ≈ [2.982, 5.5, -1.0]
    @test levels[56, :] ≈ [4.916, 6.5, -1.0]
end

@testset "KSHELL transition row parsing" begin
    mktempdir() do directory
        summary = write_fixture(
            directory,
            "summary_Cd130.txt",
            "    1     0 +     1    17   -197.554    0.000  log_Cd130_j0p.txt\n",
        )

        spaced_log = write_fixture(
            directory,
            "log_spaced.txt",
            """
             GT transition  <f||sigma t^(+-)||i>    parity  1  1
             2xJf      Ef      2xJi     Ei       Ex       Mred.    B(EM )->   B(EM)<-   Mom.
             4(   1) -196.640 6(   1) -177.201  19.439   -0.0297    0.0002    0.0001    0.0000
            """,
        )
        joined_log = write_fixture(
            directory,
            "log_joined.txt",
            """
             GT transition  <f||sigma t^(+-)||i>    parity  -1  1
             2xJf      Ef      2xJi     Ei       Ex       Mred.    B(EM )->   B(EM)<-   Mom.
            12(   1) -194.27114(   1) -177.608  16.663   -0.1030    0.0008    0.0007    0.0000
            """,
        )

        spaced = extract_bgt(summary, spaced_log)
        joined = extract_bgt(summary, joined_log)

        @test spaced ≈ [0.914 0.0001 2.0 1.0]
        @test joined ≈ [3.283 0.0007 6.0 -1.0]
    end
end
