// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import Testing

struct PlayersTests {
}

// MARK: -

extension PlayersTests {
    @Test
    func codable_numberOrSection() throws {
        let players = try [Players.one, #require(Players(count: 4)), .section]
        let data = try JSONEncoder().encode(players)

        #expect(String(bytes: data, encoding: .utf8) == #"[1,4,"section"]"#)
        #expect(try JSONDecoder().decode([Players].self, from: data) == players)
    }

    @Test(arguments: ["[0]", "[-1]", #"["choir"]"#])
    func codable_rejectsInvalid(json: String) {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode([Players].self, from: Data(json.utf8))
        }
    }

    @Test
    func init_atLeastOne() {
        #expect(Players(count: 0) == nil)
        #expect(Players(count: 1) == .one)
        #expect(Players.section.count == nil)
    }
}
