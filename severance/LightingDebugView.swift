//
//  LightingDebugView.swift
//  severance
//
//  Temporary debug view with lighting controls
//

import SwiftUI

struct LightingDebugView: View {
    var modelURL: URL
    var isAnimating: Bool
    
    @State private var lightX: Double = 0
    @State private var lightY: Double = 100
    @State private var lightZ: Double = 200
    @State private var lightIntensity: Double = 1000
    
    var body: some View {
        VStack(spacing: 0) {
            // 3D View
            Text("Use sliders below to adjust lighting")
                .padding(8)
                .background(Color.yellow.opacity(0.3))
            
            SceneKitView(modelURL: modelURL, isAnimating: isAnimating)

            // Controls
            VStack(spacing: 8) {
                Text("Light Position & Intensity")
                    .font(.headline)
                
                HStack {
                    Text("X:")
                        .frame(width: 20)
                    Text("\(Int(lightX))")
                        .frame(width: 50, alignment: .trailing)
                    Slider(value: $lightX, in: -300...300)
                }
                
                HStack {
                    Text("Y:")
                        .frame(width: 20)
                    Text("\(Int(lightY))")
                        .frame(width: 50, alignment: .trailing)
                    Slider(value: $lightY, in: -300...300)
                }
                
                HStack {
                    Text("Z:")
                        .frame(width: 20)
                    Text("\(Int(lightZ))")
                        .frame(width: 50, alignment: .trailing)
                    Slider(value: $lightZ, in: -300...300)
                }
                
                HStack {
                    Text("Int:")
                        .frame(width: 20)
                    Text("\(Int(lightIntensity))")
                        .frame(width: 50, alignment: .trailing)
                    Slider(value: $lightIntensity, in: 0...3000)
                }
                
                Text("Current: x=\(Int(lightX)), y=\(Int(lightY)), z=\(Int(lightZ)), intensity=\(Int(lightIntensity))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color(nsColor: .controlBackgroundColor))
        }
    }
}
