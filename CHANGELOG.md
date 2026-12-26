# Changelog

## 1.0.1

* Documentation only.

## 1.0.0

* Breaking: connections are encrypted by default (`MssqlEncryption.require`), including connection strings without `Encrypt`. Configure trust once with `MssqlRuntime.instance.initialize(tls: ...)`, or pass `MssqlEncryption.off` for plaintext.
* Breaking: a transaction the server rolled back after a failed statement refuses every later statement and the commit with a `StateError`. Previously those statements ran outside the transaction and stayed committed. `MssqlTransaction.isDoomed` reports the state.
* Fixed Windows ignoring a certificate trust setting changed after `shutdown()`, which could accept a certificate the new setting rejects.
* Added Linux arm64 and Windows arm64.

## 0.2.0

* Fixed SQL Server error 1934 by enabling required session SET options.
* Breaking: `QUOTED_IDENTIFIER` is now on. Use single quotes for strings or `MssqlSessionOptions.legacy`.
* Added configurable session defaults via `MssqlSessionOptions`, applied automatically on login and reconnect.


## 0.1.1
Align the package metadata, Darwin podspec and examples on the published
package version.

## 0.1.0
Add dependency-free observability hooks for queries, streams, bulk copy,
transactions, connection lifecycle and real pool waits. Events expose safe
labels, metrics and classified failures without SQL, parameters, credentials or
row values

## 0.0.2
Bundle Android and iOS libraries through the build hook so standalone Dart
projects can install the same package. Declare the supported native platforms.

## 0.0.1
Initial release.
