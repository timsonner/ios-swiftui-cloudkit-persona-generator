#if canImport(SwiftUI)
import PersonaCore
import PhotosUI
import SwiftUI

struct PersonaEditorView: View {
    @Bindable var library: PersonaLibrary
    var editingID: UUID?

    @Environment(\.dismiss) private var dismiss
    @State private var draft = PersonaEditorDraft()
    @State private var validationErrors: [PersonaValidationError] = []
    @State private var saveError: String?
    @State private var isSaving = false
    @State private var showDiscardConfirm = false
    @State private var initialDraft = PersonaEditorDraft()

    @State private var avatarItem: PhotosPickerItem?
    @State private var galleryItems: [PhotosPickerItem] = []
    @State private var showCamera = false
    @State private var randomPortraitError: String?
    @State private var isDownloadingPortrait = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        PersonaUIImageView(
                            personaImage: draft.profileImage,
                            monogramSeed: draft.title.isEmpty ? "Persona" : draft.title
                        )
                        .frame(width: 120, height: 120)
                        .clipShape(Circle())
                        .accessibilityLabel("Profile photo")
                        Spacer()
                    }
                    PhotosPicker(selection: $avatarItem, matching: .images) {
                        Label("Choose Profile Photo", systemImage: "photo")
                    }
                    if CameraAvailability.isCameraAvailable {
                        Button("Take Photo") {
                            showCamera = true
                        }
                    } else {
                        Text("Camera is not available on this device.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Button {
                        Task { await downloadRandomPortrait() }
                    } label: {
                        if isDownloadingPortrait {
                            ProgressView()
                        } else {
                            Label("Random Portrait", systemImage: "sparkles")
                        }
                    }
                    if let randomPortraitError {
                        Text(randomPortraitError)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }

                Section("Details") {
                    TextField("Title", text: $draft.title)
                        .textContentType(.name)
                    fieldError(.title)
                    TextField("Name", text: $draft.name)
                    TextField("Headline", text: $draft.headline)
                    TextField("Bio", text: $draft.bio, axis: .vertical)
                        .lineLimit(3...8)
                    DatePicker(
                        "Birthday",
                        selection: Binding(
                            get: { draft.birthdate ?? Date() },
                            set: { draft.birthdate = $0 }
                        ),
                        displayedComponents: .date
                    )
                    Toggle("Favorite", isOn: $draft.isFavorite)
                        .sensoryFeedback(.selection, trigger: draft.isFavorite)
                }

                Section("Contact") {
                    TextField("Email", text: $draft.email)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                    fieldError(.email)
                    TextField("Phone", text: $draft.phone)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)
                    fieldError(.phone)
                    TextField("Website", text: $draft.website)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                    fieldError(.website)
                }

                Section("Gallery") {
                    PhotosPicker(
                        selection: $galleryItems,
                        maxSelectionCount: Persona.maxGalleryImages,
                        matching: .images
                    ) {
                        Label("Add Gallery Photos", systemImage: "photo.on.rectangle.angled")
                    }
                    if !draft.galleryImages.isEmpty {
                        ScrollView(.horizontal) {
                            HStack {
                                ForEach(Array(draft.galleryImages.enumerated()), id: \.offset) { index, image in
                                    PersonaUIImageView(personaImage: image, monogramSeed: draft.title)
                                        .frame(width: 72, height: 72)
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                        .overlay(alignment: .topTrailing) {
                                            Button {
                                                draft.galleryImages.remove(at: index)
                                            } label: {
                                                Image(systemName: "xmark.circle.fill")
                                            }
                                            .accessibilityLabel("Remove gallery image")
                                        }
                                }
                            }
                        }
                    }
                    fieldError(.galleryImages)
                }

                if let saveError {
                    Section {
                        Text(saveError)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(editingID == nil ? "New Persona" : "Edit Persona")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if draft != initialDraft {
                            showDiscardConfirm = true
                        } else {
                            dismiss()
                        }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task { await save() }
                    } label: {
                        if isSaving {
                            ProgressView()
                        } else {
                            Text("Save")
                        }
                    }
                    .disabled(isSaving || !canSave)
                }
            }
            .confirmationDialog("Discard changes?", isPresented: $showDiscardConfirm, titleVisibility: .visible) {
                Button("Discard", role: .destructive) {
                    dismiss()
                }
            }
            .onAppear {
                if let editingID, let persona = library.persona(id: editingID) {
                    draft = PersonaEditorDraft.from(persona: persona)
                }
                initialDraft = draft
            }
            .onChange(of: avatarItem) { _, item in
                Task { await loadAvatar(from: item) }
            }
            .onChange(of: galleryItems) { _, items in
                Task { await loadGallery(from: items) }
            }
            #if canImport(UIKit)
            .sheet(isPresented: $showCamera) {
                CameraImagePicker { data in
                    if let processed = PersonaImageProcessing.personaImage(from: data) {
                        draft.profileImage = processed
                    }
                }
            }
            #endif
        }
    }

    private var canSave: Bool {
        library.validate(draft: draft).isEmpty && !draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    @ViewBuilder
    private func fieldError(_ field: PersonaField) -> some View {
        if let message = validationErrors.first(where: { $0.field == field })?.message {
            Text(message)
                .font(.footnote)
                .foregroundStyle(.red)
        }
    }

    private func save() async {
        validationErrors = library.validate(draft: draft)
        guard validationErrors.isEmpty else {
            return
        }
        isSaving = true
        saveError = nil
        do {
            try await library.save(draft: draft, editingID: editingID)
            isSaving = false
            dismiss()
        } catch let error as PersonaError {
            isSaving = false
            if case let .validation(errors) = error {
                validationErrors = errors
            } else {
                saveError = String(describing: error)
            }
        } catch {
            isSaving = false
            saveError = error.localizedDescription
        }
    }

    private func loadAvatar(from item: PhotosPickerItem?) async {
        guard let item, let data = try? await item.loadTransferable(type: Data.self) else {
            return
        }
        #if canImport(UIKit)
        if let processed = PersonaImageProcessing.personaImage(from: data) {
            draft.profileImage = processed
        }
        #endif
    }

    private func loadGallery(from items: [PhotosPickerItem]) async {
        var images: [PersonaImage] = []
        for item in items.prefix(Persona.maxGalleryImages) {
            guard let data = try? await item.loadTransferable(type: Data.self) else {
                continue
            }
            #if canImport(UIKit)
            if let processed = PersonaImageProcessing.personaImage(from: data) {
                images.append(processed)
            }
            #endif
        }
        if !images.isEmpty {
            draft.galleryImages = images
        }
    }

    private func downloadRandomPortrait() async {
        isDownloadingPortrait = true
        randomPortraitError = nil
        defer { isDownloadingPortrait = false }
        do {
            let data = try await RandomPortraitDownloader.download()
            #if canImport(UIKit)
            if let processed = PersonaImageProcessing.personaImage(from: data) {
                draft.profileImage = processed
            } else {
                randomPortraitError = "Could not process portrait image."
            }
            #endif
        } catch {
            randomPortraitError = "Download failed. Check your connection and try again."
        }
    }
}
#endif