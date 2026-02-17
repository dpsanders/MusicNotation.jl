# ── Drawing Primitives ────────────────────────────────────────────────
#
# All functions take an Axis, coordinates in staff-space units, and MusicMetrics.
# y_offset shifts the entire system vertically (for multi-system layout).

using Makie

# ── NoteHit (for interactive click-to-select) ────────────────────────

struct NoteHit
    x::Float64
    y::Float64
    measure_idx::Int
    event_idx::Int
    event::Event
end

# ── Staff Geometry ───────────────────────────────────────────────────

const STAFF_LINE_POSITIONS = [0, 2, 4, 6, 8]  # half-space positions
const MIDDLE_LINE_POS = 4                        # B4

ypos(half_sp, y_offset=0.0) = half_sp * 0.5 + y_offset

# ── Colours ──────────────────────────────────────────────────────────

const STAFF_COLOR = (:black, 0.3)
const NOTE_COLOR  = :black

# ── Data-space font size (scales with zoom) ───────────────────────────
# SMuFL: 1em = 4 staff spaces. In our data coords, 4 staff spaces = 4.0 units.
const DATA_FONTSIZE = 4.0

# ── MusicMetrics ─────────────────────────────────────────────────────

struct MusicMetrics
    fontsize::Float64
    px_per_ss::Float64
    staff_lw::Float64
    stem_lw::Float64
    leger_lw::Float64
    thin_bar_lw::Float64
    thick_bar_lw::Float64
    bar_sep::Float64
end

function compute_metrics(fig, ax)
    Makie.update_state_before_display!(fig)
    viewport = ax.scene.viewport[]
    pixel_height = viewport.widths[2]
    yl = ax.yaxis.attributes.limits[]
    data_height = yl[2] - yl[1]
    px_per_unit = pixel_height / data_height

    px_per_ss = px_per_unit
    fontsize = 4.0 * px_per_ss

    m = MusicMetrics(
        fontsize,
        px_per_ss,
        staff_line_thickness() * px_per_ss,
        stem_thickness() * px_per_ss,
        leger_line_thickness() * px_per_ss,
        thin_barline_thickness() * px_per_ss,
        thick_barline_thickness() * px_per_ss,
        barline_separation(),
    )
    return m
end

# ── Staff Lines ──────────────────────────────────────────────────────

function draw_staff_lines!(ax, x_left, x_right, m::MusicMetrics; y_offset=0.0)
    for lp in STAFF_LINE_POSITIONS
        y = ypos(lp, y_offset)
        lines!(ax, [x_left, x_right], [y, y]; color=STAFF_COLOR, linewidth=m.staff_lw)
    end
end

# ── Clef ─────────────────────────────────────────────────────────────

function draw_clef!(ax, x, m::MusicMetrics; y_offset=0.0)
    text!(ax, x, ypos(2, y_offset); text=string(GLYPH_GCLEF), font=font_path(),
        fontsize=DATA_FONTSIZE, markerspace=:data, color=NOTE_COLOR, align=(:left, :baseline))
    return x + glyph_width("gClef")
end

# ── Key Signature ────────────────────────────────────────────────────

# Sharp positions on treble clef (half-space from bottom line)
# Order: F♯ C♯ G♯ D♯ A♯ E♯ B♯
const SHARP_POSITIONS = [8, 5, 9, 6, 3, 7, 4]

# Flat positions on treble clef
# Order: B♭ E♭ A♭ D♭ G♭ C♭ F♭
const FLAT_POSITIONS = [4, 7, 3, 6, 2, 5, 1]

function draw_key_signature!(ax, x, ks::KeySignature, m::MusicMetrics; y_offset=0.0)
    ks.sharps == 0 && return x

    n = abs(ks.sharps)
    if ks.sharps > 0
        glyph = GLYPH_ACCIDENTAL_SHARP
        positions = SHARP_POSITIONS
        acc_width = glyph_width("accidentalSharp")
    else
        glyph = GLYPH_ACCIDENTAL_FLAT
        positions = FLAT_POSITIONS
        acc_width = glyph_width("accidentalFlat")
    end

    spacing = acc_width + 0.1
    for i in 1:n
        y = ypos(positions[i], y_offset)
        text!(ax, x, y; text=string(glyph), font=font_path(),
            fontsize=DATA_FONTSIZE, markerspace=:data, color=NOTE_COLOR, align=(:left, :baseline))
        x += spacing
    end
    return x + 0.2  # trailing gap
end

# ── Time Signature ───────────────────────────────────────────────────

function draw_time_signature!(ax, x, ts::TimeSignature, m::MusicMetrics; y_offset=0.0)
    num_w = _digit_string_width(ts.numerator)
    den_w = _digit_string_width(ts.denominator)
    total_w = max(num_w, den_w)

    # Center numerator and denominator
    _draw_ts_number!(ax, x + (total_w - num_w) / 2, ypos(6, y_offset), ts.numerator, m)
    _draw_ts_number!(ax, x + (total_w - den_w) / 2, ypos(2, y_offset), ts.denominator, m)

    return x + total_w + 0.6
end

function _draw_ts_number!(ax, x, y, n::Int, m::MusicMetrics)
    for ch in string(n)
        d = parse(Int, ch)
        glyph = GLYPH_TIMESIG_DIGITS[d + 1]
        name = ["timeSig0","timeSig1","timeSig2","timeSig3","timeSig4",
                "timeSig5","timeSig6","timeSig7","timeSig8","timeSig9"][d+1]
        text!(ax, x, y; text=string(glyph), font=font_path(),
            fontsize=DATA_FONTSIZE, markerspace=:data, color=NOTE_COLOR, align=(:left, :baseline))
        x += glyph_width(name)
    end
end

# ── Barlines ─────────────────────────────────────────────────────────

function draw_barline!(ax, x, kind::BarlineKind, m::MusicMetrics; y_offset=0.0)
    y_bot = ypos(0, y_offset)
    y_top = ypos(8, y_offset)

    if kind == BARLINE_SINGLE
        lines!(ax, [x, x], [y_bot, y_top]; color=NOTE_COLOR, linewidth=m.thin_bar_lw)
        return x
    elseif kind == BARLINE_DOUBLE
        lines!(ax, [x, x], [y_bot, y_top]; color=NOTE_COLOR, linewidth=m.thin_bar_lw)
        x2 = x + m.bar_sep
        lines!(ax, [x2, x2], [y_bot, y_top]; color=NOTE_COLOR, linewidth=m.thin_bar_lw)
        return x2
    elseif kind == BARLINE_FINAL
        lines!(ax, [x, x], [y_bot, y_top]; color=NOTE_COLOR, linewidth=m.thin_bar_lw)
        x2 = x + m.bar_sep
        lines!(ax, [x2, x2], [y_bot, y_top]; color=NOTE_COLOR, linewidth=m.thick_bar_lw)
        return x2
    else
        return x
    end
end

# ── Ledger Lines ─────────────────────────────────────────────────────

function ledger_line_positions(pos)
    ledgers = Int[]
    pos <= -2 && for lp in -2:-2:pos; push!(ledgers, lp); end
    pos >= 10 && for lp in 10:2:pos;  push!(ledgers, lp); end
    return ledgers
end

function draw_ledger_lines!(ax, note_xs, note_positions, m::MusicMetrics; y_offset=0.0)
    full_hw = nh_width() / 2 + leger_line_extension()

    # Group: for each ledger y-level, collect the x-positions that need it
    level_xs = Dict{Int, Vector{Float64}}()
    for (x, pos) in zip(note_xs, note_positions)
        for lp in ledger_line_positions(pos)
            push!(get!(level_xs, lp, Float64[]), x)
        end
    end

    for (lp, xs) in level_xs
        sort!(xs)
        ly = ypos(lp, y_offset)
        for (idx, cx) in enumerate(xs)
            hw_left = full_hw
            hw_right = full_hw
            if idx > 1
                gap = cx - xs[idx - 1]
                if gap < 2 * full_hw
                    hw_left = gap / 2 - 0.05
                end
            end
            if idx < length(xs)
                gap = xs[idx + 1] - cx
                if gap < 2 * full_hw
                    hw_right = gap / 2 - 0.05
                end
            end
            lines!(ax, [cx - hw_left, cx + hw_right], [ly, ly];
                color=NOTE_COLOR, linewidth=m.leger_lw)
        end
    end
end

# ── Stem ─────────────────────────────────────────────────────────────

const MIN_STEM_LENGTH = 3.0       # staff-spaces (Gould)
const FLAG_STEM_EXTENSION = 1.0   # extra stem for flagged notes

function stem_direction(pos::Int)
    return pos < MIDDLE_LINE_POS ? :up : :down
end

function stem_params(pos::Int; y_offset=0.0, extra_length=0.0)
    y = ypos(pos, y_offset)
    len = MIN_STEM_LENGTH + extra_length
    if stem_direction(pos) == :up
        return (direction=:up, base_y=y, tip_y=y + len)
    else
        return (direction=:down, base_y=y, tip_y=y - len)
    end
end

function draw_stem!(ax, x, pos, dur_kind::DurationKind, m::MusicMetrics; y_offset=0.0)
    !has_stem(dur_kind) && return nothing

    # Extra stem length for flagged notes
    extra = dur_kind in (EIGHTH, SIXTEENTH) ? FLAG_STEM_EXTENSION : 0.0
    sp = stem_params(pos; y_offset, extra_length=extra)

    inset = 0.06
    if sp.direction == :up
        stem_x = x + nh_width() / 2 - inset
        stem_base = sp.base_y + stem_up_se()[2]
    else
        stem_x = x - nh_width() / 2 + inset
        stem_base = sp.base_y + stem_down_nw()[2]
    end
    lines!(ax, [stem_x, stem_x], [stem_base, sp.tip_y];
        color=NOTE_COLOR, linewidth=m.stem_lw)
    return (stem_x=stem_x, tip_y=sp.tip_y, direction=sp.direction)
end

# ── Flags ────────────────────────────────────────────────────────────

function draw_flag!(ax, stem_x, tip_y, dur_kind::DurationKind, stem_up::Bool, m::MusicMetrics)
    glyph = flag_glyph(dur_kind, stem_up)
    glyph === nothing && return

    # Flag attaches at stem tip. For up-stems, flag hangs down from tip.
    # For down-stems, flag goes up from tip.
    text!(ax, stem_x, tip_y; text=string(glyph), font=font_path(),
        fontsize=DATA_FONTSIZE, markerspace=:data, color=NOTE_COLOR, align=(:left, :baseline))
end

# ── Beams ────────────────────────────────────────────────────────────

const BEAM_THICKNESS = 0.5   # staff-spaces (from bravura engravingDefaults.beamThickness)
const BEAM_SPACING   = 0.25  # gap between primary and secondary beam

"""
A single note's stem info, used for beam group computation.
"""
struct StemInfo
    x::Float64           # notehead x
    stem_x::Float64      # stem line x
    tip_y::Float64       # stem tip y
    pos::Int             # staff position
    direction::Symbol    # :up or :down
    dur_kind::DurationKind
end

"""
    draw_beam_group!(ax, stems, m; y_offset=0.0)

Draw beams connecting a group of stems. All stems in the group share the
same direction. Primary beam connects all; secondary beam (for 16ths)
connects consecutive 16th-note pairs.
"""
function draw_beam_group!(ax, stems::Vector{StemInfo}, m::MusicMetrics; y_offset=0.0)
    length(stems) < 2 && return

    dir = stems[1].direction
    beam_hw = BEAM_THICKNESS / 2  # half-thickness in data units

    # Compute a common beam line: connect first and last stem tips,
    # but extend all stems to meet the beam if needed
    first_tip = stems[1].tip_y
    last_tip = stems[end].tip_y

    # For a horizontal or near-horizontal beam, use the extremes
    # Simple approach: flat beam at the average tip y, or at the outermost
    if dir == :up
        beam_y = max(first_tip, last_tip)
        # Ensure no stem is shorter than MIN_STEM_LENGTH
        for s in stems
            beam_y = max(beam_y, ypos(s.pos, y_offset) + MIN_STEM_LENGTH)
        end
    else
        beam_y = min(first_tip, last_tip)
        for s in stems
            beam_y = min(beam_y, ypos(s.pos, y_offset) - MIN_STEM_LENGTH)
        end
    end

    # Extend all stems to the beam line
    for s in stems
        base_y = if dir == :up
            ypos(s.pos, y_offset) + stem_up_se()[2]
        else
            ypos(s.pos, y_offset) + stem_down_nw()[2]
        end
        lines!(ax, [s.stem_x, s.stem_x], [base_y, beam_y];
            color=NOTE_COLOR, linewidth=m.stem_lw)
    end

    # Primary beam (all eighth and sixteenth notes)
    x1 = stems[1].stem_x
    x2 = stems[end].stem_x
    if dir == :up
        # Beam below the tips
        poly!(ax, Point2f[(x1, beam_y), (x2, beam_y),
                           (x2, beam_y - BEAM_THICKNESS),
                           (x1, beam_y - BEAM_THICKNESS)];
              color=NOTE_COLOR)
    else
        # Beam above the tips
        poly!(ax, Point2f[(x1, beam_y), (x2, beam_y),
                           (x2, beam_y + BEAM_THICKNESS),
                           (x1, beam_y + BEAM_THICKNESS)];
              color=NOTE_COLOR)
    end

    # Secondary beam for sixteenth notes
    offset = dir == :up ? -(BEAM_THICKNESS + BEAM_SPACING) : (BEAM_THICKNESS + BEAM_SPACING)
    i = 1
    while i <= length(stems)
        if stems[i].dur_kind == SIXTEENTH
            # Find consecutive run of sixteenths
            j = i
            while j <= length(stems) && stems[j].dur_kind == SIXTEENTH
                j += 1
            end
            # Draw secondary beam from stems[i] to stems[j-1]
            if j - i >= 2
                sx1 = stems[i].stem_x
                sx2 = stems[j-1].stem_x
                by = beam_y + offset
                poly!(ax, Point2f[(sx1, by), (sx2, by),
                                   (sx2, by + (dir == :up ? -BEAM_THICKNESS : BEAM_THICKNESS)),
                                   (sx1, by + (dir == :up ? -BEAM_THICKNESS : BEAM_THICKNESS))];
                      color=NOTE_COLOR)
            elseif j - i == 1
                # Single sixteenth: short stub beam
                sx = stems[i].stem_x
                # Stub extends toward the nearest neighbor
                if i > 1
                    sx2 = (sx + stems[i-1].stem_x) / 2
                elseif i < length(stems)
                    sx2 = (sx + stems[i+1].stem_x) / 2
                else
                    sx2 = sx + 0.5 * (dir == :up ? 1 : -1)
                end
                by = beam_y + offset
                poly!(ax, Point2f[(sx, by), (sx2, by),
                                   (sx2, by + (dir == :up ? -BEAM_THICKNESS : BEAM_THICKNESS)),
                                   (sx, by + (dir == :up ? -BEAM_THICKNESS : BEAM_THICKNESS))];
                      color=NOTE_COLOR)
            end
            i = j
        else
            i += 1
        end
    end
end

"""
    beam_group_direction(notes) → :up or :down

Compute unified stem direction for a beam group based on average staff position.
"""
function beam_group_direction(notes::Vector{NoteEvent})
    avg = sum(n.pitch.position for n in notes) / length(notes)
    return avg < MIDDLE_LINE_POS ? :up : :down
end

"""
    draw_note_beamed!(ax, x, note, m; y_offset, forced_dir) → StemInfo

Draw a note without flag or stem (for beamed groups). The beam group draws
all stems after computing the common beam line.
`forced_dir` overrides the per-note stem direction for uniform beam groups.
"""
function draw_note_beamed!(ax, x, note::NoteEvent, m::MusicMetrics;
                           y_offset=0.0, forced_dir::Symbol=:auto)
    pos = note.pitch.position
    dur = note.duration
    y = ypos(pos, y_offset)

    # Accidental
    if note.pitch.accidental != NO_ACCIDENTAL
        draw_accidental!(ax, x, pos, note.pitch.accidental, m; y_offset)
    end

    # Notehead
    glyph = notehead_glyph(dur.kind)
    text!(ax, x, y; text=string(glyph), font=font_path(),
        fontsize=DATA_FONTSIZE, markerspace=:data, color=NOTE_COLOR, align=(:center, :center))

    # Compute stem x based on forced direction
    dir = forced_dir == :auto ? stem_direction(pos) : forced_dir
    inset = 0.06
    sp = stem_params(pos; y_offset)  # default tip for reference

    if dir == :up
        stem_x = x + nh_width() / 2 - inset
    else
        stem_x = x - nh_width() / 2 + inset
    end

    # Augmentation dots
    if dur.dots > 0
        draw_augmentation_dots!(ax, x, pos, dur.dots, m; y_offset)
    end

    return StemInfo(x, stem_x, sp.tip_y, pos, dir, dur.kind)
end

# ── Beam Grouping ───────────────────────────────────────────────────

"""Is this duration kind beamable (i.e., gets beams instead of flags)?"""
is_beamable(dk::DurationKind) = dk in (EIGHTH, SIXTEENTH)

function _event_beats(ev::Event)
    return beats(ev isa NoteEvent ? ev.duration :
                  ev isa ChordEvent ? ev.duration : ev.duration)
end

"""
    group_beams(events, measures, measure_indices) → Vector{UnitRange{Int}}

Identify groups of consecutive beamable notes for beaming.
Returns index ranges into the flattened event list. Groups of size 1 are
excluded (single 8ths keep their flags).

Rule: consecutive NoteEvents with 8th/16th durations within the same beat
(quarter-note boundary) of the same measure are beamed together. Rests,
non-beamable notes, and measure boundaries break the beam.
"""
function group_beams(events::Vector{Event}, measures::Vector{Measure},
                     measure_indices::UnitRange{Int})
    groups = UnitRange{Int}[]
    n = length(events)
    n == 0 && return groups

    # Compute beat position within each measure for every event
    beat_positions = Vector{Rational{Int}}(undef, n)
    measure_ids = Vector{Int}(undef, n)  # which measure each event belongs to

    ev_idx = 1
    for mi in measure_indices
        meas = measures[mi]
        pos = 0 // 1
        for ev in meas.events
            if ev_idx > n
                break
            end
            beat_positions[ev_idx] = pos
            measure_ids[ev_idx] = mi
            pos += _event_beats(ev)
            ev_idx += 1
        end
    end

    # Scan for consecutive beamable notes within beat boundaries
    i = 1
    while i <= n
        ev = events[i]
        if ev isa NoteEvent && is_beamable(ev.duration.kind)
            group_start = i
            current_beat = floor(Int, beat_positions[i])
            current_measure = measure_ids[i]
            j = i + 1
            while j <= n
                nev = events[j]
                if !(nev isa NoteEvent && is_beamable(nev.duration.kind))
                    break
                end
                if measure_ids[j] != current_measure
                    break  # don't beam across measures
                end
                if floor(Int, beat_positions[j]) != current_beat
                    break  # don't beam across beat boundaries
                end
                j += 1
            end
            group_end = j - 1
            if group_end > group_start
                push!(groups, group_start:group_end)
            end
            i = group_end + 1
        else
            i += 1
        end
    end

    return groups
end

# ── Augmentation Dot ─────────────────────────────────────────────────

function draw_augmentation_dots!(ax, x, pos, ndots::Int, m::MusicMetrics; y_offset=0.0)
    ndots == 0 && return

    # Dot placed to the right of the notehead
    dot_x_start = x + nh_width() / 2 + 0.35

    # If note is on a line, bump dot up to the space above
    dot_pos = pos
    if iseven(pos)  # on a line
        dot_pos = pos + 1
    end
    dot_y = ypos(dot_pos, y_offset)

    for i in 1:ndots
        dot_x = dot_x_start + (i - 1) * 0.5
        text!(ax, dot_x, dot_y; text=string(GLYPH_AUGMENTATION_DOT), font=font_path(),
            fontsize=DATA_FONTSIZE, markerspace=:data, color=NOTE_COLOR, align=(:left, :baseline))
    end
end

# ── Accidental on Note ───────────────────────────────────────────────

function draw_accidental!(ax, x, pos, acc::AccidentalKind, m::MusicMetrics; y_offset=0.0)
    acc == NO_ACCIDENTAL && return x

    glyph = accidental_glyph(acc)
    acc_name = Dict(
        SHARP => "accidentalSharp",
        FLAT => "accidentalFlat",
        NATURAL => "accidentalNatural",
        DOUBLE_SHARP => "accidentalDoubleSharp",
        DOUBLE_FLAT => "accidentalDoubleFlat",
    )[acc]
    w = glyph_width(acc_name)

    # Place accidental to the left of the notehead
    acc_x = x - nh_width() / 2 - w - 0.2
    y = ypos(pos, y_offset)
    text!(ax, acc_x, y; text=string(glyph), font=font_path(),
        fontsize=DATA_FONTSIZE, markerspace=:data, color=NOTE_COLOR, align=(:left, :baseline))
    return acc_x
end

# ── Rest ─────────────────────────────────────────────────────────────

"""Rest y-positions (half-space) on treble clef staff."""
function rest_staff_position(kind::DurationKind)
    if kind == WHOLE
        return 8  # hangs from 4th line
    elseif kind == HALF
        return 6  # sits on 3rd line
    else
        return 4  # centered on middle line (quarter, 8th, 16th)
    end
end

function draw_rest!(ax, x, dur::Duration, m::MusicMetrics; y_offset=0.0)
    glyph = rest_glyph(dur.kind)
    pos = rest_staff_position(dur.kind)
    y = ypos(pos, y_offset)

    text!(ax, x, y; text=string(glyph), font=font_path(),
        fontsize=DATA_FONTSIZE, markerspace=:data, color=NOTE_COLOR, align=(:left, :baseline))

    # Augmentation dots on rests
    if dur.dots > 0
        draw_augmentation_dots!(ax, x, pos, dur.dots, m; y_offset)
    end
end

# ── Note (complete: notehead + stem + flag + dots + accidental) ──────

function draw_note!(ax, x, note::NoteEvent, m::MusicMetrics; y_offset=0.0)
    pos = note.pitch.position
    dur = note.duration
    y = ypos(pos, y_offset)

    # Accidental
    if note.pitch.accidental != NO_ACCIDENTAL
        draw_accidental!(ax, x, pos, note.pitch.accidental, m; y_offset)
    end

    # Notehead (centered at x)
    glyph = notehead_glyph(dur.kind)
    text!(ax, x, y; text=string(glyph), font=font_path(),
        fontsize=DATA_FONTSIZE, markerspace=:data, color=NOTE_COLOR, align=(:center, :center))

    # Stem + flag
    if has_stem(dur.kind)
        result = draw_stem!(ax, x, pos, dur.kind, m; y_offset)
        if result !== nothing
            fg = flag_glyph(dur.kind, result.direction == :up)
            if fg !== nothing
                draw_flag!(ax, result.stem_x, result.tip_y, dur.kind,
                           result.direction == :up, m)
            end
        end
    end

    # Augmentation dots
    if dur.dots > 0
        draw_augmentation_dots!(ax, x, pos, dur.dots, m; y_offset)
    end
end

# ── Chord ────────────────────────────────────────────────────────────

function draw_chord!(ax, x, chord::ChordEvent, m::MusicMetrics; y_offset=0.0)
    # Draw each notehead; stem shared
    dur = chord.duration
    positions = [p.position for p in chord.pitches]

    for p in chord.pitches
        y = ypos(p.position, y_offset)
        glyph = notehead_glyph(dur.kind)
        text!(ax, x, y; text=string(glyph), font=font_path(),
            fontsize=DATA_FONTSIZE, markerspace=:data, color=NOTE_COLOR, align=(:center, :center))

        if p.accidental != NO_ACCIDENTAL
            draw_accidental!(ax, x, p.position, p.accidental, m; y_offset)
        end
    end

    # Single stem from the note closest to the staff center to the outermost
    if has_stem(dur.kind) && !isempty(positions)
        # Stem direction based on the note furthest from middle
        avg_pos = sum(positions) / length(positions)
        dir = avg_pos < MIDDLE_LINE_POS ? :up : :down

        if dir == :up
            stem_note = minimum(positions)  # base of stem at lowest note
        else
            stem_note = maximum(positions)  # base of stem at highest note
        end

        result = draw_stem!(ax, x, stem_note, dur.kind, m; y_offset)
        if result !== nothing
            fg = flag_glyph(dur.kind, result.direction == :up)
            if fg !== nothing
                draw_flag!(ax, result.stem_x, result.tip_y, dur.kind,
                           result.direction == :up, m)
            end
        end
    end

    # Dots on the topmost note
    if dur.dots > 0 && !isempty(positions)
        top_pos = maximum(positions)
        draw_augmentation_dots!(ax, x, top_pos, dur.dots, m; y_offset)
    end
end

# ── Tie ──────────────────────────────────────────────────────────────

function draw_tie!(ax, x1, x2, pos, stem_up::Bool, m::MusicMetrics; y_offset=0.0)
    # Tie curves opposite to stem direction
    curve_dir = stem_up ? -1.0 : 1.0

    y_base = ypos(pos, y_offset) + curve_dir * 0.6

    # Control points for bezier
    dx = x2 - x1
    cx1 = x1 + dx * 0.2
    cx2 = x1 + dx * 0.8
    cy = y_base + curve_dir * 0.5  # arc height

    # Approximate bezier with line segments
    npts = 20
    xs = Float64[]
    ys = Float64[]
    for i in 0:npts
        t = i / npts
        # Cubic bezier
        bx = (1-t)^3 * x1 + 3*(1-t)^2*t * cx1 + 3*(1-t)*t^2 * cx2 + t^3 * x2
        by = (1-t)^3 * y_base + 3*(1-t)^2*t * cy + 3*(1-t)*t^2 * cy + t^3 * y_base
        push!(xs, bx)
        push!(ys, by)
    end
    lines!(ax, xs, ys; color=NOTE_COLOR, linewidth=m.stem_lw * 1.5)
end

# ── Dynamics ─────────────────────────────────────────────────────────

function draw_dynamic!(ax, x, text::String, m::MusicMetrics; y_offset=0.0)
    isempty(text) && return
    y = ypos(-3, y_offset)

    # Use SMuFL dynamics glyphs for standard markings, italic text for others
    glyph_text = get(DYNAMICS_GLYPH_MAP, text, nothing)
    if glyph_text !== nothing
        text!(ax, x, y; text=glyph_text, font=font_path(),
            fontsize=DATA_FONTSIZE * 0.55, markerspace=:data,
            color=NOTE_COLOR, align=(:center, :top))
    else
        # Text dynamics (cresc., dim., etc.) — use default font, italic style
        text!(ax, x, y; text=text,
            fontsize=DATA_FONTSIZE * 0.35, markerspace=:data,
            color=NOTE_COLOR, align=(:center, :top), font=:italic)
    end
end

# ── Slurs ────────────────────────────────────────────────────────────

function draw_slur!(ax, x1, x2, pos1, pos2, stem_up::Bool, m::MusicMetrics; y_offset=0.0)
    # Slur curves opposite to stem direction (same as ties)
    curve_dir = stem_up ? -1.0 : 1.0

    y1 = ypos(pos1, y_offset) + curve_dir * 0.7
    y2 = ypos(pos2, y_offset) + curve_dir * 0.7

    # Control points for bezier — wider arc than ties
    dx = x2 - x1
    cx1 = x1 + dx * 0.15
    cx2 = x1 + dx * 0.85
    y_mid = (y1 + y2) / 2
    cy = y_mid + curve_dir * (0.6 + dx * 0.06)  # arc height scales with span

    # Approximate bezier with line segments
    npts = 30
    xs = Float64[]
    ys = Float64[]
    for i in 0:npts
        t = i / npts
        bx = (1-t)^3 * x1 + 3*(1-t)^2*t * cx1 + 3*(1-t)*t^2 * cx2 + t^3 * x2
        by = (1-t)^3 * y1 + 3*(1-t)^2*t * cy + 3*(1-t)*t^2 * cy + t^3 * y2
        push!(xs, bx)
        push!(ys, by)
    end
    lines!(ax, xs, ys; color=NOTE_COLOR, linewidth=m.stem_lw * 1.2)
end

# ── Title / Part Name ────────────────────────────────────────────────

function draw_title!(ax, title::String, x_center, y, m::MusicMetrics)
    isempty(title) && return
    text!(ax, x_center, y; text=title,
        fontsize=DATA_FONTSIZE * 0.6, markerspace=:data, color=NOTE_COLOR, align=(:center, :baseline))
end

function draw_part_name!(ax, name::String, x, y_center, m::MusicMetrics)
    isempty(name) && return
    text!(ax, x, y_center; text=name,
        fontsize=DATA_FONTSIZE * 0.35, markerspace=:data, color=NOTE_COLOR, align=(:right, :center))
end
