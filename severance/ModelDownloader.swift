//
//  ModelDownloader.swift
//  severance
//
//  Manages HTDemucs SafeTensors model weights.
//  The model is bundled as a resource in the app.
//

import Foundation
import Combine

class ModelDownloader: ObservableObject {
    @Published var isDownloading = false
    @Published var downloadProgress: Double = 0.0
    @Published var statusMessage = ""
    @Published var error: String?

    /// Resolved path to the model file inside the app bundle.
    var modelPath: URL {
        Bundle.main.url(forResource: "htdemucs", withExtension: "safetensors")
            ?? URL(fileURLWithPath: "/nonexistent")
    }

    var isModelDownloaded: Bool {
        FileManager.default.fileExists(atPath: modelPath.path)
    }

    /// Ensures the model is available in the bundle.
    func downloadModelIfNeeded() async throws {
        if isModelDownloaded {
            NSLog("✅ [ModelDownloader] Model found at: \(modelPath.path)")
            return
        }

        let msg = "Model resource not found in app bundle."
        NSLog("❌ [ModelDownloader] \(msg)")

        await MainActor.run {
            self.error = msg
        }

        throw NSError(domain: "ModelDownloader", code: 1,
                       userInfo: [NSLocalizedDescriptionKey: msg])
    }
}
