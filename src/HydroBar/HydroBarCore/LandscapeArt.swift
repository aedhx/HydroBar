//
//  LandscapeArt.swift
//  HydroBarCore
//
//  Le dessin d'un lieu, tel que `src/marketing/scenes/convert.cjs` le tire de
//  son SVG : des calques du fond vers le premier plan, une goutte, et la
//  couleur de chaque rôle dans les trois lumières. Des nombres, pas d'image.
//

import Foundation

struct LandscapeArt: Decodable, Equatable {
    /// Le repère du dessin : un carré, large comme les cartes de partage.
    static let side = 1080.0

    let place: LandscapePlace
    /// Les pièces par rang, comme `LandscapePlace.pieceIDs` : un test compare les deux.
    let order: [String]
    /// La couleur de chaque rôle : `rrggbb` ou `rrggbbaa`, `nil` quand il ne se
    /// voit pas dans cette lumière (une étoile le matin).
    let colors: [String: Tones]
    /// Du plus lointain au plus proche.
    let layers: [Layer]

    struct Tones: Decodable, Equatable {
        let morning: String?
        let day: String?
        let evening: String?

        private enum CodingKeys: String, CodingKey { case morning, day, evening }

        /// Les trois valeurs sont écrites, `null` compris : un oubli n'est pas une absence.
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            func tone(_ key: CodingKeys) throws -> String? {
                let hex = try container.decode(String?.self, forKey: key)
                guard hex.map(Self.isColor) ?? true else {
                    throw DecodingError.dataCorruptedError(forKey: key, in: container, debugDescription: "couleur illisible : \(hex ?? "")")
                }
                return hex
            }
            (morning, day, evening) = (try tone(.morning), try tone(.day), try tone(.evening))
        }

        /// `rrggbb` ou `rrggbbaa`, et rien d'autre : `UInt64` accepterait un signe.
        static func isColor(_ hex: String) -> Bool {
            [6, 8].contains(hex.count) && hex.allSatisfy { $0.isASCII && $0.isHexDigit }
        }

        subscript(light: LandscapeLight) -> String? {
            switch light {
            case .morning: morning
            case .day: day
            case .evening: evening
            }
        }
    }

    struct Layer: Decodable, Equatable {
        /// L'identifiant de la pièce ; `nil` pour le décor, présent dès le premier jour.
        let piece: String?
        /// La place de la goutte de l'icône dans l'empilement.
        let drop: Frame?
        let shapes: [Shape]

        private enum CodingKeys: String, CodingKey { case piece, drop, shapes }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            piece = try container.decodeIfPresent(String.self, forKey: .piece)
            drop = try container.decodeIfPresent(Frame.self, forKey: .drop)
            shapes = try container.decodeIfPresent([Shape].self, forKey: .shapes) ?? []
        }
    }

    struct Frame: Decodable, Equatable {
        let x: Double
        let y: Double
        let width: Double
        let height: Double

        var rect: CardRect { CardRect(x: x, y: y, width: width, height: height) }
    }

    /// Comment un tracé est fait.
    enum Kind: String, Decodable {
        /// Une nappe : un relief, un pré, un lac. Son ombre monte sur ce qui est derrière.
        case sheet
        /// Un objet découpé, avec son épaisseur : son ombre tombe dessous.
        case felt
        /// De la feutrine posée à plat sur une autre : sans ombre.
        case flat
        /// Un fil continu : un mât, une corde, une patte.
        case thread
        /// Une couture en pointillés.
        case stitch
        /// Une lueur, sans matière : une fenêtre dans la nuit.
        case glow
    }

    struct Shape: Decodable, Equatable {
        let kind: Kind
        let role: String
        /// L'épaisseur d'un fil ou d'une couture.
        let width: Double?
        let path: [Segment]

        private enum CodingKeys: String, CodingKey {
            case kind = "k", role = "c", width = "w", path = "d"
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            kind = try container.decode(Kind.self, forKey: .kind)
            role = try container.decode(String.self, forKey: .role)
            width = try container.decodeIfPresent(Double.self, forKey: .width)
            let text = try container.decode(String.self, forKey: .path)
            guard let segments = Segment.parse(text) else {
                throw DecodingError.dataCorruptedError(forKey: .path, in: container, debugDescription: "tracé illisible : \(text.prefix(40))")
            }
            path = segments
        }
    }

    struct Point: Equatable {
        let x: Double
        let y: Double
    }

    /// Le convertisseur n'écrit que M (absolu), l et c (relatifs) et Z.
    enum Segment: Equatable {
        case move(Point)
        case line(Point)
        case curve(Point, Point, Point)
        case close

        /// « M10 20l30-40c1 2 3 4 5 6Z », en points absolus. `nil` au premier doute.
        static func parse(_ text: String) -> [Segment]? {
            var segments: [Segment] = []
            var here = Point(x: 0, y: 0)
            let scanner = Scanner(string: text)
            func point(from origin: Point) -> Point? {
                guard let x = scanner.scanDouble(), let y = scanner.scanDouble() else { return nil }
                return Point(x: origin.x + x, y: origin.y + y)
            }
            while !scanner.isAtEnd {
                let letter = scanner.scanCharacter()
                // Un tracé commence par M ; Z n'a pas de point courant : après lui, M encore.
                if letter != "M" { guard let last = segments.last, last != .close else { return nil } }
                switch letter {
                case "M":
                    guard let to = point(from: Point(x: 0, y: 0)) else { return nil }
                    segments.append(.move(to))
                    here = to
                case "l":
                    guard let to = point(from: here) else { return nil }
                    segments.append(.line(to))
                    here = to
                case "c":
                    guard let first = point(from: here), let second = point(from: here), let to = point(from: here) else { return nil }
                    segments.append(.curve(first, second, to))
                    here = to
                case "Z": segments.append(.close)
                default: return nil
                }
            }
            return segments.isEmpty ? nil : segments
        }
    }

    // MARK: - Lecture

    /// Le dessin embarqué dans l'app ; `nil` pour un lieu pas encore dessiné.
    /// Lu une fois : il ne change pas pendant la vie de l'app.
    static func bundled(_ place: LandscapePlace) -> LandscapeArt? { library[place] }

    private static let library: [LandscapePlace: LandscapeArt] = {
        var library: [LandscapePlace: LandscapeArt] = [:]
        for place in LandscapePlace.allCases {
            guard let url = Bundle.main.url(forResource: "landscape-\(place.rawValue)", withExtension: "json"),
                  let data = try? Data(contentsOf: url) else { continue }
            library[place] = try? JSONDecoder().decode(LandscapeArt.self, from: data)
        }
        return library
    }()
}
