import Foundation

func makeError() -> NSError {
    NSError(
        domain: "make.error",
        code: -1,
        userInfo: [kCFURLLocalizedNameKey as String : "mock"]
    )
}
