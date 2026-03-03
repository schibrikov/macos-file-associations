import Foundation

enum PresetCatalog {
    static let all: [CategoryPreset] = [codePreset, moviesPreset, audioPreset]

    static let codePreset = CategoryPreset(
        id: "code",
        name: "Code",
        systemImage: "curlybraces.square",
        rules: [
            ext("swift"), ext("m"), ext("mm"), ext("c"), ext("h"), ext("cpp"), ext("hpp"),
            ext("py"), ext("js"), ext("ts"), ext("jsx"), ext("tsx"), ext("java"), ext("kt"),
            ext("go"), ext("rs"), ext("rb"), ext("php"), ext("sh"), ext("zsh"),
            ext("json"), ext("jsonc"), ext("yaml"), ext("yml"), ext("toml"), ext("ini"), ext("env"),
            ext("md"), ext("markdown"), ext("txt"), ext("xml"), ext("plist"),
            file(".gitignore"), file(".gitattributes"), file(".editorconfig"), file("Dockerfile")
        ]
    )

    static let moviesPreset = CategoryPreset(
        id: "movies",
        name: "Movies",
        systemImage: "film",
        rules: [
            uti("public.movie", displayName: "movie"),
            ext("mp4", role: .viewer), ext("mkv", role: .viewer), ext("mov", role: .viewer),
            ext("avi", role: .viewer), ext("webm", role: .viewer)
        ]
    )

    static let audioPreset = CategoryPreset(
        id: "audio",
        name: "Audio",
        systemImage: "waveform",
        rules: [
            uti("public.audio", displayName: "audio"),
            ext("mp3", role: .viewer), ext("m4a", role: .viewer), ext("wav", role: .viewer),
            ext("flac", role: .viewer), ext("aac", role: .viewer)
        ]
    )

    private static func ext(_ value: String, role: AssociationRole = .editor) -> TypeRule {
        TypeRule(
            id: "ext:\(value):\(role.rawValue)",
            displayName: ".\(value)",
            fileExtension: value,
            role: role
        )
    }

    private static func uti(_ value: String, displayName: String, role: AssociationRole = .viewer) -> TypeRule {
        TypeRule(
            id: "uti:\(value):\(role.rawValue)",
            displayName: displayName,
            utiIdentifier: value,
            role: role
        )
    }

    private static func file(_ filename: String, role: AssociationRole = .editor) -> TypeRule {
        TypeRule(
            id: "file:\(filename):\(role.rawValue)",
            displayName: filename,
            exactFilename: filename,
            role: role
        )
    }
}
