hyusing ICABSS
using Documenter

DocMeta.setdocmeta!(ICABSS, :DocTestSetup, :(using ICABSS); recursive=true)

makedocs(;
    modules=[ICABSS],
    authors="Mateusz Zakrzewski <m.zakrzewski@campus.tu-berlin.de>, Ersin Cirganis <ersin.cirganis@campus.tu-berlin.de>, Carla Victoria Matthews <c.matthews@campus.tu-berlin.de>, Patryk Eryk Merino-Wisniewski <p.merino-wisniewski@campus.tu-berlin.de>, Nguyen Khanh Tran <nguyen.khanh.tran@campus.tu-berlin.de>",
    sitename="ICABSS.jl",
    format=Documenter.HTML(;
        canonical="https://matzak00711.github.io/ICABSS.jl",
        edit_link="main",
        assets=String[],
    ),
    pages=[
        "Home" => "index.md",
        # AI Generated — Start (Claude Code, claude-opus-5-5)
        "Audio" => "audio.md",
        "Signals" => "signals.md",
        "Mixing" => "mixing.md",
        "Statistics" => "statistics.md",
        # AI Generated — End (Claude Code, claude-opus-5-5)
        "API Reference" => "api.md",
        "Preprocessing" => "preprocessing.md"

        
    ],
)

deploydocs(;
    repo="github.com/matzak00711/ICABSS.jl",
    devbranch="main",
)
