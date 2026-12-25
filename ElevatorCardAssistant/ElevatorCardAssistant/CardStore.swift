//
//  CardStore.swift
//  电梯卡助手
//
//  本地卡包：用 JSON 存在沙盒 Documents 目录里，不上传、不联网。
//

import Foundation
import SwiftUI

final class CardStore: ObservableObject {
    @Published private(set) var cards: [AccessCard] = []

    private let fileURL: URL

    init() {
        let manager = FileManager.default
        let dir = manager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = dir.appendingPathComponent("elevator-cards.json")
        load()
    }

    // MARK: - 读写

    func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        cards = (try? decoder.decode([AccessCard].self, from: data)) ?? []
    }

    func save() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(cards) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    // MARK: - 增删改

    /// 同一张卡（卡号 + 技术相同）只保留一条，重复扫卡时更新名称而不是重建。
    @discardableResult
    func add(uid: String, technology: String, chipName: String, uidLength: Int,
             advice: String, level: CardAdviceLevel, name: String) -> AccessCard {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmed.isEmpty ? "未命名卡片" : trimmed

        if let index = cards.firstIndex(where: { $0.compactUID == uid && $0.technology == technology }) {
            cards[index].name = finalName
            cards[index].chipName = chipName
            cards[index].advice = advice
            cards[index].level = level
            save()
            return cards[index]
        }

        let card = AccessCard(uid: uid, technology: technology, chipName: chipName,
                              uidLength: uidLength, advice: advice, level: level, name: finalName)
        cards.insert(card, at: 0)
        save()
        return card
    }

    func update(_ card: AccessCard) {
        guard let index = cards.firstIndex(where: { $0.id == card.id }) else { return }
        cards[index] = card
        save()
    }

    func delete(at offsets: IndexSet) {
        cards.remove(atOffsets: offsets)
        save()
    }

    func delete(_ card: AccessCard) {
        cards.removeAll { $0.id == card.id }
        save()
    }
}
