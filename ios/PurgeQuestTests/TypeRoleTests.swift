//
//  TypeRoleTests.swift
//  PurgeQuestTests
//
//  The type roles, pinned: which face, how big, how heavy, how much tracking, whether capitals, and the Dynamic Type style
//  each scales with. Foundation-only, so these run in the Linux harness. Design:
//  docs/superpowers/specs/2026-12-05-elevation-typography-material-design.md, section 6.
//

import Testing
import Foundation
@testable import PurgeQuest

struct TypeRoleTests {

    // MARK: The table

    @Test func thereAreEightRolesInOrder() {
        #expect(TypeRole.allCases == [.display, .title, .plate, .eyebrow, .subhead, .figureL, .figureM, .figureS])
    }

    @Test func theCinzelRolesArePinned() {
        #expect(TypeRole.display.spec == TypeSpec(face: .cinzelBold, size: 34, weight: .bold, tracking: 0, capitals: false, tabularDigits: false, textStyle: .largeTitle))
        #expect(TypeRole.title.spec == TypeSpec(face: .cinzelSemibold, size: 22, weight: .semibold, tracking: 0, capitals: false, tabularDigits: false, textStyle: .title2))
        #expect(TypeRole.plate.spec == TypeSpec(face: .cinzelBold, size: 17, weight: .bold, tracking: 0.4, capitals: false, tabularDigits: false, textStyle: .headline))
    }

    @Test func theWordmarkIsALogoAtFortyFourPointsAndNotARole() {
        #expect(TypeRole.wordmark == TypeSpec(face: .cinzelBold, size: 44, weight: .bold, tracking: 0, capitals: false, tabularDigits: false, textStyle: .largeTitle))
        #expect(!TypeRole.allCases.contains { $0.spec == TypeRole.wordmark }, "a screen cannot pick the wordmark as a title")
    }

    @Test func theSystemRolesArePinned() {
        #expect(TypeRole.eyebrow.spec == TypeSpec(face: .system, size: 12, weight: .semibold, tracking: 1.0, capitals: true, tabularDigits: false, textStyle: .caption))
        #expect(TypeRole.subhead.spec == TypeSpec(face: .system, size: 15, weight: .semibold, tracking: 0, capitals: false, tabularDigits: false, textStyle: .subheadline))
        #expect(TypeRole.figureL.spec == TypeSpec(face: .system, size: 34, weight: .bold, tracking: 0, capitals: false, tabularDigits: true, textStyle: .largeTitle))
        #expect(TypeRole.figureM.spec == TypeSpec(face: .system, size: 22, weight: .semibold, tracking: 0, capitals: false, tabularDigits: true, textStyle: .title2))
        #expect(TypeRole.figureS.spec == TypeSpec(face: .system, size: 15, weight: .semibold, tracking: 0, capitals: false, tabularDigits: true, textStyle: .subheadline))
    }

    // MARK: The rules the table must keep

    @Test(arguments: TypeRole.allCases)
    func noRoleIsUnderTheTwelvePointFloor(role: TypeRole) {
        #expect(role.spec.size >= TypeRole.floorSize, "\(role): rule 6, nothing new is set under 12 pt")
        #expect(role.spec.textStyle.defaultSize >= TypeRole.floorSize)
    }

    @Test func theFloorIsTwelvePointsAndTheWordmarkClearsIt() {
        #expect(TypeRole.floorSize == 12)
        #expect(TypeRole.wordmark.size >= TypeRole.floorSize)
    }

    @Test func onlyDisplayTitleAndPlateAreCinzel() {
        let cinzel = TypeRole.allCases.filter { $0.spec.face.isCinzel }
        #expect(cinzel == [.display, .title, .plate], "D16: three Cinzel roles; small Cinzel capitals moved to SF (A-05)")
    }

    @Test(arguments: TypeRole.allCases)
    func aSystemRoleIsItsTextStylesDefaultSize(role: TypeRole) {
        let spec = role.spec
        if spec.face == .system {
            #expect(spec.size == spec.textStyle.defaultSize, "\(role): an SF role is an iOS text style, so it scales with Dynamic Type")
        }
    }

    @Test(arguments: TypeRole.allCases)
    func aCinzelRolesWeightAgreesWithItsFace(role: TypeRole) {
        let spec = role.spec
        switch spec.face {
        case .cinzelBold:     #expect(spec.weight == .bold)
        case .cinzelSemibold: #expect(spec.weight == .semibold)
        case .system:         break
        }
    }

    @Test func onlyTheEyebrowIsSetInCapitals() {
        #expect(TypeRole.allCases.filter { $0.spec.capitals } == [.eyebrow])
    }

    @Test func trackingBelongsToThePlateAndTheEyebrowOnly() {
        #expect(TypeRole.allCases.filter { $0.spec.tracking != 0 } == [.plate, .eyebrow])
        #expect(TypeRole.plate.spec.tracking == 0.4)
        #expect(TypeRole.eyebrow.spec.tracking == 1.0)
    }

    @Test func onlyTheFiguresUseTabularDigitsAndTheyAlwaysDo() {
        #expect(TypeRole.allCases.filter { $0.spec.tabularDigits } == [.figureL, .figureM, .figureS])
    }

    @Test func theFiguresStepDownInSize() {
        let sizes = [TypeRole.figureL, .figureM, .figureS].map { $0.spec.size }
        #expect(sizes == sizes.sorted(by: >))
        #expect(Set(sizes).count == 3)
    }

    // MARK: The faces

    @Test func theFacesTheTableNamesAreTheTwoThatAreBundled() {
        #expect(TypeRole.cinzelFaceNames == ["Cinzel-Bold", "Cinzel-SemiBold"])
    }

    @Test func theSystemFaceHasNoFontName() {
        #expect(TypeFace.system.fontName == nil)
        #expect(TypeFace.cinzelBold.fontName == "Cinzel-Bold")
        #expect(TypeFace.cinzelSemibold.fontName == "Cinzel-SemiBold")
    }

    @Test func theTextStylesDefaultSizesAreIOSsOwn() {
        #expect(TypeTextStyle.largeTitle.defaultSize == 34)
        #expect(TypeTextStyle.title2.defaultSize == 22)
        #expect(TypeTextStyle.headline.defaultSize == 17)
        #expect(TypeTextStyle.subheadline.defaultSize == 15)
        #expect(TypeTextStyle.caption.defaultSize == 12)
    }
}
