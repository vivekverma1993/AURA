import SwiftUI

/// Tiny pixel-art companions rendered from string bitmaps. Used by the Live Activity module.
enum PixelPet: Int, CaseIterable, Identifiable {
    case cat, ghost, slime
    var id: Int { rawValue }
    var title: String { ["Pixel Cat", "Ghost", "Slime"][rawValue] }

    // 12x10 body. 'x' = body, 'o' = darker detail, 'e' = eye slot (replaced by mood), 'm' = mouth slot
    var rows: [String] {
        switch self {
        case .cat: [
            "x..........x",
            "xx........xx",
            "xxx......xxx",
            ".xxxxxxxxxx.",
            ".xxxxxxxxxx.",
            ".xxexxxxexx.",
            ".xxxxmmxxxx.",
            ".xxxxxxxxxx.",
            "..xxxxxxxx..",
            "..xx....xx.."]
        case .ghost: [
            "....xxxx....",
            "..xxxxxxxx..",
            ".xxxxxxxxxx.",
            ".xxxxxxxxxx.",
            ".xxexxxxexx.",
            ".xxxxxxxxxx.",
            ".xxxxmmxxxx.",
            ".xxxxxxxxxx.",
            ".xxxxxxxxxx.",
            ".xx.xx.xx.x."]
        case .slime: [
            "............",
            "....xxxx....",
            "...xxxxxx...",
            "..xxxxxxxx..",
            ".xxxxxxxxxx.",
            ".xxexxxxexx.",
            "xxxxxmmxxxxx",
            "xxxxxxxxxxxx",
            ".xxxxxxxxxx.",
            "............"]
        }
    }
}

struct PixelPetView: View {
    let pet: PixelPet
    var mood: Int = 1          // 0 sleepy, 1 happy, 2 cheering
    var color: Color = .pink
    var body: some View {
        Canvas { ctx, size in
            let rows = pet.rows
            let cols = rows[0].count
            let px = min(size.width / CGFloat(cols), size.height / CGFloat(rows.count))
            let ox = (size.width - px * CGFloat(cols)) / 2, oy = (size.height - px * CGFloat(rows.count)) / 2
            for (y, row) in rows.enumerated() {
                for (x, ch) in row.enumerated() {
                    var c: Color?
                    switch ch {
                    case "x": c = color
                    case "e": c = mood == 0 ? color.opacity(0.0) : .black
                    case "m": c = mood == 2 ? .black : (mood == 1 ? color.opacity(0.55) : color)
                    default: c = nil
                    }
                    if ch == "e", mood == 0 {   // closed eyes: draw lower half-pixel line
                        ctx.fill(Path(CGRect(x: ox + CGFloat(x) * px, y: oy + (CGFloat(y) + 0.5) * px, width: px, height: px * 0.4)), with: .color(.black)); continue
                    }
                    guard let c else { continue }
                    ctx.fill(Path(CGRect(x: ox + CGFloat(x) * px, y: oy + CGFloat(y) * px, width: px + 0.5, height: px + 0.5)), with: .color(c))
                }
            }
        }
        .aspectRatio(1.2, contentMode: .fit)
    }
}
