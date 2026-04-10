//
//  DropZoneView.swift
//  severance
//
//  Drop zone for audio files
//

import SwiftUI
import UniformTypeIdentifiers

struct DropZoneView: View {
    @ObservedObject var audioProcessor: AudioProcessor
    @State private var isTargeted = false
    
    private var modelURL: URL? {
        let url = Bundle.main.url(forResource: "ny58-met-fragmentary-colossal-head-of-a-youth-favourite-10-cut-2-repaired", withExtension: "stl")
        if url == nil {
            NSLog("❌ [DropZone] Could not find 3D model in bundle")
            // Try to list what's in Resources
            if let resourcePath = Bundle.main.resourcePath {
                NSLog("📁 [DropZone] Resource path: \(resourcePath)")
            }
        } else {
            NSLog("✅ [DropZone] Found 3D model at: \(url!.path)")
        }
        return url
    }
    
    var body: some View {
        ZStack {
            if let inputFile = audioProcessor.inputFile {
                ZStack {
                    // 3D model as background that spins when processing
                    if let url = modelURL {
                        SceneKitView(modelURL: url, isAnimating: audioProcessor.isProcessing)
                    }
                    
                    // Content overlay
                    VStack(spacing: 12) {
                        Spacer()
                        
                        Text(inputFile.lastPathComponent)
                            .font(.headline)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        
                        if audioProcessor.isProcessing {
                            VStack(spacing: 8) {
                                ProgressView(value: audioProcessor.progress)
                                    .progressViewStyle(.linear)
                                    .frame(width: 200)
                                
                                Text(audioProcessor.statusMessage)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        if let error = audioProcessor.error {
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.red)
                                .padding()
                        }
                        
                        Spacer()
                    }
                }
            } else {
                ZStack {
                    // 3D model as background in idle state
                    if let url = modelURL {
                        SceneKitView(modelURL: url, isAnimating: false)
                    }
                    
                    // Content overlay
                    VStack(spacing: 16) {
                        Spacer()
                        
                        Text("Drop an audio file here")
                            .font(.title2)
                            .foregroundColor(isTargeted ? .blue : .primary)
                        
                        Text("Supports MP3, WAV, FLAC, and more")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                    }
                    
                    // Border overlay
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(
                            isTargeted ? Color.blue : Color.gray.opacity(0.3),
                            style: StrokeStyle(lineWidth: 2, dash: [10])
                        )
                        .padding(20)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .controlBackgroundColor))
        .onDrop(of: [.audio, .fileURL], isTargeted: $isTargeted) { providers in
            handleDrop(providers: providers)
        }
    }
    
    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        NSLog("🎯 [DropZone] File dropped, processing...")
        guard let provider = providers.first else {
            NSLog("❌ [DropZone] No provider found")
            return false
        }
        
        // Log available types
        NSLog("📋 [DropZone] Available types: \(provider.registeredTypeIdentifiers)")
        
        // Try multiple type identifiers in order of preference
        let typeIdentifiers = [
            "public.file-url",
            "public.url",
            UTType.fileURL.identifier,
            UTType.url.identifier,
            "public.audio",
            UTType.audio.identifier
        ]
        
        for typeId in typeIdentifiers {
            if provider.hasItemConformingToTypeIdentifier(typeId) {
                NSLog("✅ [DropZone] Found matching type: \(typeId)")
                provider.loadItem(forTypeIdentifier: typeId, options: nil) { item, error in
                    if let error = error {
                        NSLog("❌ [DropZone] Error loading \(typeId): \(error.localizedDescription)")
                        return
                    }
                    
                    // Try different ways to extract URL
                    if let url = item as? URL {
                        NSLog("✅ [DropZone] Got URL directly: \(url.path)")
                        NSLog("🔄 [DropZone] Dispatching to main thread...")
                        DispatchQueue.main.async {
                            NSLog("🎬 [DropZone] On main thread, calling processAudioFile...")
                            self.audioProcessor.processAudioFile(url)
                        }
                    } else if let data = item as? Data {
                        if let url = URL(dataRepresentation: data, relativeTo: nil) {
                            NSLog("✅ [DropZone] Got URL from data: \(url.path)")
                            DispatchQueue.main.async {
                                self.audioProcessor.processAudioFile(url)
                            }
                        } else if let urlString = String(data: data, encoding: .utf8),
                                  let url = URL(string: urlString) {
                            NSLog("✅ [DropZone] Got URL from string: \(url.path)")
                            DispatchQueue.main.async {
                                self.audioProcessor.processAudioFile(url)
                            }
                        } else {
                            NSLog("❌ [DropZone] Could not convert data to URL")
                        }
                    } else {
                        NSLog("❌ [DropZone] Unknown item type: \(type(of: item))")
                    }
                }
                return true
            }
        }
        
        NSLog("❌ [DropZone] No matching type found")
        return false
    }
}
