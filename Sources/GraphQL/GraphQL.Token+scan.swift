import Byte
import Cardinal
import Lexer
import Text

extension GraphQL.Token {

    static func all(in text: String) throws(GraphQL.Document.Error) -> [Self] {
        let bytes = text.utf8.map { Byte($0) }
        let span = bytes.span
        var scanner = Lexer.Scanner(span)
        var tokens: [Self] = []
        while true {
            skip(&scanner)
            let location = scanner.location
            guard let first = scanner.peek() else {
                tokens.append(Self(kind: .end, location: location))
                return tokens
            }
            tokens.append(Self(kind: try kind(from: first, &scanner, location), location: location))
        }
    }

    private static func peek(_ scanner: borrowing Lexer.Scanner, at distance: UInt = 0) -> UInt8? {
        scanner.peek(at: Text.Count(Cardinal(distance))).map(UInt8.init)
    }

    private static func holds(_ scanner: borrowing Lexer.Scanner, _ bytes: [UInt8], at start: UInt) -> Bool {
        for (distance, byte) in zip(start..., bytes) where peek(scanner, at: distance) != byte { return false }
        return true
    }

    @_lifetime(scanner: copy scanner)
    private static func skip(_ scanner: inout Lexer.Scanner) {
        while let byte = peek(scanner) {
            switch byte {
            case 0x20, 0x09, 0x2C: scanner.advance()
            case 0x0A, 0x0D: line(&scanner)

            case 0xEF:
                guard holds(scanner, [0xBB, 0xBF], at: 1) else { return }
                for _ in 0..<3 { scanner.advance() }

            case 0x23:
                while let byte = peek(scanner), byte != 0x0A, byte != 0x0D { scanner.advance() }

            default: return
            }
        }
    }

    @_lifetime(scanner: copy scanner)
    private static func line(_ scanner: inout Lexer.Scanner) {
        if peek(scanner) == 0x0D, peek(scanner, at: 1) == 0x0A { scanner.advance() }
        scanner.newline()
    }

    @_lifetime(scanner: copy scanner)
    private static func kind(
        from first: Byte,
        _ scanner: inout Lexer.Scanner,
        _ location: Text.Location
    ) throws(GraphQL.Document.Error) -> Kind {
        let byte = UInt8(first)
        switch byte {
        case _ where isNameStart(byte): return .name(name(&scanner))
        case 0x2D, 0x30...0x39: return try number(&scanner, location)
        case 0x22: return .string(try string(&scanner, location))

        case 0x2E:
            guard holds(scanner, [0x2E, 0x2E], at: 1) else { throw GraphQL.Document.Error(.character, at: location) }
            for _ in 0..<3 { scanner.advance() }
            return .mark("...")

        case _ where "!$&():=@[]{|}".utf8.contains(byte):
            scanner.advance()
            return .mark(String(UnicodeScalar(byte)))

        default: throw GraphQL.Document.Error(.character, at: location)
        }
    }

    static func isNameStart(_ byte: UInt8) -> Bool {
        switch byte {
        case 0x41...0x5A, 0x61...0x7A, 0x5F: true
        default: false
        }
    }

    static func isDigit(_ byte: UInt8) -> Bool { (0x30...0x39).contains(byte) }

    @_lifetime(scanner: copy scanner)
    private static func name(_ scanner: inout Lexer.Scanner) -> String {
        var text: [UInt8] = []
        while let byte = peek(scanner), isNameStart(byte) || isDigit(byte) {
            text.append(byte)
            scanner.advance()
        }
        return String(decoding: text, as: UTF8.self)
    }

    @_lifetime(scanner: copy scanner)
    private static func number(_ scanner: inout Lexer.Scanner, _ location: Text.Location) throws(GraphQL.Document.Error) -> Kind {
        var text: [UInt8] = []
        var isFloat = false
        @_lifetime(scanner: copy scanner)
        func take(_ scanner: inout Lexer.Scanner, _ accepted: String) -> Bool {
            guard let byte = peek(scanner), accepted.utf8.contains(byte) else { return false }
            text.append(byte)
            scanner.advance()
            return true
        }
        @_lifetime(scanner: copy scanner)
        func digits(_ scanner: inout Lexer.Scanner) throws(GraphQL.Document.Error) {
            guard take(&scanner, "0123456789") else { throw GraphQL.Document.Error(.number, at: location) }
            while take(&scanner, "0123456789") {}
        }
        _ = take(&scanner, "-")
        if !take(&scanner, "0") { try digits(&scanner) }
        if take(&scanner, ".") {
            isFloat = true
            try digits(&scanner)
        }
        if take(&scanner, "eE") {
            isFloat = true
            _ = take(&scanner, "+-")
            try digits(&scanner)
        }
        if let next = peek(scanner), isNameStart(next) || isDigit(next) || next == 0x2E {
            throw GraphQL.Document.Error(.number, at: location)
        }
        let written = String(decoding: text, as: UTF8.self)
        return isFloat ? .float(written) : .integer(written)
    }

    @_lifetime(scanner: copy scanner)
    private static func string(_ scanner: inout Lexer.Scanner, _ location: Text.Location) throws(GraphQL.Document.Error) -> String {
        scanner.advance()
        if peek(scanner) == 0x22 {
            scanner.advance()
            guard peek(scanner) == 0x22 else { return "" }
            scanner.advance()
            return try block(&scanner, location)
        }
        var text: [UInt8] = []
        while let byte = peek(scanner), byte != 0x0A, byte != 0x0D {
            let place = scanner.location
            scanner.advance()
            switch byte {
            case 0x22: return String(decoding: text, as: UTF8.self)
            case 0x5C: text += String(try escaped(&scanner, place)).utf8
            default: text.append(byte)
            }
        }
        throw GraphQL.Document.Error(.string, at: location)
    }

    @_lifetime(scanner: copy scanner)
    private static func escaped(_ scanner: inout Lexer.Scanner, _ location: Text.Location) throws(GraphQL.Document.Error) -> UnicodeScalar {
        guard let byte = scanner.consume().map(UInt8.init) else { throw GraphQL.Document.Error(.escape, at: location) }
        switch byte {
        case 0x22, 0x5C, 0x2F: return UnicodeScalar(byte)
        case 0x62: return "\u{8}"
        case 0x66: return "\u{C}"
        case 0x6E: return "\n"
        case 0x72: return "\r"
        case 0x74: return "\t"
        case 0x75: return try unicode(&scanner, location)
        default: throw GraphQL.Document.Error(.escape, at: location)
        }
    }

    @_lifetime(scanner: copy scanner)
    private static func unicode(_ scanner: inout Lexer.Scanner, _ location: Text.Location) throws(GraphQL.Document.Error) -> UnicodeScalar {
        if peek(scanner) == 0x7B {
            scanner.advance()
            var value: UInt32 = 0
            var count = 0
            while let digit = hexadecimal(peek(scanner)) {
                scanner.advance()
                count += 1
                value = value << 4 | digit
                guard value <= 0x10FFFF else { throw GraphQL.Document.Error(.escape, at: location) }
            }
            guard count > 0, scanner.consume().map(UInt8.init) == 0x7D, let scalar = UnicodeScalar(value) else { throw GraphQL.Document.Error(.escape, at: location) }
            return scalar
        }
        let first = try unit(&scanner, location)
        guard (0xD800...0xDBFF).contains(first) else {
            guard let scalar = UnicodeScalar(first) else { throw GraphQL.Document.Error(.escape, at: location) }
            return scalar
        }
        guard scanner.consume().map(UInt8.init) == 0x5C, scanner.consume().map(UInt8.init) == 0x75 else { throw GraphQL.Document.Error(.escape, at: location) }
        let second = try unit(&scanner, location)
        guard (0xDC00...0xDFFF).contains(second),
            let scalar = UnicodeScalar(0x10000 + (first - 0xD800) << 10 + (second - 0xDC00))
        else { throw GraphQL.Document.Error(.escape, at: location) }
        return scalar
    }

    @_lifetime(scanner: copy scanner)
    private static func unit(_ scanner: inout Lexer.Scanner, _ location: Text.Location) throws(GraphQL.Document.Error) -> UInt32 {
        var value: UInt32 = 0
        for _ in 0..<4 {
            guard let digit = hexadecimal(peek(scanner)) else { throw GraphQL.Document.Error(.escape, at: location) }
            scanner.advance()
            value = value << 4 | digit
        }
        return value
    }

    private static func hexadecimal(_ byte: UInt8?) -> UInt32? {
        guard let byte else { return nil }
        return switch byte {
        case 0x30...0x39: UInt32(byte - 0x30)
        case 0x41...0x46: UInt32(byte - 0x41 + 10)
        case 0x61...0x66: UInt32(byte - 0x61 + 10)
        default: nil
        }
    }

    @_lifetime(scanner: copy scanner)
    private static func block(_ scanner: inout Lexer.Scanner, _ location: Text.Location) throws(GraphQL.Document.Error) -> String {
        var lines: [[UInt8]] = [[]]
        while let byte = peek(scanner) {
            let isEnd = byte == 0x22 && holds(scanner, [0x22, 0x22], at: 1)
            if isEnd {
                for _ in 0..<3 { scanner.advance() }
                return String(decoding: Array(dedented(lines).joined(separator: [0x0A])), as: UTF8.self)
            }
            if byte == 0x5C, holds(scanner, [0x22, 0x22, 0x22], at: 1) {
                for _ in 0..<4 { scanner.advance() }
                lines[lines.endIndex - 1] += [0x22, 0x22, 0x22]
            } else if byte == 0x0A || byte == 0x0D {
                line(&scanner)
                lines.append([])
            } else {
                lines[lines.endIndex - 1].append(byte)
                scanner.advance()
            }
        }
        throw GraphQL.Document.Error(.string, at: location)
    }

    private static func dedented(_ lines: [[UInt8]]) -> [ArraySlice<UInt8>] {
        let indent = { (line: [UInt8]) in line.prefix { $0 == 0x20 || $0 == 0x09 }.count }
        let common = lines.dropFirst().lazy.filter { indent($0) < $0.count }.map(indent).min() ?? 0
        let cut = lines.prefix(1).map { $0[...] } + lines.dropFirst().map { $0.dropFirst(common) }
        let isBlank = { (line: ArraySlice<UInt8>) in line.allSatisfy { $0 == 0x20 || $0 == 0x09 } }
        let started = cut.drop(while: isBlank)
        let trailing = started.reversed().prefix(while: isBlank).count
        return Array(started.dropLast(trailing))
    }
}
