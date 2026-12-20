import Cocoa

if CommandLine.arguments.dropFirst().first == "--check-access" {
  print(
    "Accessibility:",
    AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary),
    "Mouse events:", CGPreflightPostEventAccess())
  exit(0)
}
func stop(_ msg: String) -> Never {
  print(msg)
  exit(1)
}
guard AXIsProcessTrusted(), CGPreflightPostEventAccess() else {
  stop("Accessibility permission required for this process")
}
guard
  let app = NSRunningApplication.runningApplications(
    withBundleIdentifier: "com.apple.configurator.ui"
  ).first
else { stop("Open Configurator") }
let root = AXUIElementCreateApplication(app.processIdentifier)
func attr(_ a: AXUIElement, _ key: String) -> AnyObject? {
  var v: CFTypeRef?
  AXUIElementCopyAttributeValue(a, key as CFString, &v)
  return v
}
func children(_ a: AXUIElement) -> [AXUIElement] { attr(a, "AXChildren") as? [AXUIElement] ?? [] }
func find(_ a: AXUIElement, _ role: String, _ depth: Int) -> AXUIElement? {
  if attr(a, "AXRole") as? String == role { return a }
  if depth > 0 { for c in children(a) { if let v = find(c, role, depth - 1) { return v } } }
  return nil
}
guard let sheet = find(root, "AXSheet", 4) else { stop("Layout sheet missing") }
func valid() -> Bool {
  var labels = [String]()
  func inspect(_ a: AXUIElement, _ depth: Int) {
    let role = attr(a, "AXRole") as? String ?? ""
    if role == "AXScrollArea" || role == "AXCollection" { return }
    for k in ["AXTitle", "AXValue", "AXDescription"] {
      if let v = attr(a, k) as? String { labels.append(v) }
    }
    if depth > 0 { for c in children(a) { inspect(c, depth - 1) } }
  }
  inspect(sheet, 6)
  if labels.contains(where: { $0.localizedCaseInsensitiveContains("home screen layout") }) {
    return true
  }

  return false
}
guard valid() else { stop("Wrong sheet") }
func frame(_ sheet: AXUIElement) -> CGRect {
  var p = CGPoint.zero
  var s = CGSize.zero
  if let pos = attr(sheet, "AXPosition"), let size = attr(sheet, "AXSize") {
    AXValueGetValue(pos as! AXValue, .cgPoint, &p)
    AXValueGetValue(size as! AXValue, .cgSize, &s)
  }
  return CGRect(origin: p, size: s)
}
func rect() -> CGRect {
  let windows =
    CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
    as? [[String: Any]] ?? []
  for w in windows where (w["kCGWindowOwnerPID"] as? Int32) == app.processIdentifier {
    if let b = w["kCGWindowBounds"] as? [String: Any],
      let box = CGRect(dictionaryRepresentation: b as CFDictionary),
      box.width > 700 && box.height > 400
    {
      return box
    }
  }
  return frame(sheet)
}
let r = rect()
print("Layout", r)
let args = CommandLine.arguments
if args.count == 2 && args[1] == "--geometry" { exit(0) }
guard !args.dropFirst().joined().contains(",") else {
  stop("One operation per invocation. Inspect the result before continuing.")
}
if args.count == 1 { exit(0) }
func move(_ args: [String]) {
  let n = args.dropFirst().compactMap { Double($0) }
  guard args.count == 7, n.count == 6, n[0] == r.width, n[1] == r.height else {
    stop("Expected width height x1 y1 x2 y2 in points")
  }
  func point(_ i: Int) -> CGPoint { CGPoint(x: r.minX + n[i], y: r.minY + n[i + 1]) }
  let a = point(2)
  let b = point(4)
  let zone = r.insetBy(dx: 10, dy: 60)
  guard zone.contains(a), zone.contains(b), max(a.y, b.y) < r.minY + r.height * 0.78 else {
    stop("Outside icon area")
  }
  app.activate(options: [])
  usleep(250000)
  func send(_ type: CGEventType, _ pt: CGPoint) {
    let e = CGEvent(
      mouseEventSource: nil, mouseType: type, mouseCursorPosition: pt, mouseButton: .left)!
    e.setIntegerValueField(.mouseEventClickState, value: 1)
    e.post(tap: .cghidEventTap)
  }
  var last = a
  func check() { guard app.isActive, rect() == r, valid() else { stop("Focus or editor changed") } }
  check()
  send(.mouseMoved, a)
  usleep(180000)
  check()
  if a == b {
    for i in 1...2 {
      for type in [CGEventType.leftMouseDown, .leftMouseUp] {
        check()
        let e = CGEvent(
          mouseEventSource: nil, mouseType: type, mouseCursorPosition: a, mouseButton: .left)!
        e.setIntegerValueField(.mouseEventClickState, value: Int64(i))
        e.post(tap: .cghidEventTap)
        usleep(35000)
      }
    }
    return
  }
  send(.leftMouseDown, a)
  var interrupted = false
  func drag() {
    defer { send(.leftMouseUp, last) }
    usleep(220000)
    for k in 1...55 {
      guard NSWorkspace.shared.frontmostApplication?.processIdentifier == app.processIdentifier
      else {
        interrupted = true
        return
      }
      let t = Double(k) / 55
      last = CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
      send(.leftMouseDragged, last)
      usleep(12000)
    }
    for _ in 0..<8 {
      guard NSWorkspace.shared.frontmostApplication?.processIdentifier == app.processIdentifier
      else {
        interrupted = true
        return
      }
      usleep(40000)
    }
  }
  drag()
  if interrupted { stop("Interrupted. Inspect editor before continuing.") }
  print("Released", last)
}
for row in args.dropFirst().joined(separator: " ").split(separator: ",") {
  if row.hasPrefix("scroll"), let dx = Int32(row.dropFirst(6)), dx > -3000, dx < 3000 {
    app.activate(options: [])
    usleep(350000)
    guard app.isActive, rect() == r, valid() else { stop("Wrong view") }
    let pt = CGPoint(x: r.midX, y: r.minY + 71)
    CGEvent(
      mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: pt, mouseButton: .left)?
      .post(tap: .cghidEventTap)
    usleep(150000)
    let e = CGEvent(
      scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: 0, wheel2: dx, wheel3: 0)!
    e.location = pt
    e.post(tap: .cghidEventTap)
    usleep(700000)
    continue
  }
  move(["move"] + row.split(separator: " ").map(String.init))
  usleep(600000)
}
