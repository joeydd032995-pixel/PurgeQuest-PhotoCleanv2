//
//  DungeonFontTests.swift
//  PurgeQuestTests
//
//  The part of the type roles that needs the app bundle, so it runs under Xcode only (it is not in the Linux harness):
//  every Cinzel face the role table names ships as a data asset, registers, and loads. The table itself is
//  TypeRoleTests.
//

import Testing
import UIKit
@testable import PurgeQuest

@MainActor
struct DungeonFontTests {

    @Test func everyCinzelFaceTheTableNamesShipsAsADataAsset() {
        for name in TypeRole.cinzelFaceNames {
            #expect(NSDataAsset(name: name) != nil, "\(name) is named by a type role but has no data asset")
        }
    }

    @Test func everyCinzelFaceTheTableNamesRegistersAndLoads() {
        DungeonFont.registerAll()
        for name in TypeRole.cinzelFaceNames {
            #expect(UIFont(name: name, size: 17) != nil, "\(name) did not register, so a role set in it would fall back to the system face")
        }
    }

    @Test func aCinzelRoleResolvesToACinzelFont() throws {
        DungeonFont.registerAll()
        for role in TypeRole.allCases where role.spec.face.isCinzel {
            let name = try #require(role.spec.face.fontName)
            let font = try #require(UIFont(name: name, size: CGFloat(role.spec.size)), "\(role)")
            #expect(font.fontName == name, "\(role) should load \(name)")
        }
    }
}
