import Foundation

/// JLPT N5/N4 style scoring (pass marks come from `JLPTLevel.passMarks`).
///
/// The real N5 reports two scaled scores: "Language Knowledge (Vocabulary / Grammar) and Reading" out of 120,
/// and "Listening" out of 60. To pass you need at least 80 of 180 overall AND at least 38 of 120 and 19 of 60
/// in the two parts. (Pass marks are published by the JLPT organisers; this app only approximates the scaling.)
enum MockScoring {
    static let knowledgeMax = 120, listeningMax = 60
    static var passTotal: Int { Content.level.passMarks.total }
    static var passKnowledge: Int { Content.level.passMarks.knowledge }
    static var passListening: Int { Content.level.passMarks.listening }

    struct Result {
        let knowledge: Int
        let listening: Int
        var total: Int { knowledge + listening }
        var passed: Bool { total >= passTotal && knowledge >= passKnowledge && listening >= passListening }
    }

    /// `knowledge` and `listening` are fractions correct (0...1).
    static func score(knowledgeFraction: Double, listeningFraction: Double) -> Result {
        Result(knowledge: Int((knowledgeFraction * Double(knowledgeMax)).rounded()),
               listening: Int((listeningFraction * Double(listeningMax)).rounded()))
    }

    static func fraction(correct: Int, of total: Int) -> Double { total == 0 ? 0 : Double(correct) / Double(total) }
}
