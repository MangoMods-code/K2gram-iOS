load("@build_bazel_rules_swift//swift:swift.bzl", "swift_library")

swift_library(
    name = "K2Storage",
    module_name = "K2Storage",
    srcs = glob([
        "Sources/**/*.swift",
    ]),
    copts = [
        "-warnings-as-errors",
    ],
    visibility = [
        "//visibility:public",
    ],
)
