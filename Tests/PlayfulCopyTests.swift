import Foundation

var titles = Set<String>()
var comments = Set<String>()
for band in [0...39, 40...59, 60...79, 80...99, 100...100] {
    let deck = PlayfulCopy.cards(for: band.lowerBound)
    for score in band {
        precondition(PlayfulCopy.cards(for: score) === deck)
    }
    for card in deck.items {
        precondition(titles.insert(card.title).inserted)
        precondition(comments.insert(card.comment).inserted)
    }
    var previous = ""
    for _ in 0..<10 {
        var seen = Set<String>()
        for _ in deck.items {
            let card = deck.draw()
            precondition(card.title != previous && seen.insert(card.title).inserted)
            previous = card.title
        }
    }
}
let lines = [PlayfulCopy.openers, PlayfulCopy.waterEmpty, PlayfulCopy.waterLogged,
             PlayfulCopy.waterReminder, PlayfulCopy.restReminder, PlayfulCopy.offReminder]
let sequences = PlayfulCopy.loading.items
precondition(sequences.allSatisfy { $0.count == 3 })
let entries = lines.flatMap(\.items) + PlayfulCopy.overtimeLabels + sequences.flatMap { $0 }
precondition(Set(entries).count == entries.count)
print("通过：\(titles.count) 张称号与评语卡，\(entries.count) 条场景短句；五个分档各连续轮换十轮无轮内重复及跨轮连撞。")

var linesByHour = Set<String>()
for phase in InfernoShift.allCases {
    for line in phase.captions {
        precondition(line.count <= 11 && linesByHour.insert(line).inserted)
    }
    var live = Set<String>()
    var preview = Set<String>()
    for _ in 0..<4 {
        precondition(live.insert(phase.reply()).inserted)
        precondition(preview.insert(phase.reply(preview: true)).inserted)
    }
}
print("炼狱短评共 \(linesByHour.count) 条，首轮长评无重复。")
