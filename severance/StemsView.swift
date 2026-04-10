//
//  StemsView.swift
//  severance
//
//  Displays the separated audio stems
//

import SwiftUI
import AVFoundation
import Accelerate

struct StemsView: View {
    @ObservedObject var audioProcessor: AudioProcessor
    @StateObject private var multitrackPlayer = MultitrackPlayer()
    
    var body: some View {
        VStack(spacing: 0) {
            if audioProcessor.stems.isEmpty {
                emptyState
            } else {
                VStack(spacing: 0) {
                    // Global playback controls
                    HStack(spacing: 16) {
                        Button(action: {
                            if multitrackPlayer.isPlaying {
                                multitrackPlayer.pause()
                            } else {
                                multitrackPlayer.play()
                            }
                        }) {
                            Image(systemName: multitrackPlayer.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                                .font(.system(size: 48))
                                .foregroundColor(.blue)
                        }
                        .buttonStyle(.plain)
                        
                        Button(action: {
                            multitrackPlayer.stop()
                        }) {
                            Image(systemName: "stop.circle.fill")
                                .font(.system(size: 48))
                                .foregroundColor(.red)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding()

                    // Transport/Seek control
                    VStack(spacing: 4) {
                        Slider(value: $multitrackPlayer.currentPosition, in: 0...multitrackPlayer.duration) { editing in
                            if !editing {
                                multitrackPlayer.seek(to: multitrackPlayer.currentPosition)
                            }
                        }
                        .padding(.horizontal)
                        
                        HStack {
                            Text(formatTime(multitrackPlayer.currentPosition))
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text(formatTime(multitrackPlayer.duration))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal)
                    }
                    .padding(.bottom)
                    
                    stemsList
                }
                .onAppear {
                    multitrackPlayer.loadStems(audioProcessor.stems)
                }
                .onChange(of: audioProcessor.stems) { newStems in
                    multitrackPlayer.loadStems(newStems)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .controlBackgroundColor))
    }
    
    private func formatTime(_ time: Double) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "waveform")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            Text("Stems will appear here")
                .font(.title2)
                .foregroundColor(.secondary)
            
            Text("Drop an audio file to get started")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    private var stemsList: some View {
        ScrollView {
            VStack(spacing: 16) {
                ForEach(audioProcessor.stems) { stem in
                    StemCard(stem: stem, multitrackPlayer: multitrackPlayer)
                }
            }
            .padding()
        }
    }
}

class MultitrackPlayer: ObservableObject {
    @Published var isPlaying = false
    @Published var mutedStems = Set<String>()
    @Published var soloedStems = Set<String>()
    @Published var currentPosition: Double = 0.0
    @Published var duration: Double = 0.0
    
    private var players: [String: AVAudioPlayer] = [:]
    private var updateTimer: Timer?
    
    init() {
        // Configure audio session for playback
        #if os(macOS)
        // macOS doesn't use AVAudioSession
        #else
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            NSLog("❌ [MultitrackPlayer] Failed to set audio session: \(error)")
        }
        #endif
    }
    
    func loadStems(_ stems: [Stem]) {
        stop()
        players.removeAll()
        
        for stem in stems {
            do {
                let player = try AVAudioPlayer(contentsOf: stem.url)
                player.prepareToPlay()
                player.volume = getVolume(for: stem.name)
                player.enableRate = false
                NSLog("🎵 [MultitrackPlayer] Loaded \(stem.name)")
                NSLog("   - URL: \(stem.url.path)")
                NSLog("   - File exists: \(FileManager.default.fileExists(atPath: stem.url.path))")
                players[stem.name] = player
            } catch {
                NSLog("❌ [MultitrackPlayer] Failed to load \(stem.name): \(error)")
            }
        }
        
        // Set duration from first player
        if let firstPlayer = players.values.first {
            duration = firstPlayer.duration
        }
    }
    
    func play() {
        NSLog("🎬 [MultitrackPlayer] play() called, players count: \(players.count)")
        
        if players.isEmpty {
            NSLog("⚠️ [MultitrackPlayer] No players loaded!")
            return
        }
        
        // Use immediate playback
        for (name, player) in players {
            player.prepareToPlay()
            player.play()
        }
        
        isPlaying = true
        startUpdateTimer()
        NSLog("✅ [MultitrackPlayer] All players started")
    }
    
    func pause() {
        for player in players.values {
            player.pause()
        }
        isPlaying = false
        stopUpdateTimer()
    }
    
    func stop() {
        for player in players.values {
            player.stop()
            player.currentTime = 0
        }
        isPlaying = false
        currentPosition = 0.0
        stopUpdateTimer()
    }
    
    func seek(to time: Double) {
        for player in players.values {
            player.currentTime = time
        }
        currentPosition = time
    }
    
    func toggleMute(stem: String) {
        if mutedStems.contains(stem) {
            mutedStems.remove(stem)
        } else {
            mutedStems.insert(stem)
        }
        updateVolumes()
    }
    
    func toggleSolo(stem: String) {
        if soloedStems.contains(stem) {
            soloedStems.remove(stem)
        } else {
            soloedStems.insert(stem)
        }
        updateVolumes()
    }
    
    func isMuted(_ stem: String) -> Bool {
        mutedStems.contains(stem)
    }
    
    func isSoloed(_ stem: String) -> Bool {
        soloedStems.contains(stem)
    }
    
    private func getVolume(for stem: String) -> Float {
        // If any stems are soloed, only play soloed stems
        if !soloedStems.isEmpty {
            return soloedStems.contains(stem) ? 1.0 : 0.0
        }
        // Otherwise, mute only muted stems
        return mutedStems.contains(stem) ? 0.0 : 1.0
    }
    
    private func updateVolumes() {
        for (name, player) in players {
            player.volume = getVolume(for: name)
        }
    }
    
    private func startUpdateTimer() {
        updateTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if let firstPlayer = self.players.values.first {
                DispatchQueue.main.async {
                    self.currentPosition = firstPlayer.currentTime
                }
            }
        }
    }
    
    private func stopUpdateTimer() {
        updateTimer?.invalidate()
        updateTimer = nil
    }
}

struct StemCard: View {
    let stem: Stem
    @ObservedObject var multitrackPlayer: MultitrackPlayer
    @State private var waveformImage: NSImage?
    
    private var displayName: String {
        switch stem.name.lowercased() {
        case "vocals": return "VOX"
        case "drums": return "DRVM"
        case "bass": return "BASS"
        case "other": return "MORE"
        default: return stem.name.uppercased()
        }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Left side: Track name and M/S buttons (Logic style)
            VStack(alignment: .leading, spacing: 4) {
                Text(displayName)
                    .font(.system(.headline, design: .serif))
                
                HStack(spacing: 4) {
                    // Mute button
                    Button(action: {
                        multitrackPlayer.toggleMute(stem: stem.name)
                    }) {
                        Text("M")
                            .font(.system(size: 12, weight: .bold))
                            .frame(width: 24, height: 24)
                            .background(multitrackPlayer.isMuted(stem.name) ? Color.orange : Color.gray.opacity(0.3))
                            .foregroundColor(.white)
                    }
                    .buttonStyle(.plain)
                    
                    // Solo button
                    Button(action: {
                        multitrackPlayer.toggleSolo(stem: stem.name)
                    }) {
                        Text("S")
                            .font(.system(size: 12, weight: .bold))
                            .frame(width: 24, height: 24)
                            .background(multitrackPlayer.isSoloed(stem.name) ? Color.yellow : Color.gray.opacity(0.3))
                            .foregroundColor(.white)
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(width: 80, alignment: .leading)
            
            // Waveform visualization
            if let image = waveformImage {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(height: 60)
            } else {
                Rectangle()
                    .fill(Color.gray.opacity(0.2))
                    .frame(height: 60)
                    .overlay(
                        ProgressView()
                            .scaleEffect(0.5)
                    )
            }
            
            Spacer()
            
            // Export button
            Button(action: exportStem) {
                Image(systemName: "square.and.arrow.down")
                    .font(.system(size: 20))
            }
            .buttonStyle(.plain)
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
        .overlay(
            Rectangle()
                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
        )
        .onAppear {
            generateWaveform()
        }
    }
    
    private func generateWaveform() {
        DispatchQueue.global(qos: .userInitiated).async {
            guard let image = WaveformGenerator.generate(from: stem.url, size: CGSize(width: 400, height: 60)) else {
                return
            }
            DispatchQueue.main.async {
                self.waveformImage = image
            }
        }
    }
    
    private func exportStem() {
        let savePanel = NSSavePanel()
        savePanel.nameFieldStringValue = stem.url.lastPathComponent
        savePanel.allowedContentTypes = [.audio]
        
        savePanel.begin { response in
            if response == .OK, let url = savePanel.url {
                try? FileManager.default.copyItem(at: stem.url, to: url)
            }
        }
    }
}

// Waveform generator
class WaveformGenerator {
    static func generate(from url: URL, size: CGSize) -> NSImage? {
        guard let audioFile = try? AVAudioFile(forReading: url) else {
            return nil
        }
        
        let format = audioFile.processingFormat
        let frameCount = UInt32(audioFile.length)
        
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else {
            return nil
        }
        
        try? audioFile.read(into: buffer)
        
        guard let floatData = buffer.floatChannelData?[0] else {
            return nil
        }
        
        let samplesPerPixel = Int(frameCount) / Int(size.width)
        var samples: [Float] = []
        
        for i in 0..<Int(size.width) {
            let startIndex = i * samplesPerPixel
            let endIndex = min(startIndex + samplesPerPixel, Int(frameCount))
            
            var maxSample: Float = 0
            for j in startIndex..<endIndex {
                maxSample = max(maxSample, abs(floatData[j]))
            }
            samples.append(maxSample)
        }
        
        // Draw waveform
        let image = NSImage(size: size)
        image.lockFocus()
        
        NSColor.clear.setFill()
        NSRect(origin: .zero, size: size).fill()
        
        NSColor.blue.setFill()
        
        let midY = size.height / 2
        let path = NSBezierPath()
        
        for (index, sample) in samples.enumerated() {
            let x = CGFloat(index)
            let height = CGFloat(sample) * midY
            let rect = NSRect(x: x, y: midY - height, width: 1, height: height * 2)
            path.append(NSBezierPath(rect: rect))
        }
        
        path.fill()
        image.unlockFocus()
        
        return image
    }
}
