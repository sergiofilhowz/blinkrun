#import <Foundation/Foundation.h>
#import <objc/message.h>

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
