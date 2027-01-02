import SwiftUI

// MARK: - The pages (ADR 0335)

extension ChordPickerSheet {

    /// A tab per page, every one named, so the player can see Shells is there without swiping to find
    /// it. Seven don't fit across a phone, so the row scrolls and keeps the page showing in view.
    var tabRow: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(pages, id: \.self) { tab($0) }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 2)
            }
            .accessibilityIdentifier("chordPicker.tabs")
            .onAppear { proxy.scrollTo(Self.tabID(shownPage), anchor: .center) }
            .onChange(of: page) { withAnimation { proxy.scrollTo(Self.tabID(shownPage), anchor: .center) } }
        }
        .padding(.bottom, 4)
    }

    /// A string id per tab, for the row's scroll and for UI tests.
    nonisolated static func tabID(_ page: ChordPickerPage) -> String { "chordPicker.page.\(page.rawValue)" }

    private func tab(_ tabPage: ChordPickerPage) -> some View {
        let isSelected = shownPage == tabPage
        return Button {
            withAnimation { page = tabPage }
            haptic(.light)
        } label: {
            Text(tabPage.tabLabel)
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(isSelected ? PocketColor.background : PocketColor.textPrimary)
                .lineLimit(1)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Capsule().fill(isSelected ? PocketColor.practice : PocketColor.surfaceStandard))
        }
        .buttonStyle(.borderlessInSheet)
        .id(Self.tabID(tabPage))
        // The tab says "Sus & 6ths"; VoiceOver says the page's whole name.
        .accessibilityLabel(tabPage.title)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityIdentifier(Self.tabID(tabPage))
    }

    /// The page's name with the arrows either side: a swipe can't be seen, and VoiceOver needs a control
    /// it can land on (as `PeriodHeader` has, ADR 0241). Under the name, where the page sits and what it
    /// holds, or on a swap's own page the chord being swapped.
    var pageHeader: some View {
        let shown = shownPage
        let neighbours = shown.neighbours(in: pages)
        let swapped = swapping.flatMap { $0.page == shown ? $0.name : nil }
        return HStack(spacing: 0) {
            arrow("chevron.left", to: neighbours.previous,
                  label: neighbours.previous.map { "Back to \($0.title)" } ?? "First page")
            Spacer(minLength: 4)
            VStack(spacing: 2) {
                RowTitle(shown.title, symbol: nil)
                    .font(.futura(.headline, weight: .semibold))
                    .foregroundStyle(PocketColor.textPrimary)
                    .lineLimitUntilLarge(1)
                    .minimumScaleFactor(0.8)
                Text(shown.caption(in: pages, count: count(on: shown), swapping: swapped))
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
                    .lineLimitUntilLarge(1)
                    .minimumScaleFactor(0.8)
            }
            .multilineTextAlignment(.center)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 4)
            arrow("chevron.right", to: neighbours.next,
                  label: neighbours.next.map { "On to \($0.title)" } ?? "Last page")
        }
        .padding(.horizontal, 6)
        .padding(.bottom, 4)
    }

    private func arrow(_ symbol: String, to target: ChordPickerPage?, label: String) -> some View {
        Button {
            guard let target else { return }
            withAnimation { page = target }
            haptic(.light)
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderlessInSheet)
        .disabled(target == nil)
        .opacity(target == nil ? 0.3 : 1)
        .accessibilityLabel(label)
    }

    /// The pages side by side, one screen wide, swiped between. A lazy horizontal `ScrollView`, as
    /// `PeriodPager`'s is, so only the page on screen draws its chord boxes.
    var pager: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(pages, id: \.self) { page in
                    pageView(page)
                        .containerRelativeFrame(.horizontal)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $page)
        .scrollIndicators(.hidden)
    }

    /// One page: its chips, or why it has none. A swap's page opens scrolled to the chord it replaces and
    /// keeps it in view as the root changes, since the marked chip is where *the same shape, another
    /// root* is tapped.
    private func pageView(_ page: ChordPickerPage) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                if count(on: page) == 0 {
                    emptyPage(page)
                } else {
                    LazyVGrid(columns: columns, spacing: 9) { chips(on: page) }
                        .padding(16)
                }
            }
            .scrollsPastItsButtons()
            .onAppear { scrollToCurrent(proxy) }
            .onChange(of: root) { withAnimation { scrollToCurrent(proxy) } }
            .onChange(of: columns.count) { scrollToCurrent(proxy) }
        }
    }

    private func scrollToCurrent(_ proxy: ScrollViewProxy) {
        guard current != nil else { return }
        proxy.scrollTo(Self.currentChipID, anchor: .center)
    }

    /// An empty page stays, so the tab row never shifts as the root changes, and says why it is empty
    /// (ADR 0335 D5). An empty My chords with nothing saved points to the placer, where a saved chord
    /// comes from.
    private func emptyPage(_ page: ChordPickerPage) -> some View {
        let message = page.emptyMessage(rootName: root.map { rootNames[$0] }, hasSavedChords: hasSavedChords)
        return VStack(spacing: 8) {
            Text(message.title)
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
            Text(message.detail)
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
            if page == .myChords && !hasSavedChords {
                Button("Build a chord") { showCustomBuilder = true }
                    .buttonStyle(.borderlessInSheet)
                    .font(.futura(.subheadline, weight: .semibold))
                    .padding(.top, 6)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .padding(.vertical, 44)
    }
}

// MARK: - Search (ADR 0335 D2)

extension ChordPickerSheet {

    /// The pages with a match, in page order.
    private var pagesWithMatches: [ChordPickerPage] { pages.filter { count(on: $0) > 0 } }

    /// A search leaves the pages: a match on another page would be as hidden as one in a folded section
    /// was, so a search is one list grouped by page, and this line says how far it reaches.
    var searchSummary: some View {
        let found = pagesWithMatches
        let matches = found.reduce(0) { $0 + count(on: $1) }
        return Text(ChordPickerPage.searchSummary(matches: matches, pages: found.count))
            .font(.futura(.footnote))
            .foregroundStyle(PocketColor.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
            .opacity(found.isEmpty ? 0 : 1)
    }

    var searchList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(pagesWithMatches, id: \.self) { page in
                    VStack(alignment: .leading, spacing: 10) {
                        searchGroupHeader(page)
                        LazyVGrid(columns: columns, spacing: 9) { chips(on: page) }
                    }
                }
                if pagesWithMatches.isEmpty { noMatches }
            }
            .padding(16)
        }
        .scrollsPastItsButtons()
    }

    private func searchGroupHeader(_ page: ChordPickerPage) -> some View {
        let count = count(on: page)
        return HStack(spacing: 6) {
            Text(page.title)
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
            Text("· \(count)")
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(page.title), \(count) \(count == 1 ? "match" : "matches")")
        .accessibilityAddTraits(.isHeader)
    }

    private var noMatches: some View {
        VStack(spacing: 10) {
            Text("No chords match")
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
            Button("Build one instead") { showCustomBuilder = true }
                .buttonStyle(.borderlessInSheet)
                .font(.futura(.subheadline, weight: .semibold))
                .tint(PocketColor.practice)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 44)
    }
}
