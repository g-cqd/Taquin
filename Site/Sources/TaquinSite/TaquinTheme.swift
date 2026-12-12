internal import Esperluette

/// Scoped classes for the Taquin Swiss Ledger experience.
@CSSTokens(
    "tq-brand",
    "tq-brand-tag",
    "tq-nav",
    "tq-nav-link",
    "tq-hero",
    "tq-eyebrow",
    "tq-lede",
    "tq-workspace",
    "tq-toolbar",
    "tq-toolbar-right",
    "tq-stage",
    "tq-status",
    "tq-status-won",
    "tq-stepper",
    "tq-stepper-btn",
    "tq-stepper-val",
    "tq-board",
    "tq-board-compact",
    "tq-board-dense",
    "tq-board-micro",
    "tq-hints-on",
    "tq-tile",
    "tq-tile-movable",
    "tq-tile-empty",
    "tq-tile-home",
    "tq-hint-toggle",
    "tq-hint-check",
    "tq-controls",
    "tq-metrics",
    "tq-metric",
    "tq-metric-label",
    "tq-metric-value",
    "tq-telemetry",
    "tq-ledger-card",
    "tq-tabs",
    "tq-tab",
    "tq-tab-active",
    "tq-tab-count",
    "tq-table-head",
    "tq-table-body",
    "tq-row",
    "tq-row-active",
    "tq-row-done",
    "tq-row-goal",
    "tq-col-idx",
    "tq-col-dir",
    "tq-col-num",
    "tq-num-zero",
    "tq-dot",
    "tq-empty-note",
    "tq-spec-list",
    "tq-spec-row",
    "tq-spec-key",
    "tq-spec-val",
    "tq-spec-prose",
    "tq-footer"
)
enum TaquinTheme {
    enum Vars {
        static let tileHomeBg = CSSVariable<CSSColor>("--tq-home-bg")
        static let tileHomeFg = CSSVariable<CSSColor>("--tq-home-fg")
        static let trayBg = CSSVariable<CSSColor>("--tq-tray-bg")
        static let zeroInk = CSSVariable<CSSColor>("--tq-zero-ink")
    }

    /// Classes dynamically added by `taquin-app.js` that must be preserved by `AemiCSSOptimizer`.
    static let dynamicClasses: Set<String> = [
        tqStatusWon.name,
        tqBoardCompact.name,
        tqBoardDense.name,
        tqBoardMicro.name,
        tqHintsOn.name,
        tqTile.name,
        tqTileMovable.name,
        tqTileEmpty.name,
        tqTileHome.name,
        tqTabActive.name,
        tqRow.name,
        tqRowActive.name,
        tqRowDone.name,
        tqRowGoal.name,
        tqColIdx.name,
        tqColDir.name,
        tqColNum.name,
        tqNumZero.name,
        tqDot.name,
        tqEmptyNote.name
    ]

    /// CSS variables read by dynamic rules or updated at runtime via JS.
    static let dynamicVariables: Set<String> = [
        "--tq-cols",
        "--tq-home-bg",
        "--tq-home-fg",
        "--tq-tray-bg",
        "--tq-zero-ink"
    ]

    static var styleSheet: StyleSheet {
        StyleSheet {
            Layer(.tokens) {
                Rule(.root) {
                    set(Vars.tileHomeBg, #cssColor("#166534"))
                    set(Vars.tileHomeFg, #cssColor("#f7fdf9"))
                    set(Vars.trayBg, #cssColor("#ecebe6"))
                    set(Vars.zeroInk, #cssColor("#15803d"))
                    custom("--tq-cols", "3")
                }
                Media(.raw("(prefers-color-scheme:dark)")) {
                    Rule(.root) {
                        set(Vars.tileHomeBg, #cssColor("#228b54"))
                        set(Vars.tileHomeFg, #cssColor("#f5fff9"))
                        set(Vars.trayBg, #cssColor("#171716"))
                        set(Vars.zeroInk, #cssColor("#4ade80"))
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
                    letterSpacing(-0.02.em)
                    textDecoration(.none)
                    color(ThemeVars.fg)
                }
                Rule(tqBrandTag) {
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.72.rem)
                    fontWeight(.regular)
                    color(ThemeVars.muted)
                }
                Rule(tqNav) {
                    display(.flex)
                    alignItems(.center)
                    gap(ThemeVars.space4)
                    margin(.inlineStart, .auto)
                }
                Rule(tqNavLink) {
                    fontSize(0.84.rem)
                    fontWeight(.medium)
                    color(ThemeVars.muted)
                    textDecoration(.none)
                    cursor(.pointer)
                    Hover { color(ThemeVars.fg) }
                }
                Rule(tqHero) {
                    padding(.block, ThemeVars.space3)
                    padding(.blockEnd, ThemeVars.space5)
                    border(.blockEnd, 1.px, .solid, ThemeVars.rule)
                }
                Rule(tqEyebrow) {
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.72.rem)
                    letterSpacing(0.06.em)
                    textTransform(.uppercase)
                    color(ThemeVars.muted)
                    margin(.blockEnd, 0.35.rem)
                }
                Rule(tqLede) {
                    margin(.blockStart, ThemeVars.space2)
                    maxWidth(42.rem)
                    color(ThemeVars.muted)
                    fontSize(0.92.rem)
                    lineHeight(1.55)
                }

                // Open, unboxed Swiss Ledger puzzle workspace
                Rule(tqWorkspace) {
                    display(.grid)
                    gap(ThemeVars.space3)
                }
                Rule(tqToolbar) {
                    display(.flex)
                    alignItems(.center)
                    justifyContent(.spaceBetween)
                    gap(ThemeVars.space3)
                    flexWrap(.wrap)
                }
                Rule(tqToolbarRight) {
                    display(.inlineFlex)
                    alignItems(.center)
                    gap(ThemeVars.space3)
                    flexWrap(.wrap)
                }
                Rule(tqStage) {
                    display(.grid)
                    custom("grid-template-columns", "minmax(0, 1fr) 7.5rem")
                    gap(ThemeVars.space4)
                    alignItems(.start)
                }
                Rule(tqStatus) {
                    display(.inlineFlex)
                    alignItems(.center)
                    gap(0.4.rem)
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.74.rem)
                    color(ThemeVars.muted)
                    padding(.block, 0.24.rem)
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
                // Grid size stepper (`−` `3×3` `+`) supporting 3×3 through 10×10
                Rule(tqStepper) {
                    display(.inlineFlex)
                    alignItems(.center)
                    gap(2.px)
                    padding(2.px)
                    background(ThemeVars.surface2)
                    border(1.px, .solid, ThemeVars.rule)
                    borderRadius(999.px)
                }
                Rule(tqStepperBtn) {
                    custom("appearance", "none")
                    display(.inlineFlex)
                    alignItems(.center)
                    justifyContent(.center)
                    width(26.px)
                    height(26.px)
                    border(0.px, .none, .transparent)
                    borderRadius(999.px)
                    background(ThemeVars.surface)
                    color(ThemeVars.fg)
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.92.rem)
                    fontWeight(.semibold)
                    cursor(.pointer)
                    transition("background-color", 120.ms, .ease)
                    Hover { background(ThemeVars.bg) }
                }
                Rule(.compound([.class(tqStepperBtn), .pseudoClass("disabled")])) {
                    cursor(.notAllowed)
                    opacity(0.35)
                }
                Rule(tqStepperVal) {
                    minWidth(3.1.rem)
                    textAlign(.center)
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.76.rem)
                    fontWeight(.semibold)
                    color(ThemeVars.fg)
                    fontVariantNumeric(.tabularNums)
                }
                // Direct N×N board tray on the page background (no redundant outer card)
                Rule(tqBoard) {
                    display(.grid)
                    custom("grid-template-columns", "repeat(var(--tq-cols, 3), minmax(0, 1fr))")
                    gap(10.px)
                    padding(10.px)
                    width(100.pct)
                    maxWidth(440.px)
                    custom("aspect-ratio", "1 / 1")
                    background(Vars.trayBg)
                    border(1.px, .solid, ThemeVars.rule)
                    borderRadius(14.px)
                    custom("box-shadow", "inset 0 2px 6px rgba(0,0,0,0.06)")
                    custom("touch-action", "none")
                    custom("overscroll-behavior", "contain")
                    custom("user-select", "none")
                    custom("-webkit-user-select", "none")
                }
                Rule(tqBoardCompact) {
                    gap(7.px)
                    padding(9.px)
                }
                Rule(tqBoardDense) {
                    gap(5.px)
                    padding(7.px)
                }
                Rule(tqBoardMicro) {
                    gap(3.px)
                    padding(6.px)
                }
                // High-contrast solid filled tiles with large bold numerals
                Rule(tqTile) {
                    custom("appearance", "none")
                    display(.flex)
                    alignItems(.center)
                    justifyContent(.center)
                    background(ThemeVars.fg)
                    color(ThemeVars.bg)
                    border(1.px, .solid, ThemeVars.fg)
                    borderRadius(10.px)
                    fontFamily(ThemeVars.fontDisplay)
                    fontSize(2.65.rem)
                    fontWeight(.bold)
                    custom("line-height", "1")
                    fontVariantNumeric(.tabularNums)
                    custom("box-shadow", "0 2px 5px rgba(0,0,0,0.16), inset 0 1px 0 rgba(255,255,255,0.12)")
                    cursor(.default)
                    transition("transform", 120.ms, .ease)
                }
                Rule(.class(tqBoardCompact) >> .class(tqTile)) {
                    fontSize(1.9.rem)
                    borderRadius(8.px)
                }
                Rule(.class(tqBoardDense) >> .class(tqTile)) {
                    fontSize(1.25.rem)
                    borderRadius(6.px)
                }
                Rule(.class(tqBoardMicro) >> .class(tqTile)) {
                    fontSize(0.92.rem)
                    borderRadius(5.px)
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
                // Only highlight tiles in their solved slot when the user opts into the hint toggle (off by default)
                Rule(.class(tqHintsOn) >> .class(tqTileHome)) {
                    background(Vars.tileHomeBg)
                    color(Vars.tileHomeFg)
                    borderColor(Vars.tileHomeBg)
                }
                Rule(tqHintToggle) {
                    display(.inlineFlex)
                    alignItems(.center)
                    gap(0.4.rem)
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.73.rem)
                    color(ThemeVars.muted)
                    cursor(.pointer)
                    custom("user-select", "none")
                    Hover { color(ThemeVars.fg) }
                }
                Rule(tqHintCheck) {
                    width(13.px)
                    height(13.px)
                    margin(0.px)
                    cursor(.pointer)
                    custom("accent-color", "var(--fg)")
                }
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
                    gap(0.45.rem)
                    justifyContent(.start)
                }
                // Flush hairline Swiss Ledger metrics rail beside the board
                Rule(tqMetrics) {
                    display(.grid)
                    gap(0.px)
                    border(.blockStart, 1.px, .solid, ThemeVars.rule)
                }
                Rule(tqMetric) {
                    display(.grid)
                    gap(0.15.rem)
                    padding(.block, 0.55.rem)
                    border(.blockEnd, 1.px, .solid, ThemeVars.rule)
                }
                Rule(tqMetricLabel) {
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.66.rem)
                    letterSpacing(0.06.em)
                    textTransform(.uppercase)
                    color(ThemeVars.muted)
                }
                Rule(tqMetricValue) {
                    fontFamily(ThemeVars.fontMono)
                    fontSize(1.35.rem)
                    fontWeight(.semibold)
                    lineHeight(1.15)
                    fontVariantNumeric(.tabularNums)
                }
                Rule(tqTelemetry) {
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.76.rem)
                    color(ThemeVars.muted)
                    textAlign(.left)
                    lineHeight(1.45)
                    fontVariantNumeric(.tabularNums)
                }

                // Crisp Swiss Ledger step table
                Rule(tqLedgerCard) {
                    border(1.px, .solid, ThemeVars.rule)
                    borderRadius(12.px)
                    background(ThemeVars.surface)
                    overflow(.hidden)
                }
                Rule(tqTabs) {
                    display(.flex)
                    alignItems(.center)
                    gap(ThemeVars.space2)
                    padding(.block, 0.45.rem)
                    padding(.inline, ThemeVars.space3)
                    border(.blockEnd, 1.px, .solid, ThemeVars.rule)
                    background(ThemeVars.bg)
                }
                Rule(tqTab) {
                    custom("appearance", "none")
                    display(.inlineFlex)
                    alignItems(.center)
                    gap(0.4.rem)
                    padding(.block, 0.32.rem)
                    padding(.inline, 0.7.rem)
                    border(0.px, .none, .transparent)
                    borderRadius(7.px)
                    background(.transparent)
                    color(ThemeVars.muted)
                    fontFamily(ThemeVars.fontSans)
                    fontSize(0.82.rem)
                    fontWeight(.medium)
                    cursor(.pointer)
                    transition("background-color", 120.ms, .ease)
                    Hover {
                        background(ThemeVars.surface2)
                        color(ThemeVars.fg)
                    }
                }
                Rule(tqTabActive) {
                    background(ThemeVars.surface)
                    color(ThemeVars.fg)
                    fontWeight(.semibold)
                    custom("box-shadow", "0 1px 2px rgba(0,0,0,0.06)")
                    border(1.px, .solid, ThemeVars.rule)
                }
                Rule(tqTabCount) {
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.72.rem)
                    color(ThemeVars.muted)
                    fontVariantNumeric(.tabularNums)
                }
                Rule(tqTableHead) {
                    display(.grid)
                    custom("grid-template-columns", "2.8rem 1fr 5.2rem 4.8rem 5.4rem")
                    alignItems(.center)
                    padding(.block, 0.45.rem)
                    padding(.inline, ThemeVars.space3)
                    border(.blockEnd, 1.px, .solid, ThemeVars.rule)
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.66.rem)
                    textTransform(.uppercase)
                    letterSpacing(0.06.em)
                    color(ThemeVars.muted)
                }
                Rule(tqTableBody) {
                    position(.relative)
                    maxHeight(320.px)
                    overflow(.y, .auto)
                    custom("overscroll-behavior", "contain")
                }
                Rule(tqRow) {
                    custom("appearance", "none")
                    width(100.pct)
                    display(.grid)
                    custom("grid-template-columns", "2.8rem 1fr 5.2rem 4.8rem 5.4rem")
                    alignItems(.center)
                    padding(.block, 0.5.rem)
                    padding(.inline, ThemeVars.space3)
                    border(0.px, .none, .transparent)
                    border(.blockEnd, 1.px, .solid, ThemeVars.rule)
                    background(.transparent)
                    color(ThemeVars.fg)
                    textAlign(.left)
                    fontFamily(ThemeVars.fontSans)
                    fontSize(0.84.rem)
                    cursor(.pointer)
                    transition("background-color", 100.ms, .ease)
                    Hover { background(ThemeVars.surface2) }
                }
                Rule(tqRowActive) {
                    background(ThemeVars.surface2)
                    fontWeight(.semibold)
                    custom("box-shadow", "inset 3px 0 0 var(--fg)")
                }
                Rule(tqRowDone) {
                    color(ThemeVars.muted)
                }
                Rule(tqRowGoal) {
                    custom("box-shadow", "inset 3px 0 0 var(--tq-home-bg)")
                }
                Rule(tqColIdx) {
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.74.rem)
                    color(ThemeVars.muted)
                    fontVariantNumeric(.tabularNums)
                }
                Rule(tqColDir) {
                    display(.inlineFlex)
                    alignItems(.center)
                    gap(0.45.rem)
                }
                Rule(tqDot) {
                    width(6.px)
                    height(6.px)
                    borderRadius(999.px)
                    background(ThemeVars.fg)
                    display(.inlineBlock)
                }
                Rule(tqColNum) {
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.78.rem)
                    textAlign(.right)
                    color(ThemeVars.muted)
                    fontVariantNumeric(.tabularNums)
                }
                Rule(tqNumZero) {
                    color(Vars.zeroInk)
                    fontWeight(.semibold)
                }
                Rule(tqEmptyNote) {
                    display(.block)
                    color(ThemeVars.muted)
                    fontSize(0.84.rem)
                    padding(ThemeVars.space3)
                }
                Rule(tqSpecProse) {
                    color(ThemeVars.muted)
                    fontSize(0.88.rem)
                    lineHeight(1.55)
                    margin(.blockEnd, ThemeVars.space4)
                    maxWidth(42.rem)
                }
                Rule(tqSpecList) {
                    display(.grid)
                    gap(ThemeVars.space2)
                }
                Rule(tqSpecRow) {
                    display(.grid)
                    custom("grid-template-columns", "7.5rem 1fr")
                    custom("column-gap", "var(--space-4)")
                    custom("row-gap", "0.2rem")
                    alignItems(.baseline)
                    padding(.blockEnd, ThemeVars.space2)
                    border(.blockEnd, 1.px, .solid, ThemeVars.rule)
                    fontSize(0.84.rem)
                }
                Rule(tqSpecKey) {
                    color(ThemeVars.fg)
                    fontWeight(.medium)
                }
                Rule(tqSpecVal) {
                    fontFamily(ThemeVars.fontMono)
                    fontSize(0.78.rem)
                    color(ThemeVars.muted)
                    fontVariantNumeric(.tabularNums)
                    textAlign(.left)
                    lineHeight(1.55)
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
                Media(.maxWidth(36.rem)) {
                    Rule(tqStage) {
                        custom("grid-template-columns", "1fr")
                        gap(ThemeVars.space3)
                    }
                    Rule(tqBoard) {
                        maxWidth(100.pct)
                    }
                    Rule(tqMetrics) {
                        custom("grid-template-columns", "repeat(4, minmax(0, 1fr))")
                        gap(ThemeVars.space2)
                        border(.blockEnd, 1.px, .solid, ThemeVars.rule)
                    }
                    Rule(tqMetric) {
                        border(.blockEnd, 0.px, .none, .transparent)
                    }
                    Rule(tqTableHead) {
                        custom("grid-template-columns", "2.2rem 1fr 3.2rem 3.2rem 3.2rem")
                        padding(.inline, ThemeVars.space2)
                    }
                    Rule(tqRow) {
                        custom("grid-template-columns", "2.2rem 1fr 3.2rem 3.2rem 3.2rem")
                        padding(.inline, ThemeVars.space2)
                    }
                    Rule(tqTile) {
                        fontSize(2.05.rem)
                    }
                    Rule(.class(tqBoardCompact) >> .class(tqTile)) {
                        fontSize(1.45.rem)
                    }
                    Rule(.class(tqBoardDense) >> .class(tqTile)) {
                        fontSize(1.0.rem)
                    }
                    Rule(.class(tqBoardMicro) >> .class(tqTile)) {
                        fontSize(0.75.rem)
                    }
                    Rule(tqSpecRow) {
                        custom("grid-template-columns", "1fr")
                    }
                }
            }
        }
    }
}
