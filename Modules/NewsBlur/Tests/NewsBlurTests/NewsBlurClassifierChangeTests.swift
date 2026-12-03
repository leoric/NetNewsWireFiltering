//
//  NewsBlurClassifierChangeTests.swift
//  NewsBlurTests
//

import Foundation
import Testing
@testable import NewsBlur

struct NewsBlurClassifierChangeTests {

	private func body(_ change: NewsBlurClassifierChange) -> String {
		String(data: change.asData ?? Data(), encoding: .utf8) ?? ""
	}

	@Test func feedScopeHasNoScopeParameter() {
		let result = body(NewsBlurClassifierChange(author: "Jane Doe", feedID: "42", global: false))
		#expect(result == "feed_id=42&dislike_author=Jane+Doe")
	}

	@Test func globalScopeAddsScope() {
		let result = body(NewsBlurClassifierChange(author: "Jane Doe", feedID: "42", global: true))
		#expect(result.hasSuffix("&scope=global"))
	}

	@Test func ampersandInAuthorIsEncoded() {
		let result = body(NewsBlurClassifierChange(author: "A & B", feedID: "42", global: false))
		#expect(!result.contains("A & B"))
		#expect(result.contains("%26"))
	}
}
