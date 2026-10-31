//\n

import SwiftUI

struct PostItemView: View {
    @State
    private var parsedTitle = AttributedString()

    @State
    private var parsedSubtitle = AttributedString()

    @State
    private var isAnimating = false

    @ScaledMetric
    var titleFontSize: CGFloat = 16

    @ScaledMetric
    var subtitleFontSize: CGFloat = 12

    let title: String
    let subtitle: String
    let category: String
    let date: String
    let image: URL
    let isLoading: Bool

    init(
        title: String = "Post title, which can occupy a maximum of <em>two</em> lines",
        subtitle: String = "Post subtitle, which can occupy a maximum of two lines as well.",
        category: String = "Post Column",
        date: String = "Post Date",
        image: URL = URL(string: "about:blank")!,
        isLoading: Bool = false,
    ) {
        self.title = title
        self.subtitle = subtitle
        self.category = category
        self.date = date
        self.image = image
        self.isLoading = isLoading
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            if !category.isEmpty {
                Text(verbatim: category)
                    .font(.callout)
                    .foregroundStyle(.accent)
            }
            HStack {
                ZStack(alignment: .bottom) {
                    AsyncImage(url: image) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                        default:
                            Rectangle()
                                .fill(.secondary)
                                .frame(width: 75, height: 75)
                                .opacity(0.25)

                        }
                    }
                    .aspectRatio(1.0, contentMode: .fit)
                    .frame(width: 75, height: 75)

                    if !date.isEmpty {
                        VStack {
                            Spacer()
                            Text(verbatim: date)
                                .font(.caption)
                                .dynamicTypeSize(.xSmall)
                                .padding(.vertical, 5)
                                .shadow(radius: 1, y: 1)
                        }
                        .colorScheme(.dark)
                        .frame(width: 75, height: 50)
                        .background {
                            LinearGradient(
                                colors: [.clear, .black],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .opacity(isLoading ? 0.25 : 1)
                        }
                    }
                }
                .clipShape(.rect(cornerRadius: 5))

                VStack(alignment: .leading, spacing: 2) {
                    Text(parsedTitle)
                        .bold()
                        .lineLimit(2)
                        .truncationMode(.tail)
                    Text(parsedSubtitle)
                        .lineLimit(2)
                    .truncationMode(.tail)
                }
                .task {
                    if isLoading {
                        withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                            isAnimating = true
                        }
                    }

                    parsedTitle = await Task.detached(priority: .userInitiated) {
                        await attributedStringFromHTML(title, titleFontSize)
                    }.value

                    parsedSubtitle = await Task.detached(priority: .userInitiated) {
                        await attributedStringFromHTML(subtitle, subtitleFontSize)
                    }.value
                }
            }
        }
        .opacity(isAnimating ? 0.5 : 1)
        .redacted(reason: isLoading ? .placeholder : [])
        .padding(.horizontal, 15)
        .padding(.vertical, 10)
    }
}

#Preview {
    PostItemView()
}
