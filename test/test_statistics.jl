using ICABSS: μ, s², σ
using Statistics: mean, var, std
using Random


@testset "mean" begin
    @testset "shapes" begin
        array = randn(5,100)
        list = rand(50)
        @test size(μ(array))==(5,1)
        @test size(μ(list)) == ()
    end
    @testset "values" begin
        @test μ([10,20]) ≈ 15
        list = rand(1:1000, 100)
        @test μ(list) ≈ mean(list)
        matrix = randn(50, 200)
        @test μ(matrix) ≈ mean(matrix, dims=2)
        
    end
end

@testset "variance" begin
    @testset "shapes" begin
        array = randn(5,100)
        list = rand(50)
        @test size(s²(array))==(5,1)
        @test size(s²(list)) == ()
    end
    @testset "values" begin
        @test s²([10,20]) ≈ var([10,20])
        list = rand(50)
        @test s²(list) ≈ var(list)
        array = randn(5,100)
        @test s²(array) ≈ var(array, dims=2)
    end
end

@testset "std" begin
    @testset "shapes" begin
        array = randn(5,100)
        list = rand(1:1000, 100)
        @test size(σ(array))==(5,1)
        @test size(σ(list)) == ()
    end
    @testset "values" begin
        @test σ([10,20]) ≈ std([10,20])
        list = rand(50)
        @test σ(list) ≈ std(list)
        array = randn(5,100)
        @test σ(array) ≈ std(array, dims=2)
    end
end

