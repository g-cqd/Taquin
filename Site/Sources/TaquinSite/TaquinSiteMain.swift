internal import Esperluette
internal import Foundation

@main
struct TaquinSite: Site {
    var configuration: SiteConfiguration {
        SiteConfiguration(
            title: "Taquin — al & WebAssembly",
            summary:
                "Pure WebAssembly Taquin sliding puzzle compiled from formally verified al, built with Esperluette and Ampersand reactive signals.",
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
                let dst = URL(fileURLWithPath: ctx.outputDirectory).appendingPathComponent("taquin-app.js")
                try Data(TaquinWasmClient.moduleJS.utf8).write(to: dst)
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
                "Pure WebAssembly Taquin puzzle compiled from formally verified al, styled with Esperluette Swiss Ledger."
        )
    }

    var body: some View {
        SiteShell(stickyHeader: true) {
            a(href: "./", classes: .class(TaquinTheme.tqBrand)) {
                "Taquin"
                span("al · wasm", classes: .class(TaquinTheme.tqBrandTag))
            }
            nav(classes: .class(TaquinTheme.tqNav)) {
                a(href: "../", classes: .class(TaquinTheme.tqPill)) { "← Classic JS" }
            }
            .ariaLabel("Switch version")
        } content: {
            section(classes: .class(TaquinTheme.tqHero)) {
                p("Esperluette · Ampersand · al WebAssembly", classes: .class(TaquinTheme.tqEyebrow))
                h1("Taquin, compiled from al to 10 KB WebAssembly.")
                p(
                    "Every board generation, Manhattan distance, inversion parity check, and optimal IDA* solution runs natively in WebAssembly compiled from formally verified al — with Ampersand reactive signals and zero JavaScript solver code.",
                    classes: .class(TaquinTheme.tqLede)
                )
            }

            SiteLedgerSection(id: "puzzle", title: "Puzzle") {
                div(classes: .class(TaquinTheme.tqWorkspace)) {
                    div(classes: .class(TaquinTheme.tqBoardCard)) {
                        div(classes: .class(TaquinTheme.tqBoardHead)) {
                            span(id: "tq-status-pill", classes: .class(TaquinTheme.tqStatus)) {
                                span("Loading al WASM…", id: "tq-status-text")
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
                            span("Initializing verified WebAssembly engine…", id: "tq-solve-meta")
                        }
                    }

                    div(classes: .class(TaquinTheme.tqMetrics)) {
                        metricCard(label: "Moves", valueID: "tq-val-moves")
                        metricCard(label: "Manhattan", valueID: "tq-val-manhattan")
                        metricCard(label: "Disorder", valueID: "tq-val-disorder")
                        metricCard(label: "Inversions", valueID: "tq-val-inversions")
                    }
                }
            }

            SiteLedgerSection(id: "solution", title: "Optimal Path") {
                div(id: "tq-solution-list", classes: .class(TaquinTheme.tqMoveStrip)) {
                    span(
                        "Click Solve to run optimal IDA* in al WebAssembly.",
                        classes: .class(TaquinTheme.tqEmptyNote)
                    )
                }
            }

            SiteLedgerSection(id: "history", title: "Move History") {
                div(id: "tq-history-list", classes: .class(TaquinTheme.tqMoveStrip)) {
                    span(
                        "No moves yet. Use arrow keys, swipe, or click a tile.",
                        classes: .class(TaquinTheme.tqEmptyNote)
                    )
                }
            }

            SiteLedgerSection(id: "stack", title: "Stack") {
                div(classes: .class(TaquinTheme.tqSpecList)) {
                    specRow("Engine", "al (pure generic Taquin<W: BoardWidth>) → 10 KB wasm32")
                    specRow("Verification", "FormalSAT bit-precise proofs (overflow, shifts, bounds)")
                    specRow("Solver", "Optimal IDA* (incremental Manhattan + Linear Conflict)")
                    specRow("UI & Reactivity", "Esperluette Swiss Ledger + Ampersand reactive signals")
                }
            }

            footer(classes: .class(TaquinTheme.tqFooter)) {
                span("Taquin · Pure WebAssembly edition")
                a(href: "../", classes: .class(TaquinTheme.tqPill)) { "Switch to Classic JS" }
            }

            rawHTML(
                "<script type=\"module\" src=\"taquin-app.js\"></script>",
                markdownFallback: ""
            )
        }
    }

    private func metricCard(label: String, valueID: String) -> HTMLFlow {
        HTMLFlow {
            div(classes: .class(TaquinTheme.tqMetric)) {
                span(label, classes: .class(TaquinTheme.tqMetricLabel))
                strong("0", id: valueID, classes: .class(TaquinTheme.tqMetricValue))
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
