//
//  ContentView.swift
//  severance
//
//  Created by Neal Flaherty on 3/10/26.
//

import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var audioProcessor = AudioProcessor()
    @StateObject private var modelDownloader = ModelDownloader()
    @State private var isInitializing = true
    
    var body: some View {
        ZStack {
            // Main content
            HSplitView {
                // Left side - Input
                DropZoneView(audioProcessor: audioProcessor)
                    .frame(minWidth: 300)
                
                // Right side - Output stems
                StemsView(audioProcessor: audioProcessor)
                    .frame(minWidth: 400)
            }
            .frame(minWidth: 800, minHeight: 600)
            .disabled(isInitializing || modelDownloader.isDownloading)
            .blur(radius: (isInitializing || modelDownloader.isDownloading) ? 3 : 0)
            
            // Model download/loading overlay
            if isInitializing || modelDownloader.isDownloading {
                VStack(spacing: 20) {
                    Text("Preparing Demucs")
                        .font(.title)
                    
                    if modelDownloader.isDownloading {
                        ProgressView(value: modelDownloader.downloadProgress) {
                            Text(modelDownloader.statusMessage)
                        }
                        .frame(width: 300)
                        
                        Text(String(format: "%.0f%%", modelDownloader.downloadProgress * 100))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else if isInitializing {
                        ProgressView()
                        Text(modelDownloader.statusMessage.isEmpty ? "Initializing..." : modelDownloader.statusMessage)
                    }
                    
                    if let error = modelDownloader.error {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
                .padding(40)
                .background(Color(NSColor.windowBackgroundColor))
                .cornerRadius(12)
                .shadow(radius: 10)
            }
        }
        .task {
            await initializeModel()
        }
    }
    
    private func initializeModel() async {
        do {
            try await modelDownloader.downloadModelIfNeeded()
            
            // Load model weights into the audio processor
            await MainActor.run {
                modelDownloader.statusMessage = "Loading model..."
            }
            
            let success = audioProcessor.loadModel(from: modelDownloader.modelPath)
            
            await MainActor.run {
                if !success {
                    modelDownloader.error = "Failed to load model weights"
                }
                isInitializing = false
            }
        } catch {
            NSLog("❌ [ContentView] Model download failed: \(error)")
            await MainActor.run {
                modelDownloader.error = "Failed to download model: \(error.localizedDescription)"
                isInitializing = false
            }
        }
    }
}

#Preview {
    ContentView()
}
