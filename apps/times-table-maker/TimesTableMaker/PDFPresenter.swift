import UIKit

/// Hands a finished PDF to UIKit: AirPrint, or the share sheet for Files and AirDrop.
enum PDFPresenter {

    static func present(_ url: URL, intent: PDFIntent) {
        guard let host = topViewController() else { return }
        switch intent {
        case .print:
            showPrint(url, from: host)
        case .export:
            showOptions(url, from: host)
        }
    }

    static func showError(_ error: Error) {
        guard let host = topViewController() else { return }
        let alert = UIAlertController(title: "Couldn't make the worksheets",
                                      message: error.localizedDescription,
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        host.present(alert, animated: true)
    }

    // MARK: - Actions

    private static func showOptions(_ url: URL, from host: UIViewController) {
        let sheet = UIAlertController(
            title: "Worksheets ready",
            message: "Four worksheets per A4 page — print them, or save the PDF for later.",
            preferredStyle: .actionSheet
        )
        sheet.addAction(UIAlertAction(title: "Print", style: .default) { _ in
            showPrint(url, from: host)
        })
        sheet.addAction(UIAlertAction(title: "Share or Save", style: .default) { _ in
            showShare(url, from: host)
        })
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))

        anchor(sheet, to: host)
        host.present(sheet, animated: true)
    }

    private static func showShare(_ url: URL, from host: UIViewController) {
        let share = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        anchor(share, to: host)
        host.present(share, animated: true)
    }

    private static func showPrint(_ url: URL, from host: UIViewController) {
        let info = UIPrintInfo.printInfo()
        info.outputType = .general
        info.orientation = .landscape
        info.jobName = "Times Table Worksheets"

        let controller = UIPrintInteractionController.shared
        controller.printInfo = info
        controller.printingItem = url

        if UIDevice.current.userInterfaceIdiom == .pad {
            controller.present(from: sourceRect(in: host.view),
                               in: host.view,
                               animated: true,
                               completionHandler: nil)
        } else {
            controller.present(animated: true, completionHandler: nil)
        }
    }

    // MARK: - Presentation plumbing

    /// iPad shows action sheets and share sheets as popovers and traps if it has no
    /// anchor, so they are pinned to the middle of the screen.
    private static func anchor(_ controller: UIViewController, to host: UIViewController) {
        guard let popover = controller.popoverPresentationController else { return }
        popover.sourceView = host.view
        popover.sourceRect = sourceRect(in: host.view)
        popover.permittedArrowDirections = []
    }

    private static func sourceRect(in view: UIView) -> CGRect {
        CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 0, height: 0)
    }

    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        guard var top = scene?.windows.first(where: \.isKeyWindow)?.rootViewController else {
            return nil
        }
        while let presented = top.presentedViewController {
            top = presented
        }
        return top
    }
}
