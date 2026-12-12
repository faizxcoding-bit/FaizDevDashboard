import SwiftUI
import AVKit

/// Native Apple AirPlay route picker wrapped for SwiftUI.
public struct AirPlayRoutePickerView: UIViewRepresentable {
    public init() {}

    public func makeUIView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView()
        picker.tintColor = UIColor(ColorTokens.cyanNeon)
        picker.activeTintColor = UIColor(ColorTokens.electricBlue)
        picker.prioritizesVideoDevices = true
        return picker
    }

    public func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}
