//
//  CardListView.swift
//  电梯卡助手
//
//  首页：卡包列表 + 读卡入口。
//

import SwiftUI

struct CardListView: View {
    @EnvironmentObject private var store: CardStore
    @State private var showScanSheet = false

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("电梯卡")
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        NavigationLink {
                            GuideView()
                        } label: {
                            Image(systemName: "questionmark.circle")
                        }
                    }
                    ToolbarItem(placement: .bottomBar) {
                        Button {
                            showScanSheet = true
                        } label: {
                            Label("读取电梯卡", systemImage: "wave.3.right.circle.fill")
                                .font(.headline)
                        }
                    }
                }
                .sheet(isPresented: $showScanSheet) {
                    ScanSheet()
                        .environmentObject(store)
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        if store.cards.isEmpty {
            emptyState
        } else {
            List {
                Section {
                    ForEach(store.cards) { card in
                        NavigationLink {
                            CardDetailView(card: card)
                        } label: {
                            CardRow(card: card)
                        }
                    }
                    .onDelete { store.delete(at: $0) }
                } footer: {
                    Text("向左滑动可删除。所有数据只保存在这台 iPhone 上。")
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "wave.3.right.circle")
                .font(.system(size: 64, weight: .light))
                .foregroundStyle(Color.accentColor)
            Text("还没有卡片")
                .font(.title3.weight(.semibold))
            Text("点下面的「读取电梯卡」，把卡贴在 iPhone 顶部，\nApp 会记录卡号、识别芯片型号，并告诉你\n这张卡能不能用手机代替。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                showScanSheet = true
            } label: {
                Label("读取电梯卡", systemImage: "wave.3.right")
                    .font(.headline)
                    .padding(.horizontal, 8)
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 8)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - 列表行

struct CardRow: View {
    let card: AccessCard

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: card.level.symbolName)
                .font(.title3)
                .foregroundStyle(color(for: card.level))
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 4) {
                Text(card.name)
                    .font(.headline)
                Text(card.uid)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
                Text(card.chipName)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private func color(for level: CardAdviceLevel) -> Color {
        switch level {
        case .good: return .green
        case .warn: return .orange
        case .bad: return .red
        }
    }
}

// MARK: - 读卡弹窗

struct ScanSheet: View {
    @EnvironmentObject private var store: CardStore
    @Environment(\.dismiss) private var dismiss

    @StateObject private var scanner = NFCScanner()
    @State private var cardName = ""
    @State private var didStart = false
    @State private var didSave = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let outcome = scanner.outcome {
                        resultSection(outcome)
                    } else {
                        waitingSection
                    }
                }
                .padding(20)
            }
            .navigationTitle("读取卡片")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("关闭") {
                        scanner.cancel()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink {
                        GuideView()
                    } label: {
                        Image(systemName: "info.circle")
                    }
                }
            }
            .onAppear {
                guard !didStart else { return }
                didStart = true
                scanner.start()
            }
        }
    }

    // MARK: 等待贴卡

    private var waitingSection: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(0.12))
                    .frame(width: 132, height: 132)
                Image(systemName: "wave.3.right")
                    .font(.system(size: 52, weight: .light))
                    .foregroundStyle(Color.accentColor)
            }

            Text("把电梯卡贴到 iPhone 顶部")
                .font(.title3.weight(.semibold))
            Text("不用摘掉手机壳，靠近摄像头那一端保持 1–2 厘米，停 2 秒。")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if scanner.isScanning {
                ProgressView("正在等待卡片…")
                    .padding(.top, 4)
            }

            if let message = scanner.message {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            Button {
                scanner.start()
            } label: {
                Label("重新开始读卡", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.bordered)

            Divider().padding(.vertical, 4)

            VStack(alignment: .leading, spacing: 8) {
                Label("读不到卡是正常现象", systemImage: "info.circle")
                    .font(.footnote.weight(.semibold))
                Text("国内大多数小区电梯卡是 MIFARE Classic（M1）卡，iPhone 的 NFC 从系统层面就不支持这种卡，App 也无法绕过——所以它连卡号都读不出来，更不可能被复制成手机里的卡。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .background(Color.secondary.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    // MARK: 读卡结果

    private func resultSection(_ outcome: ScanOutcome) -> some View {
        VStack(spacing: 18) {
            Image(systemName: outcome.level.symbolName)
                .font(.system(size: 44))
                .foregroundStyle(color(for: outcome.level))

            VStack(spacing: 6) {
                Text(outcome.uid)
                    .font(.system(.title2, design: .monospaced).weight(.semibold))
                    .textSelection(.enabled)
                Text("\(outcome.uidLength) 字节卡号")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 10) {
                infoRow("射频技术", outcome.technology)
                infoRow("芯片推断", outcome.chipName)
            }

            Text(outcome.advice)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 8) {
                Text("给这张卡起个名字")
                    .font(.footnote.weight(.semibold))
                TextField("比如：1 号楼电梯、公司 B 座", text: $cardName)
                    .textFieldStyle(.roundedBorder)
            }

            if didSave {
                Label("已存入卡包", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .font(.subheadline.weight(.semibold))
                Button("完成") { dismiss() }
                    .buttonStyle(.borderedProminent)
            } else {
                Button {
                    store.add(
                        uid: outcome.uid,
                        technology: outcome.technology,
                        chipName: outcome.chipName,
                        uidLength: outcome.uidLength,
                        advice: outcome.advice,
                        level: outcome.level,
                        name: cardName
                    )
                    withAnimation { didSave = true }
                } label: {
                    Text("存入卡包").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                Button {
                    didSave = false
                    cardName = ""
                    scanner.start()
                } label: {
                    Label("再读一张", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(title)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(width: 68, alignment: .leading)
            Text(value)
                .font(.footnote)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func color(for level: CardAdviceLevel) -> Color {
        switch level {
        case .good: return .green
        case .warn: return .orange
        case .bad: return .red
        }
    }
}
