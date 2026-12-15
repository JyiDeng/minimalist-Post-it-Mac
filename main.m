#import <Cocoa/Cocoa.h>

#import "Routine.h"
@interface Card : NSView
@property CGFloat offset, fullHeight;
@property NSAttributedString *label;
@end
@implementation Card
- (BOOL)isFlipped {return YES;}
- (BOOL)acceptsFirstMouse:(NSEvent*)event {return YES;}
- (void)mouseDown:(NSEvent*)event {
    [self.window performWindowDragWithEvent:event];
}
- (void)scrollWheel:(NSEvent*)event {
    CGFloat delta=event.scrollingDeltaY*(event.hasPreciseScrollingDeltas?1:12);
    _offset=MAX(0,MIN(_fullHeight-self.bounds.size.height+30,_offset-delta));
    [self setNeedsDisplay:YES];
}
- (void)drawRect:(NSRect)rect {
    [[NSColor colorWithSRGBRed:.10 green:.115 blue:.14 alpha:1] setFill];
    [[NSBezierPath bezierPathWithRoundedRect:self.bounds xRadius:15 yRadius:15] fill];
    NSRect text=NSInsetRect(self.bounds,20,15);
    NSRectClip(text);
    text.origin.y-=_offset;
    text.size.height=_fullHeight;
    [_label drawWithRect:text
        options:NSStringDrawingUsesLineFragmentOrigin|NSStringDrawingUsesFontLeading];
}
@end

@interface App : NSObject<NSApplicationDelegate>
@end
@implementation App {
    NSPanel *panel, *pet;
    Routine *sprite;
    NSStatusItem *status;
    NSMutableArray<NSString*> *notes;
    NSInteger current;
    NSUserDefaults *prefs;
    NSTextField *percent;
    BOOL testing;
}
- (NSInteger)hourAt:(NSDate*)date {
    NSCalendar *calendar=[NSCalendar currentCalendar];
    calendar.timeZone=[prefs boolForKey:@"useBeijing"] ?
        [NSTimeZone timeZoneWithName:@"Asia/Shanghai"] : NSTimeZone.localTimeZone;
    return [calendar component:NSCalendarUnitHour fromDate:date];
}
- (void)setClockMode:(NSMenuItem*)item {
    [prefs setBool:item.tag==1 forKey:@"useBeijing"];
    [self tick:nil];
    [self menu];
}
- (void)tick:(id)sender {
    NSInteger index=activityAt([self hourAt:NSDate.date]);
    if(sprite.index!=index){
        sprite.index=index;
        sprite.needsDisplay=YES;
    }
}
- (void)savePet:(NSNotification*)note {
    [prefs setObject:NSStringFromPoint(pet.frame.origin) forKey:@"petPosition"];
}
- (void)placePet {
    NSRect area=NSScreen.mainScreen.visibleFrame;
    NSPoint p=NSMakePoint(NSMaxX(area)-245,NSMaxY(area)-405);
    if([prefs objectForKey:@"petPosition"]){
        p=NSPointFromString([prefs stringForKey:@"petPosition"]);
        for(NSScreen *s in NSScreen.screens)
            if(NSPointInRect(NSMakePoint(p.x+98,p.y+90),s.frame)) area=s.visibleFrame;
    } else if(current>=0 && NSIntersectsRect(area,panel.frame)){
        p=NSMakePoint(NSMidX(panel.frame)-98,NSMinY(panel.frame)-190);
        if(p.y<NSMinY(area)) p.y=NSMaxY(panel.frame)+10;
    }
    p.x=MAX(NSMinX(area),MIN(p.x,NSMaxX(area)-196));
    p.y=MAX(NSMinY(area),MIN(p.y,NSMaxY(area)-180));
    [pet setFrameOrigin:p];
    [self savePet:nil];
}
- (void)displayMode:(NSMenuItem*)item {
    [prefs setBool:![prefs boolForKey:item.representedObject] forKey:item.representedObject];
    if(current<0 && [item.representedObject isEqual:@"hideNote"]) current=0;
    [self show]; [self menu];
}
- (void)setupPet {
    pet=[[NSPanel alloc]initWithContentRect:NSMakeRect(0,0,196,180) styleMask:panel.styleMask backing:NSBackingStoreBuffered defer:NO];
    sprite=[Routine new];
    sprite.sheet=[[NSImage alloc]initWithContentsOfFile:[NSBundle.mainBundle pathForResource:@"routine" ofType:@"png"]];
    sprite.sheet.size=NSMakeSize(1254,1254);
    sprite.index=-1;
    pet.contentView=sprite;
    pet.opaque=NO; pet.backgroundColor=NSColor.clearColor;
    pet.level=panel.level; pet.collectionBehavior=panel.collectionBehavior;
    pet.hidesOnDeactivate=NO; pet.hasShadow=NO;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(savePet:) name:NSWindowDidMoveNotification object:pet];
    [NSWorkspace.sharedWorkspace.notificationCenter addObserver:self selector:@selector(tick:) name:NSWorkspaceDidWakeNotification object:nil];
    for(NSString *name in @[NSSystemClockDidChangeNotification,NSSystemTimeZoneDidChangeNotification])
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(tick:) name:name object:nil];
    [self tick:nil];
    NSTimer *timer=[NSTimer timerWithTimeInterval:1 target:self selector:@selector(tick:) userInfo:nil repeats:YES];
    [NSRunLoop.mainRunLoop addTimer:timer forMode:NSRunLoopCommonModes];
}
- (void)savePosition:(NSNotification*)n {
    [prefs setObject:NSStringFromPoint(NSMakePoint(NSMinX(panel.frame),NSMaxY(panel.frame))) forKey:@"position"];
}
- (void)show {
    [prefs setObject:notes forKey:@"notes"];
    [prefs setInteger:current forKey:@"current"];
    pet.alphaValue=panel.alphaValue=[prefs doubleForKey:@"opacity"];
    pet.ignoresMouseEvents=panel.ignoresMouseEvents=[prefs boolForKey:@"pass"];
    if([prefs boolForKey:@"hidePet"]) [pet orderOut:nil];
    else if(!testing) [pet orderFrontRegardless];
    if(current<0 || [prefs boolForKey:@"hideNote"]){ [panel orderOut:nil]; return; }
    NSPoint top=NSPointFromString([prefs stringForKey:@"position"]?:@"{0,0}");
    NSScreen *screen=NSScreen.mainScreen;
    for(NSScreen *s in NSScreen.screens)
        if(NSPointInRect(NSMakePoint(top.x+1,top.y-1),s.frame)) screen=s;
    NSRect area=screen.visibleFrame;
    NSMutableParagraphStyle *style=[NSMutableParagraphStyle new];
    style.lineSpacing=5;
    style.paragraphSpacing=3;
    NSString *str=notes[current];
    NSMutableAttributedString *a=[[NSMutableAttributedString alloc] initWithString:str attributes:@{
        NSFontAttributeName:[NSFont systemFontOfSize:16 weight:NSFontWeightMedium],
        NSForegroundColorAttributeName:NSColor.whiteColor,NSParagraphStyleAttributeName:style}];
    NSRange title=[str lineRangeForRange:NSMakeRange(0,0)];
    [a addAttributes:@{NSFontAttributeName:[NSFont boldSystemFontOfSize:21],
        NSForegroundColorAttributeName:[NSColor colorWithSRGBRed:1 green:.82 blue:.47 alpha:1]} range:title];
    CGFloat width=MIN(420,area.size.width-40);
    NSStringDrawingOptions opts=NSStringDrawingUsesLineFragmentOrigin|NSStringDrawingUsesFontLeading;
    NSSize size=[a boundingRectWithSize:NSMakeSize(width,CGFLOAT_MAX) options:opts].size;
    if(size.height>area.size.height-32){
        width=area.size.width-42;
        size=[a boundingRectWithSize:NSMakeSize(width,CGFLOAT_MAX) options:opts].size;
    }
    CGFloat w=ceil(size.width)+42,h=MIN(ceil(size.height)+32,area.size.height);
    if(![prefs objectForKey:@"position"]) top=NSMakePoint(NSMaxX(area)-w-32,NSMaxY(area)-42);
    NSRect frame=NSMakeRect(MAX(NSMinX(area),MIN(top.x,NSMaxX(area)-w)),
        MAX(NSMinY(area),MIN(top.y-h,NSMaxY(area)-h)),w,h);
    Card *card=(Card*)panel.contentView;
    card.label=a; card.offset=0; card.fullHeight=ceil(size.height)+2;
    [panel setFrame:frame display:YES];
    [card setNeedsDisplay:YES];

    if(!testing) [panel orderFrontRegardless];
    [self savePosition:nil];
}
- (void)fade:(NSSlider*)s {
    NSInteger value=lround(s.doubleValue);
    pet.alphaValue=panel.alphaValue=value/100.;
    [prefs setDouble:panel.alphaValue forKey:@"opacity"];
    percent.stringValue=[NSString stringWithFormat:@"透明度   %ld%%",(long)value];
}
- (void)toggle:(NSMenuItem*)item {
    pet.ignoresMouseEvents=panel.ignoresMouseEvents=!panel.ignoresMouseEvents;
    [prefs setBool:panel.ignoresMouseEvents forKey:@"pass"];
    item.state=panel.ignoresMouseEvents;
}
- (void)choose:(NSMenuItem*)item {
    [prefs setBool:item.tag<0 forKey:@"hideNote"];
    if(item.tag>=0) current=item.tag;
    [self show]; [self menu];
}
- (void)home:(id)sender {
    [prefs removeObjectForKey:@"position"]; [prefs removeObjectForKey:@"petPosition"]; [self show]; [self placePet];
}
- (void)edit:(NSMenuItem*)item {
    NSAlert *alert=[NSAlert new];
    alert.messageText=item.tag<0?@"新建便签":@"编辑便签";
    alert.informativeText=@"第一行会加粗显示。其他便签会自动保留。";
    [alert addButtonWithTitle:@"保存并展示"];
    [alert addButtonWithTitle:@"取消"];
    NSScrollView *scroll=[[NSScrollView alloc]initWithFrame:NSMakeRect(0,0,370,190)];
    scroll.hasVerticalScroller=YES;
    NSTextView *input=[[NSTextView alloc]initWithFrame:scroll.bounds];
    input.richText=NO; input.allowsUndo=YES;
    input.font=[NSFont systemFontOfSize:16];
    input.textContainerInset=NSMakeSize(6,6);
    input.autoresizingMask=NSViewWidthSizable;
    input.textContainer.widthTracksTextView=YES;
    if(item.tag>=0) input.string=notes[item.tag];
    scroll.documentView=input; alert.accessoryView=scroll;
    alert.window.initialFirstResponder=input;
    alert.window.level=NSFloatingWindowLevel+1;
    [NSApp activateIgnoringOtherApps:YES];
    while([alert runModal]==NSAlertFirstButtonReturn){
        NSString *str=[input.string stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if(!str.length){alert.informativeText=@"请写下要展示的文字。";continue;}
        current=item.tag<0?notes.count:item.tag;
        notes[current]=str;
        [prefs setBool:NO forKey:@"hideNote"];
        [self show]; [self menu]; break;
    }
}
- (void)menu {
    NSMenu *m=[NSMenu new];
    NSMenuItem *(^add)(NSString*,SEL)=^NSMenuItem*(NSString *title,SEL action){
        NSMenuItem *item=[m addItemWithTitle:title action:action keyEquivalent:@""];
        item.target=self; return item;
    };
    for(NSString *key in @[@"hideNote",@"hidePet"]){
        NSMenuItem *entry=add([key isEqual:@"hideNote"]?@"显示便签":@"显示作息桌宠",@selector(displayMode:));
        entry.representedObject=key;
        entry.state=![prefs boolForKey:key];
    }
    [m addItem:NSMenuItem.separatorItem];
    BOOL beijing=[prefs boolForKey:@"useBeijing"];
    NSMenuItem *clockItem=add(beijing?@"作息时间（北京时间）":@"作息时间（本机时间）",NULL);
    NSMenu *clockMenu=[[NSMenu alloc] initWithTitle:@"作息时间"];
    clockItem.submenu=clockMenu;
    for(NSInteger mode=0;mode<=1;mode++){
        NSMenuItem *option=[clockMenu addItemWithTitle:mode?@"北京时间":@"本机时间" action:@selector(setClockMode:) keyEquivalent:@""];
        option.target=self;
        option.tag=mode;
        option.state=mode==beijing;
    }
    [m addItem:NSMenuItem.separatorItem];
    add(@"新建便签…",@selector(edit:)).tag=-1;
    if(current>=0 && ![prefs boolForKey:@"hideNote"]){
        add(@"编辑当前便签…",@selector(edit:)).tag=current;
        add(@"归档当前便签并隐藏",@selector(choose:)).tag=-1;
    }
    [m addItem:NSMenuItem.separatorItem];
    add(@"选择要展示的便签",NULL);
    NSInteger i=0;
    for(NSString *s in notes){
        NSString *line=[[s componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet] firstObject];
        if(line.length>22) line=[[line substringWithRange:[line rangeOfComposedCharacterSequencesForRange:NSMakeRange(0,22)]] stringByAppendingString:@"…"];
        NSMenuItem *item=add([NSString stringWithFormat:@"%ld. %@",(long)i+1,line],@selector(choose:));
        item.tag=i; item.state=i==current && ![prefs boolForKey:@"hideNote"]; item.toolTip=s; i++;
    }
    [m addItem:NSMenuItem.separatorItem];
    add(@"鼠标穿透",@selector(toggle:)).state=panel.ignoresMouseEvents;
    NSView *box=[[NSView alloc]initWithFrame:NSMakeRect(0,0,230,58)];
    percent=[NSTextField labelWithString:@""];
    percent.frame=NSMakeRect(20,32,190,20);
    NSSlider *slider=[NSSlider sliderWithValue:panel.alphaValue*100 minValue:20 maxValue:100 target:self action:@selector(fade:)];
    slider.frame=NSMakeRect(16,5,198,24); slider.continuous=YES;
    [box addSubview:percent]; [box addSubview:slider]; [self fade:slider];
    add(@"",NULL).view=box;
    add(@"重置便签和桌宠位置",@selector(home:));
    [m addItem:NSMenuItem.separatorItem];
    [m addItemWithTitle:@"退出桌上便签" action:@selector(terminate:) keyEquivalent:@"q"];
    status.menu=m;
}
- (void)applicationDidFinishLaunching:(NSNotification*)n {
    testing=[NSProcessInfo.processInfo.arguments containsObject:@"--test"];
    prefs=testing?[[NSUserDefaults alloc]initWithSuiteName:@"io.github.JyiDeng.MinimalistPostIt.test"]:NSUserDefaults.standardUserDefaults;
    [prefs registerDefaults:@{@"opacity":@.9,@"notes":@[@"今天的提醒\n点击菜单栏的便签图标，编辑这句话。"]}];
    notes=[[prefs stringArrayForKey:@"notes"] mutableCopy]; current=[prefs integerForKey:@"current"];
    panel=[[NSPanel alloc]initWithContentRect:NSMakeRect(0,0,200,100) styleMask:NSWindowStyleMaskBorderless|NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
    panel.contentView=[Card new]; panel.opaque=NO; panel.backgroundColor=NSColor.clearColor;
    panel.level=NSFloatingWindowLevel; panel.hidesOnDeactivate=NO;
    panel.collectionBehavior=NSWindowCollectionBehaviorCanJoinAllSpaces|NSWindowCollectionBehaviorFullScreenAuxiliary;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(savePosition:) name:NSWindowDidMoveNotification object:panel];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(homeScreenChanged:) name:NSApplicationDidChangeScreenParametersNotification object:nil];
    if(!testing){
        status=[NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
        status.button.image=[NSImage imageWithSystemSymbolName:@"note.text" accessibilityDescription:@"桌上便签"];
        status.button.toolTip=@"桌上便签";
    }
    if(current<0){ current=0; [prefs setBool:YES forKey:@"hideNote"]; }
    [self setupPet];
    [self show]; [self placePet]; [self menu];
    if(testing){
        assert(sprite.sheet.isValid);
        NSMenuItem *choice=[NSMenuItem new];
        choice.tag=1; [self setClockMode:choice];
        NSDate *utc=[NSDate dateWithTimeIntervalSince1970:1735689600];
        assert([self hourAt:utc]==8);
        assert([self hourAt:[utc dateByAddingTimeInterval:16*3600]]==0);
        choice.tag=0; [self setClockMode:choice];
        assert([self hourAt:utc]==[NSCalendar.currentCalendar component:NSCalendarUnitHour fromDate:utc]);
        NSImage *preview=[[NSImage alloc]initWithSize:NSMakeSize(588,720)];
        [preview lockFocus];
        for(int i=0;i<12;i++){
            [NSGraphicsContext saveGraphicsState];
            NSAffineTransform *transform=[NSAffineTransform transform];
            [transform translateXBy:(i%3)*196 yBy:(3-i/3)*180];
            [transform concat];
            sprite.index=i;
            [sprite drawRect:sprite.bounds];
            [NSGraphicsContext restoreGraphicsState];
        }
        [preview unlockFocus];
        NSBitmapImageRep *bitmap=[NSBitmapImageRep imageRepWithData:preview.TIFFRepresentation];
        [[bitmap representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:@"preview.png" atomically:YES];
        int expected[]={0,0,0,0,0,0,0,0,1,2,3,3,4,5,6,6,6,7,8,8,8,9,10,11};
        for(int hour=0;hour<24;hour++) assert(activityAt(hour)==expected[hour]);
        NSMenuItem *mode=[NSMenuItem new];
        for(NSString *key in @[@"hideNote",@"hidePet",@"hideNote",@"hidePet"]){
            mode.representedObject=key;
            BOOL before=[prefs boolForKey:key];
            [self displayMode:mode]; assert([prefs boolForKey:key]!=before);
        }
        NSLog(@"%@",NSStringFromRect(panel.frame));
        [self toggle:nil]; assert(panel.ignoresMouseEvents && pet.ignoresMouseEvents);
        NSSlider *s=[NSSlider sliderWithValue:20 minValue:20 maxValue:100 target:nil action:nil];
        [self fade:s]; assert(fabs(panel.alphaValue-.2)<.001);
        s.doubleValue=100; [self fade:s]; assert(panel.alphaValue==1);
        [notes addObject:@"测试"]; NSMenuItem *it=[NSMenuItem new];
        for(NSNumber *num in @[@1,@(-1),@0]){
            it.tag=num.integerValue; [self choose:it];
            assert([prefs boolForKey:@"hideNote"]==(it.tag<0) && [prefs arrayForKey:@"notes"].count==2);
        }
        [prefs removePersistentDomainForName:@"io.github.JyiDeng.MinimalistPostIt.test"];
        exit(0);
    }
}
- (void)homeScreenChanged:(NSNotification*)n {[self show]; [self placePet];}
@end
int main(void){@autoreleasepool{
    NSApplication *app=NSApplication.sharedApplication;
    __attribute__((objc_precise_lifetime)) App *delegate=[App new]; app.delegate=delegate;
    NSMenu *main=[NSMenu new],*edit=[NSMenu new];
    [main addItemWithTitle:@"编辑" action:nil keyEquivalent:@""].submenu=edit;
    for(NSString *sel in @[@"cut:",@"copy:",@"paste:",@"selectAll:",@"undo:"]){
        [edit addItemWithTitle:sel action:NSSelectorFromString(sel) keyEquivalent:@{@"cut:":@"x",@"copy:":@"c",@"paste:":@"v",@"selectAll:":@"a",@"undo:":@"z"}[sel]];
    }
    app.mainMenu=main; [app run]; (void)delegate;
} return 0;}
