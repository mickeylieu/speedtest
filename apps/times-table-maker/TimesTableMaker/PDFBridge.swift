import Foundation

/// What the user asked for when they triggered the export.
enum PDFIntent: String {
    /// The "Print them" button — go straight to the AirPrint preview.
    case print
    /// The "Make PDF" button — offer Print and Share / Save.
    case export
}

/// Reassembles the PDF that the web app streams over the `pdfReady` message handler.
///
/// A full set of worksheets is several megabytes of base64, so the page sends it in
/// slices rather than one string:
///
///     { action: "begin", intent: "print" | "export", name: "…​.pdf" }
///     { action: "chunk", data: "…" }   × n
///     { action: "end" }
///     { action: "error", message: "…" }
///
/// The pieces are collected and joined once, then written to a temp file for UIKit.
final class PDFBridge {
    static let messageHandlerName = "pdfReady"

    enum BridgeError: LocalizedError {
        case outOfOrder
        case badPayload
        case web(String)

        var errorDescription: String? {
            switch self {
            case .outOfOrder, .badPayload:
                return "Something went wrong while building the worksheets. Please try again."
            case .web(let message):
                return message
            }
        }
    }

    /// Called with the finished file once the whole payload has arrived.
    var onReady: ((URL, PDFIntent) -> Void)?
    var onError: ((Error) -> Void)?

    private var chunks: [String] = []
    private var intent: PDFIntent?
    private var fileName = "times-tables-worksheets.pdf"

    func handle(_ body: Any) {
        guard let message = body as? [String: Any],
              let action = message["action"] as? String else { return }

        switch action {
        case "begin":
            reset()
            intent = PDFIntent(rawValue: message["intent"] as? String ?? "") ?? .export
            if let name = message["name"] as? String {
                // The page is bundled and trusted, but a temp file still gets a plain
                // file name rather than whatever path it was handed.
                let candidate = (name as NSString).lastPathComponent
                if !candidate.isEmpty { fileName = candidate }
            }

        case "chunk":
            guard intent != nil, let data = message["data"] as? String else {
                return fail(.outOfOrder)
            }
            chunks.append(data)

        case "end":
            guard let intent else { return fail(.outOfOrder) }
            finish(intent)

        case "error":
            fail(.web(message["message"] as? String ?? "Unknown error"))

        default:
            break
        }
    }

    private func finish(_ intent: PDFIntent) {
        let base64 = chunks.joined()
        reset()

        guard !base64.isEmpty, let data = Data(base64Encoded: base64) else {
            return fail(.badPayload)
        }

        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        do {
            // Replace any previous export so the share sheet always shows this run's file
            // under a clean name rather than "…-1.pdf".
            try? FileManager.default.removeItem(at: url)
            try data.write(to: url, options: .atomic)
        } catch {
            onError?(error)
            return
        }
        onReady?(url, intent)
    }

    private func fail(_ error: BridgeError) {
        reset()
        onError?(error)
    }

    private func reset() {
        chunks.removeAll(keepingCapacity: true)
        intent = nil
    }
}
