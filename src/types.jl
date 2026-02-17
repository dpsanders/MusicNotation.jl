# ── Duration ──────────────────────────────────────────────────────────

@enum DurationKind begin
    WHOLE
    HALF
    QUARTER
    EIGHTH
    SIXTEENTH
end

struct Duration
    kind::DurationKind
    dots::Int

    Duration(kind::DurationKind, dots::Int=0) = new(kind, dots)
end

"""Beats as exact rational arithmetic."""
function beats(d::Duration)::Rational{Int}
    base = Dict(
        WHOLE     => 4//1,
        HALF      => 2//1,
        QUARTER   => 1//1,
        EIGHTH    => 1//2,
        SIXTEENTH => 1//4,
    )[d.kind]
    total = base
    dot_val = base
    for _ in 1:d.dots
        dot_val //= 2
        total += dot_val
    end
    return total
end

# Convenience constructors
whole(dots=0)     = Duration(WHOLE, dots)
half(dots=0)      = Duration(HALF, dots)
quarter(dots=0)   = Duration(QUARTER, dots)
eighth(dots=0)    = Duration(EIGHTH, dots)
sixteenth(dots=0) = Duration(SIXTEENTH, dots)

# ── Accidentals ──────────────────────────────────────────────────────

@enum AccidentalKind begin
    NO_ACCIDENTAL
    SHARP
    FLAT
    NATURAL
    DOUBLE_SHARP
    DOUBLE_FLAT
end

# ── StaffPitch ───────────────────────────────────────────────────────

"""
Staff position on treble clef: E4 = 0 (bottom line), each step = 1 half-space.
F4 = 1, G4 = 2, A4 = 3, B4 = 4 (middle line), C5 = 5, etc.
"""
struct StaffPitch
    position::Int           # half-space from E4=0
    accidental::AccidentalKind

    StaffPitch(pos::Int, acc::AccidentalKind=NO_ACCIDENTAL) = new(pos, acc)
end

# ── Events ───────────────────────────────────────────────────────────

struct NoteEvent
    pitch::StaffPitch
    duration::Duration
    voice::Int
    tie_start::Bool
    tie_end::Bool
    slur_start::Bool
    slur_end::Bool

    NoteEvent(pitch, dur; voice=1, tie_start=false, tie_end=false,
              slur_start=false, slur_end=false) =
        new(pitch, dur, voice, tie_start, tie_end, slur_start, slur_end)
end

struct RestEvent
    duration::Duration
    voice::Int

    RestEvent(dur; voice=1) = new(dur, voice)
end

struct ChordEvent
    pitches::Vector{StaffPitch}
    duration::Duration
    voice::Int
    tie_start::Bool
    tie_end::Bool

    ChordEvent(pitches, dur; voice=1, tie_start=false, tie_end=false) =
        new(pitches, dur, voice, tie_start, tie_end)
end

const Event = Union{NoteEvent, RestEvent, ChordEvent}

# ── Key Signature ────────────────────────────────────────────────────

@enum KeyMode KEY_MAJOR KEY_MINOR

struct KeySignature
    sharps::Int    # positive = sharps, negative = flats, 0 = C major / A minor
    mode::KeyMode

    KeySignature(sharps::Int=0, mode::KeyMode=KEY_MAJOR) = new(sharps, mode)
end

# ── Time Signature ───────────────────────────────────────────────────

struct TimeSignature
    numerator::Int
    denominator::Int
end

# ── Barline ──────────────────────────────────────────────────────────

@enum BarlineKind begin
    BARLINE_SINGLE
    BARLINE_DOUBLE
    BARLINE_FINAL
    BARLINE_REPEAT_START
    BARLINE_REPEAT_END
    BARLINE_NONE
end

# ── Measure ──────────────────────────────────────────────────────────

struct Measure
    events::Vector{Event}
    barline::BarlineKind
    key_sig::Union{KeySignature, Nothing}
    time_sig::Union{TimeSignature, Nothing}
    dynamics::Vector{Tuple{Int,String}}  # (event_index, text) pairs

    Measure(events; barline=BARLINE_SINGLE, key_sig=nothing, time_sig=nothing,
            dynamics=Tuple{Int,String}[]) =
        new(Vector{Event}(events), barline, key_sig, time_sig, dynamics)
end

"""Total beats in a measure."""
function measure_beats(m::Measure)
    return sum(beats(e isa RestEvent ? e.duration : e.duration) for e in m.events; init=0//1)
end

# ── Part & Score ─────────────────────────────────────────────────────

struct Part
    name::String
    measures::Vector{Measure}
end

struct Score
    title::String
    parts::Vector{Part}
    key_sig::KeySignature
    time_sig::TimeSignature
end
