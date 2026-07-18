import AlgoliaSearch
import Foundation

class SearchFetcher {
    private static var client: SearchClient?

    static func search(_ query: String, page: Int) async -> SearchResponse<Hit>? {
        if client == nil {
            client = try! SearchClient(
                appID: ConfigFetcher.getConfig("algoliaApp") as! String,
                apiKey: ConfigFetcher.getConfig("algoliaKey") as! String,
            )
        }

        do {
            let results: SearchResponse<Hit> = try await client!.searchSingleIndex(
                indexName: ConfigFetcher.getConfig("algoliaIndex") as! String,
                searchParams: .searchSearchParamsObject(
                    SearchSearchParamsObject(
                        query: query,
                        page: page,
                        attributesToRetrieve: ["title", "path", "cover", "category"],
                        attributesToHighlight: ["title", "body"],
                        attributesToSnippet: ["body:15"],
                        highlightPreTag: "<mark>",
                        highlightPostTag: "</mark>",
                        snippetEllipsisText: "…",
                        hitsPerPage: 60,
                        ignorePlurals: .bool(true),
                        advancedSyntax: true,
                    )
                )
            )

            return results
        } catch {
            print(error)
        }

        return nil
    }
}
