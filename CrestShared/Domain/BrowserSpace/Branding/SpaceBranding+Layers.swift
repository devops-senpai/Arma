import Foundation

extension SpaceBranding {
    // MARK: - Actions - Crest layers

    /// The fill `layer` wears, as the core paints the crest.
    func layerFill(of layer: CrestLayer) -> DrawnFill {
        choices.crestLayers[layer.slot].fill
    }

    /// Paints `layer` with `fill`, a color or a gradient, and nothing else.
    mutating func setLayerFill(_ fill: ColorFill, of layer: CrestLayer) {
        self = edited(by: .crestLayerFillEdit(CrestLayerFillEdit(layer: layer, fill: fill)))
    }

    /// A new crest and colors from the parts More Customization offers, as
    /// its Shuffle gives them.
    func shuffled() -> SpaceBranding {
        edited(by: .shuffleEdit(ShuffleEdit(seed: Int(Int32.random(in: 0...Int32.max)))))
    }
}
