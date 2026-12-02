import AppKit
import IslandDesign
import SwiftUI
import UniformTypeIdentifiers

/// Four-column grid of shelved files; drop files to add, drag out to use, context menu for Finder/AirDrop/Share.
struct ShelfPage: View {
    let items: [ShelfItemModel]
    @Environment(\.shelfActions) private var actions
    @State private var selection = ShelfSelection()
    @State private var targeted = false

    init(items: [ShelfItemModel]) { self.items = items }

    var body: some View {
        Group {
            if items.isEmpty {
                ShelfEmptyView(isTargeted: targeted)
                    .contextMenu {
                        Button {
                            actions.stageClipboardImage()
                        } label: {
                            Text("shelf.stageClipboard", bundle: .module)
                        }
                    }
            } else {
                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                        ForEach(items) { item in
                            ShelfItemView(item: item, isSelected: selection.ids.contains(item.id)) {
                                actions.remove(item.id)
                            }
                            .onTapGesture {
                                selection.click(item.id, command: NSEvent.modifierFlags.contains(.command))
                            }
                            .onDrag { actions.dragItem(item.id) ?? NSItemProvider() }
                            .contextMenu { menu(for: item) }
                        }
                    }
                }
                .scrollIndicators(.never)
                .background(
                    targeted ? Palette.inkPressed : .clear,
                    in: RoundedRectangle(cornerRadius: Radii.card, style: .continuous))
            }
        }
        .onDrop(of: [.fileURL], isTargeted: $targeted) { providers in
            Task { @MainActor in actions.add(await Self.urls(from: providers)) }
            return true
        }
    }

    @ViewBuilder private func menu(for item: ShelfItemModel) -> some View {
        let ids = selection.ids.contains(item.id) ? Array(selection.ids) : [item.id]
        Button {
            actions.reveal(item.id)
        } label: {
            Text("shelf.reveal", bundle: .module)
        }
        Button {
            actions.airDrop(ids)
        } label: {
            Text("shelf.airDrop", bundle: .module)
        }
        Button {
            actions.share(ids)
        } label: {
            Text("shelf.share", bundle: .module)
        }
        Divider()
        Menu {
            ForEach(["png", "jpeg", "heic", "tiff", "pdf"], id: \.self) { fmt in
                Button(fmt.uppercased()) {
                    actions.convertImage(item.id, fmt)
                }
            }
        } label: {
            Text("shelf.convert", bundle: .module)
        }
        Button {
            actions.compressToZip(ids)
        } label: {
            Text("shelf.compressZip", bundle: .module)
        }
        if item.name.lowercased().hasSuffix(".zip") {
            Button {
                actions.expandArchive(item.id)
            } label: {
                Text("shelf.expandZip", bundle: .module)
            }
        }
        Button {
            actions.copyTextOCR(item.id)
        } label: {
            Text("shelf.ocrCopy", bundle: .module)
        }
        Button {
            actions.removeBackground(item.id)
        } label: {
            Text("shelf.removeBackground", bundle: .module)
        }
        Button {
            actions.compressImage(item.id)
        } label: {
            Text("shelf.compressImage", bundle: .module)
        }
        if ids.count >= 2 {
            Button {
                actions.mergePDFs(ids)
            } label: {
                Text("shelf.mergePDF", bundle: .module)
            }
        }
        let lowerName = item.name.lowercased()
        if lowerName.hasSuffix(".mp4") || lowerName.hasSuffix(".mov") || lowerName.hasSuffix(".m4v") {
            Button {
                actions.compressVideo(item.id)
            } label: {
                Text("shelf.compressVideo", bundle: .module)
            }
            Button {
                actions.extractAudio(item.id)
            } label: {
                Text("shelf.extractAudio", bundle: .module)
            }
        }
        Button {
            actions.stageClipboardImage()
        } label: {
            Text("shelf.stageClipboard", bundle: .module)
        }
        Divider()
        Button(role: .destructive) {
            ids.forEach(actions.remove)
            selection.clear()
        } label: {
            Text("shelf.remove", bundle: .module)
        }
    }

    private static func urls(from providers: [NSItemProvider]) async -> [URL] {
        var urls: [URL] = []
        for provider in providers {
            if let url = try? await provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier) as? URL {
                urls.append(url)
            } else if let data = try? await provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier) as? Data,
                let url = URL(dataRepresentation: data, relativeTo: nil)
            {
                urls.append(url)
            }
        }
        return urls
    }
}
