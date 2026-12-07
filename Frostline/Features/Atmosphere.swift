import SpriteKit
import SwiftUI

final class AtmosphereScene: SKScene {
    private static let softTexture: SKTexture = {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 64, height: 64)).image { r in
            let colors =
                [
                    UIColor.white.cgColor, UIColor.white.withAlphaComponent(0.35).cgColor,
                    UIColor.white.withAlphaComponent(0).cgColor,
                ] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.3, 1]) {
                r.cgContext.drawRadialGradient(
                    gradient, startCenter: CGPoint(x: 32, y: 32), startRadius: 0, endCenter: CGPoint(x: 32, y: 32), endRadius: 32,
                    options: [])
            }
        }
        return SKTexture(image: image)
    }()
    func apply(game: Expedition, intensity: Double, still: Bool) {
        removeAllChildren()
        size = CGSize(width: 420, height: 220)
        scaleMode = .resizeFill
        backgroundColor = .clear
        guard intensity > 0 else { return }
        if game.wind.level >= 1 {
            let mist = SKSpriteNode(texture: Self.softTexture, color: .white, size: CGSize(width: 500, height: 88))
            mist.alpha = CGFloat(0.05 + Double(game.wind.level) * 0.024) * intensity
            mist.position = CGPoint(x: size.width * 0.52, y: size.height * 0.52)
            addChild(mist)
            if !still {
                mist.run(.repeatForever(.sequence([.moveBy(x: 36, y: 3, duration: 7), .moveBy(x: -36, y: -3, duration: 7)])))
            }
        }
        if game.camp.burning(game.time) {
            let glow = SKSpriteNode(texture: Self.softTexture, color: UIColor(Color.orange), size: CGSize(width: 95, height: 65))
            glow.colorBlendFactor = 1
            glow.blendMode = .add
            glow.alpha = 0.52
            glow.position = CGPoint(x: size.width * 0.67, y: size.height * 0.23)
            addChild(glow)
            if !still {
                glow.run(.repeatForever(.sequence([.scale(to: 1.13, duration: 0.43), .scale(to: 0.91, duration: 0.37)])))
            }
        }
        guard !still else { return }
        let snow = SKEmitterNode()
        snow.particleTexture = Self.softTexture
        snow.particleBirthRate = CGFloat(Double(2 + game.wind.level * 8) * intensity)
        snow.particleLifetime = 4
        snow.particleLifetimeRange = 1
        snow.particleScale = 0.032
        snow.particleScaleRange = 0.026
        snow.particleAlpha = 0.76
        snow.particleAlphaRange = 0.28
        snow.position = CGPoint(x: size.width * 0.4, y: size.height + 8)
        snow.particlePositionRange = CGVector(dx: size.width * 1.6, dy: 14)
        snow.emissionAngle = -.pi / 2 + CGFloat(game.wind.level) * 0.13
        snow.emissionAngleRange = 0.28
        snow.particleSpeed = 65 + CGFloat(game.wind.level) * 5
        snow.particleSpeedRange = 20
        snow.advanceSimulationTime(4)
        addChild(snow)
    }
}

struct WeatherVeil: View {
    @EnvironmentObject var vm: FieldStore
    @Environment(\.accessibilityReduceMotion) var reduce
    let g: Expedition
    @State private var scene = AtmosphereScene()
    var body: some View {
        SpriteView(scene: scene, preferredFramesPerSecond: 20, options: [.allowsTransparency])
            .allowsHitTesting(false).accessibilityHidden(true)
            .onAppear { draw() }.onChange(of: g) { _ in draw() }.onChange(of: reduce) { _ in draw() }
            .onChange(of: vm.settings.intensity) { _ in draw() }.onChange(of: vm.settings.reduced) { _ in draw() }
    }
    func draw() { scene.apply(game: g, intensity: vm.settings.intensity, still: reduce || vm.settings.reduced) }
}
