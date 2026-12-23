import AppKit
let directory=URL(fileURLWithPath:"build/Glide.iconset")
try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
for size in [16,32,128,256,512] {
    for scale in [1,2] {
        let n=size*scale
        let image=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:n,pixelsHigh:n,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        let context=NSGraphicsContext(bitmapImageRep:image)!
        NSGraphicsContext.current=context
        let c=context.cgContext
        c.scaleBy(x:CGFloat(n)/1024,y:CGFloat(n)/1024)
        let path=NSBezierPath(roundedRect:NSRect(x:100,y:100,width:824,height:824),xRadius:192,yRadius:192)
        c.saveGState()
        c.setShadow(offset:CGSize(width:0,height:-16),blur:23,color:NSColor.black.withAlphaComponent(0.28).cgColor)
        NSColor.black.setFill();path.fill();c.restoreGState()
        NSGradient(starting:NSColor(srgbRed:0.23,green:0.78,blue:0.71,alpha:1),ending:NSColor(srgbRed:0.63,green:1,blue:0.86,alpha:1))!.draw(in:path,angle:75)
        NSColor(srgbRed:0.04,green:0.14,blue:0.19,alpha:1).setStroke()
        let p=NSBezierPath();p.lineWidth=57;p.lineCapStyle = .round
        p.move(to:.init(x:271,y:605));p.line(to:.init(x:485,y:605))
        p.curve(to:.init(x:430,y:695),controlPoint1:.init(x:615,y:605),controlPoint2:.init(x:506,y:774))
        p.move(to:.init(x:255,y:495));p.line(to:.init(x:680,y:495))
        p.curve(to:.init(x:630,y:620),controlPoint1:.init(x:847,y:495),controlPoint2:.init(x:755,y:737))
        p.move(to:.init(x:282,y:385));p.line(to:.init(x:530,y:385))
        p.curve(to:.init(x:485,y:287),controlPoint1:.init(x:668,y:385),controlPoint2:.init(x:567,y:187))
        p.stroke()
        NSGraphicsContext.current=nil
        let name="icon_\(size)x\(size)"+(scale==1 ? "":"@2x")+".png"
        try image.representation(using:.png,properties:[:])!.write(to:directory.appendingPathComponent(name))
    }
}
func chunk(_ code:String,_ data:Data)->Data{
    var length=UInt32(data.count+8).bigEndian
    return Data(code.utf8)+Data(bytes:&length,count:4)+data
}
var icons=Data()
for (n,code) in [(16,"icp4"),(32,"icp5"),(64,"icp6"),(128,"ic07"),(256,"ic08"),(512,"ic09"),(1024,"ic10")] {
    let name=n==64 ? "32x32@2x":n==1024 ? "512x512@2x":"\(n)x\(n)"
    icons.append(chunk(code,try Data(contentsOf:directory.appendingPathComponent("icon_"+name+".png"))))
}
try chunk("icns",icons).write(to:URL(fileURLWithPath:CommandLine.arguments[1]))
