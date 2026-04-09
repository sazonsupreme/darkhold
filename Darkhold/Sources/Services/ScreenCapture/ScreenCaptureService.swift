import Foundation
#if canImport(ScreenCaptureKit)
import ScreenCaptureKit
#endif
#if canImport(AppKit)
import AppKit
#endif
import CoreGraphics
import CoreImage

/// Captures screenshots of specific application windows or the full screen.
/// Uses ScreenCaptureKit on macOS 13+ for window-level capture.
actor ScreenCaptureService {

    enum CaptureError: Error, LocalizedError {
        case noPermission
        case windowNotFound(appName: String)
        case captureFailure
        case platformNotSupported

        var errorDescription: String? {
            switch self {
            case .noPermission:
                return "Screen Recording permission not granted. Enable in System Settings → Privacy → Screen Recording."
            case .windowNotFound(let appName):
                return "Could not find a visible window for \(appName)."
            case .captureFailure:
                return "Failed to capture the screen content."
            case .platformNotSupported:
                return "Screen capture of other apps is not supported on this platform."
            }
        }
    }

    // MARK: - macOS Window Capture

    #if os(macOS)
    /// Capture a screenshot of a specific application's window by name.
    func captureWindow(appName: String) async throws -> CGImage {
        guard let content = try? await SCShareableContent.getWithCompletionHandler() else {
            throw CaptureError.noPermission
        }

        // Find the target application's main window
        guard let window = content.windows.first(where: { window in
            window.owningApplication?.applicationName == appName && window.isOnScreen
        }) else {
            throw CaptureError.windowNotFound(appName: appName)
        }

        let filter = SCContentFilter(desktopIndependentWindow: window)
        let config = SCStreamConfiguration()
        config.width = Int(window.frame.width) * 2  // Retina
        config.height = Int(window.frame.height) * 2
        config.showsCursor = false
        config.captureResolution = .best

        let image = try await SCScreenshotManager.captureImage(
            contentFilter: filter,
            configuration: config
        )
        return image
    }

    /// Capture all visible windows for a given application.
    func captureAllWindows(appName: String) async throws -> [CGImage] {
        guard let content = try? await SCShareableContent.getWithCompletionHandler() else {
            throw CaptureError.noPermission
        }

        let windows = content.windows.filter { window in
            window.owningApplication?.applicationName == appName && window.isOnScreen
        }

        guard !windows.isEmpty else {
            throw CaptureError.windowNotFound(appName: appName)
        }

        var images: [CGImage] = []
        for window in windows {
            let filter = SCContentFilter(desktopIndependentWindow: window)
            let config = SCStreamConfiguration()
            config.width = Int(window.frame.width) * 2
            config.height = Int(window.frame.height) * 2
            config.showsCursor = false

            if let image = try? await SCScreenshotManager.captureImage(
                contentFilter: filter,
                configuration: config
            ) {
                images.append(image)
            }
        }
        return images
    }

    /// List all available applications with visible windows.
    func listAvailableApps() async -> [String] {
        guard let content = try? await SCShareableContent.getWithCompletionHandler() else {
            return []
        }
        let appNames = Set(content.windows.compactMap { $0.owningApplication?.applicationName })
        return Array(appNames).sorted()
    }
    #endif

    // MARK: - Save Screenshot

    /// Save a captured CGImage to disk as PNG.
    func saveScreenshot(_ image: CGImage, to directory: URL, prefix: String = "capture") throws -> URL {
        let timestamp = ISO8601DateFormatter().string(from: Date())
            .replacingOccurrences(of: ":", with: "-")
        let filename = "\(prefix)_\(timestamp).png"
        let fileURL = directory.appendingPathComponent(filename)

        #if canImport(AppKit)
        let nsImage = NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height))
        guard let tiffData = nsImage.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            throw CaptureError.captureFailure
        }
        try pngData.write(to: fileURL)
        #else
        // iOS/iPadOS fallback — requires UIImage
        throw CaptureError.platformNotSupported
        #endif

        return fileURL
    }
}
