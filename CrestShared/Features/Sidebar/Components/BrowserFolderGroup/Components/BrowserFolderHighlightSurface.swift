import SwiftUI

extension EnvironmentValues {
    @Entry var folderPreviewShowsHighlight = false
    @Entry var folderBackgroundColor: BrandColor? = nil
}

/// Shared by live folder groups and the inline settings preview.
struct BrowserFolderHighlightSurface: ViewModifier {
    private static let paints = CoreAnswerTable<FolderSurface>(capacity: 256)

    let color: BrandColor
    let intensity: Double
    /// A theme's fill color and opacity in place of `color` and `intensity`'s.
    var highlightColor: BrandColor? = nil
    var highlightOpacity: Double? = nil
    var textColorMode: SpaceTextColorMode = .automatic
    var showsFill = true
    var showsBorders = true
    /// How many folders hold this one. Each steps the surface in by the
    /// container padding and rounds it one padding tighter, concentric with
    /// the folder around it.
    var depth = 0
    /// Whether the surface steps itself in from the sidebar's edges by its
    /// depth, or fills content that already stands in place.
    var insetsSurface = true
    var isSelected = false
    var emphasisOpacity: Double = 0
    /// How far the surface reaches past its content at each edge, as it
    /// does over the room its content makes for a chip carried into it.
    var outset = EdgeInsets()
    /// The surface's corners, where it stands outside the sidebar's nesting,
    /// as a bar's band does; nil rounds it for its depth.
    var cornerRadius: CGFloat?

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.deviceColorScheme) private var deviceColorScheme
    @Environment(\.folderBackgroundColor) private var parentBackgroundColor
    @Environment(\.browserSidebarSelectionGlide) private var selectionGlide

    /// The surface as the core paints it. The tint lies over the material,
    /// which reads in its material color. It tracks whether the windows dim
    /// Space colors, not how far. A theme's highlight color stands in for the
    /// folder's where the Space wears one.
    private var paint: FolderSurfacePaint {
        Self.paints.answer(
            to: FolderSurface(
                color: highlightColor ?? color, behind: parentBackgroundColor, intensity: intensity,
                textMode: textColorMode, dimsSpaceColors: BrowserDeviceAppearanceStore.shared.dimsSpaceColors,
                content: colorScheme.textTone,
                material: SurfaceTone.shownScheme(over: colorScheme, window: deviceColorScheme).textTone,
                reducesTransparency: reduceTransparency, showsFill: showsFill))
    }

    /// The fill's opacity: the theme's own where it names one, else the
    /// core's for the intensity.
    private func fillOpacity(_ paint: FolderSurfacePaint) -> Double {
        dressedFillOpacity(reducingTransparency: reduceTransparency) ?? paint.fillOpacity
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(
            cornerRadius: cornerRadius ?? BrowserSidebarMetrics.layerCornerRadius(depth: depth), style: .continuous)
    }

    func body(content: Content) -> some View {
        let paint = self.paint
        content
            .background {
                if showsFill {
                    CrestSurfaceLayer(shape: shape, tint: (highlightColor ?? color).color.opacity(fillOpacity(paint)))
                        .overlay {
                            if emphasisOpacity > 0 { shape.fill(.primary.opacity(emphasisOpacity)) }
                        }
                        .overlay {
                            if isSelected { shape.fill(CrestColor.hover) }
                        }
                        .overlay {
                            if let selectionGlide {
                                BrowserSidebarSelectionGlideSlice(glide: selectionGlide).clipShape(shape)
                            }
                        }
                        .overlay {
                            if showsBorders {
                                shape.strokeBorder(color.color.opacity(CrestOpacity.folderBorder), lineWidth: 1)
                            }
                        }
                        .padding(.leading, insetsSurface ? BrowserFolderLayout.surfaceLeadingInset(depth: depth) : 0)
                        .padding(.trailing, insetsSurface ? BrowserSidebarMetrics.layerInset : 0)
                        .padding(
                            EdgeInsets(
                                top: -outset.top, leading: -outset.leading, bottom: -outset.bottom,
                                trailing: -outset.trailing)
                        )
                        .allowsHitTesting(false)
                }
            }
            .environment(\.colorScheme, paint.text.colorScheme)
            .environment(\.folderBackgroundColor, paint.composite)
    }
}

extension FolderSurface: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(color)
        hasher.combine(behind)
        hasher.combine(intensity)
        hasher.combine(textMode)
        hasher.combine(dimsSpaceColors)
        hasher.combine(content)
        hasher.combine(material)
        hasher.combine(reducesTransparency)
        hasher.combine(showsFill)
    }
}
