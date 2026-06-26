// pbset.swift — test helper (NOT part of the app target; lives outside Sources/).
// Drives NSPasteboard so we can verify ClipboardMonitor capture without copying by hand.
//
//   swift Tools/pbset.swift sequence <imagePath> <filePath>
//
// Sets a scripted series of pasteboard states with ~0.8s gaps so the app's 0.4s
// poll catches each one. Used only for Phase 2 verification.
import AppKit
import Foundation

let pb = NSPasteboard.general
let args = CommandLine.arguments

func setString(_ s: String) {
    pb.clearContents()
    pb.setString(s, forType: .string)
}
func setImage(_ path: String) {
    guard let img = NSImage(contentsOfFile: path) else { print("  ! image load failed: \(path)"); return }
    pb.clearContents()
    pb.writeObjects([img])
}
func setFile(_ path: String) {
    pb.clearContents()
    pb.writeObjects([URL(fileURLWithPath: path) as NSURL])
}
func setConcealed(_ s: String) {
    pb.clearContents()
    pb.declareTypes([.string, NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")], owner: nil)
    pb.setString(s, forType: .string)
    pb.setString(s, forType: NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType"))
}

let mode = args.count > 1 ? args[1] : "text"
let imgPath = args.count > 2 ? args[2] : ""
let filePath = args.count > 3 ? args[3] : ""

if mode == "sequence" {
    let steps: [(String, () -> Void)] = [
        ("text   → plain notes",                 { setString("Remember to water the plants and call mom on Sunday") }),
        ("link   → url",                         { setString("https://www.anthropic.com/claude") }),
        ("color  → hex",                         { setString("#8AA2FF") }),
        ("code   → swift func",                  { setString("func greet(name: String) {\n    print(\"Hello, \\(name)\")\n}") }),
        ("dup    → identical code (→ dedup)",    { setString("func greet(name: String) {\n    print(\"Hello, \\(name)\")\n}") }),
        ("image  → png",                         { setImage(imgPath) }),
        ("file   → README.md",                   { setFile(filePath) }),
        ("conceal→ password (→ SKIP)",           { setConcealed("hunter2-supersecret") }),
    ]
    for (label, action) in steps {
        action()
        print("set: \(label)")
        Thread.sleep(forTimeInterval: 0.8)
    }
    Thread.sleep(forTimeInterval: 0.6)
    print("done")
} else {
    print("usage: swift pbset.swift sequence <imagePath> <filePath>")
}
