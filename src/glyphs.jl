# ── SMuFL Codepoints ──────────────────────────────────────────────────

# Clefs
const GLYPH_GCLEF          = '\uE050'
const GLYPH_FCLEF          = '\uE062'

# Noteheads
const GLYPH_NOTEHEAD_WHOLE = '\uE0A2'
const GLYPH_NOTEHEAD_HALF  = '\uE0A3'
const GLYPH_NOTEHEAD_BLACK = '\uE0A4'

# Rests
const GLYPH_REST_WHOLE     = '\uE4E3'
const GLYPH_REST_HALF      = '\uE4E4'
const GLYPH_REST_QUARTER   = '\uE4E5'
const GLYPH_REST_8TH       = '\uE4E6'
const GLYPH_REST_16TH      = '\uE4E7'

# Flags
const GLYPH_FLAG_8TH_UP    = '\uE240'
const GLYPH_FLAG_8TH_DOWN  = '\uE241'
const GLYPH_FLAG_16TH_UP   = '\uE242'
const GLYPH_FLAG_16TH_DOWN = '\uE243'

# Accidentals
const GLYPH_ACCIDENTAL_SHARP   = '\uE262'
const GLYPH_ACCIDENTAL_FLAT    = '\uE260'
const GLYPH_ACCIDENTAL_NATURAL = '\uE261'
const GLYPH_ACCIDENTAL_DOUBLE_SHARP = '\uE263'
const GLYPH_ACCIDENTAL_DOUBLE_FLAT  = '\uE264'

# Time signature digits 0-9
const GLYPH_TIMESIG_DIGITS = [
    '\uE080',  # 0
    '\uE081',  # 1
    '\uE082',  # 2
    '\uE083',  # 3
    '\uE084',  # 4
    '\uE085',  # 5
    '\uE086',  # 6
    '\uE087',  # 7
    '\uE088',  # 8
    '\uE089',  # 9
]

# Augmentation dot
const GLYPH_AUGMENTATION_DOT = '\uE1E7'

# Dynamics (SMuFL range U+E520–)
const GLYPH_DYNAMIC_PIANO      = '\uE520'
const GLYPH_DYNAMIC_MEZZO      = '\uE521'
const GLYPH_DYNAMIC_FORTE      = '\uE522'
const GLYPH_DYNAMIC_RINFORZANDO = '\uE523'
const GLYPH_DYNAMIC_SFORZANDO  = '\uE524'
const GLYPH_DYNAMIC_Z          = '\uE525'
const GLYPH_DYNAMIC_NIENTE     = '\uE526'
const GLYPH_DYNAMIC_PP         = '\uE52B'
const GLYPH_DYNAMIC_MP         = '\uE52C'
const GLYPH_DYNAMIC_MF         = '\uE52D'
const GLYPH_DYNAMIC_PF         = '\uE52E'
const GLYPH_DYNAMIC_FF         = '\uE52F'
const GLYPH_DYNAMIC_CRESCENDO  = '\uE53E'
const GLYPH_DYNAMIC_DECRESCENDO = '\uE53F'

# Map common dynamic text to SMuFL glyphs
const DYNAMICS_GLYPH_MAP = Dict{String, String}(
    "p"     => string(GLYPH_DYNAMIC_PIANO),
    "pp"    => string(GLYPH_DYNAMIC_PP),
    "mp"    => string(GLYPH_DYNAMIC_MP),
    "mf"    => string(GLYPH_DYNAMIC_MF),
    "f"     => string(GLYPH_DYNAMIC_FORTE),
    "ff"    => string(GLYPH_DYNAMIC_FF),
    "pf"    => string(GLYPH_DYNAMIC_PF),
    "sf"    => string(GLYPH_DYNAMIC_SFORZANDO, GLYPH_DYNAMIC_FORTE),
    "sfz"   => string(GLYPH_DYNAMIC_SFORZANDO, GLYPH_DYNAMIC_FORTE, GLYPH_DYNAMIC_Z),
    "fp"    => string(GLYPH_DYNAMIC_FORTE, GLYPH_DYNAMIC_PIANO),
)

# ── Metadata Loading ─────────────────────────────────────────────────

struct GlyphMetrics
    advance_width::Float64
    bbox_sw::Tuple{Float64, Float64}
    bbox_ne::Tuple{Float64, Float64}
end

struct BravuraMetadata
    engraving::Dict{String, Any}
    glyphs::Dict{String, GlyphMetrics}
    anchors::Dict{String, Dict{String, Tuple{Float64, Float64}}}
end

function load_bravura_metadata(path::String)
    data = JSON3.read(read(path, String))

    # Engraving defaults
    eng = Dict{String, Any}()
    for (k, v) in pairs(data.engravingDefaults)
        eng[String(k)] = v
    end

    # Glyph metrics
    glyphs = Dict{String, GlyphMetrics}()
    widths = data.glyphAdvanceWidths
    bboxes = data.glyphBBoxes

    for (name, w) in pairs(widths)
        sname = String(name)
        if haskey(bboxes, name)
            bb = bboxes[name]
            sw = (Float64(bb.bBoxSW[1]), Float64(bb.bBoxSW[2]))
            ne = (Float64(bb.bBoxNE[1]), Float64(bb.bBoxNE[2]))
        else
            sw = (0.0, 0.0)
            ne = (Float64(w), 1.0)
        end
        glyphs[sname] = GlyphMetrics(Float64(w), sw, ne)
    end

    # Anchors
    anch = Dict{String, Dict{String, Tuple{Float64, Float64}}}()
    for (name, pts) in pairs(data.glyphsWithAnchors)
        sname = String(name)
        d = Dict{String, Tuple{Float64, Float64}}()
        for (aname, coords) in pairs(pts)
            d[String(aname)] = (Float64(coords[1]), Float64(coords[2]))
        end
        anch[sname] = d
    end

    return BravuraMetadata(eng, glyphs, anch)
end

# ── Module-level metadata (loaded at init) ───────────────────────────

const BRAVURA_PATH = Ref("")
const METADATA = Ref{BravuraMetadata}()

function init_font!(base_dir::String)
    BRAVURA_PATH[] = joinpath(base_dir, "Bravura.otf")
    meta_path = joinpath(base_dir, "bravura_metadata.json")
    METADATA[] = load_bravura_metadata(meta_path)
end

# ── Convenience accessors ────────────────────────────────────────────

metadata() = METADATA[]
font_path() = BRAVURA_PATH[]

function engraving(key::String)
    return metadata().engraving[key]
end

function glyph_width(name::String)
    return metadata().glyphs[name].advance_width
end

function glyph_bbox(name::String)
    g = metadata().glyphs[name]
    return g.bbox_sw, g.bbox_ne
end

function glyph_anchor(glyph_name::String, anchor_name::String)
    return metadata().anchors[glyph_name][anchor_name]
end

# ── Derived constants (set after init) ───────────────────────────────

# These are populated from metadata after init_font! is called.
# We use functions to ensure they read live values.

nh_width()  = glyph_width("noteheadBlack")
nh_height() = 1.0  # by design in SMuFL

stem_up_se()   = glyph_anchor("noteheadBlack", "stemUpSE")
stem_down_nw() = glyph_anchor("noteheadBlack", "stemDownNW")

staff_line_thickness()   = engraving("staffLineThickness")
stem_thickness()         = engraving("stemThickness")
leger_line_extension()   = engraving("legerLineExtension")
leger_line_thickness()   = engraving("legerLineThickness")
thin_barline_thickness() = engraving("thinBarlineThickness")
thick_barline_thickness()= engraving("thickBarlineThickness")
barline_separation()     = engraving("barlineSeparation")

# Map DurationKind to notehead glyph
function notehead_glyph(kind::DurationKind)
    if kind == WHOLE
        return GLYPH_NOTEHEAD_WHOLE
    elseif kind == HALF
        return GLYPH_NOTEHEAD_HALF
    else
        return GLYPH_NOTEHEAD_BLACK
    end
end

# Map DurationKind to rest glyph
function rest_glyph(kind::DurationKind)
    return Dict(
        WHOLE     => GLYPH_REST_WHOLE,
        HALF      => GLYPH_REST_HALF,
        QUARTER   => GLYPH_REST_QUARTER,
        EIGHTH    => GLYPH_REST_8TH,
        SIXTEENTH => GLYPH_REST_16TH,
    )[kind]
end

# Does this duration have a stem?
has_stem(kind::DurationKind) = kind != WHOLE

# Flag glyph for a duration (nothing if no flag)
function flag_glyph(kind::DurationKind, stem_up::Bool)
    if kind == EIGHTH
        return stem_up ? GLYPH_FLAG_8TH_UP : GLYPH_FLAG_8TH_DOWN
    elseif kind == SIXTEENTH
        return stem_up ? GLYPH_FLAG_16TH_UP : GLYPH_FLAG_16TH_DOWN
    else
        return nothing
    end
end

# Accidental glyph
function accidental_glyph(acc::AccidentalKind)
    return Dict(
        SHARP        => GLYPH_ACCIDENTAL_SHARP,
        FLAT         => GLYPH_ACCIDENTAL_FLAT,
        NATURAL      => GLYPH_ACCIDENTAL_NATURAL,
        DOUBLE_SHARP => GLYPH_ACCIDENTAL_DOUBLE_SHARP,
        DOUBLE_FLAT  => GLYPH_ACCIDENTAL_DOUBLE_FLAT,
    )[acc]
end
