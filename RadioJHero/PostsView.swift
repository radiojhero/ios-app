import SwiftUI

struct PostsView: View {
    @State
    private var router = NavigationRouter()

    @State
    private var posts: [Post] = []

    private var formatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = getLocale()
        formatter.setLocalizedDateFormatFromTemplate("MMMd")

        return formatter
    }

    var body: some View {
        NavigationStack(path: $router.path) {
            List {
                Group {
                    if posts.count == 0 {
                        ForEach(0..<60) { _ in
                            PostItemView(isLoading: true)
                        }
                    } else {
                        ForEach(posts) { post in
                            Button {
                                router.navigate(to: post.link)
                            } label: {
                                PostItemView(
                                    title: post.title.parsePmDoc(),
                                    subtitle: post.subtitle.parsePmDoc(),
                                    category: post.category,
                                    date: formatter.string(from: post.date),
                                    image: post.coverImage,
                                )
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
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color("JHBackgroundColor"))
            }
            .disabled(posts.count == 0)
            .listStyle(.plain)
            .tintIndicator()
            .background(Color("JHBackgroundColor"))
            .logoNavigationBar()
            .navigationTitle("posts")
            .handleDeepLinks()
            .refreshable {
                self.posts = []

                PostsFetcher.fetch(reset: true) { posts, _ in
                    if let posts = posts {
                        self.posts = posts
                    }
                }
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
        .environment(router)
    }
}

#Preview {
    PostsView()
}
