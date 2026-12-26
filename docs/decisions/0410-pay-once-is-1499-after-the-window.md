# ADR 0410 — Pay once is £14.99 after the founding window

- **Status:** Accepted. Decided by Tomisin on 2026-12-25 (*"lets go with £14.99"*), with availability still off and nobody
  ever having bought the plan. Written on `pocket-615-ipad-in-1-7`.
- **Date:** 2026-12-25
- **Amends:** ADR 0280 — **D1**, **D2**: after the founding window Pay once is £14.99, not £9.99. **D5**: so the schedule line
  ends *"or £14.99 once"* (D2 here). The founding prices, the £2.99 monthly, the free week, D3, D4, D6 and D7 stand.
- **Amends:** ADR 0319 — **D1**, **D2**: the same change, in its table and its schedule line. The 30 days stand.
- **Relates to:** 0256 (one plan, two ways to pay), 0274 (a price is held for as long as you keep the plan), 0277 (Pay once was
  £14.99 there too, from day 1), 0306 (the site, which says the price), 0320 (the wall's line, which names no later price)
- **Schema:** none. Prices are read from StoreKit (0256 D3).

## Context

0280 set the later price of Pay once at £9.99 on 2026-11-02, while 1.4 was in review. 1.7 is a bigger app: a band to practise
exercises with, fourteen puzzles, widgets, older takes beside newer ones, and routines, songs and chords that can be sent as a
link. On 2026-12-25 Tomisin reopened the price:

> I think these features have added a lot more value to the app, I'm thinking we increase the non-promo price from £10 to
> £15-20. The subscription price can stay as-is. I know we talked about maybe offering a single price but I think the
> subscription has value with the increased price.

**Now is still the time to change it.** Availability has been off since 7 August, so nobody has been able to buy at any price.
The one place £9.99 has been public is the site, as what the plan would cost later.

## Decisions

### D1 — The prices

| | Founding (days 1–30) | After |
|---|---|---|
| Monthly | **£0.99** a month, a free week first | **£2.99** a month, a free week first |
| **Pay once** | **£4.99** | **£14.99** |

Day 1, the 30 days, and founders keeping their price are as 0280 and 0319 have them. These are UK prices, and other storefronts
take App Store Connect's conversion (0256 D1).

### D2 — The schedule line

> The founding price is for Red Moon's first 30 days on sale. After that, it's £2.99 a month, or £14.99 once.

It's said where 0280 D5 says the schedule: the description, the site, the promotional text and posts. The app doesn't say it. The
wall shows the price the App Store gives it, and names no later one (0320).

### D3 — Why £14.99

- **Both ways to pay keep a point.** Pay once is five months of the monthly during the window, and five months of it after. At
  £9.99 it was 3.3 months after the window, and 0280 expected most players who stayed to pay once.
- **Each sale brings in half as much again**: about £10.62, against £7.08 at £9.99 (after 20% VAT and Apple's 15%
  under the Small Business Program). It brings in less overall only if more than a third of the people who'd have paid £9.99
  won't pay £14.99.
- **It's what others charge for one part of this.** On the UK App Store on 2026-12-25, Amazing Slow Downer and Anytune
  Pro+, which slow songs down and loop them, were £14.99 each. iReal Pro, chord charts with a band, was £19.99.

### D4 — The window's rule still holds

0280 D6, with 0319's days: nothing about the price changes in the first 30 days, and the next look at it is after day 90, with
sales in hand. This change is made before day 1 so that it doesn't break that.

## Alternatives not taken

- **£19.99**, the top of Tomisin's range. That's iReal Pro's price, and Red Moon has no reviews yet. A later rise for new players
  stays open (0274 D4).
- **Staying at £9.99.** 0280 turned £14.99 down for £9.99 *"as a price a player will call fair"*, when there was less in the app.
- **Pay once and nothing else.** Talked about on 2026-12-17. The wall is built for two products, so it would need a build, and
  only a subscription can start with a free week.

## Consequences

- **The founding window is worth more to a player.** Paying once in the first 30 days saves £10, where it saved £5.
- **Code:** none. The wall, *Your plan* and the FAQ read `displayPrice`, and the local StoreKit file has the founding prices.
- **Docs, in this change:** 0280 and 0319 (headers and notes), the notes in 0274, 0277 and 0320 that quote £9.99, `PROJECT.md`,
  `docs/architecture.md`, `docs/app-store-listing-copy.md` and the CHANGELOG.
- **Owed outside the repo:**
  - **App Store Connect's rise for day 31** goes to £14.99 (0280 D7), keeping the price existing subscribers pay.
  - **1.7's description.** Its record starts as a copy of 1.6.1's, which says £9.99.
  - The site's landing and support pages. Done the same night (#571).
  - The Marketing Foundation, and the press page in the draft PR #470.
