import Cocoa
import ScreenCaptureKit
import AVFoundation

func makePanel(_ frame:NSRect) -> NSPanel {
    let p=NSPanel(contentRect:frame,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    p.isOpaque=false;p.backgroundColor = .clear;p.ignoresMouseEvents=true
    p.level = .floating;p.collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary]
    p.isReleasedWhenClosed=false
    return p
}
var indicator:NSPanel?
var dismiss:DispatchWorkItem?
func hud(_ text:String,_ icon:NSImage?=nil,_ delay:Double=1.1) {
    guard let screen=NSScreen.main else{return}
    let p=indicator ?? makePanel(.zero)
    let label=NSTextField(labelWithString:text)
    label.font = .systemFont(ofSize:15,weight:.semibold);label.textColor = .white
    label.lineBreakMode = .byTruncatingTail
    let stack=NSStackView()
    if let icon {
        let v=NSImageView(image:icon)
        v.imageScaling = .scaleProportionallyUpOrDown
        v.widthAnchor.constraint(equalToConstant:32).isActive=true
        v.heightAnchor.constraint(equalToConstant:32).isActive=true
        stack.addArrangedSubview(v)
    }
    stack.addArrangedSubview(label)
    let size=NSSize(width:min(510,stack.fittingSize.width+44),height:54)
    let box=NSView(frame:NSRect(origin:.zero,size:size))
    box.wantsLayer=true;box.layer?.backgroundColor=NSColor(white:0.065,alpha:0.93).cgColor
    box.layer?.cornerRadius=19
    stack.frame=box.bounds.insetBy(dx:22,dy:8);box.addSubview(stack)
    p.contentView=box
    p.setFrame(NSRect(x:screen.visibleFrame.midX-size.width/2,y:screen.visibleFrame.minY+64,width:size.width,height:size.height),display:true)
    p.level = .statusBar;p.orderFrontRegardless();indicator=p
    dismiss?.cancel()
    let item=DispatchWorkItem{p.orderOut(nil)}
    dismiss=item;DispatchQueue.main.asyncAfter(deadline:.now()+delay,execute:item)
}

var rulerPanel:NSPanel?
class Ruler:NSView {
    var start:NSPoint?,end:NSPoint?
    var rulerScale:RulerScale?
    func measure(_ a:NSPoint,_ b:NSPoint) -> Measurement {
        Measurement(from:a,to:b,scale:rulerScale)
    }
    override func acceptsFirstMouse(for event:NSEvent?)->Bool{true}
    override func mouseDown(with event:NSEvent){start=event.locationInWindow;end=start;needsDisplay=true}
    override func mouseDragged(with event:NSEvent){end=event.locationInWindow;needsDisplay=true}
    override func rightMouseDown(with event:NSEvent){close()}
    override func mouseUp(with event:NSEvent){
        defer {close()}
        guard let start, end != start else{return}
        let finish=event.locationInWindow
        guard hypot(finish.x-start.x,finish.y-start.y) >= 1 else{return}
        let result=measure(start,finish)
        let board=NSPasteboard.general
        board.clearContents()
        if board.setString(result.text,forType:.string) {
            hud("Copiado · " + result.text,nil,1.8)
        }else{hud("No se pudo copiar la medida")}
    }
    func close(){window?.orderOut(nil);rulerPanel=nil}
    override func draw(_ dirtyRect:NSRect) {
        NSColor.black.withAlphaComponent(0.13).setFill();bounds.fill()
        var title="Arrastra y suelta para copiar · Clic para salir"
        if let s=start,let e=end {
            let path=NSBezierPath();path.move(to:s);path.line(to:e);path.lineWidth=2;NSColor.systemYellow.setStroke();path.stroke()
            title=measure(s,e).text
        }
        let box=NSRect(x:bounds.midX-205,y:bounds.maxY-110,width:410,height:44)
        NSColor.black.setFill();NSBezierPath(roundedRect:box,xRadius:15,yRadius:15).fill()
        let align=NSMutableParagraphStyle();align.alignment = .center
        (title as NSString).draw(in:box.insetBy(dx:5,dy:12),withAttributes:[.font:NSFont.systemFont(ofSize:15,weight:.semibold),.foregroundColor:NSColor.white,.paragraphStyle:align])
    }
}
func showRuler(){
    guard let screen=NSScreen.screens.first(where:{$0.frame.contains(NSEvent.mouseLocation)}) else{return}
    let p=makePanel(screen.frame)
    p.level = .statusBar;p.ignoresMouseEvents=false
    let ruler=Ruler(frame:NSRect(origin:.zero,size:screen.frame.size))
    if let number=screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber {
        ruler.rulerScale=RulerScale(points:screen.frame.size,millimeters:CGDisplayScreenSize(number.uint32Value))
    }
    p.contentView=ruler
    p.orderFrontRegardless();rulerPanel=p
    DispatchQueue.main.asyncAfter(deadline:.now()+30){[weak p] in
        if let p,p === rulerPanel {p.orderOut(nil);rulerPanel=nil}
    }
}

// One live, click-through window reference. Frames never leave memory.
let reference=Reference()
final class Reference:NSObject, SCStreamOutput, SCStreamDelegate {
    var alpha=0.65
    var display:NSPanel?
    var layer:AVSampleBufferDisplayLayer?
    var stream:SCStream?
    var loading=false
    var generation=0
    var denied=false
    func stop(){
        generation += 1;loading=false
        stream?.stopCapture(completionHandler:nil);stream=nil
        display?.orderOut(nil);display=nil;layer=nil;alpha=0.65
    }
    func update(_ opacity:Double) {
        if opacity>=1 { stop();return }
        alpha=opacity
        if let display {display.alphaValue=alpha;return}
        guard !loading,!denied,let app=NSWorkspace.shared.frontmostApplication else{return}
        loading=true
        let token=generation
        Task { @MainActor in
            do {
                let content=try await SCShareableContent.excludingDesktopWindows(true,onScreenWindowsOnly:true)
                guard token==generation else{return}
                guard let win=content.windows.first(where:{$0.owningApplication?.processID==app.processIdentifier && $0.windowLayer==0 && $0.frame.width>80 && $0.frame.height>60}) else {
                    throw NSError(domain:"Glide",code:1)
                }
                let rect=win.frame
                let p=makePanel(NSRect(x:rect.minX,y:(NSScreen.screens.first?.frame.maxY ?? 0)-rect.maxY,width:rect.width,height:rect.height))
                let l=AVSampleBufferDisplayLayer()
                l.frame=p.contentView!.bounds
                p.contentView?.wantsLayer=true;p.contentView?.layer=l
                let cfg=SCStreamConfiguration()
                cfg.width=Int(rect.width);cfg.height=Int(rect.height)
                cfg.minimumFrameInterval=CMTime(value:1,timescale:20)
                cfg.showsCursor=false;cfg.capturesAudio=false
                let src=SCStream(filter:SCContentFilter(desktopIndependentWindow:win),configuration:cfg,delegate:self)
                try src.addStreamOutput(self,type:.screen,sampleHandlerQueue:.main)
                stream=src;layer=l;display=p
                try await src.startCapture()
                guard token==generation else {try? await src.stopCapture();return}
                p.alphaValue=alpha;p.orderFrontRegardless();loading=false
            }catch{
                if token==generation {stop();denied=true;hud("Revisa la ventana y el permiso de grabación")}
            }
        }
    }
    func stream(_ stream:SCStream,didOutputSampleBuffer sample:CMSampleBuffer,of type:SCStreamOutputType){
        guard stream===self.stream, sample.isValid,sample.imageBuffer != nil,
              let renderer=layer?.sampleBufferRenderer,renderer.isReadyForMoreMediaData else{return}
        renderer.enqueue(sample)
    }
    func stream(_ stream:SCStream,didStopWithError error:Error){
        DispatchQueue.main.async{if self.stream===stream{self.stop()}}
    }
}
