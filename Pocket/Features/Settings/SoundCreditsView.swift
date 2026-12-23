import SwiftUI

/// **Sound credits** (ADR 0357 D3, ADR 0358 D9, ADR 0361 D10, ADR 0362 D5): the libraries the app's
/// instruments come from, under Settings ▸ Help & About, beside Help & FAQs. Only sounds the app ships are
/// listed: the keys, the guitar and the drums. Every library here gave its recordings to the public
/// domain (CC0), so no credit is owed; it is given anyway, without suggesting any of them stands behind
/// the app.
struct SoundCreditsView: View {

    /// One library the app ships sounds from.
    struct Credit: Identifiable {
        let instrument: String
        let library: String
        let maker: String
        let collection: String
        let url: URL

        var id: String { library }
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
               url: URL(string: "https://github.com/sfzinstruments/karoryfer.big-rusty-drums")!)
    ]

    var body: some View {
        List {
            Section {
                Text("Red Moon's instruments are recordings their makers gave to the public domain. Thank you to:")
            }
            Section {
                ForEach(Self.credits) { credit in
                    Link(destination: credit.url) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(credit.instrument)
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(PocketColor.textSecondary)
                            Text(credit.library)
                                .foregroundStyle(PocketColor.textPrimary)
                            Text("By \(credit.maker), from \(credit.collection). Released under CC0.")
                                .font(.subheadline)
                                .foregroundStyle(PocketColor.textSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .overlay(alignment: .trailing) {
                            Image(systemName: "arrow.up.right")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityHint("Opens where it was published")
                }
            } footer: {
                Text("None of these makers is connected with Red Moon or endorses it.")
            }
        }
        .readableRows()
        .navigationTitle("Sound credits")
        .navigationBarTitleDisplayMode(.inline)
    }
}
