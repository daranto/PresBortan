import Testing
@testable import PresBortan

struct ShortcutConfigurationTests {
    @Test func enabledOpenKeysMapToOpen() {
        let configuration = ShortcutConfiguration(
            openWithReturn: true,
            openWithEnter: true,
            trashWithDelete: false,
            trashWithForwardDelete: false
        )

        #expect(configuration.action(for: KeyCode.returnKey) == .open)
        #expect(configuration.action(for: KeyCode.keypadEnter) == .open)
        #expect(configuration.action(for: KeyCode.delete) == nil)
    }

    @Test func enabledDeleteKeysMapToTrash() {
        let configuration = ShortcutConfiguration(
            openWithReturn: false,
            openWithEnter: false,
            trashWithDelete: true,
            trashWithForwardDelete: true
        )

        #expect(configuration.action(for: KeyCode.delete) == .moveToTrash)
        #expect(configuration.action(for: KeyCode.forwardDelete) == .moveToTrash)
        #expect(configuration.action(for: KeyCode.returnKey) == nil)
    }

    @Test func disabledConfigurationDoesNotConsumeKeys() {
        #expect(ShortcutConfiguration.disabled.action(for: KeyCode.returnKey) == nil)
        #expect(ShortcutConfiguration.disabled.action(for: KeyCode.delete) == nil)
        #expect(ShortcutConfiguration.disabled.action(for: 0) == nil)
    }

    @Test func textEditingDisablesEveryShortcut() {
        let configuration = ShortcutConfiguration(
            openWithReturn: true,
            openWithEnter: true,
            trashWithDelete: true,
            trashWithForwardDelete: true
        )

        #expect(configuration.action(for: KeyCode.returnKey, finderIsEditingText: true) == nil)
        #expect(configuration.action(for: KeyCode.keypadEnter, finderIsEditingText: true) == nil)
        #expect(configuration.action(for: KeyCode.delete, finderIsEditingText: true) == nil)
        #expect(configuration.action(for: KeyCode.forwardDelete, finderIsEditingText: true) == nil)
    }
}
