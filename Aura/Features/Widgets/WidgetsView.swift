import SwiftUI

struct WidgetsView: View {
    @Environment(LibraryStore.self) private var store
    @State private var section = 0
    @State private var editing: WidgetDesign?
    @State private var guide: GuidesView.Topic?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    Picker("Section", selection: $section) { Text("Gallery").tag(0); Text("My Designs").tag(1) }.pickerStyle(.segmented).padding(.horizontal, Space.screen)
                    CapabilityBanner().padding(.horizontal, Space.screen)
                    if section == 0 { gallery } else { mine }
                    VStack(spacing: 10) {
                        PrimaryButton(title: "How to add widgets", symbol: "questionmark.circle", prominent: false) { guide = .widgets }
                        NavigationLink { LiveActivityView() } label: {
                            Label("Live Activities & Dynamic Island (experimental)", systemImage: "circle.hexagongrid.fill").font(.ui(.subheadline, weight: .semibold)).frame(maxWidth: .infinity, minHeight: 48)
                                .background(Color.surface(.dark).opacity(0.6), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }.buttonStyle(ScaleButtonStyle()).foregroundStyle(.primary)
                    }.padding(.horizontal, Space.screen)
                }.padding(.vertical, Space.s)
            }
            .background(AuraBackdrop())
            .navigationTitle("Widgets")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button { editing = WidgetDesign.make(kind: .digitalClock, preset: .midnightBlack, name: "New Widget") } label: { Image(systemName: "plus.circle.fill").font(.title3) }.accessibilityLabel("New widget design").accessibilityIdentifier("widgets.add") } }
            .navigationDestination(item: $editing) { WidgetEditorView(initial: $0) }
            .sheet(item: $guide) { GuidesView(topic: $0) }
        }
    }

    private var gallery: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 200), spacing: Space.m, alignment: .top)], spacing: Space.l) {
            ForEach(BuiltInContent.widgetShowcase) { d in
                Button { var c = d; c.id = UUID().uuidString; c.isBuiltIn = false; editing = c } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        FittedWidgetPreview(design: d, family: .small, width: 156)
                        HStack(spacing: 6) { Image(systemName: d.kind.symbol).foregroundStyle(.secondary); Text(d.kind.title).font(.ui(.subheadline, weight: .semibold)) }
                        if d.kind.isInteractive { Text("Interactive").font(.ui(.caption2, weight: .bold)).padding(.horizontal, 6).padding(.vertical, 2).background(Color.auraAccent.opacity(0.25), in: Capsule()) }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }.buttonStyle(ScaleButtonStyle()).foregroundStyle(.primary)
            }
        }.padding(.horizontal, Space.screen)
    }

    @ViewBuilder private var mine: some View {
        if store.userWidgets.isEmpty {
            EmptyStateView(symbol: "square.dashed", title: "No saved designs", message: "Design a widget from the gallery and save it here.", actionTitle: "Browse gallery") { section = 0 }
        } else {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 200), spacing: Space.m, alignment: .top)], spacing: Space.l) {
                ForEach(store.userWidgets) { d in
                    Button { editing = d } label: {
                        VStack(alignment: .leading, spacing: 8) { FittedWidgetPreview(design: d, family: .small, width: 156); Text(d.name).font(.ui(.subheadline, weight: .semibold)).lineLimit(1) }.frame(maxWidth: .infinity, alignment: .leading)
                    }.buttonStyle(ScaleButtonStyle()).foregroundStyle(.primary)
                    .contextMenu {
                        Button { var c = d; c.id = UUID().uuidString; c.name += " Copy"; store.saveWidget(c) } label: { Label("Duplicate", systemImage: "plus.square.on.square") }
                        Button(role: .destructive) { store.deleteWidget(id: d.id) } label: { Label("Delete", systemImage: "trash") }
                    }
                }
            }.padding(.horizontal, Space.screen)
        }
    }
}

struct CapabilityBanner: View {
    var body: some View {
        let shared = SharedStore.isSharedAvailable
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: shared ? "checkmark.seal.fill" : "sparkles")
                .foregroundStyle(shared ? .green : Color.auraAccent)
                .font(.title3)
                .frame(width: 28, alignment: .center)
            VStack(alignment: .leading, spacing: 4) {
                Text(shared ? "Designs sync to your widgets" : "Customize widgets on the Home Screen")
                    .font(.ui(.subheadline, weight: .semibold))
                Text(shared
                     ? "Saved designs and photos appear under Edit Widget › Saved Design."
                     : "Long-press a widget › Edit Widget to match colors, fonts and content. Sharing designs with widgets needs an App Group (paid team).")
                    .font(.ui(.footnote)).foregroundStyle(.secondary)
            }
        }
        .padding(Space.l).frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.tile, style: .continuous).strokeBorder(.white.opacity(0.12), lineWidth: 0.75))
        .accessibilityElement(children: .combine)
    }
}
