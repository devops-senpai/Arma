import SwiftUI

// MARK: - Types

/// The looks a Space's Crest Studio can put back. The Forge keeps one, and
/// shares it with the step pages it opens on a phone, so a drag on any page is
/// one change to undo and Undo on any page steps back through the same past.
struct BrowserCrestForgeHistory {
    // MARK: - Static Variables

    static let limit = 40

    // MARK: - Variables

    private var looks: [SpaceBranding] = []
    /// The look a drag started from; the drag ends as one change from it.
    private(set) var editingStart: SpaceBranding?
    /// The look Undo put back, which is not itself a change to remember.
    private var restoredLook: SpaceBranding?

    var canUndo: Bool { !looks.isEmpty }

    // MARK: - Mutators

    /// Remembers the look a change replaced, unless a drag is still running
    /// or the change is Undo putting a look back.
    mutating func noteChange(from previous: SpaceBranding, to current: SpaceBranding) {
        if let restored = restoredLook {
            restoredLook = nil
            if current == restored { return }
        }
        guard editingStart == nil else { return }
        remember(previous)
    }

    /// Marks a drag's start or end over `current`: one change to undo,
    /// however many samples the drag sent.
    mutating func setEditing(_ editing: Bool, over current: SpaceBranding) {
        if editing {
            if editingStart == nil { editingStart = current }
        } else if let start = editingStart {
            editingStart = nil
            if start != current { remember(start) }
        }
    }

    /// Takes the look to put back, if there is one.
    mutating func undo() -> SpaceBranding? {
        guard let previous = looks.popLast() else { return nil }
        restoredLook = previous
        return previous
    }

    private mutating func remember(_ previous: SpaceBranding) {
        looks.append(previous)
        if looks.count > Self.limit { looks.removeFirst() }
    }
}

/// A Space's appearance: its crest or icon on the Space's own sidebar field,
/// beside the Space's Background and Accent, then palettes to take in one
/// tap, then its icon, a crest started from a house or a plain symbol or
/// emoji. More Customization holds the
/// rest: the sidebar's pattern and finish, and the parts of the crest.
struct BrowserCrestForge: View {
    @Binding var branding: SpaceBranding
    @Binding var symbol: String
    /// The part of the crest More Customization shows.
    @Binding var step: BrowserCrestStudioStep
    /// The Space's name, for a page that doesn't already let a person edit it.
    var name: Binding<String>? = nil
    /// Whether More Customization lists the crest's parts, each opening on a
    /// page of its own, in place of the step bar: a phone has no room for six
    /// segments.
    var listsSteps = false
    /// Whether this is the whole page rather than one part's own page.
    var showsStepBar = true
    /// The Forge's history, on one of the step pages it opens; the Forge
    /// itself keeps its own.
    var sharedHistory: Binding<BrowserCrestForgeHistory>? = nil

    @State private var initialAppearance: SpaceBranding?
    @State private var ownHistory = BrowserCrestForgeHistory()
    @State private var showsMore = false
    @Environment(\.browserSpaceThemeFiles) var themeFiles
    /// The theme the Forge edits in place of a Space, when it edits one.
    @Environment(\.browserThemeForgeSubject) var themeSubject
    /// Why the last theme file could not be written or read, until the next try.
    @State var themeFileProblem: String?

    private var history: Binding<BrowserCrestForgeHistory> { sharedHistory ?? $ownHistory }

    private var editingStart: SpaceBranding? { history.wrappedValue.editingStart }

    private var context: BrowserCrestStudioContext {
        BrowserCrestStudioContext(
            branding: $branding,
            defaults: branding.startingLook ?? initialAppearance ?? branding,
            previewBranding: editingStart)
    }

    private var isCrest: Bool { branding.iconStyle == .layeredCrest }

    var body: some View {
        BrowserSettingsPane(.spaces) {
            if showsStepBar {
                page
            } else {
                stepSections
            }
        }
        #if os(iOS)
            .modifier(
                BrowserCrestForgeStepPages(isEnabled: listsSteps) { step in
                    BrowserCrestForge(
                        branding: $branding, symbol: $symbol, step: .constant(step), showsStepBar: false,
                        sharedHistory: history
                    )
                    .navigationTitle(Text(step.title))
                    .navigationBarTitleDisplayMode(.inline)
                })
        #endif
        #if os(macOS)
            .environment(\.browserSettingsColumnWidth, BrowserCrestForgeMetrics.columnWidth)
        #endif
        .environment(
            \.crestStudioEditingChanged,
            BrowserCrestStudioEditingAction { editing in
                // A drag is one change to undo, and the galleries keep their
                // compositions while it runs.
                history.wrappedValue.setEditing(editing, over: branding)
            }
        )
        .onAppear { if initialAppearance == nil { initialAppearance = branding } }
        .onChange(of: branding) { previous, current in
            // The Forge sees its step pages' changes through the shared
            // binding, so it alone remembers them.
            guard sharedHistory == nil else { return }
            history.wrappedValue.noteChange(from: previous, to: current)
        }
        .accessibilityIdentifier("space-customization-controls")
    }

    // MARK: - Page

    /// The page: a Space's palettes under its stage, its icon, and More
    /// Customization; a theme, which has no icon, shows what it carries at
    /// once.
    @ViewBuilder private var page: some View {
        Section {
            BrowserSpacePalettePicker(branding: $branding)
        } header: {
            stageHeader
        }
        if offersIcon {
            Section {
                BrowserSpaceIconPicker(branding: $branding, symbol: $symbol)
            } header: {
                CrestSettingsSectionHeading(title: "Icon")
            }
            BrowserMoreCustomizationHeader(isExpanded: $showsMore)
        }
        if showsMore || !offersIcon {
            sidebarSections
            if isCrest && offersIcon {
                crestSections
            }
            otherSections
        }
    }

    /// More Customization's name, after the way back to the Appearance page.
    private var moreHeading: some View {
        HStack(spacing: 6) {
            Button {
                withAnimation(CrestMotion.surface.unlessReducingMotion(reduceMotion)) { showsMore = false }
            } label: {
                Label("Appearance", systemImage: "chevron.backward")
                    .font(.body.weight(.semibold))
            }
            .buttonStyle(CrestChromeButtonStyle())
            .labelStyle(.iconOnly)
            .help(Text("Appearance"))
            .accessibilityLabel(Text("Back to Appearance"))
            .accessibilityIdentifier("more-customization-back")
            Text("More Customization")
                .font(CrestTypography.display(20))
                .foregroundStyle(.primary)
                .accessibilityAddTraits(.isHeader)
        }
    }

    /// The stage heads the page's first section, outside the grouped boxes,
    /// so the crest sits on the Space's field alone.
    var stageHeader: some View {
        BrowserCrestForgeStage(
            branding: $branding, symbol: symbol, showsCrestColors: offersIcon && (showsMore || !showsStepBar),
            name: name, canUndo: history.wrappedValue.canUndo, shuffle: shuffle, undo: undo,
            openStep: { opened in
                step = opened
                showsMore = true
            }
        )
        .textCase(nil)
        .padding(.bottom, CrestSpacing.extraSmall)
    }

    // MARK: - Sidebar

    @ViewBuilder private var sidebarSections: some View {
        Section {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 80), spacing: CrestSpacing.small)], spacing: CrestSpacing.small
            ) {
                ForEach(SpaceBannerPattern.all, id: \.self) { pattern in
                    patternChoice(pattern)
                }
            }
            .padding(.vertical, CrestSpacing.extraSmall)
            .accessibilityIdentifier("space-sidebar-patterns")
        } header: {
            CrestSettingsSectionHeading(title: "Sidebar")
        }
        Section {
            ForEach(BrowserCrestStudioLookSlider.all, id: \.number) { slider in
                BrowserCrestStudioSlider(
                    title: slider.title, value: context.number(slider), readout: slider.readout)
            }
            textColor
            BrowserCrestStudioSidebarTextColors(context: context)
        }
        BrowserCrestForgeThemeSidebarSections(context: context)
    }

    private func patternChoice(_ pattern: SpaceBannerPattern) -> some View {
        let isWorn =
            branding.themeMode == .gradient
            ? pattern == .solid : branding.bannerPattern == pattern
        let wearing = SpaceLookEdit.bannerPatternEdit(BannerPatternEdit(pattern: pattern))
        return BrowserCrestStudioChoice(title: pattern.title, selected: isWorn) {
            branding = branding.edited(by: wearing)
        } artwork: {
            BrowserSpaceBannerBackground(look: context.preview { $0 = $0.edited(by: wearing) }.painted)
                .frame(width: 56, height: 48)
                .clipShape(.rect(cornerRadius: CrestRadius.compact))
        }
    }

    private var textColor: some View {
        let text = context.setting(\.textColorMode)
        return CrestSettingRow("Text", setting: text.resettable("Text")) {
            Picker("Text", selection: text.binding) {
                ForEach(SpaceTextColorMode.all, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            #if os(macOS)
                .fixedSize()
            #endif
        }
    }

    // MARK: - Crest

    @ViewBuilder private var crestSections: some View {
        if listsSteps {
            Section {
                ForEach(BrowserCrestStudioStep.all) { step in
                    NavigationLink(value: step) {
                        LabeledContent {
                            Text(step.summary(branding))
                        } label: {
                            Label {
                                Text(step.title)
                            } icon: {
                                Image(systemName: step.symbol)
                            }
                        }
                    }
                    .accessibilityIdentifier("space-forge-step-\(step.name)")
                }
                spaceColorsRow
            } header: {
                CrestSettingsSectionHeading(title: "Crest")
            }
        } else {
            stepSections
            Section { spaceColorsRow }
        }
    }

    /// Gives a crest with colors of its own the Space's back.
    @ViewBuilder private var spaceColorsRow: some View {
        if !branding.choices.crestFollowsSpace {
            LabeledContent("The crest has colors of its own.") {
                Button("Use Space Colors") {
                    branding = branding.edited(by: .followSpaceColorsEdit(FollowSpaceColorsEdit()))
                }
            }
        }
    }

    /// The part of the crest chosen, under the crest's heading and step bar,
    /// or on its own page under the stage.
    @ViewBuilder private var stepSections: some View {
        switch step.kind {
        case .shape:
            crestGallery(\.backplate, CrestBackplate.offered)
        case .field:
            crestGallery(\.fieldDivision, CrestFieldDivision.offered)
        case .band:
            crestGallery(\.ordinary, CrestOrdinary.offered)
        case .emblem:
            Section {
                BrowserCrestStudioEmblem(context: context)
            } header: {
                stepHeader
            }
        case .border:
            crestGallery(\.trim, CrestTrim.offered)
        case .finish:
            finishGallery
        }
    }

    private var stepHeader: some View {
        Group {
            if showsStepBar {
                VStack(alignment: .leading, spacing: 10) {
                    CrestSettingsSectionHeading(title: "Crest")
                    BrowserPlatformCrestForgeStepBar(step: $step, disabledSteps: [])
                }
            } else {
                stageHeader
            }
        }
        .textCase(nil)
    }

    private var finishGallery: some View {
        gallery(BrowserCrestFinishChoice.all, id: \.self) { choice in
            BrowserCrestStudioChoice(title: choice.title, selected: choice.isWorn(by: branding.crest)) {
                context.branding.editorUpdate {
                    $0.crest = choice.applying(to: $0.crest)
                    $0.hasCustomAppearance = true
                }
            } artwork: {
                crest(context.preview { $0.crest = choice.applying(to: $0.crest) })
            }
        }
    }

    private func crestGallery<Option: Hashable & BrowserSpaceHeraldicTerm>(
        _ path: WritableKeyPath<SpaceCrest, Option>, _ offered: [Option]
    ) -> some View {
        let value = context.crest(path)
        // A crest wearing a part no longer offered keeps it among the choices.
        let options = offered.contains(value.wrappedValue) ? offered : offered + [value.wrappedValue]
        return gallery(options, id: \.self) { option in
            BrowserCrestStudioChoice(title: option.title, selected: option == value.wrappedValue) {
                value.binding.wrappedValue = option
            } artwork: {
                crest(context.preview { $0.crest[keyPath: path] = option })
            }
        }
    }

    private func gallery<Item, ID: Hashable, Tile: View>(
        _ items: [Item], id: KeyPath<Item, ID>, @ViewBuilder tile: @escaping (Item) -> Tile
    ) -> some View {
        Section {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 80), spacing: CrestSpacing.small)], spacing: CrestSpacing.small
            ) {
                ForEach(items, id: id) { item in tile(item) }
            }
            .padding(.vertical, CrestSpacing.extraSmall)
            .accessibilityIdentifier("space-forge-gallery")
        } header: {
            stepHeader
        }
    }

    private func crest(_ look: SpaceBranding) -> some View {
        BrowserSpaceCrestIcon(look: look.painted, size: BrowserCrestForgeMetrics.tileCrestSize, rasterizesLayers: false)
            .equatable()
    }

    // MARK: - History

    private func undo() {
        guard let previous = history.wrappedValue.undo() else { return }
        branding = previous
    }

    /// A new crest and colors from the parts More Customization offers.
    private func shuffle() {
        branding = Self.shuffled(branding)
    }

    // MARK: - Looks

    /// A new crest and colors, every part chosen afresh from the ones More
    /// Customization offers: a dark tincture for the Background, a light one
    /// for the Accent, sometimes running on into the colors the harmony adds,
    /// and the crest in the Space's colors.
    static func shuffled(_ branding: SpaceBranding) -> SpaceBranding {
        let tinctures = Tincture.all.map(\.color)
        guard let dark = tinctures.filter({ $0.luminance < 0.3 }).randomElement(),
            let light = tinctures.filter({ $0.luminance > 0.42 }).randomElement()
        else { return branding }
        let chance = { (odds: Double) in Double.random(in: 0..<1) < odds }
        let run = { (color: BrandColor) in
            chance(0.5)
                ? ColorFill(
                    colors: [color, CrestColorHarmony.run(beside: color)[0]], kind: .linear,
                    degrees: Double(Int.random(in: 0..<8) * 45))
                : ColorFill(colors: [color], kind: .linear, degrees: 0)
        }

        var look = branding
        look.iconStyle = .layeredCrest
        var crest = look.crest
        crest.backplate = CrestBackplate.offered.randomElement() ?? .shield
        crest.fieldDivision = chance(0.5) ? .plain : CrestFieldDivision.offered.filter { $0 != .plain }.randomElement()!
        crest.ordinary = chance(0.5) ? .none : CrestOrdinary.offered.filter { $0 != .none }.randomElement()!
        crest.symbol = CrestSymbol.selectable.randomElement() ?? .dragon
        crest.charge = nil
        crest.chargeLayout = chance(0.75) ? .single : [.paired, .trio].randomElement()!
        crest.trim = CrestTrim.offered.randomElement() ?? .none
        crest = (BrowserCrestFinishChoice.all.randomElement() ?? .shadow).applying(to: crest)
        look.crest = crest
        look = look.edited(by: .followSpaceColorsEdit(FollowSpaceColorsEdit()))
            .edited(by: .bannerPatternEdit(BannerPatternEdit(pattern: .solid)))
            .edited(by: .wellFillEdit(WellFillEdit(well: .background, fill: run(dark))))
            .edited(by: .wellFillEdit(WellFillEdit(well: .accent, fill: run(light))))
        look.hasCustomAppearance = true
        return look.normalized()
    }
}

#if os(iOS)
    /// Opens a listed part on a page of its own, where More Customization
    /// lists the crest's parts.
    private struct BrowserCrestForgeStepPages<Page: View>: ViewModifier {
        let isEnabled: Bool
        @ViewBuilder let page: (BrowserCrestStudioStep) -> Page

        func body(content: Content) -> some View {
            if isEnabled {
                content.navigationDestination(for: BrowserCrestStudioStep.self, destination: page)
            } else {
                content
            }
        }
    }
#endif
