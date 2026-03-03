import Foundation

enum AssociationRole: String, Codable, CaseIterable {
    case viewer
    case editor
}

struct TypeRule: Identifiable, Hashable, Codable {
    let id: String
    let displayName: String
    let utiIdentifier: String?
    let fileExtension: String?
    let exactFilename: String?
    let role: AssociationRole

    init(
        id: String,
        displayName: String,
        utiIdentifier: String? = nil,
        fileExtension: String? = nil,
        exactFilename: String? = nil,
        role: AssociationRole = .editor
    ) {
        self.id = id
        self.displayName = displayName
        self.utiIdentifier = utiIdentifier
        self.fileExtension = fileExtension
        self.exactFilename = exactFilename
        self.role = role
    }
}

struct CategoryPreset: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let systemImage: String
    let rules: [TypeRule]
}

enum RowStatus: String {
    case ok = "OK"
    case drifted = "Drifted"
    case missingTargetApp = "Missing App"
    case unresolvedType = "Unresolved Type"
    case unconfigured = "Not Configured"
}

struct AssociationRow: Identifiable {
    let id: String
    let rule: TypeRule
    let resolvedContentType: String?
    let currentBundleID: String?
    let desiredBundleID: String?
    let status: RowStatus
}

struct ApplyOperation: Codable, Identifiable {
    let id: String
    let categoryID: String
    let ruleID: String
    let contentType: String
    let role: AssociationRole
    let oldBundleID: String?
    let newBundleID: String
    let succeeded: Bool
    let errorCode: Int32?
}

struct ApplyBatch: Codable {
    let id: UUID
    let timestamp: Date
    let operations: [ApplyOperation]
}

struct PersistedState: Codable {
    var preferredAppByCategory: [String: String]
    var lastApplyBatch: ApplyBatch?

    static let empty = PersistedState(preferredAppByCategory: [:], lastApplyBatch: nil)
}
