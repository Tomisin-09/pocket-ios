import Foundation

/// A metronome preset somebody sent (ADR 0415 D4).
extension ReceivedToolkitBuilder {

    /// **Read, written again, and compared.** Red Moon's own reading of a preset forgives what it doesn't know: a beat, a
    /// sound or a chord from a later build reads as this build's usual one, so a player's own preset keeps the rest of
    /// itself. In one from somebody else that would be playing what they didn't send, and a preset has no version number
    /// to say it's newer. So everything the file says has to come back out: every part and every setting in it, every
    /// word and every switch. A number needn't: one that's out of range is held, as ever (ADR 0356 D2).
    static func preset(_ payload: SharedPractice) -> Result<ReceivedToolkitItem, ReceiveFailure> {
        guard let record = payload.metronomePresets?.first else { return .failure(.incomplete(.preset)) }
        let read = ArchiveRestoreWriter.metronomePreset(from: record)
        // With no setup it's the click alone, in the meter's own beats.
        if let sent = record.metronomeSetup, sent != .null {
            guard ReceivedPracticeLimits.content(sent) != nil else { return .failure(.tooLarge) }
            guard MetronomeSetup.decoding(read.metronomeSetupPayload) != nil else { return .failure(.corrupt) }
            let again = ArchiveBuilder.metronomePresetRecord(MetronomePreset(name: record.name, setting: read.setting))
            guard sent.comesThrough(in: again.metronomeSetup) else { return .failure(.newer) }
        }
        return checked(.preset(read.setting.asReceived), named: record.name, from: payload)
    }
}

private extension JSONValue {
    /// Whether everything this says is in `other` too. `null` says nothing, and neither does an empty object.
    func comesThrough(in other: JSONValue?) -> Bool {
        switch (self, other) {
        case (.null, _): true
        case let (.object(fields), nil): fields.isEmpty
        case let (.object(fields), .object(kept)): fields.allSatisfy { $0.value.comesThrough(in: kept[$0.key]) }
        case let (.array(items), .array(kept)):
            items.count == kept.count && zip(items, kept).allSatisfy { $0.comesThrough(in: $1) }
        case (.integer, .integer), (.integer, .number), (.number, .integer), (.number, .number): true
        default: self == other
        }
    }
}
