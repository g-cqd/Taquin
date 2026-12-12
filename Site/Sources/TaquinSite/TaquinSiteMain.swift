internal import Ampersand
internal import Esperluette
internal import Foundation

/// Shared Ampersand reactive signals compiled automatically into `taquin-app.js`
/// via `AmpersandCompiler.compile(..., bundleKernel: true)` (tree-shaken core DAG only!).
enum TaquinSignals {
    static let moves = Signal("moves", initial: 0)
    static let manhattan = Signal("manhattan", initial: 0)
    static let disorder = Signal("disorder", initial: 1)
    static let inversions = Signal("inversions", initial: 0)
    static let statusText = Signal("statusText", initial: "Loading al WASM…")
    static let solveMeta = Signal("solveMeta", initial: "Initializing verified WebAssembly engine…")
    static let historyCount = Signal("historyCount", initial: "0 moves")
    static let solutionCount = Signal("solutionCount", initial: "Not computed")

    static let isWonExpr = Derived<Bool>("wonFlag", disorder <= 0)

    static var liveIR: LiveIR {
        LiveIR(
            signals: [
                moves.decl, manhattan.decl, disorder.decl, inversions.decl,
                statusText.decl, solveMeta.decl, historyCount.decl, solutionCount.decl
            ],
            derived: [isWonExpr.decl],
            bindings: [
                .text(bindingID: "tq-val-moves", expr: moves.node),
                .text(bindingID: "tq-val-manhattan", expr: manhattan.node),
                .text(bindingID: "tq-val-disorder", expr: disorder.node),
                .text(bindingID: "tq-val-inversions", expr: inversions.node),
                .text(bindingID: "tq-status-text", expr: statusText.node),
                .text(bindingID: "tq-solve-meta", expr: solveMeta.node),
                .text(bindingID: "tq-history-count", expr: historyCount.node),
                .text(bindingID: "tq-solution-count", expr: solutionCount.node),
                .classToggle(bindingID: "tq-status-pill", token: TaquinTheme.tqStatusWon, when: isWonExpr.node)
            ]
        )
    }
}

@main
struct TaquinSite: Site {
    var configuration: SiteConfiguration {
        SiteConfiguration(
            title: "Taquin — al & WebAssembly",
            summary:
                "Pure WebAssembly Taquin sliding puzzle compiled from formally verified al, built with Esperluette and Ampersand.",
            host: "g-cqd.github.io",
            baseURL: "https://g-cqd.github.io/Taquin/al",
            locales: [.english],
            styleSheet: ThemeStyleSheet.base + TaquinTheme.styleSheet
        ) {
            $0.hosting = .githubPages
            $0.cssOptimization = CSSOptimizationOptions(
                pruneUnusedRules: false,
                pruneUnusedVariables: false,
                factorDeclarations: true,
                bundling: .inlineOnly,
                compactClasses: false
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
                // Compile the real tree-shaken Ampersand reactive ES module directly from `TaquinSignals.liveIR`!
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
            title: "Taquin — al & WebAssembly",
            description:
                "Pure WebAssembly Taquin puzzle compiled from formally verified al, built with Esperluette and Ampersand."
        )
    }

    var body: some View {
        SiteShell(stickyHeader: true) {
            a(href: "./", classes: .class(TaquinTheme.tqBrand)) {
                "Taquin"
                span("al · wasm", classes: .class(TaquinTheme.tqBrandTag))
            }
            nav(classes: .class(TaquinTheme.tqNav)) {
                a(href: "../", classes: .class(TaquinTheme.tqNavLink)) { "← Classic JS" }
            }
            .ariaLabel("Switch version")
        } content: {
            section(classes: .class(TaquinTheme.tqHero)) {
                p("Esperluette · Ampersand · al WebAssembly", classes: .class(TaquinTheme.tqEyebrow))
                h1("Taquin, compiled from al to 10 KB WebAssembly.")
                p(
                    "Every board generation, Manhattan distance, inversion parity check, and optimal IDA* solution runs natively in WebAssembly compiled from formally verified al — wired with Esperluette and Ampersand reactive signals.",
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
                            div(classes: .class(TaquinTheme.tqSeg), .role(.group)) {
                                button(
                                    id: "tq-w3",
                                    classes: [TaquinTheme.tqSegBtn, TaquinTheme.tqSegActive],
                                    .type("button")
                                ) { "3×3" }
                                button(id: "tq-w4", classes: .class(TaquinTheme.tqSegBtn), .type("button")) { "4×4" }
                            }
                            .ariaLabel("Grid size")
                        }

                        div(
                            id: "tq-board",
                            classes: [TaquinTheme.tqBoard, TaquinTheme.tqBoardW3],
                            .role(.group)
                        ) {}
                        .ariaLabel("Taquin sliding puzzle")

                        div(classes: .class(TaquinTheme.tqControls)) {
                            button(
                                id: "tq-btn-new",
                                classes: [ThemeClasses.button, ThemeClasses.buttonPrimary],
                                .type("button")
                            ) { "New Board" }
                            button(id: "tq-btn-solve", classes: .class(ThemeClasses.button), .type("button")) {
                                "Solve (IDA*)"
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

            SiteLedgerSection(id: "timelines", title: "Steps") {
                div(classes: .class(TaquinTheme.tqTimelines)) {
                    div(classes: .class(TaquinTheme.tqTimelineCard)) {
                        div(classes: .class(TaquinTheme.tqTimelineHead)) {
                            span("Your Moves", classes: .class(TaquinTheme.tqTimelineTitle))
                            LiveText(
                                TaquinSignals.historyCount,
                                id: "tq-history-count",
                                classes: [TaquinTheme.tqTimelineCount]
                            )
                        }
                        div(id: "tq-history-list", classes: .class(TaquinTheme.tqTimelineList)) {
                            span("Use arrow keys, swipe, or click a tile.", classes: .class(TaquinTheme.tqEmptyNote))
                        }
                    }

                    div(classes: .class(TaquinTheme.tqTimelineCard)) {
                        div(classes: .class(TaquinTheme.tqTimelineHead)) {
                            span("Optimal Path (IDA*)", classes: .class(TaquinTheme.tqTimelineTitle))
                            LiveText(
                                TaquinSignals.solutionCount,
                                id: "tq-solution-count",
                                classes: [TaquinTheme.tqTimelineCount]
                            )
                        }
                        div(id: "tq-solution-list", classes: .class(TaquinTheme.tqTimelineList)) {
                            span(
                                "Click Solve (IDA*) to compute every optimal step with live M / D / I metrics.",
                                classes: .class(TaquinTheme.tqEmptyNote)
                            )
                        }
                    }
                }
            }

            SiteLedgerSection(id: "stack", title: "Stack") {
                div(classes: .class(TaquinTheme.tqSpecList)) {
                    specRow("Engine", "al (pure generic Taquin<W: BoardWidth>) → 10 KB wasm32")
                    specRow("Verification", "FormalSAT bit-precise proofs (overflow, shifts, bounds)")
                    specRow("Solver", "Optimal IDA* (incremental Manhattan + Linear Conflict)")
                    specRow("UI & Reactivity", "Esperluette + Ampersand tree-shaken signal kernel")
                }
            }

            footer(classes: .class(TaquinTheme.tqFooter)) {
                span("Taquin · Pure WebAssembly edition")
                a(href: "../", classes: .class(TaquinTheme.tqNavLink)) { "← Switch to Classic JS" }
            }

            rawHTML(
                "<script type=\"module\" src=\"taquin-app.js\"></script>",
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
                span(title)
                span(value, classes: .class(TaquinTheme.tqTelemetry))
            }
        }
    }
}
