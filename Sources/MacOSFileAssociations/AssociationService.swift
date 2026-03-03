import AppKit
import CoreServices
import Foundation
import UniformTypeIdentifiers

final class AssociationService {
    func resolveContentType(for rule: TypeRule) -> String? {
        if let explicit = rule.utiIdentifier {
            return explicit
        }
        if let ext = rule.fileExtension, let type = UTType(filenameExtension: ext) {
            return type.identifier
        }
        if rule.exactFilename != nil {
            return UTType.plainText.identifier
        }
        return nil
    }

    func currentHandler(contentType: String, role: AssociationRole) -> String? {
        let result = LSCopyDefaultRoleHandlerForContentType(contentType as CFString, role.lsRole)
        return result?.takeRetainedValue() as String?
    }

    func setHandler(contentType: String, role: AssociationRole, bundleID: String) -> OSStatus {
        LSSetDefaultRoleHandlerForContentType(contentType as CFString, role.lsRole, bundleID as CFString)
    }

    func appDisplayName(bundleID: String?) -> String {
        guard let bundleID else { return "-" }
        guard
            let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID),
            let bundle = Bundle(url: appURL)
        else {
            return bundleID
        }

        if let name = bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String {
            return name
        }
        if let name = bundle.object(forInfoDictionaryKey: "CFBundleName") as? String {
            return name
        }
        return bundleID
    }

    func appExists(bundleID: String) -> Bool {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) != nil
    }

    func chooseApplicationBundleID() -> String? {
        let panel = NSOpenPanel()
        panel.title = "Choose Application"
        panel.prompt = "Select"
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true

        let response = panel.runModal()
        guard response == .OK, let url = panel.url, let bundle = Bundle(url: url) else {
            return nil
        }
        return bundle.bundleIdentifier
    }
}

private extension AssociationRole {
    var lsRole: LSRolesMask {
        switch self {
        case .viewer:
            return .viewer
        case .editor:
            return .editor
        }
    }
}
