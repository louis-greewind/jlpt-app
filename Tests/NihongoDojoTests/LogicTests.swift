import XCTest
@testable import NihongoDojo

final class LogicTests: XCTestCase {
    override func setUp() { Content.level = .n5 }

    func testContentLoads() {
        XCTAssertGreaterThan(Content.vocab.count, 600)
        XCTAssertEqual(Content.kanji.count, 103)
        XCTAssertEqual(Content.mockTests.count, 5)
        XCTAssertGreaterThan(Content.lessons.count, 30)
        for q in Content.mockTests.flatMap({ $0.sections.flatMap(\.questions) }) {
            XCTAssertEqual(Set(q.choices).count, q.choices.count, "duplicate choices: \(q.prompt)")
            XCTAssertTrue(q.choices.indices.contains(q.answer), q.prompt)
        }
    }

    func testEveryKanjiHasStrokes() {
        for k in Content.kanji {
            let paths = Content.strokes[k.codepoint] ?? []
            XCTAssertEqual(paths.count > 0, true, k.kanji)
            for p in paths { XCTAssertFalse(StrokePath(svg: p).segments.isEmpty, k.kanji) }
        }
    }

    func testStrokeChecker() {
        let ref = StrokePath(svg: "M10,10 C 30,10 60,10 90,10")
        let good = StrokeChecker.check(drawn: [[CGPoint(x: 12, y: 12), CGPoint(x: 88, y: 11)]], reference: [ref])
        XCTAssertEqual(good.score, 100)
        let backwards = StrokeChecker.check(drawn: [[CGPoint(x: 88, y: 11), CGPoint(x: 12, y: 12)]], reference: [ref])
        XCTAssertEqual(backwards.score, 0)
    }

    func testTextMatch() {
        XCTAssertEqual(TextMatch.similarity(expected: "こんにちは。", actual: "コンニチハ"), 100)
        XCTAssertLessThan(TextMatch.similarity(expected: "ありがとう", actual: "さようなら"), 50)
    }

    func testScoring() {
        XCTAssertTrue(MockScoring.score(knowledgeFraction: 0.7, listeningFraction: 0.7).passed)
        XCTAssertFalse(MockScoring.score(knowledgeFraction: 0.9, listeningFraction: 0.1).passed)
    }
}

final class LevelTests: XCTestCase {
    override func tearDown() { Content.level = .n5 }

    func testEveryLevelHasWordData() {
        for l in JLPTLevel.allCases {
            Content.level = l
            XCTAssertGreaterThan(Content.vocab.count, 100, l.title)
            XCTAssertGreaterThan(Content.kanji.count, 50, l.title)
            XCTAssertGreaterThan(Content.sentences.count, 100, l.title)
        }
    }

    func testN4ExamContent() {
        Content.level = .n4
        XCTAssertEqual(Content.mockTests.count, 5)
        XCTAssertGreaterThan(Content.lessons.count, 40)
        XCTAssertGreaterThan(Content.grammarQuestions.count, 50)
        for q in Content.mockTests.flatMap({ $0.sections.flatMap(\.questions) }) {
            XCTAssertEqual(Set(q.choices).count, q.choices.count, q.prompt)
            XCTAssertTrue(q.choices.indices.contains(q.answer), q.prompt)
        }
    }

    func testN4KanjiHaveStrokes() {
        Content.level = .n4
        for k in Content.kanji { XCTAssertFalse((Content.strokes[k.codepoint] ?? []).isEmpty, k.kanji) }
    }
}
