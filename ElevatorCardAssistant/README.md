# 电梯卡助手 · iOS App（Xcode 工程）

一个只用 Core NFC 的 iPhone App：把电梯卡/门禁卡贴到手机顶部，读出**卡号（UID）、射频技术、芯片型号**，判断这台 iPhone 有没有可能用手机开门，并把每张卡归档成一条记录、生成给物业登记用的卡号二维码。

工程可直接用 Xcode 打开、真机运行，也可以改名后自己上架。

---

## 先说清楚能力边界（很重要）

苹果对 NFC 的限制决定了这个 App 只能做「识别」，不能做「复制」，这不是实现难度问题，是系统层面不允许：

| 想做的事 | iPhone 能不能 | 原因 |
| --- | --- | --- |
| 读 NFC 卡号 / 芯片型号 | 能（部分卡型） | Core NFC 的 NFCTagReaderSession 开放了 UID |
| 读 M1 卡的加密扇区 | 不能 | 从 iOS 13 起 Core NFC 不支持 MIFARE Classic |
| 让 iPhone 模拟成你的门禁卡 | 不能 | Apple DTS 明确：第三方 App 无法用 Core NFC 模拟任意 NFC 卡 |
| 用 Apple 钱包刷电梯 | 只有物业/厂商接入才行 | 需要发卡方在系统里下发数字凭证，不是复制实体卡 |

国内小区、写字楼的电梯卡绝大多数是 **MIFARE Classic（M1）**，属于上表第二行的情形：**iPhone 连卡号都读不到**。所以：

- 如果你贴卡后一直读不到 —— 这是预期结果，App 界面里也写了这条提示，不是 bug。
- 如果读到了 —— 说明你的卡是 ISO 15693 / Ultralight / DESFire / CPU 卡之一。App 会告诉你它的安全等级，以及能不能让物业把它登记成手机凭证。

## 功能

1. **读卡识别**：UID（十六进制）、字节长度、射频技术、芯片家族推断，并给出一句话结论（绿/橙/红三级）。
2. **卡包管理**：每张卡可命名（1 号楼电梯、公司 B 座）、加备注（物业电话、发卡日期），支持滑动删除。
3. **登记二维码**：把「卡号 + 芯片型号」生成二维码，直接给物业扫，不用手抄十六进制。二维码里没有任何密钥。
4. **使用说明页**：内置「为什么 iPhone 不能复制电梯卡」和三条可行路线，避免用户被别的 App 骗。
5. **纯本地**：数据存沙盒 Documents 里的 JSON，不联网、不上传、无账号、无第三方 SDK。

## 目录结构

```
ElevatorCardAssistant/
├── ElevatorCardAssistant.xcodeproj/
│   └── project.pbxproj
├── ElevatorCardAssistant/
│   ├── ElevatorCardApp.swift      App 入口
│   ├── AccessCard.swift           卡模型
│   ├── CardStore.swift            本地 JSON 存储
│   ├── NFCScanner.swift           Core NFC 读卡与卡型判断（核心逻辑）
│   ├── CardListView.swift         首页 + 读卡弹窗
│   ├── CardDetailView.swift       详情 + 二维码 + 分享
│   ├── GuideView.swift            使用说明 / 能力边界
│   ├── Info.plist
│   ├── ElevatorCardAssistant.entitlements
│   └── Assets.xcassets
└── README.md
```

## 怎么跑起来

1. 在 Mac 上用 **Xcode 15 或更新版本**打开 `ElevatorCardAssistant.xcodeproj`。
2. 选中 target → Signing & Capabilities：
   - Team 选你自己的开发者账号；
   - 把 `PRODUCT_BUNDLE_IDENTIFIER` 改成你自己的（例如 `com.你的名字.elevatorcard`），否则会因标识冲突无法签名；
   - 点 `+ Capability` → 添加 **Near Field Communication Tag Reading**（工程里已带好 entitlements，只需把账号能力对上）。
3. 连真机运行。**模拟器没有 NFC 硬件，读卡功能必然不可用**，界面其他部分可以预览。

### 关于开发者账号

`com.apple.developer.nfc.readersession.formats` 这个 NFC entitlement 需要 **Apple Developer Program（付费，688 元/年）** 才能在真机上签名成功，免费的个人 Apple ID 无法启用该能力。这是苹果的规则，不是工程配置问题。

如果你暂时没有付费账号，有两个选择：把 `CODE_SIGN_ENTITLEMENTS` 清空、删掉代码里 Core NFC 的调用，先只跑「卡包 + 二维码」部分；或者找人用付费账号给你签一个包。

## 三条真正能让手机开门的路线

1. **让物业登记手机凭证**：越来越多门禁系统支持把手机的 NFC/蓝牙/二维码录成一张新凭证。拿着本 App 生成的二维码或卡号去问物业，这是最省钱也最合规的做法。
2. **用物业/厂商自己的 App**：亲邻、1 号社区、云门禁这类平台走蓝牙或云端开门，不走卡模拟，iPhone 和安卓都能用。问物业他们系统对接了哪家。
3. **换实体卡或换手机**：安卓官方钱包（小米、华为等）在部分机型上可以模拟未加密门禁卡；iPhone 没有这个能力。若物业愿意，也可以直接给你发一张新的实体卡贴在手机壳后面。

## 常见问题

- **一直提示等待卡片**：确认卡是 13.56MHz 的高频卡（125kHz 的 ID 卡 iPhone 完全读不到）；贴卡位置在机身顶部，隔 1–2 厘米，别用力压；摘掉带金属片/磁吸的手机壳。
- **读到了但打不开电梯**：正常。读到卡号 ≠ 能模拟这张卡，看 App 里给出的结论和建议。
- **想做成真正能刷的 App**：需要走 Apple 的 NFC & SE Platform（仅欧盟地区、需苹果审核发 entitlement）或 Home Key / 员工工牌这类厂商合作计划，个人开发者拿不到。

## 合规提醒

只用于读取你本人持有、有授权的卡。复制或伪造他人门禁卡可能违反《治安管理处罚法》和物业管理规定。本工程不含任何写卡、克隆、破解功能，也不应被改造成此类工具。
