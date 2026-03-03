import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: AppViewModel

    var body: some View {
        NavigationSplitView {
            List(viewModel.categories, selection: selectedCategoryBinding) { category in
                HStack {
                    Label(category.name, systemImage: category.systemImage)
                    Spacer()
                    let drift = viewModel.driftCount(for: category)
                    if drift > 0 {
                        Text("\(drift)")
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.2))
                            .clipShape(Capsule())
                    }
                }
                .padding(.vertical, 2)
            }
            .navigationTitle("Categories")
        } detail: {
            VStack(spacing: 12) {
                headerCard
                tableView
                footer
            }
            .padding(16)
            .navigationTitle(viewModel.selectedCategory?.name ?? "File Associations")
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    Button {
                        viewModel.scanSelectedCategory()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 10, weight: .semibold))
                            Text("Refresh")
                        }
                    }
                    .help("Scan")

                    Button {
                        viewModel.undoLastApply()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.uturn.backward")
                                .font(.system(size: 10, weight: .semibold))
                            Text("Undo")
                        }
                    }
                    .help("Undo Last")
                    .disabled(viewModel.lastApplyBatch == nil)

                    Button("Apply") {
                        viewModel.previewApply(driftedOnly: false)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .alert("Status", isPresented: Binding(
            get: { viewModel.alertMessage != nil },
            set: { if !$0 { viewModel.alertMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.alertMessage ?? "")
        }
        .sheet(isPresented: $viewModel.isShowingPreview) {
            ApplyPreviewSheet(
                operations: viewModel.previewOperations,
                appNameProvider: { viewModel.appName(for: $0) },
                onCancel: { viewModel.isShowingPreview = false },
                onApply: { viewModel.applyPreviewOperations() }
            )
        }
    }

    private var selectedCategoryBinding: Binding<String?> {
        Binding(
            get: { viewModel.selectedCategoryID },
            set: { if let value = $0 { viewModel.setSelectedCategory(value) } }
        )
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Preferred App")
                .font(.headline)

            HStack {
                Text(viewModel.appName(for: viewModel.preferredAppByCategory[viewModel.selectedCategoryID]))
                    .font(.title3)
                Spacer()
                Button("Choose App") {
                    viewModel.choosePreferredApp()
                }
                Button("Clear") {
                    viewModel.clearPreferredApp()
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(Color.gray.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var tableView: some View {
        Table(viewModel.rows) {
            TableColumn("Type") { row in
                VStack(alignment: .leading) {
                    Text(row.rule.displayName)
                    if let contentType = row.resolvedContentType {
                        Text(contentType)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            TableColumn("Current App") { row in
                Text(viewModel.appName(for: row.currentBundleID))
            }
            TableColumn("Desired App") { row in
                Text(viewModel.appName(for: row.desiredBundleID))
            }
            TableColumn("Status") { row in
                Text(row.status.rawValue)
                    .foregroundStyle(statusColor(row.status))
            }
        }
    }

    private var footer: some View {
        HStack {
            if let lastScan = viewModel.lastScanDate {
                Text("Last scan: \(lastScan.formatted(date: .abbreviated, time: .shortened))")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("Rows: \(viewModel.rows.count)")
                .foregroundStyle(.secondary)
        }
        .font(.caption)
    }

    private func statusColor(_ status: RowStatus) -> Color {
        switch status {
        case .ok:
            return .green
        case .drifted:
            return .orange
        case .missingTargetApp, .unresolvedType:
            return .red
        case .unconfigured:
            return .secondary
        }
    }
}

private struct ApplyPreviewSheet: View {
    let operations: [ApplyOperation]
    let appNameProvider: (String?) -> String
    let onCancel: () -> Void
    let onApply: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Apply Preview")
                .font(.title2)
                .bold()
            Text("\(operations.count) associations will be updated.")
                .foregroundStyle(.secondary)

            Table(operations) {
                TableColumn("Type") { op in
                    Text(op.contentType)
                }
                TableColumn("From") { op in
                    Text(appNameProvider(op.oldBundleID))
                }
                TableColumn("To") { op in
                    Text(appNameProvider(op.newBundleID))
                }
            }

            HStack {
                Spacer()
                Button("Cancel") { onCancel() }
                Button("Apply") { onApply() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(16)
        .frame(minWidth: 760, minHeight: 420)
    }
}
