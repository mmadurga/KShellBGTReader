using Test

include(joinpath(@__DIR__, "..", "src", "KShellBGTReader.jl"))
using .KShellBGTReader

function write_fixture(directory, name, contents)
    path = joinpath(directory, name)
    write(path, contents)
    return path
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
             2xJf      Ef      2xJi     Ei       Ex       Mred.    B(EM )->   B(EM)<-   Mom.
             4(   1) -196.640 6(   1) -177.201  19.439   -0.0297    0.0002    0.0001    0.0000
            """,
        )
        joined_log = write_fixture(
            directory,
            "log_joined.txt",
            """
             2xJf      Ef      2xJi     Ei       Ex       Mred.    B(EM )->   B(EM)<-   Mom.
            12(   1) -194.27114(   1) -177.608  16.663   -0.1030    0.0008    0.0007    0.0000
            """,
        )

        spaced = extract_bgt(summary, spaced_log)
        joined = extract_bgt(summary, joined_log)

        @test spaced ≈ [0.914 0.0001 4.0]
        @test joined ≈ [3.283 0.0007 12.0]
    end
end
