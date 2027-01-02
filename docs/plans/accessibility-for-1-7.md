# Accessibility for 1.7: the plan

The last work before 1.7 is released. Tomisin's words on how far to go: *"do everything we can to finish on a high"*. ADR 0440 holds the
decisions; this file says what each step is, and where it's got to. The longer version, with pictures, is a private page:
https://claude.ai/artifact/ECtrkitHPoL4eJXSbxwM1C

**Done means:** every main screen works with the text at 235 %, on an iPhone SE and on an iPad; VoiceOver and Voice Control reach everything;
every word can be read in light and dark; and the settings people already have on in iOS are followed.

## Steps

| | Step | Branch | Where it is |
|---|---|---|---|
| 1 | Pictures of every screen at 235 % and at the largest size, and Apple's own audit | `pocket-647` | going |
| 2 | Colours, and Increase Contrast | `pocket-645` | built |
| 3 | Text: the shared parts, Bold Text, and a *Plain font* setting; and Home | `pocket-646` | built |
| 4 | The song player and *Name the notes* at large text | `pocket-647`; the player is drawn for Tomisin first | |
| 5 | The Library, the Journal and the Practice log | `pocket-648` | built |
| 6 | Practice | `pocket-648`, and `pocket-647` for an exercise before and while it runs | built |
| 7 | Everything else, the widgets and the share sheet included | `pocket-648` | built |
| 8 | VoiceOver, Voice Control, and how large things are to touch | `pocket-650` | built |
| 9 | Movement, the two haptics from July, the iPad, and a keyboard | `pocket-650`, with the haptics from `pocket-649` | movement and haptics built |
| 10 | People who use these every day try it, then the release | | |

## Decided by Tomisin (2027-01-02)

1. Darker words in light mode: yes.
2. Where a word doesn't fit, its row goes to **one column**. A word is never shrunk to fit.
3. Testers who use VoiceOver are looked for on AppleVis's forum. Tomisin posts.
4. July's two haptics are in 1.7.
5. Both font changes are in 1.7: following iOS's Bold Text, and a plainer font to choose.
