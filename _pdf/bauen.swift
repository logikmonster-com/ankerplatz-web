// Baut aus HTML ein PDF (A4, Text bleibt Text) oder PNG-Bilder – mit WebKit,
// das auf jedem Mac schon da ist. Aufruf über bauen.sh.
//
//   swift bauen.swift qr  <url> <ziel.svg>
//   swift bauen.swift pdf <quelle.html> <ziel.pdf> <titel>
//   swift bauen.swift png <quelle.html> <zielordner> <breite> <höhe>
//
// Jede Seite bzw. jedes Bild ist im HTML ein Element mit der Klasse „seite“
// in fester Größe, untereinander ohne Abstand.

import AppKit
import CoreImage
import PDFKit
import WebKit

let args = CommandLine.arguments
func fail(_ s: String) -> Never { FileHandle.standardError.write((s + "\n").data(using: .utf8)!); exit(1) }
guard args.count >= 4 else { fail("Aufruf: siehe Kopf von bauen.swift") }

// --- QR-Code als SVG (scharf in jeder Größe) ---------------------------------
if args[1] == "qr" {
  let filter = CIFilter(name: "CIQRCodeGenerator")!
  filter.setValue(args[2].data(using: .utf8), forKey: "inputMessage")
  filter.setValue("M", forKey: "inputCorrectionLevel")
  let ci = filter.outputImage!
  // In ein Graustufen-Bitmap mit 1 Pixel je Modul zeichnen, Zeile 0 = oben.
  let n = Int(ci.extent.width)
  var px = [UInt8](repeating: 255, count: n * n)
  let ctx = CGContext(data: &px, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n,
                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
  ctx.interpolationQuality = .none
  ctx.draw(CIContext().createCGImage(ci, from: ci.extent)!, in: CGRect(x: 0, y: 0, width: n, height: n))
  var rects = ""
  for y in 0..<n {
    for x in 0..<n where px[y * n + x] < 128 {
      rects += "<rect x=\"\(x)\" y=\"\(y)\" width=\"1\" height=\"1\"/>"
    }
  }
  let svg = "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 \(n) \(n)\" shape-rendering=\"crispEdges\"><rect width=\"\(n)\" height=\"\(n)\" fill=\"#fff\"/><g fill=\"#10212B\">\(rects)</g></svg>\n"
  try! svg.write(toFile: args[3], atomically: true, encoding: .utf8)
  exit(0)
}

// --- HTML laden ----------------------------------------------------------------
let mode = args[1]
let source = URL(fileURLWithPath: args[2]).standardizedFileURL
let target = args[3]

// A4 in ganzen CSS-Pixeln (96 dpi, 794 × 1122) bzw. die Bildgröße – ganze
// Pixel, damit keine Seite einen Haarstrich der nächsten zeigt.
let pageW: CGFloat = mode == "pdf" ? 794 : CGFloat(Double(args[4])!)
let pageH: CGFloat = mode == "pdf" ? 1122 : CGFloat(Double(args[5])!)
// PDF: 0,75 – aus CSS-Pixeln werden Punkte, A4 ≈ 595 × 842 pt.
let zoom: CGFloat = mode == "pdf" ? 0.75 : 1

_ = NSApplication.shared
let config = WKWebViewConfiguration()
let web = WKWebView(frame: NSRect(x: 0, y: 0, width: pageW * zoom, height: pageH * zoom), configuration: config)
web.pageZoom = zoom

final class Waiter: NSObject, WKNavigationDelegate {
  var done: (() -> Void)?
  func webView(_ w: WKWebView, didFinish _: WKNavigation!) { done?() }
  func webView(_ w: WKWebView, didFail _: WKNavigation!, withError e: Error) { fail("Laden: \(e)") }
  func webView(_ w: WKWebView, didFailProvisionalNavigation _: WKNavigation!, withError e: Error) { fail("Laden: \(e)") }
}
let waiter = Waiter()
web.navigationDelegate = waiter

@MainActor func render() async {
  // Schriften und Bilder fertig, dann die Anzahl der Seiten.
  _ = try? await web.callAsyncJavaScript(
    "await document.fonts.ready; await Promise.all([...document.images].map(i => i.decode().catch(() => {}))); return 1",
    contentWorld: .page)
  let count = (try? await web.evaluateJavaScript("document.querySelectorAll('.seite').length")) as? Int ?? 0
  guard count > 0 else { fail("Keine .seite im HTML") }
  web.setFrameSize(NSSize(width: pageW * zoom, height: pageH * zoom * CGFloat(count)))
  try? await Task.sleep(nanoseconds: 400_000_000)

  if mode == "pdf" {
    let out = PDFDocument()
    for i in 0..<count {
      let c = WKPDFConfiguration()
      c.rect = CGRect(x: 0, y: pageH * zoom * CGFloat(i), width: pageW * zoom, height: pageH * zoom)
      let data = try! await web.pdf(configuration: c)
      let page = PDFDocument(data: data)!.page(at: 0)!
      out.insert(page, at: out.pageCount)
    }
    out.documentAttributes = [PDFDocumentAttribute.titleAttribute: args[4],
                              PDFDocumentAttribute.authorAttribute: "Ankerplatz"]
    guard out.write(toFile: target) else { fail("PDF nicht geschrieben") }
    print("PDF: \(target) – \(count) Seiten")
  } else {
    for i in 0..<count {
      let c = WKSnapshotConfiguration()
      c.rect = CGRect(x: 0, y: pageH * CGFloat(i), width: pageW, height: pageH)
      c.snapshotWidth = NSNumber(value: Double(pageW))
      let img = try! await web.takeSnapshot(configuration: c)
      // Genau breite × höhe Pixel, unabhängig vom Retina-Faktor.
      let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(pageW), pixelsHigh: Int(pageH),
                                 bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                 colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
      rep.size = NSSize(width: pageW, height: pageH)
      NSGraphicsContext.saveGraphicsState()
      NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
      NSGraphicsContext.current?.imageInterpolation = .high
      img.draw(in: NSRect(x: 0, y: 0, width: pageW, height: pageH))
      NSGraphicsContext.restoreGraphicsState()
      let file = "\(target)/\(String(format: "%02d", i + 1)).png"
      try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: file))
      print("Bild: \(file)")
    }
  }
  exit(0)
}

waiter.done = { Task { @MainActor in await render() } }
// Lesezugriff auf das ganze Repo (für assets/icon.png).
web.loadFileURL(source, allowingReadAccessTo: source.deletingLastPathComponent().deletingLastPathComponent())
RunLoop.main.run()
