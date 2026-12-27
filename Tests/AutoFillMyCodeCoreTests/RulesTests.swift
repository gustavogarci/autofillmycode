import XCTest
@testable import AutoFillMyCodeCore

final class RulesTests: XCTestCase {
    let chrome = Browser.all[0]
    let edge = Browser.all[1]
    let popup = "chrome-extension://pejdijmoenmkgeppbflobdenhhabjlaj/page_popup.html"

    func testReadsCodes() {
        XCTAssertEqual(Rules.code(in: "123 456"), "123456")
        XCTAssertEqual(Rules.code(in: "1 2 3\u{a0}\u{a0}4 5 6"), "123456")
        XCTAssertEqual(Rules.code(in: "000000"), "000000")
    }

    func testRejectsAnythingThatIsNotSixPlainDigits() {
        for text in ["", "12345", "1234567", "12345a", "123-456", "Code 123456", "١٢٣٤٥٦", "１２３４５６"] {
            XCTAssertNil(Rules.code(in: text), text)
        }
    }

    func testAcceptsApplesPopup() {
        XCTAssertTrue(Rules.isApplePopup(popup, for: chrome))
        XCTAssertTrue(Rules.isApplePopup(popup + "?popupWindow=1", for: chrome))
        XCTAssertTrue(Rules.isApplePopup("chrome-extension://mfbcdcnpokpoajjciilocoachedjkima/page_popup.html", for: edge))
    }

    func testRejectsEveryOtherPage() {
        for url in [
            "", "about:blank",
            "https://pejdijmoenmkgeppbflobdenhhabjlaj/page_popup.html",
            "https://example.com/?u=\(popup)",
            "chrome-extension://aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa/page_popup.html",
            "chrome-extension://pejdijmoenmkgeppbflobdenhhabjlaj.example.com/page_popup.html",
            "chrome-extension://pejdijmoenmkgeppbflobdenhhabjlaj@evil/page_popup.html",
            "chrome-extension://pejdijmoenmkgeppbflobdenhhabjlaj:80/page_popup.html",
            "chrome-extension://pejdijmoenmkgeppbflobdenhhabjlaj/settings.html",
            "chrome-extension://pejdijmoenmkgeppbflobdenhhabjlaj/x/../page_popup.html",
        ] { XCTAssertFalse(Rules.isApplePopup(url, for: chrome), url) }
        // The Edge store's ID is not valid in Chrome.
        XCTAssertFalse(Rules.isApplePopup("chrome-extension://mfbcdcnpokpoajjciilocoachedjkima/page_popup.html", for: chrome))
    }

    func testTypesOnlyIntoTheNextEmptyBox() {
        let empty = ["", "", "", "", "", ""]
        XCTAssertTrue(Rules.isReady(empty, for: "123456", at: 0))
        XCTAssertFalse(Rules.isReady(empty, for: "123456", at: 1))
        XCTAssertTrue(Rules.isReady(["1", "2", "", "", "", ""], for: "123456", at: 2))
        XCTAssertFalse(Rules.isReady(["1", "9", "", "", "", ""], for: "123456", at: 2))
        XCTAssertFalse(Rules.isReady(["", "", "", "", "", "6"], for: "123456", at: 0))
        XCTAssertFalse(Rules.isReady(["", "", ""], for: "123456", at: 0))
        XCTAssertFalse(Rules.isReady(empty, for: "123456", at: 6))
    }

    func testRecognizesTranslatedCodeWindows() {
        var texts = HelperTexts()
        XCTAssertEqual(texts.browser(forHeader: "Enable Password AutoFill for Chrome"), chrome)
        XCTAssertNil(texts.browser(forHeader: "Enable Password AutoFill for Firefox"))
        texts.add(strings: ["Enable Password AutoFill for Edge": "Activar autorrelleno de contraseña para Edge"])
        texts.add(windowStrings: ["x.title": "Código de verificación"])
        XCTAssertEqual(texts.browser(forHeader: "Activar autorrelleno de contraseña para Edge"), edge)
        XCTAssertTrue(texts.windowTitles.contains("Código de verificación"))
    }
}
