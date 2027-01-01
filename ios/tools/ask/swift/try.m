#import <Foundation/Foundation.h>

/// XCTest ends a test by an exception, which Swift can't catch: the cases after the one that was stopped would go with it.
bool asked_try(void (^work)(void)) {
    @try {
        work();
        return true;
    } @catch (id) {
        return false;
    }
}
