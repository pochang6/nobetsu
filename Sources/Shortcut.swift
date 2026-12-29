import AppKit
import Carbon.HIToolbox

/// 開始と停止を切り替えるキーの組み合わせ
struct Shortcut: Equatable {

    let keyCode: Int64
    let modifiers: CGEventFlags

    /// ショートカットに使う修飾キー。
    /// Caps Lock はオンの間ずっと、fn は F5 や矢印キーを押しただけで flags に入るので無視する
    private static let considered: CGEventFlags = [.maskControl, .maskAlternate, .maskShift, .maskCommand]

    init(keyCode: Int64, flags: CGEventFlags) {
        self.keyCode = keyCode
        self.modifiers = flags.intersection(Shortcut.considered)
    }

    func matches(keyCode: Int64, flags: CGEventFlags) -> Bool {
        keyCode == self.keyCode && flags.intersection(Shortcut.considered) == modifiers
    }

    // MARK: - 保存

    init?(stored: [String: Int]) {
        guard let keyCode = stored["keyCode"], let modifiers = stored["modifiers"],
              keyCode >= 0, modifiers >= 0 else { return nil }
        self.init(keyCode: Int64(keyCode), flags: CGEventFlags(rawValue: UInt64(modifiers)))
    }

    var stored: [String: Int] {
        ["keyCode": Int(keyCode), "modifiers": Int(modifiers.rawValue)]
    }

    // MARK: - 表示

    /// メニューに表示する文字列（例: ⌥Space）。修飾キーの順番は macOS のメニューに合わせる
    var title: String {
        var symbols = ""
        if modifiers.contains(.maskControl) { symbols += "⌃" }
        if modifiers.contains(.maskAlternate) { symbols += "⌥" }
        if modifiers.contains(.maskShift) { symbols += "⇧" }
        if modifiers.contains(.maskCommand) { symbols += "⌘" }
        return symbols + Shortcut.keyName(Int(keyCode))
    }

    private static let namedKeys: [Int: String] = [
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5",
        kVK_F6: "F6", kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10",
        kVK_F11: "F11", kVK_F12: "F12", kVK_F13: "F13", kVK_F14: "F14", kVK_F15: "F15",
        kVK_F16: "F16", kVK_F17: "F17", kVK_F18: "F18", kVK_F19: "F19", kVK_F20: "F20",
        kVK_Space: "Space", kVK_Return: "↩", kVK_ANSI_KeypadEnter: "⌅", kVK_Tab: "⇥",
        kVK_Delete: "⌫", kVK_ForwardDelete: "⌦", kVK_Escape: "ESC",
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
        kVK_JIS_Eisu: "英数", kVK_JIS_Kana: "かな",
    ]

    private static func keyName(_ keyCode: Int) -> String {
        namedKeys[keyCode] ?? printedCharacter(keyCode) ?? "キー\(keyCode)"
    }

    /// キーコードに対応する文字（例: 0 なら A）。キーボードの配列によって変わる
    private static func printedCharacter(_ keyCode: Int) -> String? {
        guard let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
              let property = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData)
        else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(property).takeUnretainedValue() as Data
        var deadKeys: UInt32 = 0
        var length = 0
        var characters = [UniChar](repeating: 0, count: 4)
        let status = data.withUnsafeBytes { buffer in
            UCKeyTranslate(buffer.bindMemory(to: UCKeyboardLayout.self).baseAddress!,
                           UInt16(keyCode), UInt16(kUCKeyActionDisplay), 0,
                           UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysBit),
                           &deadKeys, characters.count, &length, &characters)
        }
        let name = String(utf16CodeUnits: characters, count: length)
            .trimmingCharacters(in: .whitespacesAndNewlines.union(.controlCharacters))
        return status == noErr && !name.isEmpty ? name.uppercased() : nil
    }
}
