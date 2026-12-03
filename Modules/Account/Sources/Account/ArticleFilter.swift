//
//  ArticleFilter.swift
//  Account
//

import Foundation
import Articles

public struct ArticleFilterRule: Codable, Hashable, Sendable {
	let author: String // trimmed, lowercased
	let feedID: String? // nil: every feed

	init(author: String, feedID: String?) {
		self.author = ArticleFilterRule.normalized(author)
		self.feedID = feedID
	}

	func matches(_ article: Article) -> Bool {
		if let feedID, feedID != article.feedID {
			return false
		}
		return article.authors?.contains { $0.name.map(Self.normalized) == author } ?? false
	}

	private static func normalized(_ name: String) -> String {
		name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
	}
}

/// Local training. Articles by a downvoted author disappear from every fetch and are marked read.
/// NewsBlur accounts also get the dislike sent to NewsBlur.
@MainActor public final class ArticleFilter {
	public static let shared = ArticleFilter()

	private static let defaultsKey = "articleFilterRules"

	// shortcut: rules live in UserDefaults, so they don't sync between devices; move to a file or CloudKit when that matters.
	private let defaults: UserDefaults
	private(set) var rules: Set<ArticleFilterRule>

	public var hasRules: Bool {
		!rules.isEmpty
	}

	init(defaults: UserDefaults = .standard) {
		self.defaults = defaults
		let data = defaults.data(forKey: Self.defaultsKey)
		self.rules = data.flatMap { try? JSONDecoder().decode(Set<ArticleFilterRule>.self, from: $0) } ?? []
	}

	// shortcut: first named author only, which is all NewsBlur provides; handle multiple authors if a feed needs it.
	public static func authorName(of article: Article) -> String? {
		article.authors?.compactMap(\.name).first { !$0.isEmpty }
	}

	public func matches(_ article: Article) -> Bool {
		rules.contains { $0.matches(article) }
	}

	func filter(_ articles: Set<Article>) -> Set<Article> {
		rules.isEmpty ? articles : articles.filter { !matches($0) }
	}

	/// Hide the authors of `articles`, in each article's feed or in every feed.
	/// Marks matching unread articles read, and sends the dislike to NewsBlur for NewsBlur articles.
	public func downvoteAuthors(of articles: [Article], everywhere: Bool) async {
		var changed = false
		for article in articles {
			guard let name = Self.authorName(of: article) else {
				continue
			}
			let rule = ArticleFilterRule(author: name, feedID: everywhere ? nil : article.feedID)
			guard rules.insert(rule).inserted else {
				continue
			}
			changed = true
			trainNewsBlur(article: article, author: name, everywhere: everywhere)
		}
		guard changed else {
			return
		}
		save()
		await markMatchingArticlesAsRead()
	}

	/// Forget all local rules. NewsBlur keeps what it was taught; undo that on newsblur.com.
	public func removeAllRules() {
		rules = []
		save()
	}

	/// Unread counts come from the database, so hidden articles must be read to stop counting.
	func markMatchingArticlesAsRead() async {
		for account in AccountManager.shared.activeAccounts {
			await account.markAllFilteredArticlesAsRead()
		}
	}
}

private extension ArticleFilter {

	func save() {
		guard let data = try? JSONEncoder().encode(rules) else {
			return
		}
		defaults.set(data, forKey: Self.defaultsKey)
	}

	func trainNewsBlur(article: Article, author: String, everywhere: Bool) {
		guard let delegate = article.account?.delegate as? NewsBlurAccountDelegate,
			  let feedID = article.feed?.externalID else {
			return
		}
		// Don't make the timeline wait for the network.
		Task {
			await delegate.dislikeAuthor(author, feedID: feedID, everywhere: everywhere)
		}
	}
}
