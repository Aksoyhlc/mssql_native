# Examples

`basic.dart` is the compact package example. It shows runtime initialization,
connection ownership, parameter binding, and cleanup.
Replace its connection settings and select a trust source appropriate for the
deployment before running it.

The rest of this directory is a larger Flutter development fixture. It
demonstrates a connection lifecycle, a parameterized query, Unicode data, and
visible error reporting.

Before running it, replace the placeholder connection settings in
`lib/main.dart` with development credentials. The current UI contains a
single action button; it does not collect credentials.

Sessions are encrypted by default. The fixture accepts any certificate through
`MssqlTlsTrust.insecureNoVerification()` so it can reach a local development
server. A real application must verify the server with a PEM bundle or
`MssqlTlsTrust.system()`.

From this directory:

```console
flutter pub get
flutter run
```

Supported Flutter targets are Windows x64/arm64, Linux x64/arm64, macOS arm64/x86_64, iOS
arm64 device and arm64/x86_64 simulator, and Android arm64-v8a/x86_64. Web is
not supported because the driver uses `dart:ffi` and packaged native
libraries.

See [TLS configuration](../doc/TLS.md) and the package
[README](../README.md) before adapting the example for deployment.
