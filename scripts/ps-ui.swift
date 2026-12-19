import CoreGraphics
import Foundation

// Tiny UI automation helper: click <x> <y> | key <keycode> [cmd]
func click(_ x: Double, _ y: Double) {
    let point = CGPoint(x: x, y: y)
    CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: point, mouseButton: .left)?.post(tap: .cghidEventTap)
    usleep(40000)
    CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown, mouseCursorPosition: point, mouseButton: .left)?.post(tap: .cghidEventTap)
    usleep(70000)
    CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp, mouseCursorPosition: point, mouseButton: .left)?.post(tap: .cghidEventTap)
}

func key(_ code: CGKeyCode, flags: CGEventFlags = []) {
    let down = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: true)
    down?.flags = flags
    down?.post(tap: .cghidEventTap)
    usleep(50000)
    let up = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: false)
    up?.flags = flags
    up?.post(tap: .cghidEventTap)
}

let args = CommandLine.arguments
switch args.count > 1 ? args[1] : "" {
case "click" where args.count >= 4:
    click(Double(args[2])!, Double(args[3])!)
case "key" where args.count >= 3:
    let flags: CGEventFlags = args.count >= 4 && args[3] == "cmd" ? .maskCommand : []
    key(CGKeyCode(args[2])!, flags: flags)
default:
    print("usage: ps-ui click <x> <y> | ps-ui key <keycode> [cmd]")
}
