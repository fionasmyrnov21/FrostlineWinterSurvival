import UIKit

enum HapticService {
    static func tick(_ enabled: Bool) { if enabled { UIImpactFeedbackGenerator(style: .light).impactOccurred() } }
}
