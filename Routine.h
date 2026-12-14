// Source rectangles use the top left of the original sticker sheet.
typedef struct { int hour; NSString * __unsafe_unretained message; NSRect crop; } Activity;
static const Activity day[]={
    {0, @"该睡觉了", {{20,8},{385,318}}},
    {8, @"该起床了", {{421,4},{425,321}}},
    {9, @"出门走走吧", {{888,0},{260,340}}},
    {10,@"该学习了", {{5,335},{405,295}}},
    {12,@"该吃午饭了", {{440,330},{330,300}}},
    {13,@"该午睡了", {{820,350},{418,276}}},
    {14,@"该继续工作了", {{10,634},{395,298}}},
    {17,@"该健身了", {{457,634},{318,298}}},
    {18,@"该吃晚饭了", {{847,630},{366,306}}},
    {21,@"走路回家吧", {{15,937},{380,310}}},
    {22,@"该洗漱了", {{414,937},{367,310}}},
    {23,@"躺下看会儿书吧", {{790,940},{456,306}}}
};
static NSInteger activityAt(NSInteger hour){
    NSInteger index=0;
    while(index<11 && day[index+1].hour<=hour) index++;
    return index;
}
@interface Routine : NSView
@property NSImage *sheet;
@property NSInteger index;
@end
@implementation Routine
- (BOOL)acceptsFirstMouse:(NSEvent*)event {return YES;}
- (void)mouseDown:(NSEvent*)event {[self.window performWindowDragWithEvent:event];}
- (void)drawRect:(NSRect)dirty {
    Activity a=day[_index];
    NSRect src=a.crop;
    src.origin.y=1254-NSMaxY(src);
    CGFloat scale=MIN(170/src.size.width,134/src.size.height);
    CGFloat w=src.size.width*scale,h=src.size.height*scale;
    NSRect dst=NSMakeRect((196-w)/2,136-h,w,h);
    [NSGraphicsContext currentContext].imageInterpolation=NSImageInterpolationHigh;
    [_sheet drawInRect:dst fromRect:src operation:NSCompositingOperationSourceOver fraction:1];
    NSString *clock=[NSString stringWithFormat:@"%02d:00",a.hour];
    NSDictionary *gold=@{NSFontAttributeName:[NSFont monospacedDigitSystemFontOfSize:14 weight:NSFontWeightBold],
        NSForegroundColorAttributeName:[NSColor colorWithSRGBRed:1 green:.82 blue:.47 alpha:1]};
    NSDictionary *white=@{NSFontAttributeName:[NSFont boldSystemFontOfSize:15],NSForegroundColorAttributeName:NSColor.whiteColor};
    CGFloat digits=[clock sizeWithAttributes:gold].width;
    CGFloat x=floor((196-digits-8-[a.message sizeWithAttributes:white].width)/2);
    [[NSColor colorWithSRGBRed:.10 green:.115 blue:.14 alpha:1] setFill];
    [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(x-11,144,218-2*x,32) xRadius:16 yRadius:16] fill];
    [clock drawAtPoint:NSMakePoint(x,151) withAttributes:gold];
    [a.message drawAtPoint:NSMakePoint(x+digits+8,150) withAttributes:white];
}
@end
