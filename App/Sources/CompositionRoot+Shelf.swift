import AppKit
import IslandCore
import IslandFeatures
import IslandServices
import OSLog

extension CompositionRoot {
    var shelfActions: ShelfActions {
        ShelfActions(
            items: { [unowned self] in shelfModels },
            add: { [unowned self] urls in
                guard !urls.isEmpty else { return }
                do {
                    try shelf.add(urls)
                    feedback.play(.levelChange)
                } catch {
                    logger.error("shelf add failed: \(error.localizedDescription, privacy: .public)")
                }
            },
            remove: { [unowned self] id in
                shelf.remove(id)
                shelfIcons[id] = nil
            },
            reveal: { [unowned self] id in
                guard let item = shelf.items.first(where: { $0.id == id }) else { return }
                _ = shelf.withAccess(to: item) { NSWorkspace.shared.activateFileViewerSelecting([$0]) }
            },
            airDrop: { [unowned self] ids in shareFiles(ids, via: NSSharingService(named: .sendViaAirDrop)) },
            share: { [unowned self] ids in shareFiles(ids, via: nil) },
            dragItem: { [unowned self] id in
                guard let item = shelf.items.first(where: { $0.id == id }),
                    case .available(let url) = shelf.status(of: item)
                else { return nil }
                return NSItemProvider(contentsOf: url)
            },
            convertImage: { [unowned self] id, rawFormat in
                convertShelfImage(id: id, rawFormat: rawFormat)
            },
            compressToZip: { [unowned self] ids in
                compressShelfItems(ids: ids)
            },
            expandArchive: { [unowned self] id in
                expandShelfArchive(id: id)
            },
            copyTextOCR: { [unowned self] id in
                copyShelfItemOCR(id: id)
            },
            stageClipboardImage: { [unowned self] in
                stageClipboardImageToShelf()
            },
            removeBackground: { [unowned self] id in
                removeShelfItemBackground(id: id)
            },
            compressImage: { [unowned self] id in
                compressShelfImage(id: id)
            },
            mergePDFs: { [unowned self] ids in
                mergeShelfPDFs(ids: ids)
            },
            compressVideo: { [unowned self] id in
                compressShelfVideo(id: id)
            },
            extractAudio: { [unowned self] id in
                extractShelfAudio(id: id)
            })
    }

    var shelfModels: [ShelfItemModel] {
        shelf.items.map { item in
            let status = shelf.status(of: item)
            let icon =
                shelfIcons[item.id]
                ?? shelf.withAccess(to: item) { NSWorkspace.shared.icon(forFile: $0.path()) }
                ?? NSImage(systemSymbolName: "doc", accessibilityDescription: nil)!
            if case .available = status { shelfIcons[item.id] = icon }
            let isReference = if case .reference = item.storage { true } else { false }
            return ShelfItemModel(
                id: item.id, name: item.displayName, icon: icon, isReference: isReference, isMissing: status == .missing
            )
        }
    }

    func shareFiles(_ ids: [UUID], via service: NSSharingService?) {
        let urls = ids.compactMap { id -> URL? in
            guard let item = shelf.items.first(where: { $0.id == id }),
                case .available(let url) = shelf.status(of: item)
            else { return nil }
            return url
        }
        guard !urls.isEmpty else { return }
        let scoped = urls.filter { $0.startAccessingSecurityScopedResource() }
        defer { for url in scoped { url.stopAccessingSecurityScopedResource() } }
        if let service {
            service.perform(withItems: urls)
        } else if let view = activeIsland().flatMap({ windows.controller(for: $0.screen.id)?.container }) {
            NSSharingServicePicker(items: urls).show(relativeTo: view.bounds, of: view, preferredEdge: .minY)
        }
    }

    private func expandShelfArchive(id: UUID) {
        guard let item = shelf.items.first(where: { $0.id == id }),
            case .available(let url) = shelf.status(of: item)
        else { return }
        let outDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ShelfExpanded")
        let scoped = url.startAccessingSecurityScopedResource()
        Task.detached { [weak self] in
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                let expanded = try ShelfConverter.extractArchive(at: url, in: outDir)
                await MainActor.run {
                    try? self?.shelf.add([expanded])
                    self?.feedback.play(.levelChange)
                }
            } catch {
                await MainActor.run { self?.notifyShelfActionFailure(action: "expandArchive", error: error) }
            }
        }
    }

    private func stageClipboardImageToShelf() {
        let outDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ShelfScreenshots")
        do {
            let staged = try ShelfConverter.stageClipboardImage(from: .general, in: outDir)
            try shelf.add([staged])
            feedback.play(.levelChange)
        } catch {
            notifyShelfActionFailure(action: "stageClipboardImage", error: error)
        }
    }

    private func convertShelfImage(id: UUID, rawFormat: String) {
        guard let format = ShelfImageFormat(rawValue: rawFormat),
            let item = shelf.items.first(where: { $0.id == id }),
            case .available(let url) = shelf.status(of: item)
        else { return }
        let outDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ShelfConverted")
        let scoped = url.startAccessingSecurityScopedResource()
        Task.detached { [weak self] in
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                let converted = try ShelfConverter.convertImage(at: url, to: format, in: outDir)
                await MainActor.run {
                    try? self?.shelf.add([converted])
                    self?.feedback.play(.levelChange)
                }
            } catch {
                await MainActor.run { self?.notifyShelfActionFailure(action: "convertImage", error: error) }
            }
        }
    }

    private func compressShelfItems(ids: [UUID]) {
        let urls = ids.compactMap { id -> URL? in
            guard let item = shelf.items.first(where: { $0.id == id }),
                case .available(let url) = shelf.status(of: item)
            else { return nil }
            return url
        }
        guard !urls.isEmpty else { return }
        let outDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ShelfArchives")
        let scoped = urls.filter { $0.startAccessingSecurityScopedResource() }
        Task.detached { [weak self] in
            defer { for url in scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                let archive = try ShelfConverter.createArchive(from: urls, in: outDir)
                await MainActor.run {
                    try? self?.shelf.add([archive])
                    self?.feedback.play(.levelChange)
                }
            } catch {
                await MainActor.run { self?.notifyShelfActionFailure(action: "createArchive", error: error) }
            }
        }
    }

    private func copyShelfItemOCR(id: UUID) {
        guard let item = shelf.items.first(where: { $0.id == id }),
            case .available(let url) = shelf.status(of: item)
        else { return }
        let scoped = url.startAccessingSecurityScopedResource()
        Task.detached { [weak self] in
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                let text = try ShelfConverter.extractText(from: url)
                await MainActor.run {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(text, forType: .string)
                    self?.feedback.play(.alignment)
                    self?.broadcast(
                        .alertRaised(
                            TransientAlert(
                                id: UUID(), kind: .custom,
                                detail: .text(
                                    title: String(localized: "alert.ocrCopied"),
                                    subtitle: String(text.prefix(42)),
                                    symbol: "text.viewfinder"),
                                tint: .neutral, duration: 2.2, priority: .normal)))
                }
            } catch {
                await MainActor.run { self?.notifyShelfActionFailure(action: "copyOCR", error: error) }
            }
        }
    }

    private func removeShelfItemBackground(id: UUID) {
        guard let item = shelf.items.first(where: { $0.id == id }),
            case .available(let url) = shelf.status(of: item)
        else { return }
        let outDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ShelfConverted")
        let scoped = url.startAccessingSecurityScopedResource()
        Task.detached(priority: .userInitiated) { [weak self] in
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                let output = try ShelfConverter.removeBackground(at: url, in: outDir)
                await MainActor.run {
                    try? self?.shelf.add([output])
                    self?.feedback.play(.levelChange)
                }
            } catch {
                await MainActor.run { self?.notifyShelfActionFailure(action: "removeBackground", error: error) }
            }
        }
    }

    private func compressShelfImage(id: UUID) {
        guard let item = shelf.items.first(where: { $0.id == id }),
            case .available(let url) = shelf.status(of: item)
        else { return }
        let outDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ShelfConverted")
        let scoped = url.startAccessingSecurityScopedResource()
        Task.detached(priority: .userInitiated) { [weak self] in
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                let output = try ShelfConverter.compressImage(at: url, in: outDir)
                await MainActor.run {
                    try? self?.shelf.add([output])
                    self?.feedback.play(.levelChange)
                }
            } catch {
                await MainActor.run { self?.notifyShelfActionFailure(action: "compressImage", error: error) }
            }
        }
    }

    private func mergeShelfPDFs(ids: [UUID]) {
        let urls = ids.compactMap { id -> URL? in
            guard let item = shelf.items.first(where: { $0.id == id }),
                case .available(let url) = shelf.status(of: item)
            else { return nil }
            return url
        }
        guard urls.count >= 2 else { return }
        let outDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ShelfConverted")
        let scoped = urls.filter { $0.startAccessingSecurityScopedResource() }
        Task.detached(priority: .userInitiated) { [weak self] in
            defer { for url in scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                let output = try ShelfConverter.mergePDFs(urls: urls, in: outDir)
                await MainActor.run {
                    try? self?.shelf.add([output])
                    self?.feedback.play(.levelChange)
                }
            } catch {
                await MainActor.run { self?.notifyShelfActionFailure(action: "mergePDFs", error: error) }
            }
        }
    }

    private func compressShelfVideo(id: UUID) {
        guard let item = shelf.items.first(where: { $0.id == id }),
            case .available(let url) = shelf.status(of: item)
        else { return }
        let outDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ShelfConverted")
        let scoped = url.startAccessingSecurityScopedResource()
        Task.detached(priority: .userInitiated) { [weak self] in
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                let output = try await ShelfConverter.compressVideo(at: url, in: outDir)
                await MainActor.run {
                    try? self?.shelf.add([output])
                    self?.feedback.play(.levelChange)
                }
            } catch {
                await MainActor.run { self?.notifyShelfActionFailure(action: "compressVideo", error: error) }
            }
        }
    }

    private func extractShelfAudio(id: UUID) {
        guard let item = shelf.items.first(where: { $0.id == id }),
            case .available(let url) = shelf.status(of: item)
        else { return }
        let outDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ShelfConverted")
        let scoped = url.startAccessingSecurityScopedResource()
        Task.detached(priority: .userInitiated) { [weak self] in
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                let output = try await ShelfConverter.extractAudio(at: url, in: outDir)
                await MainActor.run {
                    try? self?.shelf.add([output])
                    self?.feedback.play(.levelChange)
                }
            } catch {
                await MainActor.run { self?.notifyShelfActionFailure(action: "extractAudio", error: error) }
            }
        }
    }

    func transformDroppedURLsRemoveBackground(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        let outDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ShelfConverted")
        Task.detached(priority: .userInitiated) { [weak self] in
            var outputs: [URL] = []
            var firstError: Error?
            for url in urls {
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                do {
                    outputs.append(try ShelfConverter.removeBackground(at: url, in: outDir))
                } catch {
                    if firstError == nil { firstError = error }
                }
            }
            let finalOutputs = outputs
            let finalError = firstError
            await MainActor.run {
                if !finalOutputs.isEmpty {
                    try? self?.shelf.add(finalOutputs)
                    self?.feedback.play(.levelChange)
                } else if let finalError {
                    self?.notifyShelfActionFailure(action: "basketRemoveBackground", error: finalError)
                }
            }
        }
    }

    func transformDroppedURLsCompress(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        let outDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ShelfConverted")
        let videoExts: Set<String> = ["mp4", "mov", "m4v"]
        Task.detached(priority: .userInitiated) { [weak self] in
            var outputs: [URL] = []
            var firstError: Error?
            for url in urls {
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                do {
                    if videoExts.contains(url.pathExtension.lowercased()) {
                        outputs.append(try await ShelfConverter.compressVideo(at: url, in: outDir))
                    } else {
                        outputs.append(try ShelfConverter.compressImage(at: url, in: outDir))
                    }
                } catch {
                    if firstError == nil { firstError = error }
                }
            }
            let finalOutputs = outputs
            let finalError = firstError
            await MainActor.run {
                if !finalOutputs.isEmpty {
                    try? self?.shelf.add(finalOutputs)
                    self?.feedback.play(.levelChange)
                } else if let finalError {
                    self?.notifyShelfActionFailure(action: "basketCompress", error: finalError)
                }
            }
        }
    }

    func transformDroppedURLsOCR(_ urls: [URL]) {
        guard let first = urls.first else { return }
        Task.detached(priority: .userInitiated) { [weak self] in
            let scoped = first.startAccessingSecurityScopedResource()
            defer { if scoped { first.stopAccessingSecurityScopedResource() } }
            do {
                let text = try ShelfConverter.extractText(from: first)
                await MainActor.run {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(text, forType: .string)
                    self?.feedback.play(.alignment)
                    self?.broadcast(
                        .alertRaised(
                            TransientAlert(
                                id: UUID(), kind: .custom,
                                detail: .text(
                                    title: String(localized: "alert.ocrCopied"),
                                    subtitle: String(text.prefix(42)),
                                    symbol: "text.viewfinder"),
                                tint: .neutral, duration: 2.2, priority: .normal)))
                }
            } catch {
                await MainActor.run { self?.notifyShelfActionFailure(action: "basketOCR", error: error) }
            }
        }
    }

    private func notifyShelfActionFailure(action: String, error: Error) {
        logger.error("shelf \(action, privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
        broadcast(
            .alertRaised(
                TransientAlert(
                    id: UUID(), kind: .custom,
                    detail: .text(
                        title: String(localized: "alert.shelf.actionFailed"),
                        subtitle: String(localized: "alert.shelf.actionFailed.subtitle"),
                        symbol: "exclamationmark.triangle"),
                    tint: .orange, duration: 2.6, priority: .normal)))
    }
}
