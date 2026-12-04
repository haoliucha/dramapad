// 用 CoreGraphics 按定稿参数绘制 App 图标（与 assets/AppIcon.svg 一致），输出透明背景 PNG。
// 用法：swift scripts/render-icon.swift <输出.png> [尺寸，默认 1024]
import AppKit
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count >= 2 else { fatalError("用法：render-icon.swift <out.png> [size]") }
let px = args.count >= 3 ? Int(args[2]) ?? 1024 : 1024
let k = CGFloat(px) / 100   // 设计稿是 100×100 单位

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
// 翻转成设计稿坐标：100 单位、y 向下
ctx.translateBy(x: 0, y: CGFloat(px))
ctx.scaleBy(x: k, y: -k)

// 阴影偏移与模糊使用设备像素，不受坐标变换影响
func shadow(dy: CGFloat, blur: CGFloat, _ c: CGColor) {
    ctx.setShadow(offset: CGSize(width: 0, height: -dy * k), blur: blur * k, color: c)
}

func chevrons(_ list: [[CGPoint]]) -> CGPath {
    let p = CGMutablePath()
    for pts in list {
        p.move(to: pts[0])
        for q in pts.dropFirst() { p.addLine(to: q) }
    }
    return p
}

// 1. 底板：圆角方块 + 投影 + 浅珊瑚竖向渐变
let squircle = CGPath(roundedRect: CGRect(x: 10, y: 10, width: 80, height: 80),
                      cornerWidth: 18, cornerHeight: 18, transform: nil)
ctx.saveGState()
shadow(dy: 1.5, blur: 3.2, color(0x000000, 0.22))
ctx.addPath(squircle)
ctx.setFillColor(color(0xFF8357))
ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(squircle)
ctx.clip()
let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                          colors: [color(0xFFB98A), color(0xFF8357)] as CFArray,
                          locations: [0, 1])!
ctx.drawLinearGradient(gradient, start: CGPoint(x: 50, y: 10), end: CGPoint(x: 50, y: 90), options: [])
ctx.restoreGState()

ctx.setLineCap(.round)
ctx.setLineJoin(.round)

// 2. 白色 ↑ ← →
ctx.saveGState()
shadow(dy: 1, blur: 2.2, color(0xB4421A, 0.25))
ctx.addPath(chevrons([
    [CGPoint(x: 43, y: 28), CGPoint(x: 50, y: 21), CGPoint(x: 57, y: 28)],
    [CGPoint(x: 28, y: 43), CGPoint(x: 21, y: 50), CGPoint(x: 28, y: 57)],
    [CGPoint(x: 72, y: 43), CGPoint(x: 79, y: 50), CGPoint(x: 72, y: 57)],
]))
ctx.setStrokeColor(color(0xFFFFFF))
ctx.setLineWidth(6)
ctx.strokePath()
ctx.restoreGState()

// 3. 薄荷 ↓（白边）
let down = chevrons([[CGPoint(x: 43, y: 72), CGPoint(x: 50, y: 79), CGPoint(x: 57, y: 72)]])
ctx.addPath(down)
ctx.setStrokeColor(color(0xFFFFFF))
ctx.setLineWidth(9)
ctx.strokePath()
ctx.addPath(down)
ctx.setStrokeColor(color(0x2FBF9A))
ctx.setLineWidth(6)
ctx.strokePath()

// 4. 白色圆键 + 视觉居中的橙色播放三角
ctx.saveGState()
shadow(dy: 1, blur: 2.2, color(0xB4421A, 0.25))
ctx.addEllipse(in: CGRect(x: 38, y: 38, width: 24, height: 24))
ctx.setFillColor(color(0xFFFFFF))
ctx.fillPath()
ctx.restoreGState()

let tri = CGMutablePath()
tri.move(to: CGPoint(x: 46.2, y: 44.8))
tri.addLine(to: CGPoint(x: 55.4, y: 50))
tri.addLine(to: CGPoint(x: 46.2, y: 55.2))
tri.closeSubpath()
ctx.addPath(tri)
ctx.setFillColor(color(0xFF6A3D))
ctx.setStrokeColor(color(0xFF6A3D))
ctx.setLineWidth(2.2)
ctx.drawPath(using: .fillStroke)

// 输出
let url = URL(fileURLWithPath: args[1])
let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
guard CGImageDestinationFinalize(dest) else { fatalError("写入失败") }
