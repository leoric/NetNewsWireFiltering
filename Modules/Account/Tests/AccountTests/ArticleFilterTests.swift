//
//  ArticleFilterTests.swift
//  AccountTests
//

import Foundation
import Testing
import Articles
@testable import Account

@MainActor struct ArticleFilterTests {

	private func makeFilter(rules: [ArticleFilterRule]) throws -> ArticleFilter {
		let suiteName = "ArticleFilterTests-\(UUID().uuidString)"
		let defaults = try #require(UserDefaults(suiteName: suiteName))
		defaults.set(try JSONEncoder().encode(Set(rules)), forKey: "articleFilterRules")
		return ArticleFilter(defaults: defaults)
	}

	private func makeArticle(id: String, feedID: String, author: String?) -> Article {
		let authors = author.flatMap { Author(authorID: nil, name: $0, url: nil, avatarURL: nil, emailAddress: nil) }
		return Article(accountID: "account", articleID: id, feedID: feedID, uniqueID: id, title: nil, contentHTML: nil, contentText: nil, markdown: nil, url: nil, externalURL: nil, summary: nil, imageURL: nil, thumbnailURL: nil, datePublished: nil, dateModified: nil, authors: authors.map { Set([$0]) }, attachments: nil, status: ArticleStatus(articleID: id, read: false, starred: false, dateArrived: Date()))
	}

	@Test func feedRuleHidesAuthorInThatFeedOnly() throws {
		let filter = try makeFilter(rules: [ArticleFilterRule(author: "  Jane Doe ", feedID: "feedA")])
		#expect(filter.matches(makeArticle(id: "1", feedID: "feedA", author: "jane doe")))
		#expect(!filter.matches(makeArticle(id: "2", feedID: "feedB", author: "Jane Doe")))
		#expect(!filter.matches(makeArticle(id: "3", feedID: "feedA", author: "Someone Else")))
	}

	@Test func everywhereRuleHidesAuthorInAllFeeds() throws {
		let filter = try makeFilter(rules: [ArticleFilterRule(author: "Jane Doe", feedID: nil)])
		#expect(filter.matches(makeArticle(id: "1", feedID: "feedA", author: "Jane Doe")))
		#expect(filter.matches(makeArticle(id: "2", feedID: "feedB", author: "JANE DOE")))
	}

	@Test func articlesWithoutAuthorsAreNeverHidden() throws {
		let filter = try makeFilter(rules: [ArticleFilterRule(author: "Jane Doe", feedID: nil)])
		#expect(!filter.matches(makeArticle(id: "1", feedID: "feedA", author: nil)))
	}

	@Test func filterRemovesOnlyMatchingArticles() throws {
		let filter = try makeFilter(rules: [ArticleFilterRule(author: "Jane Doe", feedID: nil)])
		let hidden = makeArticle(id: "1", feedID: "feedA", author: "Jane Doe")
		let shown = makeArticle(id: "2", feedID: "feedA", author: "John Roe")
		#expect(filter.filter([hidden, shown]) == [shown])
	}

	@Test func rulesAreRemovedByRemoveAllRules() throws {
		let filter = try makeFilter(rules: [ArticleFilterRule(author: "Jane Doe", feedID: nil)])
		filter.removeAllRules()
		#expect(!filter.hasRules)
	}
}
