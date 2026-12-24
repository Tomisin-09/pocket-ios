/// A practice link as it was first written (ADR 0392), in both test bundles. **Never write it again to make a test
/// pass:** links like it will be sitting in people's messages, and this is what says they still open.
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
}
