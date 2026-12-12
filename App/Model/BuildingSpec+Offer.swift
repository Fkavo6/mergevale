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

    /// The Build menu button for a blueprint that is not owned yet, for example "Buy Warehouse blueprint, 120 coins".
    func buyTitle(price: Int) -> String {
        "Buy \(name) blueprint, \(price) coins"
    }

    /// The name inside a sentence. The cottage reads in lowercase ("Tap where the cottage goes."); the other buildings
    /// keep their capital, as in the banners ("The Warehouse blueprint costs 120 coins.", "The Bakery oven does not fit
    /// there.").
    var nameInSentence: String {
        kind == .cottage ? name.lowercased() : name
    }

    /// The Build menu message line for a blueprint that is not owned yet, for example "Warehouse: free once 3 cottages
    /// are finished (1 of 3 so far), or buy it now for 120 coins."
    func unlockText(price: Int, cottagesNeeded: Int, cottagesFinished: Int) -> String {
        let goal = cottagesNeeded == 1 ? "1 cottage is" : "\(cottagesNeeded) cottages are"
        return "\(name): free once \(goal) finished (\(cottagesFinished) of \(cottagesNeeded) so far), or buy it now for \(price) coins."
    }
}
