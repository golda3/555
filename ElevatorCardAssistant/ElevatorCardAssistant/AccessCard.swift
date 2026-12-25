//
//  AccessCard.swift
//  电梯卡助手
//
//  一张被识别过的电梯卡 / 门禁卡。
//

import Foundation

/// 结论的严重程度，决定界面上标签的颜色。
enum CardAdviceLevel: String, Codable {
    case good   // 可以正常读出信息
    case warn   // 能读一部分，用途受限
    case bad    // iPhone 基本无法使用

    var symbolName: String {
        switch self {
        case .good: return "checkmark.seal.fill"
        case .warn: return "exclamationmark.triangle.fill"
        case .bad: return "xmark.octagon.fill"
        }
    }
}

struct AccessCard: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    /// 十六进制卡号，形如 "04 A2 1B 8C"
    var uid: String
    /// 射频技术与芯片家族，例如 "ISO 14443-A · MIFARE（可能为 Classic）"
    var technology: String
    /// 具体芯片型号推断，例如 "MIFARE Classic 1K / 4K（推测）"
    var chipName: String
    /// 卡号字节数，4 字节多为 M1 卡，8 字节多为 ISO 15693
    var uidLength: Int
    /// 识别结论，给用户看的一句话判断
    var advice: String
    var level: CardAdviceLevel
    /// 用户起的名字，例如 "1 号楼电梯"
    var name: String
    var note: String = ""
    var createdAt: Date = Date()

    /// 去掉空格，方便复制粘贴给物业
    var compactUID: String {
        uid.replacingOccurrences(of: " ", with: "")
    }

    /// 物业登记时最常要的格式：04A21B8C
    var registrationText: String {
        """
        卡号：\(compactUID)
        芯片：\(chipName)
        技术：\(technology)
        """
    }
}
