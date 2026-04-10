//
//  SceneKitDebugView.swift
//  severance
//
//  Debug view with lighting controls
//

import SwiftUI

struct SceneKitDebugView: View {
    var modelURL: URL
    var isAnimating: Bool
    
    @State private var lightX: Double = 0
    @State private var lightY: Double = 100
    @State private var lightZ: Double = 200
    @State private var lightIntensity: Double = 1000
    
    var body: some View {
        VStack(spacing: 0) {
            // 3D View
            SceneKitViewWithControls(
                modelURL: modelURL,
                isAnimating: isAnimating,
                lightX: $lightX,
                lightY: $lightY,
                lightZ: $lightZ,
                lightIntensity: $lightIntensity
            )
            
            // Controls
            VStack(spacing: 12) {
                Text("Light Controls")
                    .font(.headline)

                HStack {
                    Text("X: \(Int(lightX))")
                        .frame(width: 80, alignment: .leading)
                    Slider(value: $lightX, in: -300...300)
                }
                
                HStack {
                    Text("Y: \(Int(lightY))")
                        .frame(width: 80, alignment: .leading)
                    Slider(value: $lightY, in: -300...300)
                }
                
                HStack {
                    Text("Z: \(Int(lightZ))")
                        .frame(width: 80, alignment: .leading)
                    Slider(value: $lightZ, in: -300...300)
                }
                
                HStack {
                    Text("Intensity: \(Int(lightIntensity))")
                        .frame(width: 80, alignment: .leading)
                    Slider(value: $lightIntensity, in: 0...3000)
                }
                
                Button("Reset") {
                    lightX = 0
                    lightY = 100
                    lightZ = 200
                    lightIntensity = 1000
                }
            }
            .padding()
            .background(Color(nsColor: .controlBackgroundColor))
        }
    }
}

struct SceneKitViewWithControls: NSViewRepresentable {
    var modelURL: URL
    var isAnimating: Bool
    @Binding var lightX: Double
    @Binding var lightY: Double
    @Binding var lightZ: Double
    @Binding var lightIntensity: Double
    
    func makeNSView(context: Context) -> SCNView {
        let sceneView = SCNView()
        sceneView.allowsCameraControl = false
        sceneView.autoenablesDefaultLighting = false
        sceneView.backgroundColor = .clear
        
        let scene = SCNScene()
        sceneView.scene = scene
        
        // Add backdrop
        let backdropPlane = SCNPlane(width: 1000, height: 1000)
        backdropPlane.firstMaterial?.diffuse.contents = NSColor.white
        backdropPlane.firstMaterial?.lightingModel = .lambert
        let backdropNode = SCNNode(geometry: backdropPlane)
        backdropNode.position = SCNVector3(x: 0, y: 0, z: -100)
        scene.rootNode.addChildNode(backdropNode)
        
        // Load model
        if let modelNode = loadSTLModel(from: modelURL) {
            scene.rootNode.addChildNode(modelNode)
            context.coordinator.modelNode = modelNode
        }
        
        // Setup camera
        let cameraNode = SCNNode()
        cameraNode.camera = SCNCamera()
        cameraNode.camera?.zNear = 0.1
        cameraNode.camera?.zFar = 1000
        cameraNode.position = SCNVector3(x: 0, y: 0, z: 300)
        scene.rootNode.addChildNode(cameraNode)
        
        // Setup light
        let lightNode = SCNNode()
        lightNode.light = SCNLight()
        lightNode.light?.type = .omni
        scene.rootNode.addChildNode(lightNode)
        context.coordinator.lightNode = lightNode
        
        // Setup ambient light
        let ambientLightNode = SCNNode()
        ambientLightNode.light = SCNLight()
        ambientLightNode.light?.type = .ambient
        ambientLightNode.light?.color = NSColor(white: 0.4, alpha: 1.0)
        ambientLightNode.light?.intensity = 1000
        scene.rootNode.addChildNode(ambientLightNode)
        
        return sceneView
    }
    
    func updateNSView(_ sceneView: SCNView, context: Context) {
        // Update light position and intensity
        context.coordinator.lightNode?.position = SCNVector3(
            x: Float(lightX),
            y: Float(lightY),
            z: Float(lightZ)
        )
        context.coordinator.lightNode?.light?.intensity = CGFloat(lightIntensity)
        
        // Update animation
        if isAnimating {
            context.coordinator.startRotation()
        } else {
            context.coordinator.stopRotation()
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }
    
    private func loadSTLModel(from url: URL) -> SCNNode? {
        let asset = MDLAsset(url: url)
        guard asset.count > 0 else { return nil }
        
        let geometryNode = SCNNode()
        for index in 0..<asset.count {
            guard let mdlMesh = asset.object(at: index) as? MDLMesh else { continue }
            let geometry = SCNGeometry(mdlMesh: mdlMesh)
            let node = SCNNode(geometry: geometry)
            geometryNode.addChildNode(node)
        }
        
        let (minBounds, maxBounds) = geometryNode.boundingBox
        let width = maxBounds.x - minBounds.x
        let height = maxBounds.y - minBounds.y
        let depth = maxBounds.z - minBounds.z
        let maxDimension = max(width, max(height, depth))
        
        let centerX = (minBounds.x + maxBounds.x) / 2
        let centerY = (minBounds.y + maxBounds.y) / 2
        let centerZ = (minBounds.z + maxBounds.z) / 2
        geometryNode.position = SCNVector3(x: -centerX, y: -centerY, z: -centerZ)
        
        for child in geometryNode.childNodes {
            child.geometry?.firstMaterial?.diffuse.contents = NSColor(white: 0.8, alpha: 1.0)
            child.geometry?.firstMaterial?.specular.contents = NSColor(white: 0.5, alpha: 1.0)
        }
        
        let modelNode = SCNNode()
        modelNode.addChildNode(geometryNode)
        modelNode.eulerAngles = SCNVector3(x: -.pi / 2, y: 0, z: 0)
        
        let scale = 150.0 / maxDimension
        modelNode.scale = SCNVector3(scale, scale, scale)
        
        return modelNode
    }
    
    class Coordinator {
        var modelNode: SCNNode?
        var lightNode: SCNNode?
        
        func startRotation() {
            guard let node = modelNode, node.action(forKey: "rotation") == nil else { return }
            let rotation = SCNAction.repeatForever(
                SCNAction.rotateBy(x: 0, y: CGFloat.pi * 2, z: 0, duration: 3.0)
            )
            node.runAction(rotation, forKey: "rotation")
        }
        
        func stopRotation() {
            modelNode?.removeAction(forKey: "rotation")
        }
    }
}
