/// Practice links as they were first written (ADR 0392), in both test bundles. **Never write it again to make a test
/// pass:** links like them will be sitting in people's messages, and this is what says they still open.
///
/// *Pack routine*, sent by *Tester*: the loop *Riff* of the song *Pack test*, then the song itself. Those are the names
/// `ReceivedPackSeed` clears out at the next `-uiTesting` launch, so nothing a UI test adds from it is left behind.
enum PracticeLinkFixture {
    static let routine = [
        "https://www.redmoonpracticestudio.co.uk/r#15du7DsIgFAbgVzHuJ4HDfeQ6OBnj6qZv4Oq729LExhSl2FQHdxJIoPyHrzmL",
        "m8eIKTaPFYgam4m6OMFbol7TFnEFnmYr2CJts0UZ.iZOBemBJWeBORzBeCECrAk0kasf4tukLnmeL-y6fNuMxqToj8zQKqxAM6Z0x",
        "yARWRwbKCfQ8mESonOGMx0vfHVKlxl2_ui6bz3ls.WR2xro4PX9RNuvhtVvz5w30saw4DBf13XYyfPbHwZUUzKTimKTdsYGMz8nPI",
        "Lcm0mddQLdPyrXLNP4tPtzs.e786dc39"
    ].joined()

    /// *Slow shuffle*, a metronome preset with its click off and every other part on, sent by *Ade* (ADR 0415).
    static let preset = [
        "https://www.redmoonpracticestudio.co.uk/m#1lZtNb4MwDIb_yrTzVq18Te0P2LnqdtupUgxBCzAB7U789_m1SVqWVeuOh",
        "HwYxwRkv09c476VGyvekmSbP2_TLOImaRDupiF2bts1.tJOWa8XyX1M6m-IKHxYvG5Z5pREHLNTardHqqfKuvN90wn4_rbJET9QL",
        "mmzuhxY2rjaQmTp55x2NgtzkMbA4Bbnjz3GP6_PAIsYC.kQn75BYP8sg36S8DsgiDnGAAwkxrZnslWJBSdR8-SbUJZAu01oPVkJA",
        "94vsDTMGmq-Zai4ULXxW5dpgTnfeG3SzFBF7EcbR6nFhD.1S8Zhqfr8_yI9wr4Sy8eNEZ1xrM1XV8d2ktiWPTBL3U5WhhZ8dWJFq",
        "blafgO9p38o4cnmR58Rfh9Dja-W9lO8uCKwojfl6U0noig.ILZyZn6pFQ2Z-gg5ePhp48e-G-yxLB1FZcd_cpy3gJVRhnT6Bg.a9",
        "914f5a"
    ].joined()
}
