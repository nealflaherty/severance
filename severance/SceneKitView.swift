//
//  SceneKitView.swift
//  severance
//
//  SceneKit wrapper for displaying 3D models
//

import SwiftUI
import SceneKit
import ModelIO
import SceneKit.ModelIO

struct SceneKitView: NSViewRepresentable {
    var modelURL: URL
    var isAnimating: Bool
    @State private var lightX: Float = 0
    @State private var lightY: Float = 100
    @State private var lightZ: Float = 200
    @State private var lightIntensity: CGFloat = 1000
    
    func makeNSView(context: Context) -> SCNView {
        NSLog("🎨 [SceneKitView] makeNSView called with modelURL: \(modelURL.path)")
        
        let sceneView = SCNView()
        sceneView.allowsCameraControl = true
        sceneView.autoenablesDefaultLighting = false
        sceneView.backgroundColor = .clear
        
        // Create scene
        let scene = SCNScene()
        sceneView.scene = scene
        
        // Add a backdrop plane
        let backdropPlane = SCNPlane(width: 1000, height: 1000)
        backdropPlane.firstMaterial?.diffuse.contents = NSColor(white: 0.1, alpha: 1.0)
        backdropPlane.firstMaterial?.lightingModel = .constant
        let backdropNode = SCNNode(geometry: backdropPlane)
        backdropNode.position = SCNVector3(x: 0, y: 0, z: -100)
        scene.rootNode.addChildNode(backdropNode)
        
        // Load STL model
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

        // Setup lighting - two colored key lights (magenta left, cyan right)
        let magentaLight = SCNNode()
        magentaLight.light = SCNLight()
        magentaLight.light?.type = .omni
        magentaLight.light?.color = NSColor(red: 1.0, green: 0.2, blue: 1.0, alpha: 1.0)
        magentaLight.light?.intensity = 50000
        magentaLight.position = SCNVector3(x: -100, y: 100, z: 150)
        scene.rootNode.addChildNode(magentaLight)
        
        let cyanLight = SCNNode()
        cyanLight.light = SCNLight()
        cyanLight.light?.type = .omni
        cyanLight.light?.color = NSColor(red: 0.2, green: 1.0, blue: 1.0, alpha: 1.0)
        cyanLight.light?.intensity = 50000
        cyanLight.position = SCNVector3(x: 100, y: 100, z: 150)
        scene.rootNode.addChildNode(cyanLight)
        
        
        NSLog("💡 [SceneKitView] Magenta light position: x=\(magentaLight.position.x), y=\(magentaLight.position.y), z=\(magentaLight.position.z)")
        NSLog("💡 [SceneKitView] Cyan light position: x=\(cyanLight.position.x), y=\(cyanLight.position.y), z=\(cyanLight.position.z)")
        NSLog("💡 [SceneKitView] Light intensity: \(magentaLight.light?.intensity ?? 0)")
        
        return sceneView
    }
    
    func updateNSView(_ sceneView: SCNView, context: Context) {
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
        NSLog("🔧 [SceneKitView] Attempting to load STL from: \(url.path)")
        
        // Use Model I/O to load STL file
        let asset = MDLAsset(url: url)
        
        guard asset.count > 0 else {
            NSLog("❌ [SceneKitView] MDLAsset has no objects")
            return nil
        }
        
        NSLog("✅ [SceneKitView] MDLAsset loaded with \(asset.count) objects")
        
        // Create a container node for geometry
        let geometryNode = SCNNode()
        
        // Convert each MDL object to SCN geometry
        for index in 0..<asset.count {
            guard let mdlMesh = asset.object(at: index) as? MDLMesh else { continue }
            
            // Create SCNGeometry from MDLMesh
            let geometry = SCNGeometry(mdlMesh: mdlMesh)
            let node = SCNNode(geometry: geometry)
            geometryNode.addChildNode(node)
        }
        
        NSLog("✅ [SceneKitView] Created geometry node with \(geometryNode.childNodes.count) children")
        
        // Get bounding box of the geometry
        let (minBounds, maxBounds) = geometryNode.boundingBox
        let width = maxBounds.x - minBounds.x
        let height = maxBounds.y - minBounds.y
        let depth = maxBounds.z - minBounds.z
        let maxDimension = max(width, max(height, depth))
        
        NSLog("📏 [SceneKitView] Model dimensions: \(width) x \(height) x \(depth), max: \(maxDimension)")
        
        // Calculate center point
        let centerX = (minBounds.x + maxBounds.x) / 2
        let centerY = (minBounds.y + maxBounds.y) / 2
        let centerZ = (minBounds.z + maxBounds.z) / 2
        
        // Move geometry so its center is at origin (this becomes the pivot point)
        geometryNode.position = SCNVector3(x: -centerX, y: -centerY, z: -centerZ)
        
        // Apply material to all child nodes
        for child in geometryNode.childNodes {
            child.geometry?.firstMaterial?.diffuse.contents = NSColor(white: 0.8, alpha: 1.0)
            child.geometry?.firstMaterial?.specular.contents = NSColor(white: 0.5, alpha: 1.0)
        }
        
        // Create parent node that will handle rotation and scaling
        let modelNode = SCNNode()
        modelNode.addChildNode(geometryNode)
        
        // Rotate parent to face camera (rotate -90 degrees around X axis to face up)
        modelNode.eulerAngles = SCNVector3(x: -.pi / 2, y: 0, z: 0)
        
        // Scale the parent node (this scales around the centered pivot)
        let scale = 150.0 / maxDimension
        modelNode.scale = SCNVector3(scale, scale, scale)
        
        NSLog("✅ [SceneKitView] Model loaded and configured successfully")
        
        return modelNode
    }
    
    class Coordinator {
        var modelNode: SCNNode?
        private var rotationAction: SCNAction?
        
        func startRotation() {
            guard let node = modelNode, node.action(forKey: "rotation") == nil else { return }
            
            // Rotate around Y axis (vertical)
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
