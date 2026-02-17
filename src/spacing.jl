# ── Horizontal Spacing ────────────────────────────────────────────────
#
# Duration-proportional spacing: width = BASE_SPACING * sqrt(beats)
# This gives a natural-looking layout where longer notes get more space
# but not linearly so.

const BASE_SPACING = 1.8  # staff-spaces per quarter note

"""
    event_width(e::Event) → Float64

Horizontal space allocated to an event, in staff-spaces.
Uses sqrt-proportional spacing (common in music engraving).
"""
function event_width(e::Event)
    b = Float64(beats(e isa NoteEvent ? e.duration :
                       e isa ChordEvent ? e.duration : e.duration))
    return BASE_SPACING * sqrt(b)
end

# ── Measure Layout ───────────────────────────────────────────────────

struct EventLayout
    x::Float64          # x position relative to measure start
    event::Event
end

struct MeasureLayout
    events::Vector{EventLayout}
    width::Float64      # total measure width (content only, no padding)
end

"""
    layout_measure(m::Measure; extra_left=0.0) → MeasureLayout

Compute x-positions for all events in a measure.
`extra_left` adds space at the start (e.g., for key/time signature changes).
"""
function layout_measure(m::Measure; extra_left::Float64=0.0)
    layouts = EventLayout[]
    x = extra_left
    for e in m.events
        push!(layouts, EventLayout(x, e))
        x += event_width(e)
    end
    return MeasureLayout(layouts, x)
end

# ── Key Signature Width ──────────────────────────────────────────────

"""Width of a key signature in staff-spaces."""
function key_sig_width(ks::KeySignature)
    n = abs(ks.sharps)
    n == 0 && return 0.0
    # Each accidental takes about 1.0 ss, plus a small gap
    acc_w = ks.sharps > 0 ? glyph_width("accidentalSharp") : glyph_width("accidentalFlat")
    return n * (acc_w + 0.1) + 0.3  # trailing gap
end

# ── Time Signature Width ─────────────────────────────────────────────

"""Width of a time signature in staff-spaces."""
function time_sig_width(ts::TimeSignature)
    # Width is determined by the wider of numerator/denominator
    num_w = _digit_string_width(ts.numerator)
    den_w = _digit_string_width(ts.denominator)
    return max(num_w, den_w) + 0.6  # padding
end

function _digit_string_width(n::Int)
    digits = string(n)
    w = 0.0
    for ch in digits
        d = parse(Int, ch)
        name = ["timeSig0","timeSig1","timeSig2","timeSig3","timeSig4",
                "timeSig5","timeSig6","timeSig7","timeSig8","timeSig9"][d+1]
        w += glyph_width(name)
    end
    return w
end

# ── Clef Width ───────────────────────────────────────────────────────

clef_width() = glyph_width("gClef") + 0.5  # glyph + trailing gap
