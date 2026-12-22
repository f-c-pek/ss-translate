import AVFoundation
import Carbon
import NaturalLanguage
import ScreenCaptureKit
import SwiftUI
import Translation
import Vision

typealias LocalState<T> = SwiftUI.State<T>
class Handle: NSView {
  override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
  override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
}
struct DragArea: NSViewRepresentable {
  func makeNSView(context: Context) -> Handle { Handle() }
  func updateNSView(_ view: Handle, context: Context) {}
}
struct ResultView: View {
  @LocalState<String> var input: String
  @LocalState<String> var lang: String
  @LocalState<String> var source: String
  @LocalState<String> var output = ""
  @LocalState<String> var error = ""
  @LocalState<Int> var copied = 0
  @LocalState<Bool> var waiting = true
  @FocusState var editing: Bool
  @Environment(\.colorScheme) var scheme
  var key: [String] { [input, source, lang] }
  func copy(_ value: String, _ id: Int) {
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(value, forType: .string)
    copied = id
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { if copied == id { copied = 0 } }
  }
  func swap() {
    let original = source
    source = lang
    lang = original
    if !output.isEmpty { input = output }
    output = ""
    editing = true
  }
  func name(_ id: String) -> String {
    Locale(identifier: "en").localizedString(forIdentifier: id) ?? id
  }
  func icon(_ symbol: String, _ hint: String, _ action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Image(systemName: symbol).font(.system(size: 14, weight: .medium)).frame(
        width: 28, height: 28
      ).contentShape(Circle())
    }.buttonStyle(.plain).help(hint).accessibilityLabel(hint)
  }
  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 3) {
        icon("rectangle.lefthalf.inset.filled", "Move to left edge") { delegate.dock(false) }
        icon("rectangle.righthalf.inset.filled", "Move to right edge") { delegate.dock(true) }
        ZStack {
          Capsule().fill(.secondary.opacity(0.38)).frame(width: 48, height: 5)
          DragArea().help("Drag to move")
        }.frame(maxWidth: .infinity)
        icon("viewfinder", "Select another area") { delegate.capture() }
        icon("xmark", "Close") { delegate.window.orderOut(nil) }
      }.foregroundStyle(.secondary).frame(height: 40).padding(.horizontal, 12)
      HStack(spacing: 0) {
        Text(name(source)).frame(maxWidth: .infinity)
        Button(action: swap) {
          Image(systemName: "arrow.left.arrow.right").font(.system(size: 16, weight: .semibold))
            .frame(width: 40, height: 32).background(.blue.opacity(0.12), in: Capsule())
        }.buttonStyle(.plain).foregroundStyle(.blue).help("Swap languages")
        Text(name(lang)).foregroundStyle(.blue).frame(maxWidth: .infinity)
      }.font(.system(size: 16, weight: .semibold)).padding(.bottom, 12)
      VStack(spacing: 4) {
        ZStack(alignment: .topLeading) {
          if input.isEmpty {
            Text("Type to translate…").foregroundStyle(.secondary).padding(.leading, 5)
          }
          TextEditor(text: $input).focused($editing).scrollContentBackground(.hidden)
            .focusEffectDisabled().scrollIndicators(.hidden)
        }.font(.system(size: 18)).frame(maxHeight: .infinity)
        HStack(spacing: 6) {
          icon("speaker.wave.2", "Listen to original") { delegate.speak(input, source) }.disabled(
            input.isEmpty)
          icon(copied == 1 ? "checkmark" : "doc.on.doc", "Copy original") { copy(input, 1) }
            .disabled(input.isEmpty)
          Spacer()
          icon("xmark.circle.fill", "Clear text") {
            input = ""
            editing = true
          }.disabled(input.isEmpty)
        }.foregroundStyle(.secondary)
      }.padding(.horizontal, 12).padding(.top, 14).padding(.bottom, 7)
        .background(
          scheme == .dark ? Color.white.opacity(0.07) : Color.white,
          in: RoundedRectangle(cornerRadius: 18)
        )
        .padding(.bottom, 8)
      VStack(spacing: 6) {
        ScrollView {
          Group {
            if !error.isEmpty {
              Text(error).font(.callout).foregroundStyle(.secondary)
            } else if input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
              Text("Translation").foregroundStyle(.secondary)
            } else if waiting {
              ProgressView().controlSize(.small)
            } else {
              Text(output).textSelection(.enabled).lineSpacing(3)
            }
          }.font(.system(size: 20, weight: .medium)).frame(maxWidth: .infinity, alignment: .leading)
        }.scrollIndicators(.hidden).scrollBounceBehavior(.basedOnSize).frame(maxHeight: .infinity)
        HStack {
          icon("speaker.wave.2.fill", "Listen to translation") { delegate.speak(output, lang) }
            .disabled(
              output.isEmpty)
          Spacer()
          Button {
            copy(output, 2)
          } label: {
            Label(
              copied == 2 ? "Copied" : "Copy",
              systemImage: copied == 2 ? "checkmark" : "doc.on.doc"
            ).font(.system(size: 13, weight: .semibold)).padding(.horizontal, 14).frame(height: 32)
              .foregroundStyle(.white).background(Color.blue, in: Capsule())
          }.buttonStyle(.plain).disabled(output.isEmpty)
        }.foregroundStyle(.blue)
      }.padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 10)
        .background(
          Color.blue.opacity(scheme == .dark ? 0.18 : 0.09), in: RoundedRectangle(cornerRadius: 18))
    }.padding(.horizontal, 10).padding(.bottom, 10)
      .background(
        scheme == .dark ? Color(white: 0.14) : Color(red: 0.966, green: 0.972, blue: 0.985)
      )
      .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
      .padding(1)
      .task(id: key) {
        copied = 0
        error = ""
        output = ""
        waiting = true
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        do {
          try await Task.sleep(for: .milliseconds(300))
          let session = TranslationSession(
            installedSource: Locale.Language(identifier: source),
            target: Locale.Language(identifier: lang))
          let result = try await session.translate(text).targetText
          try Task.checkCancellation()
          output = result
          waiting = false
        } catch {
          if !Task.isCancelled {
            self.error = error.localizedDescription
            waiting = false
          }
        }
      }
  }
}
class Region: NSView {
  var start = CGPoint.zero, rect = CGRect.zero
  var finish: ((CGRect) -> Void)?
  override var acceptsFirstResponder: Bool { true }
  override func resetCursorRects() { addCursorRect(bounds, cursor: .crosshair) }
  override func mouseDown(with e: NSEvent) { start = e.locationInWindow }
  override func mouseDragged(with e: NSEvent) {
    let p = e.locationInWindow
    rect = CGRect(
      x: min(start.x, p.x), y: min(start.y, p.y), width: abs(start.x - p.x),
      height: abs(start.y - p.y)
    ).intersection(bounds)
    needsDisplay = true
  }
  override func mouseUp(with e: NSEvent) {
    mouseDragged(with: e)
    finish?(rect)
  }
  override func draw(_ dirty: NSRect) {
    NSColor.black.withAlphaComponent(0.24).setFill()
    bounds.fill()
    if rect.width > 1 {
      rect.fill(using: .clear)
      NSColor.white.setStroke()
      NSBezierPath(rect: rect).stroke()
    }
  }
}
class FloatingPanel: NSPanel { override var canBecomeKey: Bool { true } }
class Delegate: NSObject, NSApplicationDelegate, SCContentSharingPickerObserver {
  var item: NSStatusItem!
  var hot: EventHotKeyRef?
  var busy = false
  var anchor = NSPoint.zero
  let window = FloatingPanel(
    contentRect: NSRect(x: 0, y: 0, width: 500, height: 340), styleMask: [.borderless],
    backing: .buffered, defer: false)
  func applicationDidFinishLaunching(_ note: Notification) {
    picker.add(self)
    window.isOpaque = false
    window.backgroundColor = .clear
    window.hasShadow = true
    window.isMovableByWindowBackground = false
    window.title = "SS Translate"
    window.isReleasedWhenClosed = false
    window.level = .floating
    window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    window.hidesOnDeactivate = false
    window.isFloatingPanel = true
    NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
      if event.keyCode == 53 && !self.overlays.isEmpty {
        self.clearSelection()
        self.picker.isActive = false
        return nil
      }
      if event.keyCode == 53 && self.window.isVisible {
        self.window.orderOut(nil)
        return nil
      }
      return event
    }
    if let other = NSRunningApplication.runningApplications(
      withBundleIdentifier: "local.sstranslate.screen"
    ).first(where: { $0.processIdentifier != ProcessInfo.processInfo.processIdentifier }) {
      other.activate(options: [])
      NSApp.terminate(nil)
      return
    }
    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    item.button?.image =
      NSImage(systemSymbolName: "translate", accessibilityDescription: "SS Translate")
      ?? NSImage(systemSymbolName: "character.bubble", accessibilityDescription: "SS Translate")
    item.button?.toolTip = "SS Translate"
    let main = NSMenu()
    let edit = NSMenu(title: "Edit")
    let root = NSMenuItem(title: "Edit", action: nil, keyEquivalent: "")
    main.addItem(root)
    root.submenu = edit
    for (label, action, key) in [
      ("Cut", "cut:", "x"), ("Copy", "copy:", "c"), ("Paste", "paste:", "v"),
      ("Select All", "selectAll:", "a"), ("Undo", "undo:", "z"),
    ] {
      edit.addItem(withTitle: label, action: NSSelectorFromString(action), keyEquivalent: key)
    }
    NSApp.mainMenu = main
    let menu = NSMenu()
    menu.addItem(
      withTitle: "Select area and translate     ⌘ \"", action: #selector(capture), keyEquivalent: ""
    ).target = self
    menu.addItem(
      withTitle: "Choose a display with macOS", action: #selector(share), keyEquivalent: ""
    ).target = self
    menu.addItem(.separator())
    menu.addItem(
      withTitle: "Quit SS Translate", action: #selector(NSApplication.terminate(_:)),
      keyEquivalent: "q")
    item.menu = menu
    var spec = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    let h = InstallEventHandler(
      GetApplicationEventTarget(),
      { _, _, _ in
        DispatchQueue.main.async { delegate.capture() }
        return noErr
      }, 1, &spec, nil, nil)
    let r = RegisterEventHotKey(
      10, UInt32(cmdKey), EventHotKeyID(signature: 0x4341_4E43, id: 1), GetApplicationEventTarget(),
      0, &hot)
    NSLog("Translate handler %d shortcut %d", h, r)
    if r != 0 || h != 0 { alert("Shortcut unavailable. Select an area from the menu bar instead.") }
  }
  let speaker = AVSpeechSynthesizer()
  func speak(_ text: String, _ lang: String) {
    speaker.stopSpeaking(at: .immediate)
    let speech = AVSpeechUtterance(string: text)
    speech.voice = AVSpeechSynthesisVoice(language: lang == "tr" ? "tr-TR" : "en-US")
    speaker.speak(speech)
  }
  func alert(_ text: String) {
    NSApp.activate(ignoringOtherApps: true)
    let a = NSAlert()
    a.messageText = text
    a.runModal()
  }
  func dock(_ right: Bool) {
    guard let b = window.screen?.visibleFrame else { return }
    let f = window.frame
    window.setFrameOrigin(
      NSPoint(
        x: right ? b.maxX - f.width - 6 : b.minX + 6, y: max(b.minY, min(f.minY, b.maxY - f.height))
      ))
  }
  func show(_ text: String) {
    guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      window.orderOut(nil)
      alert("No readable text found.")
      return
    }
    let detector = NLLanguageRecognizer()
    detector.processString(text)
    let guess = detector.dominantLanguage?.rawValue ?? "en"
    let source =
      guess == "tr" || text.count > 22
        || (detector.languageHypotheses(withMaximum: 1).values.first ?? 0) > 0.75 ? guess : "en"
    let lang = source == "tr" ? "en" : "tr"
    present(
      NSHostingView(rootView: ResultView(input: text, lang: lang, source: source).id(UUID())),
      height: 412)
  }
  func present(_ view: NSView, height: CGFloat) {
    let bounds = (NSScreen.screens.first { $0.frame.contains(anchor) } ?? NSScreen.main!)
      .visibleFrame.insetBy(dx: 6, dy: 6)
    window.contentView = view
    window.setContentSize(NSSize(width: 420, height: height))
    let size = window.frame.size
    let x = anchor.x + 14 + size.width <= bounds.maxX ? anchor.x + 14 : anchor.x - 14 - size.width
    let y = anchor.y - 12 - size.height >= bounds.minY ? anchor.y - 12 - size.height : anchor.y + 12
    window.setFrameOrigin(
      NSPoint(
        x: max(bounds.minX, min(x, bounds.maxX - size.width)),
        y: max(bounds.minY, min(y, bounds.maxY - size.height))))
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
    window.invalidateShadow()
  }
  var overlays = [FloatingPanel]()
  let picker = SCContentSharingPicker.shared
  func clearSelection() {
    overlays.forEach { $0.orderOut(nil) }
    overlays.removeAll()
  }
  @objc func capture() {
    guard !busy else { return }
    window.orderOut(nil)
    clearSelection()
    choose(nil)
  }
  func choose(_ filter: SCContentFilter?) {
    NSApp.activate(ignoringOtherApps: true)
    for screen in NSScreen.screens {
      let frame = screen.frame
      let global = CGRect(
        x: frame.minX, y: NSScreen.screens[0].frame.maxY - frame.maxY, width: frame.width,
        height: frame.height)
      if let filter,
        NSScreen.screens.count > 1
          && !filter.contentRect.contains(CGPoint(x: global.midX, y: global.midY))
      {
        continue
      }
      let overlay = FloatingPanel(
        contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
      overlay.level = .screenSaver
      overlay.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
      overlay.isOpaque = false
      overlay.backgroundColor = .clear
      overlay.hidesOnDeactivate = false
      let region = Region(frame: CGRect(origin: .zero, size: frame.size))
      region.finish = { [weak self] rect in
        guard let self else { return }
        self.anchor = NSEvent.mouseLocation
        self.clearSelection()
        guard rect.width > 3 && rect.height > 3 else { return }
        let local = CGRect(
          x: rect.minX, y: frame.height - rect.maxY, width: rect.width, height: rect.height)
        self.busy = true
        Task { @MainActor in
          defer { self.busy = false }
          do {
            try await Task.sleep(for: .milliseconds(140))
            let image: CGImage
            if let filter {
              let config = SCStreamConfiguration()
              config.sourceRect = local
              config.width = Int(local.width * screen.backingScaleFactor)
              config.height = Int(local.height * screen.backingScaleFactor)
              config.showsCursor = false
              image = try await SCScreenshotManager.captureImage(
                contentFilter: filter, configuration: config)
            } else {
              image = try await SCScreenshotManager.captureImage(
                in: local.offsetBy(dx: global.minX, dy: global.minY))
            }
            self.picker.isActive = false
            self.read(image)
          } catch {
            NSLog("ScreenCaptureKit %@", error.localizedDescription)
            if filter == nil {
              self.share()
            } else {
              self.picker.isActive = false
              self.alert(error.localizedDescription)
            }
          }
        }
      }
      overlay.contentView = region
      overlays.append(overlay)
      overlay.makeKeyAndOrderFront(nil)
      overlay.makeFirstResponder(region)
    }
    if overlays.isEmpty {
      picker.isActive = false
      alert("Selected display unavailable.")
    }
  }
  @objc func share() {
    window.orderOut(nil)
    clearSelection()
    var config = SCContentSharingPickerConfiguration()
    config.allowedPickerModes = [.singleDisplay]
    picker.defaultConfiguration = config
    picker.isActive = true
    picker.present()
  }
  func contentSharingPicker(_ picker: SCContentSharingPicker, didCancelFor stream: SCStream?) {
    DispatchQueue.main.async { picker.isActive = false }
  }
  func contentSharingPicker(
    _ picker: SCContentSharingPicker, didUpdateWith filter: SCContentFilter, for stream: SCStream?
  ) { DispatchQueue.main.async { self.choose(filter) } }
  func contentSharingPickerStartDidFailWithError(_ error: Error) {
    DispatchQueue.main.async {
      self.picker.isActive = false
      self.alert(error.localizedDescription)
    }
  }
  func read(_ image: CGImage) {
    present(
      NSHostingView(
        rootView: ProgressView("Reading text…").frame(maxWidth: .infinity, maxHeight: .infinity)
          .glassEffect(.regular, in: .capsule)), height: 95)
    let original = window.contentView
    DispatchQueue.main.async {
      do {
        let req = VNRecognizeTextRequest()
        req.automaticallyDetectsLanguage = true
        let data = NSBitmapImageRep(cgImage: image).tiffRepresentation!
        try VNImageRequestHandler(data: data).perform([req])
        let text = (req.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(
          separator: "\n")
        DispatchQueue.main.async {
          if self.window.isVisible && self.window.contentView === original { self.show(text) }
        }
      } catch {
        DispatchQueue.main.async {
          self.window.orderOut(nil)
          self.alert(error.localizedDescription)
        }
      }
    }
  }
}
let app = NSApplication.shared
let delegate = Delegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
