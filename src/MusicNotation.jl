module MusicNotation

using Makie
using JSON3

# ── Types (no dependencies) ──────────────────────────────────────────
include("types.jl")

# ── Glyph metrics from Bravura metadata ──────────────────────────────
include("glyphs.jl")

# ── Pitch conversion (depends on types) ──────────────────────────────
include("pitch.jl")

# ── Horizontal spacing (depends on types, glyphs) ────────────────────
include("spacing.jl")

# ── Drawing primitives (depends on types, glyphs) ────────────────────
include("draw.jl")

# ── Layout engine (depends on types, spacing) ────────────────────────
include("layout.jl")

# ── High-level renderer (depends on everything) ──────────────────────
include("render.jl")

# ── Module initialization ────────────────────────────────────────────

function __init__()
    base = dirname(@__DIR__)  # parent of src/
    if isfile(joinpath(base, "Bravura.otf"))
        init_font!(base)
    end
end

# ── Exports ──────────────────────────────────────────────────────────

# Types
export DurationKind, WHOLE, HALF, QUARTER, EIGHTH, SIXTEENTH
export Duration, beats, whole, half, quarter, eighth, sixteenth
export AccidentalKind, NO_ACCIDENTAL, SHARP, FLAT, NATURAL, DOUBLE_SHARP, DOUBLE_FLAT
export StaffPitch, NoteEvent, RestEvent, ChordEvent, Event
export KeySignature, KeyMode, KEY_MAJOR, KEY_MINOR
export TimeSignature
export BarlineKind, BARLINE_SINGLE, BARLINE_DOUBLE, BARLINE_FINAL
export BARLINE_REPEAT_START, BARLINE_REPEAT_END, BARLINE_NONE
export Measure, measure_beats, Part, Score

# Pitch conversion
export staff_position_from_name, DIATONIC_INDEX

# Rendering
export render_single_system, render_score
export NoteHit
export PageLayout, DEFAULT_PAGE
export compute_metrics, render_system!, draw_title!, draw_part_name!
export break_into_systems, system_y_offsets
export SystemLayout, MusicMetrics
export notehead_glyph, ypos

# Glyphs (for advanced users)
export init_font!, font_path, DATA_FONTSIZE

end # module
