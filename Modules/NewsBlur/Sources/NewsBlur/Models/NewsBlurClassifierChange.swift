//
//  NewsBlurClassifierChange.swift
//  Account
//

import Foundation
import RSWeb

/// Body for POST classifier/save: train NewsBlur to hide stories by an author.
struct NewsBlurClassifierChange {
	let author: String
	let feedID: String
	/// Applies to every feed. NewsBlur requires Premium Archive for this.
	let global: Bool
}

extension NewsBlurClassifierChange: NewsBlurDataConvertible {
	var asData: Data? {
		var postData = URLComponents()
		postData.queryItems = [
			URLQueryItem(name: "feed_id", value: feedID),
			URLQueryItem(name: "dislike_author", value: author),
			global ? URLQueryItem(name: "scope", value: "global") : nil
		].compactMap { $0 }

		return postData.enhancedPercentEncodedQuery?.data(using: .utf8)
	}
}

struct NewsBlurClassifierResponse: Decodable, Sendable {
	let code: Int
	let message: String?
}
