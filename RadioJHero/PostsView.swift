import SwiftUI

struct PostsView: View {
    @Environment(NavigationRouter.self)
    private var router

    @State
    private var posts: [Post] = []

    private var formatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = getLocale()
        formatter.setLocalizedDateFormatFromTemplate("MMMd")

        return formatter
    }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 320))], alignment: .leading) {
                if posts.count == 0 {
                    ForEach(0..<60) { _ in
                        PostItemView(isLoading: true)
                    }
                } else {
                    ForEach(posts) { post in
                        PostItemView(
                            title: post.title.parsePmDoc(),
                            subtitle: post.subtitle.parsePmDoc(),
                            category: post.category,
                            date: formatter.string(from: post.date),
                            image: post.coverImage,
                        )
                        .onTapGesture {
                            router.navigate(to: post.link)
                        }
                    }
                }
                ProgressView()
                    .tint(.accentColor)
                    .controlSize(.large)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .task {
                        PostsFetcher.fetch { posts, _ in
                            if let posts = posts {
                                self.posts.append(contentsOf: posts)
                            }
                        }
                    }
            }
        }
        .scrollDisabled(posts.count == 0)
        .tintIndicator()
        .background(Color("JHBackgroundColor"))
        .logoNavigationBar()
        .navigationTitle("posts")
        .refreshable {
            self.posts = []

            PostsFetcher.fetch(reset: true) { posts, _ in
                if let posts = posts {
                    self.posts = posts
                }
            }
        }
        .onAppear {
            UIRefreshControl.appearance().tintColor = UIColor(named: "AccentColor")
        }
        .tint(.accentColor)
        .task {
            PostsFetcher.fetch(reset: true) { posts, _ in
                if let posts = posts {
                    self.posts = posts
                }
            }
        }
    }
}

#Preview {
    @Previewable
    @State
    var router = NavigationRouter()

    NavigationStack(path: $router.path) {
        PostsView()
            .navigationDestination(for: URL.self) { url in
                WebPageView(url: url)
            }
    }
    .environment(router)
}
