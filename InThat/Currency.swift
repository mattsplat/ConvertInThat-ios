import Foundation

struct Currency: Identifiable, Hashable {
    let code: String
    let name: String
    let symbol: String

    var id: String { code }
}
