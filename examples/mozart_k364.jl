# ── Mozart K.364: Solo Violin from MIDI ───────────────────────────────
#
# Sinfonia Concertante in Eb major, K.364 (320d)
# Movement I: Allegro maestoso — Solo Violin part
#
# Reads the MIDI file (downloaded from viola-in-music.com) and extracts
# the solo violin track, converting to MusicNotation types for rendering.
#
# Source: http://www.viola-in-music.com/free-classical-music-midi-download.html
# File:   k364_midi/Sinfonia_Concertante_in_Eb_major_K364_MIDI/01Allegro_maestoso.mid
#
# Usage:
#   cd musical_notation
#   julia --project=. examples/mozart_k364.jl

using Pkg
Pkg.activate(joinpath(@__DIR__, ".."))

using MusicNotation
using CairoMakie
using MIDI

# ── MIDI → MusicNotation conversion ──────────────────────────────────

# MIDI pitch to staff position (treble clef, E4=0)
# MIDI 64 = E4 = position 0
const MIDI_NOTE_NAMES = [:C, :Cs, :D, :Eb, :E, :F, :Fs, :G, :Ab, :A, :Bb, :B]

# Diatonic pitch class index (C=0..B=6) for each MIDI pitch class
# We use Eb major spelling: Bb, Eb, Ab are natural; others are natural or sharp
const DIATONIC_STEP = Dict(
    0 => (0, NO_ACCIDENTAL),   # C
    1 => (0, SHARP),           # C#
    2 => (1, NO_ACCIDENTAL),   # D
    3 => (2, FLAT),            # Eb — in key sig, no accidental needed
    4 => (2, NO_ACCIDENTAL),   # E natural (needs natural sign)
    5 => (3, NO_ACCIDENTAL),   # F
    6 => (3, SHARP),           # F#
    7 => (4, NO_ACCIDENTAL),   # G
    8 => (5, FLAT),            # Ab — in key sig
    9 => (5, NO_ACCIDENTAL),   # A natural (needs natural sign)
    10 => (6, FLAT),           # Bb — in key sig
    11 => (6, NO_ACCIDENTAL),  # B natural (needs natural sign)
)

# Accidentals that are IN the key signature (Eb major: Bb, Eb, Ab)
const KEY_SIG_ACCIDENTALS = Set([(2, FLAT), (5, FLAT), (6, FLAT)])  # (diatonic, acc) pairs

function midi_to_staff_pitch(midi_pitch::Integer)
    pc = midi_pitch % 12
    octave = (midi_pitch ÷ 12) - 1
    diatonic, acc = DIATONIC_STEP[pc]

    # Staff position: E4 = 0 (MIDI 64)
    # diatonic 0=C, 2=E. So E in octave 4 = position 0.
    position = Int(diatonic - 2) + Int(octave - 4) * 7

    # Suppress accidentals that are in the key signature
    display_acc = if (diatonic, acc) in KEY_SIG_ACCIDENTALS
        NO_ACCIDENTAL
    else
        acc
    end

    return StaffPitch(position, display_acc)
end

# ── Quantize MIDI durations to standard note values ──────────────────

function quantize_duration(dur_ticks::Integer, tpq::Integer)
    # dur_ticks / tpq = duration in quarter notes
    ratio = dur_ticks / tpq

    # Snap to nearest standard duration
    # whole=4, dotted-half=3, half=2, dotted-quarter=1.5, quarter=1,
    # dotted-eighth=0.75, eighth=0.5, sixteenth=0.25
    candidates = [
        (4.0,  whole()),
        (3.0,  half(1)),
        (2.0,  half()),
        (1.5,  quarter(1)),
        (1.0,  quarter()),
        (0.75, eighth(1)),
        (0.5,  eighth()),
        (0.25, sixteenth()),
    ]

    best_dur = quarter()
    best_dist = Inf
    for (val, dur) in candidates
        dist = abs(ratio - val)
        if dist < best_dist
            best_dist = dist
            best_dur = dur
        end
    end
    return best_dur
end

# ── Extract measures from MIDI track ─────────────────────────────────

function extract_measures(track, tpq::Integer;
                          start_bar::Int=1, num_bars::Int=8,
                          beats_per_bar::Int=4)
    notes = MIDI.getnotes(track)
    ticks_per_bar = tpq * beats_per_bar

    # Find the tick range for the requested bars
    # Bar numbering: bar 1 starts at tick 0
    start_tick = (start_bar - 1) * ticks_per_bar
    end_tick = start_tick + num_bars * ticks_per_bar

    # Filter notes in range
    bar_notes = [n for n in notes if n.position >= start_tick && n.position < end_tick]

    measures = Measure[]
    for bar_idx in 0:(num_bars - 1)
        bar_start = start_tick + bar_idx * ticks_per_bar
        bar_end = bar_start + ticks_per_bar

        # Notes in this bar
        bar_ns = [(n.position - bar_start, n) for n in bar_notes
                  if n.position >= bar_start && n.position < bar_end]

        events = Event[]
        if isempty(bar_ns)
            # Whole rest
            push!(events, RestEvent(whole()))
        else
            sort!(bar_ns, by=first)

            # Track current position in bar (in ticks)
            current_tick = 0
            for (rel_pos, n) in bar_ns
                # Insert rest if there's a gap
                gap = rel_pos - current_tick
                if gap >= tpq ÷ 4  # at least a 16th note gap
                    rest_dur = quantize_duration(gap, tpq)
                    push!(events, RestEvent(rest_dur))
                end

                pitch = midi_to_staff_pitch(n.pitch)
                dur = quantize_duration(n.duration, tpq)
                push!(events, NoteEvent(pitch, dur))
                current_tick = rel_pos + n.duration
            end

            # Fill remaining time with rest if needed
            remaining = ticks_per_bar - current_tick
            if remaining >= tpq ÷ 4
                rest_dur = quantize_duration(remaining, tpq)
                push!(events, RestEvent(rest_dur))
            end
        end

        barline = (bar_idx == num_bars - 1) ? BARLINE_FINAL : BARLINE_SINGLE
        push!(measures, Measure(events; barline))
    end

    return measures
end

# ── Load MIDI and extract solo violin ────────────────────────────────

midi_path = joinpath(@__DIR__, "..",
    "k364_midi", "Sinfonia_Concertante_in_Eb_major_K364_MIDI", "01Allegro_maestoso.mid")
midi = load(midi_path)
tpq = midi.tpq  # 256

# Track 2 = solo violin, entrance at beat ~284 = bar 72 (0-indexed: bar 71)
# The solo enters ~bar 72 in the score (after orchestral exposition)
violin_track = midi.tracks[2]

# Extract 8 bars starting from bar 72
solo_entrance_bar = 72
measures = extract_measures(violin_track, tpq;
    start_bar=solo_entrance_bar, num_bars=8)

score = Score(
    "Sinfonia Concertante K.364 — Solo Violin",
    [Part("Violin Solo", measures)],
    KeySignature(-3),        # Eb major: 3 flats
    TimeSignature(4, 4),
)

# ── Render ───────────────────────────────────────────────────────────

println("Rendering single system...")
fig = render_single_system(score; fig_width=2400, fig_height=500)
save(joinpath(@__DIR__, "..", "mozart_k364_single.png"), fig; px_per_unit=3)
println("Saved mozart_k364_single.png")

println("Rendering page layout...")
fig2 = render_score(score)
save(joinpath(@__DIR__, "..", "mozart_k364_page.png"), fig2; px_per_unit=3)
println("Saved mozart_k364_page.png")
