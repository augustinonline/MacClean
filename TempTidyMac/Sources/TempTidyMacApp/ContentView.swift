import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var viewModel: CleanerViewModel
    @State private var selectedTab: AppTab
    @State private var confettiTrigger = 0

    init(initialTab: AppTab = .dashboard) {
        _selectedTab = State(initialValue: initialTab)
    }

    var body: some View {
        ZStack {
            AnimatedGradientBackground()
                .ignoresSafeArea()

            VStack(spacing: 14) {
                TopHeader(selectedTab: $selectedTab)

                Group {
                    switch selectedTab {
                    case .dashboard:
                        DashboardView()
                    case .duplicates:
                        DuplicatesView()
                    case .largeFiles:
                        LargeFilesView()
                    case .smartClean:
                        SmartCleanView()
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.985)))
                .animation(.spring(response: 0.42, dampingFraction: 0.86), value: selectedTab)

                BottomActionBar()
            }
            .padding(18)

            ConfettiOverlay(trigger: confettiTrigger)
                .allowsHitTesting(false)
        }
        .onChange(of: viewModel.cleanupPulse) { newValue in
            confettiTrigger = newValue
        }
        .onAppear {
            if viewModel.result.totalSavingsCandidate == 0 {
                viewModel.runScan()
            }
        }
    }
}

private struct TopHeader: View {
    @EnvironmentObject private var viewModel: CleanerViewModel
    @Binding var selectedTab: AppTab

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Aurora Cleaner")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                Text("AI-assisted cleanup for temp files, duplicates, developer waste, and digital archaeology.")
                    .foregroundStyle(.secondary)

                Text(viewModel.animatedSavingsText)
                    .font(.system(size: 32, weight: .black, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(colors: [.purple, .pink, .blue, .green], startPoint: .leading, endPoint: .trailing)
                    )
                    .monospacedDigit()
                    .animation(.spring(response: 0.5, dampingFraction: 0.85), value: viewModel.animatedSavingsText)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 10) {
                TabStrip(selectedTab: $selectedTab)
                HStack(spacing: 8) {
                    if viewModel.isScanning {
                        ProgressView()
                            .controlSize(.small)
                    }
                    Text(viewModel.statusMessage)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(LinearGradient(colors: [.purple.opacity(0.6), .pink.opacity(0.6), .blue.opacity(0.6), .green.opacity(0.6)], startPoint: .leading, endPoint: .trailing), lineWidth: 1.2)
        )
    }
}

private struct TabStrip: View {
    @Binding var selectedTab: AppTab

    var body: some View {
        HStack(spacing: 8) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.84)) {
                        selectedTab = tab
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: tab.symbol)
                        Text(tab.rawValue)
                    }
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        tabBackground(isSelected: selectedTab == tab),
                        in: Capsule()
                    )
                    .foregroundStyle(selectedTab == tab ? .white : .primary)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func tabBackground(isSelected: Bool) -> AnyShapeStyle {
        if isSelected {
            return AnyShapeStyle(LinearGradient(colors: [.purple.opacity(0.85), .pink.opacity(0.85)], startPoint: .leading, endPoint: .trailing))
        }
        return AnyShapeStyle(LinearGradient(colors: [.white.opacity(0.3), .white.opacity(0.1)], startPoint: .leading, endPoint: .trailing))
    }
}

private struct DashboardView: View {
    @EnvironmentObject private var viewModel: CleanerViewModel

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 12) {
                StatsGrid()
                QuickWinsPanel()
            }
            .frame(maxWidth: .infinity)

            VStack(spacing: 12) {
                DeveloperPanel()
                ScanControlPanel()
            }
            .frame(width: 320)
        }
    }
}

private struct StatsGrid: View {
    @EnvironmentObject private var viewModel: CleanerViewModel

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(Array(viewModel.dashboardStats.enumerated()), id: \.offset) { _, stat in
                HoverCard {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(stat.0)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text(stat.1)
                                .font(.title3.weight(.heavy))
                                .monospacedDigit()
                        }
                        Spacer()
                        Image(systemName: stat.2)
                            .font(.title2)
                            .foregroundStyle(.white)
                            .padding(12)
                            .background(
                                LinearGradient(colors: [.purple, .pink, .blue], startPoint: .topLeading, endPoint: .bottomTrailing),
                                in: RoundedRectangle(cornerRadius: 12)
                            )
                    }
                    .padding(14)
                }
            }
        }
    }
}

private struct QuickWinsPanel: View {
    @EnvironmentObject private var viewModel: CleanerViewModel

    var body: some View {
        HoverCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Quick Wins")
                    .font(.title3.weight(.bold))

                ForEach(viewModel.quickWins) { win in
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(win.title)
                                .font(.headline)
                            Text(win.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("~\(win.estimatedSpace.prettySize) in \(win.estimatedSeconds)s • AI score \(win.aiScore)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.pink)
                        }
                        Spacer()
                        Button("Apply") {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                                viewModel.applyQuickWin(win)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.purple)
                    }
                    .padding(10)
                    .background(LinearGradient(colors: [.purple.opacity(0.16), .pink.opacity(0.08)], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding(14)
        }
    }
}

private struct DeveloperPanel: View {
    @EnvironmentObject private var viewModel: CleanerViewModel

    var body: some View {
        HoverCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Developer-Specific Cleaning")
                    .font(.headline.weight(.bold))
                Text("Detects `node_modules`, build artifacts, and Xcode DerivedData files.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("\(viewModel.result.developerFiles.count) artifacts • \(viewModel.result.developerFiles.reduce(0) { $0 + $1.size }.prettySize)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.blue)
                Button("Select Developer Artifacts") {
                    viewModel.selectedPaths.formUnion(viewModel.result.developerFiles.prefix(260).map(\.path))
                }
                .buttonStyle(.bordered)
            }
            .padding(14)
        }
    }
}

private struct ScanControlPanel: View {
    @EnvironmentObject private var viewModel: CleanerViewModel

    var body: some View {
        HoverCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Quick Actions")
                    .font(.headline.weight(.bold))
                Button("Run Full Scan") {
                    viewModel.runScan()
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)

                Button("Clear Selection") {
                    viewModel.clearSelection()
                }
                .buttonStyle(.bordered)

                Text("Selected: \(viewModel.selectedPaths.count) files")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(14)
        }
    }
}

private struct DuplicatesView: View {
    @EnvironmentObject private var viewModel: CleanerViewModel

    var body: some View {
        HoverCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Duplicate Detection")
                    .font(.title3.weight(.bold))
                Text("Expandable groups with smart keeper selection and recovery estimates.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(viewModel.result.duplicateGroups) { group in
                            DisclosureGroup {
                                VStack(alignment: .leading, spacing: 6) {
                                    if let keeper = group.keeper {
                                        Text("Keep: \(keeper.fileName)")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(.green)
                                    }
                                    ForEach(group.duplicatesOnly) { item in
                                        SelectableFileRow(item: item)
                                    }
                                }
                                .padding(.top, 6)
                            } label: {
                                HStack {
                                    Text("\(group.items.count) copies")
                                        .font(.headline)
                                    Spacer()
                                    Text(group.potentialSavings.prettySize)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(.pink)
                                    Button("Select") {
                                        viewModel.selectDuplicateGroup(group)
                                    }
                                    .buttonStyle(.bordered)
                                }
                            }
                            .padding(10)
                            .background(LinearGradient(colors: [.blue.opacity(0.15), .purple.opacity(0.08)], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
            }
            .padding(14)
        }
    }
}

private struct LargeFilesView: View {
    @EnvironmentObject private var viewModel: CleanerViewModel

    var body: some View {
        HoverCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Large Files")
                        .font(.title3.weight(.bold))
                    Spacer()
                    Text("Threshold: \(Int(viewModel.largeFileThresholdMB)) MB")
                        .font(.subheadline.weight(.semibold))
                }

                Slider(value: $viewModel.largeFileThresholdMB, in: 50...1024, step: 10)
                    .tint(.blue)
                    .animation(.spring(response: 0.4, dampingFraction: 0.82), value: viewModel.largeFileThresholdMB)

                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(viewModel.filteredLargeFiles.prefix(400)) { item in
                            SelectableFileRow(item: item)
                        }
                    }
                }
            }
            .padding(14)
        }
    }
}

private struct SmartCleanView: View {
    @EnvironmentObject private var viewModel: CleanerViewModel

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 10) {
                ForEach(viewModel.smartBuckets) { bucket in
                    HoverCard {
                        HStack {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(bucket.category.rawValue)
                                    .font(.headline)
                                Text(bucket.category.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text("\(bucket.files.count) files • \(bucket.totalSize.prettySize)")
                                    .font(.subheadline.weight(.semibold))
                            }
                            Spacer()
                            Button("Select") {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.84)) {
                                    viewModel.selectSmartCategory(bucket.category)
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.blue)
                        }
                        .padding(12)
                    }
                }
            }
            .frame(width: 360)

            HoverCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Smart Category Files")
                        .font(.title3.weight(.bold))
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(viewModel.result.oldScreenshots.prefix(120)) { SelectableFileRow(item: $0) }
                            ForEach(viewModel.result.staleDownloads.prefix(120)) { SelectableFileRow(item: $0) }
                            ForEach(viewModel.result.desktopClutter.prefix(120)) { SelectableFileRow(item: $0) }
                            ForEach(viewModel.result.archaeologyFiles.prefix(120)) { SelectableFileRow(item: $0) }
                        }
                    }
                }
                .padding(14)
            }
        }
    }
}

private struct SelectableFileRow: View {
    @EnvironmentObject private var viewModel: CleanerViewModel
    let item: FileItem

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                viewModel.toggleSelection(path: item.path)
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: viewModel.selectedPaths.contains(item.path) ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(viewModel.selectedPaths.contains(item.path) ? .green : .secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.fileName)
                        .lineLimit(1)
                        .font(.subheadline.weight(.semibold))
                    Text(item.path)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Text(item.size.prettySize)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.pink)
            }
            .padding(10)
            .background(LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.2)], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }
}

private struct BottomActionBar: View {
    @EnvironmentObject private var viewModel: CleanerViewModel
    @State private var showReview = false
    @State private var reviewPaths: Set<String> = []

    var body: some View {
        HStack {
            Text("Selected: \(viewModel.selectedPaths.count) files • \(viewModel.selectedBytes.prettySize)")
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .animation(.spring(response: 0.35, dampingFraction: 0.82), value: viewModel.selectedBytes)
            Spacer()
            Button("Review & Remove") {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) {
                    reviewPaths = viewModel.selectedPaths
                    showReview = true
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .disabled(viewModel.selectedPaths.isEmpty)
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .sheet(isPresented: $showReview) {
            RemovalReviewSheet(
                selectedPaths: $reviewPaths,
                files: viewModel.selectedFileItems,
                onRemove: { chosenPaths in
                    viewModel.remove(paths: chosenPaths)
                    showReview = false
                }
            )
        }
    }
}

private struct RemovalReviewSheet: View {
    @Binding var selectedPaths: Set<String>
    let files: [FileItem]
    let onRemove: (Set<String>) -> Void
    @Environment(\.dismiss) private var dismiss

    private var visibleFiles: [FileItem] {
        files.filter { selectedPaths.contains($0.path) }
    }

    private var selectedBytes: Int64 {
        visibleFiles.reduce(0) { $0 + $1.size }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Review Files Before Removal")
                .font(.title2.weight(.bold))
            Text("Select exactly which files to move to Trash.")
                .foregroundStyle(.secondary)

            HStack {
                Button("Select All") {
                    selectedPaths = Set(files.map(\.path))
                }
                .buttonStyle(.bordered)
                Button("Select None") {
                    selectedPaths.removeAll()
                }
                .buttonStyle(.bordered)
                Spacer()
                Text("\(visibleFiles.count) files • \(selectedBytes.prettySize)")
                    .font(.subheadline.weight(.semibold))
            }

            List {
                ForEach(files) { item in
                    Toggle(isOn: Binding(
                        get: { selectedPaths.contains(item.path) },
                        set: { isOn in
                            if isOn {
                                selectedPaths.insert(item.path)
                            } else {
                                selectedPaths.remove(item.path)
                            }
                        }
                    )) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.fileName)
                                    .font(.subheadline.weight(.semibold))
                                Text(item.path)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Text(item.size.prettySize)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.pink)
                        }
                    }
                    .toggleStyle(.checkbox)
                }
            }

            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.bordered)

                Spacer()

                Button("Move Selected to Trash") {
                    onRemove(selectedPaths)
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .disabled(selectedPaths.isEmpty)
            }
        }
        .padding(18)
        .frame(minWidth: 760, minHeight: 520)
    }
}

private struct HoverCard<Content: View>: View {
    @State private var hovering = false
    let content: () -> Content

    var body: some View {
        content()
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .scaleEffect(hovering ? 1.01 : 1)
            .shadow(color: .black.opacity(hovering ? 0.16 : 0.08), radius: hovering ? 16 : 8, y: hovering ? 8 : 4)
            .onHover { inside in
                withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                    hovering = inside
                }
            }
    }
}

private struct AnimatedGradientBackground: View {
    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let x = 0.5 + 0.35 * sin(t * 0.25)
            let y = 0.5 + 0.35 * cos(t * 0.2)

            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.28, green: 0.18, blue: 0.56),
                        Color(red: 0.80, green: 0.22, blue: 0.62),
                        Color(red: 0.20, green: 0.44, blue: 0.92),
                        Color(red: 0.10, green: 0.64, blue: 0.42)
                    ],
                    startPoint: UnitPoint(x: x, y: 0),
                    endPoint: UnitPoint(x: 1 - x, y: 1)
                )
                .hueRotation(.degrees(t.truncatingRemainder(dividingBy: 30)))

                Circle()
                    .fill(Color.white.opacity(0.12))
                    .frame(width: 500, height: 500)
                    .offset(x: CGFloat((x - 0.5) * 320), y: CGFloat((y - 0.5) * 240))
                    .blur(radius: 20)

                Circle()
                    .fill(Color.white.opacity(0.09))
                    .frame(width: 380, height: 380)
                    .offset(x: CGFloat((0.5 - x) * 280), y: CGFloat((0.5 - y) * 220))
                    .blur(radius: 16)
            }
        }
    }
}

private struct ConfettiOverlay: View {
    let trigger: Int
    @State private var particles: [ConfettiParticle] = []
    @State private var animate = false

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                ForEach(particles) { particle in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(particle.color)
                        .frame(width: 8, height: 14)
                        .rotationEffect(.degrees(animate ? particle.rotation : 0))
                        .position(
                            x: particle.x * proxy.size.width,
                            y: animate ? proxy.size.height + 80 : -40
                        )
                        .opacity(animate ? 0 : 1)
                        .animation(
                            .easeIn(duration: particle.duration)
                                .delay(particle.delay),
                            value: animate
                        )
                }

                if animate {
                    Text("Cleanup Complete")
                        .font(.system(size: 34, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 26)
                        .padding(.vertical, 12)
                        .background(LinearGradient(colors: [.green.opacity(0.9), .blue.opacity(0.8)], startPoint: .leading, endPoint: .trailing), in: Capsule())
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .onChange(of: trigger) { newValue in
                guard newValue > 0 else { return }
                fire()
            }
        }
    }

    private func fire() {
        particles = (0..<80).map { _ in
            ConfettiParticle(
                x: Double.random(in: 0.05...0.95),
                color: [.pink, .purple, .blue, .green, .yellow].randomElement() ?? .pink,
                delay: Double.random(in: 0...0.35),
                duration: Double.random(in: 1.2...2.0),
                rotation: Double.random(in: -280...280)
            )
        }

        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            animate = false
            animate = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
            withAnimation(.easeOut(duration: 0.2)) {
                animate = false
            }
            particles.removeAll()
        }
    }
}

private struct ConfettiParticle: Identifiable {
    let id = UUID()
    let x: Double
    let color: Color
    let delay: Double
    let duration: Double
    let rotation: Double
}
