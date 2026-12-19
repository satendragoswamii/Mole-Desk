import SwiftUI
import AppKit

let mint = Color(red:0.39,green:0.94,blue:0.76)
let binary = "/opt/homebrew/bin/mo"
let names = ["Overview","Deep clean","Optimize","Project purge","Installers","Uninstall","Disk explorer","System monitor","History"]
let icons = ["square.grid.2x2.fill","sparkles","bolt.fill","chevron.left.forwardslash.chevron.right","shippingbox.fill","app.badge.minus","internaldrive.fill","waveform.path.ecg","clock.arrow.circlepath"]
let cmds = ["","clean","optimize","purge","installer","uninstall","analyze","status","history"]
let notes = ["","Review caches, logs and temporary files.","Refresh system caches and services.","Find build files from old projects.","Locate leftover installer packages.","Select apps and their related files.","Browse folders by disk usage.","Track live system performance.","Recent operations recorded by Mole."]
let colors:[Color] = [mint,mint,.orange,.purple,.cyan,.pink,.blue,mint,mint]
struct Session:Decodable {
 let command,started_at,size:String
 let items:Int
 let actions:[String:Int]?
}
struct History:Decodable {let sessions:[Session]}
class Model:ObservableObject {
 @Published var page=0; @Published var confirm=false; @Published var query=""
 @Published var total = 0.0; @Published var free = 0.0
 @Published var sessions:[Session] = []
 @Published var busy = false; @Published var message = ""; @Published var report = ""; @Published var version = "Mole"
 @Published var scan = 0
 var process:Process?
 func refresh(){
 if let a = try? FileManager.default.attributesOfFileSystem(forPath:NSHomeDirectory()){
 total = (a[.systemSize] as? NSNumber)?.doubleValue ?? 0
 free = (a[.systemFreeSize] as? NSNumber)?.doubleValue ?? 0
 }
 guard !busy else{return}
 run(8)
 }
 func run(_ i:Int){
 guard !busy else{return}
 busy=true
 let p=Process(), pipe=Pipe()
 p.executableURL=URL(fileURLWithPath:binary)
 p.arguments=[cmds[i], i==8 ? "--json":"--dry-run"]
 p.standardInput=FileHandle.nullDevice
 p.standardOutput=pipe
 p.standardError=i==8 ? FileHandle.nullDevice:pipe.fileHandleForWriting
 var env=ProcessInfo.processInfo.environment
 env["PATH"]="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
 env["NO_COLOR"]="1"
 p.environment=env
 version="Mole " + URL(fileURLWithPath:binary).resolvingSymlinksInPath().deletingLastPathComponent().deletingLastPathComponent().lastPathComponent
 if i != 8 {scan=i; report=""}
 do {try p.run()} catch {busy=false;message=error.localizedDescription;return}
 process=p
 DispatchQueue.global().async {
 let data=pipe.fileHandleForReading.readDataToEndOfFile()
 p.waitUntilExit()
 DispatchQueue.main.async {
 self.busy=false;self.process=nil
 if i==8 {
 do {self.sessions=try JSONDecoder().decode(History.self,from:data).sessions;self.message=""}
 catch {self.message="Could not read Mole history."}
 } else {
 let s=String(decoding:data,as:UTF8.self).replacingOccurrences(of:"\\x1B\\[[0-9;?]*[a-zA-Z]",with:"",options:.regularExpression)
 self.report=(p.terminationStatus==0 ? "Preview finished":"Preview interrupted or failed")+"\n\n"+s
 }
 }
 }
 }
 func launch(_ command:String){
 let file=FileManager.default.temporaryDirectory.appendingPathComponent("Mole-"+UUID().uuidString+".command")
 do {
 try ("#!/bin/zsh\n/bin/rm -- \"$0\"\nexport PATH=/opt/homebrew/bin:$PATH\nexec "+binary+" "+command+"\n").write(to:file,atomically:true,encoding:.utf8)
 try FileManager.default.setAttributes([.posixPermissions:0o700],ofItemAtPath:file.path)
 NSWorkspace.shared.open([file],withApplicationAt:URL(fileURLWithPath:"/System/Applications/Utilities/Terminal.app"),configuration:.init()){_,error in
 if let error {DispatchQueue.main.async{self.message=error.localizedDescription}}
 }
 } catch {message=error.localizedDescription}
 }
}
extension View {
 func panel()->some View {self.padding(18).background(.white.opacity(0.046),in:RoundedRectangle(cornerRadius:17)).overlay(RoundedRectangle(cornerRadius:17).stroke(.white.opacity(0.075)))}
}
struct BrandIcon:View {
 let size:CGFloat
 var body:some View {
 Image(nsImage:NSImage(named:"Desk") ?? NSApplication.shared.applicationIconImage)
 .resizable().interpolation(.high).scaledToFit().frame(width:size,height:size)
 }
}
struct Desk:View {
 @StateObject var m=Model()
 var used:Double {m.total>0 ? 1-m.free/m.total:0}
 func gb(_ n:Double)->String {String(format:"%.1f GB",n/1e9)}
 func badge(_ i:Int)->some View {Image(systemName:icons[i]).font(.system(size:18,weight:.medium)).foregroundStyle(colors[i]).frame(width:40,height:40).background(colors[i].opacity(0.13),in:RoundedRectangle(cornerRadius:12))}
 func primary(_ title:String,_ action:@escaping ()->Void)->some View {
 Button(action:action){Text(title).font(.headline).foregroundStyle(.black).padding(.horizontal,20).frame(height:37).background(mint,in:Capsule())}.buttonStyle(.plain)
 }
 var sidebar:some View {
 VStack(alignment:.leading,spacing:5){
 HStack{BrandIcon(size:38);Text("Mole Desk").font(.title2.bold())}.padding(.bottom,23).padding(.leading,10)
 ForEach(0..<names.count,id:\.self){i in
 if [1,6].contains(i){Text(i==1 ? "MAINTENANCE":"INSIGHTS").font(.caption.bold()).tracking(1.4).foregroundStyle(.secondary).padding(.top,19).padding(.leading,12).padding(.bottom,5)}
 Button{m.page=i}label:{
 HStack(spacing:11){Image(systemName:icons[i]).frame(width:19);Text(names[i]);Spacer();if m.busy && m.scan==i && i>0 {ProgressView().controlSize(.small)}}
 .padding(.horizontal,12).frame(height:36).background(m.page==i ? mint.opacity(0.12):.clear,in:RoundedRectangle(cornerRadius:10)).contentShape(Rectangle())
 }.buttonStyle(.plain).foregroundStyle(m.page==i ? mint:.white.opacity(0.75))
 }
 Spacer()
 Divider()
 Label(m.version,systemImage:"terminal").foregroundStyle(.secondary).padding(10)
 }.padding(16).frame(width:214).background(.black.opacity(0.22))
 }
 var hero:some View {
 HStack(spacing:32){
 ZStack{
 Circle().stroke(.white.opacity(0.09),lineWidth:13)
 Circle().trim(from:0,to:used).stroke(AngularGradient(colors:[.cyan,mint],center:.center),style:StrokeStyle(lineWidth:13,lineCap:.round)).rotationEffect(.degrees(-90))
 VStack{Text(String(format:"%.0f%%",used*100)).font(.system(size:34,weight:.semibold,design:.rounded));Text("Used").foregroundStyle(.secondary)}
 }.frame(width:138,height:138)
 VStack(alignment:.leading,spacing:9){
 Label("Internal storage",systemImage:"internaldrive").foregroundStyle(mint)
 Text(gb(m.free)+" free").font(.system(size:30,weight:.semibold))
 Text(gb(m.total-m.free)+" used of "+gb(m.total)).foregroundStyle(.secondary)
 primary("Preview cleanup"){m.page=1;m.run(1)}.disabled(m.busy).padding(.top,6)
 }
 Spacer()
 }.padding(31).background(LinearGradient(colors:[Color(red:0.09,green:0.26,blue:0.26),Color(red:0.09,green:0.13,blue:0.18)],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:23))
 }
 func row(_ s:Session)->some View {
 HStack(spacing:14){badge(cmds.firstIndex(of:s.command) ?? 8)
 VStack(alignment:.leading,spacing:4){Text(s.command.capitalized).bold();Text(s.started_at).foregroundStyle(.secondary)}
 Spacer();Text("\(s.items) items").foregroundStyle(.secondary)
 if let f=s.actions?["failed"],f>0 {Text("\(f) failed").foregroundStyle(.orange)}
 Text(s.size).bold().frame(minWidth:70,alignment:.trailing)
 }.panel()
 }
 var overview:some View {
 VStack(alignment:.leading,spacing:18){
 hero
 Text("Quick actions").font(.title3.bold())
 HStack(spacing:12){
 ForEach([2,3,4],id:\.self){i in
 Button{m.page=i}label:{
 VStack(alignment:.leading,spacing:10){
 HStack{badge(i);Spacer();Image(systemName:"arrow.up.right").foregroundStyle(.secondary)}
 Text(names[i]).font(.headline)
 Text(notes[i]).foregroundStyle(.secondary).frame(height:38,alignment:.topLeading).multilineTextAlignment(.leading)
 }.frame(maxWidth:.infinity,alignment:.leading).panel()
 }.buttonStyle(.plain)
 }
 }
 HStack{Text("Recent activity").font(.title3.bold());Spacer();Button("View history  →"){m.page=8}.buttonStyle(.plain).foregroundStyle(mint)}
 if let s=m.sessions.first {row(s)} else {Text(m.busy ? "Reading history…":"No recorded activity").foregroundStyle(.secondary)}
 }
 }
 var detail:some View {
 VStack(alignment:.leading,spacing:18){
 HStack{badge(m.page);Text(notes[m.page]);Spacer();Text("mo "+cmds[m.page]).font(.body.monospaced()).foregroundStyle(.secondary)}.panel()
 if m.page<=4 {
 HStack{
 if m.busy && m.scan==m.page {ProgressView().controlSize(.small);Text("Preparing preview…");Button("Stop"){m.process?.terminate()}}
 else {primary("Run preview"){m.run(m.page)}.disabled(m.busy)}
 if [1,2,3].contains(m.page){Button(m.page==3 ? "Scan folders":"Protected items"){m.launch(cmds[m.page]+(m.page==3 ? " --paths":" --whitelist"))}.disabled(m.busy)}
 Spacer()
 Button("Continue in Terminal ↗"){m.confirm=true}.disabled(m.busy)
 }
 Text("Preview uses --dry-run. Continuing starts a fresh run that can change your Mac.").foregroundStyle(.secondary)
 if m.scan != m.page || m.report.isEmpty {
 VStack(spacing:10){
 BrandIcon(size:92)
 Text(m.busy && m.scan==m.page ? "Scanning for "+names[m.page].lowercased()+"…":"Preview "+names[m.page].lowercased()).font(.title3.bold())
 Text(m.busy && m.scan==m.page ? "Your report will appear here when the scan finishes.":"Run a preview to review potential changes.").foregroundStyle(.secondary)
 }.padding(.vertical,38).frame(maxWidth:.infinity).panel()
 }
 if m.scan==m.page && !m.report.isEmpty {
 HStack{BrandIcon(size:32);Text("Preview report").font(.headline);Spacer();Button("Copy report"){NSPasteboard.general.clearContents();NSPasteboard.general.setString(m.report,forType:.string)}}
 Text(m.report).font(.body.monospaced()).textSelection(.enabled).frame(maxWidth:.infinity,alignment:.leading).panel()
 }
 } else {
 if m.page==5 {Button("Preview uninstall in Terminal"){m.launch("uninstall --dry-run")}}
 primary("Open in Terminal ↗"){if m.page==5 {m.confirm=true}else{m.launch(cmds[m.page])}}
 Text("Use Mole’s interactive controls in the Terminal window.").foregroundStyle(.secondary)
 }
 }
 }
 var body:some View {
 HStack(spacing:0){
 sidebar
 Divider()
 VStack(alignment:.leading,spacing:20){
 HStack{Text(names[m.page]).font(.system(size:28,weight:.bold));Spacer()
 Button{m.refresh()}label:{Image(systemName:"arrow.clockwise")}.keyboardShortcut("r").disabled(m.busy).help("Refresh storage and history")}
 if !m.message.isEmpty {Text(m.message).foregroundStyle(.orange)}
 ScrollView{
 VStack(alignment:.leading,spacing:12){
 if m.page==0 {overview}
 else if m.page==8 {
 TextField("Filter by command or date",text:$m.query).textFieldStyle(.roundedBorder)
 ForEach(0..<m.sessions.count,id:\.self){i in
 let s=m.sessions[i]
 if m.query.isEmpty || (s.command+s.started_at).localizedCaseInsensitiveContains(m.query){row(s)}
 }
 if m.sessions.isEmpty {Text("No activity to display")}
 } else {detail}
 }.frame(maxWidth:.infinity,alignment:.leading)
 }.id(m.page)
 }.padding(28)
 }.frame(minWidth:900,minHeight:705).background(Color(red:0.065,green:0.078,blue:0.107)).preferredColorScheme(.dark)
 .onAppear{m.refresh()}.onReceive(NotificationCenter.default.publisher(for:NSApplication.didBecomeActiveNotification)){_ in m.refresh()}
 .alert("Start mo "+cmds[m.page]+"?",isPresented:$m.confirm){
 Button("Cancel",role:.cancel){}
 Button("Start in Terminal",role:.destructive){m.launch(cmds[m.page])}
 }message:{Text("This live command can delete files or change system settings. Review any prompts in Terminal.")}
 }
}
func icon(){
 try! FileManager.default.createDirectory(atPath:"Desk.iconset",withIntermediateDirectories:true)
 for size in [16,32,128,256,512] {for scale in 1...2 {
 let n=CGFloat(size*scale)
 let img=NSImage(size:NSSize(width:n,height:n))
 img.lockFocus()
 func color(_ h:Int)->NSColor {
 NSColor(srgbRed:CGFloat(h>>16)/255,green:CGFloat((h>>8)&255)/255,blue:CGFloat(h&255)/255,alpha:1)
 }
 func fill(_ path:NSBezierPath,_ shades:[Int],_ angle:CGFloat){
 NSGradient(colors:shades.map(color))!.draw(in:path,angle:angle)
 }
 func tile(_ inset:CGFloat)->NSBezierPath{
 let r=n*(0.202-inset+0.09)
 return NSBezierPath(roundedRect:NSRect(x:n*inset,y:n*inset,width:n*(1-2*inset),height:n*(1-2*inset)),xRadius:r,yRadius:r)
 }
 fill(tile(0.09),[0x87acb3,0x283c51,0x050916],-65)
 fill(tile(0.101),[0x235360,0x102335,0x040919],-65)
 let layers=[[0x439fff,0x314fcb,0x21256a],[0x59faff,0x00aede,0x0750a1],[0xe2fff7,0x50ffcd,0x00b5ab]]
 for j in 0...2 {
 let y=n*(0.36+CGFloat(j)*0.14)
 let p=NSBezierPath()
 func pt(_ x:CGFloat,_ dy:CGFloat)->NSPoint{NSPoint(x:x*n,y:y+n*dy)}
 p.move(to:pt(0.46,0.14))
 p.curve(to:pt(0.54,0.14),controlPoint1:pt(0.49,0.155),controlPoint2:pt(0.51,0.155))
 for k in 0...1 {
 let s:CGFloat=k==0 ? 1 : -1
 p.line(to:pt(0.5+s*0.266,s*0.029))
 p.curve(to:pt(0.5+s*0.266,-s*0.029),controlPoint1:pt(0.5+s*0.305,s*0.012),controlPoint2:pt(0.5+s*0.305,-s*0.012))
 if k==0 {
 p.line(to:pt(0.54,-0.14))
 p.curve(to:pt(0.46,-0.14),controlPoint1:pt(0.51,-0.155),controlPoint2:pt(0.49,-0.155))
 }
 }
 p.close()
 NSGraphicsContext.saveGraphicsState()
 let shadow=NSShadow()
 shadow.shadowColor=NSColor.black.withAlphaComponent(0.65)
 shadow.shadowOffset=NSSize(width:0,height:-n*0.02)
 shadow.shadowBlurRadius=n*0.03
 shadow.set()
 color(0x001722).setFill();p.fill()
 NSGraphicsContext.restoreGraphicsState()
 fill(p,layers[j],-55)
 NSColor.white.withAlphaComponent(0.55).setStroke()
 p.lineWidth=n*0.005;p.stroke()
 }
 img.unlockFocus()
 let suffix=scale==1 ? "":"@2x"
 try! NSBitmapImageRep(data:img.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"Desk.iconset/icon_\(size)x\(size)"+suffix+".png"))
 }}
}
@main struct MoleDesk:App {
 init(){
 if CommandLine.arguments.contains("--icon"){icon();exit(0)}
 if CommandLine.arguments.contains("--test"){
 let model=Model();model.refresh()
 while model.busy {RunLoop.main.run(until:Date().addingTimeInterval(0.1))}
 print(model.sessions.count,model.free,model.version,model.message)
 exit(model.message.isEmpty && model.free>0 ? 0:1)
 }
 }
 var body:some Scene {Window("Mole Desk",id:"main"){Desk()}.defaultSize(width:1000,height:760).windowStyle(.hiddenTitleBar)}
}
