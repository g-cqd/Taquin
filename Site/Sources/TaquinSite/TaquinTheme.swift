internal import Esperluette

/// Swiss Ledger / Shelf styling for the pure-WASM `al` Taquin edition,
/// extending `EsperluetteTheme`'s default `ThemeStyleSheet.base` (matching `gcqd.fr`,
/// `aemi.studio`, and `Ampersand`).
@CSSTokens(
    "tq-brand",
    "tq-brand-tag",
    "tq-nav",
    "tq-pill",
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
    "tq-move-strip",
    "tq-chip",
    "tq-chip-active",
    "tq-chip-done",
    "tq-empty-note",
    "tq-spec-list",
    "tq-spec-row",
    "tq-footer"
)
enum TaquinTheme {
    static var styleSheet: StyleSheet {
        StyleSheet {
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
                    padding(.block, 0.12.rem)
                    padding(.inline, 0.45.rem)
                    border(1.px, .solid, ThemeVars.rule)
                    borderRadius(999.px)
                }
                Rule(tqNav) {
                    display(.flex)
                    alignItems(.center)
                    gap(ThemeVars.space3)
                    margin(.inlineStart, .auto)
                }
                Rule(tqPill) {
                    display(.inlineFlex)
                    alignItems(.center)
                    gap(0.35.rem)
                    padding(.block, 0.35.rem)
                    padding(.inline, 0.75.rem)
                    border(1.px, .solid, ThemeVars.rule)
                    borderRadius(999.px)
                    background(ThemeVars.surface)
                    color(ThemeVars.fg)
                    fontSize(0.78.rem)
                    fontWeight(.medium)
                    textDecoration(.none)
                    transition("background-color", 140.ms, .ease)
                    Hover {
                        background(ThemeVars.surface2)
                    }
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
                    borderRadius(14.px)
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
                    color(ThemeVars.bg)
                    background(ThemeVars.fg)
                    borderColor(ThemeVars.fg)
                }
                Rule(tqSeg) {
                    display(.inlineFlex)
                    padding(2.px)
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
                    fontSize(0.75.rem)
                    fontWeight(.medium)
                    padding(.block, 0.25.rem)
                    padding(.inline, 0.7.rem)
                    borderRadius(999.px)
                    cursor(.pointer)
                    transition("background-color", 140.ms, .ease)
                }
                Rule(tqSegActive) {
                    background(ThemeVars.surface)
                    color(ThemeVars.fg)
                }
                Rule(tqBoard) {
                    display(.grid)
                    gap(8.px)
                    padding(10.px)
                    width(100.pct)
                    maxWidth(340.px)
                    custom("aspect-ratio", "1 / 1")
                    margin(.inline, .auto)
                    background(ThemeVars.surface2)
                    border(1.px, .solid, ThemeVars.rule)
                    borderRadius(14.px)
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
                Rule(tqTile) {
                    custom("appearance", "none")
                    display(.flex)
                    alignItems(.center)
                    justifyContent(.center)
                    background(ThemeVars.surface)
                    color(ThemeVars.fg)
                    border(1.px, .solid, ThemeVars.rule)
                    borderRadius(10.px)
                    fontFamily(ThemeVars.fontDisplay)
                    fontSize(1.5.rem)
                    fontWeight(.semibold)
                    fontVariantNumeric(.tabularNums)
                    cursor(.default)
                    transition("transform", 120.ms, .ease)
                }
                Rule(tqTileMovable) {
                    cursor(.pointer)
                    borderColor(ThemeVars.faint)
                    Hover {
                        background(ThemeVars.bg)
                    }
                }
                Rule(tqTileHome) {
                    color(ThemeVars.muted)
                }
                Rule(tqTileEmpty) {
                    background(.transparent)
                    borderStyle(.dashed)
                    borderColor(ThemeVars.rule)
                    pointerEvents(.none)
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
                    fontSize(1.25.rem)
                    fontWeight(.semibold)
                    fontVariantNumeric(.tabularNums)
                }
                Rule(tqTelemetry) {
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.78.rem)
                    color(ThemeVars.muted)
                    fontVariantNumeric(.tabularNums)
                }
                Rule(tqMoveStrip) {
                    display(.flex)
                    flexWrap(.wrap)
                    gap(0.35.rem)
                }
                Rule(tqChip) {
                    display(.inlineFlex)
                    alignItems(.center)
                    gap(0.25.rem)
                    padding(.block, 0.2.rem)
                    padding(.inline, 0.5.rem)
                    border(1.px, .solid, ThemeVars.rule)
                    borderRadius(6.px)
                    background(ThemeVars.surface)
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.75.rem)
                    color(ThemeVars.fg)
                }
                Rule(tqChipActive) {
                    background(ThemeVars.fg)
                    color(ThemeVars.bg)
                    borderColor(ThemeVars.fg)
                }
                Rule(tqChipDone) {
                    color(ThemeVars.faint)
                    background(ThemeVars.surface2)
                }
                Rule(tqEmptyNote) {
                    color(ThemeVars.muted)
                    fontSize(0.85.rem)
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
                    fontSize(0.8.rem)
                    color(ThemeVars.muted)
                }
            }
            Layer(.touch) {
                Media(.maxWidth(34.rem)) {
                    Rule(tqMetrics) {
                        custom("grid-template-columns", "repeat(2, minmax(0, 1fr))")
                    }
                    Rule(tqTile) {
                        fontSize(1.25.rem)
                    }
                }
            }
        }
    }
}
