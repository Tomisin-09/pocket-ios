import SwiftUI

/// **Sound credits** (ADR 0357 D3, ADR 0358 D9, ADR 0361 D10, ADR 0362 D5, ADR 0425 D7): who made what the app plays,
/// under Settings ▸ Help & About, beside Help & FAQs. First AB Composer, who wrote the grooves; then the libraries its
/// instruments come from, only those it ships sounds from. Each library gave its recordings to the public domain (CC0),
/// so no credit is owed; it is given anyway, without suggesting any of them stands behind the app.
struct SoundCreditsView: View {

    /// One library the app ships sounds from.
    struct Credit: Identifiable {
        let instrument: String
        let library: String
        let maker: String
        /// Where it's published, when that has a name of its own.
        var collection: String?
        let url: URL

        var id: String { library }
        var line: String { "By \(maker)\(collection.map { ", from \($0)" } ?? ""). Released under CC0." }
    }

    static let credits = [
        Credit(instrument: "Keys", library: "Meta Piano", maker: "Meta Platforms", collection: "Meta Open Sound",
               url: URL(string: "https://github.com/facebookincubator/Meta-open-sound")!),
        Credit(instrument: "Guitar", library: "Meta Steel Guitar", maker: "Meta Platforms",
               collection: "Meta Open Sound",
               url: URL(string: "https://github.com/facebookincubator/Meta-open-sound")!),
        Credit(instrument: "Drums", library: "Virtuosity Drums", maker: "Versilian Studios",
               collection: "SFZ Instruments", url: URL(string: "https://github.com/sfzinstruments/virtuosity_drums")!),
        Credit(instrument: "Drums: the rock kick", library: "Big Rusty Drums", maker: "Karoryfer Samples",
               collection: "SFZ Instruments",
               url: URL(string: "https://github.com/sfzinstruments/karoryfer.big-rusty-drums")!),
        Credit(instrument: "Drums: the clap and the shaker", library: "Versilian Community Sample Library",
               maker: "Versilian Studios", url: URL(string: "https://github.com/sgossner/VCSL")!)
    ]

    var body: some View {
        List {
            Section {
                Text("Thank you to the people whose work you hear in Red Moon.")
            }
            Section {
                credit("Grooves", "AB Composer", "Wrote every groove but Jazz.")
                    .accessibilityElement(children: .combine)
            }
            Section {
                ForEach(Self.credits) { library in
                    Link(destination: library.url) {
                        HStack(spacing: 8) {
                            credit(library.instrument, library.library, library.line)
                            Image(systemName: "arrow.up.right")
                                .font(.footnote)
                                .foregroundStyle(PocketColor.textSecondary)
                        }
                    }
                    .accessibilityHint("Opens where it was published")
                }
            } header: {
                Text("Instruments")
            } footer: {
                Text("Recordings their makers gave to the public domain. None of these makers is connected with Red "
                     + "Moon or endorses it.")
            }
        }
        .readableRows()
        .navigationTitle("Sound credits")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func credit(_ what: String, _ who: String, _ line: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(what)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(PocketColor.textSecondary)
            Text(who)
                .foregroundStyle(PocketColor.textPrimary)
            Text(line)
                .font(.subheadline)
                .foregroundStyle(PocketColor.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
