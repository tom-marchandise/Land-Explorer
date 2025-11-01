//
//  UnsplashService.swift
//  Land Explorer
//
//  Created by Tom Marchandise1 on 19/07/2025.
//

import Foundation

struct UnsplashImage: Codable {
    let urls: Urls

    struct Urls: Codable {
        let small: String
        let regular: String
    }
}

struct UnsplashSearchResponse: Codable {
    let results: [UnsplashImage]
}

class ImageSearchService {
    private let accessKey = "PO2sdmRSzKcLLYEWI22B339KHDP89SWDtU5XKlJQQjI"
    
    func searchImages(for query: String, completion: @escaping (Result<[URL], Error>) -> Void) {
        let urlString = "https://api.unsplash.com/search/photos?query=\(query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")&client_id=\(accessKey)&per_page=5"
        
        guard let url = URL(string: urlString) else {
            completion(.failure(NSError(domain: "Bad URL", code: 1)))
            return
        }

        URLSession.shared.dataTask(with: url) { data, _, error in
            if let error = error {
                completion(.failure(error))
                return
            }

            guard let data = data else {
                completion(.failure(NSError(domain: "No data", code: 2)))
                return
            }

            do {
                let decoded = try JSONDecoder().decode(UnsplashSearchResponse.self, from: data)
                let imageUrls = decoded.results.compactMap { URL(string: $0.urls.regular) }
                completion(.success(imageUrls))
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }
}
