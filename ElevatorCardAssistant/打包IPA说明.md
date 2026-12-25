# 怎么把它变成 ipa（装到 iPhone 上）

## 先说清楚为什么不能直接给你一个 ipa

ipa 不是压缩包那么简单，它是**用 Xcode 编译、再由苹果证书签名**出来的。编译 iOS 应用的工具链（Xcode / clang 的 iOS SDK / codesign）**只存在于 macOS**：

- 你现在这台是 Windows，装不了 Xcode；
- 云主机是 Linux，同样没有 iOS SDK；
- 所以在这两个环境里，任何人都变不出一个能装的 ipa，这不是我偷懒。

但有一条不需要 Mac 的路：**让 GitHub 的免费 macOS 机器帮你编译**。工程里已经把这套自动化配好了（`scripts/make-ipa.sh` + `.github/workflows/build-ipa.yml` + 共享 scheme），你只要上传仓库、点一下按钮，就能下载到 ipa。

---

## 路线 A：没有 Mac（推荐，免费）

### 1. 上传到 GitHub

1. 注册/登录 GitHub，点右上角 `+` → **New repository**，名字随便（如 `elevator-card`），可以选 **Private**。
2. 建好后在仓库页点 **uploading an existing file**，把解压出来的 `ElevatorCardAssistant` 文件夹里的**全部内容**拖进去（包括 `.github`、`scripts` 这两个文件夹，它们是自动打包的关键），提交。

> 用命令行更快：`git init && git add . && git commit -m init && git remote add origin <你的仓库> && git push -u origin main`

### 2. 让 GitHub 编译

1. 仓库页点 **Actions** 标签 → 左边选 **Build unsigned IPA** → 右边 **Run workflow** → **Run workflow**。
2. 约 3–5 分钟跑完，点进这次运行，页面底部 **Artifacts** 里下载 `ElevatorCardAssistant-unsigned-ipa`。
3. 解压得到 `ElevatorCardAssistant-unsigned.ipa`。

> 额度：公开仓库用标准 runner 完全免费、不限量；私有仓库（GitHub Free）每月有 12 美元的计算额度，macOS 2 核按 0.062 美元/分钟计，约 190 分钟/月，一次构建 3–5 分钟，够你打 35–40 次。用完作业会直接失败（没绑卡的话不扣钱）。

### 3. 在 Windows 上签名安装

1. 打开 [sideloadly.io](https://sideloadly.io) 下载 Sideloadly（Windows 版），安装时按提示装好 iTunes 驱动。
2. iPhone 用数据线连电脑，手机上点「信任」。
3. 把 ipa 拖进 Sideloadly，`Apple ID` 填你的 Apple ID，点 **Start**，输入密码（如有双重验证，用 App 专用密码）。
4. 装完在 iPhone 上：**设置 → 通用 → VPN与设备管理 → 开发者应用 → 信任**。
5. 桌面出现「电梯卡助手」，可以打开。

### 4. 关键：免费账号 vs 付费账号

| | 免费 Apple ID | 付费开发者账号（688 元/年） |
| --- | --- | --- |
| 能否装上 | 能 | 能 |
| 有效期 | **7 天**，过期要重签 | 1 年 |
| 能否带 NFC 权限 | **不能**，签不上 | 能 |
| 打 ipa 时怎么选 | Run workflow 时勾选 `strip_nfc` | 不勾 |

也就是说：**要真正用 NFC 读卡，必须付费账号**。用免费账号只能装到「卡包 + 二维码 + 说明书」这部分——App 会因为拿不到 NFC 权限而提示"这台设备没有可用的 NFC 读卡能力"，其余功能正常。这也是苹果的规则，不是代码问题。

---

## 附录 1：网页上传的具体点法（照这个做不会错）

**第 0 步：先看清解压后有什么**

解压 zip，双击进 `ElevatorCardAssistant`，你应该正好看到这 7 项：

```
.github
scripts
ElevatorCardAssistant
ElevatorCardAssistant.xcodeproj
ExportOptions.plist
README.md
打包IPA说明.md
```

其中 `.github` 以点开头。Windows 资源管理器如果看不到它，打开「查看 → 显示 → 隐藏的项目」。

**第 1 步：建一个空仓库**

打开 github.com，登录后点右上角 `+` → **New repository**：

- Repository name 填 `elevator-card`（名字随便）
- 选 **Private**（想省额度也可以选 Public，见附录 2）
- 下面三个勾选框 **一个都不要勾**：Add a README file、Add .gitignore、Choose a license
- 点 **Create repository**

**第 2 步：进上传页**

空仓库页面中间有一行小字 `uploading an existing file`，点它。

**第 3 步：拖 7 项进去，不是拖 1 个文件夹**

回到资源管理器，**在 `ElevatorCardAssistant` 文件夹里面**按 Ctrl+A 全选这 7 项，一起拖进浏览器的虚线框：

| 你拖的东西 | 结果 |
| --- | --- |
| 文件夹里的 7 项（全选） | ✅ 目录结构正确，能跑 |
| 外层的 `ElevatorCardAssistant` 文件夹 | ❌ 仓库里多套一层，Actions 里看不到 workflow |
| 那个 zip 压缩包本身 | ❌ 仓库里只有一个压缩包，编不了 |

**第 4 步：提交**

等文件列表刷出来（20 个左右），拉到最下面点 `Commit changes`，弹窗里再点一次 `Commit changes`。

**第 5 步：花 30 秒检查结构**

回到仓库首页，根目录必须**直接**看到 `.github`、`scripts`、`ElevatorCardAssistant.xcodeproj`。

如果你只看到一个 `ElevatorCardAssistant` 文件夹、点进去才是这些内容，说明套了一层，必须重来：Settings → 拉到最底 **Delete this repository** → 从第 1 步重做。GitHub 网页不支持移动文件夹。

**第 6 步：开始构建**

1. 点仓库顶部 **Actions**
2. 左边列表选 **Build unsigned IPA**
3. 右边 **Run workflow** → 分支选 `main` → 免费账号把 `strip_nfc` 勾上 → 再点绿色 **Run workflow**
4. 黄色转圈=在跑，绿色对勾=成功（3–5 分钟）
5. 点进这次运行，页面**最底部**的 **Artifacts** → 下载 `ElevatorCardAssistant-unsigned-ipa` → 解压得到 ipa

**跑不动时的三种情况**

| 现象 | 原因 | 怎么办 |
| --- | --- | --- |
| Actions 里没有任何 workflow | 目录套了一层，或 `.github` 没上传 | 按第 5 步查结构，删库重传 |
| 报 `Unable to find a scheme` | `.xcodeproj/xcshareddata` 没传全 | 删掉仓库里的 `.xcodeproj`，重新整体拖一次 |
| Artifacts 是灰的 | 构建其实失败了 | 点进失败步骤看红字；脚本已内置 `chmod`，多为文件没传全，重跑一次 |

## 附录 2：额度怎么算，跑完怎么收尾

额度是「金额」不是「分钟」，按你用的机器单价扣：

| 场景 | 费用 |
| --- | --- |
| 公开仓库 + 标准 runner | 免费，不限量 |
| 私有仓库（GitHub Free） | 每月含 12 美元计算额度 |
| 其中 macOS 2 核 | 0.062 美元/分钟，12 美元 ≈ **190 分钟/月** |
| 一次完整构建 | 3–5 分钟 ≈ **35–40 次/月** |

- 额度每月 1 日 00:00 UTC 重置，**不结转**。
- 用完且没绑付款方式：作业直接失败，不扣钱。
- Artifact 默认保留 90 天，一个 ipa 约 1–2 MB。
- **省额度的做法**：先在私有仓库调通，之后把仓库改成公开（Settings → 最底 Danger Zone → Change visibility → Public），之后构建就完全不占额度了。代码公开没有风险 —— 签名证书在你自己的电脑和苹果账号里，不在仓库里。
- 每次改完代码，重新 `Commit` 一次就会自动触发构建（workflow 里配了 push 到 main 就跑），不用手动点。

---

## 路线 B：手边有 Mac / 能借到一台 Mac（10 分钟）

```bash
# 方式一：一条命令出未签名 ipa
cd ElevatorCardAssistant
bash scripts/make-ipa.sh          # 得到 ElevatorCardAssistant-unsigned.ipa

# 方式二：在 Xcode 里做签名版（推荐，能带上 NFC 权限）
open ElevatorCardAssistant.xcodeproj
# Signing & Capabilities 里选 Team、把 Bundle ID 改成自己的
# 菜单 Product → Archive → Distribute App → Development → Export
# 导出目录里就是签名好的 ipa
```

已附带 `ExportOptions.plist`，用命令行导出签名 ipa：

```bash
xcodebuild -exportArchive \
  -archivePath build/ElevatorCardAssistant.xcarchive \
  -exportOptionsPlist ExportOptions.plist \
  -exportPath export
```

---

## 路线 C：按小时租云 Mac

MacinCloud、MacStadium 等平台可以按小时租一台云 Mac（约 1 美元/小时），远程桌面进去，走路线 B 的步骤，10 分钟搞定，比买 Mac 便宜。适合你偶尔要打一次包。

---

## 常见问题

**Actions 报 `No signing certificate`**
工程默认用 `CODE_SIGNING_ALLOWED=NO` 走未签名构建，正常不会报这个。如果你自己改成了 Archive 导出，就必须先配好证书。

**ipa 装上闪退**
99% 是权限不匹配：用带 NFC entitlement 的包，却用不支持 NFC 的账号签了。换成 `strip_nfc` 的包，或用付费账号签。

**装上后点读卡，提示设备不支持 NFC**
同上，免费账号签的包没有 NFC 权限。功能降级是预期行为，代码里已经做了容错，不会崩。

**7 天后打不开了**
免费签名到期，用 Sideloadly 重新签一次即可（AltStore 可以设置成自动续签）。

**能不能上架 App Store**
可以，但审核时要在备注里说明用途（识别自有门禁卡、不提供复制功能），并准备好隐私说明。NFC 应用审核较严，建议先只做读卡+管理，不要提"复制门禁卡"。
