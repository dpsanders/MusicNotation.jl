# ── Mozart K.364: Solo Violin, transcribed from PDF ──────────────────
#
# Sinfonia Concertante in Eb major, K.364 (320d)
# Movement I: Allegro maestoso — Solo Violin part
#
# Transcribed from: k364_dieringer.pdf (American Viola Society edition,
# arr. Joshua Dieringer, 2017/2018)
# Pages 8–10: Rehearsal B through Rehearsal C
#
# Usage:
#   cd musical_notation
#   julia --project=. examples/mozart_k364_pdf.jl

using Pkg
Pkg.activate(joinpath(@__DIR__, ".."))

using MusicNotation
using CairoMakie

# ── Score builder (shared with interactive.jl) ────────────────────────

include("k364_score.jl")

score = build_k364_score()

# ── Render ───────────────────────────────────────────────────────────

println("Rendering single system...")
fig, _ = render_single_system(score; fig_width=2400, fig_height=500)
save(joinpath(@__DIR__, "..", "mozart_k364_single.png"), fig; px_per_unit=3)
println("Saved mozart_k364_single.png")

println("Rendering page layout...")
fig2, _ = render_score(score)
save(joinpath(@__DIR__, "..", "mozart_k364_page.png"), fig2; px_per_unit=3)
println("Saved mozart_k364_page.png")
