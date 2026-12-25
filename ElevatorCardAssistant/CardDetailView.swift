//
//  CardDetailView.swift
//  电梯卡助手
//
//  卡片详情：可改名、加备注，并生成一张给物业看的登记二维码。
//

import SwiftUI
import UIKit
import CoreImage

struct CardDetailView: View {
    @EnvironmentObject private var store: CardStore

    @State private var draft: AccessCard
    @State private var showDeleteAlert = false

    init(card: AccessCard) {
        _draft = State(initialValue: card)
    }

    var body: some View {
        Form {
            Section("卡片") {
                TextField("名称", text: $draft.name)
                LabeledContent("卡号") {
                    Text(draft.compactUID)
                        .font(.system(.body, design: .monospaced))
                        .textSelection(.enabled)
                }
                LabeledContent("芯片", value: draft.chipName)
                LabeledContent("技术", value: draft.technology)
                LabeledContent("加入时间", value: draft.createdAt.formatted(date: .abbreviated, time: .shortened))
            }

            Section("这台 iPhone 能用它开门吗") {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: draft.level.symbolName)
                        .foregroundStyle(color(for: draft.level))
                    Text(draft.advice)
                        .font(.footnote)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 2)
            }

            Section {
                HStack {
                    Spacer()
                    QRCodeView(text: draft.registrationText)
                        .frame(width: 180, height: 180)
                    Spacer()
                }
                .padding(.vertical, 8)
                Text("把二维码给物业扫，或直接把卡号 \(draft.compactUID) 报给他们，请门禁系统把你的手机登记成一张新凭证。二维码里只有卡号和芯片型号，没有任何密钥。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("交给物业登记")
            }

            Section("备注") {
                TextEditor(text: $draft.note)
                    .frame(minHeight: 80)
                    .overlay(alignment: .topLeading) {
                        if draft.note.isEmpty {
                            Text("例如：物业电话、发卡日期")
                                .font(.footnote)
                                .foregroundStyle(.tertiary)
                                .padding(.top, 8)
                                .padding(.leading, 4)
                                .allowsHitTesting(false)
                        }
                    }
            }

            Section {
                ShareLink(item: draft.registrationText) {
                    Label("分享卡号", systemImage: "square.and.arrow.up")
                }
                Button(role: .destructive) {
                    showDeleteAlert = true
                } label: {
                    Label("从卡包删除", systemImage: "trash")
                }
            }
        }
        .navigationTitle(draft.name.isEmpty ? "未命名卡片" : draft.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("保存") { store.update(draft) }
            }
        }
        .alert("删除这张卡？", isPresented: $showDeleteAlert) {
            Button("删除", role: .destructive) { store.delete(draft) }
            Button("取消", role: .cancel) { }
        } message: {
            Text("只会删除本机记录，不会影响卡本身。")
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

// MARK: - 二维码

struct QRCodeView: View {
    let text: String

    var body: some View {
        Group {
            if let image = QRCode.image(from: text) {
                Image(uiImage: image)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.secondary.opacity(0.1))
                    .overlay(Text("无法生成").font(.caption2))
            }
        }
        .accessibilityLabel("卡号二维码")
    }
}

enum QRCode {
    static func image(from string: String) -> UIImage? {
        guard let filter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filter.setValue(Data(string.utf8), forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")
        guard let output = filter.outputImage else { return nil }

        let scaled = output.transformed(by: CGAffineTransform(scaleX: 6, y: 6))
        let context = CIContext()
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
