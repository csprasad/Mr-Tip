import XCTest
@testable import tip_calculator

final class TipMathTests: XCTestCase {
    func testCalculatesTaxTipAndPerPersonTotal() {
        let result = TipMath.calculate(100, tipPercent: 20, people: 2, taxPercent: 10)
        XCTAssertEqual(result.tax, 10)
        XCTAssertEqual(result.tip, 22)
        XCTAssertEqual(result.total, 132)
        XCTAssertEqual(result.each, 66)
    }

    func testDiscountIsAppliedBeforeTaxAndTip() {
        let result = TipMath.calculate(100, tipPercent: 10, people: 2, taxPercent: 10, discount: 20)
        XCTAssertEqual(result.tax, 8)
        XCTAssertEqual(result.tip, 8.8)
        XCTAssertEqual(result.total, 96.8)
        XCTAssertEqual(result.each, 48.4)
    }

    func testDiscountCannotExceedSubtotal() {
        let result = TipMath.calculate(80, tipPercent: 0, people: 2, taxPercent: 6, discount: 900)
        XCTAssertEqual(result.tax, 0)
        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.each, 0)
    }

    func testNegativeInputsAreClampedToZero() {
        let result = TipMath.calculate(-100, tipPercent: -20, people: 0, taxPercent: -6, discount: -50)
        XCTAssertEqual(result.tax, 0)
        XCTAssertEqual(result.tip, 0)
        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.each, 0)
    }

    func testPeopleCountNeverDividesByZero() {
        let result = TipMath.calculate(50, tipPercent: 10, people: 0)
        XCTAssertEqual(result.each, 55)
    }

    func testUserInputSupportsIndianAndInternationalSeparators() {
        XCTAssertEqual(Decimal.fromUserInput("1,250.50"), 1250.50)
        XCTAssertEqual(Decimal.fromUserInput("1.250,50"), 1250.50)
        XCTAssertEqual(Decimal.fromUserInput("1250,50"), 1250.50)
        XCTAssertEqual(Decimal.fromUserInput("₹ 1,250.50"), 1250.50)
    }
}

final class SplitMathTests: XCTestCase {
    private func item(
        _ name: String = "Coke",
        price: Decimal = 40,
        quantity: Int = 2,
        people: Set<String> = ["Carlox", "Narko"]
    ) -> PremiumItem {
        PremiumItem(name: name, unitPrice: price, quantity: quantity, people: people)
    }

    func testFixedTipIsDistributedWhenDiscountConsumesEntireSubtotal() {
        let result = SplitMath.calculate(
            items: [item()], people: ["Carlox", "Narko"],
            discount: 900, taxPercent: 6, tipPercent: 18,
            fixedTip: 500, usesFixedTip: true
        )

        XCTAssertEqual(result.subtotal, 80)
        XCTAssertEqual(result.discount, 80)
        XCTAssertEqual(result.taxableBase, 0)
        XCTAssertEqual(result.tax, 0)
        XCTAssertEqual(result.tip, 500)
        XCTAssertEqual(result.total, 500)
        XCTAssertEqual(result.personAmounts["Carlox"], 250)
        XCTAssertEqual(result.personAmounts["Narko"], 250)
    }

    func testPercentageTipAndTaxAreSplitByAssignedItems() {
        let result = SplitMath.calculate(
            items: [item(price: 100, quantity: 1)],
            people: ["Carlox", "Narko"],
            discount: 0, taxPercent: 10, tipPercent: 20,
            fixedTip: 0, usesFixedTip: false
        )

        XCTAssertEqual(result.subtotal, 100)
        XCTAssertEqual(result.tax, 10)
        XCTAssertEqual(result.tip, 22)
        XCTAssertEqual(result.total, 132)
        XCTAssertEqual(result.personAmounts["Carlox"], 66)
        XCTAssertEqual(result.personAmounts["Narko"], 66)
    }

    func testFixedTipIsAllocatedByOriginalItemShareAfterDiscount() {
        let result = SplitMath.calculate(
            items: [
                PremiumItem(name: "A", unitPrice: 100, quantity: 1, people: ["Carlox"]),
                PremiumItem(name: "B", unitPrice: 100, quantity: 1, people: ["Narko"])
            ],
            people: ["Carlox", "Narko"],
            discount: 100, taxPercent: 0, tipPercent: 18,
            fixedTip: 50, usesFixedTip: true
        )

        XCTAssertEqual(result.total, 150)
        XCTAssertEqual(result.personAmounts["Carlox"], 75)
        XCTAssertEqual(result.personAmounts["Narko"], 75)
    }

    func testUnassignedItemDoesNotDisappearFromPersonTotals() {
        let result = SplitMath.calculate(
            items: [PremiumItem(name: "Shared", unitPrice: 60, quantity: 1, people: [])],
            people: ["A", "B"],
            discount: 0, taxPercent: 0, tipPercent: 0,
            fixedTip: 0, usesFixedTip: false
        )

        XCTAssertEqual(result.total, 60)
        XCTAssertEqual(result.personAmounts["A"], 30)
        XCTAssertEqual(result.personAmounts["B"], 30)
    }

    func testRoundingRemainderIsReconciledToGrandTotal() {
        let result = SplitMath.calculate(
            items: [PremiumItem(name: "Shared", unitPrice: 10, quantity: 1, people: ["A", "B", "C"])],
            people: ["A", "B", "C"],
            discount: 0, taxPercent: 0, tipPercent: 0,
            fixedTip: 0, usesFixedTip: false
        )

        let sum = result.personAmounts.values.reduce(Decimal.zero, +)
        XCTAssertEqual(sum, result.total)
    }

    func testNoPeopleDoesNotCrash() {
        let result = SplitMath.calculate(
            items: [item()], people: [],
            discount: 0, taxPercent: 0, tipPercent: 0,
            fixedTip: 20, usesFixedTip: true
        )
        XCTAssertEqual(result.total, 100)
        XCTAssertTrue(result.personAmounts.isEmpty)
    }
}
