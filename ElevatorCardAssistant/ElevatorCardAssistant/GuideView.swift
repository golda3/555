//
//  GuideView.swift
//  电梯卡助手
//
//  讲清楚"为什么 iPhone 不能复制电梯卡"，以及三条真正可行的路线。
//

import SwiftUI

struct GuideView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header

                section(
                    title: "为什么 iPhone 不能复制电梯卡",
                    items: [
                        "读和复制是两件事。iPhone 的 Core NFC 只能「读」，苹果不允许第三方 App 让手机变成一张卡去骗过读头；Apple Wallet 里的门禁卡，是物业/厂商在系统里正式发一张数字凭证，不是复制你的实体卡。",
                        "国内小区和写字楼的电梯卡大多是 MIFARE Classic（俗称 M1 卡）。从 iOS 13 起，Core NFC 干脆不支持这类卡，连卡号都读不到——所以任何声称能在 iPhone 上「一键复制门禁卡」的 App 都做不到它承诺的事。",
                        "加密卡（CPU 卡、DESFire、Plus）的密钥存放在卡片自己的安全芯片里，做双向认证，本质上不可复制。这类卡的破解设备只对老式 M1 卡有效，对它们没用。"
                    ]
                )

                section(
                    title: "可行的三条路线",
                    items: [
                        "① 找物业登记手机凭证：越来越多门禁系统支持把手机 NFC/蓝牙/二维码录入成一张「虚拟卡」。带着本 App 生成的卡号二维码去问物业，这是最省钱也最合规的方式。",
                        "② 用物业/厂商自己的 App：亲邻、1 号社区、云门禁这类平台通常用蓝牙或云端开门，不走卡模拟，iPhone 和安卓都能用。问一下物业他们系统对接了哪家。",
                        "③ 换手机或用实体卡：安卓手机的官方钱包（小米、华为等）在部分机型上可以模拟未加密的门禁卡；iPhone 没有这个能力，这是系统层面的限制，不是 App 能绕过的。"
                    ]
                )

                section(
                    title: "本 App 能帮你做什么",
                    items: [
                        "把卡贴到手机顶部，识别它的芯片型号和卡号，明确告诉你这台 iPhone 有没有可能用它开门；",
                        "把每张卡登记成一条记录（1 号楼电梯、公司 B 座……），附上物业电话、发卡日期等备注；",
                        "生成只有卡号和芯片型号的登记二维码，直接给物业扫，不用手抄 8 位十六进制；",
                        "数据全部只存在这台 iPhone 的沙盒里，不联网、不上传、不需要登录。"
                    ]
                )

                section(
                    title: "请只用你自己有权限的卡",
                    items: [
                        "复制或伪造他人的门禁卡可能违反《治安管理处罚法》和物业管理规定。本 App 只读取你本人持有的卡，并把信息交给你有授权的物业去做登记，不提供任何写卡、克隆、破解功能。"
                    ]
                )

                footer
            }
            .padding(20)
        }
        .navigationTitle("使用说明")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "wave.3.right.circle.fill")
                .font(.system(size: 40))
                .foregroundStyle(Color.accentColor)
            Text("电梯卡助手")
                .font(.title2.weight(.bold))
            Text("先搞清楚你的卡是什么，再决定用哪条路让手机能开门。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 6) {
            Divider()
            Text("适用机型：iPhone 7 及更新机型，iOS 16 以上。")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("读卡位置在机身顶部（刘海 / 灵动岛一侧），隔 1–2 厘米贴上，不要用力压。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func section(title: String, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            ForEach(Array(items.enumerated()), id: \.offset) { pair in
                HStack(alignment: .top, spacing: 8) {
                    Circle()
                        .fill(Color.accentColor)
                        .frame(width: 5, height: 5)
                        .padding(.top, 7)
                    Text(pair.element)
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
