using ICABSS
using Test

@testset "ICABSS.jl" begin
    include("signals_test.jl")
    include("mixing_test.jl")
end
