# AI Generated — Start (Codex, GPT 6.2 Sol)
@testset "Signal mixing" begin
    S = [1 2 3; 4 5 6]

    @test mix_signals([2 -1; 0 3], S) == [-2 -1 0; 12 15 18]
    @test mix_signals([1 0; 0 1], S) == S
    @test mix_signals([1 0; 0 1; 1 -1], S) == [1 2 3; 4 5 6; -3 -3 -3]
    @test_throws DimensionMismatch mix_signals([1 0 0], S)

    audio_sources = [0.2 -0.4 0.6; 0.8 0.2 -0.4]
    A = [1.0 0.5; 0.25 1.0]
    expected = [0.6 -0.3 0.4; 0.85 0.1 -0.25]
    @test mix_signals(A, audio_sources) ≈ expected
end
# AI Generated — End (Codex, GPT 6.2 Sol)
