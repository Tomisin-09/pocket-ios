/// Why a song has no audio to play, as far as the song itself can say: the cause the missing-audio
/// notice names (`AudioUnavailableNotice`).
///
/// Read off the two things `SongAudioResolver` tries, in its order: Red Moon's own copy (ADR 0148), then
/// a pre-0148 link. Pure, so the three cases are pinned by a test rather than only seen on a screen.
enum MissingAudioCause: Equatable, Sendable {

    /// Red Moon kept a copy and it's gone (ADR 0182): cleared to free up space, or not brought back by
    /// a restore, which names the file but can't carry it.
    case copyGone

    /// A song from before Red Moon kept copies, whose link to the player's file has broken.
    case linkBroken

    /// Neither a copy nor a link: a song somebody sent, which arrives without its recording (ADR 0355
    /// D4), or the rare restored song that never had a copy of its own. Nothing went missing; the player
    /// has yet to add it.
    case noAudioYet

    init(audioFileName: String?, hasBookmark: Bool) {
        if audioFileName != nil {
            self = .copyGone
        } else if hasBookmark {
            self = .linkBroken
        } else {
            self = .noAudioYet
        }
    }
}
