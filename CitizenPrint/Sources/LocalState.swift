import Foundation
import Combine
import CoreGraphics

/// Minimal observable boxes used for local view state.
///
/// The app deliberately avoids `@State` (which is a Swift macro in recent SDKs) so it can be
/// compiled with the Command Line Tools toolchain only, without a full Xcode installation.
final class LocalState<Value>: ObservableObject {
    @Published var value: Value

    init(_ value: Value) {
        self.value = value
    }
}

/// Rendering state for `SheetPaperView`.
final class SheetPreviewState: ObservableObject {
    @Published var image: CGImage?
    @Published var renderedKey: String = ""
}
