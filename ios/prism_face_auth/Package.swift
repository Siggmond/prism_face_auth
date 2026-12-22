// swift-tools-version: 5.9
import PackageDescription

let package = Package(
  name: "prism_face_auth",
  platforms: [.iOS("13.0")],
  products: [.library(name: "prism-face-auth", targets: ["prism_face_auth"])],
  dependencies: [],
  targets: [.target(name: "prism_face_auth")]
)
