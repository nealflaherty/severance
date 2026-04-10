//
//  AudioProcessor.swift
//  severance
//
//  Handles demucs processing using DemucsMLX (native Swift + Metal)
//

import Foundation
import Combine
import DemucsMLX
import MLX

class AudioProcessor: ObservableObject {
    @Published var isProcessing = false
    @Published var progress: Double = 0.0
    @Published var statusMessage = ""
    @Published var inputFile: URL?
    @Published var stems: [Stem] = []
    @Published var error: String?
    
    private let cacheDirectory: URL
    private let separator = Separator()
    
    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        cacheDirectory = appSupport.appendingPathComponent("severance/cached_stems")
        try? FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        loadCachedStems()
    }
    
    // MARK: - Model loading
    
    /// Load the HTDemucs model from a SafeTensors file.
    func loadModel(from modelPath: URL) -> Bool {
        guard FileManager.default.fileExists(atPath: modelPath.path) else {
            NSLog("❌ [AudioProcessor] Model file not found: \(modelPath.path)")
            return false
        }
        
        NSLog("📦 [AudioProcessor] Loading weights from \(modelPath.path)...")
        do {
            try separator.loadModel(from: modelPath)
        } catch {
            NSLog("❌ [AudioProcessor] \(error.localizedDescription)")
            return false
        }
        
        NSLog("✅ [AudioProcessor] Model loaded successfully")
        return true
    }
    
    var isModelLoaded: Bool { separator.isLoaded }

    // MARK: - Processing
    
    func processAudioFile(_ url: URL) {
        guard !isProcessing else { return }
        guard separator.isLoaded else {
            self.error = "Model not loaded"
            return
        }
        
        NSLog("🎵 [AudioProcessor] Processing: \(url.lastPathComponent)")
        
        isProcessing = true
        inputFile = url
        stems = []
        error = nil
        statusMessage = "Loading audio..."
        progress = 0.0
        
        Task.detached(priority: .userInitiated) { [weak self] in
            guard let self = self else { return }
            await self.runSeparation(inputFile: url)
        }
    }
    
    private func runSeparation(inputFile: URL) async {
        await MainActor.run {
            self.statusMessage = "Separating stems..."
            self.progress = 0.05
        }
        
        // Yield to let the UI update before the heavy computation
        try? await Task.sleep(nanoseconds: 50_000_000) // 50ms
        
        // Run separation via Separator facade
        NSLog("🚀 [AudioProcessor] Running MLX separation...")
        let result: SeparationResult
        do {
            result = try separator.separate(file: inputFile, progress: { [weak self] pct, msg in
                DispatchQueue.main.async {
                    self?.progress = Double(pct)
                    self?.statusMessage = msg
                }
            })
        } catch {
            await MainActor.run {
                self.error = error.localizedDescription
                self.isProcessing = false
            }
            return
        }
        NSLog("✅ [AudioProcessor] Separation complete")
        
        await MainActor.run {
            self.statusMessage = "Saving stems..."
            self.progress = 0.95
        }
        
        // Save stems to temp directory
        let outputDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("demucs_output_\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)
        
        var foundStems: [Stem] = []
        
        for stem in result.stems {
            let stemURL = outputDir.appendingPathComponent("\(stem.name).wav")
            if AudioIO.save(stemURL, audio: stem.audio, sampleRate: 44100) {
                foundStems.append(Stem(name: stem.name, url: stemURL))
                NSLog("✅ [AudioProcessor] Saved stem: \(stem.name)")
            } else {
                NSLog("⚠️ [AudioProcessor] Failed to save stem: \(stem.name)")
            }
        }
        
        let finalStems = foundStems
        
        await MainActor.run {
            self.stems = finalStems
            self.statusMessage = "Complete!"
            self.progress = 1.0
            self.isProcessing = false
            self.cacheStems()
        }
        
        NSLog("🏁 [AudioProcessor] All done — \(finalStems.count) stems")
    }
    
    // MARK: - Caching
    
    private func loadCachedStems() {
        let stemNames = ["vocals", "drums", "bass", "other"]
        var cachedStems: [Stem] = []
        
        for name in stemNames {
            let url = cacheDirectory.appendingPathComponent("\(name).wav")
            if FileManager.default.fileExists(atPath: url.path) {
                cachedStems.append(Stem(name: name, url: url))
                NSLog("📦 [AudioProcessor] Loaded cached stem: \(name)")
            }
        }
        
        if !cachedStems.isEmpty {
            self.stems = cachedStems
            NSLog("✅ [AudioProcessor] Loaded \(cachedStems.count) cached stems")
        }
    }
    
    private func cacheStems() {
        for stem in stems {
            let cachedURL = cacheDirectory.appendingPathComponent("\(stem.name).wav")
            try? FileManager.default.removeItem(at: cachedURL)
            try? FileManager.default.copyItem(at: stem.url, to: cachedURL)
        }
    }
}

struct Stem: Identifiable, Equatable {
    let id = UUID()
    let name: String
    let url: URL
    
    static func == (lhs: Stem, rhs: Stem) -> Bool {
        lhs.name == rhs.name && lhs.url == rhs.url
    }
}
