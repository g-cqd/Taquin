internal import Ampersand
internal import Esperluette
internal import Foundation

/// Reactive Ampersand signals compiled into `taquin-app.js` via `AmpersandCompiler`.
enum TaquinSignals {
    static let moves = Signal("moves", initial: 0)
    static let manhattan = Signal("manhattan", initial: 0)
    static let disorder = Signal("disorder", initial: 1)
    static let inversions = Signal("inversions", initial: 0)
    static let gridLabel = Signal("gridLabel", initial: "3×3")
    static let statusText = Signal("statusText", initial: "Loading WebAssembly…")
    static let solveMeta = Signal("solveMeta", initial: "Click Solve (IDA*) or move tiles with arrows, swipe, or click.")
    static let historyCount = Signal("historyCount", initial: "0")
    static let solutionCount = Signal("solutionCount", initial: "—")
    static let showHints = Signal("showHints", initial: false)

    static let isWonExpr = Derived<Bool>("wonFlag", disorder <= 0)

    static var liveIR: LiveIR {
        LiveIR(
            signals: [
                moves.decl, manhattan.decl, disorder.decl, inversions.decl,
                gridLabel.decl, statusText.decl, solveMeta.decl, historyCount.decl, solutionCount.decl,
                showHints.decl
            ],
            derived: [isWonExpr.decl],
            bindings: [
                .text(bindingID: "tq-val-moves", expr: moves.node),
                .text(bindingID: "tq-val-manhattan", expr: manhattan.node),
                .text(bindingID: "tq-val-disorder", expr: disorder.node),
                .text(bindingID: "tq-val-inversions", expr: inversions.node),
                .text(bindingID: "tq-grid-label", expr: gridLabel.node),
                .text(bindingID: "tq-status-text", expr: statusText.node),
                .text(bindingID: "tq-solve-meta", expr: solveMeta.node),
                .text(bindingID: "tq-history-count", expr: historyCount.node),
                .text(bindingID: "tq-solution-count", expr: solutionCount.node),
                .classToggle(bindingID: "tq-status-pill", token: TaquinTheme.tqStatusWon, when: isWonExpr.node),
                .classToggle(bindingID: "tq-board", token: TaquinTheme.tqHintsOn, when: showHints.node)
            ]
        )
    }
}

@main
struct TaquinSite: Site {
    var configuration: SiteConfiguration {
        SiteConfiguration(
            title: "Taquin",
            summary:
                "Interactive N×N Jeu de Taquin (15-puzzle) with optimal IDA* solving compiled from al to WebAssembly.",
            host: "g-cqd.github.io",
            baseURL: "https://g-cqd.github.io/Taquin/al",
            locales: [.english],
            styleSheet: ThemeStyleSheet.base + TaquinTheme.styleSheet
        ) {
            $0.hosting = .githubPages
            $0.cssOptimization = CSSOptimizationOptions(
                pruneUnusedRules: true,
                pruneUnusedVariables: true,
                factorDeclarations: true,
                bundling: .inlineOnly,
                compactClasses: false,
                preservedClasses: TaquinTheme.dynamicClasses,
                preservedVariables: TaquinTheme.dynamicVariables
            )
            $0.features.optimizeSVGs = true
        }
    }

    @Routes
    func routes(in _: SiteBuildContext) throws -> [SitePageEntry] {
        TaquinHomePage()
    }

    func artifacts(in _: SiteBuildContext) throws -> [SiteArtifact] {
        [
            SiteArtifact.customOutput(paths: ["taquin-app.js"]) { ctx in
                let compiled = AmpersandCompiler.compile(
                    TaquinSignals.liveIR,
                    bundleKernel: true,
                    extraFeatures: []
                )
                let fullJS = compiled.javascript + "\n" + TaquinWasmClient.controllerJS
                let dst = URL(fileURLWithPath: ctx.outputDirectory).appendingPathComponent("taquin-app.js")
                try Data(fullJS.utf8).write(to: dst)
            }
        ]
    }
}

@Page("/")
struct TaquinHomePage: Page {
    var metadata: PageMetadata {
        PageMetadata(
            title: "Taquin — Jeu de Taquin",
            description:
                "Play and solve the 1874 sliding puzzle (3×3 to 10×10) with an optimal IDA* solver compiled from al to WebAssembly."
        )
    }

    var body: some View {
        SiteShell(stickyHeader: true) {
            a(href: "./", classes: .class(TaquinTheme.tqBrand)) {
                "Taquin"
                span("1874", classes: .class(TaquinTheme.tqBrandTag))
            }
            nav(classes: .class(TaquinTheme.tqNav)) {
                a(href: "../", classes: .class(TaquinTheme.tqNavLink)) { "Classic JS ↗" }
            }
            .ariaLabel("Switch version")
        } content: {
            section(classes: .class(TaquinTheme.tqHero)) {
                p("Jeu de Taquin · 1874", classes: .class(TaquinTheme.tqEyebrow))
                h1("Taquin")
                p(
                    "Invented by postmaster Noyes Palmer Chapman in 1874 and popularized worldwide in 1880 as the 15-puzzle, the jeu de taquin sparked one of mathematics' most famous challenges when Sam Loyd offered $1,000 for solving the swapped 14–15 board — a state William Woolsey Johnson and William E. Story had already proved impossible by permutation parity. Half of all tile arrangements are solvable; the other half live forever in a disconnected orbit.",
                    classes: .class(TaquinTheme.tqLede)
                )
            }

            SiteLedgerSection(id: "puzzle", title: "Puzzle") {
                div(classes: .class(TaquinTheme.tqWorkspace)) {
                    div(classes: .class(TaquinTheme.tqBoardCard)) {
                        div(classes: .class(TaquinTheme.tqBoardHead)) {
                            LiveToggle(
                                when: TaquinSignals.isWonExpr,
                                toggle: TaquinTheme.tqStatusWon,
                                initial: false,
                                id: "tq-status-pill",
                                tag: "span",
                                classes: [TaquinTheme.tqStatus]
                            ) {
                                LiveText(TaquinSignals.statusText, id: "tq-status-text")
                            }
                            div(classes: .class(TaquinTheme.tqStepper), .role(.group)) {
                                button(
                                    id: "tq-size-dec",
                                    classes: .class(TaquinTheme.tqStepperBtn),
                                    .type("button"),
                                    .disabled
                                ) { "−" }
                                .ariaLabel("Decrease grid size")
                                LiveText(
                                    TaquinSignals.gridLabel,
                                    id: "tq-grid-label",
                                    classes: [TaquinTheme.tqStepperVal]
                                )
                                button(
                                    id: "tq-size-inc",
                                    classes: .class(TaquinTheme.tqStepperBtn),
                                    .type("button")
                                ) { "+" }
                                .ariaLabel("Increase grid size")
                            }
                            .ariaLabel("Grid size")
                        }

                        div(
                            id: "tq-board",
                            classes: .class(TaquinTheme.tqBoard),
                            .role(.group),
                            .data("es-b", "tq-board")
                        ) {}
                        .ariaLabel("Taquin sliding puzzle")

                        div(classes: .class(TaquinTheme.tqControls)) {
                            button(
                                id: "tq-btn-new",
                                classes: [ThemeClasses.button, ThemeClasses.buttonPrimary],
                                .type("button")
                            ) { "New Board" }
                            button(id: "tq-btn-solve", classes: .class(ThemeClasses.button), .type("button")) {
                                "Solve"
                            }
                            button(
                                id: "tq-btn-step",
                                classes: .class(ThemeClasses.button),
                                .type("button"),
                                .disabled
                            ) { "Step" }
                            button(
                                id: "tq-btn-play",
                                classes: .class(ThemeClasses.button),
                                .type("button"),
                                .disabled
                            ) { "Play" }
                            button(
                                id: "tq-btn-reset",
                                classes: .class(ThemeClasses.button),
                                .type("button"),
                                .disabled
                            ) { "Reset" }
                        }

                        div(classes: .class(TaquinTheme.tqHintToggle)) {
                            input(
                                type: "checkbox",
                                id: "tq-toggle-hints",
                                classes: .class(TaquinTheme.tqHintCheck)
                            )
                            label(for: "tq-toggle-hints") {
                                "Highlight placed tiles"
                            }
                        }

                        p(classes: .class(TaquinTheme.tqTelemetry)) {
                            LiveText(TaquinSignals.solveMeta, id: "tq-solve-meta")
                        }
                    }

                    div(classes: .class(TaquinTheme.tqMetrics)) {
                        metricCard(label: "Moves", signal: TaquinSignals.moves, id: "tq-val-moves")
                        metricCard(label: "Manhattan", signal: TaquinSignals.manhattan, id: "tq-val-manhattan")
                        metricCard(label: "Disorder", signal: TaquinSignals.disorder, id: "tq-val-disorder")
                        metricCard(label: "Inversions", signal: TaquinSignals.inversions, id: "tq-val-inversions")
                    }
                }
            }

            SiteLedgerSection(id: "steps", title: "Steps") {
                div(classes: .class(TaquinTheme.tqLedgerCard)) {
                    div(classes: .class(TaquinTheme.tqTabs), .role(.group)) {
                        button(
                            id: "tq-tab-solution",
                            classes: [TaquinTheme.tqTab, TaquinTheme.tqTabActive],
                            .type("button")
                        ) {
                            "Solution"
                            LiveText(
                                TaquinSignals.solutionCount,
                                id: "tq-solution-count",
                                classes: [TaquinTheme.tqTabCount]
                            )
                        }
                        button(
                            id: "tq-tab-history",
                            classes: .class(TaquinTheme.tqTab),
                            .type("button")
                        ) {
                            "Your Moves"
                            LiveText(
                                TaquinSignals.historyCount,
                                id: "tq-history-count",
                                classes: [TaquinTheme.tqTabCount]
                            )
                        }
                    }
                    .ariaLabel("Step timeline view")

                    div(classes: .class(TaquinTheme.tqTableHead)) {
                        span("#")
                        span("Move")
                        span("Manhattan", classes: .class(TaquinTheme.tqColNum))
                        span("Disorder", classes: .class(TaquinTheme.tqColNum))
                        span("Inversions", classes: .class(TaquinTheme.tqColNum))
                    }

                    div(id: "tq-table-body", classes: .class(TaquinTheme.tqTableBody)) {
                        span(
                            "Click Solve (IDA*) to inspect every optimal step, or make a move to record your path.",
                            classes: .class(TaquinTheme.tqEmptyNote)
                        )
                    }
                }
            }

            SiteLedgerSection(id: "under-the-hood", title: "Under the Hood") {
                p(
                    "This edition runs 100% natively in WebAssembly compiled directly from al — with zero JavaScript generator or solver code. Boards from 3×3 to 10×10 are generated in a single O(N²) pass via Lemire’s unbiased multiply-high sampling and Johnson & Story’s O(1) parity bijection, solved optimally by IDA* on 3×3 and by Takahashi’s 24,964-state Walking Distance fused with axis-decomposed Linear Conflict on 4×4 (with an instant layer-by-layer + optimal-3×3 constructive solver for 5×5–10×10) inside one 30 KB module.",
                    classes: .class(TaquinTheme.tqSpecProse)
                )
                div(classes: .class(TaquinTheme.tqSpecList)) {
                    specRow("Language", "al (pure generic Taquin<W: BoardWidth> + WalkingDistance + ConstructiveSolver)")
                    specRow("Binary", "30 KB standalone wasm32 (24,964-state WD table built in ~1.6 ms at boot)")
                    specRow("Generation", "Lemire (2019) unbiased multiply-high + Johnson & Story (1879) O(1) parity bijection")
                    specRow("Solver", "Optimal IDA* (3×3) · Optimal WD+LC IDA* (4×4) · Layer + optimal 3×3 (5×5–10×10)")
                    specRow("Verification", "FormalSAT bit-precise proofs (bounds, shifts, overflow) + move-by-move check")
                    specRow("Frontend", "Esperluette Swiss Ledger + Ampersand reactive signals")
                }
            }

            footer(classes: .class(TaquinTheme.tqFooter)) {
                span("Taquin · Compiled from al to WebAssembly")
                a(href: "../", classes: .class(TaquinTheme.tqNavLink)) { "Classic JS ↗" }
            }

            rawHTML(
                """
                <template id="tq-css-anchors">
                  <span class="tq-status tq-status-won"></span>
                  <div class="tq-board tq-board-compact tq-board-dense tq-board-micro tq-hints-on">
                    <button class="tq-tile tq-tile-movable tq-tile-home"></button>
                    <button class="tq-tile tq-tile-empty"></button>
                  </div>
                  <div class="tq-table-body">
                    <button class="tq-row tq-row-active tq-row-done tq-row-goal">
                      <span class="tq-col-idx"></span>
                      <span class="tq-col-dir"><span class="tq-dot"></span></span>
                      <span class="tq-col-num tq-num-zero"></span>
                    </button>
                  </div>
                </template>
                <script type="module" src="taquin-app.js"></script>
                """,
                markdownFallback: ""
            )
        }
    }

    private func metricCard(label: String, signal: Signal<Int>, id: String) -> HTMLFlow {
        HTMLFlow {
            div(classes: .class(TaquinTheme.tqMetric)) {
                span(label, classes: .class(TaquinTheme.tqMetricLabel))
                LiveText(signal, id: id, tag: "strong", classes: [TaquinTheme.tqMetricValue])
            }
        }
    }

    private func specRow(_ title: String, _ value: String) -> HTMLFlow {
        HTMLFlow {
            div(classes: .class(TaquinTheme.tqSpecRow)) {
                span(title, classes: .class(TaquinTheme.tqSpecKey))
                span(value, classes: .class(TaquinTheme.tqSpecVal))
            }
        }
    }
}
