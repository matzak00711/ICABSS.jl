using ICABSS
using Test

@testset "ICABSS.jl" begin
    include("audio_test.jl")
    include("signals_test.jl")
    @testset "Statistics" begin include("test_statistics.jl") end

    # AI Generated — Start (Codex, GPT 6.2 Sol)
    include("mixing_test.jl")
end
