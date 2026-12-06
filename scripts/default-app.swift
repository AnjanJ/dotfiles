// The default app for a file extension, read or set through NSWorkspace,
// which is what duti and utiluti wrap. Run by bin/dotfiles-default-app:
//
//   swift default-app.swift get <ext>...             "<ext>\t<app path or ->"
//   swift default-app.swift set <app path> <ext>...  "<ext>\tok" or "<ext>\tfailed: <why>"
//
// `set` exits 1 when any extension failed. From macOS 26.4 the system
// asks the user to confirm a change in a dialog and the answer comes back
// through the completion handler, so `set` waits for it; the caller puts
// a time limit on that.
import AppKit
import UniformTypeIdentifiers

let args = Array(CommandLine.arguments.dropFirst())
guard let mode = args.first else { exit(2) }
if mode == "get" {
    for ext in args.dropFirst() {
        let app = UTType(filenameExtension: ext).flatMap { NSWorkspace.shared.urlForApplication(toOpen: $0) }
        print("\(ext)\t\(app?.path ?? "-")")
    }
} else if mode == "set", args.count >= 3 {
    let app = URL(fileURLWithPath: args[1])
    var failed = false
    for ext in args.dropFirst(2) {
        guard let type = UTType(filenameExtension: ext) else {
            print("\(ext)\tfailed: no type for this extension")
            failed = true
            continue
        }
        // The handler runs on another queue: keep the run loop turning
        // until it has, or the dialog never gets to draw.
        let done = DispatchSemaphore(value: 0)
        var why: String? = nil
        NSWorkspace.shared.setDefaultApplication(at: app, toOpen: type) { error in
            why = error?.localizedDescription
            done.signal()
        }
        while done.wait(timeout: .now()) == .timedOut {
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        }
        if let why = why {
            print("\(ext)\tfailed: \(why)")
            failed = true
        } else {
            print("\(ext)\tok")
        }
    }
    exit(failed ? 1 : 0)
} else {
    exit(2)
}
