//
//  DataSettingsForm.swift
//  HydroBariOS
//
//  Export CSV, sauvegarde et restauration JSON, comme sur Mac. La logique est
//  dans DataPortability ; seuls les panneaux changent (fichiers iOS).
//

import SwiftUI
import UniformTypeIdentifiers

/// Un fichier prêt à exporter.
struct ExportFile: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText, .json] }
    var data: Data

    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct DataSettingsForm: View {
    @ObservedObject var manager: HydrationManager
    @State private var export: (file: ExportFile, type: UTType, name: String)?
    @State private var importing = false
    @State private var message: String?

    var body: some View {
        SettingsForm {
            SyncSettingsSection(sync: AppSync.coordinator)
            Section {
                // Comme sur Mac (GeneralSettingsPage) : un journal abîmé, mis de
                // côté ou qui ne s'écrit plus doit se savoir.
                if let issue = manager.lastDataIssue {
                    Label {
                        Text(verbatim: issue)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                    }
                    .font(BrandFonts.text(15, relativeTo: .subheadline))
                    .foregroundStyle(SettingsWarningStyle())
                    .accessibilityElement(children: .combine)
                }
                Button(String(localized: "Export as CSV…", comment: "Button: export daily totals as CSV")) {
                    do {
                        let csv = try DataPortability.dailyCSV(from: manager.log, calendar: .current,
                                                               defaultGoal: manager.targetMl)
                        export = (ExportFile(data: Data(csv.utf8)), .commaSeparatedText, fileName("csv"))
                    } catch {
                        message = error.localizedDescription
                    }
                }
                .disabled(manager.isLogReadOnly)
                Button(String(localized: "Back Up (JSON)…", comment: "Button: export the full intake log as JSON")) {
                    do {
                        export = (ExportFile(data: try DataPortability.backupJSON(from: manager.log)), .json, fileName("json"))
                    } catch {
                        message = error.localizedDescription
                    }
                }
                .disabled(manager.isLogReadOnly)
                // Journal en lecture seule : rien ne s'y importe.
                Button(String(localized: "Restore from Backup…", comment: "Button: import a JSON backup")) {
                    importing = true
                }
                .disabled(manager.isLogReadOnly)
            } footer: {
                Text("Restoring adds the entries you don't have yet: importing the same backup twice changes nothing.",
                     comment: "Explanation under the data import button")
            }
        }
        .navigationTitle(Text("Data", comment: "Settings section title for data export and import"))
        .fileExporter(isPresented: Binding(get: { export != nil }, set: { if !$0 { export = nil } }),
                      document: export?.file, contentType: export?.type ?? .json,
                      defaultFilename: export?.name) { _ in export = nil }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            if case .success(let url) = result { restore(from: url) }
        }
        .alert(Text(verbatim: message ?? ""), isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button(String(localized: "OK", comment: "OK button")) { message = nil }
        }
    }

    /// `fileExporter` ajoute lui-même l'extension du type : le nom proposé
    /// par DataPortability, qui la contient déjà, en est privé.
    private func fileName(_ ext: String) -> String {
        let name = DataPortability.suggestedFileName(extension: ext, date: Date(), calendar: .current)
        return (name as NSString).deletingPathExtension
    }

    private func restore(from url: URL) {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            let backup = try DataPortability.readBackup(data, calendar: .current, defaultGoal: manager.targetMl)
            let added = manager.importBackup(backup)
            message = String(localized: "\(added) entries restored.",
                               comment: "Import result; the number is the count of entries added")
        } catch DataPortability.ImportError.newerVersion {
            message = String(localized: "This backup comes from a newer version of HydroBar. Update HydroBar to restore it.",
                             comment: "Import error: backup written by a newer version")
        } catch DataPortability.ImportError.invalidAmounts {
            message = String(localized: "This file contains invalid amounts. Nothing was imported.",
                             comment: "Import error: amounts out of range")
        } catch {
            message = String(localized: "This file is not a HydroBar backup. Nothing was imported.",
                             comment: "Import error: unrecognized file")
        }
    }
}

#Preview {
    NavigationStack { DataSettingsForm(manager: .shared) }
}
