import CoreGraphics

nonisolated struct ShortcutConfiguration: Equatable, Sendable {
    var openWithReturn: Bool
    var openWithEnter: Bool
    var trashWithDelete: Bool
    var trashWithForwardDelete: Bool

    static let disabled = ShortcutConfiguration(
        openWithReturn: false,
        openWithEnter: false,
        trashWithDelete: false,
        trashWithForwardDelete: false
    )

    func action(for keyCode: Int64, finderIsEditingText: Bool = false) -> FinderAction? {
        guard !finderIsEditingText else { return nil }

        return switch keyCode {
        case KeyCode.returnKey where openWithReturn:
            .open
        case KeyCode.keypadEnter where openWithEnter:
            .open
        case KeyCode.delete where trashWithDelete:
            .moveToTrash
        case KeyCode.forwardDelete where trashWithForwardDelete:
            .moveToTrash
        default:
            nil
        }
    }
}

nonisolated enum FinderAction: Equatable, Sendable {
    case open
    case moveToTrash
}

nonisolated enum KeyCode {
    static let returnKey: Int64 = 36
    static let delete: Int64 = 51
    static let keypadEnter: Int64 = 76
    static let forwardDelete: Int64 = 117
    static let o: CGKeyCode = 31
}
