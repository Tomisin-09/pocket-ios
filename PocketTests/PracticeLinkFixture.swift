/// A practice link as it was first written (ADR 0392), in both test bundles. **Never write it again to make a test
/// pass:** links like it will be sitting in people's messages, and this is what says they still open.
///
/// *Pack routine*, sent by *Tester*: the loop *Riff* of the song *Pack test*, then the song itself. Those are the names
/// `ReceivedPackSeed` clears out at the next `-uiTesting` launch, so nothing a UI test adds from it is left behind.
enum PracticeLinkFixture {
    static let routine = [
        "https://www.redmoonpracticestudio.co.uk/r#15du7CsIwFAbgVxH3A8nJ3S3XwUmkq5u-gavvbtOCHVpNolQHoWOghab5_",
        "3yhdWfcy0SNgLwjZkdIf5WJGpuJevEGL4l6TVvEFXia.rWCLtM0WZSROBuqBJWWBOx3BeCEArQo0kagd49umL7jOFg99Pm2maVJ0",
        "RuZpFFYhGJKdMcgEVkcGygn0PJhEqKxwxu6S_w4pUuM-.P12fzedh7LI6YlkdH76om3Tx26z48437VGuOIwX9dy_G97ZY-LTRzAr",
        "HPOXGF9hSaGYh90mmVS5DpUwbVpXrcFh8ut0B.e786dc39"
    ].joined()
}
