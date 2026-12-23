#import <Foundation/Foundation.h>
#include <math.h>
#include <stdio.h>

static BOOL number(NSString *text, double *out) {
    NSString *body = text;
    if ([body hasPrefix:@"+"] || [body hasPrefix:@"-"]) body = [body substringFromIndex:1];
    NSCharacterSet *bad = [[NSCharacterSet characterSetWithCharactersInString:@"0123456789."] invertedSet];
    if (body.length == 0 || [body isEqualToString:@"."] || [body rangeOfCharacterFromSet:bad].location != NSNotFound) return NO;
    if ([[body componentsSeparatedByString:@"."] count] > 2) return NO;
    *out = [text doubleValue];
    return isfinite(*out);
}

static BOOL apply(double a, NSString *op, double b, double *out) {
    double value;
    if ([op isEqualToString:@"+"]) value = a + b;
    else if ([op isEqualToString:@"-"]) value = a - b;
    else if ([op isEqualToString:@"*"]) value = a * b;
    else if ([op isEqualToString:@"/"] && b != 0) value = a / b;
    else if ([op isEqualToString:@"^"] && (a >= 0 || floor(b) == b)) value = pow(a, b);
    else return NO;
    *out = value;
    return isfinite(value);
}

int main(void) {
    @autoreleasepool {
        char buf[1024];
        if (!fgets(buf, sizeof buf, stdin)) { puts("ERR"); return 0; }
        NSCharacterSet *ws = [NSCharacterSet whitespaceAndNewlineCharacterSet];
        NSArray<NSString *> *raw = [[[NSString stringWithUTF8String:buf] stringByTrimmingCharactersInSet:ws] componentsSeparatedByCharactersInSet:ws];
        NSMutableArray<NSString *> *parts = [NSMutableArray array];
        for (NSString *tok in raw) if (tok.length > 0) [parts addObject:tok];
        double a, b, result;
        if (parts.count != 3 || !number(parts[0], &a) || !number(parts[2], &b) || !apply(a, parts[1], b, &result)) {
            puts("ERR");
            return 0;
        }
        printf("%.15g\n", result);
    }
    return 0;
}
