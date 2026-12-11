using ICABSS
using Test

@testset "ICABSS.jl" begin
    @testset "Statistics" begin include("test_statistics.jl") end
end
