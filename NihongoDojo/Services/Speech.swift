import Foundation
import Observation
#if canImport(AVFoundation)
import AVFoundation
#endif
#if canImport(Speech)
import Speech
#endif

/// Text-to-speech for listening practice. Uses the on-device Japanese voice.
@Observable
final class Speaker: NSObject {
    static let shared = Speaker()
#if canImport(AVFoundation)
    private let synth = AVSpeechSynthesizer()
    private(set) var isSpeaking = false

    func speak(_ text: String, who: String = "N", rate: Float = 0.45) {
        stop()
        let u = AVSpeechUtterance(string: text)
        u.voice = AVSpeechSynthesisVoice(language: "ja-JP")
        u.rate = rate
        switch who {
        case "F": u.pitchMultiplier = 1.35
        case "M": u.pitchMultiplier = 0.8
        default: u.pitchMultiplier = 1.0
        }
        isSpeaking = true
        synth.speak(u)
    }

    /// Speaks a whole dialogue, one utterance per line, with a short pause between speakers.
    func speak(script: [ScriptLine], rate: Float = 0.42) {
        stop()
        isSpeaking = true
        for line in script {
            let u = AVSpeechUtterance(string: line.text)
            u.voice = AVSpeechSynthesisVoice(language: "ja-JP")
            u.rate = rate
            u.pitchMultiplier = line.who == "F" ? 1.35 : (line.who == "M" ? 0.8 : 1.0)
            u.postUtteranceDelay = 0.5
            synth.speak(u)
        }
    }

    func stop() {
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
        isSpeaking = false
    }
#else
    private(set) var isSpeaking = false
    func speak(_ text: String, who: String = "N", rate: Float = 0.45) {}
    func speak(script: [ScriptLine], rate: Float = 0.42) {}
    func stop() {}
#endif
}

/// Records the learner and transcribes with Apple's on-device/online Japanese recognizer.
@Observable
final class Listener {
    enum State: Equatable { case idle, listening, done, denied, unavailable }
    private(set) var state: State = .idle
    private(set) var transcript = ""

#if canImport(Speech) && canImport(AVFoundation) && os(iOS)
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "ja-JP"))
    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?

    func start() {
        transcript = ""
        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async {
                guard status == .authorized else { self.state = .denied; return }
                AVAudioApplication.requestRecordPermission { granted in
                    DispatchQueue.main.async { granted ? self.begin() : (self.state = .denied) }
                }
            }
        }
    }

    private func begin() {
        guard let recognizer, recognizer.isAvailable else { state = .unavailable; return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            let req = SFSpeechAudioBufferRecognitionRequest()
            req.shouldReportPartialResults = true
            request = req
            let input = engine.inputNode
            input.removeTap(onBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: input.outputFormat(forBus: 0)) { buf, _ in req.append(buf) }
            engine.prepare()
            try engine.start()
            state = .listening
            task = recognizer.recognitionTask(with: req) { result, error in
                DispatchQueue.main.async {
                    if let result { self.transcript = result.bestTranscription.formattedString }
                    if error != nil || (result?.isFinal ?? false) { self.finish() }
                }
            }
        } catch {
            state = .unavailable
        }
    }

    func stop() {
        guard state == .listening else { return }
        request?.endAudio()
        finish()
    }

    private func finish() {
        if engine.isRunning { engine.stop(); engine.inputNode.removeTap(onBus: 0) }
        request?.endAudio()
        task?.cancel()
        task = nil
        state = .done
    }

    func reset() { transcript = ""; state = .idle }
#else
    func start() { state = .unavailable }
    func stop() {}
    func reset() { transcript = ""; state = .idle }
#endif
}
