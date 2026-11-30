import RealityKit
import UIKit

@MainActor
enum ICURoomLighting {
    static func install(in room: Entity) {
        // Diffuse daylight reflected by the ceiling and walls in full immersion.
        let bounce = UIGraphicsImageRenderer(size: CGSize(width: 128, height: 64)).image { context in
            let colors = [UIColor(white: 0.90, alpha: 1).cgColor,
                          UIColor(white: 0.72, alpha: 1).cgColor,
                          UIColor(white: 0.45, alpha: 1).cgColor]
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                         colors: colors as CFArray, locations: [0, 0.5, 1]) {
                context.cgContext.drawLinearGradient(gradient, start: .zero,
                                                     end: CGPoint(x: 0, y: 64), options: [])
            }
        }
        if let image = bounce.cgImage, let resource = try? EnvironmentResource(equirectangular: image) {
            let source = Entity()
            source.components.set(ImageBasedLightComponent(source: .single(resource), intensityExponent: 0.5))
            room.addChild(source)
            room.components.set(ImageBasedLightReceiverComponent(imageBasedLight: source))
        }

        // The fittings' meshes carry their offsets in local centimeters. Mount the
        // lights on the meter-scale room so their attenuation radii stay in meters.
        func light(fixture: String, from: SIMD3<Float>, toward: SIMD3<Float>,
                   color: UIColor, lumens: Float, castsShadow: Bool = false) {
            guard let fitting = room.findEntity(named: fixture) else { return }
            let spot = Entity()
            spot.name = "\(fixture) illumination"
            spot.components.set(SpotLightComponent(
                color: color, intensity: lumens, innerAngleInDegrees: 38,
                outerAngleInDegrees: 75, attenuationRadius: 7
            ))
            if castsShadow {
                spot.components.set(SpotLightComponent.Shadow())
            }
            room.addChild(spot)
            spot.look(at: room.convert(position: toward, from: fitting),
                      from: room.convert(position: from, from: fitting), relativeTo: room)
        }

        light(fixture: "CeilingLight", from: [0, 282, 145], toward: [0, 70, 80],
              color: UIColor(red: 1, green: 0.985, blue: 0.96, alpha: 1),
              lumens: 1_800, castsShadow: true)
        light(fixture: "LightFitting", from: [-10, 221, -155], toward: [8, 80, -65],
              color: UIColor(red: 1, green: 0.975, blue: 0.94, alpha: 1), lumens: 650)
        light(fixture: "Blinds", from: [286, 190, 96], toward: [0, 95, 30],
              color: UIColor(red: 0.92, green: 0.965, blue: 1, alpha: 1), lumens: 1_100)
    }
}
