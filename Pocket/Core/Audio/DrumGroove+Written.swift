import Foundation

// Written by scripts/grooves-from-midi.py (ADR 0390 D5) from scripts/grooves.json and the producer's MIDI
// files, which aren't in this repository. Don't edit it: change those and run the script again. CI
// compares the first two sums; `--check <folder>` compares everything.
//   8e0bb6383b400d2f10f1458c85fa788e25c35e5a087a14c5243bcdb4e42f19d6  grooves.json
//   fba04c9d36d5e4fd19a74aef9ff39e040aa844641edc963d55c43164787fc1b1  the tables below
//   e8c5a692f8b8bcf1d274d38a49b34b74f4023dbafbbdf0c8c66e5e14788e8c2e  ab.mid
//   efc34eb2171dfe3fd517919ded9a0ca82e788f79d4b7fa7a7c4f389717502518  afrobeats.mid
//   500c6c048f47f89e1e3a987211c305029a84471512b4462a30b840cadc0b7523  ballad.mid
//   99b57f7add4076a7d61e6e771ee1e8f6fd82d0e45f2940b9b7a11565313045a3  boom_bap.mid
//   fc15690b62b2505ecc83107e2ee7c95919dae54180dd07cca13a6e7d149ef0e0  boom_bap_fill.mid
//   07b4614118e7e8071af147d3c682b1cd34ca18b866e7c5ce3ee8268313b20e3c  bossa_nova.mid
//   895bb85db967e461c657fac941d93cfb80fd0ae86e0b6d85b55484540de59ded  deco.mid
//   755da17890e0879ef7937136b60489bc31503f087e6b0ecf557fe0038f9ff3f2  funk.mid
//   e0c63177a4162076ec89b78db27561901c4ef1f33b0926737d792ed9e59c3930  jazz_waltz.mid
//   708b1a4f41bea2ac12f8fdc4e678b8911b7f2fb3f4face73b1b347754f4c3188  lekside.mid
//   d323eae0405e5a349c3ce6d5551bc88961afedd7cc0969f4ce1cf09b6c619e5f  lofi.mid
//   4e5c70af872dc8055e50c4269034730291f7cd1e8a6f5024c13f3accfe7ee305  lofi_fill.mid
//   eb52d62426bbc8932f990b7546acc546441d79133e35e1ff2a113b2a32558fd5  molawa.mid
//   ea5f1dd429e9997f4be2767fe87063cc9a2b2b78bafd38a83f54090cb07af1c6  raven.mid
//   c8d78393077d93b88c2c025964bb76da743b60a2bba404a132b2b3a7d981aab8  rnb.mid
//   705909d8d64c658e01751631ef4a596ab3a25adb15bc54285dc31cff66e9fb9d  rock.mid
//   ea6dcb427b962701200a971261fa08a6686607e63bf9a4ef31f06619d0569efc  rock_fill.mid
//   d8c850fa3d80b43fe9eef7db8c12ea85a9efcd57554c04cbf4b8512719c6aea1  sangotedo.mid
//   d6828e9fcda16b43c9f2b22bc823d1f4eab0c2e4903e41250c6625e95acd0d92  shuffle.mid
//   1a94bc38becd3e2327b25822c2cb0552d140a5b2344bb16f58c75b8db3e14af8  slow_blues.mid
//   d4bbc2b84031c5dbefb7187a7b3b3addd329b47af0690f7b51b5cee912f10e86  walking_jazz.mid

extension DrumGroove {

    /// rock.mid: two bars of 4/4. Its fill is rock_fill.mid.
    private static let writtenRock = DrumGroove(
        id: Name("rock"), title: "Rock",
        detail: "Hi-hat eighths, kick on 1 and 3, snare on 2 and 4",
        beatsPerBar: 4,
        hits: DrumLane.hits([
            DrumLane(.hatClosed, per: 2, "hm hm hm hm | hm hm hm hm"),
            DrumLane(.snare, per: 1, "- h - h | - h - h"),
            DrumLane(.kick, per: 2, "m- -- m- -- | m- -- mm --")
        ]),
        trimDecibels: -4.4, bars: 2, swing: .straight,
        tempo: 100, family: .rockAndFunk, feel: "Straight and steady",
        fill: DrumLane.hits([
            DrumLane(.hatClosed, per: 2, "-h hh hh --"),
            DrumLane(.snare, per: 2, "h- h- hh h-"),
            DrumLane(.tomHigh, per: 4, "---- ---- ---- -m--"),
            DrumLane(.tomLow, per: 4, "---- ---- ---- ---m"),
            DrumLane(.kick, per: 4, "m--m ---m --m- m-m-")
        ]))

    /// funk.mid: two bars of 4/4.
    private static let writtenFunk = DrumGroove(
        id: Name("funk"), title: "Funk",
        detail: "Hi-hat sixteenths, ghost notes on the snare",
        beatsPerBar: 4,
        hits: DrumLane.hits([
            DrumLane(.hatClosed, per: 4, "hsms msms msms msms | msms msms msms msms"),
            DrumLane(.snare, per: 4, "---- h--s -h-- h-mh | -s-- h--m -h-s h-hh"),
            DrumLane(.kick, per: 2, "m- -- -m -- | m- -- -m --")
        ]),
        trimDecibels: -6.9, bars: 2, swing: .straight,
        tempo: 100, family: .rockAndFunk, feel: "Busy sixteenths and ghost notes")

    /// rnb.mid: two bars of 4/4.
    private static let writtenRnb = DrumGroove(
        id: Name("rnb"), title: "R&B",
        detail: "Laid back and swung, ghost notes on the snare",
        beatsPerBar: 4,
        hits: DrumLane.hits([
            DrumLane(.hatClosed, per: 4, "hshs hsms hsms hsms | hshs hsms hsms hsms"),
            DrumLane(.snare, per: 4, "---- h--s -m-- h--s | ---s h--s -m-- h--s"),
            DrumLane(.kick, per: 4, "m--- ---s m--- ---- | m--- ---s m--- ----")
        ]),
        trimDecibels: -4.3, bars: 2, swing: .medium,
        tempo: 95, family: .rnbAndHipHop, feel: "Laid back and swung")

    /// boom_bap.mid: one bar of 4/4. Its fill is boom_bap_fill.mid.
    private static let writtenBoomBap = DrumGroove(
        id: Name("boom_bap"), title: "Boom bap",
        detail: "Swung hard, kick on 1 and 3, snare on 2 and 4",
        beatsPerBar: 4,
        hits: DrumLane.hits([
            DrumLane(.hatClosed, per: 4, "h-m- h-hh h-m- h-h-"),
            DrumLane(.snare, per: 1, "- h - h"),
            DrumLane(.kick, per: 2, "m- -- mm --")
        ]),
        trimDecibels: -4.4, bars: 1, swing: .hard,
        tempo: 90, family: .rnbAndHipHop, feel: "Swung hard, with a heavy backbeat",
        fill: DrumLane.hits([
            DrumLane(.hatClosed, per: 2, "hm hh hm hh"),
            DrumLane(.snare, per: 2, "h- hh -- h-"),
            DrumLane(.kick, per: 4, "-m-m ---m -m-- ----")
        ]))

    /// lofi.mid: two bars of 4/4. Its fill is lofi_fill.mid.
    private static let writtenLofi = DrumGroove(
        id: Name("lofi"), title: "Lo-fi",
        detail: "Slow and swung, soft kicks leading into 1 and 3",
        beatsPerBar: 4,
        hits: DrumLane.hits([
            DrumLane(.hatClosed, per: 2, "hm mm mm mm | mm mm mm mm"),
            DrumLane(.snare, per: 1, "- h - h | - h - h"),
            DrumLane(.kick, per: 4, "m--- ---s m--- ---s | m-m- ---s m--- ---s")
        ]),
        trimDecibels: -4.3, bars: 2, swing: .hard,
        tempo: 70, family: .rnbAndHipHop, feel: "Slow and swung, with soft kicks",
        fill: DrumLane.hits([
            DrumLane(.hatClosed, per: 2, "mm mm mm mm"),
            DrumLane(.snare, per: 1, "- h - h"),
            DrumLane(.tomHigh, per: 4, "---- ---- ---- -m--"),
            DrumLane(.tomLow, per: 2, "-- -- -- -m"),
            DrumLane(.kick, per: 4, "m--- ---s m--m ----")
        ]))

    /// afrobeats.mid: two bars of 4/4.
    private static let writtenAfrobeats = DrumGroove(
        id: Name("afrobeats"), title: "Afrobeats",
        detail: "Shaker sixteenths, rim click and clap off the beat",
        beatsPerBar: 4,
        hits: DrumLane.hits([
            DrumLane(.shaker, per: 4, "hsms hmmm hsms hmmm | hsms hmmm hsms hmmm"),
            DrumLane(.clap, per: 4, "---m --m- --m- -m-- | ---m --m- --m- -mm-"),
            DrumLane(.crossStick, per: 4, "---h ---h --h- --h- | ---h ---h --h- --hh"),
            DrumLane(.kick, per: 4, "s--s --s- --s- -s-- | s--s --s- --s- -s--")
        ]),
        trimDecibels: 1.2, bars: 2, swing: .light,
        tempo: 100, family: .africanAndLatin, feel: "Claps and rim clicks off the beat")

    /// sangotedo.mid: two bars of 4/4.
    private static let writtenSangotedo = DrumGroove(
        id: Name("sangotedo"), title: "Sangotedo Rhythm",
        detail: "Shaker and syncopated claps, with toms answering",
        beatsPerBar: 4,
        hits: DrumLane.hits([
            DrumLane(.shaker, per: 4, "hhms hhmm hhms hhmm | hhms hhmm hhms hhmm"),
            DrumLane(.clap, per: 4, "h--h --hh --h- -h-- | h--h --hh --h- -h--"),
            DrumLane(.tomHigh, per: 4, "---- ---- --h- ---- | ---- -m-- --m- ----"),
            DrumLane(.tomLow, per: 4, "---- ---- ---- -s-- | ---- ---- ---- -s--"),
            DrumLane(.kick, per: 1, "h - - - | h - - -")
        ]),
        trimDecibels: -8.4, bars: 2, swing: .straight,
        tempo: 107, family: .africanAndLatin, feel: "Claps and toms over a straight shaker")

    /// bossa_nova.mid: two bars of 4/4.
    private static let writtenBossaNova = DrumGroove(
        id: Name("bossa_nova"), title: "Bossa nova",
        detail: "A rim click over two bars, on a steady ride",
        beatsPerBar: 4,
        hits: DrumLane.hits([
            DrumLane(.ride, per: 1, "m m m m | m m m m"),
            DrumLane(.crossStick, per: 4, "---- h--- --h- --h- | --h- ---- --h- h--m"),
            DrumLane(.kickJazz, per: 2, "s- -s s- -- | -- -s s- --")
        ]),
        trimDecibels: 6.7, bars: 2, swing: .straight,
        tempo: 136, family: .africanAndLatin, feel: "Light and even, with a rim click")

    /// walking_jazz.mid: two bars of 4/4.
    private static let writtenWalkingJazz = DrumGroove(
        id: Name("walking_jazz"), title: "Walking Jazz",
        detail: "Ride on all four beats, snare and kick answering",
        beatsPerBar: 4,
        hits: DrumLane.hits([
            DrumLane(.ride, per: 3, "h-- h-- h-- h-- | h-- h-- h-- h-h"),
            DrumLane(.snare, per: 3, "--- --m --- h-- | --h --- --- h--"),
            DrumLane(.kickJazz, per: 3, "m-- --- --- --- | --- --s m-- ---")
        ]),
        trimDecibels: -4.2, bars: 2, swing: .straight,
        tempo: 136, family: .jazzAndBlues, feel: "A walking ride, the snare answering")

    /// slow_blues.mid: one bar of 12/8.
    private static let writtenSlowBlues = DrumGroove(
        id: Name("slow_blues"), title: "Slow blues",
        detail: "A slow swing on the ride, snare on the backbeat",
        beatsPerBar: 12,
        hits: DrumLane.hits([
            DrumLane(.ride, per: 2, "h- -s h- h- -s h- h- -s h- h- -m sh"),
            DrumLane(.snare, per: 1, "- - - h - h - - - h - h"),
            DrumLane(.kick, per: 1, "m - m - - - m - m - m -")
        ]),
        trimDecibels: -6.4, bars: 1, swing: .straight,
        tempo: 180, family: .jazzAndBlues, feel: "A slow swing on the ride")

    /// shuffle.mid: two bars of 12/8.
    private static let writtenShuffle = DrumGroove(
        id: Name("shuffle"), title: "Shuffle",
        detail: "Long and short on the ride, snare on the backbeat",
        beatsPerBar: 12,
        hits: DrumLane.hits([
            DrumLane(.ride, per: 1, "h - h h - h h - h h - h | h - h h - h h - h h - h"),
            DrumLane(.snare, per: 1, "- - - h - h - - - h - h | - - - h - h - - - h - h"),
            DrumLane(.kick, per: 1, "m - m - - - m - m - - - | m - m - - - m - m - m -")
        ]),
        trimDecibels: -6.3, bars: 2, swing: .straight,
        tempo: 360, family: .jazzAndBlues, feel: "Long and short, with a backbeat")

    /// molawa.mid: one bar of 4/4.
    private static let writtenMolawa = DrumGroove(
        id: Name("molawa"), title: "Molawa's Groove",
        detail: "Hi-hat sixteenths, rim clicks in pairs, ride off the beat",
        beatsPerBar: 4,
        hits: DrumLane.hits([
            DrumLane(.hatClosed, per: 4, "hhmm hhmm hhmm hhmm"),
            DrumLane(.ride, per: 2, "-h -h -h -h"),
            DrumLane(.clap, per: 4, "s--- -m-- -m-- h---"),
            DrumLane(.crossStick, per: 4, "hh-- hh-- hh-- hh--"),
            DrumLane(.kick, per: 4, "--m- -m-- m--- m--m")
        ]),
        trimDecibels: -4.7, bars: 1, swing: .straight,
        tempo: 100, family: .originals, feel: "Rim clicks in pairs over busy hi-hats")

    /// lekside.mid: one bar of 4/4.
    private static let writtenLekside = DrumGroove(
        id: Name("lekside"), title: "Lekside's Groove",
        detail: "Half-time, with the snare on 3",
        beatsPerBar: 4,
        hits: DrumLane.hits([
            DrumLane(.hatClosed, per: 4, "h--- m--- m--- h--m"),
            DrumLane(.snare, per: 1, "- - h -"),
            DrumLane(.kick, per: 2, "m- -s -- --")
        ]),
        trimDecibels: -2.7, bars: 1, swing: .straight,
        tempo: 80, family: .originals, feel: "Half-time, with plenty of space")

    /// raven.mid: one bar of 4/4.
    private static let writtenRaven = DrumGroove(
        id: Name("raven"), title: "Raven's Groove",
        detail: "Kick on every beat, snare and hi-hat pushing against it",
        beatsPerBar: 4,
        hits: DrumLane.hits([
            DrumLane(.hatClosed, per: 4, "h--h --h- -h-- h-hh"),
            DrumLane(.snare, per: 4, "h--- --h- ---- h--h"),
            DrumLane(.kick, per: 1, "m m m m")
        ]),
        trimDecibels: -6.7, bars: 1, swing: .straight,
        tempo: 80, family: .originals, feel: "A kick on every beat, the snare pushing")

    /// deco.mid: one bar of 4/4.
    private static let writtenDeco = DrumGroove(
        id: Name("deco"), title: "Deco's Groove",
        detail: "Snare on 2 and 4, rim clicks and quick soft kicks",
        beatsPerBar: 4,
        hits: DrumLane.hits([
            DrumLane(.hatClosed, per: 4, "hshs hshs hshs hshs"),
            DrumLane(.ride, per: 1, "h h h h"),
            DrumLane(.snare, per: 1, "- h - h"),
            DrumLane(.crossStick, per: 4, "---- -h-m ---- -h-h"),
            DrumLane(.kick, per: 8, "m------- -------- ---sm--- -------s")
        ]),
        trimDecibels: -4.3, bars: 1, swing: .straight,
        tempo: 80, family: .originals, feel: "A backbeat with quick, soft kicks")

    /// ab.mid: one bar of 4/4.
    private static let writtenAb = DrumGroove(
        id: Name("ab"), title: "AB's Groove",
        detail: "Quick double kicks, snare on 2 and just after 4",
        beatsPerBar: 4,
        hits: DrumLane.hits([
            DrumLane(.hatClosed, per: 4, "hmsh smhs shss sshs"),
            DrumLane(.ride, per: 2, "hm hm hm hm"),
            DrumLane(.snare, per: 2, "-- h- -- -h"),
            DrumLane(.kick, per: 8, "m------- ---sm--- ---sm--- --m-s--s")
        ]),
        trimDecibels: -4.8, bars: 1, swing: .straight,
        tempo: 80, family: .originals, feel: "Quick double kicks and a late snare")

    /// ballad.mid: one bar of 6/8.
    private static let writtenBallad = DrumGroove(
        id: Name("ballad"), title: "Ballad",
        detail: "Two big beats, with the snare on the second",
        beatsPerBar: 6,
        hits: DrumLane.hits([
            DrumLane(.ride, per: 2, "h- hh h- h- h- h-"),
            DrumLane(.snare, per: 1, "- - - h - -"),
            DrumLane(.kick, per: 1, "m - - - - -")
        ]),
        trimDecibels: -4.4, bars: 1, swing: .straight,
        tempo: 214, family: .rockAndFunk, feel: "Two big, slow beats")

    /// jazz_waltz.mid: two bars of 3/4.
    private static let writtenJazzWaltz = DrumGroove(
        id: Name("jazz_waltz"), title: "Jazz waltz",
        detail: "Swung ride in three, with a rim click answering",
        beatsPerBar: 3,
        hits: DrumLane.hits([
            DrumLane(.ride, per: 3, "h-- h-h h-- | h-- h-h h--"),
            DrumLane(.crossStick, per: 3, "--- --h --h | --- h-- h--"),
            DrumLane(.kickJazz, per: 1, "s - - | s - -")
        ]),
        trimDecibels: 6.3, bars: 2, swing: .straight,
        tempo: 158, family: .jazzAndBlues, feel: "Swung in three, with a rim click")

    static let written: [DrumGroove] = [
        writtenRock,
        writtenFunk,
        writtenRnb,
        writtenBoomBap,
        writtenLofi,
        writtenAfrobeats,
        writtenSangotedo,
        writtenBossaNova,
        jazz,
        writtenWalkingJazz,
        writtenSlowBlues,
        writtenShuffle,
        writtenMolawa,
        writtenLekside,
        writtenRaven,
        writtenDeco,
        writtenAb,
        writtenBallad,
        writtenJazzWaltz
    ]
}
