import SwiftUI
import SwiftUIIntrospect

struct ResponseStatus: Identifiable {
    let id = UUID()
    let message: LocalizedStringKey
    var success = false
}

struct InteractView: View {
    private let songsPublisher = NotificationCenter.default.publisher(for: .songsFetched)

    @State
    private var isAnimating = false

    @State
    private var name = ""

    @State
    private var nameError: String? = nil

    @FocusState
    private var nameFocused: Bool

    @State
    private var radioShowType: Metadata.RadioShowType = .playlist

    private var isPlaylist: Bool { radioShowType == .playlist }

    private func nameValidate() -> Bool {
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            nameError = String(localized: "interact.required")
            return false
        }

        if name.count < 3 {
            nameError = String(localized: "interact.name.too_short")
            return false
        }

        nameError = ""
        return true
    }

    @State
    private var song = ""

    @State
    private var songError: String? = nil

    @FocusState
    private var songFocused: Bool

    @State
    private var options: [Song] = []

    @State
    private var songFile = ""

    private var filteredOptions: [Song] {
        if song.isEmpty {
            return []
        }

        return options.filter { String(describing: $0).localizedCaseInsensitiveContains(song) }
    }

    @State
    private var songDropdownState = 0

    private var songDropdownVisible: Bool {
        isPlaylist && songFocused && songDropdownState == 1 && !filteredOptions.isEmpty
    }

    private func songValidate() -> Bool {
        if isPlaylist && songFile.isEmpty {
            songError = String(localized: "interact.required")
            return false
        }

        if !isPlaylist && song.isEmpty && message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            songError = String(localized: "interact.song.required")
            return false
        }

        songError = ""
        return true
    }

    @State
    private var message = ""

    @State
    private var messageError: String? = nil

    @FocusState
    private var messageFocused: Bool

    private func messageValidate() -> Bool {
        if !isPlaylist && song.isEmpty && message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            messageError = String(localized: "interact.message.required")
            return false
        }

        if !message.isEmpty && message.count < 10 {
            messageError = String(localized: "interact.message.too_short")
            return false
        }

        messageError = ""
        return true
    }

    private func resolveBorderColor(_ error: String?) -> Color {
        return (error?.isEmpty ?? true) ? Color("JHBorderColor") : .red
    }

    @State
    private var isMakingSongRequest = false

    @State
    private var isFetchingSongs = true

    @State
    private var responseStatus = ResponseStatus(message: "")

    @State
    private var isDone = false

    private func makeSongRequest() {
        isMakingSongRequest = true

        var request = URLRequest(url: URL(string: ConfigFetcher.getConfig(isPlaylist ? "offlineInteractUrl" : "interactUrl") as! String)!)
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpMethod = "POST"

        request.httpBody = isPlaylist ? [
            "name": name,
            "file": songFile,
            "message": message,
        ].percentEncoded() : [
            "nome": name,
            "pedido": song,
            "recado": message,
        ].percentEncoded()

        let task = URLSession.shared.dataTask(with: request) { data, _, error in
            DispatchQueue.main.async {
                guard let data = data, error == nil else {
                    print("error", error ?? "Unknown error")
                    responseStatus = ResponseStatus(message: "error_long")
                    isDone = true
                    isMakingSongRequest = false
                    return
                }

                let responseString = String(data: data, encoding: .utf8) ?? "error_long"

                guard isPlaylist ? responseString.isEmpty : responseString == "true" else {
                    responseStatus = ResponseStatus(message: LocalizedStringKey(responseString))
                    isDone = true
                    isMakingSongRequest = false
                    return
                }

                responseStatus = ResponseStatus(message: isPlaylist ? "interact.success.playlist" : "interact.success", success: true)
                isDone = true
                isMakingSongRequest = false
            }
        }

        task.resume()
    }

    @Environment(\.dismiss)
    private var dismiss

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                ScrollView {
                    VStack(spacing: 0) {
                        Text(
                            isPlaylist
                            ? "interact.blurb.playlist"
                            : radioShowType == .podcast
                            ? "interact.blurb.podcast"
                            : "interact.blurb.live"
                        )
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 20)

                        if radioShowType != .podcast {
                            TextField("interact.name", text: $name)
                                .autocapitalization(.words)
                                .autocorrectionDisabled()
                                .focused($nameFocused)
                                .textFieldStyle(.plain)
                                .padding(10)
                                .background(Color("JHBackgroundColor3"))
                                .clipShape(.rect(cornerRadius: 8))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 8)
                                        .strokeBorder(resolveBorderColor(nameError), lineWidth: 1)
                                }
                                .onChange(of: name) { _, _ in
                                    if !(nameError?.isEmpty ?? true) {
                                        let _ = nameValidate()
                                    }
                                }
                                .onChange(of: nameFocused) { _, newValue in
                                    if !newValue {
                                        let _ = nameValidate()
                                    }
                                }

                            ErrorMessageView(error: nameError)

                            ZStack {
                                TextField("interact.song", text: $song)
                                    .autocapitalization(.none)
                                    .autocorrectionDisabled()
                                    .focused($songFocused)
                                    .textFieldStyle(.plain)
                                    .padding(10)
                                    .background(Color("JHBackgroundColor3"))
                                    .clipShape(.rect(
                                        topLeadingRadius: 8,
                                        bottomLeadingRadius: songDropdownVisible ? 0 : 8,
                                        bottomTrailingRadius: songDropdownVisible ? 0 : 8,
                                        topTrailingRadius: 8,
                                    ))
                                    .overlay {
                                        UnevenRoundedRectangle(cornerRadii: .init(
                                            topLeading: 8,
                                            bottomLeading: songDropdownVisible ? 0 : 8,
                                            bottomTrailing: songDropdownVisible ? 0 : 8,
                                            topTrailing: 8,
                                        ))
                                        .strokeBorder(resolveBorderColor(songError), lineWidth: 1)
                                    }
                                    .padding(.top, 20)
                                    .zIndex(2)
                                    .onChange(of: song) { _, _ in
                                        if !(songError?.isEmpty ?? true) {
                                            let _ = songValidate()
                                        }
                                        if !isPlaylist && !(messageError?.isEmpty ?? true) {
                                            let _ = messageValidate()
                                        }
                                        songDropdownState = max(1, songDropdownState - 1)

                                        if songDropdownState < 2 {
                                            songFile = ""
                                        }
                                    }
                                    .onChange(of: songFocused) { _, newValue in
                                        guard !newValue else {
                                            return
                                        }

                                        let _ = songValidate()

                                        if isPlaylist && songFile.isEmpty {
                                            song = ""
                                        }
                                    }
                                    .onReceive(NotificationCenter.default.publisher(for: UITextField.textDidBeginEditingNotification)) { obj in
                                        if !isPlaylist {
                                            return
                                        }
                                        if let textField = obj.object as? UITextField {
                                            textField.selectedTextRange = textField.textRange(from: textField.beginningOfDocument, to: textField.endOfDocument)
                                        }
                                    }
                                if songDropdownVisible {
                                    List {
                                        ForEach(filteredOptions, id: \.self) { option in
                                            Button {
                                                song = String(describing: option)
                                                songFile = option.path ?? ""
                                                songDropdownState = 3
                                            } label: {
                                                HStack {
                                                    AsyncImage(url: option.cover) { phase in
                                                        switch phase {
                                                        case .success(let image):
                                                            image
                                                                .resizable()
                                                                .scaledToFill()
                                                        default:
                                                            ZStack {
                                                                Rectangle()
                                                                    .fill(.jhBorder)
                                                                    .aspectRatio(contentMode: .fit)
                                                                Image(systemName: "music.note")
                                                                    .opacity(0.5)
                                                            }
                                                        }
                                                    }
                                                    .frame(width: 48, height: 48)
                                                    .clipShape(.rect(cornerRadius: 4))

                                                    VStack(alignment: .leading, spacing: 0) {
                                                        Spacer(minLength: 0)
                                                        Text(option.title)
                                                            .lineLimit(1)
                                                            .truncationMode(.tail)
                                                            .bold()
                                                        Spacer(minLength: 0)
                                                        if !option.artist.isEmpty {
                                                            Text(option.artist)
                                                                .lineLimit(1)
                                                                .truncationMode(.tail)
                                                            Spacer(minLength: 0)
                                                        }
                                                        if !option.album.isEmpty {
                                                            Text(option.album)
                                                                .lineLimit(1)
                                                                .truncationMode(.tail)
                                                                .italic()
                                                            Spacer(minLength: 0)
                                                        }
                                                    }
                                                    .font(.caption)
                                                    .foregroundColor(Color("JHForegroundColor"))
                                                }
                                            }
                                            .listRowSeparatorTint(Color("JHBorderColor"))
                                            .listRowBackground(Color("JHBackgroundColor3"))
                                        }
                                    }
                                    .listStyle(.plain)
                                    .tintIndicator()
                                    .frame(maxHeight: 200)
                                    .background(Color("JHBackgroundColor3"))
                                    .clipShape(.rect(
                                        bottomLeadingRadius: 8,
                                        bottomTrailingRadius: 8,
                                    ))
                                    .overlay {
                                        UnevenRoundedRectangle(cornerRadii: .init(
                                            bottomLeading: 8,
                                            bottomTrailing: 8,
                                        ))
                                        .strokeBorder(Color("JHBorderColor"), lineWidth: 1)
                                    }
                                    .padding(.bottom, -200)
                                    .offset(y: 30)
                                    .shadow(color: .black.opacity(0.25), radius: 30, y: 30)
                                    .ignoresSafeArea()
                                }
                            }
                            .zIndex(1)
                            ErrorMessageView(error: songError)

                            TextEditor(text: $message)
                                .disabled(radioShowType == .podcast)
                                .accessibilityLabel("interact.message")
                                .focused($messageFocused)
                                .padding(5)
                                .frame(height: 135)
                                .scrollContentBackground(.hidden)
                                .background(Color("JHBackgroundColor3"))
                                .clipShape(.rect(cornerRadius: 8))
                                .overlay {
                                    ZStack(alignment: .topLeading) {
                                        RoundedRectangle(cornerRadius: 8)
                                            .strokeBorder(resolveBorderColor(messageError), lineWidth: 1)
                                        if message.isEmpty {
                                            Text("interact.message")
                                                .offset(x: 10, y: 13)
                                                .opacity(0.25)
                                        }
                                    }
                                }
                                .padding(.top, 20)
                                .onChange(of: message) { _, _ in
                                    if !isPlaylist && !(songError?.isEmpty ?? true) {
                                        let _ = songValidate()
                                    }
                                    if !(messageError?.isEmpty ?? true) {
                                        let _ = messageValidate()
                                    }
                                }
                                .onChange(of: messageFocused) { _, newValue in
                                    if !newValue {
                                        let _ = messageValidate()
                                    }
                                }
                            ErrorMessageView(error: messageError)

                            Button("interact.send") {
                                let messageValid = messageValidate()
                                if !messageValid {
                                    messageFocused = true
                                }

                                let songValid = songValidate()
                                if !songValid {
                                    songFocused = true
                                }

                                let nameValid = nameValidate()
                                if !nameValid {
                                    nameFocused = true
                                }

                                if nameValid && songValid && messageValid {
                                    makeSongRequest()
                                }
                            }
                            .disabled(isMakingSongRequest)
                            .alert(
                                responseStatus.success ? "success" : "error",
                                isPresented: $isDone,
                                presenting: responseStatus,
                            ) { details in
                                Button("ok") {
                                    if details.success {
                                        dismiss()
                                        name = ""
                                        nameError = nil
                                        song = ""
                                        songFile = ""
                                        songError = nil
                                        message = ""
                                        messageError = nil
                                    }
                                }
                            } message: { details in
                                Text(details.message)
                            }
                            .buttonStyle(.glassProminent)
                            .foregroundStyle(.white)
                            .controlSize(.extraLarge)
                            .padding(.top, 20)

                            Spacer()
                        }

                        Rectangle()
                            .opacity(0)
                            .frame(height: 1)
                    }
                    .frame(minHeight: geometry.size.height)
                    .padding(.horizontal, 20)
                    .hideKeyboardOnTap()
                    .redacted(reason: isFetchingSongs ? .placeholder : [])
                }
                .tintIndicator()
                .background(Color("JHBackgroundColor3"))
                .navigationTitle("interact")
                .navigationBarTitleDisplayMode(.inline)
                .scrollDismissesKeyboard(.interactively)
                .toolbar {
                    Button(role: .close) {
                        dismiss()
                    }
                }
            }
            .opacity(isFetchingSongs && isAnimating ? 0.5 : 1.0)
            .task {
                radioShowType = MetadataFetcher.currentData?.program.type ?? .playlist

                if isPlaylist {
                    isFetchingSongs = true
                    SongsFetcher.fetch()
                    return
                }

                isFetchingSongs = false
            }
            .onAppear {
                if isFetchingSongs {
                    withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                        isAnimating = true
                    }
                }
            }
            .onReceive(songsPublisher) { notification in
                options = notification.userInfo?["songs"] as? [Song] ?? []
                isFetchingSongs = false
            }
        }
    }
}

struct ErrorMessageView: View {
    let error: String?

    var body: some View {
        Text(verbatim: error ?? "")
            .font(.footnote)
            .foregroundStyle(Color.red)
            .frame(maxWidth: .infinity, maxHeight: 0, alignment: .topLeading)
            .padding(.leading, 8)
    }
}

#Preview {
    @Previewable
    @State
    var router = NavigationRouter()

    NavigationStack(path: $router.path) {
        InteractView()
            .navigationDestination(for: URL.self) { url in
                WebPageView(url: url)
            }
    }
}
