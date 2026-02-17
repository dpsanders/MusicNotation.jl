# ── Pitch Conversion Utilities ────────────────────────────────────────
#
# StaffPitch is self-contained (no MusicTheory dependency).
# For MusicTheory integration, see the helper in examples/c_major_scale.jl.

# Map note name symbol to diatonic index: C=0, D=1, …, B=6
const DIATONIC_INDEX = Dict(:C=>0, :D=>1, :E=>2, :F=>3, :G=>4, :A=>5, :B=>6)

"""
    staff_position_from_name(name::Symbol, octave::Int) → Int

Compute treble clef half-space position from note name and octave.
E4 = 0 (bottom staff line).

    staff_position_from_name(:C, 4)  # → -2  (middle C, below staff)
    staff_position_from_name(:G, 4)  # →  2  (second line)
"""
function staff_position_from_name(name::Symbol, octave::Int)
    d = DIATONIC_INDEX[name]
    return (d - 2) + (octave - 4) * 7
end
