# ── C Major Scale Example ─────────────────────────────────────────────
#
# Two-octave C major scale rendered using the MusicNotation module.
# This is the refactored version of the original c_major_scale.jl.
#
# Usage:
#   cd musical_notation
#   julia --project=. examples/c_major_scale.jl

using Pkg
Pkg.activate(joinpath(@__DIR__, ".."))

using MusicNotation
using CairoMakie
using MusicTheory

# ── Pitch conversion helper (MusicTheory.Pitch → StaffPitch) ────────
const DIATONIC_INDEX = Dict(:C=>0, :D=>1, :E=>2, :F=>3, :G=>4, :A=>5, :B=>6)

function pitch_to_staff(p::Pitch)
    d = DIATONIC_INDEX[p.class.name]
    o = octave(p)
    position = (d - 2) + (o - 4) * 7
    StaffPitch(position)
end

# ── Build scale pitches ──────────────────────────────────────────────
root = Pitch(PitchClass(:C), 4)
pitches = Pitch[root]
let current = root
    for _ in 1:2
        for ivl in major_scale
            current = current + ivl
            push!(pitches, current)
        end
    end
end
unique!(pitches)

# Convert to NoteEvents: all quarters except last note is a half to fill the bar
n = length(pitches)
events = NoteEvent[]
for (i, p) in enumerate(pitches)
    sp = pitch_to_staff(p)
    dur = (i == n) ? half() : quarter()
    push!(events, NoteEvent(sp, dur))
end

# Group into measures of 4 beats
measures = Measure[]
let beat_acc = 0 // 1, measure_events = Event[]
    for (i, e) in enumerate(events)
        push!(measure_events, e)
        beat_acc += beats(e.duration)
        if beat_acc >= 4 // 1 || i == length(events)
            barline = (i == length(events)) ? BARLINE_FINAL : BARLINE_SINGLE
            push!(measures, Measure(measure_events; barline))
            measure_events = Event[]
            beat_acc = 0 // 1
        end
    end
end

score = Score(
    "",
    [Part("", measures)],
    KeySignature(0),
    TimeSignature(4, 4),
)

fig, _ = render_single_system(score)
save(joinpath(@__DIR__, "..", "c_major_scale_new.png"), fig; px_per_unit=3)
println("Saved c_major_scale_new.png")
