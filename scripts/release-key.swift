import CryptoKit
import Foundation

// Print only the public key, for comparison with the app's trust anchor.
let file = URL(fileURLWithPath: CommandLine.arguments[1])
let encoded = try String(contentsOf: file, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)
guard let bytes = Data(base64Encoded: encoded) else { exit(1) }
let key = try Curve25519.Signing.PrivateKey(rawRepresentation: bytes)
print(key.publicKey.rawRepresentation.base64EncodedString())
