#if canImport(SwiftUI)
import PersonaCore
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct PersonaDetailView: View {
    @Bindable var library: PersonaLibrary
    var personaID: UUID
    var initialPersona: Persona

    @State private var showingDeleteConfirm = false
    @State private var gallerySelection: PersonaImage?
    @Environment(\.dismiss) private var dismiss

    private var persona: Persona {
        library.persona(id: personaID) ?? initialPersona
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                PersonaUIImageView(personaImage: persona.profileImage, monogramSeed: persona.title)
                    .frame(maxWidth: .infinity)
                    .frame(height: 280)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(alignment: .bottomTrailing) {
                        favoriteButton
                            .padding(12)
                    }
                    .accessibilityLabel("Profile image for \(persona.title)")

                VStack(alignment: .leading, spacing: 8) {
                    Text(persona.name.isEmpty ? persona.title : persona.name)
                        .font(.title.bold())
                    if !persona.headline.isEmpty {
                        Text(persona.headline)
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }
                    Text(persona.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(BrandChrome.glassBlue)
                }

                if !persona.bio.isEmpty {
                    Text(persona.bio)
                        .font(.body)
                }

                if let birthdate = persona.birthdate {
                    LabeledContent("Birthday", value: birthdate, format: .dateTime.month().day().year())
                }

                contactSection
                gallerySection
            }
            .padding()
        }
        .background(BrandChrome.heroGradient.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                ShareLink(
                    item: exportText,
                    preview: SharePreview(persona.title, image: sharePreviewImage)
                ) {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
                Button("Edit") {
                    library.editorPersonaID = personaID
                    library.isPresentingEditor = true
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button(role: .destructive) {
                showingDeleteConfirm = true
            } label: {
                Text("Delete Persona")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .padding()
            .background(.bar)
        }
        .confirmationDialog("Delete persona?", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                Task {
                    await library.deletePersona(id: personaID)
                    dismiss()
                }
            }
        }
        .sheet(isPresented: $library.isPresentingEditor) {
            PersonaEditorView(library: library, editingID: library.editorPersonaID)
        }
        .fullScreenCover(item: $gallerySelection) { image in
            GalleryFullScreenView(image: image)
        }
    }

    private var favoriteButton: some View {
        Button {
            Task {
                await library.toggleFavorite(id: personaID)
            }
        } label: {
            Image(systemName: persona.isFavorite ? "star.fill" : "star")
                .font(.title2)
                .padding(10)
                .background(.ultraThinMaterial, in: Circle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: persona.isFavorite)
        .accessibilityLabel(persona.isFavorite ? "Remove favorite" : "Mark favorite")
    }

    @ViewBuilder
    private var contactSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !persona.email.isEmpty, let url = URL(string: "mailto:\(persona.email)") {
                Link(destination: url) {
                    Label(persona.email, systemImage: "envelope")
                }
            }
            if !persona.phone.isEmpty, let url = URL(string: "tel:\(persona.phone.filter { $0.isNumber || $0 == "+" })") {
                Link(destination: url) {
                    Label(persona.phone, systemImage: "phone")
                }
            }
            if let website = PersonaValidator.normalizedWebsite(persona.website), let url = URL(string: website) {
                Link(destination: url) {
                    Label(website, systemImage: "globe")
                }
            }
        }
        .font(.body)
    }

    @ViewBuilder
    private var gallerySection: some View {
        if !persona.galleryImages.isEmpty {
            Text("Gallery")
                .font(.headline)
            let columns = [GridItem(.adaptive(minimum: 96), spacing: 12)]
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(Array(persona.galleryImages.enumerated()), id: \.offset) { _, image in
                    Button {
                        gallerySelection = image
                    } label: {
                        galleryThumbnail(image)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Gallery image")
                }
            }
        }
    }

    @ViewBuilder
    private func galleryThumbnail(_ image: PersonaImage) -> some View {
        PersonaUIImageView(personaImage: image, monogramSeed: persona.title)
            .frame(height: 96)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var exportText: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return PersonaExport.plainTextSummary(for: persona, dateFormatter: formatter)
    }

    #if canImport(UIKit)
    private var sharePreviewImage: Image? {
        guard let profile = persona.profileImage, let uiImage = UIImage(data: profile.data) else {
            return nil
        }
        return Image(uiImage: uiImage)
    }
    #else
    private var sharePreviewImage: Image? { nil }
    #endif
}

extension PersonaImage: Identifiable {
    public var id: String {
        data.base64EncodedString()
    }
}

struct GalleryFullScreenView: View {
    var image: PersonaImage
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            PersonaUIImageView(personaImage: image, monogramSeed: "Gallery")
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Button("Done") {
                dismiss()
            }
            .padding()
            .foregroundStyle(.white)
        }
    }
}
#endif