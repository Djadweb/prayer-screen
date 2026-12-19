import AppKit

let options = LaunchOptions(arguments: CommandLine.arguments)

if options.printTimes {
    PrayerCLI.printTimes()
    exit(0)
}

if options.loginRegister || options.loginStatus || options.loginUnregister {
    PrayerCLI.handleLoginOptions(options)
    exit(0)
}

let application = NSApplication.shared
let delegate = AppDelegate(options: options)
application.delegate = delegate
application.setActivationPolicy(.accessory)
application.run()
