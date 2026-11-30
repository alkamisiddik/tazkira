import Testing
import TazkiraCore

@Suite struct NotchTests {
    @Test func aNotchIsTheGapBetweenTheTwoMenuBarAreas() {
        let notch = Notch.measure(screenWidth: 1512, topInset: 32, leftArea: 660, rightArea: 664, fake: false)
        #expect(notch == Notch(width: 188, height: 32))

        // macOS may leave the side areas out or empty; the height alone still proves a notch.
        let missing = Notch.measure(screenWidth: 1512, topInset: 38, leftArea: nil, rightArea: 0, fake: false)
        #expect(missing == Notch(width: 185, height: 38))
    }

    @Test func screensWithoutANotchOnlyGetTheFakeOneWhenAskedFor() {
        // An external display or a Mac mini reports no top inset.
        #expect(Notch.measure(screenWidth: 2560, topInset: 0, leftArea: nil, rightArea: nil, fake: false) == nil)
        #expect(Notch.measure(screenWidth: 2560, topInset: 0, leftArea: nil, rightArea: nil, fake: true) == .fake)

        // A real notch always wins over the fake one.
        let real = Notch.measure(screenWidth: 1728, topInset: 32, leftArea: 760, rightArea: 760, fake: true)
        #expect(real == Notch(width: 208, height: 32))
    }
}
