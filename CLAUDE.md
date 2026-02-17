# Music Notation Project

## Project Overview

Julia-based music notation rendering using Makie. Renders scores to static PNGs (CairoMakie) and interactive windows (GLMakie).

## Project Structure

- **Module source:** `src/MusicNotation.jl` with `types.jl`, `glyphs.jl`, `pitch.jl`, `spacing.jl`, `draw.jl`, `layout.jl`, `render.jl`
- **Font files:** `Bravura.otf` + `bravura_metadata.json` in project root
- **Examples:** `examples/c_major_scale.jl`, `examples/mozart_k364_pdf.jl`, `examples/interactive.jl`
- **MIDI data:** `k364_midi/` directory

## Key Architecture

- `StaffPitch(position, accidental)` — position is half-spaces from E4=0
- All glyph metrics from `bravura_metadata.json` loaded at init via `init_font!`
- `fontsize = 4.0 * px_per_staff_space` (SMuFL calibration)
- Duration uses `Rational{Int}` for exact beat arithmetic
- Drawing primitives are backend-agnostic Makie calls (`text!`, `lines!`, `poly!`)
- Module uses `using Makie` (not CairoMakie); backend chosen by examples/scripts

## Interactive GLMakie Viewer (Phase 3) — IMPLEMENTED

### Architecture
- Module uses `using Makie` (backend-agnostic); examples choose CairoMakie or GLMakie
- `NoteHit` struct in `draw.jl` tracks (x, y, measure_idx, event_idx, event)
- `render_system!` returns `Vector{NoteHit}`; `render_score` and `render_single_system` return `(fig, hits)`
- K.364 score data extracted to `examples/k364_score.jl` (`build_k364_score()` function)
- Interactive viewer: `examples/interactive.jl`

### Interactive Controls
- Scroll wheel: zoom, Right-drag: pan
- Left-click: select nearest note (prints pitch/duration to terminal)
- `1`/`2`/`3`/`4`: color selected note red/blue/green/orange
- `0`: clear color on selected note
- `[`/`]`: set practice region start/end at selected note
- `z`: zoom to fit practice region
- `Escape`: clear selection and region
- `r`: reset view, `s`: save annotations to JSON, `q`: quit

## Verification Checklist

1. `julia --project=. examples/mozart_k364_pdf.jl` — still produces PNGs (CairoMakie regression)
2. `julia --project=. examples/interactive.jl` — opens GLMakie window with zoom, click-select, color annotations, save/load
3. `julia --project=. examples/c_major_scale.jl` — still works (regression check)

## Common Gotchas

- Julia 1.10 scope: `for` loops in global scope need `let` blocks for variable reassignment
- Examples need `using CairoMakie` explicitly (for `save`)
- `MusicMetrics` computed from actual pixel dimensions at render time
- Staff line positions: 0, 2, 4, 6, 8 (half-spaces). `ypos(hs) = hs * 0.5`
- MusicTheory is NOT in Project.toml (only in user's default env)
