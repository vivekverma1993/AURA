import Foundation

/// All bundled content is procedural: nothing to download, every item is a recipe you can open and edit.
enum BuiltInContent {
    private static func wp(_ id: String, _ name: String, _ cat: WallpaperCategory, _ style: WallpaperStyle, _ colors: [String],
                           seed: Int = 3, angle: Double = 160, cx: Double = 0.5, noise: Double = 0) -> WallpaperSpec {
        var s = WallpaperSpec(id: "wp.\(id)", name: name, category: cat, style: style, colors: colors, angle: angle, seed: seed, complexity: cx, noise: noise)
        s.isBuiltIn = true
        s.createdAt = Date(timeIntervalSince1970: 1_760_000_000)
        return s
    }

    static let wallpapers: [WallpaperSpec] = [
        // Minimalist
        wp("min-sand", "Soft Sand", .minimalist, .minimal, ["#EFE7DA", "#D9C7AE"], seed: 4),
        wp("min-slate", "Slate", .minimalist, .minimal, ["#1F2328", "#3A424D", "#5B6B80"], seed: 9),
        wp("min-mist", "Mist", .minimalist, .minimal, ["#E6EBF0", "#B8C6D4"], seed: 12),
        wp("min-ink", "Ink Dot", .minimalist, .minimal, ["#101114", "#E8E8E8"], seed: 5),
        wp("min-blush", "Blush", .minimalist, .minimal, ["#F7E1E1", "#E6B7B7", "#FFFFFF"], seed: 2),
        // AMOLED
        wp("amo-black", "Pure Black", .amoled, .glow, ["#000000", "#12121A"], cx: 0.1),
        wp("amo-violet", "Violet Horizon", .amoled, .glow, ["#000000", "#4B2BFF", "#7C4DFF"], cx: 0.5),
        wp("amo-ember", "Ember Floor", .amoled, .glow, ["#000000", "#FF4A1C", "#FF9E4A"], cx: 0.35),
        wp("amo-cyan", "Cyan Edge", .amoled, .glow, ["#000000", "#00C2FF"], cx: 0.4),
        wp("amo-emerald", "Emerald Edge", .amoled, .glow, ["#000000", "#0E9F6E", "#7CFFC4"], cx: 0.45),
        // Abstract
        wp("abs-bauhaus", "Bauhaus", .abstract, .circles, ["#F2E9DC", "#E63946", "#457B9D", "#F4A261", "#1D3557"], seed: 14, cx: 0.5),
        wp("abs-waves", "Slow Waves", .abstract, .waves, ["#1B1B3A", "#693668", "#A74482", "#F84AA7", "#FF3562"], seed: 8, cx: 0.7),
        wp("abs-rings", "Echo", .abstract, .rings, ["#0B132B", "#1C2541", "#5BC0BE", "#6FFFE9"], seed: 6, cx: 0.6),
        wp("abs-aurora", "Silk", .abstract, .aurora, ["#0B0F2F", "#1A103D", "#FF6EC7", "#7C5CFF", "#31E7D6"], seed: 21, cx: 0.5),
        wp("abs-circles2", "Confetti", .abstract, .circles, ["#101820", "#FEE715", "#F96167", "#00A8E8", "#F9F9F9"], seed: 31, cx: 0.9),
        // Nature
        wp("nat-dusk", "Dusk Ridge", .nature, .mountains, ["#2B1B4D", "#8E4A7D", "#F0976A", "#FFD6A5", "#2A2350"], seed: 5, cx: 0.7),
        wp("nat-alpine", "Alpine Blue", .nature, .mountains, ["#10243A", "#3E6A99", "#BBD7EE", "#FFFFFF", "#274866"], seed: 18, cx: 0.8),
        wp("nat-forest", "Pine Haze", .nature, .mountains, ["#0F2A24", "#3B7A62", "#CFE8D5", "#F4F1C9", "#1E4D3F"], seed: 11, cx: 0.6),
        wp("nat-desert", "Mesa", .nature, .mountains, ["#3D1E1A", "#C0553B", "#F4A261", "#FFE0A3", "#7A2E26"], seed: 27, cx: 0.5),
        wp("nat-aurora", "Northern Lights", .nature, .aurora, ["#02050F", "#0B2236", "#3BF4A8", "#2FA8FF", "#9B5CFF"], seed: 40, cx: 0.7),
        // Space
        wp("spc-nebula", "Nebula", .space, .space, ["#03030B", "#140B3A", "#8E7CFF", "#3D5AFE", "#B14AED"], seed: 7, cx: 0.7),
        wp("spc-crimson", "Crimson Void", .space, .space, ["#06020A", "#2B0A1E", "#FF4D6D", "#C9184A", "#7B2CBF"], seed: 12, cx: 0.5),
        wp("spc-teal", "Tidal Galaxy", .space, .space, ["#01080D", "#05293A", "#2DE2E6", "#0FA3B1", "#3A86FF"], seed: 33, cx: 0.8),
        wp("spc-mono", "Moonless", .space, .space, ["#000000", "#0D0D12", "#B0B0C0", "#6C6C80", "#40405A"], seed: 2, cx: 0.9),
        // Neon
        wp("neo-grid", "Neon Grid", .neon, .hexGrid, ["#0A0014", "#1A0033", "#00F5D4", "#FF2E97"], seed: 4, cx: 0.5),
        wp("neo-rings", "Pulse", .neon, .rings, ["#050014", "#14003A", "#FF00E5", "#00E5FF", "#FFE600"], seed: 9, cx: 0.7),
        wp("neo-aurora", "Laser Aurora", .neon, .aurora, ["#05000F", "#10002B", "#39FF14", "#FF00C8", "#00F0FF"], seed: 15, cx: 0.8),
        wp("neo-glow", "Violet Glow", .neon, .glow, ["#05000F", "#B100FF", "#00E5FF"], cx: 0.8),
        // Cyberpunk
        wp("cyb-city", "Night City", .cyberpunk, .skyline, ["#0D0221", "#2D0A4E", "#FF2A6D", "#05D9E8", "#FFD319", "#05D9E8"], seed: 6, cx: 0.7),
        wp("cyb-chrome", "Chrome Rain", .cyberpunk, .skyline, ["#04101C", "#0B3954", "#BFD7EA", "#FF5A5F", "#FFE066", "#7DF9FF"], seed: 14, cx: 0.5),
        wp("cyb-magenta", "Magenta District", .cyberpunk, .skyline, ["#12001F", "#4A0D67", "#FF3CAC", "#784BA0", "#2B86C5", "#FFEB3B"], seed: 22, cx: 0.9),
        wp("cyb-mesh", "Neon Haze", .cyberpunk, .mesh, ["#0A0116", "#1B0B3A", "#FF2A6D", "#05D9E8", "#7B2CBF", "#FFD319"], seed: 9, cx: 0.6, noise: 0.15),
        // Luxury
        wp("lux-gold", "Black & Gold", .luxury, .rings, ["#050505", "#14100A", "#D4AF37", "#8C6B1F"], seed: 3, cx: 0.5),
        wp("lux-emerald", "Emerald Silk", .luxury, .aurora, ["#02140F", "#0B4D3A", "#1FAA7A", "#D4B96A"], seed: 8, cx: 0.4),
        wp("lux-marble", "Onyx Marble", .luxury, .waves, ["#0A0A0A", "#222222", "#8C8C8C", "#C9C9C9", "#F2F2F2"], seed: 5, cx: 0.7, noise: 0.1),
        wp("lux-rose", "Rose Gold", .luxury, .mesh, ["#1A0F10", "#3B1F24", "#E8B4A0", "#C9826B", "#F4D7C9"], seed: 19, cx: 0.4, noise: 0.08),
        // Anime-inspired (original artwork)
        wp("ani-moon", "Moonlit Rooftops", .anime, .skyline, ["#0B1033", "#3A2A7A", "#F28AAD", "#FFE9F3", "#FFD27D", "#FFF1B8"], seed: 5, cx: 0.7),
        wp("ani-sakura", "Sakura Evening", .anime, .mountains, ["#38206B", "#C26CA8", "#FFB5C8", "#FFF0F5", "#3B2A6E"], seed: 24, cx: 0.6),
        wp("ani-summer", "Summer Station", .anime, .skyline, ["#2C7DA0", "#89C2D9", "#FFD6A5", "#FFFFFF", "#FFF3B0", "#FFD6A5"], seed: 12, cx: 0.5),
        wp("ani-nightsky", "Starfall", .anime, .space, ["#050A24", "#1B2A6B", "#9DB7FF", "#5C7CFA", "#C77DFF"], seed: 41, cx: 0.9),
        // Gradient
        wp("grd-sunrise", "Sunrise", .gradient, .linear, ["#FF512F", "#F09819", "#FFD86F"], angle: 170),
        wp("grd-ocean", "Deep Ocean", .gradient, .linear, ["#0F2027", "#203A43", "#2C5364"], angle: 160),
        wp("grd-mesh", "Candy Mesh", .gradient, .mesh, ["#FFD1E8", "#C7B8FF", "#FF8FB8", "#8FD3FF", "#FFE29A"], seed: 11, cx: 0.5),
        wp("grd-aqua", "Aqua Blend", .gradient, .mesh, ["#0A2540", "#0B7A75", "#2DE2E6", "#7DFFB3", "#3A86FF"], seed: 8, cx: 0.4),
        wp("grd-dusk", "Dusky Violet", .gradient, .linear, ["#1F1C2C", "#928DAB"], angle: 180),
        // Glassmorphism
        wp("gls-frost", "Frosted Blue", .glass, .glass, ["#4A6CF7", "#9B5DE5", "#F15BB5", "#00BBF9", "#FEE440"], seed: 4, cx: 0.5),
        wp("gls-mint", "Mint Panes", .glass, .glass, ["#0F2027", "#2C5364", "#2DE2A6", "#3AA8FF", "#B7FFEA"], seed: 13, cx: 0.7),
        wp("gls-peach", "Peach Panes", .glass, .glass, ["#FF9A9E", "#FAD0C4", "#FFD1FF", "#FFB88C", "#FFFFFF"], seed: 6, cx: 0.4),
        wp("gls-dark", "Smoked Glass", .glass, .glass, ["#0B0B12", "#1B1B2F", "#5B6CFF", "#B14AED", "#00E5FF"], seed: 20, cx: 0.8),
        // Geometric
        wp("geo-poly", "Low-poly Teal", .geometric, .triangles, ["#0B2B33", "#145A66", "#1FA6A6", "#7DE2D1", "#E0FFF7"], seed: 5, cx: 0.5),
        wp("geo-poly2", "Low-poly Dusk", .geometric, .triangles, ["#1B1035", "#4B2A7B", "#C0467A", "#FF8C6B", "#FFD6A5"], seed: 17, cx: 0.7),
        wp("geo-hex", "Hex Field", .geometric, .hexGrid, ["#0A1128", "#001F54", "#4CC9F0", "#F72585"], seed: 3, cx: 0.3),
        wp("geo-bauhaus", "Primary Shapes", .geometric, .circles, ["#101010", "#F2C14E", "#F78154", "#4D9078", "#B4436C"], seed: 44, cx: 0.4),
        // Retro
        wp("ret-synth", "Synthwave", .retro, .synthwave, ["#1A0033", "#5A189A", "#FF3E96", "#FF6EC7", "#FFD319"], seed: 3),
        wp("ret-arcs", "70s Arcs", .retro, .retroArcs, ["#2B1A12", "#D9534F", "#F0AD4E", "#F7DC6F", "#5CB85C", "#5BC0DE"], seed: 6),
        wp("ret-miami", "Miami", .retro, .synthwave, ["#0D0221", "#4B1D8F", "#FF5C8A", "#00E5FF", "#FFE066"], seed: 9),
        wp("ret-sunset", "Sunset Drive", .retro, .synthwave, ["#240046", "#7B2CBF", "#FF9E00", "#FF6D00", "#FFD60A"], seed: 12),
        // Gaming
        wp("gam-matrix", "Arcade Grid", .gaming, .hexGrid, ["#020B02", "#052E16", "#39FF14", "#00FFA3"], seed: 8, cx: 0.6),
        wp("gam-red", "Red Team", .gaming, .hexGrid, ["#0A0000", "#2B0000", "#FF2E2E", "#FF8A00"], seed: 15, cx: 0.5),
        wp("gam-cyber", "Respawn", .gaming, .skyline, ["#0A0A1F", "#1E1B4B", "#6366F1", "#22D3EE", "#F472B6", "#FDE047"], seed: 31, cx: 0.9),
        wp("gam-void", "Void Runner", .gaming, .synthwave, ["#02010A", "#0B0B3B", "#7C3AED", "#22D3EE", "#F43F5E"], seed: 22),
    ]

    // MARK: Themes
    private static func widgets(_ preset: PresetChoice, wallpaper: WallpaperSpec, extra: ((inout [WidgetDesign]) -> Void)? = nil) -> [WidgetDesign] {
        var list: [WidgetDesign] = []
        for kind in [WidgetKind.digitalClock, .calendar, .quote, .habits] {
            var d = WidgetDesign.make(kind: kind, preset: preset, name: "\(preset.preset.name) · \(kind.title)")
            d.id = "w.\(preset.rawValue).\(kind.rawValue)"
            d.isBuiltIn = true
            list.append(d)
        }
        var photo = WidgetDesign.make(kind: .photo, preset: preset, name: "\(preset.preset.name) · Photo")
        photo.id = "w.\(preset.rawValue).photo"; photo.bgWallpaper = wallpaper; photo.isBuiltIn = true
        list.append(photo)
        extra?(&list)
        return list
    }

    private static func make(_ key: PresetChoice, tagline: String, home: WallpaperSpec, lock: WallpaperSpec, icon: IconStyle, tags: [ThemeTag]) -> ThemeDefinition {
        let p = key.preset
        var h = home, l = lock
        h.id = "wp.theme.\(key.rawValue).home"; h.name = "\(p.name) Home"; h.isBuiltIn = true
        l.id = "wp.theme.\(key.rawValue).lock"; l.name = "\(p.name) Lock"; l.isBuiltIn = true
        var pack = IconPackSpec(id: "icons.\(key.rawValue)", name: "\(p.name) Icons", style: icon, overrides: [:], isBuiltIn: true)
        pack.style = icon
        var t = ThemeDefinition(id: "theme.\(key.rawValue)", name: p.name, tagline: tagline,
                                palette: [p.bg[0], p.bg[1], p.accent, h.colors.count > 3 ? h.colors[3] : p.accent, p.text],
                                homeWallpaper: h, lockWallpaper: l, iconPack: pack, widgets: widgets(key, wallpaper: h),
                                fontDesign: p.font, fontWeight: p.weight, tags: tags, isBuiltIn: true)
        t.createdAt = Date(timeIntervalSince1970: 1_760_000_000); t.modifiedAt = t.createdAt
        return t
    }

    private static func ic(_ shape: IconShape = .squircle, _ fill: IconFill, _ colors: [String], fg: String, border: Double = 0, borderColor: String = "#FFFFFF",
                           minimal: Bool = false, weight: FontWeightChoice = .semibold, shadow: Double = 0.3, brand: Bool = false) -> IconStyle {
        IconStyle(shape: shape, fill: fill, colors: colors, foreground: fg, symbolScale: 0.5, symbolWeight: weight, borderWidth: border, borderColor: borderColor, shadow: shadow, minimal: minimal, useBrandTints: brand)
    }

    static let themes: [ThemeDefinition] = [
        make(.midnightBlack, tagline: "True black. One glowing horizon.",
             home: wp("t1h", "", .amoled, .glow, ["#000000", "#2A2F8F", "#6E7BFF"], cx: 0.55),
             lock: wp("t1l", "", .amoled, .glow, ["#000000", "#1B1F66", "#6E7BFF"], cx: 0.35),
             icon: ic(.squircle, .solid, ["#0E0E14", "#000000"], fg: "#F2F2F7", border: 2, borderColor: "#2B2B3A"), tags: [.featured, .amoled, .popular]),
        make(.blackGold, tagline: "Obsidian and 24-karat details.",
             home: wp("t2h", "", .luxury, .rings, ["#050505", "#14100A", "#D4AF37", "#8C6B1F"], seed: 3),
             lock: wp("t2l", "", .luxury, .glow, ["#000000", "#8C6B1F", "#D4AF37"], cx: 0.4),
             icon: ic(.squircle, .gradient, ["#1C1608", "#050505"], fg: "#D4AF37", border: 3, borderColor: "#D4AF37", weight: .medium), tags: [.featured, .amoled, .popular]),
        make(.neonCyber, tagline: "Rain, chrome and magenta signage.",
             home: wp("t3h", "", .cyberpunk, .skyline, ["#0D0221", "#2D0A4E", "#FF2A6D", "#05D9E8", "#FFD319", "#05D9E8"], seed: 6, cx: 0.7),
             lock: wp("t3l", "", .neon, .hexGrid, ["#0D0221", "#1B0B3A", "#05D9E8", "#FF2A6D"], seed: 4),
             icon: ic(.roundedSquare, .solid, ["#140431", "#0D0221"], fg: "#05D9E8", border: 4, borderColor: "#FF2A6D", weight: .bold), tags: [.featured, .popular]),
        make(.appleMinimal, tagline: "Quiet, light and exact.",
             home: wp("t4h", "", .minimalist, .minimal, ["#F5F5F7", "#0A84FF", "#CFE4FF"], seed: 4),
             lock: wp("t4l", "", .minimalist, .minimal, ["#FFFFFF", "#E5E5EA"], seed: 9),
             icon: ic(.squircle, .solid, ["#FFFFFF", "#F2F2F7"], fg: "#1D1D1F", border: 1, borderColor: "#D9D9DE", weight: .regular, shadow: 0.1), tags: [.minimal, .popular]),
        make(.deepSpace, tagline: "A nebula behind every app.",
             home: wp("t5h", "", .space, .space, ["#03030B", "#140B3A", "#8E7CFF", "#3D5AFE", "#B14AED"], seed: 7, cx: 0.8),
             lock: wp("t5l", "", .space, .space, ["#03030B", "#0E0A2E", "#8E7CFF", "#5C7CFA", "#B14AED"], seed: 19, cx: 0.5),
             icon: ic(.circle, .gradient, ["#2A1B6B", "#05060F"], fg: "#E6E8FF", border: 2, borderColor: "#8E7CFF"), tags: [.featured]),
        make(.oceanBlue, tagline: "Layered tides, cool light.",
             home: wp("t6h", "", .nature, .waves, ["#0A3D62", "#38B6E8", "#1E90C8", "#0F6BA8", "#0A4F82", "#073B63"], seed: 5, cx: 0.7),
             lock: wp("t6l", "", .gradient, .mesh, ["#0A3D62", "#1E90C8", "#38B6E8", "#7DE2FF"], seed: 12),
             icon: ic(.squircle, .gradient, ["#38B6E8", "#0A3D62"], fg: "#FFFFFF"), tags: [.popular]),
        make(.japaneseZen, tagline: "Paper, ink and a single red sun.",
             home: wp("t7h", "", .minimalist, .minimal, ["#EFE9DD", "#B5352B", "#DCD3C0"], seed: 5),
             lock: wp("t7l", "", .nature, .mountains, ["#EFE9DD", "#DCD3C0", "#C9BDA5", "#B5352B", "#5A5A5A"], seed: 8, cx: 0.5),
             icon: ic(.circle, .solid, ["#EFE9DD", "#DCD3C0"], fg: "#2B2B2B", border: 2, borderColor: "#B5352B", minimal: true, weight: .light, shadow: 0), tags: [.minimal]),
        make(.retroSynthwave, tagline: "Sunset on the 1984 horizon.",
             home: wp("t8h", "", .retro, .synthwave, ["#1A0033", "#5A189A", "#FF3E96", "#FF6EC7", "#FFD319"], seed: 3),
             lock: wp("t8l", "", .retro, .retroArcs, ["#1A0033", "#FF6EC7", "#FF9E4A", "#FFD319", "#7B2CBF"], seed: 6),
             icon: ic(.roundedSquare, .gradient, ["#5A189A", "#FF3E96"], fg: "#FFF1FA", border: 3, borderColor: "#FFD319", weight: .bold), tags: [.popular]),
        make(.glassUI, tagline: "Frosted panes over bright color.",
             home: wp("t9h", "", .glass, .glass, ["#4A6CF7", "#9B5DE5", "#F15BB5", "#00BBF9", "#FEE440"], seed: 4, cx: 0.6),
             lock: wp("t9l", "", .glass, .glass, ["#4A6CF7", "#9B5DE5", "#F15BB5", "#00BBF9", "#FEE440"], seed: 14, cx: 0.4),
             icon: ic(.squircle, .glass, ["#6C8BFF", "#9B5DE5"], fg: "#FFFFFF"), tags: [.featured]),
        make(.pastelDream, tagline: "Cotton-candy light, soft edges.",
             home: wp("t10h", "", .gradient, .mesh, ["#FFD6E8", "#C9E4FF", "#FFE5B4", "#D4C1EC", "#B5EAD7"], seed: 11),
             lock: wp("t10l", "", .gradient, .linear, ["#FFD6E8", "#E8D9FF", "#C9E4FF"], angle: 170),
             icon: ic(.circle, .gradient, ["#FFD6E8", "#C9E4FF"], fg: "#5A4A6A", weight: .medium, shadow: 0.15), tags: [.minimal]),
        make(.emeraldLuxury, tagline: "Deep green, brushed brass.",
             home: wp("t11h", "", .luxury, .aurora, ["#02140F", "#0B4D3A", "#1FAA7A", "#D4B96A"], seed: 8, cx: 0.4),
             lock: wp("t11l", "", .luxury, .glow, ["#02140F", "#0F7A59", "#D4B96A"], cx: 0.5),
             icon: ic(.squircle, .gradient, ["#0B4D3A", "#02140F"], fg: "#D4B96A", border: 3, borderColor: "#D4B96A", weight: .medium), tags: [.amoled]),
        make(.monochrome, tagline: "Every shade of one idea.",
             home: wp("t12h", "", .geometric, .triangles, ["#0C0C0C", "#303030", "#7A7A7A", "#E8E8E8"], seed: 5, cx: 0.5),
             lock: wp("t12l", "", .amoled, .glow, ["#000000", "#555555"], cx: 0.5),
             icon: ic(.squircle, .mono, ["#1C1C1E", "#000000"], fg: "#FFFFFF", border: 1, borderColor: "#3A3A3C", weight: .regular), tags: [.minimal, .amoled]),
        make(.autumnEmber, tagline: "Smoldering ridges at dusk.",
             home: wp("t13h", "", .nature, .mountains, ["#2B1306", "#7A2E0B", "#E07A2F", "#FFB347", "#1D0D05"], seed: 7, cx: 0.7),
             lock: wp("t13l", "", .amoled, .glow, ["#1D0D05", "#C2511A", "#FFB347"], cx: 0.5),
             icon: ic(.roundedSquare, .gradient, ["#C2511A", "#2B1306"], fg: "#FFEBD6"), tags: [.seasonal, .new]),
        make(.winterFrost, tagline: "Cold air, clear skies.",
             home: wp("t14h", "", .nature, .mountains, ["#0E2233", "#3B6A8C", "#BFE3FF", "#F0F8FF", "#12293D"], seed: 12, cx: 0.8),
             lock: wp("t14l", "", .nature, .aurora, ["#0E2233", "#12293D", "#7FD6FF", "#9AF5E0"], seed: 4),
             icon: ic(.circle, .glass, ["#7FB5E0", "#0E2233"], fg: "#FFFFFF"), tags: [.seasonal, .new]),
        make(.springBloom, tagline: "Petals, mint and morning light.",
             home: wp("t15h", "", .abstract, .circles, ["#FCE4EC", "#F8BBD0", "#C5E1A5", "#FFF59D", "#CE93D8"], seed: 9, cx: 0.5),
             lock: wp("t15l", "", .gradient, .mesh, ["#E7F6E1", "#FCE4EC", "#F8BBD0", "#C5E1A5"], seed: 3),
             icon: ic(.circle, .gradient, ["#F8BBD0", "#C5E1A5"], fg: "#2F4A35", weight: .medium, shadow: 0.1), tags: [.seasonal, .new]),
        make(.summerSunset, tagline: "Warm sky over a long horizon.",
             home: wp("t16h", "", .nature, .mountains, ["#FF6B6B", "#FFB86B", "#FFE3A3", "#FFF3B0", "#6B2D5C"], seed: 3, cx: 0.6),
             lock: wp("t16l", "", .gradient, .linear, ["#FF6B6B", "#FFB86B", "#FFE3A3"], angle: 175),
             icon: ic(.squircle, .gradient, ["#FF6B6B", "#FFB86B"], fg: "#FFFFFF", weight: .bold), tags: [.seasonal, .new]),
    ]

    static let widgetShowcase: [WidgetDesign] = {
        let combos: [(WidgetKind, PresetChoice)] = [
            (.digitalClock, .midnightBlack), (.analogClock, .appleMinimal), (.calendar, .blackGold), (.countdown, .neonCyber), (.quote, .japaneseZen),
            (.habits, .emeraldLuxury), (.progress, .deepSpace), (.fitness, .summerSunset), (.collage, .pastelDream), (.emoji, .glassUI),
            (.note, .springBloom), (.battery, .monochrome), (.date, .oceanBlue), (.text, .retroSynthwave), (.photo, .winterFrost),
        ]
        return combos.map { k, p in var d = WidgetDesign.make(kind: k, preset: p); d.id = "show.\(k.rawValue)"; d.isBuiltIn = true; return d }
    }()

    static func tagged(_ tag: ThemeTag) -> [ThemeDefinition] { themes.filter { $0.tags.contains(tag) } }
}
