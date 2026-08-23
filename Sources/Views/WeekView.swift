import SwiftUI

struct ReviewView: View {
    @EnvironmentObject private var store: Store

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                Text("回顾")
                    .font(Type.screen()).foregroundColor(Palette.ink)
                    .padding(.top, 6).padding(.bottom, 14)

                Text("最近 7 天")
                    .font(Type.sub(.semibold)).foregroundColor(Palette.ink2)
                    .padding(.bottom, 6)

                card { RecentDaysChart(days: store.last7Days) }
                    .padding(.bottom, 20)

                if !store.archives.isEmpty {
                    Text("每日归档")
                        .font(Type.sub(.semibold)).foregroundColor(Palette.ink2)
                        .padding(.bottom, 6)
                    ArchiveListView(archives: store.archives)
                        .padding(.bottom, 16)
                }

                Text("每周进步")
                    .font(Type.sub(.semibold)).foregroundColor(Palette.ink2)
                    .padding(.bottom, 6)

                if store.weeklyReviews.isEmpty {
                    Text("还没有归档记录")
                        .font(Type.sub()).foregroundColor(Palette.muted)
                        .padding(.vertical, 16).frame(maxWidth: .infinity, alignment: .center)
                } else {
                    VStack(spacing: 0) {
                        ForEach(store.weeklyReviews) { r in WeeklyReviewRow(review: r) }
                    }
                }

                Spacer(minLength: 80)
            }
            .padding(.horizontal, 26)
        }
        .background(Palette.background)
    }

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(16)
            .background(Palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

// MARK: - Recent 7 days (equal-width bars on a track, value on top)

struct RecentDaysChart: View {
    let days: [(label: String, count: Int)]
    private var maxCount: Int { max(1, days.map { $0.count }.max() ?? 1) }

    var body: some View {
        GeometryReader { geo in
            let chartH = geo.size.height - 66
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, d in
                    VStack(spacing: 5) {
                        Text("\(d.count)")
                            .font(Type.caption(.semibold))
                            .foregroundColor(d.count > 0 ? Palette.ink : Palette.muted2)
                        ZStack(alignment: .bottom) {
                            RoundedRectangle(cornerRadius: 5).fill(Palette.track)
                            RoundedRectangle(cornerRadius: 5)
                                .fill(d.count > 0 ? Palette.accent : Palette.track)
                                .frame(height: max(4, chartH * CGFloat(d.count) / CGFloat(maxCount)))
                        }
                        .frame(height: chartH)
                        Text(d.label)
                            .font(Type.caption(.medium)).foregroundColor(Palette.muted)
                            .lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .frame(height: 170)
    }
}

// MARK: - Weekly progress row

struct WeeklyReviewRow: View {
    let review: Store.WeekReview

    var body: some View {
        HStack(spacing: 12) {
            Text(review.label)
                .font(Type.sub(.medium)).foregroundColor(Palette.ink2)
                .frame(width: 74, alignment: .leading)

            Text("完成 \(review.done) 项")
                .font(Type.sub()).foregroundColor(Palette.muted)
            Text("· 灵感 \(review.ideas) 条")
                .font(Type.sub()).foregroundColor(Palette.muted)

            Spacer()

            Image(systemName: review.trend == 1 ? "arrow.up.right" : (review.trend == -1 ? "arrow.down.right" : "minus"))
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(review.trend == 1 ? Palette.green : (review.trend == -1 ? Palette.red : Palette.muted2))
                .help(review.trend == 1 ? "比上周进步" : (review.trend == -1 ? "比上周退步" : "与上周持平"))
        }
        .padding(.horizontal, 6).padding(.vertical, 10)
    }
}

// MARK: - Daily archive list

struct ArchiveListView: View {
    let archives: [DailyArchive]
    var body: some View {
        ForEach(archives, id: \.id) { a in ArchiveRow(archive: a) }
    }
}

// MARK: - Daily archive card

struct ArchiveRow: View {
    let archive: DailyArchive
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeOut(duration: 0.2)) { expanded.toggle() }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "archivebox")
                        .font(.system(size: 14)).foregroundColor(Palette.accent)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(archive.label)
                            .font(Type.sub(.semibold)).foregroundColor(Palette.ink)
                        Text("完成 \(archive.doneCount) 项 · 灵感 \(archive.ideaCount) 条")
                            .font(Type.sub()).foregroundColor(Palette.muted)
                    }
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .medium)).foregroundColor(Palette.muted2)
                        .rotationEffect(.degrees(expanded ? 180 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 12).padding(.vertical, 11)

            if expanded {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(archive.doneTasks, id: \.id) { t in
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 11)).foregroundColor(Palette.accent)
                            Text(t.title).font(Type.sub()).foregroundColor(Palette.ink2).lineLimit(1)
                        }
                    }
                    if !archive.ideas.isEmpty {
                        Divider().foregroundColor(Palette.hairline.opacity(0.5))
                        ForEach(archive.ideas, id: \.id) { i in
                            HStack(alignment: .top, spacing: 6) {
                                Image(systemName: "lightbulb")
                                    .font(.system(size: 11)).foregroundColor(Palette.accent)
                                Text(i.title.isEmpty ? i.content : i.title)
                                    .font(Type.sub()).foregroundColor(Palette.muted).lineLimit(2)
                            }
                        }
                    }
                }
                .padding(.horizontal, 14).padding(.bottom, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 11))
        .shadow(color: Color.black.opacity(0.04), radius: 2, x: 0, y: 1)
        .padding(.bottom, 8)
    }
}
