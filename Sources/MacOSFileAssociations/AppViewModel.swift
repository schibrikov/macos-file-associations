import Foundation

@MainActor
final class AppViewModel: ObservableObject {
    @Published var categories: [CategoryPreset] = PresetCatalog.all
    @Published var selectedCategoryID: String = PresetCatalog.all.first?.id ?? ""
    @Published var rows: [AssociationRow] = []
    @Published var preferredAppByCategory: [String: String] = [:]
    @Published var lastApplyBatch: ApplyBatch?
    @Published var lastScanDate: Date?
    @Published var alertMessage: String?
    @Published var previewOperations: [ApplyOperation] = []
    @Published var isShowingPreview = false

    private let associationService: AssociationService
    private let persistence: PersistenceStore

    init(associationService: AssociationService, persistence: PersistenceStore) {
        self.associationService = associationService
        self.persistence = persistence

        let state = persistence.load()
        preferredAppByCategory = state.preferredAppByCategory
        lastApplyBatch = state.lastApplyBatch

        scanSelectedCategory()
    }

    var selectedCategory: CategoryPreset? {
        categories.first(where: { $0.id == selectedCategoryID })
    }

    func setSelectedCategory(_ id: String) {
        selectedCategoryID = id
        scanSelectedCategory()
    }

    func choosePreferredApp() {
        guard let category = selectedCategory else { return }
        guard let bundleID = associationService.chooseApplicationBundleID() else { return }
        preferredAppByCategory[category.id] = bundleID
        persist()
        scanSelectedCategory()
    }

    func clearPreferredApp() {
        guard let category = selectedCategory else { return }
        preferredAppByCategory.removeValue(forKey: category.id)
        persist()
        scanSelectedCategory()
    }

    func scanSelectedCategory() {
        guard let category = selectedCategory else {
            rows = []
            return
        }

        let desiredBundleID = preferredAppByCategory[category.id]
        rows = category.rules.map { rule in
            let resolvedType = associationService.resolveContentType(for: rule)
            let current = resolvedType.flatMap { associationService.currentHandler(contentType: $0, role: rule.role) }

            let status: RowStatus
            if resolvedType == nil {
                status = .unresolvedType
            } else if let desiredBundleID {
                if !associationService.appExists(bundleID: desiredBundleID) {
                    status = .missingTargetApp
                } else if current == desiredBundleID {
                    status = .ok
                } else {
                    status = .drifted
                }
            } else {
                status = .unconfigured
            }

            return AssociationRow(
                id: rule.id,
                rule: rule,
                resolvedContentType: resolvedType,
                currentBundleID: current,
                desiredBundleID: desiredBundleID,
                status: status
            )
        }

        lastScanDate = Date()
    }

    func previewApply(driftedOnly: Bool) {
        guard let category = selectedCategory else { return }
        guard let desiredBundleID = preferredAppByCategory[category.id] else {
            alertMessage = "Select a preferred app first."
            return
        }
        guard associationService.appExists(bundleID: desiredBundleID) else {
            alertMessage = "Preferred app is not installed."
            return
        }

        let candidates = rows.filter {
            $0.resolvedContentType != nil && $0.status != .unresolvedType && $0.status != .missingTargetApp
        }
        let filtered = driftedOnly ? candidates.filter { $0.status == .drifted } : candidates

        previewOperations = filtered.compactMap { row in
            guard let contentType = row.resolvedContentType else { return nil }
            return ApplyOperation(
                id: UUID().uuidString,
                categoryID: category.id,
                ruleID: row.rule.id,
                contentType: contentType,
                role: row.rule.role,
                oldBundleID: row.currentBundleID,
                newBundleID: desiredBundleID,
                succeeded: true,
                errorCode: nil
            )
        }.filter { $0.oldBundleID != $0.newBundleID }

        if previewOperations.isEmpty {
            alertMessage = "No changes needed."
            return
        }
        isShowingPreview = true
    }

    func applyPreviewOperations() {
        apply(operations: previewOperations)
        isShowingPreview = false
    }

    func undoLastApply() {
        guard let previousBatch = lastApplyBatch else {
            alertMessage = "No apply batch to undo."
            return
        }

        var undoOps: [ApplyOperation] = []
        for op in previousBatch.operations where op.succeeded {
            guard let oldBundleID = op.oldBundleID else { continue }
            let status = associationService.setHandler(contentType: op.contentType, role: op.role, bundleID: oldBundleID)
            undoOps.append(
                ApplyOperation(
                    id: UUID().uuidString,
                    categoryID: op.categoryID,
                    ruleID: op.ruleID,
                    contentType: op.contentType,
                    role: op.role,
                    oldBundleID: op.newBundleID,
                    newBundleID: oldBundleID,
                    succeeded: status == noErr,
                    errorCode: status == noErr ? nil : status
                )
            )
        }

        let batch = ApplyBatch(id: UUID(), timestamp: Date(), operations: undoOps)
        lastApplyBatch = batch
        persist()
        scanSelectedCategory()
    }

    func driftCount(for category: CategoryPreset) -> Int {
        let desiredBundleID = preferredAppByCategory[category.id]
        guard let desiredBundleID, associationService.appExists(bundleID: desiredBundleID) else {
            return 0
        }
        return category.rules.reduce(into: 0) { result, rule in
            guard let contentType = associationService.resolveContentType(for: rule) else { return }
            let current = associationService.currentHandler(contentType: contentType, role: rule.role)
            if current != desiredBundleID {
                result += 1
            }
        }
    }

    func appName(for bundleID: String?) -> String {
        associationService.appDisplayName(bundleID: bundleID)
    }

    private func apply(operations: [ApplyOperation]) {
        guard !operations.isEmpty else {
            alertMessage = "Nothing to apply."
            return
        }

        let result = operations.map { op -> ApplyOperation in
            let status = associationService.setHandler(contentType: op.contentType, role: op.role, bundleID: op.newBundleID)
            return ApplyOperation(
                id: UUID().uuidString,
                categoryID: op.categoryID,
                ruleID: op.ruleID,
                contentType: op.contentType,
                role: op.role,
                oldBundleID: op.oldBundleID,
                newBundleID: op.newBundleID,
                succeeded: status == noErr,
                errorCode: status == noErr ? nil : status
            )
        }

        lastApplyBatch = ApplyBatch(id: UUID(), timestamp: Date(), operations: result)
        persist()

        let failed = result.filter { !$0.succeeded }
        alertMessage = failed.isEmpty
            ? "Applied \(result.count) association changes."
            : "Applied with \(failed.count) failures."

        scanSelectedCategory()
    }

    private func persist() {
        persistence.save(
            PersistedState(
                preferredAppByCategory: preferredAppByCategory,
                lastApplyBatch: lastApplyBatch
            )
        )
    }
}
