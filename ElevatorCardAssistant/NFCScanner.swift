//
//  NFCScanner.swift
//  电梯卡助手
//
//  用 Core NFC 读卡：拿到卡号（UID）、判断芯片家族，并给出"这台 iPhone 能不能用"的结论。
//
//  重要事实（决定了本 App 的能力边界）：
//  1. Core NFC 只能"读"，第三方 App 无法让 iPhone 模拟成任意一张卡；
//  2. iOS 13 起 Core NFC 不支持 MIFARE Classic（国内电梯卡/门禁卡的主流卡型），
//     遇到这类卡通常连卡号都读不到；
//  3. 因此本 App 的定位是"识别 + 归档 + 给物业登记用的卡号"，不做也不能做复制。
//

import Foundation
import Combine
import CoreNFC
import UIKit

/// 一次读卡的结构化结果
struct ScanOutcome: Identifiable {
    let id = UUID()
    var uid: String
    var technology: String
    var chipName: String
    var uidLength: Int
    var advice: String
    var level: CardAdviceLevel
}

final class NFCScanner: NSObject, ObservableObject {
    @Published var isScanning = false
    @Published var outcome: ScanOutcome?
    @Published var message: String?

    private var session: NFCTagReaderSession?

    var isAvailable: Bool { NFCTagReaderSession.readingAvailable }

    func start() {
        guard NFCTagReaderSession.readingAvailable else {
            message = "这台设备没有可用的 NFC 读卡能力（需要 iPhone 7 或更新机型，系统 iOS 13+）。"
            return
        }
        outcome = nil
        message = nil

        let session = NFCTagReaderSession(
            pollingOption: [.iso14443, .iso15693],
            delegate: self,
            queue: nil
        )
        session.alertMessage = "把电梯卡贴到 iPhone 顶部（刘海 / 摄像头附近）"
        session.begin()
        self.session = session
        isScanning = true
    }

    func cancel() {
        session?.invalidate()
        session = nil
        isScanning = false
    }

    // MARK: - 卡型判断

    fileprivate static func hex(_ data: Data) -> String {
        data.map { String(format: "%02X", $0) }.joined(separator: " ")
    }

    fileprivate static func describe(_ tag: NFCTag) -> ScanOutcome {
        switch tag {
        case .miFare(let mifareTag):
            let uid = hex(mifareTag.identifier)
            let length = mifareTag.identifier.count
            switch mifareTag.mifareFamily {
            case .ultralight:
                return ScanOutcome(
                    uid: uid,
                    technology: "ISO 14443-A · MIFARE Ultralight",
                    chipName: "MIFARE Ultralight / NTAG21x",
                    uidLength: length,
                    advice: "这是一张可读写的 NTAG 小容量卡，iPhone 能读到卡号和内容。它一般不用作电梯卡；如果门禁只校验卡号，可以把它当空白卡交给物业重新发卡。",
                    level: .warn
                )
            case .plus:
                return ScanOutcome(
                    uid: uid,
                    technology: "ISO 14443-A · MIFARE Plus",
                    chipName: "MIFARE Plus（AES 加密）",
                    uidLength: length,
                    advice: "MIFARE Plus 用 AES 做认证，iPhone 读不到加密扇区、也不能冒充这张卡。若系统只校验卡号，可把卡号提供给物业登记。",
                    level: .bad
                )
            case .desfire:
                return ScanOutcome(
                    uid: uid,
                    technology: "ISO 14443-A · MIFARE DESFire",
                    chipName: "MIFARE DESFire EV1/EV2/EV3",
                    uidLength: length,
                    advice: "DESFire 的密钥锁在卡内安全芯片里，iPhone 只能读到卡号，无法复制或模拟。这是安全性较高的一类卡。",
                    level: .bad
                )
            default:
                return ScanOutcome(
                    uid: uid,
                    technology: "ISO 14443-A · MIFARE（未标明家族，多为 Classic）",
                    chipName: "MIFARE Classic 1K / 4K（推测）",
                    uidLength: length,
                    advice: "典型的物业 M1 卡。Core NFC 不支持 Classic 的加密扇区，iPhone 无法复制或模拟这张卡。可行路线是拿下面的卡号找物业，请他们在门禁系统里登记为手机凭证，或换成支持手机开门的方案。",
                    level: .bad
                )
            }

        case .iso15693(let tag15693):
            let uid = hex(tag15693.identifier)
            return ScanOutcome(
                uid: uid,
                technology: "ISO 15693（Vicinity）",
                chipName: "ICODE SLIX / Tag-it 等高频卡",
                uidLength: tag15693.identifier.count,
                advice: "ISO 15693 卡 iPhone 能读到卡号，也能读块数据，但仍然不能把手机变成这张卡。这类卡常见于部分写字楼电梯和门禁读头。",
                level: .warn
            )

        case .iso7816(let cpuTag):
            let uid = hex(cpuTag.identifier)
            return ScanOutcome(
                uid: uid.isEmpty ? "（该卡不返回卡号）" : uid,
                technology: "ISO 7816-4（CPU 卡）",
                chipName: "CPU 卡 / JavaCard",
                uidLength: cpuTag.identifier.count,
                advice: "这是带独立安全芯片的 CPU 卡，卡片与读头之间做双向加密认证。iPhone 读不到应用数据，也无法模拟，属于最不可能被手机替代的一类卡。",
                level: .bad
            )

        default:
            // FeliCa 等未轮询的卡型
            return ScanOutcome(
                uid: "—",
                technology: "其他 NFC 卡型",
                chipName: "未识别的卡型",
                uidLength: 0,
                advice: "这张卡的协议不在本 App 的读取范围内（例如 FeliCa）。请重新贴卡，或确认它是一张 13.56MHz 的门禁卡。",
                level: .warn
            )
        }
    }
}

// MARK: - NFCTagReaderSessionDelegate

extension NFCScanner: NFCTagReaderSessionDelegate {

    func tagReaderSessionDidBecomeActive(_ session: NFCTagReaderSession) {
        // 会话已就绪，等待贴卡
    }

    func tagReaderSession(_ session: NFCTagReaderSession, didInvalidateWithError error: Error) {
        self.session = nil
        DispatchQueue.main.async { self.isScanning = false }

        if let readerError = error as? NFCReaderError,
           readerError.code == .readerSessionInvalidationErrorUserCanceled {
            return
        }
        DispatchQueue.main.async {
            self.message = error.localizedDescription
        }
    }

    func tagReaderSession(_ session: NFCTagReaderSession, didDetect tags: [NFCTag]) {
        guard let tag = tags.first else { return }

        if tags.count > 1 {
            session.alertMessage = "检测到多张卡，请一次只贴一张"
            DispatchQueue.global().asyncAfter(deadline: .now() + 0.8) {
                session.restartPolling()
            }
            return
        }

        session.connect(to: tag) { [weak self] error in
            guard let self = self else { return }

            if let error = error {
                session.invalidate(errorMessage: "连接失败：\(error.localizedDescription)")
                return
            }

            let result = NFCScanner.describe(tag)

            DispatchQueue.main.async {
                self.outcome = result
                self.isScanning = false
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }

            session.alertMessage = "读取完成"
            session.invalidate()
        }
    }
}
