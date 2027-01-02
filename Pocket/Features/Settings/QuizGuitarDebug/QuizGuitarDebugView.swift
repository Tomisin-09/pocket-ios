#if DEBUG
import SwiftUI

/// **Settings ▸ Developer ▸ Quiz guitar** (ADR 0378 D11, slice 1): the quizzes' guitar heard on the phone
/// before any quiz screen is built on it, as `docs/audio-gotchas.md` asks of a new sound. It plays a note,
/// two notes, a chord as the band voices it, a progression, and the quizzes' phrasings as the mockup played
/// them, and shows what the phone measures while it does.
struct QuizGuitarDebugView: View {

    @MadeOnce private var guitar = QuizGuitar()
    @State private var noteString = 3
    @State private var noteFret = 5
    @State private var firstString = 4
    @State private var firstFret = 3
    @State private var secondString = 3
    @State private var secondFret = 5
    @State private var together = false
    @State private var chordRoot = 7
    @State private var chordQuality = ChordGrip.Quality.major
    @State private var progression = QuizGuitarExamples.progressions[0].id

    /// The strings low to high, as a player names them: E A D G B e.
    private static let lowToHigh = [5, 4, 3, 2, 1, 0]
    private static let stringNames = ["e", "B", "G", "D", "A", "E"]
    private static let rootNames = ["C", "C♯", "D", "E♭", "E", "F", "F♯", "G", "A♭", "A", "B♭", "B"]

    var body: some View {
        Form {
            stateSection
            noteSection
            intervalSection
            chordSection
            progressionSection
            phrasingSection
            readingsSection
        }
        .settingsScreen(title: "Quiz guitar")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Stop") { guitar.stop() }
                    .accessibilityIdentifier("quizGuitar.stop")
            }
        }
        .task {
            await guitar.open()
            while !Task.isCancelled {
                guitar.refreshReadings()
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
        .onDisappear { guitar.close() }
    }

    // MARK: - What it plays

    private var stateSection: some View {
        Section {
            LabeledContent("Guitar", value: stateText)
        } footer: {
            Text("The recorded guitar on a small engine of its own. Each phrase is placed whole on the audio "
                 + "thread's clock, so nothing waits on a timer.")
        }
    }

    private var noteSection: some View {
        Section("A note") {
            spotRows(string: $noteString, fret: $noteFret)
            Button("Play \(name(of: noteSpot))") { guitar.play(.note(noteSpot)) }
        }
    }

    private var intervalSection: some View {
        Section {
            spotRows(string: $firstString, fret: $firstFret)
            spotRows(string: $secondString, fret: $secondFret)
            Picker("Played", selection: $together) {
                Text("One after the other").tag(false)
                Text("Together").tag(true)
            }
            .pickerStyle(.segmented)
            Button("Play \(intervalText)") {
                guitar.play(.interval(firstSpot, secondSpot, together: together))
            }
        } header: {
            Text("Two notes")
        } footer: {
            Text("One after the other: the second 0.8 s after the first, which lets go as it comes in. Together: "
                 + "as a down-strum crosses the two, the lower string first. On one string, the second stops "
                 + "the first.")
        }
    }

    private var chordSection: some View {
        Section {
            Picker("Root", selection: $chordRoot) {
                ForEach(0..<12, id: \.self) { root in Text(Self.rootNames[root]).tag(root) }
            }
            Picker("Chord", selection: $chordQuality) {
                ForEach(ChordGrip.Quality.allCases, id: \.self) { quality in
                    Text(Self.rootNames[chordRoot] + quality.nameSuffix).tag(quality)
                }
            }
            LabeledContent("Shape, low E first", value: shapeText)
            Button("Strum \(Self.rootNames[chordRoot] + chordQuality.nameSuffix)") {
                guitar.play(.chord(root: chordRoot, quality: chordQuality))
            }
        } header: {
            Text("A chord, as the band voices it")
        } footer: {
            Text("An open shape where one fits, otherwise the lowest grip, strummed down, 11 ms a string.")
        }
    }

    private var progressionSection: some View {
        let chords = QuizGuitarExamples.progressions.first { $0.id == progression }?.chords ?? []
        return Section {
            Picker("Progression", selection: $progression) {
                ForEach(QuizGuitarExamples.progressions) { example in Text(example.id).tag(example.id) }
            }
            LabeledContent("Chords", value: chords.map { $0.rootName + $0.quality.nameSuffix }.joined(separator: " · "))
            Button("Play") { guitar.play(.progression(chords)) }
        } header: {
            Text("A progression")
        } footer: {
            Text("Each chord as the band voices it, \(GuitarPhrase.chordSeconds.formatted()) s apart. A new "
                 + "chord stops the strings it leaves out.")
        }
    }

    private var phrasingSection: some View {
        Section {
            ForEach(QuizGuitarExamples.phrasings) { phrasing in
                Button { guitar.play(phrasing.phrase) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(phrasing.id)
                        Text(phrasing.detail).font(.caption).foregroundStyle(PocketColor.textSecondary)
                    }
                }
            }
        } header: {
            Text("As the quizzes play them")
        } footer: {
            Text("The mockup's timings. Each question's own sound is settled when the quizzes are built.")
        }
    }

    // MARK: - What the phone measures

    private var readingsSection: some View {
        let readings = guitar.readings
        return Section {
            LabeledContent("Notes loaded in", value: readings.loadSeconds.map { String(format: "%.2f s", $0) } ?? "—")
            LabeledContent("Hardware rate", value: "\(Int(readings.hardwareRate)) Hz")
            LabeledContent("I/O buffer", value: String(format: "%.1f ms", readings.ioBuffer * 1_000))
            LabeledContent("Output latency", value: String(format: "%.1f ms", readings.outputLatency * 1_000))
            LabeledContent("Render slice", value: "\(milliseconds(readings.latestSlice)), largest "
                           + milliseconds(readings.largestSlice))
            LabeledContent("Last phrase placed", value: readings.lead.map { milliseconds(Int($0)) + " ahead" } ?? "—")
            LabeledContent("Strings on the timeline", value: "\(readings.notes)")
            LabeledContent("Sets kept for the audio thread", value: "\(readings.keptSets)")
        } header: {
            Text("Readings")
        } footer: {
            Text("A slice is what the device asks the audio thread for at once: about 10 ms awake, 85 ms with "
                 + "the screen locked. A phrase is placed a slice and a little past what has been rendered.")
        }
    }

    // MARK: - Helpers

    private func spotRows(string: Binding<Int>, fret: Binding<Int>) -> some View {
        Group {
            Picker("String", selection: string) {
                ForEach(Self.lowToHigh, id: \.self) { index in Text(Self.stringNames[index]).tag(index) }
            }
            .pickerStyle(.segmented)
            Stepper("Fret \(fret.wrappedValue)", value: fret, in: 0...12)
        }
    }

    private var noteSpot: NeckSpot { NeckSpot(string: noteString, fret: noteFret) }
    private var firstSpot: NeckSpot { NeckSpot(string: firstString, fret: firstFret) }
    private var secondSpot: NeckSpot { NeckSpot(string: secondString, fret: secondFret) }

    private func name(of spot: NeckSpot) -> String {
        GuitarPhrase.midi(spot).map(SampleName.noteName) ?? "—"
    }

    private var intervalText: String {
        guard let first = GuitarPhrase.midi(firstSpot), let second = GuitarPhrase.midi(secondSpot) else { return "" }
        let gap = second - first
        let way = gap > 0 ? " up" : gap < 0 ? " down" : ""
        let names = "\(SampleName.noteName(first)) → \(SampleName.noteName(second))"
        return names + ", " + NeckShape.intervalName(abs(gap)) + way
    }

    private var shapeText: String {
        ProgressionResolver.shape(root: chordRoot, quality: chordQuality).frets.reversed()
            .map { fret in fret.map { String($0) } ?? "x" }.joined(separator: " ")
    }

    private var stateText: String {
        switch guitar.state {
        case .closed: "Closed"
        case .opening: "Loading the notes…"
        case .ready: "Ready"
        case .failed: "Couldn't start: see the console"
        case .resting: "Stopped until the next sound"
        }
    }

    private func milliseconds(_ frames: Int) -> String {
        String(format: "%.1f ms", Double(frames) / guitar.sampleRate * 1_000)
    }
}

#Preview {
    NavigationStack { QuizGuitarDebugView() }
}
#endif
