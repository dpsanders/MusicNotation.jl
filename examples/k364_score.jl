# ── Mozart K.364 Score Builder ─────────────────────────────────────────
#
# Shared by mozart_k364_pdf.jl and interactive.jl
# Returns a Score object for K.364 Solo Violin, bars 70–91.

function build_k364_score()
    # Pitch helpers for Eb major
    p(pos)  = StaffPitch(pos)
    pn(pos) = StaffPitch(pos, NATURAL)
    ps(pos) = StaffPitch(pos, SHARP)

    Eb4 = p(0);  F4 = p(1);  G4 = p(2);  Ab4 = p(3)
    Bb4 = p(4);  C5 = p(5);  D5 = p(6);  Eb5 = p(7)
    F5 = p(8);   G5 = p(9);  Ab5 = p(10); Bb5 = p(11)
    C6 = p(12);  D6 = p(13)

    An4 = pn(3);  Bn4 = pn(4);  En5 = pn(7)
    An5 = pn(10); Bn5 = pn(11)

    N(pitch, dur; kw...) = NoteEvent(pitch, dur; kw...)
    R(dur) = RestEvent(dur)

    measures = Measure[]

    # Bar 70
    push!(measures, Measure([N(Eb5, quarter()), R(quarter()), R(half())]))
    # Bar 71
    push!(measures, Measure([R(whole())]))
    # Bar 72
    push!(measures, Measure([N(Eb5, whole(); tie_start=true)]; dynamics=[(1, "p")]))
    # Bar 73
    push!(measures, Measure([N(Eb5, whole(); tie_end=true)]))
    # Bar 74
    push!(measures, Measure([
        N(Eb5, eighth(); slur_start=true), N(D5, eighth()), N(C5, eighth()), N(Bb4, eighth()),
        N(Ab4, eighth()), N(G4, eighth()), N(F4, eighth()), N(Eb4, eighth(); slur_end=true),
    ]))
    # Bar 75
    push!(measures, Measure([
        N(Eb4, quarter(1); slur_start=true), N(F4, eighth()),
        N(G4, quarter(1)), N(Ab4, eighth(); slur_end=true),
    ]))
    # Bar 76
    push!(measures, Measure([
        N(Bb4, quarter(1); slur_start=true), N(C5, eighth()),
        N(D5, quarter(1)), N(Eb5, eighth(); slur_end=true),
    ]))
    # Bar 77
    push!(measures, Measure([
        N(F5, quarter(); slur_start=true), N(Eb5, eighth()), N(D5, eighth()),
        N(C5, eighth()), N(Bb4, eighth()), N(Ab4, eighth()), N(G4, eighth(); slur_end=true),
    ]))
    # Bar 78
    push!(measures, Measure([
        N(Ab4, quarter(); slur_start=true), N(F4, eighth()), N(Ab4, eighth()),
        N(G4, half(); slur_end=true),
    ]))
    # Bar 79
    push!(measures, Measure([
        N(Eb5, quarter(); slur_start=true), N(D5, eighth()), N(Eb5, eighth()),
        N(F5, quarter()), N(Eb5, quarter(); slur_end=true),
    ]; dynamics=[(1, "f")]))
    # Bar 80
    push!(measures, Measure([
        N(D5, half(); slur_start=true), N(Eb5, quarter()), N(Bb4, quarter(); slur_end=true),
    ]))
    # Bar 81
    push!(measures, Measure([
        R(half()), R(quarter()),
        N(Bb4, eighth(); slur_start=true), N(C5, eighth()),
    ]; dynamics=[(4, "p")]))
    # Bar 82
    push!(measures, Measure([
        N(D5, eighth()), N(Eb5, eighth()), N(F5, eighth()), N(G5, eighth()),
        N(Ab5, eighth()), N(G5, eighth()), N(F5, eighth()), N(Eb5, eighth(); slur_end=true),
    ]))
    # Bar 83
    push!(measures, Measure([
        N(D5, quarter(1); slur_start=true), N(Eb5, eighth()),
        N(C5, quarter(1)), N(D5, eighth(); slur_end=true),
    ]))
    # Bar 84
    push!(measures, Measure([
        N(Eb5, quarter(); slur_start=true), N(F5, eighth()), N(Eb5, eighth()),
        N(D5, quarter()), N(C5, quarter(); slur_end=true),
    ]))
    # Bar 85
    push!(measures, Measure([
        N(Bb4, half()), R(quarter()), N(Eb5, quarter()),
    ]; dynamics=[(1, "f")]))
    # Bar 86
    push!(measures, Measure([
        N(Eb5, eighth(); slur_start=true), N(F5, eighth()), N(G5, eighth()), N(Ab5, eighth()),
        N(Bb5, eighth()), N(Ab5, eighth()), N(G5, eighth()), N(F5, eighth(); slur_end=true),
    ]; dynamics=[(1, "p")]))
    # Bar 87
    push!(measures, Measure([
        N(Eb5, eighth(); slur_start=true), N(D5, eighth()), N(C5, eighth()), N(Bb4, eighth()),
        N(Ab4, eighth()), N(Bb4, eighth()), N(C5, eighth()), N(D5, eighth(); slur_end=true),
    ]))
    # Bar 88
    push!(measures, Measure([
        N(Eb5, quarter(1)), N(D5, eighth()), N(C5, quarter(1)), N(Bb4, eighth()),
    ]))
    # Bar 89
    push!(measures, Measure([
        N(Ab4, quarter(); slur_start=true), N(Bb4, quarter()),
        N(C5, quarter()), N(D5, quarter(); slur_end=true),
    ]; dynamics=[(1, "cresc.")]))
    # Bar 90
    push!(measures, Measure([
        N(Eb5, quarter()), R(quarter()), R(half()),
    ]; dynamics=[(1, "f")]))
    # Bar 91
    push!(measures, Measure([R(whole())], barline=BARLINE_FINAL))

    return Score(
        "Sinfonia Concertante K.364 — Solo Violin",
        [Part("Violino principale", measures)],
        KeySignature(-3),
        TimeSignature(4, 4),
    )
end
