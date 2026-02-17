# ── System & Page Layout ──────────────────────────────────────────────

# ── System ───────────────────────────────────────────────────────────

struct SystemLayout
    measure_indices::UnitRange{Int}  # which measures from the part
    x_positions::Vector{Float64}     # x position of each event (flattened)
    event_list::Vector{Event}        # flattened events
    measure_barline_xs::Vector{Tuple{Float64, BarlineKind}}
    width::Float64                   # total system width
    has_time_sig::Bool
    is_first::Bool
end

# ── Page Layout Parameters ───────────────────────────────────────────

struct PageLayout
    # All in staff-spaces
    page_width::Float64      # e.g., 51 ss for letter at rastral 3
    page_height::Float64     # e.g., 66 ss
    left_margin::Float64
    right_margin::Float64
    top_margin::Float64
    system_spacing::Float64  # vertical distance between systems
end

# Default letter-size page at ~7mm staff height (rastral 3)
const DEFAULT_PAGE = PageLayout(51.0, 66.0, 3.0, 2.0, 8.0, 11.0)

"""Available width for music content in a system."""
music_width(pl::PageLayout) = pl.page_width - pl.left_margin - pl.right_margin

# ── System Breaking ──────────────────────────────────────────────────

"""
    break_into_systems(measures, score; page_layout) → Vector{SystemLayout}

Greedy line-breaking: pack measures left-to-right until the line overflows.
First system includes clef + key sig + time sig; subsequent systems get clef + key sig only.
"""
function break_into_systems(measures::Vector{Measure}, score::Score;
                            page_layout::PageLayout=DEFAULT_PAGE)
    available = music_width(page_layout)
    systems = SystemLayout[]

    i = 1
    is_first = true
    while i <= length(measures)
        # Preamble width for this system
        preamble_w = clef_width()
        preamble_w += key_sig_width(score.key_sig)
        if is_first
            preamble_w += time_sig_width(score.time_sig)
        end
        preamble_w += 1.0  # gap before first note (after key/time sig)

        remaining = available - preamble_w
        system_measures = Int[]
        measure_widths = Float64[]
        total_w = 0.0

        j = i
        while j <= length(measures)
            ml = layout_measure(measures[j])
            mw = ml.width + 1.0  # add inter-measure padding
            if total_w + mw > remaining && !isempty(system_measures)
                break  # overflow
            end
            push!(system_measures, j)
            push!(measure_widths, mw)
            total_w += mw
            j += 1
        end

        # Justify: compute stretch factor
        stretch = remaining / total_w
        stretch = clamp(stretch, 0.8, 1.5)  # don't stretch/compress too much

        # Build flattened event list with x positions
        x = preamble_w
        event_list = Event[]
        x_positions = Float64[]
        barline_info = Tuple{Float64, BarlineKind}[]

        barline_pad = 0.8  # padding after barline before first note

        for (idx, mi) in enumerate(system_measures)
            meas = measures[mi]
            ml = layout_measure(meas)

            # Add padding after barline for all measures except the first
            measure_offset = idx > 1 ? barline_pad : 0.0

            for el in ml.events
                push!(event_list, el.event)
                push!(x_positions, x + measure_offset + el.x * stretch)
            end
            x += measure_widths[idx] * stretch + measure_offset

            # Barline at end of measure
            if idx < length(system_measures)
                push!(barline_info, (x - 0.5 * stretch, meas.barline))
            elseif mi == length(measures)
                push!(barline_info, (x - 0.5 * stretch, BARLINE_FINAL))
            else
                push!(barline_info, (x - 0.5 * stretch, meas.barline))
            end
        end

        range = system_measures[1]:system_measures[end]
        push!(systems, SystemLayout(
            range, x_positions, event_list, barline_info,
            available, is_first, is_first
        ))

        i = system_measures[end] + 1
        is_first = false
    end

    return systems
end

# ── System y-offsets ─────────────────────────────────────────────────

"""Compute the y_offset for each system on a page."""
function system_y_offsets(n_systems::Int; page_layout::PageLayout=DEFAULT_PAGE)
    offsets = Float64[]
    y = page_layout.page_height - page_layout.top_margin
    for i in 1:n_systems
        push!(offsets, y - 4.0)  # center of staff (4.0 = half of 8 half-spaces)
        y -= page_layout.system_spacing
    end
    return offsets
end

"""How many systems fit on one page."""
function max_systems_per_page(; page_layout::PageLayout=DEFAULT_PAGE)
    usable = page_layout.page_height - page_layout.top_margin - 4.0
    return max(1, floor(Int, usable / page_layout.system_spacing) + 1)
end
