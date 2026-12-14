using ICABSS
using Test

@testset "ICABSS.jl" begin
    @testset "Statistics" begin include("test_statistics.jl") end

    # AI Generated — Start (Codex, GPT 6.2 Sol)
    include("mixing_test.jl")
    # AI Generated — End (Codex, GPT 6.2 Sol)
end
