// 청소하는 곰 앱 아이콘 생성기
// 사용법: swift scripts/make_icon.swift <출력 PNG 경로>
import AppKit
import CoreGraphics

let S: CGFloat = 1024
let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon_1024.png"

let cs = CGColorSpaceCreateDeviceRGB()
guard let ctx = CGContext(data: nil, width: Int(S), height: Int(S), bitsPerComponent: 8,
                          bytesPerRow: 0, space: cs,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { fatalError() }

// 좌상단 원점 좌표계로 뒤집기
ctx.translateBy(x: 0, y: S)
ctx.scaleBy(x: 1, y: -1)

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 0xff) / 255,
            green: CGFloat((hex >> 8) & 0xff) / 255,
            blue: CGFloat(hex & 0xff) / 255, alpha: a)
}
func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ color: CGColor) {
    ctx.setFillColor(color)
    ctx.fillEllipse(in: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
}
func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ color: CGColor) { ellipse(cx, cy, r, r, color) }
func sparkle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ color: CGColor) {
    let p = CGMutablePath()
    let k = r * 0.22
    p.move(to: CGPoint(x: cx, y: cy - r))
    p.addQuadCurve(to: CGPoint(x: cx + r, y: cy), control: CGPoint(x: cx + k, y: cy - k))
    p.addQuadCurve(to: CGPoint(x: cx, y: cy + r), control: CGPoint(x: cx + k, y: cy + k))
    p.addQuadCurve(to: CGPoint(x: cx - r, y: cy), control: CGPoint(x: cx - k, y: cy + k))
    p.addQuadCurve(to: CGPoint(x: cx, y: cy - r), control: CGPoint(x: cx - k, y: cy - k))
    ctx.addPath(p); ctx.setFillColor(color); ctx.fillPath()
}

// ── 배경: macOS 스타일 둥근 사각형 + 그라디언트 ──
let inset: CGFloat = 100
let bgRect = CGRect(x: inset, y: inset, width: S - inset * 2, height: S - inset * 2)
let bgPath = CGPath(roundedRect: bgRect, cornerWidth: 185, cornerHeight: 185, transform: nil)

// 그림자
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: 12), blur: 28, color: rgb(0x000000, 0.28))
ctx.addPath(bgPath); ctx.setFillColor(rgb(0x7FD3E8)); ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(bgPath); ctx.clip()
let grad = CGGradient(colorsSpace: cs, colors: [rgb(0x9BE7F0), rgb(0x5AB8E6)] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: inset), end: CGPoint(x: 0, y: S - inset), options: [])

// 바닥
ellipse(512, 960, 420, 120, rgb(0xFFFFFF, 0.35))

// 반짝이
sparkle(250, 250, 46, rgb(0xFFFFFF, 0.95))
sparkle(790, 215, 30, rgb(0xFFFFFF, 0.85))
sparkle(830, 470, 22, rgb(0xFFFFFF, 0.75))

let fur = rgb(0xA8693F)
let furDark = rgb(0x8A5230)
let furLight = rgb(0xEAC9A4)

// ── 몸통 ──
ellipse(500, 880, 230, 190, fur)
ellipse(500, 900, 140, 120, furLight)

// ── 머리 ──
// 귀
circle(345, 290, 88, fur)
circle(679, 290, 88, fur)
circle(345, 290, 48, furLight)
circle(679, 290, 48, furLight)

circle(512, 480, 240, fur)

// 두건 (청소용 반다나)
let headClip = CGPath(ellipseIn: CGRect(x: 272, y: 240, width: 480, height: 480), transform: nil)
ctx.saveGState()
ctx.addPath(headClip); ctx.clip()
let band = CGMutablePath()
band.move(to: CGPoint(x: 260, y: 200))
band.addLine(to: CGPoint(x: 770, y: 200))
band.addLine(to: CGPoint(x: 770, y: 385))
band.addQuadCurve(to: CGPoint(x: 260, y: 385), control: CGPoint(x: 512, y: 330))
band.closeSubpath()
ctx.addPath(band); ctx.setFillColor(rgb(0xE5533D)); ctx.fillPath()
// 물방울 무늬
for (x, y) in [(400.0, 300.0), (512.0, 270.0), (624.0, 300.0), (460.0, 345.0), (570.0, 345.0), (330.0, 350.0), (700.0, 350.0)] {
    circle(CGFloat(x), CGFloat(y), 15, rgb(0xFFFFFF, 0.9))
}
ctx.restoreGState()
// 반다나 매듭 (오른쪽)
ellipse(760, 380, 42, 30, rgb(0xC9402D))
ctx.saveGState()
ctx.translateBy(x: 790, y: 395)
ctx.rotate(by: 0.5)
ellipse(30, 0, 48, 22, rgb(0xE5533D))
ctx.restoreGState()
ctx.saveGState()
ctx.translateBy(x: 790, y: 395)
ctx.rotate(by: 1.2)
ellipse(30, 0, 44, 20, rgb(0xE5533D))
ctx.restoreGState()

// 주둥이
ellipse(512, 575, 128, 98, furLight)
// 코
ellipse(512, 535, 44, 30, rgb(0x3B2418))
ellipse(500, 526, 13, 7, rgb(0xFFFFFF, 0.6))
// 입
ctx.setStrokeColor(rgb(0x3B2418)); ctx.setLineWidth(9); ctx.setLineCap(.round)
ctx.move(to: CGPoint(x: 512, y: 565)); ctx.addLine(to: CGPoint(x: 512, y: 595))
ctx.strokePath()
ctx.move(to: CGPoint(x: 462, y: 600))
ctx.addQuadCurve(to: CGPoint(x: 512, y: 595), control: CGPoint(x: 485, y: 625))
ctx.addQuadCurve(to: CGPoint(x: 562, y: 600), control: CGPoint(x: 539, y: 625))
ctx.strokePath()

// 눈
circle(425, 465, 27, rgb(0x2A1A10))
circle(599, 465, 27, rgb(0x2A1A10))
circle(434, 455, 9, rgb(0xFFFFFF))
circle(608, 455, 9, rgb(0xFFFFFF))
// 볼터치
ellipse(372, 545, 36, 22, rgb(0xFF8A9A, 0.55))
ellipse(652, 545, 36, 22, rgb(0xFF8A9A, 0.55))

// ── 빗자루 (곰 앞쪽 대각선) ──
ctx.saveGState()
ctx.setLineCap(.round)
ctx.setLineWidth(30)
ctx.setStrokeColor(rgb(0x8B5A2B))
ctx.move(to: CGPoint(x: 860, y: 584))
ctx.addLine(to: CGPoint(x: 310, y: 875))
ctx.strokePath()
ctx.restoreGState()

// 빗자루 솔 (부채꼴)
ctx.saveGState()
ctx.translateBy(x: 310, y: 875)
ctx.scaleBy(x: 0.8, y: 0.8)
ctx.rotate(by: 1.085) // 솔이 손잡이 방향(왼쪽 아래)을 향하도록
let bristle = CGMutablePath()
bristle.move(to: CGPoint(x: -45, y: -30))
bristle.addLine(to: CGPoint(x: 45, y: -30))
bristle.addLine(to: CGPoint(x: 110, y: 150))
bristle.addQuadCurve(to: CGPoint(x: -110, y: 150), control: CGPoint(x: 0, y: 185))
bristle.closeSubpath()
ctx.addPath(bristle); ctx.setFillColor(rgb(0xF2C14E)); ctx.fillPath()
// 솔 결
ctx.setStrokeColor(rgb(0xD39B2A)); ctx.setLineWidth(7); ctx.setLineCap(.round)
for i in -3...3 {
    let x = CGFloat(i) * 26
    ctx.move(to: CGPoint(x: x * 0.45, y: 0))
    ctx.addLine(to: CGPoint(x: x, y: 150))
}
ctx.strokePath()
// 묶음 띠
ctx.setFillColor(rgb(0xE5533D))
ctx.fill(CGRect(x: -52, y: -40, width: 104, height: 32))
ctx.restoreGState()

// 먼지 구름
for (x, y, r) in [(165.0, 820.0, 30.0), (215.0, 760.0, 20.0), (140.0, 760.0, 16.0)] {
    circle(CGFloat(x), CGFloat(y), CGFloat(r), rgb(0xFFFFFF, 0.8))
}

// ── 앞발 (빗자루 잡은 손) ──
circle(450, 800, 56, fur)
circle(450, 800, 28, furDark)
circle(650, 695, 56, fur)
circle(650, 695, 28, furDark)

ctx.restoreGState()

// ── 저장 ──
let img = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: img)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: outPath))
print("saved \(outPath)")
