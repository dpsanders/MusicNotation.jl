# ── High-Level Rendering ──────────────────────────────────────────────

"""
    render_system!(ax, system, score, m; y_offset=0.0) → Vector{NoteHit}

Render a single system (one line of music) onto the axis.
Returns a vector of NoteHit for interactive hit-testing.
"""
function render_system!(ax, sys::SystemLayout, score::Score, m::MusicMetrics;
                        y_offset=0.0)
    x_left = 0.0
    x_right = sys.width

    # Staff lines
    draw_staff_lines!(ax, x_left, x_right, m; y_offset)

    # Clef
    x = 0.5
    x = draw_clef!(ax, x, m; y_offset)
    x += 0.5  # gap after clef

    # Key signature
    x = draw_key_signature!(ax, x, score.key_sig, m; y_offset)

    # Time signature (first system only)
    if sys.has_time_sig
        x = draw_time_signature!(ax, x, score.time_sig, m; y_offset)
    end

    # Collect note positions for ledger lines
    note_xs = Float64[]
    note_positions = Int[]

    # Compute beam groups
    part = score.parts[1]

    # NoteHit tracking: map flat event index → (measure_idx, event_idx_in_measure)
    note_hits = NoteHit[]
    flat_to_measure = Vector{Tuple{Int,Int}}(undef, length(sys.event_list))
    let ev_i = 1
        for mi in sys.measure_indices
            meas = part.measures[mi]
            for (ei, _ev) in enumerate(meas.events)
                if ev_i <= length(flat_to_measure)
                    flat_to_measure[ev_i] = (mi, ei)
                end
                ev_i += 1
            end
        end
    end
    beam_groups = group_beams(sys.event_list, part.measures, sys.measure_indices)
    # Build a set of indices that are part of beam groups
    beamed_indices = Set{Int}()
    for rng in beam_groups
        for k in rng
            push!(beamed_indices, k)
        end
    end

    # Precompute beam group directions and index→group mapping
    beam_group_dirs = Dict{UnitRange{Int}, Symbol}()
    index_to_group = Dict{Int, UnitRange{Int}}()
    for rng in beam_groups
        group_notes = [sys.event_list[k]::NoteEvent for k in rng]
        beam_group_dirs[rng] = beam_group_direction(group_notes)
        for k in rng
            index_to_group[k] = rng
        end
    end

    # Draw events — beamed notes are drawn without flags, then beams added
    beam_stem_info = Dict{UnitRange{Int}, Vector{StemInfo}}()
    for rng in beam_groups
        beam_stem_info[rng] = StemInfo[]
    end

    for (i, event) in enumerate(sys.event_list)
        ex = sys.x_positions[i]
        mi, ei = flat_to_measure[i]
        if event isa NoteEvent
            if i in beamed_indices
                rng = index_to_group[i]
                dir = beam_group_dirs[rng]
                si = draw_note_beamed!(ax, ex, event, m; y_offset, forced_dir=dir)
                push!(note_xs, ex)
                push!(note_positions, event.pitch.position)
                push!(beam_stem_info[rng], si)
            else
                draw_note!(ax, ex, event, m; y_offset)
                push!(note_xs, ex)
                push!(note_positions, event.pitch.position)
            end
            push!(note_hits, NoteHit(ex, ypos(event.pitch.position, y_offset), mi, ei, event))
        elseif event isa RestEvent
            draw_rest!(ax, ex, event.duration, m; y_offset)
        elseif event isa ChordEvent
            draw_chord!(ax, ex, event, m; y_offset)
            for p in event.pitches
                push!(note_xs, ex)
                push!(note_positions, p.position)
            end
            push!(note_hits, NoteHit(ex, ypos(event.pitches[1].position, y_offset), mi, ei, event))
        end
    end

    # Draw beam groups
    for rng in beam_groups
        stems = beam_stem_info[rng]
        if length(stems) >= 2
            draw_beam_group!(ax, stems, m; y_offset)
        end
    end

    # Ledger lines (after all notes, so we can merge adjacent)
    draw_ledger_lines!(ax, note_xs, note_positions, m; y_offset)

    # Barlines
    for (bx, kind) in sys.measure_barline_xs
        draw_barline!(ax, bx, kind, m; y_offset)
    end

    # Ties
    for (i, event) in enumerate(sys.event_list)
        if event isa NoteEvent && event.tie_start && i < length(sys.event_list)
            # Find next note at same pitch
            for j in (i+1):length(sys.event_list)
                next = sys.event_list[j]
                if next isa NoteEvent && next.pitch.position == event.pitch.position
                    is_up = stem_direction(event.pitch.position) == :up
                    draw_tie!(ax, sys.x_positions[i], sys.x_positions[j],
                              event.pitch.position, is_up, m; y_offset)
                    break
                end
            end
        end
    end

    # Slurs
    for (i, event) in enumerate(sys.event_list)
        if event isa NoteEvent && event.slur_start && i < length(sys.event_list)
            # Find the matching slur_end
            for j in (i+1):length(sys.event_list)
                next = sys.event_list[j]
                if next isa NoteEvent && next.slur_end
                    is_up = stem_direction(event.pitch.position) == :up
                    draw_slur!(ax, sys.x_positions[i], sys.x_positions[j],
                               event.pitch.position, next.pitch.position,
                               is_up, m; y_offset)
                    break
                end
            end
        end
    end

    # Dynamics
    ev_idx = 1
    for mi in sys.measure_indices
        meas = part.measures[mi]
        for (dyn_idx, dyn_text) in meas.dynamics
            # Find the absolute event index for this dynamic
            local_start = ev_idx
            if dyn_idx >= 1 && (local_start + dyn_idx - 1) <= length(sys.event_list)
                abs_idx = local_start + dyn_idx - 1
                draw_dynamic!(ax, sys.x_positions[abs_idx], dyn_text, m; y_offset)
            end
        end
        ev_idx += length(meas.events)
    end

    return note_hits
end

# ── Single-System Rendering (simple case) ────────────────────────────

"""
    render_single_system(score; fig_width=1600, fig_height=450) → Figure

Render a score that fits in one system (one line). Good for short pieces.
"""
function render_single_system(score::Score; fig_width=1600, fig_height=450)
    part = score.parts[1]
    measures = part.measures

    # Use a very wide page so everything fits on one system
    wide_page = PageLayout(500.0, 66.0, 3.0, 2.0, 8.0, 11.0)
    systems = break_into_systems(measures, score; page_layout=wide_page)
    sys = systems[1]

    # Compute actual content width from the rightmost element
    content_right = 0.0
    if !isempty(sys.x_positions)
        content_right = maximum(sys.x_positions) + 2.0  # padding after last note
    end
    if !isempty(sys.measure_barline_xs)
        last_bx, last_kind = sys.measure_barline_xs[end]
        bar_right = last_bx + (last_kind == BARLINE_FINAL ? barline_separation() + 0.5 : 0.5)
        content_right = max(content_right, bar_right)
    end

    # Override system width to actual content
    sys = SystemLayout(sys.measure_indices, sys.x_positions, sys.event_list,
                       sys.measure_barline_xs, content_right, sys.has_time_sig, sys.is_first)

    fig = Figure(size=(fig_width, fig_height), backgroundcolor=:white)
    ax = Axis(fig[1, 1]; aspect=DataAspect(), backgroundcolor=:white)
    hidedecorations!(ax)
    hidespines!(ax)

    xlims!(ax, -0.3, content_right + 0.5)
    ylims!(ax, ypos(-6), ypos(16))

    m = compute_metrics(fig, ax)
    hits = render_system!(ax, sys, score, m)

    return fig, hits
end

# ── Multi-System Page Rendering ──────────────────────────────────────

"""
    render_score(score; page_layout=DEFAULT_PAGE, px_per_unit=3) → Figure

Render a full score with automatic system breaks and page layout.
Returns a CairoMakie Figure.
"""
function render_score(score::Score;
                      page_layout::PageLayout=DEFAULT_PAGE,
                      px_per_unit=3)
    part = score.parts[1]
    measures = part.measures

    systems = break_into_systems(measures, score; page_layout)

    # Figure size from page layout (scale to reasonable pixel size)
    scale = 18.0  # pixels per staff-space at px_per_unit=1
    fig_w = round(Int, page_layout.page_width * scale)
    fig_h = round(Int, page_layout.page_height * scale)

    fig = Figure(size=(fig_w, fig_h), backgroundcolor=:white)
    ax = Axis(fig[1, 1]; aspect=DataAspect(), backgroundcolor=:white)
    hidedecorations!(ax)
    hidespines!(ax)

    xlims!(ax, 0.0, page_layout.page_width)
    ylims!(ax, 0.0, page_layout.page_height)

    m = compute_metrics(fig, ax)

    # Compute y positions for each system
    y_offsets = system_y_offsets(length(systems); page_layout)

    all_hits = NoteHit[]
    for (i, sys) in enumerate(systems)
        y_off = y_offsets[i]
        hits = render_system!(ax, sys, score, m; y_offset=y_off)
        append!(all_hits, hits)
    end

    # Title
    if !isempty(score.title)
        title_y = page_layout.page_height - page_layout.top_margin / 2
        draw_title!(ax, score.title, page_layout.page_width / 2, title_y, m)
    end

    # Part name on first system
    if !isempty(part.name)
        y_center = y_offsets[1] + 2.0  # middle of staff
        draw_part_name!(ax, part.name, page_layout.left_margin - 0.5, y_center, m)
    end

    return fig, all_hits
end
