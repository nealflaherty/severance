//
//  ModelManager.swift
//  severance
//
//  Handles downloading and managing demucs models
//

import Foundation

class ModelManager {
    let modelDirectory: URL
    
    init() {
        // Demucs uses torch's default cache location
        let homeDir = FileManager.default.homeDirectoryForCurrentUser
        modelDirectory = homeDir.appendingPathComponent(".cache/torch/hub/checkpoints")
        
        try? FileManager.default.createDirectory(at: modelDirectory, withIntermediateDirectories: true)
    }
    
    func isModelDownloaded() -> Bool {
        // Check if the htdemucs model file exists
        // The actual filename is: 04573f0d-f3cf25b2.th
        let modelPath = modelDirectory.appendingPathComponent("04573f0d-f3cf25b2.th")
        return FileManager.default.fileExists(atPath: modelPath.path)
    }
    
    func ensureModelDownloaded() async throws {
        // We don't need to manually download - demucs will download on first run
        // Just ensure the directory exists
        try? FileManager.default.createDirectory(at: modelDirectory, withIntermediateDirectories: true)
    }
}
