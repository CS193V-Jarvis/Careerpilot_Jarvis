import SwiftUI

// The calendar at the top of Discover's events (issue #162). It starts as one week, a strip of 7
// days with ‹ › to move a week; "3 weeks" opens the whole range as a small grid. A dot under a day
// means it has events for you. Tap a day to see just that day's events below, so the page is never
// a long scroll of every event (DiscoverView).

struct EventCalendar: View {
    /// The first and last day that can have events (today, and the last day events were loaded for).
    let first: Date
    let last: Date
    /// How many events each day has, keyed by the start of the day.
    let counts: [Date: Int]
    /// Days with an event you registered for (issue #163), keyed by the start of the day. They get a ✓.
    var registeredDays: Set<Date> = []
    @Binding var selected: Date

    /// One week (the default) or every week.
    @State private var expanded = false
    private let calendar = Calendar.current

    /// Whole weeks, from the week with `first` to the week with `last`, so the grid lines up.
    private var weeks: [[Date]] {
        guard let start = calendar.dateInterval(of: .weekOfYear, for: first)?.start,
              let end = calendar.dateInterval(of: .weekOfYear, for: last)?.end else { return [] }
        var days: [Date] = []
        var day = start
        while day < end {
            days.append(day)
            day = calendar.date(byAdding: .day, value: 1, to: day) ?? end
        }
        return stride(from: 0, to: days.count, by: 7).map { Array(days[$0..<min($0 + 7, days.count)]) }
    }

    /// "S M T W T F S", starting on this phone's first day of the week.
    private var weekdayLetters: [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let firstIndex = calendar.firstWeekday - 1
        return Array(symbols[firstIndex...] + symbols[..<firstIndex])
    }

    /// The week the picked day is in (or the first week).
    private var selectedWeek: Int {
        weeks.firstIndex { week in week.contains { calendar.isDate($0, inSameDayAs: selected) } } ?? 0
    }

    var body: some View {
        let all = weeks
        let index = selectedWeek
        return VStack(spacing: 4) {
            weekHeader(all, index: index)
            HStack(spacing: 0) {
                ForEach(Array(weekdayLetters.enumerated()), id: \.offset) { _, letter in
                    Text(letter)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.ink2)
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)
            ForEach(expanded ? all : (all.isEmpty ? [] : [all[index]]), id: \.first) { week in
                HStack(spacing: 0) {
                    ForEach(week, id: \.self) { day in
                        dayCell(day)
                    }
                }
            }
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line))
        // A calendar grid can't grow forever and stay 7 across; past this size the day's list below
        // still follows the Text Size setting.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    /// "Dec 1 – 7" with ‹ › (one week), or "Next 3 weeks", and the button that switches between them.
    private func weekHeader(_ all: [[Date]], index: Int) -> some View {
        HStack(spacing: 4) {
            if expanded {
                Text("Next \(all.count) weeks")
                    .font(.subheadline.weight(.semibold))
            } else if all.indices.contains(index), let start = all[index].first, let end = all[index].last {
                weekArrow("chevron.left", label: "Previous week", available: index > 0) {
                    move(to: index - 1, in: all)
                }
                Text(weekTitle(start, end))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.ink)
                weekArrow("chevron.right", label: "Next week", available: index < all.count - 1) {
                    move(to: index + 1, in: all)
                }
            }
            Spacer(minLength: 0)
            Button {
                withAnimation(.easeInOut(duration: 0.25)) { expanded.toggle() }
            } label: {
                Label(expanded ? "1 week" : "\(all.count) weeks",
                      systemImage: expanded ? "chevron.up" : "chevron.down")
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
            }
            .accessibilityLabel(expanded ? "Show one week" : "Show all \(all.count) weeks")
        }
        .foregroundStyle(Theme.agent)
        .frame(minHeight: expanded ? 44 : nil)
    }

    /// ‹ or ›. On the first week there's no ‹, and on the last week no ›: the arrow is hidden (its
    /// space kept, so the dates don't jump), because a blue arrow there looked like it still worked.
    private func weekArrow(_ symbol: String, label: String, available: Bool,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .foregroundStyle(Theme.agent)
        .opacity(available ? 1 : 0)
        .disabled(!available)
        .accessibilityLabel(label)
        .accessibilityHidden(!available)
    }

    /// "Dec 1 – 7", or "Nov 30 – Dec 6" across a month.
    private func weekTitle(_ start: Date, _ end: Date) -> String {
        let sameMonth = calendar.isDate(start, equalTo: end, toGranularity: .month)
        let first = start.formatted(.dateTime.month(.abbreviated).day())
        let last = sameMonth ? end.formatted(.dateTime.day()) : end.formatted(.dateTime.month(.abbreviated).day())
        return "\(first) – \(last)"
    }

    /// Goes to another week and picks its first day with events (or its first day that's in range).
    private func move(to week: Int, in all: [[Date]]) {
        guard all.indices.contains(week) else { return }
        let start = calendar.startOfDay(for: first)
        let days = all[week].filter { $0 >= start && $0 <= last }
        guard let day = days.first(where: { (counts[$0] ?? 0) > 0 }) ?? days.first else { return }
        withAnimation(.easeOut(duration: 0.2)) { selected = day }
    }

    private func dayCell(_ day: Date) -> some View {
        let inRange = day >= calendar.startOfDay(for: first) && day <= last
        let count = counts[day] ?? 0
        let isSelected = calendar.isDate(day, inSameDayAs: selected)
        let isToday = calendar.isDateInToday(day)
        return Button {
            withAnimation(.easeOut(duration: 0.2)) { selected = day }
        } label: {
            VStack(spacing: 3) {
                Text(day.formatted(.dateTime.day()))
                    .font(.subheadline.weight(isSelected || isToday ? .bold : .regular))
                    .monospacedDigit()
                    .foregroundStyle(isSelected ? Theme.onAccent : inRange ? Theme.ink : Theme.ink2)
                    .frame(width: 34, height: 34)
                    .background(isSelected ? Theme.agent : Color.clear, in: Circle())
                    .overlay(Circle().stroke(Theme.agent, lineWidth: isToday && !isSelected ? 1.5 : 0))
                // Up to 3 dots, so a busy day looks busier without getting noisy. A day you're
                // registered for shows a ✓ instead.
                HStack(spacing: 2) {
                    if registeredDays.contains(day) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 8, weight: .heavy))
                            .foregroundStyle(Theme.agent)
                    } else {
                        ForEach(0..<min(count, 3), id: \.self) { _ in
                            Circle().fill(Theme.agent).frame(width: 5, height: 5)
                        }
                    }
                }
                .frame(height: 8)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!inRange)
        .opacity(inRange ? 1 : 0.35)
        .accessibilityLabel(label(day, count: count, isToday: isToday))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityHidden(!inRange)
    }

    private func label(_ day: Date, count: Int, isToday: Bool) -> String {
        let date = day.formatted(.dateTime.weekday(.wide).month(.wide).day())
        let events = count == 0 ? "no events" : count == 1 ? "1 event" : "\(count) events"
        let registered = registeredDays.contains(day) ? ", registered for one" : ""
        return "\(isToday ? "Today, " : "")\(date), \(events)\(registered)"
    }
}
