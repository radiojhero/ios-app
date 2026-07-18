//
//  PostFetcher.swift
//  RadioJHero
//
//  Created by Armando Meziat on 03/08/20.
//  Copyright © 2020 Rádio J-Hero. All rights reserved.
//

import Foundation

struct PostsData: Codable {
    struct Category: Codable {
        var id: String
        var title: String
        var slug: String
    }

    struct File: Codable {
        var url: String
    }

    struct RevisionData: Codable {
        var title: String
        var lead: String
        var sticky: Bool
        var publishedAt: String
        var cover: File
        var category: Category
    }

    struct RevisionsNode: Codable {
        var node: RevisionData
    }

    struct RevisionsEdge: Codable {
        var edges: [RevisionsNode]
    }

    struct PostData: Codable {
        var id: String
        var slug: String
        var revisionsConnection: RevisionsEdge
    }

    struct Data: Codable {
        var posts: [PostData]
    }

    var data: Data
}

struct Post: Identifiable {
    var id: String
    var title: String
    var subtitle: String
    var category: String
    var coverImage: URL
    var link: URL
    var date: Date
}

class PostsFetcher {
    private static let query = """
    query GetPosts($offset: Int! = 0) {
      posts(
        where: { status: PUBLISHED, type: ARTICLE, deletedAt: null }
        options: {
          limit: 60
          offset: $offset
          sort: [{ sticky: DESC }, { publishedAt: DESC }]
        }
      ) {
        id
        slug
        revisionsConnection(where: { edge: { status: CURRENT } }) {
          edges {
            node {
              title
              lead
              sticky
              publishedAt
              cover {
                url
              }
              category {
                id
                title
                slug
              }
            }
          }
        }
      }
    }
    """
    private static let urlSession = URLSession(configuration: .default)
    private static var offset = 0
    private static var dateFormatter: ISO8601DateFormatter {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        return formatter
    }
    private static var yearMonthFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en")
        formatter.dateFormat = "yyyy/MM"

        return formatter
    }

    static func fetch(reset: Bool = false, completionHandler: @escaping (_ metadata: [Post]?, _ error: Error?) -> Void) {
        if reset {
            offset = 0
        }

        let url = URL(string: ConfigFetcher.getConfig("postsUrl") as! String)!
        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpMethod = "POST"
        request.httpBody = try! JSONSerialization.data(withJSONObject: [
            "query": query,
            "operationName": "GetPosts",
            "variables": [
                "offset": offset
            ]
        ], options: [])

        let task = urlSession.dataTask(with: request) { data, _, error in
            guard let data = data else {
                print("Error while fetching posts: \(error!)")
                completionHandler(nil, error)
                return
            }

            do {
                let posts = try JSONDecoder().decode(PostsData.self, from: data).data.posts.map { item in
                    let post = item.revisionsConnection.edges.first?.node
                    let date = dateFormatter.date(from: post?.publishedAt ?? "") ?? Date()

                    return Post(
                        id: item.id,
                        title: post?.title ?? "???",
                        subtitle: post?.lead ?? "???",
                        category: post?.category.title ?? "???",
                        coverImage: URL(string: post?.cover.url ?? "about:blank")!,
                        link: URL(string: "https://\(ConfigFetcher.getConfig("host")!)/\(post?.category.slug ?? "")/\(yearMonthFormatter.string(from: date))/\(item.slug)")!,
                        date: date,
                    )
                }
                offset += 60
                print("Posts fetched and parsed.")
                DispatchQueue.main.async {
                    completionHandler(posts, nil)
                }
            } catch {
                print("Error while parsing posts: \(String(decoding: data, as: UTF8.self)) \(error)")
                completionHandler(nil, error)
            }
        }

        print("Fetching posts...")
        task.resume()
    }
}
