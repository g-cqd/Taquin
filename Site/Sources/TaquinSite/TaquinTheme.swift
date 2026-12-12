internal import Esperluette

/// Swiss Ledger / Shelf styling for the pure-WASM `al` Taquin edition,
/// extending `EsperluetteTheme.ThemeStyleSheet.base` (matching `gcqd.fr`,
/// `aemi.studio`, and `Ampersand`).
@CSSTokens(
    "tq-brand",
    "tq-brand-tag",
    "tq-nav",
    "tq-nav-link",
    "tq-hero",
    "tq-eyebrow",
    "tq-lede",
    "tq-workspace",
    "tq-board-card",
    "tq-board-head",
    "tq-status",
    "tq-status-won",
    "tq-board",
    "tq-board-w3",
    "tq-board-w4",
    "tq-tile",
    "tq-tile-movable",
    "tq-tile-empty",
    "tq-tile-home",
    "tq-controls",
    "tq-seg",
    "tq-seg-btn",
    "tq-seg-active",
    "tq-metrics",
    "tq-metric",
    "tq-metric-label",
    "tq-metric-value",
    "tq-telemetry",
    "tq-timelines",
    "tq-timeline-card",
    "tq-timeline-head",
    "tq-timeline-title",
    "tq-timeline-count",
    "tq-timeline-list",
    "tq-step",
    "tq-step-clickable",
    "tq-step-active",
    "tq-step-done",
    "tq-step-goal",
    "tq-step-idx",
    "tq-step-dir",
    "tq-step-badges",
    "tq-badge",
    "tq-badge-zero",
    "tq-empty-note",
    "tq-spec-list",
    "tq-spec-row",
    "tq-footer"
)
enum TaquinTheme {
    enum Vars {
        static let tileHomeBg = CSSVariable<CSSColor>("--tq-home-bg")
        static let tileHomeFg = CSSVariable<CSSColor>("--tq-home-fg")
        static let trayBg = CSSVariable<CSSColor>("--tq-tray-bg")
        static let badgeZeroBg = CSSVariable<CSSColor>("--tq-zero-bg")
        static let badgeZeroFg = CSSVariable<CSSColor>("--tq-zero-fg")
    }

    static var styleSheet: StyleSheet {
        StyleSheet {
            Layer(.tokens) {
                Rule(.root) {
                    set(Vars.tileHomeBg, #cssColor("#166534"))
                    set(Vars.tileHomeFg, #cssColor("#f7fdf9"))
                    set(Vars.trayBg, #cssColor("#ecebe6"))
                    set(Vars.badgeZeroBg, #cssColor("#dcfce7"))
                    set(Vars.badgeZeroFg, #cssColor("#166534"))
                }
                Media(.raw("(prefers-color-scheme:dark)")) {
                    Rule(.root) {
                        set(Vars.tileHomeBg, #cssColor("#228b54"))
                        set(Vars.tileHomeFg, #cssColor("#f5fff9"))
                        set(Vars.trayBg, #cssColor("#171716"))
                        set(Vars.badgeZeroBg, #cssColor("#143524"))
                        set(Vars.badgeZeroFg, #cssColor("#6ee7a8"))
                    }
                }
            }
            Layer(.components) {
                Rule(tqBrand) {
                    display(.inlineFlex)
                    alignItems(.baseline)
                    gap(ThemeVars.space2)
                    fontFamily(ThemeVars.fontDisplay)
                    fontWeight(.semibold)
                    letterSpacing((-0.02).em)
                    textDecoration(.none)
                    color(ThemeVars.fg)
                }
                Rule(tqBrandTag) {
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.72.rem)
                    color(ThemeVars.muted)
                    fontWeight(.regular)
                }
                Rule(tqNav) {
                    display(.flex)
                    alignItems(.center)
                    gap(ThemeVars.space4)
                    margin(.inlineStart, .auto)
                }
                // Text-only masthead/footer link so Esperluette's signature squircle hover pill applies cleanly
                Rule(tqNavLink) {
                    fontSize(0.84.rem)
                    fontWeight(.medium)
                    color(ThemeVars.muted)
                    textDecoration(.none)
                    cursor(.pointer)
                    Hover { color(ThemeVars.fg) }
                }
                Rule(tqHero) {
                    padding(.blockStart, ThemeVars.space5)
                    padding(.blockEnd, ThemeVars.space5)
                    border(.blockEnd, 1.px, .solid, ThemeVars.rule)
                }
                Rule(tqEyebrow) {
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.75.rem)
                    letterSpacing(0.06.em)
                    textTransform(.uppercase)
                    color(ThemeVars.muted)
                    margin(.blockEnd, ThemeVars.space2)
                }
                Rule(tqLede) {
                    margin(.blockStart, ThemeVars.space3)
                    maxWidth(38.rem)
                    color(ThemeVars.muted)
                    fontSize(0.95.rem)
                }
                Rule(tqWorkspace) {
                    display(.grid)
                    gap(ThemeVars.space4)
                }
                Rule(tqBoardCard) {
                    display(.grid)
                    gap(ThemeVars.space4)
                    padding(ThemeVars.space5)
                    background(ThemeVars.surface)
                    border(1.px, .solid, ThemeVars.rule)
                    borderRadius(16.px)
                }
                Rule(tqBoardHead) {
                    display(.flex)
                    alignItems(.center)
                    justifyContent(.spaceBetween)
                    gap(ThemeVars.space3)
                    flexWrap(.wrap)
                }
                Rule(tqStatus) {
                    display(.inlineFlex)
                    alignItems(.center)
                    gap(0.4.rem)
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.75.rem)
                    color(ThemeVars.muted)
                    padding(.block, 0.25.rem)
                    padding(.inline, 0.65.rem)
                    border(1.px, .solid, ThemeVars.rule)
                    borderRadius(999.px)
                    background(ThemeVars.surface2)
                }
                Rule(tqStatusWon) {
                    color(Vars.tileHomeFg)
                    background(Vars.tileHomeBg)
                    borderColor(Vars.tileHomeBg)
                }
                Rule(tqSeg) {
                    display(.inlineFlex)
                    padding(3.px)
                    background(ThemeVars.surface2)
                    border(1.px, .solid, ThemeVars.rule)
                    borderRadius(999.px)
                }
                Rule(tqSegBtn) {
                    custom("appearance", "none")
                    border(0.px, .none, .transparent)
                    background(.transparent)
                    color(ThemeVars.muted)
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.78.rem)
                    fontWeight(.medium)
                    padding(.block, 0.3.rem)
                    padding(.inline, 0.8.rem)
                    borderRadius(999.px)
                    cursor(.pointer)
                    transition("background-color", 140.ms, .ease)
                    Hover { color(ThemeVars.fg) }
                }
                Rule(tqSegActive) {
                    background(ThemeVars.fg)
                    color(ThemeVars.bg)
                    Hover { color(ThemeVars.bg) }
                }
                Rule(tqBoard) {
                    display(.grid)
                    gap(10.px)
                    padding(12.px)
                    width(100.pct)
                    maxWidth(360.px)
                    custom("aspect-ratio", "1 / 1")
                    margin(.inline, .auto)
                    background(Vars.trayBg)
                    border(1.px, .solid, ThemeVars.rule)
                    borderRadius(16.px)
                    custom("box-shadow", "inset 0 2px 6px rgba(0,0,0,0.06)")
                    custom("touch-action", "none")
                    custom("overscroll-behavior", "contain")
                    custom("user-select", "none")
                    custom("-webkit-user-select", "none")
                }
                Rule(tqBoardW3) {
                    custom("grid-template-columns", "repeat(3, minmax(0, 1fr))")
                }
                Rule(tqBoardW4) {
                    custom("grid-template-columns", "repeat(4, minmax(0, 1fr))")
                }
                // High-contrast solid filled tiles with large bold numerals (unmistakable vs recessed empty slot)
                Rule(tqTile) {
                    custom("appearance", "none")
                    display(.flex)
                    alignItems(.center)
                    justifyContent(.center)
                    background(ThemeVars.fg)
                    color(ThemeVars.bg)
                    border(1.px, .solid, ThemeVars.fg)
                    borderRadius(12.px)
                    fontFamily(ThemeVars.fontDisplay)
                    fontSize(2.5.rem)
                    fontWeight(.bold)
                    custom("line-height", "1")
                    fontVariantNumeric(.tabularNums)
                    custom("box-shadow", "0 2px 5px rgba(0,0,0,0.16), inset 0 1px 0 rgba(255,255,255,0.12)")
                    cursor(.default)
                    transition("transform", 120.ms, .ease)
                }
                Rule(.class(tqBoardW4) >> .class(tqTile)) {
                    fontSize(1.95.rem)
                    borderRadius(10.px)
                }
                Rule(tqTileMovable) {
                    cursor(.pointer)
                    Hover {
                        custom("transform", "translateY(-1.5px)")
                        opacity(0.92)
                    }
                }
                Rule(.compound([.class(tqTileMovable), .pseudoClass("active")])) {
                    custom("transform", "scale(0.97)")
                }
                // Tiles already in their goal position get a distinct green accent while staying solid & bold
                Rule(tqTileHome) {
                    background(Vars.tileHomeBg)
                    color(Vars.tileHomeFg)
                    borderColor(Vars.tileHomeBg)
                }
                // Empty slot: deeply recessed hollow well with zero fill and faint dashed outline
                Rule(tqTileEmpty) {
                    background(.transparent)
                    color(.transparent)
                    border(1.5.px, .dashed, ThemeVars.faint)
                    custom("box-shadow", "inset 0 2px 4px rgba(0,0,0,0.06)")
                    pointerEvents(.none)
                    opacity(0.55)
                }
                Rule(tqControls) {
                    display(.flex)
                    flexWrap(.wrap)
                    gap(ThemeVars.space2)
                    justifyContent(.center)
                }
                Rule(tqMetrics) {
                    display(.grid)
                    custom("grid-template-columns", "repeat(4, minmax(0, 1fr))")
                    gap(ThemeVars.space2)
                }
                Rule(tqMetric) {
                    display(.grid)
                    gap(0.2.rem)
                    padding(ThemeVars.space3)
                    background(ThemeVars.surface)
                    border(1.px, .solid, ThemeVars.rule)
                    borderRadius(10.px)
                }
                Rule(tqMetricLabel) {
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.7.rem)
                    textTransform(.uppercase)
                    letterSpacing(0.05.em)
                    color(ThemeVars.muted)
                }
                Rule(tqMetricValue) {
                    fontFamily(ThemeVars.fontMono)
                    fontSize(1.3.rem)
                    fontWeight(.semibold)
                    fontVariantNumeric(.tabularNums)
                }
                Rule(tqTelemetry) {
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.78.rem)
                    color(ThemeVars.muted)
                    fontVariantNumeric(.tabularNums)
                    textAlign(.center)
                }
                // Side-by-side step timelines (Your Moves | Optimal Path) with headers on top & per-step M/D/I pills
                Rule(tqTimelines) {
                    display(.grid)
                    custom("grid-template-columns", "repeat(2, minmax(0, 1fr))")
                    gap(ThemeVars.space4)
                    alignItems(.start)
                }
                Rule(tqTimelineCard) {
                    display(.grid)
                    gap(ThemeVars.space3)
                    padding(ThemeVars.space4)
                    background(ThemeVars.surface)
                    border(1.px, .solid, ThemeVars.rule)
                    borderRadius(14.px)
                }
                Rule(tqTimelineHead) {
                    display(.flex)
                    alignItems(.center)
                    justifyContent(.spaceBetween)
                    gap(ThemeVars.space2)
                    padding(.blockEnd, ThemeVars.space2)
                    border(.blockEnd, 1.px, .solid, ThemeVars.rule)
                }
                Rule(tqTimelineTitle) {
                    fontFamily(ThemeVars.fontDisplay)
                    fontSize(0.92.rem)
                    fontWeight(.semibold)
                    color(ThemeVars.fg)
                }
                Rule(tqTimelineCount) {
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.72.rem)
                    color(ThemeVars.muted)
                    fontVariantNumeric(.tabularNums)
                }
                Rule(tqTimelineList) {
                    display(.grid)
                    gap(6.px)
                    maxHeight(360.px)
                    overflow(.y, .auto)
                    padding(.inlineEnd, 2.px)
                }
                Rule(tqStep) {
                    custom("appearance", "none")
                    width(100.pct)
                    display(.grid)
                    custom("grid-template-columns", "2.1rem 1fr auto")
                    alignItems(.center)
                    gap(ThemeVars.space2)
                    padding(.block, 0.45.rem)
                    padding(.inline, 0.6.rem)
                    border(1.px, .solid, ThemeVars.rule)
                    borderRadius(9.px)
                    background(ThemeVars.bg)
                    color(ThemeVars.fg)
                    textAlign(.left)
                    fontFamily(ThemeVars.fontSans)
                    transition("background-color", 120.ms, .ease)
                }
                Rule(tqStepClickable) {
                    cursor(.pointer)
                    Hover {
                        background(ThemeVars.surface2)
                        borderColor(ThemeVars.faint)
                    }
                }
                Rule(tqStepActive) {
                    background(ThemeVars.fg)
                    color(ThemeVars.bg)
                    borderColor(ThemeVars.fg)
                    Hover {
                        background(ThemeVars.fg)
                        color(ThemeVars.bg)
                    }
                }
                Rule(tqStepDone) {
                    opacity(0.55)
                    background(ThemeVars.surface2)
                }
                Rule(tqStepGoal) {
                    borderColor(Vars.tileHomeBg)
                }
                Rule(tqStepIdx) {
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.74.rem)
                    opacity(0.65)
                    fontVariantNumeric(.tabularNums)
                }
                Rule(tqStepDir) {
                    fontSize(0.84.rem)
                    fontWeight(.semibold)
                }
                Rule(tqStepBadges) {
                    display(.inlineFlex)
                    alignItems(.center)
                    gap(4.px)
                }
                Rule(tqBadge) {
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.68.rem)
                    fontVariantNumeric(.tabularNums)
                    padding(.block, 0.12.rem)
                    padding(.inline, 0.4.rem)
                    borderRadius(5.px)
                    background(ThemeVars.surface2)
                    color(ThemeVars.muted)
                }
                Rule(.class(tqStepActive) >> .class(tqBadge)) {
                    background(ThemeVars.bg)
                    color(ThemeVars.fg)
                }
                Rule(tqBadgeZero) {
                    background(Vars.badgeZeroBg)
                    color(Vars.badgeZeroFg)
                    fontWeight(.semibold)
                }
                Rule(tqEmptyNote) {
                    color(ThemeVars.muted)
                    fontSize(0.84.rem)
                    padding(.block, ThemeVars.space2)
                }
                Rule(tqSpecList) {
                    display(.grid)
                    gap(ThemeVars.space2)
                }
                Rule(tqSpecRow) {
                    display(.flex)
                    justifyContent(.spaceBetween)
                    gap(ThemeVars.space4)
                    padding(.blockEnd, ThemeVars.space2)
                    border(.blockEnd, 1.px, .solid, ThemeVars.rule)
                    fontSize(0.85.rem)
                }
                Rule(tqFooter) {
                    margin(.blockStart, ThemeVars.space6)
                    padding(.blockStart, ThemeVars.space4)
                    border(.blockStart, 1.px, .solid, ThemeVars.rule)
                    display(.flex)
                    justifyContent(.spaceBetween)
                    flexWrap(.wrap)
                    gap(ThemeVars.space3)
                    fontSize(0.82.rem)
                    color(ThemeVars.muted)
                }
            }
            // Proper pointer & disabled cursors for all interactive controls
            Layer(.overrides) {
                Rule(ThemeClasses.button) {
                    cursor(.pointer)
                }
                Rule(.compound([.class(ThemeClasses.button), .pseudoClass("disabled")])) {
                    cursor(.notAllowed)
                    opacity(0.42)
                    Hover {
                        borderColor(ThemeVars.rule)
                        opacity(0.42)
                    }
                }
            }
            Layer(.touch) {
                Media(.maxWidth(42.rem)) {
                    Rule(tqTimelines) {
                        custom("grid-template-columns", "minmax(0, 1fr)")
                    }
                }
                Media(.maxWidth(34.rem)) {
                    Rule(tqMetrics) {
                        custom("grid-template-columns", "repeat(2, minmax(0, 1fr))")
                    }
                    Rule(tqTile) {
                        fontSize(2.05.rem)
                    }
                    Rule(.class(tqBoardW4) >> .class(tqTile)) {
                        fontSize(1.55.rem)
                    }
                }
            }
        }
    }
}
