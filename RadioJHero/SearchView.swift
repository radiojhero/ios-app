import AlgoliaCore
import AlgoliaSearch
import SwiftUI

struct SearchView: View {
    @Environment(NavigationRouter.self)
    private var router

    @State
    private var searchText = ""

    @State
    private var isSearching = false

    @State
    private var results: SearchResponse<Hit>? = nil

    @State
    private var page = 0

    var body: some View {
        ScrollView {
            if isSearching {
                Text("search.results_blurb \(0) \(0)")
                    .font(.caption)
                    .padding(.horizontal, 15)
                    .redacted(reason: .placeholder)
            } else if let results = results {
                let hitCount = results.nbHits ?? 0
                let processingTime = results.processingTimeMS ?? 0

                Text("search.results_blurb \(hitCount) \(processingTime)")
                    .font(.caption)
                    .padding(.horizontal, 15)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 320))], alignment: .leading) {
                if isSearching {
                    ForEach(0..<60) { _ in
                        PostItemView(isLoading: true)
                    }
                } else if let results = results {
                    let hitCount = results.nbHits ?? 0

                    ForEach(results.hits, id: \.objectID) { hit in
                        HitButton(hit: hit) {
                            let host = ConfigFetcher.getConfig("host") as! String
                            let path = hit.additionalProperties["path"]!.value as! String
                            router.navigate(to: URL(string: "https://\(host)\(path)")!)
                        }
                    }

                    if hitCount > 60 {
                        ProgressView()
                            .tint(.accentColor)
                            .controlSize(.large)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .task {
                                page += 1
                                if let results = await SearchFetcher.search(searchText, page: page) {
                                    if searchText == results.query {
                                        self.results!.hits.append(contentsOf: results.hits)
                                    }
                                }
                            }
                    }
                }
            }
        }
        .tintIndicator()
        .background(Color("JHBackgroundColor"))
        .logoNavigationBar()
        .navigationTitle("search")
        .scrollDismissesKeyboard(.interactively)
        .searchable(text: $searchText, prompt: "search.prompt")
        .onChange(of: searchText) { _, newValue in
            guard !newValue.isEmpty else {
                results = nil
                return
            }

            Task {
                isSearching = true
                page = 0
                let results = await SearchFetcher.search(searchText, page: 0)

                if searchText == results?.query {
                    self.results = results
                }

                isSearching = false
            }
        }
    }
}

fileprivate struct HitButton: View {
    let hit: Hit
    let action: () -> Void

    private func extractHighlight(_ highlightResult: SearchHighlightResult) -> String {
        return switch highlightResult {
        case .searchHighlightResultOption(let option): option.value
        default: ""
        }
    }

    private func extractSnippet(_ snippetResult: SearchSnippetResult) -> String {
        return switch snippetResult {
        case .searchSnippetResultOption(let option): option.value
        default: ""
        }
    }

    var body: some View {
        let title = extractHighlight(hit.highlightResult!["title"]!)
        let subtitle = extractSnippet(hit.snippetResult!["body"]!)
        let category = hit.additionalProperties["category"]?.value as! String
        let image = URL(string: hit.additionalProperties["cover"]?.value as? String ?? "about:blank")!

        PostItemView(
            title: title,
            subtitle: subtitle,
            category: category,
            date: "",
            image: image,
        )
        .onTapGesture(perform: action)
    }
}

#Preview {
    @Previewable
    @State
    var router = NavigationRouter()

    NavigationStack(path: $router.path) {
        SearchView()
            .navigationDestination(for: URL.self) { url in
                WebPageView(url: url)
            }
    }
    .environment(router)
}
