import MergevaleCore

extension BuildingSpec {
    /// What the Build menu offers, for example "Cottage, 2 by 2: needs 2 Timber walls, 1 Stone foundation, 1 Roof".
    var offerText: String {
        let needs = parts.map { need in
            "\(need.count) \(need.item.name)\(need.count > 1 ? "s" : "")"
        }
        return "\(offerTitle): needs \(needs.joined(separator: ", "))"
    }

    /// The Build menu button, for example "Cottage, 2 by 2". Short, so the menu never cuts it off; the menu's message
    /// carries the full `offerText`.
    var offerTitle: String {
        "\(name), \(width) by \(height)"
    }
}
