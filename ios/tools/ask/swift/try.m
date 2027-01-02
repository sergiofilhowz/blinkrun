#import <Foundation/Foundation.h>
#import <objc/message.h>
#import <objc/runtime.h>

/// XCTest ends a test by an exception, which Swift can't catch: the cases after the one that was stopped would go with it.
bool asked_try(void (^work)(void)) {
    @try {
        work();
        return true;
    } @catch (id) {
        return false;
    }
}

/// After such an end the test is marked to end again at whatever it does next: the mark goes, for the cases that are left.
void asked_go_on(id test) {
    for (NSString *mark in @[ @"setShouldHaltWhenReceivesControl:", @"setDidInterruptTest:" ]) {
        SEL set = NSSelectorFromString(mark);
        if ([test respondsToSelector:set]) ((void (*)(id, SEL, BOOL))objc_msgSend)(test, set, NO);
    }
}

/// Where something in an app moves without end, XCTest waits 60 seconds for it to stop, before and after each tap. Once it has done so in a launch, it
/// waits 3 seconds from there on, which is longer than anything takes that does end.
static IMP waits;
static char endless;
static uintptr_t patience(id app, SEL s, BOOL animations, BOOL activity, BOOL before) {
    uintptr_t (*wait)(id, SEL, BOOL, BOOL, BOOL) = (void *)waits;
    if (animations && objc_getAssociatedObject(app, &endless)) {
        uintptr_t r = wait(app, s, NO, activity, before);
        [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:3]];
        return r;
    }
    NSDate *began = [NSDate date];
    uintptr_t r = wait(app, s, animations, activity, before);
    if (animations && -began.timeIntervalSinceNow > 55) {
        objc_setAssociatedObject(app, &endless, @YES, OBJC_ASSOCIATION_RETAIN);
        puts("asked: something moves without end here: XCTest waits 3 s for it from now on, not 60");
        fflush(stdout);
    }
    return r;
}
void asked_patience(void) {
    if (waits) return;
    Method m = class_getInstanceMethod(NSClassFromString(@"XCUIApplicationProcess"), NSSelectorFromString(@"waitForQuiescenceIncludingAnimationsIdle:usingActivity:isPreEvent:"));
    char a[3][8] = {};
    for (unsigned i = 0; m && i < 3; i++) method_getArgumentType(m, i + 2, a[i], sizeof a[i]);
    if (!m || method_getNumberOfArguments(m) != 5 || a[0][0] != 'B' || a[1][0] != 'B' || a[2][0] != 'B') {
        puts("asked: XCTest waits in another way than it did: its 60 s stay as they are");
        return;
    }
    waits = method_getImplementation(m);
    method_setImplementation(m, (IMP)patience);
}
